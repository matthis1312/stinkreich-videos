--!strict
-- Rarity tiers shared by weapons, armor, relics, chests and loot beams.

export type Rarity = {
	Id: string,
	Name: string,
	Order: number,
	Color: Color3,
	Glow: Color3,
	StatMultiplier: number,
	DropWeight: number,
	SalvageGold: number,
	SalvageShards: number,
	MaxUpgrade: number,
}

local Rarity: { [string]: Rarity } = {
	Common = {
		Id = "Common",
		Name = "Common",
		Order = 1,
		Color = Color3.fromRGB(176, 180, 194),
		Glow = Color3.fromRGB(210, 214, 226),
		StatMultiplier = 1,
		DropWeight = 100,
		SalvageGold = 8,
		SalvageShards = 1,
		MaxUpgrade = 4,
	},
	Uncommon = {
		Id = "Uncommon",
		Name = "Uncommon",
		Order = 2,
		Color = Color3.fromRGB(112, 208, 140),
		Glow = Color3.fromRGB(150, 255, 180),
		StatMultiplier = 1.14,
		DropWeight = 52,
		SalvageGold = 18,
		SalvageShards = 2,
		MaxUpgrade = 6,
	},
	Rare = {
		Id = "Rare",
		Name = "Rare",
		Order = 3,
		Color = Color3.fromRGB(92, 160, 255),
		Glow = Color3.fromRGB(130, 196, 255),
		StatMultiplier = 1.3,
		DropWeight = 22,
		SalvageGold = 45,
		SalvageShards = 4,
		MaxUpgrade = 8,
	},
	Epic = {
		Id = "Epic",
		Name = "Epic",
		Order = 4,
		Color = Color3.fromRGB(182, 104, 255),
		Glow = Color3.fromRGB(214, 150, 255),
		StatMultiplier = 1.5,
		DropWeight = 7,
		SalvageGold = 120,
		SalvageShards = 9,
		MaxUpgrade = 10,
	},
	Legendary = {
		Id = "Legendary",
		Name = "Legendary",
		Order = 5,
		Color = Color3.fromRGB(255, 176, 66),
		Glow = Color3.fromRGB(255, 214, 128),
		StatMultiplier = 1.75,
		DropWeight = 1.6,
		SalvageGold = 320,
		SalvageShards = 20,
		MaxUpgrade = 10,
	},
	Mythic = {
		Id = "Mythic",
		Name = "Mythic",
		Order = 6,
		Color = Color3.fromRGB(255, 82, 132),
		Glow = Color3.fromRGB(255, 142, 196),
		StatMultiplier = 2.05,
		DropWeight = 0.25,
		SalvageGold = 900,
		SalvageShards = 45,
		MaxUpgrade = 10,
	},
}

local RarityConfig = {}
RarityConfig.Tiers = Rarity
RarityConfig.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

function RarityConfig.get(id: string): Rarity
	return Rarity[id] or Rarity.Common
end

return RarityConfig
