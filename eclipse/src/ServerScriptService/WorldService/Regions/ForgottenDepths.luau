--!nonstrict
--[[
	REGION 5 - THE FORGOTTEN DEPTHS
	Beneath the Descent: the Threshold and its colossi, the city of Undermere, the Black
	Mirror, the Singing Hall of crystal, the Cold Foundry and the Anvil where Gorrath sleeps.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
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

local caverns = {}
for _, cavern in WorldLayout.Depths.Caverns do
	caverns[cavern.Id] = cavern
end

local function floorAt(x, z, fallback)
	local ground = TerrainField.cavern(x, z)
	return ground or fallback
end

local function onFloor(id, dx, dz)
	local cavern = caverns[id]
	local x, z = cavern.X + dx, cavern.Z + dz
	return V3(x, floorAt(x, z, cavern.Floor), z)
end

local function emitter(parent, position, size, preset, overrides)
	local part = PartKit.block(parent, CF(position), size, PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(part, preset, overrides)
	return part
end

-- Seated colossus carved from the cavern wall. ~34 studs tall at scale 1. Front = -Z.
local function colossus(parent, frame, scale, glow)
	local function b(x, y, z, sx, sy, sz, style, rx, ry, rz)
		PartKit.block(parent, frame * CF(x * scale, y * scale, z * scale) * A(rx or 0, ry or 0, rz or 0), V3(sx, sy, sz) * scale, style or P.DeepStone)
	end
	b(0, 2, 1, 20, 5, 18, P.DeepStoneDark)
	b(0, 8, 5, 18, 14, 9, P.DeepStoneDark)
	b(0, 17, 2, 13, 13, 8)
	b(0, 20, -2.2, 9, 6, 1.4, P.DeepBronze)
	b(0, 20, -3, 3, 3, 0.6, glow, 0, 0, rad(45))
	b(0, 27, 1, 6, 6.6, 6)
	b(0, 31, 1, 7.4, 2, 7, P.DeepBronze)
	b(0, 27.6, -2.1, 4.2, 0.9, 0.5, glow)
	b(0, 24.6, -2, 3.6, 3.4, 1.6, P.DeepTrim)
	for _, side in { -1, 1 } do
		b(side * 8.4, 20, 2, 5, 7, 7, P.DeepTrim, 0, 0, side * -0.16)
		b(side * 9.4, 13, 0, 4, 9, 5)
		b(side * 8.6, 8.6, -5, 4, 4, 11, P.DeepTrim)
		b(side * 5, 6.4, -5, 5.6, 5, 12)
		b(side * 5, 2.4, -10, 6, 8, 5, P.DeepTrim)
	end
end

--------------------------------------------------------------------------------
local function arrival(root, ctx)
	local model = PartKit.model(root, "Arrival")
	local rng = Random.new(501)
	local c = onFloor("Arrival", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, -0.4, 0)), 30, 2, P.DeepStoneDark)
	PartKit.cylinder(model, CF(c + V3(0, -0.2, 0)), 17, 2, P.DeepTrim)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2 + rad(30)
		local p = onFloor("Arrival", math.cos(angle) * 42, math.sin(angle) * 42)
		if index ~= 4 then
			Exotic.pylon(model, p, 30, 6, P.DeepGlow)
		end
		local lampPosition = onFloor("Arrival", math.cos(angle + 0.5) * 34, math.sin(angle + 0.5) * 34)
		PartKit.cylinder(model, CF(lampPosition + V3(0, 4, 0)), 0.4, 9, P.DeepBronze)
		local lamp = PartKit.ball(model, lampPosition + V3(0, 9, 0), 1, P.DeepGlow)
		PartKit.light(lamp, P.DeepGlow.Color, 1.8, 36, false)
	end
	for index = 1, 10 do
		local angle = rng:NextNumber(0, 6.28)
		local p = onFloor("Arrival", math.cos(angle) * 66, math.sin(angle) * 66)
		if index % 2 == 0 then
			Nature.crystals(model, p, rng:NextNumber(2, 4), 5, P.CrystalBlue, rng, index % 4 == 0)
		else
			Nature.rock(model, p, rng:NextNumber(6, 13), rng, P.RockDepth)
		end
	end
	emitter(model, c + V3(0, 20, 0), V3(90, 30, 90), "Motes", { Rate = 10, Color = Particles.colors(P.DeepGlow.Color) })
end

local function threshold(root, ctx)
	local model = PartKit.model(root, "Threshold")
	local rng = Random.new(511)
	local c = onFloor("Threshold", 0, 0)
	for _, side in { -1, 1 } do
		local p = onFloor("Threshold", side * 36, 4)
		colossus(model, CFrame.lookAt(p, V3(c.X, p.Y, c.Z + 4)), 1.15, P.DeepGlow)
		local lamp = PartKit.ball(model, onFloor("Threshold", side * 18, 10) + V3(0, 10, 0), 1, P.DeepGlow)
		PartKit.light(lamp, P.DeepGlow.Color, 2, 44, false)
		PartKit.cylinder(model, CF(lamp.Position - V3(0, 5, 0)), 0.4, 10, P.DeepBronze)
	end
	PartKit.block(model, CF(c + V3(0, -0.6, 0)), V3(20, 2, 96), P.DeepStoneDark)
	for index = -4, 4 do
		PartKit.block(model, CF(c + V3(0, 0.42, index * 10)), V3(16, 0.16, 0.7), P.DeepBronze)
	end
	local gate = onFloor("Threshold", 0, 40)
	Gothic.arch(model, CF(gate), 18, 25, 6, P.DeepStone, P.DeepBronze)
	Exotic.pylon(model, gate + V3(-17, 0, 0), 30, 6)
	Exotic.pylon(model, gate + V3(17, 0, 0), 30, 6)
	Gothic.rubble(model, onFloor("Threshold", -20, -26), 10, 12, P.DeepStone, rng)
end

local function undermere(root, ctx)
	local model = PartKit.model(root, "Undermere")
	local rng = Random.new(521)
	local cavern = caverns.Undermere
	local c = onFloor("Undermere", 0, 0)
	-- The Pillar: holds up the roof and the city's last light
	PartKit.cylinder(model, CF(c + V3(0, 1, 0)), 24, 4, P.DeepStoneDark)
	PartKit.cylinder(model, CF(c + V3(0, 1.6, 0)), 19, 4, P.DeepTrim)
	for index = 0, 5 do
		local h = 20
		local r = 9.5 - index * 0.7
		PartKit.cylinder(model, CF(c + V3(0, 3 + h * (index + 0.5), 0)), r, h, if index % 2 == 0 then P.DeepStone else P.DeepStoneDark)
		PartKit.cylinder(model, CF(c + V3(0, 3 + h * (index + 1), 0)), r + 1.4, 1.8, P.DeepBronze)
		PartKit.cylinder(model, CF(c + V3(0, 1.4 + h * (index + 1), 0)), r + 0.5, 1, P.DeepGlowAmber)
	end
	local beacon = PartKit.ball(model, c + V3(0, 60, 0), 3, PartKit.with(P.DeepGlowAmber, { Transparency = 1 }))
	PartKit.light(beacon, P.DeepGlowAmber.Color, 3, 60, false)
	-- Three rings of houses facing the Pillar, higher ones cut into the slope
	local houses = 0
	for ring, info in { { 46, 9 }, { 70, 13 }, { 94, 17 } } do
		for index = 0, info[2] - 1 do
			local angle = index / info[2] * math.pi * 2 + ring * 0.33
			local dx, dz = math.cos(angle) * info[1], math.sin(angle) * info[1]
			local x, z = c.X + dx, c.Z + dz
			local ground = TerrainField.cavern(x, z)
			-- Keep the four tunnel mouths and the main streets open
			local blocked = false
			for _, target in { "Threshold", "BlackMirror", "Foundry", "Anvil" } do
				local other = caverns[target]
				local direction = V3(other.X - cavern.X, 0, other.Z - cavern.Z).Unit
				local along = dx * direction.X + dz * direction.Z
				local across = math.abs(dx * direction.Z - dz * direction.X)
				if along > 0 and across < 17 then
					blocked = true
				end
			end
			if ground and not blocked then
				local lift = (ring - 1) * 3
				local frame = CFrame.lookAt(V3(x, ground + lift, z), V3(c.X, ground + lift, c.Z))
				PartKit.block(model, frame * CF(0, -lift / 2 - 1, 0), V3(20, lift + 4, 20), P.DeepStoneDark)
				Exotic.deepHouse(model, frame, rng:NextNumber(13, 17), rng:NextNumber(12, 15), rng:NextNumber(10, 16) + ring * 2, rng, nil, houses % 4 == 3)
				houses += 1
			end
		end
	end
	for index = 0, 6 do
		local angle = index / 7 * math.pi * 2 + 0.3
		local top = c + V3(math.cos(angle) * 9, 92, math.sin(angle) * 9)
		local anchor = c + V3(math.cos(angle) * 96, 74, math.sin(angle) * 96)
		Exotic.chain(model, top, anchor, 2.6)
		if index % 2 == 0 then
			local middle = top:Lerp(anchor, 0.45) - V3(0, 9, 0)
			PartKit.block(model, CF(middle), V3(4, 6, 4), P.DeepBronze)
			local lamp = PartKit.block(model, CF(middle), V3(3.2, 4.6, 4.2), P.DeepGlowAmber)
			PartKit.light(lamp, P.DeepGlowAmber.Color, 2.4, 60, false)
		end
	end
	-- Night market around the plinth
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2 + 0.5
		local p = c + V3(math.cos(angle) * 30, 0, math.sin(angle) * 30)
		local ground = floorAt(p.X, p.Z, c.Y)
		local frame = CFrame.lookAt(V3(p.X, ground, p.Z), V3(c.X, ground, c.Z))
		PartKit.block(model, frame * CF(0, 1.8, 0), V3(7, 3.4, 2.6), P.DeepTrim)
		PartKit.block(model, frame * CF(0, 7.6, 0.4) * A(0.16, 0, 0), V3(9, 0.4, 6), if index % 2 == 0 then P.BannerIndigo else P.BannerCrimson)
		for _, side in { -1, 1 } do
			PartKit.cylinder(model, frame * CF(side * 3.9, 3.8, 1.8), 0.25, 8, P.DeepBronze)
		end
		Shrine.paperLantern(model, (frame * CF(0, 6, -1)).Position, 0.9, P.DeepGlowAmber.Color, index % 2 == 0)
	end
	emitter(model, c + V3(0, 30, 0), V3(150, 50, 150), "Motes", { Rate = 14, Color = Particles.colors(P.DeepGlowAmber.Color) })
	ctx.log(`Undermere: {houses} houses`)
end

local function blackMirror(root, ctx)
	local model = PartKit.model(root, "BlackMirror")
	local rng = Random.new(531)
	local lake = WorldLayout.Depths.Lake
	local center = V3(lake.X, lake.Level, lake.Z)
	-- Drowned king: only head, shoulders and one raised hand above the surface
	local king = CFrame.lookAt(center + V3(16, -26, -14), center + V3(-60, -26, 30))
	colossus(model, king, 1.5, P.DeepGlow)
	PartKit.block(model, king * CF(-26, 36, -10) * A(0.3, 0, 0.1), V3(6, 30, 6), P.DeepStone)
	for finger = -1, 2 do
		PartKit.block(model, king * CF(-28 + finger * 2.1, 54, -13) * A(0.5, 0, 0), V3(1.6, 8, 1.8), P.DeepTrim)
	end
	-- Broken causeway to a votive isle
	local isle = center + V3(-34, 0, 20)
	PartKit.cylinder(model, CF(isle + V3(0, -4, 0)), 13, 12, P.DeepStoneDark)
	PartKit.cylinder(model, CF(isle + V3(0, 1.8, 0)), 11.6, 0.8, P.DeepTrim)
	Shrine.altar(model, CF(isle + V3(0, 2.2, 0)), P.DeepGlow.Color)
	local shore = V3(center.X - 88, 0, center.Z + 46)
	local shoreY = floorAt(shore.X, shore.Z, -328)
	local start = V3(shore.X, math.max(shoreY + 0.6, lake.Level + 2), shore.Z)
	local finish = isle + V3(-11, 2, 6)
	for index = 0, 7 do
		local t = index / 7
		local p = start:Lerp(finish, t)
		PartKit.block(model, CF(p - V3(0, 0.8, 0)) * A(0, math.atan2(-(finish - start).X, -(finish - start).Z) + rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.03, 0.03)), V3(8, 1.6, 6.4), if index % 2 == 0 then P.DeepStone else P.DeepTrim)
	end
	for index = 1, 20 do
		local angle = index / 20 * math.pi * 2
		local distance = rng:NextNumber(84, 112)
		local x, z = center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
		local ground = TerrainField.cavern(x, z)
		if ground then
			if index % 3 == 0 then
				Nature.rock(model, V3(x, ground, z), rng:NextNumber(7, 14), rng, P.RockDepth)
			else
				Nature.crystals(model, V3(x, ground, z), rng:NextNumber(3, 7), 6, if index % 2 == 0 then P.CrystalBlue else P.CrystalViolet, rng, index % 2 == 1)
			end
		end
	end
	for index = 1, 9 do
		local angle = rng:NextNumber(0, 6.28)
		local distance = rng:NextNumber(20, 60)
		local shard = CF(center + V3(math.cos(angle) * distance, -4, math.sin(angle) * distance)) * A(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4))
		PartKit.crystal(model, shard, rng:NextNumber(1, 2.2), rng:NextNumber(10, 22), P.CrystalTeal)
	end
	emitter(model, center + V3(0, 8, 0), V3(130, 8, 130), "Mist", { Rate = 5 })
	emitter(model, center + V3(0, 26, 0), V3(130, 40, 130), "Motes", { Rate = 14, Color = Particles.colors(P.DeepGlow.Color, P.CrystalViolet.Color) })
