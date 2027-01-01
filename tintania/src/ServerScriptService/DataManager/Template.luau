--!nonstrict
--[[
	Template
	The shape of a profile, and the rules that bring any stored table back into that shape.
	Raise VERSION and add an entry to UPGRADES when the shape changes.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Configurations.Atelier)
local Errands = require(ReplicatedStorage.Configurations.Errands)
local Options = require(ReplicatedStorage.Configurations.Options)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Stamps = require(ReplicatedStorage.Configurations.Stamps)
local Tintlings = require(ReplicatedStorage.Configurations.Tintlings)

local Template = {}

Template.VERSION = 1
local UPGRADES: { [number]: (any) -> any } = {}

local STATS = {
	"Thing", "Splash", "Duet", "Blot", "Bloom", "Sketch", "Great", "Tintling", "Fill", "Visit", "NewPlace", "Talk", "Buy", "Rainbow", "PlayTime",
}

function Template.create(): any
	local stats = {}
	for _, name in STATS do
		stats[name] = 0
	end
	stats.Tintling = 1
	return {
		Version = Template.VERSION,
		Level = 1,
		Xp = 0,
		Drops = 0,
		Owned = { Doodler = true, Paper = true },
		Wearing = table.clone(Atelier.Start),
		Pots = 1,
		Tintlings = { Fleck = true },
		Companion = "Fleck",
		Misses = 0, -- finished things since the last Tintling
		Sketches = {},
		Places = { Village = true },
		Stamps = {},
		Story = { Step = 1, Count = 0 },
		Daily = { Day = 0, Counts = {}, Paid = false },
		Stats = stats,
		Settings = Options.defaults(),
		FirstDay = os.time() // 86400,
	}
end

local function whole(value: any, low: number, high: number, otherwise: number): number
	if type(value) ~= "number" or value ~= value then
		return otherwise
	end
	return math.clamp(math.floor(value), low, high)
end

-- Keeps the keys of a { [id] = true } table that still exist
local function set(value: any, known: (string) -> boolean): { [string]: boolean }
	local result = {}
	if type(value) == "table" then
		for id, owned in value do
			if type(id) == "string" and owned == true and known(id) then
				result[id] = true
			end
		end
	end
	return result
end

function Template.validate(data: any): any
	local clean = Template.create()
	if type(data) ~= "table" then
		return clean
	end
	clean.Level = whole(data.Level, 1, Rules.Levels, 1)
	clean.Xp = whole(data.Xp, 0, 1e7, 0)
	clean.Drops = whole(data.Drops, 0, 1e9, 0)
	clean.Pots = whole(data.Pots, 1, #Atelier.Pots, 1)
	clean.Misses = whole(data.Misses, 0, 1000, 0)
	clean.FirstDay = whole(data.FirstDay, 0, 1e6, clean.FirstDay)

	local owned = set(data.Owned, function(id)
		return Atelier.List[id] ~= nil
	end)
	for id in owned do
		clean.Owned[id] = true
	end
	if type(data.Wearing) == "table" then
		for _, kind in Atelier.Kinds do
			local id = data.Wearing[kind]
			if id == "" and Atelier.Start[kind] == "" then
				clean.Wearing[kind] = ""
			elseif type(id) == "string" and clean.Owned[id] and Atelier.List[id].Kind == kind then
				clean.Wearing[kind] = id
			end
		end
	end
	for id in set(data.Tintlings, function(id)
		return Tintlings.List[id] ~= nil
	end) do
		clean.Tintlings[id] = true
	end
	if type(data.Companion) == "string" and clean.Tintlings[data.Companion] then
		clean.Companion = data.Companion
	end
	clean.Sketches = set(data.Sketches, function(id)
		return #id < 24
	end)
	for id in set(data.Places, function(id)
		return #id < 24
	end) do
		clean.Places[id] = true
	end
	clean.Stamps = set(data.Stamps, function(id)
		return Stamps.List[id] ~= nil
	end)
	if type(data.Story) == "table" then
		clean.Story.Step = whole(data.Story.Step, 1, #Errands.Story + 1, 1)
		clean.Story.Count = whole(data.Story.Count, 0, 1e6, 0)
	end
	if type(data.Daily) == "table" then
		clean.Daily.Day = whole(data.Daily.Day, 0, 1e6, 0)
		clean.Daily.Paid = data.Daily.Paid == true
		for index = 1, Errands.PerDay do
			clean.Daily.Counts[index] = whole(type(data.Daily.Counts) == "table" and data.Daily.Counts[index], 0, 1e6, 0)
		end
	end
	if type(data.Stats) == "table" then
		for _, name in STATS do
			clean.Stats[name] = whole(data.Stats[name], 0, 1e9, clean.Stats[name])
		end
	end
	clean.Settings = Options.sanitize(data.Settings, nil)
	return clean
end

-- Brings an older profile up to date. The second result is "newer" when this server is the old one.
function Template.upgrade(data: any): (any, string?)
	if type(data) ~= "table" then
		return data, nil
	end
	local version = whole(data.Version, 0, 1e6, 0)
	if version > Template.VERSION then
		return data, "newer"
	end
	while version < Template.VERSION do
		local step = UPGRADES[version]
		if step then
			data = step(data)
		end
		version += 1
		data.Version = version
	end
	return data, nil
end

return Template
