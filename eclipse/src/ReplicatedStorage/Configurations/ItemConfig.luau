--!strict
--[[
	ItemConfig
	Every weapon, armor, relic, material and consumable. `Visual` tables drive
	Shared/WeaponBuilder, which assembles each weapon from parts, so every entry has
	its own silhouette without needing uploaded meshes. To replace one with a custom
	mesh, drop a Model with the same Id into ReplicatedStorage/Assets/Weapons.
]]

local RarityConfig = require(script.Parent.RarityConfig)

local rgb = Color3.fromRGB

local ItemConfig = {}

export type Item = {
	Id: string,
	Name: string,
	Kind: "Weapon" | "Armor" | "Relic" | "Material" | "Key",
	Rarity: string,
	Level: number,
	Lore: string,
	Stats: { [string]: number },
	WeaponType: string?,
	Passive: string?,
	Visual: any?,
	Region: string?,
	Price: number?,
}

local items: { [string]: Item } = {}
ItemConfig.Items = items

local function weapon(id: string, name: string, weaponType: string, rarity: string, level: number, fields: any)
	items[id] = {
		Id = id,
		Name = name,
		Kind = "Weapon",
		WeaponType = weaponType,
		Rarity = rarity,
		Level = level,
		Lore = fields.Lore,
		Stats = fields.Stats or {},
		Passive = fields.Passive,
		Visual = fields.Visual,
		Region = fields.Region,
		Price = fields.Price,
	}
end

local function gear(kind: any, id: string, name: string, rarity: string, level: number, fields: any)
	items[id] = {
		Id = id,
		Name = name,
		Kind = kind,
		Rarity = rarity,
		Level = level,
		Lore = fields.Lore,
		Stats = fields.Stats or {},
		Passive = fields.Passive,
		Visual = fields.Visual,
		Region = fields.Region,
		Price = fields.Price,
	}
end

--------------------------------------------------------------------------------
-- SWORDS
--------------------------------------------------------------------------------
weapon("RustedArmingSword", "Rusted Arming Sword", "Sword", "Common", 1, {
	Lore = "It was already here when you woke, laid across your chest like a promise.",
	Visual = { Length = 4.1, Width = 0.42, Blade = rgb(124, 112, 108), Material = "CorrodedMetal", Guard = "Cross", Metal = rgb(86, 76, 72), Grip = rgb(58, 44, 40), Chipped = true },
})
weapon("AshgateLongsword", "Ashgate Longsword", "Sword", "Uncommon", 5, {
	Lore = "Standard issue for a garrison that no longer musters.",
	Stats = { MaxHealth = 20 },
	Price = 240,
	Region = "FallenKingdom",
	Visual = { Length = 4.5, Width = 0.44, Blade = rgb(168, 174, 190), Guard = "Cross", Metal = rgb(112, 104, 96), Grip = rgb(70, 36, 40), Fuller = true },
})
weapon("MoonsteelKatana", "Moonsteel Katana", "Sword", "Rare", 12, {
	Lore = "Folded nine hundred times, once for every star the smith could still name.",
	Stats = { CritChance = 0.05, AttackSpeed = 0.03 },
	Region = "CelestialForest",
	Visual = { Length = 5.0, Width = 0.32, Curve = 16, Blade = rgb(196, 214, 236), Edge = rgb(150, 220, 255), Guard = "Disc", Metal = rgb(52, 58, 84), Grip = rgb(34, 40, 66), Wrap = rgb(196, 208, 230) },
})
weapon("Oathkeeper", "Vow of the Last Guard", "Sword", "Epic", 24, {
	Lore = "The gate fell. The oath did not.",
	Stats = { MaxHealth = 90, Defense = 10, BossDamage = 0.06 },
	Visual = { Length = 4.7, Width = 0.5, Blade = rgb(206, 210, 224), Edge = rgb(255, 214, 140), Guard = "Wing", Metal = rgb(196, 160, 92), Grip = rgb(40, 46, 84), Fuller = true, Runes = rgb(255, 214, 140), Gem = rgb(120, 180, 255) },
})
weapon("FirstLight", "First Light", "Sword", "Legendary", 34, {
	Lore = "A sliver of the sun that was, still warm.",
	Stats = { AttackMul = 0.08, CritDamage = 0.2, BossDamage = 0.08 },
	Passive = "SolarEdge",
	Region = "SkyKingdom",
	Visual = { Length = 4.9, Width = 0.5, Blade = rgb(255, 236, 190), Material = "Neon", Edge = rgb(255, 196, 92), Guard = "Sun", Metal = rgb(226, 178, 84), Grip = rgb(244, 238, 226), Gem = rgb(255, 160, 60), Aura = rgb(255, 206, 120) },
})
weapon("LastEdge", "Eclipse, the Last Edge", "Sword", "Mythic", 48, {
	Lore = "It does not reflect light. It remembers it.",
	Stats = { AttackMul = 0.14, CritChance = 0.08, CritDamage = 0.3, Lifesteal = 0.03 },
	Passive = "Eclipse",
	Region = "VoidLands",
	Visual = { Length = 5.4, Width = 0.46, Curve = 10, Blade = rgb(14, 8, 22), Edge = rgb(214, 70, 255), Guard = "Crescent", Metal = rgb(34, 24, 48), Grip = rgb(20, 14, 30), Wrap = rgb(150, 60, 220), Runes = rgb(236, 120, 255), Gem = rgb(255, 90, 200), Shards = true, Aura = rgb(190, 70, 255) },
})

