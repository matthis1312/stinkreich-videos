--!strict
--[[
	SettingsConfig
	Player settings with their validation, and the four graphics presets. The server stores
	settings after passing them through `sanitize`; the client applies them.
]]

local SettingsConfig = {}

export type GraphicsPreset = {
	Name: string,
	Particles: number, -- multiplier on every emitter rate
	Lights: number, -- how many local lights may be active at once
	LightShadows: number, -- how many of those cast shadows
	Shadows: boolean,
	Foliage: number, -- instances around the camera
	FoliageRadius: number,
	Bloom: boolean,
	DepthOfField: boolean,
	SunRays: boolean,
	Weather: number,
	Trails: boolean,
	EffectDistance: number,
	RigDistance: number, -- beyond this enemies animate at reduced rate
	WaterDetail: boolean,
	Halos: number, -- soft glows around lamps, windows, crystals and mushrooms
	GlowLights: number, -- glowing things without a lamp of their own that light their surroundings
	Shafts: number, -- beams of moonlight
	Detail: number, -- studs per stud of size: how far away small ornaments are drawn
}

SettingsConfig.GraphicsOrder = { "Low", "Medium", "High", "Ultra" }

SettingsConfig.Graphics = {
	Low = {
		Name = "Low",
		Particles = 0.3,
		Lights = 8,
		LightShadows = 0,
		Shadows = false,
		Foliage = 0,
		FoliageRadius = 0,
		Bloom = false,
		DepthOfField = false,
		SunRays = false,
		Weather = 0.35,
		Trails = true,
		EffectDistance = 140,
		RigDistance = 60,
		WaterDetail = false,
		Halos = 14,
		GlowLights = 0,
		Shafts = 0,
		Detail = 22,
	},
	Medium = {
		Name = "Medium",
		Particles = 0.6,
		Lights = 20,
		LightShadows = 0,
		Shadows = true,
		Foliage = 220,
		FoliageRadius = 90,
		Bloom = true,
		DepthOfField = false,
		SunRays = false,
		Weather = 0.65,
		Trails = true,
		EffectDistance = 220,
		RigDistance = 110,
		WaterDetail = false,
		Halos = 44,
		GlowLights = 6,
		Shafts = 4,
		Detail = 38,
	},
	High = {
		Name = "High",
		Particles = 1,
		Lights = 40,
		LightShadows = 2,
		Shadows = true,
		Foliage = 520,
		FoliageRadius = 130,
		Bloom = true,
		DepthOfField = true,
		SunRays = true,
		Weather = 1,
		Trails = true,
		EffectDistance = 340,
		RigDistance = 170,
		WaterDetail = true,
		Halos = 96,
		GlowLights = 14,
		Shafts = 8,
		Detail = 64,
	},
	Ultra = {
		Name = "Ultra",
		Particles = 1.35,
		Lights = 72,
		LightShadows = 6,
		Shadows = true,
		Foliage = 950,
		FoliageRadius = 175,
		Bloom = true,
		DepthOfField = true,
		SunRays = true,
		Weather = 1.3,
		Trails = true,
		EffectDistance = 520,
		RigDistance = 260,
		WaterDetail = true,
		Halos = 170,
		GlowLights = 24,
		Shafts = 12,
		Detail = 110,
	},
} :: { [string]: GraphicsPreset }

export type Setting = {
	Id: string,
	Name: string,
	Group: string,
	Kind: "Choice" | "Slider" | "Toggle",
	Default: any,
	Options: { string }?,
	Min: number?,
	Max: number?,
	Step: number?,
	Hint: string?,
}

SettingsConfig.List = {
	{ Id = "Graphics", Name = "Graphics Quality", Group = "Graphics", Kind = "Choice", Default = "Auto", Options = { "Auto", "Low", "Medium", "High", "Ultra" }, Hint = "Auto measures your device and picks a preset." },
	{ Id = "Brightness", Name = "Brightness", Group = "Graphics", Kind = "Slider", Default = 0.5, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "MotionBlur", Name = "Speed Lines", Group = "Graphics", Kind = "Toggle", Default = true },
	{ Id = "Master", Name = "Master Volume", Group = "Audio", Kind = "Slider", Default = 0.8, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "Music", Name = "Music", Group = "Audio", Kind = "Slider", Default = 0.65, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "Effects", Name = "Effects", Group = "Audio", Kind = "Slider", Default = 0.85, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "Ambience", Name = "Ambience", Group = "Audio", Kind = "Slider", Default = 0.7, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "Sensitivity", Name = "Camera Sensitivity", Group = "Controls", Kind = "Slider", Default = 0.5, Min = 0.05, Max = 1, Step = 0.05 },
	{ Id = "InvertY", Name = "Invert Vertical", Group = "Controls", Kind = "Toggle", Default = false },
	{ Id = "AutoLock", Name = "Soft Lock-On", Group = "Controls", Kind = "Toggle", Default = true, Hint = "Attacks turn toward the enemy you most likely mean." },
	{ Id = "SprintToggle", Name = "Sprint Toggle", Group = "Controls", Kind = "Toggle", Default = false },
	{ Id = "CameraShake", Name = "Camera Shake", Group = "Comfort", Kind = "Slider", Default = 0.8, Min = 0, Max = 1, Step = 0.05 },
	{ Id = "Flashes", Name = "Screen Flashes", Group = "Comfort", Kind = "Toggle", Default = true, Hint = "Turn off if bright flashes bother you." },
	{ Id = "DamageNumbers", Name = "Damage Numbers", Group = "Comfort", Kind = "Toggle", Default = true },
	{ Id = "Cinematics", Name = "Play Cinematics", Group = "Comfort", Kind = "Toggle", Default = true },
	{ Id = "Guidance", Name = "Guiding Light", Group = "Comfort", Kind = "Toggle", Default = true, Hint = "Golden light in the world that shows the way to your quest." },
	{ Id = "UiScale", Name = "Interface Size", Group = "Comfort", Kind = "Slider", Default = 0.5, Min = 0, Max = 1, Step = 0.1 },
} :: { Setting }

SettingsConfig.ById = {} :: { [string]: Setting }
for _, setting in SettingsConfig.List do
	SettingsConfig.ById[setting.Id] = setting
end

function SettingsConfig.defaults(): { [string]: any }
	local values = {}
	for _, setting in SettingsConfig.List do
		values[setting.Id] = setting.Default
	end
	return values
end

-- Accepts only known keys with sane values; everything else is dropped.
function SettingsConfig.sanitize(input: any, base: { [string]: any }?): { [string]: any }
	local result: { [string]: any } = {}
	for _, setting in SettingsConfig.List do
		local value = if type(input) == "table" then input[setting.Id] else nil
		local fallback = if base and base[setting.Id] ~= nil then base[setting.Id] else setting.Default
		local accepted = fallback
		if setting.Kind == "Toggle" then
			if type(value) == "boolean" then
				accepted = value
			end
		elseif setting.Kind == "Slider" then
			if type(value) == "number" and value == value then
				accepted = math.clamp(value, setting.Min :: number, setting.Max :: number)
			end
		elseif setting.Kind == "Choice" then
			if type(value) == "string" and table.find(setting.Options :: { string }, value) then
				accepted = value
			end
		end
		result[setting.Id] = accepted
	end
	return result
end

return SettingsConfig
