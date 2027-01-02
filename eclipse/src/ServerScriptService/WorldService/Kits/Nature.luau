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

-- Roots that widen the foot of a trunk: thick inside it, their tips sunk into the ground.
local function roots(parent, position, radius, count, style, extra)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + extra:NextNumber(-0.4, 0.4)
		local reach = radius * extra:NextNumber(3.1, 4.4)
		PartKit.spike(parent, position + around(angle, radius * 0.1, radius * 1.5), position + around(angle, reach, -radius * 0.2), radius * extra:NextNumber(1.8, 2.1), style)
	end
end

-- One leaf cloud. `shade` above 1 catches the moon.
local function cloud(parent, at, wide, flat, tone, shade, extra, shadow)
	PartKit.ellipsoid(
		parent,
		CF(at) * A(extra:NextNumber(-0.16, 0.16), extra:NextNumber(0, 6), extra:NextNumber(-0.16, 0.16)),
		V3(wide, wide * flat * extra:NextNumber(0.92, 1.12), wide * extra:NextNumber(0.84, 1)),
		PartKit.with(PartKit.shade(tone, shade), { Shadow = shadow == true })
	)
end

-- Leafless tree: crooked limbs that bend upwards and run out in points.
function Nature.deadTree(parent, position, height, rng, style)
	style = style or P.BarkDead
	local extra = own(position)
	local soft = PartKit.with(style, { Collide = false })
	local twig = PartKit.with(style, { Collide = false, Shadow = false })
	local lean = V3(rng:NextNumber(-0.16, 0.16), 1, rng:NextNumber(-0.16, 0.16)).Unit
	local cursor = position - V3(0, 1.5, 0)
	local radius = height * 0.046
	local segments = 4
	local path = { cursor }
	roots(parent, position, radius, 4, twig, extra)
	for index = 1, segments do
		local length = height * 0.62 / segments
		local target = cursor + (lean + V3(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2))).Unit * length
		if index >= 2 then
			table.insert(path, target)
			for branch = 1, 2 do
				local angle = rng:NextNumber(0, math.pi * 2)
				local reach = height * rng:NextNumber(0.16, 0.3)
				local elbow = target + V3(math.cos(angle) * reach, reach * rng:NextNumber(0.3, 0.8), math.sin(angle) * reach)
				local tip = elbow + V3(math.cos(angle + 0.5) * reach * 0.5, reach * 0.7, math.sin(angle + 0.5) * reach * 0.5)
				local thick = radius * (0.6 - index * 0.06)
				if branch == 1 then
					PartKit.rod(parent, target, elbow, thick, soft)
					PartKit.ball(parent, elbow, thick, twig)
					PartKit.spike(parent, elbow, tip, thick * 1.5, twig)
					PartKit.spike(parent, target:Lerp(elbow, 0.5), elbow + around(angle - 0.9, reach * 0.5, reach * 0.16), thick * 1.2, twig)
				else
					PartKit.spike(parent, target, elbow + V3(0, reach * 0.3, 0), radius * 0.96, twig)
				end
			end
		end
		local away = extra:NextNumber(0, math.pi * 2)
		if index == 2 then
			-- The hole a branch left behind
			local hollow = cursor:Lerp(target, 0.5) + around(away, radius * 0.8)
			PartKit.ellipsoid(parent, CFrame.lookAt(hollow, hollow + around(away, 1)), V3(radius * 0.8, radius * 1.5, radius * 0.6), PartKit.with(P.DarkVoid, { Collide = false }))
		elseif index == 3 then
			-- A branch that snapped off, pale where it broke
			local from = cursor:Lerp(target, 0.5)
			local stub = from + around(away, radius * 2.3, radius * 1.1)
			PartKit.rod(parent, from, stub, radius * 0.46, twig)
			PartKit.rod(parent, stub, stub + (stub - from).Unit * 0.1, radius * 0.38, PartKit.shade(twig, 1.9))
		end
		cursor = target
	end
	-- From the upper fork on it is one long thorn
	PartKit.trunk(parent, { path[1], path[2], path[3] }, radius, style)
	PartKit.ball(parent, path[3], radius, twig)
	PartKit.spike(parent, path[3], path[3] + (path[4] - path[3]) * 2.9, radius * 1.86, soft, extra:NextNumber(0, 3))
