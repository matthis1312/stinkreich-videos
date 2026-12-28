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

-- Leafless tree with crooked limbs.
function Nature.deadTree(parent, position, height, rng, style)
	style = style or P.BarkDead
	local lean = V3(rng:NextNumber(-0.16, 0.16), 1, rng:NextNumber(-0.16, 0.16)).Unit
	local cursor = position - V3(0, 1.5, 0)
	local radius = height * 0.055
	local segments = 4
	for index = 1, segments do
		local length = height * 0.62 / segments
		local target = cursor + (lean + V3(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2))).Unit * length
		PartKit.rod(parent, cursor, target + (target - cursor).Unit * 0.3, radius, if index <= 2 then style else PartKit.with(style, { Collide = false }))
		if index >= 2 then
			for _ = 1, 2 do
				local angle = rng:NextNumber(0, math.pi * 2)
				local reach = height * rng:NextNumber(0.16, 0.3)
				local elbow = target + V3(math.cos(angle) * reach, reach * rng:NextNumber(0.3, 0.8), math.sin(angle) * reach)
				local tip = elbow + V3(math.cos(angle + 0.5) * reach * 0.5, reach * 0.7, math.sin(angle + 0.5) * reach * 0.5)
				PartKit.rod(parent, target, elbow, radius * 0.45, PartKit.with(style, { Collide = false }))
				PartKit.rod(parent, elbow, tip, radius * 0.24, PartKit.with(style, { Collide = false, Shadow = false }))
			end
		end
		cursor = target
		radius *= 0.78
	end
end

-- Conifer from crossed roof-shaped layers: 4 wedges per layer.
function Nature.pine(parent, position, height, rng, style)
	style = PartKit.vary(style or P.Pine, rng, 0.14)
	PartKit.cylinder(parent, CF(position + V3(0, height * 0.2, 0)), height * 0.032, height * 0.5, P.BarkDead)
	local layers = 3
	local turn = rng:NextNumber(0, math.pi)
	for layer = 1, layers do
		local t = (layer - 1) / layers
		local width = height * 0.42 * (1 - t * 0.72)
		local h = height * 0.42 * (1 - t * 0.28)
		local y = height * (0.16 + t * 0.62)
		for cross = 0, 1 do
			local frame = CF(position + V3(0, y + h / 2, 0)) * A(0, turn + layer * 0.5 + cross * rad(90), 0)
			for _, side in { -1, 1 } do
				PartKit.wedge(parent, frame * CF(0, 0, side * width / 4) * A(0, if side > 0 then rad(180) else 0, 0), V3(width * 0.52, h, width / 2), style)
			end
		end
	end
end

-- Broad tree with cloud-like canopy.
function Nature.broadTree(parent, position, height, rng, leaf, bark)
	leaf = leaf or P.LeafTeal
	bark = bark or P.Bark
	local crown = position + V3(rng:NextNumber(-1, 1) * height * 0.05, height * 0.62, rng:NextNumber(-1, 1) * height * 0.05)
	PartKit.rod(parent, position - V3(0, 1.5, 0), crown, height * 0.045, bark)
	local lobes = 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local reach = height * rng:NextNumber(0.16, 0.26)
		local center = crown + V3(math.cos(angle) * reach, height * rng:NextNumber(-0.02, 0.12), math.sin(angle) * reach)
		PartKit.rod(parent, crown - V3(0, height * 0.12, 0), center, height * 0.018, PartKit.with(bark, { Collide = false }))
		local size = height * rng:NextNumber(0.3, 0.42)
		PartKit.ellipsoid(parent, CF(center) * A(0, angle, rng:NextNumber(-0.15, 0.15)), V3(size, size * 0.62, size), PartKit.vary(leaf, rng, 0.12))
	end
	local size = height * 0.46
	PartKit.ellipsoid(parent, CF(crown + V3(0, height * 0.16, 0)), V3(size, size * 0.7, size), PartKit.vary(leaf, rng, 0.1))
end

-- Slender luminous tree of the Celestial Forest.
function Nature.glowTree(parent, position, height, rng, options)
	options = options or {}
	local leaf = options.Leaf or P.LeafTeal
	local glow = options.Glow or P.LeafGlow
	local bark = P.BarkPale
	local radius = height * 0.03
	local cursor = position - V3(0, 2, 0)
	local drift = V3(rng:NextNumber(-0.14, 0.14), 1, rng:NextNumber(-0.14, 0.14)).Unit
	for index = 1, 3 do
		local target = cursor + (drift + V3(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08))).Unit * height * 0.25
		PartKit.rod(parent, cursor, target, radius, bark)
		cursor = target
		radius *= 0.82
	end
	for index = 1, if options.Simple then 0 else 4 do
		local angle = index / 4 * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		PartKit.rod(
			parent,
			position + V3(math.cos(angle) * height * 0.09, -0.6, math.sin(angle) * height * 0.09),
			position + V3(0, height * 0.1, 0),
			height * 0.012,
			PartKit.with(bark, { Collide = false })
		)
	end
	local lobes = if options.Simple then 3 else 5
	for index = 1, lobes do
		local angle = index / lobes * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local reach = height * rng:NextNumber(0.12, 0.27)
		local center = cursor + V3(math.cos(angle) * reach, height * rng:NextNumber(-0.06, 0.14), math.sin(angle) * reach)
		PartKit.rod(parent, cursor - V3(0, height * 0.1, 0), center, height * 0.011, PartKit.with(bark, { Collide = false }))
		local size = height * rng:NextNumber(0.24, 0.38)
		PartKit.ellipsoid(parent, CF(center) * A(rng:NextNumber(-0.2, 0.2), angle, 0), V3(size, size * 0.5, size), PartKit.vary(leaf, rng, 0.14))
		-- Hanging lights
		if index <= (options.Lights or 3) then
			local hang = center - V3(rng:NextNumber(-2, 2), size * 0.25 + rng:NextNumber(2, 6), rng:NextNumber(-2, 2))
			PartKit.ball(parent, hang, height * 0.011 + 0.2, glow)
		end
	end
	PartKit.ellipsoid(parent, CF(cursor + V3(0, height * 0.12, 0)), V3(height * 0.36, height * 0.2, height * 0.36), leaf)
	if options.Light then
		local bulb = PartKit.ball(parent, cursor - V3(0, height * 0.12, 0), 0.7, glow)
		PartKit.light(bulb, glow.Color, 1.5, height * 0.9, false)
		Particles.world(bulb, "Motes", { Color = Particles.colors(glow.Color), Rate = 4 })
	end
