--!strict
--[[
	DamageMath
	The damage formula, alone and free of side effects so that the combat service, the
	balance simulation and the tests all exercise the same code.

	damage = attack x multiplier x bonuses x crit x K / (K + defense) x level gap x variance
]]

local DamageMath = {}

DamageMath.Variance = 0.04

function DamageMath.mitigation(defense: number, attackerLevel: number): number
	local k = 60 + 12 * attackerLevel
	return k / (k + math.max(defense, 0))
end

-- Two percent per level of difference, up to thirty percent either way.
function DamageMath.levelGap(attackerLevel: number, defenderLevel: number): number
	return math.clamp(1 + 0.02 * (attackerLevel - defenderLevel), 0.7, 1.3)
end

export type Blow = {
	Attack: number,
	Multiplier: number,
	AttackerLevel: number,
	Defense: number,
	DefenderLevel: number,
	Bonus: number?, -- sum of additive bonuses, 0.25 = +25 %
	CritChance: number?,
	CritDamage: number?,
	ForceCrit: boolean?,
	Taken: number?, -- multiplier on the receiving side
}

function DamageMath.roll(blow: Blow, random: Random): (number, boolean)
	local amount = blow.Attack * blow.Multiplier * (1 + (blow.Bonus or 0))
	local critical = blow.ForceCrit == true or (blow.CritChance ~= nil and random:NextNumber() < blow.CritChance)
	if critical then
		amount *= 1 + (blow.CritDamage or 0.5)
	end
	amount *= DamageMath.mitigation(blow.Defense, blow.AttackerLevel)
	amount *= DamageMath.levelGap(blow.AttackerLevel, blow.DefenderLevel)
	amount *= blow.Taken or 1
	amount *= 1 + (random:NextNumber() * 2 - 1) * DamageMath.Variance
	return math.max(1, math.floor(amount + 0.5)), critical
end

-- Average result, for tooltips and simulation.
function DamageMath.expected(blow: Blow): number
	local crit = 1 + math.min(blow.CritChance or 0, 1) * (blow.CritDamage or 0.5)
	return blow.Attack
		* blow.Multiplier
		* (1 + (blow.Bonus or 0))
		* crit
		* DamageMath.mitigation(blow.Defense, blow.AttackerLevel)
		* DamageMath.levelGap(blow.AttackerLevel, blow.DefenderLevel)
		* (blow.Taken or 1)
end

return DamageMath
