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
-- Loose pieces that float on their own. The client lets every "Floater" near the player
-- rise, sink and turn slowly (Controllers/Scenery).
local function adrift(parent)
	local model = PartKit.model(parent, "Adrift")
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Floater")
	return model
end

-- Thin line of light along `points`, which lie in the X-Y plane of `face`.
local function crack(parent, face, points, width, style)
	for index = 1, #points - 1 do
		local a, along = points[index], points[index + 1] - points[index]
		PartKit.block(
			parent,
			face * CF(a.X + along.X / 2, a.Y + along.Y / 2, 0) * A(0, 0, math.atan2(along.Y, along.X)),
			V3(along.Magnitude + width * 0.7, width, width * 0.6),
			style
		)
		width *= 0.84
	end
end

-- A piece of land that never came down: a broad chiselled top, a long point underneath that
-- hangs off the middle, smaller shards grown to it. Where the Void tore it loose, a thin
-- crack still glows.
function Exotic.floatingRock(parent, position, size, rng, style)
	style = PartKit.vary(style or P.RockVoid, rng, 0.14)
	local frame = CF(position) * A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3))
	local reach = rng:NextNumber(0.7, 1.2)
	local extra = Random.new(math.floor(position.X * 31 + position.Z * 17 + position.Y * 7))
	local waist = frame * CF(0, -size * 0.1, 0)
	local deep, tall, foot = size * 0.86, size * 0.42, size * (reach + 0.06)
	local hand = if extra:NextNumber() < 0.5 then -1 else 1
	local lean, back = hand * extra:NextNumber(0.1, 0.22), 0.1
	local light, dark = PartKit.shade(style, 1.14), PartKit.shade(style, 0.84)
	local slope = 0.26
	if size < 5 then
		slope = 0
		PartKit.block(parent, waist * CF(0, tall / 2, 0), V3(size, tall, deep), style)
	else
		PartKit.boulder(parent, waist, V3(size, tall, deep), V3(0.22 + hand * 0.06, 0.22 - hand * 0.06, slope), light, style)
	end
	PartKit.peak(parent, waist * A(math.pi, 0, 0), V3(size, foot, deep), dark, lean, -back)
	if size >= 5 then
		-- Shards that broke off earlier and grew on again
		local shard = PartKit.with(PartKit.shade(style, 0.7), { Collide = false, Shadow = false })
		PartKit.corner(
			parent,
			waist * CF(-hand * size * 0.27, -foot * 0.3, deep * 0.16) * A(math.pi, 0.5 * hand, 0),
			V3(size * 0.46, foot * 0.72, size * 0.44),
			shard
		)
		PartKit.corner(
			parent,
			waist * CF(hand * size * 0.34, -foot * 0.16, -deep * 0.2) * A(math.pi, 2 * hand, 0.1),
			V3(size * 0.34, foot * 0.5, size * 0.36),
			PartKit.with(shard, { Color = dark.Color })
		)
	end
	if size >= 9 then
		PartKit.wedge(
			parent,
			waist * CF(-hand * size * 0.14, tall + size * 0.03, deep * 0.16) * A(0.06, 0.8 * hand, 0),
			V3(size * 0.42, size * 0.2, size * 0.44),
			PartKit.with(style, { Shadow = false })
		)
	end
	if style.Color.R + style.Color.G < 0.9 then
		-- Each side of the point meets the slope above it in one edge: a crack runs over it
		local glow = PartKit.with(P.VoidGlow, { Collide = false, Shadow = false })
		local function side(turn, half, slant, tip, mirror, points, above)
			local edge = waist * A(0, turn, 0) * CF(0, 0, -half)
			local lower = edge * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, V3(0, foot, -(half + tip)).Unit)
			local function at(list)
				local placed = {}
				for index, point in list do
					placed[index] = V3(point[1] * mirror, point[2], 0) * size
				end
				return placed
			end
			crack(parent, lower, at(points), size * 0.036, glow)
			if above and size >= 5 then
				crack(parent, edge * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, V3(0, tall, slant).Unit), at(above), size * 0.032, glow)
			end
		end
		side(0, deep / 2, deep * slope, deep * back, hand, { { -0.05, 0 }, { 0.06, -0.24 }, { -0.01, -0.46 }, { 0.05, -0.66 } }, { { -0.05, 0 }, { 0.04, 0.2 }, { -0.07, 0.36 } })
		if size >= 5 then
			side(0, deep / 2, 0, deep * back, hand, { { 0.06, -0.24 }, { 0.2, -0.14 } })
			side(-hand * rad(90), size / 2, size * 0.16, -size * math.abs(lean), 1, { { 0.06, 0 }, { -0.03, -0.2 }, { 0.03, -0.38 } }, { { 0.06, 0 }, { 0.14, 0.18 } })
		end
	end
	if size > 8 then
		local loose = adrift(parent)
		for index = 1, 2 do
			local angle = index * 2.6 + extra:NextNumber(0, 1.6)
			local small = size * extra:NextNumber(0.1, 0.18)
			PartKit.corner(
				loose,
				frame * CF(math.cos(angle) * size * 0.8, -size * extra:NextNumber(0.1, 0.4), math.sin(angle) * size * 0.74) * A(extra:NextNumber(0, 6), angle, 0),
				V3(small, small * 1.2, small * 0.9),
				PartKit.with(PartKit.shade(style, 0.8), { Collide = false })
			)
		end
	end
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

