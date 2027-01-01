--!nonstrict
--[[
	Music
	A music box that plays the land. Over a grey place it only plucks a note now and then;
	the more colour there is, the fuller it gets: first a bass, then a tune, then bells.
	Every district has its own tune, made from a number, so it is the same every time.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Configurations.Audio)
local Client = require(script.Parent)

local Music = {}

Music.Beats = 0

-- Beats a minute, number the tune is made from, steps the chords begin on
local TUNES: { [string]: any } = {
	Village = { Tempo = 92, Seed = 11, Chords = { 1, 4, 5, 3 }, Octave = 5 },
	Meadow = { Tempo = 84, Seed = 23, Chords = { 1, 3, 5, 4 }, Octave = 5 },
	Bay = { Tempo = 76, Seed = 37, Chords = { 5, 1, 4, 1 }, Octave = 5 },
	Hills = { Tempo = 100, Seed = 41, Chords = { 4, 1, 5, 1 }, Octave = 5 },
	Isles = { Tempo = 68, Seed = 53, Chords = { 5, 3, 1, 4 }, Octave = 10 },
	Great = { Tempo = 132, Seed = 67, Chords = { 5, 5, 4, 3 }, Octave = 5 },
}

local own = Players.LocalPlayer
local current: string? = nil
local tune: any = nil
local clock, step = 0, 0
local level = 0

-- Two bars of eight steps that are varied in the second half
local function compose(name: string): any
	local info = TUNES[name]
	local dice = Random.new(info.Seed)
	local melody = {}
	local at = 3
	for index = 1, 16 do
		local strong = index % 4 == 1
		if strong or dice:NextNumber() < 0.5 then
			at = math.clamp(at + dice:NextInteger(-2, 2), 1, 8)
			melody[index] = at
		end
	end
	return { Name = name, Info = info, Melody = melody }
end

local function play(name: string, volume: number, pitchStep: number)
	Client.Sounds.raw(name, "Music", volume, Audio.pitch(pitchStep))
end

local function beat()
	local info = tune.Info
	local bar = (step // 16) % 4 + 1
	local place = step % 16 + 1
	local chord = info.Chords[bar]
	local fight = tune.Name == "Great"
	local rich = if fight then 1 else level
	-- The chord, plucked; sparse while there is no colour
	if place % 4 == 1 and (rich > 0.12 or place % 8 == 1) then
		play("Note", 0.15 + 0.05 * rich, chord + info.Octave + (place // 4 % 3) * 2 - 2)
	end
	if rich > 0.22 and place % 8 == 1 then
		play("Low", 0.3, chord)
	end
	if rich > 0.34 and tune.Melody[place] then
		local lift = if bar == 4 and place > 8 then 1 else 0
		play("Note", 0.17, tune.Melody[place] + info.Octave + lift)
	end
	if rich > 0.72 and place % 4 == 3 then
		play("Note", 0.07, chord + info.Octave + 7)
	end
	if fight then
		if place % 4 == 1 then
			Client.Sounds.raw("Drum", "Music", 0.5, 1)
		elseif place % 2 == 1 then
			Client.Sounds.raw("Tick", "Music", 0.3, 1.2)
		end
	elseif rich > 0.55 and place % 8 == 5 then
		Client.Sounds.raw("Tick", "Music", 0.16, 1)
	end
	Music.Beats += 1
	step += 1
end

function Music.Update(dt: number)
	if not Client.Sounds.Ready or Client.Settings.get("Music") <= 0 then
		return
	end
	local place: any = own:GetAttribute("District") or "Village"
	local name = if Client.GreatBlot.Mode == "Fight" and place == "Village" then "Great" else place
	local goal = Client.Land.levelAt(place)
	level += (goal - level) * math.min(1, dt * 0.5)
	-- Another place takes over at the next bar
	if name ~= current and (not tune or step % 16 == 0 or name == "Great") then
		current = name
		tune = compose(name)
		step = 0
	end
	clock += dt
	local length = 60 / tune.Info.Tempo / 4 * 2
	if clock >= length then
		clock = math.min(clock - length, length)
		beat()
	end
end

return Music
