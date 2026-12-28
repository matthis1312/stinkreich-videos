--!nonstrict
--[[
	Motion
	Walks an anchored root part over the world without physics: follows the ground, slides
	around obstacles, refuses cliffs and water, and keeps bodies from overlapping. Shared by
	enemies and bosses. A body is any table with Root, Position, Yaw and Radius.
]]

local Workspace = game:GetService("Workspace")

local Motion = {}

local UP = Vector3.new(0, 1, 0)
local TURN_ANGLES = { 0, 38, -38, 76, -76, 112, -112 }

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = false

local function world(): RaycastParams
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	return params
end

-- Ground below a point, or nil over water, a drop or nothing.
function Motion.floor(position: Vector3, up: number?, down: number?): Vector3?
	local rise = up or 6
	local hit = Workspace:Raycast(position + UP * rise, UP * -(rise + (down or 12)), world())
	if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.45 then
		return nil
	end
	return hit.Position
end

local function rotate(direction: Vector3, degrees: number): Vector3
	local angle = math.rad(degrees)
	local cos, sin = math.cos(angle), math.sin(angle)
	return Vector3.new(direction.X * cos + direction.Z * sin, 0, -direction.X * sin + direction.Z * cos)
end

local function blocked(position: Vector3, direction: Vector3, distance: number): boolean
	local hit = Workspace:Raycast(position + UP * 2.4, direction * distance, world())
	return hit ~= nil and hit.Normal.Y < 0.55
end

-- Commits a new position; every body ends its step here.
function Motion.place(body: any, position: Vector3)
	body.Position = position
	body.Moved = true
end

function Motion.face(body: any, direction: Vector3, dt: number, rate: number?)
	if direction.X * direction.X + direction.Z * direction.Z < 1e-4 then
		return
	end
	local wanted = math.atan2(-direction.X, -direction.Z)
	local delta = (wanted - body.Yaw + math.pi) % (2 * math.pi) - math.pi
	local limit = (rate or 9) * dt
	body.Yaw += math.clamp(delta, -limit, limit)
	body.Moved = true
end

function Motion.forward(body: any): Vector3
	return Vector3.new(-math.sin(body.Yaw), 0, -math.cos(body.Yaw))
end

--[[
	Moves toward `direction` (flat, unit). Tries to slip past obstacles by turning a little
	and keeps the side that worked for a moment, so bodies do not jitter in corners.
	Returns the distance actually covered.
]]
function Motion.walk(body: any, direction: Vector3, speed: number, dt: number): number
	local distance = speed * dt
	if distance <= 0 or direction.Magnitude < 0.1 then
		return 0
	end
	local now = os.clock()
	if body.Avoid and now < body.AvoidUntil then
		direction = rotate(direction, body.Avoid)
	end
	local probe = body.Radius + math.max(distance, 1.5)
	for _, angle in TURN_ANGLES do
		local heading = if angle == 0 then direction else rotate(direction, angle)
		if not blocked(body.Position, heading, probe) then
			local ground = Motion.floor(body.Position + heading * distance)
			local ahead = if ground then Motion.floor(body.Position + heading * (distance + body.Radius)) else nil
			if ground and ahead then
				if angle ~= 0 then
					body.Avoid = (body.Avoid or 0) + angle
					if math.abs(body.Avoid) > 120 then
						body.Avoid = angle
					end
					body.AvoidUntil = now + 0.55
				end
				-- Follow slopes gently, steps immediately
				local y = body.Position.Y + math.clamp(ground.Y - body.Position.Y, -26 * dt - 0.4, 40 * dt + 0.6)
				Motion.place(body, Vector3.new(ground.X, y, ground.Z))
				return distance
			end
		end
	end
	return 0
end

-- Slides a body without steering (knockback, drags). Stops at walls and ledges.
function Motion.slide(body: any, offset: Vector3)
	local distance = offset.Magnitude
	if distance < 0.01 then
		return
	end
	if blocked(body.Position, offset.Unit, distance + body.Radius) then
		return
	end
	local ground = Motion.floor(body.Position + offset)
	if ground then
		Motion.place(body, ground)
	end
end

-- Farthest standable point toward `goal`, for leaps and charges.
function Motion.reach(body: any, goal: Vector3): Vector3
	local offset = Vector3.new(goal.X - body.Position.X, 0, goal.Z - body.Position.Z)
	local length = offset.Magnitude
	if length < 0.5 then
		return body.Position
	end
	local direction = offset.Unit
	local best = body.Position
	local travelled = 0
	while travelled < length do
		travelled = math.min(travelled + 3, length)
		local ground = Motion.floor(Vector3.new(body.Position.X, best.Y, body.Position.Z) + direction * travelled, 9, 16)
		if not ground or blocked(best, direction, 3 + body.Radius * 0.5) then
			break
		end
		best = ground
	end
	return best
end

-- Gentle push that keeps bodies apart. `others` may contain the body itself.
function Motion.separate(body: any, others: { any }, dt: number)
	local push = Vector3.zero
	for _, other in others do
		if other ~= body and other.Alive then
			local offset = body.Position - other.Position
			local gap = body.Radius + other.Radius + 0.8
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			if distance < gap and math.abs(offset.Y) < 8 then
				local away = if distance > 0.05 then flat / distance else Vector3.new(math.cos(body.Radius * 40), 0, math.sin(body.Radius * 40))
				push += away * (gap - distance)
			end
		end
	end
	if push.Magnitude > 0.02 then
		Motion.slide(body, push * math.min(dt * 6, 1))
	end
end

return Motion
