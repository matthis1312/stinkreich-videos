--!nonstrict
--[[
	Targets
	Everything the player can hit, as this client sees it. Enemies and bosses register
	themselves; combat and the camera ask who is where.

	target: { Id, Kind = "Enemy" | "Boss" | "Limb", Position, Radius, Height, Hover, Alive, Owner? }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Targets = {}

local LOCK_RANGE = 70
local player = Players.LocalPlayer

Targets.All = {} :: { [string]: any }
Targets.Lock = nil :: any
Targets.LockChanged = Signal.new() -- (target?)

function Targets.add(target: any)
	Targets.All[target.Id] = target
end

function Targets.get(id: string?): any
	return if id then Targets.All[id] else nil
end

function Targets.remove(id: string)
	local target = Targets.All[id]
	Targets.All[id] = nil
	if target and Targets.Lock == target then
		Targets.release()
	end
end

-- Middle of the body.
function Targets.center(target: any): Vector3
	return target.Position + Vector3.new(0, (target.Hover or 0) + target.Height * 0.5, 0)
end

local function flatDistance(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Everyone a swing from `origin` along `direction` touches, nearest first.
function Targets.inArc(origin: Vector3, direction: Vector3, range: number, degrees: number): { any }
	local found = {}
	for _, target in Targets.All do
		if target.Alive then
			local offset = target.Position - origin
			local distance = flatDistance(target.Position, origin)
			local feet = origin.Y - 3
			local vertical = target.Position.Y + (target.Hover or 0) - feet
			if distance <= range + target.Radius and vertical < range * 0.8 + 3 and vertical + target.Height > -range * 0.6 then
				local hit = degrees >= 360 or distance <= target.Radius + 1.5
				if not hit then
					local flat = Vector3.new(offset.X, 0, offset.Z)
					local angle = math.deg(math.acos(math.clamp(flat.Unit:Dot(direction), -1, 1)))
					hit = angle <= degrees / 2 + math.deg(math.atan2(target.Radius, math.max(distance, 0.1)))
				end
				if hit then
					table.insert(found, { Target = target, Distance = distance - target.Radius })
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.Distance < b.Distance
	end)
	local result = {}
	for index, entry in found do
		result[index] = entry.Target
	end
	return result
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true
params.RespectCanCollide = true

function Targets.visible(from: Vector3, target: any): boolean
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	return Workspace:Raycast(from, Targets.center(target) - from, params) == nil
end

--[[
	The enemy the player most likely means: close, and near the direction they push or look.
	`spread` is how far off that direction (in degrees) still counts.
]]
function Targets.best(origin: Vector3, direction: Vector3, range: number, spread: number, needSight: boolean?): any
	local best, bestScore = nil, math.huge
	for _, target in Targets.All do
		if target.Alive and target.Kind ~= "Limb" then
			local offset = target.Position - origin
			local distance = flatDistance(target.Position, origin) - target.Radius
			if distance <= range and math.abs(offset.Y) < range * 0.7 + 12 then
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local angle = if flat.Magnitude > 0.1 then math.deg(math.acos(math.clamp(flat.Unit:Dot(direction), -1, 1))) else 0
				if angle <= spread then
					local score = distance + angle * range / 130
					if score < bestScore and (not needSight or Targets.visible(origin, target)) then
						best, bestScore = target, score
					end
				end
			end
		end
	end
	return best
end

--------------------------------------------------------------------------------
-- LOCK-ON
--------------------------------------------------------------------------------
local flickTotal, flickCooldown, hidden = 0, 0, 0

function Targets.release()
	if Targets.Lock then
		Targets.Lock = nil
		Targets.LockChanged:Fire(nil)
	end
end

local function lock(target: any)
	if target ~= Targets.Lock then
		Targets.Lock = target
		flickTotal, flickCooldown, hidden = 0, 0.25, 0
		Targets.LockChanged:Fire(target)
	end
end
Targets.lock = lock

function Targets.toggle()
	local root = Client.Movement.Root
	if Targets.Lock or not root then
		Targets.release()
		return
	end
	local target = Targets.best(root.Position, Client.Camera.forward(), LOCK_RANGE, 65, true) or Targets.best(root.Position, Client.Camera.forward(), LOCK_RANGE * 0.5, 180, true)
	if target then
		lock(target)
	end
end

-- Next target to the left or right of the current one.
local function switch(side: number)
	local root = Client.Movement.Root
	local current = Targets.Lock
	if not root or not current then
		return
	end
	local here = MathUtil.yawOf(current.Position - root.Position)
	local best, bestAngle = nil, math.rad(100)
	for _, target in Targets.All do
		if target ~= current and target.Alive and target.Kind ~= "Limb" and flatDistance(target.Position, root.Position) < LOCK_RANGE then
			-- Yaw grows to the left
			local angle = -MathUtil.angleDelta(here, MathUtil.yawOf(target.Position - root.Position)) * side
			if angle > 0.02 and angle < bestAngle then
				best, bestAngle = target, angle
			end
		end
	end
	if best then
		lock(best)
	end
end

-- A quick sideways flick of the camera picks the neighbour.
function Targets.flick(amount: number, dt: number)
	flickCooldown = math.max(flickCooldown - dt, 0)
	flickTotal = MathUtil.approach(flickTotal, 0, 6, dt) + amount
	if flickCooldown <= 0 and math.abs(flickTotal) > 0.42 then
		switch(math.sign(flickTotal))
		flickTotal, flickCooldown = 0, 0.35
	end
end

function Targets.Init()
	Client.Input.Pressed:Connect(function(action: string)
		if action == "LockOn" then
			Targets.toggle()
		end
	end)
end

function Targets.Update(dt: number)
	local current = Targets.Lock
	if not current then
		return
	end
	local root = Client.Movement.Root
	if not root or player:GetAttribute("Dead") then
		Targets.release()
		return
	end
	if not current.Alive then
		-- Carry on with whoever is next
		local nextTarget = Targets.best(root.Position, Client.Camera.forward(), 42, 120, true)
		if nextTarget then
			lock(nextTarget)
		else
			Targets.release()
		end
		return
	end
	local range = if current.Kind == "Boss" then 150 else LOCK_RANGE + 15
	if (current.Position - root.Position).Magnitude > range then
		Targets.release()
		return
	end
	hidden = if current.Kind == "Boss" or Targets.visible(root.Position + Vector3.new(0, 1.5, 0), current) then 0 else hidden + dt
	if hidden > 3 then
		Targets.release()
	end
end

return Targets
