--!nonstrict
-- Nature kit: trees, rocks, crystals, mushrooms and waterfalls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Nature = {}

-- Extra detail draws from a generator of its own. The shared one has to be read exactly as
-- it always was, or every later object of the region would stand somewhere else.
local function own(position, salt)
	return Random.new(math.floor(position.X * 31 + position.Z * 17 + position.Y * 7) + (salt or 0) * 977)
end

local function around(angle, distance, y)
	return V3(math.cos(angle) * distance, y or 0, math.sin(angle) * distance)
end

-- Roots that widen the foot of a trunk and sink into the ground.
local function roots(parent, position, radius, count, style, extra)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + extra:NextNumber(-0.45, 0.45)
		local reach = radius * extra:NextNumber(2.6, 3.8)
		PartKit.taper(parent, position + around(angle, radius * 0.3, radius * 1.1), position + around(angle, reach, -radius * 0.5), radius * 0.6, style)
	end
end

-- Leaf clouds that read as one: dark below, brightest on top, `outer` adds one at the side.
local function canopy(parent, center, size, flat, tone, angle, extra, outer)
	local function cloud(at, wide, shade, shadow)
		PartKit.ellipsoid(
			parent,
			CF(at) * A(extra:NextNumber(-0.18, 0.18), extra:NextNumber(0, 6), extra:NextNumber(-0.18, 0.18)),
			V3(wide, wide * flat * extra:NextNumber(0.94, 1.14), wide * extra:NextNumber(0.84, 1)),
			PartKit.with(PartKit.shade(tone, shade), { Shadow = shadow })
		)
	end
	cloud(center, size, 0.84, true)
	if outer then
		cloud(center + around(angle + extra:NextNumber(-0.9, 0.9), size * 0.46, size * flat * extra:NextNumber(-0.24, 0.14)), size * 0.58, 1, false)
	end
	cloud(center + around(angle + extra:NextNumber(1.4, 4.4), size * 0.2, size * flat * 0.42), size * 0.64, 1.15, false)
end

Nature.canopy = canopy

-- Leafless tree with crooked limbs that run out in points.
function Nature.deadTree(parent, position, height, rng, style)
	style = style or P.BarkDead
	local extra = own(position)
	local soft = PartKit.with(style, { Collide = false })
	local twig = PartKit.with(style, { Collide = false, Shadow = false })
	local lean = V3(rng:NextNumber(-0.16, 0.16), 1, rng:NextNumber(-0.16, 0.16)).Unit
	local cursor = position - V3(0, 1.5, 0)
	local radius = height * 0.055
	local segments = 4
	roots(parent, position, radius * 1.1, 2, twig, extra)
	for index = 1, segments do
		local length = height * 0.62 / segments
		local target = cursor + (lean + V3(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2))).Unit * length
		PartKit.limb(parent, { cursor, target }, { radius * 1.06 }, if index <= 2 then style else soft)
		if index >= 2 then
			for branch = 1, 2 do
				local angle = rng:NextNumber(0, math.pi * 2)
				local reach = height * rng:NextNumber(0.16, 0.3)
				local elbow = target + V3(math.cos(angle) * reach, reach * rng:NextNumber(0.3, 0.8), math.sin(angle) * reach)
				local tip = elbow + V3(math.cos(angle + 0.5) * reach * 0.5, reach * 0.7, math.sin(angle + 0.5) * reach * 0.5)
				-- The second branch of a fork broke off at the elbow
				PartKit.taper(parent, target, elbow + (elbow - target) * 0.3, radius * (if branch == 1 then 0.46 else 0.36), if branch == 1 then soft else twig, 0.1)
				if branch == 1 then
					PartKit.taper(parent, elbow, tip, radius * 0.25, twig, 0.3)
				end
			end
		end
		if index == 1 then
			-- A snapped branch and the hole another one left behind
			local angle = extra:NextNumber(0, math.pi * 2)
			local knot = cursor:Lerp(target, 0.8)
			PartKit.rod(parent, knot, knot + around(angle, radius * 2.3, radius * 1.3), radius * 0.36, twig)
			local hollow = knot + around(angle + 2.4, radius * 0.84, radius * 0.5)
			PartKit.ellipsoid(parent, CFrame.lookAt(hollow, hollow + around(angle + 2.4, 1)), V3(radius * 0.7, radius * 1.3, radius * 0.5), PartKit.with(P.DarkVoid, { Collide = false }))
		end
		cursor = target
		radius *= 0.78
	end
	PartKit.taper(parent, cursor, cursor + (lean + around(extra:NextNumber(0, 6), 0.4)) * height * 0.24, radius * 0.9, twig, 0.3)