--------------------------------------------------------------------------------
-- GREATSWORDS
--------------------------------------------------------------------------------
weapon("GravediggersSlab", "Gravedigger's Slab", "Greatsword", "Common", 3, {
	Lore = "Less a sword than a decision.",
	Price = 180,
	Visual = { Length = 6.0, Width = 0.95, Blade = rgb(96, 96, 104), Material = "CorrodedMetal", Guard = "Bar", Metal = rgb(70, 66, 66), Grip = rgb(52, 42, 38), GripLength = 2.2, Chipped = true },
})
weapon("WardensCleaver", "Warden's Cleaver", "Greatsword", "Uncommon", 8, {
	Lore = "Carried by those who walked the walls when walls still mattered.",
	Stats = { Defense = 5 },
	Region = "FallenKingdom",
	Visual = { Length = 6.2, Width = 0.9, Shape = "Cleaver", Blade = rgb(140, 146, 164), Guard = "Bar", Metal = rgb(88, 78, 70), Grip = rgb(64, 40, 36), GripLength = 2.3, Fuller = true },
})
weapon("Crownfall", "Crownfall", "Greatsword", "Legendary", 14, {
	Lore = "Aldric's blade. The crown broke first; the king never noticed.",
	Stats = { AttackMul = 0.07, MaxHealth = 60, BossDamage = 0.05 },
	Passive = "Quake",
	Region = "FallenKingdom",
	Visual = { Length = 6.8, Width = 1.0, Shape = "Royal", Blade = rgb(44, 40, 58), Edge = rgb(255, 128, 60), Guard = "Crown", Metal = rgb(186, 146, 74), Grip = rgb(66, 18, 34), GripLength = 2.4, Runes = rgb(255, 150, 80), Gem = rgb(255, 90, 50), Aura = rgb(255, 120, 60) },
})
weapon("DeepforgedColossus", "Deepforged Colossus", "Greatsword", "Epic", 27, {
	Lore = "Hammered in the dark, by hands that never needed eyes.",
	Stats = { AttackMul = 0.05, Poise = 20, Defense = 12 },
	Region = "ForgottenDepths",
	Visual = { Length = 6.6, Width = 1.15, Shape = "Crystal", Blade = rgb(60, 70, 88), Edge = rgb(96, 230, 255), Guard = "Bar", Metal = rgb(74, 66, 60), Grip = rgb(40, 34, 34), GripLength = 2.4, Runes = rgb(96, 230, 255), Gem = rgb(96, 230, 255) },
})
weapon("Worldrender", "Worldrender", "Greatsword", "Mythic", 50, {
	Lore = "One swing for each thing that was. There are two swings left.",
	Stats = { AttackMul = 0.16, CritDamage = 0.35, MaxHealth = 120 },
	Passive = "Execution",
	Region = "VoidLands",
	Visual = { Length = 7.4, Width = 1.1, Shape = "Flame", Blade = rgb(20, 12, 28), Edge = rgb(255, 60, 150), Guard = "Thorn", Metal = rgb(48, 30, 58), Grip = rgb(26, 16, 34), GripLength = 2.6, Runes = rgb(255, 90, 180), Gem = rgb(255, 40, 120), Shards = true, Aura = rgb(255, 60, 160) },
})

