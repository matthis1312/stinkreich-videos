--!nonstrict
--[[
	EnemyConfig
	Regular enemies. Stats are level-1 values; EnemyConfig.scale applies the level.

	Attack shapes (shared with bosses, resolved by ServerScriptService/CombatService/Shapes):
	  Arc         cone in front: Reach, Arc
	  Circle      Radius around the attacker, or around the target spot with Aim = "Target"
	  Line        rectangle ahead: Length, Width; Travel = true moves the attacker along it
	  Leap        jump onto the target's position, then Circle
	  Projectile  Count, Spread, Speed, Radius
	`Windup` is the time players have to react; `Clip` must land its blow at that moment.
]]

local rgb = Color3.fromRGB

export type Attack = {
	Id: string,
	Clip: string,
	Shape: string,
	Windup: number,
	Recover: number,
	Damage: number,
	Weight: number,
	Min: number,
	Max: number,
	Cooldown: number,
	[string]: any,
}

local function attack(fields: any): Attack
	fields.Min = fields.Min or 0
	fields.Weight = fields.Weight or 1
	fields.Damage = fields.Damage or 1
	fields.Recover = fields.Recover or 0.7
	fields.Cooldown = fields.Cooldown or 0
	return fields
end

local EnemyConfig = {}

EnemyConfig.Enemies = {
	HollowSoldier = {
		Name = "Hollow Soldier",
		Lore = "Armour that kept its orders after the man inside forgot them.",
		Rig = "Soldier",
		Family = "Hollow",
		Health = 96,
		Damage = 11,
		Defense = 5,
		Speed = 13,
		Patrol = 5,
		Radius = 1.7,
		Height = 5.6,
		Detect = 46,
		Leash = 85,
		Poise = 26,
		Xp = 15,
		Gold = { 3, 8 },
		Shards = 0.25,
		Material = { Id = "GraveIron", Chance = 0.12 },
		Equipment = 0.045,
		Idle = "EGuard",
		Walk = "EWalk",
		Run = "ERun",
		Attacks = {
			attack({ Id = "Slash", Clip = "ESlash1", Shape = "Arc", Reach = 9, Arc = 120, Windup = 0.58, Recover = 0.75, Max = 8, Lunge = 5, Weight = 3 }),
			attack({ Id = "Backhand", Clip = "ESlash2", Shape = "Arc", Reach = 9, Arc = 140, Windup = 0.5, Recover = 0.8, Max = 7, Lunge = 4, Weight = 2 }),
			attack({ Id = "Lunge", Clip = "EThrust", Shape = "Line", Length = 15, Width = 5, Windup = 0.72, Recover = 0.95, Min = 6, Max = 15, Lunge = 11, Damage = 1.3, Weight = 2, Cooldown = 5 }),
		},
	},
	HollowArcher = {
		Name = "Hollow Archer",
		Lore = "Still watching a wall that no longer stands.",
		Rig = "Archer",
		Family = "Hollow",
		Health = 66,
		Damage = 10,
		Defense = 2,
		Speed = 11,
		Patrol = 4,
		Radius = 1.6,
		Height = 5.6,
		Detect = 74,
		Leash = 95,
		Poise = 16,
		Keep = 34, -- preferred distance
		Xp = 15,
		Gold = { 3, 8 },
		Shards = 0.25,
		Material = { Id = "GraveIron", Chance = 0.1 },
		Equipment = 0.045,
		Idle = "EBowIdle",
		Walk = "EWalk",
		Run = "ERun",
		Attacks = {
			attack({ Id = "Shot", Clip = "EBowShot", Shape = "Projectile", Style = "Arrow", Speed = 88, Radius = 1.3, Range = 95, Windup = 0.85, Recover = 0.9, Min = 8, Max = 72, Weight = 3 }),
			attack({ Id = "Volley", Clip = "EBowShot", Shape = "Projectile", Style = "Arrow", Speed = 80, Radius = 1.2, Range = 80, Count = 3, Spread = 22, Windup = 1.05, Recover = 1.2, Min = 8, Max = 50, Damage = 0.8, Weight = 1, Cooldown = 8 }),
			attack({ Id = "Shove", Clip = "ESlash2", Shape = "Arc", Reach = 7, Arc = 120, Windup = 0.45, Recover = 0.9, Max = 7, Damage = 0.7, Knockback = 26, Weight = 3 }),
		},
	},
	FallenKnight = {
		Name = "Fallen Knight",
		Lore = "Nine swore the oath. Nine still keep it, though not for anyone living.",
		Rig = "Knight",
		Family = "Hollow",
		Elite = true,
		Health = 320,
		Damage = 18,
		Defense = 14,
		Speed = 12,
		Patrol = 4.5,
		Radius = 2.3,
		Height = 7.4,
		Detect = 52,
		Leash = 90,
		Poise = 95,
		Xp = 62,
		Gold = { 16, 32 },
		Shards = 1,
		Material = { Id = "GraveIron", Chance = 0.5 },
		Equipment = 0.24,
		Idle = "EGuardHeavy",
		Walk = "EWalk",
		Run = "ERun",
		Attacks = {
			attack({ Id = "Cleave", Clip = "EHeavy1", Shape = "Arc", Reach = 12, Arc = 150, Windup = 0.78, Recover = 0.7, Max = 11, Lunge = 6, Weight = 3 }),
			attack({ Id = "Return", Clip = "EHeavy2", Shape = "Arc", Reach = 12, Arc = 160, Windup = 0.62, Recover = 0.95, Max = 11, Lunge = 6, Weight = 2 }),
			attack({ Id = "Skullsplitter", Clip = "EOverhead", Shape = "Circle", Radius = 9, Forward = 8, Windup = 1.05, Recover = 1.15, Max = 13, Damage = 1.7, Weight = 2, Cooldown = 6, Telegraph = true, Shake = 0.5 }),
			attack({ Id = "Charge", Clip = "ECharge", Shape = "Line", Length = 34, Width = 7, Travel = true, Windup = 0.95, Recover = 1.2, Min = 14, Max = 40, Damage = 1.4, Weight = 3, Cooldown = 9, Telegraph = true }),
		},
	},
	CorruptedWolf = {
		Name = "Corrupted Wolf",
		Lore = "It drank from the wrong river, and the river drank back.",
		Rig = "Wolf",
		Family = "Beast",
		Health = 70,
		Damage = 9,
		Defense = 3,
		Speed = 20,
		Patrol = 7,
		Radius = 1.9,
		Height = 3.6,
		Detect = 56,
		Leash = 100,
		Poise = 18,
		Circle = 13,
		Xp = 13,
		Gold = { 2, 5 },
		Shards = 0.22,
		Material = { Id = "GraveIron", Chance = 0.06 },
		Equipment = 0.035,
		Idle = "QIdle",
		Walk = "QWalk",
		Run = "QRun",
		Attacks = {
			attack({ Id = "Bite", Clip = "QBite", Shape = "Arc", Reach = 7.5, Arc = 90, Windup = 0.42, Recover = 0.65, Max = 7, Lunge = 5, Weight = 3 }),
			attack({ Id = "Pounce", Clip = "QPounce", Shape = "Leap", Radius = 6, Windup = 0.62, Travel = 0.42, Recover = 0.9, Min = 9, Max = 26, Damage = 1.35, Weight = 3, Cooldown = 5 }),
		},
	},
	ShadowCreature = {
		Name = "Shade",
		Lore = "What a shadow does when the thing casting it is gone.",
		Rig = "Shade",
		Family = "Void",
		Health = 88,
		Damage = 12,
		Defense = 0,
		Speed = 15,
		Patrol = 5,
		Radius = 1.7,
		Height = 6,
		Detect = 50,
		Leash = 90,
		Poise = 20,
		Blink = 6, -- seconds between short teleports
		Hover = 1.4,
		Xp = 19,
		Gold = { 3, 9 },
		Shards = 0.4,
		Equipment = 0.05,
		Idle = "SIdle",
		Walk = "SGlide",
		Run = "SGlide",
		Attacks = {
			attack({ Id = "Rake", Clip = "SRake", Shape = "Arc", Reach = 8.5, Arc = 130, Windup = 0.5, Recover = 0.7, Max = 8, Lunge = 6, Weight = 3 }),
			attack({ Id = "Orb", Clip = "SCast", Shape = "Projectile", Style = "Void", Speed = 46, Radius = 2, Range = 70, Homing = 1.1, Windup = 0.75, Recover = 0.9, Min = 12, Max = 48, Weight = 2, Cooldown = 4 }),
		},
	},
	Thornling = {
		Name = "Thornling",
		Lore = "The forest's immune system.",
		Rig = "Thornling",
		Family = "Wild",
		Health = 46,
		Damage = 7,
		Defense = 2,
		Speed = 15,
		Patrol = 6,
		Radius = 1.3,
		Height = 3.2,
		Detect = 38,
		Leash = 70,
		Poise = 9,
		Xp = 9,
		Gold = { 1, 4 },
		Shards = 0.18,
		Material = { Id = "MoonDew", Chance = 0.08 },
		Equipment = 0.03,
		Idle = "TIdle",
		Walk = "TWalk",
		Run = "TWalk",
		Attacks = {
			attack({ Id = "Jab", Clip = "TJab", Shape = "Arc", Reach = 6, Arc = 100, Windup = 0.4, Recover = 0.6, Max = 6, Lunge = 4, Weight = 3 }),
			attack({ Id = "Burst", Clip = "TBurst", Shape = "Circle", Radius = 8, Windup = 0.9, Recover = 0.9, Max = 8, Damage = 1.6, Weight = 1, Cooldown = 7, Telegraph = true }),
		},
	},
	ForgottenMage = {
		Name = "Forgotten Mage",
		Lore = "He finished the spell. The spell did not finish with him.",
		Rig = "Mage",
		Family = "Hollow",
		Health = 104,
		Damage = 13,
		Defense = 2,
		Speed = 10,
		Patrol = 4,
		Radius = 1.7,
		Height = 6.2,
		Detect = 70,
		Leash = 95,
		Poise = 22,
		Keep = 30,
		Hover = 0.8,
		Blink = 9,
		Xp = 26,
		Gold = { 6, 14 },
		Shards = 0.5,
		Material = { Id = "MoonDew", Chance = 0.16 },
		Equipment = 0.08,
		Idle = "MIdle",
		Walk = "SGlide",
		Run = "SGlide",
		Attacks = {
			attack({ Id = "Bolt", Clip = "MCast", Shape = "Projectile", Style = "Arcane", Speed = 62, Radius = 1.6, Range = 90, Count = 3, Spread = 16, Windup = 0.8, Recover = 0.8, Min = 6, Max = 62, Damage = 0.8, Weight = 3 }),
			attack({ Id = "Sigil", Clip = "MRaise", Shape = "Circle", Aim = "Target", Radius = 9, Windup = 1.15, Recover = 0.9, Min = 0, Max = 60, Damage = 1.5, Weight = 2, Cooldown = 6, Telegraph = true, Style = "Arcane" }),
			attack({ Id = "Repel", Clip = "MRaise", Shape = "Circle", Radius = 11, Windup = 0.7, Recover = 1, Max = 9, Damage = 0.9, Knockback = 40, Weight = 4, Cooldown = 7, Telegraph = true, Style = "Arcane" }),
		},
	},
	AncientGuardian = {
		Name = "Ancient Guardian",
		Lore = "Built to outlast its makers. It has been outlasting them for a very long time.",
		Rig = "Golem",
		Family = "Construct",
		Elite = true,
		Health = 400,
		Damage = 21,
		Defense = 20,
		Speed = 9,
		Patrol = 4,
		Radius = 3.2,
		Height = 9.6,
		Detect = 46,
		Leash = 80,
		Poise = 150,
		Xp = 78,
		Gold = { 18, 38 },
		Shards = 1.4,
		Material = { Id = "DeepCrystal", Chance = 0.35 },
		Equipment = 0.24,
		Idle = "GIdle",
		Walk = "GWalk",
		Run = "GWalk",
		Attacks = {
			attack({ Id = "Swipe", Clip = "GSwipe", Shape = "Arc", Reach = 14, Arc = 150, Windup = 0.85, Recover = 0.9, Max = 12, Lunge = 4, Weight = 3 }),
			attack({ Id = "Pound", Clip = "GSlam", Shape = "Circle", Radius = 13, Forward = 7, Windup = 1.15, Recover = 1.25, Max = 15, Damage = 1.6, Weight = 3, Cooldown = 5, Telegraph = true, Shake = 0.6 }),
			attack({ Id = "Hurl", Clip = "GHurl", Shape = "Projectile", Style = "Rock", Speed = 64, Radius = 3, Range = 80, Arcing = true, Windup = 1.1, Recover = 1.2, Min = 20, Max = 60, Damage = 1.2, Weight = 3, Cooldown = 6 }),
		},
	},
	CrystalCrawler = {
		Name = "Crystal Crawler",
		Lore = "It eats songs. The crystal is what it cannot digest.",
		Rig = "Crawler",
		Family = "Beast",
		Health = 124,
		Damage = 12,
		Defense = 12,
		Speed = 16,
		Patrol = 6,
		Radius = 2.4,
		Height = 3.6,
		Detect = 44,
		Leash = 80,
		Poise = 34,
		Xp = 24,
		Gold = { 5, 12 },
		Shards = 0.45,
		Material = { Id = "DeepCrystal", Chance = 0.2 },
		Equipment = 0.05,
		Idle = "CIdle",
		Walk = "CWalk",
		Run = "CWalk",
		Attacks = {
			attack({ Id = "Stab", Clip = "CStab", Shape = "Arc", Reach = 9, Arc = 90, Windup = 0.5, Recover = 0.7, Max = 8, Lunge = 4, Weight = 3 }),
			attack({ Id = "Shards", Clip = "CBurst", Shape = "Projectile", Style = "Crystal", Speed = 70, Radius = 1.4, Range = 46, Count = 6, Spread = 100, Windup = 0.85, Recover = 1, Min = 0, Max = 26, Damage = 0.7, Weight = 2, Cooldown = 7 }),
		},
	},
	SkySentinel = {
		Name = "Sky Sentinel",
		Lore = "A suit of light that still salutes an empty throne.",
		Rig = "Sentinel",
		Family = "Construct",
		Health = 182,
		Damage = 15,
		Defense = 10,
		Speed = 17,
		Patrol = 6,
		Radius = 2,
		Height = 7,
		Detect = 58,
		Leash = 95,
		Poise = 46,
		Hover = 1.8,
		Xp = 38,
		Gold = { 9, 20 },
		Shards = 0.7,
		Material = { Id = "SkyFeather", Chance = 0.2 },
		Equipment = 0.08,
		Idle = "WIdle",
		Walk = "WGlide",
		Run = "WGlide",
		Attacks = {
			attack({ Id = "Lance", Clip = "WThrust", Shape = "Line", Length = 17, Width = 5, Windup = 0.6, Recover = 0.75, Max = 15, Lunge = 8, Weight = 3 }),
			attack({ Id = "Wheel", Clip = "WSpin", Shape = "Circle", Radius = 11, Windup = 0.75, Recover = 0.9, Max = 10, Damage = 1.15, Weight = 2, Cooldown = 5 }),
			attack({ Id = "Dive", Clip = "WDive", Shape = "Leap", Radius = 9, Windup = 0.85, Travel = 0.4, Recover = 1, Min = 14, Max = 44, Damage = 1.5, Weight = 3, Cooldown = 7, Telegraph = true }),
		},
	},
	VoidBeast = {
		Name = "Void Beast",
		Lore = "Hunger, given enough time, grows legs.",
		Rig = "Beast",
		Family = "Void",
		Elite = true,
		Health = 470,
		Damage = 24,
		Defense = 14,
		Speed = 17,
		Patrol = 6,
		Radius = 3.4,
		Height = 7.6,
		Detect = 62,
		Leash = 105,
		Poise = 130,
		Xp = 105,
		Gold = { 24, 52 },
		Shards = 1.8,
		Material = { Id = "VoidEssence", Chance = 0.4 },
		Equipment = 0.26,
		Idle = "QIdle",
		Walk = "QWalk",
		Run = "QRun",
		Attacks = {
			attack({ Id = "Maul", Clip = "QMaul", Shape = "Arc", Reach = 13, Arc = 140, Windup = 0.68, Recover = 0.8, Max = 12, Lunge = 6, Weight = 3 }),
			attack({ Id = "Crash", Clip = "QPounce", Shape = "Leap", Radius = 13, Windup = 0.9, Travel = 0.5, Recover = 1.1, Min = 14, Max = 46, Damage = 1.6, Weight = 3, Cooldown = 6, Telegraph = true, Shake = 0.6 }),
			attack({ Id = "Howl", Clip = "QHowl", Shape = "Projectile", Style = "Void", Speed = 54, Radius = 2.2, Range = 70, Count = 5, Spread = 70, Windup = 1, Recover = 1, Min = 10, Max = 50, Damage = 0.8, Weight = 2, Cooldown = 9 }),
		},
	},
} :: { [string]: any }