end

local function crystalHall(root, ctx)
	local model = PartKit.model(root, "SingingHall")
	local rng = Random.new(541)
	local cavern = caverns.CrystalHall
	local styles = { P.CrystalBlue, P.CrystalViolet, P.CrystalTeal }
	-- Giants leaning in from the walls
	for index = 1, 14 do
		local angle = index / 14 * math.pi * 2
		local distance = cavern.R * rng:NextNumber(0.72, 0.86)
		local x, z = cavern.X + math.cos(angle) * distance, cavern.Z + math.sin(angle) * distance
		local ground = floorAt(x, z, cavern.Floor)
		local style = styles[index % 3 + 1]
		local lean = CF(V3(x, ground - 4, z)) * A(0, -angle, 0) * A(0, 0, rng:NextNumber(0.35, 0.7))
		local height = rng:NextNumber(38, 72)
		local shard = PartKit.crystal(model, lean, height * 0.085, height, style)
		if index % 2 == 0 then
			PartKit.light(shard, style.Color, 2.4, 60, false)
		end
		Nature.crystals(model, V3(x, ground, z), rng:NextNumber(5, 9), 5, style, rng, false)
	end
	for index = 1, 8 do
		local angle, distance = rng:NextNumber(0, 6.28), rng:NextNumber(16, 50)
		local x, z = cavern.X + math.cos(angle) * distance, cavern.Z + math.sin(angle) * distance
		Nature.crystals(model, V3(x, floorAt(x, z, cavern.Floor), z), rng:NextNumber(2, 5), 5, styles[index % 3 + 1], rng, index % 3 == 0)
	end
	-- Stalactites
	for index = 1, 12 do
		local angle, distance = rng:NextNumber(0, 6.28), rng:NextNumber(10, 64)
		local x, z = cavern.X + math.cos(angle) * distance, cavern.Z + math.sin(angle) * distance
		local _, ceiling = TerrainField.cavern(x, z)
		if ceiling then
			PartKit.crystal(model, CF(x, ceiling + 3, z) * A(rad(180), rng:NextNumber(0, 6), 0), rng:NextNumber(1.6, 3.4), rng:NextNumber(14, 34), styles[index % 3 + 1])
		end
	end
	local c = onFloor("CrystalHall", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, 0, 0)), 9, 1.4, P.DeepTrim)
	Exotic.ring(model, CF(c + V3(0, 9, 0)), 9, 1.4, 20, { Style = P.DeepBronze, Glow = P.DeepGlow })
	emitter(model, c + V3(0, 24, 0), V3(120, 44, 120), "Sparkle", { Rate = 14, Color = Particles.colors(P.CrystalBlue.Color, P.CrystalViolet.Color) })
