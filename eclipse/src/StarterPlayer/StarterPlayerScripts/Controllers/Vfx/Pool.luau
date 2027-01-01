--!nonstrict
--[[
	Pool
	Reusable building blocks for effects: neon parts, particle bursts, lights. Nothing in a
	fight creates instances once the pool is warm.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent)
local Particles = require(ReplicatedStorage.Modules.Particles)

local Pool = {}

local AWAY = CFrame.new(0, 9000, 0)
local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = Workspace
Pool.Folder = folder

Pool.Live = { Parts = 0, Emitters = 0, Lights = 0 }

--------------------------------------------------------------------------------
-- PARTS
--------------------------------------------------------------------------------
local LIMIT = 420
local free: { [string]: { BasePart } } = { Block = {}, Wedge = {}, Ball = {}, Cylinder = {}, Egg = {} }

local function create(shape: string): any
	local part: any = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	if shape == "Ball" then
		part.Shape = Enum.PartType.Ball
	elseif shape == "Cylinder" then
		part.Shape = Enum.PartType.Cylinder
	elseif shape == "Egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	part.Name = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Locked = true
	part.Parent = folder
	return part
end

--[[
	A glowing part ready to be placed. Cylinders have their axis along X, as in the engine.
	Returns nil when the budget is spent; effects then simply have fewer pieces.
]]
function Pool.part(shape: string, color: Color3, size: Vector3, frame: CFrame, transparency: number?, material: Enum.Material?): any
	if Pool.Live.Parts >= LIMIT then
		return nil
	end
	Pool.Live.Parts += 1
	local part = table.remove(free[shape]) or create(shape)
	part.Material = material or Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.Transparency = transparency or 0
	part.CFrame = frame
	return part
end

function Pool.release(part: any)
	if part then
		Pool.Live.Parts -= 1
		part.Transparency = 1
		part.CFrame = AWAY
		table.insert(free[part.Name], part)
	end
end

--------------------------------------------------------------------------------
-- PARTICLES
--------------------------------------------------------------------------------
local curve, colors = Particles.curve, Particles.colors
local rgb = Color3.fromRGB

-- One-shot presets, on top of the looping ones in Modules/Particles
local BURSTS: { [string]: any } = {
	-- Thin streaks that fly off a hit
	Streaks = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(255, 255, 255), rgb(255, 200, 140)),
		Size = curve({ { 0, 0.5 }, { 1, 0 } }),
		Squash = curve({ { 0, 2.4 }, { 1, 1.4 } }),
		Transparency = curve({ { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.16, 0.34),
		Speed = NumberRange.new(26, 62),
		Drag = 5,
		SpreadAngle = Vector2.new(38, 38),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 3,
	},
	Sparks = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(255, 236, 190)),
		Size = curve({ { 0, 0.55 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0 }, { 1, 0.4 } }),
		Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(10, 30),
		Drag = 3,
		Acceleration = Vector3.new(0, -46, 0),
		SpreadAngle = Vector2.new(70, 70),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
	},
	Flash = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(255, 255, 255)),
		Size = curve({ { 0, 2 }, { 0.25, 5.5 }, { 1, 6.5 } }),
		Transparency = curve({ { 0, 0.05 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.14, 0.2),
		Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 3,
	},
	Star = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(255, 255, 255)),
		Size = curve({ { 0, 1 }, { 0.3, 6 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0 }, { 1, 0.2 } }),
		Lifetime = NumberRange.new(0.16, 0.24),
		Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-120, 120),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 4,
	},
	Shock = {
		Texture = Particles.Textures.Shockwave,
		Color = colors(rgb(255, 255, 255)),
		Size = curve({ { 0, 1 }, { 1, 9 } }),
		Transparency = curve({ { 0, 0.1 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.32),
		Speed = NumberRange.new(0, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
	},
	Implode = {
		Texture = Particles.Textures.Implosion,
		Color = colors(rgb(220, 170, 255)),
		Size = curve({ { 0, 10 }, { 1, 0.5 } }),
		Transparency = curve({ { 0, 1 }, { 0.3, 0.2 }, { 1, 0.1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		Speed = NumberRange.new(0, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, -120),
		LightEmission = 1,
		LightInfluence = 0,
	},
	Puff = {
		Texture = Particles.Textures.Puff,
		Color = colors(rgb(170, 160, 170), rgb(90, 84, 96)),
		Size = curve({ { 0, 1.4 }, { 1, 5 } }),
		Transparency = curve({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(5, 13),
		Drag = 4,
		SpreadAngle = Vector2.new(82, 82),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		LightInfluence = 1,
	},
	Dust = {
		Texture = Particles.Textures.Smoke,
		Color = colors(rgb(150, 142, 150)),
		Size = curve({ { 0, 1 }, { 1, 3.6 } }),
		Transparency = curve({ { 0, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.95),
		Speed = NumberRange.new(4, 10),
		Drag = 4,
		SpreadAngle = Vector2.new(85, 85),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = 1,
	},
	Blaze = {
		Texture = Particles.Textures.Fire,
		Color = colors(rgb(255, 232, 170), rgb(255, 130, 46), rgb(150, 30, 16)),
		Size = curve({ { 0, 2.2 }, { 0.3, 4.4 }, { 1, 0.6 } }),
		Transparency = curve({ { 0, 0.25 }, { 0.4, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.85),
		Speed = NumberRange.new(8, 24),
		Drag = 2.4,
		Acceleration = Vector3.new(0, 16, 0),
		SpreadAngle = Vector2.new(60, 60),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-160, 160),
		LightEmission = 0.9,
		LightInfluence = 0,
		Brightness = 2,
	},
	Cinders = {
		Texture = Particles.Textures.Embers,
		Color = colors(rgb(255, 210, 130), rgb(255, 90, 30)),
		Size = curve({ { 0, 0.7 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0 }, { 1, 0.7 } }),
		Lifetime = NumberRange.new(0.8, 1.7),
		Speed = NumberRange.new(10, 30),
		Drag = 2,
		Acceleration = Vector3.new(0, 9, 0),
		SpreadAngle = Vector2.new(75, 75),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
	},
	Shade = {
		Texture = Particles.Textures.Vortex,
		Color = colors(rgb(176, 84, 255), rgb(36, 10, 66)),
		Size = curve({ { 0, 1.2 }, { 0.4, 4.2 }, { 1, 0.4 } }),
		Transparency = curve({ { 0, 0.6 }, { 0.3, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(4, 16),
		Drag = 3,
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, 260),
		LightEmission = 0.55,
		LightInfluence = 0,
	},
	Arcane = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(255, 232, 170), rgb(120, 150, 255)),
		Size = curve({ { 0, 0 }, { 0.2, 0.9 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0.1 }, { 1, 0.6 } }),
		Lifetime = NumberRange.new(0.6, 1.4),
		Speed = NumberRange.new(6, 20),
		Drag = 3.2,
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 2,
	},
	Heal = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(200, 255, 214), rgb(110, 236, 160)),
		Size = curve({ { 0, 0 }, { 0.3, 0.7 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0.1 }, { 1, 0.5 } }),
		Lifetime = NumberRange.new(0.7, 1.3),
		Speed = NumberRange.new(4, 10),
		SpreadAngle = Vector2.new(24, 24),
		LightEmission = 1,
		LightInfluence = 0,
	},
}
Pool.Bursts = BURSTS

local DEFAULTS = {
	Squash = NumberSequence.new(0),
	Drag = 0,
	Acceleration = Vector3.zero,
	Orientation = Enum.ParticleOrientation.FacingCamera,
	Rotation = NumberRange.new(0, 0),
	RotSpeed = NumberRange.new(0, 0),
	SpreadAngle = Vector2.zero,
	Brightness = 1,
	LightInfluence = 0,
	LightEmission = 0,
}

local idle: { [string]: { any } } = {}

local function emitterFor(preset: string): any
	local list = idle[preset]
	if not list then
		list = {}
		idle[preset] = list
	end
	local entry = table.remove(list)
	if not entry then
		local attachment = Instance.new("Attachment")
		attachment.Name = preset
		attachment.Parent = Workspace.Terrain
		local emitter: any = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Rate = 0
		for key, value in DEFAULTS do
			emitter[key] = value
		end
		for key, value in BURSTS[preset] do
			emitter[key] = value
		end
		emitter.Parent = attachment
		entry = { Attachment = attachment, Emitter = emitter, Preset = preset, Changed = {} }
	end
	return entry
end

--[[
	Emits `count` particles once. `where` is a position, or a CFrame whose up axis is the
	direction they fly in. Overrides replace preset fields for this burst only.
]]
function Pool.burst(where: any, preset: string, count: number, overrides: any?)
	local position = if typeof(where) == "CFrame" then where.Position else where
	local camera = Client.Camera.CFrame.Position
	local quality = Client.Settings.Quality
	local distance = (position - camera).Magnitude
	if distance > quality.EffectDistance or Pool.Live.Emitters > 90 then
		return
	end
	local amount = math.max(math.floor(count * math.min(quality.Particles, 1.2) * (if distance > 120 then 0.6 else 1) + 0.5), 1)
	local entry = emitterFor(preset)
	local emitter, changed = entry.Emitter, entry.Changed
	for key in changed do
		if not overrides or overrides[key] == nil then
			local original = BURSTS[preset][key]
			emitter[key] = if original ~= nil then original else DEFAULTS[key]
			changed[key] = nil
		end
	end
	if overrides then
		for key, value in overrides do
			emitter[key] = value
			changed[key] = true
		end
	end
	entry.Attachment.WorldCFrame = if typeof(where) == "CFrame" then where else CFrame.new(where)
	emitter:Emit(amount)
	Pool.Live.Emitters += 1
	task.delay(emitter.Lifetime.Max + 0.1, function()
		Pool.Live.Emitters -= 1
		table.insert(idle[preset], entry)
	end)
end

-- A continuous emitter on something that moves. The caller destroys it.
function Pool.stream(parent: Instance, preset: string, rate: number, overrides: any?): ParticleEmitter
	local emitter: any = Instance.new("ParticleEmitter")
	for key, value in DEFAULTS do
		emitter[key] = value
	end
	local source = BURSTS[preset] or Particles.Presets[preset]
	for key, value in source do
		emitter[key] = value
	end
	if overrides then
		for key, value in overrides do
			emitter[key] = value
		end
	end
	emitter.Rate = rate * Client.Settings.Quality.Particles
	emitter.Parent = parent
	return emitter
end

--------------------------------------------------------------------------------
-- LIGHTS
--------------------------------------------------------------------------------
local lamps: { any } = {}

-- A light that can be moved and faded; nil when the quality level allows no more.
function Pool.light(position: Vector3, color: Color3, brightness: number, range: number): any
	if Pool.Live.Lights >= math.max(math.floor(Client.Settings.Quality.Lights * 0.3), 3) then
		return nil
	end
	Pool.Live.Lights += 1
	local lamp = table.remove(lamps)
	if not lamp then
		local attachment = Instance.new("Attachment")
		attachment.Name = "Light"
		attachment.Parent = Workspace.Terrain
		local light = Instance.new("PointLight")
		light.Shadows = false
		light.Parent = attachment
		lamp = { Attachment = attachment, Light = light }
	end
	lamp.Attachment.WorldPosition = position
	lamp.Light.Color = color
	lamp.Light.Brightness = brightness
	lamp.Light.Range = range
	lamp.Light.Enabled = true
	return lamp
end

function Pool.dark(lamp: any)
	if lamp then
		Pool.Live.Lights -= 1
		lamp.Light.Enabled = false
		table.insert(lamps, lamp)
	end
end

return Pool