end

-- Conifer: pyramids turned and tilted against each other. Branches hang out of the lower
-- ones between their corners, so no rim is ever straight.
function Nature.pine(parent, position, height, rng, style)
	style = PartKit.vary(style or P.Pine, rng, 0.14)
	local extra = own(position)
	PartKit.cylinder(parent, CF(position + V3(0, height * 0.14, 0)), height * 0.027, height * 0.36, P.Bark)
	roots(parent, position, height * 0.027, 3, PartKit.with(P.Bark, { Collide = false, Shadow = false }), extra)
	local turn = rng:NextNumber(0, math.pi)
	local reach, low = height * 0.25, height * 0.16
	for tier = 1, 4 do
		turn += rad(45) + extra:NextNumber(-0.2, 0.2)
		local frame = CF(position + V3(0, low, 0)) * A(0, turn, 0) * A(extra:NextNumber(-0.09, 0.09), 0, extra:NextNumber(-0.09, 0.09))
		local wide, tall = reach * 1.414, reach * 1.95
		-- Upper tiers catch the moon
		local tone = PartKit.with(PartKit.shade(style, 0.8 + tier * 0.09), { Shadow = tier == 1 })
		PartKit.peak(parent, frame, V3(wide, tall, wide), tone)
		if tier <= 2 then
			for index = 1, 4 do
				local branch = frame * A(0, index * rad(90) + extra:NextNumber(-0.16, 0.16), 0)
				PartKit.spike(
					parent,
					(branch * CF(0, reach * 0.56, -reach * 0.22)).Position,
					(branch * CF(0, -reach * extra:NextNumber(0.04, 0.16), -reach * extra:NextNumber(0.92, 1.1))).Position,
					reach * 0.5,
					PartKit.with(PartKit.shade(tone, 1.12), { Shadow = false })
				)
			end
		end
		low += reach * 0.66
		reach *= 0.81
	end
	PartKit.spike(parent, position + V3(0, low - reach * 0.6, 0), position + V3(0, height, 0), reach * 1.16, PartKit.shade(style, 1.26), turn)
end

-- Blossoming tree: a bent trunk that forks three ways, under many small clouds.
function Nature.broadTree(parent, position, height, rng, leaf, bark)
	leaf = leaf or P.LeafTeal
	bark = bark or P.Bark
	local extra = own(position)
	local twig = PartKit.with(bark, { Collide = false, Shadow = false })
	local crown = position + V3(rng:NextNumber(-1, 1) * height * 0.05, height * 0.62, rng:NextNumber(-1, 1) * height * 0.05)
	local bend = around(extra:NextNumber(0, 6.28), height * 0.04)
	local fork = position:Lerp(crown, 0.6) - bend * 0.6
	PartKit.trunk(
		parent,
		{ position - V3(0, 1, 0), position:Lerp(crown, 0.16) + bend * 0.8, position:Lerp(crown, 0.38) + bend * 0.5, fork, crown + bend * 0.6 },
		height * 0.04,
		bark
	)
	roots(parent, position, height * 0.04, 4, twig, extra)
	-- Dark clouds fill the middle, the blossom lies around and on top of them
	for index = 1, 3 do
		cloud(parent, crown + around(index * 2.1 + 0.4, height * 0.12, height * 0.01), height * 0.34, 0.56, leaf, 0.8, extra, true)
	end
	local lobes = 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local reach = height * rng:NextNumber(0.16, 0.26)
		local center = crown + V3(math.cos(angle) * reach, height * rng:NextNumber(-0.02, 0.12), math.sin(angle) * reach)
		local size = height * rng:NextNumber(0.3, 0.42)
		rng:NextNumber(-0.15, 0.15)
		local tone = PartKit.vary(leaf, rng, 0.12)
		if index % 2 == 1 then
			PartKit.spike(parent, fork, center + (center - fork) * 0.14, height * 0.05, twig)
		end
		cloud(parent, center + around(angle, height * 0.08, -height * 0.02), size * 0.6, 0.64, tone, 0.94, extra, index % 2 == 0)
		cloud(parent, center + around(angle + 0.66, height * 0.04, height * extra:NextNumber(-0.03, 0.05)), size * 0.52, 0.66, tone, 1.05, extra)
		cloud(parent, center + around(angle + 2.4, height * 0.05, height * 0.08), size * 0.48, 0.7, tone, 1.18, extra)
	end
	local cap = PartKit.vary(leaf, rng, 0.1)
	for index = 1, 3 do
		cloud(parent, crown + around(index * 2.1 + extra:NextNumber(0, 1), height * 0.08, height * extra:NextNumber(0.13, 0.19)), height * 0.21, 0.7, cap, 1.16 + index * 0.04, extra)
	end
	-- Fallen petals
	for _ = 1, 2 do
		local spot = position + around(extra:NextNumber(0, 6.28), height * extra:NextNumber(0.14, 0.3), 0.05)
		PartKit.cylinder(parent, CF(spot), height * extra:NextNumber(0.03, 0.055), 0.08, PartKit.with(PartKit.shade(leaf, 0.9), { Shadow = false }))
	end
