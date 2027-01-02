--!nonstrict
--[[
	Sky
	Light, air, the sleeping sun, clouds on threads and the rainbow. All of it follows how
	colourful the land is: over a grey place hangs paper-white haze, over a painted one the
	air has a colour of its own.
]]
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Districts = require(ReplicatedStorage.Configurations.Districts)
local Hues = require(ReplicatedStorage.Configurations.Hues)

local Sky = {}

Sky.Awake = false -- the sun has opened its eyes

local rgb = Color3.fromRGB
local A = CFrame.Angles
local sin = math.sin

-- Air, its far end, ambient light, hour
local MOODS: { [string]: any } = {
	Village = { Air = rgb(214, 232, 255), Far = rgb(255, 222, 190), Ambient = rgb(138, 132, 150), Hour = 15.1, Glow = 0.5 },
	Meadow = { Air = rgb(206, 242, 226), Far = rgb(255, 240, 190), Ambient = rgb(132, 140, 138), Hour = 14.7, Glow = 0.5 },
	Bay = { Air = rgb(190, 228, 255), Far = rgb(226, 246, 255), Ambient = rgb(128, 138, 158), Hour = 14.5, Glow = 0.5 },
	Hills = { Air = rgb(255, 220, 190), Far = rgb(255, 186, 140), Ambient = rgb(148, 128, 128), Hour = 15.9, Glow = 0.7 },
	Isles = { Air = rgb(198, 184, 255), Far = rgb(255, 190, 224), Ambient = rgb(126, 114, 166), Hour = 16.7, Glow = 1 },
}
local GREY = { Air = rgb(240, 236, 228), Far = rgb(250, 246, 238), Ambient = rgb(140, 138, 142) }
local INKY = rgb(150, 140, 190)

local own = Players.LocalPlayer
local clock = 0
local air: Atmosphere
local tone: ColorCorrectionEffect
local bloom: BloomEffect
local now = { Air = GREY.Air, Far = GREY.Far, Ambient = GREY.Ambient, Hour = 15.1, Level = 0, Glow = 0.4, Ink = 0 }
local clouds: { any } = {}
local nextCloud = 0
local bands: { any } = {}
local sun: any = nil

--------------------------------------------------------------------------------
-- RAINBOW
--------------------------------------------------------------------------------
local function band(model: Model)
	local entry = { Model = model, Name = model:GetAttribute("Band"), Hue = model:GetAttribute("Hue"), Parts = {}, Share = 0, Drawn = -1 }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			table.insert(entry.Parts, part)
			part.CastShadow = false
		end
	end
	-- From the left foot to the right one
	table.sort(entry.Parts, function(a, b)
		return a.Position.X < b.Position.X
	end)
	table.insert(bands, entry)
end