--------------------------------------------------------------------------------
-- DAGGERS
--------------------------------------------------------------------------------
weapon("ChippedFangs", "Chipped Fangs", "Daggers", "Common", 1, {
	Lore = "Two halves of the same broken knife.",
	Price = 90,
	Visual = { Length = 2.1, Width = 0.32, Blade = rgb(138, 132, 130), Material = "CorrodedMetal", Guard = "None", Metal = rgb(80, 74, 70), Grip = rgb(60, 46, 40), GripLength = 0.9, Chipped = true, Dual = true },
})
weapon("WolfsongDaggers", "Wolfsong Daggers", "Daggers", "Rare", 10, {
	Lore = "The howl is in the metal. Hold still and you can hear it.",
	Stats = { CritChance = 0.06, MoveSpeed = 0.03 },
	Region = "FallenKingdom",
	Visual = { Length = 2.5, Width = 0.34, Curve = 22, Blade = rgb(170, 176, 198), Edge = rgb(160, 120, 255), Guard = "Fang", Metal = rgb(70, 64, 82), Grip = rgb(48, 40, 58), GripLength = 0.95, Dual = true },
})
weapon("WhisperAndWail", "Whisper & Wail", "Daggers", "Epic", 22, {
	Lore = "One cuts before you hear it. The other you hear forever.",
	Stats = { CritChance = 0.06, CritDamage = 0.18, AttackSpeed = 0.04 },
	Region = "CelestialForest",
	Visual = { Length = 2.7, Width = 0.3, Curve = -18, Blade = rgb(40, 52, 74), Edge = rgb(110, 255, 226), Guard = "Crescent", Metal = rgb(96, 110, 140), Grip = rgb(24, 32, 48), GripLength = 1, Runes = rgb(110, 255, 226), Dual = true },
})
weapon("NightpetalFangs", "Nightpetal Fangs", "Daggers", "Legendary", 36, {
	Lore = "They bloom only in the moment between heartbeats.",
	Stats = { CritChance = 0.1, CritDamage = 0.3, AttackSpeed = 0.05 },
	Passive = "Bloom",
	Region = "VoidLands",
	Visual = { Length = 2.9, Width = 0.36, Curve = 26, Blade = rgb(44, 14, 40), Edge = rgb(255, 110, 190), Guard = "Thorn", Metal = rgb(84, 40, 78), Grip = rgb(34, 16, 34), GripLength = 1, Runes = rgb(255, 150, 210), Gem = rgb(255, 90, 170), Aura = rgb(255, 120, 200), Dual = true },
})

