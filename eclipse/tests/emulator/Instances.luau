--!nonstrict
--[[
	Instance emulation.

	Every property, event and method access is checked against the real Roblox API
	(api.json). Touching something that does not exist, writing a read-only property or
	assigning the wrong type raises the same kind of error Roblox would, which is the
	main reason this emulator exists: Studio is not available in CI.
]]
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Scheduler = require("./Scheduler")
local Signals = require("./Signals")

local Instances = {}

-- Also used by the tests of Tintania, which run from the folder next door
local API = "tests/emulator/api.json"
local api = serde.decode("json", fs.readFile(if fs.isFile(API) then API else "../eclipse/" .. API))
local reflection = roblox.getReflectionDatabase()

local creatable = {}
for _, name in api.creatable do
	creatable[name] = true
end

Instances.api = api
Instances.methods = {} -- [className][method] = function
Instances.virtual = {} -- [className][property] = { get, set }
Instances.stats = { deprecated = {}, created = 0 }
Instances.replicator = nil -- set by Replication
Instances.spatial = nil -- set by Spatial

--------------------------------------------------------------------------------
-- Type checking
--------------------------------------------------------------------------------
local MT = {}

local function isInstance(value)
	return type(value) == "table" and getmetatable(value) == MT
end
Instances.isInstance = isInstance

function Instances.typeOf(value)
	if type(value) == "table" then
		local meta = getmetatable(value)
		if meta == MT then
			return "Instance"
		end
		local signal = Signals.typeOf(value)
		if signal then
			return signal
		end
		if type(meta) == "table" and meta.__robloxType then
			return meta.__robloxType
		end
	end
	return typeof(value)
end
local typeOf = Instances.typeOf

local stringLike = { string = true, ContentId = true, ProtectedString = true, BinaryString = true, QFont = true, QDir = true }
local checkerCache = {}

-- The definitions also describe datatypes (CFrame, UDim2, ...) as classes.
local function isInstanceClass(name)
	local definition = api.classes[name]
	while definition do
		if name == "Object" or name == "Instance" then
			return true
		end
		name = definition.super
		definition = name and api.classes[name]
	end
	return false
end

local function checkerFor(typ)
	local cached = checkerCache[typ]
	if cached then
		return cached
	end
	local optional = string.sub(typ, -1) == "?"
	local base = if optional then string.sub(typ, 1, -2) else typ
	local check
	if stringLike[base] then
		check = function(value)
			return type(value) == "string", "string"
		end
	elseif base == "number" then
		check = function(value)
			return type(value) == "number", "number"
		end
	elseif base == "boolean" then
		check = function(value)
			return type(value) == "boolean", "boolean"
		end
	elseif base == "any" or string.find(base, "[|{(]") then
		check = function()
			return true
		end
	elseif string.sub(base, 1, 4) == "Enum" and api.enums[string.sub(base, 5)] then
		local enumName = string.sub(base, 5)
		check = function(value)
			return typeof(value) == "EnumItem" and tostring(value.EnumType) == "Enum." .. enumName, "Enum." .. enumName
		end
	elseif isInstanceClass(base) then
		check = function(value)
			return isInstance(value) and value:IsA(base), base
		end
		optional = optional or true
	else
		check = function(value)
			return typeOf(value) == base, base
		end
	end
	local function checker(value)
		if value == nil then
			return optional, base
		end
		return check(value)
	end
	checkerCache[typ] = checker
	return checker
end

--------------------------------------------------------------------------------
-- Class flattening
--------------------------------------------------------------------------------
local classCache = {}

local function buildClass(name)
	local cached = classCache[name]
	if cached then
		return cached
	end
	local definition = api.classes[name]
	if not definition then
		return nil
	end
	local class = {
		name = name,
		props = {},
		events = {},
		methods = {},
		readonly = {},
		deprecated = {},
		ancestors = {},
		impl = {},
		virtual = {},
		check = {},
		defaults = {},
	}
	if definition.super then
		local parent = buildClass(definition.super)
		if parent then
			for _, field in { "props", "events", "methods", "readonly", "deprecated", "ancestors", "impl", "virtual", "check" } do
				for key, value in parent[field] do
					class[field][key] = value
				end
			end
			class.super = parent
		end
	end
	class.ancestors[name] = true
	for prop, typ in definition.props do
		class.props[prop] = typ
		class.check[prop] = checkerFor(typ)
	end
	for _, event in definition.events do
		class.events[event] = true
	end
	for _, method in definition.methods do
		class.methods[method] = true
	end
	for _, member in definition.readonly or {} do
		class.readonly[member] = true
	end
	for _, member in definition.deprecated do
		class.deprecated[member] = true
	end
	for method, implementation in Instances.methods[name] or {} do
		class.impl[method] = implementation
	end
	for prop, accessor in Instances.virtual[name] or {} do
		class.virtual[prop] = accessor
	end
	classCache[name] = class
	return class
