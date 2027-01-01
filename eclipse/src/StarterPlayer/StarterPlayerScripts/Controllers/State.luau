--!nonstrict
--[[
	State
	The client's copy of the player's profile. The server sends it once and then only the
	values that change. Nothing here is ever sent back; it exists to be displayed.

		State.get("Inventory.Materials.EclipseShard")
		State.watch("Quests", function(quests) ... end)
		State.attribute("Health")
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local State = {}

local player = Players.LocalPlayer

State.Data = nil :: any
State.Stats = {} :: { [string]: any }
State.Volatile = false -- true when progress cannot be saved this session
State.Loaded = Signal.new()
State.Patched = Signal.new() -- (path, value, previous)
State.StatsChanged = Signal.new()

type Watcher = { Path: string, Callback: (any) -> (), Dirty: boolean }
local watchers: { Watcher } = {}

function State.get(path: string): any
	local node = State.Data
	for _, key in string.split(path, ".") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[key]
	end
	return node
end

-- One path contains the other: "Quests" is affected by "Quests.Active.X" and vice versa.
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

-- Calls back now (if the profile is there) and whenever something at, above or below
-- `path` changes; several changes in one message cause a single call.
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

local function notify()
	for _, watcher in table.clone(watchers) do
		if watcher.Dirty then
			watcher.Dirty = false
			task.spawn(watcher.Callback, State.get(watcher.Path))
		end
	end
end

local function write(path: string, value: any): any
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
	local previous = node[keys[#keys]]
	node[keys[#keys]] = value
	return previous
end

local function patch(patches: { any })
	if not State.Data then
		return
	end
	local changes = {}
	for _, entry in patches do
		local path, value = entry[1], entry[2]
		table.insert(changes, { path, value, write(path, value) })
		for _, watcher in watchers do
			if related(watcher.Path, path) then
				watcher.Dirty = true
			end
		end
	end
	for _, change in changes do
		State.Patched:Fire(change[1], change[2], change[3])
	end
	notify()
end

--------------------------------------------------------------------------------
-- LIVE COMBAT VALUES (player attributes)
--------------------------------------------------------------------------------
function State.attribute(name: string): any
	return player:GetAttribute(name)
end

function State.onAttribute(name: string, callback: (any) -> (), now: boolean?): RBXScriptConnection
	if now then
		task.spawn(callback, player:GetAttribute(name))
	end
	return player:GetAttributeChangedSignal(name):Connect(function()
		callback(player:GetAttribute(name))
	end)
end

function State.isAlive(): boolean
	return player.Character ~= nil and player:GetAttribute("Health") ~= nil and not player:GetAttribute("Dead")
end

--------------------------------------------------------------------------------
-- SESSION
--------------------------------------------------------------------------------
function State.Init()
	Net.on("Profile", function(data: any, info: any)
		State.Data = data
		State.Volatile = info ~= nil and info.Volatile == true
		for _, watcher in watchers do
			watcher.Dirty = true
		end
		State.Loaded:Fire(data)
		notify()
	end)
	Net.on("Patch", patch)
	Net.on("Stats", function(stats: any)
		State.Stats = stats
		State.StatsChanged:Fire(stats)
	end)
end

-- Tells the server that everyone is listening, then waits for the profile.
function State.request()
	local tries = 0
	repeat
		Net.send("ClientReady")
		tries += 1
		local deadline = os.clock() + 8
		while not State.Data and os.clock() < deadline do
			task.wait(0.05)
		end
	until State.Data or tries >= 30
end

return State