end

-- Conifer: every tier of branches is a pyramid turned against the one below.
function Nature.pine(parent, position, height, rng, style)
	style = PartKit.vary(style or P.Pine, rng, 0.14)
	PartKit.cylinder(parent, CF(position + V3(0, height * 0.2, 0)), height * 0.032, height * 0.5, P.BarkDead)
	local tiers = 4
	local turn = rng:NextNumber(0, math.pi)
	for tier = 1, tiers do
		local t = (tier - 1) / (tiers - 1)
		local width = height * (0.44 - 0.28 * t)
		local tall = height * (0.38 - 0.05 * t)
		local frame = CF(position + V3(0, height * (0.13 + 0.55 * t), 0)) * A(0, turn + tier * rad(40), 0)
		-- Upper tiers catch the moon
		PartKit.peak(parent, frame, V3(width, tall, width), PartKit.with(PartKit.shade(style, 0.86 + 0.3 * t), { Shadow = tier % 2 == 1 }))
	end
end

-- Blossoming tree: a bent trunk that forks, under many small clouds in three shades.
function Nature.broadTree(parent, position, height, rng, leaf, bark)
	leaf = leaf or P.LeafTeal
	bark = bark or P.Bark
	local extra = own(position)
	local twig = PartKit.with(bark, { Collide = false })
	local crown = position + V3(rng:NextNumber(-1, 1) * height * 0.05, height * 0.62, rng:NextNumber(-1, 1) * height * 0.05)
	local bend = around(extra:NextNumber(0, 6.28), height * 0.03)
	local fork = position:Lerp(crown, 0.64) - bend * 0.4
	PartKit.limb(parent, { position - V3(0, 1, 0), position:Lerp(crown, 0.32) + bend, fork }, { height * 0.056, height * 0.05 }, bark, 1.9)
	roots(parent, position, height * 0.05, 3, twig, extra)
	local lobes = 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local reach = height * rng:NextNumber(0.16, 0.26)
		local center = crown + V3(math.cos(angle) * reach, height * rng:NextNumber(-0.02, 0.12), math.sin(angle) * reach)
		local size = height * rng:NextNumber(0.3, 0.42)
		rng:NextNumber(-0.15, 0.15)
		local tone = PartKit.vary(leaf, rng, 0.12)
		if index % 2 == 1 then
			PartKit.taper(parent, fork, center + (center - fork) * 0.12, height * 0.024, twig, 0.15)
		end
		canopy(parent, center, size * 0.9, 0.66, tone, angle, extra, index % 2 == 0)
	end
	canopy(parent, crown + V3(0, height * 0.14, 0), height * 0.36, 0.72, PartKit.vary(leaf, rng, 0.1), extra:NextNumber(0, 6), extra, false)
	-- Fallen petals
	for _ = 1, 2 do
		local spot = position + around(extra:NextNumber(0, 6.28), height * extra:NextNumber(0.1, 0.26), 0.05)
		PartKit.cylinder(parent, CF(spot), height * extra:NextNumber(0.03, 0.055), 0.08, PartKit.with(PartKit.shade(leaf, 0.9), { Shadow = false }))
	end
end