-- Regional skins: same behaviour, different name and colours.
EnemyConfig.Variants = {
	Moonfang = { Base = "CorruptedWolf", Name = "Moonfang", Palette = "Moon" },
	DrownedSoldier = { Base = "HollowSoldier", Name = "Drowned Soldier", Palette = "Deep" },
	DeepSentinel = { Base = "AncientGuardian", Name = "Deep Sentinel", Palette = "Deep" },
	MossGuardian = { Base = "AncientGuardian", Name = "Moss Guardian", Palette = "Moss", Material = { Id = "MoonDew", Chance = 0.4 } },
	ArchiveEcho = { Base = "ForgottenMage", Name = "Archive Echo", Palette = "Sky", Material = { Id = "SkyFeather", Chance = 0.2 } },
	UnmadeKnight = { Base = "FallenKnight", Name = "Unmade Knight", Palette = "Void", Material = { Id = "VoidEssence", Chance = 0.4 } },
	VoidSeer = { Base = "ForgottenMage", Name = "Void Seer", Palette = "Void", Material = { Id = "VoidEssence", Chance = 0.2 } },
	Nightshade = { Base = "ShadowCreature", Name = "Nightshade", Palette = "Void", Material = { Id = "VoidEssence", Chance = 0.12 } },
	SkyThorn = { Base = "Thornling", Name = "Gardener", Palette = "Sky", Material = { Id = "SkyFeather", Chance = 0.1 } },
} :: { [string]: any }

