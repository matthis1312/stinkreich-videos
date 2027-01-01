--!nonstrict
--[[
	REGION 4 - THE SKY KINGDOM OF AETHERION
	Seventeen floating islands above Windspire: the Landing, the Hanging Garden, the Open
	Archive, three bell towers and the Temple of the Broken Wing. Bridges, drifting slabs
	and updrafts tie them together.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
local Kits = script.Parent.Parent.Kits
local P = require(Kits.Palette)
local Nature = require(Kits.Nature)
local Exotic = require(Kits.Exotic)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Region = {}

local islands = {}
for _, island in WorldLayout.Islands do
	islands[island.Id] = island
end

-- Height of an island surface at a world position; falls back to its nominal top.
local function surface(island, x, z)
	local top = TerrainField.island(island, x, z)
	return top or island.Position.Y
end

local function spot(id, dx, dz)
	local island = islands[id]
	local x, z = island.Position.X + dx, island.Position.Z + dz
	return V3(x, surface(island, x, z), z)
end

local function emitter(parent, position, size, preset, overrides)
	local part = PartKit.block(parent, CF(position), size, PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(part, preset, overrides)
	return part
end

-- Floating marble slabs that climb from a to b with jumpable gaps.
local function slabPath(parent, a, b, width, rng, options)
	options = options or {}
	local delta = b - a
	local flat = V3(delta.X, 0, delta.Z)
	local count = math.max(2, math.ceil(math.max(flat.Magnitude / 9.5, math.abs(delta.Y) / 3.4)))
	local side = flat.Unit:Cross(Vector3.yAxis)
	for index = 0, count do
		local t = index / count
		local sway = math.sin(t * math.pi * 2 * (options.Waves or 1)) * (options.Sway or 0)
		local point = a:Lerp(b, t) + side * sway
		local slab = CF(point - V3(0, 0.8, 0)) * A(0, math.atan2(-flat.X, -flat.Z) + rng:NextNumber(-0.12, 0.12), 0)
		local depth = rng:NextNumber(6.2, 7.6)
		PartKit.block(parent, slab, V3(width, 1.6, depth), if index % 2 == 0 then P.SkyPaving else P.SkyMarbleBlue)
		PartKit.block(parent, slab * CF(0, -1.3, 0), V3(width * 0.66, 1.4, depth * 0.62), P.RockSky)
		PartKit.block(parent, slab * CF(0, 0.84, depth / 2 - 0.4), V3(width * 0.86, 0.16, 0.4), P.SkyGold)
	end
end


--------------------------------------------------------------------------------
local function landing(root, ctx)
	local model = PartKit.model(root, "AetherionLanding")
	local rng = Random.new(401)
	local c = spot("Landing", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, -0.2, 0)), 34, 2, P.SkyPaving)
	PartKit.cylinder(model, CF(c + V3(0, 0.1, 0)), 21, 2, P.SkyMarbleBlue)
	PartKit.cylinder(model, CF(c + V3(0, 0.2, 0)), 19.6, 2, P.SkyPaving)
	for index = 0, 7 do
		PartKit.block(model, CF(c + V3(0, 1.24, 0)) * A(0, index * rad(45), 0) * CF(0, 0, -11), V3(0.8, 0.12, 15), PartKit.with(P.SkyGold, { Collide = false }))
	end
	-- Gate of Wings: the first thing a climber sees
	local gate = c + V3(0, 0, -36)
	for _, side in { -1, 1 } do
		Exotic.wingedStatue(model, CF(gate + V3(side * 21, 0.4, 0)) * A(0, rad(180), 0), 1.75, side > 0)
		Exotic.skyColumn(model, gate + V3(side * 11, 0.4, 0), 27, 2, false)
		Exotic.skyColumn(model, gate + V3(side * 11, 0.4, 9), 27, 2, false)
	end
	PartKit.block(model, CF(gate + V3(0, 33.4, 4.5)), V3(32, 4, 14), P.SkyMarble)
	PartKit.block(model, CF(gate + V3(0, 36, 4.5)), V3(35, 1.4, 16), P.SkyGold)
	PartKit.wedge(model, CF(gate + V3(-8, 40.6, 4.5)) * A(0, rad(90), 0), V3(13, 8, 16), P.SkyRoof)
	PartKit.wedge(model, CF(gate + V3(8, 40.6, 4.5)) * A(0, rad(-90), 0), V3(13, 8, 16), P.SkyRoof)
	Exotic.halo(model, CF(gate + V3(0, 58, 4.5)) * A(rad(90), 0, 0), 15, 24, P.SkyGold, 6)
	for index = 0, 9 do
		local angle = index / 10 * math.pi * 2 + rad(18)
		local p = c + V3(math.cos(angle) * 47, 0, math.sin(angle) * 47)
		if math.abs(p.X - c.X) > 16 then
			Exotic.skyColumn(model, V3(p.X, surface(islands.Landing, p.X, p.Z), p.Z), if index % 3 == 0 then rng:NextNumber(5, 10) else 17, 1.6, index % 3 == 0)
		end
	end
	for index = 1, 4 do
		local angle = index * 1.7
		local p = spot("Landing", math.cos(angle) * 56, math.sin(angle) * 54)
		Nature.broadTree(model, p, rng:NextNumber(20, 30), rng, P.LeafSakura, P.BarkPale)
	end
	-- Water spills off the rim into the clouds
	local rim = spot("Landing", -52, 34)
	Nature.waterfall(model, rim + V3(-10, -1, 6), rim + V3(-12, -96, 7), 13, V3(0.5, 0, 0.86), rng)
	local rim2 = spot("Landing", 56, 26)
	Nature.waterfall(model, rim2 + V3(9, -1, 4), rim2 + V3(11, -84, 5), 9, V3(-0.42, 0, 0.9), rng)
	emitter(model, c + V3(0, 14, 0), V3(120, 20, 120), "Motes", { Rate = 12, Color = Particles.colors(P.SkyGlow.Color) })
	emitter(model, c + V3(0, -34, 0), V3(200, 6, 200), "Mist", { Rate = 7 })
end

local function garden(root, ctx)
	local model = PartKit.model(root, "HangingGarden")
	local rng = Random.new(411)
	local c = spot("Garden", 0, 0)
	Exotic.rotunda(model, c, 11, 13, { Columns = 8 })
	for ring = 1, 2 do
		local count = if ring == 1 then 8 else 12
		for index = 0, count - 1 do
			local angle = index / count * math.pi * 2 + ring * 0.2
			local distance = if ring == 1 then 25 else 40
			local p = spot("Garden", math.cos(angle) * distance, math.sin(angle) * distance)
			if index % 2 == 0 then
				PartKit.block(model, CF(p + V3(0, 1.6, 0)) * A(0, -angle, 0), V3(3, 4, 11), PartKit.vary(P.LeafTeal, rng, 0.16))
				PartKit.block(model, CF(p + V3(0, 0.2, 0)) * A(0, -angle, 0), V3(4.4, 1.4, 12.4), P.SkyMarble)
			elseif ring == 2 then
				Nature.broadTree(model, p, rng:NextNumber(16, 24), rng, if index % 4 == 1 then P.LeafSakura else P.LeafViolet, P.BarkPale)
			else
				PartKit.cylinder(model, CF(p + V3(0, 1, 0)), 3.4, 2.4, P.SkyMarble)
				PartKit.cylinder(model, CF(p + V3(0, 1.4, 0)), 2.7, 2, P.Water)
			end
		end
	end
	for index = 1, 3 do
		local p = spot("Garden", math.cos(index * 2.2) * 50, math.sin(index * 2.2) * 50)
		Nature.waterfall(model, p + V3(math.cos(index * 2.2) * 5, -1, math.sin(index * 2.2) * 5), p + V3(math.cos(index * 2.2) * 7, -70, math.sin(index * 2.2) * 7), 7, V3(-math.sin(index * 2.2), 0, math.cos(index * 2.2)), rng)
	end
	emitter(model, c + V3(0, 14, 0), V3(90, 10, 90), "Petals", { Rate = 9 })
end

local function archive(root, ctx)
	local model = PartKit.model(root, "OpenArchive")
	local rng = Random.new(421)
	local c = spot("Archive", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, -0.2, 0)), 33, 2, P.SkyPaving)
	Exotic.rotunda(model, c + V3(0, 0.4, 0), 20, 21, { Columns = 12, Style = P.SkyRoof, Squash = 0.7 })
	-- Curved shelves and books that never came down again
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2 + rad(22)
		local frame = CF(c + V3(math.cos(angle) * 15, 2.8, math.sin(angle) * 15)) * A(0, -angle + rad(90), 0)
		if index % 4 ~= 1 then
			PartKit.block(model, frame * CF(0, 5, 0), V3(8, 10, 2), P.Planks)
			for shelf = 0, 2 do
				PartKit.block(model, frame * CF(0, 1.8 + shelf * 3, 0), V3(7.2, 2.3, 2.2), PartKit.vary(if shelf % 2 == 0 then P.BannerIndigo else P.BannerCrimson, rng, 0.4))
			end
		end
	end
	PartKit.cylinder(model, CF(c + V3(0, 4, 0)), 2.2, 4, P.SkyMarble)
	local orrery = PartKit.ball(model, c + V3(0, 11, 0), 2, P.SkyGlow)
	PartKit.light(orrery, P.SkyGlow.Color, 2.2, 44, false)
	for index = 1, 3 do
		Exotic.halo(model, CF(c + V3(0, 11, 0)) * A(index * 0.7, 0, index * 0.5), 2.6 + index * 1.7, 14, P.SkyGold, 16 - index * 9)
	end
	for index = 1, 14 do
		local angle, distance = rng:NextNumber(0, 6.28), rng:NextNumber(6, 28)
		local book = CF(c + V3(math.cos(angle) * distance, rng:NextNumber(7, 19), math.sin(angle) * distance)) * A(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0, 6), rng:NextNumber(-0.6, 0.6))
		PartKit.block(model, book, V3(1.8, 0.5, 2.4), PartKit.vary(if index % 2 == 0 then P.BannerIndigo else P.BannerCrimson, rng, 0.4))
		PartKit.block(model, book * CF(0.1, 0, 0), V3(1.7, 0.36, 2.3), PartKit.with(P.ShrineWall, { Collide = false }))
	end
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local p = spot("Archive", math.cos(angle) * 46, math.sin(angle) * 46)
		Exotic.skyColumn(model, p, if index % 2 == 0 then 13 else 6, 1.4, index % 2 == 1)
	end
