--!nonstrict
--[[
	Audio
	Plays what the game asks for by name:

		Client.Audio.play("LevelUp")                       everywhere
		Client.Audio.at("FireBurst", position, options)    somewhere in the world

	Nothing is played before it is known to exist. Each sample has a chain of candidates
	(own upload first, then sounds that ship with Roblox); all of them are tested once at
	start and the first that loads wins. See AudioConfig.
]]

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Ambience = require(script.Ambience)
local AudioAssets = require(ReplicatedStorage.Configurations.AudioAssets)
local AudioConfig = require(ReplicatedStorage.Configurations.AudioConfig)
local Client = require(script.Parent)
local Clips = require(ReplicatedStorage.Shared.Rig.Clips)
local Log = require(ReplicatedStorage.Modules.Log).scope("Audio")
local Music = require(script.Music)

local Audio = {}

local VOICES = 36 -- effects that may sound at the same time
local PER_SAMPLE = 6

Audio.Ready = false
Audio.Music = Music
Audio.Missing = {} :: { string } -- samples nothing could be found for
Audio.Played = {} :: { [string]: number } -- how often each cue was heard; read by tests

local groups: { [string]: SoundGroup } = {}
local filters: { [string]: EqualizerSoundEffect } = {}
local resolved: { [string]: any } = {} -- sample -> { Id, Speed, Volume, Original }
local voices: { [string]: { any } } = {}
local lastPlayed: { [string]: number } = {}
local sounding, recount = 0, 0 -- effects playing right now; music does not take their place
local stage: BasePart -- attachments on it give sounds a place
local flat: Folder -- sounds without one
local random = Random.new()
local muffled, muffleGoal = 0, 0

--------------------------------------------------------------------------------
-- FINDING OUT WHAT EXISTS
--------------------------------------------------------------------------------
local function uploaded(name: string): string?
	local id = AudioAssets[name]
	return if id and id > 0 then "rbxassetid://" .. id else nil
end

local function resolve()
	local wanted, seen = {}, {}
	local function want(id: string)
		if not seen[id] then
			seen[id] = true
			table.insert(wanted, id)
		end
	end
	for name, sample in AudioConfig.Samples do
		local own = uploaded(name)
		if own then
			want(own)
		end
		for _, entry in sample.Chain do
			want(entry.Id)
		end
	end
	-- Loading goes through real Sound objects: some versions only test those
	local good: { [string]: boolean } = {}
	local probes = {}
	for _, id in wanted do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		table.insert(probes, sound)
	end
	local ok, problem = pcall(function()
		ContentProvider:PreloadAsync(probes, function(id, status)
			if status == Enum.AssetFetchStatus.Success then
				good[id] = true
			end
		end)
	end)
	if not ok then
		Log.warn(`could not test sounds: {problem}`)
	end
	for _, sound in probes do
		sound:Destroy()
	end
	for name, sample in AudioConfig.Samples do
		local own = uploaded(name)
		if own and good[own] then
			resolved[name] = { Id = own, Speed = 1, Volume = 1, Original = true }
		else
			for _, entry in sample.Chain do
				if good[entry.Id] then
					resolved[name] = { Id = entry.Id, Speed = entry.Speed, Volume = entry.Volume, Original = false }
					break
				end
			end
		end
		if not resolved[name] then
			table.insert(Audio.Missing, name)
		end
	end
	table.sort(Audio.Missing)
	Audio.Ready = true
	local count = 0
	for _ in resolved do
		count += 1
	end
	Log.info(`{count} samples ready, {#Audio.Missing} without a source`)
end

-- What a sample resolved to, or nil.
function Audio.sample(name: string): any
	return resolved[name]
end

function Audio.group(name: string): SoundGroup
	return groups[name]
end

--------------------------------------------------------------------------------
-- VOICES
--------------------------------------------------------------------------------
-- Voices belong to a sample, so a reused one never has to load anything.
local function voice(name: string): any
	local list = voices[name]
	if not list then
		list = {}
		voices[name] = list
	end
	local oldest = nil
	for _, item in list do
		if not item.Sound.IsPlaying then
			return item
		end
		if not oldest or item.Started < oldest.Started then
			oldest = item
		end
	end
	if #list >= PER_SAMPLE then
		oldest.Sound:Stop()
		return oldest
	end
	local spot = Instance.new("Attachment")
	spot.Parent = stage
	local sound = Instance.new("Sound")
	sound.SoundId = resolved[name].Id
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	local item = { Sound = sound, Spot = spot, Started = 0, Group = "" }
	table.insert(list, item)
	return item
end

--[[
	Starts one sample. `position` nil means it has no place. Returns the voice so that
	music can fade it.
]]
function Audio.raw(name: string, group: string, volume: number, pitch: number, position: Vector3?, range: number?): any
	local source = resolved[name]
	if not source then
		return nil
	end
	local item = voice(name)
	local sound = item.Sound
	sound.PlaybackSpeed = math.clamp(source.Speed * pitch, 0.05, 20)
	sound.Volume = math.clamp(volume * source.Volume, 0, 3)
	sound.SoundGroup = groups[group]
	if position then
		sound.Parent = item.Spot
		item.Spot.WorldPosition = position
		sound.RollOffMinDistance = math.clamp((range or 110) * 0.1, 6, 30)
		sound.RollOffMaxDistance = range or 110
	else
		sound.Parent = flat
	end
	sound.TimePosition = 0
	item.Started = os.clock()
	item.Group = group
	if group ~= "Music" then
		sounding += 1
	end
	sound:Play()
	return item
