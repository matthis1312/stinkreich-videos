--!strict
--[[
	CombatConfig
	Movesets and global combat rules. Client and server read the same numbers: the
	client uses them for prediction and animation, the server to validate every hit.

	Attack step fields
	  Clip      animation clip id (see Shared/AnimationClips)
	  Duration  seconds until the move is fully over at attack speed 1
	  Chain     earliest time the next step may start (input is buffered before that)
	  Hit       when damage is applied
	  Damage    multiplier on Attack
	  Range/Arc reach in studs / cone in degrees
	  Lunge     studs the attacker steps forward
	  Stagger   poise damage
	  Shake     camera trauma on hit
]]

export type AttackStep = {
	Clip: string,
	Duration: number,
	Chain: number,
	Hit: number,
	Damage: number,
	Range: number,
	Arc: number,
	Lunge: number,
	Stagger: number,
	Shake: number,
	Swing: string,
	Projectile: string?,
	Hits: number?,
	Launch: number?,
}

export type Moveset = {
	Name: string,
	Idle: string,
	Light: { AttackStep },
	Heavy: AttackStep,
	Air: AttackStep,
	Plunge: AttackStep,
	Dash: AttackStep,
	CritBonus: number?,
}

local function step(fields: any): AttackStep
	fields.Shake = fields.Shake or 0.25
	fields.Lunge = fields.Lunge or 4
	fields.Swing = fields.Swing or "Slash"
	return fields
end

local CombatConfig = {}

CombatConfig.ComboResetTime = 0.75 -- after Duration, how long until the combo restarts
CombatConfig.InputBuffer = 0.28
CombatConfig.TimingTolerance = 0.2 -- server slack for network jitter; never accumulates
CombatConfig.RangeTolerance = 5 -- studs of slack for latency when validating hits
CombatConfig.MaxTargetsPerHit = 10
CombatConfig.LevelDamageStep = 0.02
CombatConfig.InCombatDuration = 6

CombatConfig.Dodge = {
	Duration = 0.46,
	Distance = 22,
	Invulnerable = 0.34,
	Cooldown = 0.62,
	Energy = 8,
	PerfectWindow = 0.22, -- an attack landing this early into a dodge counts as perfect
	PerfectEnergy = 18,
	PerfectAwakening = 7,
	PerfectBuff = 3.5, -- seconds of empowered attacks
	PerfectBuffDamage = 0.3,
}

CombatConfig.Dash = {
	Duration = 0.24,
	Distance = 30,
	Cooldown = 1.1,
	Energy = 6,
	Invulnerable = 0.14,
}

CombatConfig.Block = {
	Reduction = 0.75,
	EnergyPerHit = 9,
	PerfectWindow = 0.2,
	PerfectStagger = 45,
	MoveMultiplier = 0.45,
	Arc = 150,
	GuardBreakStun = 1.1,
}

CombatConfig.HitStop = {
	Light = 0.045,
	Heavy = 0.095,
	Crit = 0.08,
	Kill = 0.11,
	Boss = 0.03,
}

CombatConfig.Awakening = {
	Max = 100,
	PerFoe = 9, -- meter gained for dealing the health of one common enemy
	BossFactor = 0.75,
	PerHitTaken = 2.5,
	DecayOutOfCombat = 0.6,
}

-- Staff projectiles. The client flies them, the server derives how late a hit may arrive.
CombatConfig.Projectiles = {
	Bolt = { Speed = 130, Radius = 1.6 },
	Orb = { Speed = 85, Radius = 3 },
}

CombatConfig.MultiHitInterval = 0.07
CombatConfig.EnergyPerHit = 2
CombatConfig.RegenOutOfCombat = 4 -- health regeneration multiplier once the fight is over
CombatConfig.StaggerDamage = 1.3 -- staggered enemies take this much more

