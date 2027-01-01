--!nonstrict
--[[
	Exotic kit: signature pieces for the Void Lands, the Sky Kingdom and the Forgotten
	Depths - obelisks, rifts, halo rings, bell towers, dwarven-scale facades.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Exotic = {}

--------------------------------------------------------------------------------
-- VOID
--------------------------------------------------------------------------------
-- Jagged rock hanging in the air. Tagged so the client can bob it gently.
function Exotic.floatingRock(parent, position, size, rng, style)
	style = PartKit.vary(style or P.RockVoid, rng, 0.14)
	local frame = CF(position) * A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3))
	PartKit.block(parent, frame, V3(size, size * 0.4, size * 0.8), style)
	PartKit.cone(parent, frame * CF(0, -size * 0.16, 0) * A(rad(180), 0, 0), size * 0.46, size * rng:NextNumber(0.7, 1.2), 5, style)
	PartKit.block(parent, frame * CF(size * 0.3, size * 0.16, size * 0.1) * A(0.4, 0.7, 0.2), V3(size * 0.5, size * 0.4, size * 0.5), style)
end

function Exotic.obelisk(parent, base, height, width, options)
	options = options or {}
	local stone, glow = options.Stone or P.VoidStoneDark, options.Glow or P.VoidGlow
	PartKit.block(parent, CF(base + V3(0, 1.5, 0)), V3(width * 3, 4, width * 3), P.VoidStone)
	PartKit.block(parent, CF(base + V3(0, 4.6, 0)) * A(0, rad(45), 0), V3(width * 1.9, 3, width * 1.9), P.VoidTrim)
	local levels = 5
	for index = 1, levels do
		local t = (index - 1) / levels
		local w = width * (1 - t * 0.42)
		local h = height / levels
		local twist = if options.Broken and index > 3 then 0.1 * (index - 3) else 0
		local lift = if options.Broken and index > 3 then (index - 3) * 5 else 0
		local frame = CF(base + V3(0, 5 + h * (index - 0.5) + lift, 0)) * A(twist, twist * 3, twist)
		PartKit.block(parent, frame, V3(w, h * 0.98, w), stone)
		for side = 0, 3 do
			local face = frame * A(0, side * rad(90), 0) * CF(0, 0, -w / 2 - 0.05)
			PartKit.block(parent, face, V3(w * 0.09, h * 0.8, 0.2), glow)
			PartKit.block(parent, face * CF(0, h * 0.2 * (if index % 2 == 0 then 1 else -1), 0) * A(0, 0, rad(45)), V3(w * 0.3, w * 0.3, 0.16), glow)
			PartKit.block(parent, face * CF(0, h * 0.2 * (if index % 2 == 0 then 1 else -1), -0.04) * A(0, 0, rad(45)), V3(w * 0.2, w * 0.2, 0.2), stone)
		end
	end
	local top = base + V3(0, 5 + height + (if options.Broken then 14 else 0), 0)
	PartKit.cone(parent, CF(top), width * 0.42, width * 1.2, 4, stone)
	local core = PartKit.ball(parent, top + V3(0, width * 1.9, 0), width * 0.3, glow)
	PartKit.light(core, glow.Color, 3, 60, false)
	Particles.world(core, "Void", { Size = Particles.curve({ { 0, 1 }, { 0.4, width * 0.8 }, { 1, 0.3 } }) })
	return core
end

-- A broken ring standing upright; `gap` fraction of segments is missing. Frame faces -Z.
function Exotic.ring(parent, frame, radius, thickness, segments, options)
	options = options or {}
	local style, glow = options.Style or P.VoidStone, options.Glow
	local rng = options.Rng or Random.new(4)
	for index = 1, segments do
		if not (options.Gap and rng:NextNumber() < options.Gap) then
			local angle = index / segments * math.pi * 2
			local drift = if options.Drift then rng:NextNumber(0, options.Drift) else 0
			local piece = frame * A(0, 0, angle) * CF(0, radius + drift, 0) * A(drift * 0.03, drift * 0.02, 0)
			PartKit.block(parent, piece, V3(math.pi * 2 * radius / segments * 1.04, thickness, thickness * 1.2), style)
			if glow and index % 2 == 0 then
				PartKit.block(parent, piece * CF(0, 0, -thickness * 0.62), V3(math.pi * 2 * radius / segments * 0.6, thickness * 0.16, 0.2), glow)
			end
		end
	end
