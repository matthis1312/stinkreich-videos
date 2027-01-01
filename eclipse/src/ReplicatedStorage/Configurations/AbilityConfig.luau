--!strict
--[[
	AbilityConfig
	Four schools with four abilities each: three actions and one ultimate.

	Numbers live here, behaviour lives in two places that share the ability id:
	  server  ServerScriptService/AbilityService/Behaviours  (targets, damage, buffs)
	  client  StarterPlayerScripts/Controllers/Vfx/Abilities  (visuals, sound, camera)

	Adding an ability means one entry here plus one function in each of those modules.
	The test suite fails if either half is missing.
]]

local rgb = Color3.fromRGB

export type Ability = {
	Id: string,
	Name: string,
	School: string,
	Slot: "Action" | "Ultimate",
	Unlock: number,
	Cooldown: number,
	Energy: number,
	Damage: number,
	Hits: number,
	Range: number,
	Radius: number,
	Stagger: number,
	CastTime: number, -- seconds from input until the effect happens
	Lock: number, -- seconds the caster cannot act
	Clip: string,
	Icon: string,
	Description: string,
	Perks: { [number]: string },
	Aim: "Self" | "Direction" | "Ground" | "Target",
	[string]: any,
}

local AbilityConfig = {}

AbilityConfig.MaxLevel = 5
AbilityConfig.DamagePerLevel = 0.12
AbilityConfig.CooldownPerLevel = 0.04
AbilityConfig.AffinityBonus = 0.1 -- damage bonus for abilities of the starting school
AbilityConfig.HotbarSlots = 4 -- 1-3 actions, 4 ultimate

AbilityConfig.SchoolOrder = { "Shadow", "Flame", "Lightning", "Arcane" }

AbilityConfig.Schools = {
	Shadow = {
		Id = "Shadow",
		Name = "Shadow",
		Epithet = "The art of absence",
		Description = "Slip between moments and strike from where you are not. Fast, precise, merciless.",
		Style = "Mobility  /  Burst",
		Color = rgb(138, 72, 255),
		Accent = rgb(224, 92, 255),
		Dark = rgb(22, 10, 38),
	},
	Flame = {
		Id = "Flame",
		Name = "Flame",
		Epithet = "The art of hunger",
		Description = "Fire remembers the sun. Burn wide, burn long, and leave nothing standing.",
		Style = "Area  /  Damage over time",
		Color = rgb(255, 112, 38),
		Accent = rgb(255, 220, 130),
		Dark = rgb(60, 14, 8),
	},
	Lightning = {
		Id = "Lightning",
		Name = "Lightning",
		Epithet = "The art of the instant",
		Description = "Decide, and it is already done. Chain between foes and leave them reeling.",
		Style = "Speed  /  Stun",
		Color = rgb(110, 200, 255),
		Accent = rgb(236, 250, 255),
		Dark = rgb(10, 28, 58),
	},
	Arcane = {
		Id = "Arcane",
		Name = "Arcane",
		Epithet = "The art of remembrance",
		Description = "Call on a sky that no longer exists. Shield, mend, and bring down the stars.",
		Style = "Support  /  Control",
		Color = rgb(120, 140, 255),
		Accent = rgb(255, 214, 120),
		Dark = rgb(20, 20, 60),
	},
} :: { [string]: any }

local abilities: { [string]: Ability } = {}
AbilityConfig.Abilities = abilities
AbilityConfig.Order = {} :: { string }

local function ability(fields: any)
	fields.Hits = fields.Hits or 1
	fields.Radius = fields.Radius or 0
	fields.Range = fields.Range or 0
	fields.Stagger = fields.Stagger or 20
	fields.Slot = fields.Slot or "Action"
	abilities[fields.Id] = fields
	table.insert(AbilityConfig.Order, fields.Id)
end

