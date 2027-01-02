--!nonstrict
--[[
	Server -> client replication.

	Each client owns a separate DataModel. Changes to replicated containers are queued in
	order with a fixed latency, remote events share the same queue (so ordering guarantees
	hold) and BaseParts under Workspace are streamed by distance like StreamingEnabled does.
]]
local roblox = require("@lune/roblox")
local Scheduler = require("./Scheduler")
local Instances = require("./Instances")
local Spatial = require("./Spatial")

local Replication = {}
Replication.latency = 0.045
Replication.unreliableLoss = 0.02
Replication.streamRadius = 1100
Replication.streaming = true
Replication.clients = {}
Replication.stats = { events = 0, bytes = 0, byRemote = {}, properties = 0 }

local isInstance = Instances.isInstance
local CONTAINERS = {
	Workspace = true, ReplicatedStorage = true, ReplicatedFirst = true, Lighting = true, SoundService = true,
	StarterGui = true, StarterPlayer = true, StarterPack = true, Players = true, Teams = true, MaterialService = true,
	TextChatService = true,
}
-- Never leaves the machine that wrote it.
local LOCAL_PROPERTIES = { CurrentCamera = true, CameraSubject = true }
local dropCounter = 0

local serverModel = nil

function Replication.setServer(dm)
	serverModel = dm
end

--------------------------------------------------------------------------------
-- Snapshots
--------------------------------------------------------------------------------
local function isStreamed(instance)
	return Replication.streaming and instance.__c.ancestors.BasePart and instance.__c.name ~= "Terrain"
end

local function focusOf(client)
	local player = client.serverPlayer
	local focus = player.ReplicationFocus
	if focus and isInstance(focus) and focus.Parent then
		return focus.Position
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or client.streamPoint
end

local function inRange(client, part, slack)
	local model = part
	while model do
		if model.__c.ancestors.Model and model.__c.name ~= "Workspace" then
			local mode = model.ModelStreamingMode.Name
			if mode == "Persistent" or mode == "PersistentPerPlayer" then
				return true
			end
		end
		model = rawget(model, "__parent")
	end
	if part.__p.Anchored ~= true then
		return true -- characters and other simulated assemblies
	end
	local focus = focusOf(client)
	if not focus then
		return true
	end
	local position = part.CFrame.Position
	local size = part.Size
	local dx, dy, dz = position.X - focus.X, position.Y - focus.Y, position.Z - focus.Z
	local reach = Replication.streamRadius + size.Magnitude / 2 + (slack or 0)
	return dx * dx + dy * dy + dz * dz <= reach * reach
end

local function snapshot(instance, client)
	local data = {
		source = instance,
		class = instance.__c.name,
		props = table.clone(instance.__p),
		attrs = table.clone(instance.__attrs),
		tags = table.clone(instance.__tags),
		children = {},
		script = rawget(instance, "__source"),
	}
	for _, child in instance.__children do
		if isStreamed(child) and not inRange(client, child) then
			client.waiting[child] = true
		elseif not rawget(child, "__serverOnly") then
			table.insert(data.children, snapshot(child, client))
		end
	end
	return data
end

local function translate(client, value)
	if isInstance(value) then
		return client.map[value]
	end
	return value
end

local function markReplicated(instance, value)
	Instances.each(instance, function(node)
		rawset(node, "__rep", value or nil)
	end)
end

local function build(client, data, parent)
	local existing = client.map[data.source]
	if existing and not rawget(existing, "__destroyed") then
		if rawget(existing, "__parent") ~= parent then
			Instances.setParent(existing, parent)
		end
		for _, child in data.children do
			build(client, child, existing)
		end
		return existing
	end
	local copy = Instances.construct(data.class)
	copy.__dm = client.dm
	copy.__fromServer = data.source
	client.map[data.source] = copy
	if data.class == "ProximityPrompt" then
		client.prompts = client.prompts or {}
		client.prompts[copy] = true
	end
	for prop, value in data.props do
		if isInstance(value) then
			local mapped = client.map[value]
			if mapped then
				copy.__p[prop] = mapped
			else
				table.insert(client.unresolved, { copy, prop, value })
			end
		else
			copy.__p[prop] = value
		end
	end
	copy.__attrs = data.attrs
	copy.__tags = data.tags
	copy.__source = data.script
	for _, child in data.children do
		build(client, child, copy)
	end
	if parent then
		Instances.setParent(copy, parent)
	end
	return copy
end

