--!nonstrict
--[[
	WorldLayout
	The map as data. X grows east, Z grows south, so -Z is north. The player wakes on a
	cliff in the south and looks north across Ashgate and the ravine to Hollowmoor Keep,
	with the Eclipse hanging above it.

	                       SKY KINGDOM (above, y 480+)
	                         Windspire (0,-500)
	   CELESTIAL FOREST        Hollowmoor Keep        VOID LANDS
	   Elderlight (-960,-130)     (0, 30)           Obelisk (960,-110)
	                         --- ravine ---
	                          Ashgate (0,470)
	                       First Light (0,880)
	            FORGOTTEN DEPTHS lie beneath, entered by the Descent (330,160)

	Shared/TerrainField turns Stamps, Paths and Rivers into ground height.
]]

local V3 = Vector3.new

local WorldLayout = {}

WorldLayout.HalfExtentX = 1440
WorldLayout.MinZ = -1240
WorldLayout.MaxZ = 1140

--------------------------------------------------------------------------------
-- TERRAIN SHAPING
--------------------------------------------------------------------------------

-- Flattened building sites: x, z, inner radius, height, falloff
WorldLayout.Stamps = {
	-- Fallen Kingdom
	{ X = 0, Z = 884, R = 48, H = 118, F = 40, Id = "FirstLight" },
	{ X = 0, Z = 470, R = 104, H = 34, F = 60, Id = "Ashgate" },
	{ X = -236, Z = 436, R = 52, H = 41, F = 40, Id = "Graveyard" },
	{ X = 236, Z = 560, R = 46, H = 40, F = 46, Id = "Farmstead" },
	{ X = 0, Z = 22, R = 156, H = 64, F = 62, Id = "Keep" },
	{ X = 330, Z = 160, R = 74, H = 52, F = 40, Id = "Descent" },
	{ X = 0, Z = -500, R = 44, H = 140, F = 44, Id = "Windspire" },
	{ X = -330, Z = 40, R = 34, H = 66, F = 34, Id = "Watchtower" },
	{ X = 300, Z = -40, R = 36, H = 70, F = 40, Id = "OldBarracks" },
	-- Celestial Forest
	{ X = -960, Z = -130, R = 66, H = 46, F = 56, Id = "Elderlight" },
	{ X = -1010, Z = -372, R = 76, H = 58, F = 36, Id = "StarfallGlade" },
	{ X = -745, Z = -200, R = 24, H = 54, F = 30, Id = "ShrineDawn" },
	{ X = -1100, Z = 110, R = 24, H = 60, F = 30, Id = "ShrineDusk" },
	{ X = -1150, Z = -220, R = 24, H = 74, F = 34, Id = "ShrineStars" },
	{ X = -700, Z = 150, R = 26, H = 56, F = 30, Id = "ForestCamp" },
	{ X = -1300, Z = 4, R = 84, H = 158, F = 15, Id = "VeilCliff" },
	-- Void Lands
	{ X = 960, Z = -110, R = 62, H = 62, F = 44, Id = "Obelisk" },
	{ X = 790, Z = -250, R = 70, H = 56, F = 44, Id = "ShatteredCity" },
	{ X = 1070, Z = -372, R = 80, H = 50, F = 30, Id = "Maw" },
	{ X = 1030, Z = 130, R = 60, H = 54, F = 40, Id = "RiftField" },
	{ X = 712, Z = 128, R = 26, H = 62, F = 30, Id = "VoidCamp" },
}