end

local function bells(root, ctx)
	local rng = Random.new(431)
	for index, info in { { "WestBell", 54 }, { "EastBell", 58 }, { "HighBell", 62 } } do
		local model = PartKit.model(root, info[1])
		local c = spot(info[1], 0, -4)
		PartKit.cylinder(model, CF(c + V3(0, -0.4, 4)), 21, 2, P.SkyPaving)
		local bell = Exotic.bellTower(model, c, info[2], { Width = 12 })
		bell.Name = "Bell" .. info[1]
		bell:SetAttribute("BellId", info[1])
		bell:AddTag("Bell")
		for side = 0, 3 do
			local angle = side * rad(90) + rad(45)
			Exotic.skyColumn(model, c + V3(math.cos(angle) * 16, 0, 4 + math.sin(angle) * 16), 10 + (side + index) % 3 * 3, 1.2, (side + index) % 3 == 0)
		end
		local tree = spot(info[1], 24, 14)
		Nature.broadTree(model, tree, 18, rng, P.LeafSakura, P.BarkPale)
	end
end

local function temple(root, ctx)
	local model = PartKit.model(root, "TempleOfTheBrokenWing")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local rng = Random.new(441)
	local arena = WorldLayout.Arenas.Seraphine
	local c = arena.Center
	-- Arena: a wheel of pale stone with golden spokes
	PartKit.cylinder(model, CF(c + V3(0, -0.5, 0)), arena.Radius, 2, P.SkyPaving)
	PartKit.cylinder(model, CF(c + V3(0, 0.02, 0)), 52, 1.2, P.SkyMarbleBlue)
	PartKit.cylinder(model, CF(c + V3(0, 0.08, 0)), 50, 1.2, P.SkyMarble)
	PartKit.cylinder(model, CF(c + V3(0, 0.14, 0)), 18, 1.2, P.SkyGold)
	PartKit.cylinder(model, CF(c + V3(0, 0.2, 0)), 16.6, 1.2, P.SkyMarbleBlue)
	for index = 0, 11 do
		PartKit.block(model, CF(c + V3(0, 0.72, 0)) * A(0, index * rad(30), 0) * CF(0, 0, -34), V3(0.9, 0.14, 30), PartKit.with(P.SkyGold, { Collide = false }))
	end
	for index = 0, 15 do
		local angle = index / 16 * math.pi * 2 + rad(90) + rad(11.25)
		local p = c + V3(math.cos(angle) * 77, 0, math.sin(angle) * 77)
		if not (p.Z < c.Z - 60 and math.abs(p.X - c.X) < 30) then
			local broken = rng:NextNumber() < 0.35
			Exotic.skyColumn(model, V3(p.X, surface(islands.Temple, p.X, p.Z), p.Z), if broken then rng:NextNumber(8, 18) else 34, 2.6, broken)
		end
	end
	-- Sanctuary behind the arena
	local back = c + V3(0, 0, -82)
	PartKit.block(model, CF(back + V3(0, 3, 0)), V3(66, 8, 24), P.SkyMarbleBlue)
	for index = -3, 3 do
		Exotic.skyColumn(model, back + V3(index * 9, 7, 7), 28, 2, false)
	end
	PartKit.block(model, CF(back + V3(0, 21, -7)), V3(60, 30, 8), P.SkyMarble)
	PartKit.block(model, CF(back + V3(0, 39.4, 0)), V3(70, 5, 26), P.SkyMarble)
	PartKit.block(model, CF(back + V3(0, 42.4, 0)), V3(73, 1.4, 28), P.SkyGold)
	Exotic.dome(model, back + V3(0, 43, -2), 19, { Squash = 1 })
	for _, side in { -1, 1 } do
		Exotic.dome(model, back + V3(side * 27, 43, -2), 8, { Squash = 1.2 })
		-- Colossal marble wings: one whole, one shattered
		local reach = if side < 0 then 9 else 4
		for index = 1, reach do
			local lean = rad(16 + index * 7)
			PartKit.block(
				model,
				CF(back + V3(side * (30 + index * 7.6), 52 + index * 9 - index * index * 0.62, -9)) * A(0, 0, -side * lean),
				V3(8.4, 74 - index * 4.6, 2.6),
				if index % 2 == 0 then P.SkyMarbleBlue else P.SkyMarble
			)
			PartKit.block(
				model,
				CF(back + V3(side * (30 + index * 7.6), 52 + index * 9 - index * index * 0.62, -10.6)) * A(0, 0, -side * lean) * CF(0, -(74 - index * 4.6) / 2 + 3, 0),
				V3(6, 5, 1),
				P.SkyGold
			)
		end
	end
	Exotic.halo(model, CF(back + V3(0, 92, -4)) * A(rad(90), 0, 0), 32, 36, P.SkyGold, 4)
	Exotic.halo(model, CF(back + V3(0, 92, -4)) * A(rad(90), 0, 0), 24, 30, P.SkyGlow, -7)
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local p = c + V3(side * 64, 0, 44 - index * 44)
			PartKit.cylinder(model, CF(p + V3(0, 3, 0)), 2.4, 6, P.SkyMarble)
			local flame = PartKit.cylinder(model, CF(p + V3(0, 6.4, 0)), 1.7, 1, P.SkyGlow)
			PartKit.light(flame, P.SkyGlow.Color, 2, 40, false)
			Particles.world(flame, "Fire", { Rate = 12, Color = Particles.colors(Color3.fromRGB(255, 244, 200), Color3.fromRGB(140, 180, 255)) })
		end
	end
	for index = 1, 3 do
		local angle = rad(20 + index * 52)
		local p = c + V3(math.cos(angle) * 96, 0, math.sin(angle) * 92 + 6)
		Nature.waterfall(model, p + V3(0, -2, 0), p + V3(math.cos(angle) * 4, -110, math.sin(angle) * 4), 14, V3(-math.sin(angle), 0, math.cos(angle)), rng)
	end
	emitter(model, c + V3(0, 24, 0), V3(150, 40, 150), "Motes", { Rate = 20, Color = Particles.colors(P.SkyGlow.Color) })
	emitter(model, c + V3(0, -50, 0), V3(280, 8, 280), "Mist", { Rate = 9 })