local function drawBands(dt: number)
	for _, entry in bands do
		local lit = Client.State.World:GetAttribute("Band_" .. entry.Name) == true
		entry.Share = math.clamp(entry.Share + (if lit then dt / 2.4 else -dt / 4), 0, 1)
		local count = math.floor(entry.Share * #entry.Parts + 0.5)
		if count == entry.Drawn then
			continue
		end
		local color = Hues.List[entry.Hue].Main
		for index, part in entry.Parts do
			local on = index <= count
			if entry.Drawn < 0 or on ~= (index <= entry.Drawn) then
				part.Color = if on then color else rgb(214, 210, 204)
				part.Transparency = if on then 0.12 else 0.84
				part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
		entry.Drawn = count
	end
end

--------------------------------------------------------------------------------
-- SUN AND CLOUDS
--------------------------------------------------------------------------------
local function findSun(model: Model)
	sun = { Model = model, Parts = {}, Level = -1 }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" and part.Name ~= "Hub" then
			table.insert(sun.Parts, { Part = part, Own = part.Color, Grey = Hues.sketch(part.Color), Name = part.Name })
		end
	end
end

local function drawSun(level: number)
	if not sun then
		return
	end
	local awake = level > (if Sky.Awake then 0.42 else 0.5) or Client.State.clock() < (Client.State.World:GetAttribute("RainbowUntil") or 0)
	local shown = math.floor(math.clamp(level * 1.5, 0, 1) * 12) / 12
	if awake == sun.Awake and shown == sun.Level then
		return
	end
	if awake and sun.Awake == false then
		Client.Sounds.play("SunRises")
	end
	sun.Awake, sun.Level, Sky.Awake = awake, shown, awake
	for _, entry in sun.Parts do
		if entry.Name == "Ink_Sketch" then
			entry.Part.Transparency = if awake then 1 else 0
		elseif string.find(entry.Name, "_Bloom") then
			entry.Part.Transparency = if awake then 0 else 1
		elseif entry.Name == "Fix" then
			entry.Part.Color = entry.Grey:Lerp(entry.Own, shown)
		end
	end
end

local function cloud(model: Model)
	local pivot = model:GetPivot()
	local entry = { Pivot = pivot, Parts = {}, Offsets = {}, Seed = pivot.X * 0.01 + pivot.Z * 0.013 }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" then
			table.insert(entry.Parts, part)
			table.insert(entry.Offsets, pivot:ToObjectSpace(part.CFrame))
		end
	end
	table.insert(clouds, entry)
end

-- They swing on their threads, as if somebody had just hung them up
local function swing(dt: number)
	nextCloud -= dt
	if nextCloud > 0 then
		return
	end
	nextCloud = if Client.Settings.Quality > 1 then 0.03 else 0.06 -- they are slow and far away
	local parts, frames = {}, {}
	for _, entry in clouds do
		local t = clock * 0.24 + entry.Seed
		local base = entry.Pivot * CFrame.new(sin(t) * 9, sin(t * 2.3) * 1.3, 0) * A(0, 0, math.cos(t) * 0.035)
		for index, part in entry.Parts do
			table.insert(parts, part)
			table.insert(frames, base * entry.Offsets[index])
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function each(tag: string, found: (Model) -> ())
	local known = {}
	local function look(model: Instance)
		if not known[model] and model:IsDescendantOf(Workspace) then
			known[model] = true
			found(model :: Model)
		end
	end
	for _, model in CollectionService:GetTagged(tag) do
		look(model)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(model)
		task.delay(0.5, look, model) -- its parts arrive with it
	end)
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
function Sky.Init()
	for _, item in Lighting:GetChildren() do
		if item:IsA("PostEffect") or item:IsA("Atmosphere") or item:IsA("Sky") then
			item:Destroy()
		end
	end
	air = Instance.new("Atmosphere")
	air.Density = 0.3
	air.Offset = 0
	air.Glare = 0
	air.Haze = 2
	air.Color = GREY.Air
	air.Decay = GREY.Far
	air.Parent = Lighting
	local dome = Instance.new("Sky")
	dome.CelestialBodiesShown = false -- the sun here is made of paper
	dome.StarCount = 0
	dome.Parent = Lighting
	tone = Instance.new("ColorCorrectionEffect")
	tone.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.4
	bloom.Size = 22
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
	-- Shadows fall away from the paper sun in the south-west
	Lighting.ClockTime = 15.1
	for _, latitude in { 41, 6 } do
		Lighting.GeographicLatitude = latitude
		if Lighting:GetSunDirection().Z > 0 then
			break
		end
	end
end

function Sky.Start()
	each("RainbowBand", band)
	each("Sun", findSun)
	each("SkyCloud", cloud)
	local function adjust()
		local quality = Client.Settings.Quality
		Lighting.GlobalShadows = true
		bloom.Enabled = quality > 1
	end
	adjust()
	Client.Settings.Changed:Connect(adjust)
end

function Sky.Update(dt: number)
	clock += dt
	local name: any = own:GetAttribute("District") or "Village"
	local mood = MOODS[name]
	local level = math.clamp(Client.Land.levelAt(name) * 1.1, 0, 1)
	local step = math.min(1, dt * 0.9)
	now.Level += (level - now.Level) * step
	-- While the giant is about, ink gets into the air
	local inky = if Client.GreatBlot.Mode == "Fight" and name == "Village" then 0.55 else 0
	now.Ink += (inky - now.Ink) * step
	now.Air = now.Air:Lerp(GREY.Air:Lerp(mood.Air, level):Lerp(INKY, now.Ink), step)
	now.Far = now.Far:Lerp(GREY.Far:Lerp(mood.Far, level):Lerp(INKY, now.Ink), step)
	now.Ambient = now.Ambient:Lerp(GREY.Ambient:Lerp(mood.Ambient, level), step)
	now.Hour += (mood.Hour - now.Hour) * step
	now.Glow += (mood.Glow - now.Glow) * step
	air.Color, air.Decay = now.Air, now.Far
	air.Density = 0.34 - 0.06 * now.Level
	air.Haze = 2.6 - 1.2 * now.Level
	Lighting.ClockTime = now.Hour
	Lighting.Ambient = now.Ambient
	Lighting.OutdoorAmbient = now.Ambient:Lerp(rgb(190, 188, 200), 0.3)
	tone.Saturation = -0.04 + 0.16 * now.Level
	tone.Contrast = 0.03 + 0.05 * now.Level
	tone.Brightness = 0.02 - 0.03 * now.Ink
	bloom.Intensity = now.Glow
	drawBands(dt)
	local sum = 0
	for _, id in Districts.Order do
		sum += Client.Land.levelAt(id)
	end
	drawSun(sum / #Districts.Order)
	swing(dt)
end

return Sky