-- Roads. Every point carries its height so slopes stay walkable (tests assert this).
WorldLayout.Paths = {
	{
		Id = "PilgrimsDescent",
		Width = 13,
		Material = "Cobblestone",
		Points = {
			V3(30, 118, 884),
			V3(76, 114, 868),
			V3(132, 99, 826),
			V3(156, 82, 764),
			V3(118, 66, 706),
			V3(50, 52, 660),
			V3(6, 42, 606),
			V3(0, 35, 556),
			V3(0, 34, 500),
		},
	},
	{
		Id = "AshgateNorth",
		Width = 15,
		Material = "Cobblestone",
		Points = { V3(0, 34, 440), V3(0, 36, 390), V3(0, 39, 352) },
	},
	{
		Id = "CastleRoad",
		Width = 20,
		Material = "Cobblestone",
		Points = { V3(0, 40, 232), V3(0, 47, 212), V3(0, 63, 168), V3(0, 64, 150) },
	},
	{
		Id = "WestRoad",
		Width = 11,
		Material = "Ground",
		Points = {
			V3(0, 41, 230),
			V3(-90, 43, 216),
			V3(-220, 48, 196),
			V3(-352, 57, 176),
			V3(-470, 68, 172),
			V3(-560, 76, 176),
			V3(-640, 68, 164),
			V3(-720, 55, 118),
			V3(-812, 46, -10),
			V3(-900, 46, -84),
			V3(-960, 46, -130),
		},
	},
	{
		Id = "EastRoad",
		Width = 11,
		Material = "Ground",
		Points = {
			V3(0, 41, 230),
			V3(96, 43, 218),
			V3(214, 48, 222),
			V3(330, 52, 246),
			V3(436, 60, 212),
			V3(508, 71, 174),
			V3(566, 78, 160),
			V3(640, 71, 150),
			V3(730, 62, 110),
			V3(836, 58, 20),
			V3(910, 61, -70),
			V3(960, 62, -110),
		},
	},
	{
		Id = "NorthRoad",
		Width = 10,
		Material = "Ground",
		Points = {
			V3(-60, 64, -112),
			V3(-70, 70, -176),
			V3(-34, 84, -256),
			V3(26, 102, -334),
			V3(-16, 121, -412),
			V3(0, 139, -478),
		},
	},
	{
		Id = "GraveyardTrail",
		Width = 8,
		Material = "Ground",
		Points = { V3(-60, 34, 470), V3(-150, 38, 462), V3(-236, 41, 436) },
	},
	{
		Id = "FarmTrail",
		Width = 8,
		Material = "Ground",
		Points = { V3(60, 34, 486), V3(150, 37, 520), V3(236, 40, 560) },
	},
	{
		Id = "WatchtowerTrail",
		Width = 7,
		Material = "Ground",
		Points = { V3(-300, 53, 184), V3(-326, 60, 112), V3(-330, 66, 46) },
	},
	{
		Id = "BarracksTrail",
		Width = 7,
		Material = "Ground",
		Points = { V3(214, 48, 222), V3(222, 55, 150), V3(248, 62, 60), V3(300, 70, -36) },
	},
	-- Forest trails
	{
		Id = "GladeTrail",
		Width = 9,
		Material = "Ground",
		Points = { V3(-960, 46, -130), V3(-990, 50, -210), V3(-972, 54, -286), V3(-1010, 58, -340) },
	},
	{
		Id = "ShrineDawnTrail",
		Width = 6,
		Material = "Ground",
		Points = { V3(-900, 46, -84), V3(-830, 49, -140), V3(-745, 54, -196) },
	},
	{
		Id = "ShrineDuskTrail",
		Width = 6,
		Material = "Ground",
		Points = { V3(-960, 46, -130), V3(-1030, 48, -60), V3(-1076, 54, 30), V3(-1100, 60, 106) },
	},
	{
		Id = "ShrineStarsTrail",
		Width = 6,
		Material = "Ground",
		Points = { V3(-990, 50, -210), V3(-1066, 60, -224), V3(-1150, 74, -220) },
	},
	-- Void trails
	{
		Id = "CityTrail",
		Width = 9,
		Material = "Slate",
		Points = { V3(836, 58, 20), V3(800, 57, -90), V3(790, 56, -190), V3(790, 56, -250) },
	},
	{
		Id = "MawTrail",
		Width = 10,
		Material = "Slate",
		Points = { V3(960, 62, -110), V3(1010, 59, -196), V3(1046, 53, -276), V3(1070, 50, -330) },
	},
	{
		Id = "RiftTrail",
		Width = 8,
		Material = "Slate",
		Points = { V3(960, 62, -110), V3(1000, 58, -20), V3(1026, 54, 80), V3(1030, 54, 130) },
	},
} :: { { Id: string, Width: number, Material: string, Points: { Vector3 } } }

