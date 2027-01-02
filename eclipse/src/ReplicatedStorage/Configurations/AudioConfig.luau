--!nonstrict
--[[
	AudioConfig
	Every sound of the game in two layers.

	Samples   recordings. Each has a file in /audio (the original pack) and a chain of
	          sounds that come with every Roblox client. At start the client tests which of
	          them load and uses the first one that does, so a missing file is never heard
	          as silence and never causes an error. `Speed` tunes a stand-in so that it
	          sounds roughly like the original.
	Cues      what the game asks for: one or more samples with volume, pitch and reach.

	No asset id is written here. Ids of uploaded sounds live in AudioAssets.
]]

local AudioConfig = {}

local S = "rbxasset://sounds/"

-- Sounds the engine itself needs for every character; these always exist.
local STEP = S .. "action_footsteps_plastic.mp3"
local JUMP = S .. "action_jump.mp3"
local LAND = S .. "action_jump_land.mp3"
local FALL = S .. "action_falling.ogg"
local FALL_OLD = S .. "action_falling.mp3"
local RISE = S .. "action_get_up.mp3"
local SWIM = S .. "action_swim.mp3"
local SPLASH = S .. "impact_water.mp3"
-- Classic sounds; present in most versions, always tested before use.
local SLASH = S .. "swordslash.wav"
local LUNGE = S .. "swordlunge.wav"
local SHEATH = S .. "unsheath.wav"
local PING = S .. "electronicpingshort.wav"
local BASS = S .. "bass.wav"
local SNAP = S .. "snap.mp3"
local SWOOSH = S .. "swoosh.wav"
local ROCKET = S .. "Rocket whoosh 01.wav"
local SHOT = S .. "Rocket shot.wav"
local BOOM = S .. "collide.wav"
local BLAST = S .. "impact_explosion_03.mp3"
local BUTTON = S .. "button.wav"
local CLICK = S .. "clickfast.wav"
local SWITCH = S .. "switch.wav"
local BELL = S .. "victory.wav"

AudioConfig.Builtin = { STEP, JUMP, LAND, FALL, FALL_OLD, RISE, SWIM, SPLASH, SLASH, LUNGE, SHEATH, PING, BASS, SNAP, SWOOSH, ROCKET, SHOT, BOOM, BLAST, BUTTON, CLICK, SWITCH, BELL }

local function sample(...: any): any
	local chain = {}
	for _, entry in { ... } do
		table.insert(chain, { Id = entry[1], Speed = entry[2] or 1, Volume = entry[3] or 1 })
	end
	return { Chain = chain }
end

