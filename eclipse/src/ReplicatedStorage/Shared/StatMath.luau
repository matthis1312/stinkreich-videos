--!nonstrict
--[[
	StatMath
	Turns a profile into combat stats. The server uses the result for real, the client for
	previews ("what would this sword do for me"), so both always agree.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Configurations.CombatConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)

local StatMath = {}

export type Stats = { [string]: any }

-- `bonuses` is an optional list of stat tables (awakened form, timed buffs).
-- `override` optionally replaces the item in a slot: { Weapon = { Id, Upgrade } }.
function StatMath.derive(profile: any, bonuses: { any }?, override: any?): Stats
	local stats: Stats = ProgressionConfig.baseStats(profile.Level)
	local attackMul, regenMul = 1, 1

	local function add(source: { [string]: number }, scale: number)
		for stat, value in source do
			if stat == "AttackMul" then
				attackMul += value * scale
			elseif stat == "EnergyRegenMul" then
				regenMul *= value
			else
				stats[stat] = (stats[stat] or 0) + value * scale
			end
		end
	end

	for _, attribute in ProgressionConfig.AttributeOrder do
		local points = profile.Attributes[attribute] or 0
		if points > 0 then
			add(ProgressionConfig.AttributeScaling[attribute], points)
		end
	end

	local passives = {}
	local weapon = nil
	for _, slot in { "Weapon", "Armor", "Relic" } do
		local entry = if override and override[slot] then override[slot] else profile.Inventory.Items[profile.Equipment[slot]]
		local item = entry and ItemConfig.get(entry.Id)
		if item then
			add(ItemConfig.itemStats(item, entry.Upgrade or 0), 1)
			if item.Passive then
				passives[item.Passive] = true
			end
			if slot == "Weapon" then
				weapon = item
			end
		end
	end
	if bonuses then
		for _, bonus in bonuses do
			add(bonus, 1)
		end
	end

	local weaponType = if weapon then weapon.WeaponType else "Sword"
	stats.CritChance += CombatConfig.Movesets[weaponType].CritBonus or 0
	stats.Attack *= attackMul
	stats.EnergyRegen *= regenMul
	for stat, cap in ProgressionConfig.Caps do
		stats[stat] = math.min(stats[stat], cap)
	end
	stats.MaxHealth = math.floor(stats.MaxHealth)
	stats.MaxEnergy = math.floor(stats.MaxEnergy)
	stats.WeaponType = weaponType
	stats.Weapon = if weapon then weapon.Id else nil
	stats.Passives = passives
	stats.Level = profile.Level
	return stats
end

-- One number for the character screen.
function StatMath.power(stats: Stats): number
	local offence = stats.Attack * (1 + stats.CritChance * stats.CritDamage) * stats.AttackSpeed * (0.6 + 0.4 * stats.AbilityPower)
	local defence = stats.MaxHealth * (1 + stats.Defense / (60 + 12 * stats.Level))
	return math.floor(offence * 5 + defence * 0.55)
end

return StatMath
