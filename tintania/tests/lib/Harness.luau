--!nonstrict
--[[
	Harness
	Boots the built place in the Roblox emulator that was written for Eclipse, joins players
	and offers short helpers for what tests do all the time.

		local world = Harness.boot({ Client = true })
		local actor = world:join("Ayla")
		actor:teleport(Vector3.new(0, 14, 40))
		world:check("has paint", actor:hand().Red > 0)
		world:finish()
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local stdio = require("@lune/stdio")
local Emulator = require("../../../eclipse/tests/emulator/Emulator")

local Vector3, CFrame, Enum, Vector2 = roblox.Vector3, roblox.CFrame, roblox.Enum, roblox.Vector2

local Harness = {}
Harness.__index = Harness
Harness.Emulator = Emulator

local Actor = {}
Actor.__index = Actor

local function paint(color, text)
	return stdio.color(color) .. text .. stdio.color("reset")
end

-- options: Client (run the real client scripts), Studio, Streaming, Before(emulator)
function Harness.boot(options)
	options = options or {}
	local emulator = Emulator.new(options.Place or process.env.PLACE or "build/test.rbxl", {
		verbose = process.env.VERBOSE == "1",
		studio = options.Studio == true,
		streaming = options.Streaming,
	})
	local self = setmetatable({ emulator = emulator, passed = 0, failed = 0, accounts = {}, started = os.clock(), withClient = options.Client == true }, Harness)
	self.workspace = emulator.dm:GetService("Workspace")
	self.storage = emulator.dm:GetService("ReplicatedStorage")
	if options.Before then
		options.Before(emulator)
	end
	emulator:startServer()
	emulator:run(1)
	self.game = emulator:serverModule("ServerScriptService/GameSystems")
	return self
end

function Harness:config(name)
	return self.emulator:serverModule("ReplicatedStorage/Configurations/" .. name)
end

function Harness:module(name)
	return self.emulator:serverModule("ReplicatedStorage/Modules/" .. name)
end

function Harness:check(label, condition, detail)
	if condition then
		self.passed += 1
		if process.env.VERBOSE == "1" then
			print(paint("green", "  ok  ") .. label)
		end
	else
		self.failed += 1
		print(paint("red", "  FAIL ") .. label .. (if detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	end
	return condition
end

function Harness:note(text)
	print(paint("cyan", "  note ") .. text)
end

function Harness:run(seconds, predicate)
	return self.emulator:run(seconds, predicate)
end

-- Calls server code inside the server's context.
function Harness:server(callback, ...)
	return self.emulator:call(self.emulator.server, callback, ...)
end

function Harness:now()
	return Emulator.Scheduler.now
end

-- Prints the result and exits with a status the runner understands.
function Harness:finish(allowed)
	local errors = 0
	for _, entry in self.emulator:errors() do
		local expected = false
		for _, pattern in allowed or {} do
			expected = expected or string.find(entry.message, pattern) ~= nil
		end
		errors += if expected then 0 else 1
	end
	if errors > 0 then
		self.failed += 1
		print(paint("red", `  FAIL {errors} script error(s)`))
		self.emulator:reportErrors(8)
	end
	print(`  {self.passed} passed, {self.failed} failed, {string.format("%.1f", os.clock() - self.started)}s`)
	process.exit(if self.failed > 0 then 1 else 0)
end

--------------------------------------------------------------------------------
-- PLAYERS
--------------------------------------------------------------------------------
function Harness:join(name, options)
	options = options or {}
	options.name = name
	-- The same name is the same account, also after leaving and coming back
	if not self.accounts[name] then
		local count = 0
		for _ in self.accounts do
			count += 1
		end
		self.accounts[name] = 1001 + count
	end
	options.userId = self.accounts[name]
	options.headless = options.headless == true or not self.withClient
	local client = self.emulator:addClient(options)
	local actor = setmetatable({ world = self, client = client, player = client.serverPlayer, name = name, number = 0 }, Actor)
	self:run(8, function()
		return self.game.DataManager.data(actor.player) ~= nil and actor:root() ~= nil
	end)
	if options.headless then
		actor:send("Ready")
	end
	self:run(0.3)
	return actor
end

local function remote(actor, name)
	return assert(actor.client.dm:GetService("ReplicatedStorage").RemoteEvents:FindFirstChild(name), "no remote " .. name)
end

function Actor:send(name, ...)
	local item, args = remote(self, name), table.pack(...)
	Emulator.Scheduler.spawnIn(self.client.context, function()
		item:FireServer(table.unpack(args, 1, args.n))
	end)
end

-- Records everything the server sends on a remote.
function Actor:listen(name)
	local list = {}
	local item = remote(self, name)
	Emulator.Scheduler.spawnIn(self.client.context, function()
		item.OnClientEvent:Connect(function(...)
			table.insert(list, table.pack(...))
		end)
	end)
	return list
end

function Actor:data()
	return self.world.game.DataManager.data(self.player)
end

function Actor:hand()
	return self.world.game.Painting.Hands[self.player]
end

function Actor:root()
	local character = self.player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function Actor:position()
	return self:root().Position
end

function Actor:teleport(position, facing)
	self.world:server(function()
		self.world.game.PlayerManager.move(self.player, if facing then CFrame.lookAt(position, position + facing) else CFrame.new(position))
	end)
	self.world:run(0.4)
end

-- Fills all pots without a walk to the springs
function Actor:fill(amount)
	local hand = self:hand()
	hand.Red, hand.Yellow, hand.Blue = amount or 12, amount or 12, amount or 12
	if self.world.withClient then
		self.world:server(self.world.game.Painting.tell, self.player)
		self.world:run(0.1)
	end
end

-- Stands next to a thing, on the ground beside it if there is any
function Actor:visit(object)
	local near = object.Box.Frame.Position
	local flat = math.max(object.Box.Half.X, object.Box.Half.Z) + 5
	for index = 0, 11 do
		local angle = index * math.pi / 6
		local spot = near + Vector3.new(math.cos(angle) * flat, 0, math.sin(angle) * flat)
		local hit = self.world:server(function()
			local params = roblox.RaycastParams and roblox.RaycastParams.new() or nil
			return self.world.workspace:Raycast(spot + Vector3.new(0, 14, 0), Vector3.new(0, -60, 0), params)
		end)
		if hit and hit.Position.Y > 0.5 then
			self:teleport(hit.Position + Vector3.new(0, 3.2, 0), (near - spot) * Vector3.new(1, 0, 1))
			return true
		end
	end
	self:teleport(near + Vector3.new(0, object.Box.Half.Y + 4, 0))
	return false
end

-- One splash the way the client sends it
function Actor:splash(object, base, wait)
	self.number += 1
	self:send("Splash", self.number, object and object.Id, base, if object then object.Position or object.Box.Frame.Position else self:position())
	self.world:run(wait or 0.45)
end

-- Gives a thing its colour with honest splashes
function Actor:finishThing(object)
	for base, left in table.clone(object.Left) do
		for _ = 1, left do
			if self:hand()[base] < 1 then
				self:fill()
			end
			self:splash(object, base)
		end
	end
	return object.Done
end

return Harness
