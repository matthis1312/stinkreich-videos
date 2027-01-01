--!nonstrict
--[[
	Form
	What an awakened player wears: a crown, a pair of wings, an aura and an outline, built
	from parts and animated here. Each of the four forms has its own silhouette:
	  Umbral Sovereign    curved horns, wings of torn shadow
	  Phoenix Ascendant   a burning crest, feathered wings of fire
	  Storm Incarnate     a crown of bolts, arcs of lightning that jump between floating rods
	  Celestial Arbiter   a double halo, six blades of starlight
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)

local Form = {}
Form.__index = Form

local V3 = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local rad, sin, cos = math.rad, math.sin, math.cos

local function surface(color: Color3, material: Enum.Material, transparency: number?): any
	return { Color = color, Material = material, Transparency = transparency, Collide = false, Query = false, Shadow = false }
end

-- Attaches a part to `host` through a joint the form can animate.
local function joined(model: Model, host: BasePart, part: BasePart, base: CFrame): Motor6D
	part.Anchored = false
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local joint = Instance.new("Motor6D")
	joint.Part0 = host
	joint.Part1 = part
	joint.C0 = base
	joint.Parent = part
	part.Parent = model
	return joint
end

local function welded(model: Model, host: BasePart, part: BasePart)
	part.Anchored = false
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	local weld = Instance.new("Weld")
	weld.Part0 = host
	weld.Part1 = part
	weld.C0 = host.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
	part.Parent = model
end

-- A bladed feather: long wedge hanging from its root along -Y.
local function feather(model: Model, host: BasePart, base: CFrame, length: number, width: number, style: any, edge: any?): Motor6D
	local pivot = PartKit.block(model, CFrame.identity, V3(0.1, 0.1, 0.1), surface(style.Color, Enum.Material.SmoothPlastic, 1))
	local joint = joined(model, host, pivot, base)
	pivot.CFrame = CFrame.identity
	local blade = PartKit.wedge(model, CF(0, -length / 2, 0) * A(rad(180), 0, 0), V3(0.07, length, width), style)
	welded(model, pivot, blade)
	if edge then
		local rim = PartKit.block(model, CF(0, -length * 0.48, -width * 0.5), V3(0.1, length * 0.94, 0.08), edge)
		welded(model, pivot, rim)
	end
	return joint
end

local crowns: { [string]: (any, BasePart, any) -> () } = {}
local wings: { [string]: (any, BasePart, any) -> () } = {}

crowns.Horns = function(self, head, form)
	local dark = surface(form.Secondary:Lerp(Color3.new(), 0.3), Enum.Material.Slate)
	local glow = surface(form.Primary, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		-- Three tapering segments curving up and back
		local frame = CF(side * head.Size.X * 0.34, head.Size.Y * 0.42, -head.Size.Z * 0.12) * A(rad(-24), 0, side * rad(-34))
		local host = head
		for index = 1, 4 do
			local size = V3(0.3 - index * 0.055, 0.5, 0.34 - index * 0.06)
			local part = PartKit.block(self.Model, frame * CF(0, 0.22, 0), size, if index == 4 then glow else dark)
			part.CFrame = head.CFrame * part.CFrame
			welded(self.Model, host, part)
			frame = frame * CF(0, 0.42, 0) * A(rad(20), 0, side * rad(13))
		end
	end
	local brow = PartKit.block(self.Model, head.CFrame * CF(0, head.Size.Y * 0.3, -head.Size.Z * 0.5), V3(0.5, 0.1, 0.1), glow)
	welded(self.Model, head, brow)
end

crowns.Flame = function(self, head, form)
	local hot = surface(form.Secondary, Enum.Material.Neon)
	local fire = surface(form.Primary, Enum.Material.Neon, 0.15)
	for index = -2, 2 do
		local height = 1.15 - math.abs(index) * 0.22
		local base = CF(index * 0.2, head.Size.Y * 0.36, -head.Size.Z * 0.3 + math.abs(index) * 0.14) * A(rad(24), 0, index * rad(-15))
		local part = PartKit.wedge(self.Model, head.CFrame * base * CF(0, height / 2, 0), V3(0.1, height, 0.34), if index % 2 == 0 then hot else fire)
		welded(self.Model, head, part)
	end
	local crest = Instance.new("Attachment")
	crest.Position = V3(0, head.Size.Y * 0.5, 0)
	crest.Parent = head
	table.insert(self.Extras, crest)
	Particles.create(crest, "Fire", { Size = Particles.curve({ { 0, 0.7 }, { 1, 0 } }), Rate = 20, Speed = NumberRange.new(3, 5), Lifetime = NumberRange.new(0.3, 0.5) })
end

crowns.Bolts = function(self, head, form)
	local white = surface(form.Secondary, Enum.Material.Neon)
	local blue = surface(form.Primary, Enum.Material.Neon)
	for index = 0, 6 do
		local angle = rad(-90 + index * 30)
		local height = 0.55 + 0.35 * (index % 2)
		local base = CF(sin(angle) * 0.66, head.Size.Y * 0.56, -cos(angle) * 0.62) * A(0, -angle, 0) * A(rad(-14), 0, 0)
		local lower = PartKit.block(self.Model, CFrame.identity, V3(0.09, height, 0.12), blue)
		local joint = joined(self.Model, head, lower, base)
		local upper = PartKit.block(self.Model, lower.CFrame * CF(0.1, height * 0.62, 0) * A(0, 0, rad(-22)), V3(0.07, height * 0.6, 0.1), white)
		welded(self.Model, lower, upper)
		table.insert(self.Parts, { Joint = joint, Kind = "Hover", Offset = index * 0.9, Amount = 0.07 })
	end
end

crowns.Halo = function(self, head, form)
	local gold = surface(form.Secondary, Enum.Material.Neon)
	local blue = surface(form.Primary, Enum.Material.Neon)
	for ring = 1, 2 do
		local radius = if ring == 1 then 1.25 else 0.85
		local pivot = PartKit.block(self.Model, CFrame.identity, V3(0.1, 0.1, 0.1), surface(form.Primary, Enum.Material.SmoothPlastic, 1))
		local joint = joined(self.Model, head, pivot, CF(0, 0.55, 0.75) * A(rad(-12), 0, 0))
		pivot.CFrame = CFrame.identity
		local count = if ring == 1 then 14 else 8
		for index = 1, count do
			local angle = index / count * math.pi * 2
			local length = 2 * math.pi * radius / count * (if ring == 1 then 0.9 else 0.55)
			local part = PartKit.block(self.Model, A(0, 0, angle) * CF(0, radius, 0), V3(length, 0.07, 0.07), if ring == 1 then gold else blue)
			welded(self.Model, pivot, part)
		end
		for index = 0, 3 do
			if ring == 1 then
				local ray = PartKit.wedge(self.Model, A(0, 0, rad(45 + index * 90)) * CF(0, radius + 0.24, 0), V3(0.06, 0.45, 0.14), gold)
				welded(self.Model, pivot, ray)
			end
		end
		table.insert(self.Parts, { Joint = joint, Kind = "Spin", Speed = if ring == 1 then 0.6 else -1.1 })
	end
end

-- Wings beat through `Flap` joints: Fold is the resting angle, Spread the amplitude.
local function wing(self: any, torso: BasePart, side: number, index: number, base: CFrame, length: number, width: number, style: any, edge: any?)
	local joint = feather(self.Model, torso, base, length, width, style, edge)
	table.insert(self.Parts, { Joint = joint, Kind = "Flap", Side = side, Offset = index * 0.32, Amount = 7 + index * 1.6 })
end

wings.Tatters = function(self, torso, form)
	local dark = surface(form.Secondary:Lerp(form.Primary, 0.12), Enum.Material.Fabric, 0.12)
	local edge = surface(form.Primary, Enum.Material.Neon, 0.1)
	for _, side in { -1, 1 } do
		for index = 0, 5 do
			local base = CF(side * 0.35, 0.55 - index * 0.06, torso.Size.Z * 0.55) * A(rad(14), side * rad(-20), side * rad(118 - index * 23))
			wing(self, torso, side, index, base, 4.6 - math.abs(index - 1) * 0.55, 0.95, dark, edge)
		end
	end
end

wings.Fire = function(self, torso, form)
	local hot = surface(form.Secondary, Enum.Material.Neon, 0.12)
	local fire = surface(form.Primary, Enum.Material.Neon, 0.28)
	for _, side in { -1, 1 } do
		for index = 0, 6 do
			local base = CF(side * 0.3, 0.6 - index * 0.05, torso.Size.Z * 0.55) * A(rad(10), side * rad(-16), side * rad(138 - index * 19))
			wing(self, torso, side, index, base, 5 - index * 0.42, 0.62, if index % 2 == 0 then hot else fire)
		end
		local shoulder = Instance.new("Attachment")
		shoulder.Position = V3(side * 1.9, 1.1, torso.Size.Z * 0.9)
		shoulder.Parent = torso
		table.insert(self.Extras, shoulder)
		Particles.create(shoulder, "Embers", { Rate = 22, Lifetime = NumberRange.new(0.7, 1.4), SpreadAngle = Vector2.new(70, 70) })
	end
end

wings.Arcs = function(self, torso, form)
	local rod = surface(Color3.fromRGB(70, 84, 120), Enum.Material.Metal)
	local glow = surface(form.Primary, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		local previous: Attachment? = nil
		for index = 0, 3 do
			local base = CF(side * (1 + index * 0.95), 0.7 + 0.75 * sin(index * 0.9) + index * 0.12, torso.Size.Z * 0.6 + 0.55 + index * 0.1) * A(0, 0, side * rad(-24 - index * 15))
			local part = PartKit.block(self.Model, CFrame.identity, V3(0.16, 1.5 - index * 0.16, 0.16), rod)
			local joint = joined(self.Model, torso, part, base)
			local tip = PartKit.block(self.Model, part.CFrame * CF(0, 0.85 - index * 0.08, 0), V3(0.22, 0.3, 0.22), glow)
			welded(self.Model, part, tip)
			table.insert(self.Parts, { Joint = joint, Kind = "Hover", Offset = index * 1.1 + side, Amount = 0.16 })
			local node = Instance.new("Attachment")
			node.Position = V3(0, 0.8 - index * 0.08, 0)
			node.Parent = part
			if previous then
				local beam = Instance.new("Beam")
				beam.Attachment0 = previous
				beam.Attachment1 = node
				beam.Width0, beam.Width1 = 0.34, 0.34
				beam.Color = ColorSequence.new(form.Secondary, form.Primary)
				beam.Transparency = NumberSequence.new(0.1)
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.FaceCamera = true
				beam.Segments = 8
				beam.Parent = part
				table.insert(self.Arcs, beam)
			end
			previous = node
		end
	end
end

wings.Stars = function(self, torso, form)
	local star = surface(form.Primary, Enum.Material.Neon, 0.1)
	local gold = surface(form.Secondary, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local base = CF(side * (1.15 + index * 0.5), 0.9 - index * 0.85, torso.Size.Z * 0.6 + 0.7) * A(0, 0, side * rad(122 - index * 34))
			local joint = feather(self.Model, torso, base, 3.6 - index * 0.5, 0.5, star, gold)
			table.insert(self.Parts, { Joint = joint, Kind = "Flap", Side = side, Offset = index * 0.5, Amount = 4.5, Drift = 0.16 })
		end
	end
end

function Form.new(character: Model, id: string): any
	local form = FormConfig.Forms[id]
	local head, torso = character:FindFirstChild("Head"), character:FindFirstChild("UpperTorso")
	if not form or not head or not torso then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Form"
	model.Parent = character
	local self = setmetatable({
		Id = id,
		Model = model,
		Color = form.Primary,
		Parts = {},
		Arcs = {},
		Extras = {},
		Time = 0,
		Open = 0,
	}, Form)
	crowns[form.Crown](self, head, form)
	wings[form.Wings](self, torso, form)

	local outline = Instance.new("Highlight")
	outline.Adornee = character
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillColor = form.Primary
	outline.FillTransparency = 0.9
	outline.OutlineColor = form.Primary
	outline.OutlineTransparency = 0.35
	outline.Parent = model

	local core = Instance.new("Attachment")
	core.Parent = torso
	table.insert(self.Extras, core)
	local light = Instance.new("PointLight")
	light.Color = form.Primary
	light.Brightness = 2.2
	light.Range = 20
	light.Shadows = false
	light.Parent = core
	Particles.create(core, if form.Crown == "Horns" then "Void" elseif form.Crown == "Flame" then "Embers" else "Motes", {
		Color = Particles.colors(form.Secondary, form.Primary),
		Rate = 16,
		Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
	})
	return self
end

function Form.Update(self: any, dt: number, speed: number)
	self.Time += dt
	self.Open = math.min(self.Open + dt * 1.6, 1)
	local time = self.Time
	local open = 1 - (1 - self.Open) ^ 3
	local tuck = math.min(speed / 30, 1)
	for _, part in self.Parts do
		if part.Kind == "Spin" then
			part.Joint.Transform = A(0, 0, time * part.Speed)
		elseif part.Kind == "Hover" then
			part.Joint.Transform = CF(0, sin(time * 2.2 + part.Offset) * part.Amount, 0) * A(0, sin(time * 1.3 + part.Offset) * 0.14, 0)
		else
			-- Wings unfold when the form begins and sweep back at a run
			local beat = sin(time * (2.1 + tuck * 2) - part.Offset) * part.Amount
			local fold = part.Side * rad(-(beat + 26 * tuck)) - part.Side * (1 - open) * 1.5
			local drift = if part.Drift then CF(0, sin(time * 1.7 + part.Offset * 2) * part.Drift, 0) else CFrame.identity
			part.Joint.Transform = drift * A(rad(beat * 0.5 + 14 * tuck), 0, fold)
		end
	end
	for index, beam in self.Arcs do
		-- Lightning flickers by changing its bend many times a second
		beam.CurveSize0 = sin(time * 31 + index * 2) * 1.1
		beam.CurveSize1 = cos(time * 27 + index * 3) * 1.1
		beam.Enabled = sin(time * 17 + index * 1.7) > -0.72
	end
end

function Form.Destroy(self: any)
	self.Model:Destroy()
	for _, extra in self.Extras do
		extra:Destroy()
	end
end

return Form