end
Instances.getClass = buildClass

function Instances.resetClasses()
	table.clear(classCache)
end

local typeDefaults = {
	number = 0,
	boolean = false,
	string = "",
	ContentId = "",
	Vector3 = roblox.Vector3.zero,
	Vector2 = roblox.Vector2.zero,
	CFrame = roblox.CFrame.identity,
	Color3 = roblox.Color3.new(0, 0, 0),
	UDim2 = roblox.UDim2.new(),
	UDim = roblox.UDim.new(),
	NumberRange = roblox.NumberRange.new(0),
	Content = roblox.Content and (roblox.Content :: any).none,
	Rect = roblox.Rect.new(0, 0, 0, 0),
}

-- Corrections for defaults that the reflection database lacks or that differ for Instance.new.
local E = roblox.Enum :: any
local explicitDefaults = {
	Humanoid = { Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpHeight = 7.2, JumpPower = 50, HipHeight = 2, AutoRotate = true },
	Workspace = { DistributedGameTime = 0 },
	Sound = { IsLoaded = true, TimeLength = 1, PlaybackLoudness = 0 },
	ParticleEmitter = { Texture = "rbxasset://textures/particles/sparkles_main.dds" },
	Camera = { ViewportSize = roblox.Vector2.new(1920, 1080), FieldOfView = 70, NearPlaneZ = -0.1 },
	ProximityPrompt = { Enabled = true, MaxActivationDistance = 10, HoldDuration = 0 },
	TextLabel = { TextTransparency = 0, BackgroundTransparency = 0 },
	UIListLayout = { FillDirection = E.FillDirection.Vertical, HorizontalAlignment = E.HorizontalAlignment.Left, VerticalAlignment = E.VerticalAlignment.Top, SortOrder = E.SortOrder.Name },
	UIGridLayout = { FillDirection = E.FillDirection.Horizontal, HorizontalAlignment = E.HorizontalAlignment.Left, VerticalAlignment = E.VerticalAlignment.Top, SortOrder = E.SortOrder.Name },
}

local function defaultFor(class, prop)
	local cached = class.defaults[prop]
	if cached ~= nil then
		return cached
	end
	local value = nil
	local walk = class
	while walk do
		local explicit = explicitDefaults[walk.name]
		if explicit and explicit[prop] ~= nil then
			value = explicit[prop]
			break
		end
		walk = walk.super
	end
	if value == nil then
		local ok, definition = pcall(function()
			return reflection:GetClass(class.name)
		end)
		if ok and definition then
			local okValue, result = pcall(function()
				return definition.DefaultProperties[prop]
			end)
			if okValue then
				value = result
			end
		end
		if value ~= nil then
			local good = class.check[prop](value)
			if not good then
				value = nil
			end
		end
	end
	if value == nil then
		local typ = class.props[prop]
		if string.sub(typ, -1) == "?" or isInstanceClass(typ) then
			return nil
		end
		value = typeDefaults[typ]
		if value == nil and string.sub(typ, 1, 4) == "Enum" and api.enums[string.sub(typ, 5)] then
			-- Nearly every enum property starts at the item with the lowest value
			for _, item in E[string.sub(typ, 5)]:GetEnumItems() do
				if value == nil or item.Value < value.Value then
					value = item
				end
			end
		end
	end
	class.defaults[prop] = value
	return value
end
Instances.defaultFor = defaultFor

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------
local nextId = 0
Instances.welds = setmetatable({}, { __mode = "k" }) -- every Weld there is, for Emulator.solveWelds

local function construct(className)
	local class = buildClass(className)
	if not class then
		error(`Unable to create an Instance of type "{className}"`, 3)
	end
	nextId += 1
	Instances.stats.created += 1
	local instance = setmetatable({
		__c = class,
		__p = { Name = className },
		__children = {},
		__attrs = {},
		__tags = {},
		__signals = {},
		__id = nextId,
	}, MT)
	if className == "Weld" then
		Instances.welds[instance] = true
	end
	return instance
end
Instances.construct = construct

