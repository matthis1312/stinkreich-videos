--!nonstrict
--[[
	Template
	Shape of a saved profile, its version history, and the validation every profile passes
	on load and before each save. All dictionary keys are strings so the data survives JSON.

	Changing the shape: raise VERSION and add a step to MIGRATIONS that upgrades the
	previous version. New fields that only need a default do not need a migration;
	`reconcile` fills them in.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)

local Template = {}

Template.VERSION = 1
Template.InventoryLimit = 150

function Template.create(): any
	return {
		Version = Template.VERSION,
		Created = os.time(),
		PlayTime = 0,

		Level = 1,
		Xp = 0,
		Gold = ProgressionConfig.StartingGold,
		AttributePoints = 0,
		SkillPoints = 0,
		Attributes = { Strength = 0, Defense = 0, Agility = 0, Energy = 0, CritPower = 0 },

		School = "", -- empty until the player has chosen
		Abilities = { Levels = {}, Hotbar = {} }, -- Hotbar: "1".."4" -> ability id
		Form = "",

		Inventory = {
			Items = {}, -- uid -> { Id, Upgrade, Locked, New }
			Materials = {},
			Keys = {},
			NextUid = 1,
		},
		Equipment = { Weapon = "", Armor = "", Relic = "" },
		FlaskBonus = 0,

		Quests = {
			Active = {}, -- id -> { "1" = progress, ... , Marks = { [id] = true } }
			Completed = {}, -- id -> time
			Daily = { Day = 0, Ids = {}, Done = {} },
			Tracked = "",
		},
		Unlocks = {
			Waystones = {},
			Regions = {},
			Landmarks = {},
			Echoes = {},
			Flames = {},
			Forms = {},
			Titles = { Awakened = true },
			Bosses = {}, -- id -> times defeated
		},
		Chests = {}, -- id -> time opened
		Achievements = {}, -- id -> time
		Title = "Awakened",
		Stats = {},

		Settings = SettingsConfig.defaults(),
		LastWaystone = "",
	}
end

-- [n] upgrades a version n profile to version n + 1.
local MIGRATIONS: { [number]: (any) -> () } = {}

export type Result = "ok" | "newer"

-- Brings loaded data up to date in place.
function Template.upgrade(data: any): (any, Result)
	local version = if type(data.Version) == "number" then data.Version else 1
	if version > Template.VERSION then
		return data, "newer"
	end
	while version < Template.VERSION do
		local migrate = MIGRATIONS[version]
		if migrate then
			migrate(data)
		end
		version += 1
	end
	data.Version = Template.VERSION
	return data, "ok"
end

local function integer(value: any, min: number, max: number, default: number): number
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(math.floor(value), min, max)
end

local function dictionary(value: any): any
	return if type(value) == "table" then value else {}
end

--[[
	Repairs anything that cannot be right: unknown ids, impossible numbers, missing tables.
	Runs on load and before saving, so one bad write can never lock a player out.
]]
function Template.validate(data: any): any
	data = TableUtil.reconcile(dictionary(data), Template.create())
	data.Level = integer(data.Level, 1, ProgressionConfig.MaxLevel, 1)
	data.Xp = integer(data.Xp, 0, 1e9, 0)
	data.Gold = integer(data.Gold, 0, 1e10, 0)
	data.PlayTime = integer(data.PlayTime, 0, 1e10, 0)
	data.FlaskBonus = integer(data.FlaskBonus, 0, 5, 0)

	-- Attribute points can never exceed what the level grants
	local earned = (data.Level - 1) * ProgressionConfig.AttributePointsPerLevel
	local spent = 0
	for _, attribute in ProgressionConfig.AttributeOrder do
		data.Attributes[attribute] = integer(data.Attributes[attribute], 0, 999, 0)
		spent += data.Attributes[attribute]
	end
	if spent > earned then
		for _, attribute in ProgressionConfig.AttributeOrder do
			data.Attributes[attribute] = 0
		end
		spent = 0
	end
	data.AttributePoints = earned - spent
	data.SkillPoints = integer(data.SkillPoints, 0, 999, 0)

	if data.School ~= "" and not AbilityConfig.Schools[data.School] then
		data.School = ""
	end
	local levels = {}
	for id, level in dictionary(data.Abilities.Levels) do
		if AbilityConfig.get(id) then
			levels[id] = integer(level, 1, AbilityConfig.MaxLevel, 1)
		end
	end
	data.Abilities.Levels = levels
	local hotbar = {}
	for slot = 1, AbilityConfig.HotbarSlots do
		local id = dictionary(data.Abilities.Hotbar)[tostring(slot)]
		if type(id) == "string" and levels[id] then
			hotbar[tostring(slot)] = id
		end
	end
	data.Abilities.Hotbar = hotbar

	local items = {}
	for uid, item in dictionary(data.Inventory.Items) do
		local definition = if type(item) == "table" then ItemConfig.get(item.Id) else nil
		if type(uid) == "string" and definition then
			items[uid] = {
				Id = item.Id,
				Upgrade = integer(item.Upgrade, 0, RarityConfig.get(definition.Rarity).MaxUpgrade, 0),
				Locked = item.Locked == true or nil,
				New = item.New == true or nil,
			}
		end
	end
	data.Inventory.Items = items
	data.Inventory.NextUid = integer(data.Inventory.NextUid, 1, 1e12, 1)
	for _, bag in { "Materials", "Keys" } do
		local clean = {}
		for id, amount in dictionary(data.Inventory[bag]) do
			if ItemConfig.get(id) then
				local count = integer(amount, 0, 1e7, 0)
				if count > 0 then
					clean[id] = count
				end
			end
		end
		data.Inventory[bag] = clean
	end
	for _, slot in { "Weapon", "Armor", "Relic" } do
		local item = items[data.Equipment[slot]]
		local definition = if item then ItemConfig.get(item.Id) else nil
		if not definition or definition.Kind ~= slot then
			data.Equipment[slot] = ""
		end
	end

	local active = {}
	for id, progress in dictionary(data.Quests.Active) do
		if QuestConfig.get(id) and type(progress) == "table" then
			active[id] = progress
		end
	end
	data.Quests.Active = active
	if not QuestConfig.get(data.Quests.Tracked) then
		data.Quests.Tracked = ""
	end
	for id in data.Unlocks.Forms do
		if not FormConfig.Forms[id] then
			data.Unlocks.Forms[id] = nil
		end
	end
	if data.Form ~= "" and not data.Unlocks.Forms[data.Form] then
		data.Form = ""
	end
	if not AchievementConfig.Titles[data.Title] or not data.Unlocks.Titles[data.Title] then
		data.Title = "Awakened"
	end
	data.Settings = SettingsConfig.sanitize(data.Settings)
	return data
end

return Template
