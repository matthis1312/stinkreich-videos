--!nonstrict
--[[
	Sounds
	Plays what the game asks for by name (see Configurations/Audio):

		Sounds.play("Splash", position)
		Sounds.note("Blue", 0.8, position)     every colour has its note
		Sounds.chord("Green", position)        and every finished thing its chord

	Nothing is played before it is known to exist on this device.
]]
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Audio = require(ReplicatedStorage.Configurations.Audio)
local Client = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Log = require(ReplicatedStorage.Modules.Log).scope("Sounds")

local Sounds = {}

Sounds.Ready = false
Sounds.Played = {} :: { [string]: number } -- how often each cue was heard; read by tests

local VOICES = 7 -- per sample
local groups: { [string]: SoundGroup } = {}
local sources: { [string]: any } = {}
local voices: { [string]: { any } } = {}
local recent: { [string]: number } = {}
local stage: BasePart
local flat: Folder

-- Tests every candidate once; the first of each chain that loads is used
local function resolve()
	local probes, seen = {}, {}
	for _, chain in Audio.Samples do
		for _, entry in chain do
			if not seen[entry.Id] then
				seen[entry.Id] = true
				local sound = Instance.new("Sound")
				sound.SoundId = entry.Id
				table.insert(probes, sound)
			end
		end
	end
	local good: { [string]: boolean } = {}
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
	local missing = 0
	for name, chain in Audio.Samples do
		for _, entry in chain do
			if good[entry.Id] then
				sources[name] = entry
				break
			end
		end
		missing += if sources[name] then 0 else 1
	end
	Sounds.Ready = true
	Log.info(`sounds are ready, {missing} without a source`)
end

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
	if #list >= VOICES then
		return oldest
	end
	local spot = Instance.new("Attachment")
	spot.Parent = stage
	local sound = Instance.new("Sound")
	sound.SoundId = sources[name].Id
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	local item = { Sound = sound, Spot = spot, Started = 0 }
	table.insert(list, item)
	return item
end

-- One sample, right now
function Sounds.raw(name: string, group: string, volume: number, pitch: number, at: Vector3?, range: number?)
	local source = sources[name]
	if not source or volume <= 0.003 then
		return
	end
	local reach = range or 120
	if at and (at - Workspace.CurrentCamera.CFrame.Position).Magnitude > reach then
		return
	end
	local item = voice(name)
	local sound = item.Sound
	sound.PlaybackSpeed = math.clamp(source.Speed * pitch, 0.05, 12)
	sound.Volume = math.clamp(volume * source.Volume, 0, 2)
	sound.SoundGroup = groups[group]
	if at then
		item.Spot.WorldPosition = at
		sound.RollOffMinDistance = 14
		sound.RollOffMaxDistance = reach
		sound.Parent = item.Spot
	else
		sound.Parent = flat
	end
	sound.TimePosition = 0
	item.Started = os.clock()
	sound:Play()
end

function Sounds.play(name: string, at: Vector3?, options: any?)
	local cue = Audio.Cues[name]
	if not cue then
		Log.warn(`unknown sound {name}`)
		return
	end
	if not Sounds.Ready then
		return
	end
	local now = os.clock()
	-- The same sound many times at once is only loud
	if now - (recent[name] or -1) < 0.03 then
		return
	end
	recent[name] = now
	Sounds.Played[name] = (Sounds.Played[name] or 0) + 1
	local place = if cue.Flat then nil else at
	local volume = cue.Volume * (if options and options.Volume then options.Volume else 1)
	if cue.Tune then
		for index, step in cue.Tune do
			task.delay((index - 1) * cue.Gap, Sounds.raw, if cue.Low then "Low" else "Note", "Sounds", volume, Audio.pitch(step), place, cue.Range)
		end
		return
	end
	local function once()
		local vary = cue.Vary or 0
		local pitch = (cue.Pitch or 1) * (1 + (math.random() * 2 - 1) * vary) * (if options and options.Pitch then options.Pitch else 1)
		Sounds.raw(cue.Sample, "Sounds", volume, pitch, place, cue.Range)
	end
	for index = 1, cue.Times or 1 do
		if index == 1 then
			once()
		else
			task.delay((index - 1) * cue.Gap, once)
		end
	end
	if cue.With then
		Sounds.play(cue.With, at)
	end
end

function Sounds.note(hue: string, volume: number, at: Vector3?)
	Sounds.raw("Note", "Sounds", volume * 0.7, Audio.pitch(Hues.List[hue].Note + 1), at, 140)
end

function Sounds.chord(hue: string, at: Vector3?)
	local root = Hues.List[hue].Note
	for index, step in { root, root + 2, root + 4, root + 5 } do
		task.delay((index - 1) * 0.065, Sounds.raw, "Note", "Sounds", 0.66 - index * 0.06, Audio.pitch(step), at, 160)
	end
	Sounds.raw("Low", "Sounds", 0.6, Audio.pitch(root), at, 160)
end

function Sounds.Init()
	for _, name in { "Sounds", "Music" } do
		local group = Instance.new("SoundGroup")
		group.Name = name
		group.Volume = Client.Settings.get(name)
		group.Parent = SoundService
		groups[name] = group
	end
	stage = Instance.new("Part")
	stage.Name = "SoundStage"
	stage.Anchored = true
	stage.CanCollide, stage.CanQuery, stage.CanTouch = false, false, false
	stage.Transparency = 1
	stage.Size = Vector3.one
	stage.Parent = Workspace
	flat = Instance.new("Folder")
	flat.Name = "Flat"
	flat.Parent = SoundService
	Client.Settings.Changed:Connect(function(id: string, value: any)
		if groups[id] then
			groups[id].Volume = value
		end
	end)
	task.spawn(resolve)
end

function Sounds.Start()
	Client.Movement.Stepped:Connect(function(at)
		Sounds.play("Step", at)
	end)
	Client.Movement.Changed:Connect(function(mode: string)
		if mode == "Ride" then
			Sounds.play("Stream", Client.Movement.position())
		end
	end)
end

return Sounds
