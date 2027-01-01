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

-- Waystone: a split moonstone needle with a rotating halo.
function Props.waystone(parent, definition)
	local model = PartKit.model(parent, "Waystone_" .. definition.Id)
	local base = definition.Position
	PartKit.cylinder(model, CF(base + V3(0, 0.4, 0)), 5.4, 0.9, P.ShrineStone)
	PartKit.cylinder(model, CF(base + V3(0, 1, 0)), 4.2, 0.7, P.KeepDark)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		PartKit.block(
			model,
			CF(base + V3(math.cos(angle) * 4.6, 1.3, math.sin(angle) * 4.6)) * A(0, -angle, rad(-14)),
			V3(0.8, 2, 1.6),
			P.ShrineStone
		)
	end
	for _, side in { -1, 1 } do
		local frame = CF(base + V3(side * 0.62, 6.4, 0)) * A(0, 0, side * rad(-3))
		PartKit.block(model, frame, V3(1, 10.4, 2), P.MarbleDark)
		PartKit.wedge(model, frame * CF(0, 6.2, 0) * A(0, side * rad(-90), 0), V3(2, 2, 1), P.MarbleDark)
	end
	local core = PartKit.block(model, CF(base + V3(0, 6.6, 0)), V3(0.34, 9.6, 1.5), PartKit.with(P.WindowMoon, { Transparency = 0.1 }))
	core.Name = "Core"
	local light = PartKit.light(core, P.WindowMoon.Color, 1.8, 30, false)
	light.Name = "WaystoneLight"
	Particles.world(core, "Sparkle", { Color = Particles.colors(Color3.fromRGB(170, 184, 255)), Rate = 4 })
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

local CHEST_STYLES = {
	Wooden = { Body = "Planks", Trim = "Rust", Glow = Color3.fromRGB(255, 214, 150) },
	Iron = { Body = "KeepDark", Trim = "Iron", Glow = Color3.fromRGB(130, 190, 255) },
	Royal = { Body = "BannerCrimson", Trim = "Gold", Glow = Color3.fromRGB(255, 196, 96) },
	Eclipse = { Body = "MarbleDark", Trim = "VoidGlow", Glow = Color3.fromRGB(214, 110, 255) },
}

-- Chest facing -Z. The lid is its own model so the client can swing it open.
function Props.chest(parent, frame, tier, id)
	local look = CHEST_STYLES[tier]
	local body, trim = PartKit.with(P[look.Body], { Collide = true }), PartKit.with(P[look.Trim], { Collide = false })
	local model = PartKit.model(parent, "Chest_" .. id)
	PartKit.block(model, frame * CF(0, 1.1, 0), V3(4.2, 2, 2.8), body)
	for _, x in { -1.7, 0, 1.7 } do
		PartKit.block(model, frame * CF(x, 1.1, 0), V3(0.4, 2.1, 2.95), trim)
	end
	PartKit.block(model, frame * CF(0, 0.2, 0), V3(4.5, 0.4, 3.1), trim)
	local lid = PartKit.model(model, "Lid")
	for index = 0, 4 do
		local angle = rad(-72 + index * 36)
		PartKit.block(lid, frame * CF(0, 2.1, 0) * A(angle, 0, 0) * CF(0, 1.15, 0), V3(4.2, 0.3, 0.95), body)
	end
	for _, x in { -1.7, 1.7 } do
		for index = 0, 4 do
			local angle = rad(-72 + index * 36)
			PartKit.block(lid, frame * CF(x, 2.1, 0) * A(angle, 0, 0) * CF(0, 1.25, 0), V3(0.45, 0.3, 1), trim)
		end
		PartKit.block(lid, frame * CF(x * 1.2, 2.5, 0), V3(0.25, 1.2, 2.1), trim)
	end
	PartKit.block(lid, frame * CF(0, 2.2, -1.55), V3(0.9, 1.1, 0.3), trim)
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

-- Echo Fragment: a hovering memory shard (collectible lore).
function Props.echo(parent, position, id)
	local model = PartKit.model(parent, "Echo_" .. id)
	local style = PartKit.with(P.WindowMoon, { Color = Color3.fromRGB(190, 172, 255) })
	local core = PartKit.block(model, CF(position + V3(0, 3, 0)) * A(rad(45), 0, rad(35)), V3(0.9, 0.9, 0.9), style)
	core.Name = "Core"
	for index = 0, 2 do
		local angle = index / 3 * math.pi * 2
		PartKit.block(model, CF(position + V3(math.cos(angle) * 1.4, 3 + index * 0.3, math.sin(angle) * 1.4)) * A(angle, angle, 0), V3(0.3, 0.6, 0.3), style)
	end
	local root = PartKit.block(model, CF(position + V3(0, 2.6, 0)), V3(4, 5, 4), PartKit.with(P.DarkVoid, { Transparency = 1, Collide = false }))
	root.Name = "Root"
	model.PrimaryPart = root
	Particles.world(core, "Halo", { Color = Particles.colors(style.Color), Size = Particles.curve({ { 0, 2 }, { 0.5, 3 }, { 1, 2 } }) })
	PartKit.light(core, style.Color, 1.3, 16, false)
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
	PartKit.block(model, CF(position + V3(0, 0.5, 0)), V3(4.4, 1, 4.4), P.ShrineStone)
	PartKit.cylinder(model, CF(position + V3(0, 2.4, 0)), 0.9, 3.4, P.ShrineMoss)
	PartKit.cylinder(model, CF(position + V3(0, 4.4, 0)), 1.9, 0.8, P.ShrineStone)
	local coals = PartKit.cylinder(model, CF(position + V3(0, 4.9, 0)), 1.4, 0.24, PartKit.with(P.Magma, { Color = Color3.fromRGB(44, 40, 54) }))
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
