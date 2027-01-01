--!strict
--[[
	Signal
	A small, allocation-light event primitive used everywhere systems need to talk
	without depending on each other. Handlers run in their own coroutine, so a
	yielding or erroring handler never blocks the ones after it.
]]

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Wait: (self: Signal<T...>) -> T...,
	Fire: (self: Signal<T...>, T...) -> (),
	DisconnectAll: (self: Signal<T...>) -> (),
}

local ConnectionClass = {}
ConnectionClass.__index = ConnectionClass

function ConnectionClass.Disconnect(self: any)
	if not self.Connected then
		return
	end
	self.Connected = false
	local handlers = self._signal._handlers
	local index = table.find(handlers, self)
	if index then
		-- Copy-on-write keeps an in-flight Fire() iterating over a stable list.
		local copy = table.clone(handlers)
		table.remove(copy, index)
		self._signal._handlers = copy
	end
end

local SignalClass = {}
SignalClass.__index = SignalClass

function SignalClass.Connect(self: any, callback: (...any) -> ()): Connection
	assert(type(callback) == "function", "Signal:Connect expects a function")
	local connection = setmetatable({
		Connected = true,
		_signal = self,
		_callback = callback,
	}, ConnectionClass)
	local copy = table.clone(self._handlers)
	table.insert(copy, connection)
	self._handlers = copy
	return connection :: any
end

function SignalClass.Once(self: any, callback: (...any) -> ()): Connection
	local connection: Connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		callback(...)
	end)
	return connection
end

function SignalClass.Wait(self: any): ...any
	local thread = coroutine.running()
	self:Once(function(...)
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end

function SignalClass.Fire(self: any, ...: any)
	for _, connection in self._handlers do
		if connection.Connected then
			task.spawn(connection._callback, ...)
		end
	end
end

function SignalClass.DisconnectAll(self: any)
	for _, connection in self._handlers do
		connection.Connected = false
	end
	self._handlers = {}
end

local Signal = {}

function Signal.new(): any
	return setmetatable({ _handlers = {} }, SignalClass)
end

return Signal