-- A replicated reference arrives. Characters are announced the way the engine does it.
local function assignReference(copy, prop, value)
	local previous = copy.__p[prop]
	if prop == "Character" and copy.__c.name == "Player" then
		if previous and previous ~= value then
			Instances.fire(copy, "CharacterRemoving", previous)
		end
		copy.__p[prop] = value
		Instances.changed(copy, prop, value)
		if value then
			Instances.fire(copy, "CharacterAdded", value)
			Instances.fire(copy, "CharacterAppearanceLoaded", value)
		end
		return
	end
	copy.__p[prop] = value
	Instances.changed(copy, prop, value)
end

local function resolveReferences(client)
	local remaining = {}
	for _, item in client.unresolved do
		local copy, prop, target = item[1], item[2], item[3]
		local mapped = client.map[target]
		if mapped then
			assignReference(copy, prop, mapped)
		elseif not rawget(target, "__destroyed") then
			table.insert(remaining, item)
		end
	end
	client.unresolved = remaining
end

--------------------------------------------------------------------------------
-- Queue
--------------------------------------------------------------------------------
local function enqueue(client, operation)
	operation.time = Scheduler.now + Replication.latency
	table.insert(client.queue, operation)
end

local function apply(client, operation)
	local kind = operation.kind
	if kind == "add" then
		local parent = client.map[operation.parent]
		if parent then
			local copy = build(client, operation.data, parent)
			if #client.unresolved > 0 then
				resolveReferences(client)
			end
			-- Clients hear of others coming and going, too
			if copy and copy.__c.name == "Player" and copy ~= client.player then
				Instances.fire(parent, "PlayerAdded", copy)
			end
		end
	elseif kind == "remove" then
		local copy = client.map[operation.source]
		if copy then
			if copy.__c.name == "Player" and copy.Parent and copy ~= client.player then
				Instances.fire(copy.Parent, "PlayerRemoving", copy)
			end
			Instances.setParent(copy, nil)
			if operation.destroyed then
				copy:Destroy()
				Instances.each(operation.source, function(node)
					client.map[node] = nil
				end)
			end
		end
	elseif kind == "prop" then
		local copy = client.map[operation.source]
		if copy and not rawget(copy, "__destroyed") then
			local value = operation.value
			if isInstance(value) then
				local mapped = client.map[value]
				if not mapped then
					table.insert(client.unresolved, { copy, operation.prop, value })
					return
				end
				value = mapped
			end
			local virtual = copy.__c.virtual[operation.prop]
			if virtual and virtual.set then
				virtual.set(copy, value)
			else
				assignReference(copy, operation.prop, value)
			end
		end
	elseif kind == "attr" then
		local copy = client.map[operation.source]
		if copy then
			copy:SetAttribute(operation.name, operation.value)
		end
	elseif kind == "tag" then
		local copy = client.map[operation.source]
		if copy then
			if operation.added then
				copy:AddTag(operation.tag)
			else
				copy:RemoveTag(operation.tag)
			end
		end
	elseif kind == "event" then
		local remote = client.map[operation.source]
		if remote then
			local args = operation.args
			local mapped = {}
			for index = 1, args.n do
				mapped[index] = operation.unpackInstance(args[index])
			end
			Instances.signal(remote, "OnClientEvent"):fire(table.unpack(mapped, 1, args.n))
		end
	elseif kind == "terrain" then
		Spatial.terrainAdd(client.dm:GetService("Workspace"), table.clone(operation.op))
	elseif kind == "terrainColor" then
		local terrain = client.dm:GetService("Workspace").Terrain
		terrain:SetMaterialColor(operation.material, operation.color)
	end
end

