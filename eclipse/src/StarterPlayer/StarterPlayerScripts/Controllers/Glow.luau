--!nonstrict
--[[
	Glow
	The magic in the air: soft halos around everything that shines, coloured light from
	crystals and mushrooms, sparks around them, beams of moonlight, drifting stardust.

	The world has far more glowing things than a device can light. Fixed numbers of halos,
	lights and beams (see SettingsConfig.Graphics) wander to whatever matters most from
	where the camera is, so the cost never grows with the world.

	They also lead the eye. Things to find and use come first and shine strongest, the
	player stands in a warm light of their own, and in a fight everything that is only
	pretty steps back (Glow.Focus), so that warnings and enemies own the picture.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)

local Glow = { Focus = 0, Count = { Sources = 0, Halos = 0, Lights = 0, Shafts = 0 } }

local V3 = Vector3.new
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local curve = Particles.curve
local PERIOD = 0.4 -- seconds between two looks around
local GRID = 52 -- studs between places a moonbeam may fall
local SHAFT = 78 -- length of a moonbeam

-- Near dust, far lights in the sky
local AIR: { [string]: { Rate: number, Sky: number, Near: ColorSequence, Far: ColorSequence } } = {
	FallenKingdom = { Rate = 9, Sky = 2.6, Near = ColorSequence.new(rgb(206, 190, 255), rgb(150, 196, 255)), Far = ColorSequence.new(rgb(186, 156, 255), rgb(255, 170, 226)) },
	CelestialForest = { Rate = 15, Sky = 3.4, Near = ColorSequence.new(rgb(150, 246, 255), rgb(206, 170, 255)), Far = ColorSequence.new(rgb(140, 236, 255), rgb(190, 150, 255)) },
	ForgottenDepths = { Rate = 9, Sky = 0, Near = ColorSequence.new(rgb(120, 220, 255), rgb(176, 150, 255)), Far = ColorSequence.new(rgb(120, 220, 255)) },
	SkyKingdom = { Rate = 9, Sky = 3.4, Near = ColorSequence.new(rgb(255, 232, 196), rgb(226, 190, 255)), Far = ColorSequence.new(rgb(255, 214, 240), rgb(176, 196, 255)) },
	VoidLands = { Rate = 9, Sky = 2.6, Near = ColorSequence.new(rgb(232, 130, 255), rgb(255, 130, 214)), Far = ColorSequence.new(rgb(206, 90, 255), rgb(255, 110, 206)) },
}

local sources: { [Instance]: any } = {}
local base: BasePart -- carries everything below
local dustBox: BasePart, skyBox: BasePart
local dust: ParticleEmitter, skyLights: ParticleEmitter
local halos: { any } = {}
local lamps: { any } = {}
local sparks: { any } = {}
local shafts: { any } = {}
local look, beamLook = 0, 0
local dimmed = 0 -- the focus that the halos were last painted for
local heroLight: PointLight, heroSpot: Attachment
local outline: Highlight

local function carrier(name: string, size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = size
	part.CFrame = CFrame.identity
	part.Parent = Client.Vfx.Pool.Folder
	return part
end

local function anchor(name: string): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Parent = base
	return attachment
end

--------------------------------------------------------------------------------
-- WHAT GLOWS
--------------------------------------------------------------------------------
local function add(instance: Instance)
	local lamp = if instance:IsA("Light") then instance else nil
	local part: any = if lamp then lamp.Parent else instance
	if not part or not part:IsA("BasePart") then
		return
	end
	local color = if lamp then lamp.Color else part.Color
	local size = part.Size
	sources[instance] = {
		Part = part,
		Lamp = lamp,
		Spot = part.Position,
		Color = color,
		Size = if lamp then math.clamp(lamp.Range * 0.28, 4, 12) else math.clamp(math.max(size.X, size.Y, size.Z) * 2.1, 2.6, 13),
		Interest = lamp ~= nil and lamp:GetAttribute("Interest") == true,
		Distance = 0,
		Score = 0,
	}
end

-- Lets slots that lost their source take the ones that have none yet; the rest stays put.
local function assign(slots: { any }, chosen: { any }, count: number, take: (any, any) -> (), drop: (any) -> ())
	local wanted: { [any]: boolean } = {}
	for index = 1, math.min(count, #chosen) do
		wanted[chosen[index]] = true
	end
	local free = {}
	for _, slot in slots do
		if slot.Source and wanted[slot.Source] then
			wanted[slot.Source] = nil
		else
			if slot.Source then
				slot.Source = nil
				drop(slot)
			end
			table.insert(free, slot)
		end
	end
	for index = 1, math.min(count, #chosen) do
		local source = chosen[index]
		if wanted[source] then
			local slot = table.remove(free)
			if not slot then
				break
			end
			slot.Source = source
			take(slot, source)
		end
	end
end

--------------------------------------------------------------------------------
-- SLOTS
--------------------------------------------------------------------------------
local function newHalo(): any
	local at = anchor("Halo")
	local emitter = Particles.create(at, "Aura")
	emitter.Enabled = false
	return { At = at, Emitter = emitter }
end
-- Pale light would wash everything out long before a coloured one does
local function paintHalo(slot: any)
	local color, strength = slot.Source.Color, 0.34
	if not slot.Source.Interest then
		strength = (0.24 - 0.12 * math.min(color.R, color.G, color.B)) * (1 - 0.55 * dimmed)
	end
	slot.Emitter.Transparency = curve({ { 0, 1 }, { 0.35, 1 - strength }, { 0.65, 1 - strength }, { 1, 1 } })
end
local function takeHalo(slot: any, source: any)
	local emitter, size = slot.Emitter, source.Size
	slot.At.WorldPosition = source.Spot
	emitter:Clear()
	emitter.Color = ColorSequence.new(source.Color:Lerp(WHITE, 0.12), source.Color)
	if source.Interest then
		size *= 1.25
	end
	emitter.Size = curve({ { 0, size * 0.85 }, { 0.5, size }, { 1, size * 0.85 } })
	emitter.ZOffset = math.min(size * 0.25, 2)
	paintHalo(slot)
	emitter.Enabled = true
end
local function dropHalo(slot: any)
	slot.Emitter.Enabled = false
end

local function newLamp(): any
	local at = anchor("GlowLight")
	local light = Instance.new("PointLight")
	light.Brightness = 0
	light.Enabled = false
	light.Parent = at
	return { At = at, Light = light }
end
local function takeLamp(slot: any, source: any)
	slot.At.WorldPosition = source.Spot
	slot.Light.Color = source.Color
	slot.Light.Range = math.clamp(10 + source.Size * 1.3, 12, 26)
	slot.Light.Brightness = 0
	slot.Light.Enabled = true
end
local function dropLamp(slot: any)
	slot.Light.Enabled = false
end

local function newSpark(): any
	local at = anchor("Sparks")
	local emitter = Particles.create(at, "Sparkle")
	emitter.Enabled = false
	return { At = at, Emitter = emitter }
end
local function takeSpark(slot: any, source: any)
	local emitter = slot.Emitter
	slot.At.WorldPosition = source.Spot
	emitter.Color = ColorSequence.new(source.Color:Lerp(WHITE, 0.45), source.Color)
	emitter.Size = curve({ { 0, 0 }, { 0.5, 0.3 }, { 1, 0 } })
	emitter.Lifetime = NumberRange.new(1.4, 2.8)
	emitter.Speed = NumberRange.new(0.8, 2.2)
	-- Lamps send their sparks up, crystals all around them
	emitter.Acceleration = V3(0, if source.Color.R > source.Color.B then 1.1 else 0.2, 0)
	emitter.Rate = 2.2 * Client.Settings.Quality.Particles
	emitter.Enabled = true
end
local function dropSpark(slot: any)
	slot.Emitter.Enabled = false
end

local function newShaft(): any
	local low, high = anchor("BeamLow"), anchor("BeamHigh")
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = low, high
	beam.FaceCamera = true
	-- A round glow pulled long has soft edges on every side
	beam.Texture = Particles.Textures.Glow
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureLength = 1
	beam.TextureSpeed = 0
	beam.Segments = 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(1)
	beam.Enabled = false
	beam.Parent = low
	return { Low = low, High = high, Beam = beam, Amount = 0, Goal = 0, Last = -1 }
end

local function resize(list: { any }, count: number, create: () -> any)
	while #list < count do
		table.insert(list, create())
	end
	while #list > count do
		local slot = table.remove(list)
		for _, value in slot do
			if typeof(value) == "Instance" and value:IsA("Attachment") then
				value:Destroy()
			end
		end
	end
end

local function applyQuality()
	local quality = Client.Settings.Quality
	resize(halos, quality.Halos, newHalo)
	resize(lamps, quality.GlowLights, newLamp)
	resize(sparks, math.floor(quality.Halos / 8), newSpark)
	resize(shafts, quality.Shafts, newShaft)
	look, beamLook = 0, 0
end

--------------------------------------------------------------------------------
-- LOOKING AROUND
--------------------------------------------------------------------------------
local function byScore(a: any, b: any): boolean
	return a.Score < b.Score
end

local function survey(eye: Vector3)
	local quality = Client.Settings.Quality
	local reach = quality.EffectDistance * 1.5
	local near, total = {}, 0
	for _, source in sources do
		total += 1
		local distance = (source.Spot - eye).Magnitude
		if distance < reach and (not source.Lamp or source.Lamp.Enabled) and source.Part.Transparency < 1 then
			source.Distance = distance
			-- A large window far away counts as much as a small lamp nearby
			source.Score = distance / (source.Size + 3) * (if source.Interest then 0.35 else 1)
			-- Waystones change their colour; the slot is painted again
			if source.Lamp and source.Lamp.Color ~= source.Color then
				source.Color = source.Lamp.Color
				for _, slot in halos do
					if slot.Source == source then
						takeHalo(slot, source)
					end
				end
			end
			table.insert(near, source)
		end
	end
	table.sort(near, byScore)
	assign(halos, near, quality.Halos, takeHalo, dropHalo)

	local unlit, magical = {}, {}
	for _, source in near do
		if source.Distance < 70 and #magical < #sparks then
			table.insert(magical, source)
		end
		if not source.Lamp and source.Distance < 110 and #unlit < #lamps then
			local crowded = false
			for _, other in unlit do
				if (other.Spot - source.Spot).Magnitude < 13 then
					crowded = true
					break
				end
			end
			if not crowded then
				table.insert(unlit, source)
			end
		end
	end
	assign(lamps, unlit, #lamps, takeLamp, dropLamp)
	assign(sparks, magical, #sparks, takeSpark, dropSpark)
	local count = Glow.Count
	count.Sources, count.Halos, count.Lights = total, math.min(#near, #halos), #unlit
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true

-- Moonbeams stand on fixed places of the world, chosen by chance but always the same.
local function placeShafts(eye: Vector3)
	if #shafts == 0 then
		return
	end
	local direction = Lighting:GetMoonDirection()
	local places: { [string]: Vector3 } = {}
	if not Client.Sky.Underground and direction.Y > 0.2 then
		params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
		local cx, cz = math.floor(eye.X / GRID + 0.5), math.floor(eye.Z / GRID + 0.5)
		local found = 0
		for ring = 1, 3 do
			for dx = -ring, ring do
				for dz = -ring, ring do
					if math.max(math.abs(dx), math.abs(dz)) ~= ring or found >= #shafts then
						continue
					end
					local x, z = cx + dx, cz + dz
					local chance = math.noise(x * 7.31 + 0.5, z * 5.17 + 0.5, 9.7)
					if chance < 0.08 then
						continue
					end
					local from = V3((x + chance * 0.6) * GRID, eye.Y + 45, (z - chance * 0.6) * GRID)
					local hit = Workspace:Raycast(from, V3(0, -110, 0), params)
					if hit and not Workspace:Raycast(hit.Position + V3(0, 1, 0), direction * 160, params) then
						places[`{x},{z}`] = hit.Position
						found += 1
					end
				end
			end
		end
	end
	local free = {}
	for _, shaft in shafts do
		if shaft.Place and places[shaft.Place] then
			places[shaft.Place] = nil
			shaft.Goal = 1
		else
			shaft.Goal = 0
			if shaft.Amount <= 0.01 then
				shaft.Place = nil
				table.insert(free, shaft)
			end
		end
	end
	for place, spot in places do
		local shaft = table.remove(free)
		if not shaft then
			break
		end
		shaft.Place = place
		shaft.Goal = 1
		shaft.Low.WorldPosition = spot - direction * 6
		shaft.High.WorldPosition = spot + direction * SHAFT
		local wide = 11 + 9 * math.abs(math.noise(spot.X * 0.13, spot.Z * 0.13))
		shaft.Beam.Width0, shaft.Beam.Width1 = wide, wide * 0.7
		shaft.Phase = spot.X
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
-- Warm light in a cold world, and a crimson outline around the one enemy that matters
local function lightActors()
	local root = Client.Movement.Root
	local alive = root ~= nil and Client.State.isAlive()
	heroLight.Enabled = alive
	if alive then
		local camera = Client.Camera.CFrame
		heroSpot.WorldPosition = root.Position + V3(0, 5.5, 0) + camera.RightVector * 3.2 - camera.LookVector * 1.5
		heroLight.Brightness = 0.55 + 0.35 * Glow.Focus
	end
	local target = Client.Targets.Lock
	local owner = target and (target.Owner or target)
	local body = owner and owner.Alive and owner.Body
	local model = if body and body.Rig then body.Rig.Model else nil
	if outline.Adornee ~= model then
		outline.Adornee = model
		outline.Enabled = model ~= nil
	end
end

function Glow.Update(dt: number)
	local eye = Client.Camera.CFrame.Position
	local quality = Client.Settings.Quality
	local fighting = Client.Bosses.Current ~= nil or Client.State.attribute("InCombat") == true
	Glow.Focus = math.clamp(Glow.Focus + (if fighting then dt * 1.6 else -dt * 0.5), 0, 1)
	local step = math.floor(Glow.Focus * 4 + 0.5) / 4
	if step ~= dimmed then
		dimmed = step
		for _, slot in halos do
			if slot.Source and not slot.Source.Interest then
				paintHalo(slot)
			end
		end
	end
	lightActors()
	look -= dt
	if look <= 0 then
		look = PERIOD
		survey(eye)
	end
	beamLook -= dt
	if beamLook <= 0 then
		beamLook = 1.1
		placeShafts(eye)
	end

	local clock = os.clock()
	for _, slot in lamps do
		local source = slot.Source
		if source then
			local wave = 1 + 0.14 * math.sin(clock * 1.1 + source.Spot.X)
			slot.Light.Brightness = MathUtil.approach(slot.Light.Brightness, 1.5 * wave * (1 - 0.35 * Glow.Focus), 2.5, dt)
		end
	end

	local lit = 0
	for _, shaft in shafts do
		shaft.Amount = math.clamp(shaft.Amount + math.clamp(shaft.Goal - shaft.Amount, -dt * 0.6, dt * 0.4), 0, 1)
		local shown = shaft.Amount > 0.01
		if shaft.Beam.Enabled ~= shown then
			shaft.Beam.Enabled = shown
		end
		if shown then
			lit += 1
			local strength = shaft.Amount * (1 - 0.6 * Glow.Focus) * (0.13 + 0.04 * math.sin(clock * 0.5 + (shaft.Phase or 0)))
			if math.abs(strength - shaft.Last) > 0.004 then
				shaft.Last = strength
				shaft.Beam.Transparency = curve({ { 0, 1 }, { 0.25, 1 - strength }, { 0.6, 1 - strength * 0.7 }, { 1, 1 } })
				shaft.Beam.Color = ColorSequence.new(Lighting.ColorShift_Top:Lerp(WHITE, 0.2))
			end
		end
	end
	Glow.Count.Shafts = lit

	local air = AIR[Client.Sky.Region or "FallenKingdom"] or AIR.FallenKingdom
	dustBox.CFrame = CFrame.new(eye + Client.Camera.forward() * 18)
	skyBox.CFrame = CFrame.new(eye + Client.Camera.forward() * 110 + V3(0, 75, 0))
	for _, entry in { { dust, air.Rate, air.Near }, { skyLights, air.Sky, air.Far } } do
		local emitter: any, rate, color = entry[1], (entry[2] :: number) * quality.Particles * (1 - 0.7 * Glow.Focus), entry[3]
		if math.abs(emitter.Rate - rate) > 0.05 then
			emitter.Rate = rate
			emitter.Enabled = rate > 0
		end
		if emitter.Color ~= color then
			emitter.Color = color
		end
	end
end

function Glow.Init()
	base = carrier("Glow", Vector3.one)
	dustBox = carrier("Stardust", V3(76, 22, 76))
	skyBox = carrier("SkyLights", V3(300, 70, 300))
	dust = Particles.create(dustBox, "Stardust", { Shape = Enum.ParticleEmitterShape.Box })
	skyLights = Particles.create(skyBox, "SkyLights", { Shape = Enum.ParticleEmitterShape.Box })
	dust.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	skyLights.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	heroSpot = anchor("HeroLight")
	heroLight = Instance.new("PointLight")
	heroLight.Color = ColorConfig.Key
	heroLight.Range = 13
	heroLight.Enabled = false
	heroLight.Parent = heroSpot
	outline = Instance.new("Highlight")
	outline.Name = "TargetOutline"
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillTransparency = 1
	outline.OutlineColor = ColorConfig.Danger
	outline.OutlineTransparency = 0.25
	outline.Enabled = false
	outline.Parent = Client.Vfx.Pool.Folder
	for _, tag in { "WorldLight", "GlowSource" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
			sources[instance] = nil
		end)
		for _, instance in CollectionService:GetTagged(tag) do
			add(instance)
		end
	end
	applyQuality()
	Client.Settings.QualityChanged:Connect(applyQuality)
end

return Glow
