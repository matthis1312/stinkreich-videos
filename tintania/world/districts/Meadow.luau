--!nonstrict
-- Petal Meadows: hills of flowers taller than the player, and a mill that is a sunflower.
local roblox = require("@lune/roblox")
local Common = require("../lib/Common")
local Hills = require("../kits/Hills")
local Houses = require("../kits/Houses")
local Meadow = require("../kits/Meadow")
local Plants = require("../kits/Plants")
local Stage = require("../lib/Stage")
local Toys = require("../kits/Toys")

local Color3, Vector3 = roblox.Color3, roblox.Vector3
local rgb, V = Color3.fromRGB, Vector3.new

return function(world)
	local GREENS = { rgb(62, 150, 84), rgb(96, 186, 92), rgb(168, 224, 110) }
	local stage = Stage.new("Meadow", 23, rgb(112, 196, 92))
	local land = stage.Land
	local FLOWERS = "Red,Orange,Yellow,Blue,Violet"
	local MILL = { -318, 18 }

	local base = { { -290, 30, 84 }, { -226, 38, 60 }, { -340, 66, 66 }, { -334, -22, 66 }, { -268, -32, 58 }, { -286, 98, 48 } }
	land:sheet(10, base, rgb(148, 214, 104))
	land:strata(8.5, -9, base, { rgb(190, 176, 112), rgb(166, 146, 102), rgb(136, 118, 96), rgb(98, 92, 92) }, 2.4)
	land:hill(10, { { -318, 18, 46 }, { -300, 38, 32 } }, 4, 6.5, rgb(164, 222, 110), rgb(212, 240, 136))
	land:hill(10, { { -356, -38, 36 } }, 3, 6, rgb(164, 222, 110), rgb(198, 234, 126))
	land:hill(10, { { -250, 96, 30 }, { -272, 106, 22 } }, 2, 6, rgb(164, 222, 110), rgb(188, 232, 122))
	land:hill(10, { { -378, 74, 24 } }, 2, 5, rgb(160, 220, 108), rgb(184, 230, 120))
	-- The pond
	land:sheet(10.12, { { -256, -30, 19 }, { -238, -42, 12 }, { -272, -44, 11 } }, rgb(98, 190, 236), { Thickness = 0.24, Solid = false })
	land:sheet(10.16, { { -258, -32, 13 }, { -240, -42, 7 } }, rgb(140, 214, 246), { Thickness = 0.24, Solid = false, Line = false })
	local PATH = rgb(244, 226, 164)
	stage:road({ { -170, 30 }, { -206, 34 }, { -238, 24 }, { -266, 30 } }, 8, PATH, 10)
	stage:road({ { -238, 24 }, { -250, 62 } }, 7, PATH, 10)
	stage:road({ { -238, 24 }, { -270, -6 }, { -312, -42 } }, 7, PATH, 10)

	stage:arrival(-184, 32, MILL)

	stage:put("Mill", MILL[1], MILL[2], { In = "Buildings", Hue = "Yellow", Need = 5, Foot = 10.5, Face = { -184, 32 }, Patch = false, Attributes = { Landmark = true } }, Meadow.mill)
	stage:put("LeafStairs", MILL[1], MILL[2], { In = "InteractiveObjects", Hue = "Green", Need = 2, Fn = "Grow", Foot = 0, Patch = false }, function(pen, rng)
		Toys.leafstairs(pen, rng, 12, 0.6, 20, 2.2, 3.1)
	end)

	Common.spring(stage, "Red", -222, 2, { -226, 30 })
	Common.spring(stage, "Yellow", -262, 60, { -240, 40 })
	Common.spring(stage, "Blue", -300, -34, { -280, -10 })
	Common.villager(stage, "Poppy", "Green", -274, 14, { -240, 24 })

	-- At the gate everything is as tall as you are; further in it outgrows you
	Common.flowers(stage, {
		{ -194, 52, "daisy", "Yellow", 6.5 }, { -204, 14, "tulip", "Red", 7 }, { -214, 64, "poppy", "Orange", 7 }, { -228, 52, "ringflower", "Violet", 8 },
		{ -248, 90, "tulip", "Violet", 12 }, { -264, 104, "tulip", "Red", 15 }, { -236, 102, "tulip", "Orange", 10 },
		{ -384, 72, "bell", "Blue", 15 }, { -364, 92, "bell", "Violet", 12 }, { -394, 50, "bell", "Red", 10 },
		{ -330, -78, "poppy", "Red", 10 }, { -312, -66, "poppy", "Yellow", 8 },
		{ -294, 76, "ringflower", "Orange", 11 }, { -288, 0, "daisy", "Blue", 10 },
	}, FLOWERS, { -230, 30 })
	Common.trees(stage, {
		{ -196, 78, "circletree", "Green", 1.7 }, { -236, -60, "foldtree", "Green", 2 }, { -292, -74, "circletree", "Orange", 2 }, { -386, 2, "circletree", "Red", 2.1 }, { -320, 120, "stacktree", "Violet", 2 }, { -222, -28, "stacktree", "Blue", 1.6 },
	}, "Green,Red,Orange,Yellow,Violet", { -290, 30 })
	for _, bush in { { -182, 10, "Yellow" }, { -300, 126, "Red" }, { -352, 46, "Blue" }, { -286, 132, "Orange" } } do
		stage:put("Bush", bush[1], bush[2], { Hue = bush[3], Choices = "Red,Yellow,Blue,Orange", Foot = 3, Face = { -290, 30 } }, function(pen, rng)
			Plants.bush(pen, rng, 1.3)
		end)
	end
	for _, lily in { { -262, -26, "Red", 1 }, { -248, -34, "Yellow", 0.9 }, { -268, -42, "Violet", 0.8 } } do
		stage:put("Lily", lily[1], lily[2], { Hue = lily[3], Choices = FLOWERS, Foot = 2.6, Patch = false }, function(pen, rng)
			Meadow.lily(pen, rng, lily[4])
		end)
	end

	-- A path of toadstools up to the nest on the western hill
	for _, stool in { { -328, -44, 4, 3.6, 17 }, { -344, -30, 7, 4, 20 }, { -360, -46, 11, 4.4, 24 } } do
		stage:put("Mushroom", stool[1], stool[2], { In = "InteractiveObjects", Hue = "Yellow", Need = 1, Fn = "Bounce", Foot = stool[4] * 0.6, Attributes = { Height = stool[5] } }, function(pen, rng)
			Toys.mushroom(pen, rng, stool[3], stool[4])
		end)
	end
	stage:put("Nest", -376, -30, { In = "Buildings", Hue = "Blue", Choices = "Blue,Red,Violet", Need = 2, Foot = 2.4, Patch = false }, Meadow.nest)
	stage:put("Mushroom", -214, 84, { In = "InteractiveObjects", Hue = "Yellow", Fn = "Bounce", Foot = 2.6, Attributes = { Height = 22 } }, function(pen, rng)
		Toys.mushroom(pen, rng, 4.5, 4)
	end)

	for _, hive in { { -366, 64, 1.2 }, { -388, 88, 1 } } do
		stage:put("Hive", hive[1], hive[2], { Hue = "Yellow", Choices = "Yellow,Orange", Foot = 2.8 }, function(pen, rng)
			Meadow.hive(pen, rng, hive[3])
		end)
	end
	for _, sheaf in { { -300, 52 }, { -288, 42 } } do
		stage:put("Sheaf", sheaf[1], sheaf[2], { Hue = "Yellow", Choices = "Yellow,Orange", Foot = 2.4 }, function(pen, rng)
			Hills.sheaf(pen, rng, 1.2)
		end)
	end
	stage:put("Log", -246, -6, { Hue = "Orange", Choices = "Orange,Red,Yellow", Foot = 4, Yaw = 30 }, function(pen, rng)
		Meadow.log(pen, rng, 11)
	end)

	Common.animal(stage, "snail", "Green", -250, 42, 1.1, 9, { Choices = "Green,Violet,Orange" })
	Common.animal(stage, "snail", "Violet", -330, 92, 1.5, 10, { Choices = "Green,Violet,Orange" })
	Common.animal(stage, "bee", "Yellow", -374, 50, 1.1, 16)
	Common.animal(stage, "bee", "Yellow", -208, 42, 1, 14)
	Common.animal(stage, "butterfly", "Violet", -280, 88, 1.1, 18, { Choices = "Violet,Blue,Red,Orange" })
	Common.animal(stage, "butterfly", "Blue", -240, -18, 1, 16, { Choices = "Violet,Blue,Red,Orange" })

	Common.hedges(stage, { { -178, 50, 20, 1.2 }, { -210, -10, 120, 1.1 }, { -250, 118, 10, 1.3 }, { -350, 110, 330, 1.4 }, { -396, -10, 90, 1.3 }, { -372, -72, 50, 1.2 }, { -252, -76, 200, 1.1 }, { -310, 92, 30, 1 }, { -272, 46, 60, 0.9 }, { -336, -60, 10, 1 } }, GREENS)
	for _, fence in { { -186, 20, 96, 10 }, { -186, 44, 84, 10 }, { -292, 60, 20, 10 } } do
		stage:put("Fence", fence[1], fence[2], { Foot = 0, Yaw = fence[3] }, function(pen, rng)
			Houses.fence(pen, rng, fence[4])
		end)
	end

	stage:sketch(-327, 23.4, 21) -- behind the mill, on its gallery
	stage:sketch(-376, 27, -30)
	stage:sketch(-214, 22, 84)
	stage:sketch(-262, 4, 132, false)
	stage:puddle(-206, -4 - 14, 3.6)
	stage:puddle(-340, 74, 4)
	stage:puddle(-304, -52, 3.4)
	local PETALS = { rgb(255, 128, 150), rgb(255, 250, 240), rgb(132, 190, 255), rgb(255, 176, 92), rgb(200, 160, 255) }
	for _, place in { { -212, 36, 34, 9 }, { -262, 84, 40, 10 }, { -340, 74, 50, 9 }, { -326, -30, 50, 9 }, { -262, -4, 44, 8 } } do
		Common.fill(world, stage, "grass", { place[1], place[2] }, place[3], place[4], GREENS, 1.2)
		Common.fill(world, stage, "stickers", { place[1] + 5, place[2] + 3 }, place[3] - 4, place[4] - 2, PETALS, 1.1)
	end
	Common.scatter(world, stage, { -290, 26 }, 112, 9, 34)
	return stage
end