function Replication.pump(client)
	local queue = client.queue
	local count = 0
	local now = Scheduler.now
	while queue[count + 1] and queue[count + 1].time <= now do
		count += 1
		apply(client, queue[count])
	end
	if count > 0 then
		table.move(queue, count + 1, #queue + count, 1)
	end
	-- Client -> server events
	local outgoing = client.outgoing
	local sent = 0
	while outgoing[sent + 1] and outgoing[sent + 1].time <= now do
		sent += 1
		local operation = outgoing[sent]
		Instances.signal(operation.remote, "OnServerEvent"):fire(client.serverPlayer, table.unpack(operation.args, 1, operation.args.n))
	end
	if sent > 0 then
		table.move(outgoing, sent + 1, #outgoing + sent, 1)
	end
end

-- Streams parts in and out around the player's focus.
function Replication.stream(client)
	if not Replication.streaming then
		return
	end
	local arrived = {}
	for part in client.waiting do
		if rawget(part, "__destroyed") or not rawget(part, "__rep") then
			client.waiting[part] = nil
		elseif inRange(client, part) then
			table.insert(arrived, part)
		end
	end
	for _, part in arrived do
		client.waiting[part] = nil
		enqueue(client, { kind = "add", parent = rawget(part, "__parent"), data = snapshot(part, client) })
	end
end

--------------------------------------------------------------------------------
-- Hooks called by Instances
--------------------------------------------------------------------------------
local function containerOf(instance)
	local node = instance
	while node do
		local parent = rawget(node, "__parent")
		if parent == serverModel then
			return CONTAINERS[node.__c.name] and node or nil
		end
		node = parent
	end
	return nil
end

function Replication.parentChanged(instance, oldParent, newParent)
	if rawget(instance, "__dm") ~= serverModel then
		return
	end
	local wasReplicated = rawget(instance, "__rep")
	local isReplicated = newParent ~= nil and (rawget(newParent, "__rep") or containerOf(instance) ~= nil)
	if isReplicated then
		markReplicated(instance, true)
		for _, client in Replication.clients do
			if rawget(instance, "__serverOnly") then
				continue
			end
			if isStreamed(instance) and not client.map[instance] and not inRange(client, instance) then
				client.waiting[instance] = true
			else
				enqueue(client, { kind = "add", parent = newParent, data = snapshot(instance, client) })
			end
		end
	elseif wasReplicated then
		markReplicated(instance, nil)
		for _, client in Replication.clients do
			client.waiting[instance] = nil
			enqueue(client, { kind = "remove", source = instance, destroyed = newParent == nil })
		end
	end
end

function Replication.propertyChanged(instance, prop, value)
	if not rawget(instance, "__rep") or #Replication.clients == 0 or LOCAL_PROPERTIES[prop] then
		return
	end
	if instance.__c.name == "ScreenGui" or string.sub(prop, 1, 2) == "__" then
		return
	end
	Replication.stats.properties += 1
	for _, client in Replication.clients do
		-- The owning client simulates its own character.
		-- An anchored assembly has no network owner: the server's position counts
		local assembly = rawget(instance, "__ownedBy") and rawget(instance, "__parent")
		local root = assembly and assembly:FindFirstChild("HumanoidRootPart")
		local owned = rawget(instance, "__ownedBy") == client.serverPlayer and not (root and root.Anchored)
		if prop == "CFrame" and owned and not Replication.forceCFrame then
			continue
		end
		if not client.waiting[instance] then
			enqueue(client, { kind = "prop", source = instance, prop = prop, value = value })
		end
	end
end

function Replication.attributeChanged(instance, name, value)
	if rawget(instance, "__rep") then
		for _, client in Replication.clients do
			enqueue(client, { kind = "attr", source = instance, name = name, value = value })
		end
	end
end

function Replication.tagChanged(instance, tag, added)
	if rawget(instance, "__rep") then
		for _, client in Replication.clients do
			enqueue(client, { kind = "tag", source = instance, tag = tag, added = added })
		end
	end
end

function Replication.terrainChanged(terrain, op)
	if rawget(terrain, "__dm") == serverModel then
		for _, client in Replication.clients do
			enqueue(client, { kind = "terrain", op = op })
		end
	end
end

function Replication.terrainColor(terrain, material, color)
	if rawget(terrain, "__dm") == serverModel then
		for _, client in Replication.clients do
			enqueue(client, { kind = "terrainColor", material = material, color = color })
		end
	end
end

--------------------------------------------------------------------------------
-- Remote events
--------------------------------------------------------------------------------
local VALUE_SIZE = {
	Vector3 = 13, CFrame = 20, Color3 = 13, UDim2 = 17, UDim = 9, Vector2 = 9, EnumItem = 5, NumberRange = 9,
	ColorSequence = 40, NumberSequence = 40, BrickColor = 5, Ray = 25, Rect = 17,
}

-- Copies arguments the way the engine would and rejects shapes it silently mangles.
local function pack(value, path)
	local kind = type(value)
	if kind == "table" then
		if isInstance(value) then
			return value, 9
		end
		local special = Instances.typeOf(value)
		if special ~= "table" then
			error(`Remote argument {path} has type {special}, which cannot be sent`, 0)
		end
		if getmetatable(value) then
			error(`Remote argument {path} has a metatable; it would be lost`, 0)
		end
		local copy, bytes = {}, 2
		local numeric, named, highest, count = false, false, 0, 0
		for key, item in value do
			if type(key) == "number" then
				numeric = true
				count += 1
				highest = math.max(highest, key)
			elseif type(key) == "string" then
				named = true
				bytes += #key + 1
			else
				error(`Remote argument {path} uses a {typeof(key)} key`, 0)
			end
			local packed, size = pack(item, `{path}.{tostring(key)}`)
			copy[key] = packed
			bytes += size
		end
		if numeric and named then
			error(`Remote argument {path} mixes numeric and string keys; the string part would be dropped`, 0)
		end
		if numeric and highest ~= count then
			error(`Remote argument {path} is a sparse array ({count} items, highest {highest})`, 0)
		end
		return copy, bytes
	elseif kind == "function" or kind == "thread" then
		error(`Remote argument {path} is a {kind}`, 0)
	elseif kind == "string" then
		return value, #value + 2
	elseif kind == "number" then
		return value, 9
	elseif kind == "boolean" or kind == "nil" then
		return value, 1
	end
	return value, VALUE_SIZE[typeof(value)] or 16
end

local function packArguments(remote, reliable, ...)
	local args = table.pack(...)
	local total = 0
	for index = 1, args.n do
		local copy, size = pack(args[index], `#{index} of {remote.Name}`)
		args[index] = copy
		total += size
	end
	if not reliable and total > 1000 then
		error(`UnreliableRemoteEvent {remote.Name} payload is {total} bytes (limit 1000)`, 0)
	end
	local stats = Replication.stats
	stats.events += 1
	stats.bytes += total
	local entry = stats.byRemote[remote.Name] or { count = 0, bytes = 0 }
	entry.count += 1
	entry.bytes += total
	stats.byRemote[remote.Name] = entry
	return args
end

local function mapper(translateValue)
	local function convert(value)
		if isInstance(value) then
			return translateValue(value)
		elseif type(value) == "table" and getmetatable(value) == nil then
			local copy = {}
			for key, item in value do
				copy[key] = convert(item)
			end
			return copy
		end
		return value
	end
	return convert
end

function Replication.toClient(remote, player, reliable, ...)
	local args = packArguments(remote, reliable, ...)
	for _, client in Replication.clients do
		if client.serverPlayer == player then
			if not reliable then
				dropCounter += 1
				if dropCounter % math.floor(1 / math.max(Replication.unreliableLoss, 1e-6)) == 0 then
					return
				end
			end
			enqueue(client, {
				kind = "event",
				source = remote,
				args = args,
				unpackInstance = mapper(function(value)
					return client.map[value]
				end),
			})
		end
	end
end

function Replication.toAllClients(remote, reliable, ...)
	for _, client in Replication.clients do
		Replication.toClient(remote, client.serverPlayer, reliable, ...)
	end
end

function Replication.toServer(remote, reliable, ...)
	local dm = rawget(remote, "__dm")
	local serverRemote = rawget(remote, "__fromServer")
	local args = packArguments(remote, reliable, ...)
	for _, client in Replication.clients do
		if client.dm == dm then
			if not serverRemote then
				error(`FireServer on {remote.Name}, which does not exist on the server`)
			end
			local convert = mapper(function(value)
				return rawget(value, "__fromServer")
			end)
			for index = 1, args.n do
				args[index] = convert(args[index])
			end
			table.insert(client.outgoing, { time = Scheduler.now + Replication.latency, remote = serverRemote, args = args })
		end
	end
end

--------------------------------------------------------------------------------
-- Joining
--------------------------------------------------------------------------------
function Replication.addClient(client)
	client.map = {}
	client.queue = {}
	client.outgoing = {}
	client.waiting = {}
	client.unresolved = {}
	client.map[serverModel] = client.dm
	table.insert(Replication.clients, client)
	for _, container in serverModel.__children do
		if CONTAINERS[container.__c.name] then
			markReplicated(container, true)
			local target = client.dm:GetService(container.__c.name)
			client.map[container] = target
			local data = snapshot(container, client)
			for prop, value in data.props do
				if not isInstance(value) and prop ~= "Name" and not LOCAL_PROPERTIES[prop] then
					target.__p[prop] = value
				end
			end
			target.__fromServer = container
			target.__attrs = data.attrs
			for _, child in data.children do
				if child.class == "Camera" then
					continue
				end
				build(client, child, target)
			end
		end
	end
	resolveReferences(client)
	-- Terrain arrives as a copy of the voxel log.
	local source = Spatial.stateOf(serverModel:GetService("Workspace")).terrain
	local target = Spatial.stateOf(client.dm:GetService("Workspace"))
	target.terrain = { ops = table.clone(source.ops), index = {}, version = source.version }
	for key, list in source.index do
		target.terrain.index[key] = table.clone(list)
	end
end

function Replication.removeClient(client)
	local index = table.find(Replication.clients, client)
	if index then
		table.remove(Replication.clients, index)
	end
end

Replication.translate = translate
Replication.pack = pack

local _ = roblox
return Replication