AudioConfig.Samples = {
	-- Steel
	slash_light = sample({ SLASH, 1.15 }, { SWOOSH, 1.2 }, { LUNGE, 1.2 }, { JUMP, 1.7, 0.6 }),
	slash_heavy = sample({ LUNGE, 0.8 }, { SLASH, 0.7 }, { SWOOSH, 0.7 }, { JUMP, 0.8, 0.7 }),
	thrust = sample({ LUNGE, 1.25 }, { SLASH, 1.4 }, { JUMP, 1.9, 0.6 }),
	hit_flesh = sample({ BOOM, 1.5 }, { LAND, 1.5 }, { STEP, 0.6, 1.4 }),
	hit_metal = sample({ SHEATH, 1.5 }, { SNAP, 1.3 }, { STEP, 1.9 }),
	hit_heavy = sample({ BLAST, 1.7, 0.6 }, { BASS, 1.3 }, { LAND, 0.7, 1.4 }),
	block = sample({ SHEATH, 1.1 }, { SNAP, 0.9 }, { STEP, 1.3, 1.3 }),
	parry = sample({ SHEATH, 1.9 }, { PING, 1.6 }, { SNAP, 1.6 }, { JUMP, 2.2 }),
	shatter = sample({ SNAP, 0.7 }, { SPLASH, 1.8 }, { LAND, 1.8 }),
	-- Bodies
	dodge = sample({ SWOOSH, 1.4, 0.8 }, { SLASH, 0.9, 0.5 }, { JUMP, 1.3, 0.7 }),
	dash = sample({ ROCKET, 1.5, 0.5 }, { SWOOSH, 1 }, { JUMP, 0.9 }),
	land = sample({ LAND, 1 }),
	hurt = sample({ LAND, 1.25 }, { STEP, 0.7, 1.2 }),
	death = sample({ RISE, 0.55 }, { LAND, 0.5 }),
	gulp = sample({ SWIM, 1.9, 0.7 }, { SPLASH, 1.6, 0.5 }),
	step_grass = sample({ STEP, 0.72, 0.55 }),
	step_stone = sample({ STEP, 1.05, 0.8 }),
	step_dirt = sample({ STEP, 0.82, 0.65 }),
	step_wood = sample({ STEP, 0.9, 0.9 }),
	step_water = sample({ SWIM, 1.4, 0.5 }, { SPLASH, 1.6, 0.4 }),
	-- Magic
	shadow_step = sample({ ROCKET, 0.8, 0.5 }, { FALL, 1.9, 0.6 }, { FALL_OLD, 1.9, 0.6 }),
	shadow_cut = sample({ SLASH, 0.62 }, { LUNGE, 0.7 }, { JUMP, 0.7 }),
	void_burst = sample({ BLAST, 0.62 }, { BASS, 0.7 }, { LAND, 0.42, 1.5 }),
	fire_whoosh = sample({ ROCKET, 0.95, 0.7 }, { FALL, 1.5 }, { FALL_OLD, 1.5 }),
	fire_burst = sample({ BLAST, 1 }, { SHOT, 0.7 }, { LAND, 0.55, 1.5 }),
	meteor = sample({ BLAST, 0.75 }, { BASS, 0.8 }, { LAND, 0.45, 1.6 }),
	cry = sample({ PING, 2.4, 0.7 }, { RISE, 1.9 }),
	zap = sample({ SNAP, 1.5 }, { PING, 2.8, 0.5 }, { JUMP, 2.4 }),
	thunder = sample({ BLAST, 0.5 }, { BASS, 0.5 }, { LAND, 0.34, 1.7 }),
	charge = sample({ ROCKET, 0.6, 0.5 }, { FALL, 1.3, 0.7 }, { FALL_OLD, 1.3, 0.7 }),
	chime = sample({ PING, 1.5, 0.7 }, { JUMP, 2 }),
	arcane_burst = sample({ BLAST, 1.35, 0.7 }, { PING, 0.6 }, { LAND, 0.8, 1.3 }),
	barrier = sample({ PING, 0.75 }, { RISE, 1.4 }),
	star_impact = sample({ SHOT, 1.3, 0.7 }, { PING, 1, 0.8 }, { LAND, 1, 1.2 }),
	rise = sample({ ROCKET, 0.45, 0.8 }, { FALL, 0.9 }, { FALL_OLD, 0.9 }),
	awaken = sample({ BLAST, 0.85 }, { BASS, 1 }, { LAND, 0.5, 1.6 }),
	-- Creatures
	growl = sample({ RISE, 0.5 }, { FALL, 0.6, 0.8 }),
	groan = sample({ RISE, 0.38, 0.9 }, { FALL, 0.45, 0.8 }),
	hiss = sample({ FALL, 2.2, 0.5 }, { FALL_OLD, 2.2, 0.5 }),
	chitter = sample({ CLICK, 1.6 }, { STEP, 2.4 }),
	grind = sample({ STEP, 0.34, 1.5 }, { LAND, 0.4 }),
	enemy_swing = sample({ SLASH, 0.85, 0.8 }, { SWOOSH, 0.85 }, { JUMP, 1, 0.7 }),
	enemy_shot = sample({ SHOT, 1.6, 0.5 }, { LUNGE, 1.5, 0.7 }, { JUMP, 1.5 }),
	blink = sample({ ROCKET, 1.2, 0.5 }, { JUMP, 0.6 }),
	roar = sample({ RISE, 0.3, 1.5 }, { FALL, 0.4, 1.5 }),
	slam = sample({ BLAST, 0.6 }, { BASS, 0.62 }, { LAND, 0.36, 1.8 }),
	giant_step = sample({ BASS, 0.9, 0.8 }, { LAND, 0.42, 1.4 }),
	beam = sample({ ROCKET, 0.35, 1 }, { FALL, 0.8, 1.2 }, { FALL_OLD, 0.8, 1.2 }),
	-- Interface
	ui_hover = sample({ CLICK, 1.5, 0.35 }, { STEP, 2.6, 0.2 }),
	ui_click = sample({ BUTTON, 1.1, 0.6 }, { CLICK, 1, 0.6 }, { STEP, 2, 0.4 }),
	ui_open = sample({ SWOOSH, 1.6, 0.4 }, { JUMP, 1.9, 0.35 }),
	ui_close = sample({ SWOOSH, 1.2, 0.35 }, { JUMP, 1.4, 0.3 }),
	ui_deny = sample({ SNAP, 0.6, 0.6 }, { STEP, 0.7, 0.8 }),
	ui_loot = sample({ PING, 1.34, 0.6 }, { JUMP, 2.3, 0.5 }),
	-- World
	chest = sample({ SHEATH, 0.7 }, { RISE, 0.8 }),
	kindle = sample({ ROCKET, 1.1, 0.6 }, { FALL, 1.7, 0.7 }),
	crow = sample({ RISE, 2.2, 0.4 }),
	chitter_loop = sample({ CLICK, 2.4, 0.2 }),
	drip = sample({ PING, 3, 0.3 }, { SPLASH, 2.4, 0.3 }),
	-- Long, looped
	wind = sample({ FALL, 0.55, 0.5 }, { FALL_OLD, 0.55, 0.5 }),
	water = sample({ FALL, 1.25, 0.6 }, { FALL_OLD, 1.25, 0.6 }),
	fire = sample({ FALL, 0.95, 0.4 }, { FALL_OLD, 0.95, 0.4 }),
	hum = sample({ FALL, 0.28, 0.9 }, { FALL_OLD, 0.28, 0.9 }),
	-- Instruments. Base is the note the original recording plays; stand-ins share one
	-- unknown pitch, which only transposes the whole piece.
	inst_box = sample({ PING, 1 }),
	inst_glass = sample({ PING, 1, 0.8 }),
	inst_bell = sample({ PING, 0.5, 0.9 }),
	inst_bass = sample({ PING, 0.5, 1 }),
	inst_pad = sample(),
	inst_drum = sample({ BASS, 1 }, { LAND, 0.5, 1.5 }),
	inst_tick = sample({ CLICK, 0.9 }, { STEP, 1.6 }),
	inst_choir = sample(),
} :: { [string]: any }