end

local function emit(name: string, position: Vector3?, options: any?)
	local cue = AudioConfig.Cues[name]
	if not cue then
		Log.warn(`unknown cue {name}`)
		return
	end
	if not Audio.Ready then
		return
	end
	local clock = os.clock()
	if clock - (lastPlayed[name] or 0) < cue.Gap then
		return
	end
	if position then
		-- Too far to hear: do not waste a voice on it
		if (position - Client.Camera.CFrame.Position).Magnitude > cue.Range * 1.05 then
			return
		end
	end
	if sounding > VOICES and not cue.Loud then
		return
	end
	lastPlayed[name] = clock
	Audio.Played[name] = (Audio.Played[name] or 0) + 1
	local volume = if options and options.Volume then options.Volume else 1
	local pitch = if options and options.Pitch then options.Pitch else 1
	for _, layer in cue.Layers do
		local speed = random:NextNumber(math.min(layer.Low, layer.High), math.max(layer.Low, layer.High)) * pitch
		if layer.Delay > 0 then
			task.delay(layer.Delay, Audio.raw, layer.Sample, cue.Group, layer.Volume * volume, speed, position, cue.Range)
		else
			Audio.raw(layer.Sample, cue.Group, layer.Volume * volume, speed, position, cue.Range)
		end
	end
end

function Audio.play(name: string, options: any?)
	emit(name, nil, options)
end

function Audio.at(name: string, position: Vector3, options: any?)
	emit(name, position, options)
end

--------------------------------------------------------------------------------
-- BODIES AND BLADES
--------------------------------------------------------------------------------
-- The sound of a swing starts when the blade does, not when the button is pressed.
function Audio.swing(avatar: any, step: any, kind: string, speed: number)
	local clip = Clips.get(step.Clip)
	local wait = if clip and clip.Trail then clip.Trail[1] / speed else 0.05
	local name = if step.Swing == "Thrust" then "Thrust" elseif kind == "Heavy" or kind == "Plunge" then "SwingHeavy" else "Swing" .. (avatar.WeaponType or "Sword")
	task.delay(math.max(wait - 0.02, 0), function()
		if avatar.Root.Parent and avatar.Action.Clip == clip then
			Audio.at(name, avatar.Root.Position, { Pitch = 0.94 + speed * 0.06 })
		end
	end)
end

function Audio.impact(weaponType: string, heavy: boolean, position: Vector3)
	Audio.at(if heavy then "ImpactHeavy" else "Impact" .. (weaponType or "Sword"), position)
end

function Audio.footstep(position: Vector3, material: Enum.Material, speed: number, own: boolean)
	local name = AudioConfig.Surfaces[material] or "StepStone"
	local volume = math.clamp(0.45 + speed / 34, 0.5, 1.25) * (if own then 1 else 0.7)
	Audio.at(name, position, { Volume = volume, Pitch = 0.96 + speed * 0.004 })
end

function Audio.land(speed: number)
	local root = Client.Movement.Root
	if root then
		Audio.at(if speed > 55 then "LandHard" else "LandSoft", root.Position, { Volume = math.clamp(speed / 60, 0.5, 1.3) })
	end
end

-- 0 clear, 1 as if under water. Used for low health, menus and deep water.
function Audio.muffle(amount: number)
	muffleGoal = math.clamp(amount, 0, 1)
end

--------------------------------------------------------------------------------
-- SET-UP
--------------------------------------------------------------------------------
local function applyVolumes()
	local get = Client.Settings.get
	local master = get("Master")
	groups.Effects.Volume = master * get("Effects")
	groups.Interface.Volume = master * get("Effects") * 0.9
	groups.Ambience.Volume = master * get("Ambience")
	groups.Music.Volume = master * get("Music")
end

-- Counted afresh now and then: a voice that is cut off or reused never reports its end
local function countVoices()
	local count = 0
	for _, list in voices do
		for _, item in list do
			if item.Group ~= "Music" and item.Sound.IsPlaying then
				count += 1
			end
		end
	end
	sounding = count
end

function Audio.Update(dt: number)
	recount -= dt
	if recount <= 0 then
		recount = 0.2
		countVoices()
	end
	if math.abs(muffled - muffleGoal) > 0.01 then
		muffled += (muffleGoal - muffled) * (1 - math.exp(-5 * dt))
		for name, filter in filters do
			local share = if name == "Music" then 0.6 else 1
			filter.HighGain = -34 * muffled * share
			filter.MidGain = -13 * muffled * share
			filter.Enabled = muffled > 0.02
		end
	end
	if Audio.Ready then
		Music.update(dt)
		Ambience.update(dt)
	end
end

function Audio.Init()
	for _, name in { "Effects", "Interface", "Ambience", "Music" } do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Parent = SoundService
		groups[name] = group
		if name ~= "Interface" then
			local filter = Instance.new("EqualizerSoundEffect")
			filter.Name = "Muffle"
			filter.LowGain = 0
			filter.Enabled = false
			filter.Parent = group
			filters[name] = filter
		end
	end
	local part = Instance.new("Part")
	part.Name = "SoundStage"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.CFrame = CFrame.new()
	part.Parent = Workspace
	stage = part
	flat = Instance.new("Folder")
	flat.Name = "Flat"
	flat.Parent = SoundService
	applyVolumes()
	Client.Settings.Changed:Connect(applyVolumes)
	Music.build()
	Ambience.build()
	task.spawn(function()
		resolve()
		Ambience.ready()
	end)
end

return Audio