function Instances.new(className, parent)
	if type(className) ~= "string" then
		error("Instance.new expects a class name string", 2)
	end
	if not creatable[className] then
		error(`Unable to create an Instance of type "{className}"`, 2)
	end
	local instance = construct(className)
	instance.__dm = Scheduler.context and Scheduler.context.dm
	if parent ~= nil then
		instance.Parent = parent
	end
	return instance
end

function Instances.newSignal(name)
	return Signals.new(name)
end

function Instances.signal(instance, name)
	local signals = rawget(instance, "__signals")
	local signal = signals[name]
	if not signal then
		signal = Signals.new(`{instance.__c.name}.{name}`)
		signals[name] = signal
		if name == "OnServerEvent" or name == "OnClientEvent" then
			signal.queueWhenUnbound = true
		end
	end
	return signal
end

-- Fires only when somebody is listening; cheap enough for bulk world building.
local function fire(instance, name, ...)
	local signal = rawget(instance, "__signals")[name]
	if signal then
		signal:fire(...)
	end
end
Instances.fire = fire

function Instances.fullName(instance)
	local parts = {}
	local node = instance
	while node and node.__c.name ~= "DataModel" do
		table.insert(parts, 1, node.__p.Name)
		node = rawget(node, "__parent")
	end
	return table.concat(parts, ".")
end

--------------------------------------------------------------------------------
-- Tree
--------------------------------------------------------------------------------
local function each(instance, callback)
	callback(instance)
	for _, child in instance.__children do
		each(child, callback)
	end
end
Instances.each = each

local function rootOf(instance)
	local node = instance
	while true do
		local parent = rawget(node, "__parent")
		if not parent then
			return node
		end
		node = parent
	end
end
Instances.rootOf = rootOf

local function dataModelOf(instance)
	local root = rootOf(instance)
	return if root.__c.name == "DataModel" then root else nil
end
Instances.dataModelOf = dataModelOf

local function workspaceOf(instance)
	local node = instance
	while node do
		if node.__c.name == "Workspace" then
			return node
		end
		node = rawget(node, "__parent")
	end
	return nil
end
Instances.workspaceOf = workspaceOf

local function tagChanged(dm, instance, tag, added)
	local index = dm.__tagIndex[tag]
	if added then
		if not index then
			index = {}
			dm.__tagIndex[tag] = index
		end
		if index[instance] then
			return
		end
		index[instance] = true
		local signal = dm.__tagAdded[tag]
		if signal then
			signal:fire(instance)
		end
	elseif index and index[instance] then
		index[instance] = nil
		local signal = dm.__tagRemoved[tag]
		if signal then
			signal:fire(instance)
		end
	end
end
Instances.tagChanged = tagChanged

function Instances.setParent(instance, newParent)
	local oldParent = rawget(instance, "__parent")
	if oldParent == newParent then
		return
	end
	if rawget(instance, "__destroyed") and newParent ~= nil then
		error(`The Parent property of {instance.__p.Name} is locked, current parent: NULL, new parent {newParent.__p.Name}`, 3)
	end
	if newParent then
		if newParent == instance then
			error(`Attempt to set {Instances.fullName(instance)} as its own parent`, 3)
		end
		local node = rawget(newParent, "__parent")
		while node do
			if node == instance then
				error(`Attempt to set parent of {Instances.fullName(instance)} to {Instances.fullName(newParent)} would result in circular reference`, 3)
			end
			node = rawget(node, "__parent")
		end
	end

	local oldModel = dataModelOf(instance)
	local oldWorkspace = workspaceOf(instance)

	if oldParent then
		local siblings = oldParent.__children
		local index = table.find(siblings, instance)
		if index then
			table.remove(siblings, index)
		end
		local node = oldParent
		while node do
			local signal = node.__signals.DescendantRemoving
			if signal and #signal.connections > 0 then
				each(instance, function(descendant)
					signal:fire(descendant)
				end)
			end
			node = rawget(node, "__parent")
		end
		rawset(instance, "__parent", nil)
		fire(oldParent, "ChildRemoved", instance)
	end

	if newParent then
		rawset(instance, "__parent", newParent)
		table.insert(newParent.__children, instance)
	end

	local newModel = dataModelOf(instance)
	local newWorkspace = workspaceOf(instance)
	if newModel ~= oldModel then
		each(instance, function(descendant)
			if oldModel then
				for tag in descendant.__tags do
					tagChanged(oldModel, descendant, tag, false)
				end
			end
			if newModel then
				descendant.__dm = newModel
				for tag in descendant.__tags do
					tagChanged(newModel, descendant, tag, true)
				end
			end
		end)
	end
	if newWorkspace ~= oldWorkspace and Instances.spatial then
		each(instance, function(descendant)
			if descendant.__c.ancestors.BasePart then
				if oldWorkspace then
					Instances.spatial.remove(oldWorkspace, descendant)
				end
				if newWorkspace then
					Instances.spatial.add(newWorkspace, descendant)
				end
			end
		end)
	end

	if newParent then
		fire(newParent, "ChildAdded", instance)
		local node = newParent
		while node do
			local signal = node.__signals.DescendantAdded
			if signal and #signal.connections > 0 then
				each(instance, function(descendant)
					signal:fire(descendant)
				end)
			end
			node = rawget(node, "__parent")
		end
	end
	each(instance, function(descendant)
		fire(descendant, "AncestryChanged", instance, newParent)
	end)
	fire(instance, "Prop:Parent")
	if Instances.replicator then
		Instances.replicator.parentChanged(instance, oldParent, newParent)
	end
