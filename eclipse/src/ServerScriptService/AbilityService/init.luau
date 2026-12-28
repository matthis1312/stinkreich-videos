--!nonstrict
--[[
	AbilityService
	Checks and runs ability casts. What an ability does lives in Behaviours/<School>; this
	module makes sure the player knows it, can pay for it and is free to act, and gives the
	behaviours a small toolkit.

	A cast travels client -> server as (id, aim position, direction, target id). Everything
	else (damage, range, area, who is hit) is decided here.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local EventBus = require(ServerScriptService.EventBus)
local Log = require(ReplicatedStorage.Modules.Log).scope("Ability")
local Net = require(ReplicatedStorage.Modules.Net)
local Passives = require(ServerScriptService.CombatService.Passives)
local Services = require(ServerScriptService.Services)
local Shapes = require(ServerScriptService.CombatService.Shapes)
local Targets = require(ServerScriptService.CombatService.Targets)

local AbilityService = {}

local SIGHT = 280
local behaviours: { [string]: (any) -> () } = {}
AbilityService.Behaviours = behaviours

--------------------------------------------------------------------------------
-- TOOLKIT
--------------------------------------------------------------------------------
local Kit = {}
AbilityService.Kit = Kit

-- Shows an effect that belongs to a running cast (a falling star, a phantom's blow).
function Kit.effect(cast: any, name: string, position: Vector3, extra: any?)
	Net.fireNear(position, SIGHT, "AbilityCast", nil, { Effect = name, Caster = cast.Player, Position = position, Extra = extra })
end

function Kit.hit(cast: any, target: any, scale: number?, extra: any?): number
	local spec = {
		Multiplier = cast.Damage * (scale or 1),
		Source = "Ability",
		Stagger = cast.Config.Stagger,
		Heavy = cast.Config.Stagger >= 24,
	}
	if extra then
		for key, value in extra do
			spec[key] = value
		end
	end
	return (Services.CombatService.damage(cast.Player, target, spec))
end

-- Pushes away from a point; bosses stand their ground.
function Kit.push(target: any, from: Vector3, strength: number): Vector3
	local away = target.Root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	return (if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)) * strength
end

function Kit.blast(cast: any, position: Vector3, radius: number, scale: number?, extra: any?, each: ((any) -> ())?): number
	local count = 0
	for _, target in Targets.inRadius(position, radius) do
		count += 1
		local spec = if extra then table.clone(extra) else {}
		if spec.Push then
			spec.Knockback = Kit.push(target, position, spec.Push)
			spec.Push = nil
		end
		Kit.hit(cast, target, scale, spec)
		if each and target.Alive then
			each(target)
		end
	end
	return count
end

-- Drags enemies toward a point for a while.
function Kit.pull(position: Vector3, radius: number, seconds: number, speed: number)
	for _, target in Targets.inRadius(position, radius) do
		if target.Kind == "Enemy" then
			target.Drag = { To = position, Until = os.clock() + seconds, Speed = speed }
		end
	end
end

--[[
	Moves a hit area along a line and calls onHit once per target it touches.
	Return false from onHit to stop the wave.
]]
function Kit.wave(cast: any, origin: Vector3, direction: Vector3, speed: number, range: number, halfWidth: number, onHit: (any, Vector3) -> any, onEnd: ((Vector3) -> ())?)
	local travelled = 0
	local touched = {}
	local connection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		local step = math.min(speed * dt, range - travelled)
		local from = origin + direction * travelled
		travelled += step
		for _, target in Targets.inLine(from, direction, step, halfWidth * 2) do
			if not touched[target] then
				touched[target] = true
				if onHit(target, from) == false then
					connection:Disconnect()
					if onEnd then
						onEnd(Targets.center(target))
					end
					return
				end
			end
		end
		if travelled >= range - 0.01 then
			connection:Disconnect()
			if onEnd then
				onEnd(origin + direction * range)
			end
		end
	end)
end

-- Runs `callback(index)` several times while the caster is alive.
function Kit.pulses(cast: any, count: number, interval: number, callback: (number) -> ())
	task.spawn(function()
		for index = 1, count do
			if cast.Player.Parent == nil then
				return
			end
			callback(index)
			if index < count then
				task.wait(interval)
			end
		end
	end)
end

-- Solid things only, so banners and vines never stop a dash. Boss gates count as solid.
local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Include
solid.IgnoreWater = false
solid.RespectCanCollide = true

local function cast(origin: Vector3, direction: Vector3): RaycastResult?
	solid.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions, Workspace.InteractiveObjects }
	return Workspace:Raycast(origin, direction, solid)
end

-- Drops a point onto the surface below it.
function Kit.ground(position: Vector3): Vector3
	local hit = cast(position + Vector3.new(0, 12, 0), Vector3.new(0, -70, 0))
	return if hit then hit.Position else position
end

--[[
	Where a dash along the ground ends: follows slopes and steps, stops at walls, and flies
	straight on over gaps. Positions are root positions, three studs above the ground.
]]
function Kit.path(origin: Vector3, direction: Vector3, distance: number): Vector3
	local position = origin
	local travelled = 0
	while travelled < distance - 0.01 do
		local step = math.min(3, distance - travelled)
		local wall = cast(position + Vector3.new(0, 1, 0), direction * (step + 1.6))
		if wall and wall.Normal.Y < 0.5 then
			break
		end
		local ahead = position + direction * step
		local floor = cast(ahead + Vector3.new(0, 3.5, 0), Vector3.new(0, -12, 0))
		if floor and floor.Normal.Y >= 0.45 then
			ahead = Vector3.new(ahead.X, floor.Position.Y + 3, ahead.Z)
		end
		position = ahead
		travelled += step
	end
	return position
