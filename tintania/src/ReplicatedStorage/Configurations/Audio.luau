--!nonstrict
--[[
	Audio
	Every sound of the game. Tintania needs no uploaded files: all sounds are made from the
	ones that come with every Roblox client, played slower, faster or as a tune.

	Samples   a chain of sounds; the client tests them at the start and uses the first one
	          that exists on this device, so a missing file is never an error
	Cues      what the game asks for

	To use your own recordings, put "rbxassetid://..." first in a chain with Speed 1.
]]
local Audio = {}

local S = "rbxasset://sounds/"
local STEP = S .. "action_footsteps_plastic.mp3"
local JUMP = S .. "action_jump.mp3"
local LAND = S .. "action_jump_land.mp3"
local FALL = S .. "action_falling.ogg"
local RISE = S .. "action_get_up.mp3"
local SWIM = S .. "action_swim.mp3"
local WATER = S .. "impact_water.mp3"
local PING = S .. "electronicpingshort.wav"
local BASS = S .. "bass.wav"
local SNAP = S .. "snap.mp3"
local SWOOSH = S .. "swoosh.wav"
local ROCKET = S .. "Rocket whoosh 01.wav"
local BUTTON = S .. "button.wav"
local CLICK = S .. "clickfast.wav"
local SWITCH = S .. "switch.wav"

local function chain(...: any): { any }
	local list = {}
	for _, entry in { ... } do
		table.insert(list, { Id = entry[1], Speed = entry[2] or 1, Volume = entry[3] or 1 })
	end
	return list
end

Audio.Samples = {
	-- The instrument everything musical is played on
	Note = chain({ PING, 1 }, { JUMP, 2, 0.7 }),
	Low = chain({ PING, 0.5 }, { JUMP, 1, 0.7 }),
	Tick = chain({ CLICK, 1.2 }, { STEP, 2.2, 0.6 }),
	Drum = chain({ BASS, 1.1 }, { LAND, 0.6, 1.2 }),
	-- Paint and water
	Throw = chain({ SWOOSH, 1.7, 0.6 }, { JUMP, 1.9, 0.5 }),
	Splash = chain({ WATER, 1.9, 0.8 }, { SWIM, 1.9, 0.8 }),
	Blotch = chain({ WATER, 1.15 }, { SWIM, 1.2 }),
	Sip = chain({ SWIM, 2.4, 0.6 }, { WATER, 2.6, 0.5 }),
	Bubble = chain({ WATER, 2.6, 0.5 }, { SWIM, 2.6, 0.5 }),
	Stream = chain({ SWIM, 1.1, 0.8 }, { WATER, 1.2, 0.7 }),
	-- Bodies
	Step = chain({ STEP, 1.1, 0.6 }),
	Land = chain({ LAND, 1.1, 0.8 }),
	Boing = chain({ JUMP, 1.35, 1 }),
	Squeak = chain({ JUMP, 2.5, 0.7 }),
	Gulp = chain({ RISE, 1.5, 0.7 }, { JUMP, 0.8, 0.7 }),
	Giggle = chain({ JUMP, 2.9, 0.7 }),
	Groan = chain({ RISE, 0.5, 1.2 }, { JUMP, 0.5 }),
	Stamp = chain({ BASS, 0.7, 1.4 }, { LAND, 0.4, 1.8 }),
	-- Paper and wind
	Paper = chain({ SWOOSH, 1.5, 0.5 }, { STEP, 2, 0.5 }),
	Rustle = chain({ SWOOSH, 2.3, 0.25 }, { STEP, 2.7, 0.3 }),
	Wind = chain({ ROCKET, 1, 0.5 }, { FALL, 1.5, 0.7 }),
	Snap = chain({ SNAP, 1.3, 0.6 }, { STEP, 1.8, 0.8 }),
	-- Interface
	Click = chain({ BUTTON, 1.3, 0.5 }, { CLICK, 1, 0.5 }, { STEP, 2, 0.4 }),
	Hover = chain({ CLICK, 1.7, 0.25 }, { STEP, 2.8, 0.15 }),
	Switch = chain({ SWITCH, 1.3, 0.5 }, { STEP, 1.5, 0.5 }),
} :: { [string]: { any } }

