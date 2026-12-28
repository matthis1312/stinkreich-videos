--!nonstrict
--[[
	Moves
	Turns the events of a boss move (BossConfig) into telegraphs, projectiles, beams and
	motion. Each event commits to its target when its ground marking appears; from then on
	it can no longer be steered, which is what makes it fair.

	`fight` offers: Boss, Arena, Clamp(position, margin), Ground(position), Roots(), Say(...)
	`later(time, callback)` puts something on the fight's timeline (cancelled on interrupt).
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Hazards = require(ServerScriptService.CombatService.Hazards)
local Motion = require(ServerScriptService.EnemyService.Motion)
local Services = require(ServerScriptService.Services)
local Shapes = require(ServerScriptService.CombatService.Shapes)

local Moves = {}

local random = Random.new()

-- Warning time when the config does not name one
local LEAD: { [string]: number } = {
	Arc = 0.42,
	Circle = 0.9,
	Leap = 0.9,
	Line = 0.9,
	Rain = 1.1,
	Beam = 1.2,
	Wipe = 3,
	Projectile = 0.3,
	Ring = 0,
	Summon = 0,
}

function Moves.lead(event: any): number
	return event.Lead or LEAD[event.Shape] or 0
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function flatUnit(v: Vector3, fallback: Vector3): Vector3
	local f = flat(v)
	return if f.Magnitude > 0.05 then f.Unit else fallback
end

local function spec(fight: any, event: any, extra: any): any
	local result = {
		Shape = event.Shape,
		Damage = event.Damage,
		Knockback = event.Knockback,
		Shake = event.Shake,
		Style = event.Style or fight.Boss.Config.Style,
		Radius = event.Radius,
		Reach = event.Reach,
		Arc = event.Arc,
		Length = event.Length,
		Width = event.Width,
		Unblockable = event.Unblockable,
		Height = 14,
	}
	for key, value in extra do
		result[key] = value
	end
	return result
end

local function telegraph(fight: any, data: any, harmless: boolean?)
	local source = if harmless then { Alive = false, Root = fight.Boss.Root } else fight.Boss
	table.insert(fight.Handles, Hazards.telegraph(source, data))
end

-- Where the event is aimed from: the boss, the middle of the arena, or the target
local function originOf(fight: any, event: any, target: BasePart?): Vector3
	if event.Origin == "Arena" then
		return fight.Arena.Center
	elseif event.Origin == "Target" and target then
		return fight.Ground(target.Position)
	end
	return fight.Boss.Position
end

local handlers: { [string]: (any, any, BasePart?, number, number, (number, () -> ()) -> ()) -> () } = {}

handlers.Arc = function(fight, event, target, lead, land)
	local boss = fight.Boss
	local direction = Motion.forward(boss)
	if event.Lunge and not boss.Config.Fixed then
		local gap = if target then math.max(flat(target.Position - boss.Position).Magnitude - boss.Radius - 3, 0) else event.Lunge
		local to = fight.Clamp(boss.Position + direction * math.min(event.Lunge, gap), boss.Radius)
		boss.Motion = { Kind = "Slide", From = boss.Position, To = fight.Ground(to), Start = land - lead * 0.75, Time = lead * 0.65 }
		telegraph(fight, spec(fight, event, { Position = boss.Motion.To, Direction = direction, Lead = lead }))
	else
		telegraph(fight, spec(fight, event, { Position = boss.Position, Direction = direction, Lead = lead }))
	end
end

handlers.Circle = function(fight, event, target, lead, _, later)
	local boss = fight.Boss
	local spot = if event.Aim == "Target" and target then fight.Ground(target.Position) else originOf(fight, event, target)
	fight.LastSpot = spot
	telegraph(fight, spec(fight, event, { Position = spot, Lead = lead }))
	if fight.Move.Hand then
		fight.Say("Reach", fight.Move.Hand, spot, Workspace:GetServerTimeNow() + lead)
		later(os.clock() + lead, function()
			fight.OfferHand(fight.Move.Hand, spot)
		end)
	elseif boss.Config.Fixed and event.Aim == "Target" then
		fight.Say("Reach", "Both", spot, Workspace:GetServerTimeNow() + lead)
	end
end

handlers.Ring = function(fight, event, target)
	local position = if event.FromLast and fight.LastSpot then fight.LastSpot else originOf(fight, event, target)
	Hazards.ring(fight.Boss, spec(fight, event, { Position = position, Speed = event.Speed, MaxRadius = event.MaxRadius }))
end

handlers.Leap = function(fight, event, target, lead, land)
	local boss = fight.Boss
	local goal = if target then target.Position + flat(target.AssemblyLinearVelocity) * 0.18 else fight.Arena.Center
	local spot = fight.Ground(fight.Clamp(goal, boss.Radius + 1))
	fight.LastSpot = spot
	telegraph(fight, spec(fight, event, { Shape = "Circle", Position = spot, Lead = lead }))
	local travel = math.min(event.Travel / fight.Speed, lead)
	boss.Motion = { Kind = "Leap", From = boss.Position, To = spot, Start = land - travel, Time = travel }
	fight.Say("Leap", boss.Position, spot, Workspace:GetServerTimeNow() + lead - travel, travel)
end

handlers.Line = function(fight, event, target, lead, land, later)
	local boss = fight.Boss
	local facing = Motion.forward(boss)
	local toTarget = if target then flatUnit(target.Position - boss.Position, facing) else facing
	local count = event.Count or 1

	if event.Travel then
		-- The boss itself runs the line
		local start = boss.Position
		local finish = fight.Clamp(start + facing * event.Length, boss.Radius)
		local length = math.max((finish - start).Magnitude, 10)
		telegraph(fight, spec(fight, event, { Position = start, Direction = facing, Length = length + boss.Radius, Lead = lead }), true)
		later(land, function()
			local time = math.max(event.Travel / fight.Speed * length / event.Length, 0.18)
			boss.Motion = { Kind = "Charge", From = boss.Position, To = fight.Ground(finish), Start = os.clock(), Time = time, Event = event, Struck = {} }
			fight.Say("Dash", boss.Position, finish, Workspace:GetServerTimeNow(), time)
		end)
		return
	end

	local function line(center: Vector3, direction: Vector3, through: boolean)
		local start = if through then center - direction * event.Length / 2 else center
		telegraph(fight, spec(fight, event, { Position = start, Direction = direction, Lead = lead }))
	end
	if event.Across then
		local center = originOf(fight, event, target)
		line(center, Vector3.new(-toTarget.Z, 0, toTarget.X), true)
	elseif event.Parallel then
		-- Combs across the whole arena, the second one at a right angle to the first
		local base = Shapes.rotate(fight.Comb or toTarget, event.Turn or 0)
		fight.Comb = fight.Comb or toTarget
		local side = Vector3.new(-base.Z, 0, base.X)
		local shift = random:NextNumber(-0.25, 0.25) * event.Parallel
		for index = 1, count do
			line(fight.Arena.Center + side * ((index - (count + 1) / 2) * event.Parallel + shift), base, true)
		end
	elseif event.Scatter then
		for index = 1, count do
			local anchor = fight.Arena.Center
			if index == 1 and target then
				anchor = target.Position
			else
				local angle = random:NextNumber() * math.pi * 2
				anchor += Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber() * event.Scatter
			end
			local angle = (index / count + random:NextNumber() * 0.2) * math.pi
			line(Vector3.new(anchor.X, fight.Arena.Center.Y, anchor.Z), Vector3.new(math.cos(angle), 0, math.sin(angle)), true)
		end
	elseif event.Origin == "Arena" then
		for index = 1, count do
			local direction = Shapes.rotate(Vector3.new(0, 0, -1), (event.Offset or 0) + (index - 1) * 180 / count)
			line(fight.Arena.Center, direction, true)
		end
	else
		for index = 1, count do
			line(boss.Position, Shapes.rotate(facing, (event.Offset or 0) + (index - 1) * 360 / count), false)
		end
	end
end

handlers.Projectile = function(fight, event, target, lead, land, later)
	local boss = fight.Boss
	local waves = event.Waves or 1
	for wave = 0, waves - 1 do
		later(land + wave * (event.Interval or 0) / fight.Speed, function()
			local center = event.Origin == "Arena"
			local from = if center then fight.Arena.Center + Vector3.new(0, 3.4, 0) else boss.Position + Vector3.new(0, math.min(boss.Height * 0.45, 9) + (boss.Config.Hover or 0), 0) + Motion.forward(boss) * boss.Radius
			local full = event.Spread >= 360
			local aim = Motion.forward(boss)
			if target and target.Parent and not full then
				local to = target.Position - from
				aim = if to.Magnitude > 1 then to.Unit else aim
			end
			if full then
				-- Level with the players' chests, so distance does not matter
				from = Vector3.new(from.X, fight.Arena.Center.Y + 3.4, from.Z)
				aim = Vector3.new(0, 0, -1)
			end
			for index = 1, event.Count do
				local angle = if full then (index - 1) * 360 / event.Count + wave * (event.Step or 0) elseif event.Count > 1 then ((index - 1) / (event.Count - 1) - 0.5) * event.Spread else 0
				Hazards.projectile(boss, {
					Position = from,
					Direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(aim),
					Speed = event.Speed,
					Radius = event.Radius,
					Range = event.Range,
					Damage = event.Damage,
					Style = event.Style,
					Homing = event.Homing,
					Target = if event.Homing then fight.TargetPlayer(index) else nil,
				})
			end
		end)
	end
	return lead
end

handlers.Rain = function(fight, event, target, lead, _, later)
	local roots = fight.Roots()
	local count = event.Count
	local direct = math.min(event.PerPlayer * #roots, math.floor(count * 0.6) + #roots)
	for index = 1, count do
		later(os.clock() + (index - 1) * event.Interval / fight.Speed, function()
			local spot
			-- Some always follow the players, the rest fill the arena
			if index % math.max(math.floor(count / math.max(direct, 1)), 1) == 0 and #roots > 0 then
				local root = roots[random:NextInteger(1, #roots)]
				if root.Parent then
					spot = root.Position + flat(root.AssemblyLinearVelocity) * lead * 0.4
				end
			end
			if not spot then
				local anchor = if target and target.Parent and random:NextNumber() < 0.5 then target.Position else fight.Arena.Center
				local angle, distance = random:NextNumber() * math.pi * 2, event.Area * math.sqrt(random:NextNumber())
				spot = anchor + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			end
			telegraph(fight, spec(fight, event, { Shape = "Circle", Position = fight.Ground(fight.Clamp(spot, 1)), Lead = lead, Fall = true }))
		end)
	end
end

handlers.Beam = function(fight, event, target, lead)
	local boss = fight.Boss
	local center = originOf(fight, event, target)
	local facing = if target then flatUnit(target.Position - center, Motion.forward(boss)) else Motion.forward(boss)
	local side = if random:NextNumber() < 0.5 then 1 else -1
	local sweep = event.Sweep * side
	-- Single beams start beside the target and sweep over them
	local yaw = Shapes.yaw(facing) - (if event.Count == 1 then math.rad(sweep) / 2 else math.rad(180 / event.Count))
	Hazards.beam(boss, {
		Position = center,
		Yaw = yaw,
		Count = event.Count,
		Length = event.Length,
		Width = event.Width,
		Sweep = sweep,
		Duration = event.Duration / fight.Speed,
		Tick = event.Tick,
		Lead = lead,
		Damage = event.Damage,
		Style = event.Style or boss.Config.Style,
	})
	fight.Say("Beam", yaw, sweep, Workspace:GetServerTimeNow() + lead, event.Duration / fight.Speed)
end

handlers.Wipe = function(fight, event, _, lead)
	local spots = {}
	for _ = 1, 60 do
		if #spots >= event.Safe then
			break
		end
		local angle, distance = random:NextNumber() * math.pi * 2, fight.Arena.Radius * (0.25 + 0.45 * random:NextNumber())
		local spot = fight.Ground(fight.Arena.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance)
		local free = true
		for _, other in spots do
			free = free and Shapes.distance(other, spot) > event.SafeRadius * 2.6
		end
		if free then
			table.insert(spots, spot)
		end
	end
	table.insert(fight.Handles, Hazards.wipe(fight.Boss, spec(fight, event, { Position = fight.Arena.Center, SafeSpots = spots, SafeRadius = event.SafeRadius, Lead = lead })))
end

handlers.Summon = function(fight, event)
	local count = event.Count + math.floor((#fight.Roots() - 1) / 2)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + random:NextNumber()
		local spot = fight.Ground(fight.Arena.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * fight.Arena.Radius * 0.6)
		local enemy = Services.EnemyService.spawn(event.Enemy, fight.Boss.Level, spot, { Owner = fight.Boss, Region = fight.Boss.Region, Target = fight.TargetPlayer(index) })
		if enemy then
			enemy.Root:SetAttribute("Summoned", true)
			table.insert(fight.Summons, enemy)
		end
	end
end

--[[
	Schedules one event of a running move. `start` is when the move began (os.clock()).
	`track` tells the fight until when the boss may keep turning.
]]
function Moves.schedule(fight: any, event: any, start: number, later: (number, () -> ()) -> ())
	local lead = Moves.lead(event) / fight.Speed
	local land = start + event.At / fight.Speed
	local commit = math.max(land - lead, start)
	later(commit, function()
		handlers[event.Shape](fight, event, fight.Target(), math.max(land - os.clock(), 0.05), land, later)
	end)
end

Moves.Shapes = handlers

return Moves