-- Rivers and lakes. Y is the water surface; Depth is how far the bed sits below it.
WorldLayout.Rivers = {
	{
		Id = "Sorrow",
		Width = 40,
		Bank = 34,
		Depth = 13,
		Points = {
			V3(-640, 8, 300),
			V3(-500, 8, 288),
			V3(-360, 8, 300),
			V3(-200, 8, 288),
			V3(0, 8, 292),
			V3(180, 8, 300),
			V3(330, 8, 326),
			V3(480, 8, 318),
			V3(660, 8, 300),
		},
	},
	{
		Id = "Starwater",
		Width = 20,
		Bank = 22,
		Depth = 7,
		Points = { V3(-1186, 40, 0), V3(-1110, 38, -14), V3(-1020, 36, 16), V3(-930, 34, 40), V3(-860, 34, 60) },
	},
}

WorldLayout.Lakes = {
	{ Id = "Moonwell", X = -838, Z = 82, R = 62, Bank = 34, Level = 34, Depth = 14 },
	{ Id = "VeilPool", X = -1186, Z = 2, R = 22, Bank = 12, Level = 40, Depth = 7 },
}

-- Mountain walls between regions; Gaps are the passes the roads use.
WorldLayout.Ridges = {
	{
		Width = 118,
		Height = 210,
		Points = { V3(-540, 0, 1000), V3(-600, 0, 640), V3(-560, 0, 380), V3(-566, 0, 170), V3(-540, 0, -60), V3(-470, 0, -300), V3(-380, 0, -520) },
		Gaps = { { X = -560, Z = 176, R = 46 } },
	},
	{
		Width = 118,
		Height = 210,
		Points = { V3(540, 0, 1000), V3(610, 0, 640), V3(570, 0, 380), V3(568, 0, 160), V3(540, 0, -60), V3(470, 0, -300), V3(380, 0, -520) },
		Gaps = { { X = 566, Z = 160, R = 46 } },
	},
	-- Low spurs that break sight lines and frame the central valley
	{
		Width = 86,
		Height = 74,
		Points = { V3(-210, 0, 760), V3(-330, 0, 640), V3(-440, 0, 560) },
		Gaps = {},
	},
	{
		Width = 80,
		Height = 70,
		Points = { V3(290, 0, 800), V3(380, 0, 700), V3(470, 0, 540) },
		Gaps = {},
	},
}

--------------------------------------------------------------------------------
-- FLOATING ISLANDS (Sky Kingdom)  x, y(top), z, radius, depth
--------------------------------------------------------------------------------
WorldLayout.Islands = {
	{ Id = "Landing", Position = V3(0, 520, -690), R = 74, Depth = 74 },
	{ Id = "Causeway", Position = V3(-10, 536, -812), R = 34, Depth = 40 },
	{ Id = "Garden", Position = V3(-168, 552, -770), R = 58, Depth = 58 },
	{ Id = "WestBell", Position = V3(-290, 584, -880), R = 40, Depth = 46 },
	{ Id = "Archive", Position = V3(176, 560, -764), R = 60, Depth = 62 },
	{ Id = "EastBell", Position = V3(300, 598, -876), R = 40, Depth = 48 },
	{ Id = "Ascent", Position = V3(0, 574, -916), R = 44, Depth = 52 },
	{ Id = "HighBell", Position = V3(-120, 640, -1000), R = 34, Depth = 44 },
	{ Id = "Temple", Position = V3(20, 612, -1070), R = 104, Depth = 96 },
	{ Id = "Secret", Position = V3(222, 660, -1030), R = 26, Depth = 34 },
	-- Decorative / stepping stones
	{ Id = "StepA", Position = V3(-86, 536, -736), R = 14, Depth = 18 },
	{ Id = "StepB", Position = V3(-232, 570, -826), R = 15, Depth = 20 },
	{ Id = "StepC", Position = V3(98, 542, -728), R = 14, Depth = 18 },
	{ Id = "StepD", Position = V3(244, 582, -822), R = 15, Depth = 20 },
	{ Id = "StepE", Position = V3(-60, 606, -958), R = 13, Depth = 18 },
	{ Id = "StepF", Position = V3(130, 632, -1010), R = 13, Depth = 16 },
	{ Id = "StepG", Position = V3(4, 592, -980), R = 13, Depth = 18 },
}

