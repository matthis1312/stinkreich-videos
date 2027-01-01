--!nonstrict
--[[
	Beacon
	Shows the way in the world itself instead of on the interface: a soft column of gold
	over the goal of the current quest and, now and then, a few sparks that fly ahead of the
	player. Gold is kept for this, so a glance is enough. In a fight both step back.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Client = require(script.Parent)
local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)

local Beacon = { Goal = nil :: Vector3?, Shown = 0, Flying = false }

local V3 = Vector3.new
local curve = Particles.curve
local NEAR, FAR = 30, 80 -- the column fades out on arrival
local EVERY, FLIGHT = 6, 2.4 -- seconds between two flights of sparks, and how long one takes

local navigator: any = nil
local low: Attachment, high: Attachment
local column: Beam
local wisp: Attachment
local trail: ParticleEmitter
local look, nextFlight = 0, 4
local flight: any = nil
local painted = -1

local function quiet(): boolean
	return Client.Settings.get("Guidance") == false
		or Client.State.attribute("InCombat") == true
		or Client.Bosses.Current ~= nil
		or Client.Cinematics.Playing ~= nil
		or not Client.State.isAlive()
end

local function survey(from: Vector3)
	local data = Client.State.Data
	if not data then
		Beacon.Goal = nil
		return
	end
	local _, _, spot = navigator.goal(data, from)
	Beacon.Goal = spot
	if spot then
		low.WorldPosition = spot - V3(0, 24, 0)
		-- Under a ceiling a short column has to do
		high.WorldPosition = spot + V3(0, if Client.Sky.Underground then 46 else 190, 0)
	end
end

local function fly(from: Vector3, goal: Vector3)
	flight = { Time = 0, From = from, Way = MathUtil.flatUnit(goal - from, Vector3.zAxis), Reach = math.min((goal - from).Magnitude - 8, 38) }
	wisp.WorldPosition = from
	trail.Enabled = true
	Beacon.Flying = true
end

local function stepFlight(dt: number)
	if not flight then
		return
	end
	flight.Time += dt
	local alpha = flight.Time / FLIGHT
	if alpha >= 1 then
		trail.Enabled = false
		flight = nil
		Beacon.Flying = false
		return
	end
	local eased = alpha * alpha * (3 - 2 * alpha)
	local side = flight.Way:Cross(Vector3.yAxis) * math.sin(alpha * 9) * 1.3
	local spot = flight.From + flight.Way * (4 + (flight.Reach - 4) * eased) + side
	local ground = Client.Vfx.Shapes.Ground.below(spot)
	wisp.WorldPosition = V3(spot.X, MathUtil.approach(wisp.WorldPosition.Y, ground.Y + 2.6 + math.sin(alpha * 7) * 0.6, 7, dt), spot.Z)
end

function Beacon.Update(dt: number)
	local root = Client.Movement.Root
	if not navigator or not root then
		return
	end
	look -= dt
	if look <= 0 then
		look = 0.5
		survey(root.Position)
	end
	local goal, calm = Beacon.Goal, not quiet()
	local distance = if goal then (goal - root.Position).Magnitude else 0
	local wanted = if goal and calm then math.clamp((distance - NEAR) / (FAR - NEAR), 0, 1) else 0
	Beacon.Shown = MathUtil.approach(Beacon.Shown, wanted, 2, dt)
	local strength = Beacon.Shown * (0.42 + 0.06 * math.sin(os.clock() * 1.1))
	if math.abs(strength - painted) > 0.008 then
		painted = strength
		column.Enabled = strength > 0.01
		column.Transparency = curve({ { 0, 1 }, { 0.14, 1 - strength }, { 0.45, 1 - strength * 0.6 }, { 1, 1 } })
		-- Far away a thin line would vanish between two pixels
		column.Width0 = math.clamp(distance * 0.03, 7, 34)
		column.Width1 = column.Width0
	end

	nextFlight -= dt
	if calm and goal and distance > NEAR + 15 and nextFlight <= 0 and not flight and Client.Movement.Mode == "Ground" then
		nextFlight = EVERY
		fly(root.Position, goal)
	elseif not calm and flight then
		flight.Time = FLIGHT
	end
	stepFlight(dt)
end

function Beacon.Init()
	local base = Instance.new("Part")
	base.Name = "Beacon"
	base.Anchored = true
	base.CanCollide, base.CanQuery, base.CanTouch, base.CastShadow = false, false, false, false
	base.Transparency = 1
	base.Size = Vector3.one
	base.CFrame = CFrame.identity
	base.Parent = Client.Vfx.Pool.Folder
	local function at(name: string): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.Parent = base
		return attachment
	end
	low, high, wisp = at("Low"), at("High"), at("Wisp")
	column = Instance.new("Beam")
	column.Attachment0, column.Attachment1 = low, high
	column.FaceCamera = true
	column.Texture = Particles.Textures.Glow
	column.TextureMode = Enum.TextureMode.Stretch
	column.TextureLength = 1
	column.TextureSpeed = 0
	column.Segments = 1
	column.LightEmission = 1
	column.LightInfluence = 0
	column.Color = ColorSequence.new(ColorConfig.Guide)
	column.Enabled = false
	column.Parent = low
	trail = Particles.create(wisp, "Sparkle", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), ColorConfig.Guide),
		Rate = 26,
		Lifetime = NumberRange.new(0.9, 1.7),
		Speed = NumberRange.new(0.2, 1),
		Size = curve({ { 0, 0.55 }, { 0.4, 0.34 }, { 1, 0 } }),
	})
	trail.Enabled = false
end

function Beacon.Start()
	local hud = StarterGui:FindFirstChild("HUD")
	local module = hud and hud:FindFirstChild("Navigator")
	navigator = if module then require(module) else nil
end

return Beacon
