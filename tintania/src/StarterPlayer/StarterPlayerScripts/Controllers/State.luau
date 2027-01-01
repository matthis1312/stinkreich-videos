--!nonstrict
--[[
	State
	The client's copy of the player's profile. The server sends it once and then only the
	values that change. Nothing here is ever sent back; it exists to be displayed.

		State.get("Wearing.Brush")
		State.watch("Drops", function(drops) ... end)
		State.Pots.Red      what is left in the red pot
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Gear = require(ReplicatedStorage.Modules.Gear)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local State = {}

State.Data = nil :: any
State.Volatile = false -- true when progress cannot be saved this session
State.Loaded = Signal.new()
State.Pots = { Red = 0, Yellow = 0, Blue = 0 }
State.PotsChanged = Signal.new()
State.World = ReplicatedStorage.State :: any -- what everybody shares; see GameSystems/Districts

type Watcher = { Path: string, Callback: (any) -> (), Dirty: boolean }
local watchers: { Watcher } = {}

function State.clock(): number
	return Workspace:GetServerTimeNow()
end

function State.get(path: string): any
	local node = State.Data
	for _, key in string.split(path, ".") do
		if type(node) ~= "table" then
			return nil
		end
		-- The days are counted with numbers
		node = if node[key] ~= nil then node[key] else node[tonumber(key)]
	end
	return node
end

-- One path contains the other: "Stats" is affected by "Stats.Thing" and vice versa.
local function related(a: string, b: string): boolean
	if a == b then
		return true
	end
	local short, long = a, b
	if #short > #long then
		short, long = long, short
	end
	return string.sub(long, 1, #short + 1) == short .. "."
end

--[[
	Calls back now (if the profile is there) and whenever something at, above or below
	`path` changes; several changes in one message cause a single call. Returns a function
	that ends it.
]]
function State.watch(path: string, callback: (any) -> ()): () -> ()
	local watcher: Watcher = { Path = path, Callback = callback, Dirty = false }
	table.insert(watchers, watcher)
	if State.Data then
		task.spawn(callback, State.get(path))
	end
	return function()
		local index = table.find(watchers, watcher)
		if index then
			table.remove(watchers, index)
		end
	end
end

local function write(path: string, value: any)
	local keys = string.split(path, ".")
	local node = State.Data
	for index = 1, #keys - 1 do
		local child = node[keys[index]]
		if type(child) ~= "table" then
			child = {}
			node[keys[index]] = child
		end
		node = child
	end
	node[keys[#keys]] = value
end

local function patch(patches: { any })
	if not State.Data then
		return
	end
	for _, entry in patches do
		write(entry[1], entry[2])
		for _, watcher in watchers do
			watcher.Dirty = watcher.Dirty or related(watcher.Path, entry[1])
		end
	end
	for _, watcher in table.clone(watchers) do
		if watcher.Dirty then
			watcher.Dirty = false
			task.spawn(watcher.Callback, State.get(watcher.Path))
		end
	end
end

-- What a pot holds when it is full
function State.size(base: string): number
	return if State.Data then Gear.pot(State.Data, base) else 12
end

function State.brush(): Gear.Brush
	return Gear.brush(State.Data)
end

function State.setPot(base: string, count: number)
	if State.Pots[base] ~= count then
		State.Pots[base] = count
		State.PotsChanged:Fire(base)
	end
end

function State.Init()
	Net.on("Profile", function(data: any, info: any)
		State.Data = data
		State.Volatile = type(info) == "table" and info.Volatile == true
		State.Loaded:Fire(data)
		for _, watcher in table.clone(watchers) do
			task.spawn(watcher.Callback, State.get(watcher.Path))
		end
	end)
	Net.on("Patch", patch)
	Net.on("Pots", function(red: number, yellow: number, blue: number)
		for index, base in Hues.Base do
			State.setPot(base, ({ red, yellow, blue })[index])
		end
	end)
end

-- Asks for the profile until it arrives
function State.request()
	local tries = 0
	while not State.Data do
		if tries % 20 == 0 then
			Net.send("Ready")
		end
		tries += 1
		task.wait(0.1)
	end
end

return State
