--!nonstrict
--[[
	REGION 3 - THE VOID LANDS
	Ground that forgot which way is down: the Torn Road, the Obelisk of Unmaking, the
	Shattered City hanging in slices, the Field of Rifts and the Maw.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
local Kits = script.Parent.Parent.Kits
local P = require(Kits.Palette)
local Gothic = require(Kits.Gothic)
local Nature = require(Kits.Nature)
local Exotic = require(Kits.Exotic)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Region = {}

local CrystalVoid = PartKit.style(Enum.Material.Glass, 150, 70, 240, { Transparency = 0.15, Reflectance = 0.1 })

local function emitter(parent, position, size, preset, overrides)
	local part = PartKit.block(parent, CF(position), size, PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	Particles.world(part, preset, overrides)
	return part
end

-- Builds something upright at the origin, then moves it to a tilted resting place.
local function displaced(parent, name, frame, build)
	local model = PartKit.model(nil, name)
	build(model)
	model.WorldPivot = CFrame.identity
	model:PivotTo(frame)
	model.Parent = parent
	return model
end

local function tornRoad(root, ctx)
	local model = PartKit.model(root, "TornRoad")
	local rng = Random.new(301)
	local gate = V3(640, ctx.ground(640, 150), 150)
	for _, side in { -1, 1 } do
		local foot = gate + V3(side * 4, 0, side * 15)
		Exotic.tendril(model, V3(foot.X, ctx.ground(foot.X, foot.Z), foot.Z), V3(0, 0, -side), 34, 4.4, P.VoidStoneDark)
		Exotic.tendril(model, V3(foot.X + 14, ctx.ground(foot.X + 14, foot.Z), foot.Z + side * 3), V3(0.3, 0, -side), 24, 3.2, P.VoidStoneDark)
		Nature.crystals(model, V3(foot.X - 6, ctx.ground(foot.X - 6, foot.Z), foot.Z), 3.4, 5, CrystalVoid, rng, true)
	end
	local camp = V3(712, 62, 128)
	displaced(model, "CampArch", CF(camp + V3(2, 0, 16)) * A(0, 0.2, 0), function(m)
		Gothic.arch(m, CF(0, 0, 0), 12, 15, 4, P.VoidStone, P.VoidTrim)
	end)
	Gothic.brazier(model, camp + V3(-2, 0, -2), 1.1, true, Color3.fromRGB(190, 100, 255))
	for index = 0, 2 do
		local tent = CF(camp + V3(-16 + index * 15, 0, -13 - (index % 2) * 5)) * A(0, 0.3 * (index - 1), 0)
		for _, side in { -1, 1 } do
			PartKit.block(model, tent * CF(side * 2.4, 3.2, 0) * A(0, 0, side * rad(36)), V3(0.25, 8, 9), P.BannerIndigo)
		end
	end
	for index = 1, 4 do
		PartKit.block(model, CF(camp + V3(-10 + index * 3, 1.2, 8 + (index % 2) * 2.6)) * A(0, index, 0), V3(2.4, 2.4, 2.4), P.PlanksDark)
	end
	emitter(model, camp + V3(0, 4, 0), V3(50, 6, 50), "Void", { Rate = 5 })
end

local function obelisk(root, ctx)
	local model = PartKit.model(root, "ObeliskOfUnmaking")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local rng = Random.new(311)
	local base = V3(960, 62, -110)
	PartKit.cylinder(model, CF(base + V3(0, -0.5, 0)), 40, 2, P.VoidStone)
	PartKit.cylinder(model, CF(base + V3(0, 0.2, 0)), 30, 1.6, P.VoidStoneDark)
	Exotic.obelisk(model, base + V3(0, 1, 0), 128, 15, { Broken = true })
	for index = 0, 23 do
		local angle = index / 24 * math.pi * 2
		if index % 2 == 0 then
			PartKit.block(model, CF(base + V3(math.cos(angle) * 34, 0.6, math.sin(angle) * 34)) * A(0, -angle, 0), V3(5, 0.2, 0.7), P.VoidGlow)
		else
			PartKit.block(model, CF(base + V3(math.cos(angle) * 26, 1.1, math.sin(angle) * 26)) * A(0, -angle, 0), V3(0.7, 0.2, 5), P.VoidGlowPink)
		end
	end
	-- Broken orbits
	for index, orbit in { { 24, 46, 3.4, 9 }, { 31, 78, 2.8, -7 }, { 20, 112, 2.4, 12 } } do
		local spinner = PartKit.model(model, "Orbit")
		local frame = CF(base + V3(0, orbit[2], 0)) * A(rad(90) + index * 0.16, 0, index * 0.2)
		Exotic.ring(spinner, frame, orbit[1], orbit[3], 22, { Style = P.VoidStone, Glow = P.VoidGlow, Gap = 0.22, Drift = 1.5, Rng = rng })
		spinner.WorldPivot = frame * A(rad(-90), 0, 0)
		spinner:SetAttribute("SpinSpeed", orbit[4])
		spinner.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		spinner:AddTag("Spinner")
	end
	for index = 0, 6 do
		local angle = index / 7 * math.pi * 2 + 0.3
		local x, z = base.X + math.cos(angle) * 54, base.Z + math.sin(angle) * 54
		Exotic.obelisk(model, V3(x, ctx.ground(x, z) - 1, z), rng:NextNumber(16, 26), 4)
	end
	for index = 1, 12 do
		local angle = rng:NextNumber(0, 6.28)
		local distance = rng:NextNumber(26, 70)
		Exotic.floatingRock(model, base + V3(math.cos(angle) * distance, rng:NextNumber(30, 130), math.sin(angle) * distance), rng:NextNumber(5, 14), rng)
	end
	emitter(model, base + V3(0, 20, 0), V3(80, 40, 80), "Void", { Rate = 16 })
end

local function shatteredCity(root, ctx)
	local model = PartKit.model(root, "ShatteredCity")
	local rng = Random.new(321)
	local base = V3(790, 56, -250)
	-- Buildings still standing, leaning toward the wound in the middle
	displaced(model, "Cathedral", CF(base + V3(-34, 0, -30)) * A(0, rad(120), rad(3)), function(m)
		Gothic.hall(m, CF(0, 0, 0), 24, 44, 22, { Style = P.VoidStone, Hollow = true, Roofless = true, Rise = 20, Glass = P.WindowVoid })
	end)
	displaced(model, "LeaningTower", CF(base + V3(36, -2, -32)) * A(rad(-7), 0, rad(9)), function(m)
		Gothic.squareTower(m, V3(0, 0, 0), 15, 58, { Style = P.VoidStone, Glass = P.WindowVoid, Roof = P.KeepRoofDark, RoofHeight = 30, Pinnacle = 9, WindowColumns = { 0 } })
	end)
	displaced(model, "SunkenKeep", CF(base + V3(44, -9, 26)) * A(rad(10), 0.5, rad(-8)), function(m)
		Gothic.tower(m, V3(0, 0, 0), 11, 44, { Style = P.VoidStone, Glass = P.WindowVoid, Ruined = true })
	end)
	-- Slices that never finished falling
	local slices = {
		{ V3(6, 34, -18), A(0.3, 0.4, 0.5), function(m) Gothic.tower(m, V3(0, 0, 0), 8, 26, { Style = P.VoidStone, Roof = P.KeepRoofDark, RoofHeight = 22, Glass = P.WindowVoid, LitAll = true }) end },
		{ V3(-14, 58, 22), A(-0.4, 1.1, 0.2), function(m) Gothic.hall(m, CF(0, 0, 0), 16, 26, 14, { Style = P.VoidStone, Rise = 12, Glass = P.WindowVoid }) end },
		{ V3(38, 74, 4), A(0.7, 0.2, -0.5), function(m) Gothic.arch(m, CF(0, 0, 0), 14, 20, 5, P.VoidStone, P.VoidTrim) end },
		{ V3(-46, 44, 28), A(0.2, 2.1, 0.9), function(m) Gothic.tower(m, V3(0, 0, 0), 6, 20, { Style = P.VoidStone, Ruined = true, Glass = P.WindowVoid }) end },
		{ V3(16, 100, -44), A(-0.2, 0.7, 0.3), function(m) Gothic.squareTower(m, V3(0, 0, 0), 11, 30, { Style = P.VoidStone, Glass = P.WindowVoid, Roof = P.KeepRoofDark, RoofHeight = 20, Pinnacle = 7, WindowColumns = { 0 } }) end },
	}
	for index, slice in slices do
		displaced(model, "Slice" .. index, CF(base + slice[1]) * slice[2], slice[3])
		for _ = 1, 3 do
			Exotic.floatingRock(model, base + slice[1] + V3(rng:NextNumber(-18, 18), rng:NextNumber(-20, -8), rng:NextNumber(-18, 18)), rng:NextNumber(3, 8), rng)
		end
	end
	-- Street of broken arches
	for index = 0, 3 do
		displaced(model, "StreetArch" .. index, CF(base + V3(-6 + index * 3, 0, 48 - index * 24)) * A(0, 0.06 * index, rad(index * 2.4 - 3)), function(m)
			Gothic.arch(m, CF(0, 0, 0), 15, 18 + index, 4, P.VoidStone, P.VoidTrim)
		end)
	end
	Gothic.rubble(model, base + V3(14, 0, 10), 24, 20, P.VoidStone, rng)
	Exotic.rift(model, CF(base + V3(4, 8, -16)) * A(0, 0.4, 0), 40, P.VoidGlowPink.Color)
	for index = 1, 5 do
		local angle = index * 1.3
		Gothic.brazier(model, base + V3(math.cos(angle) * 30, 0, math.sin(angle) * 34), 1, true, Color3.fromRGB(180, 90, 255))
	end
	emitter(model, base + V3(0, 30, 0), V3(110, 50, 110), "Void", { Rate = 14 })
end

local function riftField(root, ctx)
	local model = PartKit.model(root, "FieldOfRifts")
	local rng = Random.new(331)
	local base = V3(1030, 54, 130)
	local colors = { P.VoidGlow.Color, P.VoidGlowPink.Color, Color3.fromRGB(110, 120, 255) }
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2 + 0.5
		local distance = if index % 2 == 0 then 30 else 48
		local x, z = base.X + math.cos(angle) * distance, base.Z + math.sin(angle) * distance
		Exotic.rift(model, CF(x, ctx.ground(x, z) + 2, z) * A(0, angle * 1.7, 0), rng:NextNumber(16, 30), colors[index % 3 + 1])
		for step = 1, 3 do
			local orbit = angle + step * 2.1
			Exotic.floatingRock(model, V3(x + math.cos(orbit) * 9, ctx.ground(x, z) + rng:NextNumber(6, 26), z + math.sin(orbit) * 9), rng:NextNumber(2.4, 5), rng)
		end
	end
	displaced(model, "Upturned", CF(base + V3(4, 34, -4)) * A(rad(170), 0.6, rad(14)), function(m)
		Gothic.tower(m, V3(0, 0, 0), 8, 28, { Style = P.VoidStone, Roof = P.KeepRoofDark, RoofHeight = 24, Glass = P.WindowVoid, LitAll = true })
	end)
	for index = 1, 7 do
		local angle = rng:NextNumber(0, 6.28)
		local distance = rng:NextNumber(40, 74)
		local x, z = base.X + math.cos(angle) * distance, base.Z + math.sin(angle) * distance
		Nature.crystals(model, V3(x, ctx.ground(x, z), z), rng:NextNumber(2.4, 5), 5, CrystalVoid, rng, index % 2 == 0)
	end
	emitter(model, base + V3(0, 16, 0), V3(110, 30, 110), "Void", { Rate = 14, Color = Particles.colors(P.VoidGlowPink.Color, P.VoidGlow.Color) })
end

local function maw(root, ctx)
	local model = PartKit.model(root, "TheMaw")
	local rng = Random.new(341)
	local arena = WorldLayout.Arenas.Nhal
	local c = arena.Center
	PartKit.cylinder(model, CF(c + V3(0, -0.5, 0)), arena.Radius, 1.4, P.VoidStoneDark)
	PartKit.cylinder(model, CF(c + V3(0, 0.24, 0)), 46, 0.2, P.MarbleDark)
	PartKit.cylinder(model, CF(c + V3(0, 0.3, 0)), 21, 0.2, P.VoidGlow)
	PartKit.cylinder(model, CF(c + V3(0, 0.36, 0)), 20, 0.2, P.DarkVoid)
	for index = 0, 19 do
		local angle = index / 20 * math.pi * 2
		PartKit.block(model, CF(c.X, c.Y + 0.38, c.Z) * A(0, angle, 0) * CF(0, 0, -(if index % 2 == 0 then 33 else 57)), V3(0.6, 0.12, if index % 2 == 0 then 20 else 22), P.VoidGlow)
	end
	-- Fangs closing over the arena
	for index = 0, 15 do
		local angle = index / 16 * math.pi * 2 + rad(90) + rad(11.25)
		local x, z = c.X + math.cos(angle) * 78, c.Z + math.sin(angle) * 78
		Exotic.tendril(model, V3(x, ctx.ground(x, z) - 3, z), V3(-math.cos(angle), 0, -math.sin(angle)), rng:NextNumber(46, 68), rng:NextNumber(5, 7), if index % 2 == 0 then P.VoidStoneDark else P.VoidFlesh)
		if index % 3 == 1 then
			Nature.crystals(model, V3(x, ctx.ground(x, z), z + 8), 4, 5, CrystalVoid, rng, true)
		end
	end
	-- The wound itself: a dead sun caught in a broken crown
	local sun = c + V3(0, 66, -86)
	PartKit.ball(model, sun, 26, PartKit.with(P.DarkVoid, { Collide = false }))
	local crown = PartKit.model(model, "Crown")
	Exotic.ring(crown, CF(sun), 34, 4, 30, { Style = P.VoidStone, Glow = P.VoidGlowPink, Gap = 0.16, Drift = 4, Rng = rng })
	local halo = PartKit.cylinder(model, CF(sun + V3(0, 0, 3)) * A(rad(90), 0, 0), 28.6, 0.6, P.VoidGlow)
	PartKit.light(halo, P.VoidGlow.Color, 4, 60, false)
	Particles.world(halo, "Void", { Rate = 26, Size = Particles.curve({ { 0, 2 }, { 0.5, 9 }, { 1, 1 } }) })
	Gothic.arch(model, CF(c.X - 4, ctx.ground(c.X - 4, -298), -298), 20, 24, 6, P.VoidStone, P.VoidTrim)
	for index = 1, 14 do
		local angle = rng:NextNumber(0, 6.28)
		local distance = rng:NextNumber(60, 110)
		Exotic.floatingRock(model, c + V3(math.cos(angle) * distance, rng:NextNumber(40, 120), math.sin(angle) * distance), rng:NextNumber(6, 18), rng)
	end
	emitter(model, c + V3(0, 10, 0), V3(130, 14, 130), "Void", { Rate = 18 })
end

local function wastes(root, ctx)
	local model = PartKit.model(root, "Wastes")
	local rng = Random.new(351)
	for gx = 616, 1400, 58 do
		for gz = -520, 600, 58 do
			local x, z = gx + rng:NextNumber(-24, 24), gz + rng:NextNumber(-24, 24)
			local info = ctx.site(x, z)
			if info.Free and info.Slope < 1 then
				local y = info.Height
				local roll = rng:NextNumber()
				if roll < 0.16 then
					Exotic.tendril(model, V3(x, y, z), V3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1) + 0.01), rng:NextNumber(14, 36), rng:NextNumber(1.8, 3.6), if rng:NextNumber() < 0.5 then P.VoidStoneDark else P.VoidFlesh)
				elseif roll < 0.36 then
					Nature.crystals(model, V3(x, y, z), rng:NextNumber(1.8, 5), 4, CrystalVoid, rng, roll < 0.2)
				elseif roll < 0.52 then
					Nature.monolith(model, V3(x, y, z), rng:NextNumber(10, 24), rng, P.VoidStoneDark, P.VoidGlow)
				elseif roll < 0.68 then
					Nature.rock(model, V3(x, y, z), rng:NextNumber(6, 18), rng, P.RockVoid)
				elseif roll < 0.8 then
					Nature.deadTree(model, V3(x, y, z), rng:NextNumber(16, 30), rng, P.VoidFlesh)
				end
			end
		end
	end
	-- Black archipelago overhead
	local ceiling = PartKit.model(root, "HangingStones")
	for index = 1, 34 do
		local x, z = rng:NextNumber(650, 1330), rng:NextNumber(-460, 420)
		local size = if index % 5 == 0 then rng:NextNumber(38, 64) else rng:NextNumber(12, 30)
		local y = ctx.ground(x, z) + rng:NextNumber(90, 210)
		Exotic.floatingRock(ceiling, V3(x, y, z), size, rng)
		if size > 38 then
			Gothic.pillar(ceiling, V3(x, y + size * 0.18, z), size * 0.4, size * 0.04, { Broken = true, Style = P.VoidStone })
			Nature.crystals(ceiling, V3(x + size * 0.22, y + size * 0.18, z), size * 0.08, 4, CrystalVoid, rng, false)
		end
	end
	-- Lonely wreckage
	for index, spot in { { 720, 330 }, { 1200, -40 }, { 880, 260 }, { 1230, 280 }, { 680, -120 }, { 930, -420 }, { 1260, -260 } } do
		local x, z = spot[1], spot[2]
		local y = ctx.ground(x, z)
		if index % 2 == 0 then
			displaced(model, "Wreck", CF(x, y - 5, z) * A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), function(m)
				Gothic.tower(m, V3(0, 0, 0), 7, 26, { Style = P.VoidStone, Ruined = true, Glass = P.WindowVoid, WindowRows = { 0.5 } })
			end)
		else
			Exotic.rift(model, CF(x, y + 2, z) * A(0, rng:NextNumber(0, 6), 0), rng:NextNumber(14, 22))
			Gothic.pillar(model, V3(x + 9, ctx.ground(x + 9, z), z), 12, 1.6, { Broken = true, Style = P.VoidStone })
		end
	end
end

function Region.build(root, ctx)
	tornRoad(root, ctx)
	obelisk(root, ctx)
	ctx.yield()
	shatteredCity(root, ctx)
	riftField(root, ctx)
	ctx.yield()
	maw(root, ctx)
	wastes(root, ctx)
end

return Region
