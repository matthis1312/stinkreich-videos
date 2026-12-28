--!nonstrict
--[[
	Targets
	Everything players can hit. EnemyService and BossService register their combatants here;
	abilities and passives query it. A target is a plain table with at least:

		Id, Kind ("Enemy" | "Boss"), Root, Radius, Height, Level, Defense,
		Health, MaxHealth, Poise, MaxPoise, Alive
		Taken          multiplier on incoming damage
		Invulnerable   true while damage is ignored
		Damaged(target, player, amount, info)   called after every hit
		Killed(target, player)                  called once
		Staggered(target)                       poise ran out

	A body may offer extra places to hit (the hands of Nhal). `limb` returns a stand-in that
	shares everything with its body except where it is; area queries count each body once.
]]

local Shapes = require(script.Parent.Shapes)

local Targets = {}

local registry: { [string]: any } = {}
Targets.All = registry

function Targets.add(target: any)
	target.Statuses = {}
	target.Contributors = {}
	target.Taken = target.Taken or 1
	registry[target.Id] = target
end

function Targets.remove(target: any)
	registry[target.Id] = nil
end

-- fields: Id, Root, Radius, Height
function Targets.limb(body: any, fields: any): any
	fields.Body = body
	local limb = setmetatable(fields, { __index = body, __newindex = body })
	registry[fields.Id] = limb
	return limb
end

-- Drops repeated hits on the same body, keeping the first (nearest) one.
local function unique(targets: { any }): { any }
	local seen, result = {}, {}
	for _, target in targets do
		local body = rawget(target, "Body") or target
		if not seen[body] then
			seen[body] = true
			table.insert(result, target)
		end
	end
	return result
end
Targets.unique = unique

function Targets.get(id: string): any
	return registry[id]
end

function Targets.position(target: any): Vector3
	return target.Root.Position
end

-- Middle of the body: where projectiles are aimed and effects appear.
function Targets.center(target: any): Vector3
	return target.Root.Position + Vector3.new(0, target.Height * 0.5, 0)
end

local function eligible(target: any): boolean
	return target.Alive and not target.Hidden
end

-- Targets within `radius` of a point, nearest first.
function Targets.inRadius(point: Vector3, radius: number, vertical: number?): { any }
	local found = {}
	local limit = vertical or math.max(radius, 14)
	for _, target in registry do
		if eligible(target) then
			local position = target.Root.Position
			local distance = Shapes.distance(position, point) - target.Radius
			local below, above = position.Y - limit, position.Y + target.Height + limit
			if distance <= radius and point.Y >= below and point.Y <= above then
				table.insert(found, { target, distance })
			end
		end
	end
	table.sort(found, function(a, b)
		return a[2] < b[2]
	end)
	local result = table.create(#found)
	for index, entry in found do
		result[index] = entry[1]
	end
	return unique(result)
end

-- Targets touched by a corridor. `width` is the full width.
function Targets.inLine(origin: Vector3, direction: Vector3, length: number, width: number): { any }
	local result = {}
	for _, target in registry do
		if eligible(target) then
			local position = target.Root.Position
			if math.abs(position.Y + target.Height * 0.4 - origin.Y) < target.Height * 0.5 + 9 and Shapes.line(origin, direction, length, width, position, target.Radius) then
				table.insert(result, target)
			end
		end
	end
	table.sort(result, function(a, b)
		return Shapes.distance(a.Root.Position, origin) < Shapes.distance(b.Root.Position, origin)
	end)
	return unique(result)
end

function Targets.nearest(point: Vector3, radius: number, exclude: { [any]: boolean }?): any
	for _, target in Targets.inRadius(point, radius) do
		if not exclude or not exclude[target] then
			return target
		end
	end
	return nil
end

return Targets
