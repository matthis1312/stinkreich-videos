--!nonstrict
--[[
	EventBus
	Things that happened, for anyone who cares. Quests, achievements and loot listen here,
	so the code that causes an event does not need to know who reacts to it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.Modules.Signal)

return {
	ProfileLoaded = Signal.new(), -- player, session
	ProfileReleasing = Signal.new(), -- player, session (before the final save)
	Spawned = Signal.new(), -- player, character
	Died = Signal.new(), -- player
	EnemyKilled = Signal.new(), -- player, { Id, Base, Family, Elite, Level, Region, Umbra, Position }
	BossDefeated = Signal.new(), -- player, bossId, { Flawless, Party }
	PerfectDodge = Signal.new(), -- player
	CriticalHit = Signal.new(), -- player
	AbilityCast = Signal.new(), -- player, abilityId
	Transformed = Signal.new(), -- player, formId
	LevelUp = Signal.new(), -- player, level
	ItemGained = Signal.new(), -- player, itemId
	ItemUpgraded = Signal.new(), -- player, upgrade level
	AbilityUpgraded = Signal.new(), -- player, level
	Salvaged = Signal.new(), -- player, count
	GoldEarned = Signal.new(), -- player, amount
	ChestOpened = Signal.new(), -- player, chestId, tier
	EchoFound = Signal.new(), -- player, echoId
	LandmarkFound = Signal.new(), -- player, landmarkId
	RegionEntered = Signal.new(), -- player, regionId
	WaystoneAttuned = Signal.new(), -- player, waystoneId
	FlameKindled = Signal.new(), -- player, flameId
	Inspected = Signal.new(), -- player, inspectableId
	Talked = Signal.new(), -- player, npcId
	QuestCompleted = Signal.new(), -- player, questId
	StatChanged = Signal.new(), -- player, stat, value, delta
}
