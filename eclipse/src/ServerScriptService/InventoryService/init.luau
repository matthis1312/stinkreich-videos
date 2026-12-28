--!nonstrict
--[[
	InventoryService
	Items, materials, gold, equipping, tempering and salvage. Clients name an item by its
	uid; ownership, cost and location are always checked here.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventBus = require(ServerScriptService.EventBus)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local Services = require(ServerScriptService.Services)
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)
local Template = require(ServerScriptService.PlayerData.Template)

local InventoryService = {}

local GEAR = { Weapon = true, Armor = true, Relic = true }

--------------------------------------------------------------------------------
-- GOLD
--------------------------------------------------------------------------------
function InventoryService.giveGold(player: Player, amount: number): number
	local data = Services.PlayerData.data(player)
	if not data or amount <= 0 then
		return 0
	end
	local find = Services.ProgressionService.stats(player).GoldFind or 0
	amount = math.floor(amount * (1 + find) + 0.5)
	Services.PlayerData.add(player, "Gold", amount)
	EventBus.GoldEarned:Fire(player, amount)
	return amount
end

function InventoryService.spendGold(player: Player, amount: number): boolean
	local data = Services.PlayerData.data(player)
	if not data or amount < 0 or data.Gold < amount then
		return false
	end
	Services.PlayerData.add(player, "Gold", -amount)
	return true
end

--------------------------------------------------------------------------------
-- ITEMS
--------------------------------------------------------------------------------
local function salvageValue(item: any, upgrade: number): (number, number)
	local rarity = RarityConfig.get(item.Rarity)
	return math.floor(rarity.SalvageGold * (1 + item.Level * 0.06)), rarity.SalvageShards + upgrade * 2
end

-- Adds an item. Returns the uid for gear; nil for stackables or when it was salvaged.
function InventoryService.grant(player: Player, id: string, count: number?, silent: boolean?): string?
	local data = Services.PlayerData.data(player)
	local item = ItemConfig.get(id)
	if not data or not item then
		return nil
	end
	local amount = count or 1
	if not GEAR[item.Kind] then
		local bag = if item.Kind == "Key" then "Keys" else "Materials"
		Services.PlayerData.add(player, `Inventory.{bag}.{id}`, amount)
		EventBus.ItemGained:Fire(player, id)
		return nil
	end
	if TableUtil.count(data.Inventory.Items) >= Template.InventoryLimit then
		-- Full bags never lose value: the item is broken down on the spot
		local gold, shards = salvageValue(item, 0)
		InventoryService.giveGold(player, gold)
		Services.PlayerData.add(player, "Inventory.Materials.EclipseShard", shards)
		Net.fire(player, "Notify", { Kind = "BagFull", Id = id })
		return nil
	end
	local uid = "i" .. data.Inventory.NextUid
	Services.PlayerData.add(player, "Inventory.NextUid", 1)
	Services.PlayerData.set(player, "Inventory.Items." .. uid, { Id = id, Upgrade = 0, New = if silent then nil else true })
	EventBus.ItemGained:Fire(player, id)
	return uid
end

function InventoryService.materials(player: Player, id: string): number
	local data = Services.PlayerData.data(player)
	return if data then data.Inventory.Materials[id] or 0 else 0
end

local function equip(player: Player, uid: string)
	local data = Services.PlayerData.data(player)
	local entry = data and data.Inventory.Items[uid]
	local item = entry and ItemConfig.get(entry.Id)
	if not item or Services.CombatService.isBusy(player) then
		return
	end
	Services.PlayerData.set(player, "Equipment." .. item.Kind, uid)
	if entry.New then
		entry.New = nil
		Services.PlayerData.touch(player, "Inventory.Items." .. uid)
	end
	Services.ProgressionService.refresh(player)
end

local function unequip(player: Player, slot: string)
	local data = Services.PlayerData.data(player)
	-- Bare hands have no moveset, so a weapon can only be swapped for another
	if data and slot ~= "Weapon" and data.Equipment[slot] ~= "" and not Services.CombatService.isBusy(player) then
		Services.PlayerData.set(player, "Equipment." .. slot, "")
		Services.ProgressionService.refresh(player)
	end
end

local function upgrade(player: Player, uid: string)
	local data = Services.PlayerData.data(player)
	local entry = data and data.Inventory.Items[uid]
	local item = entry and ItemConfig.get(entry.Id)
	if not item then
		return
	end
	if not Services.WorldService.nearService(player, "Forge") then
		Net.fire(player, "Notify", { Kind = "Info", Text = "Only a smith can temper gear." })
		return
	end
	local cost = ItemConfig.upgradeCost(item, entry.Upgrade)
	if not cost or data.Gold < cost.Gold then
		return
	end
	for material, amount in cost.Materials do
		if (data.Inventory.Materials[material] or 0) < amount then
			return
		end
	end
	Services.PlayerData.add(player, "Gold", -cost.Gold)
	for material, amount in cost.Materials do
		Services.PlayerData.add(player, "Inventory.Materials." .. material, -amount)
	end
	entry.Upgrade += 1
	Services.PlayerData.touch(player, "Inventory.Items." .. uid)
	Services.ProgressionService.refresh(player)
	Net.fire(player, "Notify", { Kind = "Tempered", Id = entry.Id, Upgrade = entry.Upgrade })
	EventBus.ItemUpgraded:Fire(player, entry.Upgrade)
end

local function salvage(player: Player, uids: { string })
	local data = Services.PlayerData.data(player)
	if not data then
		return
	end
	local gold, shards, count = 0, 0, 0
	for _, uid in uids do
		local entry = data.Inventory.Items[uid]
		local item = entry and ItemConfig.get(entry.Id)
		local equipped = data.Equipment.Weapon == uid or data.Equipment.Armor == uid or data.Equipment.Relic == uid
		if item and not entry.Locked and not equipped then
			local itemGold, itemShards = salvageValue(item, entry.Upgrade)
			gold += itemGold
			shards += itemShards
			count += 1
			Services.PlayerData.set(player, "Inventory.Items." .. uid, nil)
		end
	end
	if count > 0 then
		Services.PlayerData.add(player, "Gold", gold)
		Services.PlayerData.add(player, "Inventory.Materials.EclipseShard", shards)
		Net.fire(player, "Notify", { Kind = "Salvaged", Count = count, Gold = gold, Shards = shards })
		EventBus.Salvaged:Fire(player, count)
	end
end

function InventoryService.Init() end

function InventoryService.Start()
	Net.on("Equip", equip)
	Net.on("Unequip", unequip)
	Net.on("UpgradeItem", upgrade)
	Net.on("Salvage", salvage)
	Net.on("LockItem", function(player: Player, uid: string)
		local data = Services.PlayerData.data(player)
		local entry = data and data.Inventory.Items[uid]
		if entry then
			entry.Locked = if entry.Locked then nil else true
			Services.PlayerData.touch(player, "Inventory.Items." .. uid)
		end
	end)
	Net.on("SeenItems", function(player: Player)
		local data = Services.PlayerData.data(player)
		if data then
			for uid, entry in data.Inventory.Items do
				if entry.New then
					entry.New = nil
					Services.PlayerData.touch(player, "Inventory.Items." .. uid)
				end
			end
		end
	end)
end

return InventoryService
