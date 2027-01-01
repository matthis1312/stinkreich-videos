--!nonstrict
--[[
	Weather
	Rain, fog, ash, petals, wind, embers and storms. Which one it is follows from the shared
	clock, so everyone in a region stands in the same rain without a single message.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Weather = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local SLOT = 170 -- seconds one kind of weather lasts
local HEIGHT = 30

Weather.Kind = "Clear"
Weather.Strength = 0 -- 0..1, rises and falls slowly
Weather.Shelter = 0 -- 1 under a roof
Weather.Changed = Signal.new() -- (kind)

-- How each kind looks: particles above the camera, and what it does to the air
local curve, colors, TEX = Particles.curve, Particles.colors, Particles.Textures
local KINDS: { [string]: any } = {
	Clear = { Wind = 5 },
	Rain = {
		Wind = 14,
		Haze = 0.9,
		Density = 0.05,
		Dim = 0.82,
		Cover = 0.86,
		Emitters = {
			{
				Rate = 420,
				Texture = TEX.Spark,
				Color = colors(rgb(176, 190, 236)),
				Size = curve({ { 0, 0.5 }, { 1, 0.5 } }),
				Squash = curve({ { 0, 2.6 }, { 1, 2.6 } }),
				Transparency = curve({ { 0, 0.72 }, { 1, 0.62 } }),
				Lifetime = NumberRange.new(0.62, 0.78),
				Speed = NumberRange.new(74, 88),
				SpreadAngle = Vector2.new(2, 2),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				LightEmission = 0.25,
				LightInfluence = 0.6,
			},
		},
	},
	Fog = { Wind = 3, Haze = 2.4, Density = 0.16, Dim = 0.9, Cover = 0.7, Mist = 9 },
	Ash = {
		Wind = 7,
		Haze = 0.6,
		Density = 0.04,
		Dim = 0.92,
		Cover = 0.72,
		Emitters = {
			{
				Rate = 60,
				Texture = TEX.Smoke,
				Color = colors(rgb(196, 190, 206), rgb(112, 106, 122)),
				Size = curve({ { 0, 0.24 }, { 1, 0.16 } }),
				Transparency = curve({ { 0, 1 }, { 0.1, 0.2 }, { 0.9, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(7, 10),
				Speed = NumberRange.new(3, 6),
				SpreadAngle = Vector2.new(28, 28),
				RotSpeed = NumberRange.new(-60, 60),
				Acceleration = V3(1.6, 0, 0.6),
				LightInfluence = 1,
			},
			{
				Rate = 9,
				Texture = TEX.Spark,
				Color = colors(rgb(255, 176, 96), rgb(255, 84, 40)),
				Size = curve({ { 0, 0.2 }, { 1, 0 } }),
				Transparency = curve({ { 0, 1 }, { 0.15, 0.1 }, { 1, 1 } }),
				Lifetime = NumberRange.new(5, 8),
				Speed = NumberRange.new(3, 7),
				SpreadAngle = Vector2.new(40, 40),
				Acceleration = V3(2, 0.4, 0.8),
				LightEmission = 1,
				LightInfluence = 0,
			},
		},
	},
	Petals = {
		Wind = 9,
		Cover = 0.4,
		Emitters = {
			{
				Rate = 46,
				Texture = TEX.Spark,
				Color = colors(rgb(255, 196, 226), rgb(206, 160, 255)),
				Size = curve({ { 0, 0.34 }, { 1, 0.26 } }),
				Squash = curve({ { 0, -0.5 }, { 0.5, 0.4 }, { 1, -0.5 } }),
				Transparency = curve({ { 0, 1 }, { 0.08, 0.1 }, { 0.9, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(7, 11),
				Speed = NumberRange.new(3, 6),
				SpreadAngle = Vector2.new(36, 36),
				RotSpeed = NumberRange.new(-120, 120),
				Acceleration = V3(2.4, 0, 1),
				LightEmission = 0.4,
				LightInfluence = 0.4,
			},
		},
	},
	Wind = {
		Wind = 30,
		Cover = 0.5,
		Streaks = 14,
		Emitters = {
			{
				Rate = 26,
				Texture = TEX.Spark,
				Color = colors(rgb(255, 244, 214), rgb(214, 230, 255)),
				Size = curve({ { 0, 0.26 }, { 1, 0.18 } }),
				Transparency = curve({ { 0, 1 }, { 0.1, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(4, 6),
				Speed = NumberRange.new(4, 9),
				SpreadAngle = Vector2.new(50, 50),
				RotSpeed = NumberRange.new(-180, 180),
				Acceleration = V3(13, 1, 4),
				LightEmission = 0.4,
				LightInfluence = 0.5,
			},
		},
	},
	Embers = {
		Wind = 8,
		Haze = 0.3,
		Cover = 0.8,
		Rising = true,
		Emitters = {
			{
				Rate = 52,
				Texture = TEX.Spark,
				Color = colors(rgb(255, 170, 255), rgb(190, 70, 255)),
				Size = curve({ { 0, 0 }, { 0.2, 0.26 }, { 1, 0 } }),
				Transparency = curve({ { 0, 0.3 }, { 1, 0.4 } }),
				Lifetime = NumberRange.new(5, 9),
				Speed = NumberRange.new(3, 8),
				SpreadAngle = Vector2.new(30, 30),
				Acceleration = V3(0.8, 1.2, 0.3),
				LightEmission = 1,
				LightInfluence = 0,
			},
		},
	},
	Storm = {
		Wind = 34,
		Haze = 1.4,
		Density = 0.07,
		Dim = 0.7,
		Cover = 0.95,
		Lightning = true,
		Streaks = 8,
		Emitters = {
			{
				Rate = 240,
				Texture = TEX.Spark,
				Color = colors(rgb(206, 150, 255)),
				Size = curve({ { 0, 0.46 }, { 1, 0.46 } }),
				Squash = curve({ { 0, 2.4 }, { 1, 2.4 } }),
				Transparency = curve({ { 0, 0.66 }, { 1, 0.6 } }),
				Lifetime = NumberRange.new(0.6, 0.76),
				Speed = NumberRange.new(70, 84),
				SpreadAngle = Vector2.new(5, 5),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				LightEmission = 0.5,
				LightInfluence = 0.3,
			},
		},
	},
}

local carrier: BasePart
local emitters: { [string]: { ParticleEmitter } } = {}
local mist: ParticleEmitter
local region = ""
local nextBolt = 0
local nextStreak = 0
local roof = 0
local random = Random.new()

--------------------------------------------------------------------------------
-- WHICH WEATHER
--------------------------------------------------------------------------------
local function pick(id: string, slot: number): string
	local weights = RegionConfig.get(id).Weather
	local names, total = {}, 0
	for name, weight in weights do
		table.insert(names, name)
		total += weight
	end
	table.sort(names)
	local seed = slot * 7919
	for index = 1, #id do
		seed += string.byte(id, index) * index * 31
	end
	local value = Random.new(seed):NextNumber() * total
	for _, name in names do
		value -= weights[name]
		if value <= 0 then
			return name
		end
	end
	return "Clear"
end

-- Weather of a region now, and how far into its slot we are (0..1).
function Weather.at(id: string): (string, number)
	local time = Workspace:GetServerTimeNow() + (Workspace:GetAttribute("ClockOffset") or 0)
	local slot = math.floor(time / SLOT)
	return pick(id, slot), time / SLOT - slot
end

-- Lets the weather bend the light profile before the sky shows it.
function Weather.tint(goal: { [string]: any })
	local kind = KINDS[Weather.Kind]
	local strength = Weather.Strength
	goal.Haze += (kind.Haze or 0) * strength
	goal.Density += (kind.Density or 0) * strength
	local dim = 1 + ((kind.Dim or 1) - 1) * strength
	goal.Brightness *= dim
	goal.Stars *= dim * dim
end

--------------------------------------------------------------------------------
-- PARTICLES
--------------------------------------------------------------------------------
local function build(name: string): { ParticleEmitter }
	local list = emitters[name]
	if not list then
		list = {}
		for index, style in KINDS[name].Emitters or {} do
			local emitter: any = Instance.new("ParticleEmitter")
			emitter.Name = name .. index
			for key, value in style do
				emitter[key] = value
			end
			emitter.EmissionDirection = if KINDS[name].Rising then Enum.NormalId.Top else Enum.NormalId.Bottom
			emitter.Shape = Enum.ParticleEmitterShape.Box
			emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			emitter.WindAffectsDrag = false
			emitter:SetAttribute("Full", style.Rate)
			emitter.Rate = 0
			emitter.Enabled = false
			emitter.Parent = carrier
			list[index] = emitter
		end
		emitters[name] = list
	end
	return list
end

local function setRate(emitter: ParticleEmitter, rate: number)
	local on = rate > 0.2
	if emitter.Enabled ~= on then
		emitter.Enabled = on
	end
	if on and math.abs(emitter.Rate - rate) > math.max(rate * 0.06, 0.2) then
		emitter.Rate = rate
	end
end

local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Include
roofParams.IgnoreWater = true

-- A long thin line of moving air.
local function streak(camera: CFrame, wind: Vector3)
	local direction = wind.Unit
	local side = direction:Cross(Vector3.yAxis)
	local from = camera.Position + camera.LookVector * random:NextNumber(20, 70) + side * random:NextNumber(-44, 44) + V3(0, random:NextNumber(-4, 24), 0) - direction * 30
	local length = random:NextNumber(46, 80)
	local part = Client.Vfx.Pool.part("Block", rgb(226, 236, 255), V3(0.08, 0.08, 1), CFrame.new(from), 1)
	if not part then
		return
	end
	local phase = random:NextNumber() * 6
	Client.Vfx.Shapes.animate(random:NextNumber(0.9, 1.5), function(alpha)
		local head = from + direction * length * alpha + V3(0, math.sin(alpha * 5 + phase) * 2.4, 0)
		part.Size = V3(0.07, 0.07, 10 * math.sin(alpha * math.pi) + 0.1)
		part.CFrame = CFrame.lookAlong(head, direction + V3(0, math.cos(alpha * 5 + phase) * 0.16, 0))
		part.Transparency = 1 - 0.34 * math.sin(alpha * math.pi)
	end, function()
		Client.Vfx.Pool.release(part)
	end)
end

local function thunder(camera: CFrame)
	local angle = random:NextNumber() * math.pi * 2
	local distance = random:NextNumber(260, 620)
	local ground = camera.Position + V3(math.cos(angle) * distance, -40, math.sin(angle) * distance)
	local top = ground + V3(random:NextNumber(-60, 60), 360, random:NextNumber(-60, 60))
	local color = if region == "VoidLands" then rgb(214, 130, 255) else rgb(190, 214, 255)
	Client.Vfx.Shapes.lightning(top, ground, color, { Duration = 0.34, Width = 3.4, Segments = 12, Jitter = 26, Branches = 3 })
	Client.Sky.flash(random:NextNumber(0.5, 0.95))
	-- Sound takes its time
	task.delay(distance / 480, function()
		Client.Audio.play("Thunder", { Volume = math.clamp(1.25 - distance / 800, 0.35, 1) })
	end)
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
function Weather.Update(dt: number)
	local camera = Client.Camera.CFrame
	local quality = Client.Settings.Quality
	local id = Client.Sky.Region or "FallenKingdom"
	if id ~= region then
		region = id
		-- A new place starts with its own weather, not with the last one's
		Weather.Strength = math.min(Weather.Strength, 0.3)
	end
	local kind, progress = Weather.at(id)
	if kind ~= Weather.Kind and Weather.Strength <= 0.02 then
		Weather.Kind = kind
		Weather.Changed:Fire(kind)
	end
	-- Swells and fades at the edges of its slot
	local goal = if kind ~= Weather.Kind then 0 else math.clamp(math.min(progress, 1 - progress) * 9, 0, 1)
	Weather.Strength += math.clamp(goal - Weather.Strength, -dt * 0.28, dt * 0.16)

	roof -= dt
	if roof <= 0 then
		roof = 0.35
		roofParams.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
		local covered = Client.Sky.Underground or Workspace:Raycast(camera.Position, V3(0, 90, 0), roofParams) ~= nil
		Weather.Shelter = if covered then 1 else 0
	end

	local style = KINDS[Weather.Kind]
	local open = 1 - Weather.Shelter
	local velocity = if Client.Movement.Root then Client.Movement.Root.AssemblyLinearVelocity else Vector3.zero
	local lead = V3(velocity.X, 0, velocity.Z) * 0.5
	carrier.CFrame = CFrame.new(camera.Position + camera.LookVector * 12 + lead + V3(0, if style.Rising then -12 else HEIGHT, 0))
	for name, list in emitters do
		if name ~= Weather.Kind then
			for _, emitter in list do
				setRate(emitter, 0)
			end
		end
	end
	for _, emitter in build(Weather.Kind) do
		setRate(emitter, emitter:GetAttribute("Full") * Weather.Strength * quality.Weather * open)
	end
	setRate(mist, (style.Mist or 0) * Weather.Strength * quality.Weather)

	local wind = V3(1, 0, 0.35).Unit * ((style.Wind - 4) * Weather.Strength + 4) * (0.8 + 0.3 * math.noise(os.clock() * 0.12, 4.2))
	if (Workspace.GlobalWind - wind).Magnitude > 0.6 then
		Workspace.GlobalWind = wind
	end
	local clouds = Client.Sky.Effects and Client.Sky.Effects.Clouds
	if clouds then
		clouds.Cover = MathUtil.approach(clouds.Cover, 0.42 + ((style.Cover or 0.42) - 0.42) * Weather.Strength, 0.4, dt)
	end
	if Weather.Strength > 0.3 and open > 0 then
		local clock = os.clock()
		if style.Streaks and clock > nextStreak then
			nextStreak = clock + 1 / (style.Streaks * quality.Weather * Weather.Strength)
			streak(camera, wind)
		end
		if style.Lightning and clock > nextBolt then
			nextBolt = clock + random:NextNumber(5, 15)
			thunder(camera)
		end
	end
end

function Weather.Init()
	local part = Instance.new("Part")
	part.Name = "Weather"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = V3(96, 1, 96)
	part.Parent = Client.Vfx.Pool.Folder
	carrier = part
	mist = Particles.create(carrier, "Mist", { Rate = 0, EmissionDirection = Enum.NormalId.Bottom, Speed = NumberRange.new(3, 6) })
	mist.Enabled = false
	nextBolt = os.clock() + 6
end

Weather.Kinds = KINDS

return Weather
