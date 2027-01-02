--!nonstrict
--[[
	View
	What the camera does beyond Roblox' own script: it trembles with the ground, it widens
	when somebody is fast, and while two people talk it steps aside so that both are seen.

		View.shake(0.5)    1 is strong; can be switched off in the settings
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)

local View = {}

local V = Vector3.new
local WALK, FAST, TALK = 70, 79, 50 -- fields of view
local THERE, BACK = 0.7, 0.4 -- seconds to a conversation and back again

local own = Players.LocalPlayer
local shaking = 0
-- { Object, Side, Time, From, Look, Zoom, Leaving } while the camera belongs to a conversation
local shot: any = nil
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude

function View.shake(strength: number)
	if Client.Settings.get("Shake") then
		shaking = math.max(shaking, strength)
	end
end

local function smooth(share: number): number
	share = math.clamp(share, 0, 1)
	return share * share * (3 - 2 * share)
end

local function head(): Vector3
	return Client.Movement.Root.Position + V(0, 1.5, 0)
end

-- Over the shoulder of the player: the player on one side, whoever speaks in the middle.
-- Returns nil if something stands in the way.
local function frameFor(object: any, side: number): CFrame?
	local me = head()
	local box = object.Box
	local face = box.Frame.Position + V(0, box.Half.Y * 0.4, 0)
	local way = (face - me) * V(1, 0, 1)
	way = if way.Magnitude > 0.5 then way.Unit else Client.Movement.Root.CFrame.LookVector
	local eye = me - way * 4.4 + way:Cross(Vector3.yAxis) * side * 5.2 + V(0, 1.9, 0)
	sight.FilterDescendantsInstances = { own.Character, object.Model }
	local hit = Workspace:Raycast(face, eye - face, sight)
	if hit then
		if hit.Distance < 7 then
			return nil
		end
		eye = hit.Position + (face - eye).Unit * 0.7
	end
	-- A little below the face, because the words cover the lower part of the screen
	return CFrame.lookAt(eye, face - V(0, 1.4, 0))
end

local function begin(object: any)
	local camera = Workspace.CurrentCamera
	local eye = camera.CFrame
	local me = head()
	local way = object.Box.Frame.Position - me
	local right = way:Cross(Vector3.yAxis)
	-- The nearer side first, so that the camera moves as little as possible
	local side = if (eye.Position - me):Dot(right) >= 0 then 1 else -1
	if not frameFor(object, side) then
		side = -side
		if not frameFor(object, side) then
			return
		end
	end
	shot = {
		Object = object,
		Side = side,
		Time = 0,
		From = eye,
		Look = eye.LookVector,
		Zoom = math.clamp((eye.Position - me).Magnitude, 5, 40),
	}
	camera.CameraType = Enum.CameraType.Scriptable
end

local function finish()
	shot = nil
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local function converse(dt: number)
	local camera = Workspace.CurrentCamera
	local speaker = Client.Talk.Speaker
	if not Client.Movement.Root then
		return finish()
	end
	shot.Time += dt
	if speaker and not shot.Leaving then
		shot.Object = speaker
		shot.Goal = frameFor(speaker, shot.Side) or shot.Goal
		if shot.Goal then
			camera.CFrame = shot.From:Lerp(shot.Goal, smooth(shot.Time / THERE))
		end
		return
	elseif not shot.Leaving then
		shot.Leaving = true
		shot.Time = 0
		shot.From = camera.CFrame
	end
	-- Back to where the engine's own script will go on from
	local me = head()
	camera.CFrame = shot.From:Lerp(CFrame.lookAt(me - shot.Look * shot.Zoom, me), smooth(shot.Time / BACK))
	if shot.Time >= BACK then
		finish()
	end
end

function View.Update(dt: number)
	local camera = Workspace.CurrentCamera
	local speaker = Client.Talk.Speaker
	if shot then
		converse(dt)
	elseif speaker and camera.CameraType == Enum.CameraType.Custom and Client.Movement.Root then
		begin(speaker)
	end

	local goal = if speaker then TALK else WALK + (FAST - WALK) * Client.Movement.Fast
	if math.abs(camera.FieldOfView - goal) > 0.05 then
		camera.FieldOfView += (goal - camera.FieldOfView) * math.min(1, dt * 6)
	end

	local humanoid = Client.Movement.Humanoid
	if humanoid and (shaking > 0 or humanoid.CameraOffset ~= Vector3.zero) then
		shaking = math.max(0, shaking - dt * 2.2)
		local t, size = os.clock() * 31, shaking * shaking * 0.9
		humanoid.CameraOffset = V(math.sin(t) * size, math.cos(t * 1.3) * size, 0)
	end
end

return View