-- Tear in the world: a crooked crack of darkness with a burning edge and stars inside.
function Exotic.rift(parent, frame, height, color)
	color = color or P.VoidGlow.Color
	local rim, dark = PartKit.with(P.VoidGlow, { Color = color }), PartKit.with(P.DarkVoid, { Collide = false })
	local extra = Random.new(math.floor(frame.X * 13 + frame.Z * 7))
	local function shard(x, y, above, below, wide, tilt, grow, thickness, style)
		local axis = V3(math.sin(tilt), math.cos(tilt), 0)
		local across = V3(axis.Y, -axis.X, 0)
		local middle = V3(x, y, 0)
		local top = frame * ((middle + axis * (above + grow * 1.6)) * height)
		local bottom = frame * ((middle - axis * (below + grow * 1.6)) * height)
		local left = frame * ((middle - across * (wide + grow)) * height)
		local right = frame * ((middle + across * (wide + grow)) * height)
		PartKit.triangle(parent, left, top, right, thickness, style)
		PartKit.triangle(parent, left, bottom, right, thickness, style)
	end
	for _, piece in { { 0.045, 0.19, 0.3, 0.19, 0.045, -0.26 }, { -0.015, 0.5, 0.26, 0.3, 0.082, 0.17 }, { 0.035, 0.8, 0.2, 0.26, 0.05, -0.22 } } do
		shard(piece[1], piece[2], piece[3], piece[4], piece[5], piece[6], 0.02, 0.24, rim)
		shard(piece[1], piece[2], piece[3], piece[4], piece[5], piece[6], 0, 0.5, dark)
	end
	local heart = PartKit.block(parent, frame * CF(0, height * 0.5, 0), V3(height * 0.05, height * 0.2, 0.54), dark)
	heart.Name = "Heart"
	for index = 1, 6 do
		local y = index / 7 * 0.8 + 0.1
		PartKit.ball(parent, frame * (V3(extra:NextNumber(-0.03, 0.03), y, 0) * height), 0.28 + extra:NextNumber(0, 0.1), PartKit.with(P.WindowMoon, { Color = color:Lerp(Color3.new(1, 1, 1), 0.7) }))
	end
	-- Ground and stone are being pulled in
	local loose = adrift(parent)
	for index = 1, 7 do
		local side = if index % 2 == 0 then 1 else -1
		local small = height * extra:NextNumber(0.03, 0.075)
		local y = extra:NextNumber(0.04, 0.86)
		PartKit.corner(
			loose,
			frame * CF(side * height * extra:NextNumber(0.13, 0.24), height * y, height * extra:NextNumber(-0.08, 0.08)) * A(extra:NextNumber(0, 6), extra:NextNumber(0, 6), 0),
			V3(small, small * 1.4, small * 0.8),
			PartKit.with(if index % 3 == 0 then P.VoidTrim else P.VoidStone, { Collide = false })
		)
	end
	Particles.world(heart, "Void", { Color = Particles.colors(color, Color3.fromRGB(30, 10, 60)), Rate = 12 })
	PartKit.light(heart, color, 2.4, height * 3, false)
	heart:SetAttribute("Ambient", "Rift")
	heart:AddTag("AmbientSound")
	return heart
end

-- Curling limb of corrupted stone with thorns on its back and suckers underneath.
function Exotic.tendril(parent, base, direction, height, radius, style)
	style = style or P.VoidStoneDark
	local flat = V3(direction.X, 0, direction.Z).Unit
	local points, radii = { base - V3(0, 2, 0) }, {}
	for index = 1, 8 do
		-- Bends over, then the tip curls in
		local t = index / 8
		local turn = t * 1.9 + t ^ 2.5 * 1.5
		local step = (Vector3.yAxis * math.cos(turn) + flat * math.sin(turn)) * height * (0.215 - t * 0.07)
		table.insert(points, points[index] + step)
		table.insert(radii, radius * (1.08 - t * 0.96))
	end
	PartKit.bough(parent, points, radii, style)
	local thorn = PartKit.with(PartKit.shade(style, 1.35), { Collide = false, Shadow = false })
	local across = flat:Cross(Vector3.yAxis).Unit
	for index = 2, 6 do
		local along = (points[index + 1] - points[index]).Unit
		local outward = across:Cross(along).Unit
		if outward:Dot(points[index + 1] - points[1]:Lerp(points[9], 0.5)) < 0 then
			outward = -outward
		end
		local r = radii[index]
		local middle = points[index]:Lerp(points[index + 1], 0.5)
		if index % 2 == 0 then
			PartKit.taper(parent, middle + outward * r * 0.7, middle + outward * r * 2 - along * r * 0.6, r * 0.24, thorn, 0.4)
		end
		PartKit.ellipsoid(parent, CFrame.lookAt(middle - outward * r * 0.96, middle - outward * r * 2), V3(r * 0.6, r * 0.6, r * 0.24), P.VoidGlowPink)
	end
	return points[9]
end

--------------------------------------------------------------------------------
-- SKY
--------------------------------------------------------------------------------
-- Fluted column with a scrolled capital, or a broken one with a drum lying beside it.
function Exotic.skyColumn(parent, position, height, radius, broken)
	local marble, blue = PartKit.with(P.SkyMarble, { Collide = false }), PartKit.with(P.SkyMarbleBlue, { Collide = false })
	local gold = PartKit.with(P.SkyGold, { Collide = false, Shadow = false })
	local function ring(y, wide, tall, style)
		PartKit.cylinder(parent, CF(position + V3(0, y, 0)), radius * wide, tall, style)
	end
	PartKit.block(parent, CF(position + V3(0, 0.5, 0)), V3(radius * 3, 1, radius * 3), P.SkyMarbleBlue)
	ring(1.3, 1.44, 0.7, marble)
	ring(1.8, 1.22, 0.4, gold)
	-- Squares turned inside a round core leave eight sharp ridges
	local shaft = CF(position + V3(0, 1.6 + height / 2, 0))
	PartKit.cylinder(parent, shaft, radius * 0.9, height, P.SkyMarble)
	local ridge = { [0] = PartKit.with(marble, { Shadow = false }), PartKit.with(blue, { Shadow = false }) }
	for turn = 0, 1 do
		PartKit.block(parent, shaft * CF(0, -0.06 * turn, 0) * A(0, rad(turn * 45), 0), V3(radius * 1.41, height - 0.1, radius * 1.41), ridge[turn])
	end
	if not broken then
		ring(height + 1.3, 1.12, 0.4, gold)
		PartKit.block(parent, CF(position + V3(0, height + 1.95, 0)), V3(radius * 2.5, 0.9, radius * 2.3), marble)
		for _, side in { -1, 1 } do
			local scroll = CF(position + V3(side * radius * 1.26, height + 1.86, 0)) * A(rad(90), 0, 0)
			PartKit.cylinder(parent, scroll, radius * 0.44, radius * 2.6, marble)
		end
		PartKit.block(parent, CF(position + V3(0, height + 2.75, 0)), V3(radius * 3.2, 0.7, radius * 3.2), P.SkyMarbleBlue)
	else
		local turn = (position.X * 0.37 + position.Z * 0.61) % 6.28
		PartKit.peak(parent, CF(position + V3(0, 1.55 + height, 0)) * A(0, turn, 0), V3(radius * 1.38, radius * 1.5, radius * 1.38), marble, 0.32, -0.26)
		local drum = CF(position + V3(math.cos(turn) * radius * 2.9, radius * 0.72, math.sin(turn) * radius * 2.9)) * A(0, turn * 2, rad(90))
		PartKit.cylinder(parent, drum, radius * 0.9, radius * 2, marble)
		PartKit.block(parent, drum, V3(radius * 1.36, radius * 1.96, radius * 1.36), blue)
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

