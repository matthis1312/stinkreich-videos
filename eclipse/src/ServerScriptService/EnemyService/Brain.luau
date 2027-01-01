--!nonstrict
--[[
	Brain
	What an enemy does with its time. States:

		Idle     wanders around its camp
		Alert    noticed someone; a short beat players can read
		Chase    closes in, circles or keeps its distance, waiting for a turn to attack
		Attack   winds up, strikes, recovers (timing comes from EnemyConfig)
		Stagger  poise broken; helpless and taking extra damage
		Return   lost interest; walks home and recovers

	Only a few enemies may attack the same player at once. The others circle, which keeps
	groups readable and fair.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Motion = require(script.Parent.Motion)
local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)

local Brain = {}

local MELEE_TOKENS = 2
local RANGED_TOKENS = 2
local SIGHT = 260

local random = Random.new()

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function announce(enemy: any, action: string, ...: any)
	Net.fireNear(enemy.Position, SIGHT, "EnemyAction", nil, enemy.Id, action, ...)
end
Brain.announce = announce

local function setState(enemy: any, state: string, seconds: number?)
	enemy.State = state
	enemy.StateUntil = if seconds then os.clock() + seconds else math.huge
end
Brain.setState = setState

-- Ends whatever the enemy was doing; scheduled parts of an attack check the token.
function Brain.interrupt(enemy: any)
	enemy.Token += 1
	enemy.Motion = nil
	if enemy.Telegraph then
		enemy.Telegraph.Cancel()
		enemy.Telegraph = nil
	end
end

function Brain.stagger(enemy: any)
	local seconds = if enemy.Config.Elite then 2.4 else 1.5
	Brain.interrupt(enemy)
	enemy.Staggering = true
	setState(enemy, "Stagger", seconds)
	announce(enemy, "Stagger", seconds)
	local token = enemy.Token
	task.delay(seconds, function()
		if enemy.Alive and enemy.Token == token then
			enemy.Staggering = false
			setState(enemy, "Chase")
			enemy.NextAttack = os.clock() + 0.3
		end
	end)
end

function Brain.alert(enemy: any, player: Player)
	if enemy.State == "Idle" or enemy.State == "Return" then
		enemy.Target = player
		enemy.Leashed = 0
		setState(enemy, "Alert", 0.45 + random:NextNumber() * 0.2)
		announce(enemy, "Alert")
		-- Friends notice as well, a moment later
		if enemy.Camp then
			for _, ally in enemy.Camp.Alive do
				if ally ~= enemy and ally.State == "Idle" and (ally.Position - enemy.Position).Magnitude < 34 then
					task.delay(0.15 + random:NextNumber() * 0.4, function()
						if ally.Alive and ally.State == "Idle" then
							Brain.alert(ally, player)
						end
					end)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- ATTACKING
--------------------------------------------------------------------------------
-- Camps keep out of boss fights; only what the boss itself called may join in.
local function offLimits(enemy: any, player: Player): boolean
	return enemy.Owner == nil and Services.BossService.inFight(player)
end

local function targetRoot(enemy: any): BasePart?
	local player = enemy.Target
	return if player and not offLimits(enemy, player) then Services.CombatService.rootOf(player) else nil
end

local function muzzle(enemy: any): Vector3
	return enemy.Position + Vector3.new(0, enemy.Height * 0.62 + (enemy.Config.Hover or 0), 0) + Motion.forward(enemy) * (enemy.Radius + 0.6)
end

local function fireProjectiles(enemy: any, attack: any, aim: Vector3)
	local Hazards = Services.CombatService.Hazards
	local from = muzzle(enemy)
	local direction = aim - from
	direction = if direction.Magnitude > 0.5 then direction.Unit else Motion.forward(enemy)
	local count = attack.Count or 1
	local volley = {} -- shared by all of them: one volley wounds a player once
	for index = 1, count do
		local angle = if count > 1 then ((index - 1) / (count - 1) - 0.5) * attack.Spread else 0
		local turned = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(direction)
		Hazards.projectile(enemy, {
			Position = from,
			Direction = turned,
			Speed = attack.Speed,
			Radius = attack.Radius,
			Range = attack.Range,
			Style = attack.Style,
			Homing = attack.Homing,
			Target = enemy.Target,
			Damage = attack.Damage,
			Volley = volley,
			Arcing = attack.Arcing,
			TargetPosition = if attack.Arcing then aim - Vector3.new(0, 3, 0) else nil,
		})
	end
end

local function strike(enemy: any, attack: any, spot: Vector3)
	local Hazards = Services.CombatService.Hazards
	local direction = Motion.forward(enemy)
	local shape = attack.Shape :: string
	local fromBody = shape == "Arc" or shape == "Line"
	if shape == "Projectile" then
		local root = targetRoot(enemy)
		local aim = if root then root.Position + root.AssemblyLinearVelocity * 0.16 else enemy.Position + direction * 30
		fireProjectiles(enemy, attack, aim)
	elseif not attack.Telegraph or shape == "Leap" then
		Hazards.strike(enemy, {
			Shape = if shape == "Leap" then "Circle" else shape,
			Position = if fromBody then enemy.Position else spot,
			Direction = direction,
			Reach = attack.Reach,
			Arc = attack.Arc,
			Radius = attack.Radius,
			Length = attack.Length,
			Width = attack.Width,
			Damage = attack.Damage,
			Knockback = attack.Knockback,
			Shake = attack.Shake,
		})
	end
end

local function beginAttack(enemy: any, attack: any)
	local combat = Services.CombatService
	enemy.Token += 1
	local token = enemy.Token
	local clock = os.clock()
	enemy.Attack_ = attack
	enemy.Cooldowns[attack.Id] = clock + attack.Cooldown + attack.Windup
	setState(enemy, "Attack")
	-- Facing follows the target early on, then commits: that is the moment to dodge
	local commit = attack.Windup * (if attack.Telegraph then 0.32 else 0.58)
	enemy.TrackUntil = clock + commit
	announce(enemy, "Attack", attack.Id, Workspace:GetServerTimeNow(), enemy.Yaw)

	local function current(): boolean
		return enemy.Alive and enemy.Token == token
	end

	task.delay(commit, function()
		if not current() then
			return
		end
		local root = targetRoot(enemy)
		local direction = Motion.forward(enemy)
		local aim = if root then Motion.floor(root.Position, 2, 30) or root.Position - Vector3.new(0, 3, 0) else enemy.Position + direction * 10
		local spot = enemy.Position
		if attack.Shape == "Circle" then
			spot = if attack.Aim == "Target" then aim else enemy.Position + direction * (attack.Forward or 0)
		elseif attack.Shape == "Leap" then
			local offset = flat(aim - enemy.Position)
			local limit = math.min(offset.Magnitude, attack.Max + 4)
			spot = Motion.reach(enemy, enemy.Position + (if offset.Magnitude > 0.1 then offset.Unit else direction) * limit)
		end
		enemy.Spot = spot
		if attack.Telegraph then
			local spec = {
				Shape = if attack.Shape == "Leap" then "Circle" else attack.Shape,
				Position = if attack.Shape == "Line" then enemy.Position else spot,
				Direction = direction,
				Radius = attack.Radius,
				Reach = attack.Reach,
				Arc = attack.Arc,
				Length = attack.Length,
				Width = attack.Width,
				Lead = attack.Windup - commit,
				Damage = attack.Damage,
				Knockback = attack.Knockback,
				Shake = attack.Shake,
				Style = attack.Style,
			}
			if attack.Shape == "Leap" or attack.Travel == true then
				-- The marking is only a warning here; the body itself does the hitting
				enemy.Telegraph = combat.Hazards.telegraph({ Alive = false, Root = enemy.Root }, spec)
			else
				enemy.Telegraph = combat.Hazards.telegraph(enemy, spec)
			end
		end
		if attack.Shape == "Leap" then
			local wait = math.max(attack.Windup - attack.Travel - commit, 0)
			task.delay(wait, function()
				if current() then
					enemy.Motion = { Kind = "Leap", From = enemy.Position, To = spot, Start = os.clock(), Time = attack.Travel }
					announce(enemy, "Leap", enemy.Position, spot, Workspace:GetServerTimeNow(), attack.Travel)
				end
			end)
		elseif attack.Lunge and attack.Lunge > 0 then
			task.delay(math.max(attack.Windup - commit - 0.2, 0), function()
				if current() then
					local gap = if root and root.Parent then math.max(flat(root.Position - enemy.Position).Magnitude - enemy.Radius - 2.2, 0) else attack.Lunge
					local to = Motion.reach(enemy, enemy.Position + Motion.forward(enemy) * math.min(attack.Lunge, gap))
					enemy.Motion = { Kind = "Slide", From = enemy.Position, To = to, Start = os.clock(), Time = 0.2 }
				end
			end)
		end
	end)

	task.delay(attack.Windup, function()
		if not current() then
			return
		end
		enemy.Telegraph = nil
		if attack.Travel == true then
			-- A charge: hits whoever the body passes through
			local to = Motion.reach(enemy, enemy.Position + Motion.forward(enemy) * attack.Length)
			local time = math.max((to - enemy.Position).Magnitude / 58, 0.2)
			enemy.Motion = { Kind = "Charge", From = enemy.Position, To = to, Start = os.clock(), Time = time, Attack = attack, Struck = {} }
			announce(enemy, "Dash", enemy.Position, to, Workspace:GetServerTimeNow(), time)
		else
			strike(enemy, attack, enemy.Spot or enemy.Position)
		end
	end)
	task.delay(attack.Windup + attack.Recover, function()
		if current() then
			setState(enemy, "Chase")
			local patience = if enemy.Config.Elite then 0.35 else 0.7
			enemy.NextAttack = os.clock() + 0.2 + random:NextNumber() * patience
		end
	end)
end

local function chooseAttack(enemy: any, distance: number, root: BasePart): any
	local now = os.clock()
	local options, total = {}, 0
	for _, attack in enemy.Config.Attacks do
		if distance >= attack.Min and distance <= attack.Max and now >= (enemy.Cooldowns[attack.Id] or 0) then
			if attack.Shape ~= "Projectile" or Services.CombatService.visible(muzzle(enemy), root.Position) then
				table.insert(options, attack)
				total += attack.Weight
			end
		end
	end
	local pick = random:NextNumber() * total
	for _, attack in options do
		pick -= attack.Weight
		if pick <= 0 then
			return attack
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- STEPPING
--------------------------------------------------------------------------------
local function stepMotion(enemy: any)
	local motion = enemy.Motion
	local alpha = math.clamp((os.clock() - motion.Start) / motion.Time, 0, 1)
	local position = motion.From:Lerp(motion.To, alpha)
	if motion.Kind == "Charge" then
		local direction = Motion.forward(enemy)
		for _, player in Services.WorldService.playersNear(position, 30) do
			local root = Services.CombatService.rootOf(player)
			if root and not motion.Struck[player] then
				local offset = root.Position - position
				if flat(offset).Magnitude <= motion.Attack.Width / 2 + 2.4 and math.abs(offset.Y) < 9 then
					motion.Struck[player] = true
					Services.CombatService.hurt(player, {
						Attack = enemy.Attack,
						Multiplier = motion.Attack.Damage,
						Level = enemy.Level,
						Source = enemy,
						From = position - direction * 4,
						Knockback = 34,
						Shake = 0.4,
					})
				end
			end
		end
	end
	Motion.place(enemy, position)
	if alpha >= 1 then
		enemy.Motion = nil
	end
end

local function comeHome(enemy: any)
	Brain.interrupt(enemy)
	enemy.Target = nil
	enemy.Contributors = {}
	setState(enemy, "Return", 9)
end
Brain.comeHome = comeHome

local function chase(enemy: any, dt: number, tokens: any)
	local config = enemy.Config
	local combat = Services.CombatService
	local root = targetRoot(enemy)
	local now = os.clock()
	if not root or Services.WorldService.isSafe(root.Position) then
		-- Someone else around?
		local other = enemy.Owner == nil and Brain.findTarget(enemy, config.Detect)
		if other then
			enemy.Target = other
		else
			comeHome(enemy)
		end
		return
	end
	local offset = root.Position - enemy.Position
	local flatOffset = flat(offset)
	local distance = flatOffset.Magnitude
	local far = (enemy.Position - enemy.Home).Magnitude > config.Leash
	if enemy.Owner == nil and (far or distance > config.Detect * 1.9 or math.abs(offset.Y) > 45) then
		enemy.Leashed += dt
		if enemy.Leashed > 1.2 then
			comeHome(enemy)
			return
		end
	else
		enemy.Leashed = 0
	end
	local direction = if distance > 0.1 then flatOffset / distance else Motion.forward(enemy)
	-- Never negative: standing inside a body is no place to hide from it
	local gap = math.max(distance - enemy.Radius, 0)

	-- My turn?
	local ranged = config.Keep ~= nil
	local slot = tokens[enemy.Target]
	if not slot then
		slot = { Melee = 0, Ranged = 0 }
		tokens[enemy.Target] = slot
	end
	local free = if ranged then slot.Ranged < RANGED_TOKENS else slot.Melee < MELEE_TOKENS
	if now >= enemy.NextAttack and (free or config.Elite) and math.abs(offset.Y) < 14 + enemy.Height then
		local attack = chooseAttack(enemy, gap, root)
		if attack then
			if ranged then
				slot.Ranged += 1
			else
				slot.Melee += 1
			end
			beginAttack(enemy, attack)
			return
		end
	end

	if config.Blink and now >= enemy.NextBlink and distance < 44 then
		enemy.NextBlink = now + config.Blink * (0.8 + random:NextNumber() * 0.5)
		local side = if random:NextNumber() < 0.5 then 1 else -1
		local away = if ranged and distance < 20 then -14 else 0
		local goal = enemy.Position + Vector3.new(-direction.Z, 0, direction.X) * side * (9 + random:NextNumber() * 6) + direction * away
		local to = Motion.reach(enemy, goal)
		if (to - enemy.Position).Magnitude > 5 then
			announce(enemy, "Blink", enemy.Position, to)
			Motion.place(enemy, to)
			return
		end
	end

	-- Otherwise find a good place to wait
	local speed = config.Speed * combat.speedFactor(enemy)
	local wanted
	if ranged then
		if distance < config.Keep * 0.55 then
			wanted = -direction
		elseif distance > config.Keep * 1.25 or not combat.visible(muzzle(enemy), root.Position) then
			wanted = direction
		else
			wanted = Vector3.new(-direction.Z, 0, direction.X) * enemy.Side * 0.6
			speed *= 0.55
		end
	else
		local ring = if free then enemy.Radius + 3.4 else (config.Circle or 11) + enemy.Radius
		if distance > ring + 3 then
			wanted = direction
		elseif distance < enemy.Radius * 0.8 then
			wanted = if distance > 0.1 then -direction else Motion.forward(enemy)
		elseif distance < ring - 2.5 and not free then
			wanted = -direction
			speed *= 0.6
		elseif not free then
			wanted = (Vector3.new(-direction.Z, 0, direction.X) * enemy.Side + direction * (distance - ring) * 0.15)
			wanted = wanted.Unit
			speed *= 0.5
		end
	end
	if now >= enemy.SideUntil then
		enemy.SideUntil = now + 1.5 + random:NextNumber() * 2.5
		enemy.Side = if random:NextNumber() < 0.5 then 1 else -1
	end
	if wanted then
		local moved = Motion.walk(enemy, wanted.Unit, speed, dt)
		if moved == 0 then
			enemy.Side = -enemy.Side
			enemy.Stuck += dt
			if enemy.Stuck > 4 and enemy.Owner == nil then
				comeHome(enemy)
				return
			end
		else
			enemy.Stuck = 0
		end
	end
	Motion.face(enemy, direction, dt)
end

-- Nearest visible player within `radius` who is not in a safe zone.
function Brain.findTarget(enemy: any, radius: number): Player?
	local best, bestDistance = nil, radius
	for _, player in Services.WorldService.playersNear(enemy.Position, radius) do
		local root = Services.CombatService.rootOf(player)
		if root and math.abs(root.Position.Y - enemy.Position.Y) < 26 and not Services.WorldService.isSafe(root.Position) and not offLimits(enemy, player) then
			local distance = (root.Position - enemy.Position).Magnitude
			if distance < bestDistance and Services.CombatService.visible(enemy.Position + Vector3.new(0, enemy.Height * 0.8, 0), root.Position) then
				best, bestDistance = player, distance
			end
		end
	end
	return best
end

function Brain.step(enemy: any, dt: number, tokens: any)
	local now = os.clock()
	local combat = Services.CombatService
	if enemy.Drag then
		local drag = enemy.Drag
		if now >= drag.Until or enemy.Config.Elite and now >= drag.Until - 0.2 then
			enemy.Drag = nil
		else
			local offset = flat(drag.To - enemy.Position)
			if offset.Magnitude > enemy.Radius + 2 then
				Motion.slide(enemy, offset.Unit * math.min(drag.Speed * (if enemy.Config.Elite then 0.4 else 1) * dt, offset.Magnitude))
			end
			return
		end
	end
	if enemy.Knock then
		local knock = enemy.Knock
		Motion.slide(enemy, knock * dt)
		knock *= math.max(1 - 7 * dt, 0)
		enemy.Knock = if knock.Magnitude > 1.5 then knock else nil
	end
	if combat.isStunned(enemy) then
		return
	end
	if enemy.Motion then
		stepMotion(enemy)
		return
	end

	local state = enemy.State
	if state == "Attack" then
		if now < enemy.TrackUntil then
			local root = targetRoot(enemy)
			if root then
				Motion.face(enemy, root.Position - enemy.Position, dt, 7)
			end
		end
	elseif state == "Chase" then
		chase(enemy, dt, tokens)
	elseif state == "Alert" then
		local root = targetRoot(enemy)
		if root then
			Motion.face(enemy, root.Position - enemy.Position, dt, 10)
		end
		if now >= enemy.StateUntil then
			setState(enemy, "Chase")
			enemy.NextAttack = now + 0.2 + random:NextNumber() * 0.5
		end
	elseif state == "Return" then
		local offset = flat(enemy.Home - enemy.Position)
		enemy.Health = math.min(enemy.Health + enemy.MaxHealth * 0.25 * dt, enemy.MaxHealth)
		enemy.PublishHealth(enemy)
		if offset.Magnitude < 3 then
			setState(enemy, "Idle")
			enemy.NextWander = now + 2
		elseif now >= enemy.StateUntil then
			-- Could not find the way: fade home
			announce(enemy, "Blink", enemy.Position, enemy.Home)
			Motion.place(enemy, enemy.Home)
			setState(enemy, "Idle")
		else
			Motion.walk(enemy, offset.Unit, enemy.Config.Speed * 1.3, dt)
			Motion.face(enemy, offset, dt)
		end
	elseif state == "Idle" then
		enemy.LookTimer -= dt
		if enemy.LookTimer <= 0 then
			enemy.LookTimer = 0.3
			local player = Brain.findTarget(enemy, enemy.Config.Detect)
			if player then
				Brain.alert(enemy, player)
				return
			end
		end
		if enemy.Wander then
			local offset = flat(enemy.Wander - enemy.Position)
			if offset.Magnitude < 2 or now > enemy.WanderUntil then
				enemy.Wander = nil
				enemy.NextWander = now + 2 + random:NextNumber() * 5
			elseif Motion.walk(enemy, offset.Unit, enemy.Config.Patrol, dt) == 0 then
				enemy.Wander = nil
				enemy.NextWander = now + 1
			else
				Motion.face(enemy, offset, dt, 4)
			end
		elseif now >= enemy.NextWander then
			local angle, distance = random:NextNumber() * math.pi * 2, 3 + random:NextNumber() * 9
			enemy.Wander = enemy.Home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			enemy.WanderUntil = now + 6
		end
	end
end

return Brain
