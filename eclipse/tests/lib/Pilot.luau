--!nonstrict
--[[
	Pilot
	Plays through the real client: turns the camera, holds keys, clicks. Everything it does
	goes through the same input events a person causes.

		local pilot = Pilot.new(world, actor)
		pilot:walkTo(Vector3.new(0, 118, 840), 8)
		pilot:tap(Enum.KeyCode.Q)
		pilot:fight(enemyId, 20)
]]
local roblox = require("@lune/roblox")
local Emulator = require("../emulator/Emulator")

local Enum, Vector3, Vector2 = roblox.Enum, roblox.Vector3, roblox.Vector2
local K = Enum.KeyCode

local Pilot = {}
Pilot.__index = Pilot

function Pilot.new(world, actor)
	local client = actor.client
	local self = setmetatable({ world = world, actor = actor, client = client, emulator = world.emulator }, Pilot)
	world:run(3, function()
		local scripts = client.player:FindFirstChild("PlayerScripts")
		return scripts and scripts:FindFirstChild("Controllers") ~= nil
	end)
	self.c = world.emulator:clientModule(client, `Players/{client.player.Name}/PlayerScripts/Controllers`)
	return self
end

-- Calls client code inside the client's context.
function Pilot:call(callback, ...)
	return self.emulator:call(self.client.context, callback, ...)
end

function Pilot:run(seconds, predicate)
	return self.world:run(seconds, predicate)
end

-- Waits until the character stands in the world and nothing covers the controls.
function Pilot:ready(seconds)
	self:run(seconds or 12, function()
		return self.c.Movement.Root ~= nil and self.c.State.Data ~= nil
	end)
	self:run(0.5)
	if self.c.Cinematics.Playing then
		self:tap(K.Return)
		self:run(2.5)
	end
	return self.c.Movement.Root ~= nil and not self.c.Input.Locked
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
function Pilot:click()
	self.emulator:tap(self.client, Enum.UserInputType.MouseButton1, 0.05)
end

function Pilot:root()
	return self.c.Movement.Root
end
function Pilot:position()
	return self.c.Movement.Root.Position
end

-- Turns the camera with the mouse until it looks along `direction` (flat).
function Pilot:look(direction)
	local camera = self.c.Camera
	for _ = 1, 40 do
		local goal = math.atan2(-direction.X, -direction.Z)
		local off = (goal - camera.yaw() + math.pi) % (math.pi * 2) - math.pi
		if math.abs(off) < 0.02 then
			return true
		end
		local sensitivity = 0.0052 * (0.25 + 1.5 * self.c.Settings.get("Sensitivity"))
		self.emulator:moveMouse(self.client, Vector2.new(math.clamp(-off / sensitivity, -600, 600), 0))
		self:run(0.034)
	end
	return false
end

-- Which way to push the stick, relative to the camera: x right, z back.
function Pilot:stick(x, z)
	self.client.context.input.move = Vector3.new(x, 0, z)
end

-- Waits for a prompt with this action and holds its key until it triggers.
function Pilot:use(action, key)
	self:run(3, function()
		local prompt = self.c.Interaction.Current
		return prompt ~= nil and (not action or prompt.ActionText == action)
	end)
	local prompt = self.c.Interaction.Current
	if not prompt or (action and prompt.ActionText ~= action) then
		return false, prompt and prompt.ActionText
	end
	self:tap(key or K.E, prompt.HoldDuration + 0.1)
	return true
end

-- Stands in front of something, facing it.
function Pilot:standAt(position, distance, from)
	local away = (from or Vector3.new(0, 0, 1)) * Vector3.new(1, 0, 1)
	local spot = position + away.Unit * (distance or 5)
	self.actor:teleport(Vector3.new(spot.X, position.Y + 3, spot.Z), -away.Unit)
	self:run(0.6)
	self:look(-away.Unit)
end

-- Runs towards a point with the forward key. Returns the remaining flat distance.
function Pilot:walkTo(goal, seconds, near)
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
		self:run(0.15)
	end
	self:stick(0, 0)
	return distance
end

-- Fights one enemy with real clicks: walks up, looks at it, swings.
function Pilot:fight(enemy, seconds, options)
	options = options or {}
	local deadline = Emulator.Scheduler.now + seconds
	while Emulator.Scheduler.now < deadline and enemy.Alive and self:root() do
		local offset = enemy.Root.Position - self:position()
		local flat = Vector3.new(offset.X, 0, offset.Z)
		self:look(if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis)
		if flat.Magnitude > 7 + enemy.Radius then
			self:stick(0, -1)
			self:run(0.1)
		else
			self:stick(0, 0)
			self:click()
			self:run(0.12)
		end
		if options.Immortal and self.actor:living() then
			self.actor:state().Health = self.actor:state().MaxHealth
		end
	end
	self:stick(0, 0)
	return not enemy.Alive
end

-- Fails the test for every controller that raised an error.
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
