--!nonstrict
--[[
	Scenery
	Keeps the built world alive: torches flicker, rings turn, water falls, chests swing open,
	braziers catch fire. Objects announce themselves with tags, and because the world streams
	in and out around the player, everything here follows those tags coming and going.

	What a player has already done (opened, collected, kindled) is shown to that player only.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)

local Scenery = {}

local V3 = Vector3.new
local PER_FRAME = 26 -- emitters and lights looked at each frame

Scenery.Count = { Emitters = 0, Lights = 0 }

local function tagged(tag: string, added: (Instance) -> (), removed: ((Instance) -> ())?)
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	if removed then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	end
	for _, instance in CollectionService:GetTagged(tag) do
		task.spawn(added, instance)
	end
end

local function spotOf(instance: Instance): Vector3?
	local parent = instance:FindFirstAncestorWhichIsA("BasePart")
	return if parent then parent.Position else nil
end

--------------------------------------------------------------------------------
-- EMITTERS AND LIGHTS
--------------------------------------------------------------------------------
-- A list that is walked a little every frame.
local function roster(): any
	return { Items = {}, Index = {}, Cursor = 0 }
end
local function enlist(list: any, key: Instance, item: any)
	if not list.Index[key] then
		table.insert(list.Items, item)
		list.Index[key] = #list.Items
	end
end
local function dismiss(list: any, key: Instance)
	local index = list.Index[key]
	if index then
		local last = #list.Items
		local moved = list.Items[last]
		list.Items[index] = moved
		list.Items[last] = nil
		list.Index[moved.Key] = index
		list.Index[key] = nil
	end
end
local function walk(list: any, count: number, visit: (any) -> ())
	local total = #list.Items
	for _ = 1, math.min(count, total) do
		list.Cursor = list.Cursor % total + 1
		visit(list.Items[list.Cursor])
	end
end

local emitters, lights = roster(), roster()

local function addEmitter(instance: Instance)
	if not instance:IsA("ParticleEmitter") then
		return
	end
	local spot = spotOf(instance)
	if not spot then
		return
	end
	local largest = 0
	for _, key in instance.Size.Keypoints do
		largest = math.max(largest, key.Value)
	end
	enlist(emitters, instance, {
		Key = instance,
		Emitter = instance,
		Base = instance:GetAttribute("BaseRate") or instance.Rate,
		Spot = spot,
		On = instance.Enabled,
		-- Big soft clouds are part of the view, sparks are not
		Reach = if largest > 6 then 2.4 elseif largest > 2 then 1.5 else 0.9,
	})
end

-- Switches a world emitter for good (kindled flames, emptied chests).
function Scenery.switch(emitter: Instance?, on: boolean)
	if not emitter then
		return
	end
	local index = emitters.Index[emitter]
	if index then
		emitters.Items[index].On = on
	end
	(emitter :: ParticleEmitter).Enabled = on
end

local function addLight(instance: Instance)
	if not instance:IsA("Light") then
		return
	end
	local spot = spotOf(instance)
	if spot then
		enlist(lights, instance, { Key = instance, Light = instance, Base = instance.Brightness, Spot = spot, Phase = (spot.X * 0.37 + spot.Z * 0.71) % 10, Near = false })
	end
end

--------------------------------------------------------------------------------
-- TURNING RINGS, FALLING WATER
--------------------------------------------------------------------------------
local spinners: { [Instance]: any } = {}
local sheets: { [Instance]: any } = {}

local function addSpinner(instance: Instance)
	if instance:IsA("PVInstance") then
		spinners[instance] = { Model = instance, Pivot = instance:GetPivot(), Speed = math.rad((instance:GetAttribute("SpinSpeed") :: any) or 8), Angle = 0, Wait = 0 }
	end
end

local function addSheet(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local part = instance
	local height, width = part.Size.Y, part.Size.X
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = V3(0, height / 2, 0), V3(0, -height / 2, 0)
	top.Parent, bottom.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = top, bottom
	beam.Texture = Particles.Textures.Smoke
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = math.clamp(height * 0.5, 14, 60)
	beam.TextureSpeed = math.clamp(34 / beam.TextureLength, 0.5, 2)
	beam.Width0, beam.Width1 = width, width * 1.1
	beam.Color = ColorSequence.new(Color3.fromRGB(222, 238, 255))
	beam.Transparency = Particles.curve({ { 0, 0.7 }, { 0.5, 0.55 }, { 1, 0.85 } })
	beam.LightEmission = 0.35
	beam.LightInfluence = 0.8
	beam.Segments = 2
	beam.FaceCamera = true
	beam.Parent = part
	sheets[part] = { Part = part, Beam = beam, Extras = { top, bottom, beam }, Base = part.Transparency, Phase = part.Position.X % 6 }
end

local function removeSheet(instance: Instance)
	local sheet = sheets[instance]
	if sheet then
		sheets[instance] = nil
		for _, extra in sheet.Extras do
			extra:Destroy()
		end
	end
end

--------------------------------------------------------------------------------
-- THINGS PEOPLE USE
--------------------------------------------------------------------------------
local chests: { [Instance]: any } = {}
local echoes: { [Instance]: any } = {}
local waystones: { [Instance]: any } = {}
local pedestals: { [Instance]: any } = {}
local gates: { [Instance]: any } = {}

local function promptOf(model: Instance): ProximityPrompt?
	local root = model:FindFirstChild("Root") or model
	return root:FindFirstChildOfClass("ProximityPrompt")
end

local function chestOpen(id: string): boolean
	local opened = Client.State.get("Chests." .. id)
	return opened ~= nil and workspace:GetServerTimeNow() - opened < WorldContent.ChestRespawn
end

local function refreshChest(chest: any, instant: boolean?)
	local open = chestOpen(chest.Id)
	chest.Goal = if open then 1 else 0
	if instant then
		chest.Amount = chest.Goal
		chest.Moved = true
	end
	local root = chest.Model:FindFirstChild("Root")
	if root then
		Scenery.switch(root:FindFirstChildOfClass("ParticleEmitter"), not open)
		local light = root:FindFirstChild("ChestLight")
		if light then
			light.Enabled = not open
		end
	end
	local prompt = promptOf(chest.Model)
	if prompt then
		prompt.Enabled = not open
	end
end

local function refreshEcho(echo: any)
	local taken = Client.State.get("Unlocks.Echoes." .. echo.Id) == true
	if taken == echo.Taken then
		return
	end
	echo.Taken = taken
	for _, item in echo.Model:GetDescendants() do
		if item:IsA("BasePart") and item.Name ~= "Root" then
			if item.Material == Enum.Material.Neon then
				item.Color = ColorConfig.Guide
			end
			item.LocalTransparencyModifier = if taken then 1 else 0
		elseif item:IsA("Light") then
			item.Color = ColorConfig.Guide
			item.Enabled = not taken
		elseif item:IsA("ParticleEmitter") then
			item.Color = ColorSequence.new(ColorConfig.Guide)
			Scenery.switch(item, not taken)
		end
	end
	local prompt = promptOf(echo.Model)
	if prompt then
		prompt.Enabled = not taken
	end
end

local function refreshWaystone(stone: any)
	stone.Known = Client.State.get("Unlocks.Waystones." .. stone.Id) == true
	local core = stone.Model:FindFirstChild("Core")
	local light = core and core:FindFirstChild("WaystoneLight")
	if light then
		-- Gold calls out to be touched; afterwards it rests in the blue of the night
		local color = if stone.Known then ColorConfig.Known else ColorConfig.Guide
		light.Brightness = if stone.Known then 2.2 else 2.8
		light.Color = color
		core.Color = color
		for _, item in stone.Model:GetDescendants() do
			if item.Name == "Shine" then
				item.Color = color
			end
		end
		local sparks = core:FindFirstChildOfClass("ParticleEmitter")
		if sparks then
			sparks.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3))
		end
	end
	local prompt = promptOf(stone.Model)
	if prompt then
		prompt.ActionText = if stone.Known then "Rest" else "Attune"
	end