-- Bowl of white fire on a fluted stand. Returns the flame.
function Exotic.skyBrazier(parent, position)
	local B = PartKit.carver(parent, CF(position), 1, P.SkyGold)
	local marble = PartKit.with(P.SkyMarble, { Collide = false })
	B.block({ 0, 0.4, 0 }, { 5, 0.9, 5 }, P.SkyMarbleBlue)
	B.drum({ 0, 1.2, 0 }, 1.9, 0.8, marble)
	B.drum({ 0, 3.2, 0 }, 1.1, 4, P.SkyMarble)
	for turn = 0, 2 do
		B.block({ 0, 3.2, 0 }, { 1.7, 3.9, 1.7 }, marble, { 0, turn * 30, 0 })
	end
	B.drum({ 0, 3.2, 0 }, 1.4, 0.3)
	B.egg({ 0, 5.5, 0 }, { 4.7, 2, 4.7 }, marble)
	B.drum({ 0, 6, 0 }, 2.44, 0.7, marble)
	B.drum({ 0, 6.3, 0 }, 2.6, 0.26)
	B.corona(6.3, 2.5, 10, 1.5)
	local flame = B.drum({ 0, 6.4, 0 }, 2, 0.4, P.SkyGlow)
	return flame
end

-- Clipped hedge in a marble bed: rounded top, a ball at each end, a few blossoms.
function Exotic.hedge(parent, frame, leaf)
	local B = PartKit.carver(parent, frame, 1, leaf)
	local light, bloom = PartKit.shade(leaf, 1.18), PartKit.with(P.LeafSakura, { Shadow = false })
	B.block({ 0, 0.2, 0 }, { 4.4, 1.4, 12.4 }, P.SkyMarble)
	B.block({ 0, 0.94, 0 }, { 4, 0.24, 12 }, PartKit.with(P.SkyGold, { Collide = false }))
	B.block({ 0, 1.9, 0 }, { 2.8, 2.4, 8.4 }, PartKit.with(leaf, { Collide = true }))
	B.drum({ 0, 3, 0 }, 1.4, 8.3, light, { 90, 0, 0 })
	for _, z in { -1, 1 } do
		-- Clipped cube with a ball on top at each end
		B.block({ 0, 2.3, z * 4.7 }, { 3.2, 3.2, 2.4 })
		B.block({ 0, 3.94, z * 4.7 }, { 3.5, 0.3, 2.7 }, light)
		B.ball({ 0, 5.1, z * 4.7 }, 1.15, light)
		B.ball({ 0, 4.3, z * 4.7 }, 0.5)
	end
	-- Shoots the gardener has not seen yet
	for index = 1, 6 do
		B.egg({ (index % 3 - 1) * 1.1, 3.6 + (index % 2) * 0.5, -3.9 + index * 1.15 }, { 0.5, 1, 0.5 }, light, { (index % 2) * 24 - 12, 0, (index % 3 - 1) * -24 })
	end
	for index = 1, 7 do
		local side = if index % 2 == 0 then 1 else -1
		B.ball({ side * 1.42, 1.7 + (index * 0.7) % 1.7, -4.2 + index * 1.05 }, 0.3, bloom)
	end
end

-- Round basin with a small tiered fountain and floating lilies.
function Exotic.basin(parent, position)
	local B = PartKit.carver(parent, CF(position), 1, P.SkyMarble)
	local blue, gold = PartKit.with(P.SkyMarbleBlue, { Collide = false }), PartKit.with(P.SkyGold, { Collide = false })
	B.drum({ 0, 1, 0 }, 3.2, 2, P.SkyMarble)
	B.drum({ 0, 0.3, 0 }, 3.7, 0.7, blue)
	B.drum({ 0, 2, 0 }, 3.6, 0.44, blue)
	B.drum({ 0, 2.16, 0 }, 3, 0.2, PartKit.with(P.DarkVoid, { Collide = false, Color = Color3.fromRGB(60, 92, 150) }))
	local water = B.drum({ 0, 2.24, 0 }, 3, 0.16, PartKit.with(P.Water, { Transparency = 0.3 }))
	B.drum({ 0, 3, 0 }, 0.4, 2)
	B.egg({ 0, 4, 0 }, { 2.6, 0.9, 2.6 })
	B.drum({ 0, 4.2, 0 }, 1.2, 0.12, PartKit.with(P.Water, { Transparency = 0.2 }))
	B.drum({ 0, 4.6, 0 }, 0.22, 1, gold)
	B.ball({ 0, 5.2, 0 }, 0.34, P.SkyGlow)
	for index = 0, 3 do
		local angle = index * rad(90) + 0.5
		local x, z = math.cos(angle), math.sin(angle)
		B.taper({ x * 1.16, 4.1, z * 1.16 }, { x * 1.5, 2.3, z * 1.5 }, 0.1, PartKit.with(P.Water, { Transparency = 0.2 }), 0.1)
		if index < 3 then
			B.drum({ x * 2.3, 2.36, z * 2.3 }, 0.5, 0.06, PartKit.with(P.LeafTeal, { Shadow = false }))
			B.peak({ x * 2.3, 2.36, z * 2.3 }, { 0.44, 0.44, 0.44 }, PartKit.with(P.LeafSakura, { Shadow = false }), { 0, index * 40, 0 })
		end
	end
	water:SetAttribute("Ambient", "Fountain")
	water:AddTag("AmbientSound")
end

