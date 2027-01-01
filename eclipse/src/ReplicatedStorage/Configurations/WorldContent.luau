--!nonstrict
--[[
	WorldContent
	Everything placed in the world that is not scenery: people, enemy camps, chests, Echo
	Fragments, flames, bells and small things to examine.

	Y values are hints: the server drops every object onto the surface below them, so
	content survives changes to the terrain. tests/world checks that each one is reachable.
]]

local V3 = Vector3.new

local WorldContent = {}

WorldContent.ChestRespawn = 20 * 3600 -- seconds until a chest fills up again

--------------------------------------------------------------------------------
-- ENEMY CAMPS
--------------------------------------------------------------------------------
export type Camp = {
	Id: string,
	Position: Vector3,
	Radius: number,
	Level: number,
	Enemies: { { any } }, -- { enemy id, count }
	Respawn: number,
}

local function camp(id: string, x: number, y: number, z: number, radius: number, level: number, enemies: any, respawn: number?): Camp
	return { Id = id, Position = V3(x, y, z), Radius = radius, Level = level, Enemies = enemies, Respawn = respawn or 55 }
end

WorldContent.Camps = {
	-- Fallen Kingdom
	camp("DescentBend", 142, 84, 762, 14, 1, { { "HollowSoldier", 2 } }, 40),
	camp("DescentRuin", 64, 56, 672, 16, 1, { { "HollowSoldier", 3 } }, 40),
	camp("SouthGate", 22, 44, 618, 16, 2, { { "HollowSoldier", 2 }, { "HollowArcher", 1 } }),
	camp("FarmPack", 232, 40, 572, 26, 3, { { "CorruptedWolf", 4 } }),
	camp("WestArch", -170, 40, 640, 18, 2, { { "CorruptedWolf", 3 } }),
	camp("Yard", -238, 41, 440, 26, 4, { { "HollowSoldier", 3 }, { "ShadowCreature", 2 } }),
	camp("StoneRing", 330, 50, 470, 14, 5, { { "ShadowCreature", 3 } }),
	camp("NorthBank", -46, 44, 214, 18, 5, { { "HollowSoldier", 3 }, { "HollowArcher", 1 } }),
	camp("CastleRoad", 40, 54, 186, 14, 6, { { "HollowSoldier", 2 }, { "HollowArcher", 2 } }),
	camp("OldTower", -420, 50, 320, 20, 5, { { "CorruptedWolf", 4 } }),
	camp("Watch", -326, 66, 66, 18, 7, { { "HollowArcher", 2 }, { "ShadowCreature", 2 } }),
	camp("CourtWest", -50, 65, 112, 20, 7, { { "HollowSoldier", 3 }, { "HollowArcher", 1 }, { "FallenKnight", 1 } }, 80),
	camp("CourtEast", 54, 65, 106, 20, 8, { { "HollowSoldier", 2 }, { "HollowArcher", 2 }, { "FallenKnight", 1 } }, 80),
	camp("StairGuard", 0, 65, 76, 12, 9, { { "FallenKnight", 2 } }, 90),
	camp("Barracks", 300, 70, -30, 20, 9, { { "FallenKnight", 2 }, { "HollowSoldier", 2 }, { "HollowArcher", 1 } }, 80),
	camp("RimShades", 380, 54, 226, 18, 9, { { "ShadowCreature", 4 } }),
	camp("EastRuin", 210, 60, -190, 18, 10, { { "CorruptedWolf", 3 }, { "HollowArcher", 2 } }),
	camp("NorthPass", 20, 102, -330, 18, 10, { { "FallenKnight", 1 }, { "CorruptedWolf", 3 } }, 80),
	camp("SpireFoot", 26, 134, -452, 16, 11, { { "ForgottenMage", 2 }, { "HollowSoldier", 2 } }),
	-- Celestial Forest
	camp("Underbrush", -768, 56, 34, 18, 12, { { "Thornling", 5 } }),
	camp("MoonShore", -880, 44, 142, 18, 13, { { "ShadowCreature", 3 }, { "Thornling", 2 } }),
	camp("MoonfangDen", -820, 50, -330, 18, 14, { { "Moonfang", 5 } }),
	camp("DawnShrine", -752, 54, -178, 16, 14, { { "ForgottenMage", 2 }, { "Thornling", 3 } }),
	camp("DuskShrine", -1092, 58, 76, 16, 15, { { "MossGuardian", 1 }, { "Thornling", 3 } }, 80),
	camp("StarShrine", -1112, 66, -222, 16, 16, { { "MossGuardian", 1 }, { "ForgottenMage", 2 } }, 80),
	camp("SouthRing", -900, 60, 260, 18, 16, { { "MossGuardian", 2 } }, 90),
	camp("DeepWood", -1160, 60, 300, 20, 17, { { "Moonfang", 4 }, { "ForgottenMage", 1 } }),
	camp("GladePath", -980, 54, -262, 14, 17, { { "MossGuardian", 1 }, { "Moonfang", 3 } }, 80),
	camp("WestRing", -1240, 70, -330, 18, 18, { { "ShadowCreature", 4 }, { "ForgottenMage", 2 } }),
	camp("RoadShades", -870, 48, -40, 14, 13, { { "Thornling", 4 } }),
	-- Forgotten Depths
	camp("ArrivalCrawl", 372, -298, 176, 16, 20, { { "CrystalCrawler", 3 } }),
	camp("ThresholdWatch", 304, -306, 30, 16, 21, { { "DrownedSoldier", 3 }, { "DeepSentinel", 1 } }, 80),
	camp("MirrorShore", 366, -326, -160, 18, 23, { { "CrystalCrawler", 4 } }),
	camp("MirrorEast", 510, -326, -60, 16, 24, { { "ShadowCreature", 4 } }),
	camp("CityEdge", 96, -320, -132, 14, 22, { { "DrownedSoldier", 4 } }),
	camp("Choir", 520, -316, -262, 26, 25, { { "CrystalCrawler", 4 }, { "DeepSentinel", 1 } }, 80),
	camp("ColdHands", 14, -312, -166, 22, 26, { { "DeepSentinel", 2 }, { "DrownedSoldier", 3 } }, 90),
	camp("VaultKeepers", -104, -304, -312, 12, 28, { { "FallenKnight", 2 } }, 120),
	camp("AnvilRoad", 190, -330, -196, 14, 27, { { "DrownedSoldier", 3 }, { "ForgottenMage", 2 } }),
	-- Sky Kingdom
	camp("LandingWatch", -10, 521, -726, 14, 30, { { "SkySentinel", 3 } }),
	camp("CausewayWatch", -10, 537, -812, 11, 31, { { "SkySentinel", 2 } }),
	camp("GardenKeepers", -160, 553, -742, 16, 32, { { "SkyThorn", 5 }, { "SkySentinel", 1 } }),
	camp("Archivists", 190, 561, -736, 14, 33, { { "ArchiveEcho", 3 }, { "SkySentinel", 1 } }),
	camp("WestBellWatch", -286, 585, -862, 12, 34, { { "SkySentinel", 3 } }),
	camp("EastBellWatch", 296, 599, -860, 12, 35, { { "SkySentinel", 2 }, { "ArchiveEcho", 2 } }),
	camp("HighBellWatch", -116, 641, -984, 11, 37, { { "SkySentinel", 3 }, { "ArchiveEcho", 1 } }),
	camp("AscentWatch", 4, 575, -930, 12, 37, { { "SkySentinel", 4 } }),
	-- Void Lands
	camp("TornShades", 770, 64, 76, 18, 40, { { "Nightshade", 4 } }),
	camp("SouthernWreck", 880, 60, 260, 20, 42, { { "VoidBeast", 1 }, { "Nightshade", 2 } }, 80),
	camp("ObeliskPack", 990, 63, -80, 20, 43, { { "VoidBeast", 2 } }, 90),
	camp("RiftBrood", 1032, 55, 120, 24, 44, { { "VoidBeast", 1 }, { "Nightshade", 4 } }, 80),
	camp("CityKnights", 786, 57, -214, 18, 45, { { "UnmadeKnight", 2 }, { "VoidSeer", 2 } }, 80),
	camp("CityHeart", 800, 57, -284, 16, 46, { { "VoidBeast", 1 }, { "VoidSeer", 2 } }, 90),
	camp("EastWreck", 1200, 60, -40, 20, 47, { { "VoidBeast", 2 } }, 90),
	camp("MawRoad", 1030, 56, -240, 14, 48, { { "UnmadeKnight", 2 }, { "VoidSeer", 1 } }, 90),
} :: { Camp }

