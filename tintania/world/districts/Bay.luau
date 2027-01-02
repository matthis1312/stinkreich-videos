--!nonstrict
-- Ripple Bay: folded boats, huts on stilts, a lighthouse and a sleeping whale.
local roblox = require("@lune/roblox")
local Common = require("../lib/Common")
local Houses = require("../kits/Houses")
local Shore = require("../kits/Shore")
local Stage = require("../lib/Stage")
local Toys = require("../kits/Toys")

local Color3, Vector3 = roblox.Color3, roblox.Vector3
local rgb, V = Color3.fromRGB, Vector3.new

return function(world)
	local GREENS = { rgb(64, 156, 110), rgb(104, 190, 120), rgb(176, 226, 130) }
	local stage = Stage.new("Bay", 37, rgb(255, 212, 122))
	local land = stage.Land
	local WET, DRY = rgb(240, 204, 146), rgb(255, 238, 186)
	local SHALLOW, FOAM = rgb(120, 210, 232), rgb(214, 244, 250)
	local LIGHT = { 56, 414 }

	local main = { { 0, 226, 46 }, { -44, 252, 42 }, { 40, 258, 44 }, { 0, 284, 46 } }
	local west, east = { { -114, 334, 28 }, { -100, 348, 18 } }, { { 116, 338, 30 }, { 128, 322, 18 } }
	local rock, south = { { LIGHT[1], LIGHT[2], 28 } }, { { -60, 424, 24 } }

	local function island(discs, rings)
		local wide, shallow, foam = {}, {}, {}
		for _, entry in discs do
			table.insert(wide, { entry[1], entry[2], entry[3] + rings * 3 })
			table.insert(shallow, { entry[1], entry[2], entry[3] + rings * 3 + 15 })
			table.insert(foam, { entry[1], entry[2], entry[3] + rings * 3 + 2.2 })
		end
		land:sheet(0.12, shallow, SHALLOW, { Thickness = 0.3, Solid = false, Line = false, Name = "Shallow" })
		land:sheet(0.2, foam, FOAM, { Thickness = 0.3, Solid = false, Line = false, Name = "Shallow" })
		land:strata(1, -8, wide, { rgb(230, 190, 132), rgb(200, 160, 124) }, 1)
		return land:hill(1 - 1.5, wide, rings + 1, 3, WET, DRY)
	end
	island(main, 3) -- 5.5
	island(west, 2) -- 4
	island(east, 2)
	island(rock, 4) -- 7
	island(south, 2)
	local PATH = rgb(250, 222, 158)
	stage:road({ { 0, 196 }, { 0, 234 }, { -16, 262 }, { -14, 318 } }, 7, PATH, 5.5)

	stage:arrival(0, 198, { LIGHT[1] - 30, LIGHT[2] })

	-- Landmark
	stage:put("Lighthouse", LIGHT[1], LIGHT[2], { In = "Buildings", Hue = "Red", Need = 5, Foot = 12.5, Face = { 0, 300 }, Patch = false, Attributes = { Landmark = true } }, Shore.lighthouse)
	stage:put("Stream", LIGHT[1], LIGHT[2], { In = "InteractiveObjects", Hue = "Blue", Need = 3, Fn = "Stream", Foot = 0, Face = { 0, 300 }, Patch = false }, Shore.slide)
	stage:put("Whale", -14, 372, { In = "InteractiveObjects", Y = -0.6, Hue = "Blue", Need = 3, Fn = "Lift", Foot = 14, Patch = false }, Shore.whale)

	Common.spring(stage, "Red", 30, 232, { 0, 236 })
	Common.spring(stage, "Yellow", -36, 276, { -14, 270 })
	Common.spring(stage, "Blue", 112, 344, { 100, 320 })
	Common.villager(stage, "Fold", "Blue", 10, 250, { 0, 222 })

	-- Ways over the water
	stage:put("Pier", -14, 343, { Y = 4.6, Foot = 0 }, function(pen, rng)
		Shore.pier(pen, rng, 24, 7, 6)
	end)
	stage:put("Pier", -84, 302, { Y = 4.4, Foot = 0, Yaw = 50 }, function(pen, rng)
		Shore.pier(pen, rng, 44, 6, 6)
	end)
	stage:put("Pier", 82, 300, { Y = 4.4, Foot = 0, Yaw = -46 }, function(pen, rng)
		Shore.pier(pen, rng, 46, 6, 6)
	end)
	stage:put("Stream", 88, 376, { In = "InteractiveObjects", Y = 5, Hue = "Blue", Need = 1, Fn = "Stream", Foot = 0 }, function(pen, rng)
		Toys.stream(pen, rng, { V(18, 0.6, -18), V(10, 6, -8), V(-4, 8, 8), V(-15, 3, 22) }, 5)
	end)
	stage:put("Stream", -88, 384, { In = "InteractiveObjects", Y = 4, Hue = "Blue", Need = 1, Fn = "Stream", Foot = 0 }, function(pen, rng)
		Toys.stream(pen, rng, { V(-14, 0.6, -22), V(-8, 7, -10), V(6, 8, 10), V(16, 1, 28) }, 5)
	end)

	-- Huts with a deck over the water
	for _, hut in { { -104, 250, "Orange", { -44, 252 } }, { 98, 244, "Green", { 40, 258 } }, { 164, 340, "Violet", { 116, 338 } }, { -152, 352, "Yellow", { -114, 334 } } } do
		stage:put("Hut", hut[1], hut[2], { In = "Buildings", Y = 2.4, Hue = hut[3], Choices = "Orange,Green,Violet,Yellow,Red", Need = 2, Foot = 7, Face = hut[4], Patch = false }, function(pen, rng)
			Shore.hut(pen, rng, 7)
		end)
	end
	for index, boat in { { -66, 196, "Red", 30, 15 }, { 74, 202, "Blue", -40, 14 }, { 34, 348, "Yellow", 70, 16 }, { -62, 372, "Orange", 10, 13 }, { 168, 300, "Green", 120, 14 } } do
		stage:put("Boat", boat[1], boat[2], { Y = -0.5, Hue = boat[3], Choices = "Red,Blue,Yellow,Orange,Green", Need = 2, Foot = 7, Yaw = boat[4], Patch = false, Attributes = { Float = index * 0.9 } }, function(pen, rng)
			Shore.boat(pen, rng, boat[5])
		end)
	end
	for _, shade in { { -46, 236, "Orange" }, { 48, 272, "Red" }, { 14, 292, "Blue" }, { 126, 322, "Yellow" } } do
		stage:put("Umbrella", shade[1], shade[2], { Hue = shade[3], Choices = "Orange,Red,Blue,Yellow,Violet", Foot = 4, Yaw = shade[1] * 5 }, Shore.umbrella)
	end
	stage:put("Sandcastle", 50, 290, { In = "Buildings", Hue = "Yellow", Choices = "Yellow,Orange", Need = 2, Foot = 7.4, Face = { 0, 250 } }, Shore.sandcastle)
	for _, chair in { { -58, 262, "Green", 200 }, { 58, 240, "Violet", 150 } } do
		stage:put("Chair", chair[1], chair[2], { Hue = chair[3], Choices = "Green,Violet,Yellow,Red", Foot = 2.4, Yaw = chair[4] }, Shore.chair)
	end
	for _, palm in { { 24, 204, 17 }, { -62, 282, 15 }, { 70, 250, 18 }, { -30, 196, 13 }, { 20, 272, 15 }, { -116, 326, 12 }, { 104, 326, 11 }, { -66, 430, 13 } } do
		stage:put("Palm", palm[1], palm[2], { Hue = "Green", Choices = "Green,Yellow,Orange", Need = 1, Foot = 1.6, Yaw = palm[1] * 9, Patch = 4 }, function(pen, rng)
			Shore.palm(pen, rng, palm[3])
		end)
	end
	for _, shell in { { -22, 214, "Violet", 1.1 }, { 74, 284, "Orange", 0.9 }, { -96, 344, "Red", 1.2 }, { -48, 414, "Blue", 1 } } do
		stage:put("Shell", shell[1], shell[2], { Hue = shell[3], Choices = "Violet,Orange,Red,Blue", Foot = 2.2, Face = { 0, 300 }, Patch = 3.4 }, function(pen, rng)
			Shore.shell(pen, rng, shell[4])
		end)
	end
	for _, star in { { -18, 300, "Orange", 1 }, { 132, 346, "Red", 1.1 } } do
		stage:put("Starfish", star[1], star[2], { Hue = star[3], Choices = "Orange,Red,Yellow", Foot = 2, Face = { 0, 300 }, Patch = 3.4 }, function(pen, rng)
			Shore.starfish(pen, rng, star[4])
		end)
	end
	for _, coral in { { -58, 318, "Red", 1.7 }, { 66, 318, "Violet", 1.9 }, { 16, 390, "Orange", 2 } } do
		stage:put("Coral", coral[1], coral[2], { Y = -1.4, Hue = coral[3], Choices = "Red,Violet,Orange", Foot = 3, Patch = false }, function(pen, rng)
			Shore.coral(pen, rng, coral[4])
		end)
	end
	for _, wave in { { -36, 338, 1.5, 10 }, { 138, 388, 1.7, -30 }, { -118, 394, 1.6, 24 }, { 10, 440, 1.8, 0 } } do
		stage:put("Wave", wave[1], wave[2], { Y = -0.6, Hue = "Blue", Choices = "Blue,Green,Violet", Foot = 5, Yaw = wave[4], Patch = false }, function(pen, rng)
			Shore.wave(pen, rng, wave[3])
		end)
	end
	for _, buoy in { { 52, 356, "Red" }, { -140, 290, "Yellow" }, { 100, 400, "Orange" } } do
		stage:put("Buoy", buoy[1], buoy[2], { Y = -0.6, Hue = buoy[3], Choices = "Red,Yellow,Orange", Fn = "Glow", Foot = 2.2, Patch = false, Attributes = { Float = buoy[1] } }, Shore.buoy)
	end
	stage:put("Drum", 84, 262, { In = "InteractiveObjects", Hue = "Yellow", Fn = "Bounce", Foot = 3.4, Attributes = { Height = 26 } }, function(pen, rng)
		Toys.drum(pen, rng, 3.2)
	end)

	Common.animal(stage, "crab", "Red", -30, 236, 1, 12, { Choices = "Red,Orange,Violet" })
	Common.animal(stage, "crab", "Orange", 36, 284, 1.2, 12, { Choices = "Red,Orange,Violet" })
	Common.animal(stage, "crab", "Violet", -72, 418, 1.3, 9, { Choices = "Red,Orange,Violet" })
	Common.animal(stage, "crane", "Yellow", 20, 320, 1.2, 40, { Y = 14, Foot = 0, Choices = "Yellow,Orange,Red" })

	for _, line in { { -40, 222, 40, 12 }, { 30, 264, 100, 10 } } do
		stage:put("Fence", line[1], line[2], { Foot = 0, Yaw = line[3] }, function(pen, rng)
			Houses.fence(pen, rng, line[4])
		end)
	end
	Common.hedges(stage, { { 12, 196, 20, 1 }, { -74, 244, 90, 1.1 }, { 78, 232, 300, 1 }, { -106, 356, 40, 1 }, { 140, 332, 10, 1 } }, GREENS)

	stage:sketch(LIGHT[1] + 8, 56, LIGHT[2] + 6)
	stage:sketch(98, 24, 244, true)
	stage:sketch(-60, 3.4, 438)
	stage:sketch(-14, 44, 374, true)
	stage:puddle(-4, 302, 3.4)
	stage:puddle(52, 222, 3.2)
	stage:puddle(124, 356, 3)
	Common.fill(world, stage, "grass", { 0, 250 }, 70, 16, GREENS, 1)
	Common.scatter(world, stage, { 0, 252 }, 78, 9, 14, rgb(244, 224, 196))
	return stage
end
