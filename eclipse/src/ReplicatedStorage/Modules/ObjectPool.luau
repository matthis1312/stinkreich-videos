--!strict
--[[
	ObjectPool
	Reuses instances for effects that spawn many times per second. Instances are parked
	under a parent of nil rather than destroyed, which avoids both GC pressure and the
	cost of re-applying a dozen properties.
]]

local ObjectPool = {}
ObjectPool.__index = ObjectPool

export type ObjectPool = typeof(setmetatable(
	{} :: {
		_create: () -> any,
		_reset: ((any) -> ())?,
		_free: { any },
		_limit: number,
		InUse: number,
	},
	ObjectPool
))

function ObjectPool.new(create: () -> any, reset: ((any) -> ())?, limit: number?): ObjectPool
	return setmetatable({
		_create = create,
		_reset = reset,
		_free = {},
		_limit = limit or 128,
		InUse = 0,
	}, ObjectPool)
end

function ObjectPool.Get(self: ObjectPool): any
	self.InUse += 1
	local item = table.remove(self._free)
	if item then
		return item
	end
	return self._create()
end

function ObjectPool.Release(self: ObjectPool, item: any)
	self.InUse = math.max(0, self.InUse - 1)
	if self._reset then
		self._reset(item)
	end
	if #self._free >= self._limit then
		if typeof(item) == "Instance" then
			item:Destroy()
		end
		return
	end
	if typeof(item) == "Instance" then
		item.Parent = nil
	end
	table.insert(self._free, item)
end

function ObjectPool.Clear(self: ObjectPool)
	for _, item in self._free do
		if typeof(item) == "Instance" then
			item:Destroy()
		end
	end
	table.clear(self._free)
end

return ObjectPool