--------------------------------------------------------------------------------
-- CHESTS  { id, tier, position, yaw in degrees }
--------------------------------------------------------------------------------
WorldContent.Chests = {
	{ "FirstLight", "Wooden", V3(-17, 119, 918), 150 },
	{ "Chapel", "Iron", V3(-88, 35, 535), 0 },
	{ "Smithy", "Wooden", V3(63, 35, 500), 60 },
	{ "Windmill", "Wooden", V3(272, 41, 518), 200 },
	{ "Mausoleum", "Iron", V3(-216, 42, 396), 180 },
	{ "Undercroft", "Royal", V3(-86, 14, 243), 180 },
	{ "MournersWatch", "Iron", V3(-334, 128, 35), 30 },
	{ "Barracks", "Iron", V3(300, 71, -66), 180 },
	{ "CourtChapel", "Iron", V3(-106, 65, 74), 270 },
	{ "Armoury", "Wooden", V3(113, 65, 106), 90 },
	{ "Terrace", "Royal", V3(66, 78, 14), 90 },
	{ "WolfTower", "Wooden", V3(-408, 60, 332), 120 },
	{ "EastTower", "Iron", V3(223, 66, -180), 230 },
	{ "StoneRing", "Wooden", V3(330, 60, 474), 180 },
	{ "HighRing", "Iron", V3(150, 130, -380), 180 },
	{ "Windspire", "Wooden", V3(-22, 142, -520), 200 },
	{ "MoonCamp", "Wooden", V3(-719, 58, 172), 140 },
	{ "ElderRoots", "Iron", V3(-986, 48, -152), 220 },
	{ "MoonwellIsle", "Iron", V3(-846, 37, 78), 90 },
	{ "HollowRoot", "Royal", V3(-1252, 46, -7), 270 },
	{ "StarPagoda", "Iron", V3(-1171, 76, -227), 90 },
	{ "WestGate", "Wooden", V3(-1240, 84, -336), 180 },
	{ "SouthRing", "Iron", V3(-900, 66, 264), 180 },
	{ "VeilCrown", "Royal", V3(-1284, 160, 24), 0 },
	{ "GladeEdge", "Iron", V3(-1088, 64, -386), 90 },
	{ "VoidCamp", "Iron", V3(729, 64, 142), 90 },
	{ "Cathedral", "Royal", V3(748, 58, -286), 120 },
	{ "ObeliskShade", "Iron", V3(996, 64, -142), 210 },
	{ "RiftHeart", "Royal", V3(1036, 56, 138), 0 },
	{ "EastWreck", "Iron", V3(1210, 70, -28), 300 },
	{ "FarWreck", "Royal", V3(1222, 70, 290), 30 },
	{ "BehindTheMaw", "Eclipse", V3(1160, 80, -420), 90 },
	{ "SkyLanding", "Iron", V3(-34, 522, -716), 210 },
	{ "Rotunda", "Royal", V3(-168, 556, -776), 180 },
	{ "Archive", "Iron", V3(182, 564, -780), 160 },
	{ "WestBell", "Iron", V3(-304, 586, -892), 230 },
	{ "EastBell", "Iron", V3(314, 600, -888), 140 },
	{ "HighBell", "Royal", V3(-132, 642, -1012), 200 },
	{ "FirstFeather", "Eclipse", V3(224, 662, -1024), 20 },
	{ "TempleSide", "Royal", V3(104, 614, -1060), 90 },
	{ "ShaftFloor", "Iron", V3(372, -298, 206), 230 },
	{ "ColossusFoot", "Iron", V3(262, -304, 66), 310 },
	{ "CityLow", "Iron", V3(116, -318, -24), 300 },
	{ "CityHigh", "Royal", V3(236, -316, -124), 120 },
	{ "VotiveIsle", "Royal", V3(400, -329, -70), 60 },
	{ "SingingHall", "Royal", V3(556, -314, -304), 210 },
	{ "Foundry", "Iron", V3(-34, -310, -222), 40 },
	{ "VaultA", "Eclipse", V3(-112, -303, -342), 180 },
	{ "VaultB", "Royal", V3(-96, -303, -340), 200 },
	-- On top of the lookout rocks (WorldLayout.Lookouts)
	{ "LedgeRock", "Iron", V3(245, 82.9, 370), 90 },
	{ "MoorRock", "Iron", V3(-279, 54.9, 215), 200 },
	{ "MoonPathRock", "Iron", V3(-746, 91.9, 115), 180 },
	{ "StarRock", "Royal", V3(-1073, 66.1, -198), 270 },
	{ "RiftRock", "Royal", V3(923, 78, 70), 270 },
	{ "MirrorRock", "Royal", V3(384, -298.7, 5), 180 },
} :: { { any } }