--------------------------------------------------------------------------------
-- STAFFS
--------------------------------------------------------------------------------
weapon("GnarledBranch", "Gnarled Branch", "Staff", "Common", 1, {
	Lore = "It hums when the Eclipse is loud.",
	Price = 90,
	Stats = { AbilityPower = 0.04 },
	Visual = { Head = "Crook", Length = 6.0, Metal = rgb(84, 64, 52), Grip = rgb(76, 58, 48), Gem = rgb(150, 130, 255), Crooked = rgb(126, 158, 104) },
})
weapon("PilgrimsLantern", "Pilgrim's Lantern", "Staff", "Uncommon", 7, {
	Lore = "The flame inside has never been lit. It simply burns.",
	Price = 420,
	Stats = { AbilityPower = 0.07, EnergyRegen = 0.6 },
	Region = "FallenKingdom",
	Visual = { Head = "Lantern", Length = 6.4, Metal = rgb(96, 84, 70), Grip = rgb(58, 42, 36), Gem = rgb(255, 176, 88) },
})
weapon("MoonwellCrosier", "Moonwell Crosier", "Staff", "Rare", 14, {
	Lore = "Drawn from the lake on the one night it held no reflection.",
	Stats = { AbilityPower = 0.12, EnergyRegen = 1.2 },
	Region = "CelestialForest",
	Visual = { Head = "Halo", Length = 6.6, Metal = rgb(176, 190, 214), Grip = rgb(70, 82, 116), Gem = rgb(130, 230, 255), Runes = rgb(130, 230, 255) },
})
weapon("AntlerOfCernwyn", "Antler of Cernwyn", "Staff", "Legendary", 22, {
	Lore = "It still turns, very slowly, toward the stars it belonged to.",
	Stats = { AbilityPower = 0.2, MaxEnergy = 25, EnergyRegen = 2 },
	Passive = "Starlight",
	Region = "CelestialForest",
	Visual = { Head = "Antler", Length = 7.0, Metal = rgb(214, 224, 236), Grip = rgb(88, 102, 132), Gem = rgb(140, 255, 236), Runes = rgb(140, 255, 236), Aura = rgb(140, 255, 236) },
})
weapon("AstralScepter", "Astral Scepter", "Staff", "Epic", 31, {
	Lore = "A model of a sky no one alive has seen.",
	Stats = { AbilityPower = 0.18, CritChance = 0.05, MaxEnergy = 15 },
	Region = "SkyKingdom",
	Visual = { Head = "Orrery", Length = 6.8, Metal = rgb(224, 184, 100), Grip = rgb(238, 236, 244), Gem = rgb(160, 150, 255), Runes = rgb(255, 224, 150) },
})

