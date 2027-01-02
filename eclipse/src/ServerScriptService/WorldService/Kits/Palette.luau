--!strict
-- Surface styles for every architecture kit. Changing a colour here re-skins a region.
local PartKit = require(game:GetService("ReplicatedStorage").Modules.PartKit)

local S = PartKit.style
local M = Enum.Material

local DECOR = { Collide = false }
local GLOW = { Collide = false, Shadow = false }

return {
	-- Fallen Kingdom: cold violet-grey masonry, slate-blue roofs, tarnished gold
	KeepStone = S(M.Brick, 122, 118, 138),
	KeepDark = S(M.Slate, 78, 76, 96),
	KeepTrim = S(M.Limestone, 154, 150, 172),
	KeepFloor = S(M.Slate, 96, 94, 114),
	KeepPaving = S(M.Cobblestone, 104, 101, 118),
	KeepRoof = S(M.RoofShingles, 62, 72, 116),
	KeepRoofDark = S(M.RoofShingles, 48, 50, 82),
	Iron = S(M.Metal, 58, 56, 68),
	Steel = S(M.Metal, 172, 174, 190),
	Rust = S(M.CorrodedMetal, 98, 74, 66),
	Gold = S(M.Metal, 196, 156, 86),
	GoldBright = S(M.Metal, 236, 196, 116),
	DarkVoid = S(M.SmoothPlastic, 16, 14, 24),
	WindowWarm = S(M.Neon, 255, 176, 92, GLOW),
	WindowMoon = S(M.Neon, 128, 146, 255, GLOW),
	WindowVoid = S(M.Neon, 190, 84, 255, GLOW),
	BannerCrimson = S(M.Fabric, 128, 34, 54, DECOR),
	BannerIndigo = S(M.Fabric, 58, 52, 128, DECOR),
	Marble = S(M.Marble, 188, 184, 206),
	MarbleDark = S(M.Marble, 58, 54, 78),

	-- Village
	Timber = S(M.Wood, 70, 54, 48),
	TimberDark = S(M.Wood, 46, 36, 36),
	Planks = S(M.WoodPlanks, 104, 82, 68),
	PlanksDark = S(M.WoodPlanks, 68, 54, 50),
	Plaster = S(M.Plaster, 176, 166, 160),
	PlasterCold = S(M.Plaster, 146, 144, 160),
	Thatch = S(M.Grass, 132, 110, 78),
	RoofSlate = S(M.RoofShingles, 74, 76, 104),
	RoofClay = S(M.ClayRoofTiles, 134, 78, 72),
	Foundation = S(M.Cobblestone, 98, 96, 108),
	Burnt = S(M.Wood, 28, 24, 28),
	Rope = S(M.Fabric, 150, 128, 96, DECOR),
	Canvas = S(M.Fabric, 154, 92, 84, DECOR),
	CanvasBlue = S(M.Fabric, 74, 88, 134, DECOR),
	Straw = S(M.Grass, 182, 152, 92),
	Paper = S(M.Neon, 255, 188, 112, GLOW),
	PaperRed = S(M.Neon, 255, 104, 74, GLOW),

	-- Shrines
	Vermilion = S(M.Wood, 186, 58, 50),
	VermilionDark = S(M.Wood, 122, 38, 42),
	ShrineBlack = S(M.Wood, 34, 30, 40),
	ShrineRoof = S(M.RoofShingles, 58, 74, 104),
	ShrineWall = S(M.Plaster, 206, 200, 206),
	ShrineStone = S(M.Granite, 134, 134, 152),
	ShrineMoss = S(M.Granite, 104, 124, 112),

	-- Nature
	Bark = S(M.Wood, 84, 70, 70),
	BarkDead = S(M.Wood, 62, 56, 66),
	BarkPale = S(M.Wood, 150, 156, 190),
	Pine = S(M.Grass, 56, 80, 76, DECOR),
	PineDark = S(M.Grass, 42, 62, 66, DECOR),
	LeafAutumn = S(M.Grass, 126, 74, 70, DECOR),
	LeafTeal = S(M.LeafyGrass, 78, 176, 170, DECOR),
	LeafViolet = S(M.LeafyGrass, 150, 116, 220, DECOR),
	LeafSakura = S(M.LeafyGrass, 238, 160, 206, DECOR),
	LeafGlow = S(M.Neon, 92, 236, 214, GLOW),
	LeafGlowViolet = S(M.Neon, 172, 124, 255, GLOW),
	Rock = S(M.Slate, 96, 96, 114),
	RockMoss = S(M.Slate, 88, 112, 106),
	RockVoid = S(M.Basalt, 58, 48, 78),
	RockSky = S(M.Limestone, 186, 186, 206),
	RockDepth = S(M.Slate, 66, 76, 102),
	Mushroom = S(M.SmoothPlastic, 150, 220, 232, DECOR),
	MushroomGlow = S(M.Neon, 110, 240, 226, GLOW),
	Water = S(M.Glass, 150, 200, 255, { Transparency = 0.45, Collide = false, Shadow = false }),

	-- Void Lands
	VoidStone = S(M.Basalt, 72, 60, 96),
	VoidStoneDark = S(M.Basalt, 44, 36, 62),
	VoidTrim = S(M.Slate, 104, 86, 138),
	VoidGlow = S(M.Neon, 176, 72, 255, GLOW),
	VoidGlowPink = S(M.Neon, 255, 84, 206, GLOW),
	VoidGlass = S(M.Glass, 120, 60, 200, { Transparency = 0.35, Reflectance = 0.1 }),
	VoidFlesh = S(M.Mud, 70, 40, 84),

	-- Sky Kingdom
	SkyMarble = S(M.Marble, 232, 230, 242),
	SkyMarbleBlue = S(M.Marble, 184, 198, 230),
	SkyPaving = S(M.Pavement, 206, 206, 222),
	SkyGold = S(M.Metal, 240, 202, 118, { Reflectance = 0.12 }),
	SkyGlass = S(M.Glass, 170, 210, 255, { Transparency = 0.45, Reflectance = 0.1 }),
	SkyRoof = S(M.ClayRoofTiles, 88, 122, 188),
	SkyGlow = S(M.Neon, 255, 224, 150, GLOW),
	SkyBanner = S(M.Fabric, 92, 128, 214, DECOR),

	-- Forgotten Depths
	DeepStone = S(M.Slate, 92, 98, 126),
	DeepStoneDark = S(M.Slate, 58, 62, 84),
	DeepTrim = S(M.Granite, 128, 132, 158),
	DeepBronze = S(M.CorrodedMetal, 134, 108, 78),
	DeepGlow = S(M.Neon, 86, 206, 255, GLOW),
	DeepGlowAmber = S(M.Neon, 255, 158, 74, GLOW),
	CrystalBlue = S(M.Glass, 104, 190, 255, { Transparency = 0.2, Reflectance = 0.08 }),
	CrystalViolet = S(M.Glass, 178, 122, 255, { Transparency = 0.2, Reflectance = 0.08 }),
	CrystalTeal = S(M.Glass, 96, 240, 214, { Transparency = 0.2, Reflectance = 0.08 }),
	Magma = S(M.Neon, 255, 104, 40, GLOW),
}