-- Sample, volume, pitch, how much the pitch varies, how far it is heard.
-- Tune: notes of the scale that are played one after the other, Gap seconds apart.
Audio.Cues = {
	-- Interface
	Hover = { Sample = "Hover", Volume = 0.4, Flat = true },
	Click = { Sample = "Click", Volume = 0.8, Flat = true },
	Page = { Sample = "Paper", Volume = 0.8, Pitch = 1.1, Flat = true },
	Open = { Sample = "Paper", Volume = 1, Pitch = 1.2, Flat = true },
	Close = { Sample = "Paper", Volume = 0.8, Pitch = 0.9, Flat = true },
	Toast = { Tune = { 3, 5 }, Gap = 0.09, Volume = 0.5, Flat = true },
	Buy = { Tune = { 3, 5, 6 }, Gap = 0.07, Volume = 0.7, Flat = true },
	Deny = { Sample = "Snap", Volume = 0.7, Pitch = 0.6, Flat = true },
	-- Painting
	Throw = { Sample = "Throw", Volume = 0.6, Vary = 0.1 },
	Splash = { Sample = "Splash", Volume = 0.8, Vary = 0.14 },
	Wrong = { Sample = "Gulp", Volume = 0.5, Pitch = 1.3, Vary = 0.1 },
	Empty = { Sample = "Snap", Volume = 0.5, Pitch = 0.9, Vary = 0.1 },
	Fill = { Sample = "Bubble", Volume = 0.6, Vary = 0.3 },
	Full = { Tune = { 5, 6 }, Gap = 0.06, Volume = 0.6, Flat = true },
	Drop = { Sample = "Note", Volume = 0.22, Pitch = 2, Flat = true },
	-- Getting about
	Step = { Sample = "Step", Volume = 0.35, Vary = 0.16, Range = 50 },
	Land = { Sample = "Land", Volume = 0.6, Vary = 0.1 },
	Bounce = { Sample = "Boing", Volume = 0.9, Pitch = 1, Vary = 0.05 },
	Launch = { Sample = "Boing", Volume = 1, Pitch = 0.7, With = "Wind" },
	Wind = { Sample = "Wind", Volume = 0.6, Pitch = 1 },
	Rush = { Sample = "Wind", Volume = 0.6, Pitch = 1.3 },
	Stream = { Sample = "Stream", Volume = 0.5, Vary = 0.2 },
	Parasol = { Sample = "Paper", Volume = 0.9, Pitch = 0.8, Vary = 0.06 },
	Rustle = { Sample = "Rustle", Volume = 0.5, Vary = 0.3, Range = 50 },
	Washed = { Sample = "Blotch", Volume = 1, Pitch = 0.8 },
	-- Blots
	Hop = { Sample = "Squeak", Volume = 0.16, Pitch = 0.8, Vary = 0.14, Range = 70 },
	Pop = { Sample = "Bubble", Volume = 0.8, Pitch = 0.8 },
	Happy = { Sample = "Giggle", Volume = 0.5, Pitch = 1, Times = 4, Gap = 0.11, Vary = 0.1 },
	Gulp = { Sample = "Gulp", Volume = 0.6, Vary = 0.1 },
	Spit = { Sample = "Throw", Volume = 0.8, Pitch = 0.7 },
	Blotch = { Sample = "Blotch", Volume = 0.6, Vary = 0.14 },
	Sip = { Sample = "Sip", Volume = 0.4, Vary = 0.16, Range = 70 },
	Inked = { Sample = "Blotch", Volume = 0.9, Pitch = 0.7, Flat = true },
	Bubble = { Sample = "Bubble", Volume = 0.7, Pitch = 0.6, Vary = 0.3 },
	Rise = { Sample = "Groan", Volume = 1.2, Range = 300 },
	Laugh = { Sample = "Boing", Volume = 1, Pitch = 0.5, Times = 5, Gap = 0.14, Vary = 0.08, Range = 300 },
	Stamp = { Sample = "Stamp", Volume = 1.2, Range = 260 },
	-- Moments
	Talk = { Sample = "Squeak", Volume = 0.22, Pitch = 0.75, Vary = 0.18, Flat = true },
	Level = { Tune = { 1, 3, 5, 6, 8 }, Gap = 0.08, Volume = 0.8, Flat = true },
	Bloom = { Tune = { 1, 3, 4, 6, 8, 9, 11 }, Gap = 0.09, Volume = 0.9, Flat = true },
	Rainbow = { Tune = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }, Gap = 0.07, Volume = 0.9, Flat = true },
	Sketch = { Tune = { 4, 6, 9 }, Gap = 0.1, Volume = 0.8, Flat = true },
	Tintling = { Tune = { 6, 8, 7, 9, 11 }, Gap = 0.1, Volume = 0.7, Flat = true },
	Stamped = { Sample = "Land", Volume = 0.9, Pitch = 1.5, Flat = true },
	Warning = { Tune = { 3, 2, 1 }, Gap = 0.2, Volume = 0.8, Flat = true, Low = true },
	SunRises = { Tune = { 3, 5, 8, 10 }, Gap = 0.18, Volume = 0.5, Flat = true },
	-- The title: colours run over the village, and out of it again
	Dream = { Tune = { 1, 3, 5, 6, 8 }, Gap = 0.16, Volume = 0.45, Flat = true },
	Drain = { Tune = { 8, 7, 5, 4, 2, 1 }, Gap = 0.13, Volume = 0.55, Flat = true, With = "Washed" },
	PageTurn = { Sample = "Paper", Volume = 1.2, Pitch = 0.6, Flat = true },
} :: { [string]: any }

-- Five notes to the octave: whatever is played together sounds right. 1 is the lowest.
local SCALE = { 0, 2, 4, 7, 9 }
function Audio.pitch(step: number): number
	local index = step - 1
	local semitones = SCALE[index % 5 + 1] + 12 * (index // 5)
	return 2 ^ (semitones / 12)
end

return Audio