--------------------------------------------------------------------------------
-- ECHO FRAGMENTS: 30 memories, six per region. Text in EchoConfig.
--------------------------------------------------------------------------------
WorldContent.Echoes = {
	{ "K1", V3(24, 119, 900) },
	{ "K2", V3(-62, 35, 446) },
	{ "K3", V3(-250, 42, 466) },
	{ "K4", V3(8, 42, 262) },
	{ "K5", V3(-110, 65, 118) },
	{ "K6", V3(320, 72, -58) },
	{ "F1", V3(-676, 62, 174) },
	{ "F2", V3(-938, 47, -170) },
	{ "F3", V3(-830, 37, 88) },
	{ "F4", V3(-1108, 62, 124) },
	{ "F5", V3(-1300, 160, -30) },
	{ "F6", V3(-1040, 420, 420) },
	{ "D1", V3(300, -298, 190) },
	{ "D2", V3(340, -304, 40) },
	{ "D3", V3(156, -320, -30) },
	{ "D4", V3(486, -324, -150) },
	{ "D5", V3(520, -314, -270) },
	{ "D6", V3(30, -310, -236) },
	{ "S1", V3(44, 522, -660) },
	{ "S2", V3(-204, 554, -790) },
	{ "S3", V3(206, 562, -790) },
	{ "S4", V3(-272, 586, -896) },
	{ "S5", V3(26, 576, -936) },
	{ "S6", V3(-60, 614, -1050) },
	{ "V1", V3(690, 64, 110) },
	{ "V2", V3(832, 58, -226) },
	{ "V3", V3(930, 64, -140) },
	{ "V4", V3(1062, 56, 152) },
	{ "V5", V3(1250, 70, -250) },
	{ "V6", V3(1120, 54, -330) },
} :: { { any } }

