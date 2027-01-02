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
	if size < 5 then
		PartKit.peak(parent, waist * A(math.pi, 0, 0), V3(size, foot, deep), dark, lean, -back)
		return
	end
	-- The long point underneath hangs askew: level with the land on one side, set back under
	-- it on the others
	local wide, far = size * 0.84, deep * 0.9
	local under = waist * CF(hand * size * 0.075, size * 0.04, 0) * A(rad(3), 0, hand * rad(9))
	PartKit.peak(parent, under * A(math.pi, 0, 0), V3(wide, foot, far), dark, lean, -back)
	-- Shards that broke off earlier and grew on again: two across the edge, three steps
	-- around the point
	local shard = PartKit.with(style, { Collide = false, Shadow = false })
	local function grown(from, a, b, width, tone, roll)
		PartKit.spike(parent, from * (a * V3(size, 1, deep)), from * (b * V3(size, 1, deep)), size * width, PartKit.shade(shard, tone), roll)
	end
	grown(waist, V3(-hand * 0.1, tall * 0.5, -0.3), V3(-hand * 0.04, -foot * 0.58, -0.3), 0.46, 1.04, 0.8)
	grown(waist, V3(-hand * 0.34, tall * 0.34, 0.08), V3(-hand * 0.33, -foot * 0.5, 0.04), 0.5, 0.92, 2.2)
	local point = V3(lean * wide / size, 0, back * far / deep)
	for index = 1, 3 do
		local angle = index * 2.1 + 2.6
		local out = V3(math.cos(angle), 0, math.sin(angle))
		grown(under, point * 0.5 + out * 0.16 + V3(0, -foot * 0.2, 0), point + out * 0.15 + V3(0, -foot * (0.5 + index * 0.11), 0), 0.38, 0.8 + index * 0.08, index)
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
		-- One thin seam still glows: from the upper rim over the edge, towards the point
		local glow = PartKit.with(P.VoidGlow, { Collide = false, Shadow = false })
		local turn = A(0, -hand * rad(90), 0)
		local function steep(edge, rise, inward)
			return edge * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, V3(0, rise, inward).Unit)
		end
		local upper = steep(waist * turn * CF(0, 0, -size / 2), tall, size * 0.16)
		local lower = steep(under * turn * CF(0, 0, -wide / 2), foot, math.abs(lean) * wide - wide / 2)
		local function at(list)
			local placed = {}
			for index, step in list do
				placed[index] = V3(step[1] * hand, step[2], 0) * size
			end
			return placed
		end
		local start = at({ { -0.16, 0.42 }, { -0.03, 0.25 }, { -0.1, 0.04 } })
		crack(parent, upper, start, size * 0.026, glow)
		local meet = lower:PointToObjectSpace(upper * start[3])
		local steps = at({ { 0.1, -0.22 }, { 0, -0.42 }, { 0.07, -0.66 } })
		local down = { V3(meet.X, meet.Y, 0) }
		for index, step in steps do
			down[index + 1] = down[1] + step
		end
		crack(parent, lower, down, size * 0.024, glow)
		crack(parent, lower, { down[2], down[2] + at({ { 0.1, 0.05 } })[1], down[2] + at({ { 0.17, -0.08 } })[1] }, size * 0.016, glow)
	end
	if size > 8 then
		local loose = adrift(parent)
		for index = 1, 2 do
			local angle = index * math.pi + extra:NextNumber(-0.5, 0.5)
			local small = size * extra:NextNumber(0.1, 0.18)
			PartKit.corner(
				loose,
				frame * CF(math.cos(angle) * size * 0.9, -size * extra:NextNumber(0.1, 0.5), math.sin(angle) * size * 0.9) * A(extra:NextNumber(0, 6), angle, 0),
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
	-- Broad in the middle, long needles above and below
	for _, piece in { { 0.02, 0.5, 0.26, 0.25, 0.1, 0.06 }, { 0.028, 0.72, 0.28, 0.24, 0.044, -0.1 }, { -0.02, 0.29, 0.22, 0.285, 0.048, 0.12 } } do
		shard(piece[1], piece[2], piece[3], piece[4], piece[5], piece[6], 0.014, 0.24, rim)
		shard(piece[1], piece[2], piece[3], piece[4], piece[5], piece[6], 0, 0.5, dark)
	end
	local heart = PartKit.block(parent, frame * CF(0, height * 0.5, 0), V3(height * 0.05, height * 0.2, 0.54), dark)
	heart.Name = "Heart"
	-- What is left of the ring of light it broke out of
	for index = 0, 17 do
		if index % 18 ~= 2 and index % 5 ~= 4 and index ~= 11 then
			local turn = (index + 0.5) / 18 * math.pi * 2
			local thin = height * (0.008 + 0.004 * math.sin(index * 1.7))
			PartKit.block(parent, frame * CF(0, height * 0.5, 0.5) * A(0, 0, turn) * CF(0, height * 0.25, 0), V3(height * 0.09, thin, 0.16), PartKit.shade(rim, 0.86))
		end
	end
	-- Splinters that were torn out and hang beside it, the largest close to the edge
	local loose = adrift(parent)
	for index = 1, 8 do
		local side = if index % 2 == 0 then 1 else -1
		local out = 0.12 + index * 0.02 + extra:NextNumber(0, 0.03)
		local long = height * (0.13 - index * 0.009)
		local y = 0.24 + (index * 3 % 8) / 8 * 0.56 + extra:NextNumber(-0.03, 0.03)
		local middle = frame * (V3(side * out, y, extra:NextNumber(-0.05, 0.05)) * height)
		local along = frame:VectorToWorldSpace(V3(side * (0.5 - y) * 0.9 + extra:NextNumber(-0.16, 0.16), 1, extra:NextNumber(-0.2, 0.2)).Unit) * (if index % 3 == 0 then -long else long)
		PartKit.spike(loose, middle - along / 2, middle + along / 2, long * 0.3, PartKit.with(if index % 3 == 0 then P.VoidTrim else P.VoidStone, { Collide = false }), index)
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
	local points = { base - V3(0, 2, 0) }
	for index = 1, 8 do
		-- Bends over, then the tip curls in
		local t = index / 8
		local turn = t * 1.9 + t ^ 2.5 * 1.5
		local step = (Vector3.yAxis * math.cos(turn) + flat * math.sin(turn)) * height * (0.215 - t * 0.07)
		table.insert(points, points[index] + step)
	end
	local spots, widths = PartKit.bough(parent, points, radius * 1.06, radius * 0.34, 10, style)
	local thorn = PartKit.with(PartKit.shade(style, 1.35), { Collide = false, Shadow = false })
	local across = flat:Cross(Vector3.yAxis).Unit
	local middle = points[1]:Lerp(points[9], 0.5)
	for index = 2, 9 do
		local along = (spots[index + 1] - spots[index]).Unit
		local outward = across:Cross(along).Unit
		if outward:Dot(spots[index] - middle) < 0 then
			outward = -outward
		end
		local r, at = widths[index], spots[index]
		if index < 8 then
			-- One row of slim thorns, leaning back and smaller towards the tip
			PartKit.spike(parent, at + outward * r * 0.7, at + outward * r * 1.9 - along * r * 1.1, r * 0.46, thorn, math.pi)
		end
		if index % 2 == 0 then
			PartKit.ellipsoid(parent, CFrame.lookAt(at - outward * r * 1.02, at - outward * r * 2), V3(r * 0.7, r * 0.7, r * 0.3), P.VoidGlowPink)
		end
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
			-- Golden eye of the scroll, showing at both ends
			PartKit.cylinder(parent, scroll, radius * 0.17, radius * 2.6 + 0.2, gold)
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
	B.egg({ 0, 5.2, 0 }, { 4.7, 1.7, 4.7 }, marble)
	B.drum({ 0, 5.8, 0 }, 2.44, 0.5, marble)
	B.ring({ 0, 6.2, 0 }, 2.46, 0.24, 0.42, nil, { 90, 0, 0 }, 16)
	B.corona(6.3, 2.5, 10, 1.5)
	-- White embers between dark coals, sunk behind the rim
	local flame = B.drum({ 0, 6.08, 0 }, 2.36, 0.12, P.SkyGlow)
	local coal = PartKit.style(Enum.Material.Slate, 70, 62, 72, { Collide = false, Shadow = false })
	for index = 0, 6 do
		local angle, out = index * 1.05, if index == 6 then 0 else 1.34
		B.egg({ math.cos(angle) * out, 6.2 + (index % 2) * 0.08, math.sin(angle) * out }, { 1.1, 0.66, 0.86 }, PartKit.shade(coal, 0.8 + (index % 3) * 0.16), { 0, index * 70, index * 9 - 24 })
	end
	return flame
end

-- Clipped hedge in a marble bed: rounded top, a ball on a leafy neck at each end, cushions
-- of fresh leaves and a few pale blossoms.
function Exotic.hedge(parent, frame, leaf)
	local B = PartKit.carver(parent, frame, 1, leaf)
	local light, deep = PartKit.shade(leaf, 1.2), PartKit.shade(leaf, 0.84)
	B.block({ 0, 0.2, 0 }, { 4.4, 1.4, 12.4 }, P.SkyMarble)
	B.block({ 0, 0.94, 0 }, { 4, 0.24, 12 }, PartKit.with(P.SkyGold, { Collide = false }))
	B.block({ 0, 1.6, 0 }, { 2.7, 1.6, 10.4 }, PartKit.with(leaf, { Collide = true }))
	B.drum({ 0, 2.3, 0 }, 1.35, 9.6, light, { 90, 0, 0 })
	for _, z in { -1, 1 } do
		B.drum({ 0, 1.9, z * 4.5 }, 1.56, 2.2)
		B.egg({ 0, 3, z * 4.5 }, { 3.12, 1.7, 3.12 }, light)
		B.drum({ 0, 3.9, z * 4.5 }, 0.34, 0.5, deep)
		B.ball({ 0, 4.6, z * 4.5 }, 0.72, light)
	end
	-- Cushions of leaves grow into each other, light on the ridge, dark at the foot; each bed
	-- has its own
	local extra = Random.new(math.floor(frame.X * 13 + frame.Z * 7))
	for index = 0, 3 do
		local z = -3.1 + index * 2.05 + extra:NextNumber(-0.2, 0.2)
		B.egg({ extra:NextNumber(-0.24, 0.24), 3.05, z }, { 2.5, 1.5 + (index % 2) * 0.24, 3 }, PartKit.shade(light, 1.02 + (index % 2) * 0.05), { extra:NextNumber(-5, 5), 0, extra:NextNumber(-8, 8) })
		for _, side in { -1, 1 } do
			B.egg({ side * 0.78, 2.24, z + side * 0.6 }, { 1.7, 1.9, 2.7 }, PartKit.shade(leaf, 1.04 + (index + side) % 3 * 0.05), { 0, 0, side * 14 })
			if index < 3 then
				B.egg({ side * 0.92, 1.36, z + 1.1 - side * 0.3 }, { 1.24, 1.2, 2.5 }, deep)
			end
		end
	end
	-- Blossoms in groups: a pale disc with a darker heart
	local petal = PartKit.style(Enum.Material.SmoothPlastic, 255, 232, 176, { Collide = false, Shadow = false })
	local heart = PartKit.style(Enum.Material.SmoothPlastic, 214, 146, 70, { Collide = false, Shadow = false })
	for group = 0, 2 do
		local side, z = if group == 1 then -1 else 1, -2.9 + group * 2.8 + extra:NextNumber(-0.4, 0.4)
		for index = 0, if group == 2 then 1 else 2 do
			-- Seen from the axis of the rounded top, between its ridge and its flank
			local turn = rad(if index == 2 then 22 else 66 - index * 30) * side
			local face = B.At({ 0, 2.2, z + (index - 1) * 0.66 }) * A(0, 0, -turn) * CF(0, 1.72 - math.abs(turn) * 0.16, 0)
			PartKit.cylinder(parent, face, 0.3 - index * 0.04, 0.12, petal)
			PartKit.cylinder(parent, face, 0.11, 0.22, heart)
		end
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
	B.drum({ 0, 2.8, 0 }, 0.4, 1.2)
	B.egg({ 0, 3.4, 0 }, { 2.6, 0.8, 2.6 })
	B.drum({ 0, 3.58, 0 }, 1.2, 0.12, PartKit.with(P.Water, { Transparency = 0.2 }))
	-- A golden bud that is about to open, in a thin ring of light
	B.drum({ 0, 3.78, 0 }, 0.44, 0.1, P.SkyGlow)
	B.drum({ 0, 3.8, 0 }, 0.34, 0.34, gold)
	B.egg({ 0, 4.2, 0 }, { 0.8, 0.9, 0.8 }, PartKit.shade(gold, 1.1))
	B.taper({ 0, 4.24, 0 }, { 0, 5.06, 0 }, 0.33, PartKit.shade(gold, 1.1), 0.3)
	for index = 0, 4 do
		local angle = index * rad(72)
		local x, z = math.cos(angle), math.sin(angle)
		B.spike({ x * 0.24, 3.86, z * 0.24 }, { x * 0.66, 4.52, z * 0.66 }, 0.34, PartKit.shade(gold, 0.84))
	end
	for index = 0, 3 do
		local angle = index * rad(90) + 0.5
		local x, z = math.cos(angle), math.sin(angle)
		B.taper({ x * 1.16, 3.5, z * 1.16 }, { x * 1.5, 2.3, z * 1.5 }, 0.1, PartKit.with(P.Water, { Transparency = 0.2 }), 0.1)
		if index < 3 then
			B.drum({ x * 2.3, 2.36, z * 2.3 }, 0.5, 0.06, PartKit.with(P.LeafTeal, { Shadow = false }))
			B.peak({ x * 2.3, 2.36, z * 2.3 }, { 0.44, 0.44, 0.44 }, PartKit.with(P.LeafSakura, { Shadow = false }), { 0, index * 40, 0 })
		end
	end
	water:SetAttribute("Ambient", "Fountain")
	water:AddTag("AmbientSound")
end

-- Tall shelf under a moulding. Books of all sizes and colours, leaning where one is missing.
function Exotic.bookshelf(parent, frame, rng)
	local B = PartKit.carver(parent, frame, 1, P.Planks)
	local dark, gold = PartKit.with(P.PlanksDark, { Collide = false }), PartKit.with(P.SkyGold, { Collide = false })
	local paper = PartKit.with(P.ShrineWall, { Collide = false, Shadow = false })
	B.block({ 0, 4.7, 0.7 }, { 8, 9.4, 0.5 }, P.Planks)
	for _, side in { -1, 1 } do
		B.block({ side * 3.85, 4.7, 0 }, { 0.5, 9.4, 2 }, P.Planks)
		B.ball({ side * 3.85, 9.84, 0 }, 0.32, gold)
	end
	B.block({ 0, 9.3, 0 }, { 8.9, 0.6, 2.6 }, dark)
	B.eclipse({ 0, 9.36, -1.3 }, 0.48, gold, PartKit.with(P.DarkVoid, { Collide = false }))
	B.block({ 0, 0.3, 0 }, { 8.6, 0.8, 2.4 }, dark)
	local extra = Random.new(math.floor(frame.X * 13 + frame.Z * 7))
	local leather = PartKit.style(Enum.Material.Fabric, 150, 104, 66, { Collide = false })
	local ochre = PartKit.style(Enum.Material.Fabric, 206, 160, 84, { Collide = false })
	local count = 0
	for shelf = 0, 2 do
		local own = PartKit.shade(PartKit.vary(if shelf % 2 == 0 then P.BannerIndigo else P.BannerCrimson, rng, 0.4), 1.5)
		local cloth = { own, PartKit.shade(if shelf % 2 == 0 then P.BannerCrimson else P.BannerIndigo, 1.6), leather, own, ochre }
		local floor = 0.7 + shelf * 2.85
		B.block({ 0, floor + 2.76, -0.12 }, { 7.4, 0.24, 1.6 }, dark)
		local x = -3.5
		while x < 3.1 do
			local wide, tall = extra:NextNumber(0.5, 1), extra:NextNumber(1.6, 2.4)
			local roll = extra:NextNumber()
			if roll < 0.12 then
				x += 0.5 -- someone took this one along
			elseif roll < 0.24 then
				B.drum({ x + 0.5, floor + 0.3, 0 }, 0.26, 1.5, paper, { 90, 0, 0 })
				B.drum({ x + 0.9, floor + 0.3, 0.1 }, 0.26, 1.4, paper, { 90, 0, 0 })
				x += 1.3
			else
				count += 1
				if count % 4 == 2 then
					wide *= 0.5
				end
				local lean = if roll > 0.86 then -11 else 0
				local tone = PartKit.with(PartKit.shade(cloth[count % 5 + 1], extra:NextNumber(0.84, 1.2)), { Shadow = false })
				B.block({ x + wide / 2, floor + tall / 2, -0.06 }, { wide * 0.94, tall, 1.4 }, tone, { 0, 0, lean })
				if extra:NextNumber() < 0.34 then
					B.block({ x + wide / 2, floor + tall * 0.7, -0.1 }, { wide * 0.96, 0.14, 1.42 }, PartKit.with(gold, { Shadow = false }), { 0, 0, lean })
				end
				x += wide + (if lean ~= 0 then 0.34 else 0)
			end
		end
	end
end

-- Open book in the air that loses its pages. The client lets it beat its covers slowly.
function Exotic.book(parent, frame, cover)
	local model = PartKit.model(parent, "FloatingBook")
	local B = PartKit.carver(model, frame, 1, cover)
	local paper = PartKit.with(P.ShrineWall, { Collide = false, Shadow = false })
	local ink = PartKit.style(Enum.Material.SmoothPlastic, 112, 104, 120, { Collide = false, Shadow = false })
	local ribbon = PartKit.with(PartKit.shade(P.BannerCrimson, 1.5), { Shadow = false })
	B.block({ 0, 0, 0 }, { 0.3, 0.16, 2.5 })
	-- A leaf of paper from one point of the page's curve to the next, both { x, y }
	local function leaf(tools, a, b, thick, long, surface, z)
		local run, rise = b[1] - a[1], b[2] - a[2]
		tools.block({ (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, z or 0 }, { math.sqrt(run * run + rise * rise) + 0.05, thick, long }, surface, { 0, 0, math.deg(math.atan2(rise, run)) })
	end
	for _, side in { -1, 1 } do
		B.block({ side * 0.92, 0.2, 0 }, { 1.7, 0.1, 2.5 }, nil, { 0, 0, side * 13 })
		B.block({ side * 0.86, 0.32, 0 }, { 1.48, 0.16, 2.3 }, paper, { 0, 0, side * 12 })
		-- The page climbs out of the spine, runs flat and falls to its edge
		leaf(B, { side * 0.04, 0.16 }, { side * 0.36, 0.5 }, 0.12, 2.26, paper)
		leaf(B, { side * 0.34, 0.5 }, { side * 1.04, 0.6 }, 0.12, 2.26, PartKit.shade(paper, 1.06))
		leaf(B, { side * 1.02, 0.6 }, { side * 1.6, 0.52 }, 0.12, 2.26, paper)
		for line = 0, 4 do
			leaf(B, { side * 0.42, 0.575 }, { side * (if line == 4 then 0.7 else 0.98), if line == 4 then 0.615 else 0.655 }, 0.02, 0.06, ink, 0.72 - line * 0.34)
		end
	end
	PartKit.bar(model, B.Spot({ 0.03, 0.12, 1.1 }), B.Spot({ 0.05, -0.1, 1.5 }), 0.16, 0.04, ribbon)
	PartKit.bar(model, B.Spot({ 0.05, -0.08, 1.49 }), B.Spot({ 0.1, -0.56, 1.56 }), 0.16, 0.04, ribbon)
	PartKit.bar(model, B.Spot({ 0.1, -0.54, 1.56 }), B.Spot({ 0.2, -0.94, 1.4 }), 0.16, 0.04, ribbon)
	-- Three pages on their way
	for index, page in { { 1.5, 1, -0.5, 1 }, { 2.05, 1.5, 0.3, 0.76 }, { 2.3, 2, 1, 0.56 } } do
		local wide = page[4]
		local loose = B.sub({ page[1], page[2], page[3] }, { 20 - index * 14, index * 50, 16 + index * 9 })
		leaf(loose, { -wide * 0.5, 0 }, { 0, wide * 0.16 }, 0.025, wide * 1.4, paper)
		leaf(loose, { 0, wide * 0.16 }, { wide * 0.5, wide * 0.08 }, 0.025, wide * 1.4, PartKit.shade(paper, 0.94))
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Floater")
	return model
end

--------------------------------------------------------------------------------
-- DEPTHS
--------------------------------------------------------------------------------
-- Monumental pylon: three tapering storeys between bronze collars, the black sun on the
-- middle one, a crystal in a cage of claws on top. Whatever shows on two opposite sides is
-- one bar through the whole shaft.
function Exotic.pylon(parent, base, height, width, glow)
	glow = glow or P.DeepGlow
	local bronze, void = PartKit.with(P.DeepBronze, { Collide = false, Shadow = false }), PartKit.with(P.DarkVoid, { Collide = false, Shadow = false })
	local pale = PartKit.with(PartKit.shade(P.DeepStone, 1.16), { Collide = false, Shadow = false })
	local function at(x, y, z)
		return CF(base + V3(x, y, z))
	end
	local function through(y, wide, tall, aside, long, style)
		for turn = 0, 1 do
			PartKit.block(parent, at(0, y, 0) * A(0, rad(turn * 90), 0) * CF(aside, 0, 0), V3(wide, tall, long), style)
		end
	end
	PartKit.block(parent, at(0, 0.6, 0), V3(width * 1.75, 4, width * 1.75), P.DeepStoneDark)
	PartKit.block(parent, at(0, 3, 0), V3(width * 1.42, 1.6, width * 1.42), P.DeepStone)
	local top = height + 1.7 - width * 1.02
	local foot, storey = 3.4, (top - 3.4) / 3
	for index = 0, 2 do
		local w = width * (1.04 - index * 0.13)
		local y = foot + storey * (index + 0.5)
		-- Two crossed slabs leave a deep notch at every corner
		PartKit.block(parent, at(0, y, 0), V3(w, storey, w * 0.66), P.DeepStone)
		PartKit.block(parent, at(0, y, 0), V3(w * 0.66, storey, w), PartKit.with(PartKit.shade(P.DeepStone, 1.1), { Shadow = false }))
		if index == 0 then
			through(y, w * 0.1, storey, -w * 0.18, w + 0.5, pale)
			through(y, w * 0.1, storey, w * 0.18, w + 0.5, pale)
		elseif index == 1 then
			for turn = 0, 1 do
				local axis = at(0, y - 0.3, 0) * A(0, rad(turn * 90), 0) * A(rad(90), 0, 0)
				PartKit.cylinder(parent, axis, w * 0.28, w + 0.3, glow)
				PartKit.cylinder(parent, axis, w * 0.235, w + 0.5, void)
			end
		else
			through(y - 0.3, w * 0.06, storey * 0.56, 0, w + 0.12, glow)
		end
		-- Collar in two steps; light falls through three slots on every side
		local lip = foot + storey * (index + 1)
		PartKit.block(parent, at(0, lip, 0), V3(w * 1.24, 0.7, w * 1.24), bronze)
		PartKit.block(parent, at(0, lip - 0.85, 0), V3(w * 1.12, 1, w * 1.12), PartKit.shade(bronze, 0.84))
		if index < 2 then
			for slot = -1, 1 do
				through(lip - 0.85, w * 0.15, 0.3, slot * w * 0.28, w * 1.12 + 0.1, glow)
			end
		end
	end
	-- Cage: four claws around a floating crystal
	PartKit.block(parent, at(0, top + 0.7, 0), V3(width * 0.86, 0.7, width * 0.86), P.DeepTrim)
	top += 0.5
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local x, z = math.cos(angle), math.sin(angle)
		PartKit.taper(parent, base + V3(x * width * 0.4, top, z * width * 0.4), base + V3(x * width * 0.5, top + width * 0.62, z * width * 0.5), width * 0.08, bronze, 0.1)
		PartKit.taper(parent, base + V3(x * width * 0.5, top + width * 0.46, z * width * 0.5), base + V3(x * width * 0.14, top + width, z * width * 0.14), width * 0.07, bronze, 0.1)
	end
	local heart = at(0, top + width * 0.5, 0)
	PartKit.peak(parent, heart, V3(width * 0.3, width * 0.3, width * 0.3), glow)
	PartKit.peak(parent, heart * A(math.pi, 0, 0), V3(width * 0.3, width * 0.24, width * 0.3), glow)
end

-- House of the drowned city: two stepped storeys, corner buttresses, a door under a bronze
-- gable, and above it a window like the dark sun.
function Exotic.deepHouse(parent, frame, width, depth, height, rng, glow, dead)
	glow = glow or P.DeepGlowAmber
	local style = PartKit.vary(P.DeepStone, rng, 0.12)
	local soft = PartKit.with(PartKit.shade(style, 1.14), { Collide = false, Shadow = false })
	local trim, bronze = PartKit.with(P.DeepTrim, { Collide = false, Shadow = false }), PartKit.with(P.DeepBronze, { Collide = false })
	local void = PartKit.with(P.DarkVoid, { Collide = false, Shadow = false })
	local upper = height * rng:NextNumber(0.45, 0.75)
	local w2, d2, z2 = width * 0.72, depth * 0.72, depth * 0.08
	local front = -depth / 2
	PartKit.block(parent, frame * CF(0, height / 2 - 2, 0), V3(width, height + 4, depth), style)
	PartKit.block(parent, frame * CF(0, height + 0.5, 0), V3(width + 2, 1.2, depth + 2), P.DeepTrim)
	PartKit.block(parent, frame * CF(0, height + upper / 2, z2), V3(w2, upper, d2), style)
	PartKit.block(parent, frame * CF(0, height + upper + 0.5, z2), V3(w2 * 1.12, 1.2, d2 * 1.12), P.DeepBronze)
	-- Band of pale stone around the lower storey
	PartKit.block(parent, frame * CF(0, height * 0.44, 0), V3(width + 0.4, 0.7, depth + 0.4), soft)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			-- Buttresses lean against the corners, merlons crown them
			PartKit.wedge(parent, frame * CF(x * (width / 2 + 0.5), height * 0.42, z * (depth / 2 - 1.3)) * A(0, -x * rad(90), 0), V3(2, height * 0.84 + 2, 1.2), soft)
			PartKit.block(parent, frame * CF(x * (width / 2 + 0.2), height + 1.9, z * (depth / 2 + 0.2)), V3(1.8, 1.8, 1.8), trim)
			PartKit.block(parent, frame * CF(x * width * 0.18, height + 1.6, z * (depth / 2 + 0.3)), V3(1.5, 1.2, 1.3), trim)
			PartKit.block(parent, frame * CF(x * (width / 2 + 0.3), height + 1.6, z * depth * 0.18), V3(1.3, 1.2, 1.5), trim)
		end
	end
	-- Two steps, door, gable with the sign
	PartKit.block(parent, frame * CF(0, 0.3, front - 1.5), V3(6, 0.8, 3), P.DeepStoneDark)
	PartKit.block(parent, frame * CF(0, -0.1, front - 2), V3(7.4, 0.9, 4), PartKit.shade(P.DeepStoneDark, 1.24))
	PartKit.block(parent, frame * CF(0, 3.6, front - 0.1), V3(3.6, 6.4, 0.6), void)
	for _, side in { -1, 1 } do
		PartKit.wedge(parent, frame * CF(side * 0.9, 7.6, front - 0.1) * A(0, side * rad(90), 0), V3(0.6, 1.6, 1.8), void)
		PartKit.block(parent, frame * CF(side * 2.4, 4, front - 0.5), V3(1.1, 7.6, 1.3), trim)
	end
	PartKit.block(parent, frame * CF(0, 8.1, front - 0.7), V3(6.6, 0.7, 1.9), bronze)
	PartKit.triangle(parent, frame * V3(-3.2, 8.4, front - 0.6), frame * V3(3.2, 8.4, front - 0.6), frame * V3(0, 11, front - 0.6), 1.3, PartKit.shade(bronze, 1.1))
	PartKit.eclipse(parent, frame * CF(0, 9.2, front - 1.26), 0.62, PartKit.with(P.GoldBright, { Collide = false, Shadow = false }), void)
	local tall = height * 0.3
	for _, side in { -1, 1 } do
		local lit = not dead and rng:NextNumber() < 0.7
		local pane = if lit then glow else void
		-- Slit window in a frame, two crossbars
		local low = frame * CF(side * width * 0.34, height * 0.62, front)
		PartKit.block(parent, low * CF(0, 0, -0.1), V3(1.9, tall + 1.2, 0.5), trim)
		PartKit.block(parent, low * CF(0, 0, -0.24), V3(1, tall, 0.5), pane)
		PartKit.block(parent, low * CF(0, 0, -0.34), V3(1.4, 0.24, 0.5), bronze)
		PartKit.block(parent, low * CF(0, -tall / 2 - 0.7, -0.5), V3(2.5, 0.4, 1.2), bronze)
		if side < 0 then
			-- No wall is blind: one window through the house serves two sides
			PartKit.block(parent, frame * CF(0, height * 0.64, 0), V3(width + 0.5, tall * 0.8 + 1, 1.9), trim)
			PartKit.block(parent, frame * CF(0, height * 0.64, 0), V3(width + 0.7, tall * 0.8, 1), pane)
			PartKit.block(parent, frame * CF(0, height + upper * 0.52, z2), V3(w2 + 0.5, upper * 0.52 + 0.9, 1.8), trim)
			PartKit.block(parent, frame * CF(0, height + upper * 0.52, z2), V3(w2 + 0.7, upper * 0.52, 0.9), pane)
			-- Round window above a small balcony
			local r = math.min(w2, upper) * 0.27
			local sun = frame * CF(0, height + upper * 0.56, z2 - d2 / 2 - 0.1)
			PartKit.eclipse(parent, sun, r, if lit then glow else bronze, void)
			PartKit.block(parent, sun * CF(0, -r - 0.5, -0.5), V3(r * 2.5, 0.4, 1.3), bronze)
		else
			for _, wall in { { height * 0.64, depth / 2, tall * 0.8 }, { height + upper * 0.52, z2 + d2 / 2, upper * 0.52 } } do
				PartKit.block(parent, frame * CF(0, wall[1], wall[2]), V3(1.9, wall[3] + 1, 0.5), trim)
				PartKit.block(parent, frame * CF(0, wall[1], wall[2]), V3(1, wall[3], 0.7), pane)
			end
		end
	end
	-- Chimney on the lower roof, and its pipe down a corner of the house
	local pipe = frame * CF(width * 0.43, height + upper * 0.36 + 0.6, depth * 0.34)
	PartKit.cylinder(parent, pipe, 0.56, upper * 0.72, P.DeepBronze)
	PartKit.cylinder(parent, pipe * CF(0, upper * 0.36, 0), 0.8, 0.5, bronze)
	local down = frame * CF(width / 2 + 0.6, height * 0.58, depth * 0.5 - 2.9)
	PartKit.cylinder(parent, down, 0.36, height * 0.84, bronze)
	PartKit.ball(parent, (down * CF(0, -height * 0.42, 0)).Position, 0.42, bronze)
	PartKit.cylinder(parent, down * CF(-0.5, -height * 0.42, 0) * A(0, 0, rad(90)), 0.36, 1, bronze)
	PartKit.cylinder(parent, down * CF(0, height * 0.1, 0), 0.5, 0.3, PartKit.shade(bronze, 1.2))
	if not dead then
		local lamp = PartKit.ball(parent, (frame * CF(0, 7.2, front - 1.5)).Position, 0.5, glow)
		PartKit.cylinder(parent, frame * CF(0, 7.9, front - 1.5), 0.08, 1, bronze)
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
	-- Ribs: two square bars inside the round one; a ring holds them in the middle
	local bare = drop - size * 1.1 - 1.2
	for turn = 0, 1 do
		PartKit.block(parent, CF(foot + V3(0, 1.2 + bare / 2, 0)) * A(0, rad(turn * 45), 0), V3(0.5, bare - turn * 0.1, 0.5), PartKit.shade(bronze, 1.1 - turn * 0.24))
	end
	PartKit.cylinder(parent, CF(foot + V3(0, 1, 0)), 0.52, 0.5, bronze)
	PartKit.cylinder(parent, CF(foot + V3(0, 1.2 + bare * 0.55, 0)), 0.46, 0.22, bronze)
	PartKit.cylinder(parent, CF(position - V3(0, size * 1.15, 0)), size * 0.66, size * 0.34, bronze)
	-- Four fingers that bulge out and close over the light again
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local x, z = math.cos(angle), math.sin(angle)
		local knuckle = position + V3(x * 0.98, -0.1, z * 0.98) * size
		PartKit.rod(parent, position + V3(x * 0.5, -1.1, z * 0.5) * size, knuckle, size * 0.13, bronze)
		PartKit.taper(parent, knuckle, position + V3(x * 0.58, 1.3, z * 0.58) * size, size * 0.16, bronze, 0.14)
	end
	local lamp = PartKit.ball(parent, position, size, PartKit.with(glow, { Transparency = 1 }))
	lamp.Name = "Lamp"
	-- Upright crystal with a point at either end
	PartKit.peak(parent, CF(position), V3(0.94, 0.98, 0.94) * size, glow)
	PartKit.peak(parent, CF(position) * A(math.pi, 0, 0), V3(0.94, 0.9, 0.94) * size, glow)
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
	-- Cloth in strips that sag between the bars and end in rags; one is gone
	for strip = -2, 2 do
		if strip ~= (if index % 2 == 0 then 1 else -1) then
			local tone = PartKit.shade(cloth, if strip % 2 == 0 then 1.15 else 0.86)
			local sag = (strip * 7 % 5) * 0.07
			local path = { { 8.04, 2 }, { 7.24 - sag, 0.5 }, { 6.84 - sag, -1 }, { 7.06, -2.44 } }
			for piece = 1, 3 do
				local from, to = path[piece], path[piece + 1]
				local rise, run = to[1] - from[1], from[2] - to[2]
				B.block(
					{ strip * 1.7, (from[1] + to[1]) / 2, (from[2] + to[2]) / 2 },
					{ 1.68, 0.09, math.sqrt(rise * rise + run * run) + 0.06 },
					tone,
					{ math.deg(math.atan2(rise, run)), 0, 0 }
				)
			end
			local rags = PartKit.hanging(parent, "Rags", frame * CF(strip * 1.7, 7.08, -2.46), { Reach = 0.6, Loose = 44, Flat = true })
			local R = PartKit.carver(rags, frame, 1, P.DeepBronze)
			for rag = -1, 1 do
				local long = 0.5 + ((strip * 3 + rag * 5) % 4) * 0.3
				R.wedge({ strip * 1.7 + rag * 0.56, 7.1 - long / 2, -2.46 }, { 0.09, long, 0.56 }, tone, { 180, if (strip + rag) % 2 == 0 then 90 else -90, 0 })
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
	B.egg({ 2.4, 4.2, 0.3 }, { 1.1, 1.5, 1.1 }, trim)
	B.ring({ 2.4, 4.98, 0.3 }, 0.28, 0.1, 0.4, trim, { 90, 0, 0 }, 8, 0, 0.8)
	B.drum({ 2.4, 4.9, 0.3 }, 0.26, 0.2, P.DarkVoid)
	B.crack({ 2.4, 4.2, 0.3 }, { 1.12, 1.52, 1.12 }, { { 20, 56 }, { 2, 30 }, { 26, 8 }, { 8, -22 } }, 0.07, PartKit.with(P.DarkVoid, { Collide = false, Shadow = false }))
	-- One small light still burns
	B.drum({ 3.3, 3.52, -0.9 }, 0.3, 0.14)
	B.rod({ 3.3, 3.5, -0.9 }, { 3.3, 3.86, -0.9 }, 0.07)
	B.peak({ 3.3, 4.14, -0.9 }, { 0.36, 0.44, 0.36 }, P.DeepGlow)
	B.peak({ 3.3, 4.14, -0.9 }, { 0.36, 0.32, 0.36 }, P.DeepGlow, { 180, 0, 0 })
	B.block({ 0.5, 3.7, 0 }, { 1.5, 0.6, 1.1 }, dark, { 0, 14, 0 })
	B.block({ 0.6, 4.3, 0.6 }, { 1.5, 0.14, 1 }, dark, { 66, 14, 0 })
	for gem = -1, 1 do
		B.peak({ 0.5 + gem * 0.36, 3.96, -0.1 + (gem % 2) * 0.1 }, { 0.26, 0.34, 0.26 }, if gem == 0 then P.DeepGlow else P.DeepGlowAmber, { 0, gem * 30, gem * 12 })
	end
end

-- Lantern as large as a hut, for the chains over Undermere: it hangs from `anchor`, which is
-- right above it. Returns the glowing heart.
function Exotic.greatLantern(region, position, glow, anchor)
	local hook = anchor or position + V3(0, 6.4, 0)
	local parent = PartKit.hanging(region, "GreatLantern", CF(hook), { Reach = hook.Y - position.Y, Loose = 5, Far = true })
	local B = PartKit.carver(parent, CF(position), 1, PartKit.with(P.DeepBronze, { Collide = false, Shadow = false }))
	Exotic.chain(parent, hook, position + V3(0, 5, 0), 0.8)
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
	local stone, dark = PartKit.with(P.DeepStone, { Collide = false }), PartKit.with(PartKit.shade(P.DeepStoneDark, 1.3), { Collide = false })
	B.block({ 0, 9.2, 0 }, { 12, 18.4, 6 }, P.DeepStoneDark)
	B.block({ 0, 1, 0 }, { 13.6, 3, 7.6 }, P.DeepStone)
	B.block({ 0, 18.9, 0 }, { 13.6, 1.4, 7.6 }, P.DeepBronze)
	-- Bronze band with rivets on all four sides
	B.block({ 0, 12.9, 0 }, { 12.6, 0.8, 6.6 })
	for _, x in { -5.2, -2.6, 2.6, 5.2 } do
		for _, z in { -3.3, 3.3 } do
			B.ball({ x, 12.9, z }, 0.3)
		end
	end
	for _, side in { -1, 1 } do
		for _, z in { -2.2, 2.2 } do
			B.ball({ side * 6.3, 12.9, z }, 0.3)
		end
		-- Buttress in two steps, each with a sloping head
		B.block({ side * 6.6, 4.9, 0 }, { 2, 5, 2.8 }, stone)
		B.wedge({ side * 6.6, 8.1, 0 }, { 2.8, 1.4, 2 }, trim, { 0, -side * 90, 0 })
		B.block({ side * 6.3, 9.4, 0 }, { 1.2, 4.6, 2 }, dark)
		B.wedge({ side * 6.3, 12, 0 }, { 2, 0.9, 1.2 }, trim, { 0, -side * 90, 0 })
		-- The back is not bare either
		B.block({ side * 3.4, 7.6, 3 }, { 1.5, 10.2, 0.8 }, dark)
		-- Smoke pipes on top; a third runs down the front and back into the wall
		B.drum({ side * 4.4, 20.6, 0.8 }, 0.9, 2.6)
		B.drum({ side * 4.4, 21.6, 0.8 }, 1.25, 0.6)
		B.drum({ side * 4.9, 16.2, -3.9 }, 0.42, 4.6)
		B.drum({ side * 4.9, 17.4, -3.9 }, 0.62, 0.4)
		B.ball({ side * 4.9, 14, -3.9 }, 0.54)
		B.drum({ side * 4.9, 14, -3.4 }, 0.42, 1, nil, { 90, 0, 0 })
		B.drum({ side * 4.9, 14, -3.1 }, 0.74, 0.3, nil, { 90, 0, 0 })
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
	B.eclipse({ 0, 15.7, -3.1 }, 1.46, if lit then P.Magma else PartKit.shade(PartKit.with(P.DeepBronze, { Collide = false }), 1.3), void, nil, 8)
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
	B.drum({ 0, 27.2, 0 }, 1.9, 1.2)
	B.block({ 0, 33.4, 0 }, { 13, 8.4, 9 }, P.Iron)
	for _, side in { -1, 1 } do
		B.block({ side * 7.3, 33.4, 0 }, { 2.4, 9.8, 10.6 }, P.Iron)
		B.block({ side * 5.4, 33.4, 0 }, { 1.2, 9, 9.6 })
		B.block({ side * 8.6, 33.4, 0 }, { 0.5, 8.4, 9 }, PartKit.shade(iron, 1.5))
		B.eclipse({ 0, 33.4, side * 4.5 }, 2.4, PartKit.with(P.DeepBronze, { Collide = false }), PartKit.with(P.DarkVoid, { Collide = false }), { 0, if side > 0 then 180 else 0, 0 }, 8)
	end
	B.block({ 0, 37.7, 0 }, { 4.4, 0.7, 4.4 })
end

-- The anvil that gave the place its name: horn, waist and foot, split by a crack that is
-- still hot at its bottom.
function Exotic.titanAnvil(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Iron)
	local worn, hot = PartKit.with(PartKit.shade(P.Iron, 1.7), { Collide = false }), PartKit.with(P.Magma, { Collide = false })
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
	-- The crack: dark iron set back between them, and in it one crooked thread of heat
	B.block({ 0.25, 15, 0 }, { 5.8, 8.2, 15.4 }, PartKit.shade(P.Iron, 0.5))
	for _, side in { -1, 1 } do
		B.line({ { 0.2, 19.1, side * 7.74 }, { -0.9, 17, side * 7.74 }, { 0.8, 15.2, side * 7.74 }, { -0.5, 13.4, side * 7.74 }, { 0.3, 12, side * 7.74 } }, 0.7, hot)
		B.line({ { 0.3, 12, side * 5.54 }, { -0.7, 9.4, side * 5.54 }, { 0.4, 7.2, side * 5.54 }, { -0.1, 4.6, side * 5.54 } }, 0.5, hot)
	end
	B.line({ { 0.2, 19.1, -7.74 }, { -0.7, 19.1, -2.8 }, { 0.7, 19.1, 2.2 }, { 0.2, 19.1, 7.74 } }, 0.7, hot)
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
		B.eclipse({ 0, 0, side * 9 }, 4.2, P.DeepGlowAmber, PartKit.with(P.DarkVoid, { Collide = false }), { 0, if side > 0 then 180 else 0, 0 }, 8)
	end
	B.block({ 0, 7.4, 0 }, { 12, 2, 11 }, bronze)
	B.block({ 0, 14, 0 }, { 4.6, 16, 4.6 }, P.DeepBronze)
	for _, y in { 11, 15, 19 } do
		B.block({ 0, y, 0 }, { 5.6, 1, 5.6 }, bronze)
	end
end

-- Heap of coins: rounded mounds that slid into each other, two streams of coins running
-- down, and half buried in it what somebody almost got away with.
function Exotic.hoard(parent, position, radius, height, index)
	local extra = Random.new(math.floor(position.X * 31 + position.Z * 17))
	local heap = PartKit.style(Enum.Material.Pebble, 206, 158, 66, { Collide = false })
	local coin = PartKit.with(P.GoldBright, { Collide = false })
	PartKit.cylinder(parent, CF(position + V3(0, height * 0.2, 0)), radius * 0.7, height * 0.7, PartKit.with(P.Gold, { Transparency = 1, Shadow = false }))
	local spin = extra:NextNumber(0, 6.28)
	-- Middle, half width, top as shares of the heap; the foot lies darker than the crest
	local mounds = {}
	local function mound(angle, away, wide, low, top, tone)
		local x, z = math.cos(angle) * away * radius, math.sin(angle) * away * radius
		local tall = (top - low) * height
		local across, along = wide * radius * extra:NextNumber(0.94, 1.08), wide * radius * extra:NextNumber(0.94, 1.08)
		table.insert(mounds, { X = x, Y = low * height, Z = z, Wide = across, Tall = tall, Deep = along })
		PartKit.ellipsoid(parent, CF(position + V3(x, low * height, z)), V3(across, tall, along) * 2, PartKit.shade(heap, tone))
	end
	mound(0, 0, 1.1, -0.2, 0.52, 0.8)
	mound(spin, 0.16, 0.72, -0.1, 0.74, 0.96)
	mound(spin + 2.6, 0.12, 0.46, 0.1, 0.94, 1.14)
	mound(spin + 1.1, 1.12, 0.5, -0.14, 0.34, 0.86)
	mound(spin + 3.5, 1.2, 0.4, -0.1, 0.25, 0.9)
	mound(spin + 5.1, 1.06, 0.32, -0.08, 0.28, 0.98)
	-- Height and slope of the gold at a place beside the middle
	local function surface(x, z)
		local best, normal = 0, Vector3.yAxis
		for _, m in mounds do
			local dx, dz = (x - m.X) / m.Wide, (z - m.Z) / m.Deep
			local rest = 1 - dx * dx - dz * dz
			if rest > 0.02 then
				local up = math.sqrt(rest)
				if m.Y + m.Tall * up > best then
					best, normal = m.Y + m.Tall * up, V3(dx / m.Wide, up / m.Tall, dz / m.Deep).Unit
				end
			end
		end
		return best, normal
	end
	local function resting(x, z, lift, tilt)
		local y, normal = surface(x, z)
		local up = (normal + V3(extra:NextNumber(-tilt, tilt), 0, extra:NextNumber(-tilt, tilt))).Unit
		local side = up:Cross(V3(math.cos(spin), 0, math.sin(spin))).Unit
		return CFrame.fromMatrix(position + V3(x, y, z) + normal * lift, side, up)
	end
	local big = 0.48 + radius * 0.05
	-- Two streams from the crest to the floor and out over it
	for stream = 0, 1 do
		local angle = spin + 0.7 + stream * 2.7
		for step = 0, 6 do
			local away = radius * (0.2 + step * 0.19)
			local bend = angle + math.sin(step * 1.3 + stream) * 0.2
			PartKit.cylinder(
				parent,
				resting(math.cos(bend) * away, math.sin(bend) * away, 0.09, if step > 5 then 0.1 else 0.55),
				big * extra:NextNumber(0.9, 1.1),
				0.16,
				PartKit.shade(coin, 0.94 + (step % 3) * 0.1)
			)
		end
	end
	-- Two stacks that still stand, more or less
	for stack = 0, 1 do
		local angle = spin + 2 + stack * 2.9
		local foot = position + V3(math.cos(angle) * radius * 1.24, 0, math.sin(angle) * radius * 1.24)
		for layer = 0, 3 + stack do
			PartKit.cylinder(
				parent,
				CF(foot + V3(math.sin(layer * 2.1) * 0.07, 0.12 + layer * 0.22, math.cos(layer * 1.7) * 0.07)) * A(0.03 * layer, layer, 0.02 * layer),
				big * 0.84,
				0.2,
				PartKit.shade(coin, 0.86 + (layer % 2) * 0.16)
			)
		end
	end
	local gem = PartKit.style(Enum.Material.Neon, 255, 255, 255, { Collide = false, Shadow = false })
	for stone, color in { Color3.fromRGB(226, 46, 76), Color3.fromRGB(70, 140, 255), Color3.fromRGB(52, 206, 124), Color3.fromRGB(226, 46, 76) } do
		local angle, away = spin + stone * 1.7 + 0.2, radius * (0.42 + (stone % 3) * 0.22)
		PartKit.block(
			parent,
			resting(math.cos(angle) * away, math.sin(angle) * away, 0.12, 0.3) * A(rad(45), 0, math.atan(1 / math.sqrt(2))),
			V3(1, 1, 1) * big * 0.62,
			PartKit.with(gem, { Color = color })
		)
	end
	-- Crown, goblet, chest and sword: one on top, the others on three sides
	local wood, crimson = PartKit.with(PartKit.shade(P.PlanksDark, 1.3), { Collide = false }), PartKit.with(PartKit.shade(P.BannerCrimson, 1.4), { Shadow = false })
	local steel = PartKit.with(P.Steel, { Collide = false })
	local pieces = {
		function(B)
			B.ring({ 0, 0.3, 0 }, 0.8, 0.14, 0.5, nil, { 90, 0, 0 }, 10)
			for point = 0, 4 do
				local angle = point * rad(72)
				local x, z = math.cos(angle), math.sin(angle)
				B.spike({ x * 0.8, 0.4, z * 0.8 }, { x * 0.98, 1.3, z * 0.98 }, 0.42)
				B.ball({ x * 0.86, 0.32, z * 0.86 }, 0.13, PartKit.with(gem, { Color = Color3.fromRGB(226, 46, 76) }))
			end
			B.egg({ 0, 0.2, 0 }, { 1.4, 0.9, 1.4 }, crimson)
		end,
		function(B)
			B.drum({ 0, -0.1, 0 }, 0.42, 0.14)
			B.drum({ 0, 0.3, 0 }, 0.12, 0.8)
			B.ball({ 0, 0.34, 0 }, 0.2)
			B.egg({ 0, 1, 0 }, { 1, 0.94, 1 })
			B.drum({ 0, 1.24, 0 }, 0.48, 0.34)
			B.drum({ 0, 1.3, 0 }, 0.4, 0.26, crimson)
		end,
		function(B)
			B.block({ 0, 0.24, 0 }, { 1.7, 0.9, 1.1 }, wood)
			B.egg({ 0, 0.66, 0 }, { 1.5, 0.6, 0.9 }, PartKit.shade(coin, 1.1))
			B.block({ 0, 1.1, 0.66 }, { 1.7, 0.9, 0.2 }, wood, { -14, 0, 0 })
			for _, side in { -1, 1 } do
				B.block({ side * 0.56, 0.24, 0 }, { 0.2, 0.96, 1.18 })
				B.block({ side * 0.56, 1.1, 0.66 }, { 0.2, 0.96, 0.26 }, nil, { -14, 0, 0 })
			end
			B.block({ 0, 0.42, -0.58 }, { 0.3, 0.36, 0.1 })
		end,
		function(B)
			B.block({ 0, 0, 0 }, { 0.4, 1.2, 0.12 }, steel)
			B.block({ 0, 0.64, 0 }, { 1.5, 0.22, 0.28 })
			B.drum({ 0, 1.1, 0 }, 0.13, 0.8, crimson)
			B.ball({ 0, 1.58, 0 }, 0.21)
		end,
	}
	local scale = math.clamp(height * 0.34, 0.8, 1.3)
	for slot = 0, 3 do
		local draw = pieces[(slot + index - 1) % 4 + 1]
		local angle, away = spin + 1.9 + slot * 2.05, if slot == 0 then 0.1 else 0.74
		local x, z = math.cos(angle) * away * radius, math.sin(angle) * away * radius
		local y = surface(x, z)
		-- On the slope things lean outwards and have sunk in a little
		local lean = if slot == 0 then 0.16 else 0.42
		draw(PartKit.carver(parent, CF(position + V3(x, y - scale * 0.1, z)) * A(0, -angle - rad(90), 0) * A(-lean, 0, if slot % 2 == 0 then 0.14 else -0.16), scale, P.GoldBright))
	end
end

return Exotic