end

-- Tear in the world: a vertical shard of light with a black heart.
function Exotic.rift(parent, frame, height, color)
	color = color or P.VoidGlow.Color
	local heart
	for index = 1, 5 do
		local t = (index - 3) / 2
		local h = height * (0.42 - math.abs(t) * 0.1)
		local piece = frame * CF(math.sin(index * 2.1) * height * 0.05, height * 0.5 + t * height * 0.36, 0) * A(0, 0, math.sin(index * 1.7) * 0.4)
		PartKit.block(parent, piece, V3(height * (0.12 - math.abs(t) * 0.04), h, 0.3), PartKit.with(P.VoidGlow, { Color = color }))
		local dark = PartKit.block(parent, piece * CF(0, 0, -0.05), V3(height * (0.07 - math.abs(t) * 0.025), h * 0.86, 0.5), PartKit.with(P.DarkVoid, { Collide = false }))
		if index == 3 then
			heart = dark
		end
	end
	Particles.world(heart, "Void", { Color = Particles.colors(color, Color3.fromRGB(30, 10, 60)), Rate = 12 })
	PartKit.light(heart, color, 2.4, height * 3, false)
	heart:SetAttribute("Ambient", "Rift")
	heart:AddTag("AmbientSound")
	return heart
end

-- Curling spike of corrupted stone.
function Exotic.tendril(parent, base, direction, height, radius, style)
	style = style or P.VoidStoneDark
	local cursor = base - V3(0, 2, 0)
	local flat = V3(direction.X, 0, direction.Z).Unit
	for index = 1, 7 do
		local t = index / 7
		local step = (Vector3.yAxis * math.cos(t * 1.9) + flat * math.sin(t * 1.9)) * height / 6
		local target = cursor + step
		PartKit.rod(parent, cursor, target + step.Unit * radius * 0.3, radius * (1.05 - t * 0.9), style)
		cursor = target
	end
	return cursor
end

--------------------------------------------------------------------------------
-- SKY
--------------------------------------------------------------------------------
function Exotic.skyColumn(parent, position, height, radius, broken)
	PartKit.block(parent, CF(position + V3(0, 0.7, 0)), V3(radius * 3, 1.4, radius * 3), P.SkyMarbleBlue)
	PartKit.cylinder(parent, CF(position + V3(0, 1.8, 0)), radius * 1.25, 0.8, P.SkyGold)
	PartKit.cylinder(parent, CF(position + V3(0, 1.6 + height / 2, 0)), radius, height, P.SkyMarble)
	if not broken then
		PartKit.cylinder(parent, CF(position + V3(0, height + 1.4, 0)), radius * 1.3, 0.8, P.SkyGold)
		PartKit.block(parent, CF(position + V3(0, height + 2.4, 0)), V3(radius * 3.2, 1.4, radius * 3.2), P.SkyMarbleBlue)
	else
		PartKit.block(parent, CF(position + V3(0, height + 1.4, 0)) * A(0.3, 0.6, 0.2), V3(radius * 1.5, radius, radius * 1.5), P.SkyMarble)
	end
end

