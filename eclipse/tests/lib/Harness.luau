--!nonstrict
--[[
	Harness
	Shared by every spec: boots the built place in the emulator, joins players, and offers
	short helpers for the things tests do all the time.

		local world = Harness.boot({ Regions = "FallenKingdom" })
		local actor = world:join("Ayla", "Shadow")
		actor:teleport(Vector3.new(...))
		world:run(2)
		world:check("health is full", actor.state.Health == actor.state.MaxHealth)
		world:finish()
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local stdio = require("@lune/stdio")
local Emulator = require("../emulator/Emulator")

local Harness = {}
Harness.__index = Harness
Harness.Emulator = Emulator

local Actor = {}
Actor.__index = Actor

local function paint(color, text)
	return stdio.color(color) .. text .. stdio.color("reset")
end

-- options: Place, Regions ("A,B" or nil for all), Terrain (false to skip), Verbose, Studio,
-- Streaming, Before(emulator) runs ahead of the server scripts, Client (true to run the
-- real client scripts of every player who joins; server specs leave them out)
function Harness.boot(options)
	options = options or {}
	local place = options.Place or process.env.ECLIPSE_PLACE or "build/test.rbxl"
	local emulator = Emulator.new(place, {
		verbose = options.Verbose or process.env.VERBOSE == "1",
		studio = options.Studio ~= false,
		streaming = options.Streaming,
	})
	local self = setmetatable({ emulator = emulator, passed = 0, failed = 0, actors = {}, accounts = {}, started = os.clock() }, Harness)
	local workspace = emulator.dm:GetService("Workspace")
	self.workspace = workspace
	self.withClient = options.Client == true
	if options.Regions then
		workspace:SetAttribute("BuildRegions", options.Regions)
	end
	if options.Terrain == false then
		workspace:SetAttribute("BuildTerrain", false)
	end
	if options.Before then
		options.Before(emulator)
	end
	emulator:startServer()
	if options.Wait ~= false then
		emulator:run(120, function()
			return workspace:GetAttribute("WorldReady")
		end)
		self:check("world is built", workspace:GetAttribute("WorldReady") == true)
	end
	self.services = emulator:serverModule("ServerScriptService/Services")
	return self
end

function Harness:config(name)
	return self.emulator:serverModule("ReplicatedStorage/Configurations/" .. name)
end

function Harness:shared(name)
	return self.emulator:serverModule("ReplicatedStorage/Shared/" .. name)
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

-- Prints the result and exits with a status the runner understands.
function Harness:finish(allowed)
	local errors = 0
	for _, entry in self.emulator:errors() do
		local expected = false
		for _, pattern in allowed or {} do
			expected = expected or string.find(entry.message, pattern) ~= nil
		end
		if not expected then
			errors += 1
		end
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
-- Joins a client. With `school` the player also spawns.
function Harness:join(name, school, options)
	options = options or {}
	options.name = name
	-- The same name is the same account, also after leaving and coming back
	self.accounts[name] = self.accounts[name] or 1000 + (function()
		local count = 0
		for _ in self.accounts do
			count += 1
		end
		return count
	end)()
	options.userId = self.accounts[name]
	options.headless = not self.withClient
	local client = self.emulator:addClient(options)
	local actor = setmetatable({ world = self, client = client, player = client.serverPlayer, received = {}, name = name }, Actor)
	table.insert(self.actors, actor)
	self:run(6, function()
		return self.services.PlayerData.data(actor.player) ~= nil
	end)
	if school then
		actor:spawn(school)
	end
	return actor
end

function Actor:send(name, ...)
	local remote = self.client.dm:GetService("ReplicatedStorage").Remotes:FindFirstChild(name)
	assert(remote, "no remote " .. name)
	local args = table.pack(...)
	Emulator.Scheduler.spawnIn(self.client.context, function()
		remote:FireServer(table.unpack(args, 1, args.n))
	end)
end

-- Records everything the server sends on a remote.
function Actor:listen(name)
	local list = {}
	self.received[name] = list
	local remote = self.client.dm:GetService("ReplicatedStorage").Remotes:FindFirstChild(name)
	Emulator.Scheduler.spawnIn(self.client.context, function()
		remote.OnClientEvent:Connect(function(...)
			table.insert(list, table.pack(...))
		end)
	end)
	return list
end

function Actor:spawn(school)
	self:send("ClientReady")
	self:send("RequestSpawn", school)
	self.world:run(12, function()
		return self:living() ~= nil
	end)
	return self:living() ~= nil
end

function Actor:living()
	return self.world.services.CombatService.living(self.player)
end

function Actor:state()
	return self.world.services.CombatService.state(self.player)
end

function Actor:data()
	return self.world.services.PlayerData.data(self.player)
end

function Actor:root()
	return self.player.Character and self.player.Character.PrimaryPart
end

function Actor:position()
	return self:root().Position
end

function Actor:teleport(position, facing)
	local frame = if facing then roblox.CFrame.lookAt(position, position + facing) else roblox.CFrame.new(position)
	self.world:server(function()
		self.world.services.WorldService.moveCharacter(self.player, frame)
	end)
	self.world:run(0.3)
end

-- Levels the player and puts strong enough gear on them.
function Actor:level(level, weapon, armor)
	local services = self.world.services
	self.world:server(function()
		services.PlayerData.set(self.player, "Level", level)
		self.player:SetAttribute("Level", level)
		services.PlayerData.set(self.player, "SkillPoints", level)
		services.PlayerData.set(self.player, "AttributePoints", (level - 1) * 3)
		for slot, id in { Weapon = weapon, Armor = armor } do
			local uid = services.InventoryService.grant(self.player, id, 1, true)
			services.PlayerData.set(self.player, "Equipment." .. slot, uid)
		end
		services.ProgressionService.refresh(self.player)
		services.CombatService.restore(self.player)
	end)
end

--[[
	Fights like a careful human with perfect knowledge of cadence: walks to the target,
	chains light attacks and claims the hit when the blade connects.
	Returns true when the target died within `seconds`.
]]
function Actor:fight(target, seconds, options)
	options = options or {}
	local world = self.world
	local services = world.services
	local Combat = world:config("CombatConfig")
	local index = 0
	local deadline = Emulator.Scheduler.now + seconds
	while Emulator.Scheduler.now < deadline do
		if not target.Alive then
			return true
		end
		local state = self:living()
		if not state then
			return false
		end
		local stats = services.ProgressionService.stats(self.player)
		local moveset = Combat.Movesets[stats.WeaponType]
		index = index % #moveset.Light + 1
		local step = moveset.Light[index]
		local offset = target.Root.Position - self:position()
		local flat = roblox.Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude > step.Range + target.Radius - 1 then
			local to = target.Root.Position - flat.Unit * (target.Radius + 3) + roblox.Vector3.new(0, 3, 0)
			self:teleport(to, flat.Unit)
			offset = target.Root.Position - self:position()
			flat = roblox.Vector3.new(offset.X, 0, offset.Z)
		end
		local yaw = math.atan2(-flat.X, -flat.Z)
		self:send("Attack", "Light", index, yaw)
		world:run(step.Hit / stats.AttackSpeed)
		self:send("AttackHit", { target.Id }, yaw)
		world:run(math.max(step.Chain - step.Hit, 0.02) / stats.AttackSpeed + 0.01)
		if options.Immortal and self:living() then
			self:state().Health = self:state().MaxHealth
		end
	end
	return not target.Alive
end

-- Nearest live enemy, optionally of one kind.
function Harness:enemyNear(position, radius, id)
	local best, distance = nil, radius
	for _, enemy in self.services.EnemyService.All do
		if enemy.Alive and (not id or enemy.Config.Id == id) then
			local gap = (enemy.Position - position).Magnitude
			if gap < distance then
				best, distance = enemy, gap
			end
		end
	end
	return best
end

return Harness