end

local function ascent(root, ctx)
	local model = PartKit.model(root, "Ascent")
	local rng = Random.new(451)
	local c = spot("Ascent", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, -0.2, 0)), 22, 2, P.SkyPaving)
	for _, side in { -1, 1 } do
		Exotic.wingedStatue(model, CF(c + V3(side * 15, 0.4, -10)) * A(0, rad(180), 0), 1.2, side < 0)
		Exotic.skyColumn(model, c + V3(side * 18, 0.4, 12), 15, 1.5, side > 0)
	end
	-- Great stair up to the temple gate
	local bottom, top = c + V3(0, 0.6, -26), V3(16, 612, -984)
	local steps = 26
	for index = 0, steps do
		local t = index / steps
		local point = bottom:Lerp(top, t)
		PartKit.block(model, CF(point - V3(0, 1.4, 0)), V3(20, 2.8, 2.6), if index % 2 == 0 then P.SkyMarble else P.SkyPaving)
	end
	for _, side in { -1, 1 } do
		PartKit.bar(model, bottom + V3(side * 11, 0.6, 2), top + V3(side * 11, 0.6, -2), 2.4, 4, P.SkyMarbleBlue)
	end
	-- Main line: Landing -> Causeway -> Ascent
	local causeway = PartKit.model(root, "Causeway")
	local a, b = spot("Landing", 0, -62), spot("Causeway", 4, 24)
	slabPath(causeway, a, b, 10, rng)
	local deck = spot("Causeway", 0, 0)
	PartKit.cylinder(causeway, CF(deck + V3(0, -0.3, 0)), 16, 2, P.SkyPaving)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		Exotic.skyColumn(causeway, spot("Causeway", math.cos(angle) * 21, math.sin(angle) * 21), if index % 2 == 0 then 11 else 5, 1.2, index % 2 == 1)
	end
	slabPath(causeway, spot("Causeway", 0, -26), spot("Ascent", 0, 36), 10, rng, { Sway = 5 })
	-- Side routes: stepping stones for those who distrust the wind
	local routes = {
		{ "Landing", V3(-60, 0, -16), "StepA", V3(6, 0, 4) },
		{ "StepA", V3(-8, 0, -4), "Garden", V3(44, 0, 18) },
		{ "Garden", V3(-34, 0, -36), "StepB", V3(6, 0, 8) },
		{ "StepB", V3(-8, 0, -8), "WestBell", V3(24, 0, 24) },
		{ "Landing", V3(60, 0, -14), "StepC", V3(-6, 0, 4) },
		{ "StepC", V3(8, 0, -4), "Archive", V3(-46, 0, 16) },
		{ "Archive", V3(36, 0, -34), "StepD", V3(-6, 0, 8) },
		{ "StepD", V3(8, 0, -8), "EastBell", V3(-24, 0, 24) },
		{ "Ascent", V3(-30, 0, -18), "StepE", V3(6, 0, 4) },
		{ "StepE", V3(-8, 0, -6), "HighBell", V3(22, 0, 16) },
	}
	local paths = PartKit.model(root, "DriftingPaths")
	for _, route in routes do
		slabPath(paths, spot(route[1], route[2].X, route[2].Z), spot(route[3], route[4].X, route[4].Z), 7.5, rng, { Sway = 3 })
	end
	for _, id in { "StepA", "StepB", "StepC", "StepD", "StepE", "StepF", "StepG" } do
		local p = spot(id, 0, 0)
		PartKit.cylinder(paths, CF(p + V3(0, -0.3, 0)), 6, 1.6, P.SkyPaving)
		Exotic.skyColumn(paths, p + V3(4, 0, -4), rng:NextNumber(4, 9), 1, true)
	end
	-- Isle of the First Feather
	local secret = PartKit.model(root, "FirstFeather")
	local s = spot("Secret", 0, 0)
	Nature.broadTree(secret, s + V3(-7, 0, -6), 30, rng, P.LeafAutumn, P.BarkPale)
	PartKit.cylinder(secret, CF(s + V3(3, 0.2, 4)), 7, 1, P.SkyMarbleBlue)
	Exotic.wingedStatue(secret, CF(s + V3(8, 0, -10)) * A(0, rad(140), 0), 0.8, true)
	emitter(secret, s + V3(0, 8, 0), V3(30, 10, 30), "Petals", { Rate = 6, Color = Particles.colors(P.SkyGold.Color) })