--------------------------------------------------------------------------------
-- SHADOW
--------------------------------------------------------------------------------
ability({
	Id = "ShadowStep",
	Name = "Shadow Step",
	School = "Shadow",
	Unlock = 1,
	Cooldown = 6,
	Energy = 15,
	Damage = 1.4,
	Range = 42,
	Radius = 9,
	CastTime = 0.12,
	Lock = 0.34,
	Clip = "CastBlink",
	Icon = "Step",
	Aim = "Target",
	Stagger = 18,
	Description = "Vanish and reappear behind your target, cutting everything beside them.",
	Perks = { [3] = "Resets the Dash cooldown.", [5] = "The next attack within 3s is a guaranteed critical." },
})
ability({
	Id = "VoidSlash",
	Name = "Void Slash",
	School = "Shadow",
	Unlock = 3,
	Cooldown = 5,
	Energy = 20,
	Damage = 2.2,
	Range = 80,
	Radius = 7,
	Speed = 110,
	CastTime = 0.2,
	Lock = 0.42,
	Clip = "CastSlash",
	Icon = "Crescent",
	Aim = "Direction",
	Stagger = 26,
	Description = "Hurl a crescent of nothing that passes through every enemy in its path.",
	Perks = { [3] = "The crescent is a third wider.", [5] = "Returns to your hand, cutting twice." },
})
ability({
	Id = "PhantomStrike",
	Name = "Phantom Strike",
	School = "Shadow",
	Unlock = 8,
	Cooldown = 12,
	Energy = 35,
	Damage = 0.8,
	Hits = 5,
	Range = 34,
	Radius = 16,
	Interval = 0.13,
	CastTime = 0.18,
	Lock = 0.95,
	Clip = "CastSpin",
	Icon = "Phantoms",
	Aim = "Target",
	Stagger = 9,
	Description = "Five shades of yourself converge on the area, each landing its own blow. You cannot be harmed while they strike.",
	Perks = { [3] = "Two more shades.", [5] = "Each shade that connects restores 2% Health." },
})
ability({
	Id = "EclipseBurst",
	Name = "Eclipse Burst",
	School = "Shadow",
	Slot = "Ultimate",
	Unlock = 15,
	Cooldown = 45,
	Energy = 80,
	Damage = 7,
	Range = 0,
	Radius = 38,
	CastTime = 1.15,
	Lock = 1.5,
	Clip = "CastUltimate",
	Icon = "Eclipse",
	Aim = "Self",
	Stagger = 90,
	Description = "Swallow the light around you. Enemies are dragged in, and then the dark lets go.",
	Perks = { [3] = "The pull reaches a quarter further.", [5] = "Enemies left below 12% Health are unmade." },
})

--------------------------------------------------------------------------------
-- FLAME
--------------------------------------------------------------------------------
ability({
	Id = "FlameWave",
	Name = "Flame Wave",
	School = "Flame",
	Unlock = 1,
	Cooldown = 6,
	Energy = 18,
	Damage = 1.9,
	Range = 46,
	Radius = 11,
	Speed = 90,
	Burn = 0.18,
	CastTime = 0.2,
	Lock = 0.44,
	Clip = "CastPush",
	Icon = "Wave",
	Aim = "Direction",
	Stagger = 20,
	Description = "A rolling wall of fire that sets everything it touches alight.",
	Perks = { [3] = "Burning lasts twice as long.", [5] = "Leaves burning ground behind." },
})
ability({
	Id = "BurningImpact",
	Name = "Burning Impact",
	School = "Flame",
	Unlock = 3,
	Cooldown = 9,
	Energy = 25,
	Damage = 2.6,
	Range = 30,
	Radius = 18,
	Burn = 0.18,
	CastTime = 0.52,
	Lock = 0.78,
	Clip = "CastLeap",
	Icon = "Meteor",
	Aim = "Ground",
	Stagger = 45,
	Description = "Leap and come down as a meteor, hurling enemies off their feet.",
	Perks = { [3] = "Take 40% less damage while airborne.", [5] = "A second shockwave follows the first." },
})
ability({
	Id = "InfernalCircle",
	Name = "Infernal Circle",
	School = "Flame",
	Unlock = 8,
	Cooldown = 14,
	Energy = 35,
	Damage = 0.42,
	Hits = 12,
	Range = 34,
	Radius = 16,
	Interval = 0.5,
	Burn = 0.12,
	CastTime = 0.35,
	Lock = 0.6,
	Clip = "CastGround",
	Icon = "Ring",
	Aim = "Ground",
	Stagger = 5,
	Description = "Brand the ground with a sigil that burns for six seconds.",
	Perks = { [3] = "Allies inside deal 10% more damage.", [5] = "Erupts for triple damage as it ends." },
})
ability({
	Id = "PhoenixAwakening",
	Name = "Phoenix Awakening",
	School = "Flame",
	Slot = "Ultimate",
	Unlock = 15,
	Cooldown = 50,
	Energy = 80,
	Damage = 6,
	Radius = 34,
	Heal = 0.3,
	Burn = 0.3,
	CastTime = 1.05,
	Lock = 1.45,
	Clip = "CastUltimate",
	Icon = "Phoenix",
	Aim = "Self",
	Stagger = 80,
	Description = "Die a little, on purpose, and rise in a storm of wings. Restores 30% Health.",
	Perks = { [3] = "Healing also reaches nearby allies.", [5] = "For 12s, a killing blow leaves you at 1 Health once." },
})

