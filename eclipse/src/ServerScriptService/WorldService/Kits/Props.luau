--!nonstrict
--[[
	Props: gameplay objects the player interacts with. Each builder returns the model and
	the part that carries the prompt. Visual states (opened chest, lit waystone) are driven
	by attributes, so clients animate them without extra remotes.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Props = {}

function Props.prompt(part, action, object, options)
	options = options or {}
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object or ""
	prompt.HoldDuration = options.Hold or 0
	prompt.MaxActivationDistance = options.Distance or 11
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = part
	return prompt
end

-- Glowing parts named "Shine" change colour with the object they belong to (Scenery).
local function shine(style)
	return PartKit.with(style, { Collide = false, Shadow = false, Material = Enum.Material.Neon })
end

-- Waystone: a needle of two dark halves with a line of light between them inside six carved
-- stones, and around its upper half a slowly turning ring with the rays of the dark sun.
function Props.waystone(parent, definition)
	local model = PartKit.model(parent, "Waystone_" .. definition.Id)
	local base = definition.Position
	local pale, gold = PartKit.with(PartKit.shade(P.ShrineStone, 1.14), { Collide = false }), PartKit.with(P.Gold, { Collide = false })
	local glow = shine(P.WindowMoon)
	PartKit.cylinder(model, CF(base + V3(0, 0.4, 0)), 5.4, 0.9, P.ShrineStone)
	PartKit.cylinder(model, CF(base + V3(0, 1, 0)), 4.2, 0.7, P.KeepDark)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local stone = CF(base + V3(math.cos(angle) * 4.6, 1.5, math.sin(angle) * 4.6)) * A(0, -angle, rad(-10))
		local tall = if index % 2 == 0 then 2.9 else 2.1
		PartKit.block(model, stone * CF(0, tall / 2 - 1.1, 0), V3(0.8, tall, 1.6), P.ShrineStone)
		PartKit.wedge(model, stone * CF(0, tall - 0.75, 0) * A(0, rad(90), 0), V3(1.6, 0.7, 0.8), pale)
		PartKit.block(model, stone * CF(-0.42, tall / 2 - 0.9, 0), V3(0.1, tall * 0.56, 0.24), glow).Name = "Shine"
	end
	local bevel = PartKit.shade(P.MarbleDark, 1.3)
	for _, side in { -1, 1 } do
		-- Each half: a broad foot, a blade whose back leans inwards, a point close to the axis
		PartKit.block(model, CF(base + V3(side * 0.81, 2.6, 0)), V3(1.34, 3.2, 2.7), P.MarbleDark)
		PartKit.block(model, CF(base + V3(side * 0.45, 5, 0)), V3(0.62, 8, 2), P.MarbleDark)
		PartKit.wedge(model, CF(base + V3(side * 1.09, 5, 0)) * A(0, side * rad(-90), 0), V3(2, 8, 0.66), bevel)
		for _, z in { -1, 1 } do
			local across = (side > 0) == (z > 0)
			PartKit.corner(
				model,
				CF(base + V3(side * 0.45, 11.95, z * 0.5)) * A(0, if side > 0 then rad(if z > 0 then 90 else 180) else rad(if z > 0 then 0 else -90), 0),
				if across then V3(1, 5.9, 0.62) else V3(0.62, 5.9, 1),
				if z > 0 then P.MarbleDark else bevel
			)
		end
	end
	for _, band in { V3(3.2, 0.34, 2.94), V3(1.96, 0.3, 2.24) } do
		PartKit.block(model, CF(base + V3(0, if band.X > 3 then 3.7 else 8.1, 0)), band, gold)
	end
	-- A line of light from the base to the tip
	local core = PartKit.block(model, CF(base + V3(0, 5, 0)), V3(0.34, 8, 1.74), PartKit.with(P.WindowMoon, { Transparency = 0.1 }))
	core.Name = "Core"
	for _, z in { -1, 1 } do
		PartKit.wedge(model, CF(base + V3(0, 11.8, z * 0.435)) * A(0, if z < 0 then 0 else math.pi, 0), V3(0.34, 5.6, 0.87), glow).Name = "Shine"
	end
	local light = PartKit.light(core, P.WindowMoon.Color, 1.8, 30, false)
	light.Name = "WaystoneLight"
	Particles.world(core, "Sparkle", { Color = Particles.colors(Color3.fromRGB(170, 184, 255)), Rate = 4 })
	-- The ring leans just enough to pass before the blade below and behind the tip above
	local crown = PartKit.model(model, "Crown")
	local middle = CF(base + V3(0, 10.8, 0)) * A(rad(24), 0, 0)
	PartKit.ring(crown, middle, 3.4, 0.24, 0.24, glow, 16)
	for index = 1, 8 do
		local angle = index * rad(45)
		local out = V3(math.sin(angle), math.cos(angle), 0)
		PartKit.spike(crown, middle * (out * 3.4), middle * (out * (if index % 2 == 0 then 4.4 else 4.1)), 0.42, glow)
	end
	for _, part in crown:GetChildren() do
		part.Name = "Shine"
	end
	crown.WorldPivot = CF(middle.Position)
	crown:SetAttribute("SpinSpeed", 16)
	crown:AddTag("Spinner")
	local root = PartKit.block(model, CF(base + V3(0, 3, 0)), V3(5, 6, 5), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Root"
	model.PrimaryPart = root
	model:SetAttribute("Kind", "Waystone")
	model:SetAttribute("Id", definition.Id)
	model:SetAttribute("DisplayName", definition.Name)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Waystone")
	Props.prompt(root, "Attune", definition.Name, { Distance = 13 })
	return model, root
end

-- Body and bands, the colour of the emblem on the lock, rays around it, light from within
local CHEST_STYLES = {
	Wooden = { Body = "Planks", Trim = "Rust", Seal = "Iron", Rays = 0, Glow = Color3.fromRGB(255, 214, 150) },
	Iron = { Body = "KeepDark", Trim = "Iron", Seal = "KeepTrim", Rays = 0, Glow = Color3.fromRGB(130, 190, 255) },
	Royal = { Body = "BannerCrimson", Trim = "Gold", Seal = "GoldBright", Rays = 8, Glow = Color3.fromRGB(255, 196, 96) },
	Eclipse = { Body = "MarbleDark", Trim = "VoidTrim", Seal = "VoidGlow", Rays = 8, Line = "VoidGlow", Glow = Color3.fromRGB(214, 110, 255) },
}

-- Chest facing -Z. The lid is its own model so the client can swing it open.
function Props.chest(parent, frame, tier, id)
	local look = CHEST_STYLES[tier]
	local body, trim = PartKit.with(P[look.Body], { Collide = true }), PartKit.with(P[look.Trim], { Collide = false })
	local seal, void = PartKit.with(P[look.Seal], { Collide = false }), PartKit.with(P.DarkVoid, { Collide = false })
	local seam = PartKit.with(PartKit.shade(body, 0.6), { Collide = false, Shadow = false })
	local line = if look.Line then PartKit.with(P[look.Line], {}) else nil
	local model = PartKit.model(parent, "Chest_" .. id)
	PartKit.block(model, frame * CF(0, 1.25, 0), V3(4.2, 1.7, 2.8), body)
	PartKit.block(model, frame * CF(0, 2.08, 0), V3(3.8, 0.08, 2.4), void)
	PartKit.block(model, frame * CF(0, 0.45, 0), V3(4.5, 0.36, 3.1), trim)
	PartKit.block(model, frame * CF(0, 1.3, -1.42), V3(4, 0.1, 0.08), seam)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			PartKit.wedge(model, frame * CF(x * 1.94, 0.2, z * 1.24) * A(0, if z > 0 then 0 else rad(180), 0), V3(0.7, 0.5, 0.8), trim)
			PartKit.block(model, frame * CF(x * 2, 1.25, z * 1.3), V3(0.4, 1.7, 0.4), trim)
		end
		PartKit.block(model, frame * CF(x * 1.12, 1.25, 0), V3(0.42, 1.74, 2.94), trim)
		-- Handle
		PartKit.block(model, frame * CF(x * 2.24, 1.42, 0), V3(0.16, 0.18, 1.1), trim)
		if line then
			PartKit.block(model, frame * CF(x * 1.12, 1.25, -1.49), V3(0.1, 1.4, 0.06), line)
		end
	end
	-- Lock plate in the shape of a shield, lighter than the bands; plain chests show a keyhole
	local plate = PartKit.shade(trim, if look.Rays > 0 then 1 else 1.4)
	PartKit.block(model, frame * CF(0, 1.5, -1.45), V3(0.96, 0.9, 0.2), plate)
	PartKit.corner(model, frame * CF(-0.24, 0.86, -1.45) * A(0, 0, rad(180)), V3(0.48, 0.4, 0.2), plate)
	PartKit.corner(model, frame * CF(0.24, 0.86, -1.45) * A(rad(180), 0, 0), V3(0.48, 0.4, 0.2), plate)
	if look.Rays == 0 then
		PartKit.cylinder(model, frame * CF(0, 1.5, -1.53) * A(rad(90), 0, 0), 0.14, 0.08, void)
		PartKit.block(model, frame * CF(0, 1.3, -1.53), V3(0.12, 0.32, 0.08), void)
	end

	local lid = PartKit.model(model, "Lid")
	for index = 0, 4 do
		local angle = rad(-72 + index * 36)
		PartKit.block(lid, frame * CF(0, 2.1, 0) * A(angle, 0, 0) * CF(0, 1.15, 0), V3(4.1, 0.3, 0.95), if index % 2 == 0 then body else PartKit.shade(body, 0.88))
	end
	for _, x in { -1, 1 } do
		for index = 0, 4 do
			local angle = rad(-72 + index * 36)
			PartKit.block(lid, frame * CF(x * 1.12, 2.1, 0) * A(angle, 0, 0) * CF(0, 1.25, 0), V3(0.45, 0.3, 1), trim)
			if line and index < 4 then
				PartKit.block(lid, frame * CF(x * 1.12, 2.1, 0) * A(angle, 0, 0) * CF(0, 1.42, 0), V3(0.1, 0.06, 0.9), line)
			end
		end
		-- Ends: boards behind a rim that follows the curve
		PartKit.cylinder(lid, frame * CF(x * 1.95, 2.12, 0) * A(0, 0, rad(90)), 1.34, 0.24, trim)
		PartKit.cylinder(lid, frame * CF(x * 1.975, 2.12, 0) * A(0, 0, rad(90)), 1.1, 0.24, PartKit.shade(body, 0.94))
	end
	-- The hasp, and on the chests of kings and of the Eclipse the dark sun with its corona
	if look.Rays > 0 then
		PartKit.block(lid, frame * CF(0, 2.24, -1.5), V3(0.8, 0.9, 0.24), trim)
		PartKit.eclipse(lid, frame * CF(0, 2.02, -1.66), 0.44, seal, void, look.Rays)
	else
		PartKit.block(lid, frame * CF(0, 2.28, -1.5), V3(0.44, 0.86, 0.26), plate)
		PartKit.block(lid, frame * CF(0, 1.94, -1.6), V3(0.6, 0.18, 0.16), trim)
	end
	lid.WorldPivot = frame * CF(0, 2.1, 1.35)
	local root = PartKit.block(model, frame * CF(0, 1.6, 0), V3(4.6, 3.2, 3.2), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Root"
	model.PrimaryPart = root
	Particles.world(root, "Sparkle", { Color = Particles.colors(ColorConfig.Guide), Rate = 3 })
	local light = PartKit.light(root, look.Glow, 0.9, 12, false)
	light.Name = "ChestLight"
	model:SetAttribute("Kind", "Chest")
	model:SetAttribute("Id", id)
	model:SetAttribute("Tier", tier)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Chest")
	Props.prompt(root, "Open", "", { Hold = 0.35 })
	return model, root
end

-- Echo Fragment: a memory (collectible lore) that looks like a tiny eclipse, a dark disc in
-- a thin ring with four splinters around it. "Heart" is a model the client sways and turns.
function Props.echo(parent, position, id)
	local model = PartKit.model(parent, "Echo_" .. id)
	local tone = Color3.fromRGB(190, 172, 255)
	local glow = shine(PartKit.with(P.WindowMoon, { Color = tone }))
	local heart = PartKit.model(model, "Heart")
	local middle = CF(position + V3(0, 3, 0))
	local core = PartKit.ellipsoid(heart, middle, V3(1.3, 1.3, 0.56), PartKit.with(P.DarkVoid, { Collide = false }))
	core.Name = "Core"
	PartKit.ring(heart, middle, 0.77, 0.09, 0.12, glow, 16)
	for index = 1, 8 do
		local angle = index * rad(45)
		local out = V3(math.sin(angle), math.cos(angle), 0)
		if index % 2 == 0 then
			PartKit.spike(heart, middle * (out * 0.78), middle * (out * 1.02), 0.13, glow)
		else
			-- Slim crystals with two points
			PartKit.spike(heart, middle * (out * 1.5), middle * (out * 1.86), 0.19, glow)
			PartKit.spike(heart, middle * (out * 1.5), middle * (out * 1.14), 0.19, glow)
		end
	end
	heart.WorldPivot = middle
	local root = PartKit.block(model, CF(position + V3(0, 2.6, 0)), V3(4, 5, 4), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Root"
	model.PrimaryPart = root
	Particles.world(core, "Halo", { Color = Particles.colors(tone), Size = Particles.curve({ { 0, 2 }, { 0.5, 3 }, { 1, 2 } }) })
	PartKit.light(core, tone, 1.3, 16, false)
	model:SetAttribute("Kind", "Echo")
	model:SetAttribute("Id", id)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Echo")
	Props.prompt(root, "Remember", "Echo Fragment")
	return model, root
end

-- Rising column of light and air.
function Props.updraft(parent, definition)
	local model = PartKit.model(parent, "Updraft_" .. definition.Id)
	local height = definition.Top - definition.Position.Y
	local base = PartKit.cylinder(
		model,
		CF(definition.Position + V3(0, 0.4, 0)),
		definition.Radius * 0.7,
		0.3,
		PartKit.with(P.WindowMoon, { Transparency = 0.75, Color = Color3.fromRGB(170, 214, 255) })
	)
	base.Name = "Base"
	-- Ring of worn stones, four of them cut like vanes that the wind has polished
	for index = 0, 11 do
		local turn = CF(definition.Position) * A(0, index / 12 * math.pi * 2 + 0.2, 0) * CF(0, 0, definition.Radius * 0.8)
		if index % 3 == 0 then
			PartKit.wedge(model, turn * CF(0, 1, 0.3) * A(0, 0.5, rad(8)), V3(0.5, 2.6, definition.Radius * 0.26), PartKit.with(PartKit.shade(P.ShrineStone, 1.2), { Collide = false }))
			PartKit.block(model, turn * CF(0, 0.5, -0.5) * A(0, 0.5, 0), V3(0.2, 0.3, definition.Radius * 0.2), PartKit.with(P.WindowMoon, { Color = Color3.fromRGB(170, 214, 255) }))
		else
			PartKit.block(model, turn * CF(0, 0.2, 0) * A(0, 0, 0.03 * (index % 3 - 1)), V3(definition.Radius * 0.38, 0.6, definition.Radius * 0.13), PartKit.with(P.ShrineStone, { Collide = false }))
		end
	end
	for index = 0, 3 do
		local angle = index * rad(90)
		local offset = V3(math.cos(angle), 0, math.sin(angle)) * definition.Radius * 0.6
		local a = PartKit.attachment(base)
		a.WorldPosition = definition.Position + offset
		local b = PartKit.attachment(base)
		b.WorldPosition = definition.Position + offset * 1.2 + V3(0, math.min(height, 260), 0)
		local beam = Instance.new("Beam")
		beam.Texture = Particles.Textures.Smoke
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = 60
		beam.TextureSpeed = 0.7
		beam.Width0 = definition.Radius * 0.9
		beam.Width1 = definition.Radius * 1.4
		beam.Color = ColorSequence.new(Color3.fromRGB(176, 214, 255))
		beam.Transparency = Particles.curve({ { 0, 1 }, { 0.12, 0.78 }, { 0.7, 0.88 }, { 1, 1 } })
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.Parent = base
	end
	Particles.world(base, "Updraft", { Shape = Enum.ParticleEmitterShape.Cylinder })
	model:SetAttribute("Kind", "Updraft")
	model:SetAttribute("Radius", definition.Radius)
	model:SetAttribute("Bottom", definition.Position.Y)
	model:SetAttribute("Top", definition.Top)
	model:SetAttribute("Center", definition.Position)
	model:AddTag("Updraft")
	base:SetAttribute("Ambient", "Wind")
	base:AddTag("AmbientSound")
	return model
end

-- Puzzle flame, lit by players during the "Four Lanterns" and shrine quests.
function Props.flamePedestal(parent, position, id, color, label)
	local model = PartKit.model(parent, "Flame_" .. id)
	local B = PartKit.carver(model, CF(position), 1, P.ShrineStone)
	local gold, dark = PartKit.with(P.Gold, { Collide = false }), PartKit.with(P.DarkVoid, { Collide = false })
	B.block({ 0, 0.4, 0 }, { 4.4, 0.8, 4.4 }, P.ShrineStone)
	B.block({ 0, 1, 0 }, { 3, 0.5, 3 }, P.ShrineMoss, { 0, 45, 0 })
	B.drum({ 0, 2.5, 0 }, 0.8, 3, P.ShrineMoss)
	for index = 0, 3 do
		local angle = rad(index * 90)
		B.taper({ math.cos(angle) * 1.2, 1, math.sin(angle) * 1.2 }, { math.cos(angle) * 0.84, 3.6, math.sin(angle) * 0.84 }, 0.28, nil, 0.1)
		B.eclipse({ math.sin(angle) * 2.22, 0.42, -math.cos(angle) * 2.22 }, 0.3, gold, dark, { 0, -index * 90, 0 })
	end
	B.egg({ 0, 3.86, 0 }, { 3.5, 1.3, 3.5 })
	B.drum({ 0, 4.3, 0 }, 1.84, 0.44, P.ShrineStone)
	-- Golden rim around a hollow with cold coals in it
	B.ring({ 0, 4.62, 0 }, 1.84, 0.2, 0.34, gold, { 90, 0, 0 }, 14)
	B.corona(4.7, 1.84, 8, 0.9, gold)
	local coals = PartKit.cylinder(model, CF(position + V3(0, 4.5, 0)), 1.76, 0.12, PartKit.with(P.Magma, { Color = Color3.fromRGB(44, 40, 54) }))
	local ash = PartKit.style(Enum.Material.Slate, 74, 70, 82, { Collide = false, Shadow = false })
	for index = 0, 6 do
		local angle, out = index * 1.05, if index == 6 then 0 else 1.02
		B.egg({ math.cos(angle) * out, 4.62 + (index % 2) * 0.05, math.sin(angle) * out }, { 0.84, 0.5, 0.66 }, PartKit.shade(ash, 0.74 + (index % 3) * 0.2), { 0, index * 70, index * 9 - 24 })
	end
	coals.Name = "Coals"
	local fire = Particles.world(coals, "Fire", { Enabled = false, Color = Particles.colors(Color3.new(1, 1, 1), color, color:Lerp(Color3.new(0, 0, 0), 0.6)) })
	fire.Name = "Flame"
	local light = PartKit.light(coals, color, 2.4, 34, false)
	light.Enabled = false
	light.Name = "FlameLight"
	local root = PartKit.block(model, CF(position + V3(0, 3, 0)), V3(5, 6, 5), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Root"
	model.PrimaryPart = root
	model:SetAttribute("Kind", "Flame")
	model:SetAttribute("Id", id)
	model:SetAttribute("Color", color)
	model:AddTag("FlamePedestal")
	Props.prompt(root, "Kindle", label or "Cold Brazier", { Hold = 0.6 })
	return model, root
end

-- Simple examine / use spot for quests: a small glint in the world.
function Props.inspectable(parent, position, id, action, label, color)
	local root = PartKit.block(parent, CF(position + V3(0, 1.6, 0)), V3(3, 3, 3), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Inspect_" .. id
	Particles.world(root, "Sparkle", { Color = Particles.colors(color or Color3.fromRGB(255, 226, 160)), Rate = 6 })
	root:SetAttribute("Kind", "Inspect")
	root:SetAttribute("Id", id)
	root:AddTag("Inspectable")
	Props.prompt(root, action, label)
	return root
end

return Props