function Exotic.dome(parent, position, radius, options)
	options = options or {}
	-- Tiled courses instead of a sphere, so nothing bulges through the ceiling below
	local courses = 7
	for index = 0, courses - 1 do
		local low, high = index / courses * rad(86), (index + 1) / courses * rad(86)
		local lift = options.Squash or 0.9
		local y0, y1 = math.sin(low) * radius * lift, math.sin(high) * radius * lift
		PartKit.cylinder(parent, CF(position + V3(0, (y0 + y1) / 2, 0)), math.cos((low * 0.7 + high * 0.3)) * radius, y1 - y0 + 0.1, options.Style or P.SkyRoof)
	end
	PartKit.cylinder(parent, CF(position), radius * 1.06, 1.4, P.SkyGold)
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		local a = position + V3(math.cos(angle) * radius * 1.005, 0, math.sin(angle) * radius * 1.005)
		local squash = options.Squash or 0.9
		local previous = a
		for step = 1, 4 do
			local lift = step / 4 * rad(88)
			local point = position
				+ V3(math.cos(angle) * math.cos(lift) * radius * 1.01, math.sin(lift) * radius * squash * 1.01, math.sin(angle) * math.cos(lift) * radius * 1.01)
			PartKit.bar(parent, previous, point, 0.7, 0.5, P.SkyGold)
			previous = point
		end
	end
	PartKit.cylinder(parent, CF(position + V3(0, radius * (options.Squash or 0.9) + 2.4, 0)), 0.4, 6, P.SkyGold)
	PartKit.ball(parent, position + V3(0, radius * (options.Squash or 0.9) + 5.6, 0), 1, P.SkyGlow)
end

-- Open circular temple with a dome.
function Exotic.rotunda(parent, position, radius, height, options)
	options = options or {}
	PartKit.cylinder(parent, CF(position + V3(0, 0.6, 0)), radius + 6, 1.6, P.SkyPaving)
	PartKit.cylinder(parent, CF(position + V3(0, 1.7, 0)), radius + 3, 1.2, P.SkyMarbleBlue)
	local columns = options.Columns or 10
	for index = 1, columns do
		local angle = index / columns * math.pi * 2
		Exotic.skyColumn(parent, position + V3(math.cos(angle) * radius, 2.2, math.sin(angle) * radius), height, radius * 0.07, false)
	end
	PartKit.cylinder(parent, CF(position + V3(0, height + 6.4, 0)), radius + 2, 3, P.SkyMarble)
	PartKit.cylinder(parent, CF(position + V3(0, height + 8.2, 0)), radius + 2.6, 0.8, P.SkyGold)
	Exotic.dome(parent, position + V3(0, height + 8.4, 0), radius * 0.94, options)
end

-- Giant halo floating above a landmark: concentric golden rings.
function Exotic.halo(parent, frame, radius, segments, style, tag)
	local model = PartKit.model(parent, "Halo")
	for index = 1, segments do
		local angle = index / segments * math.pi * 2
		local piece = frame * A(0, angle, 0) * CF(0, 0, -radius)
		PartKit.block(model, piece, V3(math.pi * 2 * radius / segments * 1.02, 1, 1.8), PartKit.with(style, { Collide = false }))
		if index % 3 == 0 then
			PartKit.block(model, piece * CF(0, 0, -2.4) * A(0, rad(45), 0), V3(2, 0.6, 2), PartKit.with(style, { Collide = false }))
		end
	end
	model.WorldPivot = frame
	if tag then
		model:SetAttribute("SpinSpeed", tag)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:AddTag("Spinner")
	end
	return model
end

function Exotic.bellTower(parent, base, height, options)
	options = options or {}
	local w = options.Width or 11
	PartKit.block(parent, CF(base + V3(0, 1, 0)), V3(w + 6, 4, w + 6), P.SkyMarbleBlue)
	PartKit.block(parent, CF(base + V3(0, height * 0.32, 0)), V3(w, height * 0.64, w), P.SkyMarble)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			PartKit.block(parent, CF(base + V3(x * w * 0.48, height * 0.46, z * w * 0.48)), V3(2, height * 0.92, 2), P.SkyMarbleBlue)
		end
	end
	PartKit.block(parent, CF(base + V3(0, height * 0.64, 0)), V3(w + 2, 1.4, w + 2), P.SkyGold)
	PartKit.block(parent, CF(base + V3(0, height * 0.93, 0)), V3(w + 3, 2, w + 3), P.SkyGold)
	PartKit.cone(parent, CF(base + V3(0, height * 0.94 + 1, 0)), w * 0.78, height * 0.34, 8, P.SkyRoof)
	local bell = PartKit.model(parent, "Bell")
	local anchor = CF(base + V3(0, height * 0.84, 0))
	PartKit.cylinder(bell, anchor, w * 0.2, w * 0.3, P.SkyGold)
	PartKit.cylinder(bell, anchor * CF(0, -w * 0.18, 0), w * 0.26, w * 0.16, P.SkyGold)
	PartKit.cylinder(bell, anchor * CF(0, -w * 0.28, 0), w * 0.32, w * 0.08, P.SkyGold)
	PartKit.ball(bell, (anchor * CF(0, -w * 0.36, 0)).Position, w * 0.07, P.Iron)
	bell.WorldPivot = anchor * CF(0, w * 0.16, 0)
	for side = 0, 3 do
		local face = CF(base) * A(0, side * rad(90), 0)
		PartKit.block(parent, face * CF(0, height * 0.34, -w / 2 - 0.1), V3(w * 0.22, height * 0.28, 0.4), P.SkyGlass)
		PartKit.block(parent, face * CF(0, height * 0.5, -w / 2 - 0.15), V3(w * 0.4, 0.8, 0.6), P.SkyGold)
	end
	return bell
