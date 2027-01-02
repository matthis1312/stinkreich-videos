--!nonstrict
--[[
	Emulator
	Boots a built place file: one server DataModel plus any number of clients, each with
	its own scripts, input, camera and character physics, advanced frame by frame.
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local stdio = require("@lune/stdio")

local Scheduler = require("./Scheduler")
local Signals = require("./Signals")
local Hits = require("./Hits")
local Instances = require("./Instances")
local Spatial = require("./Spatial")
local Types = require("./Types")
local Layout = require("./Layout")
require("./Methods")
local Services = require("./Services")
local Replication = require("./Replication")
local Prompts = require("./Prompts")

local Enum = roblox.Enum :: any
local CFrame, Vector3, Vector2 = roblox.CFrame, roblox.Vector3, roblox.Vector2

Instances.spatial = Spatial
Instances.replicator = Replication

local Emulator = {}
Emulator.__index = Emulator
Emulator.Scheduler = Scheduler
Emulator.Instances = Instances
Emulator.Spatial = Spatial
Emulator.Services = Services
Emulator.Replication = Replication
Emulator.Layout = Layout

local realClock = os.clock

--------------------------------------------------------------------------------
-- Place loading
--------------------------------------------------------------------------------
local SCRIPT_CLASSES = { ModuleScript = true, Script = true, LocalScript = true }

-- References between instances of the place file (PrimaryPart, Part0, CurrentCamera ...) can
-- only be set once both ends exist. Lune hands out a new handle every time, so the partner
-- is found by comparing handles: first inside the holder, then around it.
local sources, references = {}, {}

local function partner(node, target)
	if sources[node] == target then
		return node
	end
	for _, child in node.__children do
		local found = partner(child, target)
		if found then
			return found
		end
	end
	return nil
end

local function connectReferences()
	for _, entry in references do
		local copy, prop, target = entry[1], entry[2], entry[3]
		local node = copy
		while node do
			local found = partner(node, target)
			if found then
				copy.__p[prop] = found
				break
			end
			node = rawget(node, "__parent")
		end
	end
	sources, references = {}, {}
end

local function convert(source, parent, dm)
	local copy = Instances.construct(source.ClassName)
	sources[copy] = source
	copy.__dm = dm
	copy.__p.Name = source.Name
	local class = copy.__c
	if SCRIPT_CLASSES[source.ClassName] then
		copy.__source = source.Source
		if source.ClassName ~= "ModuleScript" then
			local ok, context = pcall(function()
				return source.RunContext
			end)
			copy.__p.RunContext = ok and context or Enum.RunContext.Legacy
			local okDisabled, disabled = pcall(function()
				return source.Disabled
			end)
			copy.__p.Disabled = okDisabled and disabled or false
		end
	else
		for prop in class.props do
			if prop == "Parent" or prop == "Name" or prop == "ClassName" or class.readonly[prop] or class.virtual[prop] then
				continue
			end
			local ok, value = pcall(function()
				return source[prop]
			end)
			if ok and typeof(value) == "Instance" then
				table.insert(references, { copy, prop, value })
			elseif ok and value ~= nil and class.check[prop](value) then
				copy.__p[prop] = value
			end
		end
		if class.ancestors.BasePart then
			copy.__p.CFrame = source.CFrame
			copy.__p.__Size = source.Size
		end
	end
	for name, value in source:GetAttributes() do
		copy.__attrs[name] = value
	end
	for _, tag in source:GetTags() do
		copy.__tags[tag] = true
	end
	for _, child in source:GetChildren() do
		if Instances.api.classes[child.ClassName] then
			convert(child, copy, dm)
		end
	end
	if parent then
		if class.ancestors.Terrain and Instances.workspaceOf(parent) then
			local existing = parent:FindFirstChildOfClass("Terrain")
			if existing then
				Instances.setParent(existing, nil)
			end
		end
		Instances.setParent(copy, parent)
	end
	return copy
end

local function newDataModel(context)
	local dm = Instances.construct("DataModel")
	dm.__p.Name = "Game"
	dm.__tagIndex, dm.__tagAdded, dm.__tagRemoved = {}, {}, {}
	dm.__closers = {}
	dm.__context = context
	dm.__dm = dm
	context.dm = dm
	return dm
end

--------------------------------------------------------------------------------
-- Script environments
--------------------------------------------------------------------------------
local datatypes = {
	"Axes", "BrickColor", "CFrame", "Color3", "ColorSequence", "ColorSequenceKeypoint", "Content", "Faces", "Font",
	"NumberRange", "NumberSequence", "NumberSequenceKeypoint", "PhysicalProperties", "Ray", "Rect", "Region3",
	"Region3int16", "UDim", "UDim2", "Vector2", "Vector2int16", "Vector3", "Vector3int16",
}

local taskLibrary = {
	spawn = Scheduler.spawn,
	defer = Scheduler.defer,
	delay = Scheduler.delay,
	wait = Scheduler.wait,
	cancel = Scheduler.cancel,
	synchronize = function() end,
	desynchronize = function() end,
}

local osLibrary = {
	clock = function()
		return Scheduler.now
	end,
	time = function(value)
		if value then
			return os.time(value)
		end
		return math.floor(1_790_000_000 + Scheduler.now)
	end,
	date = function(format, time)
		return os.date(format, time or math.floor(1_790_000_000 + Scheduler.now))
	end,
	difftime = function(a, b)
		return a - b
	end,
}

local instanceLibrary = { new = Instances.new }

function Emulator:environment(context, script)
	local environment = {
		game = context.dm,
		workspace = context.dm:GetService("Workspace"),
		script = script,
		Instance = instanceLibrary,
		Enum = Enum,
		task = taskLibrary,
		os = osLibrary,
		time = function()
			return Scheduler.now - 100
		end,
		tick = function()
			return 1_790_000_000 + Scheduler.now
		end,
		typeof = Instances.typeOf,
		TweenInfo = Types.TweenInfo,
		Random = Types.Random,
		RaycastParams = Types.RaycastParams,
		Path2DControlPoint = Types.Path2DControlPoint,
		OverlapParams = Types.OverlapParams,
		DateTime = {
			now = function()
				local seconds = 1_790_000_000 + Scheduler.now
				return {
					UnixTimestamp = math.floor(seconds),
					UnixTimestampMillis = math.floor(seconds * 1000),
					ToUniversalTime = function()
						return os.date("!*t", math.floor(seconds))
					end,
				}
			end,
		},
		shared = context.shared,
		print = function(...)
			self:log("print", context, ...)
		end,
		warn = function(...)
			self:log("warn", context, ...)
		end,
		require = function(module)
			return self:require(context, module)
		end,
		settings = function()
			error("settings() is not available to game scripts")
		end,
	}
	for _, name in datatypes do
		environment[name] = (roblox :: any)[name]
	end
	environment.wait = function()
		error("wait() is deprecated; use task.wait()")
	end
	environment.spawn = function()
		error("spawn() is deprecated; use task.spawn()")
	end
	environment.delay = function()
		error("delay() is deprecated; use task.delay()")
	end
	return environment
end

local compiled = {}
function Emulator:load(context, script)
	local source = rawget(script, "__source")
	if not source then
		error(`{Instances.fullName(script)} has no source`)
	end
	local name = Instances.fullName(script)
	local bytecode = compiled[source]
	if not bytecode then
		bytecode = luau.compile(source, { optimizationLevel = 1, debugLevel = 2 })
		compiled[source] = bytecode
	end
	return luau.load(bytecode, {
		debugName = name,
		environment = self:environment(context, script),
		injectGlobals = true,
		codegenEnabled = string.find(source, "--!native", 1, true) ~= nil,
	})
end

function Emulator:require(context, module)
	if not Instances.isInstance(module) then
		error(`Attempted to call require with invalid argument(s): {Instances.typeOf(module)}`, 3)
	end
	if not module:IsA("ModuleScript") then
		error(`Attempted to call require on a {module.ClassName}`, 3)
	end
	local entry = context.modules[module]
	if entry then
		if entry.loading then
			if entry.thread == coroutine.running() then
				error(`Requested module was required recursively: {Instances.fullName(module)}`, 3)
			end
			local started = Scheduler.now
			while entry.loading do
				Scheduler.wait(1 / 60)
				if Scheduler.now - started > 60 then
					error(`Module {Instances.fullName(module)} never finished loading (circular require?)`, 3)
				end
			end
		end
		if entry.failed then
			error("Requested module experienced an error while loading", 3)
		end
		return entry.value
	end
	entry = { loading = true, thread = coroutine.running() }
	context.modules[module] = entry
	local mock = rawget(module, "__mock")
	local results
	if mock then
		results = { true, mock }
	else
		local chunk = self:load(context, module)
		local stack = context.requireStack
		for _, item in stack do
			if item == module then
				error(`Circular require of {Instances.fullName(module)}`)
			end
		end
		results = table.pack(xpcall(chunk, function(message)
			return { message = message, trace = debug.traceback(nil, 2) }
		end))
	end
	entry.loading = false
	if not results[1] then
		entry.failed = true
		local failure = results[2]
		if type(failure) == "table" and failure.message then
			table.insert(Scheduler.errors, {
				message = tostring(failure.message),
				trace = failure.trace,
				context = context.name,
				time = Scheduler.now,
			})
			if self.verbose then
				self:log("error", context, tostring(failure.message))
			end
		end
		error(`Requested module experienced an error while loading: {Instances.fullName(module)}`, 3)
	end
	if results[2] == nil then
		entry.failed = true
		error(`Module code did not return exactly one value: {Instances.fullName(module)}`, 3)
	end
	entry.value = results[2]
	return entry.value
end

function Emulator:runScript(context, script)
	if script.Disabled or rawget(script, "__started") then
		return
	end
	script.__started = true
	local chunk = self:load(context, script)
	Scheduler.spawnIn(context, chunk)
end

function Emulator:runDescendantScripts(context, root, class)
	for _, descendant in root:GetDescendants() do
		if descendant.ClassName == class then
			self:runScript(context, descendant)
		end
	end
end

--------------------------------------------------------------------------------
-- Logging
--------------------------------------------------------------------------------
function Emulator:log(kind, context, ...)
	local parts = table.pack(...)
	for index = 1, parts.n do
		parts[index] = tostring(parts[index])
	end
	local text = table.concat(parts, " ")
	table.insert(self.output, { kind = kind, context = context.name, text = text, time = Scheduler.now })
	if self.verbose then
		local color = if kind == "warn" then "yellow" elseif kind == "error" then "red" else "white"
		-- Not stdio.write: that one yields to Lune's own scheduler and would park the game thread
		print(`{stdio.color(color)}[{string.format("%.2f", Scheduler.now - 100)} {context.name}] {text}{stdio.color("reset")}`)
	end
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------
local function newContext(name, emulator)
	return {
		name = name,
		emulator = emulator,
		modules = {},
		requireStack = {},
		shared = {},
		tweens = {},
		renderSteps = {},
		actions = {},
	}
end

function Emulator.new(placePath, options)
	options = options or {}
	Scheduler.reset()
	Replication.clients = {}
	Replication.stats = { events = 0, bytes = 0, byRemote = {}, properties = 0 }
	Instances.resetClasses()
	local self = setmetatable({
		verbose = options.verbose or false,
		output = {},
		clients = {},
		dt = options.dt or 1 / 60,
		cpu = { server = 0, client = 0 },
	}, Emulator)
	Services.studio = options.studio or false
	if options.streaming ~= nil then
		Replication.streaming = options.streaming
	end

	local server = newContext("Server", self)
	server.isClient = false
	self.server = server
	local dm = newDataModel(server)
	Replication.setServer(dm)
	Scheduler.context = server
	local place = roblox.deserializePlace(fs.readFile(placePath))
	for _, service in place:GetChildren() do
		if Instances.api.classes[service.ClassName] then
			convert(service, dm, dm)
		end
	end
	connectReferences()
	dm.__loaded = true
	local workspace = dm:GetService("Workspace")
	if not workspace:FindFirstChildOfClass("Terrain") then
		local terrain = Instances.construct("Terrain")
		terrain.__dm = dm
		terrain.Parent = workspace
	end
	for _, name in { "Players", "Lighting", "ReplicatedStorage", "ReplicatedFirst", "StarterGui", "StarterPlayer", "SoundService", "ServerStorage", "ServerScriptService" } do
		dm:GetService(name)
	end
	self.dm = dm
	return self
end

function Emulator:startServer()
	Scheduler.context = self.server
	self:runDescendantScripts(self.server, self.dm:GetService("ServerScriptService"), "Script")
	Scheduler.flush()
end

--------------------------------------------------------------------------------
-- Characters
--------------------------------------------------------------------------------
local R15 = {
	{ "LowerTorso", "HumanoidRootPart", "Root", Vector3.new(2, 0.4, 1), CFrame.new(0, -1, 0), CFrame.new(0, -0.2, 0) },
	{ "UpperTorso", "LowerTorso", "Waist", Vector3.new(2, 1.6, 1), CFrame.new(0, 0.2, 0), CFrame.new(0, -0.8, 0) },
	{ "Head", "UpperTorso", "Neck", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 0.8, 0), CFrame.new(0, -0.6, 0) },
	{ "LeftUpperArm", "UpperTorso", "LeftShoulder", Vector3.new(1, 1.17, 1), CFrame.new(-1, 0.563, 0), CFrame.new(0.5, 0.394, 0) },
	{ "LeftLowerArm", "LeftUpperArm", "LeftElbow", Vector3.new(1, 1.05, 1), CFrame.new(0, -0.334, 0), CFrame.new(0, 0.259, 0) },
	{ "LeftHand", "LeftLowerArm", "LeftWrist", Vector3.new(1, 0.3, 1), CFrame.new(0, -0.501, 0), CFrame.new(0, 0.125, 0) },
	{ "RightUpperArm", "UpperTorso", "RightShoulder", Vector3.new(1, 1.17, 1), CFrame.new(1, 0.563, 0), CFrame.new(-0.5, 0.394, 0) },
	{ "RightLowerArm", "RightUpperArm", "RightElbow", Vector3.new(1, 1.05, 1), CFrame.new(0, -0.334, 0), CFrame.new(0, 0.259, 0) },
	{ "RightHand", "RightLowerArm", "RightWrist", Vector3.new(1, 0.3, 1), CFrame.new(0, -0.501, 0), CFrame.new(0, 0.125, 0) },
	{ "LeftUpperLeg", "LowerTorso", "LeftHip", Vector3.new(1, 1.217, 1), CFrame.new(-0.5, -0.2, 0), CFrame.new(0, 0.421, 0) },
	{ "LeftLowerLeg", "LeftUpperLeg", "LeftKnee", Vector3.new(1, 1.193, 1), CFrame.new(0, -0.401, 0), CFrame.new(0, 0.379, 0) },
	{ "LeftFoot", "LeftLowerLeg", "LeftAnkle", Vector3.new(1, 0.3, 1), CFrame.new(0, -0.547, 0), CFrame.new(0, 0.1, 0) },
	{ "RightUpperLeg", "LowerTorso", "RightHip", Vector3.new(1, 1.217, 1), CFrame.new(0.5, -0.2, 0), CFrame.new(0, 0.421, 0) },
	{ "RightLowerLeg", "RightUpperLeg", "RightKnee", Vector3.new(1, 1.193, 1), CFrame.new(0, -0.401, 0), CFrame.new(0, 0.379, 0) },
	{ "RightFoot", "RightLowerLeg", "RightAnkle", Vector3.new(1, 0.3, 1), CFrame.new(0, -0.547, 0), CFrame.new(0, 0.1, 0) },
}
Emulator.R15 = R15

function Emulator:buildCharacter(name)
	local character = Instances.new("Model")
	character.Name = name
	local root = Instances.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = character
	local parts = { HumanoidRootPart = root }
	for _, row in R15 do
		local part = Instances.new(if row[1] == "Head" then "Part" else "MeshPart")
		part.Name = row[1]
		part.Size = row[4]
		part.CanCollide = false
		part.Color = roblox.Color3.fromRGB(180, 150, 130)
		part.Parent = character
		parts[row[1]] = part
		local motor = Instances.new("Motor6D")
		motor.Name = row[3]
		motor.Part0 = parts[row[2]]
		motor.Part1 = part
		motor.C0 = row[5]
		motor.C1 = row[6]
		motor.Parent = part
	end
	character.PrimaryPart = root
	local humanoid = Instances.new("Humanoid")
	local starter = self.dm:GetService("StarterPlayer")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 2
	humanoid.WalkSpeed = starter.CharacterWalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = starter.CharacterJumpHeight
	humanoid.Parent = character
	local animator = Instances.new("Animator")
	animator.Parent = humanoid
	return character
end

function Emulator.solveMotors(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, row in R15 do
		local part = character:FindFirstChild(row[1])
		local motor = part and part:FindFirstChild(row[3])
		if motor and motor.Part0 then
			Instances.setCFrame(part, motor.Part0.CFrame * motor.C0 * motor.Transform * motor.C1:Inverse())
		end
	end
	-- Welded extras (weapons, armor) follow their Part0
	for _, descendant in character:GetDescendants() do
		if descendant.__c.name == "Weld" and descendant.Part0 and descendant.Part1 then
			Instances.setCFrame(descendant.Part1, descendant.Part0.CFrame * descendant.C0 * descendant.C1:Inverse())
		elseif descendant.__c.name == "Motor6D" and not descendant.Part1.__p.__r15 and descendant.Parent and descendant.Parent.Name == "Weapon" then
			Instances.setCFrame(
				descendant.Part1,
				descendant.Part0.CFrame * descendant.C0 * descendant.Transform * descendant.C1:Inverse()
			)
		end
	end
end

-- Things that are welded to a character without being a part of it, such as tools in a
-- folder of their own. Inside characters solveMotors has already done this.
function Emulator.solveWelds(dm)
	local holds = {}
	for weld in Instances.welds do
		local one, two = weld.Part0, weld.Part1
		if one and two and weld.Enabled and not two.Anchored and rawget(weld, "__dm") == dm and Instances.workspaceOf(two) then
			local model = weld:FindFirstAncestorOfClass("Model")
			if not model or not model:FindFirstChildOfClass("Humanoid") then
				holds[two] = weld
			end
		end
	end
	local placed = {}
	local function place(part)
		local weld = holds[part]
		if weld and not placed[part] then
			placed[part] = true
			place(weld.Part0)
			Instances.setCFrame(part, weld.Part0.CFrame * weld.C0 * weld.C1:Inverse())
		end
	end
	for part in holds do
		place(part)
	end
end

function Emulator:loadCharacter(player)
	local old = player.Character
	if old then
		Instances.fire(player, "CharacterRemoving", old)
		player.Character = nil
		old:Destroy()
	end
	Scheduler.wait(0.1)
	if rawget(player, "__destroyed") then
		return
	end
	local character = self:buildCharacter(player.Name)
	local scripts = self.dm:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
	if scripts then
		for _, child in scripts:GetChildren() do
			child:Clone().Parent = character
		end
	end
	if not character:FindFirstChild("Health") then
		local health = Instances.new("Folder")
		health.Name = "HealthPlaceholder"
	end
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.__ownedBy = player
		end
	end
	-- Games that spawn players by themselves put them where they want; otherwise the engine
	-- uses a SpawnLocation
	local at = CFrame.new(0, 100, 0)
	if self.dm:GetService("Players").CharacterAutoLoads then
		for _, item in self.dm:GetService("Workspace"):GetDescendants() do
			if item:IsA("SpawnLocation") and item.Enabled then
				at = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 3, 0)
				break
			end
		end
	end
	character:PivotTo(at)
	-- StarterGui contents are cloned on spawn, just like the engine does.
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	for _, child in self.dm:GetService("StarterGui"):GetChildren() do
		if playerGui and not playerGui:FindFirstChild(child.Name) then
			child:Clone().Parent = playerGui
		end
	end
	player.Character = character
	character.Parent = self.dm:GetService("Workspace")
	Instances.fire(player, "CharacterAdded", character)
	Instances.fire(player, "CharacterAppearanceLoaded", character)
end

--------------------------------------------------------------------------------
-- Clients
--------------------------------------------------------------------------------
function Emulator:addClient(options)
	options = options or {}
	local index = #self.clients + 1
	local name = options.name or `Player{index}`
	local context = newContext(name, self)
	context.isClient = true
	context.input = {
		keys = {},
		mouse = Vector2.new(960, 540),
		delta = Vector2.zero,
		move = Vector3.zero,
		lastType = if options.touch then Enum.UserInputType.Touch elseif options.gamepad then Enum.UserInputType.Gamepad1 else Enum.UserInputType.MouseMovement,
		touch = options.touch or false,
		gamepad = options.gamepad or false,
		keyboard = not options.touch,
		mouseEnabled = not options.touch,
	}
	context.controlsEnabled = true
	local dm = newDataModel(context)
	Layout.viewports[dm] = options.viewport or Vector2.new(1920, 1080)
	Layout.notches[dm] = options.notch
	dm:GetService("LocalizationService").__p.RobloxLocaleId = options.locale or "en-us"

	-- Server-side player object
	Scheduler.context = self.server
	local players = self.dm:GetService("Players")
	local serverPlayer = Instances.construct("Player")
	serverPlayer.__dm = self.dm
	serverPlayer.__p.Name = name
	serverPlayer.__p.DisplayName = options.displayName or name
	serverPlayer.__p.UserId = options.userId or (1000 + index)
	serverPlayer.__p.AccountAge = 200
	for _, class in { "PlayerGui", "Backpack", "StarterGear" } do
		local child = Instances.construct(class)
		child.__dm = self.dm
		Instances.setParent(child, serverPlayer)
	end
	local client = {
		context = context,
		dm = dm,
		serverPlayer = serverPlayer,
		name = name,
		streamPoint = options.streamPoint,
	}
	context.client = client
	Instances.setParent(serverPlayer, players)
	Replication.addClient(client)

	-- Client-side view
	Scheduler.context = context
	local localPlayer = client.map[serverPlayer]
	context.localPlayer = localPlayer
	client.player = localPlayer
	local playerScripts = Instances.construct("PlayerScripts")
	playerScripts.__dm = dm
	Instances.setParent(playerScripts, localPlayer)
	local playerModule = Instances.construct("ModuleScript")
	playerModule.__p.Name = "PlayerModule"
	playerModule.__dm = dm
	local controls = {}
	function controls.GetMoveVector()
		return context.input.move
	end
	function controls.Enable()
		context.controlsEnabled = true
	end
	function controls.Disable()
		context.controlsEnabled = false
	end
	playerModule.__mock = {
		GetControls = function()
			return controls
		end,
		GetCameras = function()
			return {}
		end,
	}
	Instances.setParent(playerModule, playerScripts)
	local workspace = dm:GetService("Workspace")
	local camera = Instances.construct("Camera")
	camera.__dm = dm
	camera.__p.Name = "Camera"
	camera.__p.FieldOfView = 70
	Instances.setParent(camera, workspace)
	workspace.__p.CurrentCamera = camera
	dm.__loaded = true
	table.insert(self.clients, client)

	Scheduler.context = self.server
	Instances.fire(players, "PlayerAdded", serverPlayer)
	if players.CharacterAutoLoads then
		Scheduler.spawn(function()
			self:loadCharacter(serverPlayer)
		end)
	end

	Scheduler.context = context
	context.headless = options.headless == true
	if context.headless then
		-- Only the connection: the player's scripts do not run
		Scheduler.context = self.server
		Scheduler.flush()
		return client
	end
	self:runDescendantScripts(context, dm:GetService("ReplicatedFirst"), "LocalScript")
	local starterScripts = dm:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	if starterScripts then
		for _, child in starterScripts:GetChildren() do
			child:Clone().Parent = playerScripts
		end
	end
	self:runDescendantScripts(context, playerScripts, "LocalScript")
	Scheduler.context = self.server
	Scheduler.flush()
	return client
end

function Emulator:removePlayer(serverPlayer)
	for index, client in self.clients do
		if client.serverPlayer == serverPlayer then
			Scheduler.context = self.server
			Instances.fire(self.dm:GetService("Players"), "PlayerRemoving", serverPlayer)
			Scheduler.flush()
			table.remove(self.clients, index)
			Replication.removeClient(client)
			local character = serverPlayer.Character
			serverPlayer:Destroy()
			if character then
				character:Destroy()
			end
			client.gone = true
			return
		end
	end
end

function Emulator:requestStream(player, position)
	for _, client in self.clients do
		if client.serverPlayer == player then
			client.streamPoint = position
			Replication.stream(client)
		end
	end
end

function Emulator:shutdown()
	Scheduler.context = self.server
	for _, callback in self.dm.__closers do
		Scheduler.spawnIn(self.server, callback)
	end
	self:run(30)
end

--------------------------------------------------------------------------------
-- Character physics (kinematic approximation of Humanoid movement)
--------------------------------------------------------------------------------
local function groundUnder(workspace, position, height, params)
	return Spatial.raycast(workspace, position, Vector3.new(0, -height, 0), params)
end

function Emulator:stepCharacter(client, dt)
	local player = client.player
	local character = player.Character
	if not character or not character.Parent then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or root.Anchored then
		return
	end
	local workspace = client.dm:GetService("Workspace")
	local params = client.physicsParams
	if not params or client.physicsCharacter ~= character then
		params = Types.RaycastParams.new()
		params.FilterDescendantsInstances = { character }
		params.RespectCanCollide = true
		params.IgnoreWater = true
		client.physicsParams = params
		client.physicsCharacter = character
	end
	local velocity = root.AssemblyLinearVelocity
	local move = rawget(humanoid, "__move") or Vector3.zero
	local cframe = root.CFrame
	local position = cframe.Position
	local planeForce, lineForce, fullForce = nil, nil, nil
	local facing = nil
	for _, child in root:GetChildren() do
		if child:IsA("LinearVelocity") and child.Enabled and child.MaxForce > 0 then
			if child.VelocityConstraintMode == Enum.VelocityConstraintMode.Plane then
				planeForce = child
			elseif child.VelocityConstraintMode == Enum.VelocityConstraintMode.Line then
				lineForce = child
			else
				fullForce = child
			end
		elseif child:IsA("AlignOrientation") and child.Enabled then
			facing = child
		end
	end
	local gravity = workspace.Gravity
	local grounded = not rawget(humanoid, "__airborne")
	local horizontal
	local vertical = velocity.Y
	local override = planeForce or fullForce

	-- Swimming: chest under the surface
	local water = Spatial.waterAt and Spatial.waterAt(workspace, position)
	local swimming = water ~= nil and position.Y < water + 0.6
	if swimming ~= (rawget(humanoid, "__swimming") == true) then
		humanoid.__swimming = swimming
		humanoid:ChangeState(if swimming then Enum.HumanoidStateType.Swimming else Enum.HumanoidStateType.Freefall)
		humanoid.__airborne = not swimming
		grounded = false
	end

	if planeForce then
		local plane = planeForce.PlaneVelocity
		local primary, secondary = planeForce.PrimaryTangentAxis, planeForce.SecondaryTangentAxis
		local target = primary * plane.X + secondary * plane.Y
		horizontal = Vector3.new(target.X, 0, target.Z)
	elseif fullForce then
		local target = fullForce.VectorVelocity
		horizontal = Vector3.new(target.X, 0, target.Z)
		if not (fullForce.ForceLimitsEnabled and fullForce.ForceLimitMode == Enum.ForceLimitMode.PerAxis and fullForce.MaxAxesForce.Y <= 1) then
			vertical = target.Y + gravity * dt
		end
	else
		local wanted = Vector3.new(move.X, 0, move.Z) * humanoid.WalkSpeed
		local current = Vector3.new(velocity.X, 0, velocity.Z)
		if humanoid.PlatformStand or humanoid.Health <= 0 then
			wanted = Vector3.zero
		end
		horizontal = current:Lerp(wanted, math.min(1, dt * (if grounded then 14 else 5)))
	end
	if rawget(humanoid, "__jump") and grounded and humanoid.JumpHeight > 0 then
		vertical = math.sqrt(2 * gravity * humanoid.JumpHeight)
		humanoid.__airborne = true
		grounded = false
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	humanoid.__jump = false
	if lineForce then
		vertical = lineForce.LineVelocity * lineForce.LineDirection.Y
		if vertical > 0.5 and grounded then
			grounded = false
			humanoid.__airborne = true
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	elseif swimming then
		vertical = vertical + (math.clamp((water - 0.4 - position.Y) * 4, -6, 10) - vertical) * math.min(1, dt * 6)
	elseif not grounded then
		vertical -= gravity * dt
	else
		vertical = math.min(vertical, 0)
	end

	-- Horizontal move with step-up and wall blocking
	local delta = horizontal * dt
	if delta.Magnitude > 1e-4 then
		local direction = delta.Unit
		local blocked = false
		for _, offset in { -0.2, 1.4 } do
			local hit = Spatial.raycast(workspace, position + Vector3.new(0, offset, 0), direction * (delta.Magnitude + 1.1), params)
			if hit and hit.Normal.Y < 0.45 then
				local slide = delta - hit.Normal * math.min(0, delta:Dot(hit.Normal))
				delta = Vector3.new(slide.X, 0, slide.Z)
				blocked = true
				local again = if delta.Magnitude > 1e-4
					then Spatial.raycast(workspace, position + Vector3.new(0, offset, 0), delta.Unit * (delta.Magnitude + 1.1), params)
					else nil
				if again and again.Normal.Y < 0.45 then
					delta = Vector3.zero
				end
				break
			end
		end
		client.blocked = blocked
		position += delta
	end
	position += Vector3.new(0, vertical * dt, 0)

	local standing = humanoid.HipHeight + root.Size.Y / 2
	local reach = standing + (if grounded and vertical <= 0 then 1.6 else 0.05)
	local probe = groundUnder(workspace, position + Vector3.new(0, 1, 0), reach + 1, params)
	if probe and vertical <= 0.01 then
		local target = probe.Position.Y + standing
		if grounded or position.Y <= target + 0.05 then
			position = Vector3.new(position.X, target, position.Z)
			vertical = 0
			if not grounded then
				humanoid.__airborne = false
				humanoid:ChangeState(Enum.HumanoidStateType.Landed)
				humanoid:ChangeState(Enum.HumanoidStateType.Running)
			end
			grounded = true
		end
	elseif grounded then
		grounded = false
		humanoid.__airborne = true
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	if position.Y < workspace.FallenPartsDestroyHeight then
		position = Vector3.new(position.X, workspace.FallenPartsDestroyHeight, position.Z)
	end

	local rotation = cframe - cframe.Position
	if facing then
		rotation = facing.CFrame - facing.CFrame.Position
	elseif humanoid.AutoRotate and move.Magnitude > 0.05 then
		local target = CFrame.lookAt(Vector3.zero, Vector3.new(move.X, 0, move.Z))
		rotation = rotation:Lerp(target, math.min(1, dt * 14))
	end
	Instances.setCFrame(root, rotation + position)
	root.AssemblyLinearVelocity = Vector3.new(horizontal.X, vertical, horizontal.Z)
	client.grounded = grounded
end

-- The client owns its character, so the server copy follows with latency.
function Emulator:syncCharacter(client)
	local serverCharacter = client.serverPlayer.Character
	local localCharacter = client.player.Character
	if not serverCharacter or not localCharacter then
		return
	end
	local serverRoot = serverCharacter:FindFirstChild("HumanoidRootPart")
	local localRoot = localCharacter:FindFirstChild("HumanoidRootPart")
	if not serverRoot or not localRoot or rawget(localRoot, "__fromServer") ~= serverRoot or serverRoot.Anchored then
		return
	end
	client.history = client.history or {}
	table.insert(client.history, { time = Scheduler.now, cframe = localRoot.CFrame, velocity = localRoot.AssemblyLinearVelocity })
	while client.history[2] and client.history[2].time <= Scheduler.now - Replication.latency do
		table.remove(client.history, 1)
	end
	if client.teleportHold and Scheduler.now < client.teleportHold then
		return
	end
	local sample = client.history[1]
	if sample.time <= Scheduler.now - Replication.latency then
		client.syncing = true
		local offset = sample.cframe * serverRoot.CFrame:Inverse()
		for _, part in serverCharacter:GetChildren() do
			if part.__c.ancestors.BasePart then
				Instances.setCFrame(part, offset * part.CFrame)
			end
		end
		serverRoot.__p.__Velocity = sample.velocity
		client.syncing = false
		client.lastSynced = serverRoot.CFrame
	end
end

-- Detects server-side PivotTo on a player-owned character and forwards it.
function Emulator:checkTeleport(client)
	local serverCharacter = client.serverPlayer.Character
	local serverRoot = serverCharacter and serverCharacter:FindFirstChild("HumanoidRootPart")
	if not serverRoot then
		client.lastSynced = nil
		return
	end
	if client.lastSynced and (client.lastSynced.Position - serverRoot.CFrame.Position).Magnitude > 0.5 then
		client.history = {}
		client.teleportHold = Scheduler.now + Replication.latency * 2 + 0.05
		local target = serverRoot.CFrame
		client.lastSynced = target
		Scheduler.delay(Replication.latency, function()
			local localCharacter = client.player.Character
			local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
			if localRoot then
				Instances.setCFrame(localRoot, target)
				localRoot.__p.__Velocity = Vector3.zero
				local humanoid = localCharacter:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid.__airborne = true
				end
			end
		end)
	elseif not client.lastSynced then
		client.lastSynced = serverRoot.CFrame
	end
end

--------------------------------------------------------------------------------
-- Frame loop
--------------------------------------------------------------------------------
local function fireService(dm, name, event, ...)
	local service = dm:GetService(name)
	Instances.fire(service, event, ...)
end

-- Every sound is one second long; looped ones go on
local function endSounds()
	for sound, context in Instances.playing or {} do
		if not rawget(sound, "__playing") then
			Instances.playing[sound] = nil
		elseif not sound.Looped and Scheduler.now - rawget(sound, "__started") >= 1 / math.max(sound.PlaybackSpeed, 0.05) then
			Instances.playing[sound] = nil
			sound.__playing = false
			local previous = Scheduler.context
			Scheduler.context = context
			Instances.fire(sound, "Ended", sound.SoundId)
			Scheduler.context = previous
		end
	end
end

function Emulator:step()
	local dt = self.dt
	Scheduler.now += dt
	Scheduler.frame += 1
	endSounds()
	local started = realClock()

	-- Server
	Scheduler.context = self.server
	Scheduler.resumeDue()
	Scheduler.flush()
	Services.stepTweens(self.server, dt)
	fireService(self.dm, "RunService", "PreAnimation", dt)
	fireService(self.dm, "RunService", "Stepped", Scheduler.now - 100, dt)
	fireService(self.dm, "RunService", "PreSimulation", dt)
	Scheduler.flush()
	for _, client in self.clients do
		self:checkTeleport(client)
		self:syncCharacter(client)
	end
	fireService(self.dm, "RunService", "PostSimulation", dt)
	fireService(self.dm, "RunService", "Heartbeat", dt)
	Scheduler.flush()
	local afterServer = realClock()
	self.cpu.server += afterServer - started

	for _, client in table.clone(self.clients) do
		local context = client.context
		Scheduler.context = context
		Replication.pump(client)
		Scheduler.flush()
		if Scheduler.frame % 30 == 0 then
			Replication.stream(client)
		end
		if Scheduler.frame % 4 == 0 then
			Prompts.step(client)
			Scheduler.flush()
		end
		-- Character scripts replicated with a fresh character
		local character = client.player.Character
		if character and client.scriptedCharacter ~= character and not context.headless then
			client.scriptedCharacter = character
			self:runDescendantScripts(context, character, "LocalScript")
		end
		-- Default control script: camera-relative movement
		if context.controlsEnabled and character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local input = context.input.move
				local world = Vector3.zero
				if input.Magnitude > 0.01 then
					local camera = client.dm:GetService("Workspace").CurrentCamera
					local look = camera.CFrame.LookVector
					local flat = Vector3.new(look.X, 0, look.Z)
					flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
					local right = Vector3.new(-flat.Z, 0, flat.X)
					world = flat * -input.Z + right * input.X
				end
				humanoid:Move(world)
				if context.input.jump then
					humanoid.Jump = true
				end
			end
		elseif character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and not rawget(humanoid, "__scripted") then
				humanoid.__move = Vector3.zero
			end
		end
		for _, step in table.clone(context.renderSteps) do
			Scheduler.spawnIn(context, step.callback, dt)
		end
		fireService(client.dm, "RunService", "PreRender", dt)
		fireService(client.dm, "RunService", "RenderStepped", dt)
		Scheduler.flush()
		context.input.delta = Vector2.zero
		Services.stepTweens(context, dt)
		fireService(client.dm, "RunService", "PreAnimation", dt)
		fireService(client.dm, "RunService", "Stepped", Scheduler.now - 100, dt)
		fireService(client.dm, "RunService", "PreSimulation", dt)
		Scheduler.flush()
		self:stepCharacter(client, dt)
		for _, player in client.dm:GetService("Players"):GetPlayers() do
			if player.Character then
				Emulator.solveMotors(player.Character)
			end
		end
		Emulator.solveWelds(client.dm)
		fireService(client.dm, "RunService", "PostSimulation", dt)
		fireService(client.dm, "RunService", "Heartbeat", dt)
		Scheduler.flush()
	end
	self.cpu.client += realClock() - afterServer
	Scheduler.context = self.server
end

-- Runs for a number of simulated seconds, or until `predicate` returns true.
function Emulator:run(seconds, predicate)
	local finish = Scheduler.now + seconds
	while Scheduler.now < finish - 1e-6 do
		self:step()
		if predicate and predicate() then
			return true
		end
	end
	return predicate == nil
end

--------------------------------------------------------------------------------
-- Input driving
--------------------------------------------------------------------------------
local function inputObject(userInputType, keyCode, state, position, delta)
	local object = Instances.construct("InputObject")
	object.__p.UserInputType = userInputType
	object.__p.KeyCode = keyCode or Enum.KeyCode.None
	object.__p.UserInputState = state
	object.__p.Position = position or Vector3.zero
	object.__p.Delta = delta or Vector3.zero
	return object
end

local function dispatchAction(context, input, state)
	local best = nil
	for name, action in context.actions do
		for _, key in action.inputs do
			if key == input.KeyCode or key == input.UserInputType then
				if not best or action.priority > best.priority or (action.priority == best.priority and action.order >= best.order) then
					best = action
					best.name = name
				end
			end
		end
	end
	if best then
		Scheduler.spawnIn(context, function()
			best.callback(best.name, state, input)
		end)
		return true
	end
	return false
end

function Emulator:press(client, key, processed)
	local context = client.context
	Scheduler.context = context
	local isMouse = key.EnumType == Enum.UserInputType
	context.input.keys[key] = true
	if key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
		context.input.jump = true -- what the engine's own control script does
	end
	local isPad = not isMouse and string.find(key.Name, "Button") or not isMouse and string.find(key.Name, "DPad")
	local kind = if isMouse then key elseif isPad then Enum.UserInputType.Gamepad1 else Enum.UserInputType.Keyboard
	context.input.lastType = kind
	local object = inputObject(kind, if isMouse then nil else key, Enum.UserInputState.Begin, Vector3.new(context.input.mouse.X, context.input.mouse.Y, 0))
	local sunk = dispatchAction(context, object, Enum.UserInputState.Begin)
	Instances.fire(client.dm:GetService("UserInputService"), "InputBegan", object, processed or sunk or false)
	if not isMouse then
		Prompts.key(client, key, true)
	end
	Scheduler.flush()
	Scheduler.context = self.server
end

function Emulator:release(client, key)
	local context = client.context
	Scheduler.context = context
	local isMouse = key.EnumType == Enum.UserInputType
	context.input.keys[key] = nil
	if key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
		context.input.jump = false
	end
	local isPad = not isMouse and (string.find(key.Name, "Button") or string.find(key.Name, "DPad"))
	local kind = if isMouse then key elseif isPad then Enum.UserInputType.Gamepad1 else Enum.UserInputType.Keyboard
	local object = inputObject(kind, if isMouse then nil else key, Enum.UserInputState.End, Vector3.new(context.input.mouse.X, context.input.mouse.Y, 0))
	dispatchAction(context, object, Enum.UserInputState.End)
	Instances.fire(client.dm:GetService("UserInputService"), "InputEnded", object, false)
	if not isMouse then
		Prompts.key(client, key, false)
	end
	Scheduler.flush()
	Scheduler.context = self.server
end

function Emulator:tap(client, key, hold)
	self:press(client, key)
	self:run(hold or 0.05)
	self:release(client, key)
end

function Emulator:moveMouse(client, delta)
	local context = client.context
	context.input.delta += delta
	context.input.mouse += delta
	Scheduler.context = context
	Instances.fire(
		client.dm:GetService("UserInputService"),
		"InputChanged",
		inputObject(Enum.UserInputType.MouseMovement, nil, Enum.UserInputState.Change, Vector3.new(context.input.mouse.X, context.input.mouse.Y, 0), Vector3.new(delta.X, delta.Y, 0)),
		false
	)
	Scheduler.flush()
	Scheduler.context = self.server
end

function Emulator:wheel(client, amount)
	Scheduler.context = client.context
	local object = inputObject(Enum.UserInputType.MouseWheel, nil, Enum.UserInputState.Change, Vector3.new(0, 0, amount))
	Instances.fire(client.dm:GetService("UserInputService"), "InputChanged", object, false)
	Scheduler.flush()
	Scheduler.context = self.server
end

-- Gamepad sticks: `stick` is Enum.KeyCode.Thumbstick1/2, value has Y up like the engine.
function Emulator:stick(client, stick, x, y)
	local context = client.context
	Scheduler.context = context
	context.input.lastType = Enum.UserInputType.Gamepad1
	local object = inputObject(Enum.UserInputType.Gamepad1, stick, Enum.UserInputState.Change, Vector3.new(x, y, 0))
	Instances.fire(client.dm:GetService("UserInputService"), "InputChanged", object, false)
	Scheduler.flush()
	Scheduler.context = self.server
end

-- One finger: phase is "Began", "Moved" or "Ended". Buttons under the finger are not hit
-- automatically; use click or hold for those.
function Emulator:touch(client, id, phase, x, y, processed)
	local context = client.context
	Scheduler.context = context
	context.input.lastType = Enum.UserInputType.Touch
	context.input.fingers = context.input.fingers or {}
	local service = client.dm:GetService("UserInputService")
	local object = context.input.fingers[id]
	if phase == "Began" then
		object = inputObject(Enum.UserInputType.Touch, nil, Enum.UserInputState.Begin, Vector3.new(x, y, 0))
		context.input.fingers[id] = object
		Instances.fire(service, "InputBegan", object, processed == true)
		Instances.fire(service, "TouchStarted", object, processed == true)
	elseif object then
		object.__p.Delta = Vector3.new(x, y, 0) - object.__p.Position
		object.__p.Position = Vector3.new(x, y, 0)
		if phase == "Moved" then
			object.__p.UserInputState = Enum.UserInputState.Change
			Instances.fire(service, "InputChanged", object, processed == true)
			Instances.fire(service, "TouchMoved", object, processed == true)
		else
			object.__p.UserInputState = Enum.UserInputState.End
			context.input.fingers[id] = nil
			Instances.fire(service, "InputEnded", object, processed == true)
			Instances.fire(service, "TouchEnded", object, processed == true)
		end
	end
	Scheduler.flush()
	Scheduler.context = self.server
end

-- Presses a GuiButton down (and up again), for buttons that react to being held.
function Emulator:hold(client, button, down)
	Scheduler.context = client.context
	local touch = client.context.input.touch == true
	-- The same finger that came down goes up again
	local holding = client.context.input.holding or {}
	client.context.input.holding = holding
	local object = holding[button]
	if down or not object then
		object = inputObject(if touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1, nil, Enum.UserInputState.Begin)
	end
	object.__p.UserInputState = if down then Enum.UserInputState.Begin else Enum.UserInputState.End
	holding[button] = if down then object else nil
	Instances.fire(button, if down then "InputBegan" else "InputEnded", object)
	Instances.fire(button, if down then "MouseButton1Down" else "MouseButton1Up", 0, 0)
	if not down then
		Instances.fire(client.dm:GetService("UserInputService"), "InputEnded", object, true)
	end
	Scheduler.flush()
	Scheduler.context = self.server
end

-- Clicks a GuiButton exactly like a player would: it has to be visible, enabled, and nothing
-- may lie over it. Lists are scrolled until it shows.
function Emulator:click(client, button)
	assert(button, "click: no button")
	local node = button
	while node and node ~= client.dm do
		if node.__c.ancestors.GuiObject and not node.Visible then
			error(`click: {Instances.fullName(button)} is hidden by {Instances.fullName(node)}`, 2)
		end
		if node.__c.ancestors.LayerCollector and not node.Enabled then
			error(`click: {Instances.fullName(node)} is disabled`, 2)
		end
		node = rawget(node, "__parent")
	end
	Hits.reveal(button)
	local why = button.Active and Hits.blocked(client, button)
	if why then
		error(`click: {Instances.fullName(button)}: {why}`, 2)
	end
	if button.Active == false and button.Interactable == false then
		error(`click: {Instances.fullName(button)} is not interactable`, 2)
	end
	Scheduler.context = client.context
	local object = inputObject(Enum.UserInputType.MouseButton1, nil, Enum.UserInputState.Begin)
	Instances.fire(button, "MouseButton1Down", 0, 0)
	Instances.fire(button, "InputBegan", object)
	Instances.fire(button, "MouseButton1Click")
	Instances.fire(button, "Activated", object, 1)
	Scheduler.flush()
	Scheduler.context = self.server
end

-- A prompt the game draws itself is being touched (ProximityPrompt:InputHoldBegin/End).
function Emulator:promptHold(prompt, holding)
	local client = rawget(prompt, "__dm").__context.client
	if holding then
		Prompts.start(client, prompt)
	else
		Prompts.stop(client, prompt)
	end
end

-- Triggers a prompt as the server would see it, after checking distance.
function Emulator:trigger(client, prompt)
	local source = rawget(prompt, "__fromServer") or prompt
	Scheduler.context = self.server
	Instances.signal(source, "Triggered"):fire(client.serverPlayer)
	Scheduler.flush()
end

--------------------------------------------------------------------------------
-- Test access
--------------------------------------------------------------------------------
function Emulator:serverModule(path)
	return self:moduleAt(self.server, path)
end

function Emulator:clientModule(client, path)
	return self:moduleAt(client.context, path)
end

function Emulator:moduleAt(context, path)
	local node = context.dm
	for _, part in string.split(path, "/") do
		local nextNode = node:FindFirstChild(part)
		if not nextNode and node == context.dm then
			nextNode = node:GetService(part)
		end
		assert(nextNode, `no {part} under {Instances.fullName(node)} (path {path})`)
		node = nextNode
	end
	local entry = context.modules[node]
	if entry and not entry.loading then
		return entry.value
	end
	local previous = Scheduler.context
	Scheduler.context = context
	local value
	local thread = coroutine.create(function()
		value = self:require(context, node)
	end)
	Scheduler.setContext(thread, context)
	Scheduler.resume(thread)
	Scheduler.context = previous
	return value
end

-- Calls a function inside a context and returns its results (it must not yield for long).
function Emulator:call(context, callback, ...)
	local results = nil
	local args = table.pack(...)
	Scheduler.spawnIn(context, function()
		results = table.pack(callback(table.unpack(args, 1, args.n)))
	end)
	Scheduler.flush()
	local guard = 0
	while not results and guard < 1200 do
		guard += 1
		self:step()
		if #Scheduler.errors > 0 and guard > 60 then
			break
		end
	end
	Scheduler.context = self.server
	if not results then
		return nil
	end
	return table.unpack(results, 1, results.n)
end

function Emulator:errors()
	return Scheduler.errors
end

function Emulator:reportErrors(limit)
	local seen = {}
	local shown = 0
	for _, entry in Scheduler.errors do
		local key = entry.message
		seen[key] = (seen[key] or 0) + 1
		if seen[key] == 1 then
			shown += 1
			if shown <= (limit or 12) then
				print(`{stdio.color("red")}[{entry.context} @ {string.format("%.2f", entry.time - 100)}] {entry.message}{stdio.color("reset")}`)
				for index, line in string.split(entry.trace or "", "\n") do
					if index <= 7 and line ~= "" and not string.find(line, "emulator/", 1, true) then
						print("    " .. line)
					end
				end
			end
		end
	end
	return shown
end

local _ = Signals
return Emulator