-- Tall shelf under a moulding. Books of all sizes, leaning where one is missing.
function Exotic.bookshelf(parent, frame, rng)
	local B = PartKit.carver(parent, frame, 1, P.Planks)
	local dark, gold = PartKit.with(P.PlanksDark, { Collide = false }), PartKit.with(P.SkyGold, { Collide = false })
	local paper = PartKit.with(P.ShrineWall, { Collide = false, Shadow = false })
	B.block({ 0, 5, 0.7 }, { 8, 10, 0.5 }, P.Planks)
	for _, side in { -1, 1 } do
		B.block({ side * 3.85, 5, 0 }, { 0.5, 10, 2 }, P.Planks)
		B.ball({ side * 3.85, 10.9, 0 }, 0.4, gold)
	end
	B.block({ 0, 10.2, 0 }, { 8.9, 0.6, 2.6 }, dark)
	B.block({ 0, 0.3, 0 }, { 8.6, 0.8, 2.4 }, dark)
	local extra = Random.new(math.floor(frame.X * 13 + frame.Z * 7))
	for shelf = 0, 2 do
		local tone = PartKit.with(PartKit.vary(if shelf % 2 == 0 then P.BannerIndigo else P.BannerCrimson, rng, 0.4), { Shadow = false })
		local floor = 0.7 + shelf * 3.1
		B.block({ 0, floor + 3, -0.12 }, { 7.4, 0.24, 1.6 }, dark)
		local x = -3.5
		while x < 3.1 do
			local wide, tall = extra:NextNumber(0.5, 1), extra:NextNumber(1.7, 2.6)
			local roll = extra:NextNumber()
			if roll < 0.12 then
				x += 0.5 -- someone took this one along
			elseif roll < 0.24 then
				B.drum({ x + 0.5, floor + 0.3, 0 }, 0.26, 1.5, paper, { 90, 0, 0 })
				B.drum({ x + 0.9, floor + 0.3, 0.1 }, 0.26, 1.4, paper, { 90, 0, 0 })
				x += 1.3
			else
				local lean = if roll > 0.86 then -11 else 0
				B.block({ x + wide / 2, floor + tall / 2, -0.06 }, { wide * 0.94, tall, 1.4 }, PartKit.shade(tone, extra:NextNumber(0.7, 1.7)), { 0, 0, lean })
				if extra:NextNumber() < 0.34 then
					B.block({ x + wide / 2, floor + tall * 0.7, -0.1 }, { wide * 0.96, 0.14, 1.42 }, PartKit.with(gold, { Shadow = false }), { 0, 0, lean })
				end
				x += wide + (if lean ~= 0 then 0.34 else 0)
			end
		end
	end
end

-- Open book in the air, a loose page beside it. The client lets it beat its covers slowly.
function Exotic.book(parent, frame, cover)
	local model = PartKit.model(parent, "FloatingBook")
	local B = PartKit.carver(model, frame, 1, cover)
	local paper = PartKit.with(P.ShrineWall, { Collide = false, Shadow = false })
	B.block({ 0, 0, 0 }, { 0.3, 0.16, 2.5 })
	for _, side in { -1, 1 } do
		B.block({ side * 0.92, 0.2, 0 }, { 1.7, 0.12, 2.5 }, nil, { 0, 0, side * 13 })
		B.block({ side * 0.86, 0.34, 0 }, { 1.5, 0.2, 2.3 }, paper, { 0, 0, side * 10 })
		B.block({ side * 0.7, 0.52, 0 }, { 1.2, 0.12, 2.24 }, PartKit.shade(paper, 1.08), { 0, 0, side * 2 })
	end
	B.block({ 0.16, 0.2, 1.5 }, { 0.16, 0.05, 0.9 }, PartKit.with(P.SkyGold, { Collide = false }), { 20, 0, 0 })
	B.block({ 1.7, 1.1, -0.7 }, { 1, 0.05, 1.4 }, paper, { 24, 30, 14 })
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Floater")
	return model
end

--------------------------------------------------------------------------------
-- DEPTHS
--------------------------------------------------------------------------------
-- Monumental pylon: three tapering storeys, runes in sunken panels, a caged light on top.
function Exotic.pylon(parent, base, height, width, glow)
	glow = glow or P.DeepGlow
	local bronze, void = PartKit.with(P.DeepBronze, { Collide = false, Shadow = false }), PartKit.with(P.DarkVoid, { Collide = false, Shadow = false })
	local function at(x, y, z)
		return CF(base + V3(x, y, z))
	end
	PartKit.block(parent, at(0, 0.6, 0), V3(width * 1.75, 4, width * 1.75), P.DeepStoneDark)
	PartKit.block(parent, at(0, 3, 0), V3(width * 1.42, 1.6, width * 1.42), P.DeepStone)
	local foot, storey = 3.4, (height - 3.4) / 3
	for index = 0, 2 do
		local w = width * (1.04 - index * 0.13)
		local y = foot + storey * (index + 0.5)
		-- Two crossed slabs leave a deep notch at every corner
		PartKit.block(parent, at(0, y, 0), V3(w, storey, w * 0.66), P.DeepStone)
		PartKit.block(parent, at(0, y, 0), V3(w * 0.66, storey, w), PartKit.with(PartKit.shade(P.DeepStone, 1.1), { Shadow = false }))
		for turn = 0, 270, 90 do
			local face = at(0, y, 0) * A(0, rad(turn), 0) * CF(0, 0, -w / 2 - 0.02)
			if index == 1 then
				PartKit.eclipse(parent, face * CF(0, storey * 0.08, 0), w * 0.27, glow, void)
			else
				PartKit.block(parent, face, V3(w * 0.1, storey * 0.62, 0.2), glow)
			end
		end
		PartKit.block(parent, at(0, foot + storey * (index + 1), 0), V3(w * 1.14, 1.1, w * 1.14), bronze)
	end
	-- Cage: four claws around a floating light
	local top = height + 0.5
	PartKit.block(parent, at(0, top + 0.4, 0), V3(width * 0.9, 0.9, width * 0.9), P.DeepTrim)
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local x, z = math.cos(angle), math.sin(angle)
		PartKit.taper(parent, base + V3(x * width * 0.4, top, z * width * 0.4), base + V3(x * width * 0.5, top + width * 0.62, z * width * 0.5), width * 0.08, bronze, 0.1)
		PartKit.taper(parent, base + V3(x * width * 0.5, top + width * 0.46, z * width * 0.5), base + V3(x * width * 0.14, top + width * 1.02, z * width * 0.14), width * 0.07, bronze, 0.1)
	end
	-- A cube that stands on its corner
	PartKit.block(parent, at(0, top + width * 0.56, 0) * A(rad(45), 0, math.atan(1 / math.sqrt(2))), V3(width, width, width) * 0.34, glow)
end

