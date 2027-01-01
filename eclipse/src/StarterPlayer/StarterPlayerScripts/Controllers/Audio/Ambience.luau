--!nonstrict
--[[
	Ambience
	The air of a place: looped beds that fade into each other, small sounds somewhere out of
	sight, and the voices of waterfalls, forges and rifts.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AudioConfig = require(ReplicatedStorage.Configurations.AudioConfig)
local Client = require(script.Parent.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)

local Ambience = {}

local V3 = Vector3.new
local random = Random.new()
local beds: { [string]: any } = {}
local spots: { [Instance]: Sound } = {}
local timers: { [string]: number } = {}
local synth: any = nil

--------------------------------------------------------------------------------
-- BEDS
--------------------------------------------------------------------------------
local function bed(name: string): any
	local item = beds[name]
	if item then
		return item
	end
	item = { Sounds = {}, Level = 0 }
	for _, layer in AudioConfig.Beds[name] do
		local source = Client.Audio.sample(layer[1])
		if source then
			local sound = Instance.new("Sound")
			sound.Name = name
			sound.SoundId = source.Id
			sound.Looped = true
			sound.PlaybackSpeed = source.Speed * layer[3]
			sound.Volume = 0
			sound.SoundGroup = Client.Audio.group("Ambience")
			sound.Parent = SoundService
			table.insert(item.Sounds, { Sound = sound, Volume = layer[2] * source.Volume, Pitch = source.Speed * layer[3] })
		end
	end
	beds[name] = item
	return item
end

local function wanted(): { [string]: number }
	local region = RegionConfig.get(Client.Sky.Region or "FallenKingdom")
	local levels = { [region.Ambience.Base] = 1 }
	local weather = Client.Weather
	local strength = weather.Strength * (1 - weather.Shelter * 0.65)
	if weather.Kind == "Rain" then
		levels.Rain = strength
	elseif weather.Kind == "Storm" then
		levels.Storm = strength
	elseif weather.Kind == "Wind" then
		levels.WindHigh = math.max(levels.WindHigh or 0, strength)
	end
	if Client.Movement.Mode == "Swim" then
		levels.Water = 1
	end
	return levels
end

--------------------------------------------------------------------------------
-- SMALL SOUNDS
--------------------------------------------------------------------------------
local function detail(name: string, dt: number)
	local style = AudioConfig.Details[name]
	if not style then
		return
	end
	timers[name] = (timers[name] or random:NextNumber(2, style[6])) - dt
	if timers[name] > 0 then
		return
	end
	timers[name] = random:NextNumber(style[5], style[6])
	local angle = random:NextNumber() * math.pi * 2
	local camera = Client.Camera.CFrame.Position
	local spot = camera + V3(math.cos(angle) * 36, random:NextNumber(0, 16), math.sin(angle) * 36)
	local pitch = random:NextNumber(style[3], math.max(style[4], style[3] + 0.001))
	local wait = 0
	for _ = 1, random:NextInteger(1, style[7]) do
		task.delay(wait, Client.Audio.raw, style[1], "Ambience", style[2], pitch * random:NextNumber(0.96, 1.04), spot, 130)
		wait += random:NextNumber(0.12, 0.34)
	end
end

--------------------------------------------------------------------------------
-- PLACES WITH A VOICE
--------------------------------------------------------------------------------
local function addSpot(instance: Instance)
	local style = AudioConfig.Spots[instance:GetAttribute("Ambient") or ""]
	if not style or spots[instance] or not instance:IsA("BasePart") then
		return
	end
	local source = Client.Audio.sample(style.Sample)
	if not source then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "Ambient"
	sound.SoundId = source.Id
	sound.Looped = true
	sound.PlaybackSpeed = source.Speed * style.Pitch * random:NextNumber(0.94, 1.06)
	sound.Volume = style.Volume * source.Volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = style.Range * 0.12
	sound.RollOffMaxDistance = style.Range
	sound.SoundGroup = Client.Audio.group("Ambience")
	sound.Parent = instance
	spots[instance] = sound
	sound:Play()
end

local function removeSpot(instance: Instance)
	local sound = spots[instance]
	if sound then
		spots[instance] = nil
		sound:Destroy()
	end
end

-- Newer engines can synthesise wind from Workspace.GlobalWind. Where that exists it joins
-- the recorded bed; where it does not, nothing is missed.
local WIND = { WindLow = "Turbulence", WindHigh = "Whistle", Leaves = "Foliage" }
local function buildSynth()
	local ok, result = pcall(function()
		local node: any = Instance.new("AudioWindSynthesizer")
		local fader: any = Instance.new("AudioFader")
		local output: any = Instance.new("AudioDeviceOutput")
		for _, pair in { { node, fader }, { fader, output } } do
			local wire: any = Instance.new("Wire")
			wire.SourceInstance, wire.TargetInstance = pair[1], pair[2]
			wire.Parent = pair[1]
		end
		fader.Volume = 0
		node.Parent, fader.Parent, output.Parent = SoundService, SoundService, SoundService
		return { Node = node, Fader = fader }
	end)
	synth = if ok then result else nil
end

--------------------------------------------------------------------------------
local lastReverb: Enum.ReverbType? = nil

function Ambience.update(dt: number)
	local region = RegionConfig.get(Client.Sky.Region or "FallenKingdom")
	local levels = if Client.Audio.Music.Scene == "Silence" then {} else wanted()
	for name in levels do
		bed(name)
	end
	local gust = 0.85 + 0.3 * math.noise(os.clock() * 0.16, 8.2)
	for name, item in beds do
		local goal = levels[name] or 0
		item.Level = MathUtil.approach(item.Level, goal, 0.7, dt)
		local audible = item.Level > 0.01
		for _, layer in item.Sounds do
			if audible then
				layer.Sound.Volume = layer.Volume * item.Level * gust
				layer.Sound.PlaybackSpeed = layer.Pitch * (0.94 + gust * 0.06)
				if not layer.Sound.Playing then
					layer.Sound:Play()
				end
			elseif layer.Sound.Playing then
				layer.Sound:Stop()
			end
		end
	end
	if synth then
		local profile = WIND[region.Ambience.Base]
		local settings = Client.Settings
		local volume = if profile then 0.3 * settings.get("Master") * settings.get("Ambience") else 0
		pcall(function()
			if profile and synth.Profile ~= profile then
				synth.Node.Profile = (Enum :: any).WindSoundProfile[profile]
				synth.Profile = profile
			end
			synth.Fader.Volume = MathUtil.approach(synth.Fader.Volume, volume, 1, dt)
		end)
	end
	if not Client.State.attribute("BossFight") then
		for _, name in region.Ambience.Detail do
			detail(name, dt)
		end
		if region.Ambience.Night and Client.Sky.Moment.Day < 0.4 then
			detail(region.Ambience.Night, dt)
		end
	end
	local reverb = if Client.Movement.Mode == "Swim" then Enum.ReverbType.UnderWater else region.Reverb
	if reverb ~= lastReverb then
		lastReverb = reverb
		SoundService.AmbientReverb = reverb
	end
end

function Ambience.ready()
	CollectionService:GetInstanceAddedSignal("AmbientSound"):Connect(addSpot)
	CollectionService:GetInstanceRemovedSignal("AmbientSound"):Connect(removeSpot)
	for _, instance in CollectionService:GetTagged("AmbientSound") do
		addSpot(instance)
	end
end

function Ambience.build()
	buildSynth()
end

return Ambience