-- Note (MIDI number) the original recordings of the instruments are tuned to.
AudioConfig.InstrumentBase = { inst_box = 72, inst_glass = 69, inst_bell = 60, inst_bass = 36, inst_pad = 57, inst_choir = 57 }

--------------------------------------------------------------------------------
-- CUES
--------------------------------------------------------------------------------
--[[
	{ sample, volume, pitch low, pitch high, delay }
	Options: Range (studs it carries), Group (Effects | Interface | Ambience), Gap (shortest
	time between two of the same), Loud (never skipped when voices run out)
]]
local function cue(layers: { any }, options: any?): any
	local list = {}
	for _, layer in layers do
		table.insert(list, { Sample = layer[1], Volume = layer[2] or 0.5, Low = layer[3] or 0.95, High = layer[4] or layer[3] or 1.05, Delay = layer[5] or 0 })
	end
	local result = options or {}
	result.Layers = list
	result.Group = result.Group or "Effects"
	result.Range = result.Range or 110
	result.Gap = result.Gap or 0.04
	return result
end
local function ui(layers: { any }): any
	return cue(layers, { Group = "Interface", Gap = 0.05 })
end

AudioConfig.Cues = {
	-- Weapons
	SwingSword = cue({ { "slash_light", 0.42, 0.95, 1.08 } }),
	SwingGreatsword = cue({ { "slash_heavy", 0.52, 0.78, 0.88 }, { "slash_light", 0.2, 0.6, 0.7 } }),
	SwingDaggers = cue({ { "slash_light", 0.34, 1.28, 1.45 } }),
	SwingDualBlades = cue({ { "slash_light", 0.38, 1.08, 1.24 } }),
	SwingStaff = cue({ { "slash_light", 0.3, 0.8, 0.95 }, { "chime", 0.1, 0.8, 1 } }),
	SwingHeavy = cue({ { "slash_heavy", 0.6, 0.86, 0.98 }, { "slash_light", 0.3, 0.7, 0.8, 0.04 } }),
	Thrust = cue({ { "thrust", 0.45, 1, 1.12 } }),
	ImpactSword = cue({ { "hit_flesh", 0.46, 0.95, 1.1 }, { "hit_metal", 0.26, 1, 1.2 } }),
	ImpactGreatsword = cue({ { "hit_heavy", 0.5, 0.95, 1.06 }, { "hit_flesh", 0.5, 0.7, 0.8 }, { "hit_metal", 0.24, 0.7, 0.8 } }),
	ImpactDaggers = cue({ { "hit_flesh", 0.38, 1.25, 1.45 }, { "hit_metal", 0.22, 1.35, 1.6 } }),
	ImpactDualBlades = cue({ { "hit_flesh", 0.4, 1.08, 1.25 }, { "hit_metal", 0.26, 1.15, 1.35 } }),
	ImpactStaff = cue({ { "hit_flesh", 0.36, 1, 1.15 }, { "arcane_burst", 0.24, 1.2, 1.4 } }),
	ImpactHeavy = cue({ { "hit_heavy", 0.62, 0.84, 0.95 }, { "hit_flesh", 0.5, 0.7, 0.82 }, { "hit_metal", 0.3, 0.85, 1 } }, { Loud = true }),
	Critical = cue({ { "parry", 0.34, 1.05, 1.16 }, { "hit_heavy", 0.3, 1.2, 1.3 } }),
	StaffShot = cue({ { "star_impact", 0.3, 1.25, 1.45 }, { "chime", 0.16, 1.1, 1.3 } }),
	-- Defence
	Guard = cue({ { "block", 0.3, 1.15, 1.25 } }),
	Block = cue({ { "block", 0.55, 0.92, 1.04 }, { "hit_heavy", 0.2, 1.1, 1.2 } }),
	Parry = cue({ { "parry", 0.66, 0.96, 1.02 }, { "chime", 0.3, 1.5, 1.5 }, { "hit_heavy", 0.3, 1.3, 1.3 } }, { Loud = true }),
	GuardBreak = cue({ { "shatter", 0.7, 0.9, 1 }, { "hit_heavy", 0.5, 0.8, 0.9 } }, { Loud = true }),
	Dodge = cue({ { "dodge", 0.34, 0.95, 1.1 } }),
	Dash = cue({ { "dash", 0.42, 0.95, 1.08 } }),
	PerfectDodge = cue({ { "chime", 0.46, 0.75, 0.75 }, { "rise", 0.3, 1.8, 1.8 }, { "parry", 0.22, 0.6, 0.6 } }, { Loud = true }),
	Hurt = cue({ { "hurt", 0.5, 0.92, 1.08 } }),
	HurtHeavy = cue({ { "hurt", 0.6, 0.75, 0.85 }, { "hit_heavy", 0.46, 0.8, 0.9 } }, { Loud = true }),
	PlayerDeath = cue({ { "death", 0.7, 0.8, 0.84 }, { "void_burst", 0.4, 0.6, 0.6, 0.1 } }, { Loud = true }),
	Flask = cue({ { "gulp", 0.5, 1, 1.05 }, { "chime", 0.22, 1.2, 1.2, 0.3 } }),
	LandSoft = cue({ { "land", 0.24, 1, 1.15 } }),
	LandHard = cue({ { "land", 0.5, 0.75, 0.85 }, { "hit_heavy", 0.2, 0.8, 0.9 } }),
	-- Feet
	StepGrass = cue({ { "step_grass", 0.26, 0.9, 1.12 } }, { Range = 46 }),
	StepStone = cue({ { "step_stone", 0.28, 0.92, 1.1 } }, { Range = 54 }),
	StepDirt = cue({ { "step_dirt", 0.27, 0.9, 1.1 } }, { Range = 46 }),
	StepWood = cue({ { "step_wood", 0.3, 0.9, 1.1 } }, { Range = 54 }),
	StepWater = cue({ { "step_water", 0.3, 0.9, 1.15 } }, { Range = 54 }),
	-- Spells
	ShadowStep = cue({ { "shadow_step", 0.5, 1.1, 1.2 }, { "blink", 0.3, 0.8, 0.9 } }),
	ShadowCut = cue({ { "shadow_cut", 0.5, 0.95, 1.08 }, { "void_burst", 0.3, 1.3, 1.4, 0.05 } }),
	VoidSlash = cue({ { "shadow_cut", 0.6, 0.82, 0.9 }, { "shadow_step", 0.4, 0.7, 0.8 } }),
	PhantomCall = cue({ { "shadow_step", 0.46, 0.7, 0.76 }, { "chime", 0.2, 0.5, 0.5 } }),
	EclipseGather = cue({ { "charge", 0.7, 0.55, 0.55 }, { "hum", 0.5, 1.4, 1.4 } }, { Range = 190, Loud = true }),
	EclipseBurst = cue({ { "void_burst", 0.9, 0.78, 0.8 }, { "thunder", 0.5, 0.8, 0.8 }, { "chime", 0.3, 0.4, 0.4 } }, { Range = 240, Loud = true }),
	FlameWave = cue({ { "fire_whoosh", 0.6, 0.95, 1.05 }, { "fire_burst", 0.3, 1.3, 1.4, 0.08 } }),
	MeteorLeap = cue({ { "fire_whoosh", 0.5, 1.25, 1.35 } }),
	MeteorImpact = cue({ { "meteor", 0.8, 0.9, 0.96 }, { "fire_burst", 0.5, 0.8, 0.9, 0.03 } }, { Range = 190, Loud = true }),
	FireBurst = cue({ { "fire_burst", 0.5, 0.95, 1.1 } }),
	FlameBrand = cue({ { "fire_whoosh", 0.5, 0.75, 0.8 }, { "kindle", 0.4, 0.9, 1 } }),
	PhoenixRise = cue({ { "rise", 0.7, 1, 1 }, { "fire_whoosh", 0.5, 0.6, 0.6 } }, { Range = 200, Loud = true }),
	PhoenixCry = cue({ { "cry", 0.6, 1, 1 }, { "cry", 0.4, 1.33, 1.33, 0.14 }, { "fire_burst", 0.7, 0.75, 0.75 } }, { Range = 240, Loud = true }),
	Quake = cue({ { "slam", 0.7, 0.85, 0.95 } }, { Range = 190 }),
	ThunderDash = cue({ { "zap", 0.5, 0.9, 1 }, { "dash", 0.4, 1.3, 1.4 } }),
	ThunderClap = cue({ { "zap", 0.55, 0.8, 0.9 }, { "thunder", 0.5, 1.5, 1.6 } }, { Range = 190 }),
	Arc = cue({ { "zap", 0.3, 1.2, 1.5 } }),
	SpearCharge = cue({ { "charge", 0.5, 1.2, 1.2 }, { "zap", 0.2, 1.6, 1.7 } }),
	SpearThrow = cue({ { "zap", 0.5, 0.7, 0.75 }, { "slash_heavy", 0.5, 1.2, 1.3 } }),
	SpearImpact = cue({ { "zap", 0.55, 0.6, 0.65 }, { "thunder", 0.5, 1.7, 1.8 } }, { Range = 190 }),
	StormCall = cue({ { "thunder", 0.6, 1, 1 }, { "charge", 0.4, 0.9, 0.9 } }, { Range = 200 }),
	ThunderStrike = cue({ { "thunder", 0.7, 1.25, 1.4 }, { "zap", 0.5, 0.6, 0.7 } }, { Range = 220 }),
	ThunderAwaken = cue({ { "thunder", 0.9, 0.9, 0.9 }, { "zap", 0.6, 0.5, 0.5 }, { "awaken", 0.5, 1.2, 1.2 } }, { Range = 260, Loud = true }),
	Feather = cue({ { "chime", 0.3, 1.6, 1.9 }, { "slash_light", 0.2, 1.5, 1.7 } }),
	ArcaneFold = cue({ { "charge", 0.5, 1.4, 1.4 }, { "chime", 0.3, 0.7, 0.7 } }),
	ArcaneBurst = cue({ { "arcane_burst", 0.6, 0.92, 1.04 }, { "chime", 0.24, 0.9, 1.1 } }),
	BarrierRaise = cue({ { "barrier", 0.6, 0.95, 1 }, { "chime", 0.3, 1, 1, 0.1 } }),
	BarrierShatter = cue({ { "shatter", 0.6, 1, 1.1 }, { "chime", 0.3, 1.4, 1.4 } }),
	AstralRise = cue({ { "rise", 0.5, 1.3, 1.3 }, { "chime", 0.3, 0.6, 0.6 } }),
	AstralPulse = cue({ { "arcane_burst", 0.56, 0.75, 0.8 }, { "star_impact", 0.3, 0.9, 1 } }),
	SkyOpens = cue({ { "rise", 0.7, 0.7, 0.7 }, { "chime", 0.5, 0.5, 0.5 }, { "chime", 0.4, 0.75, 0.75, 0.25 } }, { Range = 260, Loud = true }),
	CometImpact = cue({ { "meteor", 0.9, 0.95, 1 }, { "star_impact", 0.5, 0.6, 0.6 } }, { Range = 260, Loud = true }),
	CrystalShatter = cue({ { "shatter", 0.34, 1.3, 1.5 }, { "chime", 0.2, 1.5, 1.7 } }),
	StarImpact = cue({ { "star_impact", 0.46, 0.9, 1.15 } }),
	Bloom = cue({ { "chime", 0.34, 0.9, 1.1 }, { "barrier", 0.26, 1.4, 1.5 } }),
	AwakenRise = cue({ { "charge", 0.8, 0.6, 0.6 }, { "rise", 0.6, 0.8, 0.8 } }, { Range = 220, Loud = true }),
	AwakenBurst = cue({ { "awaken", 1, 0.8, 0.8 }, { "thunder", 0.5, 0.9, 0.9 }, { "cry", 0.3, 0.5, 0.5 } }, { Range = 280, Loud = true }),
	FormEnd = cue({ { "rise", 0.4, 0.6, 0.6 }, { "shatter", 0.3, 0.7, 0.7 } }),
	Denied = ui({ { "ui_deny", 0.4, 1, 1 } }),
	-- Enemies
	AlertHollow = cue({ { "groan", 0.5, 0.95, 1.1 } }),
	AlertBeast = cue({ { "growl", 0.55, 1, 1.2 } }),
	AlertVoid = cue({ { "hiss", 0.45, 0.8, 1 } }),
	AlertWild = cue({ { "chitter", 0.45, 0.9, 1.2 } }),
	AlertConstruct = cue({ { "grind", 0.6, 0.8, 0.9 } }),
	DeathHollow = cue({ { "groan", 0.5, 0.75, 0.85 }, { "hit_metal", 0.3, 0.6, 0.7, 0.3 } }),
	DeathBeast = cue({ { "growl", 0.5, 0.7, 0.8 }, { "void_burst", 0.2, 1.4, 1.5, 0.2 } }),
	DeathVoid = cue({ { "hiss", 0.5, 0.6, 0.7 }, { "void_burst", 0.3, 1.3, 1.4, 0.1 } }),
	DeathWild = cue({ { "chitter", 0.5, 0.7, 0.8 }, { "chime", 0.16, 0.7, 0.8 } }),
	DeathConstruct = cue({ { "grind", 0.7, 0.6, 0.7 }, { "slam", 0.4, 1.1, 1.2, 0.5 } }),
	EnemyWindup = cue({ { "chime", 0.14, 1.9, 2 } }, { Range = 70 }),
	EnemySwing = cue({ { "enemy_swing", 0.4, 0.9, 1.1 } }),
	EnemyHeavy = cue({ { "slash_heavy", 0.55, 0.65, 0.75 }, { "slam", 0.26, 1.2, 1.3 } }),
	EnemyShot = cue({ { "enemy_shot", 0.4, 0.95, 1.1 } }),
	EnemyBlink = cue({ { "blink", 0.36, 0.9, 1.1 } }),
	Stagger = cue({ { "shatter", 0.5, 0.95, 1.05 }, { "hit_heavy", 0.44, 0.9, 1 } }, { Loud = true }),
	HeavyLand = cue({ { "slam", 0.5, 1.1, 1.25 } }, { Range = 150 }),
	ArrowHit = cue({ { "thrust", 0.3, 1.4, 1.6 }, { "hit_flesh", 0.2, 1.5, 1.7 } }),
	VoidBurst = cue({ { "void_burst", 0.5, 0.95, 1.1 } }, { Range = 150 }),
	-- Bosses
	BossRoar = cue({ { "roar", 0.95, 0.9, 0.95 }, { "slam", 0.4, 0.7, 0.7 } }, { Range = 320, Loud = true }),
	BossWindup = cue({ { "groan", 0.3, 0.6, 0.72 } }, { Range = 190 }),
	BossSwing = cue({ { "slash_heavy", 0.8, 0.5, 0.58 }, { "enemy_swing", 0.4, 0.5, 0.6 } }, { Range = 220, Loud = true }),
	BossShot = cue({ { "enemy_shot", 0.6, 0.6, 0.7 }, { "star_impact", 0.3, 0.6, 0.7 } }, { Range = 220 }),
	BossWave = cue({ { "slam", 0.7, 0.8, 0.9 }, { "fire_whoosh", 0.4, 0.5, 0.6 } }, { Range = 240, Loud = true }),
	BossSummon = cue({ { "charge", 0.6, 0.5, 0.5 }, { "hiss", 0.4, 0.5, 0.6 } }, { Range = 220 }),
	BossCall = cue({ { "roar", 0.6, 1.2, 1.3 } }, { Range = 260 }),
	BossSlam = cue({ { "slam", 0.85, 0.8, 0.9 } }, { Range = 260, Loud = true }),
	BossLeap = cue({ { "fire_whoosh", 0.5, 0.6, 0.7 }, { "grind", 0.4, 0.7, 0.8 } }, { Range = 220 }),
	BossDash = cue({ { "dash", 0.8, 0.6, 0.7 }, { "roar", 0.4, 1.3, 1.4 } }, { Range = 220, Loud = true }),
	BossStagger = cue({ { "shatter", 0.9, 0.7, 0.75 }, { "slam", 0.6, 0.7, 0.75 }, { "groan", 0.6, 0.5, 0.5, 0.2 } }, { Range = 280, Loud = true }),
	BossPhase = cue({ { "roar", 1, 0.7, 0.72 }, { "awaken", 0.7, 0.7, 0.7 } }, { Range = 340, Loud = true }),
	BossDeath = cue({ { "roar", 0.9, 0.5, 0.5 }, { "void_burst", 0.7, 0.5, 0.5, 0.6 }, { "chime", 0.5, 0.4, 0.4, 2.2 } }, { Range = 340, Loud = true }),
	GiantStep = cue({ { "giant_step", 0.5, 0.9, 1.05 } }, { Range = 170 }),
	Beam = cue({ { "beam", 0.8, 0.95, 1 }, { "charge", 0.4, 1.4, 1.4 } }, { Range = 260, Loud = true }),
	WipeWarning = cue({ { "charge", 0.8, 0.45, 0.45 }, { "inst_bell", 0.5, 0.5, 0.5 } }, { Range = 340, Loud = true }),
	WipeBlast = cue({ { "awaken", 1, 0.6, 0.6 }, { "thunder", 0.8, 0.7, 0.7 } }, { Range = 340, Loud = true }),
	-- World
	Chest = cue({ { "chest", 0.5, 0.95, 1 }, { "chime", 0.3, 1, 1, 0.3 }, { "chime", 0.26, 1.5, 1.5, 0.42 } }),
	Attune = cue({ { "barrier", 0.5, 0.7, 0.7 }, { "chime", 0.4, 1, 1, 0.2 }, { "chime", 0.34, 1.335, 1.335, 0.4 }, { "chime", 0.3, 2, 2, 0.6 } }, { Loud = true }),
	Rest = cue({ { "barrier", 0.4, 0.8, 0.8 }, { "chime", 0.26, 0.9, 0.9, 0.2 } }),
	Echo = cue({ { "chime", 0.4, 1.2, 1.2 }, { "chime", 0.34, 1.5, 1.5, 0.12 }, { "chime", 0.3, 1.8, 1.8, 0.24 }, { "rise", 0.2, 1.6, 1.6 } }, { Loud = true }),
	Kindle = cue({ { "kindle", 0.6, 0.9, 1 }, { "fire_burst", 0.3, 1.2, 1.3, 0.05 } }),
	Inspect = cue({ { "chime", 0.2, 0.8, 0.9 } }),
	Travel = cue({ { "rise", 0.5, 1, 1 }, { "blink", 0.3, 0.7, 0.7, 0.3 } }, { Loud = true }),
	Crow = cue({ { "crow", 0.34, 0.9, 1.1 }, { "crow", 0.26, 1, 1.2, 0.34 } }, { Range = 130, Group = "Ambience" }),
	Bell = cue({ { "inst_bell", 0.7, 0.5, 0.5 }, { "inst_bell", 0.3, 0.75, 0.75 } }, { Range = 420, Group = "Ambience" }),
	Thunder = cue({ { "thunder", 0.8, 0.7, 1 } }, { Group = "Ambience" }),
	Region = ui({ { "inst_bell", 0.5, 0.5, 0.5 }, { "inst_choir", 0.4, 1, 1 }, { "rise", 0.24, 0.6, 0.6 } }),
	Secret = ui({ { "chime", 0.4, 0.8, 0.8 }, { "chime", 0.36, 1.068, 1.068, 0.14 }, { "chime", 0.32, 1.2, 1.2, 0.28 }, { "chime", 0.3, 1.6, 1.6, 0.42 } }),
	-- Interface
	Hover = ui({ { "ui_hover", 0.22, 0.98, 1.04 } }),
	Click = ui({ { "ui_click", 0.4, 0.98, 1.02 } }),
	Open = ui({ { "ui_open", 0.4, 1, 1 } }),
	Close = ui({ { "ui_close", 0.36, 1, 1 } }),
	Page = ui({ { "ui_open", 0.26, 1.3, 1.35 } }),
	Equip = ui({ { "chest", 0.4, 1.4, 1.5 }, { "hit_metal", 0.24, 1.2, 1.3, 0.06 } }),
	Forge = ui({ { "hit_metal", 0.6, 0.6, 0.62 }, { "parry", 0.4, 0.8, 0.8, 0.02 }, { "chime", 0.3, 1.2, 1.2, 0.3 } }),
	Coins = ui({ { "ui_loot", 0.34, 1.2, 1.3 }, { "ui_loot", 0.28, 1.5, 1.6, 0.07 } }),
	LootCommon = ui({ { "ui_loot", 0.34, 1, 1 } }),
	LootRare = ui({ { "ui_loot", 0.4, 1, 1 }, { "chime", 0.34, 1.5, 1.5, 0.1 } }),
	LootLegendary = ui({ { "chime", 0.5, 0.75, 0.75 }, { "chime", 0.46, 1, 1, 0.12 }, { "chime", 0.42, 1.5, 1.5, 0.24 }, { "awaken", 0.3, 1.4, 1.4 } }),
	LevelUp = ui({ { "chime", 0.5, 0.75, 0.75 }, { "chime", 0.46, 0.944, 0.944, 0.1 }, { "chime", 0.44, 1.124, 1.124, 0.2 }, { "chime", 0.46, 1.5, 1.5, 0.32 }, { "rise", 0.34, 1.2, 1.2 } }),
	Learn = ui({ { "barrier", 0.4, 1, 1 }, { "chime", 0.36, 1.2, 1.2, 0.1 } }),
	QuestNew = ui({ { "inst_bell", 0.36, 1, 1 }, { "chime", 0.24, 1.5, 1.5, 0.12 } }),
	QuestStep = ui({ { "chime", 0.24, 1.335, 1.335 } }),
	QuestDone = ui({ { "inst_bell", 0.4, 1, 1 }, { "chime", 0.34, 1.26, 1.26, 0.12 }, { "chime", 0.32, 1.5, 1.5, 0.24 }, { "chime", 0.3, 2, 2, 0.36 } }),
	Achievement = ui({ { "chime", 0.4, 1, 1 }, { "chime", 0.36, 1.26, 1.26, 0.1 }, { "chime", 0.36, 2, 2, 0.24 } }),
	Notice = ui({ { "chime", 0.22, 1.1, 1.1 } }),
	Voice = ui({ { "ui_hover", 0.26, 0.9, 1.15 } }),
	Ready = ui({ { "chime", 0.16, 1.8, 1.8 } }),
	LowHealth = ui({ { "giant_step", 0.4, 1.1, 1.1 }, { "giant_step", 0.3, 1, 1, 0.18 } }),
	AwakeningReady = ui({ { "rise", 0.3, 1.4, 1.4 }, { "chime", 0.3, 0.75, 0.75, 0.1 } }),
	BossCard = ui({ { "inst_drum", 0.9, 0.6, 0.6 }, { "inst_bell", 0.4, 0.4, 0.4 } }),
	Victory = ui({ { "inst_bell", 0.5, 0.75, 0.75 }, { "chime", 0.4, 0.75, 0.75, 0.2 }, { "chime", 0.4, 0.944, 0.944, 0.45 }, { "chime", 0.4, 1.124, 1.124, 0.7 }, { "chime", 0.46, 1.5, 1.5, 1 } }),
} :: { [string]: any }

