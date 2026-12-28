--!nonstrict
--[[
	Virtual-time task scheduler. Nothing here waits on the real clock, so ten minutes of
	gameplay can be simulated in seconds and every run is deterministic.
]]
local Scheduler = {}

Scheduler.now = 100 -- start above zero so "0" can never be mistaken for a real timestamp
Scheduler.frame = 0
Scheduler.errors = {}
Scheduler.warnings = {}
Scheduler.context = nil
Scheduler.onError = nil

local heap = {}
local heapSize = 0
local sequence = 0
local deferred = {}
local cancelled = setmetatable({}, { __mode = "k" })
local threadContext = setmetatable({}, { __mode = "k" })
local waitStart = setmetatable({}, { __mode = "k" })

local function before(a, b)
	if a.time == b.time then
		return a.order < b.order
	end
	return a.time < b.time
end

local function push(entry)
	heapSize += 1
	local index = heapSize
	while index > 1 do
		local parent = index // 2
		if before(entry, heap[parent]) then
			heap[index] = heap[parent]
			index = parent
		else
			break
		end
	end
	heap[index] = entry
end

local function pop()
	local top = heap[1]
	local last = heap[heapSize]
	heap[heapSize] = nil
	heapSize -= 1
	if heapSize > 0 then
		local index = 1
		while true do
			local child = index * 2
			if child > heapSize then
				break
			end
			if child < heapSize and before(heap[child + 1], heap[child]) then
				child += 1
			end
			if before(heap[child], last) then
				heap[index] = heap[child]
				index = child
			else
				break
			end
		end
		heap[index] = last
	end
	return top
end

local function report(thread, message, context)
	local text = tostring(message)
	local trace = debug.traceback(thread)
	local entry = { message = text, trace = trace, context = context and context.name or "?", time = Scheduler.now }
	table.insert(Scheduler.errors, entry)
	if Scheduler.onError then
		Scheduler.onError(entry)
	end
end

function Scheduler.resume(thread, ...)
	if cancelled[thread] or coroutine.status(thread) ~= "suspended" then
		return
	end
	local previous = Scheduler.context
	local context = threadContext[thread] or previous
	Scheduler.context = context
	local ok, message = coroutine.resume(thread, ...)
	Scheduler.context = previous
	if not ok then
		report(thread, message, context)
	end
end

function Scheduler.setContext(thread, context)
	threadContext[thread] = context
end

local function toThread(target)
	if type(target) == "thread" then
		return target
	end
	assert(type(target) == "function", "task library expects a function or thread, got " .. typeof(target))
	local thread = coroutine.create(target)
	threadContext[thread] = Scheduler.context
	return thread
end

function Scheduler.spawn(target, ...)
	local thread = toThread(target)
	Scheduler.resume(thread, ...)
	return thread
end

function Scheduler.spawnIn(context, target, ...)
	local thread = toThread(target)
	threadContext[thread] = context
	Scheduler.resume(thread, ...)
	return thread
end

function Scheduler.defer(target, ...)
	local thread = toThread(target)
	table.insert(deferred, { thread = thread, args = table.pack(...) })
	return thread
end

function Scheduler.deferCall(context, callback, args)
	table.insert(deferred, { callback = callback, args = args, context = context })
end

function Scheduler.at(time, target, ...)
	local thread = toThread(target)
	sequence += 1
	push({ time = time, order = sequence, thread = thread, args = table.pack(...) })
	return thread
end

function Scheduler.delay(seconds, target, ...)
	return Scheduler.at(Scheduler.now + math.max(0, seconds or 0), target, ...)
end

function Scheduler.wait(seconds)
	local thread = coroutine.running()
	assert(coroutine.isyieldable(), "attempt to yield from a non-yieldable context")
	waitStart[thread] = Scheduler.now
	sequence += 1
	push({ time = Scheduler.now + math.max(1e-6, seconds or 0), order = sequence, thread = thread, waited = true })
	return coroutine.yield()
end

function Scheduler.cancel(thread)
	assert(type(thread) == "thread", "task.cancel expects a thread, got " .. typeof(thread))
	cancelled[thread] = true
	if coroutine.status(thread) == "suspended" then
		pcall(coroutine.close, thread)
	end
end

function Scheduler.flush()
	local guard = 0
	while #deferred > 0 do
		guard += 1
		if guard > 200 then
			table.clear(deferred)
			error("Deferred event re-entrancy limit exceeded (an event keeps triggering itself)")
		end
		local batch = deferred
		deferred = {}
		for _, item in batch do
			if item.thread then
				Scheduler.resume(item.thread, table.unpack(item.args, 1, item.args.n))
			else
				Scheduler.spawnIn(item.context, item.callback, table.unpack(item.args, 1, item.args.n))
			end
		end
	end
end

-- Resumes every sleeping thread that is due.
function Scheduler.resumeDue()
	local now = Scheduler.now
	while heapSize > 0 and heap[1].time <= now do
		local entry = pop()
		if entry.waited then
			local started = waitStart[entry.thread] or now
			Scheduler.resume(entry.thread, now - started)
		else
			Scheduler.resume(entry.thread, table.unpack(entry.args, 1, entry.args.n))
		end
		Scheduler.flush()
	end
end

function Scheduler.reset()
	table.clear(heap)
	heapSize = 0
	table.clear(deferred)
	Scheduler.now = 100
	Scheduler.frame = 0
	Scheduler.errors = {}
	Scheduler.warnings = {}
end

return Scheduler