-- Rising air: carries gliding players up. Radius, bottom, top.
WorldLayout.Updrafts = {
	{ Id = "Windspire", Position = V3(0, 140, -540), Radius = 20, Top = 590 },
	{ Id = "ToGarden", Position = V3(-90, 500, -770), Radius = 13, Top = 590 },
	{ Id = "ToArchive", Position = V3(94, 500, -790), Radius = 13, Top = 600 },
	{ Id = "ToTemple", Position = V3(46, 556, -986), Radius = 14, Top = 668 },
	{ Id = "ToSecret", Position = V3(180, 590, -996), Radius = 11, Top = 706 },
	{ Id = "DescentLift", Position = V3(330, -300, 160), Radius = 15, Top = 92 },
}

--------------------------------------------------------------------------------
-- UNDERGROUND (Forgotten Depths). Caverns are blobs with a floor height and headroom.
--------------------------------------------------------------------------------
WorldLayout.Depths = {
	MinX = -200,
	MaxX = 660,
	MinZ = -480,
	MaxZ = 300,
	Bottom = -420,
	Top = -172,
	Caverns = {
		{ Id = "Arrival", X = 330, Z = 160, R = 84, Floor = -300, Height = 78 },
		{ Id = "Threshold", X = 306, Z = 44, R = 62, Floor = -308, Height = 62 },
		{ Id = "BlackMirror", X = 420, Z = -90, R = 128, Floor = -330, Height = 122 },
		{ Id = "Undermere", X = 170, Z = -70, R = 116, Floor = -322, Height = 128 },
		{ Id = "CrystalHall", X = 520, Z = -270, R = 92, Floor = -318, Height = 104 },
		{ Id = "Foundry", X = 10, Z = -190, R = 82, Floor = -314, Height = 88 },
		{ Id = "Anvil", X = 210, Z = -330, R = 108, Floor = -338, Height = 128 },
		{ Id = "HiddenVault", X = -110, Z = -330, R = 44, Floor = -306, Height = 46 },
	},
	Tunnels = {
		{ A = "Arrival", B = "Threshold", R = 30, Height = 40 },
		{ A = "Threshold", B = "BlackMirror", R = 30, Height = 42 },
		{ A = "Threshold", B = "Undermere", R = 32, Height = 44 },
		{ A = "Undermere", B = "BlackMirror", R = 32, Height = 46 },
		{ A = "BlackMirror", B = "CrystalHall", R = 30, Height = 42 },
		{ A = "Undermere", B = "Foundry", R = 28, Height = 38 },
		{ A = "Undermere", B = "Anvil", R = 34, Height = 48 },
		{ A = "CrystalHall", B = "Anvil", R = 28, Height = 38 },
		{ A = "Foundry", B = "HiddenVault", R = 13, Height = 17 },
	},
	Lake = { X = 440, Z = -96, R = 74, Level = -334, Depth = 12 },
}

WorldLayout.Descent = { X = 330, Z = 160, InnerRadius = 46, OuterRadius = 70, TopY = 52, BottomY = -300 }

--------------------------------------------------------------------------------
-- WAYSTONES (rest, flask refill, fast travel)
--------------------------------------------------------------------------------
WorldLayout.Waystones = {
	{ Id = "FirstLight", Name = "Shrine of First Light", Region = "FallenKingdom", Position = V3(-20, 118, 892), Default = true },
	{ Id = "Ashgate", Name = "Ashgate Square", Region = "FallenKingdom", Position = V3(26, 34, 440) },
	{ Id = "Gatehouse", Name = "Hollowmoor Gatehouse", Region = "FallenKingdom", Position = V3(30, 64, 134) },
	{ Id = "DescentRim", Name = "The Descent", Region = "FallenKingdom", Position = V3(268, 52, 208) },
	{ Id = "Windspire", Name = "Windspire", Region = "FallenKingdom", Position = V3(22, 140, -492) },
	{ Id = "Moongate", Name = "Moongate", Region = "CelestialForest", Position = V3(-706, 56, 140) },
	{ Id = "Elderlight", Name = "Roots of Elderlight", Region = "CelestialForest", Position = V3(-926, 46, -96) },
	{ Id = "TornRoad", Name = "The Torn Road", Region = "VoidLands", Position = V3(706, 62, 142) },
	{ Id = "Obelisk", Name = "Obelisk of Unmaking", Region = "VoidLands", Position = V3(926, 62, -74) },
	{ Id = "SkyLanding", Name = "Aetherion Landing", Region = "SkyKingdom", Position = V3(24, 520, -676) },
	{ Id = "SkyTemple", Name = "Temple Ascent", Region = "SkyKingdom", Position = V3(18, 574, -904) },
	{ Id = "DepthsArrival", Name = "Bottom of the Descent", Region = "ForgottenDepths", Position = V3(296, -300, 118) },
	{ Id = "Undermere", Name = "Undermere", Region = "ForgottenDepths", Position = V3(196, -322, -36) },
}