-- House of the drowned city: two stepped storeys, corner buttresses, a door under a bronze
-- lintel, a round window like the dark sun.
function Exotic.deepHouse(parent, frame, width, depth, height, rng, glow, dead)
	glow = glow or P.DeepGlowAmber
	local style = PartKit.vary(P.DeepStone, rng, 0.12)
	local soft = PartKit.with(PartKit.shade(style, 1.14), { Collide = false, Shadow = false })
	local trim, bronze = PartKit.with(P.DeepTrim, { Collide = false, Shadow = false }), PartKit.with(P.DeepBronze, { Collide = false })
	local void = PartKit.with(P.DarkVoid, { Collide = false, Shadow = false })
	local upper = height * rng:NextNumber(0.45, 0.75)
	local w2, d2, z2 = width * 0.72, depth * 0.72, depth * 0.08
	PartKit.block(parent, frame * CF(0, height / 2 - 2, 0), V3(width, height + 4, depth), style)
	PartKit.block(parent, frame * CF(0, height + 0.5, 0), V3(width + 2, 1.2, depth + 2), P.DeepTrim)
	PartKit.block(parent, frame * CF(0, height + upper / 2, z2), V3(w2, upper, d2), style)
	PartKit.block(parent, frame * CF(0, height + upper + 0.5, z2), V3(w2 * 1.12, 1.2, d2 * 1.12), P.DeepBronze)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			-- Buttresses lean against the corners, merlons crown them
			PartKit.wedge(parent, frame * CF(x * (width / 2 + 0.5), height * 0.42, z * (depth / 2 - 1.3)) * A(0, -x * rad(90), 0), V3(2, height * 0.84 + 2, 1.2), soft)
			PartKit.block(parent, frame * CF(x * (width / 2 + 0.2), height + 1.9, z * (depth / 2 + 0.2)), V3(1.8, 1.8, 1.8), trim)
		end
	end
	-- Steps and door
	PartKit.block(parent, frame * CF(0, 0.3, -depth / 2 - 1.5), V3(6, 0.8, 3), P.DeepStoneDark)
	PartKit.block(parent, frame * CF(0, 3.6, -depth / 2 - 0.1), V3(3.6, 6.4, 0.6), void)
	for _, side in { -1, 1 } do
		PartKit.wedge(parent, frame * CF(side * 0.9, 7.6, -depth / 2 - 0.1) * A(0, side * rad(90), 0), V3(0.6, 1.6, 1.8), void)
		PartKit.block(parent, frame * CF(side * 2.4, 4, -depth / 2 - 0.5), V3(1.1, 7.6, 1.3), trim)
	end
	PartKit.block(parent, frame * CF(0, 8.7, -depth / 2 - 0.7), V3(6.6, 0.8, 1.9), bronze)
	for _, side in { -1, 1 } do
		local lit = not dead and rng:NextNumber() < 0.7
		local pane = if lit then glow else void
		-- Slit window in a frame, two crossbars
		local tall = height * 0.3
		local low = frame * CF(side * width * 0.34, height * 0.62, -depth / 2)
		PartKit.block(parent, low * CF(0, 0, -0.1), V3(1.9, tall + 1.2, 0.5), trim)
		PartKit.block(parent, low * CF(0, 0, -0.24), V3(1, tall, 0.5), pane)
		PartKit.block(parent, low * CF(0, 0, -0.34), V3(1.4, 0.24, 0.5), bronze)
		PartKit.block(parent, low * CF(0, -tall / 2 - 0.7, -0.5), V3(2.5, 0.4, 1.2), bronze)
		-- Side walls are not blind
		PartKit.block(parent, frame * CF(side * (width / 2 + 0.05), height * 0.6, 0), V3(0.4, tall * 0.8, 1), pane)
		PartKit.block(parent, frame * CF(side * (width / 2 + 0.02), height * 0.6, 0), V3(0.3, tall * 0.8 + 1, 1.8), trim)
		if side < 0 then
			local sun = frame * CF(0, height + upper * 0.52, z2 - d2 / 2 - 0.1) * A(rad(90), 0, 0)
			local r = math.min(w2, upper) * 0.24
			PartKit.cylinder(parent, sun, r * 1.24, 0.5, bronze)
			PartKit.cylinder(parent, sun * CF(0, -0.12, 0), r, 0.5, pane)
			PartKit.cylinder(parent, sun * CF(0, -0.2, 0), r * 0.62, 0.5, void)
		end
	end
	-- Chimney pipe with a collar
	local pipe = frame * CF(width * 0.3, height + upper * 0.5 + 2.2, depth * 0.34)
	PartKit.cylinder(parent, pipe, 0.8, upper + 4, P.DeepBronze)
	PartKit.cylinder(parent, pipe * CF(0, upper * 0.5 + 1.6, 0), 1.15, 0.7, bronze)
	if not dead then
		local lamp = PartKit.ball(parent, (frame * CF(0, 7.2, -depth / 2 - 1.5)).Position, 0.5, glow)
		PartKit.cylinder(parent, frame * CF(0, 8, -depth / 2 - 1.5), 0.08, 1.2, bronze)
		PartKit.light(lamp, glow.Color, 1.6, 26, false)
	end
end

-- Lamp of the Depths: three claws on the ground, a ribbed post, four prongs that hold the
-- light. `position` is the middle of the light, `drop` its height above the ground.
function Exotic.deepLamp(parent, position, drop, size, glow, range, strength)
	local bronze = PartKit.with(P.DeepBronze, { Collide = false, Shadow = false })
	local foot = position - V3(0, drop, 0)
	PartKit.cylinder(parent, CF(foot + V3(0, drop / 2 - 0.5, 0)), 0.3, drop, P.DeepBronze)
	for index = 0, 2 do
		local angle = index / 3 * math.pi * 2
		PartKit.taper(parent, foot + V3(0, 0.9, 0), foot + V3(math.cos(angle) * 1.5, -0.2, math.sin(angle) * 1.5), 0.3, bronze, 0.1)
	end
	PartKit.cylinder(parent, CF(foot + V3(0, 1, 0)), 0.52, 0.5, bronze)
	PartKit.cylinder(parent, CF(position - V3(0, size * 1.15, 0)), size * 0.66, size * 0.34, bronze)
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local x, z = math.cos(angle), math.sin(angle)
		PartKit.taper(parent, position + V3(x * 0.5, -1.1, z * 0.5) * size, position + V3(x * 0.95, 1.05, z * 0.95) * size, size * 0.17, bronze, 0.1)
	end
	local lamp = PartKit.ball(parent, position, size, PartKit.with(glow, { Transparency = 1 }))
	lamp.Name = "Lamp"
	-- A cube that stands on its corner, like the lights of the pylons
	PartKit.block(parent, CF(position) * A(rad(45), 0, math.atan(1 / math.sqrt(2))), V3(1, 1, 1) * size * 1.04, glow)
	PartKit.light(lamp, glow.Color, strength or 1.6, range or 34, false)
	return lamp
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
			PartKit.block(parent, piece * CF(0, 0, side * link * 0.86), V3(link, link * 0.26, link * 0.24), PartKit.with(style, { Collide = false, Shadow = false }))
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