end

local function foundry(root, ctx)
	local model = PartKit.model(root, "ColdFoundry")
	local rng = Random.new(551)
	for index = 0, 4 do
		local angle = index / 5 * math.pi * 2 + 0.4
		local p = onFloor("Foundry", math.cos(angle) * 42, math.sin(angle) * 42)
		Exotic.crucible(model, p, 1.7, index == 2)
		local top = p + V3(0, 60, 0)
		Exotic.chain(model, top, p + V3(0, 26, 0), 2)
	end
	local c = onFloor("Foundry", 0, 0)
	PartKit.block(model, CF(c + V3(0, 0, 0)), V3(38, 2, 26), P.DeepStoneDark)
	-- Half-finished golem on the slab: Gorrath's younger brother
	local body = CF(c + V3(0, 3.6, 0)) * A(0, 0.3, 0)
	PartKit.block(model, body, V3(11, 5, 13), P.DeepStone)
	PartKit.block(model, body * CF(0, 1.4, -10), V3(6, 4.6, 5.6), P.DeepTrim)
	PartKit.block(model, body * CF(0, 2.9, -1), V3(4, 1, 4), P.DeepBronze)
	for _, side in { -1, 1 } do
		PartKit.block(model, body * CF(side * 8.4, -0.4, -2) * A(0, side * 0.3, 0), V3(4, 4, 12), P.DeepStone)
		PartKit.block(model, body * CF(side * 3.4, -0.6, 11.4), V3(4.4, 4, 10), P.DeepStone)
	end
	-- Giant hammer and tongs along the wall
	local hammer = CF(onFloor("Foundry", -20, 46)) * A(0, 0.5, rad(24))
	PartKit.cylinder(model, hammer * CF(0, 17, 0), 1.4, 34, P.DeepBronze)
	PartKit.block(model, hammer * CF(0, 34, 0), V3(16, 10, 10), P.Iron)
	for index = 1, 3 do
		local p = onFloor("Foundry", -44 + index * 22, -50)
		PartKit.block(model, CF(p + V3(0, 10, 0)), V3(12, 20, 6), P.DeepStoneDark)
		local mouth = PartKit.block(model, CF(p + V3(0, 6, 3.1)), V3(6, 8, 0.4), if index == 2 then P.Magma else P.DarkVoid)
		if index == 2 then
			PartKit.light(mouth, P.Magma.Color, 2.6, 46, false)
			mouth:SetAttribute("Ambient", "Forge")
			mouth:AddTag("AmbientSound")
		end
		PartKit.block(model, CF(p + V3(0, 21, 0)), V3(14, 2, 8), P.DeepBronze)
	end
	Gothic.rubble(model, onFloor("Foundry", 26, 20), 12, 12, P.DeepStone, rng)
	emitter(model, c + V3(0, 14, 0), V3(80, 20, 80), "Embers", { Rate = 10 })