-- Where a new character opens their eyes: behind the torii, facing the valley.
WorldLayout.Start = { Position = V3(0, 118, 899), Facing = V3(0, 0, -1) }

-- What the title screen looks at: the valley from the edge of the shrine, the sun above the keep.
WorldLayout.Overture = { Eye = V3(30, 138, 846), Target = V3(-176, 146, 300), Fov = 52 }

--------------------------------------------------------------------------------
-- LANDMARKS (discovery banners, map labels, exploration quests)
--------------------------------------------------------------------------------
WorldLayout.Landmarks = {
	{ Id = "FirstLight", Name = "Shrine of First Light", Region = "FallenKingdom", Position = V3(0, 118, 884), Radius = 46 },
	{ Id = "Ashgate", Name = "Ashgate", Region = "FallenKingdom", Position = V3(0, 34, 470), Radius = 96 },
	{ Id = "Graveyard", Name = "Weeping Yard", Region = "FallenKingdom", Position = V3(-236, 41, 436), Radius = 54 },
	{ Id = "Farmstead", Name = "Barrow Farm", Region = "FallenKingdom", Position = V3(236, 40, 560), Radius = 50 },
	{ Id = "BridgeOfSighs", Name = "Bridge of Sighs", Region = "FallenKingdom", Position = V3(0, 42, 292), Radius = 44 },
	{ Id = "Keep", Name = "Hollowmoor Keep", Region = "FallenKingdom", Position = V3(0, 64, 90), Radius = 70 },
	{ Id = "Watchtower", Name = "Mourner's Watch", Region = "FallenKingdom", Position = V3(-330, 66, 40), Radius = 38 },
	{ Id = "OldBarracks", Name = "The Old Barracks", Region = "FallenKingdom", Position = V3(300, 70, -40), Radius = 42 },
	{ Id = "Descent", Name = "The Descent", Region = "FallenKingdom", Position = V3(330, 52, 160), Radius = 76 },
	{ Id = "Windspire", Name = "Windspire", Region = "FallenKingdom", Position = V3(0, 140, -500), Radius = 50 },
	{ Id = "Elderlight", Name = "Elderlight", Region = "CelestialForest", Position = V3(-960, 46, -130), Radius = 74 },
	{ Id = "Moonwell", Name = "The Moonwell", Region = "CelestialForest", Position = V3(-838, 34, 82), Radius = 84 },
	{ Id = "StarfallGlade", Name = "Starfall Glade", Region = "CelestialForest", Position = V3(-1010, 58, -372), Radius = 78 },
	{ Id = "Starfall", Name = "Veil of Stars", Region = "CelestialForest", Position = V3(-1170, 44, 4), Radius = 44 },
	{ Id = "Obelisk", Name = "Obelisk of Unmaking", Region = "VoidLands", Position = V3(960, 62, -110), Radius = 66 },
	{ Id = "ShatteredCity", Name = "The Shattered City", Region = "VoidLands", Position = V3(790, 56, -250), Radius = 72 },
	{ Id = "RiftField", Name = "Field of Rifts", Region = "VoidLands", Position = V3(1030, 54, 130), Radius = 62 },
	{ Id = "Maw", Name = "The Maw", Region = "VoidLands", Position = V3(1070, 50, -372), Radius = 82 },
	{ Id = "SkyLanding", Name = "Aetherion Landing", Region = "SkyKingdom", Position = V3(0, 520, -690), Radius = 70 },
	{ Id = "SkyGarden", Name = "The Hanging Garden", Region = "SkyKingdom", Position = V3(-168, 552, -770), Radius = 56 },
	{ Id = "SkyArchive", Name = "The Open Archive", Region = "SkyKingdom", Position = V3(176, 560, -764), Radius = 58 },
	{ Id = "SkyTemple", Name = "Temple of the Broken Wing", Region = "SkyKingdom", Position = V3(20, 612, -1070), Radius = 96 },
	{ Id = "Undermere", Name = "Undermere", Region = "ForgottenDepths", Position = V3(170, -322, -70), Radius = 104 },
	{ Id = "BlackMirror", Name = "The Black Mirror", Region = "ForgottenDepths", Position = V3(420, -330, -90), Radius = 110 },
	{ Id = "CrystalHall", Name = "The Singing Hall", Region = "ForgottenDepths", Position = V3(520, -318, -270), Radius = 84 },
	{ Id = "Foundry", Name = "The Cold Foundry", Region = "ForgottenDepths", Position = V3(10, -314, -190), Radius = 72 },
	-- Secrets: not drawn on the map until found
	{ Id = "HollowRoot", Name = "The Hollow Root", Region = "CelestialForest", Position = V3(-1240, 46, 4), Radius = 20, Secret = true },
	{ Id = "HiddenVault", Name = "The Uncounted Vault", Region = "ForgottenDepths", Position = V3(-110, -306, -330), Radius = 40, Secret = true },
	{ Id = "SecretIsle", Name = "Isle of the First Feather", Region = "SkyKingdom", Position = V3(222, 660, -1030), Radius = 26, Secret = true },
	{ Id = "Undercroft", Name = "The Drowned Undercroft", Region = "FallenKingdom", Position = V3(-86, 14, 262), Radius = 22, Secret = true },
}