end

local function driftingRuins(root, ctx)
	local model = PartKit.model(root, "DriftingRuins")
	local rng = Random.new(461)
	for index = 1, 22 do
		local angle = index / 22 * math.pi * 2
		local distance = rng:NextNumber(230, 420)
		local position = V3(math.cos(angle) * distance, rng:NextNumber(500, 700), -880 + math.sin(angle) * distance * 0.72)
		local size = rng:NextNumber(12, 32)
		local clear = true
		for _, island in WorldLayout.Islands do
			local offset = position - island.Position
			if V3(offset.X, 0, offset.Z).Magnitude < island.R + size + 14 and math.abs(offset.Y) < 90 then
				clear = false
			end
		end
		if not clear then
			continue
		end
		Exotic.floatingRock(model, position, size, rng, P.RockSky)
		if index % 2 == 0 then
			Exotic.skyColumn(model, position + V3(0, size * 0.18, 0), size * 0.5, size * 0.05, index % 4 == 0)
		end
	end
	for index = 1, 4 do
		local angle = index * 1.57 + 0.6
		local position = V3(math.cos(angle) * 300, 560 + index * 26, -900 + math.sin(angle) * 220)
		Exotic.halo(model, CF(position) * A(rad(60), angle, 0), 20 + index * 3, 26, P.SkyGold, if index % 2 == 0 then 5 else -4)
	end
end

function Region.build(root, ctx)
	landing(root, ctx)
	garden(root, ctx)
	ctx.yield()
	archive(root, ctx)
	bells(root, ctx)
	ctx.yield()
	temple(root, ctx)
	ascent(root, ctx)
	driftingRuins(root, ctx)
end

return Region
