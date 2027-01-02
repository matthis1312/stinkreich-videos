--!nonstrict
--[[
	Meter
	Counts what a client asks of the engine: properties written per frame, things created,
	rays cast, messages sent. The time a frame takes in the emulator says nothing about a
	phone, but these numbers do.

		local meter = Meter.new(world, client)
		meter:start()  world:run(5)  local use = meter:stop()
		use.Parts, use.Gui, use.Made, use.Rays        per frame
]]
local Harness = require("./Harness")
local Instances = require("../../../eclipse/tests/emulator/Instances")
local Spatial = require("../../../eclipse/tests/emulator/Spatial")
local Replication = require("../../../eclipse/tests/emulator/Replication")
local Scheduler = Harness.Emulator.Scheduler

local Meter = {}
Meter.__index = Meter

function Meter.new(world, client)
	local self = setmetatable({ world = world, client = client, on = false, count = {}, list = {} }, Meter)
	local changed, construct, raycast = Instances.changed, Instances.construct, Spatial.raycast
	local function mine()
		return self.on and Scheduler.context == client.context
	end
	local function add(key)
		self.count[key] = (self.count[key] or 0) + 1
	end
	Instances.changed = function(instance, key, value)
		if mine() then
			local class = instance.__c
			if class.props.AssemblyLinearVelocity or class.props.CFrame and class.props.CanCollide then
				add("Parts")
				add("Part." .. key)
				if self.detail then
					local parent = instance.Parent
					local name = if parent then `{parent.Name}/{instance.Name}.{key}` else `{instance.Name}.{key}`
					self.list[name] = (self.list[name] or 0) + 1
				end
			elseif class.props.AbsolutePosition then
				add("Gui")
				if self.detail then
					local name = `gui {instance.Name}.{key}`
					self.list[name] = (self.list[name] or 0) + 1
				end
			else
				add("Other")
				if self.detail then
					local name = `{class.name}.{key}`
					self.list[name] = (self.list[name] or 0) + 1
				end
			end
		end
		return changed(instance, key, value)
	end
	local _ = construct
	local setParent = Instances.setParent
	Instances.setParent = function(instance, parent)
		if self.detail and mine() and instance.__id > self.first and not self.seen[instance] and parent then
			self.seen[instance] = true
			local name = `NEW {instance.__c.name} {instance.Name} in {parent.Name}`
			self.list[name] = (self.list[name] or 0) + 1
		end
		return setParent(instance, parent)
	end
	Spatial.raycast = function(...)
		if mine() then
			add("Rays")
		end
		return raycast(...)
	end
	return self
end

function Meter:start(detail)
	self.count, self.list, self.detail = {}, {}, detail
	self.made = Instances.stats.created
	self.first, self.seen = Instances.stats.created, {}
	self.frame = Scheduler.frame
	self.events, self.bytes, self.properties = Replication.stats.events, Replication.stats.bytes, Replication.stats.properties
	self.from = Scheduler.now
	self.on = true
end

-- Averages per frame; Bytes and Events per second
function Meter:stop()
	self.on = false
	local frames = math.max(1, Scheduler.frame - self.frame)
	local seconds = math.max(0.01, Scheduler.now - self.from)
	local use = { Frames = frames }
	for key, count in self.count do
		use[key] = count / frames
	end
	for _, key in { "Parts", "Gui", "Other", "Rays" } do
		use[key] = use[key] or 0
	end
	use.Made = (Instances.stats.created - self.made) / seconds
	use.Events = (Replication.stats.events - self.events) / seconds
	use.Bytes = (Replication.stats.bytes - self.bytes) / seconds
	use.Properties = (Replication.stats.properties - self.properties) / seconds
	return use
end

-- What was written most, for finding out why. "NEW" lists what was created.
function Meter:top(count, prefix)
	local names = {}
	for name in self.list do
		if not prefix or string.sub(name, 1, #prefix) == prefix then
			table.insert(names, name)
		end
	end
	table.sort(names, function(a, b)
		return self.list[a] > self.list[b]
	end)
	local lines = {}
	for index = 1, math.min(count, #names) do
		table.insert(lines, string.format("%8d  %s", self.list[names[index]], names[index]))
	end
	return table.concat(lines, "\n")
end

-- Everything a client keeps, to see whether it grows: things and connections
function Meter:holds()
	local things, links = 0, 0
	local function count(item)
		things += 1
		for _, signal in item.__signals do
			links += if type(signal) == "table" and signal.connections then #signal.connections else 0
		end
	end
	for _, name in { "Workspace", "Players", "SoundService", "Lighting", "ReplicatedStorage", "UserInputService", "RunService", "GuiService" } do
		local service = self.client.dm:GetService(name)
		count(service)
		for _, item in service:GetDescendants() do
			count(item)
		end
	end
	return things, links
end

return Meter