end

-- Slender luminous tree of the Celestial Forest: one wide umbrella of leaves.
function Nature.glowTree(parent, position, height, rng, options)
	options = options or {}
	local leaf = options.Leaf or P.LeafTeal
	local glow = options.Glow or P.LeafGlow
	local bark = P.BarkPale
	local twig = PartKit.with(bark, { Collide = false, Shadow = false })
	local extra = own(position)
	local cursor = position - V3(0, 2, 0)
	local drift = V3(rng:NextNumber(-0.14, 0.14), 1, rng:NextNumber(-0.14, 0.14)).Unit
	local knots = { cursor }
	for _ = 1, 3 do
		cursor += (drift + V3(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))).Unit * height * 0.25
		table.insert(knots, cursor)
	end
	-- The trunk follows a curve through those knots
	local points = {}
	local pieces = if options.Simple then 4 else 5
	for index = 0, pieces do
		local t = index / pieces
		local a, b, c = knots[1]:Lerp(knots[2], t), knots[2]:Lerp(knots[3], t), knots[3]:Lerp(knots[4], t)
		table.insert(points, a:Lerp(b, t):Lerp(b:Lerp(c, t), t))
	end
	PartKit.trunk(parent, points, height * 0.026, bark)
	for _ = 1, if options.Simple then 0 else 4 do
		rng:NextNumber(-0.5, 0.5)
	end
	roots(parent, position, height * 0.028, if options.Simple then 3 else 4, twig, extra)
	-- Dark pads carry the crown
	local fork = points[#points - 1]
	local base = if options.Simple then 2 else 3
	for index = 1, base do
		cloud(parent, cursor + around(index / base * math.pi * 2 + 0.6, height * 0.11, height * 0.01), height * 0.38, 0.4, leaf, 0.78, extra, true)
	end
	local lobes = if options.Simple then 3 else 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local reach = height * rng:NextNumber(0.12, 0.27)
		local lift = height * rng:NextNumber(-0.06, 0.14)
		local center = cursor + around(angle, height * 0.11 + reach * 0.52, lift * 0.4)
		if index % 2 == 1 then
			PartKit.spike(parent, fork, center, height * 0.03, twig)
		end
		local size = height * rng:NextNumber(0.24, 0.38)
		rng:NextNumber(-0.2, 0.2)
		local tone = PartKit.vary(leaf, rng, 0.14)
		-- The rim: a cloud at every lobe and a smaller one in the gap behind it
		cloud(parent, center, size * 0.36 + height * 0.13, 0.52, tone, 0.94, extra)
		local gap = math.pi / lobes
		cloud(parent, cursor + around(angle + gap, height * 0.21, height * extra:NextNumber(0, 0.05)), height * extra:NextNumber(0.2, 0.25), 0.54, tone, 1.04, extra)
		-- Strands with a glowing bud
		if index <= (options.Lights or 3) then
			local hang = center - V3(rng:NextNumber(-2, 2), size * 0.25 + rng:NextNumber(2, 6), rng:NextNumber(-2, 2))
			local hook = V3(hang.X, center.Y, hang.Z)
			local strand = PartKit.hanging(parent, "Strand", CF(hook), { Reach = hook.Y - hang.Y, Loose = 24, Voice = "HangGlass" })
			PartKit.ball(strand, hang, height * 0.011 + 0.2, PartKit.with(glow, { Collide = false, Shadow = false }))
			PartKit.rod(strand, hang, hook, 0.07 + height * 0.0008, twig)
		end
	end
	for index = 1, 3 do
		cloud(parent, cursor + around(index * 2.1 + extra:NextNumber(0, 1), height * 0.09, height * extra:NextNumber(0.07, 0.12)), height * extra:NextNumber(0.23, 0.29), 0.54, leaf, 1.1 + index * 0.05, extra)
	end
	if options.Light then
		local bulb = PartKit.ball(parent, cursor - V3(0, height * 0.12, 0), 0.7, glow)
		PartKit.light(bulb, glow.Color, 1.5, height * 0.9, false)
		Particles.world(bulb, "Motes", { Color = Particles.colors(glow.Color), Rate = 4 })
	end
end

-- Weathered boulder: sloping sides under a blunt crest, a second body pushed through it, a
-- shard that split off and leans on it, pebbles.
function Nature.rock(parent, position, size, rng, style)
	local mossy = style == P.RockMoss
	style = PartKit.vary(style or P.Rock, rng, 0.12)
	local extra = own(position)
	local tiltX, turn, tiltZ = rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)
	local tall, deep = size * rng:NextNumber(0.6, 1), size * rng:NextNumber(0.7, 1.2)
	local shardX, shardZ = rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4)
	local shardTilt = rng:NextNumber(-0.3, 0.3)
	rng:NextNumber(0, 6)
	rng:NextNumber(-0.3, 0.3)
	-- Moss grows on top, the bare stone shows at the sides
	local side = if mossy then PartKit.blend(style, P.Rock, 0.7) else PartKit.shade(style, 0.9)
	local top = PartKit.shade(style, 1.12)
	local soft, steep = extra:NextNumber(0.24, 0.32), extra:NextNumber(0.1, 0.18)
	if extra:NextNumber() < 0.5 then
		soft, steep = steep, soft
	end
	local frame = CF(position - V3(0, size * 0.2, 0)) * A(tiltX * 0.5, turn, tiltZ * 0.5)
	local high = tall * 0.5 + size * 0.36
	local wide, long = size * 1.2, deep * 1.14
	PartKit.boulder(
		parent,
		frame,
		V3(wide, high * 0.7, long),
		V3(soft, steep, extra:NextNumber(0.16, 0.3)),
		top,
		side,
		high * 0.3,
		if soft > steep then extra:NextNumber(0.12, 0.26) else -extra:NextNumber(0.12, 0.26),
		extra:NextNumber(-0.22, 0.1)
	)
	-- Turned inside the first, a second body breaks its straight sides with ridges of its own
	local across = (wide + long) * 0.5
	PartKit.peak(
		parent,
		frame * A(extra:NextNumber(-0.12, 0.12), rad(extra:NextNumber(34, 56)), extra:NextNumber(-0.12, 0.12)),
		V3(across * extra:NextNumber(1.08, 1.2), high * extra:NextNumber(0.96, 1.1), across * extra:NextNumber(0.96, 1.12)),
		PartKit.with(PartKit.shade(side, 1.1), { Shadow = false }),
		extra:NextNumber(-0.16, 0.16),
		extra:NextNumber(-0.16, 0.16)
	)
	local away = V3(shardX, 0, shardZ)
	away = if away.Magnitude < 0.05 then V3(1, 0, 0) else away.Unit
	local foot = position + away * size * 0.66 - V3(0, size * 0.2, 0)
	local lean = V3(-away.X, 0, -away.Z) * size * 0.22 + V3(-away.Z, 0, away.X) * shardTilt * size * 0.5
	PartKit.spike(parent, foot, foot + lean + V3(0, high * 0.86, 0), size * 0.46, PartKit.with(PartKit.shade(side, 1.14), { Shadow = size > 7 }), extra:NextNumber(0, 3))
	for index = 1, if size > 4 then 2 else 1 do
		local angle = math.atan2(away.Z, away.X) + index * extra:NextNumber(0.7, 1.2)
		local small = size * extra:NextNumber(0.1, 0.17)
		PartKit.block(
			parent,
			CF(position + around(angle, size * extra:NextNumber(0.78, 0.94), 0)) * A(extra:NextNumber(0.2, 0.7), angle * 3, extra:NextNumber(0.2, 0.7)),
			V3(small * 1.3, small, small),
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
	local quiet = PartKit.with(style, { Collide = false, Shadow = false })
	PartKit.block(parent, frame * CF(0, height * 0.42, 0), V3(height * 0.19, height * 0.96, deep), style)
	for _, side in { -1, 1 } do
		-- Its flanks reach into the slab, so no light falls between them
		PartKit.wedge(
			parent,
			frame * CF(side * height * 0.115, height * (if side > 0 then 0.39 else 0.33), 0) * A(0, -side * rad(90), 0),
			V3(deep * 0.9, height * (if side > 0 then 0.94 else 0.8), height * 0.09),
			PartKit.shade(style, 0.92)
		)
	end
	PartKit.corner(parent, frame * CF(0, height * 0.97, 0) * A(0, if extra:NextNumber() < 0.5 then 0 else rad(180), 0), V3(height * 0.19, height * 0.14, deep), PartKit.shade(style, 1.1))
	-- The black sun above a dark field of runes, carved or still alight
	local mark = glow or PartKit.shade(quiet, 1.4)
	local front = frame * CF(0, 0, -deep / 2)
	PartKit.block(parent, front * CF(0, height * 0.345, 0), V3(height * 0.125, height * 0.47, 0.1), PartKit.shade(quiet, 0.62))
	local face = front * CF(0, height * 0.71, 0) * A(rad(90), 0, 0)
	PartKit.cylinder(parent, face, height * 0.066, 0.12, mark)
	PartKit.cylinder(parent, face, height * 0.055, 0.18, PartKit.with(P.DarkVoid, { Collide = false, Shadow = false }))
	for index = 1, 4 do
		local slope = if glow then rng:NextNumber(-0.9, 0.9) else extra:NextNumber(-0.9, 0.9)
		PartKit.block(parent, front * CF(0, height * (0.58 - index * 0.092), 0) * A(0, 0, slope), V3(height * 0.07, height * 0.008 + 0.08, 0.2), mark)
		if index % 2 == 0 then
			PartKit.block(parent, front * CF(0, height * (0.58 - index * 0.092), 0) * A(0, 0, slope + 1.3), V3(height * 0.05, height * 0.008 + 0.08, 0.2), mark)
		end
	end
	-- Packing stones lean on its foot, moss grows between them
	for index = 1, 3 do
		local angle = index * 2.1 + extra:NextNumber(-0.4, 0.4)
		local small = height * extra:NextNumber(0.13, 0.2)
		local foot = position + around(angle, height * 0.17, -small * 0.3)
		PartKit.spike(parent, foot, foot + around(angle, -height * 0.07, small * 1.2), small, PartKit.shade(quiet, 0.8 + index * 0.06), angle)
	end
	for index = 1, 2 do
		local angle = index * 2.6 + extra:NextNumber(0, 1)
		local wide = height * extra:NextNumber(0.09, 0.14)
		PartKit.ellipsoid(parent, CF(position + around(angle, height * 0.14, height * 0.015)) * A(0, angle, 0), V3(wide, wide * 0.5, wide * 0.8), PartKit.with(P.LeafTeal, { Color = Color3.fromRGB(70, 104, 84), Collide = false, Shadow = false }))
	end
end

-- Cluster of crystals fanning out from one root. A vein of light runs up the tallest three.
function Nature.crystals(parent, position, scale, count, style, rng, light)
	local first
	-- Opaque on purpose: Glass hides everything transparent behind it
	local vein = PartKit.blend(PartKit.with(style, { Material = Enum.Material.Neon, Transparency = 0, Reflectance = 0, Collide = false, Shadow = false }), PartKit.style(Enum.Material.Neon, 255, 255, 255), 0.4)
	for index = 1, count do
		local angle = index / count * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local distance = if index == 1 then 0 else scale * rng:NextNumber(0.4, 0.95) * 0.74
		local lean = if index == 1 then 0.06 else rng:NextNumber(0.2, 0.62)
		local height = scale * (if index == 1 then rng:NextNumber(2.4, 3) else rng:NextNumber(1, 2.1))
		local frame = CF(position + V3(math.cos(angle) * distance, -scale * 0.2, math.sin(angle) * distance))
			* A(0, -angle, 0)
			* A(0, 0, -lean)
		local body = PartKit.crystal(parent, frame, height * (if index == 1 then 0.096 else 0.11), height, if index % 2 == 0 then PartKit.shade(style, 0.86) else style, if index <= 3 then vein else nil, index == 1)
		first = first or body
	end
	-- Short shards close the root between them
	local extra = own(position)
	for index = 1, 4 do
		local angle = index * 1.57 + extra:NextNumber(-0.5, 0.5)
		local small = scale * extra:NextNumber(0.5, 0.86)
		local foot = position + around(angle, scale * extra:NextNumber(0.3, 0.66), -scale * 0.2)
		PartKit.spike(parent, foot, foot + around(angle, small * 0.5, small), small * 0.5, PartKit.with(PartKit.shade(style, 0.8 + index * 0.06), { Collide = false, Shadow = false }), index)
	end
	if light and first then
		PartKit.light(first, style.Color, 1.8, scale * 7, false)
	end
	if first then
		-- It sings when it is struck, and the others answer (Controllers/Alive)
		first:AddTag("Chime")
	end
	return first
end

-- Giant mushroom: a bell with a thin rim, glowing gills under it, a torn skirt, its children.
function Nature.mushroom(region, position, height, rng, glow)
	local lean = A(rng:NextNumber(-0.14, 0.14), rng:NextNumber(0, 6), rng:NextNumber(-0.14, 0.14))
	local frame = CF(position) * lean
	-- Whoever falls on the cap is thrown back up (Controllers/Alive)
	local parent = PartKit.model(region, "Mushroom")
	parent.WorldPivot = frame
	parent.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	parent:SetAttribute("Height", height)
	parent:AddTag("Bounce")
	local extra = own(position)
	local flesh = PartKit.with(P.BarkPale, { Collide = false, Shadow = false })
	local light = glow or P.MushroomGlow
	local large = height > 7
	local function egg(y, wide, tall, style)
		return PartKit.ellipsoid(parent, frame * CF(0, y * height, 0), V3(wide, tall, wide) * height, style)
	end
	-- Widest at the ground, where its lower half disappears
	egg(0.02, 0.19, 1.6, PartKit.with(P.BarkPale, { Collide = height > 8 }))
	local skin = PartKit.vary(P.Mushroom, rng, 0.1)
	local quiet = PartKit.with(skin, { Shadow = false })
	-- One bell: a round crown, and from its widest line down a skirt of steep facets
	local cap = egg(0.8, 0.84, 0.4, PartKit.shade(skin, 1.06))
	local sides = if large then 10 else 8
	for index = 1, sides do
		local droop = extra:NextNumber(0, 0.014)
		PartKit.wedge(
			parent,
			frame * A(0, index * math.pi * 2 / sides, 0) * CF(0, height * (0.715 - droop / 2), -height * 0.42),
			V3(height * 0.87 * math.tan(math.pi / sides), height * (0.19 + droop), height * 0.1),
			PartKit.with(PartKit.shade(skin, 0.98 + (index % 2) * 0.05), { Collide = false, Shadow = false })
		)
	end
	-- Underside: a pale disc that shines through the slits of the skirt, gills fan out below it
	local under = PartKit.blend(flesh, light, 0.5)
	PartKit.cylinder(parent, frame * CF(0, height * 0.65, 0), height * 0.44, height * 0.05, PartKit.with(PartKit.shade(light, 0.7), { Collide = false, Shadow = false }))
	for index = 0, if large then 4 else 3 do
		PartKit.block(parent, frame * CF(0, height * 0.612, 0) * A(0, index * rad(if large then 36 else 45), 0), V3(height * 0.8, height * 0.05, height * 0.014), under)
	end
	if large then
		-- What is left of the veil it grew out of
		local collar = frame * CF(0, height * 0.48, 0) * A(0.14, 0, 0.1)
		local cloth = PartKit.shade(flesh, 1.2)
		PartKit.cylinder(parent, collar, height * 0.108, height * 0.022, cloth)
		for index = 1, 4 do
			local turn = collar * A(0, index * rad(90) + extra:NextNumber(-0.3, 0.3), 0)
			PartKit.spike(parent, (turn * CF(0, height * 0.01, -height * 0.07)).Position, (turn * CF(0, -height * extra:NextNumber(0.09, 0.15), -height * 0.13)).Position, height * 0.085, cloth)
		end
	end
	-- Pale spots lie flat on the cap
	local pale = PartKit.with(PartKit.shade(skin, 1.5), { Shadow = false })
	for index = 1, if large then 4 else 2 do
		local angle, rise = index * 2.4 + extra:NextNumber(-0.3, 0.3), rad(extra:NextNumber(12, 60))
		local out = V3(math.cos(angle) * math.cos(rise) * 0.418, math.sin(rise) * 0.198, math.sin(angle) * math.cos(rise) * 0.418) * height
		local normal = V3(out.X / 0.1764, out.Y / 0.04, out.Z / 0.1764).Unit
		local side = normal:Cross(V3(0.3, 0.1, 0.9)).Unit
		local size = height * extra:NextNumber(0.08, 0.16)
		PartKit.ellipsoid(parent, frame * CFrame.fromMatrix(V3(0, height * 0.8, 0) + out, side, normal), V3(size, height * 0.024, size), pale)
	end
	if height > 4.5 then
		-- Its children
		for index = 1, if large then 2 else 1 do
			local angle = 2.6 + index * 2.3 + extra:NextNumber(0, 1)
			local small = height * extra:NextNumber(0.24, 0.32) * (if index == 1 then 1.3 else 0.9)
			local foot = position + around(angle, height * extra:NextNumber(0.24, 0.32), -0.2)
			local tip = foot + around(angle, small * 0.24, small)
			local tilt = CF(tip) * A(math.sin(angle) * 0.2, 0, -math.cos(angle) * 0.2)
			PartKit.rod(region, foot, tip, small * 0.075, flesh)
			-- Half a dome with a flat underside
			PartKit.cylinder(region, tilt, small * 0.35, small * 0.2, quiet)
			PartKit.ellipsoid(region, tilt * CF(0, small * 0.1, 0), V3(small * 0.7, small * 0.4, small * 0.7), quiet)
			PartKit.cylinder(region, tilt * CF(0, -small * 0.11, 0), small * 0.31, small * 0.04, under)
		end
	end
	if height > 5 then
		PartKit.light(cap, light.Color, 1.2, height * 2.4, false)
	end
	return cap
end

-- Falling water from `top` to `bottom`, its width along `across`: strands at three depths,
-- bright threads in front, thin ones that leave it at the sides. Rocks hold the lip, foam
-- covers the foot unless the water falls into the open sky.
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
	local water = PartKit.with(P.Water, { Color = Color3.fromRGB(170, 210, 255) })
	-- One strand; `share` of the height, `cut` ends it in a point
	local function strand(x, forward, wide, share, clear, moving, cut)
		local long = height * share
		local style = PartKit.with(water, { Transparency = clear, Color = water.Color:Lerp(Color3.fromRGB(104, 158, 226), extra:NextNumber(0, 0.6)) })
		local sheet = PartKit.block(parent, frame * CF(x, (height - long) / 2, -forward), V3(wide, long, 0.5), style)
		sheet.Name = "WaterSheet"
		if moving then
			sheet:AddTag("WaterSheet")
		end
		if cut then
			PartKit.wedge(parent, frame * CF(x, height / 2 - long - wide, -forward) * A(0, rad(if x > 0 then 90 else -90), rad(180)), V3(0.5, wide * 2, wide), style)
		end
	end
	local shift = { rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1) }
	local count = math.clamp(math.floor(width / 3.2), 5, 8)
	for index = 1, count do
		local x = ((index - 0.5) / count - 0.5) * width * 0.94
		local depth = index * 2 % 3
		strand(x + shift[depth + 1] * 0.3, depth * 1.1, width / count * extra:NextNumber(1.24, 1.5), if open then extra:NextNumber(0.72, 0.98) else 1, 0.36 + depth * 0.08, true, open)
	end
	-- Threads of light where it falls fastest
	local bright = PartKit.style(Enum.Material.SmoothPlastic, 236, 246, 255, { Transparency = 0.2, Collide = false, Shadow = false })
	for index = 1, 5 do
		local long = height * extra:NextNumber(0.3, 0.7)
		local x = ((index - 0.5) / 5 - 0.5 + extra:NextNumber(-0.06, 0.06)) * width * 0.86
		PartKit.block(parent, frame * CF(x, (height - long) * extra:NextNumber(-0.3, 0.46), -2.9), V3(math.clamp(width * 0.014, 0.16, 0.5), long, 0.2), bright)
	end
	for _, side in { -1, 1 } do
		for index = 0, 1 do
			strand(side * width * (0.5 + index * 0.07), extra:NextNumber(-0.4, 0.7), width * extra:NextNumber(0.03, 0.055), extra:NextNumber(0.34, 0.8), 0.4, false, true)
		end
	end
	-- The lip: water bends over it and disappears between rocks of one kind
	PartKit.block(parent, frame * CF(0, height / 2 + 0.05, 1.4) * A(rad(-14), 0, 0), V3(width * 0.94, 0.5, 3.4), PartKit.with(water, { Transparency = 0.4 }))
	local stone = if open then P.RockSky else P.RockMoss
	local wide = math.clamp(width * 0.2, 2.6, 7)
	for _, side in { -1, 1 } do
		Nature.rock(parent, (frame * CF(side * width * 0.57, height / 2 - 0.6, 0.4)).Position, wide, extra, stone)
	end
	local teeth = if width > 16 then 3 else 2
	for index = 1, teeth do
		local x = ((index - 0.5) / teeth - 0.5) * width * 0.9 + extra:NextNumber(-0.04, 0.04) * width
		local w, tall = wide * extra:NextNumber(0.5, 0.74), wide * extra:NextNumber(0.5, 0.7)
		PartKit.boulder(
			parent,
			frame * CF(x, height / 2 - tall * 0.66, 0.2) * A(0, extra:NextNumber(-0.3, 0.3), extra:NextNumber(-0.12, 0.12)),
			V3(w, tall, 5.4),
			V3(0.24, 0.16, 0.2),
			PartKit.with(PartKit.shade(stone, 1.1), { Collide = false }),
			PartKit.with(PartKit.shade(stone, 0.92), { Collide = false })
		)
	end
	if not open then
		-- A heap of foam, wider than the fall
		for index = 1, 8 do
			local x = ((index - 0.5) / 8 - 0.5) * width * 1.4
			local near = 1 - math.abs(x) / width
			local size = width * extra:NextNumber(0.3, 0.42) * (0.5 + near * 0.6)
			PartKit.ellipsoid(
				parent,
				frame * CF(x, -height / 2 + size * 0.05, -extra:NextNumber(0.4, 3.4) - size * 0.1) * A(0, extra:NextNumber(0, 3), 0),
				V3(size, math.clamp(size * 0.6, 1.4, 9) * (0.5 + near * 0.7), size * 0.8),
				PartKit.style(Enum.Material.SmoothPlastic, 222, 236, 250, { Transparency = 0.24, Collide = false, Shadow = false })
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
	local points = { start }
	for index = 1, 8 do
		local t = index / 8
		-- A root never runs straight: it swings a little to both sides
		local swing = math.sin(t * 6.3 + start.X) * radius * 0.5 * math.sin(t * math.pi)
		table.insert(points, start:Lerp(finish, t) + V3(0, math.sin(t * math.pi) * arch, 0) + across * swing)
	end
	local spots, widths = PartKit.bough(parent, points, radius * 1.08, radius * 0.42, 10, style)
	-- Side roots: two slim spindles each, their points in the ground
	for index, at in { 6, 8 } do
		local side = across * (if index % 2 == 0 then 1 else -1)
		local from, thick = spots[at], widths[at]
		local foot = from + side * radius * extra:NextNumber(2, 3) + (finish - start).Unit * radius * 1.8
		foot = V3(foot.X, math.min(start.Y, finish.Y) + 1, foot.Z)
		local knee = from:Lerp(foot, 0.45) + side * radius * 0.6 + V3(0, radius * 0.24, 0)
		PartKit.taper(parent, from, knee + (knee - from) * 0.4, thick * 0.3, twig, 0.3)
		PartKit.taper(parent, from:Lerp(knee, 0.8), foot, thick * 0.24, twig, 0.3)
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
