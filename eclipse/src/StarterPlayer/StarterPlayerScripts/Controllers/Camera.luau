--!nonstrict
--[[
	Camera
	Third-person camera: follows over the shoulder, keeps clear of walls, frames a locked
	target, shakes, and hands itself over to cinematics.

		Camera.shake(0.4)                     trauma, 0..1
		Camera.kick(pitch, yaw)               a quick nudge in degrees
		Camera.punch(4)                       widens the view for a moment
		Camera.direct(callback, blend)        callback(dt, time) -> CFrame, fov
		Camera.release(blend)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Spring = require(ReplicatedStorage.Modules.Spring)

local Camera = {}

local player = Players.LocalPlayer
local rad, clamp, damp = math.rad, math.clamp, MathUtil.approach
local V3 = Vector3.new

local PITCH_MIN, PITCH_MAX = rad(-68), rad(62)
local ZOOM_MIN, ZOOM_MAX = 7, 21
local BASE_FOV = 68

Camera.CFrame = CFrame.new()
Camera.FieldOfView = BASE_FOV
Camera.Directed = false -- a cinematic is in control

local yaw, pitch = 0, rad(-12)
local wanted, distance = 12.5, 12.5
local pivot = Vector3.zero
local idle = 0 -- seconds without the player touching the camera
local trauma = 0
local fov = BASE_FOV
local nudge = Spring.new(Vector3.zero, 3.4, 0.55)
local widen = Spring.new(0, 2.6, 0.7)
local clock = 0
local speedFov = 0
local faded = 0

type Director = { Callback: (number, number) -> (CFrame, number?), Time: number, Blend: number }
local director: Director? = nil
local handover = 1 -- 0..1 progress of the blend between player view and director
local handoverTime = 0.001
local handoverFrom = CFrame.new()
local handoverFov = BASE_FOV

--------------------------------------------------------------------------------
-- FEEDBACK
--------------------------------------------------------------------------------
-- `position` makes the shake weaker with distance.
function Camera.shake(amount: number, position: Vector3?)
	if position then
		amount *= clamp(1 - (position - Camera.CFrame.Position).Magnitude / 130, 0, 1)
	end
	trauma = math.min(trauma + amount, 1)
end

function Camera.kick(up: number, side: number, roll: number?)
	nudge:Impulse(V3(rad(up), rad(side), rad(roll or 0)) * 22)
end

function Camera.punch(degrees: number)
	widen:Impulse(degrees * 30)
end

function Camera.zoom(amount: number)
	wanted = clamp(wanted + amount, ZOOM_MIN, ZOOM_MAX)
end

--------------------------------------------------------------------------------
-- QUERIES
--------------------------------------------------------------------------------
function Camera.yaw(): number
	return yaw
end

-- Flat unit vector the camera looks along.
function Camera.forward(): Vector3
	return V3(-math.sin(yaw), 0, -math.cos(yaw))
end

-- Turns an input vector (x right, y back) into a world direction.
function Camera.toWorld(move: Vector2): Vector3
	local forward = Camera.forward()
	return forward * -move.Y + V3(-forward.Z, 0, forward.X) * move.X
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.IgnoreWater = true
sight.RespectCanCollide = true

local function solid(): RaycastParams
	sight.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions, Workspace.InteractiveObjects }
	return sight
end

-- The point in the world under the middle of the screen, at most `range` from the player.
function Camera.aim(range: number): Vector3
	local origin, look = Camera.CFrame.Position, Camera.CFrame.LookVector
	local reach = range + distance
	local hit = Workspace:Raycast(origin, look * reach, solid())
	local point = if hit then hit.Position else origin + look * reach
	local root = Client.Movement.Root
	if root then
		local offset = point - root.Position
		if offset.Magnitude > range then
			point = root.Position + offset.Unit * range
		end
	end
	return point
end

-- The farthest point on the way from `from` to `to` that no wall hides. Directors use it
-- to keep their shots out of the scenery.
function Camera.clear(from: Vector3, to: Vector3): Vector3
	local offset = to - from
	if offset.Magnitude < 0.1 then
		return to
	end
	local hit = Workspace:Spherecast(from, 0.4, offset, solid())
	return if hit then from + offset.Unit * math.max((hit.Distance or offset.Magnitude) - 0.3, 0.5) else to
end

-- Faces a direction at once (after teleports and cinematics).
function Camera.face(direction: Vector3, tilt: number?)
	yaw = MathUtil.yawOf(direction)
	pitch = rad(tilt or -10)
	local root = Client.Movement.Root
	if root then
		pivot = root.Position + V3(0, 2.2, 0)
	end
	distance = wanted
end

--------------------------------------------------------------------------------
-- DIRECTION
--------------------------------------------------------------------------------
function Camera.direct(callback: (number, number) -> (CFrame, number?), blend: number?)
	handoverFrom, handoverFov = Camera.CFrame, Camera.FieldOfView
	handoverTime = math.max(blend or 0, 0.001)
	handover = 0
	director = { Callback = callback, Time = 0, Blend = handoverTime }
	Camera.Directed = true
end

function Camera.release(blend: number?)
	if not director then
		return
	end
	handoverFrom, handoverFov = Camera.CFrame, Camera.FieldOfView
	handoverTime = math.max(blend or 0.8, 0.001)
	handover = 0
	director = nil
	Camera.Directed = false
end

--------------------------------------------------------------------------------
-- FOLLOWING THE PLAYER
--------------------------------------------------------------------------------
local function turn(dt: number, root: BasePart)
	local settings = Client.Settings
	local delta = Client.Input.takeLook(dt) * (0.25 + 1.5 * settings.get("Sensitivity"))
	if settings.get("InvertY") then
		delta = Vector2.new(delta.X, -delta.Y)
	end
	local target = Client.Targets.Lock
	if target then
		Client.Targets.flick(delta.X, dt)
		local to = Client.Targets.center(target) - pivot
		local flat = math.max(V3(to.X, 0, to.Z).Magnitude, 4)
		-- Look slightly down on both fighters; a giant pulls the view up
		local tilt = clamp(math.atan2(to.Y * 0.55, flat) - rad(9), rad(-38), rad(24))
		yaw = MathUtil.lerpAngle(yaw, MathUtil.yawOf(to), 1 - math.exp(-7.5 * dt))
		pitch = damp(pitch, tilt, 5, dt)
		idle = 0
		return
	end
	if delta.Magnitude > 1e-4 then
		yaw = (yaw - delta.X) % (math.pi * 2)
		pitch = clamp(pitch + delta.Y, PITCH_MIN, PITCH_MAX)
		idle = 0
		return
	end
	idle += dt
	-- Without a mouse, drift back behind a running character
	if Client.Input.Device ~= "Keyboard" and idle > 1 then
		local velocity = root.AssemblyLinearVelocity
		local flat = V3(velocity.X, 0, velocity.Z)
		if flat.Magnitude > 8 then
			local off = MathUtil.angleDelta(yaw, MathUtil.yawOf(flat))
			if math.abs(off) < rad(150) then
				yaw += off * (1 - math.exp(-0.9 * math.min(idle - 1, 1) * dt))
			end
			pitch = damp(pitch, rad(-12), 0.6, dt)
		end
	end
end

local function follow(dt: number): (CFrame, number)
	local root: BasePart? = Client.Movement.Root
	if not root then
		return Camera.CFrame, BASE_FOV
	end
	turn(dt, root)
	local target = Client.Targets.Lock
	local goal = root.Position + V3(0, 2.2, 0)
	local reach = wanted
	if target then
		local to = Client.Targets.center(target) - goal
		goal += V3(to.X, to.Y * 0.5, to.Z) * 0.16
		reach = math.max(wanted, 11) + math.min(target.Height * 0.32, 8)
	end
	if (goal - pivot).Magnitude > 40 then
		pivot = goal
	end
	-- Quick sideways, lazier up and down so steps and hops stay calm
	local flat = 1 - math.exp(-22 * dt)
	local upright = 1 - math.exp(-(if math.abs(goal.Y - pivot.Y) > 5 then 22 else 11) * dt)
	pivot = V3(pivot.X + (goal.X - pivot.X) * flat, pivot.Y + (goal.Y - pivot.Y) * upright, pivot.Z + (goal.Z - pivot.Z) * flat)

	local frame = CFrame.new(pivot) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local shoulder = 1.5 * clamp(reach / 12, 0.6, 1.2)
	local offset = frame:VectorToWorldSpace(V3(shoulder, 0.35, reach))
	local hit = Workspace:Spherecast(pivot, 0.45, offset, solid())
	local free = if hit then math.max((hit.Distance or (hit.Position - pivot).Magnitude) / offset.Magnitude * reach - 0.1, 0.6) else reach
	distance = damp(distance, free, if free < distance then 34 else 5, dt)

	local speed = Client.Movement.speedFactor()
	speedFov = damp(speedFov, speed * 8, 5, dt)
	return frame * CFrame.new(shoulder * distance / reach, 0.35 * distance / reach, distance), BASE_FOV + speedFov
end

-- The body turns transparent before the camera ends up inside it.
local function fadeBody()
	local amount = if Camera.Directed then 0 else clamp((4.2 - distance) / 2.4, 0, 0.95)
	if math.abs(amount - faded) < 0.02 then
		return
	end
	faded = amount
	local character = player.Character
	if character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then
				(part :: any).LocalTransparencyModifier = amount
			end
		end
	end
end

local function shaken(frame: CFrame, dt: number): CFrame
	trauma = math.max(trauma - dt * 1.5, 0)
	local offset = nudge:Step(dt)
	local strength = Client.Settings.get("CameraShake")
	if strength <= 0 then
		return frame
	end
	local amount = trauma * trauma * strength
	if amount > 1e-4 then
		local t = clock * 19
		frame *= CFrame.new(math.noise(t, 1.7) * amount * 0.7, math.noise(t, 9.1) * amount * 0.7, 0)
		frame *= CFrame.Angles(math.noise(t, 21.3) * amount * 0.07, math.noise(t, 33.9) * amount * 0.07, math.noise(t, 47.2) * amount * 0.09)
	end
	return frame * CFrame.Angles(offset.X * strength, offset.Y * strength, offset.Z * strength)
end

function Camera.Update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	clock += dt
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local frame, view
	if director then
		director.Time += dt
		local result, degrees = director.Callback(dt, director.Time)
		frame, view = result or Camera.CFrame, degrees or BASE_FOV
		Client.Input.takeLook(dt)
	else
		frame, view = follow(dt)
	end
	if handover < 1 then
		handover = math.min(handover + dt / handoverTime, 1)
		local alpha = Easing.InOutSine(handover)
		frame = handoverFrom:Lerp(frame, alpha)
		view = handoverFov + (view - handoverFov) * alpha
	end
	fov = view
	Camera.CFrame = frame
	Camera.FieldOfView = fov
	camera.CFrame = shaken(frame, dt)
	camera.Focus = CFrame.new(pivot)
	camera.FieldOfView = clamp(fov + widen:Step(dt), 30, 110)
	fadeBody()
end

return Camera
