--!nonstrict
--[[
	EnemyService
	Camps, spawning, stepping and rewards. An enemy on the server is a table plus one small
	anchored part in Workspace.Enemies; clients build the visible body around that part.

	Camps exist only while somebody is near, so the number of live enemies depends on the
	number of players, not on the size of the world.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Brain = require(script.Brain)
local EnemyConfig = require(ReplicatedStorage.Configurations.EnemyConfig)
local EventBus = require(ServerScriptService.EventBus)
local Motion = require(script.Motion)
local Services = require(ServerScriptService.Services)
local Targets = require(ServerScriptService.CombatService.Targets)
local WorldClock = require(ReplicatedStorage.Shared.WorldClock)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local EnemyService = {}

local STEP = 1 / 15
local WAKE_DISTANCE = 230
local SLEEP_DISTANCE = 320
local REWARD_DISTANCE = 150

local random = Random.new()
local folder = Workspace:WaitForChild("Enemies")

local enemies: { [string]: any } = {}
local list: { any } = {}
local camps: { any } = {}
local nextId = 0

EnemyService.All = enemies

--------------------------------------------------------------------------------
-- LIFE
--------------------------------------------------------------------------------
local function publishHealth(enemy: any)
	enemy.Root:SetAttribute("Health", math.ceil(enemy.Health))
end

local function forget(enemy: any)
	enemies[enemy.Id] = nil
	Targets.remove(enemy)
	local index = table.find(list, enemy)
	if index then
		table.remove(list, index)
	end
	if enemy.Camp then
		local slot = table.find(enemy.Camp.Alive, enemy)
		if slot then
			table.remove(enemy.Camp.Alive, slot)
		end
	end
end

-- Everyone who helped, and party members who were close by.
local function rewarded(enemy: any): { Player }
	local result, seen = {}, {}
	local function add(player: Player)
		if not seen[player] and player.Parent then
			seen[player] = true
			local root = Services.CombatService.rootOf(player)
			if root and (root.Position - enemy.Position).Magnitude < REWARD_DISTANCE then
				table.insert(result, player)
			end
		end
	end
	for player, dealt in enemy.Contributors do
		if dealt >= enemy.MaxHealth * 0.04 then
			add(player)
			for _, member in Services.PartyService.members(player) do
				add(member)
			end
		end
	end
	return result
end

local function onKilled(enemy: any, killer: Player)
	Brain.interrupt(enemy)
	enemy.State = "Dead"
	enemy.Root:SetAttribute("Health", 0)
	enemy.Root:SetAttribute("Dead", true)
	local root = Services.CombatService.rootOf(killer)
	local direction = if root then enemy.Position - root.Position else Vector3.new(0, 0, 1)
	Brain.announce(enemy, "Death", direction)
	local umbra = WorldClock.isUmbra()
	for _, player in rewarded(enemy) do
		if not enemy.Owner then
			Services.LootService.enemy(player, enemy, umbra)
		end
		EventBus.EnemyKilled:Fire(player, {
			Id = enemy.Config.Id,
			Base = enemy.Config.Base,
			Family = enemy.Config.Family,
			Elite = enemy.Config.Elite == true,
			Level = enemy.Level,
			Region = enemy.Region,
			Umbra = umbra,
			Position = enemy.Position,
		})
	end
	if enemy.Camp then
		table.insert(enemy.Camp.Fallen, { Id = enemy.Config.Id, Time = os.clock() + enemy.Camp.Definition.Respawn })
	end
	forget(enemy)
	-- The part stays a moment so clients can finish the death animation around it
	task.delay(4, function()
		enemy.Root:Destroy()
	end)
end

local function onDamaged(enemy: any, player: Player, amount: number, info: any)
	publishHealth(enemy)
	enemy.Threat[player] = (enemy.Threat[player] or 0) + amount
	if enemy.State == "Idle" or enemy.State == "Return" then
		Brain.alert(enemy, player)
	elseif enemy.Target ~= player and enemy.State == "Chase" then
		-- Turn to whoever hurts most, but do not flip back and forth
		local current = enemy.Threat[enemy.Target] or 0
		if enemy.Threat[player] > current * 1.4 + enemy.MaxHealth * 0.05 then
			enemy.Target = player
		end
	end
	if info.Knockback and not enemy.Config.Elite then
		enemy.Knock = info.Knockback * (if info.Heavy then 1.6 else 1)
	end
	if info.Heavy and not enemy.Config.Elite and enemy.State == "Attack" and not enemy.Motion then
		Brain.interrupt(enemy)
		Brain.setState(enemy, "Chase")
		enemy.NextAttack = os.clock() + 0.6
		Brain.announce(enemy, "Flinch")
	end
end

--[[
	Creates an enemy. options: Camp, Region, Owner (boss that summoned it), Target
]]
function EnemyService.spawn(id: string, level: number, position: Vector3, options: any?): any
	local config = EnemyConfig.get(id)
	if not config then
		return nil
	end
	local settings = options or {}
	nextId += 1
	local umbra = if WorldClock.isUmbra() then 1.22 else 1
	local health = math.floor(EnemyConfig.healthAt(config.Health, level) * umbra)
	local now = os.clock()
	local root = Instance.new("Part")
	root.Name = "e" .. nextId
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	local enemy = {
		Id = root.Name,
		Kind = "Enemy",
		Name = config.Name,
		Config = config,
		Level = level,
		Region = settings.Region or WorldLayout.regionAt(position),
		Camp = settings.Camp,
		Owner = settings.Owner,
		Root = root,
		Position = position,
		Yaw = random:NextNumber() * math.pi * 2,
		Home = position,
		Radius = config.Radius,
		Height = config.Height,
		Health = health,
		MaxHealth = health,
		Defense = EnemyConfig.defenseAt(config.Defense, level),
		Attack = EnemyConfig.damageAt(config.Damage, level) * umbra,
		Poise = config.Poise * (1 + 0.05 * (level - 1)),
		MaxPoise = config.Poise * (1 + 0.05 * (level - 1)),
		Alive = true,
		Taken = 1,
		State = "Idle",
		StateUntil = math.huge,
		Token = 0,
		Cooldowns = {},
		Threat = {},
		NextAttack = now,
		NextWander = now + random:NextNumber() * 4,
		NextBlink = now + 3 + random:NextNumber() * 4,
		LookTimer = random:NextNumber() * 0.3,
		Leashed = 0,
		Stuck = 0,
		Side = if random:NextNumber() < 0.5 then 1 else -1,
		SideUntil = 0,
		TrackUntil = 0,
		Killed = onKilled,
		Damaged = onDamaged,
		Staggered = Brain.stagger,
		Interrupt = Brain.interrupt,
		PublishHealth = publishHealth,
	}
	root:SetAttribute("Enemy", id)
	root:SetAttribute("Level", level)
	root:SetAttribute("MaxHealth", health)
	root:SetAttribute("Health", health)
	if umbra > 1 then
		root:SetAttribute("Umbra", true)
	end
	root.CFrame = CFrame.new(position) * CFrame.Angles(0, enemy.Yaw, 0)
	enemies[enemy.Id] = enemy
	table.insert(list, enemy)
	Targets.add(enemy)
	root.Parent = folder
	if settings.Target then
		enemy.Target = settings.Target
		Brain.setState(enemy, "Alert", 0.8)
	end
	return enemy
end

-- Removes an enemy without rewards (camp went to sleep, boss fight ended).
function EnemyService.despawn(enemy: any)
	if enemy.Alive then
		enemy.Alive = false
		Brain.interrupt(enemy)
		forget(enemy)
		enemy.Root:Destroy()
	end
end

--------------------------------------------------------------------------------
-- CAMPS
--------------------------------------------------------------------------------
local function spawnPoint(camp: any): Vector3?
	local definition = camp.Definition
	for _ = 1, 8 do
		local angle = random:NextNumber() * math.pi * 2
		local distance = definition.Radius * math.sqrt(random:NextNumber())
		local point = definition.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
		local ground = Motion.floor(point, 14, 40)
		if ground and math.abs(ground.Y - definition.Position.Y) < 16 then
			return ground
		end
	end
	return Motion.floor(definition.Position, 14, 60)
end

local function populate(camp: any, id: string)
	local point = spawnPoint(camp)
	if point then
		local level = camp.Definition.Level + random:NextInteger(0, 1)
		local enemy = EnemyService.spawn(id, level, point, { Camp = camp })
		if enemy then
			table.insert(camp.Alive, enemy)
		end
	end
end

local function wake(camp: any)
	camp.Awake = true
	local now = os.clock()
	local waiting = {}
	for _, fallen in camp.Fallen do
		waiting[fallen.Id] = (waiting[fallen.Id] or 0) + (if now < fallen.Time then 1 else 0)
	end
	for index = #camp.Fallen, 1, -1 do
		if now >= camp.Fallen[index].Time then
			table.remove(camp.Fallen, index)
		end
	end
	for _, entry in camp.Definition.Enemies do
		for _ = 1, entry[2] - (waiting[entry[1]] or 0) do
			populate(camp, entry[1])
		end
	end
end

local function sleep(camp: any)
	camp.Awake = false
	for index = #camp.Alive, 1, -1 do
		EnemyService.despawn(camp.Alive[index])
	end
	camp.Alive = {}
end

local function nearestPlayer(position: Vector3): number
	local best = math.huge
	for _, player in Players:GetPlayers() do
		local root = Services.CombatService.rootOf(player)
		if root then
			best = math.min(best, (root.Position - position).Magnitude)
		end
	end
	return best
end

local function stepCamps()
	local now = os.clock()
	for _, camp in camps do
		local distance = nearestPlayer(camp.Definition.Position)
		if not camp.Awake then
			if distance < WAKE_DISTANCE then
				wake(camp)
			end
		elseif distance > SLEEP_DISTANCE then
			camp.Idle += 1
			if camp.Idle >= 6 then
				sleep(camp)
			end
		else
			camp.Idle = 0
			for index = #camp.Fallen, 1, -1 do
				local fallen = camp.Fallen[index]
				-- Nobody should see an enemy pop into existence next to them
				if now >= fallen.Time and distance > 55 then
					table.remove(camp.Fallen, index)
					populate(camp, fallen.Id)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- LOOP
--------------------------------------------------------------------------------
local accumulator, campTimer, tick = 0, 0, 0
local parts: { BasePart } = {}
local frames: { CFrame } = {}

local function step(dt: number)
	campTimer += dt
	if campTimer >= 0.5 then
		campTimer = 0
		stepCamps()
	end
	accumulator += dt
	if accumulator < STEP then
		return
	end
	local elapsed = math.min(accumulator, 0.2)
	accumulator = 0
	tick += 1

	-- Who is already being attacked by how many
	local tokens = {}
	for _, enemy in list do
		if enemy.State == "Attack" and enemy.Target then
			local slot = tokens[enemy.Target]
			if not slot then
				slot = { Melee = 0, Ranged = 0 }
				tokens[enemy.Target] = slot
			end
			if enemy.Config.Keep then
				slot.Ranged += 1
			else
				slot.Melee += 1
			end
		end
	end
	table.clear(parts)
	table.clear(frames)
	for index = #list, 1, -1 do
		local enemy = list[index]
		if enemy.Alive then
			local calm = enemy.State == "Idle"
			-- Calm enemies think every third step
			if not calm or (index + tick) % 3 == 0 then
				Brain.step(enemy, if calm then elapsed * 3 else elapsed, tokens)
				if enemy.Alive and not calm and enemy.State ~= "Attack" then
					Motion.separate(enemy, list, elapsed)
				end
			end
			if enemy.Moved and enemy.Alive then
				enemy.Moved = false
				table.insert(parts, enemy.Root)
				table.insert(frames, CFrame.new(enemy.Position) * CFrame.Angles(0, enemy.Yaw, 0))
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function EnemyService.Init()
	for _, definition in WorldContent.Camps do
		table.insert(camps, { Definition = definition, Awake = false, Alive = {}, Fallen = {}, Idle = 0 })
	end
end

function EnemyService.Start()
	RunService.Heartbeat:Connect(step)
end

return EnemyService