end

function Nature.rock(parent, position, size, rng, style)
	style = PartKit.vary(style or P.Rock, rng, 0.12)
	PartKit.block(
		parent,
		CF(position + V3(0, size * 0.18, 0)) * A(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)),
		V3(size, size * rng:NextNumber(0.6, 1), size * rng:NextNumber(0.7, 1.2)),
		style
	)
	PartKit.wedge(
		parent,
		CF(position + V3(rng:NextNumber(-0.4, 0.4) * size, size * 0.1, rng:NextNumber(-0.4, 0.4) * size))
			* A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
		V3(size * 0.8, size * 0.8, size * 1.1),
		style
	)
end

-- Tall leaning standing stone.
function Nature.monolith(parent, position, height, rng, style, glow)
	style = style or P.ShrineMoss
	local frame = CF(position) * A(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 6), rng:NextNumber(-0.1, 0.1))
	PartKit.block(parent, frame * CF(0, height * 0.42, 0), V3(height * 0.26, height * 0.96, height * 0.16), style)
	PartKit.wedge(parent, frame * CF(0, height * 0.96, 0) * A(0, rad(90), 0), V3(height * 0.16, height * 0.16, height * 0.26), style)
	if glow then
		for index = 1, 4 do
			PartKit.block(
				parent,
				frame * CF(0, height * (0.18 + index * 0.15), -height * 0.082) * A(0, 0, rng:NextNumber(-0.9, 0.9)),
				V3(height * 0.1, height * 0.014 + 0.12, 0.12),
				glow
			)
		end
	end
end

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
		local body = PartKit.crystal(parent, frame, height * 0.15, height, style)
		first = first or body
	end
	if light and first then
		PartKit.light(first, style.Color, 1.8, scale * 7, false)
	end
	return first
end

function Nature.mushroom(parent, position, height, rng, glow)
	local lean = A(rng:NextNumber(-0.14, 0.14), rng:NextNumber(0, 6), rng:NextNumber(-0.14, 0.14))
	local frame = CF(position) * lean
	PartKit.cylinder(parent, frame * CF(0, height * 0.4, 0), height * 0.08, height * 0.9, PartKit.with(P.BarkPale, { Collide = height > 8 }))
	local cap = PartKit.ellipsoid(parent, frame * CF(0, height * 0.86, 0), V3(height * 0.8, height * 0.4, height * 0.8), PartKit.vary(P.Mushroom, rng, 0.1))
	PartKit.cylinder(parent, frame * CF(0, height * 0.8, 0), height * 0.3, height * 0.05, glow or P.MushroomGlow)
	if height > 5 then
		PartKit.light(cap, (glow or P.MushroomGlow).Color, 1.2, height * 2.4, false)
	end
	return cap
end

-- Vertical water sheet from `top` to `bottom` with spray. Width runs along `across`.
function Nature.waterfall(parent, top, bottom, width, across, rng)
	local height = top.Y - bottom.Y
	local middle = (top + bottom) / 2
	local frame = CFrame.fromMatrix(middle, across.Unit, Vector3.yAxis)
	for index = 1, 3 do
		local sheet = PartKit.block(
			parent,
			frame * CF(rng:NextNumber(-1, 1), 0, (index - 2) * 0.7),
			V3(width * (1.05 - index * 0.14), height, 0.5),
			PartKit.with(P.Water, { Transparency = 0.42 + index * 0.1, Material = Enum.Material.Glass, Color = Color3.fromRGB(186, 220, 255) })
		)
		sheet.Name = "WaterSheet"
		sheet:AddTag("WaterSheet")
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

-- Exposed root arching out of the ground.
function Nature.root(parent, start, finish, arch, radius, style)
	local previous = start
	for index = 1, 6 do
		local t = index / 6
		local point = start:Lerp(finish, t) + V3(0, math.sin(t * math.pi) * arch, 0)
		PartKit.rod(parent, previous, point + (point - previous).Unit * radius * 0.5, radius * (1 - t * 0.55), style)
		previous = point
	end
end

function Nature.stump(parent, position, rng)
	PartKit.cylinder(parent, CF(position + V3(0, 1, 0)), rng:NextNumber(1, 1.8), rng:NextNumber(2, 3.2), P.Bark)
end

return Nature
