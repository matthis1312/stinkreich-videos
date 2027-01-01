--!nonstrict
--[[
	Navigator
	Works out where things are that the compass, the quest tracker and the map point at.
	Shared by those views; holds no interface of its own.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyConfig = require(ReplicatedStorage.Configurations.EnemyConfig)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Navigator = {}

local function byId(list: { any }, id: string): any
	for _, entry in list do
		if entry.Id == id then
			return entry
		end
	end
	return nil
end

Navigator.byId = byId

-- The nearest camp with an enemy that `matches`.
local function camp(from: Vector3, matches: (string) -> boolean): Vector3?
	local best, near = nil, math.huge
	for _, entry in WorldContent.Camps do
		for _, group in entry.Enemies do
			local distance = (entry.Position - from).Magnitude
			if distance < near and matches(group[1]) then
				best, near = entry.Position, distance
			end
		end
	end
	return best
end

local function positionOf(list: { any }, id: string): Vector3?
	local entry = byId(list, id)
	return if entry then entry.Position else nil
end

-- Where a destination from QuestLogic lies, seen from `from`.
function Navigator.locate(goal: any, from: Vector3): Vector3?
	if not goal then
		return nil
	elseif goal.Npc then
		local npc = NpcConfig.Npcs[goal.Npc]
		return if npc then npc.Position else nil
	elseif goal.Waystone then
		return positionOf(WorldLayout.Waystones, goal.Waystone)
	elseif goal.Landmark then
		return positionOf(WorldLayout.Landmarks, goal.Landmark)
	elseif goal.Boss then
		local arena = WorldLayout.Arenas[goal.Boss]
		return if arena then arena.Gate else nil
	elseif goal.Flame then
		return positionOf(WorldContent.Flames, goal.Flame)
	elseif goal.Inspect then
		for _, part in CollectionService:GetTagged("Inspectable") do
			if part:GetAttribute("Id") == goal.Inspect then
				return (part :: BasePart).Position
			end
		end
		return positionOf(WorldContent.Inspectables, goal.Inspect)
	elseif goal.Enemy then
		return camp(from, function(id)
			return id == goal.Enemy
		end)
	elseif goal.Family then
		return camp(from, function(id)
			local config = EnemyConfig.Enemies[id]
			return config ~= nil and config.Family == goal.Family
		end)
	end
	return nil
end

--[[
	The quest shown in the tracker: the one the player chose, else the main story (also when
	its next part still has to be picked up), else anything that is running. The second
	result is nil for a quest that is only on offer.
]]
function Navigator.tracked(data: any): (any, any)
	local quests = data.Quests
	local chosen = quests.Tracked
	if chosen and quests.Active[chosen] then
		return QuestConfig.get(chosen), quests.Active[chosen]
	end
	for _, id in QuestConfig.MainOrder do
		if quests.Active[id] then
			return QuestConfig.get(id), quests.Active[id]
		end
	end
	local nextQuest = QuestLogic.nextMain(data)
	if nextQuest and nextQuest.Giver and QuestLogic.isAvailable(data, nextQuest) then
		return nextQuest, nil
	end
	local best = nil
	for id in quests.Active do
		if QuestConfig.get(id) and (not best or id < best) then
			best = id
		end
	end
	if best then
		return QuestConfig.get(best), quests.Active[best]
	end
	return nil, nil
end

--[[
	The way to a place in another region leads over its entrance. Returns the point to walk
	to now and, if that is not the goal itself, the name of the region being headed for.
]]
local ENTRANCES: { [string]: string } = { CelestialForest = "Moongate", VoidLands = "TornRoad", SkyKingdom = "Windspire", ForgottenDepths = "DescentRim" }

function Navigator.via(goal: Vector3, from: Vector3): (Vector3, string?)
	local there, here = WorldLayout.regionAt(goal), WorldLayout.regionAt(from)
	if there == here or not there then
		return goal, nil
	end
	-- Sky and depths are left the way they were entered
	local gate = if here == "SkyKingdom" then "SkyLanding" elseif here == "ForgottenDepths" then "DepthsArrival" else ENTRANCES[there]
	local spot = if gate then positionOf(WorldLayout.Waystones, gate) else nil
	if spot and (spot - from).Magnitude > 60 then
		return spot, RegionConfig.get(there).Name
	end
	return goal, nil
end

-- What the current quest wants: quest, active, position?, detour name?
function Navigator.goal(data: any, from: Vector3): (any, any, Vector3?, string?)
	local quest, active = Navigator.tracked(data)
	if not quest then
		return nil, nil, nil, nil
	end
	local spot = Navigator.locate(if active then QuestLogic.destination(data, quest, active) else { Npc = quest.Giver }, from)
	if not spot then
		return quest, active, nil, nil
	end
	local via, detour = Navigator.via(spot, from)
	return quest, active, via, detour
end

-- Height of the ground, for markers that only know where they are on the map
function Navigator.ground(x: number, z: number): number
	return TerrainField.height(x, z)
end

return Navigator
