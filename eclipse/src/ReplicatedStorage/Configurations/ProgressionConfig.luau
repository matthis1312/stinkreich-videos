--!strict
--[[
	ProgressionConfig
	Levels, attributes and the formulas that turn them into combat stats.

	Target pacing: roughly one level every 8-12 minutes of normal play (quests +
	exploration + fights), front-loaded so the first five levels come quickly.
]]

local ProgressionConfig = {}

ProgressionConfig.MaxLevel = 60
ProgressionConfig.AttributePointsPerLevel = 3
ProgressionConfig.SkillPointsPerLevel = 1
ProgressionConfig.StartingGold = 60
ProgressionConfig.StartingWeapon = "RustedArmingSword"
ProgressionConfig.StartingArmor = "PilgrimWraps"
ProgressionConfig.FlaskBaseCharges = 3
ProgressionConfig.FlaskHealFraction = 0.42

-- Experience required to go from `level` to `level + 1`.
function ProgressionConfig.xpToNext(level: number): number
	if level >= ProgressionConfig.MaxLevel then
		return math.huge
	end
	local n = level - 1
	return math.floor(90 + 55 * n + 7.5 * n ^ 1.9)
end

-- Price of taking every attribute point back.
function ProgressionConfig.respecCost(level: number): number
	return 60 + 24 * level
end

export type AttributeInfo = {
	Id: string,
	Name: string,
	Short: string,
	Description: string,
	Color: Color3,
}

ProgressionConfig.AttributeOrder = { "Strength", "Defense", "Agility", "Energy", "CritPower" }

ProgressionConfig.Attributes = {
	Strength = {
		Id = "Strength",
		Name = "Strength",
		Short = "STR",
		Description = "Raises Attack. Every blow lands heavier.",
		Color = Color3.fromRGB(236, 108, 92),
	},
	Defense = {
		Id = "Defense",
		Name = "Defense",
		Short = "DEF",
		Description = "Raises Health and Defense.",
		Color = Color3.fromRGB(112, 178, 240),
	},
	Agility = {
		Id = "Agility",
		Name = "Agility",
		Short = "AGI",
		Description = "Raises attack speed and movement speed, and shortens dodge recovery.",
		Color = Color3.fromRGB(128, 226, 160),
	},
	Energy = {
		Id = "Energy",
		Name = "Energy",
		Short = "ENE",
		Description = "Raises maximum Energy, regeneration and ability power.",
		Color = Color3.fromRGB(176, 128, 255),
	},
	CritPower = {
		Id = "CritPower",
		Name = "Critical Power",
		Short = "CRT",
		Description = "Raises critical chance and critical damage.",
		Color = Color3.fromRGB(255, 208, 104),
	},
} :: { [string]: AttributeInfo }

-- Base stats a character has at a given level before gear and attributes.
function ProgressionConfig.baseStats(level: number): { [string]: number }
	local n = level - 1
	return {
		MaxHealth = 130 + 15 * n,
		Attack = 11 + 2.3 * n,
		Defense = 6 + 1.25 * n,
		MaxEnergy = 100,
		EnergyRegen = 7,
		AbilityPower = 1,
		CritChance = 0.06,
		CritDamage = 0.55,
		AttackSpeed = 1,
		MoveSpeed = 1,
		DodgeRecovery = 1,
		Lifesteal = 0,
		DamageBonus = 0,
		BossDamage = 0,
		HealthRegen = 1.2 + 0.12 * n,
		Poise = 20 + n,
		GoldFind = 0,
		XpBonus = 0,
	}
end

-- Contribution of a single attribute point. `Mul` entries multiply, others add.
ProgressionConfig.AttributeScaling = {
	Strength = { Attack = 0.7, AttackMul = 0.012 },
	Defense = { MaxHealth = 9, Defense = 1.1, Poise = 0.6 },
	Agility = { AttackSpeed = 0.003, MoveSpeed = 0.0018, DodgeRecovery = 0.004 },
	Energy = { MaxEnergy = 1.6, EnergyRegen = 0.07, AbilityPower = 0.011 },
	CritPower = { CritChance = 0.0032, CritDamage = 0.012 },
}

-- Hard caps keep late-game stacking from breaking animation timing or readability.
ProgressionConfig.Caps = {
	CritChance = 0.7,
	AttackSpeed = 1.45,
	MoveSpeed = 1.3,
	DodgeRecovery = 1.6,
	Lifesteal = 0.15,
}

ProgressionConfig.StatLabels = {
	{ Id = "MaxHealth", Name = "Health", Format = "int" },
	{ Id = "Attack", Name = "Attack", Format = "int" },
	{ Id = "Defense", Name = "Defense", Format = "int" },
	{ Id = "MaxEnergy", Name = "Energy", Format = "int" },
	{ Id = "EnergyRegen", Name = "Energy Regen", Format = "dec" },
	{ Id = "AbilityPower", Name = "Ability Power", Format = "pct" },
	{ Id = "CritChance", Name = "Crit Chance", Format = "pct" },
	{ Id = "CritDamage", Name = "Crit Damage", Format = "pct" },
	{ Id = "AttackSpeed", Name = "Attack Speed", Format = "pct" },
	{ Id = "MoveSpeed", Name = "Move Speed", Format = "pct" },
	{ Id = "Lifesteal", Name = "Lifesteal", Format = "pct" },
	{ Id = "BossDamage", Name = "Boss Damage", Format = "pct" },
}

return ProgressionConfig