--------------------------------------------------------------------------------
-- DUAL BLADES
--------------------------------------------------------------------------------
weapon("ScavengersPair", "Scavenger's Pair", "DualBlades", "Common", 2, {
	Lore = "Mismatched, like everything that survived.",
	Price = 130,
	Visual = { Length = 3.4, Width = 0.36, Blade = rgb(134, 130, 134), Material = "CorrodedMetal", Guard = "Cross", Metal = rgb(80, 74, 72), Grip = rgb(62, 48, 42), GripLength = 1, Chipped = true, Dual = true },
})
weapon("TwinRavens", "Twin Ravens", "DualBlades", "Uncommon", 9, {
	Lore = "One remembers. One forgets.",
	Price = 560,
	Stats = { AttackSpeed = 0.04 },
	Region = "FallenKingdom",
	Visual = { Length = 3.8, Width = 0.36, Curve = 14, Blade = rgb(60, 62, 78), Edge = rgb(140, 146, 170), Guard = "Wing", Metal = rgb(46, 44, 58), Grip = rgb(30, 28, 38), GripLength = 1.05, Dual = true },
})
weapon("Stormcallers", "Stormcallers", "DualBlades", "Epic", 28, {
	Lore = "Strike them together and count the seconds.",
	Stats = { AttackSpeed = 0.06, CritChance = 0.05, AttackMul = 0.04 },
	Passive = "Stormcall",
	Region = "SkyKingdom",
	Visual = { Length = 4.0, Width = 0.38, Shape = "Bolt", Blade = rgb(78, 96, 140), Edge = rgb(130, 214, 255), Guard = "Fang", Metal = rgb(176, 156, 108), Grip = rgb(36, 46, 78), GripLength = 1.05, Runes = rgb(170, 230, 255), Aura = rgb(120, 200, 255), Dual = true },
})
weapon("BrokenWings", "Broken Wings", "DualBlades", "Legendary", 42, {
	Lore = "Seraphine cut them off herself. They kept beating.",
	Stats = { AttackSpeed = 0.07, AttackMul = 0.08, CritDamage = 0.2 },
	Passive = "Featherfall",
	Region = "SkyKingdom",
	Visual = { Length = 4.3, Width = 0.46, Curve = 20, Shape = "Feather", Blade = rgb(240, 240, 250), Edge = rgb(255, 226, 150), Guard = "Wing", Metal = rgb(228, 190, 104), Grip = rgb(228, 226, 238), GripLength = 1.05, Gem = rgb(255, 214, 120), Aura = rgb(255, 236, 190), Dual = true },
})
weapon("TalonsOfNhal", "Talons of Nhal", "DualBlades", "Mythic", 50, {
	Lore = "The Unmade had no hands until it saw yours.",
	Stats = { AttackMul = 0.12, Lifesteal = 0.05, AttackSpeed = 0.08, CritChance = 0.06 },
	Passive = "Devour",
	Region = "VoidLands",
	Visual = { Length = 4.4, Width = 0.44, Curve = 30, Blade = rgb(12, 8, 20), Edge = rgb(150, 70, 255), Guard = "Thorn", Metal = rgb(44, 26, 62), Grip = rgb(18, 12, 26), GripLength = 1.05, Runes = rgb(196, 120, 255), Gem = rgb(180, 80, 255), Shards = true, Aura = rgb(150, 60, 255), Dual = true },
})
weapon("EmberfangPair", "Emberfang Pair", "DualBlades", "Rare", 18, {
	Lore = "Quenched in a dying hearth so the hearth would not be alone.",
	Stats = { AttackMul = 0.04, CritDamage = 0.1 },
	Region = "ForgottenDepths",
	Visual = { Length = 3.8, Width = 0.4, Curve = 12, Blade = rgb(72, 44, 40), Edge = rgb(255, 128, 52), Guard = "Fang", Metal = rgb(98, 66, 52), Grip = rgb(48, 28, 26), GripLength = 1.05, Runes = rgb(255, 150, 70), Dual = true },
})
weapon("GlasswroughtSaber", "Glasswrought Saber", "Sword", "Rare", 20, {
	Lore = "Grown, not forged. Do not ask from what.",
	Stats = { CritDamage = 0.16, AbilityPower = 0.05 },
	Region = "ForgottenDepths",
	Visual = { Length = 4.8, Width = 0.42, Shape = "Crystal", Blade = rgb(96, 190, 220), Material = "Glass", Edge = rgb(140, 240, 255), Guard = "Disc", Metal = rgb(74, 82, 98), Grip = rgb(40, 46, 58), Gem = rgb(140, 240, 255) },
})

