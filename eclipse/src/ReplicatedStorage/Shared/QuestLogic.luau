--!nonstrict
--[[
	QuestLogic
	Questions about quests that both sides ask: what is available, which objectives are
	live, who wants to talk to me. Pure functions over a profile; only QuestService changes
	anything.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)

local QuestLogic = {}

-- Side quests show up a few levels before they are meant to be done
local LEVEL_AHEAD = 4

function QuestLogic.isAvailable(data: any, quest: any): boolean
	if quest.Type == "Daily" or quest.Auto or not quest.Giver then
		return false
	end
	if data.Quests.Active[quest.Id] or data.Quests.Completed[quest.Id] then
		return false
	end
	for _, required in quest.Requires do
		if not data.Quests.Completed[required] then
			return false
		end
	end
	return quest.Type == "Main" or data.Level >= quest.Level - LEVEL_AHEAD
end

function QuestLogic.progress(active: any, index: number): number
	return if active then active[tostring(index)] or 0 else 0
end

function QuestLogic.objectiveDone(quest: any, active: any, index: number): boolean
	return QuestLogic.progress(active, index) >= quest.Objectives[index].Count
end

-- Objectives the player can work on now. Ordered quests reveal one at a time.
function QuestLogic.live(quest: any, active: any): { number }
	local list = {}
	for index in quest.Objectives do
		if not QuestLogic.objectiveDone(quest, active, index) then
			table.insert(list, index)
			if quest.Ordered then
				break
			end
		end
	end
	return list
end

function QuestLogic.isReady(quest: any, active: any): boolean
	return active ~= nil and #QuestLogic.live(quest, active) == 0
end

-- The main quest waiting to be accepted, if none is running.
function QuestLogic.nextMain(data: any): any
	for _, id in QuestConfig.MainOrder do
		if data.Quests.Active[id] then
			return nil
		end
		if not data.Quests.Completed[id] then
			return QuestConfig.get(id)
		end
	end
	return nil
end

--[[
	How far a lifetime-based objective already is before anyone counts anything: a waystone
	attuned last week still counts today.
]]
function QuestLogic.already(data: any, objective: any): number
	local unlocks = data.Unlocks
	local kind = objective.Type
	if kind == "Attune" then
		return if unlocks.Waystones[objective.Waystone] then 1 else 0
	elseif kind == "Reach" then
		return if unlocks.Landmarks[objective.Landmark] then 1 else 0
	elseif kind == "Boss" then
		return if (unlocks.Bosses[objective.Boss] or 0) > 0 then 1 else 0
	elseif kind == "Kindle" or kind == "Discover" then
		local known = if kind == "Kindle" then unlocks.Flames else unlocks.Landmarks
		local count = 0
		for _, id in objective.Ids do
			if known[id] then
				count += 1
			end
		end
		return count
	elseif kind == "Upgrade" then
		local best = 0
		for _, entry in data.Inventory.Items do
			best = math.max(best, entry.Upgrade or 0)
		end
		return best
	elseif kind == "Counter" and objective.Lifetime then
		return data.Stats[objective.Stat] or 0
	end
	return 0
end

export type NpcQuest = { Quest: any, State: "TurnIn" | "Offer" | "Active" | "Talk", Index: number? }

-- Everything an NPC has to say about quests right now, most urgent first.
function QuestLogic.forNpc(data: any, npcId: string): { NpcQuest }
	local list: { NpcQuest } = {}
	for id, active in data.Quests.Active do
		local quest = QuestConfig.get(id)
		if quest then
			local ready = QuestLogic.isReady(quest, active)
			if ready and quest.TurnIn == npcId then
				table.insert(list, { Quest = quest, State = "TurnIn" })
			elseif not ready then
				local talking = false
				for _, index in QuestLogic.live(quest, active) do
					local objective = quest.Objectives[index]
					if objective.Type == "Talk" and objective.Npc == npcId then
						talking = true
						table.insert(list, { Quest = quest, State = "Talk", Index = index })
					end
				end
				if not talking and quest.Giver == npcId and quest.Active then
					table.insert(list, { Quest = quest, State = "Active" })
				end
			end
		end
	end
	for _, quest in QuestConfig.Quests do
		if quest.Giver == npcId and QuestLogic.isAvailable(data, quest) then
			table.insert(list, { Quest = quest, State = "Offer" })
		end
	end
	local urgency = { TurnIn = 1, Talk = 2, Offer = 3, Active = 4 }
	table.sort(list, function(a, b)
		if a.State ~= b.State then
			return urgency[a.State] < urgency[b.State]
		elseif (a.Quest.Type == "Main") ~= (b.Quest.Type == "Main") then
			return a.Quest.Type == "Main"
		end
		return a.Quest.Id < b.Quest.Id
	end)
	return list
end

-- Symbol above an NPC's head: "TurnIn", "Talk", "Offer" or nil.
function QuestLogic.marker(data: any, npcId: string): string?
	local first = QuestLogic.forNpc(data, npcId)[1]
	return if first and first.State ~= "Active" then first.State else nil
end

function QuestLogic.isMainOffer(data: any, npcId: string): boolean
	local first = QuestLogic.forNpc(data, npcId)[1]
	return first ~= nil and first.Quest.Type == "Main"
end

-- What an NPC says when there is nothing more pressing.
function QuestLogic.greeting(data: any, npc: any): { string }
	local lines = npc.Greetings[1].Lines
	for _, greeting in npc.Greetings do
		if greeting.After == "" or data.Quests.Completed[greeting.After] then
			lines = greeting.Lines
		end
	end
	return lines
end

--[[
	Where the tracker should point for an objective: { Position?, Npc?, Name? }.
	Returns nil when the goal is a kind of thing rather than a place.
]]
function QuestLogic.destination(data: any, quest: any, active: any): any
	if QuestLogic.isReady(quest, active) then
		return if quest.TurnIn then { Npc = quest.TurnIn } else nil
	end
	local index = QuestLogic.live(quest, active)[1]
	local objective = quest.Objectives[index]
	if not objective then
		return nil
	elseif objective.Type == "Talk" then
		return { Npc = objective.Npc }
	elseif objective.Type == "Attune" then
		return { Waystone = objective.Waystone }
	elseif objective.Type == "Reach" then
		return { Landmark = objective.Landmark }
	elseif objective.Type == "Boss" then
		return { Boss = objective.Boss }
	elseif objective.Type == "Kindle" then
		for _, id in objective.Ids do
			if not data.Unlocks.Flames[id] then
				return { Flame = id }
			end
		end
	elseif objective.Type == "Interact" then
		local marks = active.Marks or {}
		for _, id in objective.Ids or { objective.Id } do
			if not marks[id] then
				return { Inspect = id }
			end
		end
	elseif objective.Type == "Kill" and objective.Enemy then
		return { Enemy = objective.Enemy }
	elseif objective.Type == "Kill" and objective.Family then
		return { Family = objective.Family }
	elseif objective.Type == "Upgrade" then
		return { Npc = "Bram" }
	end
	return nil
end

function QuestLogic.rewardItems(quest: any): { string }
	local list = {}
	for _, id in quest.Rewards.Items or {} do
		if ItemConfig.get(id) then
			table.insert(list, id)
		end
	end
	return list
end

function QuestLogic.npcName(id: string): string
	local npc = NpcConfig.get(id)
	return if npc then npc.Name else id
end

return QuestLogic
