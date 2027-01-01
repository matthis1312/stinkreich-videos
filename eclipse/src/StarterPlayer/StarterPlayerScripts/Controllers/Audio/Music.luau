--!nonstrict
--[[
	Music
	There are no music files. Every region describes a key, a scale, a tempo and an
	instrument; this module composes from that: a short motif that belongs to the place, its
	answer, a chord progression beneath them, and long pauses. The same place always plays
	the same theme, never twice in quite the same way.

	A fight brings in a second piece in the same key: drums, a driving bass, and for bosses a
	theme of their own. Intensity 0..1 mixes between the two.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AudioConfig = require(ReplicatedStorage.Configurations.AudioConfig)
local Client = require(script.Parent.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)

local Music = {}

Music.Scene = "World" -- World | Menu | Silence
Music.Intensity = 0
Music.Notes = 0 -- played so far; read by tests

local SAMPLES = { MusicBox = "inst_box", Glass = "inst_glass", Bell = "inst_bell" }

-- Chord roots as steps of the scale, two bars each
local PROGRESSIONS = {
	{ 0, 5, 3, 4 },
	{ 0, 3, 5, 4 },
	{ 0, 5, 2, 6 },
	{ 0, 2, 3, 4 },
}

-- Drums: strength per sixteenth of one bar
local BEATS: { [string]: { Drum: { number }, Tick: { number }, Bass: { number? } } } = {
	Skirmish = {
		Drum = { 1, 0, 0, 0.3, 0, 0, 0.7, 0, 0.9, 0, 0, 0.4, 0, 0, 0.5, 0.3 },
		Tick = { 0, 0, 0.4, 0, 0.6, 0, 0.4, 0, 0, 0, 0.4, 0, 0.6, 0, 0.4, 0.3 },
		Bass = { 0, nil, 0, nil, nil, 0, nil, 0, 4, nil, 4, nil, nil, 5, nil, 4 } :: any,
	},
	March = {
		Drum = { 1, 0, 0, 0, 0.8, 0, 0.4, 0.4, 1, 0, 0, 0, 0.8, 0.3, 0.5, 0.3 },
		Tick = { 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0.5 },
		Bass = { 0, nil, nil, 0, 0, nil, nil, 0, 5, nil, nil, 5, 4, nil, 4, nil } :: any,
	},
	Gallop = {
		Drum = { 1, 0, 0.5, 0.5, 0.9, 0, 0.5, 0.5, 1, 0, 0.5, 0.5, 0.9, 0, 0.6, 0.6 },
		Tick = { 0, 0.3, 0, 0, 0.6, 0, 0.3, 0, 0, 0.3, 0, 0, 0.6, 0, 0.3, 0 },
		Bass = { 0, nil, 0, 0, 0, nil, 0, 0, 3, nil, 3, 3, 4, nil, 4, 4 } :: any,
	},
	Dread = {
		Drum = { 1, 0, 0, 0, 0, 0, 0.5, 0, 0, 0, 1, 0, 0, 0.6, 0, 0.4 },
		Tick = { 0.3, 0, 0, 0.3, 0, 0, 0.3, 0, 0, 0.3, 0, 0, 0.3, 0, 0.3, 0 },
		Bass = { 0, nil, nil, nil, 1, nil, nil, nil, 0, nil, nil, nil, 6, nil, 1, nil } :: any,
	},
}

local THEMES: { [string]: any } = {
	Aldric = { Root = 50, Scale = { 0, 2, 3, 5, 7, 8, 11 }, Tempo = 112, Beat = "March", Voice = "Bell" },
	Cernwyn = { Root = 57, Scale = { 0, 2, 3, 5, 7, 9, 10 }, Tempo = 138, Beat = "Gallop", Voice = "Glass" },
	Gorrath = { Root = 45, Scale = { 0, 1, 3, 5, 7, 8, 10 }, Tempo = 104, Beat = "March", Voice = "Bell" },
	Seraphine = { Root = 60, Scale = { 0, 2, 4, 6, 7, 9, 11 }, Tempo = 144, Beat = "Gallop", Voice = "MusicBox" },
	Nhal = { Root = 48, Scale = { 0, 1, 4, 5, 7, 8, 11 }, Tempo = 120, Beat = "Dread", Voice = "Bell" },
}

--------------------------------------------------------------------------------
-- COMPOSING
--------------------------------------------------------------------------------
local function seedOf(name: string): number
	local seed = 17
	for index = 1, #name do
		seed = (seed * 31 + string.byte(name, index)) % 1000003
	end
	return seed
end

type Note = { At: number, Degree: number, Force: number }

-- Two bars of melody as a walk over the scale: mostly steps, now and then a leap back.
local function motif(random: Random, busy: number): { Note }
	local notes = {}
	local at, degree = 0, ({ 0, 2, 4 })[random:NextInteger(1, 3)]
	while at < 28 do
		table.insert(notes, { At = at, Degree = degree, Force = random:NextNumber(0.65, 1) })
		at += ({ 4, 4, 6, 8, 2 })[random:NextInteger(1, if busy > 0.6 then 5 else 4)]
		local move = random:NextNumber()
		degree += if move < 0.38 then 1 elseif move < 0.72 then -1 elseif move < 0.84 then 2 elseif move < 0.93 then -2 else 4
		if degree > 9 then
			degree -= 4
		elseif degree < -2 then
			degree += 3
		end
	end
	-- Come to rest on a tone of the chord
	notes[#notes].Degree = ({ 0, 2, 4, 7 })[random:NextInteger(1, 4)]
	return notes
end

-- The form repeats after sixteen bars; "" is a rest where only the harmony goes on.
local FORM = { "A", "A", "B", "A", "", "B", "A", "" }

local function compose(name: string, style: any): any
	local random = Random.new(seedOf(name))
	return {
		Name = name,
		Root = style.Root,
		Scale = style.Scale,
		Tempo = style.Tempo,
		Voice = SAMPLES[style.Voice] or "inst_box",
		Bass = style.Bass ~= false,
		Density = style.Density or 0.6,
		Beat = style.Beat,
		A = motif(random, style.Density or 0.6),
		B = motif(random, style.Density or 0.6),
		Chords = PROGRESSIONS[random:NextInteger(1, #PROGRESSIONS)],
		Step = 0,
		Next = 0,
		Gain = 0,
		Random = Random.new(),
	}
end

local function pitch(song: any, degree: number, octave: number): number
	local size = #song.Scale
	return song.Root + song.Scale[degree % size + 1] + 12 * (math.floor(degree / size) + octave)
end

--------------------------------------------------------------------------------
-- PLAYING
--------------------------------------------------------------------------------
local function note(sample: string, midi: number, force: number)
	if force <= 0.01 then
		return
	end
	local base = AudioConfig.InstrumentBase[sample] or 60
	local source = Client.Audio.sample(sample)
	if not source then
		return
	end
	-- Recordings know their own note; stand-ins are tuned relative to middle D
	local from = if source.Original then base else 74
	Client.Audio.raw(sample, "Music", force, 2 ^ ((midi - from) / 12))
	Music.Notes += 1
end

local function hit(sample: string, force: number, speed: number)
	if force > 0.01 then
		Client.Audio.raw(sample, "Music", force, speed)
	end
end

-- One sixteenth of the quiet piece.
local function playCalm(song: any, gain: number)
	local step = song.Step % 128 -- a bell tolls every eight bars
	local section = math.floor(song.Step / 32) % #FORM + 1
	local inside = song.Step % 32
	local chord = song.Chords[(section - 1) % #song.Chords + 1]
	local random = song.Random
	local theme = FORM[section]
	if theme ~= "" then
		for _, item in song[theme] do
			if item.At == inside and random:NextNumber() < 0.95 then
				note(song.Voice, pitch(song, item.Degree + chord, 1), item.Force * 0.42 * gain)
				-- An octave above, barely there
				if item.Force > 0.9 then
					note(song.Voice, pitch(song, item.Degree + chord, 2), 0.1 * gain)
				end
			end
		end
	end
	if inside % 4 == 0 and random:NextNumber() < song.Density * 0.8 then
		local tones = { 0, 2, 4, 7, 4, 2, 4, 2 }
		note(song.Voice, pitch(song, chord + tones[inside // 4 % 8 + 1], 0), random:NextNumber(0.1, 0.17) * gain)
	end
	if song.Bass and inside == 0 then
		note("inst_bass", pitch(song, chord, -1), 0.4 * gain)
	end
	if inside == 0 then
		note("inst_pad", pitch(song, chord, 0), 0.24 * gain)
		note("inst_pad", pitch(song, chord + 4, 0), 0.17 * gain)
		if theme == "" then
			note("inst_choir", pitch(song, chord + 2, 0), 0.17 * gain)
		end
	end
	if step == 0 and song.Density < 0.5 then
		note("inst_bell", pitch(song, 0, 0), 0.2 * gain)
	end
end

-- One sixteenth of the fight.
local function playFight(song: any, gain: number, fury: number)
	local inside = song.Step % 16
	local bar = math.floor(song.Step / 16)
	local beat = BEATS[song.Beat or "Skirmish"]
	local chord = song.Chords[math.floor(bar / 2) % #song.Chords + 1]
	local random = song.Random
	hit("inst_drum", beat.Drum[inside + 1] * 0.62 * gain, 0.9 + random:NextNumber() * 0.06)
	hit("inst_tick", beat.Tick[inside + 1] * 0.2 * gain * (0.6 + fury * 0.5), 1 + random:NextNumber() * 0.2)
	local low = beat.Bass[inside + 1]
	if low then
		note("inst_bass", pitch(song, chord + low, -1), 0.44 * gain)
	end
	-- Every fourth bar the drums fill
	if bar % 4 == 3 and inside >= 10 then
		hit("inst_drum", 0.4 * gain, 1.25 + (inside - 10) * 0.05)
	end
	if inside % 2 == 0 and fury > 0.35 then
		local run = { 0, 4, 7, 4, 2, 4, 7, 9 }
		note(song.Voice, pitch(song, chord + run[inside // 2 + 1], 1), 0.11 * gain * fury)
	end
	if song.Beat then
		-- Bosses carry their melody through the fight
		local section = math.floor(bar / 2) % 4
		local line = if section == 3 then song.B else song.A
		for _, item in line do
			if item.At == song.Step % 32 then
				note(song.Voice, pitch(song, item.Degree + chord, 1), item.Force * 0.34 * gain)
			end
		end
	end
	if song.Step % 32 == 0 then
		note("inst_choir", pitch(song, chord, 0), 0.3 * gain * (0.4 + fury * 0.6))
		note("inst_pad", pitch(song, chord, -1), 0.26 * gain)
	end
end

local calm: any = nil
local fight: any = nil
local quietUntil = 0
local reverb: ReverbSoundEffect

local function advance(song: any, dt: number, goal: number, rate: number, play: (any, number) -> ())
	song.Gain = MathUtil.approach(song.Gain, goal, rate, dt)
	if song.Gain < 0.02 and goal == 0 then
		song.Next = 0
		return
	end
	local clock = os.clock()
	local length = 60 / song.Tempo / 4
	if song.Next == 0 or clock - song.Next > 0.5 then
		song.Next = clock
	end
	while clock >= song.Next do
		play(song, song.Gain)
		song.Step += 1
		song.Next += length
	end
end

-- Silence for a while (after a boss, during a cinematic).
function Music.hush(seconds: number)
	quietUntil = math.max(quietUntil, os.clock() + seconds)
end

function Music.update(dt: number)
	local region = Client.Sky.Region or "FallenKingdom"
	local style = RegionConfig.get(region).Music
	local boss = Client.Bosses.Current
	local hushed = os.clock() < quietUntil or Music.Scene == "Silence"

	local goal = 0
	if Music.Scene == "World" and not hushed then
		if boss and boss.Alive then
			goal = 0.8 + 0.1 * (boss.Phase or 1)
		elseif Client.State.attribute("InCombat") then
			goal = 0.62
		end
	end
	Music.Intensity = MathUtil.approach(Music.Intensity, math.min(goal, 1), if goal > Music.Intensity then 2.6 else 0.55, dt)

	if not calm or (calm.Name ~= region and calm.Gain < 0.06) then
		calm = compose(region, style)
		reverb.DecayTime = 2 + style.Reverb * 5
		reverb.WetLevel = -14 + style.Reverb * 9
	end
	local want = if hushed or calm.Name ~= region then 0 else math.clamp(1 - Music.Intensity * 1.25, 0, 1)
	advance(calm, dt, want, if want > calm.Gain then 0.6 else 1.6, playCalm)

	local theme = if boss and boss.Alive then boss.Config.Theme else region
	if not fight or (fight.Name ~= theme and fight.Gain < 0.08) then
		if THEMES[theme] then
			fight = compose(theme, THEMES[theme])
		else
			-- The region's own key at the pace of a fight
			fight = compose(region, { Root = style.Root, Scale = style.Scale, Tempo = math.clamp(style.Tempo * 1.85, 112, 140), Voice = style.Voice, Density = 0.8 })
		end
	end
	local fury = Music.Intensity
	local want2 = if fight.Name == theme and Music.Intensity > 0.08 then math.clamp(Music.Intensity * 1.2, 0, 1) else 0
	advance(fight, dt, want2, if want2 > fight.Gain then 3 else 1, function(song, gain)
		playFight(song, gain, fury)
	end)
end

function Music.build()
	local group = Client.Audio.group("Music")
	reverb = Instance.new("ReverbSoundEffect")
	reverb.DecayTime = 5
	reverb.Density = 1
	reverb.Diffusion = 1
	reverb.DryLevel = -1
	reverb.WetLevel = -8
	reverb.Parent = group
end

return Music