--------------------------------------------------------------------------------
-- ARMOR (cosmetic pieces are attached to the character by Shared/ArmorBuilder)
--------------------------------------------------------------------------------
gear("Armor", "PilgrimWraps", "Pilgrim Wraps", "Common", 1, {
	Lore = "Burial cloth, repurposed.",
	Stats = { MaxHealth = 18, Defense = 3 },
	Visual = { Style = "Wraps", Main = rgb(86, 82, 104), Trim = rgb(186, 168, 148), Cape = rgb(164, 70, 52) },
})
gear("Armor", "AshgateMail", "Ashgate Mail", "Uncommon", 6, {
	Lore = "The previous owner's name has been carefully scratched out.",
	Stats = { MaxHealth = 46, Defense = 9 },
	Price = 320,
	Region = "FallenKingdom",
	Visual = { Style = "Mail", Main = rgb(98, 102, 116), Trim = rgb(110, 44, 54), Cape = rgb(96, 34, 48) },
})
gear("Armor", "WardensPlate", "Hollowmoor Warden Plate", "Rare", 11, {
	Lore = "Polished every night by a man who no longer sleeps.",
	Stats = { MaxHealth = 90, Defense = 18, Poise = 12 },
	Region = "FallenKingdom",
	Visual = { Style = "Plate", Main = rgb(66, 68, 84), Trim = rgb(178, 140, 78), Cape = rgb(44, 40, 66) },
})
gear("Armor", "MoonweaveMantle", "Moonweave Mantle", "Rare", 16, {
	Lore = "Spun from the light that falls through leaves.",
	Stats = { MaxHealth = 74, Defense = 13, AbilityPower = 0.08, EnergyRegen = 1 },
	Region = "CelestialForest",
	Visual = { Style = "Robe", Main = rgb(66, 86, 126), Trim = rgb(150, 236, 255), Cape = rgb(48, 70, 118), Glow = rgb(140, 230, 255) },
})
gear("Armor", "StagheartRegalia", "Stagheart Regalia", "Epic", 22, {
	Lore = "The forest gives nothing freely. It has never explained this one.",
	Stats = { MaxHealth = 140, Defense = 22, AbilityPower = 0.1, MoveSpeed = 0.03 },
	Region = "CelestialForest",
	Visual = { Style = "Regalia", Main = rgb(54, 74, 84), Trim = rgb(214, 226, 236), Cape = rgb(32, 74, 88), Glow = rgb(140, 255, 236) },
})
gear("Armor", "DeepforgedBulwark", "Deepforged Bulwark", "Epic", 30, {
	Lore = "It was made for something larger. It does not seem to mind.",
	Stats = { MaxHealth = 230, Defense = 40, Poise = 30, MoveSpeed = -0.02 },
	Region = "ForgottenDepths",
	Visual = { Style = "Heavy", Main = rgb(62, 58, 66), Trim = rgb(96, 230, 255), Cape = rgb(38, 34, 42), Glow = rgb(96, 230, 255) },
})
gear("Armor", "SkybornVestments", "Skyborn Vestments", "Legendary", 40, {
	Lore = "Lighter than the air that carries it.",
	Stats = { MaxHealth = 210, Defense = 36, MoveSpeed = 0.06, AttackSpeed = 0.05, CritChance = 0.04 },
	Region = "SkyKingdom",
	Visual = { Style = "Regalia", Main = rgb(228, 228, 240), Trim = rgb(230, 186, 96), Cape = rgb(240, 236, 226), Glow = rgb(255, 226, 150) },
})
gear("Armor", "EclipseRegalia", "Regalia of the Last Awakened", "Mythic", 50, {
	Lore = "You recognise the stitching. It is your own.",
	Stats = { MaxHealth = 320, Defense = 54, AttackMul = 0.08, AbilityPower = 0.12, CritChance = 0.05 },
	Region = "VoidLands",
	Visual = { Style = "Heavy", Main = rgb(22, 16, 32), Trim = rgb(196, 80, 255), Cape = rgb(30, 12, 48), Glow = rgb(206, 90, 255) },
})

--------------------------------------------------------------------------------
-- RELICS
--------------------------------------------------------------------------------
gear("Relic", "CrackedLantern", "Cracked Lantern", "Common", 1, {
	Lore = "Oriel gives one to everyone who wakes. Few come back to return it.",
	Stats = { HealthRegen = 1.2 },
	Visual = { Icon = "Lantern", Color = rgb(255, 184, 104) },
})
gear("Relic", "WolfTotem", "Wolf Totem", "Uncommon", 6, {
	Lore = "Carved by someone who was not afraid of them.",
	Stats = { CritChance = 0.04, MoveSpeed = 0.02 },
	Region = "FallenKingdom",
	Visual = { Icon = "Fang", Color = rgb(170, 160, 200) },
})
gear("Relic", "EmberLocket", "Tobin's Locket", "Rare", 9, {
	Lore = "The portrait has burned away. The warmth has not.",
	Stats = { MaxHealth = 50, AttackMul = 0.04, HealthRegen = 1.5 },
	Region = "FallenKingdom",
	Visual = { Icon = "Locket", Color = rgb(255, 130, 90) },
})
gear("Relic", "CrownShard", "Shard of the Hollow Crown", "Epic", 12, {
	Lore = "It is very heavy for something so small.",
	Stats = { BossDamage = 0.12, AttackMul = 0.05 },
	Region = "FallenKingdom",
	Visual = { Icon = "Crown", Color = rgb(255, 196, 96) },
})
gear("Relic", "MoonwellTear", "Moonwell Tear", "Rare", 15, {
	Lore = "It never evaporates. It has nowhere to go.",
	Stats = { EnergyRegen = 2.5, MaxEnergy = 15 },
	Region = "CelestialForest",
	Visual = { Icon = "Drop", Color = rgb(130, 220, 255) },
})
gear("Relic", "StormBell", "Storm Bell", "Epic", 26, {
	Lore = "Rings before the lightning, not after.",
	Stats = { AttackSpeed = 0.06, CritChance = 0.05 },
	Passive = "Stormcall",
	Region = "SkyKingdom",
	Visual = { Icon = "Bell", Color = rgb(150, 210, 255) },
})
gear("Relic", "HeartOfTheDeep", "Heart of the Deep", "Legendary", 31, {
	Lore = "It beats once a year. You have not missed it yet.",
	Stats = { MaxHealth = 180, Defense = 20, HealthRegen = 4 },
	Region = "ForgottenDepths",
	Visual = { Icon = "Heart", Color = rgb(96, 230, 255) },
})
gear("Relic", "SeraphFeather", "Seraphine's Last Feather", "Legendary", 41, {
	Lore = "It falls upward if you let it.",
	Stats = { MoveSpeed = 0.06, DodgeRecovery = 0.15, CritDamage = 0.25 },
	Region = "SkyKingdom",
	Visual = { Icon = "Feather", Color = rgb(255, 232, 170) },
})
gear("Relic", "EyeOfNhal", "Eye of Nhal", "Mythic", 50, {
	Lore = "It blinks when you do not.",
	Stats = { AbilityPower = 0.25, CritDamage = 0.3, EnergyRegen = 3 },
	Region = "VoidLands",
	Visual = { Icon = "Eye", Color = rgb(206, 90, 255) },
})

