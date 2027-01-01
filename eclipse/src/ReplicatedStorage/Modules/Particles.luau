--!strict
--[[
	Particles
	Named particle presets built on the textures that ship with every Roblox client
	(rbxasset://textures/particles). Presets are plain data so quality settings can scale
	Rate globally; world emitters are tagged "WorldEmitter" for exactly that purpose.
]]

local TEXTURE = "rbxasset://textures/particles/"

local Particles = {}

Particles.Textures = {
	Spark = TEXTURE .. "sparkles_main.dds",
	Smoke = TEXTURE .. "smoke_main.dds",
	Fire = TEXTURE .. "fire_main.dds",
	Embers = TEXTURE .. "fire_sparks_main.dds",
	Glow = TEXTURE .. "forcefield_glow_main.dds",
	Vortex = TEXTURE .. "forcefield_vortex_main.dds",
	Core = TEXTURE .. "explosion01_core_main.dds",
	Implosion = TEXTURE .. "explosion01_implosion_main.dds",
	Shockwave = TEXTURE .. "explosion01_shockwave_main.dds",
	Puff = TEXTURE .. "explosion01_smoke_main.dds",
}

local function colors(...: Color3): ColorSequence
	local list = { ... }
	if #list == 1 then
		return ColorSequence.new(list[1])
	end
	local points = {}
	for index, color in list do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / (#list - 1), color))
	end
	return ColorSequence.new(points)
end
Particles.colors = colors

-- { time, value, envelope? } triples
local function curve(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2], point[3] or 0))
	end
	return NumberSequence.new(keys)
end
Particles.curve = curve

local rgb = Color3.fromRGB
local FADE = curve({ { 0, 1 }, { 0.15, 0.15 }, { 0.75, 0.35 }, { 1, 1 } })