end

local function anvil(root, ctx)
	local model = PartKit.model(root, "TheAnvil")
	local rng = Random.new(561)
	local arena = WorldLayout.Arenas.Gorrath
	local c = V3(arena.Center.X, floorAt(arena.Center.X, arena.Center.Z, arena.Center.Y), arena.Center.Z)
	PartKit.cylinder(model, CF(c + V3(0, -0.6, 0)), 62, 2, P.DeepStoneDark)
	PartKit.cylinder(model, CF(c + V3(0, -0.4, 0)), 30, 2, P.DeepTrim)
	PartKit.cylinder(model, CF(c + V3(0, -0.34, 0)), 27, 2, P.DeepStoneDark)
	for index = 0, 7 do
		PartKit.block(model, CF(c + V3(0, 0.46, 0)) * A(0, index * rad(45) + rad(22), 0) * CF(0, 0, -45), V3(2.6, 0.2, 28), P.Magma)
		PartKit.block(model, CF(c + V3(0, 0.44, 0)) * A(0, index * rad(45) + rad(22), 0) * CF(0, 0, -45), V3(4, 0.2, 29), P.DeepBronze)
	end
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2 + rad(90) + rad(22.5)
		local p = V3(c.X + math.cos(angle) * 70, 0, c.Z + math.sin(angle) * 70)
		p = V3(p.X, floorAt(p.X, p.Z, c.Y), p.Z)
		if index % 2 == 0 then
			Exotic.crucible(model, p, 1.8, true)
		else
			Exotic.pylon(model, p, 42, 8, P.DeepGlowAmber)
		end
	end
	-- The anvil that gave the place its name, split in two
	local block = c + V3(0, 0, -74)
	block = V3(block.X, floorAt(block.X, block.Z, c.Y), block.Z)
	PartKit.block(model, CF(block + V3(0, 7, 0)), V3(24, 16, 14), P.Iron)
	PartKit.block(model, CF(block + V3(-14, 18, 0)) * A(0, 0, rad(-7)), V3(26, 9, 18), P.Iron)
	PartKit.block(model, CF(block + V3(15, 17, 0)) * A(0, 0, rad(10)), V3(26, 9, 18), P.Iron)
	PartKit.block(model, CF(block + V3(0, 15, 0)), V3(5, 13, 12), P.Magma)
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		Exotic.chain(model, c + V3(math.cos(angle) * 60, 88, math.sin(angle) * 60), c + V3(math.cos(angle) * 14, 62, math.sin(angle) * 14), 3.2)
	end
	local hammer = CF(c + V3(0, 60, 0))
	PartKit.block(model, hammer, V3(30, 16, 18), P.Iron)
	PartKit.block(model, hammer * CF(0, 14, 0), V3(5, 16, 5), P.DeepBronze)
	PartKit.block(model, hammer * CF(0, -8.4, 0), V3(26, 1.2, 14), P.DeepGlowAmber)
	Gothic.arch(model, CF(192, floorAt(192, -246, -334), -246), 22, 26, 6, P.DeepStone, P.DeepBronze)
	emitter(model, c + V3(0, 10, 0), V3(120, 16, 120), "Embers", { Rate = 20 })
	local _ = rng
