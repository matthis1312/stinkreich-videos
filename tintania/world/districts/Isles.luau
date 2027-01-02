--!nonstrict
-- Starlight Isles: islands in the sky, wind you can see, and a house for looking at stars.
local roblox = require("@lune/roblox")
local Common = require("../lib/Common")
local Houses = require("../kits/Houses")
local Isles = require("../kits/Isles")
local Stage = require("../lib/Stage")
local Toys = require("../kits/Toys")

local Color3, Vector3 = roblox.Color3, roblox.Vector3
local rgb, V = Color3.fromRGB, Vector3.new

return function(world)
	local GRASS = { rgb(104, 86, 196), rgb(148, 128, 236), rgb(206, 190, 255) }
	local stage = Stage.new("Isles", 71, rgb(160, 138, 242))
	local land = stage.Land
	local OBSERVATORY = { 8, -424 }
	local STRATA = { rgb(150, 128, 232), rgb(122, 104, 208), rgb(96, 84, 178), rgb(74, 68, 150), rgb(56, 54, 122) }

	local function isle(top, discs, height, levels)
		land:root(top - 1.5, discs, STRATA, height)
		land:sheet(top, discs, rgb(196, 180, 255))
		if levels then
			land:hill(top, levels.Discs, levels.Count, 5, rgb(208, 194, 255), rgb(232, 222, 255))
		end
	end
	isle(60, { { 8, -204, 30 }, { -10, -214, 20 } }, 26)
	isle(68, { { -66, -240, 28 } }, 24)
	isle(70, { { 70, -248, 28 }, { 84, -240, 16 } }, 24)
	isle(78, { { 0, -308, 42 }, { -28, -298, 26 }, { 28, -322, 28 } }, 38, { Discs = { { 0, -310, 26 } }, Count = 2 })
	isle(84, { { -102, -322, 27 } }, 24)
	isle(88, { { 104, -336, 28 } }, 26)
	isle(100, { { OBSERVATORY[1], OBSERVATORY[2], 40 }, { -22, -410, 24 } }, 40)
	isle(106, { { -84, -410, 18 } }, 18)
	local PATH = rgb(238, 230, 255)
	stage:road({ { 8, -186 }, { 4, -222 } }, 7, PATH, 60)
	stage:road({ { 6, -392 }, { OBSERVATORY[1], OBSERVATORY[2] + 18 } }, 7, PATH, 100)

	stage:arrival(8, -192, { 0, -308 })

	stage:put("Observatory", OBSERVATORY[1], OBSERVATORY[2], { In = "Buildings", Hue = "Violet", Need = 5, Foot = 17.5, Face = { 4, -380 }, Patch = false, Attributes = { Landmark = true } }, Isles.observatory)

	Common.spring(stage, "Blue", -6, -216, { 4, -200 })
	Common.spring(stage, "Red", -74, -248, { -60, -232 })
	Common.spring(stage, "Yellow", 24, -326, { 0, -300 })
	Common.villager(stage, "Orbit", "Violet", -12, -284, { -40, -260 })

	-- Clouds as stepping stones: cotton needs no paint
	for _, cloud in {
		{ -28, 62.5, -224, 6 }, { -40, 65.5, -231, 5 }, { 36, 63, -226, 6 }, { 46, 66.5, -236, 5 }, { -46, 71, -268, 6 }, { -38, 74.5, -278, 5 }, { 52, 73, -276, 6 }, { 40, 76, -290, 5.5 },
		{ -62, 80, -312, 6 }, { -70, 82.5, -318, 5 }, { 62, 81.5, -330, 6 }, { 72, 85, -334, 5 }, { -54, 103.5, -412, 6 }, { -62, 105, -411, 5 },
	} do
		stage:put("Cloud", cloud[1], cloud[3], { Y = cloud[2], Tone = "Cloud", Foot = 0, Yaw = cloud[1] * 11 }, function(pen, rng)
			Isles.cloudpad(pen, rng, cloud[4])
		end)
	end

	-- Where a step is too far, things fall more slowly
	for _, moon in { { 4, -340, 30 }, { -92, -338, 24 }, { 60, -230, 24 } } do
		stage:put("MoonLamp", moon[1], moon[2], { In = "InteractiveObjects", Hue = "Violet", Need = 2, Fn = "Float", Foot = 2.6, Patch = false }, function(pen, rng)
			Toys.moonlamp(pen, rng, moon[3])
		end)
	end
	-- And where it is much too far. The last one throws you over the roof of the observatory.
	for _, drum in {
		{ -50, -252, 3.6, Goal = V(-34, 79.5, -292) },
		{ 96, -354, 3.8, Goal = V(26, 101.5, -402) },
		{ -104, -338, 3.6, Goal = V(-84, 107.5, -402) },
		{ 36, -414, 3.8, Height = 46 },
	} do
		stage:put("Drum", drum[1], drum[2], { In = "InteractiveObjects", Hue = "Yellow", Need = 1, Fn = "Bounce", Foot = drum[3] + 0.4, Patch = false, Attributes = { Goal = drum.Goal, Height = drum.Height } }, function(pen, rng)
			Toys.drum(pen, rng, drum[3])
		end)
	end

	for _, swirl in { { 24, -214, "Blue", 1.3 }, { -56, -228, "Yellow", 1.1 }, { 20, -296, "Violet", 1.5 }, { -118, -326, "Blue", 1.4 }, { 118, -322, "Yellow", 1.4 }, { -84, -418, "Blue", 1.3 } } do
		stage:put("Swirl", swirl[1], swirl[2], { Hue = swirl[3], Choices = "Blue,Yellow,Violet", Need = 2, Foot = 2, Face = { 0, -270 } }, function(pen, rng)
			Isles.swirl(pen, rng, swirl[4])
		end)
	end
	for _, lamp in { { 20, -190, 8 }, { -4, -190, 8 }, { -84, -230, 9 }, { 84, -262, 9 }, { -20, -310, 10 }, { 92, -326, 9 }, { -22, -392, 9 }, { 32, -396, 9 } } do
		stage:put("StarLamp", lamp[1], lamp[2], { Hue = "Yellow", Choices = "Yellow,Orange", Fn = "Glow", Foot = 1.4, Face = { 0, -250 }, Patch = 3.4 }, function(pen, rng)
			Isles.starlamp(pen, rng, lamp[3])
		end)
	end
	for _, planet in { { 78, -240, "Orange", 1.3 }, { -40, -302, "Red", 1.2 }, { 112, -346, "Green", 1.4 } } do
		stage:put("Planet", planet[1], planet[2], { Hue = planet[3], Choices = "Orange,Red,Green,Blue", Need = 2, Foot = 2, Patch = 5 }, function(pen, rng)
			Isles.planet(pen, rng, planet[4])
		end)
	end
	for _, tree in { { -18, -222, "Violet", 1.1 }, { 88, -240, "Blue", 1.2 }, { 38, -334, "Green", 1.5 }, { -112, -310, "Violet", 1.4 }, { -32, -422, "Blue", 1.5 }, { 30, -446, "Violet", 1.4 } } do
		stage:put("SpiralTree", tree[1], tree[2], { Hue = tree[3], Choices = "Violet,Blue,Green,Red", Need = 2, Foot = 3 * tree[4], Patch = 4 * tree[4] }, function(pen, rng)
			Isles.spiraltree(pen, rng, tree[4])
		end)
	end
	stage:put("Telescope", 24, -204, { In = "InteractiveObjects", Hue = "Violet", Choices = "Violet,Blue", Foot = 2.6, Face = { 0, 0 }, Patch = false }, Isles.telescope)
	stage:put("Telescope", -10, -396, { In = "InteractiveObjects", Hue = "Blue", Choices = "Violet,Blue", Foot = 2.6, Face = { 0, 0 }, Patch = false }, Isles.telescope)
	for _, books in { { -66, -226, "Red" }, { -12, -328, "Green" }, { 92, -344, "Orange" } } do
		stage:put("Books", books[1], books[2], { Hue = books[3], Choices = "Red,Green,Orange,Blue", Foot = 3, Patch = false }, function(pen, rng)
			Isles.books(pen, rng, 5)
		end)
	end
	for _, chime in { { 62, -254, "Blue" }, { -90, -314, "Green" } } do
		stage:put("Chimes", chime[1], chime[2], { In = "InteractiveObjects", Hue = chime[3], Choices = "Blue,Green,Violet", Foot = 2.8, Patch = 4 }, Isles.chimes)
	end
	Common.animal(stage, "butterfly", "Violet", -20, -296, 1.2, 20, { Choices = "Violet,Blue,Red" })
	Common.animal(stage, "butterfly", "Red", 74, -254, 1.1, 14, { Choices = "Violet,Blue,Red" })
	Common.hedges(stage, { { -30, -286, 40, 1 }, { 40, -310, 200, 1 }, { -80, -256, 100, 0.9 }, { 116, -350, 10, 0.9 }, { 44, -420, 90, 1.1 } }, GRASS)

	stage:sketch(-84, 4, -404)
	stage:sketch(112, 4, -328)
	stage:sketch(OBSERVATORY[1], 34.5, OBSERVATORY[2])
	stage:sketch(-66, 18, -252)
	stage:puddle(-78, -238, 3)
	stage:puddle(0, -322, 3.2)
	stage:puddle(-20, -436, 3)
	for _, place in { { 4, -208, 30, 8 }, { -66, -240, 26, 7 }, { 72, -248, 26, 7 }, { 0, -308, 44, 12 }, { -102, -322, 24, 6 }, { 104, -336, 24, 6 }, { 0, -418, 40, 9 } } do
		Common.fill(world, stage, "grass", { place[1], place[2] }, place[3], place[4], GRASS, 0.9)
	end
	return stage
end
