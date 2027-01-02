--!nonstrict
-- Ember Hills: patchwork terraces, clay houses, warm air and balloons.
local roblox = require("@lune/roblox")
local Common = require("../lib/Common")
local Hills = require("../kits/Hills")
local Houses = require("../kits/Houses")
local Stage = require("../lib/Stage")
local Toys = require("../kits/Toys")

local Color3, Vector3 = roblox.Color3, roblox.Vector3
local rgb, V = Color3.fromRGB, Vector3.new

return function(world)
	local STRAW = { rgb(222, 138, 66), rgb(244, 178, 86), rgb(255, 214, 120) }
	local stage = Stage.new("Hills", 53, rgb(246, 168, 86))
	local land = stage.Land
	local BALLOON = { 338, 4 }

	local base = { { 232, 14, 64 }, { 292, 6, 80 }, { 346, -34, 58 }, { 346, 58, 60 }, { 286, 74, 56 }, { 280, -66, 52 } }
	land:sheet(10, base, rgb(255, 208, 128))
	land:strata(8.5, -9, base, { rgb(246, 166, 96), rgb(232, 132, 88), rgb(204, 102, 88), rgb(152, 78, 98) }, 2.4)
	-- Table mountains. The way up is warm air.
	local function mesa(top, discs, from, color, edge)
		local wide = {}
		for _, entry in discs do
			table.insert(wide, { entry[1], entry[2], entry[3] + 1.6 })
		end
		local middle = (from + top) / 2
		land:sheet(middle, wide, edge, { Thickness = middle - from })
		land:sheet(top, discs, color, { Thickness = top - middle })
	end
	mesa(25, { { 336, 4, 32 }, { 316, 22, 22 } }, 10, rgb(255, 190, 106), rgb(238, 138, 84))
	mesa(38, { { 358, -44, 23 } }, 10, rgb(255, 176, 104), rgb(226, 120, 84))
	mesa(21, { { 262, 82, 22 } }, 10, rgb(255, 196, 112), rgb(240, 146, 88))
	mesa(31, { { 252, 94, 11 } }, 21, rgb(255, 184, 108), rgb(230, 128, 84))
	land:hill(10, { { 300, -78, 26 } }, 3, 5, rgb(255, 200, 118), rgb(250, 180, 98))
	land:hill(10, { { 344, 92, 22 } }, 2, 5, rgb(255, 200, 118), rgb(255, 222, 146))
	local PATH = rgb(255, 232, 184)
	stage:road({ { 178, 18 }, { 214, 18 }, { 246, 6 }, { 290, -14 } }, 8, PATH, 10)
	stage:road({ { 246, 6 }, { 258, 46 }, { 300, 62 } }, 7, PATH, 10)

	stage:arrival(194, 18, BALLOON)

	stage:put("GrandBalloon", BALLOON[1], BALLOON[2], { In = "Buildings", Hue = "Red", Need = 5, Foot = 13.5, Face = { 190, 18 }, Patch = false, Attributes = { Landmark = true } }, Hills.grandballoon)

	Common.spring(stage, "Red", 268, -12, { 246, 6 })
	Common.spring(stage, "Yellow", 222, 44, { 220, 18 })
	Common.spring(stage, "Blue", 318, 70, { 290, 60 })
	Common.villager(stage, "Stitch", "Orange", 226, 4, { 200, 18 })

	-- Warm air to the mesas, and from the highest meadow past the grand balloon
	for index, stove in { { 292, 12, 38 }, { 322, -36, 50 }, { 238, 64, 44 }, { 318, -8, 74 } } do
		stage:put("Stove", stove[1], stove[2], { In = "InteractiveObjects", Hue = "Red", Need = index // 3 + 1, Fn = "Lift", Foot = 5.5, Patch = false }, function(pen, rng)
			Toys.stove(pen, rng, stove[3], 4.2)
		end)
	end
	-- Run-ups: one across the hills, one back to the village
	stage:put("RunUp", 300, -42, { In = "InteractiveObjects", Hue = "Orange", Need = 1, Fn = "Rush", Foot = 0, Yaw = 90, Patch = false }, function(pen, rng)
		Toys.rush(pen, rng, 30, 7)
	end)
	stage:put("RunUp", 190, -10, { In = "InteractiveObjects", Hue = "Orange", Need = 1, Fn = "Rush", Keep = true, Foot = 0, Yaw = 90, Patch = false, Attributes = { Goal = V(92, 11, 8) } }, function(pen, rng)
		Toys.rush(pen, rng, 22, 7)
	end)
	stage:put("RunUp", 276, 44, { In = "InteractiveObjects", Hue = "Orange", Need = 1, Fn = "Rush", Foot = 0, Yaw = -60, Patch = false }, function(pen, rng)
		Toys.rush(pen, rng, 24, 7)
	end)

	for _, house in { { 218, -26, "Orange", { 226, 10 } }, { 262, -44, "Yellow", { 262, -10 } }, { 334, 62, "Blue", { 310, 62 } }, { 300, 98, "Violet", { 300, 66 } } } do
		stage:put("ClayHouse", house[1], house[2], { In = "Buildings", Hue = house[3], Choices = "Orange,Yellow,Blue,Violet,Red", Need = 2, Foot = 9, Face = house[4] }, Hills.clayhouse)
	end
	for _, tent in { { 372, 44, "Red" }, { 232, -58, "Green" } } do
		stage:put("Tent", tent[1], tent[2], { In = "Buildings", Hue = tent[3], Choices = "Red,Green,Blue,Yellow", Need = 2, Foot = 6, Face = { 290, 10 } }, Hills.tent)
	end
	for index, balloon in { { 196, 50, "Yellow", 1.1, 16 }, { 302, -80, "Blue", 1.2, 14 }, { 386, 8, "Violet", 1.3, 22 }, { 270, 84, "Green", 1, 10 } } do
		stage:put("Balloon", balloon[1], balloon[2], { Hue = balloon[3], Choices = "Red,Yellow,Blue,Violet,Green,Orange", Need = 2, Foot = 2, Yaw = index * 50, Patch = 4 }, function(pen, rng)
			Hills.balloon(pen, rng, balloon[4], balloon[5])
		end)
	end
	for _, kite in { { 244, 30, "Red", 15 }, { 322, 22, "Yellow", 14 }, { 360, -40, "Green", 16 } } do
		stage:put("Kite", kite[1], kite[2], { Hue = kite[3], Choices = "Red,Yellow,Green,Blue,Violet", Foot = 1.4, Yaw = kite[1] * 3, Patch = 3.4 }, function(pen, rng)
			Hills.kite(pen, rng, kite[4])
		end)
	end
	for _, quilt in { { 250, -16, "Orange", 20 }, { 296, 40, "Violet", -14 }, { 362, 84, "Green", 34 } } do
		stage:put("Quilt", quilt[1], quilt[2], { Hue = quilt[3], Choices = "Orange,Violet,Green", Need = 1, Foot = 7.4, Yaw = quilt[4], Patch = false }, function(pen, rng)
			Hills.quilt(pen, rng, 3.8)
		end)
	end
	for _, pumpkin in { { 206, 2, 1.5 }, { 212, 34, 1.1 }, { 286, 62, 1.7 }, { 346, 92, 2 } } do
		stage:put("Pumpkin", pumpkin[1], pumpkin[2], { Hue = "Orange", Choices = "Orange,Red,Yellow", Need = 1, Foot = 2.2 * pumpkin[3], Yaw = pumpkin[1] * 5 }, function(pen, rng)
			Hills.pumpkin(pen, rng, pumpkin[3])
		end)
	end
	for _, sheaf in { { 240, 50, 1.4 }, { 316, -66, 1.3 } } do
		stage:put("Sheaf", sheaf[1], sheaf[2], { Hue = "Yellow", Choices = "Yellow,Orange", Foot = 2.6 }, function(pen, rng)
			Hills.sheaf(pen, rng, sheaf[3])
		end)
	end
	for _, cactus in { { 282, 18, 1.4 }, { 340, -74, 1.7 }, { 372, 66, 1.5 } } do
		stage:put("Cactus", cactus[1], cactus[2], { Hue = "Green", Choices = "Green,Blue,Violet", Foot = 3, Yaw = cactus[1] * 7 }, function(pen, rng)
			Hills.cactus(pen, rng, cactus[3])
		end)
	end
	Common.trees(stage, {
		{ 204, 66, "foldtree", "Orange", 1.7 }, { 248, -88, "foldtree", "Red", 2.2 }, { 326, 110, "foldtree", "Yellow", 1.9 }, { 392, -30, "foldtree", "Orange", 1.9 },
	}, "Orange,Red,Yellow,Violet", { 290, 10 })
	Common.animal(stage, "crane", "Orange", 300, 20, 1.3, 44, { Y = 30, Foot = 0, Choices = "Orange,Yellow,Red" })
	Common.animal(stage, "crane", "Red", 230, 20, 1.1, 36, { Y = 24, Foot = 0, Choices = "Orange,Yellow,Red" })
	Common.animal(stage, "snail", "Orange", 300, -6, 1.3, 9, { Choices = "Orange,Blue,Green" })

	for _, fence in { { 186, 32, 100, 10 }, { 186, 4, 80, 10 }, { 278, -4, 60, 10 } } do
		stage:put("Fence", fence[1], fence[2], { Foot = 0, Yaw = fence[3] }, function(pen, rng)
			Houses.fence(pen, rng, fence[4])
		end)
	end
	Common.hedges(stage, { { 210, -46, 20, 1.1 }, { 288, 92, 200, 1.1 }, { 370, 20, 90, 1.1 }, { 288, -50, 130, 1 }, { 180, 40, 10, 0.9 } }, STRAW)

	stage:sketch(358, 5, -52)
	stage:sketch(252, 4, 94)
	stage:sketch(392, 3.6, 30)
	stage:sketch(338, 64, 4)
	stage:puddle(254, 22, 3.4)
	stage:puddle(302, -26, 3.6)
	stage:puddle(344, 76, 3.2)
	for _, place in { { 222, 20, 44, 12 }, { 300, 40, 60, 14 }, { 290, -60, 50, 12 }, { 350, 64, 40, 9 } } do
		Common.fill(world, stage, "grass", { place[1], place[2] }, place[3], place[4], STRAW, 1.1)
	end
	Common.scatter(world, stage, { 292, 8 }, 108, 11, 22, rgb(240, 206, 176))
	return stage
end
