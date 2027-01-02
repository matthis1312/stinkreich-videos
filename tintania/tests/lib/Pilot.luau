--!nonstrict
--[[
	Pilot
	Plays through the real client: holds keys, moves the mouse, touches the screen, clicks
	buttons. Everything it does goes through the same input events a person causes.

	Roblox' own camera script is not part of the emulator, so the pilot brings a simple one:
	behind the character, at `yaw`, `pitch` and `zoom`.

		local pilot = Pilot.new(world, actor)
		pilot:play()                                   -- through the title screen
		pilot:walkTo(Vector3.new(0, 11, -20), 8)
		pilot:tap(Enum.KeyCode.One)
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Emulator = Harness.Emulator

local Enum, Vector3, Vector2, CFrame = roblox.Enum, roblox.Vector3, roblox.Vector2, roblox.CFrame
local K = Enum.KeyCode

local Pilot = {}
Pilot.__index = Pilot

function Pilot.new(world, actor)
	local client = actor.client
	local self = setmetatable({ world = world, actor = actor, client = client, emulator = world.emulator, yaw = 0, pitch = -0.32, zoom = 15 }, Pilot)
	world:run(5, function()
		local scripts = client.player:FindFirstChild("PlayerScripts")
		return scripts and scripts:FindFirstChild("Controllers") ~= nil
	end)
	self.c = world.emulator:clientModule(client, `Players/{client.player.Name}/PlayerScripts/Controllers`)
	self.camera = client.dm:GetService("Workspace").CurrentCamera
	self:call(function()
		client.dm:GetService("RunService"):BindToRenderStep("PilotCamera", 200, function()
			local root = self:root()
			if root and self.camera.CameraType == Enum.CameraType.Custom then
				local turn = CFrame.Angles(0, self.yaw, 0) * CFrame.Angles(self.pitch, 0, 0)
				local focus = root.Position + Vector3.new(0, 1.5, 0)
				self.camera.CFrame = CFrame.new(focus) * turn * CFrame.new(0, 0, self.zoom)
			end
		end)
	end)
	return self
end

-- Calls client code inside the client's context.
function Pilot:call(callback, ...)
	return self.emulator:call(self.client.context, callback, ...)
end

function Pilot:run(seconds, predicate)
	return self.world:run(seconds, predicate)
end

function Pilot:root()
	return self.c.Movement.Root
end

function Pilot:position()
	return self.c.Movement.Root.Position
end

-- Waits for the title screen and presses Play like anybody would.
function Pilot:play(seconds)
	self:run(seconds or 30, function()
		return self.client.player:GetAttribute("Ready") == true and not self:gui("Loading")
	end)
	self:wake()
	self:run(4, function()
		local button = self:find("Title/Play")
		return button ~= nil and button.Visible
	end)
	local button = self:find("Title/Play")
	if button then
		self:click(button)
		self:run(8, function()
			return not self.c.Interface.Title
		end)
	end
	self:run(0.4)
	return not self.c.Interface.Title and not self.c.Movement.Locked
end

-- Tells the game which device is in front of it, like the first touch of a button does.
function Pilot:wake()
	if self.client.context.input.gamepad then
		self:tap(K.ButtonL3)
	end
	self:run(0.2)
end

function Pilot:gui(name)
	return self.client.player.PlayerGui:FindFirstChild(name)
end

-- A view or something in it: "Hud/Pots" or "Window/Atelier". Every step may lie deeper.
function Pilot:find(path)
	local item = self.client.player.PlayerGui
	for _, name in string.split(path, "/") do
		item = item and item:FindFirstChild(name, true)
	end
	return item
end

function Pilot:click(button)
	if type(button) == "string" then
		local item = self:find(button)
		assert(item, `click: there is no {button}`)
		button = item
	end
	self.emulator:click(self.client, button)
	self:run(0.1)
end

function Pilot:press(key)
	self.emulator:press(self.client, key)
end
function Pilot:release(key)
	self.emulator:release(self.client, key)
end
function Pilot:tap(key, hold)
	self.emulator:tap(self.client, key, hold)
end

-- Holds or releases jump: the space bar, a button, or the engine's own touch button
function Pilot:jump(down)
	local kind = self.c.Device.Kind
	if kind == "Touch" then
		self.client.context.input.jump = down
	elseif down then
		self:press(if kind == "Pad" then K.ButtonA else K.Space)
	else
		self:release(if kind == "Pad" then K.ButtonA else K.Space)
	end
end

-- Turns the camera so that it looks along `direction`.
function Pilot:look(direction)
	if direction.Magnitude > 0.01 then
		self.yaw = math.atan2(-direction.X, -direction.Z)
	end
end

-- Which way to push the stick, relative to the camera: x right, z back.
function Pilot:stick(x, z)
	self.client.context.input.move = Vector3.new(x, 0, z)
end

-- Runs towards a point. Returns the remaining flat distance.
function Pilot:walkTo(goal, seconds, near, each)
	local deadline = Emulator.Scheduler.now + seconds
	local distance = math.huge
	while Emulator.Scheduler.now < deadline and self:root() do
		local offset = goal - self:position()
		local flat = Vector3.new(offset.X, 0, offset.Z)
		distance = flat.Magnitude
		if distance < (near or 3) then
			break
		end
		self:look(flat.Unit)
		self:stick(0, -1)
		if each then
			each(distance)
		end
		self:run(0.1)
	end
	self:stick(0, 0)
	return distance
end

-- Puts the mouse on a point of the world. Returns false if it is not on the screen.
-- Without a mouse what lies in front is meant, so turning the camera has to do.
function Pilot:aim(position)
	if self.c.Device.Kind ~= "Keys" then
		self:look((position - self:position()) * Vector3.new(1, 0, 1))
		self:run(0.05)
		return true
	end
	local point, visible = self.camera:WorldToViewportPoint(position)
	if not visible then
		return false
	end
	local mouse = self.client.context.input.mouse
	self.emulator:moveMouse(self.client, Vector2.new(point.X - mouse.X, point.Y - mouse.Y))
	self:run(0.05)
	return true
end

-- Dips the brush into a pot the way it is done on the device
function Pilot:dip(base)
	local kind = self.c.Device.Kind
	if kind == "Keys" then
		self:tap(({ Red = K.One, Yellow = K.Two, Blue = K.Three })[base])
	elseif kind == "Touch" then
		self:click("Pots/" .. base)
	else
		for _ = 1, 2 do
			if self.c.Brush.Base ~= base then
				self:tap(K.ButtonR1)
				self:run(0.1)
			end
		end
	end
	self:run(0.05)
	return self.c.Brush.Base == base
end

-- One splash: mouse button, right trigger, or a finger on the thing itself
function Pilot:splash(position)
	local kind = self.c.Device.Kind
	if kind == "Keys" then
		self:tap(Enum.UserInputType.MouseButton1, 0.08)
	elseif kind == "Pad" then
		self:tap(K.ButtonR2, 0.08)
	else
		local point, visible = self.camera:WorldToScreenPoint(position)
		if visible then
			self.emulator:touch(self.client, 1, "Began", point.X, point.Y)
			self:run(0.06)
			self.emulator:touch(self.client, 1, "Ended", point.X, point.Y)
		end
	end
end

-- Picks a pot and paints until a thing wants nothing more of it.
function Pilot:paint(object, base, seconds)
	self:dip(base)
	local deadline = Emulator.Scheduler.now + (seconds or 6)
	while Emulator.Scheduler.now < deadline and (object.Left[base] or 0) > 0 do
		self:look((object.Position - self:position()) * Vector3.new(1, 0, 1))
		self:run(0.05)
		self:aim(object.Box.Frame.Position)
		self:splash(object.Box.Frame.Position)
		self:run(0.4)
	end
	return (object.Left[base] or 0) == 0
end

-- Fails the test for every controller or view that raised an error.
function Pilot:healthy(label)
	local clean = true
	for key, count in self.c.Strikes do
		clean = false
		self.world:check(`{label or "client"}: {key} runs without errors`, false, count)
	end
	self.world:check(`{label or "client"}: every controller is healthy`, clean)
	return clean
end

return Pilot
