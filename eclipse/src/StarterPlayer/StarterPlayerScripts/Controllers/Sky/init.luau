--!nonstrict
--[[
	Sky
	Light, air and colour. Blends between the regions' light profiles, the time of day and
	the Eclipse Hour, and lets other systems lay colour grades on top:

		Sky.grade("Perfect", { Saturation = -0.5 }, 0.1)    fades in over 0.1 s
		Sky.grade("Perfect", nil, 0.4)                      and out again
		Sky.flash(0.8)                                      lightning

	The client owns Lighting; the server only owns the clock.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Eclipse = require(script.Eclipse)
local Moon = require(script.Moon)
local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local WorldClock = require(ReplicatedStorage.Shared.WorldClock)

local Sky = { Eclipse = Eclipse }

local WHITE = Color3.new(1, 1, 1)
local player = Players.LocalPlayer

-- Everything a light profile contains
local NUMBERS = { "Brightness", "Exposure", "Haze", "Density", "Glare", "Contrast", "Saturation", "Stars" }
local COLORS = { "Ambient", "Outdoor", "Shift", "AirColor", "AirDecay", "Tint", "Horizon", "Zenith" }

Sky.Region = nil :: string?
Sky.RegionChanged = Signal.new() -- (id, previous)
Sky.Moment = WorldClock.now()
Sky.UmbraChanged = Signal.new() -- (active)
Sky.Underground = false
Sky.Freed = false

local effects: { [string]: any } = {}
local shown: { [string]: any } = {} -- what is on screen right now
local layers: { [string]: any } = {}
local bolt = 0
local umbra = false
local settled = false
local lastClock = -1
local focusNear: number? = nil

local function make(class: string, name: string, parent: Instance, props: { [string]: any }): any
	local item: any = Instance.new(class)
	item.Name = name
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

--------------------------------------------------------------------------------
-- PROFILES
--------------------------------------------------------------------------------
local goal: { [string]: any } = {}

local function wanted(moment: any): { [string]: any }
	local region = RegionConfig.get(Sky.Region or "FallenKingdom")
	local day, night = region.Day, region.Night or region.Day
	for _, name in NUMBERS do
		goal[name] = night[name] + (day[name] - night[name]) * moment.Day
	end
	for _, name in COLORS do
		goal[name] = (night[name] :: Color3):Lerp(day[name], moment.Day)
	end
	if moment.Umbra > 0 and not region.Underground then
		local force = RegionConfig.Umbra
		local strength = moment.Umbra * force.Strength
		goal.Tint = goal.Tint:Lerp(force.Tint, strength)
		goal.Horizon = goal.Horizon:Lerp(force.Horizon, strength)
		goal.AirColor = goal.AirColor:Lerp(force.AirColor, strength)
		goal.AirDecay = goal.AirDecay:Lerp(force.Horizon, strength * 0.6)
		goal.Contrast += (force.Contrast - goal.Contrast) * strength
		goal.Haze += strength * 0.6
	end
	-- Where the boss has fallen, colour comes back to the land
	Sky.Freed = region.Seal ~= nil and (Client.State.get("Unlocks.Bosses." .. region.Seal) or 0) > 0
	if Sky.Freed then
		goal.Saturation += 0.12
		goal.Exposure += 0.08
		goal.Horizon = goal.Horizon:Lerp(ColorConfig.Life, 0.3)
		goal.AirColor = goal.AirColor:Lerp(ColorConfig.Life, 0.14)
	end
	local weather = Client.Weather
	if weather then
		weather.tint(goal)
	end
	return goal
end

local function blend(target: { [string]: any }, factor: number)
	for _, name in NUMBERS do
		shown[name] = if settled then shown[name] + (target[name] - shown[name]) * factor else target[name]
	end
	for _, name in COLORS do
		shown[name] = if settled then shown[name]:Lerp(target[name], factor) else target[name]
	end
	settled = true
end

--------------------------------------------------------------------------------
-- COLOUR GRADES
--------------------------------------------------------------------------------
function Sky.grade(name: string, style: any, seconds: number?)
	local layer = layers[name]
	if not layer then
		if not style then
			return
		end
		layer = { Amount = 0, Goal = 0, Rate = 1, Style = style }
		layers[name] = layer
	end
	if style then
		layer.Style = style
		layer.Goal = 1
	else
		layer.Goal = 0
	end
	layer.Rate = 1 / math.max(seconds or 0.5, 0.01)
end

local function stepGrades(dt: number)
	local saturation, contrast, brightness, tint = 0, 0, 0, WHITE
	for name, layer in layers do
		local step = layer.Rate * dt
		layer.Amount += math.clamp(layer.Goal - layer.Amount, -step, step)
		if layer.Amount <= 0 and layer.Goal == 0 then
			layers[name] = nil
			continue
		end
		local amount, style = layer.Amount, layer.Style
		saturation += (style.Saturation or 0) * amount
		contrast += (style.Contrast or 0) * amount
		brightness += (style.Brightness or 0) * amount
		if style.Tint then
			local mixed = WHITE:Lerp(style.Tint, amount)
			tint = Color3.new(tint.R * mixed.R, tint.G * mixed.G, tint.B * mixed.B)
		end
	end
	local grade = effects.Events
	grade.Saturation = math.clamp(saturation, -1, 1)
	grade.Contrast = math.clamp(contrast, -0.5, 0.6)
	grade.Brightness = math.clamp(brightness, -0.5, 0.5)
	grade.TintColor = tint
	local busy = next(layers) ~= nil
	if grade.Enabled ~= busy then
		grade.Enabled = busy
	end
end

-- Lightning: the whole sky is bright for a blink.
function Sky.flash(strength: number)
	if Client.Settings.get("Flashes") then
		bolt = math.max(bolt, strength)
	else
		bolt = math.max(bolt, strength * 0.25)
	end
end

-- Blurs what lies behind a conversation or a portrait; nil ends it.
function Sky.focus(distance: number?)
	focusNear = distance
end

-- What the ground is made of, as a colour for dust and rubble.
function Sky.groundColor(material: Enum.Material?): Color3
	if material and material ~= Enum.Material.Air then
		local ok, color = pcall(function()
			return Workspace.Terrain:GetMaterialColor(material)
		end)
		if ok then
			return color
		end
	end
	return Color3.fromRGB(104, 98, 118)
end

--------------------------------------------------------------------------------
-- APPLYING
--------------------------------------------------------------------------------
-- It is always night here. The moon climbs until midnight and sinks back the same way, so
-- neither it nor the shadows ever jump.
local function heavens(hour: number): number
	return (24 - 3.6 * math.clamp(math.abs(hour - 24) / 10, 0, 1)) % 24
end

local function apply(moment: any)
	local lift = bolt * bolt
	Lighting.Ambient = shown.Ambient:Lerp(WHITE, lift * 0.25)
	Lighting.OutdoorAmbient = shown.Outdoor:Lerp(WHITE, lift * 0.45)
	Lighting.ColorShift_Top = shown.Shift
	Lighting.Brightness = shown.Brightness + lift * 2.5
	Lighting.ExposureCompensation = shown.Exposure + (Client.Settings.get("Brightness") - 0.5) * 1.6 + lift * 0.5

	local air = effects.Air
	air.Density = math.clamp(shown.Density, 0, 1)
	air.Haze = math.clamp(shown.Haze, 0, 10)
	air.Glare = math.clamp(shown.Glare, 0, 10)
	air.Color = shown.AirColor:Lerp(WHITE, lift * 0.3)
	air.Decay = shown.AirDecay

	local grade = effects.Grade
	grade.Contrast = shown.Contrast
	grade.Saturation = shown.Saturation
	grade.TintColor = shown.Tint

	local stars = math.floor(3200 * math.clamp(shown.Stars, 0, 1.4) / 100) * 100
	if effects.Sky.StarCount ~= stars then
		effects.Sky.StarCount = stars
	end
	if effects.Clouds then
		effects.Clouds.Color = shown.Zenith:Lerp(shown.AirColor, 0.45)
	end
	-- Moving the clock makes the engine redraw every shadow; small steps are enough
	local clock = heavens(moment.Hour)
	if math.abs(clock - lastClock) > 0.012 then
		lastClock = clock
		Lighting.ClockTime = clock
	end
end

local function applyQuality()
	local quality = Client.Settings.Quality
	Lighting.GlobalShadows = quality.Shadows
	effects.Bloom.Enabled = quality.Bloom
	effects.Rays.Enabled = quality.SunRays
	effects.Focus.Enabled = quality.DepthOfField or focusNear ~= nil
	if effects.Clouds then
		effects.Clouds.Enabled = quality.Foliage > 0
	end
end

local slow = 0
function Sky.Update(dt: number)
	local moment = WorldClock.now()
	Sky.Moment = moment

	local region = player:GetAttribute("Region") or Sky.Region or "FallenKingdom"
	if region ~= Sky.Region then
		local previous = Sky.Region
		Sky.Region = region
		Sky.Underground = RegionConfig.get(region).Underground == true
		Sky.RegionChanged:Fire(region, previous)
	end
	local active = moment.Umbra > 0.5
	if active ~= umbra then
		umbra = active
		Sky.UmbraChanged:Fire(active)
	end

	-- Nobody notices whether fog moves 60 or 20 times a second
	slow += dt
	if slow >= 0.05 or bolt > 0 or not settled then
		blend(wanted(moment), 1 - math.exp(-slow / 1.15))
		slow = 0
		apply(moment)
	end
	bolt = math.max(bolt - dt * 4.2, 0)
	stepGrades(dt)

	local focus = effects.Focus
	if focusNear then
		focus.Enabled = true
		focus.FocusDistance = focusNear
		focus.InFocusRadius = 9
		focus.FarIntensity = math.min(focus.FarIntensity + dt * 1.4, 0.55)
	elseif focus.FarIntensity > 0.09 then
		focus.FarIntensity = math.max(focus.FarIntensity - dt * 1.4, 0.08)
		if focus.FarIntensity <= 0.09 then
			focus.FocusDistance = 90
			focus.InFocusRadius = 190
			focus.Enabled = Client.Settings.Quality.DepthOfField
		end
	end
	Eclipse.update(dt, moment, shown, RegionConfig.get(region))
	Moon.update(dt, shown, Sky.Underground)
end

-- The hour the heavens show, which is always one of the night.
function Sky.clock(): number
	return Lighting.ClockTime
end

-- Jumps to the current profile at once (after travelling).
function Sky.settle()
	settled = false
end

function Sky.Init()
	-- Whatever a template place left behind would fight with this module
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end
	effects.Air = make("Atmosphere", "EclipseAir", Lighting, { Offset = 0.2 })
	effects.Sky = make("Sky", "EclipseSky", Lighting, { SunAngularSize = 0, MoonAngularSize = 17, StarCount = 3000, CelestialBodiesShown = true })
	effects.Grade = make("ColorCorrectionEffect", "EclipseGrade", Lighting, {})
	effects.Events = make("ColorCorrectionEffect", "EclipseEvents", Lighting, { Enabled = false })
	effects.Bloom = make("BloomEffect", "EclipseBloom", Lighting, { Intensity = 0.8, Size = 40, Threshold = 1.15 })
	effects.Rays = make("SunRaysEffect", "EclipseRays", Lighting, { Intensity = 0.05, Spread = 0.7 })
	effects.Focus = make("DepthOfFieldEffect", "EclipseFocus", Lighting, { FarIntensity = 0.08, NearIntensity = 0, FocusDistance = 90, InFocusRadius = 190 })
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	effects.Clouds = clouds or make("Clouds", "EclipseClouds", Workspace.Terrain, { Cover = 0.42, Density = 0.36 })
	Sky.Effects = effects
	-- The engine's own choice between soft and detailed lighting, where it exists
	pcall(function()
		(Lighting :: any).LightingStyle = Enum.LightingStyle.Realistic
	end)
	Eclipse.build()
	Moon.build()
	applyQuality()
	Client.Settings.QualityChanged:Connect(applyQuality)
end

return Sky