-- Slender luminous tree of the Celestial Forest.
function Nature.glowTree(parent, position, height, rng, options)
	options = options or {}
	local leaf = options.Leaf or P.LeafTeal
	local glow = options.Glow or P.LeafGlow
	local bark = P.BarkPale
	local twig = PartKit.with(bark, { Collide = false, Shadow = false })
	local extra = own(position)
	local radius = height * 0.03
	local cursor = position - V3(0, 2, 0)
	local drift = V3(rng:NextNumber(-0.14, 0.14), 1, rng:NextNumber(-0.14, 0.14)).Unit
	local points, radii = { cursor }, {}
	for _ = 1, 3 do
		cursor += (drift + V3(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))).Unit * height * 0.25
		table.insert(points, cursor)
		table.insert(radii, radius * 1.1)
		radius *= 0.82
	end
	PartKit.limb(parent, points, radii, bark, 1.7)
	for index = 1, if options.Simple then 0 else 4 do
		local angle = index / 4 * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		if index < 4 then
			PartKit.taper(parent, position + around(angle, height * 0.008, height * 0.05), position + around(angle, height * 0.13, -0.8), height * 0.017, twig)
		end
	end
	if options.Simple then
		roots(parent, position, height * 0.03, 2, twig, extra)
	end
	local fork = points[3]:Lerp(cursor, 0.6)
	local lobes = if options.Simple then 3 else 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local reach = height * rng:NextNumber(0.12, 0.27)
		local center = cursor + V3(math.cos(angle) * reach, height * rng:NextNumber(-0.06, 0.14), math.sin(angle) * reach)
		if index % 2 == 1 then
			PartKit.taper(parent, fork, center + (center - fork) * 0.35, height * 0.0145, twig)
		end
		local size = height * rng:NextNumber(0.24, 0.38)
		rng:NextNumber(-0.2, 0.2)
		canopy(parent, center, size * 1.06, 0.5, PartKit.vary(leaf, rng, 0.14), angle, extra, false)
		-- Strands with a glowing bud
		if index <= (options.Lights or 3) then
			local hang = center - V3(rng:NextNumber(-2, 2), size * 0.25 + rng:NextNumber(2, 6), rng:NextNumber(-2, 2))
			PartKit.ball(parent, hang, height * 0.011 + 0.2, glow)
			PartKit.rod(parent, hang, V3(hang.X, center.Y, hang.Z), 0.07 + height * 0.0008, twig)
		end
	end
	canopy(parent, cursor + V3(0, height * 0.12, 0), height * 0.36, 0.58, leaf, extra:NextNumber(0, 6), extra, false)
	if options.Light then
		local bulb = PartKit.ball(parent, cursor - V3(0, height * 0.12, 0), 0.7, glow)
		PartKit.light(bulb, glow.Color, 1.5, height * 0.9, false)
		Particles.world(bulb, "Motes", { Color = Particles.colors(glow.Color), Rate = 4 })
	end
end

-- Weathered boulder: sloping sides, a shard that split off, a few pebbles.
function Nature.rock(parent, position, size, rng, style)
	local mossy = style == P.RockMoss
	style = PartKit.vary(style or P.Rock, rng, 0.12)
	local extra = own(position)
	local tiltX, turn, tiltZ = rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)
	local tall, deep = size * rng:NextNumber(0.6, 1), size * rng:NextNumber(0.7, 1.2)
	local shardX, shardZ = rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4)
	local shardTilt, shardTurn, shardRoll = rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)
	-- Moss grows on top, the bare stone shows at the sides
	local side = if mossy then PartKit.blend(style, P.Rock, 0.6) else PartKit.shade(style, 0.92)
	-- One side always falls away gently, the opposite one breaks off
	local function slant(soft, steep)
		local a, b = extra:NextNumber(soft * 0.8, soft), extra:NextNumber(steep, steep * 1.6)
		if extra:NextNumber() < 0.5 then
			a, b = b, a
		end
		return V3(a, b, extra:NextNumber(0.16, 0.34))
	end
	local frame = CF(position - V3(0, size * 0.2, 0)) * A(tiltX * 0.6, turn, tiltZ * 0.6)
	local high = tall * 0.5 + size * 0.34
	PartKit.boulder(parent, frame, V3(size * 1.2, high, deep * 1.16), slant(0.46, 0.1), PartKit.shade(style, 1.1), side)
	local quiet = PartKit.with(style, { Shadow = false })
	local away = V3(shardX, 0, shardZ)
	away = if away.Magnitude < 0.05 then V3(1, 0, 0) else away.Unit
	local foot = CF(position + away * size * 0.56 - V3(0, size * 0.16, 0)) * A(shardTilt, shardTurn, shardRoll)
	-- Turned inside the first, a second body breaks its straight edges: two sloping halves
	-- for small stones, a boulder of its own for large ones
	local inner = frame
		* CF(size * extra:NextNumber(-0.1, 0.1), -size * 0.06, deep * extra:NextNumber(0, 0.14))
		* A(extra:NextNumber(-0.12, 0.12), rad(extra:NextNumber(115, 155)), extra:NextNumber(-0.12, 0.12))
	local low = high * extra:NextNumber(0.7, 1.02)
	if size > 7 then
		PartKit.boulder(parent, inner, V3(deep * 1.06, low, size * 0.94), slant(0.34, 0.12), quiet, PartKit.shade(quiet, 0.88))
	else
		PartKit.wedge(parent, inner * CF(0, low * 0.5, -size * 0.3) * A(0, 0, 0), V3(deep * 0.92, low, size * 0.62), quiet)
		PartKit.wedge(parent, inner * CF(0, low * 0.46, size * 0.26) * A(0, rad(180), 0), V3(deep * 0.8, low * 0.92, size * 0.52), PartKit.shade(quiet, 0.88))
	end
	PartKit.corner(parent, foot * CF(0, size * 0.26, 0), V3(size * 0.6, size * 0.62, size * 0.52), PartKit.shade(PartKit.with(side, { Shadow = size > 7 }), 0.96))
	if size > 7 then
		local angle = extra:NextNumber(0, 6.28)
		local small = size * extra:NextNumber(0.14, 0.24)
		PartKit.corner(
			parent,
			CF(position + around(angle, size * extra:NextNumber(0.8, 1), small * 0.24)) * A(0.2, angle * 3, 0),
			V3(small, small * 0.7, small * 1.3),
			PartKit.with(side, { Collide = false, Shadow = false })
		)
	end