end

-- Where a leap toward `aim` comes down: walls in between end it early.
function Kit.landing(origin: Vector3, aim: Vector3): Vector3
	local from, to = origin + Vector3.new(0, 7, 0), aim + Vector3.new(0, 9, 0)
	local hit = cast(from, to - from)
	if hit then
		local back = Vector3.new(origin.X - aim.X, 0, origin.Z - aim.Z)
		to = hit.Position + (if back.Magnitude > 0.1 then back.Unit * 3.5 else Vector3.zero)
	end
	return Kit.ground(Vector3.new(to.X, to.Y - 9, to.Z))
end

-- A free place to stand right next to a target, preferably on its far side.
function Kit.beside(target: any, through: Vector3, gap: number): Vector3
	local center = Targets.center(target)
	for _, degrees in { 0, 40, -40, 85, -85, 130, -130, 180 } do
		local side = Shapes.rotate(through, degrees)
		local reach = target.Radius + gap
		if not cast(center, side * (reach + 1.2)) then
			local floor = cast(center + side * reach, Vector3.new(0, -(target.Height * 0.5 + 7), 0))
			if floor and floor.Normal.Y >= 0.45 and floor.Material ~= Enum.Material.Water then
				return floor.Position + Vector3.new(0, 3, 0)
			end
		end
	end
	return target.Root.Position + Vector3.new(0, 3, 0)
end

--------------------------------------------------------------------------------
-- CASTING
--------------------------------------------------------------------------------
local function reject(player: Player, id: string, reason: string)
	Net.fire(player, "AbilityRejected", id, reason)
end

local function flatUnit(direction: Vector3, fallback: Vector3): Vector3
	local flat = Vector3.new(direction.X, 0, direction.Z)
	return if flat.Magnitude > 0.05 then flat.Unit else fallback
end

local function handleCast(player: Player, id: string, aim: Vector3, direction: Vector3, targetId: string?)
	local Combat = Services.CombatService
	local state = Combat.living(player)
	local data = Services.PlayerData.data(player)
	local config = AbilityConfig.get(id)
	if not state or not data or not config or state.Hidden then
		return
	end
	local level = data.Abilities.Levels[id]
	if not level then
		reject(player, id, "Unknown")
		return
	end
	local now = os.clock()
	if now < state.StunUntil or now < state.LockUntil - 0.2 then
		reject(player, id, "Busy")
		return
	end
	if now < (state.Cooldowns[id] or 0) - 0.25 then
		reject(player, id, "Cooldown")
		return
	end
	if state.Energy < config.Energy - 1 then
		reject(player, id, "Energy")
		return
	end

	local root = state.Root
	local origin = root.Position
	local facing = root.CFrame.LookVector
	-- Never trust the aim further than the ability reaches
	local reach = math.max(config.Range, 1)
	local offset = aim - origin
	if offset.Magnitude > reach then
		aim = origin + offset.Unit * reach
	end
	local target = if targetId then Targets.get(targetId) else nil
	if target and (not target.Alive or (target.Root.Position - origin).Magnitude > reach + target.Radius + 10) then
		target = nil
	end

	state.Energy -= config.Energy
	local cooldown = AbilityConfig.cooldown(id, level)
	state.Cooldowns[id] = now + cooldown
	state.LockUntil = now + config.Lock
	state.Swing = nil
	state.Blocking = false

	local affinity = if data.School == config.School then AbilityConfig.AffinityBonus else 0
	local cast = {
		Player = player,
		State = state,
		Id = id,
		Config = config,
		Level = level,
		Origin = origin,
		Aim = aim,
		Direction = direction.Unit,
		Flat = flatUnit(direction, flatUnit(facing, Vector3.new(0, 0, -1))),
		Target = target,
		Damage = AbilityConfig.damage(id, level) * (1 + affinity),
		Perk3 = level >= 3,
		Perk5 = level >= 5,
		Message = {
			Ability = id,
			Caster = player,
			Level = level,
			Position = origin,
			Start = Workspace:GetServerTimeNow(),
			Cooldown = cooldown,
		},
	}
	local ok, message = pcall(behaviours[id], cast)
	if not ok then
		Log.warn(`{id} failed: {message}`)
	end
	-- Behaviours may add what clients need to draw (destination, target) before this goes out
	cast.Message.Aim = cast.Aim
	cast.Message.Direction = cast.Direction
	cast.Message.Target = if cast.Target then cast.Target.Id else nil
	Net.fireNear(origin, SIGHT, "AbilityCast", nil, cast.Message)
	Passives.cast(state, Services.ProgressionService.stats(player))
	EventBus.AbilityCast:Fire(player, id)
end

function AbilityService.Init()
	for _, module in script.Behaviours:GetChildren() do
		for id, behaviour in require(module)(Kit) do
			behaviours[id] = behaviour
		end
	end
end

function AbilityService.Start()
	Net.on("CastAbility", handleCast)
end

AbilityService.Shapes = Shapes

return AbilityService