-- Which footstep a surface makes.
local M = Enum.Material
AudioConfig.Surfaces = {
	[M.Grass] = "StepGrass",
	[M.LeafyGrass] = "StepGrass",
	[M.Ground] = "StepDirt",
	[M.Mud] = "StepDirt",
	[M.Sand] = "StepDirt",
	[M.Snow] = "StepDirt",
	[M.Wood] = "StepWood",
	[M.WoodPlanks] = "StepWood",
	[M.Water] = "StepWater",
} :: { [Enum.Material]: string }

-- Looped beds and the small sounds that appear inside them.
AudioConfig.Beds = {
	WindLow = { { "wind", 0.3, 0.9 } },
	WindHigh = { { "wind", 0.42, 1.35 } },
	Leaves = { { "wind", 0.26, 1.15 } },
	CaveAir = { { "hum", 0.34, 1.5 }, { "wind", 0.1, 0.7 } },
	VoidHum = { { "hum", 0.5, 1 }, { "wind", 0.14, 0.5 } },
	Rain = { { "water", 0.34, 1.7 } },
	Storm = { { "water", 0.3, 1.5 }, { "wind", 0.4, 1.2 } },
	Water = { { "water", 0.4, 1 } },
} :: { [string]: any }

AudioConfig.Details = {
	-- { sample, volume, pitch low, pitch high, seconds between low, high, repeats }
	Crow = { "crow", 0.16, 0.8, 1, 18, 44, 2 },
	DistantBell = { "inst_bell", 0.16, 0.375, 0.375, 40, 90, 1 },
	Chime = { "chime", 0.07, 0.9, 1.8, 9, 24, 3 },
	Bird = { "chitter", 0.05, 1.6, 2.3, 7, 20, 3 },
	Drip = { "drip", 0.14, 0.7, 1.3, 3, 9, 1 },
	StoneGroan = { "grind", 0.16, 0.4, 0.6, 24, 60, 1 },
	Whisper = { "hiss", 0.1, 0.5, 0.9, 14, 34, 2 },
	Crickets = { "chitter_loop", 0.05, 1, 1.15, 1.2, 3.4, 3 },
} :: { [string]: any }

-- Sounds that stand somewhere in the world (tag "AmbientSound").
AudioConfig.Spots = {
	Waterfall = { Sample = "water", Volume = 0.7, Pitch = 0.9, Range = 170 },
	Rift = { Sample = "hum", Volume = 0.8, Pitch = 1.3, Range = 110 },
	Wind = { Sample = "wind", Volume = 0.6, Pitch = 1.7, Range = 80 },
	Forge = { Sample = "fire", Volume = 0.6, Pitch = 1, Range = 55 },
	Fountain = { Sample = "water", Volume = 0.42, Pitch = 1.55, Range = 62 },
} :: { [string]: any }

return AudioConfig