end

local function refreshPedestal(pedestal: any)
	local lit = Client.State.get("Unlocks.Flames." .. pedestal.Id) == true
	local coals = pedestal.Model:FindFirstChild("Coals")
	if coals then
		Scenery.switch(coals:FindFirstChild("Flame"), lit)
		local light = coals:FindFirstChild("FlameLight")
		if light then
			light.Enabled = lit
		end
		coals.Material = if lit then Enum.Material.Neon else Enum.Material.CrackedLava
		coals.Color = if lit then pedestal.Color else Color3.fromRGB(44, 40, 54)
	end
	if lit and pedestal.Lit == false then
		Client.Vfx.Pool.burst(pedestal.Spot, "Blaze", 26, { Color = ColorSequence.new(Color3.new(1, 1, 1), pedestal.Color) })
		Client.Vfx.Shapes.ring(pedestal.Spot, 1, 16, 0.6, pedestal.Color, { Width = 0.8 })
		Client.Vfx.Shapes.flash(pedestal.Spot, pedestal.Color, 14, 5, 0.5)
		Client.Audio.at("Kindle", pedestal.Spot)
	end
	pedestal.Lit = lit
	local prompt = promptOf(pedestal.Model)
	if prompt then
		prompt.Enabled = not lit
	end
end

-- The veil in an arena's gateway: a wall of light while the boss lives.
local function refreshGate(gate: any)
	local state = gate.Part:GetAttribute("State")
	local sealed = state ~= "Open"
	if sealed and not gate.Veil then
		local color = gate.Color
		local veil = Instance.new("Part")
		veil.Name = "Veil"
		veil.Anchored = true
		veil.CanCollide, veil.CanQuery, veil.CanTouch, veil.CastShadow = false, false, false, false
		veil.Material = Enum.Material.ForceField
		veil.Color = color
		veil.Transparency = 0.1
		veil.Size = V3(gate.Part.Size.X, gate.Part.Size.Y, 0.6)
		veil.CFrame = gate.Part.CFrame
		veil.Parent = Client.Vfx.Pool.Folder
		local mist = Particles.create(veil, "Mist", {
			Color = ColorSequence.new(color),
			LightEmission = 0.9,
			LightInfluence = 0,
			Rate = 5,
			Size = Particles.curve({ { 0, 5 }, { 1, 9 } }),
			Speed = NumberRange.new(0.4, 1.4),
			Lifetime = NumberRange.new(3, 5),
			Shape = Enum.ParticleEmitterShape.Box,
		})
		mist.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 26
		light.Brightness = 1.6
		light.Parent = veil
		gate.Veil, gate.Light = veil, light
	elseif not sealed and gate.Veil then
		Client.Vfx.Shapes.shards(gate.Part.Position, nil, 26, gate.Color, { Speed = 30, Cone = 180, Size = 1.1 })
		gate.Veil:Destroy()
		gate.Veil = nil
	end
	gate.State = state
	local prompt = promptOf(gate.Part)
	if prompt then
		prompt.ActionText = if state == "Fight" then "Join the fight" else "Enter"
		prompt.Enabled = sealed
	end