--------------------------------------------------------------------------------
-- PLANS: outlines of what was built, drawn on the map. Only for the eye; the buildings
-- themselves are made in WorldService/Regions.
--	Wall  { x, z, x, z, ... }	Ring { x, z, radius }	House { x, z, width, depth, degrees }
--------------------------------------------------------------------------------
WorldLayout.Plans = {
	{ Region = "FallenKingdom", Kind = "Bridge", Width = 15, Points = { 0, 354, 0, 229 } },
	-- Hollowmoor Keep
	{ Region = "FallenKingdom", Kind = "Wall", Width = 8, Points = { -25, 150, -125, 150, -125, -105, 125, -105, 125, 150, 25, 150 } },
	{ Region = "FallenKingdom", Kind = "Wall", Width = 4, Points = { -12, 22, -48, 22, -48, -84, 48, -84, 48, 22, 12, 22 } },
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 0, -34, 26 } },
	-- Ashgate
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 0, 468, 9 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -44, 486, 26, 22, 0 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 44, 452, 20, 20, 0 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -43, 450, 18, 17, 0 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 47, 487, 20, 22, 0 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -58, 520, 20, 22, 48 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 58, 524, 18, 24, -46 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -78, 470, 20, 20, 90 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 80, 486, 22, 20, 80 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -72, 430, 18, 22, 118 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 74, 432, 20, 24, -116 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -30, 540, 16, 18, 22 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 32, 546, 18, 18, -22 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -38, 404, 18, 20, 149 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 40, 404, 16, 20, -148 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { -88, 522, 17, 42, 0 } },
	-- Around the valley
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 0, 884, 30 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 218, 538, 20, 26, -40 } },
	{ Region = "FallenKingdom", Kind = "Wall", Width = 3, Points = { -270, 404, -270, 470, -200, 470, -200, 404, -270, 404 } },
	{ Region = "FallenKingdom", Kind = "Ring", Points = { -330, 40, 13 } },
	{ Region = "FallenKingdom", Kind = "House", Points = { 300, -50, 44, 26, 0 } },
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 330, 160, 66 } },
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 330, 160, 46 } },
	{ Region = "FallenKingdom", Kind = "Ring", Points = { 0, -540, 34 } },
	-- Celestial Forest
	{ Region = "CelestialForest", Kind = "Ring", Points = { -960, -130, 62 } },
	{ Region = "CelestialForest", Kind = "Ring", Points = { -960, -130, 22 } },
	{ Region = "CelestialForest", Kind = "Ring", Points = { -1010, -378, 66 } },
	{ Region = "CelestialForest", Kind = "Ring", Points = { -634, 165, 12 } },
	-- Void Lands
	{ Region = "VoidLands", Kind = "Wall", Width = 4, Points = { 960, -144, 984, -110, 960, -76, 936, -110, 960, -144 } },
	{ Region = "VoidLands", Kind = "House", Points = { 760, -270, 34, 30, 20 } },
	{ Region = "VoidLands", Kind = "House", Points = { 806, -226, 28, 40, -14 } },
	{ Region = "VoidLands", Kind = "House", Points = { 824, -282, 30, 26, 38 } },
	{ Region = "VoidLands", Kind = "House", Points = { 776, -206, 24, 24, 8 } },
	{ Region = "VoidLands", Kind = "Ring", Points = { 1070, -384, 72 } },
	{ Region = "VoidLands", Kind = "Ring", Points = { 1070, -384, 50 } },
}

