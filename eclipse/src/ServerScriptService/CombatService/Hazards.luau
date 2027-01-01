--!nonstrict
--[[
	Hazards
	Everything that can hurt players: melee arcs, telegraphed circles and lines, expanding
	rings, projectiles, beams and arena-wide wipes. Enemies and bosses describe what they
	do; this module tells clients what to draw and decides who was hit.

	`source` is the attacker: { Id, Level, Attack, Alive, Root, Players? }
	`spec`   the shape, using the field names of EnemyConfig and BossConfig, plus
	         Position, Direction and Lead (seconds until it lands).

	A blow lands a moment (GRACE) after the clients see it land. Whoever dodged on their own
	screen has had time to tell the server, so the dodge counts.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)
local Shapes = require(script.Parent.Shapes)

local Hazards = {}

local GRACE = 0.09
local PLAYER_RADIUS = 1.4
local SIGHT = 320

local moving: { [string]: any } = {} -- rings, projectiles and beams that need stepping
local nextId = 0

local function newId(): string
	nextId += 1
	return "h" .. nextId
end

local function candidates(source: any): { Player }
	return if source.Players then source.Players() else Players:GetPlayers()
end

local function rootOf(player: Player): BasePart?
	return Services.CombatService.rootOf(player)
end

local function blow(source: any, spec: any, player: Player, from: Vector3, extra: any?): string?
	return Services.CombatService.hurt(player, {
		Attack = source.Attack,
		Multiplier = spec.Damage or 1,
		Level = source.Level,
		Source = source,
		From = from,
		Knockback = spec.Knockback,
		Unblockable = spec.Unblockable,
		Shake = spec.Shake,
		Tick = extra and extra.Tick,
		Parryable = extra and extra.Parryable,
	})
end

local function announce(position: Vector3, message: any)
	Net.fireNear(position, SIGHT, "Hazard", nil, message)
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Is the player's body at the height of an attack made from `ground`?
local function level(root: BasePart, ground: number, reach: number?): boolean
	local feet = root.Position.Y - 3
	return feet > ground - 9 and feet < ground + (reach or 9)
end

--------------------------------------------------------------------------------
-- INSTANT SHAPES
--------------------------------------------------------------------------------
local function touches(spec: any, root: BasePart): boolean
	local position, point = spec.Position, root.Position
	if spec.Shape == "Arc" then
		return level(root, position.Y, spec.Height or 9) and Shapes.arc(position, spec.Direction, spec.Reach, spec.Arc, point, PLAYER_RADIUS)
	elseif spec.Shape == "Line" then
		return level(root, position.Y, spec.Height or 9) and Shapes.line(position, spec.Direction, spec.Length, spec.Width, point, PLAYER_RADIUS)
	end
	return level(root, position.Y, spec.Height or 9) and Shapes.circle(position, spec.Radius, point, PLAYER_RADIUS)
end

-- Resolves a shape right now (after the grace period). Returns how many players it hit.
function Hazards.strike(source: any, spec: any, onHit: ((Player, string) -> ())?)
	task.delay(GRACE, function()
		if not source.Alive then
			return
		end
		for _, player in candidates(source) do
			local root = rootOf(player)
			if root and touches(spec, root) then
				local result = blow(source, spec, player, spec.Position, { Parryable = spec.Shape == "Arc" or spec.Parryable })
				if onHit and result then
					onHit(player, result)
				end
			end
		end
	end)
end

--[[
	Marks an area on the ground and strikes it after `spec.Lead`. Returns a handle whose
	Cancel() withdraws the marking.
]]
function Hazards.telegraph(source: any, spec: any, onLand: (() -> ())?): any
	local id = newId()
	local handle = { Id = id, Cancelled = false, Landed = false }
	announce(spec.Position, {
		Id = id,
		Shape = spec.Shape,
		Position = spec.Position,
		Yaw = if spec.Direction then Shapes.yaw(spec.Direction) else 0,
		Radius = spec.Radius or spec.Reach,
		Arc = spec.Arc,
		Length = spec.Length,
		Width = spec.Width,
		Land = now() + spec.Lead,
		Lead = spec.Lead,
		Style = spec.Style,
		Shake = spec.Shake,
		Fall = spec.Fall, -- something drops from above
		Heavy = spec.Unblockable, -- cannot be blocked
	})
	function handle.Cancel()
		if not handle.Cancelled and not handle.Landed then
			handle.Cancelled = true
			Net.fireNear(spec.Position, SIGHT, "HazardEnd", nil, id)
		end
	end
	task.delay(spec.Lead, function()
		handle.Landed = true
		if handle.Cancelled or not source.Alive then
			return
		end
		if onLand then
			onLand()
		end
		Hazards.strike(source, spec)
	end)
	return handle
end

--------------------------------------------------------------------------------
-- RINGS: a wave along the ground. Jump over it or dodge through it.
--------------------------------------------------------------------------------
function Hazards.ring(source: any, spec: any)
	local id = newId()
	local started = now()
	announce(spec.Position, {
		Id = id,
		Shape = "Ring",
		Position = spec.Position,
		Speed = spec.Speed,
		Width = spec.Width,
		Radius = spec.MaxRadius,
		Land = started,
		Lead = 0,
		Style = spec.Style,
		Shake = spec.Shake,
	})
	local touched: { [Player]: boolean } = {}
	moving[id] = {
		Source = source,
		Step = function()
			-- Evaluated slightly in the past, like every other blow
			local radius = (now() - started - GRACE) * spec.Speed
			if radius - spec.Width > spec.MaxRadius then
				return true
			end
			for _, player in candidates(source) do
				local root = rootOf(player)
				if root and not touched[player] then
					local distance = Shapes.distance(root.Position, spec.Position)
					if distance <= radius + 0.5 and distance >= radius - spec.Width - 1 then
						local feet = root.Position.Y - 3 - spec.Position.Y
						if feet < 2.1 and feet > -8 then
							touched[player] = true
							blow(source, spec, player, spec.Position)
						end
					elseif distance < radius - spec.Width - 1 then
						touched[player] = true -- jumped it
					end
				end
			end
			return false
		end,
	}
end

--------------------------------------------------------------------------------
-- PROJECTILES
--------------------------------------------------------------------------------
local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
worldParams.IgnoreWater = true

local function refreshFilter()
	local ignore = { Workspace.Enemies, Workspace.Bosses, Workspace.NPCs, Workspace.InteractiveObjects }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	worldParams.FilterDescendantsInstances = ignore
end

Hazards.WorldParams = worldParams
Hazards.RefreshFilter = refreshFilter

--[[
	spec: Position, Direction (unit), Speed, Radius, Range, Style, Homing (radians per
	second), Target (player), Arcing (lands on TargetPosition)
]]
function Hazards.projectile(source: any, spec: any)
	local id = newId()
	local position: Vector3 = spec.Position
	local direction: Vector3 = spec.Direction.Unit
	local started = now()
	local arcing = spec.Arcing and spec.TargetPosition
	local flight = if arcing then math.max((spec.TargetPosition - position).Magnitude / spec.Speed, 0.5) else spec.Range / spec.Speed
	local target: Player? = if spec.Homing then spec.Target else nil
	announce(position, {
		Id = id,
		Shape = "Projectile",
		Position = position,
		Direction = direction,
		Speed = spec.Speed,
		Radius = spec.Radius,
		Land = started,
		Lead = 0,
		Life = flight,
		Style = spec.Style,
		Homing = spec.Homing,
		Target = target and target.UserId,
		To = if arcing then spec.TargetPosition else nil,
	})
	local function finish(hit: boolean)
		Net.fireNear(position, SIGHT, "HazardEnd", nil, id, position, hit)
	end
	local origin = position
	local height = if arcing then math.clamp((spec.TargetPosition - origin).Magnitude * 0.28, 6, 26) else 0
	moving[id] = {
		Source = source,
		Cancel = function()
			finish(false)
		end,
		Step = function(dt: number)
			local age = now() - started
			local previous = position
			if arcing then
				local alpha = math.min(age / flight, 1)
				position = origin:Lerp(spec.TargetPosition, alpha) + Vector3.new(0, 4 * height * alpha * (1 - alpha), 0)
				if alpha >= 1 then
					finish(true)
					Hazards.strike(source, { Shape = "Circle", Position = spec.TargetPosition, Radius = spec.Radius * 2.2, Damage = spec.Damage, Knockback = spec.Knockback, Shake = 0.4 })
					return true
				end
				return false
			end
			if target then
				local root = rootOf(target)
				if root then
					local wanted = (root.Position - position)
					if wanted.Magnitude > 1 then
						local alpha = math.min(spec.Homing * dt, 1)
						direction = direction:Lerp(wanted.Unit, alpha).Unit
					end
				end
			end
			position += direction * spec.Speed * dt
			if age >= flight then
				finish(false)
				return true
			end
			for _, player in candidates(source) do
				local root = rootOf(player)
				if root and Shapes.segment(previous, position, root.Position) <= spec.Radius + PLAYER_RADIUS + 0.4 then
					if spec.Volley and spec.Volley[player] then
						finish(true)
						return true
					end
					local result = blow(source, spec, player, previous, { Parryable = true })
					if result and result ~= "Dodged" then
						if spec.Volley then
							spec.Volley[player] = true
						end
						finish(true)
						return true
					end
				end
			end
			if Workspace:Raycast(previous, position - previous, worldParams) then
				finish(true)
				return true
			end
			return false
		end,
	}
end

--------------------------------------------------------------------------------
-- BEAMS: sweeping lines that tick
--------------------------------------------------------------------------------
-- spec: Position, Yaw (radians), Count, Length, Width, Sweep (degrees), Duration, Tick, Lead
function Hazards.beam(source: any, spec: any)
	local id = newId()
	local land = now() + spec.Lead
	announce(spec.Position, {
		Id = id,
		Shape = "Beam",
		Position = spec.Position,
		Yaw = spec.Yaw,
		Count = spec.Count,
		Length = spec.Length,
		Width = spec.Width,
		Sweep = spec.Sweep,
		Life = spec.Duration,
		Land = land,
		Lead = spec.Lead,
		Style = spec.Style,
		Full = spec.Full,
	})
	local lastHit: { [Player]: number } = {}
	moving[id] = {
		Source = source,
		Cancel = function()
			Net.fireNear(spec.Position, SIGHT, "HazardEnd", nil, id)
		end,
		Step = function()
			local age = now() - land - GRACE
			if age < 0 then
				return false
			elseif age > spec.Duration then
				return true
			end
			local yaw = spec.Yaw + math.rad(spec.Sweep) * (age / spec.Duration)
			for _, player in candidates(source) do
				local root = rootOf(player)
				if root and age - (lastHit[player] or -10) >= spec.Tick and level(root, spec.Position.Y, 12) then
					for index = 0, spec.Count - 1 do
						local direction = Shapes.fromYaw(yaw + index / spec.Count * math.pi * 2)
						if Shapes.line(spec.Position, direction, spec.Length, spec.Width, root.Position, PLAYER_RADIUS) then
							lastHit[player] = age
							blow(source, spec, player, root.Position - direction * 6, { Tick = true })
							break
						end
					end
				end
			end
			return false
		end,
	}
end

-- Everything in `Radius` is struck, except inside the safe circles.
function Hazards.wipe(source: any, spec: any): any
	local id = newId()
	local handle = { Id = id, Cancelled = false, Landed = false }
	function handle.Cancel()
		if not handle.Cancelled and not handle.Landed then
			handle.Cancelled = true
			Net.fireNear(spec.Position, SIGHT, "HazardEnd", nil, id)
		end
	end
	announce(spec.Position, {
		Id = id,
		Shape = "Wipe",
		Position = spec.Position,
		Radius = spec.Radius,
		Safe = spec.SafeSpots,
		SafeRadius = spec.SafeRadius,
		Land = now() + spec.Lead,
		Lead = spec.Lead,
		Style = spec.Style,
		Shake = spec.Shake,
	})
	task.delay(spec.Lead + GRACE, function()
		handle.Landed = true
		if handle.Cancelled or not source.Alive then
			return
		end
		for _, player in candidates(source) do
			local root = rootOf(player)
			if root and Shapes.circle(spec.Position, spec.Radius, root.Position, 0) then
				local safe = false
				for _, spot in spec.SafeSpots do
					safe = safe or Shapes.circle(spot, spec.SafeRadius, root.Position, 0.8)
				end
				if not safe then
					blow(source, { Damage = spec.Damage, Unblockable = true, Shake = spec.Shake }, player, spec.Position)
				end
			end
		end
	end)
	return handle
end

--------------------------------------------------------------------------------
-- STEPPING
--------------------------------------------------------------------------------
function Hazards.step(dt: number)
	if next(moving) then
		refreshFilter()
	end
	for id, hazard in moving do
		local source = hazard.Source
		if not source.Alive and not source.Outlive then
			if hazard.Cancel then
				hazard.Cancel()
			end
			moving[id] = nil
		elseif hazard.Step(dt) then
			moving[id] = nil
		end
	end
end

-- Removes everything a source has in flight (a boss changing phase, a fight that ended).
function Hazards.clear(source: any)
	for id, hazard in moving do
		if hazard.Source == source then
			if hazard.Cancel then
				hazard.Cancel()
			end
			moving[id] = nil
		end
	end
end

return Hazards
