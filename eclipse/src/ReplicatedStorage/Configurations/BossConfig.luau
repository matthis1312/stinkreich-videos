--!nonstrict
--[[
	BossConfig
	Five multi-phase bosses as data. A move is an animation plus a list of timed events;
	ServerScriptService/BossService runs the events, clients draw telegraphs and effects
	for them.

	Event fields
	  At       seconds after the move starts when the blow lands
	  Lead     how long the ground marking is visible before it lands (default 0.9)
	  Shape    Arc | Circle | Ring | Line | Leap | Projectile | Rain | Beam | Wipe | Summon | Gust
	  Damage   multiplier on the boss's damage

	Rings can be jumped or dodged through. Everything can be dodged. Attacks without
	Unblockable can be blocked.
]]

local rgb = Color3.fromRGB

local BossConfig = {}

-- Extra health per additional participant, and how damage grows with the group.
BossConfig.HealthPerPlayer = 0.62
BossConfig.DamagePerPlayer = 0.04
BossConfig.MaxParticipants = 12
BossConfig.RespawnDelay = 45
BossConfig.IntroTime = 5.5

BossConfig.Order = { "Aldric", "Cernwyn", "Gorrath", "Seraphine", "Nhal" }

BossConfig.Bosses = {
	----------------------------------------------------------------------------
	Aldric = {
		Id = "Aldric",
		Name = "Aldric",
		Title = "The Hollow King",
		Region = "FallenKingdom",
		Quote = "\u{201C}Kneel. It is all I remember how to ask.\u{201D}",
		Rig = "King",
		Scale = 2.05,
		Radius = 4,
		Height = 13,
		Level = 10,
		Health = 11800,
		Damage = 42,
		Defense = 26,
		Poise = 620,
		Speed = 14,
		Style = "Ember",
		Color = rgb(255, 120, 60),
		Theme = "Aldric",
		Idle = "BIdle",
		Walk = "BWalk",
		Xp = 1500,
		Gold = 650,
		Shards = 14,
		FirstKill = { "Crownfall", "CrownShard" },
		Pool = { "WardensPlate", "Crownfall", "CrownShard", "WolfsongDaggers", "WardensCleaver" },
		DropChance = 0.55,
		TitleUnlock = "Kingsbane",
		Phases = {
			{ Name = "The Oath", Threshold = 1, Pause = 0.95, Moves = { Cleave = 3, TwinReap = 3, Kingsfall = 2, Procession = 2, Backstep = 1 } },
			{
				Name = "The Crown Breaks",
				Threshold = 0.55,
				Pause = 0.6,
				Speed = 1.14,
				Enter = "Rekindle",
				Line = "\u{201C}Then burn with me.\u{201D}",
				Moves = { Cleave = 2, TwinReap = 3, KingsfallTwice = 3, Procession = 2, EmberRain = 3, Judgement = 3 },
			},
		},
		Moves = {
			Cleave = { Clip = "BCleave1", Duration = 1.9, Max = 22, Events = { { At = 0.85, Shape = "Arc", Reach = 21, Arc = 160, Damage = 1, Lunge = 9 } } },
			TwinReap = {
				Clip = "BReap",
				Duration = 2.7,
				Max = 24,
				Events = {
					{ At = 0.75, Shape = "Arc", Reach = 20, Arc = 150, Damage = 0.8, Lunge = 9 },
					{ At = 1.45, Shape = "Arc", Reach = 22, Arc = 190, Damage = 1, Lunge = 10 },
				},
			},
			Backstep = { Clip = "BStep", Duration = 1.7, Max = 14, Cooldown = 9, Retreat = 20, Events = { { At = 1, Shape = "Projectile", Style = "Ember", Count = 5, Spread = 64, Speed = 60, Radius = 2, Range = 90, Damage = 0.6 } } },
			Kingsfall = {
				Clip = "BLeap",
				Duration = 2.8,
				Min = 14,
				Cooldown = 7,
				Events = {
					{ At = 1.35, Lead = 0.95, Shape = "Leap", Radius = 14, Travel = 0.62, Damage = 1.45, Shake = 0.9 },
					{ At = 1.4, Shape = "Ring", Speed = 38, Width = 5, MaxRadius = 52, Damage = 0.7 },
				},
			},
			KingsfallTwice = {
				Clip = "BLeapTwice",
				Duration = 4.5,
				Min = 10,
				Cooldown = 9,
				Events = {
					{ At = 1.25, Lead = 0.85, Shape = "Leap", Radius = 14, Travel = 0.6, Damage = 1.3, Shake = 0.9 },
					{ At = 1.3, Shape = "Ring", Speed = 40, Width = 5, MaxRadius = 52, Damage = 0.7 },
					{ At = 2.95, Lead = 0.8, Shape = "Leap", Radius = 16, Travel = 0.6, Damage = 1.5, Shake = 1 },
					{ At = 3, Shape = "Ring", Speed = 40, Width = 5, MaxRadius = 56, Damage = 0.7 },
				},
			},
			Procession = { Clip = "BCharge", Duration = 2.5, Min = 20, Cooldown = 8, Events = { { At = 1.05, Lead = 0.9, Shape = "Line", Length = 58, Width = 11, Travel = 0.55, Damage = 1.35, Knockback = 40, Shake = 0.6 } } },
			EmberRain = { Clip = "BRoar", Duration = 3.4, Cooldown = 13, Events = { { At = 0.9, Lead = 1.1, Shape = "Rain", Count = 14, PerPlayer = 3, Radius = 9, Interval = 0.17, Area = 46, Damage = 0.95 } } },
			Judgement = {
				Clip = "BSlam",
				Duration = 3.2,
				Cooldown = 10,
				Events = {
					{ At = 1.2, Lead = 1, Shape = "Line", Origin = "Self", Count = 4, Length = 60, Width = 7, Damage = 1.1, Shake = 0.7 },
					{ At = 2.1, Lead = 0.75, Shape = "Line", Origin = "Self", Count = 4, Offset = 45, Length = 60, Width = 7, Damage = 1.1, Shake = 0.7 },
				},
			},
			Rekindle = {
				Clip = "BRoar",
				Duration = 4,
				Events = {
					{ At = 1.4, Lead = 1.3, Shape = "Circle", Radius = 24, Damage = 1, Knockback = 60, Shake = 1 },
					{ At = 1.5, Shape = "Ring", Speed = 34, Width = 5, MaxRadius = 60, Damage = 0.7 },
					{ At = 2.4, Shape = "Summon", Enemy = "HollowSoldier", Count = 2 },
				},
			},
		},
	},
	----------------------------------------------------------------------------
	Cernwyn = {
		Id = "Cernwyn",
		Name = "Cernwyn",
		Title = "The Starlit Stag",
		Region = "CelestialForest",
		Quote = "It has carried the last constellation on its brow for three hundred years. It is so tired.",
		Rig = "Stag",
		Scale = 2.7,
		Radius = 5,
		Height = 16,
		Level = 20,
		Health = 33000,
		Damage = 74,
		Defense = 48,
		Poise = 900,
		Speed = 19,
		Style = "Star",
		Color = rgb(120, 240, 230),
		Theme = "Cernwyn",
		Idle = "StIdle",
		Walk = "StWalk",
		Xp = 6800,
		Gold = 1500,
		Shards = 24,
		FirstKill = { "AntlerOfCernwyn", "StagheartRegalia" },
		Pool = { "AntlerOfCernwyn", "StagheartRegalia", "WhisperAndWail", "MoonwellTear", "MoonsteelKatana" },
		DropChance = 0.55,
		TitleUnlock = "Starbound",
		Phases = {
			{ Name = "Grace", Threshold = 1, Pause = 1, Moves = { Sweep = 3, Stomp = 2, StarCharge = 3, Starfall = 2 } },
			{
				Name = "The Sky Remembers",
				Threshold = 0.62,
				Pause = 0.75,
				Speed = 1.08,
				Enter = "Ascend",
				Line = "The antlers fill with light.",
				Moves = { Sweep = 2, TripleCharge = 3, Starfall = 2, Constellation = 3, Wisps = 2 },
			},
			{
				Name = "Dying Light",
				Threshold = 0.28,
				Pause = 0.5,
				Speed = 1.18,
				Enter = "Ascend",
				Line = "It remembers you. It cannot stop.",
				Moves = { TripleCharge = 3, Constellation = 3, Spiral = 3, NovaStomp = 3 },
			},
		},
		Moves = {
			Sweep = { Clip = "StSweep", Duration = 1.9, Max = 24, Events = { { At = 0.8, Shape = "Arc", Reach = 24, Arc = 170, Damage = 1, Lunge = 6, Knockback = 36 } } },
			Stomp = { Clip = "StStomp", Duration = 2, Max = 20, Events = { { At = 0.95, Lead = 0.9, Shape = "Circle", Radius = 18, Damage = 1.15, Shake = 0.7 }, { At = 1, Shape = "Ring", Speed = 36, Width = 5, MaxRadius = 48, Damage = 0.65 } } },
			NovaStomp = {
				Clip = "StStomp",
				Duration = 3.4,
				Cooldown = 8,
				Events = {
					{ At = 0.95, Lead = 0.9, Shape = "Circle", Radius = 18, Damage = 1.15, Shake = 0.7 },
					{ At = 1, Shape = "Ring", Speed = 34, Width = 5, MaxRadius = 64, Damage = 0.65 },
					{ At = 1.7, Shape = "Ring", Speed = 34, Width = 5, MaxRadius = 64, Damage = 0.65 },
					{ At = 2.4, Shape = "Ring", Speed = 34, Width = 5, MaxRadius = 64, Damage = 0.65 },
				},
			},
			StarCharge = { Clip = "StCharge", Duration = 2.3, Min = 16, Cooldown = 5, Events = { { At = 1, Lead = 0.9, Shape = "Line", Length = 76, Width = 12, Travel = 0.6, Damage = 1.3, Knockback = 50, Shake = 0.5 } } },
			TripleCharge = {
				Clip = "StChargeThrice",
				Duration = 4.7,
				Min = 8,
				Cooldown = 9,
				Events = {
					{ At = 0.95, Lead = 0.85, Shape = "Line", Length = 74, Width = 12, Travel = 0.5, Damage = 1.15, Knockback = 46 },
					{ At = 2.25, Lead = 0.75, Shape = "Line", Length = 74, Width = 12, Travel = 0.5, Damage = 1.15, Knockback = 46 },
					{ At = 3.55, Lead = 0.75, Shape = "Line", Length = 74, Width = 12, Travel = 0.5, Damage = 1.25, Knockback = 46 },
				},
			},
			Starfall = { Clip = "StCast", Duration = 3.2, Cooldown = 9, Events = { { At = 0.9, Lead = 1.15, Shape = "Rain", Count = 16, PerPlayer = 3, Radius = 9, Interval = 0.15, Area = 58, Damage = 0.9 } } },
			Constellation = {
				Clip = "StCast",
				Duration = 3.8,
				Cooldown = 11,
				Events = {
					{ At = 1.5, Lead = 1.3, Shape = "Line", Origin = "Arena", Count = 3, Scatter = 34, Length = 140, Width = 8, Damage = 1.1 },
					{ At = 2.7, Lead = 1.1, Shape = "Line", Origin = "Arena", Count = 4, Scatter = 34, Length = 140, Width = 8, Damage = 1.1 },
				},
			},
			Wisps = { Clip = "StCast", Duration = 2.6, Cooldown = 12, Events = { { At = 1.1, Shape = "Projectile", Style = "Star", Count = 6, Spread = 200, Speed = 30, Radius = 2.4, Range = 170, Homing = 1.5, Damage = 0.7 } } },
			Spiral = { Clip = "StCast", Duration = 4.4, Cooldown = 12, Center = true, Events = { { At = 1, Shape = "Projectile", Style = "Star", Count = 5, Spread = 360, Waves = 14, Interval = 0.17, Step = 13, Speed = 40, Radius = 1.9, Range = 90, Damage = 0.6 } } },
			Ascend = { Clip = "StRear", Duration = 3.8, Events = { { At = 1.6, Lead = 1.5, Shape = "Circle", Radius = 26, Damage = 1, Knockback = 64, Shake = 0.9 }, { At = 1.7, Shape = "Ring", Speed = 34, Width = 5, MaxRadius = 70, Damage = 0.65 } } },
		},
	},
	----------------------------------------------------------------------------
	Gorrath = {
		Id = "Gorrath",
		Name = "Gorrath",
		Title = "The Deepforged",
		Region = "ForgottenDepths",
		Quote = "\u{201C}Work. Unfinished. Work.\u{201D}",
		Rig = "Colossus",
		Scale = 3.1,
		Radius = 8,
		Height = 27,
		Level = 30,
		Health = 82000,
		Damage = 122,
		Defense = 92,
		Poise = 1500,
		Speed = 11,
		Style = "Magma",
		Color = rgb(255, 140, 60),
		Theme = "Gorrath",
		Idle = "GIdle",
		Walk = "GWalk",
		Xp = 17500,
		Gold = 2900,
		Shards = 36,
		FirstKill = { "HeartOfTheDeep", "DeepforgedColossus" },
		Pool = { "DeepforgedColossus", "DeepforgedBulwark", "HeartOfTheDeep", "EmberfangPair", "GlasswroughtSaber" },
		DropChance = 0.55,
		TitleUnlock = "Deepdelver",
		Phases = {
			{ Name = "Cold Iron", Threshold = 1, Pause = 1.1, Moves = { Swipe = 3, HammerFall = 3, Boulders = 2, Quake = 2 } },
			{
				Name = "Rekindled Forge",
				Threshold = 0.65,
				Pause = 0.85,
				Speed = 1.06,
				Enter = "Ignite",
				Line = "The channels in the floor begin to glow.",
				Moves = { Swipe = 2, HammerFall = 3, Boulders = 2, Channels = 3, DoubleQuake = 2 },
			},
			{
				Name = "Open Heart",
				Threshold = 0.3,
				Pause = 0.65,
				Speed = 1.14,
				DamageTaken = 1.2,
				Enter = "Ignite",
				Line = "\u{201C}Finish. The. Work.\u{201D}",
				Moves = { HammerFall = 2, Channels = 3, TripleQuake = 3, Slag = 3 },
			},
		},
		Moves = {
			Swipe = { Clip = "GSwipe", Duration = 2.2, Max = 34, Events = { { At = 1, Shape = "Arc", Reach = 34, Arc = 165, Damage = 1, Knockback = 44, Shake = 0.5 } } },
			HammerFall = { Clip = "GOverhead", Duration = 2.8, Cooldown = 4, Events = { { At = 1.45, Lead = 1.2, Shape = "Circle", Aim = "Target", Radius = 17, Damage = 1.45, Shake = 1 }, { At = 1.5, Shape = "Ring", FromLast = true, Speed = 34, Width = 5.5, MaxRadius = 44, Damage = 0.6 } } },
			Quake = { Clip = "GSlam", Duration = 2.7, Max = 40, Cooldown = 6, Events = { { At = 1.2, Lead = 1.1, Shape = "Circle", Radius = 24, Damage = 1.2, Shake = 1 }, { At = 1.25, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 74, Damage = 0.7 } } },
			DoubleQuake = {
				Clip = "GSlam",
				Duration = 3.8,
				Cooldown = 9,
				Events = {
					{ At = 1.2, Lead = 1.1, Shape = "Circle", Radius = 24, Damage = 1.2, Shake = 1 },
					{ At = 1.25, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 74, Damage = 0.7 },
					{ At = 2.2, Shape = "Ring", Speed = 44, Width = 5.5, MaxRadius = 74, Damage = 0.7, Shake = 0.7 },
				},
			},
			TripleQuake = {
				Clip = "GSlamThrice",
				Duration = 5,
				Cooldown = 9,
				Events = {
					{ At = 1.1, Lead = 1, Shape = "Circle", Radius = 22, Damage = 1.1, Shake = 1 },
					{ At = 1.15, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 76, Damage = 0.65 },
					{ At = 2.3, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 76, Damage = 0.65, Shake = 0.8 },
					{ At = 3.5, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 76, Damage = 0.65, Shake = 0.8 },
				},
			},
			Boulders = { Clip = "GHurl", Duration = 3, Min = 22, Cooldown = 7, Events = { { At = 1.1, Lead = 1.2, Shape = "Rain", Style = "Rock", Count = 5, PerPlayer = 2, Radius = 11, Interval = 0.32, Area = 40, Damage = 1 } } },
			Channels = {
				Clip = "GSlam",
				Duration = 3.6,
				Cooldown = 10,
				Events = {
					{ At = 1.5, Lead = 1.35, Shape = "Line", Origin = "Arena", Count = 4, Length = 150, Width = 11, Offset = 22.5, Damage = 1.1, Shake = 0.8 },
					{ At = 2.7, Lead = 1.05, Shape = "Line", Origin = "Arena", Count = 4, Length = 150, Width = 11, Offset = 0, Damage = 1.1, Shake = 0.8 },
				},
			},
			Slag = { Clip = "GRoar", Duration = 3.6, Cooldown = 12, Events = { { At = 1, Lead = 1.2, Shape = "Rain", Count = 20, PerPlayer = 3, Radius = 10, Interval = 0.12, Area = 66, Damage = 0.85 } } },
			Ignite = { Clip = "GRoar", Duration = 4, Events = { { At = 1.6, Lead = 1.5, Shape = "Circle", Radius = 32, Damage = 1, Knockback = 70, Shake = 1.2 }, { At = 1.7, Shape = "Ring", Speed = 36, Width = 5.5, MaxRadius = 80, Damage = 0.65 } } },
		},
	},
	----------------------------------------------------------------------------
	Seraphine = {
		Id = "Seraphine",
		Name = "Seraphine",
		Title = "The Broken Wing",
		Region = "SkyKingdom",
		Quote = "\u{201C}I flew to the sun once. There was no one home.\u{201D}",
		Rig = "Seraph",
		Scale = 1.7,
		Radius = 3.4,
		Height = 12,
		Level = 40,
		Health = 138000,
		Damage = 182,
		Defense = 104,
		Poise = 1200,
		Speed = 24,
		Hover = 2.4,
		Style = "Light",
		Color = rgb(255, 224, 150),
		Theme = "Seraphine",
		Idle = "WIdle",
		Walk = "WGlide",
		Xp = 34000,
		Gold = 4600,
		Shards = 50,
		FirstKill = { "BrokenWings", "SeraphFeather" },
		Pool = { "BrokenWings", "SkybornVestments", "SeraphFeather", "FirstLight", "Stormcallers", "StormBell" },
		DropChance = 0.55,
		TitleUnlock = "Skyward",
		Phases = {
			{ Name = "Last Descent", Threshold = 1, Pause = 0.75, Moves = { Thrust = 3, Flurry = 3, Feathers = 2, Dive = 3 } },
			{
				Name = "Tempest",
				Threshold = 0.66,
				Pause = 0.6,
				Speed = 1.1,
				Enter = "Unfurl",
				Line = "\u{201C}The wind still answers me.\u{201D}",
				Moves = { Flurry = 3, FeatherStorm = 3, TripleDive = 3, Halos = 2 },
			},
			{
				Name = "Icarus",
				Threshold = 0.32,
				Pause = 0.45,
				Speed = 1.2,
				Enter = "Unfurl",
				Line = "\u{201C}Come, then. Fall with me.\u{201D}",
				Moves = { Flurry = 2, TripleDive = 3, Halos = 3, FeatherStorm = 2, LastFlight = 4 },
			},
		},
		Moves = {
			Thrust = { Clip = "WThrust", Duration = 1.5, Max = 28, Events = { { At = 0.62, Lead = 0.5, Shape = "Line", Length = 32, Width = 7, Damage = 1, Lunge = 18 } } },
			Flurry = {
				Clip = "WFlurry",
				Duration = 2.5,
				Max = 22,
				Events = {
					{ At = 0.55, Shape = "Arc", Reach = 17, Arc = 150, Damage = 0.6, Lunge = 9 },
					{ At = 0.95, Shape = "Arc", Reach = 17, Arc = 150, Damage = 0.6, Lunge = 9 },
					{ At = 1.6, Shape = "Circle", Radius = 17, Damage = 1.1, Lead = 0.55, Shake = 0.4 },
				},
			},
			Feathers = { Clip = "WCast", Duration = 1.9, Min = 14, Cooldown = 5, Events = { { At = 0.75, Shape = "Projectile", Style = "Feather", Count = 7, Spread = 80, Speed = 84, Radius = 1.6, Range = 110, Damage = 0.6 }, { At = 1.15, Shape = "Projectile", Style = "Feather", Count = 8, Spread = 92, Speed = 84, Radius = 1.6, Range = 110, Damage = 0.6 } } },
			Dive = { Clip = "WDive", Duration = 2.2, Min = 10, Cooldown = 5, Events = { { At = 1.1, Lead = 0.85, Shape = "Leap", Radius = 13, Travel = 0.4, Damage = 1.3, Shake = 0.6 } } },
			TripleDive = {
				Clip = "WDiveThrice",
				Duration = 4,
				Cooldown = 9,
				Events = {
					{ At = 1, Lead = 0.75, Shape = "Leap", Radius = 13, Travel = 0.36, Damage = 1.15, Shake = 0.5 },
					{ At = 2.05, Lead = 0.7, Shape = "Leap", Radius = 13, Travel = 0.36, Damage = 1.15, Shake = 0.5 },
					{ At = 3.1, Lead = 0.7, Shape = "Leap", Radius = 15, Travel = 0.36, Damage = 1.3, Shake = 0.7 },
				},
			},
			FeatherStorm = {
				Clip = "WCast",
				Duration = 3.4,
				Cooldown = 9,
				Events = {
					{ At = 1.1, Lead = 0.95, Shape = "Line", Origin = "Arena", Count = 5, Parallel = 26, Length = 160, Width = 9, Damage = 1 },
					{ At = 2.2, Lead = 0.9, Shape = "Line", Origin = "Arena", Count = 5, Parallel = 26, Turn = 90, Length = 160, Width = 9, Damage = 1 },
				},
			},
			Halos = { Clip = "WChannel", Duration = 5.6, Cooldown = 14, Center = true, Events = { { At = 1.3, Lead = 1.2, Shape = "Beam", Count = 3, Length = 76, Width = 6, Sweep = 150, Duration = 3.6, Tick = 0.4, Damage = 0.55 } } },
			LastFlight = { Clip = "WAscend", Duration = 5.6, Cooldown = 22, Center = true, Events = { { At = 3.4, Lead = 3.2, Shape = "Wipe", Safe = 3, SafeRadius = 13, Radius = 90, Damage = 2.4, Shake = 1.2 } } },
			Unfurl = { Clip = "WAscend", Duration = 3.8, Center = true, Events = { { At = 1.6, Lead = 1.5, Shape = "Circle", Radius = 26, Damage = 1, Knockback = 70, Shake = 0.9 }, { At = 1.7, Shape = "Projectile", Style = "Feather", Count = 24, Spread = 360, Speed = 52, Radius = 1.8, Range = 90, Damage = 0.6 } } },
		},
	},
	----------------------------------------------------------------------------
	Nhal = {
		Id = "Nhal",
		Name = "Nhal",
		Title = "The Unmade",
		Region = "VoidLands",
		Quote = "\u{201C}I am not here. That is the whole of me.\u{201D}",
		Rig = "Unmade",
		Scale = 1,
		Radius = 9,
		Height = 30,
		Level = 50,
		Health = 232000,
		Damage = 262,
		Defense = 118,
		Poise = 2200,
		Speed = 0,
		Fixed = true, -- stays at the rim; the hands reach into the arena
		Style = "Void",
		Color = rgb(206, 90, 255),
		Theme = "Nhal",
		Idle = "NIdle",
		Walk = "NIdle",
		Xp = 60000,
		Gold = 9000,
		Shards = 80,
		FirstKill = { "TalonsOfNhal", "EyeOfNhal" },
		Pool = { "TalonsOfNhal", "EyeOfNhal", "LastEdge", "Worldrender", "EclipseRegalia", "NightpetalFangs" },
		DropChance = 0.6,
		TitleUnlock = "TheLastAwakened",
		Phases = {
			{ Name = "Hands", Threshold = 1, Pause = 0.9, Moves = { SlamLeft = 3, SlamRight = 3, Sweep = 2, Gaze = 2 } },
			{
				Name = "Mouth",
				Threshold = 0.7,
				Pause = 0.7,
				Speed = 1.08,
				Enter = "Unmake",
				Line = "\u{201C}You have carried so much. Put it down.\u{201D}",
				Moves = { DoubleSlam = 3, Sweep = 2, Rifts = 3, Hunger = 2, Gaze = 2 },
			},
			{
				Name = "Eye",
				Threshold = 0.38,
				Pause = 0.5,
				Speed = 1.18,
				Enter = "Unmake",
				Line = "\u{201C}Look up.\u{201D}",
				Moves = { DoubleSlam = 3, CrossGaze = 3, Rifts = 2, Spiral = 3, Totality = 4 },
			},
		},
		Moves = {
			SlamLeft = { Clip = "NSlamL", Duration = 2.3, Hand = "Left", Events = { { At = 1.15, Lead = 1, Shape = "Circle", Aim = "Target", Radius = 15, Damage = 1.2, Shake = 0.9 }, { At = 1.2, Shape = "Ring", FromLast = true, Speed = 36, Width = 5, MaxRadius = 40, Damage = 0.6 } } },
			SlamRight = { Clip = "NSlamR", Duration = 2.3, Hand = "Right", Events = { { At = 1.15, Lead = 1, Shape = "Circle", Aim = "Target", Radius = 15, Damage = 1.2, Shake = 0.9 }, { At = 1.2, Shape = "Ring", FromLast = true, Speed = 36, Width = 5, MaxRadius = 40, Damage = 0.6 } } },
			DoubleSlam = {
				Clip = "NClap",
				Duration = 3.6,
				Cooldown = 6,
				Events = {
					{ At = 1.1, Lead = 0.95, Shape = "Circle", Aim = "Target", Radius = 15, Damage = 1.15, Shake = 0.9 },
					{ At = 1.15, Shape = "Ring", FromLast = true, Speed = 36, Width = 5, MaxRadius = 40, Damage = 0.6 },
					{ At = 2.2, Lead = 0.95, Shape = "Circle", Aim = "Target", Radius = 18, Damage = 1.3, Shake = 1 },
					{ At = 2.25, Shape = "Ring", FromLast = true, Speed = 36, Width = 5, MaxRadius = 46, Damage = 0.6 },
				},
			},
			Sweep = { Clip = "NSweep", Duration = 3, Cooldown = 7, Events = { { At = 1.35, Lead = 1.2, Shape = "Line", Origin = "Target", Across = true, Length = 150, Width = 17, Damage = 1.2, Knockback = 60, Shake = 0.8 } } },
			Gaze = { Clip = "NGaze", Duration = 4.6, Cooldown = 10, Events = { { At = 1.3, Lead = 1.2, Shape = "Beam", Origin = "Self", Count = 1, Length = 170, Width = 10, Sweep = 74, Duration = 2.6, Tick = 0.4, Damage = 0.7 } } },
			CrossGaze = { Clip = "NGaze", Duration = 5, Cooldown = 12, Events = { { At = 1.3, Lead = 1.2, Shape = "Beam", Origin = "Arena", Count = 4, Length = 76, Width = 7, Sweep = 96, Duration = 3, Tick = 0.4, Damage = 0.6 } } },
			Rifts = { Clip = "NCast", Duration = 3.6, Cooldown = 9, Events = { { At = 1, Lead = 1.15, Shape = "Rain", Count = 20, PerPlayer = 4, Radius = 10, Interval = 0.13, Area = 62, Damage = 0.9 } } },
			Hunger = { Clip = "NCast", Duration = 3, Cooldown = 22, Events = { { At = 1.2, Shape = "Summon", Enemy = "Nightshade", Count = 3 }, { At = 1.6, Shape = "Projectile", Style = "Void", Count = 5, Spread = 120, Speed = 32, Radius = 2.6, Range = 180, Homing = 1.3, Damage = 0.7 } } },
			Spiral = { Clip = "NCast", Duration = 4.8, Cooldown = 12, Events = { { At = 1, Shape = "Projectile", Origin = "Arena", Style = "Void", Count = 6, Spread = 360, Waves = 16, Interval = 0.18, Step = -11, Speed = 40, Radius = 2, Range = 80, Damage = 0.55 } } },
			Totality = { Clip = "NTotality", Duration = 6, Cooldown = 24, Events = { { At = 3.8, Lead = 3.6, Shape = "Wipe", Safe = 3, SafeRadius = 12, Radius = 90, Damage = 2.6, Shake = 1.4 } } },
			Unmake = { Clip = "NRoar", Duration = 4.2, Events = { { At = 1.8, Lead = 1.6, Shape = "Circle", Origin = "Arena", Radius = 30, Damage = 1, Knockback = 70, Shake = 1.2 }, { At = 1.9, Shape = "Ring", Origin = "Arena", Speed = 36, Width = 5, MaxRadius = 74, Damage = 0.65 } } },
		},
	},
} :: { [string]: any }

function BossConfig.get(id: string): any
	return BossConfig.Bosses[id]
end

return BossConfig
