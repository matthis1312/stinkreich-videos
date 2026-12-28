--!nonstrict
--[[
	AchievementService
	Keeps the lifetime counters in Data.Stats and grants achievements when one passes its
	goal. Quests with Counter objectives watch the same numbers through EventBus.StatChanged.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local EventBus = require(ServerScriptService.EventBus)
local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)

local AchievementService = {}

local byStat: { [string]: { string } } = {}
for _, id in AchievementConfig.Order do
	local stat = AchievementConfig.Achievements[id].Stat
	byStat[stat] = byStat[stat] or {}
	table.insert(byStat[stat], id)
end

local function check(player: Player, data: any, stat: string)
	local ids: { string } = byStat[stat] or {}
	for _, id in ids do
		local achievement = AchievementConfig.Achievements[id]
		if not data.Achievements[id] and (data.Stats[stat] or 0) >= achievement.Goal then
			Services.PlayerData.set(player, "Achievements." .. id, os.time())
			Services.InventoryService.grant(player, "EclipseShard", achievement.Shards)
			if achievement.Title then
				Services.ProgressionService.unlockTitle(player, achievement.Title)
			end
			Net.fire(player, "Notify", { Kind = "Achievement", Id = id })
		end
	end
end

function AchievementService.count(player: Player, stat: string, amount: number?)
	local data = Services.PlayerData.data(player)
	if data then
		local delta = amount or 1
		local value = Services.PlayerData.add(player, "Stats." .. stat, delta)
		check(player, data, stat)
		EventBus.StatChanged:Fire(player, stat, value, delta)
	end
end

-- For stats that record a best value instead of a sum.
function AchievementService.best(player: Player, stat: string, value: number)
	local data = Services.PlayerData.data(player)
	if data and value > (data.Stats[stat] or 0) then
		local delta = value - (data.Stats[stat] or 0)
		Services.PlayerData.set(player, "Stats." .. stat, value)
		check(player, data, stat)
		EventBus.StatChanged:Fire(player, stat, value, delta)
	end
end

function AchievementService.Init()
	local count, best = AchievementService.count, AchievementService.best
	EventBus.EnemyKilled:Connect(function(player, info)
		count(player, "Kills")
		if info.Umbra then
			count(player, "UmbraKills")
		end
	end)
	EventBus.BossDefeated:Connect(function(player, _, info)
		count(player, "Bosses")
		if info.Flawless then
			count(player, "FlawlessBosses")
		end
		if info.Party then
			count(player, "PartyBosses")
		end
	end)
	EventBus.PerfectDodge:Connect(function(player)
		count(player, "PerfectDodges")
	end)
	EventBus.CriticalHit:Connect(function(player)
		count(player, "Crits")
	end)
	EventBus.AbilityCast:Connect(function(player)
		count(player, "Casts")
	end)
	EventBus.Transformed:Connect(function(player)
		count(player, "Transforms")
	end)
	EventBus.ChestOpened:Connect(function(player)
		count(player, "Chests")
	end)
	EventBus.Salvaged:Connect(function(player, amount)
		count(player, "Salvaged", amount)
	end)
	EventBus.GoldEarned:Connect(function(player, amount)
		count(player, "GoldEarned", amount)
	end)
	EventBus.Died:Connect(function(player)
		count(player, "Deaths")
	end)
	EventBus.ItemUpgraded:Connect(function(player, level)
		count(player, "Upgrades")
		best(player, "BestUpgrade", level)
	end)
	EventBus.AbilityUpgraded:Connect(function(player, level)
		best(player, "BestAbility", level)
	end)
	EventBus.LevelUp:Connect(function(player, level)
		best(player, "Level", level)
	end)
	EventBus.LandmarkFound:Connect(function(player)
		best(player, "Landmarks", TableUtil.count(Services.PlayerData.data(player).Unlocks.Landmarks))
	end)
	EventBus.EchoFound:Connect(function(player)
		best(player, "Echoes", TableUtil.count(Services.PlayerData.data(player).Unlocks.Echoes))
	end)
end

function AchievementService.Start() end

return AchievementService