end

-- Standing stone. Its face carries the black sun and the runes of the people who raised it.
function Nature.monolith(parent, position, height, rng, style, glow)
	style = style or P.ShrineMoss
	local extra = own(position)
	local frame = CF(position) * A(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 6), rng:NextNumber(-0.1, 0.1))
	local deep = height * 0.15
	PartKit.block(parent, frame * CF(0, height * 0.42, 0), V3(height * 0.19, height * 0.96, deep), style)
	for _, side in { -1, 1 } do
		PartKit.wedge(
			parent,
			frame * CF(side * height * 0.125, height * 0.33, 0) * A(0, -side * rad(90), 0),
			V3(deep * 0.92, height * (if side > 0 then 0.9 else 0.74), height * 0.06),
			PartKit.shade(style, 0.92)
		)
	end
	PartKit.corner(parent, frame * CF(0, height * 0.97, 0) * A(0, if extra:NextNumber() < 0.5 then 0 else rad(180), 0), V3(height * 0.19, height * 0.14, deep), PartKit.shade(style, 1.1))
	-- The black sun, carved or still alight
	local mark = glow or PartKit.with(PartKit.shade(style, 1.3), { Collide = false })
	local face = frame * CF(0, height * 0.7, -deep / 2) * A(rad(90), 0, 0)
	PartKit.cylinder(parent, face, height * 0.066, 0.24, mark)
	PartKit.cylinder(parent, face, height * 0.05, 0.34, PartKit.with(P.DarkVoid, { Collide = false }))
	if glow then
		for index = 1, 4 do
			local slope = A(0, 0, rng:NextNumber(-0.9, 0.9))
			if index < 4 then
				PartKit.block(parent, frame * CF((index % 2 - 0.5) * height * 0.03, height * (0.59 - index * 0.095), -deep / 2) * slope, V3(height * 0.062, height * 0.01 + 0.1, 0.16), glow)
			end
		end
	end
	-- Packing stones
	for index = 1, 2 do
		local angle = index * 2.1 + extra:NextNumber(-0.4, 0.4)
		local small = height * extra:NextNumber(0.1, 0.16)
		PartKit.corner(parent, CF(position + around(angle, height * 0.15, small * 0.24)) * A(0, angle * 2, 0), V3(small, small * 0.8, small * 1.3), PartKit.with(PartKit.shade(style, 0.86), { Collide = false, Shadow = false }))
	end
end

