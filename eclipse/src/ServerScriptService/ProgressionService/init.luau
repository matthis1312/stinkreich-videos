--!nonstrict
--[[
	ProgressionService
	Experience, levels, attributes, abilities, awakened forms and titles; and the derived
	combat stats everyone else reads through `stats(player)`.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local EventBus = require(ServerScriptService.EventBus)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local Services = require(ServerScriptService.Services)
local StatMath = require(ReplicatedStorage.Shared.StatMath)

local ProgressionService = {}

local cache: { [Player]: any } = {}

--------------------------------------------------------------------------------
-- STATS
--------------------------------------------------------------------------------
-- Recomputes stats after anything that feeds them changed.
function ProgressionService.refresh(player: Player): any
	local data = Services.PlayerData.data(player)
	if not data then
		return nil
	end
	local bonuses = Services.CombatService.bonuses(player)
	local stats = StatMath.derive(data, bonuses)
	cache[player] = stats
	Services.CombatService.applyStats(player, stats)
	player:SetAttribute("Weapon", stats.Weapon)
	local armor = data.Inventory.Items[data.Equipment.Armor]
	player:SetAttribute("Armor", if armor then armor.Id else nil)
	Net.fire(player, "Stats", stats)
	return stats
end

function ProgressionService.stats(player: Player): any
	return cache[player] or ProgressionService.refresh(player)
end

--------------------------------------------------------------------------------
-- EXPERIENCE
--------------------------------------------------------------------------------
function ProgressionService.giveXp(player: Player, amount: number)
	local data = Services.PlayerData.data(player)
	if not data or amount <= 0 then
		return
	end
	local stats = ProgressionService.stats(player)
	amount = math.floor(amount * (1 + (stats.XpBonus or 0)) + 0.5)
	if data.Level >= ProgressionConfig.MaxLevel then
		return
	end
	local level, xp = data.Level, data.Xp + amount
	local gained = 0
	while level < ProgressionConfig.MaxLevel and xp >= ProgressionConfig.xpToNext(level) do
		xp -= ProgressionConfig.xpToNext(level)
		level += 1
		gained += 1
	end
	if level >= ProgressionConfig.MaxLevel then
		xp = 0
	end
	Services.PlayerData.set(player, "Xp", xp)
	if gained > 0 then
		Services.PlayerData.set(player, "Level", level)
		Services.PlayerData.add(player, "AttributePoints", gained * ProgressionConfig.AttributePointsPerLevel)
		Services.PlayerData.add(player, "SkillPoints", gained * ProgressionConfig.SkillPointsPerLevel)
		player:SetAttribute("Level", level)
		ProgressionService.refresh(player)
		Services.CombatService.restore(player)
		Net.fireAll("LevelUp", player, level)
		EventBus.LevelUp:Fire(player, level)
	end
end

--------------------------------------------------------------------------------
-- ABILITIES
--------------------------------------------------------------------------------
local function firstFreeSlot(data: any, ultimate: boolean): string?
	if ultimate then
		return if data.Abilities.Hotbar["4"] then nil else "4"
	end
	for slot = 1, 3 do
		if not data.Abilities.Hotbar[tostring(slot)] then
			return tostring(slot)
		end
	end
	return nil
end

-- Learns an ability without paying for it, and slots it when there is room.
function ProgressionService.learn(player: Player, id: string)
	local data = Services.PlayerData.data(player)
	local ability = AbilityConfig.get(id)
	if not data or not ability or data.Abilities.Levels[id] then
		return
	end
	Services.PlayerData.set(player, "Abilities.Levels." .. id, 1)
	local slot = firstFreeSlot(data, ability.Slot == "Ultimate")
	if slot then
		Services.PlayerData.set(player, "Abilities.Hotbar." .. slot, id)
	end
end

local function upgradeAbility(player: Player, id: string)
	local data = Services.PlayerData.data(player)
	local ability = AbilityConfig.get(id)
	if not data or not ability then
		return
	end
	local level = data.Abilities.Levels[id] or 0
	if level == 0 then
		local cost = AbilityConfig.unlockCost(id)
		if data.Level < ability.Unlock or data.SkillPoints < cost then
			return
		end
		Services.PlayerData.add(player, "SkillPoints", -cost)
		ProgressionService.learn(player, id)
		level = 1
	else
		local cost = AbilityConfig.upgradeCost(id, level)
		if not cost or data.SkillPoints < cost then
			return
		end
		level += 1
		Services.PlayerData.add(player, "SkillPoints", -cost)
		Services.PlayerData.set(player, "Abilities.Levels." .. id, level)
	end
	Net.fire(player, "Notify", { Kind = "Ability", Id = id, Level = level })
	EventBus.AbilityUpgraded:Fire(player, level)
end

local function setHotbar(player: Player, slot: number, id: string?)
	local data = Services.PlayerData.data(player)
	if not data then
		return
	end
	local key = tostring(slot)
	if id == nil then
		Services.PlayerData.set(player, "Abilities.Hotbar." .. key, nil)
		return
	end
	local ability = AbilityConfig.get(id)
	if not ability or not data.Abilities.Levels[id] or (ability.Slot == "Ultimate") ~= (slot == 4) then
		return
	end
	local previous = data.Abilities.Hotbar[key]
	for other, existing in data.Abilities.Hotbar do
		if existing == id and other ~= key then
			-- Already slotted: the two trade places
			Services.PlayerData.set(player, "Abilities.Hotbar." .. other, previous)
			break
		end
	end
	Services.PlayerData.set(player, "Abilities.Hotbar." .. key, id)
end

--------------------------------------------------------------------------------
-- FORMS AND TITLES
--------------------------------------------------------------------------------
function ProgressionService.unlockForm(player: Player, id: string): boolean
	local data = Services.PlayerData.data(player)
	if not data or not FormConfig.Forms[id] or data.Unlocks.Forms[id] then
		return false
	end
	Services.PlayerData.set(player, "Unlocks.Forms." .. id, true)
	if data.Form == "" then
		Services.PlayerData.set(player, "Form", id)
	end
	Net.fire(player, "Notify", { Kind = "Form", Id = id })
	return true
end

function ProgressionService.unlockTitle(player: Player, id: string)
	local data = Services.PlayerData.data(player)
	if data and AchievementConfig.Titles[id] and not data.Unlocks.Titles[id] then
		Services.PlayerData.set(player, "Unlocks.Titles." .. id, true)
		Net.fire(player, "Notify", { Kind = "Title", Id = id })
	end
end

local function setTitle(player: Player, id: string?)
	local data = Services.PlayerData.data(player)
	if data and id and data.Unlocks.Titles[id] then
		Services.PlayerData.set(player, "Title", id)
		player:SetAttribute("Title", id)
	end
end

--------------------------------------------------------------------------------
-- NEW CHARACTERS
--------------------------------------------------------------------------------
-- The one choice made in the main menu. Also hands out the starting gear.
function ProgressionService.chooseSchool(player: Player, school: string): boolean
	local data = Services.PlayerData.data(player)
	if not data or data.School ~= "" or not AbilityConfig.Schools[school] then
		return false
	end
	Services.PlayerData.set(player, "School", school)
	player:SetAttribute("School", school)
	ProgressionService.learn(player, AbilityConfig.Starters[school])
	local sword = Services.InventoryService.grant(player, ProgressionConfig.StartingWeapon, 1, true)
	local armor = Services.InventoryService.grant(player, ProgressionConfig.StartingArmor, 1, true)
	Services.PlayerData.set(player, "Equipment.Weapon", sword or "")
	Services.PlayerData.set(player, "Equipment.Armor", armor or "")
	ProgressionService.refresh(player)
	return true
end

function ProgressionService.Init()
	EventBus.ProfileLoaded:Connect(function(player, session)
		local data = session.Data
		player:SetAttribute("Level", data.Level)
		player:SetAttribute("Title", data.Title)
		player:SetAttribute("School", data.School)
	end)
	EventBus.ProfileReleasing:Connect(function(player)
		cache[player] = nil
	end)
end

function ProgressionService.Start()
	Net.on("SpendAttribute", function(player: Player, attribute: string, amount: number)
		local data = Services.PlayerData.data(player)
		if not data then
			return
		end
		amount = math.min(amount, data.AttributePoints)
		if amount > 0 then
			Services.PlayerData.add(player, "AttributePoints", -amount)
			Services.PlayerData.add(player, "Attributes." .. attribute, amount)
			ProgressionService.refresh(player)
		end
	end)
	Net.on("Respec", function(player: Player)
		local data = Services.PlayerData.data(player)
		if not data then
			return
		end
		local spent = 0
		for _, attribute in ProgressionConfig.AttributeOrder do
			spent += data.Attributes[attribute]
		end
		if spent > 0 and Services.InventoryService.spendGold(player, ProgressionConfig.respecCost(data.Level)) then
			for _, attribute in ProgressionConfig.AttributeOrder do
				Services.PlayerData.set(player, "Attributes." .. attribute, 0)
			end
			Services.PlayerData.add(player, "AttributePoints", spent)
			ProgressionService.refresh(player)
		end
	end)
	Net.on("UpgradeAbility", upgradeAbility)
	Net.on("SetHotbar", setHotbar)
	Net.on("SetTitle", setTitle)
	Net.on("SelectForm", function(player: Player, id: string)
		local data = Services.PlayerData.data(player)
		if data and data.Unlocks.Forms[id] and not player:GetAttribute("Form") then
			Services.PlayerData.set(player, "Form", id)
		end
	end)
end

return ProgressionService