--------------------------------------------------------------------------------
-- FLAMES: braziers players kindle for quests and puzzles
--------------------------------------------------------------------------------
WorldContent.Flames = {
	{ Id = "SignalWest", Position = V3(-40, 35, 420), Label = "Signal Fire", Color = Color3.fromRGB(255, 160, 80) },
	{ Id = "SignalEast", Position = V3(52, 35, 414), Label = "Signal Fire", Color = Color3.fromRGB(255, 160, 80) },
	{ Id = "SignalSouth", Position = V3(-18, 36, 560), Label = "Signal Fire", Color = Color3.fromRGB(255, 160, 80) },
	-- The Four Lanterns: a riddle told by an Echo and by Old Tobin
	{ Id = "LanternGrave", Position = V3(-262, 42, 402), Label = "Unlit Lantern", Color = Color3.fromRGB(120, 170, 255) },
	{ Id = "LanternWatch", Position = V3(-322, 127, 46), Label = "Unlit Lantern", Color = Color3.fromRGB(120, 170, 255) },
	{ Id = "LanternFarm", Position = V3(204, 41, 596), Label = "Unlit Lantern", Color = Color3.fromRGB(120, 170, 255) },
	{ Id = "LanternRim", Position = V3(396, 53, 128), Label = "Unlit Lantern", Color = Color3.fromRGB(120, 170, 255) },
	{ Id = "ShrineDawn", Position = V3(-762, 56, -196), Label = "Shrine of Dawn", Color = Color3.fromRGB(255, 190, 140) },
	{ Id = "ShrineDusk", Position = V3(-1086, 62, 98), Label = "Shrine of Dusk", Color = Color3.fromRGB(206, 130, 255) },
	{ Id = "ShrineStars", Position = V3(-1136, 76, -208), Label = "Shrine of Stars", Color = Color3.fromRGB(150, 226, 255) },
	{ Id = "FoundryHeart", Position = V3(34, -312, -206), Label = "Foundry Heart", Color = Color3.fromRGB(255, 130, 60) },
} :: { any }