Particles.Presets = {
	Fire = {
		Texture = Particles.Textures.Fire,
		Color = colors(rgb(255, 214, 140), rgb(255, 128, 48), rgb(120, 30, 20)),
		Size = curve({ { 0, 1.5 }, { 0.4, 2.3 }, { 1, 0.4 } }),
		Transparency = curve({ { 0, 0.5 }, { 0.3, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.95),
		Rate = 26,
		Speed = NumberRange.new(4, 7),
		SpreadAngle = Vector2.new(12, 12),
		LightEmission = 0.9,
		LightInfluence = 0,
		RotSpeed = NumberRange.new(-60, 60),
		Rotation = NumberRange.new(0, 360),
	},
	Embers = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(255, 190, 110), rgb(255, 96, 40)),
		Size = curve({ { 0, 0.22 }, { 1, 0 } }),
		Transparency = FADE,
		Lifetime = NumberRange.new(1.8, 3.6),
		Rate = 6,
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = Vector3.new(1.2, 2.4, 0),
		LightEmission = 1,
		LightInfluence = 0,
	},
	Smoke = {
		Texture = Particles.Textures.Smoke,
		Color = colors(rgb(70, 66, 78), rgb(40, 38, 48)),
		Size = curve({ { 0, 2.5 }, { 1, 9 } }),
		Transparency = curve({ { 0, 1 }, { 0.2, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(4, 7),
		Rate = 4,
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(10, 10),
		RotSpeed = NumberRange.new(-14, 14),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = 1,
	},
	Mist = {
		Texture = Particles.Textures.Smoke,
		Color = colors(rgb(170, 186, 230)),
		Size = curve({ { 0, 12 }, { 1, 22 } }),
		Transparency = curve({ { 0, 1 }, { 0.3, 0.88 }, { 0.7, 0.9 }, { 1, 1 } }),
		Lifetime = NumberRange.new(9, 14),
		Rate = 1.6,
		Speed = NumberRange.new(0.6, 2),
		SpreadAngle = Vector2.new(180, 180),
		RotSpeed = NumberRange.new(-6, 6),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = 0.7,
	},
	Motes = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(150, 255, 236), rgb(120, 170, 255)),
		Size = curve({ { 0, 0 }, { 0.3, 0.45 }, { 0.8, 0.35 }, { 1, 0 } }),
		Transparency = FADE,
		Lifetime = NumberRange.new(5, 9),
		Rate = 6,
		Speed = NumberRange.new(0.5, 1.8),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.25, 0),
		LightEmission = 1,
		LightInfluence = 0,
	},
	Sparkle = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(255, 236, 190)),
		Size = curve({ { 0, 0 }, { 0.5, 0.5 }, { 1, 0 } }),
		Transparency = curve({ { 0, 0.2 }, { 1, 0.2 } }),
		Lifetime = NumberRange.new(0.8, 1.6),
		Rate = 5,
		Speed = NumberRange.new(0.4, 1.4),
		SpreadAngle = Vector2.new(180, 180),
		LightEmission = 1,
		LightInfluence = 0,
	},
	Void = {
		Texture = Particles.Textures.Vortex,
		Color = colors(rgb(190, 90, 255), rgb(60, 20, 120)),
		Size = curve({ { 0, 0.4 }, { 0.4, 2.6 }, { 1, 0.2 } }),
		Transparency = curve({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.4, 2.8),
		Rate = 8,
		Speed = NumberRange.new(1, 4),
		SpreadAngle = Vector2.new(35, 35),
		RotSpeed = NumberRange.new(-160, 160),
		Rotation = NumberRange.new(0, 360),
		LightEmission = 0.8,
		LightInfluence = 0,
	},
	Waterfall = {
		Texture = Particles.Textures.Smoke,
		Color = colors(rgb(214, 232, 255)),
		Size = curve({ { 0, 5 }, { 1, 13 } }),
		Transparency = curve({ { 0, 1 }, { 0.15, 0.62 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.6, 2.6),
		Rate = 16,
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(70, 70),
		RotSpeed = NumberRange.new(-24, 24),
		Rotation = NumberRange.new(0, 360),
		LightEmission = 0.2,
		LightInfluence = 0.8,
	},
	Updraft = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(200, 240, 255), rgb(150, 190, 255)),
		Size = curve({ { 0, 0 }, { 0.2, 0.9 }, { 1, 0 } }),
		Transparency = curve({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(2.4, 3.6),
		Rate = 22,
		Speed = NumberRange.new(24, 38),
		SpreadAngle = Vector2.new(4, 4),
		LightEmission = 1,
		LightInfluence = 0,
	},
	Petals = {
		Texture = Particles.Textures.Spark,
		Color = colors(rgb(255, 190, 222), rgb(214, 150, 255)),
		Size = curve({ { 0, 0.3 }, { 1, 0.22 } }),
		Transparency = curve({ { 0, 1 }, { 0.1, 0.1 }, { 0.9, 0.2 }, { 1, 1 } }),
		Lifetime = NumberRange.new(6, 10),
		Rate = 5,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(1.2, -1.4, 0.4),
		RotSpeed = NumberRange.new(-90, 90),
		LightInfluence = 0.5,
		LightEmission = 0.3,
	},
	Halo = {
		Texture = Particles.Textures.Glow,
		Color = colors(rgb(190, 160, 255)),
		Size = curve({ { 0, 4 }, { 0.5, 5.4 }, { 1, 4 } }),
		Transparency = curve({ { 0, 1 }, { 0.5, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.6, 2.2),
		Rate = 2.4,
		Speed = NumberRange.new(0, 0),
		LightEmission = 1,
		LightInfluence = 0,
		LockedToPart = true,
	},
	-- One breath of light after the other, so a lamp glows without ever blinking
	Aura = {
		Texture = Particles.Textures.Glow,
		Transparency = curve({ { 0, 1 }, { 0.35, 0.8 }, { 0.65, 0.8 }, { 1, 1 } }),
		Lifetime = NumberRange.new(3.2, 4),
		Rate = 0.85,
		Speed = NumberRange.new(0, 0),
		LightEmission = 1,
		LightInfluence = 0,
		LockedToPart = true,
	},
	Stardust = {
		Texture = Particles.Textures.Spark,
		Size = curve({ { 0, 0 }, { 0.3, 0.2 }, { 0.5, 0.1 }, { 0.7, 0.24 }, { 1, 0 } }),
		Transparency = FADE,
		Lifetime = NumberRange.new(5, 9),
		Rate = 0,
		Speed = NumberRange.new(0.2, 1),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0.1, 0.12, 0),
		LightEmission = 1,
		LightInfluence = 0,
	},
	SkyLights = {
		Texture = Particles.Textures.Glow,
		Size = curve({ { 0, 0 }, { 0.25, 1.9 }, { 0.75, 1.5 }, { 1, 0 } }),
		Transparency = FADE,
		Lifetime = NumberRange.new(12, 19),
		Rate = 0,
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0.1, 0.1, 0),
		LightEmission = 1,
		LightInfluence = 0,
	},
} :: { [string]: any }

-- Creates an emitter from a preset with optional overrides.
function Particles.create(parent: Instance, preset: string, overrides: any?): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	local data = Particles.Presets[preset]
	assert(data, `unknown particle preset "{preset}"`)
	emitter.Name = preset
	for key, value in data do
		(emitter :: any)[key] = value
	end
	if overrides then
		for key, value in overrides do
			(emitter :: any)[key] = value
		end
	end
	emitter.Parent = parent
	return emitter
end

-- Permanent world emitter: participates in graphics quality scaling.
function Particles.world(parent: Instance, preset: string, overrides: any?): ParticleEmitter
	local emitter = Particles.create(parent, preset, overrides)
	emitter:SetAttribute("BaseRate", emitter.Rate)
	emitter:AddTag("WorldEmitter")
	return emitter
end

return Particles
