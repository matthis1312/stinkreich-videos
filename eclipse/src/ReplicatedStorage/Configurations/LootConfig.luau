--!strict
--[[
	LootConfig
	Drop tables for enemies and chests. Equipment drops use rarity weights from
	RarityConfig filtered by region and level, so new items join the loot pool simply
	by being added to ItemConfig with a Region.
]]

local LootConfig = {}

export type ChestTier = {
	Name: string,
	Gold: { number },
	Shards: { number },
	Xp: number,
	EquipmentRolls: number,
	RarityBonus: number,
	Color: Color3,
}

LootConfig.Chests = {
	Wooden = {
		Name = "Forgotten Chest",
		Gold = { 25, 55 },
		Shards = { 1, 2 },
		Xp = 30,
		EquipmentRolls = 0.35,
		RarityBonus = 0,
		Color = Color3.fromRGB(190, 170, 140),
	},
	Iron = {
		Name = "Ironbound Chest",
		Gold = { 70, 130 },
		Shards = { 2, 4 },
		Xp = 80,
		EquipmentRolls = 0.8,
		RarityBonus = 1,
		Color = Color3.fromRGB(120, 180, 255),
	},
	Royal = {
		Name = "Royal Coffer",
		Gold = { 180, 320 },
		Shards = { 5, 9 },
		Xp = 200,
		EquipmentRolls = 1,
		RarityBonus = 2.5,
		Color = Color3.fromRGB(255, 190, 90),
	},
	Eclipse = {
		Name = "Eclipse Reliquary",
		Gold = { 400, 700 },
		Shards = { 10, 16 },
		Xp = 450,
		EquipmentRolls = 1,
		RarityBonus = 6,
		Color = Color3.fromRGB(206, 100, 255),
	},
} :: { [string]: ChestTier }

LootConfig.ChestRespawn = 60 * 60 * 20 -- 20 hours: each chest is a daily find, not a farm

-- Gear that can drop in each region besides the entries tagged with that Region.
LootConfig.Shared = {
	FallenKingdom = { "ChippedFangs", "GnarledBranch", "ScavengersPair", "GravediggersSlab" },
	CelestialForest = { "TwinRavens", "PilgrimsLantern" },
	ForgottenDepths = { "MoonweaveMantle", "Oathkeeper" },
	SkyKingdom = { "Oathkeeper" },
	VoidLands = { "Oathkeeper", "AstralScepter" },
}

-- Never in random drops: quest rewards and guaranteed first-kill boss rewards.
LootConfig.Excluded = {
	RustedArmingSword = true,
	PilgrimWraps = true,
	CrackedLantern = true,
	EmberLocket = true,
	Crownfall = true,
	AntlerOfCernwyn = true,
	BrokenWings = true,
	TalonsOfNhal = true,
	CrownShard = true,
	HeartOfTheDeep = true,
	SeraphFeather = true,
	EyeOfNhal = true,
}

return LootConfig
