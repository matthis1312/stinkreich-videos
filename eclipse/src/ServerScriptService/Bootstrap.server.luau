--!nonstrict
--[[
	Bootstrap
	The only server Script. Creates the remotes, registers every service, then runs Init on
	all of them (connect to each other) and Start on all of them (begin work).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Log = require(ReplicatedStorage.Modules.Log).scope("Boot")
local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)

-- PlayerData starts last: profiles only load once everyone is listening
local ORDER = {
	"ProgressionService",
	"InventoryService",
	"LootService",
	"CombatService",
	"AbilityService",
	"EnemyService",
	"BossService",
	"AchievementService",
	"QuestService",
	"DialogueService",
	"ShopService",
	"PartyService",
	"WorldService",
	"PlayerData",
}

Net.start()
for _, name in ORDER do
	Services[name] = require(ServerScriptService[name])
end
for _, name in ORDER do
	Services[name].Init()
end
for _, name in ORDER do
	Services[name].Start()
end
Log.info(`{#ORDER} services running`)
