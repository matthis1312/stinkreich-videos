--!nonstrict
-- RBXScriptSignal emulation with SignalBehavior.Deferred semantics (the modern default):
-- handlers never run inside the statement that fired them.
local Scheduler = require("./Scheduler")

local Signals = {}

local Connection = {}
Connection.__index = Connection
Connection.__type = "RBXScriptConnection"
Connection.__tostring = function()
	return "Connection"
end

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local list = self.signal.connections
	local index = table.find(list, self)
	if index then
		local copy = table.clone(list)
		table.remove(copy, index)
		self.signal.connections = copy
	end
end
Connection.disconnect = Connection.Disconnect

local Signal = {}
Signal.__index = Signal
Signal.__type = "RBXScriptSignal"
Signal.__tostring = function(self)
	return "Signal " .. self.name
end

function Signal:Connect(callback)
	if type(callback) ~= "function" then
		error("Attempt to connect failed: Passed value is not a function (" .. self.name .. ")", 2)
	end
	local connection = setmetatable({
		Connected = true,
		signal = self,
		callback = callback,
		context = Scheduler.context,
	}, Connection)
	local copy = table.clone(self.connections)
	table.insert(copy, connection)
	self.connections = copy
	if self.queued then
		local queued = self.queued
		self.queued = nil
		for _, args in queued do
			self:fire(table.unpack(args, 1, args.n))
		end
	end
	return connection
end
Signal.connect = Signal.Connect
Signal.ConnectParallel = Signal.Connect

function Signal:Once(callback)
	local connection
	connection = self:Connect(function(...)
		if connection.Connected then
			connection:Disconnect()
			callback(...)
		end
	end)
	return connection
end

function Signal:Wait()
	local thread = coroutine.running()
	self:Once(function(...)
		Scheduler.resume(thread, ...)
	end)
	return coroutine.yield()
end
Signal.wait = Signal.Wait

function Signal:fire(...)
	if #self.connections == 0 then
		if self.queueWhenUnbound then
			self.queued = self.queued or {}
			if #self.queued < 512 then
				table.insert(self.queued, table.pack(...))
			end
		end
		return
	end
	local args = table.pack(...)
	for _, connection in self.connections do
		Scheduler.deferCall(connection.context, function(...)
			if connection.Connected then
				connection.callback(...)
			end
		end, args)
	end
end

function Signal:destroy()
	for _, connection in self.connections do
		connection.Connected = false
	end
	self.connections = {}
end

function Signals.new(name)
	return setmetatable({ name = name or "Event", connections = {} }, Signal)
end

function Signals.typeOf(value)
	local meta = getmetatable(value)
	if meta == Signal then
		return "RBXScriptSignal"
	elseif meta == Connection then
		return "RBXScriptConnection"
	end
	return nil
end

return Signals