-- Night market stall of the Depths: torn cloth on thin posts, wares nobody came back for.
function Exotic.deepStall(parent, frame, cloth, index)
	local B = PartKit.carver(parent, frame, 1, P.DeepBronze)
	local trim, dark = PartKit.with(P.DeepTrim, { Collide = false }), PartKit.with(P.DeepStoneDark, { Collide = false })
	B.block({ 0, 1.5, 0 }, { 6.4, 3, 2.2 }, P.DeepStone)
	B.block({ 0, 3.2, 0 }, { 7.4, 0.5, 3 }, P.DeepTrim)
	B.block({ 0, 0.3, 0 }, { 7, 0.7, 2.8 }, P.DeepStoneDark)
	for _, side in { -1, 1 } do
		B.block({ side * 2, 1.6, -1.14 }, { 2, 1.7, 0.16 }, dark)
		B.rod({ side * 3.8, 0, 1.9 }, { side * 3.9, 8.1, 1.9 }, 0.2, P.DeepBronze)
		B.rod({ side * 3.8, 0, -2.3 }, { side * 4, 7, -2.3 }, 0.2, P.DeepBronze)
		B.ball({ side * 3.9, 8.2, 1.9 }, 0.34)
		B.ball({ side * 4, 7.1, -2.3 }, 0.34)
	end
	B.rod({ -4, 7.9, 1.9 }, { 4, 7.9, 1.9 }, 0.12)
	B.rod({ -4.1, 6.9, -2.3 }, { 4.1, 6.9, -2.3 }, 0.12)
	-- Cloth in strips; one is gone, two hang down in rags
	for strip = -2, 2 do
		if strip ~= (if index % 2 == 0 then 1 else -1) then
			local tone = PartKit.shade(cloth, if strip % 2 == 0 then 1.15 else 0.86)
			B.block({ strip * 1.7, 7.5, 0.7 }, { 1.72, 0.18, 2.9 }, tone, { -10, 0, 0 })
			B.block({ strip * 1.7, 6.96, -1.8 }, { 1.72, 0.18, 2.5 }, tone, { -14, 0, 0 })
			if strip % 2 == 0 then
				B.wedge({ strip * 1.7 + 0.4, 6, -2.9 }, { 0.14, 1.5 + (strip + 2) * 0.2, 0.9 }, tone, { 180, 90, 0 })
			end
		end
	end
	-- Scales, a cracked jar, an open box
	B.drum({ -2.3, 4.1, 0 }, 0.1, 1.5)
	B.drum({ -2.3, 3.55, 0 }, 0.5, 0.2)
	B.block({ -2.3, 4.8, 0 }, { 1.9, 0.12, 0.12 }, nil, { 0, 0, 12 })
	for _, side in { -1, 1 } do
		B.egg({ -2.3 + side * 0.86, 4.1 + side * 0.2, 0 }, { 0.84, 0.26, 0.84 })
		B.rod({ -2.3 + side * 0.86, 4.1 + side * 0.2, 0 }, { -2.3 + side * 0.9, 4.8 + side * 0.18, 0 }, 0.03)
	end
	B.egg({ 2.6, 4.2, 0.2 }, { 1.1, 1.5, 1.1 }, trim)
	B.drum({ 2.6, 5, 0.2 }, 0.3, 0.34, trim)
	B.block({ 2.5, 4.3, -0.34 }, { 0.08, 0.9, 0.08 }, P.DarkVoid, { 0, 0, 24 })
	B.block({ 0.5, 3.7, 0 }, { 1.5, 0.6, 1.1 }, dark, { 0, 14, 0 })
	B.block({ 0.6, 4.3, 0.6 }, { 1.5, 0.14, 1 }, dark, { 66, 14, 0 })
	for gem = -1, 1 do
		B.peak({ 0.5 + gem * 0.36, 3.96, -0.1 + (gem % 2) * 0.1 }, { 0.26, 0.34, 0.26 }, if gem == 0 then P.DeepGlow else P.DeepGlowAmber, { 0, gem * 30, gem * 12 })
	end
end

-- Lantern as large as a hut, for the chains over Undermere. Returns the glowing heart.
function Exotic.greatLantern(parent, position, glow)
	local B = PartKit.carver(parent, CF(position), 1, P.DeepBronze)
	local lamp = B.drum({ 0, 0, 0 }, 1.5, 4.4, glow)
	for index = 0, 5 do
		local angle = index * rad(60)
		local x, z = math.cos(angle), math.sin(angle)
		B.rod({ x * 1.9, -2.5, z * 1.9 }, { x * 1.9, 2.5, z * 1.9 }, 0.2)
		B.taper({ x * 1.9, -2.5, z * 1.9 }, { x * 0.3, -4.2, z * 0.3 }, 0.24, nil, 0.1)
	end
	for _, y in { -2.5, 0, 2.5 } do
		B.drum({ 0, y, 0 }, if y == 0 then 2.1 else 2.3, if y == 0 then 0.3 else 0.6)
	end
	B.drum({ 0, 3.1, 0 }, 1.7, 0.8)
	B.taper({ 0, 3.3, 0 }, { 0, 5.4, 0 }, 1.1, nil, 0.4)
	B.ball({ 0, -4.3, 0 }, 0.4, glow)
	return lamp
end