-- Cluster of crystals fanning out from one root. The tallest has a core of light.
function Nature.crystals(parent, position, scale, count, style, rng, light)
	local first
	for index = 1, count do
		local angle = index / count * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local distance = if index == 1 then 0 else scale * rng:NextNumber(0.4, 0.95)
		local lean = if index == 1 then 0.06 else rng:NextNumber(0.2, 0.62)
		local height = scale * (if index == 1 then rng:NextNumber(2.4, 3) else rng:NextNumber(1, 2.1))
		local frame = CF(position + V3(math.cos(angle) * distance, -scale * 0.2, math.sin(angle) * distance))
			* A(0, -angle, 0)
			* A(0, 0, -lean)
		local body = PartKit.crystal(parent, frame, height * (if index == 1 then 0.125 else 0.115), height, if index % 2 == 0 then PartKit.shade(style, 0.84) else style)
		if index == 1 then
			first = body
			-- Opaque on purpose: Glass hides everything transparent behind it
			local core = PartKit.shade(PartKit.with(style, { Material = Enum.Material.Neon, Transparency = 0, Reflectance = 0, Collide = false, Shadow = false }), 1.1)
			PartKit.ellipsoid(parent, frame * CF(0, height * 0.4, 0), V3(height * 0.08, height * 0.8, height * 0.08), core)
		end
	end
	-- Splinters at the foot
	local extra = own(position)
	for _ = 1, 2 do
		local angle = extra:NextNumber(0, 6.28)
		local small = scale * extra:NextNumber(0.3, 0.5)
		PartKit.corner(parent, CF(position + around(angle, scale * extra:NextNumber(0.9, 1.3), small * 0.4)) * A(0, angle * 2, 0), V3(small * 0.7, small * 1.3, small * 0.7), PartKit.with(style, { Collide = false, Shadow = false }))
	end
	if light and first then
		PartKit.light(first, style.Color, 1.8, scale * 7, false)
	end
	return first
end

-- Giant mushroom: bell-shaped cap with a brim, glowing gills, a torn skirt, its children.
function Nature.mushroom(parent, position, height, rng, glow)
	local lean = A(rng:NextNumber(-0.14, 0.14), rng:NextNumber(0, 6), rng:NextNumber(-0.14, 0.14))
	local frame = CF(position) * lean
	local extra = own(position)
	local stem = PartKit.with(P.BarkPale, { Collide = height > 8 })
	local flesh = PartKit.with(P.BarkPale, { Collide = false, Shadow = false })
	local function egg(x, y, z, wide, tall, style)
		return PartKit.ellipsoid(parent, frame * CF(x * height, y * height, z * height), V3(wide, tall, wide) * height, style)
	end
	PartKit.cylinder(parent, frame * CF(0, height * 0.36, 0), height * 0.062, height * 0.82, stem)
	egg(0, 0.08, 0, 0.24, 0.5, flesh)
	local large = height > 7
	local skin = PartKit.vary(P.Mushroom, rng, 0.1)
	local quiet = PartKit.with(skin, { Shadow = false })
	local cap = egg(0, 0.76, 0, 0.84, 0.3, PartKit.shade(skin, 0.82))
	egg(0.01, 0.86, 0, 0.62, 0.44, PartKit.shade(quiet, 1.06))
	-- Gills: a star of light under the brim
	for index = 0, if large then 3 else 1 do
		PartKit.block(parent, frame * CF(0, height * 0.626, 0) * A(0, index * rad(if large then 45 else 90), 0), V3(height * 0.44, height * 0.05, height * (if large then 0.022 else 0.05)), glow or P.MushroomGlow)
	end
	if large then
		egg(0, 0.49, 0, 0.22, 0.1, PartKit.shade(flesh, 1.16))
	end
	-- Pale spots lie flat on the cap
	local pale = PartKit.with(PartKit.shade(skin, 1.5), { Shadow = false })
	for index = 1, if large then 4 else 2 do
		local angle, rise = index * 2.4 + extra:NextNumber(-0.3, 0.3), rad(extra:NextNumber(18, 44))
		local out = V3(math.cos(angle) * math.cos(rise) * 0.31, math.sin(rise) * 0.22, math.sin(angle) * math.cos(rise) * 0.31) * height
		local normal = V3(out.X / 0.096, out.Y / 0.048, out.Z / 0.096).Unit
		local side = normal:Cross(V3(0.3, 0.1, 0.9)).Unit
		local size = height * extra:NextNumber(0.09, 0.15)
		PartKit.ellipsoid(parent, frame * CFrame.fromMatrix(V3(0, height * 0.86, 0) + out, side, normal), V3(size, height * 0.024, size), pale)
	end
	if height > 4.5 then
		-- Its child
		local angle = 2.6 + extra:NextNumber(0, 2)
		local small = height * extra:NextNumber(0.28, 0.42)
		local foot = position + around(angle, height * extra:NextNumber(0.2, 0.28))
		local tip = foot + around(angle, small * 0.22, small * 0.86)
		PartKit.taper(parent, foot, tip, small * 0.11, flesh, 0.5)
		PartKit.ellipsoid(parent, CF(tip) * A(math.sin(angle) * 0.24, 0, -math.cos(angle) * 0.24), V3(small * 0.7, small * 0.5, small * 0.7), quiet)
	end
	if height > 5 then
		PartKit.light(cap, (glow or P.MushroomGlow).Color, 1.2, height * 2.4, false)
	end
	return cap
