--!nonstrict
--[[
	QuestService
	Starts, advances and completes quests. Progress comes only from things the server saw
	happen (EventBus), never from the client.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventBus = require(ServerScriptService.EventBus)
local LandmarkRegions = require(ReplicatedStorage.Configurations.WorldLayout).Landmarks
local Net = require(ReplicatedStorage.Modules.Net)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local Services = require(ServerScriptService.Services)

local QuestService = {}

local DAILY_COUNT = 3

local landmarkRegion: { [string]: string } = {}
for _, landmark in LandmarkRegions do
	landmarkRegion[landmark.Id] = landmark.Region
end

--------------------------------------------------------------------------------
-- LIFE OF A QUEST
--------------------------------------------------------------------------------
local function track(player: Player, id: string)
	Services.PlayerData.set(player, "Quests.Tracked", id)
end

-- Moves on to something sensible when the tracked quest is finished.
local function retrack(player: Player, data: any)
	if data.Quests.Active[data.Quests.Tracked] then
		return
	end
	local best = ""
	for id in data.Quests.Active do
		local quest = QuestConfig.get(id)
		if quest and quest.Type == "Main" then
			best = id
		end
	end
	-- With nothing chosen the interface points to the next part of the story
	track(player, best)
end

function QuestService.complete(player: Player, id: string)
	local data = Services.PlayerData.data(player)
	local quest = QuestConfig.get(id)
	if not data or not quest or not data.Quests.Active[id] then
		return
	end
	Services.PlayerData.set(player, "Quests.Active." .. id, nil)
	local rewards = quest.Rewards
	if quest.Type == "Daily" then
		Services.PlayerData.set(player, "Quests.Daily.Done." .. id, true)
		rewards = QuestConfig.dailyRewards(rewards.Scaled, data.Level)
	else
		Services.PlayerData.set(player, "Quests.Completed." .. id, os.time())
	end
	Services.LootService.quest(player, rewards)
	if rewards.Flask then
		Services.PlayerData.add(player, "FlaskBonus", rewards.Flask)
		Services.CombatService.refillFlasks(player)
	end
	if rewards.Title then
		Services.ProgressionService.unlockTitle(player, rewards.Title)
	end
	Net.fire(player, "QuestEvent", "Completed", id)
	retrack(player, data)
	Services.AchievementService.count(player, "Quests")
	EventBus.QuestCompleted:Fire(player, id)
end

local function finishIfReady(player: Player, quest: any, active: any)
	if QuestLogic.isReady(quest, active) then
		if quest.TurnIn then
			Net.fire(player, "QuestEvent", "Ready", quest.Id)
		else
			QuestService.complete(player, quest.Id)
		end
	end
end

-- Counts what the player had already done before an objective went live.
local function catchUp(player: Player, data: any, quest: any, active: any)
	local changed = true
	while changed do
		changed = false
		for _, index in QuestLogic.live(quest, active) do
			local objective = quest.Objectives[index]
			local done = math.min(QuestLogic.already(data, objective), objective.Count)
			if done > QuestLogic.progress(active, index) then
				active[tostring(index)] = done
				-- Finishing one step may reveal the next
				changed = changed or done >= objective.Count
			end
		end
	end
end

function QuestService.start(player: Player, id: string): boolean
	local data = Services.PlayerData.data(player)
	local quest = QuestConfig.get(id)
	if not data or not quest or data.Quests.Active[id] or data.Quests.Completed[id] then
		return false
	end
	local active = {}
	catchUp(player, data, quest, active)
	Services.PlayerData.set(player, "Quests.Active." .. id, active)
	local tracked = QuestConfig.get(data.Quests.Tracked)
	local free = not tracked or not data.Quests.Active[tracked.Id]
	-- Quests that start by themselves do not push in front of anything
	if quest.Type == "Main" or (free and quest.Giver) then
		track(player, id)
	end
	Net.fire(player, "QuestEvent", "Started", id)
	finishIfReady(player, quest, active)
	return true
end

--[[
	Advances every live objective that `match` accepts. `match(objective, quest, active)`
	returns the amount to add, or nil. `absolute` replaces the progress instead.
]]
local function advance(player: Player, match: (any, any, any) -> number?, absolute: boolean?)
	local data = Services.PlayerData.data(player)
	if not data then
		return
	end
	local touched = {}
	for id, active in data.Quests.Active do
		local quest = QuestConfig.get(id)
		if quest then
			local changed = false
			for _, index in QuestLogic.live(quest, active) do
				local objective = quest.Objectives[index]
				local amount = match(objective, quest, active)
				if amount and amount > 0 then
					local before = QuestLogic.progress(active, index)
					local after = math.min(if absolute then math.max(amount, before) else before + amount, objective.Count)
					if after ~= before then
						active[tostring(index)] = after
						changed = true
						Net.fire(player, "QuestEvent", "Progress", id, index, after)
					end
				end
			end
			if changed then
				catchUp(player, data, quest, active)
				table.insert(touched, { quest, active })
			end
		end
	end
	for _, entry in touched do
		Services.PlayerData.touch(player, "Quests.Active." .. entry[1].Id)
		finishIfReady(player, entry[1], entry[2])
	end
end

-- Finishes a "Talk" objective once its lines have been heard.
function QuestService.talked(player: Player, npcId: string)
	advance(player, function(objective)
		return if objective.Type == "Talk" and objective.Npc == npcId then 1 else nil
	end)
end

--------------------------------------------------------------------------------
-- QUESTS THAT BEGIN BY THEMSELVES
--------------------------------------------------------------------------------
local automatic: { [string]: { any } } = { Region = {}, Echo = {}, Kindle = {} }
for _, quest in QuestConfig.Quests do
	if quest.Auto then
		local kind = string.split(quest.Auto, ":")[1]
		table.insert(automatic[kind], quest)
	end
end

local function today(): number
	return math.floor(os.time() / 86400)
end

-- Everyone gets the same three dailies, so friends can do them together.
function QuestService.rollDailies(player: Player)
	local data = Services.PlayerData.data(player)
	if not data or data.Quests.Daily.Day == today() then
		return
	end
	for _, id in data.Quests.Daily.Ids do
		if data.Quests.Active[id] then
			Services.PlayerData.set(player, "Quests.Active." .. id, nil)
		end
	end
	local pool = {}
	for _, id in QuestConfig.Dailies do
		local quest = QuestConfig.get(id)
		if quest and data.Level >= quest.Level then
			table.insert(pool, id)
		end
	end
	local random = Random.new(today())
	local ids = {}
	while #ids < DAILY_COUNT and #pool > 0 do
		table.insert(ids, table.remove(pool, random:NextInteger(1, #pool)))
	end
	Services.PlayerData.set(player, "Quests.Daily", { Day = today(), Ids = ids, Done = {} })
	for _, id in ids do
		Services.PlayerData.set(player, "Quests.Active." .. id, {})
	end
end

--------------------------------------------------------------------------------
-- EVENTS
--------------------------------------------------------------------------------
function QuestService.Init()
	EventBus.EnemyKilled:Connect(function(player, info)
		advance(player, function(objective)
			if objective.Type ~= "Kill" or (objective.Region and objective.Region ~= info.Region) then
				return nil
			end
			local matches = (objective.Family and objective.Family == info.Family)
				or (objective.Enemy and (objective.Enemy == info.Id or objective.Enemy == info.Base))
				or (objective.Elite and info.Elite)
			return if matches then 1 else nil
		end)
	end)
	EventBus.BossDefeated:Connect(function(player, bossId)
		advance(player, function(objective)
			return if objective.Type == "Boss" and objective.Boss == bossId then 1 else nil
		end)
	end)
	EventBus.LandmarkFound:Connect(function(player, id)
		advance(player, function(objective)
			if objective.Type == "Reach" then
				return if objective.Landmark == id then 1 else nil
			end
			return if objective.Type == "Discover" and table.find(objective.Ids, id) then 1 else nil
		end)
	end)
	EventBus.WaystoneAttuned:Connect(function(player, id)
		advance(player, function(objective)
			return if objective.Type == "Attune" and objective.Waystone == id then 1 else nil
		end)
	end)
	EventBus.FlameKindled:Connect(function(player, id)
		for _, quest in automatic.Kindle do
			if table.find(string.split(string.split(quest.Auto, ":")[2], ","), id) and QuestService.start(player, quest.Id) then
				return -- starting already counted this flame
			end
		end
		advance(player, function(objective)
			return if objective.Type == "Kindle" and table.find(objective.Ids, id) then 1 else nil
		end)
	end)
	EventBus.Inspected:Connect(function(player, id)
		advance(player, function(objective, _, active)
			if objective.Type ~= "Interact" then
				return nil
			end
			active.Marks = active.Marks or {}
			if active.Marks[id] or not (objective.Id == id or (objective.Ids and table.find(objective.Ids, id))) then
				return nil
			end
			active.Marks[id] = true
			return 1
		end)
	end)
	EventBus.ItemUpgraded:Connect(function(player, level)
		advance(player, function(objective)
			return if objective.Type == "Upgrade" then level else nil
		end, true)
	end)
	EventBus.StatChanged:Connect(function(player, stat, value, delta)
		advance(player, function(objective)
			if objective.Type ~= "Counter" or objective.Stat ~= stat then
				return nil
			end
			return if objective.Lifetime then nil else delta
		end)
		advance(player, function(objective)
			return if objective.Type == "Counter" and objective.Stat == stat and objective.Lifetime then value else nil
		end, true)
	end)
	EventBus.RegionEntered:Connect(function(player, region)
		for _, quest in automatic.Region do
			if quest.Region == region then
				QuestService.start(player, quest.Id)
			end
		end
	end)
	EventBus.EchoFound:Connect(function(player)
		for _, quest in automatic.Echo do
			QuestService.start(player, quest.Id)
		end
	end)
	EventBus.Spawned:Connect(QuestService.rollDailies)
end

function QuestService.Start()
	Net.on("QuestAction", function(player: Player, action: string, id: string)
		local data = Services.PlayerData.data(player)
		local quest = QuestConfig.get(id)
		if not data or not quest or not data.Quests.Active[id] then
			return
		end
		if action == "Track" then
			track(player, id)
		elseif quest.Type == "Side" then
			-- The story, surveys and dailies cannot be abandoned
			Services.PlayerData.set(player, "Quests.Active." .. id, nil)
			retrack(player, data)
		end
	end)
end

return QuestService