--------------------------------------------------------------------------------
-- LIGHTNING
--------------------------------------------------------------------------------
ability({
	Id = "ThunderDash",
	Name = "Thunder Dash",
	School = "Lightning",
	Unlock = 1,
	Cooldown = 5,
	Energy = 16,
	Damage = 1.5,
	Range = 46,
	Radius = 6,
	Chains = 2,
	CastTime = 0.06,
	Lock = 0.3,
	Clip = "CastDash",
	Icon = "Dash",
	Aim = "Direction",
	Stagger = 16,
	Description = "Become the bolt. Strikes everything along the way and arcs to two more foes.",
	Perks = { [3] = "Arcs to two additional foes.", [5] = "Hitting anything refunds half the Energy." },
})
ability({
	Id = "LightningSpear",
	Name = "Lightning Spear",
	School = "Lightning",
	Unlock = 3,
	Cooldown = 7,
	Energy = 22,
	Damage = 2.6,
	Range = 140,
	Radius = 3.4,
	Speed = 220,
	Stun = 0.8,
	CastTime = 0.26,
	Lock = 0.5,
	Clip = "CastThrow",
	Icon = "Spear",
	Aim = "Direction",
	Stagger = 40,
	Description = "Throw a lance of white fire. The first enemy struck is stunned.",
	Perks = { [3] = "Pierces the first target.", [5] = "Bursts on impact, striking all within 12 studs." },
})
ability({
	Id = "StormBreaker",
	Name = "Storm Breaker",
	School = "Lightning",
	Unlock = 8,
	Cooldown = 13,
	Energy = 36,
	Damage = 1.1,
	Hits = 8,
	Range = 0,
	Radius = 24,
	Interval = 0.3,
	CastTime = 0.3,
	Lock = 0.7,
	Clip = "CastRaise",
	Icon = "Storm",
	Aim = "Self",
	Stagger = 12,
	Description = "Pull the storm down around you: eight bolts seek the nearest enemies.",
	Perks = { [3] = "Three more bolts.", [5] = "Each bolt also strikes a second enemy for half damage." },
})
ability({
	Id = "ThunderAwakening",
	Name = "Thunder Awakening",
	School = "Lightning",
	Slot = "Ultimate",
	Unlock = 15,
	Cooldown = 50,
	Energy = 80,
	Damage = 4,
	Radius = 30,
	Buff = 10,
	CastTime = 0.95,
	Lock = 1.3,
	Clip = "CastUltimate",
	Icon = "Corona",
	Aim = "Self",
	Stagger = 80,
	Description = "Wear the storm for ten seconds: faster steps, faster blades, and lightning in every strike.",
	Perks = { [3] = "Lasts 3s longer.", [5] = "Dodging leaves a thunderclap behind." },
})