end

-- Vertical water sheet from `top` to `bottom` with spray. Width runs along `across`.
-- Falling water: a broad body, two veils in front of it, threads that leave it at the sides.
-- Rocks hold the lip, foam covers the foot unless the water falls into the open sky.
function Nature.waterfall(parent, top, bottom, width, across, rng)
	local height = top.Y - bottom.Y
	local middle = (top + bottom) / 2
	local out = across.Unit:Cross(Vector3.yAxis)
	if out:Dot(bottom - top) < 0 then
		out = -out
	end
	local frame = CFrame.lookAt(middle, middle + out)
	local open = top.Y > 300
	local extra = own(top)
	local function strand(x, forward, wide, share, clear, moving)
		local sheet = PartKit.block(
			parent,
			frame * CF(x, height * (1 - share) / 2, -forward),
			V3(wide, height * share, 0.5),
			PartKit.with(P.Water, { Transparency = clear, Material = Enum.Material.Glass, Color = Color3.fromRGB(186, 220, 255) })
		)
		sheet.Name = "WaterSheet"
		if moving then
			sheet:AddTag("WaterSheet")
		end
	end
	strand(rng:NextNumber(-1, 1), 0, width * 0.86, if open then 0.84 else 1, 0.5, true)
	strand(rng:NextNumber(-1, 1) * 0.5 - width * 0.22, 0.8, width * 0.4, 1, 0.58, true)
	strand(rng:NextNumber(-1, 1) * 0.5 + width * 0.25, 1.2, width * 0.3, if open then 0.92 else 1, 0.62, true)
	for _, side in { -1, 1 } do
		for index = 0, 1 do
			strand(side * width * (0.47 + index * 0.07), extra:NextNumber(-0.4, 0.7), width * extra:NextNumber(0.04, 0.08), extra:NextNumber(0.5, 0.94), 0.5 + index * 0.1, false)
		end
		-- The lip: water bends over it between two rocks
		Nature.rock(
			parent,
			(frame * CF(side * width * 0.56, height / 2 - 0.6, 0.4)).Position,
			math.clamp(width * 0.2, 2.6, 7),
			extra,
			if open then P.RockSky else P.RockMoss
		)
	end
	PartKit.block(
		parent,
		frame * CF(0, height / 2 + 0.05, 1.4) * A(rad(-14), 0, 0),
		V3(width * 0.94, 0.5, 3.4),
		PartKit.with(P.Water, { Transparency = 0.4, Material = Enum.Material.Glass, Color = Color3.fromRGB(186, 220, 255) })
	)
	local stone = PartKit.with(if open then P.RockSky else P.RockMoss, { Collide = false })
	PartKit.corner(parent, frame * CF(width * 0.08, height / 2 + 0.2, 0.7) * A(0, 0.7, 0), V3(1.8, 1.9, 2) * math.clamp(width / 14, 0.7, 1.8), stone)
	if not open then
		for index = 1, 4 do
			local x = ((index - 0.5) / 4 - 0.5) * width * 1.04
			local wide = width * extra:NextNumber(0.24, 0.34)
			PartKit.ellipsoid(
				parent,
				frame * CF(x, -height / 2 + 0.3, -extra:NextNumber(0.6, 2.8)) * A(0, extra:NextNumber(0, 3), 0),
				V3(wide, extra:NextNumber(1.2, 2.4), wide * 0.7),
				PartKit.with(P.ShrineWall, { Color = Color3.fromRGB(222, 236, 250), Material = Enum.Material.SmoothPlastic, Transparency = 0.36, Collide = false, Shadow = false })
			)
		end
	end
	-- Scrolling streaks: the client animates texture offsets through Beam speed
	local head = PartKit.block(parent, CF(top), V3(width, 1, 1), PartKit.with(P.Water, { Transparency = 1 }))
	local foot = PartKit.block(parent, CF(bottom), V3(width, 1, 1), PartKit.with(P.Water, { Transparency = 1 }))
	for index = 1, math.max(2, math.floor(width / 7)) do
		local offset = -width / 2 + (index - 0.5) * width / math.max(2, math.floor(width / 7))
		local a = Instance.new("Attachment")
		a.Parent = head
		a.WorldPosition = top + across.Unit * offset
		a.WorldAxis = Vector3.yAxis
		local b = Instance.new("Attachment")
		b.Parent = foot
		b.WorldPosition = bottom + across.Unit * offset
		b.WorldAxis = Vector3.yAxis
		local beam = Instance.new("Beam")
		beam.Texture = Particles.Textures.Smoke
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = 26
		beam.TextureSpeed = -1.5 - rng:NextNumber() * 0.6
		beam.Width0 = 8
		beam.Width1 = 10
		beam.Color = ColorSequence.new(Color3.fromRGB(226, 240, 255))
		beam.Transparency = NumberSequence.new(0.45)
		beam.LightEmission = 0.35
		beam.LightInfluence = 0.6
		beam.FaceCamera = true
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.Parent = head
	end
	Particles.world(foot, "Waterfall", { Rate = math.min(30, width) })
	foot:SetAttribute("Ambient", "Waterfall")
	foot:AddTag("AmbientSound")
	return foot