-- Forge oven with an arched mouth. Front = -Z. Returns the mouth.
function Exotic.furnace(parent, frame, lit)
	local B = PartKit.carver(parent, frame, 1, P.DeepBronze)
	local trim, void = PartKit.with(P.DeepTrim, { Collide = false }), PartKit.with(P.DarkVoid, { Collide = false })
	local stone = PartKit.with(P.DeepStone, { Collide = false })
	B.block({ 0, 10, 0 }, { 12, 20, 6 }, P.DeepStoneDark)
	B.block({ 0, 1, 0 }, { 13.6, 3, 7.6 }, P.DeepStone)
	B.block({ 0, 20.6, 0 }, { 13.6, 1.6, 7.6 }, P.DeepBronze)
	for _, side in { -1, 1 } do
		-- Buttresses, rivets and pipes
		B.wedge({ side * 6.5, 8.6, 0 }, { 5.2, 13, 1.6 }, stone, { 0, -side * 90, 0 })
		for row = 0, 3 do
			B.ball({ side * 5.1, 4.2 + row * 4.4, -3 }, 0.3)
		end
		B.drum({ side * 4.4, 24, 0.8 }, 1, 6.4)
		B.drum({ side * 4.4, 27.2, 0.8 }, 1.4, 0.8)
		B.drum({ side * 4.4, 16.6, -3.3 }, 0.5, 7)
		B.drum({ side * 4.4, 13.4, -3.3 }, 0.74, 0.5)
		B.drum({ side * 4.4, 17.4, -3.3 }, 0.74, 0.5)
	end
	-- Mouth: voussoirs around an arch
	local glow = if lit then P.Magma else void
	local mouth = B.block({ 0, 5.2, -2.9 }, { 5.4, 6, 0.6 }, glow)
	B.drum({ 0, 8.2, -2.9 }, 2.7, 0.6, glow, { 90, 0, 0 })
	for index = 0, 6 do
		local angle = rad(index * 30)
		B.block({ math.cos(angle) * 3.3, 8.2 + math.sin(angle) * 3.3, -3.1 }, { 1.2, 1.66, 0.9 }, if index % 2 == 0 then trim else stone, { 0, 0, index * 30 })
	end
	for _, side in { -1, 1 } do
		B.block({ side * 3.3, 5, -3.1 }, { 1.2, 6.4, 0.9 }, trim)
	end
	for index = -2, 2 do
		B.block({ index * 1, 5.6, -3.24 }, { 0.26, 6.6 - math.abs(index) * 0.5, 0.26 })
	end
	B.block({ 0, 3.6, -3.3 }, { 6, 0.4, 0.34 })
	B.block({ 0, 2, -4.4 }, { 7, 0.8, 2.4 }, P.DeepStoneDark)
	for index = -1, 1 do
		B.egg({ index * 1.5, 2.6, -4.3 }, { 1.5, 0.8, 1.2 }, if lit and index == 0 then P.Magma else void)
	end
	B.eclipse({ 0, 15.6, -3 }, 1.9, PartKit.with(P.DeepBronze, { Collide = false }), if lit then P.Magma else void, nil, 8)
	return mouth
end

-- Hammer for a smith sixty studs tall, leaning where it was put down.
function Exotic.titanHammer(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.DeepBronze)
	local iron, wrap = PartKit.with(P.Iron, { Collide = false }), PartKit.with(P.BannerCrimson, {})
	B.drum({ 0, 17, 0 }, 1.3, 34, P.DeepBronze)
	for index = 0, 6 do
		B.drum({ 0, 4 + index * 1.7, 0 }, 1.56, 1.1, if index % 2 == 0 then wrap else PartKit.shade(wrap, 0.7), { 0, 0, if index % 2 == 0 then 5 else -5 })
	end
	B.ball({ 0, 0.4, 0 }, 1.9)
	B.drum({ 0, 27.4, 0 }, 1.9, 1.2)
	B.block({ 0, 34, 0 }, { 13, 8.6, 9 }, P.Iron)
	for _, side in { -1, 1 } do
		B.block({ side * 7.3, 34, 0 }, { 2.4, 10.4, 10.8 }, P.Iron)
		B.block({ side * 5.4, 34, 0 }, { 1.2, 9.4, 9.8 })
		B.block({ side * 8.6, 34, 0 }, { 0.5, 8.6, 9 }, PartKit.shade(iron, 1.4))
		B.eclipse({ 0, 34, side * 4.5 }, 2.5, PartKit.with(P.DeepBronze, { Collide = false }), PartKit.with(P.DarkVoid, { Collide = false }), { 0, if side > 0 then 180 else 0, 0 }, 8)
	end
	B.peak({ 0, 38.2, 0 }, { 4.4, 3, 4.4 })
end

-- The anvil that gave the place its name: horn, waist and foot, split by a glowing crack.
function Exotic.titanAnvil(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Iron)
	local worn = PartKit.with(PartKit.shade(P.Iron, 1.5), { Collide = false })
	B.block({ 0, 1.6, 0 }, { 30, 4.4, 18 }, P.Iron)
	B.block({ 0, 7.6, 0 }, { 19, 9, 11 }, P.Iron)
	for _, side in { -1, 1 } do
		B.wedge({ side * 11.6, 5.6, 0 }, { 13, 4.4, 4.6 }, nil, { 0, -side * 90, 0 })
	end
	-- Two halves of the face have sunk away from each other
	B.block({ -11.4, 17, 0 }, { 19, 9, 17 }, P.Iron, { 0, 0, -7 })
	B.block({ -11.9, 21.6, 0 }, { 18, 0.6, 15.6 }, worn, { 0, 0, -7 })
	B.peak({ -20, 18.1, 0 }, { 8, 15, 15 }, nil, { 0, 0, 83 }, 0.3, 0)
	B.block({ 12.6, 16.4, 0 }, { 21, 9, 17 }, P.Iron, { 0, 0, 10 })
	B.block({ 11.8, 21, 0 }, { 20, 0.6, 15.6 }, worn, { 0, 0, 10 })
	B.block({ 18.4, 22.4, 0 }, { 3, 0.5, 3 }, P.DarkVoid, { 0, 0, 10 })
	-- The crack
	local crack = B.block({ 0.2, 13, 0 }, { 3, 13, 12 }, P.Magma)
	for index, step in { { -0.5, 20.4, 3.4, 5, -14 }, { 0.9, 16.6, 2.6, 5, 16 }, { -0.4, 9, 2, 6, -12 }, { 0.5, 4.4, 1.2, 4.6, 10 } } do
		B.block({ step[1], step[2], 0 }, { step[3], step[4], if index <= 2 then 17.3 else 11.3 }, P.Magma, { 0, 0, step[5] })
	end
	return crack
end

-- The hammer over the Anvil, hung there ready for a blow that never came.
function Exotic.hangingHammer(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Iron)
	local bronze = PartKit.with(P.DeepBronze, { Collide = false })
	B.block({ 0, 0, 0 }, { 30, 13, 18 }, P.Iron)
	B.block({ 0, -7, 0 }, { 27, 2.6, 15.6 }, PartKit.shade(P.Iron, 0.8))
	B.block({ 0, -8.5, 0 }, { 24, 0.8, 13 }, P.DeepGlowAmber)
	for _, x in { -9.6, 9.6 } do
		B.block({ x, 0, 0 }, { 2.4, 13.8, 18.8 }, bronze)
		for _, z in { -9.5, 9.5 } do
			for _, y in { -4.4, 0, 4.4 } do
				B.ball({ x, y, z }, 0.7, bronze)
			end
		end
	end
	for _, side in { -1, 1 } do
		B.eclipse({ 0, 0, side * 9 }, 4.6, bronze, P.DeepGlowAmber, { 0, if side > 0 then 180 else 0, 0 }, 12)
	end
	B.block({ 0, 7.4, 0 }, { 12, 2, 11 }, bronze)
	B.block({ 0, 14, 0 }, { 4.6, 16, 4.6 }, P.DeepBronze)
	for _, y in { 11, 15, 19 } do
		B.block({ 0, y, 0 }, { 5.6, 1, 5.6 }, bronze)
	end
