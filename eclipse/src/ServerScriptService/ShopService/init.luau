--!nonstrict
--[[
	ShopService
	Sells what NpcConfig.Shops lists, at ItemConfig prices, to players standing at the counter.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local Services = require(ServerScriptService.Services)

local ShopService = {}

local function buy(player: Player, shopId: string, itemId: string)
	local shop = NpcConfig.Shops[shopId]
	local item = ItemConfig.get(itemId)
	if not shop or not item or not item.Price or not table.find(shop.Items, itemId) then
		return
	end
	if not Services.DialogueService.nearShop(player, shopId) then
		return
	end
	if not Services.InventoryService.spendGold(player, item.Price) then
		Net.fire(player, "Notify", { Kind = "Info", Text = "Not enough gold." })
		return
	end
	Services.InventoryService.grant(player, itemId, 1)
	Net.fire(player, "Notify", { Kind = "Bought", Id = itemId, Gold = item.Price })
end

function ShopService.Init() end

function ShopService.Start()
	Net.on("ShopBuy", buy)
end

return ShopService