end

-- Exposed root arching out of the ground, with rootlets that hold on to the soil.
function Nature.root(parent, start, finish, arch, radius, style)
	local extra = own(start, math.floor(finish.X))
	local twig = PartKit.with(style, { Collide = false, Shadow = false })
	local across = (finish - start):Cross(Vector3.yAxis).Unit
	local points, radii = { start }, {}
	for index = 1, 8 do
		local t = index / 8
		-- A root never runs straight: it swings a little to both sides
		local swing = math.sin(t * 6.3 + start.X) * radius * 0.5 * math.sin(t * math.pi)
		table.insert(points, start:Lerp(finish, t) + V3(0, math.sin(t * math.pi) * arch, 0) + across * swing)
		table.insert(radii, radius * (1.1 - t * 0.74))
	end
	PartKit.bough(parent, points, radii, style)
	for index, at in { 4, 6 } do
		local side = across * (if index % 2 == 0 then 1 else -1)
		local from = points[at]
		local foot = from + side * radius * extra:NextNumber(2, 3) + (finish - start).Unit * radius * 1.5
		foot = V3(foot.X, math.min(start.Y, finish.Y) + 1, foot.Z)
		local knee = from:Lerp(foot, 0.5) + side * radius * 0.7 + V3(0, radius * 0.3, 0)
		PartKit.bough(parent, { from, knee, foot }, { radii[at] * 0.46, radii[at] * 0.34 }, twig)
	end
end

-- A wall of vines that can be climbed. `foot` is its lowest middle point, `outward`
-- points away from the wall. The client reads the tag "Climbable" (Controllers/Movement).
function Nature.vines(parent, foot, outward, height, width, rng, leaf, glow)
	local frame = CFrame.lookAt(foot, foot + outward)
	local wall = PartKit.block(parent, frame * CF(0, height / 2, 0), V3(width, height, 1), PartKit.with(leaf, { Collide = true }))
	wall.Name = "Vines"
	wall:AddTag("Climbable")
	local loose = PartKit.with(leaf, { Collide = false })
	for index = 0, math.ceil(height / 3) - 1 do
		local y = math.min(index * 3 + rng:NextNumber(0.6, 2.2), height - 0.8)
		local side = if index % 2 == 0 then 1 else -1
		PartKit.block(parent, frame * CF(side * width * rng:NextNumber(0.24, 0.5), y, -0.35) * A(0, 0, rng:NextNumber(-0.5, 0.5)), V3(width * 0.5, rng:NextNumber(1.6, 3), 1.1), PartKit.vary(loose, rng, 0.16))
	end
	for _, side in { -0.34, 0.06, 0.38 } do
		local x = side * width
		PartKit.rod(parent, (frame * CF(x, -1, -0.7)).Position, (frame * CF(x + rng:NextNumber(-0.7, 0.7), height + 0.4, -0.7)).Position, 0.2, PartKit.with(P.Bark, { Collide = false }))
	end
	-- Blossoms show from afar that this wall leads somewhere
	for index = 1, math.max(4, math.floor(height / 4)) do
		PartKit.ball(parent, (frame * CF(rng:NextNumber(-0.46, 0.46) * width, index / math.max(4, math.floor(height / 4)) * height - 1, -0.95)).Position, rng:NextNumber(0.24, 0.42), glow)
	end
	return wall