end

local function vault(root, ctx)
	local model = PartKit.model(root, "UncountedVault")
	local rng = Random.new(571)
	local c = onFloor("HiddenVault", 0, 0)
	PartKit.cylinder(model, CF(c + V3(0, -0.4, 0)), 22, 2, P.DeepTrim)
	for index = 1, 9 do
		local angle = rng:NextNumber(0, 6.28)
		local p = onFloor("HiddenVault", math.cos(angle) * rng:NextNumber(8, 24), math.sin(angle) * rng:NextNumber(8, 24))
		PartKit.cone(model, CF(p), rng:NextNumber(2.4, 5), rng:NextNumber(2, 4), 7, P.GoldBright)
	end
	for index = 0, 3 do
		local angle = index * rad(90)
		Gothic.pillar(model, onFloor("HiddenVault", math.cos(angle) * 19, math.sin(angle) * 19), 20, 1.8, { Style = P.DeepStone })
	end
	local lamp = PartKit.ball(model, c + V3(0, 16, 0), 1.2, P.DeepGlowAmber)
	PartKit.light(lamp, P.DeepGlowAmber.Color, 2.4, 46, false)
	emitter(model, c + V3(0, 8, 0), V3(36, 12, 36), "Sparkle", { Rate = 9, Color = Particles.colors(P.GoldBright.Color) })
