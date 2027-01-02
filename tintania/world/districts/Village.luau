--!nonstrict
-- Inkwell Village: where everybody begins. Red district in the middle of the land.
local roblox = require("@lune/roblox")
local Folk = require("../kits/Folk")
local Houses = require("../kits/Houses")
local Plants = require("../kits/Plants")
local Stage = require("../lib/Stage")
local Toys = require("../kits/Toys")

local Color3, Vector3, CFrame = roblox.Color3, roblox.Vector3, roblox.CFrame
local rgb, V = Color3.fromRGB, Vector3.new

return function(world)
	local GREENS = { rgb(70, 160, 92), rgb(104, 190, 96), rgb(160, 220, 112) }
	local LAWN, PLAZA, ROAD = rgb(164, 218, 124), rgb(255, 236, 204), rgb(250, 218, 178)
	local stage = Stage.new("Village", 11, rgb(140, 208, 104))
	local land = stage.Land

	local base = { { 0, 0, 76 }, { -48, 30, 56 }, { 52, 26, 54 }, { 0, 56, 52 }, { -40, -44, 52 }, { 46, -48, 52 }, { 0, -84, 46 } }
	land:sheet(10, base, LAWN)
	land:strata(8.5, -9, base, { rgb(240, 196, 152), rgb(226, 162, 134), rgb(206, 132, 124), rgb(166, 102, 118) }, 2)
	land:sheet(10.14, { { 0, 0, 38 } }, PLAZA, { Thickness = 0.3, Line = false })
	land:hill(10, { { 0, -88, 36 } }, 3, 4, rgb(180, 224, 134), rgb(208, 234, 156))
	land:hill(10, { { -78, 58, 16 } }, 2, 4.4, rgb(150, 210, 116), rgb(180, 224, 134))
	stage:road({ { 0, 34 }, { 0, 106 } }, 9, ROAD, 10)
	stage:road({ { 34, 8 }, { 62, 20 }, { 104, 20 } }, 8, ROAD, 10)
	stage:road({ { -34, 12 }, { -62, 34 }, { -102, 34 } }, 8, ROAD, 10)
	stage:road({ { 0, -34 }, { 0, -60 } }, 9, ROAD, 10)
	-- Rings on the plaza, like a target drawn with compasses
	for index, radius in { 34, 26.5, 20 } do
		local pen = world.Paper.pen("Ring", stage:folder("Environment"), CFrame.new(0, 10.14, 0), {})
		pen.Shadow = false
		pen:hoop("Ink", V(0, 0.02, 0), radius, 0.2, 0.06, 36)
		if index == 2 then
			for step = 0, 11 do
				pen:disc("Fix", CFrame.Angles(0, step * math.pi / 6 + 0.26, 0) * CFrame.new(0, 0.02, -30.2), 2, 0.08, rgb(246, 200, 152))
			end
		end
	end

	stage:arrival(0, 66, { 0, 0 })

	local function building(kind, x, z, hue, choices, foot, draw, options)
		options = options or {}
		options.In, options.Hue, options.Choices, options.Need, options.Foot = "Buildings", hue, choices, options.Need or 2, foot
		options.Face = options.Face or { 0, 0 }
		return stage:put(kind, x, z, options, draw)
	end

	-- The great inkwell in the middle
	building("Inkwell", 0, 0, "Blue", nil, 14.6, Houses.inkwell, { Need = 4, Yaw = 180, Face = false, Patch = false, Attributes = { Landmark = true } })
	stage:put("Quill", 0, 0, { In = "Buildings", Hue = "Violet", Need = 3, Foot = 0, Y = 23.6, Yaw = 200, Patch = false }, Houses.quill)

	-- The houses around it
	building("House", 46, -36, "Blue", "Blue,Violet,Green", 7.6, Houses.tallhouse)
	building("House", -44, -38, "Orange", "Orange,Red,Yellow", 7.6, Houses.tallhouse)
	building("House", 36, 62, "Yellow", "Yellow,Orange,Green", 7.6, Houses.tallhouse)
	building("House", -34, 66, "Red", "Red,Violet,Blue", 7.6, Houses.tallhouse)
	building("House", 68, 48, "Violet", "Violet,Blue,Red", 7.6, Houses.roundhouse)
	building("House", -62, 58, "Green", "Green,Yellow,Blue", 7.6, Houses.roundhouse)
	building("House", 74, -52, "Green", "Green,Orange,Yellow", 7.6, Houses.roundhouse)
	building("Atelier", -63, -6, "Red", nil, 10, function(pen, rng)
		Houses.shop(pen, rng, "palette")
	end, { Attributes = { Window = "Atelier" } })
	building("Bakery", 66, -8, "Orange", nil, 10, function(pen, rng)
		Houses.shop(pen, rng, "bread")
	end)

	-- Pencil Castle
	for index, tower in {
		{ 0, -96, 56, 6.4, "Red" }, { -17, -86, 42, 4.4, "Yellow" }, { 17, -86, 42, 4.4, "Blue" }, { -13, -104, 48, 4.4, "Green" }, { 13, -104, 48, 4.4, "Violet" },
	} do
		stage:put("Tower", tower[1], tower[2], { In = "Buildings", Hue = tower[5], Need = 3, Foot = tower[4] + 0.8, Yaw = 180 + index * 20, Patch = false }, function(pen, rng)
			Houses.pencilTower(pen, rng, tower[3], tower[4])
		end)
	end
	stage:put("CastleGate", 0, -80, { In = "Buildings", Hue = "Orange", Need = 2, Foot = 0, Yaw = 180, Patch = false }, function(pen)
		Houses.castlegate(pen)
	end)

	-- Springs
	for _, spring in { { "Red", -23, 19 }, { "Yellow", 23, 19 }, { "Blue", 0, -29 } } do
		stage:put("Spring", spring[2], spring[3], { In = "InteractiveObjects", Foot = 6, Face = { 0, 0 }, Attributes = { Spring = spring[1] } }, function(pen, rng)
			Toys.spring(pen, rng, spring[1])
			pen.Model:AddTag("Spring")
		end)
	end

	-- Villagers
	local function villager(name, x, z, hue, face)
		stage:put("Villager", x, z, { In = "InteractiveObjects", Hue = hue, Need = 1, Keep = true, Fn = "Villager", Foot = 2, Face = face, Attributes = { Villager = name } }, function(pen)
			Folk.Villagers[name](pen)
		end)
	end
	villager("Quill", 9, 47, "Violet", { 2, 62 })
	villager("Palette", -50, 4, "Red", { -30, 8 })
	villager("Crumb", 53, 2, "Orange", { 30, 6 })
	villager("Pip", -14, 78, "Yellow", { 0, 66 })
	villager("Smudge", -28, -46, "Green", { -10, -30 })

	-- Street furniture
	for index, angle in { 24, 62, 118, 156, 204, 242, 298, 336 } do
		local a = math.rad(angle)
		stage:put("Lamp", math.sin(a) * 42, -math.cos(a) * 42, { Hue = "Yellow", Choices = "Yellow,Orange,Yellow", Fn = "Glow", Foot = 1.4, Yaw = -angle - 90, Patch = 4 }, Houses.lamp)
	end
	stage:put("Stall", 27, -25, { Hue = "Green", Choices = "Green,Blue,Red", Need = 1, Foot = 4.4, Face = { 0, 0 } }, Houses.stall)
	stage:put("Stall", -27, -23, { Hue = "Violet", Choices = "Violet,Orange,Yellow", Need = 1, Foot = 4.4, Face = { 0, 0 } }, Houses.stall)
	stage:put("Well", 46, 30, { Hue = "Red", Choices = "Red,Blue", Need = 1, Foot = 3.6, Yaw = 30 }, Houses.well)
	for _, tub in { { -9, 38, "Red" }, { 9, 38, "Blue" }, { -40, 10, "Orange" }, { 38, -4, "Violet" }, { 9, -40, "Yellow" }, { -9, -40, "Red" } } do
		stage:put("Planter", tub[1], tub[2], { Hue = tub[3], Choices = "Red,Orange,Yellow,Blue,Violet", Foot = 2, Patch = false }, Houses.planter)
	end
	for _, bench in { { -18, 50, 130 }, { 22, 44, 215 }, { -46, 22, 60 } } do
		stage:put("Bench", bench[1], bench[2], { Foot = 3, Yaw = bench[3] }, Houses.bench)
	end
	for _, fence in { { -22, 102, 14, 12 }, { 22, 102, -14, 12 }, { 92, 44, 66, 14 }, { -92, 8, -76, 12 }, { 92, -2, 90, 12 } } do
		stage:put("Fence", fence[1], fence[2], { Foot = 0, Yaw = fence[3] }, function(pen, rng)
			Houses.fence(pen, rng, fence[4])
		end)
	end
	-- Flags: from roof to roof over the place where everybody arrives, and at the pier
	stage:put("Bunting", 1, 64, { Y = 33, Hue = "Orange", Choices = "Orange,Green,Blue,Red,Violet", Foot = 0, Patch = false }, function(pen)
		Houses.bunting(pen, V(-35, 2, 2), V(35, 2, -2), 4.5, 4.6)
	end)
	for side = -1, 1, 2 do
		stage:put("Post", side * 8, 96, { Foot = 0.7 }, function(pen)
			Houses.post(pen, 11)
		end)
	end
	stage:put("Bunting", 0, 96, { Hue = "Green", Choices = "Green,Blue,Red,Violet", Foot = 0, Patch = false }, function(pen)
		Houses.bunting(pen, V(-8, 11, 0), V(8, 11, 0), 1.6, 3)
	end)

	-- Green around the houses
	for _, tree in { { -84, -26, "Green", 1.5 }, { 88, -28, "Red", 1.5 }, { 20, 88, "Orange", 1.3 }, { -60, -70, "Violet", 1.4 }, { 56, -78, "Yellow", 1.5 }, { -94, 24, "Blue", 1.2 } } do
		stage:put("Tree", tree[1], tree[2], { Hue = tree[3], Choices = "Green,Red,Orange,Yellow,Violet", Need = 2, Foot = 3.4, Yaw = tree[1] * 7 }, function(pen, rng)
			if tree[3] == "Yellow" or tree[3] == "Blue" then
				Plants.stacktree(pen, rng, tree[4])
			else
				Plants.circletree(pen, rng, tree[4])
			end
		end)
	end
	for _, flower in { { -16, 92, "tulip", "Red", 4 }, { 40, 80, "daisy", "Yellow", 4.5 }, { -46, 84, "daisy", "Blue", 4.2 }, { -84, 46, "poppy", "Red", 4 }, { 84, 30, "tulip", "Violet", 4.4 }, { -72, -44, "bell", "Blue", 5 }, { 64, -74, "poppy", "Orange", 4 } } do
		stage:put("Flower", flower[1], flower[2], { Hue = flower[4], Choices = "Red,Orange,Yellow,Blue,Violet", Foot = 1.6, Patch = 4, Face = { 0, 20 } }, function(pen, rng)
			Plants[flower[3]](pen, rng, flower[5])
			Plants.sprouts(pen, rng, 3.4, 3)
		end)
	end

	-- First toys: a drum to learn bouncing, a stove that lifts to the clouds
	stage:put("Drum", 20, 72, { In = "InteractiveObjects", Hue = "Yellow", Fn = "Bounce", Foot = 4.6, Attributes = { Height = 24 } }, function(pen, rng)
		Toys.drum(pen, rng, 4)
	end)
	stage:put("Stove", -74, 34 + 24, { In = "InteractiveObjects", Hue = "Red", Need = 2, Fn = "Lift", Foot = 0, Patch = false }, function(pen, rng)
		Toys.stove(pen, rng, 44, 4)
	end)

	-- Gateways to the four other districts. They never fade again.
	stage:put("LeafBridge", -135, 32, { In = "InteractiveObjects", Y = 10, Hue = "Green", Need = 2, Fn = "Grow", Keep = true, Foot = 0, Attributes = { Gateway = "Meadow" } }, function(pen, rng)
		Toys.leafbridge(pen, rng, { V(35, -0.2, 2), V(18, 2.6, 4), V(-12, 3, -4), V(-36, -0.2, -2) }, 5)
	end)
	stage:put("Stream", 0, 140, { In = "InteractiveObjects", Y = 10, Hue = "Blue", Need = 2, Fn = "Stream", Keep = true, Foot = 0, Attributes = { Gateway = "Bay" } }, function(pen, rng)
		Toys.stream(pen, rng, { V(0, 1.1, -33), V(-4, 7, -18), V(5, 8, 8), V(0, 2, 30), V(0, -3.4, 44) }, 6)
	end)
	stage:put("RunUp", 88, 20, { In = "InteractiveObjects", Hue = "Orange", Need = 2, Fn = "Rush", Keep = true, Foot = 0, Yaw = -90, Patch = false, Attributes = { Gateway = "Hills", Goal = V(192, 11, 18) } }, function(pen, rng)
		Toys.rush(pen, rng, 26, 8)
	end)
	stage:put("GreatDrum", 50, -102 + 6, { In = "InteractiveObjects", Hue = "Yellow", Need = 3, Fn = "Bounce", Keep = true, Foot = 0, Attributes = { Gateway = "Isles", Goal = V(10, 61, -198) } }, function(pen, rng)
		Toys.drum(pen, rng, 8)
	end)

	stage:sketch(-3.6, 17.2, 4) -- on the ink of the great inkwell, where everybody sees it
	stage:sketch(36, 31.5, 62, false)
	stage:sketch(-74, 46, 40)
	stage:sketch(0, 5, -118)
	stage:puddle(-88, -8, 4)
	stage:puddle(80, -30, 3.6)
	stage:puddle(-42, -66, 3.6)

	-- Hedges, stones and doodles: nobody paints them, they follow their district
	for _, hedge in { { -52, 30, 20, 1 }, { 52, 62, 200, 1.1 }, { -78, 12, 90, 1 }, { 60, 26, 300, 0.9 }, { -20, 62, 30, 0.8 }, { 22, 58, 330, 0.8 }, { 30, -56, 200, 1.1 }, { -56, -46, 150, 1 }, { 88, 4, 260, 1 }, { -44, 46, 60, 0.9 } } do
		stage:put("Hedge", hedge[1], hedge[2], { Foot = 2.6 * hedge[4], Yaw = hedge[3] }, function(pen, rng)
			Plants.hedge(pen, rng, hedge[4], GREENS)
		end)
	end
	for index = 1, 9 do
		local angle = index * 2.1 + 0.4
		local x, z = math.cos(angle) * (62 + index * 4), math.sin(angle) * (62 + index * 4)
		if land:level(x, z, 2) and world.free(stage, x, z, 2) then
			stage:put("Stone", x, z, { Foot = 1.8, Yaw = index * 40 }, function(pen, rng)
				Plants.stone(pen, rng, 0.8 + (index % 3) * 0.3)
			end)
		end
	end
	for index = 1, 26 do
		local angle, reach = index * 2.399, 50 + (index * 17) % 48
		local x, z = math.cos(angle) * reach, math.sin(angle) * reach
		if land:level(x, z, 2) and world.free(stage, x, z, 2.4) then
			stage:doodle(x, z, index * 50, function(pen, rng)
				Plants.tuft(pen, rng, 1 + (index % 3) * 0.3)
			end)
		end
	end
	return stage
end