--------------------------------------------------------------------------------
-- BOSS ARENAS
--------------------------------------------------------------------------------
-- Rocks overgrown with vines: climb them for the view and what lies on top. Yaw 0 puts the
-- vines on the north side. WorldContent.Chests holds the chest of each.
WorldLayout.Lookouts = {
	{ Id = "LedgeRock", Region = "FallenKingdom", X = 242, Z = 370, Height = 30, Yaw = 90, Rock = "Rock", Leaf = "LeafSakura", Glow = "LeafGlow" },
	{ Id = "MoorRock", Region = "FallenKingdom", X = -278, Z = 218, Height = 26, Yaw = 200, Rock = "Rock", Leaf = "LeafSakura", Glow = "LeafGlow" },
	{ Id = "MoonPathRock", Region = "CelestialForest", X = -746, Z = 118, Height = 36, Yaw = 180, Rock = "RockMoss", Leaf = "LeafTeal", Glow = "LeafGlow" },
	{ Id = "StarRock", Region = "CelestialForest", X = -1070, Z = -198, Height = 32, Yaw = 270, Rock = "RockMoss", Leaf = "LeafViolet", Glow = "LeafGlowViolet" },
	{ Id = "RiftRock", Region = "VoidLands", X = 926, Z = 70, Height = 38, Yaw = 270, Rock = "VoidTrim", Leaf = "LeafViolet", Glow = "VoidGlowPink" },
	{ Id = "MirrorRock", Region = "ForgottenDepths", X = 384, Z = 8, Height = 30, Yaw = 180, Rock = "DeepStone", Leaf = "LeafTeal", Glow = "LeafGlow", Cavern = true },
}

WorldLayout.Arenas = {
	Aldric = { Center = V3(0, 76, -34), Radius = 50, Gate = V3(0, 76, 18), GateWidth = 24, GateHeight = 22, ExitFacing = V3(0, 0, 1) },
	Cernwyn = { Center = V3(-1010, 58, -378), Radius = 66, Gate = V3(-1010, 58, -306), GateWidth = 26, GateHeight = 22, ExitFacing = V3(0, 0, 1) },
	Gorrath = { Center = V3(210, -338, -340), Radius = 80, Gate = V3(190, -334, -248), GateWidth = 34, GateHeight = 26, ExitFacing = V3(0, 0, 1) },
	Seraphine = { Center = V3(20, 612, -1080), Radius = 72, Gate = V3(16, 612, -996), GateWidth = 24, GateHeight = 24, ExitFacing = V3(0, 0, 1) },
	Nhal = { Center = V3(1070, 50, -384), Radius = 72, Gate = V3(1060, 51, -300), GateWidth = 28, GateHeight = 24, ExitFacing = V3(0, 0, 1) },
}

-- Which region a world position belongs to.
function WorldLayout.regionAt(position: Vector3): string
	if position.Y < -110 then
		return "ForgottenDepths"
	elseif position.Y > 400 and position.Z < -480 then
		return "SkyKingdom"
	elseif position.X < -586 then
		return "CelestialForest"
	elseif position.X > 590 then
		return "VoidLands"
	end
	return "FallenKingdom"
end

return WorldLayout