end

-- Lamps through the tunnels so the way is always readable.
local function tunnels(root, ctx)
	local model = PartKit.model(root, "Tunnels")
	local rng = Random.new(581)
	for _, tunnel in WorldLayout.Depths.Tunnels do
		if tunnel.R > 20 then
			local a, b = caverns[tunnel.A], caverns[tunnel.B]
			local from, to = V3(a.X, 0, a.Z), V3(b.X, 0, b.Z)
			local direction = (to - from).Unit
			local first = a.R * 0.8
			local last = (to - from).Magnitude - b.R * 0.8
			local side = 1
			for distance = first, last, 26 do
				local p = from + direction * distance + direction:Cross(Vector3.yAxis) * side * (tunnel.R * 0.5)
				local ground = TerrainField.cavern(p.X, p.Z)
				if ground then
					PartKit.cylinder(model, CF(p.X, ground + 3.4, p.Z), 0.35, 7.6, P.DeepBronze)
					local lamp = PartKit.ball(model, V3(p.X, ground + 7.6, p.Z), 0.9, P.DeepGlow)
					PartKit.light(lamp, P.DeepGlow.Color, 1.6, 34, false)
					Nature.rock(model, V3(p.X, ground, p.Z) + direction * 9, rng:NextNumber(3, 6), rng, P.RockDepth)
				end
				side = -side
			end
		end
	end
end

function Region.build(root, ctx)
	arrival(root, ctx)
	threshold(root, ctx)
	undermere(root, ctx)
	ctx.yield()
	blackMirror(root, ctx)
	crystalHall(root, ctx)
	ctx.yield()
	foundry(root, ctx)
	anvil(root, ctx)
	vault(root, ctx)
	tunnels(root, ctx)
end

return Region
