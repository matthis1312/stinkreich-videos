--!nonstrict
--[[
	LootService
	Rolls and hands out rewards. Loot is personal: everyone who helped rolls for themself,
	so nobody races for drops. The client receives a list to show, never to decide.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local EnemyConfig = require(ReplicatedStorage.Configurations.EnemyConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local LootConfig = require(ReplicatedStorage.Configurations.LootConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local Services = require(ServerScriptService.Services)

local LootService = {}

local random = Random.new()

local REGION_MATERIAL = {
	FallenKingdom = "GraveIron",
	CelestialForest = "MoonDew",
	ForgottenDepths = "DeepCrystal",
	SkyKingdom = "SkyFeather",
	VoidLands = "VoidEssence",
}

export type Reward = { Kind: "Gold" | "Xp" | "Item", Id: string?, Count: number }

-- Everything that may drop in a region for a given level, with its weight.
function LootService.pool(region: string, level: number, bonus: number): { { Id: string, Weight: number } }
	local entries = {}
	local shared = LootConfig.Shared[region] or {}
	for id, item in ItemConfig.Items do
		local gear = item.Kind == "Weapon" or item.Kind == "Armor" or item.Kind == "Relic"
		if gear and not LootConfig.Excluded[id] and (item.Region == region or table.find(shared, id)) and item.Level <= level + 3 then
			local rarity = RarityConfig.get(item.Rarity)
			-- Better sources lift the higher tiers, common gear stays as it is
			local weight = rarity.DropWeight * (1 + bonus * (rarity.Order - 1) * 0.45)
			table.insert(entries, { Id = id, Weight = weight })
		end
	end
	return entries
end

function LootService.rollEquipment(region: string, level: number, bonus: number): string?
	local entries = LootService.pool(region, level, bonus)
	local total = 0
	for _, entry in entries do
		total += entry.Weight
	end
	if total <= 0 then
		return nil
	end
	local pick = random:NextNumber() * total
	for _, entry in entries do
		pick -= entry.Weight
		if pick <= 0 then
			return entry.Id
		end
	end
	return entries[#entries].Id
end

-- Whole part guaranteed, the fraction is a chance: 1.4 is one, and 40 % for a second.
local function chanceCount(value: number): number
	local whole = math.floor(value)
	return whole + (if random:NextNumber() < value - whole then 1 else 0)
end

-- Applies rewards and tells the client what to show and where it came from.
function LootService.give(player: Player, rewards: { Reward }, position: Vector3?, source: string?)
	local shown = {}
	for _, reward in rewards do
		if reward.Count > 0 then
			if reward.Kind == "Gold" then
				reward.Count = Services.InventoryService.giveGold(player, reward.Count)
			elseif reward.Kind == "Xp" then
				Services.ProgressionService.giveXp(player, reward.Count)
			elseif reward.Id then
				Services.InventoryService.grant(player, reward.Id, reward.Count)
			end
			table.insert(shown, reward)
		end
	end
	if #shown > 0 then
		Net.fire(player, "Loot", shown, position, source)
	end
end

function LootService.enemy(player: Player, enemy: any, umbra: boolean)
	local config = enemy.Config
	local rate = if umbra then 1.6 else 1
	local rewards: { Reward } = {
		{ Kind = "Xp", Count = EnemyConfig.xpAt(config.Xp, enemy.Level) * (if umbra then 1.25 else 1) },
		{ Kind = "Gold", Count = EnemyConfig.goldAt(config.Gold, enemy.Level, random:NextNumber()) },
		{ Kind = "Item", Id = "EclipseShard", Count = chanceCount(config.Shards * rate) },
	}
	local material = config.Material
	if material and random:NextNumber() < material.Chance * rate then
		table.insert(rewards, { Kind = "Item", Id = material.Id, Count = 1 })
	end
	if random:NextNumber() < config.Equipment * rate then
		local id = LootService.rollEquipment(enemy.Region, enemy.Level, if config.Elite then 2 else 0.5)
		if id then
			table.insert(rewards, { Kind = "Item", Id = id, Count = 1 })
		end
	end
	LootService.give(player, rewards, enemy.Root.Position, "Enemy")
end

function LootService.chest(player: Player, tier: string, region: string, position: Vector3)
	local chest = LootConfig.Chests[tier]
	local data = Services.PlayerData.data(player)
	if not chest or not data then
		return
	end
	local scale = 1 + 0.12 * (data.Level - 1)
	local rewards: { Reward } = {
		{ Kind = "Xp", Count = math.floor(chest.Xp * scale) },
		{ Kind = "Gold", Count = math.floor(random:NextInteger(chest.Gold[1], chest.Gold[2]) * scale) },
		{ Kind = "Item", Id = "EclipseShard", Count = random:NextInteger(chest.Shards[1], chest.Shards[2]) },
	}
	if tier ~= "Wooden" then
		table.insert(rewards, { Kind = "Item", Id = REGION_MATERIAL[region], Count = random:NextInteger(1, if tier == "Iron" then 2 else 4) })
	end
	if random:NextNumber() < chest.EquipmentRolls then
		local id = LootService.rollEquipment(region, data.Level, chest.RarityBonus)
		if id then
			table.insert(rewards, { Kind = "Item", Id = id, Count = 1 })
		end
	end
	LootService.give(player, rewards, position, "Chest")
end

function LootService.boss(player: Player, bossId: string, position: Vector3)
	local boss = BossConfig.get(bossId)
	local data = Services.PlayerData.data(player)
	if not boss or not data then
		return
	end
	local first = (data.Unlocks.Bosses[bossId] or 0) == 0
	local rewards: { Reward } = {
		{ Kind = "Xp", Count = math.floor(boss.Xp * (if first then 1 else 0.55)) },
		{ Kind = "Gold", Count = math.floor(boss.Gold * (if first then 1 else 0.6)) },
		{ Kind = "Item", Id = "EclipseShard", Count = if first then boss.Shards else math.ceil(boss.Shards * 0.6) },
		{ Kind = "Item", Id = REGION_MATERIAL[boss.Region], Count = if first then 4 else 2 },
	}
	if first then
		for _, id in boss.FirstKill do
			table.insert(rewards, { Kind = "Item", Id = id, Count = 1 })
		end
	elseif random:NextNumber() < boss.DropChance then
		table.insert(rewards, { Kind = "Item", Id = boss.Pool[random:NextInteger(1, #boss.Pool)], Count = 1 })
	end
	LootService.give(player, rewards, position, "Boss")
end

-- Quest rewards use the shape written in QuestConfig.
function LootService.quest(player: Player, definition: any)
	local rewards: { Reward } = {}
	if definition.Xp then
		table.insert(rewards, { Kind = "Xp", Count = definition.Xp })
	end
	if definition.Gold then
		table.insert(rewards, { Kind = "Gold", Count = definition.Gold })
	end
	for id, count in definition.Materials or {} do
		table.insert(rewards, { Kind = "Item", Id = id, Count = count })
	end
	for id, count in definition.Key or {} do
		table.insert(rewards, { Kind = "Item", Id = id, Count = count })
	end
	for _, id in definition.Items or {} do
		table.insert(rewards, { Kind = "Item", Id = id, Count = 1 })
	end
	LootService.give(player, rewards, nil, "Quest")
end

function LootService.Init() end
function LootService.Start() end

return LootService