end

local function idOf(model: Instance): string
	return (model:GetAttribute("Id") :: any) or ""
end

local function spotIn(model: Instance): Vector3
	local root = model:FindFirstChild("Root")
	return if root then (root :: BasePart).Position elseif model:IsA("PVInstance") then model:GetPivot().Position else Vector3.zero
end

local function refreshAll()
	for _, chest in chests do
		refreshChest(chest)
	end
	for _, echo in echoes do
		refreshEcho(echo)
	end
	for _, stone in waystones do
		refreshWaystone(stone)
	end
	for _, pedestal in pedestals do
		refreshPedestal(pedestal)
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local recheck = 0

function Scenery.Update(dt: number)
	local camera = Client.Camera.CFrame.Position
	local quality = Client.Settings.Quality
	local reach = quality.EffectDistance
	local clock = os.clock()
	Scenery.Count.Emitters, Scenery.Count.Lights = #emitters.Items, #lights.Items

	walk(emitters, PER_FRAME, function(item)
		if not item.On then
			return
		end
		local near = (item.Spot - camera).Magnitude < reach * item.Reach
		local emitter = item.Emitter
		if emitter.Enabled ~= near then
			emitter.Enabled = near
		end
		local rate = item.Base * quality.Particles
		if near and math.abs(emitter.Rate - rate) > 0.05 then
			emitter.Rate = rate
		end
	end)

	walk(lights, PER_FRAME, function(item)
		local distance = (item.Spot - camera).Magnitude
		item.Near = distance < 90
		local on = distance < reach * 1.6
		if item.Light.Enabled ~= on then
			item.Light.Enabled = on
		end
	end)
	for _, item in lights.Items do
		if item.Near then
			local wave = math.noise(clock * 5.5 + item.Phase, item.Phase) + math.noise(clock * 13 + item.Phase, 3.3) * 0.5
			item.Light.Brightness = item.Base * (0.92 + wave * 0.34)
		end
	end

	for _, item in spinners do
		item.Wait += dt
		local distance = (item.Pivot.Position - camera).Magnitude
		if distance < 900 and item.Wait > (if distance < 260 then 0 else 1 / 20) then
			item.Angle += item.Speed * item.Wait
			item.Wait = 0
			item.Model:PivotTo(item.Pivot * CFrame.Angles(0, item.Angle, 0))
		end
	end

	for _, sheet in sheets do
		if (sheet.Part.Position - camera).Magnitude < 420 then
			sheet.Part.Transparency = sheet.Base + math.sin(clock * 2.4 + sheet.Phase) * 0.05
			sheet.Beam.Enabled = quality.Particles > 0.35
		else
			sheet.Beam.Enabled = false
		end
	end

	for _, chest in chests do
		if chest.Amount ~= chest.Goal or chest.Moved then
			chest.Moved = false
			chest.Amount = MathUtil.approach(chest.Amount, chest.Goal, 6, dt)
			if math.abs(chest.Amount - chest.Goal) < 0.005 then
				chest.Amount = chest.Goal
			end
			local lid = chest.Model:FindFirstChild("Lid")
			if lid then
				chest.Hinge = chest.Hinge or lid:GetPivot()
				local swing = chest.Amount + math.sin(chest.Amount * math.pi) * 0.12
				lid:PivotTo(chest.Hinge * CFrame.Angles(math.rad(104) * swing, 0, 0))
			end
		end
	end

	for _, echo in echoes do
		if not echo.Taken and (echo.Spot - camera).Magnitude < 90 then
			local heart = echo.Model:FindFirstChild("Heart")
			if heart then
				echo.Home = echo.Home or heart:GetPivot()
				heart:PivotTo(
					echo.Home * CFrame.new(0, math.sin(clock * 1.6 + echo.Spot.X) * 0.35, 0) * CFrame.Angles(math.sin(clock * 0.7) * 0.3, clock * 1.1, 0)
				)
			end
		end
	end

	-- Attuned waystones carry a slowly turning circle of light
	for _, stone in waystones do
		local near = stone.Known and (stone.Spot - camera).Magnitude < 75
		if near and not stone.Mark then
			stone.Mark = Client.Vfx.Shapes.Ground.take("Sigil", Color3.fromRGB(170, 184, 255), "Arcane")
			if stone.Mark then
				stone.Mark:Place(stone.Spot + V3(0, -1.52, 0), 0)
				stone.Mark:Size(9)
				stone.Mark:Fade(0.55)
			end
		elseif not near and stone.Mark then
			stone.Mark:Release()
			stone.Mark = nil
		end
		if stone.Mark then
			stone.Mark:Spin(clock * 9)
		end
	end

	for _, gate in gates do
		if gate.Veil and (gate.Part.Position - camera).Magnitude < 300 then
			gate.Veil.Transparency = 0.05 + 0.2 * (0.5 + 0.5 * math.sin(clock * (if gate.State == "Fight" then 5 else 1.6)))
		end
	end

	recheck += dt
	if recheck > 20 then
		-- Chests refill with time
		recheck = 0
		for _, chest in chests do
			refreshChest(chest)
		end
	end
