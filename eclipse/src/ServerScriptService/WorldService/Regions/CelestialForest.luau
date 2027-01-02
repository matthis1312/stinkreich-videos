--!nonstrict
--[[
	REGION 2 - THE CELESTIAL FOREST
	Moongate, Elderlight the world tree, the Moonwell, three star shrines, the Veil of Stars
	waterfall with the Hollow Root behind it, and Starfall Glade where Cernwyn waits.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
local Kits = script.Parent.Parent.Kits
local P = require(Kits.Palette)
local Gothic = require(Kits.Gothic)
local Shrine = require(Kits.Shrine)
local Nature = require(Kits.Nature)
local Exotic = require(Kits.Exotic)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Region = {}

local TEAL = { Leaf = P.LeafTeal, Glow = P.LeafGlow }
local VIOLET = { Leaf = P.LeafViolet, Glow = P.LeafGlowViolet }

local function facing(position, target)
	return CFrame.lookAt(position, V3(target.X, position.Y, target.Z))
end

local function emitter(parent, position, size, preset, overrides)
	local part = PartKit.block(parent, CF(position), size, PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(part, preset, overrides)
	return part
end

local function tree(parent, ctx, x, z, height, rng, palette, extra)
	local options = table.clone(palette)
	for key, value in extra or {} do
		options[key] = value
	end
	Nature.glowTree(parent, V3(x, ctx.ground(x, z), z), height, rng, options)
end

--------------------------------------------------------------------------------
local function moongate(root, ctx)
	local model = PartKit.model(root, "Moongate")
	local rng = Random.new(201)
	local gate = V3(-634, ctx.ground(-634, 165), 165)
	local frame = CFrame.lookAt(gate, gate + V3(-80, 0, -46).Unit)
	Exotic.ring(model, frame * CF(0, 11, 0), 18, 4, 30, { Style = P.ShrineMoss, Glow = P.LeafGlowViolet })
	for _, side in { -1, 1 } do
		Nature.monolith(model, (frame * CF(side * 23, 0, 0)).Position, 17, rng, P.ShrineMoss, P.LeafGlow)
		Shrine.stoneLantern(model, frame * CF(side * 9.5, 0.4, -12), 1.2, true, Color3.fromRGB(150, 230, 230))
		tree(model, ctx, gate.X - side * 14 - 14, gate.Z + side * 34, 44, rng, if side > 0 then VIOLET else TEAL, { Light = true })
	end
	emitter(model, gate + V3(0, 12, 0), V3(20, 20, 20), "Motes", { Rate = 8, Color = Particles.colors(P.LeafGlowViolet.Color) })

	-- Nihla's camp
	local camp = V3(-700, 56, 156)
	Shrine.hall(model, facing(camp + V3(-6, 0, 12), camp + V3(0, 0, -30)), 18, 11, 8, { Lift = 2 })
	Gothic.brazier(model, camp + V3(8, 0, -8), 1, true, Color3.fromRGB(120, 220, 210))
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		PartKit.block(model, CF(camp + V3(8 + math.cos(angle) * 6, 0.6, -8 + math.sin(angle) * 6)) * A(0, -angle, 0), V3(1.4, 1.4, 4), P.Bark)
	end
	local poles = { V3(16, 0, 8), V3(-20, 0, -4), V3(-14, 0, -20), V3(18, 0, -18) }
	for index, offset in poles do
		PartKit.cylinder(model, CF(camp + offset + V3(0, 7, 0)), 0.35, 14, P.Timber)
		local following = poles[index % #poles + 1]
		Shrine.garland(model, camp + offset + V3(0, 13.4, 0), camp + following + V3(0, 13.4, 0), 4, 3, Color3.fromRGB(150, 240, 226))
	end
	for index = 1, 6 do
		local angle = index * 1.05
		Nature.mushroom(model, camp + V3(math.cos(angle) * 24, 0, math.sin(angle) * 22), rng:NextNumber(4, 11), rng)
	end
end

--------------------------------------------------------------------------------
-- The world tree. Its canopy is visible from the pass and lights the whole valley.
local function elderlight(root, ctx)
	local model = PartKit.model(root, "Elderlight")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local rng = Random.new(211)
	local base = V3(-960, 46, -130)
	local bark = P.BarkPale
	local extra = Random.new(212)
	-- Trunk: five braided strands, light running down the grooves between them
	for strand = 0, 4 do
		local points, radii, vein = {}, {}, nil
		for step = 0, 7 do
			local t = step / 7
			local angle = strand / 5 * math.pi * 2 + t * 2.4
			local spread = 9.5 * (1 - t * 0.62) + 2
			table.insert(points, base + V3(math.cos(angle) * spread, -4 + t * 122, math.sin(angle) * spread))
			table.insert(radii, 7.4 - t * 2.9)
			local groove = angle + 0.62
			local seam = base + V3(math.cos(groove) * (spread + 4.6 - t * 1.8), -4 + t * 122, math.sin(groove) * (spread + 4.6 - t * 1.8))
			if vein and step % 3 ~= strand % 3 then
				PartKit.taper(model, vein, seam, 0.5, P.LeafGlow, 0)
			end
			vein = seam
		end
		PartKit.limb(model, points, radii, bark)
	end
	-- A hollow towards the road, as high as a house: a ring of light in the dark, and two
	-- folds of bark that close above it
	local toward = V3(44, 0, 32).Unit
	local hollow = CFrame.lookAt(base + V3(0, 14, 0) + toward * 16.6, base + V3(0, 14, 0) + toward * 40)
	PartKit.ellipsoid(model, hollow, V3(13, 27, 2), PartKit.with(P.DarkVoid, { Collide = false }))
	for index = 0, 19 do
		local function rim(a)
			return hollow * V3(math.cos(a) * 5.6, math.sin(a) * 12.4, -0.5)
		end
		PartKit.rod(model, rim(index * rad(18)), rim((index + 1) * rad(18)), 0.36, P.LeafGlow)
	end
	local fold = PartKit.with(PartKit.shade(bark, 1.06), { Collide = false })
	for _, side in { -1, 1 } do
		PartKit.bough(model, {
			hollow * V3(side * 12, -17, -4),
			hollow * V3(side * 8.6, -9, -1.4),
			hollow * V3(side * 7.6, 2, -0.6),
			hollow * V3(side * 5.4, 11, -0.4),
			hollow * V3(side * -1.4, 19 + side, 0),
		}, 2.9, 1.3, 8, fold)
	end
	-- Broken ring around the trunk with the rays of the dark sun; the tree is its disc. It
	-- turns once in two minutes
	local halo = PartKit.model(model, "Halo")
	local ring = CF(base + V3(0, 64, 0)) * A(rad(13), 0, 0)
	PartKit.ring(halo, ring * A(rad(90), 0, 0), 25, 1.1, 1.3, P.LeafGlowViolet, 24, 0.14, 0.94)
	for index = 1, 8 do
		if index ~= 1 then
			local angle = index * rad(45) - 0.1
			local out = V3(math.sin(angle), 0, math.cos(angle))
			PartKit.spike(halo, ring * (out * 25), ring * (out * (if index % 2 == 0 then 33 else 30)), 2.6, P.LeafGlowViolet)
		end
	end
	halo.WorldPivot = CF(base + V3(0, 64, 0))
	halo:SetAttribute("SpinSpeed", 3)
	halo:AddTag("Spinner")
	-- Buttress roots: high enough to walk beneath
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2 + rng:NextNumber(-0.14, 0.14)
		local reach = rng:NextNumber(40, 58)
		local start = base + V3(math.cos(angle) * 9, 15, math.sin(angle) * 9)
		local x, z = base.X + math.cos(angle + 0.3) * reach, base.Z + math.sin(angle + 0.3) * reach
		Nature.root(model, start, V3(x, ctx.ground(x, z) - 4, z), rng:NextNumber(5, 13), 4.6, bark)
		if index % 2 == 0 then
			Nature.mushroom(model, V3(x, ctx.ground(x, z), z + 5), rng:NextNumber(7, 13), rng)
		end
	end
	-- Limbs and canopy
	local crown = base + V3(0, 116, 0)
	for index = 1, 11 do
		local angle = index / 11 * math.pi * 2
		local reach = if index % 2 == 0 then rng:NextNumber(74, 92) else rng:NextNumber(42, 58)
		local lift = if index % 2 == 0 then rng:NextNumber(18, 34) else rng:NextNumber(42, 62)
		local elbow = crown + V3(math.cos(angle) * reach * 0.45, lift * 0.7, math.sin(angle) * reach * 0.45)
		local tip = crown + V3(math.cos(angle + 0.12) * reach, lift, math.sin(angle + 0.12) * reach)
		PartKit.limb(model, { crown - V3(0, 12, 0), elbow, tip }, { 3.7, 2.3 }, PartKit.with(bark, { Collide = false }), 1.5)
		local size = rng:NextNumber(58, 78)
		-- Violet below, teal towards the top and on the side of the morning
		local leaf = P.LeafTeal
		if index ~= 2 and index ~= 3 then
			leaf = if index % 2 == 0 then P.LeafViolet else PartKit.shade(P.LeafViolet, 1.16)
		end
		rng:NextNumber(-0.1, 0.1)
		local tone = PartKit.vary(leaf, rng, 0.12)
		-- One heavy cloud that throws the shadow, smaller ones that give it an outline
		local heavy = if index % 2 == 0 then V3(0.96, 0.46, 0.96) else V3(1.28, 0.58, 1.28)
		PartKit.ellipsoid(model, CF(tip) * A(0, angle, 0), heavy * size, PartKit.shade(tone, 0.84))
		local top = tip + V3(rng:NextNumber(-20, 20) * 0.5, size * 0.17, rng:NextNumber(-20, 20) * 0.5)
		PartKit.ellipsoid(model, CF(top), V3(size * 0.56, size * 0.3, size * 0.56), PartKit.with(PartKit.shade(PartKit.vary(leaf, rng, 0.14), 1.16), { Shadow = false }))
		for lobe = 1, 4 do
			local around = angle + lobe * rad(90) + extra:NextNumber(-0.5, 0.5)
			local wide = size * extra:NextNumber(0.34, 0.5)
			PartKit.ellipsoid(
				model,
				CF(tip + V3(math.cos(around) * size * 0.4, size * extra:NextNumber(-0.08, 0.1), math.sin(around) * size * 0.4)) * A(extra:NextNumber(-0.14, 0.14), around, 0),
				V3(wide, wide * extra:NextNumber(0.46, 0.6), wide * 0.9),
				PartKit.with(PartKit.shade(tone, extra:NextNumber(0.9, 1.12)), { Shadow = false })
			)
		end
		-- Hanging star-seeds
		for _ = 1, 3 do
			local top = tip + V3(rng:NextNumber(-24, 24), -size * 0.14, rng:NextNumber(-24, 24))
			local length = rng:NextNumber(16, 46)
			local seed = PartKit.hanging(model, "StarSeed", CF(top), { Reach = length, Loose = 9, Far = true, Voice = "HangGlass" })
			PartKit.rod(seed, top, top - V3(0, length, 0), 0.16, PartKit.with(bark, { Collide = false, Shadow = false }))
			PartKit.ball(seed, top - V3(0, length + 1, 0), rng:NextNumber(0.9, 1.7), PartKit.with(if index % 3 == 0 then P.LeafGlowViolet else P.LeafGlow, { Collide = false, Shadow = false }))
		end
	end
	-- The crown climbs in steps and ends in a light of its own
	PartKit.ellipsoid(model, CF(crown + V3(0, 72, 0)), V3(82, 38, 82), PartKit.shade(P.LeafTeal, 0.84))
	for index = 0, 6 do
		local angle = index / 7 * math.pi * 2 + 0.3
		local wide = extra:NextNumber(34, 46)
		PartKit.ellipsoid(
			model,
			CF(crown + V3(math.cos(angle) * 34, 76 + (index % 3) * 5, math.sin(angle) * 34)) * A(0, angle, extra:NextNumber(-0.14, 0.14)),
			V3(wide, wide * 0.52, wide),
			PartKit.with(PartKit.shade(if index == 3 then P.LeafViolet else P.LeafTeal, extra:NextNumber(0.92, 1.12)), { Shadow = false })
		)
	end
	PartKit.ellipsoid(model, CF(crown + V3(8, 94, -6)), V3(56, 30, 56), PartKit.shade(P.LeafTeal, 1.06))
	PartKit.ellipsoid(model, CF(crown + V3(-10, 104, 8)), V3(34, 20, 34), PartKit.with(PartKit.shade(P.LeafTeal, 1.16), { Shadow = false }))
	local heart = PartKit.ball(model, base + V3(0, 26, 0), 4, P.LeafGlow)
	PartKit.light(heart, Color3.fromRGB(120, 246, 226), 2.6, 60, false)
	for index = 0, 3 do
		local angle = index * rad(90) + rad(20)
		local bulb = PartKit.ball(model, base + V3(math.cos(angle) * 34, 22, math.sin(angle) * 34), 1.3, P.LeafGlow)
		PartKit.light(bulb, Color3.fromRGB(120, 230, 232), 1.8, 56, false)
	end
	emitter(model, base + V3(0, 46, 0), V3(120, 60, 120), "Motes", { Rate = 22, Color = Particles.colors(P.LeafGlow.Color, P.LeafGlowViolet.Color) })
	emitter(model, base + V3(0, 96, 0), V3(150, 4, 150), "Petals", { Rate = 12, Color = Particles.colors(P.LeafTeal.Color, P.LeafViolet.Color) })

	-- Pilgrim court at the foot of the tree, facing the road
	local court = PartKit.model(root, "ElderlightCourt")
	local gate = V3(-916, 46, -98)
	Shrine.torii(court, facing(gate, base), 22, 20, {})
	for index = 0, 11 do
		local angle = index / 12 * math.pi * 2 + 0.2
		if index ~= 0 and index ~= 1 then
			local spot = base + V3(math.cos(angle) * 44, 0, math.sin(angle) * 44)
			Shrine.stoneLantern(court, facing(spot, base), rng:NextNumber(0.9, 1.3), index % 3 ~= 0, Color3.fromRGB(150, 236, 226))
		end
	end
	for index = 0, 6 do
		local t = index / 6
		local spot = gate:Lerp(base, 0.12 + t * 0.44)
		PartKit.cylinder(court, CF(spot + V3(rng:NextNumber(-1.4, 1.4), 0.05, rng:NextNumber(-1.4, 1.4))), rng:NextNumber(2.6, 3.6), 0.6, P.ShrineStone)
	end
	Shrine.altar(court, facing(V3(-938, 46, -114), gate), Color3.fromRGB(140, 250, 224))
	Shrine.hall(court, facing(V3(-934, 46, -168), base) * A(0, rad(180), 0) * A(0, rad(180), 0), 20, 13, 9, { Lift = 2.4 })
end

local function moonwell(root, ctx)
	local model = PartKit.model(root, "Moonwell")
	local rng = Random.new(221)
	local lake = WorldLayout.Lakes[1]
	local center = V3(lake.X, lake.Level, lake.Z)
	PartKit.cylinder(model, CF(center - V3(0, 5, 0)), 15, 13, P.ShrineMoss)
	PartKit.cylinder(model, CF(center + V3(0, 1.4, 0)), 13.4, 0.8, P.ShrineStone)
	PartKit.cylinder(model, CF(center + V3(0, 1.7, 0)), 7, 0.5, PartKit.with(P.LeafGlowViolet, { Color = Color3.fromRGB(170, 190, 255), Transparency = 0.2 }))
	Shrine.torii(model, CF(center + V3(0, -4, -24)) * A(0, rad(8), 0), 26, 27, { Style = P.ShrineMoss })
	Shrine.altar(model, CF(center + V3(0, 1.6, 6)), Color3.fromRGB(180, 200, 255))
	local shore = V3(-782, ctx.ground(-782, 96), 96)
	Shrine.bridge(model, V3(shore.X, math.max(shore.Y, lake.Level + 1.4), shore.Z), center + V3(12.5, 1.6, 3), 7, 4.5)
	for index = 1, 26 do
		local angle, distance = rng:NextNumber(0, 6.28), rng:NextNumber(20, 52)
		local x, z = center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
		if not (x > center.X + 8 and math.abs(z - center.Z - 6) < 10) then
			PartKit.cylinder(model, CF(x, lake.Level + 0.08, z), rng:NextNumber(1.6, 4.2), 0.16, PartKit.vary(P.LeafTeal, rng, 0.2))
			if index % 3 == 0 then
				local bloom = PartKit.ball(model, V3(x, lake.Level + 0.9, z), 0.8, if index % 2 == 0 then P.LeafGlowViolet else P.LeafGlow)
				if index % 6 == 0 then
					PartKit.light(bloom, bloom.Color, 1.2, 22, false)
				end
			end
		end
	end
	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2
		local distance = lake.R + rng:NextNumber(4, 12)
		local x, z = center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
		if index % 3 == 0 then
			Nature.rock(model, V3(x, ctx.ground(x, z), z), rng:NextNumber(5, 10), rng, P.RockMoss)
		else
			tree(model, ctx, x, z, rng:NextNumber(38, 56), rng, if index % 2 == 0 then TEAL else VIOLET, { Light = index % 4 == 0 })
		end
	end
	emitter(model, center + V3(0, 6, 0), V3(90, 6, 90), "Motes", { Rate = 14, Color = Particles.colors(Color3.fromRGB(190, 210, 255)) })
	emitter(model, center + V3(0, 1, 0), V3(90, 1, 90), "Mist", { Rate = 4 })
end

local function starfall(root, ctx)
	local model = PartKit.model(root, "StarfallGlade")
	local rng = Random.new(231)
	local arena = WorldLayout.Arenas.Cernwyn
	local c = arena.Center
	-- A sky map laid in pale stone: two rings joined by an eight-pointed star
	for _, ring in { { 58, 48, 3.2 }, { 30, 28, 2.4 } } do
		for index = 0, ring[2] - 1 do
			local angle = index / ring[2] * math.pi * 2
			if rng:NextNumber() > 0.14 then
				PartKit.block(model, CF(c.X + math.cos(angle) * ring[1], c.Y + 0.12, c.Z + math.sin(angle) * ring[1]) * A(0, -angle, 0), V3(ring[3], 0.6, math.pi * 2 * ring[1] / ring[2] * 0.92), PartKit.vary(P.ShrineStone, rng, 0.1))
			end
		end
	end
	for index = 0, 7 do
		local a0 = index / 8 * math.pi * 2
		local a1 = (index + 3) / 8 * math.pi * 2
		local p0 = c + V3(math.cos(a0) * 27, 0.34, math.sin(a0) * 27)
		local p1 = c + V3(math.cos(a1) * 27, 0.34, math.sin(a1) * 27)
		PartKit.bar(model, p0, p1, 0.7, 0.16, PartKit.with(P.LeafGlow, { Transparency = 0.25 }))
		local gem = c + V3(math.cos(a0) * 58, 0.4, math.sin(a0) * 58)
		PartKit.cylinder(model, CF(gem), 1.6, 0.4, P.LeafGlowViolet)
	end
	for index = 0, 13 do
		local angle = index / 14 * math.pi * 2 + rad(90) + rad(12.85)
		local distance = 72
		local x, z = c.X + math.cos(angle) * distance, c.Z + math.sin(angle) * distance
		Nature.monolith(model, V3(x, ctx.ground(x, z) - 1, z), rng:NextNumber(17, 27), rng, P.ShrineMoss, if index % 2 == 0 then P.LeafGlow else P.LeafGlowViolet)
	end
	Shrine.torii(model, CF(-1010, ctx.ground(-1010, -300), -300), 25, 22, { Style = P.ShrineMoss })
	-- The fallen star
	local star = Nature.crystals(model, V3(c.X, c.Y, c.Z - 63), 9, 9, P.CrystalTeal, rng, true)
	Particles.world(star, "Sparkle", { Rate = 10 })
	Nature.crystals(model, V3(c.X - 26, c.Y, c.Z - 58), 4, 5, P.CrystalViolet, rng, true)
	Nature.crystals(model, V3(c.X + 24, c.Y, c.Z - 60), 4.6, 5, P.CrystalBlue, rng, true)
	for index = 1, 17 do
		local angle = index / 17 * math.pi * 2 + rad(90) + 0.18
		local distance = rng:NextNumber(86, 100)
		local x, z = c.X + math.cos(angle) * distance, c.Z + math.sin(angle) * distance
		if not (z > c.Z + 50 and math.abs(x - c.X) < 26) then
			tree(model, ctx, x, z, rng:NextNumber(50, 74), rng, if index % 3 == 0 then VIOLET else TEAL, { Light = index % 4 == 0, Lights = 4 })
		end
	end
	emitter(model, c + V3(0, 26, 0), V3(120, 40, 120), "Motes", { Rate = 22, Color = Particles.colors(Color3.fromRGB(170, 230, 255)) })
end

local function starShrines(root, ctx)
	local rng = Random.new(241)
	local shrines = {
		{ Id = "Dawn", X = -745, Z = -200, Look = V3(-830, 0, -140), Color = Color3.fromRGB(255, 190, 140), Leaf = { Leaf = P.LeafSakura, Glow = P.Paper }, Levels = 0 },
		{ Id = "Dusk", X = -1100, Z = 110, Look = V3(-1076, 0, 30), Color = Color3.fromRGB(200, 130, 255), Leaf = VIOLET, Levels = 0 },
		{ Id = "Stars", X = -1150, Z = -220, Look = V3(-1066, 0, -224), Color = Color3.fromRGB(150, 220, 255), Leaf = TEAL, Levels = 4 },
	}
	for _, info in shrines do
		local model = PartKit.model(root, "Shrine" .. info.Id)
		local y = ctx.ground(info.X, info.Z)
		local base = V3(info.X, y, info.Z)
		local frame = facing(base, info.Look)
		PartKit.cylinder(model, CF(base + V3(0, -0.6, 0)), 19, 2, P.ShrineStone)
		if info.Levels > 0 then
			Shrine.pagoda(model, frame * CF(0, 0.4, 9), 15, info.Levels, { Storey = 11 })
		else
			Shrine.hall(model, frame * CF(0, 0.4, 9), 16, 10, 8, { Lift = 2 })
		end
		Shrine.altar(model, frame * CF(0, 0.4, -3), info.Color)
		Shrine.torii(model, frame * CF(0, 0.2, -18), 14, 13)
		for _, side in { -1, 1 } do
			Shrine.stoneLantern(model, frame * CF(side * 10, 0.4, -9), 1, true, info.Color)
			local p = (frame * CF(side * 23, 0, 12)).Position
			tree(model, ctx, p.X, p.Z, 40, rng, info.Leaf, { Light = side > 0 })
		end
	end
end

local function veil(root, ctx)
	local model = PartKit.model(root, "VeilOfStars")
	local rng = Random.new(251)
	Nature.waterfall(model, V3(-1206, 157, 2), V3(-1204, 40, 2), 38, V3(0, 0, 1), rng)
	Nature.waterfall(model, V3(-1211, 156, 44), V3(-1209, 60, 44), 12, V3(0, 0, 1), rng)
	PartKit.block(model, CF(-1214, 157.6, 2), V3(20, 1, 34), PartKit.with(P.Water, { Color = Color3.fromRGB(120, 180, 255) }))
	for _, spot in { V3(-1200, 41, 26), V3(-1199, 41, -24), V3(-1176, 40, 24), V3(-1178, 40, -20), V3(-1206, 154, 24), V3(-1207, 154, -20) } do
		Nature.rock(model, spot, rng:NextNumber(9, 16), rng, P.RockMoss)
	end
	-- Stepping stones through the spray
	for index = 0, 4 do
		PartKit.cylinder(model, CF(-1172 - index * 6.4, 38.4, -9 + index * 2.4), 2.6, 5, P.ShrineMoss)
	end
	-- Hollow Root: a cave the falls conceal, wrapped around an old root of Elderlight
	local cave = V3(-1240, 44, 4)
	ctx.terrain:FillBlock(CF(cave + V3(0, 6, 0)), V3(72, 40, 60), Enum.Material.Limestone)
	ctx.terrain:FillBall(cave + V3(-4, 9, 0), 17, Enum.Material.Air)
	ctx.terrain:FillBlock(CF(cave + V3(-4, 5, 0)), V3(28, 10, 26), Enum.Material.Air)
	ctx.terrain:FillBlock(CF(cave + V3(26, 6, 0)), V3(44, 12, 12), Enum.Material.Air)
	local hollow = PartKit.model(root, "HollowRoot")
	PartKit.block(hollow, CF(cave + V3(4, -0.6, 0)), V3(66, 1.6, 26), P.RockMoss)
	for index = 1, 6 do
		local z = -13 + index * 3.8
		Nature.root(hollow, cave + V3(-16, 20, z), cave + V3(rng:NextNumber(-10, 14), -1, z + rng:NextNumber(-3, 3)), 3, 1.3, P.BarkPale)
	end
	for index = 1, 7 do
		Nature.mushroom(hollow, cave + V3(-14 + index * 3.4, 0, if index % 2 == 0 then 10 else -10), rng:NextNumber(2.4, 6.5), rng)
	end
	Nature.crystals(hollow, cave + V3(-15, 0, 6), 2.4, 5, P.CrystalTeal, rng, true)
	Shrine.altar(hollow, CF(cave + V3(-13, 0, -2)) * A(0, rad(-90), 0), Color3.fromRGB(150, 255, 220))
	emitter(hollow, cave + V3(-4, 8, 0), V3(24, 12, 20), "Motes", { Rate = 8, Color = Particles.colors(P.LeafGlow.Color) })
end

local function woods(root, ctx)
	local model = PartKit.model(root, "Woods")
	local rng = Random.new(261)
	local trees, growth = 0, 0
	for gx = -1400, -612, 46 do
		for gz = -500, 600, 46 do
			local x, z = gx + rng:NextNumber(-20, 20), gz + rng:NextNumber(-20, 20)
			local info = ctx.site(x, z)
			local elder = (x + 960) ^ 2 + (z + 130) ^ 2 < 78 ^ 2
			if info.Free and info.Slope < 0.9 and not elder and info.Height < 190 then
				local grove = math.noise(x / 150, z / 150, 21.4)
				local roll = rng:NextNumber()
				local y = info.Height
				if roll < 0.5 + grove then
					local violet = math.noise(x / 210, z / 210, 5.2) > 0.1
					local height = rng:NextNumber(36, 78)
					tree(model, ctx, x, z, height, rng, if violet then VIOLET else TEAL, { Simple = true, Lights = 2, Light = trees % 7 == 0 })
					trees += 1
				elseif roll < 0.72 + grove then
					for _ = 1, 2 do
						Nature.mushroom(model, V3(x + rng:NextNumber(-5, 5), y, z + rng:NextNumber(-5, 5)), rng:NextNumber(3, 13), rng, if rng:NextNumber() < 0.3 then P.LeafGlowViolet else nil)
					end
					growth += 1
				elseif roll < 0.84 then
					Nature.rock(model, V3(x, y, z), rng:NextNumber(5, 14), rng, P.RockMoss)
				elseif roll < 0.9 then
					Nature.crystals(model, V3(x, y, z), rng:NextNumber(1.6, 3), 4, if rng:NextNumber() < 0.5 then P.CrystalTeal else P.CrystalViolet, rng, false)
				end
			end
		end
	end
	-- Forgotten waymarks and half-swallowed gates
	local relics = { { -820, -330 }, { -1188, -80 }, { -900, 260 }, { -852, 400 }, { -760, 330 }, { -1290, 180 }, { -680, -60 }, { -1040, 420 } }
	for index, spot in relics do
		local x, z = spot[1], spot[2]
		local y = ctx.ground(x, z)
		if index % 2 == 0 then
			Shrine.torii(model, CF(x, y - 3, z) * A(0.05, rng:NextNumber(0, 6), 0.09), 15, 15, { Rope = false, Style = if index % 4 == 0 then P.ShrineMoss else P.VermilionDark })
		else
			for step = 0, 4 do
				local angle = step / 5 * math.pi * 2
				local px, pz = x + math.cos(angle) * 11, z + math.sin(angle) * 11
				Nature.monolith(model, V3(px, ctx.ground(px, pz), pz), rng:NextNumber(8, 14), rng, P.ShrineMoss, P.LeafGlow)
			end
			emitter(model, V3(x, y + 6, z), V3(18, 8, 18), "Motes", { Rate = 5, Color = Particles.colors(P.LeafGlow.Color) })
		end
	end
	ctx.log(`Celestial Forest: {trees} trees, {growth} mushroom rings`)
end

local function trailLights(root, ctx)
	local model = PartKit.model(root, "TrailLights")
	local rng = Random.new(271)
	for _, path in WorldLayout.Paths do
		if path.Id == "GladeTrail" or path.Id == "WestRoad" or string.sub(path.Id, 1, 6) == "Shrine" then
			local travelled, side = 20, 1
			for index = 1, #path.Points - 1 do
				local a, b = path.Points[index], path.Points[index + 1]
				local flat = V3(b.X - a.X, 0, b.Z - a.Z)
				local length = flat.Magnitude
				while travelled < length do
					local point = a:Lerp(b, travelled / length)
					local offset = point + flat.Unit:Cross(Vector3.yAxis) * side * (path.Width / 2 + 2.4)
					local near = (V3(offset.X, 0, offset.Z) - V3(-960, 0, -130)).Magnitude < 30
					if offset.X < -650 and not near then
						local ground = V3(offset.X, ctx.ground(offset.X, offset.Z), offset.Z)
						if rng:NextNumber() < 0.6 then
							Shrine.stoneLantern(model, CFrame.lookAt(ground, ground + flat), rng:NextNumber(0.8, 1.05), true, Color3.fromRGB(150, 230, 226))
						else
							Nature.mushroom(model, ground, rng:NextNumber(3, 6), rng)
						end
					end
					side = -side
					travelled += 44
				end
				travelled -= length
			end
		end
	end
end

function Region.build(root, ctx)
	moongate(root, ctx)
	elderlight(root, ctx)
	ctx.yield()
	moonwell(root, ctx)
	starfall(root, ctx)
	ctx.yield()
	starShrines(root, ctx)
	veil(root, ctx)
	trailLights(root, ctx)
	ctx.yield()
	woods(root, ctx)
end

return Region
