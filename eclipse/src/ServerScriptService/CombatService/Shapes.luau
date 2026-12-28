--!strict
--[[
	Shapes
	Hit tests on the ground plane. Pure functions: `radius` is always the size of the thing
	being tested, so callers pass a player's or an enemy's radius.
]]

local Shapes = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Shapes.distance(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

function Shapes.circle(center: Vector3, size: number, point: Vector3, radius: number): boolean
	return Shapes.distance(center, point) <= size + radius
end

-- Angle in degrees between a facing direction and the way to `point`.
function Shapes.angleTo(origin: Vector3, direction: Vector3, point: Vector3): number
	local to = flat(point - origin)
	local facing = flat(direction)
	if to.Magnitude < 0.01 or facing.Magnitude < 0.01 then
		return 0
	end
	return math.deg(math.acos(math.clamp(to.Unit:Dot(facing.Unit), -1, 1)))
end

function Shapes.arc(origin: Vector3, direction: Vector3, reach: number, degrees: number, point: Vector3, radius: number): boolean
	local distance = Shapes.distance(origin, point)
	if distance > reach + radius then
		return false
	end
	if degrees >= 360 or distance <= radius + 1.5 then
		return true
	end
	-- Wider targets are easier to clip with the edge of a swing
	local slack = math.deg(math.atan2(radius, math.max(distance, 0.1)))
	return Shapes.angleTo(origin, direction, point) <= degrees / 2 + slack
end

function Shapes.line(origin: Vector3, direction: Vector3, length: number, width: number, point: Vector3, radius: number): boolean
	local facing = flat(direction)
	if facing.Magnitude < 0.01 then
		return false
	end
	facing = facing.Unit
	local to = flat(point - origin)
	local along = to:Dot(facing)
	if along < -radius or along > length + radius then
		return false
	end
	return (to - facing * along).Magnitude <= width / 2 + radius
end

-- Closest distance between a point and the segment from `a` to `b`, in three dimensions.
function Shapes.segment(a: Vector3, b: Vector3, point: Vector3): number
	local ab = b - a
	local lengthSquared = ab:Dot(ab)
	local t = if lengthSquared > 1e-6 then math.clamp((point - a):Dot(ab) / lengthSquared, 0, 1) else 0
	return (point - (a + ab * t)).Magnitude
end

function Shapes.fromYaw(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

function Shapes.yaw(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

function Shapes.rotate(direction: Vector3, degrees: number): Vector3
	local angle = math.rad(degrees)
	local cos, sin = math.cos(angle), math.sin(angle)
	return Vector3.new(direction.X * cos + direction.Z * sin, direction.Y, -direction.X * sin + direction.Z * cos)
end

return Shapes