end

function Scenery.Init()
	tagged("WorldEmitter", addEmitter, function(instance)
		dismiss(emitters, instance)
	end)
	tagged("FlickerLight", addLight, function(instance)
		dismiss(lights, instance)
	end)
	tagged("Spinner", addSpinner, function(instance)
		spinners[instance] = nil
	end)
	tagged("WaterSheet", addSheet, removeSheet)
	tagged("Chest", function(model)
		local chest = { Model = model, Id = idOf(model), Amount = 0, Goal = 0, Moved = false }
		chests[model] = chest
		refreshChest(chest, true)
	end, function(model)
		chests[model] = nil
	end)
	tagged("Echo", function(model)
		echoes[model] = { Model = model, Id = idOf(model), Spot = spotIn(model), Taken = false }
		refreshEcho(echoes[model])
	end, function(model)
		echoes[model] = nil
	end)
	tagged("Waystone", function(model)
		waystones[model] = { Model = model, Id = idOf(model), Spot = spotIn(model) }
		refreshWaystone(waystones[model])
	end, function(model)
		local stone = waystones[model]
		if stone and stone.Mark then
			stone.Mark:Release()
		end
		waystones[model] = nil
	end)
	tagged("FlamePedestal", function(model)
		pedestals[model] = { Model = model, Id = idOf(model), Color = model:GetAttribute("Color"), Spot = spotIn(model) + V3(0, 2, 0) }
		refreshPedestal(pedestals[model])
	end, function(model)
		pedestals[model] = nil
	end)
	tagged("BossGate", function(part)
		local config = BossConfig.Bosses[part:GetAttribute("Boss") or ""]
		local gate = { Part = part, Color = if config then config.Color else Color3.fromRGB(190, 90, 255) }
		gates[part] = gate
		refreshGate(gate)
		gate.Link = part:GetAttributeChangedSignal("State"):Connect(function()
			refreshGate(gate)
		end)
	end, function(part)
		local gate = gates[part]
		gates[part] = nil
		if gate then
			gate.Link:Disconnect()
			if gate.Veil then
				gate.Veil:Destroy()
			end
		end
	end)
	Client.State.watch("Chests", refreshAll)
	Client.State.watch("Unlocks", refreshAll)
end

-- Used by tests and by the map.
function Scenery.chest(id: string): any
	for _, chest in chests do
		if chest.Id == id then
			return chest
		end
	end
	return nil
end

return Scenery
