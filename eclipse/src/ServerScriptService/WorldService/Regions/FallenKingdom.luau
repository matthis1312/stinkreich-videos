--!nonstrict
--[[
	REGION 1 - THE FALLEN KINGDOM
	Shrine of First Light, Ashgate, the Bridge of Sighs, Hollowmoor Keep, the Descent,
	Mourner's Watch, the Old Barracks, Barrow Farm, the Weeping Yard and Windspire.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
local Kits = script.Parent.Parent.Kits
local P = require(Kits.Palette)
local Gothic = require(Kits.Gothic)
local Village = require(Kits.Village)
local Shrine = require(Kits.Shrine)
local Nature = require(Kits.Nature)
local Exotic = require(Kits.Exotic)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Region = {}

local function facing(position, target)
	return CFrame.lookAt(position, V3(target.X, position.Y, target.Z))
end

local function persistent(parent, name)
	local model = PartKit.model(parent, name)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return model
end

--------------------------------------------------------------------------------
local function firstLight(root, ctx)
	local rng = Random.new(11)
	local model = PartKit.model(root, "ShrineOfFirstLight")
	local y = 118
	PartKit.cylinder(model, CF(0, y - 1.2, 884), 32, 3, P.ShrineStone)
	PartKit.cylinder(model, CF(0, y - 1, 884), 29.5, 3, P.KeepPaving)
	-- Inlaid sun: twelve rays around a black disc, the kingdom's oldest emblem
	PartKit.cylinder(model, CF(0, y + 0.52, 884), 7, 0.1, PartKit.with(P.Gold, { Collide = false }))
	PartKit.cylinder(model, CF(0, y + 0.56, 884), 6.2, 0.1, PartKit.with(P.MarbleDark, { Collide = false }))
	for index = 0, 11 do
		PartKit.block(
			model,
			CF(0, y + 0.52, 884) * A(0, index * rad(30), 0) * CF(0, 0, -(if index % 3 == 0 then 13 else 10.6)),
			V3(if index % 3 == 0 then 0.9 else 0.5, 0.1, if index % 3 == 0 then 11 else 6),
			PartKit.with(P.Gold, { Collide = false })
		)
	end
	for index = 0, 35 do
		local angle = index / 36 * math.pi * 2
		if index % 3 ~= 1 then
			PartKit.block(
				model,
				CF(math.cos(angle) * 27, y + 0.52, 884 + math.sin(angle) * 27) * A(0, -angle, 0),
				V3(0.5, 0.1, 3.6),
				PartKit.with(P.Gold, { Collide = false })
			)
		end
	end
	-- Low parapet around the cliff edge, open to the east path and the northern torii
	for index = 0, 47 do
		local angle = index / 48 * math.pi * 2
		local x, z = math.cos(angle) * 31, 884 + math.sin(angle) * 31
		local north = z < 859 and math.abs(x) < 13
		local east = x > 26 and math.abs(z - 884) < 9
		if not north and not east and rng:NextNumber() > 0.1 then
			PartKit.block(model, CF(x, y + 1.6, z) * A(0, -angle, 0), V3(1.4, 2.6, 4.2), if index % 4 == 0 then P.ShrineMoss else P.ShrineStone)
			if index % 4 == 0 then
				PartKit.block(model, CF(x, y + 2.6, z) * A(0, -angle, 0), V3(2, 4.4, 2), P.ShrineStone)
			end
		end
	end
	Shrine.torii(model, CF(0, y + 0.3, 853), 25, 23)
	Shrine.hall(model, CF(0, y, 921), 24, 14, 10, { Lift = 2.2 })
	Shrine.altar(model, CF(0, y + 0.4, 903), Color3.fromRGB(196, 170, 255))
	for _, side in { -1, 1 } do
		Shrine.stoneLantern(model, CF(side * 9, y + 0.4, 857), 1.15)
		Shrine.stoneLantern(model, CF(side * 9, y + 0.4, 870), 1)
		Shrine.stoneLantern(model, CF(side * 13, y + 0.4, 908), 1.15)
		Shrine.garland(model, V3(side * 11, y + 14, 853), V3(side * 25, y + 9, 872), 4, 3)
	end
	Shrine.stoneLantern(model, CF(31, y, 875), 1)
	Shrine.stoneLantern(model, CF(31, y, 893), 1)
	Nature.broadTree(model, V3(-33, y - 0.5, 913), 34, rng, P.LeafSakura, P.BarkDead)
	Nature.broadTree(model, V3(33, y - 0.5, 916), 27, rng, P.LeafSakura, P.BarkDead)
	Nature.broadTree(model, V3(-38, y - 2, 872), 22, rng, P.LeafSakura, P.BarkDead)
	for _, spot in { V3(-28, y + 18, 905), V3(28, y + 15, 908) } do
		local emitter = PartKit.block(model, CF(spot), V3(22, 1, 22), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
		Particles.world(emitter, "Petals", { Rate = 7 })
	end
	local mist = PartKit.block(model, CF(0, y - 10, 830), V3(110, 2, 20), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(mist, "Mist", { Rate = 3 })
	-- Straw practice figure ring
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		PartKit.block(model, CF(-20 + math.cos(angle) * 5, y + 0.5, 869 + math.sin(angle) * 5) * A(0, -angle, 0), V3(1, 0.4, 2.2), P.TimberDark)
	end
	for _ = 1, 9 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = rng:NextNumber(36, 46)
		Nature.rock(model, V3(math.cos(angle) * distance, y - 1, 884 + math.sin(angle) * distance), rng:NextNumber(3, 7), rng)
	end
end

-- Lanterns, small gates and way-markers along a road.
local function roadside(root, ctx, id, spacing, build)
	for _, path in WorldLayout.Paths do
		if path.Id == id then
			local travelled, side = spacing / 2, 1
			for index = 1, #path.Points - 1 do
				local a, b = path.Points[index], path.Points[index + 1]
				local flat = V3(b.X - a.X, 0, b.Z - a.Z)
				local length = flat.Magnitude
				while travelled < length do
					local point = a:Lerp(b, travelled / length)
					local across = flat.Unit:Cross(Vector3.yAxis)
					local offset = point + across * side * (path.Width / 2 + 2.6)
					build(V3(offset.X, ctx.ground(offset.X, offset.Z), offset.Z), flat.Unit, side)
					side = -side
					travelled += spacing
				end
				travelled -= length
			end
		end
	end
end

local function pilgrimsPath(root, ctx)
	local model = PartKit.model(root, "PilgrimsDescent")
	local rng = Random.new(21)
	roadside(model, ctx, "PilgrimsDescent", 34, function(position, direction, side)
		if rng:NextNumber() < 0.82 then
			Shrine.stoneLantern(model, CFrame.lookAt(position, position + direction), rng:NextNumber(0.9, 1.1), rng:NextNumber() > 0.25)
		else
			Nature.rock(model, position, 4, rng)
		end
	end)
	-- A run of small gates where the road turns toward the village
	local gates = { V3(147, 88, 792), V3(152, 84, 776), V3(151, 80, 756), V3(144, 76, 742) }
	for index, gate in gates do
		local nextGate = gates[index + 1] or V3(132, 71, 722)
		Shrine.torii(model, facing(V3(gate.X, ctx.ground(gate.X, gate.Z), gate.Z), nextGate), 15, 13, { Rope = false })
	end
	roadside(model, ctx, "AshgateNorth", 24, function(position, direction)
		Village.lamp(model, CFrame.lookAt(position, position + direction) * A(0, rad(90), 0), nil, 11)
	end)
	roadside(model, ctx, "CastleRoad", 22, function(position, direction, side)
		Gothic.brazier(model, position, 1.1)
	end)
	for _, id in { "WestRoad", "EastRoad" } do
		roadside(model, ctx, id, 88, function(position, direction)
			if math.abs(position.X) < 600 then
				if rng:NextNumber() < 0.6 then
					Gothic.torch(model, position)
				else
					Gothic.mourner(model, CFrame.lookAt(position, position + direction), 0.9)
				end
			end
		end)
	end
	roadside(model, ctx, "NorthRoad", 52, function(position, direction)
		if rng:NextNumber() < 0.5 then
			Gothic.pillar(model, position, rng:NextNumber(6, 13), 1.5, { Broken = true })
		else
			Gothic.torch(model, position, Color3.fromRGB(150, 176, 255))
		end
	end)
end

--------------------------------------------------------------------------------
local function ashgate(root, ctx)
	local model = PartKit.model(root, "Ashgate")
	local rng = Random.new(31)
	local y = 34
	-- Square
	PartKit.cylinder(model, CF(0, y - 1, 468), 27, 2.4, P.KeepPaving)
	PartKit.cylinder(model, CF(0, y - 0.9, 468), 13, 2.5, P.KeepFloor)
	-- Fountain with a headless king: water still runs black
	PartKit.cylinder(model, CF(0, y + 1, 468), 8, 2.4, P.KeepTrim)
	PartKit.cylinder(model, CF(0, y + 1.3, 468), 6.9, 2.2, PartKit.with(P.Water, { Color = Color3.fromRGB(70, 84, 150) }))
	PartKit.cylinder(model, CF(0, y + 3, 468), 1.7, 6, P.KeepDark)
	Gothic.knightStatue(model, CF(0, y + 4.6, 468) * A(0, rad(180), 0), 0.62, { Broken = true })
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2 + rad(22)
		Village.lamp(model, CFrame.lookAt(V3(math.cos(angle) * 25, y + 0.2, 468 + math.sin(angle) * 25), V3(0, y, 468)), nil, 12)
	end
	local poles = {}
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local point = V3(math.cos(angle) * 22, y, 468 + math.sin(angle) * 22)
		PartKit.cylinder(model, CF(point + V3(0, 8, 0)), 0.35, 16, P.Timber)
		table.insert(poles, point + V3(0, 15.4, 0))
	end
	for index = 1, 4 do
		Shrine.garland(model, poles[index], poles[index % 4 + 1], 5, 3.4)
	end

	-- Living houses near the square: smithy, apothecary, inn, elder's house
	Village.house(model, facing(V3(-44, y, 486), V3(0, y, 486)), 22, 26, { Lit = true, Floors = 2, Seed = 3 }) -- The Last Lantern (inn)
	Village.house(model, facing(V3(44, y, 452), V3(0, y, 452)), 20, 20, { Lit = true, Seed = 5, Plaster = P.Plaster }) -- apothecary
	Village.house(model, facing(V3(-43, y, 450), V3(0, y, 450)), 17, 18, { Lit = true, Seed = 9 })
	-- Smithy: open forge under a lean-to
	local forge = V3(43, y, 487)
	PartKit.block(model, CF(forge + V3(4, 0.3, 0)), V3(20, 1.4, 22), P.Foundation)
	PartKit.block(model, CF(forge + V3(13, 7, 0)), V3(1.4, 14, 22), P.KeepStone)
	for _, z in { -10, 10 } do
		PartKit.block(model, CF(forge + V3(-5, 5.6, z)), V3(1, 11, 1), P.Timber)
		PartKit.block(model, CF(forge + V3(4, 7, z)), V3(18, 1, 1), P.Timber)
	end
	PartKit.block(model, CF(forge + V3(4, 13.4, 0)) * A(0, 0, rad(16)), V3(22, 1, 25), P.RoofSlate)
	PartKit.block(model, CF(forge + V3(10, 3.4, 0)), V3(5, 6, 8), P.Foundation)
	PartKit.block(model, CF(forge + V3(11, 13, 0)), V3(4, 18, 5), P.Foundation)
	local coals = PartKit.block(model, CF(forge + V3(8, 5, 0)), V3(2.4, 0.8, 5), P.Magma)
	Particles.world(coals, "Fire", { Rate = 18 })
	Particles.world(coals, "Embers", { Rate = 10 })
	local heat = PartKit.light(coals, Color3.fromRGB(255, 130, 60), 2.6, 34, false)
	heat:AddTag("FlickerLight")
	coals:SetAttribute("Ambient", "Forge")
	coals:AddTag("AmbientSound")
	PartKit.block(model, CF(forge + V3(1, 2.2, 1)), V3(1.8, 2.6, 1.6), P.Timber) -- anvil
	PartKit.block(model, CF(forge + V3(1, 3.9, 1)), V3(1.5, 1, 3.6), P.Iron)
	for index = 1, 5 do
		PartKit.block(model, CF(forge + V3(12, 7, -8 + index * 1.2)) * A(0, 0, 0.1), V3(0.2, 5, 0.4), P.Iron)
	end

	-- Outer ring: burnt and collapsed homes
	local ruins = {
		{ -58, 520, 20, 22, 0.55 }, { 58, 524, 18, 24, 0.75 }, { -78, 470, 20, 20, 0.85 }, { 80, 486, 22, 20, 0.6 },
		{ -72, 430, 18, 22, 0.45 }, { 74, 432, 20, 24, 0.9 }, { -30, 540, 16, 18, 0.7 }, { 32, 546, 18, 18, 0.4 },
		{ -38, 404, 18, 20, 0.65 }, { 40, 404, 16, 20, 0.8 },
	}
	for index, spot in ruins do
		local position = V3(spot[1], ctx.ground(spot[1], spot[2]), spot[2])
		Village.house(model, facing(position, V3(0, 0, 468)) * A(0, rng:NextNumber(-0.25, 0.25), 0), spot[3], spot[4], { Ruin = spot[5], Seed = index * 13, Chimney = index % 2 == 0 })
		if spot[5] > 0.6 then
			Gothic.rubble(model, position, 13, 7, P.PlasterCold, rng)
		end
	end
	-- Bell tower of the ruined chapel
	Gothic.squareTower(model, V3(-88, ctx.ground(-88, 502), 502), 13, 40, { RoofHeight = 24, Pinnacle = 8, WindowColumns = { 0 } })
	Gothic.hall(model, CF(-88, ctx.ground(-88, 525), 525) * A(0, rad(180), 0), 17, 30, 15, { Hollow = true, Roofless = true, Rise = 11 })
	-- North gate toward the bridge, half fallen
	Gothic.arch(model, CF(0, 34, 392), 17, 21, 6, P.KeepStone)
	Gothic.wall(model, V3(-13, 34, 392), V3(-46, 34, 392), 15, 5, { Windows = false, Flip = true })
	Gothic.wall(model, V3(46, 34, 392), V3(13, 34, 392), 11, 5, { Windows = false, Flip = true, Crenels = false })
	Gothic.rubble(model, V3(52, 34, 394), 9, 12, P.KeepStone, rng)
	Gothic.banner(model, CF(-13.5, 53, 388.4), 5, 13, P.BannerCrimson)
	-- Market
	Village.stall(model, facing(V3(-15, y, 500), V3(0, y, 500)) * A(0, 0, 0), P.Canvas, rng)
	Village.stall(model, facing(V3(16, y, 508), V3(0, y, 508)), P.CanvasBlue, rng)
	Village.stall(model, facing(V3(-15, y, 520), V3(0, y, 520)), P.CanvasBlue, rng)
	Village.cart(model, CF(14, y, 528) * A(0, 0.6, 0), true)
	Village.board(model, facing(V3(17, y, 445), V3(0, y, 455)))
	Village.well(model, V3(-22, y, 428))
	for _, spot in { V3(-30, y, 498), V3(29, y, 496), V3(27, y, 436), V3(-26, y, 512), V3(24, y, 520) } do
		Village.crate(model, CF(spot) * A(0, rng:NextNumber(0, 3), 0), rng:NextNumber(2.4, 3.4))
		Village.barrel(model, spot + V3(rng:NextNumber(-4, 4), 0, 3.4))
	end
	Village.cart(model, CF(-24, y, 412) * A(0, 2.2, 0), false)
	-- Barricade on the south road
	for index = -2, 2 do
		if index ~= 0 then
			PartKit.rod(model, V3(index * 6, y - 1, 562), V3(index * 6 + 2, y + 6, 558), 0.5, P.TimberDark)
			PartKit.rod(model, V3(index * 6 + 2, y - 1, 562), V3(index * 6, y + 6, 558), 0.5, P.TimberDark)
		end
	end
	for _ = 1, 9 do
		local angle, distance = rng:NextNumber(0, 6.28), rng:NextNumber(92, 120)
		local x, z = math.cos(angle) * distance, 470 + math.sin(angle) * distance
		Nature.deadTree(model, V3(x, ctx.ground(x, z), z), rng:NextNumber(16, 26), rng)
	end
	local smoke = PartKit.block(model, CF(76, 46, 434), V3(8, 1, 8), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(smoke, "Smoke", { Rate = 5 })
end

local function graveyard(root, ctx)
	local model = PartKit.model(root, "WeepingYard")
	local rng = Random.new(41)
	local cx, cy, cz = -236, 41, 436
	for row = -3, 3 do
		for column = -4, 4 do
			local x, z = cx + column * 9 + rng:NextNumber(-1.6, 1.6), cz + row * 11 + rng:NextNumber(-1.6, 1.6)
			if math.abs(column) > 0 and not (column >= 1 and column <= 3 and row <= -2) and rng:NextNumber() > 0.2 then
				Village.gravestone(model, CF(x, ctx.ground(x, z), z) * A(0, rad(180) + rng:NextNumber(-0.1, 0.1), 0), rng)
			end
		end
	end
	-- Mausoleum
	Gothic.hall(model, CF(cx + 20, cy, cz - 34) * A(0, rad(180), 0), 18, 22, 13, { Hollow = true, Rise = 10, Glass = P.DarkVoid })
	Gothic.mourner(model, CF(cx + 6, cy, cz - 20) * A(0, rad(180), 0), 1.4)
	Gothic.mourner(model, CF(cx + 34, cy, cz - 20) * A(0, rad(180), 0), 1.4)
	Gothic.knightStatue(model, CF(cx, cy, cz) * A(0, rad(-90), 0), 0.8, {})
	for index = 0, 13 do
		local angle = index / 14 * math.pi * 2
		local x, z = cx + math.cos(angle) * 50, cz + math.sin(angle) * 46
		if x < cx + 44 then
			PartKit.block(model, CF(x, ctx.ground(x, z) + 3, z) * A(0, -angle, 0), V3(1.4, 7, 1.4), P.KeepDark)
			PartKit.cone(model, CF(x, ctx.ground(x, z) + 6.5, z), 1.2, 2, 4, P.KeepTrim)
			local nextAngle = (index + 1) / 14 * math.pi * 2
			local x2, z2 = cx + math.cos(nextAngle) * 50, cz + math.sin(nextAngle) * 46
			if x2 < cx + 44 and rng:NextNumber() > 0.15 then
				for _, h in { 1.4, 4.6 } do
					PartKit.bar(model, V3(x, ctx.ground(x, z) + h, z), V3(x2, ctx.ground(x2, z2) + h, z2), 0.25, 0.3, P.Iron)
				end
			end
		end
	end
	for _, spot in { V3(-20, 0, 30), V3(-34, 0, -26), V3(38, 0, 22), V3(-6, 0, -44) } do
		local x, z = cx + spot.X, cz + spot.Z
		Nature.deadTree(model, V3(x, ctx.ground(x, z), z), rng:NextNumber(20, 32), rng)
	end
	for _, spot in { V3(-4, 0, 14), V3(4, 0, -14), V3(20, 0, -20) } do
		Gothic.brazier(model, V3(cx + spot.X, cy, cz + spot.Z), 0.9, true, Color3.fromRGB(110, 160, 255))
	end
	local mist = PartKit.block(model, CF(cx, cy + 1, cz), V3(80, 1, 70), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(mist, "Mist", { Rate = 5 })
end

local function farmstead(root, ctx)
	local model = PartKit.model(root, "BarrowFarm")
	local rng = Random.new(51)
	local cx, cy, cz = 236, 40, 560
	Village.windmill(model, CF(cx + 24, cy, cz - 26) * A(0, rad(130), 0))
	Village.house(model, facing(V3(cx - 18, cy, cz - 22), V3(cx, cy, cz)), 20, 26, { Ruin = 0.4, Seed = 91 })
	Gothic.rubble(model, V3(cx - 10, cy, cz - 8), 9, 7, P.Planks, rng)
	-- Hay and tilled rows
	for index = 1, 6 do
		PartKit.cylinder(model, CF(cx - 20 + index * 7, cy + 1.7, cz + 26 + (index % 2) * 4) * A(0, rng:NextNumber(0, 3), rad(90)), 1.9, 3.6, P.Straw)
	end
	for index = 0, 6 do
		PartKit.block(model, CF(cx + 24 - index * 4.4, cy + 0.1, cz + 6), V3(2, 0.8, 30), PartKit.style(Enum.Material.Mud, 74, 62, 58))
	end
	-- Scarecrow
	PartKit.block(model, CF(cx + 14, cy + 4, cz + 8), V3(0.4, 8, 0.4), P.TimberDark)
	PartKit.block(model, CF(cx + 14, cy + 5.8, cz + 8), V3(6, 0.4, 0.4), P.TimberDark)
	PartKit.block(model, CF(cx + 14, cy + 5, cz + 8), V3(2.2, 2.8, 1), PartKit.with(P.Canvas, {}))
	PartKit.ball(model, V3(cx + 14, cy + 7.6, cz + 8), 0.9, P.Straw)
	Village.fence(model, {
		V3(cx - 40, ctx.ground(cx - 40, cz + 14), cz + 14), V3(cx - 34, ctx.ground(cx - 34, cz + 38), cz + 38),
		V3(cx, ctx.ground(cx, cz + 44), cz + 44), V3(cx + 36, ctx.ground(cx + 36, cz + 32), cz + 32),
		V3(cx + 44, ctx.ground(cx + 44, cz), cz),
	}, true, rng)
	Village.cart(model, CF(cx - 4, cy, cz + 2) * A(0, 1.1, 0), true)
	Nature.broadTree(model, V3(cx - 34, ctx.ground(cx - 34, cz), cz), 30, rng, P.LeafAutumn, P.BarkDead)
end

--------------------------------------------------------------------------------
local function bridge(root, ctx)
	local model = PartKit.model(root, "BridgeOfSighs")
	local rng = Random.new(61)
	local south, north, deckY = 356, 228, 40
	local length = south - north
	PartKit.block(model, CF(0, deckY - 1.4, (south + north) / 2), V3(21, 3, length), P.KeepPaving)
	PartKit.block(model, CF(0, deckY - 3.6, (south + north) / 2), V3(19, 2, length), P.KeepDark)
	for _, side in { -1, 1 } do
		PartKit.block(model, CF(side * 10, deckY + 1.6, (south + north) / 2), V3(1.6, 3.2, length), P.KeepStone)
		PartKit.block(model, CF(side * 10, deckY + 3.4, (south + north) / 2), V3(2.4, 0.7, length), P.KeepTrim)
	end
	-- Three pointed spans on two river piers
	local piers = { 316, 268 }
	for _, z in piers do
		PartKit.block(model, CF(0, 14, z), V3(22, 46, 11), P.KeepStone)
		PartKit.block(model, CF(0, 2, z), V3(27, 18, 16), P.KeepDark)
		for _, side in { -1, 1 } do
			PartKit.block(model, CF(side * 13, 18, z), V3(6, 40, 6), P.KeepStone)
			PartKit.cone(model, CF(side * 13, 38, z), 4.2, 9, 4, P.KeepTrim)
			Gothic.mourner(model, CF(side * 10.6, deckY + 3.6, z) * A(0, side * rad(90), 0), 1.05)
		end
	end
	for _, z in { 316 + 24, 292, 268 - 24 } do
		for _, side in { -1, 1 } do
			for index = 1, 5 do
				local angle = index / 6 * rad(62)
				local offset = 19 - math.cos(angle) * 0 - (1 - math.cos(angle)) * 26
				PartKit.block(
					model,
					CF(0, deckY - 25 + math.sin(angle) * 23, z + side * offset) * A(-side * (angle - rad(6)), 0, 0),
					V3(18, 6.4, 3.2),
					if index % 2 == 0 then P.KeepStone else P.KeepTrim
				)
			end
		end
	end
	for index = 0, 3 do
		local z = south - 16 - index * 32
		for _, side in { -1, 1 } do
			Village.lamp(model, CF(side * 9, deckY, z) * A(0, side * rad(-90), 0) * A(0, rad(180), 0), Color3.fromRGB(150, 172, 255), 13)
		end
	end
	for _, z in { south - 2, north + 2 } do
		for _, side in { -1, 1 } do
			PartKit.block(model, CF(side * 12, deckY + 5, z), V3(6, 18, 6), P.KeepStone)
			PartKit.block(model, CF(side * 12, deckY + 14.6, z), V3(7.4, 1.4, 7.4), P.KeepTrim)
			Gothic.brazier(model, V3(side * 12, deckY + 15.2, z), 0.9)
		end
	end
	Gothic.rubble(model, V3(6, deckY + 0.2, 300), 4, 4, P.KeepStone, rng)
	local mist = PartKit.block(model, CF(0, 12, 292), V3(150, 1, 30), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(mist, "Mist", { Rate = 5 })

	-- The Drowned Undercroft: a flooded chapel cut into the northern bank below the bridge
	local undercroft = PartKit.model(root, "Undercroft")
	local cave = V3(-86, 14, 262)
	ctx.terrain:FillBlock(CF(cave + V3(0, 6, -4)), V3(36, 20, 38), Enum.Material.Air)
	ctx.terrain:FillBlock(CF(cave + V3(0, 5, 22)), V3(14, 14, 22), Enum.Material.Air)
	PartKit.block(undercroft, CF(cave + V3(0, -3.4, -4)), V3(38, 3, 40), P.KeepFloor)
	PartKit.block(undercroft, CF(cave + V3(0, 16.6, -4)), V3(38, 2.4, 40), P.KeepDark)
	PartKit.block(undercroft, CF(cave + V3(0, 6, -23.4)), V3(38, 20, 2), P.KeepStone)
	for _, side in { -1, 1 } do
		PartKit.block(undercroft, CF(cave + V3(side * 18, 6, -4)), V3(2, 20, 40), P.KeepStone)
		PartKit.block(undercroft, CF(cave + V3(side * 12.5, 6, 15)), V3(12, 20, 2), P.KeepStone)
		for index = 0, 2 do
			Gothic.pillar(undercroft, cave + V3(side * 10, -1.9, -16 + index * 11), 14, 1.2)
		end
		Gothic.brazier(undercroft, cave + V3(side * 14, -1.9, -18), 0.8, true, Color3.fromRGB(110, 170, 255))
	end
	Gothic.arch(undercroft, CF(cave + V3(0, -2, 15)), 11, 13, 3)
	Gothic.rose(undercroft, CF(cave + V3(0, 9, -22)) * A(0, rad(180), 0), 4.4, P.WindowMoon)
	PartKit.block(undercroft, CF(cave + V3(0, -1.6, -8)), V3(34, 0.5, 26), PartKit.with(P.Water, { Color = Color3.fromRGB(60, 96, 180) }))
end

--------------------------------------------------------------------------------
local function keep(root, ctx)
	local y = 64
	local walls = PartKit.model(root, "KeepWalls")
	local rng = Random.new(71)
	local W, S, N = 125, 150, -105
	-- Curtain wall
	Gothic.wall(walls, V3(-W, y, S), V3(-36, y, S), 34, 8, { Flip = true })
	Gothic.wall(walls, V3(36, y, S), V3(W, y, S), 34, 8, { Flip = true })
	Gothic.wall(walls, V3(-W, y, S), V3(-W, y, N), 34, 8, {})
	Gothic.wall(walls, V3(W, y, S), V3(W, y, N), 34, 8, { Flip = true })
	Gothic.wall(walls, V3(-W, y, N), V3(W, y, N), 34, 8, {})
	Gothic.tower(walls, V3(-W, y, S), 15, 62, { RoofHeight = 46, Lantern = 13 })
	Gothic.tower(walls, V3(W, y, S), 15, 66, { RoofHeight = 48, Lantern = 13 })
	Gothic.tower(walls, V3(-W, y, N), 14, 74, { RoofHeight = 48 })
	Gothic.tower(walls, V3(W, y, N), 14, 58, { Ruined = true })
	Gothic.tower(walls, V3(-W, y, 24), 11, 54, { RoofHeight = 36 })
	Gothic.tower(walls, V3(W, y, 24), 11, 50, { Ruined = true })
	Gothic.tower(walls, V3(-78, y, S), 9, 48, { RoofHeight = 32 })
	Gothic.tower(walls, V3(78, y, S), 9, 48, { RoofHeight = 32 })

	-- Gatehouse
	local gate = PartKit.model(root, "Gatehouse")
	for _, side in { -1, 1 } do
		Gothic.tower(gate, V3(side * 25, y, S), 14, 76, { RoofHeight = 56, Lantern = 16, LitAll = true, Glass = P.WindowVoid })
		Gothic.banner(gate, CF(side * 25, y + 58, S + 14.8) * A(0, rad(180), 0), 9, 30, P.BannerCrimson)
		Gothic.brazier(gate, V3(side * 14, y + 0.2, S + 14), 1.3)
	end
	Gothic.arch(gate, CF(0, y, S), 20, 27, 16, P.KeepStone)
	PartKit.block(gate, CF(0, y + 40, S), V3(30, 18, 15), P.KeepStone)
	PartKit.block(gate, CF(0, y + 49.6, S), V3(34, 1.6, 19), P.KeepTrim)
	for index = -2, 2 do
		PartKit.block(gate, CF(index * 6.6, y + 52, S + 8.6), V3(3.6, 3.6, 1.4), P.KeepStone)
	end
	Gothic.rose(gate, CF(0, y + 40.6, S + 7.6) * A(0, rad(180), 0), 6.4, P.WindowVoid)
	-- Raised portcullis
	for index = -4, 4 do
		PartKit.block(gate, CF(index * 2.2, y + 25, S - 3), V3(0.5, 14, 0.5), P.Iron)
		PartKit.cone(gate, CF(index * 2.2, y + 18, S - 3) * A(rad(180), 0, 0), 0.42, 1.4, 4, P.Iron)
	end
	for index = 0, 2 do
		PartKit.block(gate, CF(0, y + 20 + index * 4, S - 3), V3(20, 0.5, 0.6), P.Iron)
	end

	-- Courtyard
	local court = PartKit.model(root, "KeepCourtyard")
	PartKit.block(court, CF(0, y - 0.6, 100), V3(30, 1.6, 96), P.KeepPaving)
	PartKit.block(court, CF(0, y - 0.7, 96), V3(150, 1.6, 26), P.KeepPaving)
	Gothic.knightStatue(court, CF(-36, y, 98) * A(0, rad(180), 0), 1.7, { Eyes = P.WindowVoid })
	Gothic.knightStatue(court, CF(36, y, 98) * A(0, rad(180), 0), 1.7, { Eyes = P.WindowVoid, Broken = true })
	for index = 0, 2 do
		for _, side in { -1, 1 } do
			Gothic.brazier(court, V3(side * 17, y + 0.2, 132 - index * 28), 1.2)
		end
	end
	-- Ruined chapel (west) and armoury (east)
	Gothic.hall(court, CF(-84, y, 82) * A(0, rad(-90), 0), 28, 52, 24, { Hollow = true, Roofless = true, Rise = 20, Glass = P.WindowMoon })
	Gothic.rubble(court, V3(-80, y, 80), 14, 14, P.KeepStone, rng)
	Gothic.mourner(court, CF(-102, y, 82) * A(0, rad(-90), 0), 1.5)
	Gothic.hall(court, CF(86, y, 78) * A(0, rad(90), 0), 26, 46, 20, { Rise = 17 })
	for index = 1, 4 do
		local rack = CF(60, y, 58 + index * 9) * A(0, rad(90), 0)
		PartKit.block(court, rack * CF(0, 2.6, 0), V3(5, 0.4, 0.5), P.Timber)
		for blade = -1, 1 do
			PartKit.block(court, rack * CF(blade * 1.5, 2.8, -0.4) * A(0.16, 0, 0), V3(0.35, 5, 0.14), P.Iron)
		end
	end
	for _, spot in { V3(-108, y, 128), V3(104, y, 122), V3(-60, y, 128), V3(108, y, 44), V3(-108, y, 44) } do
		Nature.deadTree(court, spot, rng:NextNumber(20, 30), rng)
	end
	Gothic.rubble(court, V3(100, y, 20), 14, 16, P.KeepStone, rng)
	Village.cart(court, CF(48, y, 126) * A(0, 0.8, 0), true)

	-- Inner terrace: the throne plateau
	local terrace = PartKit.model(root, "ThroneTerrace")
	local ty = 76
	PartKit.block(terrace, CF(0, (y + ty) / 2 - 2, -36), V3(150, ty - y + 4, 124), P.KeepDark)
	PartKit.block(terrace, CF(0, ty - 0.6, -36), V3(154, 1.4, 128), P.KeepTrim)
	Gothic.stairs(terrace, CF(0, y, 60) * A(0, 0, 0), 40, 12, 34, P.KeepTrim, 15)
	for _, side in { -1, 1 } do
		PartKit.block(terrace, CF(side * 23, y + 7, 43), V3(6, 15, 36), P.KeepStone)
		PartKit.block(terrace, CF(side * 23, y + 15, 43), V3(7.4, 1.4, 37), P.KeepTrim)
		Gothic.knightStatue(terrace, CF(side * 23, y + 15.6, 54) * A(0, rad(180), 0), 0.8, { Eyes = P.WindowVoid })
		Gothic.brazier(terrace, V3(side * 23, y + 15.6, 34), 1.2)
		-- Balustrade along the terrace edge
		for index = 0, 5 do
			PartKit.block(terrace, CF(side * (32 + index * 8), ty + 1.8, 27), V3(6.6, 3.4, 1.6), P.KeepStone)
		end
	end
	-- Entrance arch of the arena
	Gothic.arch(terrace, CF(0, ty, 18), 24, 25, 5, P.KeepStone)
	-- Arena floor: polished slate with an eclipse inlay
	local arena = WorldLayout.Arenas.Aldric
	local c = arena.Center
	PartKit.cylinder(terrace, CF(c.X, ty + 0.05, c.Z), arena.Radius, 0.7, P.MarbleDark)
	for _, ring in { { 48, 46.6 }, { 30, 29.2 }, { 14, 12.8 } } do
		PartKit.cylinder(terrace, CF(c.X, ty + 0.36 + (48 - ring[1]) * 0.002, c.Z), ring[1], 0.12, P.Gold)
		PartKit.cylinder(terrace, CF(c.X, ty + 0.38 + (48 - ring[1]) * 0.002, c.Z), ring[2], 0.12, P.MarbleDark)
	end
	for index = 0, 15 do
		PartKit.block(
			terrace,
			CF(c.X, ty + 0.46, c.Z) * A(0, index * rad(22.5), 0) * CF(0, 0, -(if index % 2 == 0 then 22 else 37.6)),
			V3(if index % 2 == 0 then 0.9 else 0.6, 0.1, if index % 2 == 0 then 13 else 14),
			PartKit.with(P.Gold, { Collide = false })
		)
	end
	-- Broken colonnade around the arena, open to the sky
	for index = 0, 13 do
		local angle = index / 14 * math.pi * 2 + rad(90) + rad(12.85)
		local x, z = c.X + math.cos(angle) * 55, c.Z + math.sin(angle) * 55
		local isFront = z > c.Z + 40 and math.abs(x) < 18
		local isBack = z < c.Z - 44 and math.abs(x) < 24
		if not isFront and not isBack then
			local broken = rng:NextNumber() < 0.5
			Gothic.pillar(terrace, V3(x, ty, z), if broken then rng:NextNumber(7, 18) else 28, 2.4, { Broken = broken })
		end
	end
	-- The crown window: a shattered stone ring that frames the Eclipse from the arena floor
	Exotic.ring(terrace, CF(0, ty + 29, -101), 18, 4.6, 26, { Style = P.KeepStone, Gap = 0.12, Rng = Random.new(5) })
	Exotic.ring(terrace, CF(0, ty + 29, -100), 14.6, 1.4, 26, { Style = P.Gold, Gap = 0.2, Rng = Random.new(8) })
	PartKit.block(terrace, CF(0, ty + 5, -101), V3(46, 11, 6), P.KeepStone)
	PartKit.block(terrace, CF(0, ty + 11, -101), V3(49, 1.4, 8), P.KeepTrim)
	for _, side in { -1, 1 } do
		PartKit.block(terrace, CF(side * 24, ty + 13, -101), V3(7, 27, 7), P.KeepStone)
		PartKit.cone(terrace, CF(side * 24, ty + 26.4, -101), 4.6, 17, 4, P.KeepRoofDark)
	end
	-- Throne
	for index = 0, 4 do
		PartKit.block(terrace, CF(0, ty + 0.5 + index * 1.1, -87 - index * 1.4), V3(26 - index * 3.4, 1.2, 17 - index * 1.4), if index % 2 == 0 then P.KeepTrim else P.KeepDark)
	end
	local throne = CF(0, ty + 5.4, -92) * A(0, rad(180), 0)
	PartKit.block(terrace, throne * CF(0, 1.6, 0), V3(5.4, 3.2, 4.6), P.MarbleDark)
	PartKit.block(terrace, throne * CF(0, 7.6, 2), V3(5.8, 14, 1), P.MarbleDark)
	for _, side in { -1, 1 } do
		PartKit.block(terrace, throne * CF(side * 3, 3.6, 0), V3(1, 5.4, 4.6), P.Gold)
		PartKit.block(terrace, throne * CF(side * 3.3, 9.6, 2), V3(0.8, 18, 1.2), P.Gold)
		PartKit.cone(terrace, throne * CF(side * 3.3, 18.6, 2), 0.8, 4, 4, P.Gold)
		Gothic.brazier(terrace, V3(side * 14, ty + 0.4, -78), 1.3, true, Color3.fromRGB(190, 100, 255))
		Gothic.banner(terrace, CF(side * 24, ty + 24, -97.2) * A(0, rad(180), 0), 5.4, 18, P.BannerIndigo)
	end
	for index = -2, 2 do
		PartKit.cone(terrace, throne * CF(index * 1.1, 14.6, 2), 0.5, 5 - math.abs(index) * 1.2, 4, P.Gold)
	end

	-- Twin spires behind the throne: the silhouette seen from everywhere in the valley
	local spires = persistent(root, "TwinSpires")
	Gothic.squareTower(spires, V3(-58, y, -86), 34, 168, { RoofHeight = 88, Pinnacle = 30, Finial = 18, WindowRows = { 0.2, 0.4, 0.66, 0.78 } })
	Gothic.squareTower(spires, V3(58, y, -88), 30, 136, { RoofHeight = 76, Pinnacle = 26, Finial = 16, WindowRows = { 0.24, 0.5, 0.74 } })
	for _, side in { -1, 1 } do
		Gothic.tower(spires, V3(side * 84, y, -72), 9, 92, { RoofHeight = 42 })
		Gothic.hall(spires, CF(side * 92, y, -30) , 24, 62, 40, { Rise = 24, Rose = true })
		Gothic.flyingButtress(spires, V3(side * 112, y, -86), V3(side * 74, y + 74, -86))
	end
	Gothic.tower(spires, V3(-86, y, 12), 8, 66, { RoofHeight = 34 })
	Gothic.tower(spires, V3(86, y, 12), 8, 60, { RoofHeight = 32 })
	-- Void cracks bleeding light through the plateau
	for index = 1, 7 do
		local angle = rng:NextNumber(0, 6.28)
		local distance = rng:NextNumber(18, 44)
		PartKit.block(
			terrace,
			CF(c.X + math.cos(angle) * distance, ty + 0.42, c.Z + math.sin(angle) * distance) * A(0, rng:NextNumber(0, 3), 0),
			V3(rng:NextNumber(0.2, 0.5), 0.1, rng:NextNumber(4, 11)),
			P.WindowVoid
		)
	end
end

--------------------------------------------------------------------------------
local function watchtower(root, ctx)
	local model = PartKit.model(root, "MournersWatch")
	local rng = Random.new(81)
	local base = V3(-330, 66, 40)
	Gothic.tower(model, base, 12, 58, { Ruined = true, Windows = 3 })
	-- External stair winding to the top
	local steps = 58
	for index = 1, steps do
		local angle = index / steps * math.pi * 4.6
		local h = index / steps * 59
		PartKit.block(model, CF(base + V3(math.cos(angle) * 15.4, h, math.sin(angle) * 15.4)) * A(0, -angle, 0), V3(7, 1.2, 3.8), P.KeepTrim)
	end
	PartKit.cylinder(model, CF(base + V3(0, 59.4, 0)), 12, 1.2, P.KeepFloor)
	Gothic.brazier(model, base + V3(0, 60, 5), 1.2, true, Color3.fromRGB(120, 160, 255))
	Gothic.mourner(model, CF(base + V3(18, 0, 22)) * A(0, rad(40), 0), 1.2)
	Gothic.rubble(model, base + V3(-14, 0, 14), 12, 12, P.KeepStone, rng)
	for index = 1, 3 do
		local angle = index * 2.1
		local x, z = base.X + math.cos(angle) * 30, base.Z + math.sin(angle) * 30
		Nature.deadTree(model, V3(x, ctx.ground(x, z), z), 22, rng)
	end
end

local function barracks(root, ctx)
	local model = PartKit.model(root, "OldBarracks")
	local rng = Random.new(91)
	local base = V3(300, 70, -40)
	Gothic.hall(model, CF(base + V3(0, 0, -18)) * A(0, rad(180), 0), 24, 34, 15, { Hollow = true, Rise = 14, Roofless = true })
	Gothic.squareTower(model, base + V3(-26, 0, -20), 12, 34, { RoofHeight = 20, Pinnacle = 7, WindowColumns = { 0 } })
	for index = -2, 2 do
		local x = base.X + index * 8
		PartKit.cylinder(model, CF(x, base.Y + 2.6, base.Z + 20), 0.3, 5, P.Timber)
		PartKit.block(model, CF(x, base.Y + 3.6, base.Z + 20), V3(3.6, 0.4, 0.4), P.Timber)
		PartKit.cylinder(model, CF(x, base.Y + 3.2, base.Z + 20), 0.8, 2.4, P.Straw)
	end
	for _, side in { -1, 1 } do
		-- Canvas tents
		local tent = CF(base + V3(side * 24, 0, 12)) * A(0, side * 0.5, 0)
		for _, s in { -1, 1 } do
			PartKit.block(model, tent * CF(s * 2.8, 3.6, 0) * A(0, 0, s * rad(36)), V3(0.25, 9, 11), if side > 0 then P.BannerCrimson else P.Canvas)
		end
		PartKit.block(model, tent * CF(0, 3.6, 5.4), V3(0.4, 7.4, 0.4), P.Timber)
		Gothic.banner(model, CF(base + V3(side * 14, 14, 2)), 4, 11, P.BannerCrimson)
		PartKit.cylinder(model, CF(base + V3(side * 14, 7, 2.4)), 0.3, 14, P.Timber)
	end
	Gothic.brazier(model, base + V3(0, 0, 6), 1.3)
	Gothic.rubble(model, base + V3(12, 0, -14), 10, 12, P.KeepStone, rng)
	for index = 1, 5 do
		Village.crate(model, CF(base + V3(-14 + index * 2.6, 0, -4 + (index % 2) * 3)) * A(0, index, 0), 2.6)
	end
end

local function descent(root, ctx)
	local model = PartKit.model(root, "TheDescent")
	local rng = Random.new(101)
	local shaft = WorldLayout.Descent
	local center = V3(shaft.X, 0, shaft.Z)
	-- Rim collar and pylons
	for index = 0, 31 do
		local angle = index / 32 * math.pi * 2
		local x, z = center.X + math.cos(angle) * 49, center.Z + math.sin(angle) * 49
		local gap = index >= 21 and index <= 24
		PartKit.block(model, CF(x, 51.6, z) * A(0, -angle, 0), V3(9, 3, 10.2), if index % 2 == 0 then P.KeepDark else P.KeepFloor)
		if not gap and index % 2 == 0 then
			PartKit.block(model, CF(center.X + math.cos(angle) * 46.4, 54, center.Z + math.sin(angle) * 46.4) * A(0, -angle, 0), V3(1.6, 3.4, 9), P.KeepStone)
		end
	end
	local lintel = {}
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2 + rad(30)
		local base = V3(center.X + math.cos(angle) * 58, 51, center.Z + math.sin(angle) * 58)
		Exotic.pylon(model, base, 40, 7, P.DeepGlow)
		table.insert(lintel, base + V3(0, 38, 0))
	end
	-- Chains meet over the abyss and hold an extinguished sun
	local heart = V3(center.X, 74, center.Z)
	for _, anchor in lintel do
		Exotic.chain(model, anchor, heart:Lerp(anchor, 0.16), 2.6)
	end
	Exotic.ring(model, CF(heart) * A(rad(90), 0, 0), 10, 2, 18, { Style = P.DeepBronze, Glow = P.DeepGlow })
	Exotic.ring(model, CF(heart), 7, 1.2, 14, { Style = P.DeepBronze })
	-- Stair spiralling down the wall
	local turns, segments = 3.1, 78
	local radius = 40.4
	local top, bottom = 52.4, shaft.BottomY + 1
	for index = 0, segments - 1 do
		local t0, t1 = index / segments, (index + 1) / segments
		local a0, a1 = rad(-90) + t0 * turns * math.pi * 2, rad(-90) + t1 * turns * math.pi * 2
		local p0 = center + V3(math.cos(a0) * radius, top + (bottom - top) * t0, math.sin(a0) * radius)
		local p1 = center + V3(math.cos(a1) * radius, top + (bottom - top) * t1, math.sin(a1) * radius)
		PartKit.bar(model, p0, p1 + (p1 - p0).Unit * 0.8, 10.6, 1.4, if index % 2 == 0 then P.KeepFloor else P.DeepStone)
		local inner = V3(math.cos((a0 + a1) / 2), 0, math.sin((a0 + a1) / 2))
		if index % 6 == 3 then
			local post = center + inner * (radius - 4.6) + V3(0, (p0.Y + p1.Y) / 2, 0)
			PartKit.cylinder(model, CF(post + V3(0, 3, 0)), 0.3, 7, P.DeepBronze)
			local lamp = PartKit.ball(model, post + V3(0, 6.8, 0), 0.8, P.DeepGlow)
			PartKit.light(lamp, P.DeepGlow.Color, 1.6, 30, false)
		end
		if index % 13 == 6 then
			Exotic.pylon(model, center + inner * 45.6 + V3(0, p0.Y - 22, 0), 44, 5, P.DeepGlow)
		end
	end
	-- Landing platform from the rim onto the first step
	PartKit.block(model, CF(center.X, 51.6, center.Z - 45), V3(16, 2, 12), P.KeepFloor)
	Gothic.arch(model, CF(center.X, 52, center.Z - 60), 14, 18, 4, P.DeepStone, P.DeepBronze)
	Gothic.rubble(model, V3(center.X - 56, 51, center.Z + 24), 8, 9, P.KeepStone, rng)
end

local function windspire(root, ctx)
	local model = persistent(root, "Windspire")
	local rng = Random.new(111)
	local base = V3(0, 140, -500)
	PartKit.cylinder(model, CF(base + V3(0, -0.4, 0)), 34, 2, P.SkyPaving)
	PartKit.cylinder(model, CF(base + V3(0, 0.2, 0)), 22, 1.6, P.SkyMarbleBlue)
	for index = 0, 9 do
		local angle = index / 10 * math.pi * 2 + rad(18)
		local broken = rng:NextNumber() < 0.45
		Exotic.skyColumn(model, base + V3(math.cos(angle) * 28, 0.4, math.sin(angle) * 28), if broken then rng:NextNumber(5, 12) else 20, 1.7, broken)
	end
	for _, side in { -1, 1 } do
		Exotic.wingedStatue(model, CF(base + V3(side * 14, 0.8, 20)) * A(0, rad(180), 0), 1.1, side > 0)
	end
	-- The spire itself: an open lattice needle that hums in the wind
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local foot = base + V3(math.cos(angle) * 11, 0, -40 + math.sin(angle) * 11)
		local waist = base + V3(math.cos(angle + 0.9) * 13, 60, -40 + math.sin(angle + 0.9) * 13)
		local head = base + V3(math.cos(angle + 1.8) * 9, 128, -40 + math.sin(angle + 1.8) * 9)
		PartKit.rod(model, foot, waist, 1.5, P.SkyMarble)
		PartKit.rod(model, waist, head, 1.2, P.SkyMarble)
		PartKit.rod(model, head, base + V3(math.cos(angle + 2.4) * 12, 158, -40 + math.sin(angle + 2.4) * 12), 0.8, P.SkyGold)
	end
	for index = 1, 5 do
		Exotic.halo(model, CF(base + V3(0, index * 26, -40)), 14.4 - index * 0.6, 18, P.SkyGold, if index % 2 == 0 then 14 else -10)
	end
	PartKit.cylinder(model, CF(base + V3(0, 0.6, -40)), 19, 1.4, P.SkyMarbleBlue)
end

--------------------------------------------------------------------------------
-- Woodland, rocks and ruins between landmarks.
local function wilds(root, ctx)
	local model = PartKit.model(root, "Wilds")
	local rng = Random.new(121)
	local pines, dead, rocks = 0, 0, 0
	for gx = -520, 520, 44 do
		for gz = -470, 840, 44 do
			local x, z = gx + rng:NextNumber(-18, 18), gz + rng:NextNumber(-18, 18)
			local density = math.noise(x / 170, z / 170, 77.7)
			local info = ctx.site(x, z)
			if info.Free and info.Slope < 0.85 and rng:NextNumber() < 0.42 + density then
				local y = info.Height
				if z < 330 and rng:NextNumber() < 0.5 or z > 560 and rng:NextNumber() < 0.75 then
					Nature.pine(model, V3(x, y, z), rng:NextNumber(24, 46), rng, if rng:NextNumber() < 0.4 then P.PineDark else P.Pine)
					pines += 1
				elseif rng:NextNumber() < 0.42 then
					Nature.deadTree(model, V3(x, y, z), rng:NextNumber(16, 30), rng)
					dead += 1
				else
					Nature.rock(model, V3(x, y, z), rng:NextNumber(4, 12), rng)
					rocks += 1
				end
			end
		end
	end
	-- Lonely ruins that make detours worthwhile
	local ruins = { { -170, 640 }, { 330, 470 }, { -420, 320 }, { 420, 60 }, { -200, -60 }, { 210, -190 }, { -190, -280 }, { 150, -380 }, { -440, 60 } }
	for index, spot in ruins do
		local x, z = spot[1], spot[2]
		local y = ctx.ground(x, z)
		local turn = rng:NextNumber(0, 6)
		if index % 3 == 1 then
			Gothic.arch(model, CF(x, y - 1, z) * A(0, turn, 0), 14, 19, 4)
			for _, side in { -1, 1 } do
				local p = (CF(x, 0, z) * A(0, turn, 0) * CF(side * 20, 0, 0)).Position
				Gothic.pillar(model, V3(p.X, ctx.ground(p.X, p.Z), p.Z), rng:NextNumber(5, 11), 1.6, { Broken = true })
			end
		elseif index % 3 == 2 then
			for step = 0, 5 do
				local angle = step / 6 * math.pi * 2
				local px, pz = x + math.cos(angle) * 14, z + math.sin(angle) * 14
				Nature.monolith(model, V3(px, ctx.ground(px, pz), pz), rng:NextNumber(9, 15), rng, P.KeepTrim, P.WindowMoon)
			end
		else
			Gothic.tower(model, V3(x, y, z), 7, 22, { Ruined = true, Windows = 2, WindowRows = { 0.5 } })
			Gothic.rubble(model, V3(x + 9, y, z + 6), 9, 9, P.KeepStone, rng)
		end
	end
	ctx.log(`Fallen Kingdom wilds: {pines} pines, {dead} dead trees, {rocks} rocks`)
end

function Region.build(root, ctx)
	firstLight(root, ctx)
	pilgrimsPath(root, ctx)
	ashgate(root, ctx)
	ctx.yield()
	graveyard(root, ctx)
	farmstead(root, ctx)
	bridge(root, ctx)
	ctx.yield()
	keep(root, ctx)
	ctx.yield()
	watchtower(root, ctx)
	barracks(root, ctx)
	descent(root, ctx)
	windspire(root, ctx)
	ctx.yield()
	wilds(root, ctx)
end

return Region