CombatConfig.Movesets = {
	Sword = {
		Name = "Sword",
		Idle = "GuardSword",
		Light = {
			step({ Clip = "Sword1", Duration = 0.46, Chain = 0.3, Hit = 0.17, Damage = 1.0, Range = 9.5, Arc = 130, Lunge = 5, Stagger = 9 }),
			step({ Clip = "Sword2", Duration = 0.46, Chain = 0.3, Hit = 0.16, Damage = 1.0, Range = 9.5, Arc = 130, Lunge = 5, Stagger = 9 }),
			step({ Clip = "Sword3", Duration = 0.5, Chain = 0.34, Hit = 0.19, Damage = 1.15, Range = 11, Arc = 70, Lunge = 8, Stagger = 12, Swing = "Thrust" }),
			step({ Clip = "Sword4", Duration = 0.7, Chain = 0.52, Hit = 0.28, Damage = 1.75, Range = 11, Arc = 170, Lunge = 6, Stagger = 24, Shake = 0.42 }),
		},
		Heavy = step({ Clip = "SwordHeavy", Duration = 0.95, Chain = 0.78, Hit = 0.46, Damage = 2.7, Range = 12, Arc = 120, Lunge = 10, Stagger = 42, Shake = 0.55, Launch = 26 }),
		Air = step({ Clip = "SwordAir", Duration = 0.44, Chain = 0.3, Hit = 0.15, Damage = 1.1, Range = 10, Arc = 160, Lunge = 6, Stagger = 10 }),
		Plunge = step({ Clip = "Plunge", Duration = 0.8, Chain = 0.6, Hit = 0.05, Damage = 2.4, Range = 13, Arc = 360, Lunge = 0, Stagger = 36, Shake = 0.6, Swing = "Slam" }),
		Dash = step({ Clip = "DashStrike", Duration = 0.55, Chain = 0.4, Hit = 0.18, Damage = 1.5, Range = 12, Arc = 90, Lunge = 16, Stagger = 18, Shake = 0.35, Swing = "Thrust" }),
	},
	Greatsword = {
		Name = "Greatsword",
		Idle = "GuardGreat",
		Light = {
			step({ Clip = "Great1", Duration = 0.86, Chain = 0.66, Hit = 0.36, Damage = 2.05, Range = 13, Arc = 160, Lunge = 6, Stagger = 28, Shake = 0.45 }),
			step({ Clip = "Great2", Duration = 0.88, Chain = 0.68, Hit = 0.36, Damage = 2.15, Range = 13, Arc = 160, Lunge = 6, Stagger = 30, Shake = 0.45 }),
			step({ Clip = "Great3", Duration = 1.15, Chain = 0.95, Hit = 0.54, Damage = 3.3, Range = 14, Arc = 100, Lunge = 9, Stagger = 52, Shake = 0.7, Swing = "Slam" }),
		},
		Heavy = step({ Clip = "GreatHeavy", Duration = 1.35, Chain = 1.15, Hit = 0.72, Damage = 4.4, Range = 16, Arc = 360, Lunge = 6, Stagger = 70, Shake = 0.8, Launch = 34 }),
		Air = step({ Clip = "GreatAir", Duration = 0.7, Chain = 0.5, Hit = 0.28, Damage = 2.1, Range = 13, Arc = 180, Lunge = 6, Stagger = 26, Shake = 0.4 }),
		Plunge = step({ Clip = "Plunge", Duration = 1.0, Chain = 0.8, Hit = 0.05, Damage = 3.6, Range = 17, Arc = 360, Lunge = 0, Stagger = 60, Shake = 0.85, Swing = "Slam" }),
		Dash = step({ Clip = "GreatDash", Duration = 0.85, Chain = 0.66, Hit = 0.34, Damage = 2.6, Range = 14, Arc = 140, Lunge = 16, Stagger = 36, Shake = 0.5 }),
	},
	Daggers = {
		Name = "Daggers",
		Idle = "GuardDagger",
		CritBonus = 0.08,
		Light = {
			step({ Clip = "Dagger1", Duration = 0.3, Chain = 0.19, Hit = 0.1, Damage = 0.58, Range = 8, Arc = 110, Lunge = 5, Stagger = 5, Shake = 0.15 }),
			step({ Clip = "Dagger2", Duration = 0.3, Chain = 0.19, Hit = 0.1, Damage = 0.58, Range = 8, Arc = 110, Lunge = 5, Stagger = 5, Shake = 0.15 }),
			step({ Clip = "Dagger3", Duration = 0.32, Chain = 0.21, Hit = 0.11, Damage = 0.66, Range = 8.5, Arc = 80, Lunge = 6, Stagger = 6, Shake = 0.15, Swing = "Thrust" }),
			step({ Clip = "Dagger4", Duration = 0.36, Chain = 0.25, Hit = 0.12, Damage = 0.42, Range = 8.5, Arc = 160, Lunge = 4, Stagger = 5, Shake = 0.18, Hits = 2 }),
			step({ Clip = "Dagger5", Duration = 0.52, Chain = 0.38, Hit = 0.2, Damage = 1.35, Range = 9.5, Arc = 120, Lunge = 9, Stagger = 16, Shake = 0.34 }),
		},
		Heavy = step({ Clip = "DaggerHeavy", Duration = 0.72, Chain = 0.56, Hit = 0.26, Damage = 0.62, Range = 10, Arc = 360, Lunge = 8, Stagger = 9, Shake = 0.32, Hits = 4 }),
		Air = step({ Clip = "DaggerAir", Duration = 0.34, Chain = 0.22, Hit = 0.1, Damage = 0.75, Range = 9, Arc = 360, Lunge = 6, Stagger = 7 }),
		Plunge = step({ Clip = "Plunge", Duration = 0.7, Chain = 0.5, Hit = 0.05, Damage = 1.9, Range = 11, Arc = 360, Lunge = 0, Stagger = 26, Shake = 0.5, Swing = "Slam" }),
		Dash = step({ Clip = "DashStrike", Duration = 0.42, Chain = 0.3, Hit = 0.13, Damage = 1.15, Range = 11, Arc = 100, Lunge = 18, Stagger = 12, Shake = 0.28, Swing = "Thrust" }),
	},
	Staff = {
		Name = "Staff",
		Idle = "GuardStaff",
		Light = {
			step({ Clip = "Staff1", Duration = 0.52, Chain = 0.36, Hit = 0.2, Damage = 0.95, Range = 80, Arc = 40, Lunge = 0, Stagger = 8, Shake = 0.12, Swing = "Cast", Projectile = "Bolt" }),
			step({ Clip = "Staff2", Duration = 0.52, Chain = 0.36, Hit = 0.2, Damage = 0.95, Range = 80, Arc = 40, Lunge = 0, Stagger = 8, Shake = 0.12, Swing = "Cast", Projectile = "Bolt" }),
			step({ Clip = "Staff3", Duration = 0.78, Chain = 0.6, Hit = 0.32, Damage = 1.9, Range = 80, Arc = 50, Lunge = 0, Stagger = 20, Shake = 0.3, Swing = "Cast", Projectile = "Orb" }),
		},
		Heavy = step({ Clip = "StaffHeavy", Duration = 1.0, Chain = 0.82, Hit = 0.5, Damage = 2.5, Range = 16, Arc = 360, Lunge = 0, Stagger = 34, Shake = 0.5, Swing = "Slam" }),
		Air = step({ Clip = "Staff1", Duration = 0.5, Chain = 0.34, Hit = 0.18, Damage = 1.0, Range = 80, Arc = 40, Lunge = 0, Stagger = 8, Swing = "Cast", Projectile = "Bolt" }),
		Plunge = step({ Clip = "Plunge", Duration = 0.85, Chain = 0.65, Hit = 0.05, Damage = 2.2, Range = 15, Arc = 360, Lunge = 0, Stagger = 30, Shake = 0.55, Swing = "Slam" }),
		Dash = step({ Clip = "StaffDash", Duration = 0.55, Chain = 0.4, Hit = 0.18, Damage = 1.3, Range = 12, Arc = 160, Lunge = 12, Stagger = 16, Shake = 0.3 }),
	},
	DualBlades = {
		Name = "Dual Blades",
		Idle = "GuardDual",
		Light = {
			step({ Clip = "Dual1", Duration = 0.38, Chain = 0.25, Hit = 0.13, Damage = 0.8, Range = 9, Arc = 130, Lunge = 5, Stagger = 7, Shake = 0.2 }),
			step({ Clip = "Dual2", Duration = 0.38, Chain = 0.25, Hit = 0.13, Damage = 0.8, Range = 9, Arc = 130, Lunge = 5, Stagger = 7, Shake = 0.2 }),
			step({ Clip = "Dual3", Duration = 0.44, Chain = 0.31, Hit = 0.14, Damage = 0.55, Range = 9.5, Arc = 170, Lunge = 6, Stagger = 6, Shake = 0.24, Hits = 2 }),
			step({ Clip = "Dual4", Duration = 0.46, Chain = 0.32, Hit = 0.16, Damage = 1.1, Range = 9.5, Arc = 150, Lunge = 5, Stagger = 11, Shake = 0.26 }),
			step({ Clip = "Dual5", Duration = 0.68, Chain = 0.52, Hit = 0.22, Damage = 0.68, Range = 11, Arc = 360, Lunge = 5, Stagger = 9, Shake = 0.42, Hits = 3 }),
		},
		Heavy = step({ Clip = "DualHeavy", Duration = 0.85, Chain = 0.68, Hit = 0.36, Damage = 1.3, Range = 12, Arc = 140, Lunge = 14, Stagger = 20, Shake = 0.5, Hits = 2 }),
		Air = step({ Clip = "DualAir", Duration = 0.42, Chain = 0.28, Hit = 0.12, Damage = 0.6, Range = 10, Arc = 360, Lunge = 6, Stagger = 7, Hits = 2 }),
		Plunge = step({ Clip = "Plunge", Duration = 0.8, Chain = 0.6, Hit = 0.05, Damage = 2.2, Range = 12, Arc = 360, Lunge = 0, Stagger = 32, Shake = 0.55, Swing = "Slam" }),
		Dash = step({ Clip = "DashStrike", Duration = 0.5, Chain = 0.36, Hit = 0.16, Damage = 1.35, Range = 12, Arc = 110, Lunge = 18, Stagger = 15, Shake = 0.32, Swing = "Thrust" }),
	},
} :: { [string]: Moveset }

-- Resolves the step used for an attack request, or nil when it is not legal.
function CombatConfig.getStep(weaponType: string, kind: string, index: number): AttackStep?
	local moveset = CombatConfig.Movesets[weaponType]
	if not moveset then
		return nil
	end
	if kind == "Light" then
		return moveset.Light[index]
	elseif kind == "Heavy" or kind == "Air" or kind == "Plunge" or kind == "Dash" then
		return (moveset :: any)[kind]
	end
	return nil
end

return CombatConfig