end

-- Winged statue of an Aetherion warden. ~22 studs tall at scale 1.
function Exotic.wingedStatue(parent, frame, scale, brokenWing)
	local function b(x, y, z, sx, sy, sz, style, rx, ry, rz)
		PartKit.block(parent, frame * CF(x * scale, y * scale, z * scale) * A(rx or 0, ry or 0, rz or 0), V3(sx, sy, sz) * scale, style or P.SkyMarble)
	end
	b(0, 1.2, 0, 8, 2.4, 8, P.SkyMarbleBlue)
	b(0, 2.6, 0, 6.6, 0.5, 6.6, P.SkyGold)
	b(0, 6, 0, 3.6, 6.8, 3)
	b(0, 5, 0.6, 4.6, 5, 3.4)
	b(0, 11, 0, 3.4, 4, 2.4)
	b(0, 14.4, 0, 1.8, 2.2, 1.9)
	b(0, 16.4, 0.5, 4, 0.3, 4, P.SkyGold)
	for _, side in { -1, 1 } do
		b(side * 2.2, 11.4, -1, 1.1, 3.6, 1.2, P.SkyMarble, 0.7, 0, side * 0.2)
		local reach = if brokenWing and side > 0 then 2 else 5
		for index = 1, reach do
			b(
				side * (2 + index * 1.5),
				13.4 + index * 1.5 - (index * index) * 0.12,
				1.6 + index * 0.2,
				1.5,
				9 - index * 0.7,
				0.4,
				if index % 2 == 0 then P.SkyMarbleBlue else P.SkyMarble,
				0.12,
				side * -0.2,
				side * (0.3 + index * 0.14)
			)
		end
	end
	b(0, 8.4, -2.6, 0.5, 11, 0.5, P.SkyGold)
	b(0, 14.4, -2.6, 1.6, 2.2, 0.4, P.SkyGlow, 0, 0, rad(45))
end

--------------------------------------------------------------------------------
-- DEPTHS
--------------------------------------------------------------------------------
-- Monumental pylon with glowing glyph bands.
function Exotic.pylon(parent, base, height, width, glow)
	glow = glow or P.DeepGlow
	PartKit.block(parent, CF(base + V3(0, 1, 0)), V3(width * 1.6, 5, width * 1.6), P.DeepStoneDark)
	PartKit.block(parent, CF(base + V3(0, height * 0.5, 0)), V3(width, height, width), P.DeepStone)
	for index = 1, 3 do
		local y = height * (0.2 + index * 0.22)
		PartKit.block(parent, CF(base + V3(0, y, 0)), V3(width * 1.12, 1.2, width * 1.12), P.DeepBronze)
		PartKit.block(parent, CF(base + V3(0, y + 1.1, 0)), V3(width * 1.03, 0.5, width * 1.03), glow)
	end
	PartKit.block(parent, CF(base + V3(0, height + 1, 0)), V3(width * 1.4, 2.4, width * 1.4), P.DeepTrim)
end