end

function Instances.changed(instance, prop, value)
	local signals = rawget(instance, "__signals")
	local specific = signals["Prop:" .. prop]
	if specific then
		specific:fire()
	end
	local general = signals.Changed
	if general then
		general:fire(prop)
	end
	if Instances.replicator then
		Instances.replicator.propertyChanged(instance, prop, value)
	end
end

--------------------------------------------------------------------------------
-- Metatable
--------------------------------------------------------------------------------
local function noteDeprecated(class, key)
	local id = `{class.name}.{key}`
	if not Instances.stats.deprecated[id] then
		Instances.stats.deprecated[id] = debug.traceback("", 3)
	end
end

MT.__type = "Instance"
MT.__tostring = function(self)
	return self.__p.Name
end

MT.__index = function(self, key)
	local value = rawget(self, "__p")[key]
	if value ~= nil then
		return value
	end
	if type(key) ~= "string" then
		error(`invalid argument #2 (string expected, got {typeof(key)})`, 2)
	end
	local class = rawget(self, "__c")
	if key == "Parent" then
		return rawget(self, "__parent")
	elseif key == "ClassName" then
		return class.name
	end
	local virtual = class.virtual[key]
	if virtual and virtual.get then
		return virtual.get(self)
	end
	if class.props[key] then
		if class.deprecated[key] then
			noteDeprecated(class, key)
		end
		return defaultFor(class, key)
	end
	if class.events[key] then
		return Instances.signal(self, key)
	end
	local implementation = class.impl[key]
	if implementation then
		if class.deprecated[key] then
			noteDeprecated(class, key)
		end
		return implementation
	end
	if class.methods[key] then
		error(`[emulator] {class.name}:{key}() is a real Roblox method but is not emulated yet`, 2)
	end
	for _, child in rawget(self, "__children") do
		if child.__p.Name == key then
			return child
		end
	end
	if string.sub(key, 1, 2) == "__" then
		return nil
	end
	error(`{key} is not a valid member of {class.name} "{Instances.fullName(self)}"`, 2)
end

MT.__newindex = function(self, key, value)
	if type(key) == "string" and string.sub(key, 1, 2) == "__" then
		rawset(self, key, value)
		return
	end
	local class = rawget(self, "__c")
	if key == "Parent" then
		if value ~= nil and not isInstance(value) then
			error(`invalid argument #3 (Instance expected, got {typeOf(value)})`, 2)
		end
		Instances.setParent(self, value)
		return
	end
	if not class.props[key] then
		error(`{tostring(key)} is not a valid member of {class.name} "{Instances.fullName(self)}"`, 2)
	end
	if class.readonly[key] then
		error(`Unable to assign property {key}. Property is read only`, 2)
	end
	local ok, expected = class.check[key](value)
	if not ok then
		error(`Unable to assign property {key} of {class.name}. {expected} expected, got {typeOf(value)}`, 2)
	end
	if type(value) == "number" and value ~= value then
		error(`[emulator] NaN assigned to {class.name}.{key}`, 2)
	end
	if class.deprecated[key] then
		noteDeprecated(class, key)
	end
	local virtual = class.virtual[key]
	if virtual and virtual.set then
		virtual.set(self, value)
		return
	end
	local props = rawget(self, "__p")
	local old = props[key]
	if old == nil then
		old = defaultFor(class, key)
	end
	if old == value then
		props[key] = value
		return
	end
	props[key] = value
	Instances.changed(self, key, value)
end

-- Writes a property from engine code: bypasses read-only checks but still notifies.
function Instances.set(instance, key, value)
	local props = instance.__p
	if props[key] == value then
		return
	end
	props[key] = value
	Instances.changed(instance, key, value)
end

return Instances