--------------------------------------------------------------------------------
-- ARCANE
--------------------------------------------------------------------------------
ability({
	Id = "ArcaneExplosion",
	Name = "Arcane Explosion",
	School = "Arcane",
	Unlock = 1,
	Cooldown = 6,
	Energy = 20,
	Damage = 2.1,
	Range = 60,
	Radius = 16,
	CastTime = 0.42,
	Lock = 0.5,
	Clip = "CastPoint",
	Icon = "Burst",
	Aim = "Ground",
	Stagger = 26,
	Description = "Fold a point in space until it refuses, then let it open.",
	Perks = { [3] = "Pulls enemies toward the centre.", [5] = "A second, smaller fold follows." },
})
ability({
	Id = "MysticBarrier",
	Name = "Mystic Barrier",
	School = "Arcane",
	Unlock = 3,
	Cooldown = 14,
	Energy = 28,
	Damage = 1.6,
	Radius = 14,
	Shield = 0.3,
	Duration = 6,
	CastTime = 0.2,
	Lock = 0.4,
	Clip = "CastWard",
	Icon = "Shield",
	Aim = "Self",
	Stagger = 30,
	Description = "Raise a shell of old light worth 30% of your Health. It shatters outward when it ends.",
	Perks = { [3] = "Allies nearby gain half the shield.", [5] = "While it holds, Energy returns twice as fast." },
})
ability({
	Id = "AstralPulse",
	Name = "Astral Pulse",
	School = "Arcane",
	Unlock = 8,
	Cooldown = 11,
	Energy = 32,
	Damage = 0.9,
	Hits = 3,
	Radius = 22,
	Interval = 0.55,
	Slow = 0.4,
	Heal = 0.06,
	CastTime = 0.3,
	Lock = 0.6,
	Clip = "CastRaise",
	Icon = "Pulse",
	Aim = "Self",
	Stagger = 14,
	Description = "Three waves of starlight slow your enemies and mend you with every ring that lands.",
	Perks = { [3] = "Also heals allies in range.", [5] = "The third ring freezes enemies for 1s." },
})
ability({
	Id = "CelestialAwakening",
	Name = "Celestial Awakening",
	School = "Arcane",
	Slot = "Ultimate",
	Unlock = 15,
	Cooldown = 48,
	Energy = 80,
	Damage = 0.75,
	Hits = 14,
	Range = 60,
	Radius = 34,
	Interval = 0.28,
	CastTime = 0.9,
	Lock = 1.4,
	Clip = "CastUltimate",
	Icon = "Stars",
	Aim = "Ground",
	Stagger = 14,
	Description = "Open the old sky. Fourteen stars fall where you ask them to.",
	Perks = { [3] = "Four more stars.", [5] = "The last star is a comet that hits four times as hard." },
})

--------------------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------------------
function AbilityConfig.get(id: string): Ability?
	return abilities[id]
end

function AbilityConfig.cooldown(id: string, level: number): number
	return abilities[id].Cooldown * (1 - AbilityConfig.CooldownPerLevel * (level - 1))
end

function AbilityConfig.damage(id: string, level: number): number
	return abilities[id].Damage * (1 + AbilityConfig.DamagePerLevel * (level - 1))
end

-- Skill points for going from `level` to `level + 1`.
function AbilityConfig.upgradeCost(id: string, level: number): number?
	if level >= AbilityConfig.MaxLevel then
		return nil
	end
	local base = if abilities[id].Slot == "Ultimate" then 2 else 1
	return if level >= 3 then base + 1 else base
end

function AbilityConfig.unlockCost(id: string): number
	return if abilities[id].Slot == "Ultimate" then 3 else 1
end

-- The first ability each school teaches for free.
AbilityConfig.Starters = {
	Shadow = "ShadowStep",
	Flame = "FlameWave",
	Lightning = "ThunderDash",
	Arcane = "ArcaneExplosion",
}

return AbilityConfig