-- Stepped house block with lit slit windows; the drowned city is made of these.
function Exotic.deepHouse(parent, frame, width, depth, height, rng, glow, dead)
	glow = glow or P.DeepGlowAmber
	local style = PartKit.vary(P.DeepStone, rng, 0.12)
	PartKit.block(parent, frame * CF(0, height / 2 - 2, 0), V3(width, height + 4, depth), style)
	PartKit.block(parent, frame * CF(0, height + 0.6, 0), V3(width + 2, 1.6, depth + 2), P.DeepTrim)
	local upper = height * rng:NextNumber(0.45, 0.75)
	PartKit.block(parent, frame * CF(0, height + upper / 2, depth * 0.08), V3(width * 0.72, upper, depth * 0.72), style)
	PartKit.block(parent, frame * CF(0, height + upper + 0.5, depth * 0.08), V3(width * 0.8, 1.2, depth * 0.8), P.DeepBronze)
	PartKit.block(parent, frame * CF(0, 3.6, -depth / 2 - 0.1), V3(4, 7.2, 0.6), P.DarkVoid)
	PartKit.block(parent, frame * CF(0, 7.8, -depth / 2 - 0.5), V3(6, 1.2, 1.6), P.DeepBronze)
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * 2.6, 3.8, -depth / 2 - 0.4), V3(1.2, 7.6, 1.4), P.DeepTrim)
		local lit = not dead and rng:NextNumber() < 0.7
		PartKit.block(parent, frame * CF(side * width * 0.34, height * 0.66, -depth / 2 - 0.05), V3(1.2, height * 0.3, 0.4), if lit then glow else P.DarkVoid)
		PartKit.block(parent, frame * CF(side * width * 0.18, height + upper * 0.5, depth * 0.08 - depth * 0.36 - 0.05), V3(1, upper * 0.5, 0.4), if lit then glow else P.DarkVoid)
	end
	if not dead then
		local lamp = PartKit.block(parent, frame * CF(0, 8.9, -depth / 2 - 1), V3(1, 1, 1), glow)
		PartKit.light(lamp, glow.Color, 1.6, 26, false)
	end
end

-- Colossal hanging chain.
function Exotic.chain(parent, top, bottom, link, style)
	style = style or P.DeepBronze
	local delta = bottom - top
	local count = math.max(2, math.floor(delta.Magnitude / (link * 1.5)))
	local frame = CFrame.lookAt(top, bottom, if math.abs(delta.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	for index = 1, count do
		local piece = frame * CF(0, 0, -(index - 0.5) * delta.Magnitude / count) * A(0, 0, if index % 2 == 0 then rad(90) else 0)
		for _, side in { -1, 1 } do
			PartKit.block(parent, piece * CF(side * link * 0.42, 0, 0), V3(link * 0.22, link * 0.26, link * 1.9), PartKit.with(style, { Collide = false }))
			PartKit.block(parent, piece * CF(0, 0, side * link * 0.86), V3(link, link * 0.26, link * 0.24), PartKit.with(style, { Collide = false }))
		end
	end
end

-- Forge crucible with molten metal.
function Exotic.crucible(parent, position, scale, lit)
	PartKit.cylinder(parent, CF(position + V3(0, 3, 0) * scale), 5 * scale, 6 * scale, P.DeepBronze)
	PartKit.cylinder(parent, CF(position + V3(0, 6.2, 0) * scale), 5.6 * scale, 1 * scale, P.Iron)
	local melt = PartKit.cylinder(parent, CF(position + V3(0, 6.5, 0) * scale), 4.4 * scale, 0.5 * scale, if lit then P.Magma else P.DeepStoneDark)
	if lit then
		PartKit.light(melt, P.Magma.Color, 3, 50 * scale, false)
		Particles.world(melt, "Embers", { Rate = 12 })
	end
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		PartKit.block(parent, CF(position + V3(math.cos(angle) * 5.2, 2, math.sin(angle) * 5.2) * scale) * A(0, -angle, 0), V3(1.4, 6, 1.6) * scale, P.Iron)
	end
	return melt
end

return Exotic