EnemyConfig.Palettes = {
	Default = nil,
	Moon = { Main = rgb(116, 140, 190), Accent = rgb(130, 240, 255) },
	Deep = { Main = rgb(70, 84, 112), Accent = rgb(96, 220, 255) },
	Moss = { Main = rgb(94, 118, 104), Accent = rgb(130, 255, 200) },
	Sky = { Main = rgb(216, 218, 236), Accent = rgb(255, 214, 130) },
	Void = { Main = rgb(44, 32, 62), Accent = rgb(226, 90, 255) },
} :: { [string]: any }

local resolved: { [string]: any } = {}

-- Definition for an enemy or variant id.
function EnemyConfig.get(id: string): any
	local found = resolved[id]
	if found then
		return found
	end
	local base = EnemyConfig.Enemies[id]
	if base then
		found = table.clone(base)
		found.Palette = "Default"
		found.Base = id
	else
		local variant = EnemyConfig.Variants[id]
		if not variant then
			return nil
		end
		found = table.clone(EnemyConfig.Enemies[variant.Base])
		for key, value in variant do
			found[key] = value
		end
	end
	found.Id = id
	resolved[id] = found
	return found
end

function EnemyConfig.healthAt(base: number, level: number): number
	local n = level - 1
	return math.floor(base * (1 + 0.17 * n + 0.0085 * n * n))
end

function EnemyConfig.damageAt(base: number, level: number): number
	return base * (1 + 0.115 * (level - 1) + 0.0012 * (level - 1) ^ 2)
end

function EnemyConfig.defenseAt(base: number, level: number): number
	return base * (1 + 0.1 * (level - 1))
end

function EnemyConfig.xpAt(base: number, level: number): number
	return math.floor(base * (1 + 0.24 * (level - 1)))
end

function EnemyConfig.goldAt(range: { number }, level: number, roll: number): number
	return math.floor((range[1] + (range[2] - range[1]) * roll) * (1 + 0.14 * (level - 1)))
end

return EnemyConfig