--------------------------------------------------------------------------------
-- MATERIALS & KEY ITEMS
--------------------------------------------------------------------------------
gear("Material", "EclipseShard", "Eclipse Shard", "Common", 1, {
	Lore = "Splinters of a light that should not have edges. Used for every upgrade.",
	Visual = { Icon = "Shard", Color = rgb(190, 120, 255) },
	Price = 25,
})
gear("Material", "GraveIron", "Grave Iron", "Uncommon", 1, {
	Lore = "Cold no matter how long you hold it.",
	Region = "FallenKingdom",
	Visual = { Icon = "Ingot", Color = rgb(150, 154, 172) },
	Price = 60,
})
gear("Material", "MoonDew", "Moon Dew", "Rare", 12, {
	Lore = "Collected before dawn, back when there was one.",
	Region = "CelestialForest",
	Visual = { Icon = "Drop", Color = rgb(150, 240, 255) },
	Price = 110,
})
gear("Material", "DeepCrystal", "Deep Crystal", "Rare", 20, {
	Lore = "Resonates with a note too low to hear.",
	Region = "ForgottenDepths",
	Visual = { Icon = "Crystal", Color = rgb(96, 230, 255) },
	Price = 160,
})
gear("Material", "SkyFeather", "Sky Feather", "Epic", 30, {
	Lore = "Weighs slightly less than nothing.",
	Region = "SkyKingdom",
	Visual = { Icon = "Feather", Color = rgb(255, 240, 200) },
	Price = 240,
})
gear("Material", "VoidEssence", "Void Essence", "Epic", 40, {
	Lore = "The jar is empty. That is how you know it is full.",
	Region = "VoidLands",
	Visual = { Icon = "Essence", Color = rgb(170, 70, 255) },
	Price = 320,
})
gear("Key", "DawnSeal", "Dawn Seal", "Legendary", 1, {
	Lore = "One of five. Together they are a lock, or a key. The texts disagree.",
	Visual = { Icon = "Corona", Color = rgb(255, 206, 120) },
})
gear("Key", "EchoFragment", "Echo Fragment", "Rare", 1, {
	Lore = "A memory someone was not finished with.",
	Visual = { Icon = "Echo", Color = rgb(180, 200, 255) },
})