end

-- Free-standing rock with vines on one side and room to stand on top.
function Nature.lookout(parent, definition, ground)
	local rng = Random.new(#definition.Id * 131 + definition.Height)
	local model = PartKit.model(parent, definition.Id)
	local rock, radius, height = P[definition.Rock], 9, definition.Height
	local base = V3(definition.X, ground, definition.Z)
	local turn = CF(base) * A(0, rad(definition.Yaw), 0)
	PartKit.block(model, turn * CF(0, height / 2 - 4, 0.6), V3(radius * 1.5, height + 8, radius * 1.72), rock)
	PartKit.cylinder(model, turn * CF(0, height - 1, 0.6), radius * 0.86, 2, PartKit.vary(rock, rng, 0.1))
	-- Broken columns on three sides, tall ones first; the side of the vines stays flat
	for index = 0, 10 do
		local angle = rad(-24 + index * 22.8)
		local size = rng:NextNumber(6, 9.5)
		local tall = height * (if index % 2 == 0 then rng:NextNumber(0.74, 1.02) else rng:NextNumber(0.3, 0.66))
		local out = turn * CF(math.cos(angle) * radius * (if index % 2 == 0 then 0.72 else 0.98), tall / 2 - 3, math.sin(angle) * radius * (if index % 2 == 0 then 0.72 else 0.98) + 2.2)
		local lean = out * A(rng:NextNumber(-0.06, 0.06), -angle + rng:NextNumber(-0.5, 0.5), rng:NextNumber(0.02, 0.1))
		local tone = PartKit.vary(rock, rng, 0.14)
		PartKit.block(model, lean, V3(size * 0.8, tall + 6, size), tone)
		PartKit.wedge(model, lean * CF(0, tall / 2 + 3 + size * 0.2, 0), V3(size * 0.8, size * 0.4, size), tone)
	end
	for index = 1, 5 do
		local angle = rad(index * 72 + 20)
		Nature.rock(model, (turn * CF(math.cos(angle) * radius * 1.5, 0, math.sin(angle) * radius * 1.4 + 3)).Position, rng:NextNumber(3, 6), rng, rock)
		-- Growth hanging over the rim
		PartKit.ellipsoid(model, turn * CF(math.cos(angle) * radius * 0.8, height + 0.1, math.max(math.sin(angle) * radius * 0.8, -4) + 1), V3(rng:NextNumber(4, 7), 1.6, rng:NextNumber(4, 6)), PartKit.vary(P[definition.Leaf], rng, 0.14))
	end
	local face = turn * CF(0, -1, -radius * 0.92 - 0.45)
	Nature.vines(model, face.Position, turn.LookVector, height + 1.2, 7, rng, P[definition.Leaf], P[definition.Glow])
	local lamp = PartKit.ball(model, (turn * CF(5.6, height + 1, 5.6)).Position, 0.9, P[definition.Glow])
	PartKit.light(lamp, P[definition.Glow].Color, 1.6, 26, false)
	return model
end

function Nature.stump(parent, position, rng)
	local radius, height = rng:NextNumber(1, 1.8), rng:NextNumber(2, 3.2)
	PartKit.cylinder(parent, CF(position + V3(0, 1, 0)), radius, height, P.Bark)
	-- Pale cut with a darker heart
	PartKit.cylinder(parent, CF(position + V3(0, 1 + height / 2, 0)), radius * 0.86, 0.08, PartKit.with(PartKit.shade(P.Bark, 1.7), { Collide = false, Shadow = false }))
	PartKit.cylinder(parent, CF(position + V3(0, 1.03 + height / 2, 0)), radius * 0.4, 0.08, PartKit.with(PartKit.shade(P.Bark, 1.3), { Collide = false, Shadow = false }))
	roots(parent, position, radius * 0.9, 4, PartKit.with(P.Bark, { Collide = false }), own(position))
end

return Nature
