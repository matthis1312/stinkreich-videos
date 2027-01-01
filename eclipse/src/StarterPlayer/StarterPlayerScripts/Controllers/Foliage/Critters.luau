--!nonstrict
--[[
	Critters
	Small lives that have nothing to do with the player: moths and glowflies in the forest,
	crows on the moor that take off when someone walks up, sparks of crystal light below.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent)
local Particles = require(ReplicatedStorage.Modules.Particles)

local Critters = {}

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB

local folder: Folder
local moths: { any } = {}
local crows: { any } = {}
local flies: ParticleEmitter
local carrier: BasePart
local random = Random.new()
local nextFlock = 0

local MOTHS: { [string]: { Color: Color3, Count: number, Glow: boolean } } = {
	CelestialForest = { Color = rgb(150, 244, 255), Count = 7, Glow = true },
	SkyKingdom = { Color = rgb(255, 240, 206), Count = 6, Glow = false },
	FallenKingdom = { Color = rgb(150, 140, 176), Count = 3, Glow = false },
	VoidLands = { Color = rgb(220, 100, 255), Count = 4, Glow = true },
}
local FLIES: { [string]: { Rate: number, Color: ColorSequence } } = {
	CelestialForest = { Rate = 9, Color = ColorSequence.new(rgb(170, 255, 210), rgb(120, 220, 255)) },
	FallenKingdom = { Rate = 3, Color = ColorSequence.new(rgb(255, 224, 150)) },
	ForgottenDepths = { Rate = 6, Color = ColorSequence.new(rgb(110, 224, 255)) },
	VoidLands = { Rate = 4, Color = ColorSequence.new(rgb(230, 130, 255)) },
	SkyKingdom = { Rate = 3, Color = ColorSequence.new(rgb(255, 236, 180)) },
}

local function bit(shape: string, size: Vector3, color: Color3): BasePart
	local part: any = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CFrame = CF(0, -500, 0)
	part.Parent = folder
	return part
end

--------------------------------------------------------------------------------
-- MOTHS
--------------------------------------------------------------------------------
local function stepMoths(dt: number, camera: Vector3, style: any)
	local clock = os.clock()
	local wanted = if style and Client.Settings.Quality.Foliage > 0 and Client.Weather.Strength * (if Client.Weather.Kind == "Rain" or Client.Weather.Kind == "Storm" then 1 else 0) < 0.4 then style.Count else 0
	while #moths < wanted do
		table.insert(moths, { Left = bit("Block", V3(0.42, 0.03, 0.34), style.Color), Right = bit("Block", V3(0.42, 0.03, 0.34), style.Color), Spot = camera + V3(random:NextNumber(-26, 26), random:NextNumber(0, 4), random:NextNumber(-26, 26)), Seed = random:NextNumber(0, 90), Yaw = 0 })
	end
	for index = #moths, 1, -1 do
		local moth = moths[index]
		if index > wanted then
			moth.Left:Destroy()
			moth.Right:Destroy()
			table.remove(moths, index)
			continue
		end
		local seed = moth.Seed
		local drift = V3(math.noise(clock * 0.3, seed) * 9, math.noise(clock * 0.7, seed + 30) * 5 + math.sin(clock * 5 + seed) * 1.2, math.noise(clock * 0.3, seed + 60) * 9)
		moth.Spot += drift * dt
		local offset = moth.Spot - camera
		if offset.Magnitude > 42 then
			moth.Spot = camera + V3(random:NextNumber(-30, 30), random:NextNumber(-2, 4), random:NextNumber(-30, 30))
		elseif offset.Y < -5 or offset.Y > 9 then
			moth.Spot += V3(0, (1 - offset.Y) * dt * 0.6, 0)
		end
		moth.Yaw = math.atan2(-drift.X, -drift.Z)
		local beat = math.sin(clock * 21 + seed) * 1.05
		local body = CF(moth.Spot) * A(0, moth.Yaw, 0)
		moth.Left.CFrame = body * A(0, 0, beat) * CF(-0.22, 0, 0)
		moth.Right.CFrame = body * A(0, 0, -beat) * CF(0.22, 0, 0)
		for _, wing in { moth.Left, moth.Right } do
			if wing.Color ~= style.Color then
				wing.Color = style.Color
			end
			local material = if style.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
			if wing.Material ~= material then
				wing.Material = material
			end
		end
	end
end

--------------------------------------------------------------------------------
-- CROWS
--------------------------------------------------------------------------------
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function land(camera: Vector3)
	local angle = random:NextNumber() * math.pi * 2
	local center = camera + V3(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(38, 60)
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	for _ = 1, random:NextInteger(2, 4) do
		local spot = center + V3(random:NextNumber(-7, 7), 30, random:NextNumber(-7, 7))
		local hit = Workspace:Raycast(spot, V3(0, -70, 0), params)
		if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.6 then
			local dark = rgb(24, 22, 32)
			table.insert(crows, {
				Body = bit("Block", V3(0.42, 0.42, 1.1), dark),
				Beak = bit("Wedge", V3(0.16, 0.18, 0.36), rgb(74, 66, 60)),
				Left = bit("Block", V3(0.95, 0.06, 0.6), dark),
				Right = bit("Block", V3(0.95, 0.06, 0.6), dark),
				Spot = hit.Position + V3(0, 0.45, 0),
				Yaw = random:NextNumber(0, 6),
				Phase = random:NextNumber(0, 6),
				Flying = false,
				Speed = Vector3.zero,
				Age = 0,
			})
		end
	end
end

local function dismiss(crow: any)
	for _, name in { "Body", "Beak", "Left", "Right" } do
		crow[name]:Destroy()
	end
end

local function stepCrows(dt: number, camera: Vector3, region: string)
	local clock = os.clock()
	local root = Client.Movement.Root
	local feet = if root then root.Position else camera
	if region == "FallenKingdom" and #crows == 0 and clock > nextFlock and Client.Settings.Quality.Foliage > 0 and not Client.State.attribute("InCombat") then
		nextFlock = clock + random:NextNumber(25, 50)
		land(camera)
	end
	for index = #crows, 1, -1 do
		local crow = crows[index]
		crow.Age += dt
		local gap = crow.Spot - feet
		if not crow.Flying and gap.Magnitude < 17 then
			-- One takes off, the rest follow
			for _, other in crows do
				if not other.Flying and (other.Spot - crow.Spot).Magnitude < 20 then
					other.Flying = true
					local away = V3(other.Spot.X - feet.X, 0, other.Spot.Z - feet.Z)
					other.Speed = (if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis) * random:NextNumber(13, 19) + V3(random:NextNumber(-4, 4), random:NextNumber(9, 13), random:NextNumber(-4, 4))
				end
			end
			Client.Audio.at("Crow", crow.Spot)
		end
		if gap.Magnitude > 170 or (crow.Flying and crow.Spot.Y - feet.Y > 90) then
			dismiss(crow)
			table.remove(crows, index)
			continue
		end
		local beat, tilt = 0.12, 0
		if crow.Flying then
			crow.Spot += crow.Speed * dt
			crow.Yaw = math.atan2(-crow.Speed.X, -crow.Speed.Z)
			beat = math.sin(clock * 17 + crow.Phase) * 0.95
			tilt = 0.35
		else
			-- Pecking, looking around
			tilt = if math.noise(clock * 0.7, crow.Phase) > 0.22 then -0.75 + math.sin(clock * 9) * 0.2 else 0.15
			if math.noise(clock * 0.3, crow.Phase + 9) > 0.35 then
				crow.Yaw += dt * 1.6
			end
			beat = -1.25
		end
		local body = CF(crow.Spot) * A(0, crow.Yaw, 0) * A(tilt, 0, 0)
		crow.Body.CFrame = body
		crow.Beak.CFrame = body * CF(0, 0.05, -0.7)
		crow.Left.CFrame = body * CF(-0.2, 0.1, 0.05) * A(0, 0, beat) * CF(-0.45, 0, 0)
		crow.Right.CFrame = body * CF(0.2, 0.1, 0.05) * A(0, 0, -beat) * CF(0.45, 0, 0)
	end
end

function Critters.update(dt: number, camera: Vector3)
	local region = Client.Sky.Region or "FallenKingdom"
	stepMoths(dt, camera, MOTHS[region])
	stepCrows(dt, camera, region)
	-- Glowflies come out at night, and stay out all day where it is always dark
	local style = FLIES[region]
	local dark = if region == "ForgottenDepths" or region == "VoidLands" then 1 else 1 - Client.Sky.Moment.Day * 0.8
	local rate = if style then style.Rate * dark * Client.Settings.Quality.Particles else 0
	carrier.CFrame = CF(camera + Client.Camera.forward() * 14)
	if math.abs(flies.Rate - rate) > 0.3 then
		flies.Rate = rate
		flies.Enabled = rate > 0.2
	end
	if style and flies.Color ~= style.Color then
		flies.Color = style.Color
	end
end

function Critters.build(parent: Folder)
	folder = parent
	carrier = bit("Block", V3(70, 12, 70), rgb(0, 0, 0))
	carrier.Transparency = 1
	carrier.Name = "Glowflies"
	flies = Particles.create(carrier, "Motes", { Rate = 0, Shape = Enum.ParticleEmitterShape.Box })
	flies.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	nextFlock = os.clock() + 4
end

return Critters
