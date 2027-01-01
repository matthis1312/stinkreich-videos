--!nonstrict
--[[
	BossService
	Five arenas, one fight each. A fight begins when somebody walks in, scales with the
	number of participants, runs moves from BossConfig, changes phase, and either ends in
	rewards for everyone who took part or resets when nobody is left standing.

	Everything that belongs to a running move sits on `fight.Timeline`, so a phase change or
	a broken poise can withdraw it at once.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local EventBus = require(ServerScriptService.EventBus)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Hazards = require(ServerScriptService.CombatService.Hazards)
local Motion = require(ServerScriptService.EnemyService.Motion)
local Moves = require(script.Moves)
local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)
local Shapes = require(ServerScriptService.CombatService.Shapes)
local Targets = require(ServerScriptService.CombatService.Targets)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local BossService = {}

local SIGHT = 520
local STAGGER_SECONDS = 4.2
local HAND_SECONDS = 1.7

local random = Random.new()
local folder = Workspace:WaitForChild("Bosses")
local fights: { [string]: any } = {}
local nextId = 0

BossService.Fights = fights

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function living(fight: any): { Player }
	local list = {}
	for player in fight.Participants do
		if Services.CombatService.living(player) then
			table.insert(list, player)
		end
	end
	return list
end

--------------------------------------------------------------------------------
-- PARTICIPANTS
--------------------------------------------------------------------------------
local function count(set: any): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

-- Health and damage follow the number of people who ever joined this attempt.
local function rescale(fight: any)
	local boss = fight.Boss
	if not boss then
		return
	end
	local extra = math.max(count(fight.Joined) - 1, 0)
	local health = math.floor(boss.Config.Health * (1 + BossConfig.HealthPerPlayer * extra))
	if health > boss.MaxHealth then
		local fraction = boss.Health / boss.MaxHealth
		boss.MaxHealth = health
		boss.Health = health * fraction
		boss.Root:SetAttribute("MaxHealth", health)
		boss.Root:SetAttribute("Health", math.ceil(boss.Health))
	end
	boss.Attack = boss.Config.Damage * (1 + BossConfig.DamagePerPlayer * extra)
end

local function leave(fight: any, player: Player)
	if fight.Participants[player] then
		fight.Participants[player] = nil
		if player.Parent then
			player:SetAttribute("BossFight", nil)
		end
	end
end

local function setGate(fight: any, state: string)
	if fight.Gate then
		fight.Gate:SetAttribute("State", state)
		fight.Gate.CanCollide = state ~= "Open"
		fight.Prompt.Enabled = state ~= "Open"
	end
end

--------------------------------------------------------------------------------
-- THE BOSS ITSELF
--------------------------------------------------------------------------------
local interrupt, enterPhase, finish

local function onKilled(boss: any)
	finish(boss.Fight)
end

local function onDamaged(boss: any)
	local fight = boss.Fight
	local following = boss.Config.Phases[fight.Phase + 1]
	if following and boss.Health <= boss.MaxHealth * following.Threshold then
		-- One burst can never skip a phase
		boss.Health = boss.MaxHealth * following.Threshold
		enterPhase(fight, fight.Phase + 1)
	end
	boss.Root:SetAttribute("Health", math.ceil(boss.Health))
end

local function onStaggered(boss: any)
	local fight = boss.Fight
	if fight.State ~= "Fighting" or boss.Invulnerable then
		return
	end
	interrupt(fight)
	boss.Staggering = true
	-- Every break makes the next one harder to earn
	boss.MaxPoise *= 1.22
	boss.Poise = boss.MaxPoise
	fight.StaggerUntil = os.clock() + STAGGER_SECONDS
	boss.Root:SetAttribute("Staggered", true)
	fight.Say("Stagger", STAGGER_SECONDS)
end

local function spawnBoss(fight: any)
	local config, arena = fight.Config, fight.Arena
	nextId += 1
	local start = arena.Center - arena.ExitFacing * (if config.Fixed then arena.Radius - 5 else arena.Radius * 0.42)
	local position = Motion.floor(start, 10, 40) or start
	local root = Instance.new("Part")
	root.Name = "b" .. nextId
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	local boss = {
		Id = root.Name,
		Kind = "Boss",
		Name = config.Name,
		Config = config,
		Fight = fight,
		Region = config.Region,
		Level = config.Level,
		Root = root,
		Position = position,
		Yaw = Shapes.yaw(arena.ExitFacing),
		Radius = config.Radius,
		Height = config.Height,
		Health = config.Health,
		MaxHealth = config.Health,
		Defense = config.Defense,
		Attack = config.Damage,
		Poise = config.Poise,
		MaxPoise = config.Poise,
		Taken = 1,
		Alive = true,
		Invulnerable = true,
		Staggering = false,
		Killed = onKilled,
		Damaged = onDamaged,
		Staggered = onStaggered,
		Players = function()
			return living(fight)
		end,
	}
	fight.Boss = boss
	root.CFrame = CFrame.new(position) * CFrame.Angles(0, boss.Yaw, 0)
	root:SetAttribute("Boss", config.Id)
	root:SetAttribute("Level", config.Level)
	root:SetAttribute("MaxHealth", config.Health)
	root:SetAttribute("Health", config.Health)
	root:SetAttribute("Phase", 1)
	Targets.add(boss)
	root.Parent = folder
end

local function removeHands(fight: any)
	for side, hand in fight.Hands do
		Targets.remove(hand)
		hand.Root:Destroy()
		fight.Hands[side] = nil
	end
end

local function cleanup(fight: any)
	for _, enemy in fight.Summons do
		Services.EnemyService.despawn(enemy)
	end
	fight.Summons = {}
	removeHands(fight)
	fight.Timeline = {}
	if fight.Boss then
		Hazards.clear(fight.Boss)
	end
end

--------------------------------------------------------------------------------
-- MOVES
--------------------------------------------------------------------------------
function interrupt(fight: any)
	fight.Timeline = {}
	fight.Move = nil
	fight.Comb = nil
	for _, handle in fight.Handles do
		handle.Cancel()
	end
	fight.Handles = {}
	Hazards.clear(fight.Boss)
	fight.Boss.Motion = nil
	removeHands(fight)
end

local function runMove(fight: any, id: string, onDone: (() -> ())?)
	local boss = fight.Boss
	local move = boss.Config.Moves[id]
	local start = os.clock()
	fight.Move = move
	fight.LastMove = id
	fight.LastSpot = nil
	fight.Comb = nil
	fight.Handles = {}
	fight.MoveEnds = start + move.Duration / fight.Speed
	fight.OnDone = onDone
	fight.Cooldowns[id] = start + (move.Cooldown or 0) / fight.Speed
	fight.Say("Move", id, Workspace:GetServerTimeNow(), fight.Speed)

	local function later(time: number, callback: () -> ())
		table.insert(fight.Timeline, { Time = time, Run = callback })
	end
	-- Turning is allowed between blows, never during one
	fight.Track = {}
	local previous = start
	for _, event in move.Events do
		local land = start + event.At / fight.Speed
		local commit = math.max(land - Moves.lead(event) / fight.Speed, start + 0.02)
		if commit > previous then
			table.insert(fight.Track, { previous, commit })
		end
		previous = math.max(previous, land + 0.12)
		Moves.schedule(fight, event, start, later)
	end
	local first = move.Events[1]
	if move.Center then
		local time = math.min(first.At / fight.Speed * 0.7, 0.95)
		boss.Motion = { Kind = "Slide", From = boss.Position, To = fight.Ground(fight.Arena.Center), Start = start, Time = time }
	elseif move.Retreat then
		local back = fight.Clamp(boss.Position - Motion.forward(boss) * move.Retreat, boss.Radius)
		boss.Motion = { Kind = "Slide", From = boss.Position, To = fight.Ground(back), Start = start + 0.12, Time = 0.45 }
	end
end

local function chooseMove(fight: any, gap: number): string?
	local phase = fight.Config.Phases[fight.Phase]
	local now = os.clock()
	local options, total = {}, 0
	for id, weight in phase.Moves do
		local move = fight.Config.Moves[id]
		if gap >= (move.Min or 0) and gap <= (move.Max or math.huge) and now >= (fight.Cooldowns[id] or 0) then
			-- Rarely the same thing twice in a row
			local value = if id == fight.LastMove then weight * 0.15 else weight
			table.insert(options, { id, value })
			total += value
		end
	end
	local pick = random:NextNumber() * total
	for _, option in options do
		pick -= option[2]
		if pick <= 0 then
			return option[1]
		end
	end
	return nil
end

function enterPhase(fight: any, index: number)
	local boss = fight.Boss
	local phase = fight.Config.Phases[index]
	interrupt(fight)
	fight.Phase = index
	fight.Speed = phase.Speed or 1
	boss.Invulnerable = true
	boss.Staggering = false
	fight.StaggerUntil = 0
	boss.Poise = boss.MaxPoise
	boss.Taken = phase.DamageTaken or 1
	boss.Root:SetAttribute("Phase", index)
	boss.Root:SetAttribute("Staggered", nil)
	fight.Say("Phase", index, phase.Name, phase.Line)
	runMove(fight, phase.Enter, function()
		boss.Invulnerable = false
	end)
end

--------------------------------------------------------------------------------
-- STARTING, ENDING
--------------------------------------------------------------------------------
local function begin(fight: any)
	fight.State = "Intro"
	fight.Phase = 1
	fight.Speed = 1
	fight.Joined = {}
	fight.Hits = {}
	fight.Cooldowns = {}
	fight.Handles = {}
	fight.Timeline = {}
	fight.Track = {}
	fight.Skips = {}
	fight.Move = nil
	fight.LastMove = nil
	fight.StaggerUntil = 0
	fight.EmptySince = nil
	fight.Started = os.clock()
	spawnBoss(fight)
	setGate(fight, "Fight")
end

local function join(fight: any, player: Player)
	local state = Services.CombatService.living(player)
	if not state or fight.Participants[player] or count(fight.Participants) >= BossConfig.MaxParticipants then
		return
	end
	if fight.State == "Idle" then
		begin(fight)
		local data = Services.PlayerData.data(player)
		local known = data and (data.Unlocks.Bosses[fight.Id] or 0) > 0
		local seconds = if known then 2.8 else BossConfig.IntroTime
		fight.IntroEnds = os.clock() + seconds
		fight.IntroLength = seconds
	elseif fight.State ~= "Intro" and fight.State ~= "Fighting" then
		return
	end
	fight.Participants[player] = true
	if not fight.Joined[player] then
		fight.Joined[player] = true
		fight.Hits[player] = state.Hits
		rescale(fight)
	end
	player:SetAttribute("BossFight", fight.Id)
	if fight.State == "Intro" then
		Net.fire(player, "BossEvent", fight.Id, "Intro", fight.Boss.Id, fight.IntroEnds - os.clock(), fight.IntroLength)
	else
		Net.fire(player, "BossEvent", fight.Id, "Join", fight.Boss.Id)
	end
end

local function reset(fight: any)
	cleanup(fight)
	fight.Say("Reset")
	if fight.Boss then
		fight.Boss.Alive = false
		Targets.remove(fight.Boss)
		fight.Boss.Root:Destroy()
		fight.Boss = nil
	end
	for player in fight.Participants do
		leave(fight, player)
	end
	fight.State = "Idle"
	setGate(fight, "Closed")
end

local function reward(fight: any, player: Player, flawless: boolean, party: boolean)
	local config = fight.Config
	local data = Services.PlayerData.data(player)
	if not data then
		return
	end
	Services.LootService.boss(player, fight.Id, fight.Boss.Position)
	Services.PlayerData.add(player, "Unlocks.Bosses." .. fight.Id, 1)
	Services.ProgressionService.unlockTitle(player, config.TitleUnlock)
	-- The first king wakes the power of the player's own school, the others lend theirs
	if fight.Id == "Aldric" then
		Services.ProgressionService.unlockForm(player, FormConfig.forSchool(data.School))
	end
	for id, form in FormConfig.Forms do
		if form.Source == fight.Id then
			Services.ProgressionService.unlockForm(player, id)
		end
	end
	EventBus.BossDefeated:Fire(player, fight.Id, { Flawless = flawless, Party = party })
end

function finish(fight: any)
	local boss = fight.Boss
	fight.State = "Dying"
	cleanup(fight)
	Targets.remove(boss)
	boss.Root:SetAttribute("Health", 0)
	boss.Root:SetAttribute("Dead", true)
	fight.Say("Defeat", boss.Position)
	local winners = {}
	local present = count(fight.Participants)
	for player in fight.Joined do
		if player.Parent and (fight.Participants[player] or (boss.Contributors[player] or 0) > boss.MaxHealth * 0.03) then
			local state = Services.CombatService.state(player)
			table.insert(winners, { player, state ~= nil and state.Alive and state.Hits == fight.Hits[player] })
			Services.CombatService.invulnerable(player, 5)
		end
	end
	fight.RestUntil = os.clock() + BossConfig.RespawnDelay
	task.delay(2.4, function()
		for _, winner in winners do
			if winner[1].Parent then
				reward(fight, winner[1], winner[2], present > 1)
			end
		end
	end)
	task.delay(6.5, function()
		boss.Root:Destroy()
		fight.Boss = nil
		for player in fight.Participants do
			fight.Lingering[player] = true
			leave(fight, player)
		end
		fight.State = "Resting"
		setGate(fight, "Open")
	end)
end

--------------------------------------------------------------------------------
-- STEPPING
--------------------------------------------------------------------------------
local function chooseTarget(fight: any, now: number)
	local current = fight.TargetNow
	if current and Services.CombatService.rootOf(current) and fight.Participants[current] and now < fight.TargetUntil then
		return
	end
	local players = living(fight)
	fight.TargetUntil = now + 5 + random:NextNumber() * 4
	if #players == 0 then
		fight.TargetNow = nil
		return
	end
	-- Mostly whoever has hurt it most, sometimes anyone
	local best, most = players[random:NextInteger(1, #players)], -1
	if random:NextNumber() < 0.6 then
		for _, player in players do
			local dealt = fight.Boss.Contributors[player] or 0
			if dealt > most then
				best, most = player, dealt
			end
		end
	end
	fight.TargetNow = best
end

local function stepMotion(fight: any, boss: any, now: number)
	local motion = boss.Motion
	if now < motion.Start then
		return
	end
	local alpha = math.clamp((now - motion.Start) / math.max(motion.Time, 0.01), 0, 1)
	local eased = if motion.Kind == "Slide" then 1 - (1 - alpha) ^ 2 else alpha
	local position = motion.From:Lerp(motion.To, eased)
	if motion.Kind == "Charge" then
		local event = motion.Event
		local direction = flat(motion.To - motion.From)
		direction = if direction.Magnitude > 0.1 then direction.Unit else Motion.forward(boss)
		for _, player in living(fight) do
			local root = Services.CombatService.rootOf(player)
			if root and not motion.Struck[player] then
				local offset = flat(root.Position - position)
				local along = offset:Dot(direction)
				local side = (offset - direction * along).Magnitude
				if side <= event.Width / 2 + 1.4 and math.abs(along) <= boss.Radius + 4 and math.abs(root.Position.Y - position.Y) < 12 then
					motion.Struck[player] = true
					Services.CombatService.hurt(player, {
						Attack = boss.Attack,
						Multiplier = event.Damage,
						Level = boss.Level,
						Source = boss,
						From = position - direction * 5,
						Knockback = event.Knockback,
						Shake = event.Shake,
					})
				end
			end
		end
	end
	Motion.place(boss, position)
	if alpha >= 1 then
		boss.Motion = nil
	end
end

local function stepFight(fight: any, dt: number, now: number)
	local boss = fight.Boss
	if not boss or not boss.Alive then
		return
	end
	-- Anyone left?
	if #living(fight) == 0 then
		fight.EmptySince = fight.EmptySince or now
		if now - fight.EmptySince > 4 then
			reset(fight)
			return
		end
	else
		fight.EmptySince = nil
	end
	if fight.State == "Intro" then
		if now >= fight.IntroEnds then
			fight.State = "Fighting"
			boss.Invulnerable = false
			fight.NextMove = now + 0.7
			fight.Say("Start")
		end
		return
	end

	-- Things that are due. Callbacks may add entries or clear the list.
	local timeline = fight.Timeline
	local index = 1
	while index <= #timeline do
		local entry = timeline[index]
		if now >= entry.Time then
			table.remove(timeline, index)
			entry.Run()
			if fight.Timeline ~= timeline or not boss.Alive then
				return
			end
		else
			index += 1
		end
	end

	if boss.Staggering then
		if now >= fight.StaggerUntil then
			boss.Staggering = false
			boss.Root:SetAttribute("Staggered", nil)
			fight.NextMove = now + 0.5
		end
		return
	end

	chooseTarget(fight, now)
	local root = fight.Target()
	if boss.Motion then
		stepMotion(fight, boss, now)
	end
	if fight.Move then
		for _, window in fight.Track do
			if now >= window[1] and now < window[2] and root and not boss.Motion then
				Motion.face(boss, root.Position - boss.Position, dt, 5.5)
			end
		end
		if now >= fight.MoveEnds then
			fight.Move = nil
			fight.NextMove = now + fight.Config.Phases[fight.Phase].Pause * (0.75 + random:NextNumber() * 0.5)
			local done = fight.OnDone
			fight.OnDone = nil
			if done then
				done()
			end
		end
		return
	end
	if not root then
		return
	end
	local offset = flat(root.Position - boss.Position)
	-- Never negative: standing inside a giant is no place to hide from it
	local gap = math.max(offset.Magnitude - boss.Radius, 0)
	if now >= fight.NextMove then
		local id = chooseMove(fight, gap)
		if id then
			runMove(fight, id)
			return
		end
	end
	-- Between moves: close in, but leave room to breathe
	if not boss.Config.Fixed then
		Motion.face(boss, offset, dt, 4)
		if gap > 9 then
			local speed = boss.Config.Speed * fight.Speed * Services.CombatService.speedFactor(boss)
			Motion.walk(boss, offset.Unit, speed * math.clamp((gap - 7) / 8, 0.35, 1), dt)
			boss.Position = fight.Clamp(boss.Position, boss.Radius)
		end
	else
		Motion.face(boss, offset, dt, 1.2)
	end
end

local scan = 0
local function step(dt: number)
	local now = os.clock()
	scan += dt
	local check = scan >= 0.25
	if check then
		scan = 0
	end
	for _, fight in fights do
		if check then
			for _, player in Players:GetPlayers() do
				local root = Services.CombatService.rootOf(player)
				local inside = false
				if root then
					local distance = Shapes.distance(root.Position, fight.Arena.Center)
					local height = root.Position.Y - fight.Arena.Center.Y
					inside = distance < fight.Arena.Radius - 3 and height > -8 and height < 34
					if distance > fight.Arena.Radius + 8 then
						fight.Lingering[player] = nil
						if fight.Participants[player] and distance > fight.Arena.Radius + 40 then
							leave(fight, player)
						end
					end
				end
				if inside and not fight.Participants[player] and not fight.Lingering[player] and fight.State ~= "Resting" then
					join(fight, player)
				elseif not root and fight.Participants[player] and not Services.CombatService.living(player) then
					leave(fight, player)
				end
			end
			if fight.State == "Resting" and now >= fight.RestUntil and next(fight.Lingering) == nil then
				fight.State = "Idle"
				setGate(fight, "Closed")
			end
		end
		if fight.State == "Intro" or fight.State == "Fighting" then
			stepFight(fight, dt, now)
			local boss = fight.Boss
			if boss and boss.Moved then
				boss.Moved = false
				boss.Root.CFrame = CFrame.new(boss.Position) * CFrame.Angles(0, boss.Yaw, 0)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- SETUP
--------------------------------------------------------------------------------
local function createFight(id: string): any
	local arena = WorldLayout.Arenas[id]
	local fight: any = {
		Id = id,
		Config = BossConfig.get(id),
		Arena = arena,
		State = "Idle",
		Participants = {},
		Joined = {},
		Lingering = {},
		Hits = {},
		Summons = {},
		Hands = {},
		Timeline = {},
		Handles = {},
		TargetUntil = 0,
		RestUntil = 0,
	}
	function fight.Say(kind: string, ...: any)
		Net.fireNear(arena.Center, SIGHT, "BossEvent", nil, id, kind, ...)
	end
	function fight.Clamp(position: Vector3, margin: number): Vector3
		local offset = flat(position - arena.Center)
		local limit = arena.Radius - margin
		if offset.Magnitude > limit then
			offset = offset.Unit * limit
		end
		return Vector3.new(arena.Center.X + offset.X, position.Y, arena.Center.Z + offset.Z)
	end
	function fight.Ground(position: Vector3): Vector3
		return Motion.floor(Vector3.new(position.X, arena.Center.Y, position.Z), 12, 40) or Vector3.new(position.X, arena.Center.Y, position.Z)
	end
	function fight.Roots(): { BasePart }
		local roots = {}
		for _, player in living(fight) do
			local root = Services.CombatService.rootOf(player)
			if root then
				table.insert(roots, root)
			end
		end
		return roots
	end
	function fight.Target(): BasePart?
		return fight.TargetNow and Services.CombatService.rootOf(fight.TargetNow)
	end
	function fight.TargetPlayer(index: number): Player?
		local players = living(fight)
		return players[(index - 1) % math.max(#players, 1) + 1]
	end
	-- After a slam the hand stays down for a moment and can be attacked
	function fight.OfferHand(side: string, spot: Vector3)
		local boss = fight.Boss
		if not boss or not boss.Alive then
			return
		end
		local previous = fight.Hands[side]
		if previous then
			Targets.remove(previous)
			previous.Root:Destroy()
		end
		local root = boss.Root:Clone()
		root.Name = boss.Id .. string.sub(side, 1, 1)
		root:SetAttribute("Boss", nil)
		root:SetAttribute("Limb", side)
		root:SetAttribute("Radius", 6)
		root:SetAttribute("Height", 7)
		root.CFrame = CFrame.new(spot)
		root.Parent = folder
		local hand = Targets.limb(boss, { Id = root.Name, Root = root, Radius = 6, Height = 7, Position = spot })
		fight.Hands[side] = hand
		task.delay(HAND_SECONDS, function()
			if fight.Hands[side] == hand then
				fight.Hands[side] = nil
				Targets.remove(hand)
				root:Destroy()
			end
		end)
	end
	return fight
end

-- The fog wall in front of an arena. Clients draw the fog; the server owns the way in.
local function buildGate(fight: any)
	local arena = fight.Arena
	local parent = Workspace.InteractiveObjects
	local ground = Motion.floor(arena.Gate, 10, 40) or arena.Gate
	local gate = Instance.new("Part")
	gate.Name = "BossGate_" .. fight.Id
	gate.Size = Vector3.new(arena.GateWidth, arena.GateHeight, 2)
	gate.CFrame = CFrame.lookAt(ground, ground + arena.ExitFacing) * CFrame.new(0, arena.GateHeight / 2 - 1, 0)
	gate.Transparency = 1
	gate.Anchored = true
	gate.CastShadow = false
	gate:SetAttribute("Kind", "BossGate")
	gate:SetAttribute("Boss", fight.Id)
	gate:SetAttribute("State", "Closed")
	gate:AddTag("BossGate")
	local handle = Instance.new("Part")
	handle.Name = "Root"
	handle.Size = Vector3.new(6, 6, 2)
	handle.CFrame = CFrame.new(ground + arena.ExitFacing * 3.5 + Vector3.new(0, 4, 0))
	handle.Transparency = 1
	handle.Anchored = true
	handle.CanCollide = false
	handle.CastShadow = false
	handle.Parent = gate
	local Props = require(ServerScriptService.WorldService.Kits.Props)
	local prompt = Props.prompt(handle, "Enter", `{fight.Config.Name}, {fight.Config.Title}`, { Hold = 0.4, Distance = 15 })
	prompt.Triggered:Connect(function(player: Player)
		local root = Services.CombatService.rootOf(player)
		if not root or Shapes.distance(root.Position, ground) > 26 then
			return
		end
		if fight.State == "Dying" or fight.State == "Resting" then
			return
		end
		-- Just inside the ring, looking at its centre
		local inward = flat(arena.Center - ground)
		local inside = ground + inward.Unit * math.max(9, inward.Magnitude - arena.Radius + 8)
		inside = (Motion.floor(inside, 10, 40) or inside) + Vector3.new(0, 3.2, 0)
		Services.WorldService.moveCharacter(player, CFrame.lookAt(inside, inside + inward))
		fight.Lingering[player] = nil
		join(fight, player)
	end)
	fight.Gate = gate
	fight.Prompt = prompt
	gate.Parent = parent
end

function BossService.inFight(player: Player): boolean
	for _, fight in fights do
		if fight.Participants[player] then
			return true
		end
	end
	return false
end

function BossService.Init()
	for _, id in BossConfig.Order do
		fights[id] = createFight(id)
	end
	EventBus.Died:Connect(function(player)
		for _, fight in fights do
			leave(fight, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, fight in fights do
			fight.Participants[player] = nil
			fight.Lingering[player] = nil
			fight.Joined[player] = nil
		end
	end)
end

-- Called by WorldService once there is ground to stand on.
function BossService.build(regions: { [string]: boolean })
	for _, fight in fights do
		if regions[fight.Config.Region] and not fight.Gate then
			buildGate(fight)
		end
	end
end

function BossService.Start()
	Net.on("SkipCinematic", function(player: Player)
		for _, fight in fights do
			if fight.State == "Intro" and fight.Participants[player] then
				fight.Skips[player] = true
				local waiting = false
				for participant in fight.Participants do
					waiting = waiting or not fight.Skips[participant]
				end
				if not waiting then
					fight.IntroEnds = math.min(fight.IntroEnds, os.clock() + 0.4)
					fight.Say("IntroEnd")
				end
			end
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return BossService
