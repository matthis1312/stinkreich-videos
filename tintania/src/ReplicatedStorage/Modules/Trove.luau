--!strict
--[[
	Trove
	Collects everything a system creates (instances, connections, threads, tweens,
	callbacks) so it can be released with a single Clean() call. Every controller and
	encounter owns one; leaks are the most common reason long Roblox sessions stutter.
]]

local RunService = game:GetService("RunService")

local Trove = {}
Trove.__index = Trove

export type Trove = typeof(setmetatable({} :: { _items: { any }, _cleaning: boolean }, Trove))

local function release(item: any, method: any)
	if type(method) == "function" then
		method(item)
	elseif method == "thread" then
		pcall(task.cancel, item)
	elseif method == "call" then
		item()
	elseif method == "disconnect" then
		item:Disconnect()
	else
		item[method](item)
	end
end

local function defaultMethod(item: any): any
	local kind = typeof(item)
	if kind == "function" then
		return "call"
	elseif kind == "thread" then
		return "thread"
	elseif kind == "RBXScriptConnection" then
		return "disconnect"
	elseif kind == "Instance" then
		return "Destroy"
	elseif kind == "table" then
		if type(item.Destroy) == "function" then
			return "Destroy"
		elseif type(item.Disconnect) == "function" then
			return "Disconnect"
		elseif type(item.Clean) == "function" then
			return "Clean"
		end
	end
	error(`Trove cannot determine how to clean up a {kind}`, 3)
end

function Trove.new(): Trove
	return setmetatable({ _items = {}, _cleaning = false }, Trove)
end

-- Tracks `item` and returns it. `method` overrides how it is released.
function Trove.Add<T>(self: Trove, item: T, method: any?): T
	if self._cleaning then
		-- Something was created while we were tearing down; release it immediately.
		release(item, method or defaultMethod(item))
		return item
	end
	table.insert(self._items, { item, method or defaultMethod(item) })
	return item
end

function Trove.Connect(self: Trove, signal: any, callback: (...any) -> ()): any
	return self:Add(signal:Connect(callback))
end

function Trove.Spawn(self: Trove, callback: (...any) -> (), ...: any): thread
	return self:Add(task.spawn(callback, ...))
end

function Trove.Delay(self: Trove, seconds: number, callback: (...any) -> (), ...: any): thread
	return self:Add(task.delay(seconds, callback, ...))
end

function Trove.Extend(self: Trove): Trove
	return self:Add(Trove.new())
end

function Trove.BindToRenderStep(self: Trove, name: string, priority: number, callback: (number) -> ())
	RunService:BindToRenderStep(name, priority, callback)
	self:Add(function()
		RunService:UnbindFromRenderStep(name)
	end)
end

-- Releases a single tracked item early.
function Trove.Remove(self: Trove, item: any): boolean
	for index, entry in self._items do
		if entry[1] == item then
			table.remove(self._items, index)
			release(entry[1], entry[2])
			return true
		end
	end
	return false
end

function Trove.Clean(self: Trove)
	if self._cleaning then
		return
	end
	self._cleaning = true
	local items = self._items
	self._items = {}
	-- Reverse order: dependants are normally added after what they depend on.
	for index = #items, 1, -1 do
		release(items[index][1], items[index][2])
	end
	self._cleaning = false
end

function Trove.Destroy(self: Trove)
	self:Clean()
end

function Trove.AttachToInstance(self: Trove, instance: Instance)
	self:Connect(instance.Destroying, function()
		self:Clean()
	end)
end

return Trove
