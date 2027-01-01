--!nonstrict
--[[
	Districts
	How far each place is painted, and the circle it goes through:

	  Paint   players give things their colours back
	  Bloom   at 90 % a wave paints the rest; the place is in full bloom for a few minutes
	  then the page is turned: everything except the ways and the villagers becomes a pencil
	  drawing again and wishes for other colours.

	Everything clients need stands as attributes in ReplicatedStorage.State.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Configurations.Districts)
local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Districts = {}

Districts.State = {} :: { [string]: any }
Districts.Bloomed = Signal.new() -- (name)
Districts.Blooms = 0 -- since the Great Blot last came

local folder = Instance.new("Folder")
folder.Name = "State"
folder:SetAttribute("RainbowUntil", 0)
folder.Parent = ReplicatedStorage

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function write(state: any)
	state.Folder:SetAttribute("Progress", if state.Total > 0 then math.floor(state.Done / state.Total * 1000) / 1000 else 0)
	state.Folder:SetAttribute("Mode", state.Mode)
	state.Folder:SetAttribute("Page", state.Page)
	state.Folder:SetAttribute("Until", state.Until)
end

function Districts.playersIn(name: string): { Player }
	local result = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("District") == name then
			table.insert(result, player)
		end
	end
	return result
end

--------------------------------------------------------------------------------
-- RAINBOW
--------------------------------------------------------------------------------
function Districts.band(name: string)
	if folder:GetAttribute("Band_" .. name) then
		return
	end
	folder:SetAttribute("Band_" .. name, true)
	local count = 0
	for _, id in { "Great", table.unpack(Config.Order) } do
		if folder:GetAttribute("Band_" .. id) then
			count += 1
		end
	end
	if count < Rules.District.Rainbow then
		return
	end
	folder:SetAttribute("RainbowUntil", clock() + Rules.Reward.RainbowSeconds)
	Net.fireAll("Event", "Rainbow", {})
	for _, player in Players:GetPlayers() do
		Game.Deeds.note(player, "Rainbow")
	end
	task.delay(Rules.Reward.RainbowSeconds, function()
		for _, id in { "Great", table.unpack(Config.Order) } do
			local state = Districts.State[id]
			folder:SetAttribute("Band_" .. id, state ~= nil and state.Mode == "Bloom")
		end
	end)
end

--------------------------------------------------------------------------------
-- THE CIRCLE
--------------------------------------------------------------------------------
-- Turns the page: all that may fade becomes a drawing again
function Districts.turn(name: string)
	local state = Districts.State[name]
	state.Mode, state.Page, state.Until = "Paint", state.Page + 1, 0
	state.Folder:SetAttribute("WaveFrom", Config.List[name].Center)
	state.Folder:SetAttribute("WaveAt", clock())
	for _, object in Game.Canvas.List do
		if object.District == name and not object.Keep then
			Game.Canvas.clear(object, true)
		end
	end
	write(state)
	Net.fireAll("Event", "Page", { District = name, Page = state.Page })
end

function Districts.bloom(name: string, from: Vector3?)
	local state = Districts.State[name]
	if state.Mode == "Bloom" then
		return
	end
	state.Mode, state.Until = "Bloom", clock() + Rules.District.BloomSeconds
	state.Folder:SetAttribute("WaveFrom", from or Config.List[name].Center)
	state.Folder:SetAttribute("WaveAt", clock())
	write(state)
	for _, object in Game.Canvas.List do
		if object.District == name and not object.Done then
			Game.Canvas.finish(object)
		end
	end
	write(state)
	Districts.Blooms += 1
	local reward = Rules.Reward.Bloom
	for _, player in Players:GetPlayers() do
		local helped = state.Helpers[player] or 0
		if helped >= reward.Least then
			Game.Rewards.give(player, reward.Drops, reward.Xp, "Bloom")
			Game.Deeds.note(player, "Bloom", { District = name })
		elseif helped > 0 or player:GetAttribute("District") == name then
			Game.Rewards.give(player, reward.Drops * reward.Guest, reward.Xp * reward.Guest, "Bloom")
		end
		Net.fire(player, "Event", "Bloom", { District = name, Helped = state.Things[player] or 0 })
	end
	state.Helpers, state.Things = {}, {}
	Districts.band(name)
	Districts.Bloomed:Fire(name)
	local page = state.Page
	task.delay(Rules.District.BloomSeconds, function()
		if state.Mode == "Bloom" and state.Page == page then
			Districts.turn(name)
		end
	end)
end

local function count(name: string, change: number)
	local state = Districts.State[name]
	if state then
		state.Done += change
		write(state)
	end
end

function Districts.Init()
	for _, name in Config.Order do
		local item = Instance.new("Configuration")
		item.Name = name
		item.Parent = folder
		Districts.State[name] = { Name = name, Folder = item, Total = 0, Done = 0, Mode = "Paint", Page = 1, Until = 0, Helpers = {}, Things = {} }
	end
	Game.Canvas.Cleared:Connect(function(object, was)
		if was then
			count(object.District, -1)
		end
	end)
	Game.Canvas.Splashed:Connect(function(object, player)
		local state = Districts.State[object.District]
		state.Helpers[player] = (state.Helpers[player] or 0) + 1
	end)
	Game.Canvas.Finished:Connect(function(object, hands, player)
		local state = Districts.State[object.District]
		count(object.District, 1)
		for helper in hands do
			state.Things[helper] = (state.Things[helper] or 0) + 1
		end
		if player and state.Mode == "Paint" and state.Done >= state.Total * Rules.District.BloomAt then
			task.defer(Districts.bloom, object.District, object.Position)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, state in Districts.State do
			state.Helpers[player], state.Things[player] = nil, nil
		end
	end)
end

function Districts.Start()
	for _, object in Game.Canvas.List do
		local state = Districts.State[object.District]
		if state then
			state.Total += 1
		end
	end
	for _, state in Districts.State do
		write(state)
	end
end

return Districts