--------------------------------------------------------------------------------
-- THINGS TO EXAMINE  Quest = only visible to players who are on that quest
--------------------------------------------------------------------------------
WorldContent.Inspectables = {
	{ Id = "TobinLocket", Position = V3(222, 42, 532), Action = "Search", Label = "Scorched Floorboards", Quest = "WhatTheFireKept" },
	{ Id = "Gravecap1", Position = V3(-266, 42, 452), Action = "Gather", Label = "Gravecap", Quest = "BitterRoots" },
	{ Id = "Gravecap2", Position = V3(-206, 42, 462), Action = "Gather", Label = "Gravecap", Quest = "BitterRoots" },
	{ Id = "Gravecap3", Position = V3(-246, 42, 396), Action = "Gather", Label = "Gravecap", Quest = "BitterRoots" },
	{ Id = "Gravecap4", Position = V3(-176, 42, 440), Action = "Gather", Label = "Gravecap", Quest = "BitterRoots" },
	{ Id = "Gravecap5", Position = V3(-290, 46, 430), Action = "Gather", Label = "Gravecap", Quest = "BitterRoots" },
	{ Id = "Mourner1", Position = V3(-222, 42, 416), Action = "Read", Label = "Worn Inscription", Quest = "NamesInTheDark" },
	{ Id = "Mourner2", Position = V3(14, 42, 316), Action = "Read", Label = "Worn Inscription", Quest = "NamesInTheDark" },
	{ Id = "Mourner3", Position = V3(-104, 65, 92), Action = "Read", Label = "Worn Inscription", Quest = "NamesInTheDark" },
	{ Id = "Star1", Position = V3(-880, 60, -170), Action = "Take", Label = "Star Splinter", Quest = "ChildWhoCountedStars" },
	{ Id = "Star2", Position = V3(-1000, 52, 60), Action = "Take", Label = "Star Splinter", Quest = "ChildWhoCountedStars" },
	{ Id = "Star3", Position = V3(-780, 60, -100), Action = "Take", Label = "Star Splinter", Quest = "ChildWhoCountedStars" },
	{ Id = "Star4", Position = V3(-1060, 60, -140), Action = "Take", Label = "Star Splinter", Quest = "ChildWhoCountedStars" },
	{ Id = "Book1", Position = V3(-182, 554, -800), Action = "Recover", Label = "Overdue Book", Quest = "Overdue" },
	{ Id = "Book2", Position = V3(-6, 538, -826), Action = "Recover", Label = "Overdue Book", Quest = "Overdue" },
	{ Id = "Book3", Position = V3(312, 600, -862), Action = "Recover", Label = "Overdue Book", Quest = "Overdue" },
	{ Id = "Book4", Position = V3(-24, 576, -930), Action = "Recover", Label = "Overdue Book", Quest = "Overdue" },
	{ Id = "BellWest", Position = V3(-290, 587, -868), Action = "Ring", Label = "Bell of the West Wind", Quest = "CloserToTheSun" },
	{ Id = "BellEast", Position = V3(300, 601, -864), Action = "Ring", Label = "Bell of the East Wind", Quest = "CloserToTheSun" },
	{ Id = "BellHigh", Position = V3(-120, 643, -988), Action = "Ring", Label = "Bell of the High Wind", Quest = "CloserToTheSun" },
	{ Id = "RiftSouth", Position = V3(872, 60, 270), Action = "Seal", Label = "Weeping Rift", Quest = "TheUnmade" },
	{ Id = "RiftField", Position = V3(1020, 56, 100), Action = "Seal", Label = "Weeping Rift", Quest = "TheUnmade" },
	{ Id = "RiftCity", Position = V3(804, 58, -240), Action = "Seal", Label = "Weeping Rift", Quest = "TheUnmade" },
} :: { any }

--------------------------------------------------------------------------------
-- SAFE ZONES: no enemy enters, health and flasks recover
--------------------------------------------------------------------------------
WorldContent.SafeZones = {
	{ Position = V3(0, 118, 890), Radius = 58 },
	{ Position = V3(0, 34, 468), Radius = 92 },
	{ Position = V3(-702, 56, 152), Radius = 36 },
	{ Position = V3(-936, 46, -112), Radius = 26 },
	{ Position = V3(712, 62, 130), Radius = 34 },
	{ Position = V3(12, 520, -672), Radius = 28 },
	{ Position = V3(190, -322, -48), Radius = 34 },
} :: { any }

return WorldContent