end

-- Heap of coins: slipping layers, stacks that still stand, single coins, and on top of it
-- something somebody almost got away with.
function Exotic.hoard(parent, position, radius, height, index)
	local extra = Random.new(math.floor(position.X * 31 + position.Z * 17))
	local gold = PartKit.with(P.GoldBright, { Collide = false })
	local tones = { PartKit.with(P.Gold, { Collide = false }), gold, PartKit.shade(gold, 1.18) }
	PartKit.cylinder(parent, CF(position + V3(0, height * 0.2, 0)), radius * 0.7, height * 0.7, PartKit.with(P.Gold, { Transparency = 1, Shadow = false }))
	local layers = 5
	for layer = 0, layers - 1 do
		local t = layer / layers
		local wide = radius * (1.08 - t * 0.86)
		local shift = V3(extra:NextNumber(-0.16, 0.16), 0, extra:NextNumber(-0.16, 0.16)) * radius
		PartKit.cylinder(
			parent,
			CF(position + shift + V3(0, height * (0.06 + t * 0.66), 0)) * A(extra:NextNumber(-0.13, 0.13), layer, extra:NextNumber(-0.13, 0.13)),
			wide,
			height * 0.24,
			tones[layer % 3 + 1]
		)
		-- Coins about to slide off the edge
		for coin = 1, if layer < 4 then 7 - layer else 0 do
			local angle = coin / (7 - layer) * 6.28 + extra:NextNumber(-0.3, 0.3)
			PartKit.cylinder(
				parent,
				CF(position + shift + V3(math.cos(angle) * wide * 0.94, height * (0.19 + t * 0.66), math.sin(angle) * wide * 0.94)) * A(0, -angle, 0) * A(0, 0, -extra:NextNumber(0.1, 0.6)),
				0.44,
				0.13,
				tones[(coin + layer) % 3 + 1]
			)
		end
	end
	local function spot(angle, distance, y)
		return position + V3(math.cos(angle) * distance, y, math.sin(angle) * distance)
	end
	for stack = 1, 4 do
		local angle = stack * 1.6 + extra:NextNumber(-0.4, 0.4)
		local tall = extra:NextNumber(0.5, 1.5)
		local foot = spot(angle, radius * extra:NextNumber(0.84, 1.1), 0.05)
		PartKit.cylinder(parent, CF(foot + V3(0, tall / 2, 0)) * A(0.05, 0, -0.04), 0.42, tall, tones[stack % 3 + 1])
		PartKit.cylinder(parent, CF(foot + V3(0.06, tall * 0.56, 0)), 0.46, 0.1, tones[1])
		PartKit.cylinder(parent, CF(foot + V3(0.1, tall + 0.05, 0.06)) * A(0.12, 0, 0.1), 0.42, 0.12, tones[3])
	end
	for coin = 1, 10 do
		local angle, distance = extra:NextNumber(0, 6.28), radius * extra:NextNumber(0.36, 1.4)
		local y = math.max(0.06, height * 0.86 * (1 - distance / (radius * 1.1)) + 0.1)
		PartKit.cylinder(
			parent,
			CF(spot(angle, distance, y)) * A(extra:NextNumber(-1, 1) * (if distance > radius then 0.14 else 1), angle, extra:NextNumber(-0.9, 0.9) * (if distance > radius then 0.14 else 1)),
			extra:NextNumber(0.34, 0.46),
			0.12,
			tones[coin % 3 + 1]
		)
	end
	local pale = tones[3]
	local frame = CF(position + V3(0, height * 0.66, 0)) * A(0, index * 1.7, 0)
	local B = PartKit.carver(parent, frame, 1, P.GoldBright)
	local ruby, steel = PartKit.with(P.DeepGlow, {}), PartKit.with(PartKit.shade(P.Iron, 1.9), { Collide = false })
	if index % 4 == 0 then
		-- Crown
		B.drum({ 0.3, 0.5, -0.4 }, 0.9, 0.6, nil, { 16, 0, 10 })
		B.drum({ 0.3, 0.62, -0.4 }, 0.72, 0.6, PartKit.with(P.DarkVoid, { Collide = false }), { 16, 0, 10 })
		PartKit.carver(parent, frame * CF(0.3, 0.7, -0.4) * A(rad(16), 0, rad(10)), 1, P.GoldBright).corona(0, 0.84, 7, 0.9, nil, 0.14)
		B.ball({ 0.3, 0.5, -1.3 }, 0.2, ruby)
	elseif index % 4 == 1 then
		-- Goblet
		B.drum({ 0, 0.3, 0 }, 0.5, 0.14, nil, { 0, 0, -18 })
		B.drum({ 0.14, 0.8, 0 }, 0.13, 1, nil, { 0, 0, -18 })
		B.egg({ 0.36, 1.5, 0 }, { 0.96, 1.1, 0.96 }, nil, { 0, 0, -18 })
		B.drum({ 0.46, 1.84, 0 }, 0.44, 0.3, PartKit.with(P.Vermilion, { Collide = false }), { 0, 0, -18 })
	elseif index % 4 == 2 then
		-- Sword that someone almost got away with
		B.block({ 0, 0.7, 0 }, { 0.44, 2.6, 0.14 }, steel, { 10, 0, 24 })
		B.block({ -0.56, 1.96, 0.24 }, { 1.7, 0.26, 0.34 }, nil, { 10, 0, 24 })
		B.rod({ -0.56, 1.96, 0.24 }, { -1, 2.9, 0.42 }, 0.14, PartKit.with(P.BannerCrimson, {}))
		B.ball({ -1.04, 3, 0.44 }, 0.24, ruby)
	else
		-- Small open chest
		B.block({ 0, 0.4, 0 }, { 1.7, 0.9, 1.1 }, PartKit.with(P.PlanksDark, { Collide = false }), { 6, 0, -8 })
		B.egg({ 0, 0.86, 0 }, { 1.5, 0.5, 0.9 }, pale, { 6, 0, -8 })
		B.block({ 0.1, 1.2, 0.7 }, { 1.7, 0.16, 1 }, PartKit.with(P.PlanksDark, { Collide = false }), { 70, 0, -8 })
		B.block({ 0, 0.4, -0.58 }, { 0.3, 0.4, 0.1 }, nil, { 6, 0, -8 })
	end
end

return Exotic