--------------------------------------------------------------------------------
-- PASSIVES (implemented in ServerScriptService/CombatService/Passives)
--------------------------------------------------------------------------------
ItemConfig.Passives = {
	SolarEdge = { Name = "Solar Edge", Description = "Every 5th hit releases a wave of dawnlight around the target." },
	Eclipse = { Name = "Totality", Description = "Kills restore 6% Health. Perfect dodges detonate a shadow burst." },
	Quake = { Name = "Kingsfall", Description = "Heavy attacks split the ground, striking everything nearby." },
	Execution = { Name = "Unmake", Description = "Deals 35% more damage to targets below a third of their Health." },
	Bloom = { Name = "Night Bloom", Description = "Critical hits have a chance to burst into petals, hitting nearby foes." },
	Starlight = { Name = "Starlight", Description = "Casting an ability heals you and nearby allies for 4% Health." },
	Stormcall = { Name = "Stormcall", Description = "Critical hits call down lightning on the target." },
	Featherfall = { Name = "Featherfall", Description = "Dodging leaves razor feathers that cut what follows." },
	Devour = { Name = "Devour", Description = "The lower your Health, the more damage you deal - up to 40%." },
} :: { [string]: { Name: string, Description: string } }

--------------------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------------------
function ItemConfig.get(id: string): Item?
	return items[id]
end

-- Attack granted by a weapon at a given upgrade level.
function ItemConfig.weaponAttack(item: Item, upgrade: number): number
	local rarity = RarityConfig.get(item.Rarity)
	local base = (7 + 2.45 * item.Level) * rarity.StatMultiplier
	return math.floor(base * (1 + 0.07 * upgrade) + 0.5)
end

-- All stats an item provides, including the upgrade bonus.
function ItemConfig.itemStats(item: Item, upgrade: number): { [string]: number }
	local stats: { [string]: number } = {}
	local scale = 1 + 0.06 * upgrade
	for stat, value in item.Stats do
		stats[stat] = if value > 0 then value * scale else value
	end
	if item.Kind == "Weapon" then
		stats.Attack = (stats.Attack or 0) + ItemConfig.weaponAttack(item, upgrade)
	end
	return stats
end

local regionMaterial = {
	FallenKingdom = "GraveIron",
	CelestialForest = "MoonDew",
	ForgottenDepths = "DeepCrystal",
	SkyKingdom = "SkyFeather",
	VoidLands = "VoidEssence",
}

-- Cost of going from `upgrade` to `upgrade + 1`, or nil when already at the cap.
function ItemConfig.upgradeCost(item: Item, upgrade: number): { Gold: number, Materials: { [string]: number } }?
	local rarity = RarityConfig.get(item.Rarity)
	if (item.Kind ~= "Weapon" and item.Kind ~= "Armor" and item.Kind ~= "Relic") or upgrade >= rarity.MaxUpgrade then
		return nil
	end
	local tier = upgrade + 1
	local materials = { EclipseShard = math.ceil(tier * (0.8 + rarity.Order * 0.5)) }
	if tier >= 3 then
		local extra = regionMaterial[item.Region or "FallenKingdom"] or "GraveIron"
		materials[extra] = math.ceil((tier - 2) * (0.5 + rarity.Order * 0.25))
	end
	return {
		Gold = math.floor((30 + item.Level * 9) * rarity.StatMultiplier * tier ^ 1.35),
		Materials = materials,
	}
end

-- Rough power number used for sorting and the "better than equipped" arrow.
function ItemConfig.power(item: Item, upgrade: number): number
	local weights = {
		Attack = 4,
		MaxHealth = 0.5,
		Defense = 2,
		AttackMul = 420,
		CritChance = 380,
		CritDamage = 130,
		AttackSpeed = 320,
		AbilityPower = 300,
		EnergyRegen = 12,
		MaxEnergy = 1.4,
		Lifesteal = 600,
		BossDamage = 160,
		MoveSpeed = 200,
		HealthRegen = 8,
		DodgeRecovery = 120,
		Poise = 0.8,
	}
	local total = 0
	for stat, value in ItemConfig.itemStats(item, upgrade) do
		total += value * (weights[stat] or 1)
	end
	if item.Passive then
		total *= 1.12
	end
	return math.floor(total)
end

return ItemConfig
