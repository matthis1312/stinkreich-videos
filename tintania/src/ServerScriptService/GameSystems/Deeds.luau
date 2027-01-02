--!nonstrict
--[[
	Deeds
	Everything worth remembering that a player does is noted here once. Statistics, stamps,
	the story and the daily tasks all read from it.

		Deeds.note(player, "Thing", { Hue = "Violet", Kind = "House" })
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Errands = require(ReplicatedStorage.Configurations.Errands)
local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Stamps = require(ReplicatedStorage.Configurations.Stamps)

local Deeds = {}

Deeds.Noted = Signal.new() -- (player, deed, details, amount)

-- Numbers that only ever grow: the story may ask for them even if they happened before
local LASTING = { NewPlace = true, Sketch = true, Buy = true, Blot = true, Great = true }

local function today(): number
	return os.time() // 86400
end

-- Without a deed all of them are looked at
local function stamps(player: Player, data: any, deed: string?)
	for _, id in Stamps.Order do
		local stamp = Stamps.List[id]
		if (not deed or stamp.Stat == deed) and not data.Stamps[id] and (data.Stats[stamp.Stat] or 0) >= stamp.Goal then
			Game.DataManager.set(player, "Stamps." .. id, true)
			Net.fire(player, "Notice", "Stamp", { Id = id })
			Game.Rewards.give(player, stamp.Drops, 0, "Stamp")
		end
	end
end

-- Some steps cannot be done any more on a server where others were faster
local function already(data: any, step: any): boolean
	if step.Id == "Quill" then
		local quill = Game.Canvas.villager("Quill")
		return quill ~= nil and quill.Done
	elseif step.Id == "Way" then
		return Game.Canvas.openWay()
	end
	return LASTING[step.Deed] == true and (data.Stats[step.Deed] or 0) >= step.Goal
end

local function story(player: Player, data: any, deed: string?, details: any, amount: number)
	local DataManager = Game.DataManager
	while true do
		local step = Errands.Story[data.Story.Step]
		if not step then
			return
		end
		if deed and step.Deed == deed and Errands.fits(step, details) then
			DataManager.set(player, "Story.Count", math.min(data.Story.Count + amount, step.Goal))
		end
		if data.Story.Count < step.Goal and not already(data, step) then
			return
		end
		DataManager.set(player, "Story.Step", data.Story.Step + 1)
		DataManager.set(player, "Story.Count", 0)
		Net.fire(player, "Notice", "Step", { Id = step.Id })
		Game.Rewards.give(player, step.Drops, step.Xp, "Step")
		deed = nil -- one deed finishes one step
	end
end

local function daily(player: Player, data: any, deed: string, details: any, amount: number)
	local DataManager = Game.DataManager
	Deeds.freshDay(player, data)
	local list = Errands.ofDay(data.Daily.Day)
	local open = 0
	for index, errand in list do
		local count = data.Daily.Counts[index] or 0
		if count < errand.Goal and errand.Deed == deed and Errands.fits(errand, details) then
			count = math.min(count + amount, errand.Goal)
			data.Daily.Counts[index] = count
			DataManager.touch(player, "Daily")
			if count >= errand.Goal then
				Net.fire(player, "Notice", "Daily", { Id = errand.Id, Goal = errand.Goal })
				Game.Rewards.give(player, errand.Drops, errand.Xp, "Daily")
			end
		end
		if count < errand.Goal then
			open += 1
		end
	end
	if open == 0 and not data.Daily.Paid then
		DataManager.set(player, "Daily.Paid", true)
		Net.fire(player, "Notice", "AllDaily", {})
		Game.Rewards.give(player, Errands.AllDone.Drops, Errands.AllDone.Xp, "Daily")
	end
end

function Deeds.freshDay(player: Player, data: any)
	if data.Daily.Day ~= today() then
		local counts = {}
		for index = 1, Errands.PerDay do
			counts[index] = 0
		end
		Game.DataManager.set(player, "Daily", { Day = today(), Counts = counts, Paid = false })
	end
end

function Deeds.note(player: Player, deed: string, details: any?, amount: number?)
	local data = Game.DataManager.data(player)
	if not data then
		return
	end
	local count = amount or 1
	local info = details or {}
	if data.Stats[deed] then
		Game.DataManager.add(player, "Stats." .. deed, count)
		stamps(player, data, deed)
	end
	daily(player, data, deed, info, count)
	story(player, data, deed, info, count)
	Deeds.Noted:Fire(player, deed, info, count)
end

function Deeds.Start()
	Game.DataManager.Loaded:Connect(function(player, data)
		Deeds.freshDay(player, data)
		stamps(player, data, nil) -- the game may have got new ones since the last visit
	end)
	task.spawn(function()
		while true do
			task.wait(3)
			for _, player in game:GetService("Players"):GetPlayers() do
				local data = Game.DataManager.data(player)
				if data then
					story(player, data, nil, {}, 0)
				end
			end
		end
	end)
end

return Deeds
