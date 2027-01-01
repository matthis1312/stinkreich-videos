--!nonstrict
--[[
	Shop
	What a trader sells. Goods on the left, the chosen one on the right.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cells = require(script.Parent.Cells)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new

return function(root: Frame, trove: any, Client: any, argument: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local shopId = argument and argument.Shop or "Bram"
	local shop = NpcConfig.Shops[shopId] or { Items = {} }
	local edge, top = if compact then 20 else 56, if compact then 66 else 122
	local tall = canvas.Y - top - (if compact then 14 else 48)
	local wide = math.min(canvas.X - edge * 2, 1380)
	local left = math.floor((canvas.X - wide) / 2)
	local listWide = math.floor(wide * (if compact then 0.5 else 0.48))
	local sheetWide = wide - listWide - (if compact then 12 else 22)
	local api: any = {}
	local selected = shop.Items[1]
	local dirty = true

	local goods = UI.panel(root, { Name = "Goods", Position = offset(left, top), Size = offset(listWide, tall) })
	local pad = if compact then 12 else 24
	local list = UI.scroll(goods, { Name = "List", Position = offset(pad - 2, if compact then 10 else 22), Size = UDim2.new(1, -pad - 2, 1, if compact then -20 else -44) }, if compact then 6 else 9)
	local sheet = UI.panel(root, { Name = "Sheet", Position = offset(left + wide - sheetWide, top), Size = offset(sheetWide, tall) })
	local inner = if compact then 18 else 34
	local content = UI.frame(sheet, { Name = "Content", Position = offset(inner, if compact then 12 else 28), Size = UDim2.new(1, -inner * 2, 1, if compact then -26 else -60) })

	local rows: { [string]: any } = {}
	local high = if compact then 68 else 92
	for order, id in shop.Items do
		local item = ItemConfig.get(id)
		if item and item.Price then
			local rarity = RarityConfig.get(item.Rarity)
			local row = UI.new("TextButton", list, { Name = id, Text = "", AutoButtonColor = false, LayoutOrder = order, Size = UDim2.new(1, -4, 0, high), BackgroundColor3 = C.Raised, BackgroundTransparency = 0.6 })
			UI.corner(row)
			local line = UI.stroke(row, rarity.Color, 0.8)
			local cell = Cells.new(row, high - 14, nil, { Position = offset(7, 7), Selectable = false, Active = false, Interactable = false })
			cell:Show(item, { Model = Client.Settings.Level ~= "Low" })
			UI.text(row, item.Name, "Strong", { Position = offset(high + 8, if compact then 11 else 18), TextSize = if compact then 20 else 24 })
			UI.text(row, Cells.kindName(item), "Small", { Position = offset(high + 8, if compact then 36 else 49), TextColor3 = rarity.Color, TextSize = if compact then 16 else 18 })
			local price = UI.frame(row, { Name = "Price", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = offset(0, 30), AutomaticSize = Enum.AutomaticSize.X })
			UI.list(price, "H", 7, "Right")
			local number = UI.text(price, UI.count(item.Price), "Strong", { TextSize = if compact then 20 else 23 })
			UI.icon(price, "Coin", 20, C.Gold, { LayoutOrder = 1 })
			rows[id] = { Row = row, Line = line, Price = number, Item = item }
			UI.press(row, function(hot)
				row.BackgroundTransparency = if hot then 0.35 else 0.6
			end, function()
				UI.Sound("Click")
				selected = id
				dirty = true
			end)
		end
	end

	local buyButton: any = nil
	local function show()
		dirty = false
		UI.clear(content)
		local data = State.Data
		if not data then
			return
		end
		for id, row in rows do
			row.Line.Transparency = if id == selected then 0.1 else 0.8
			row.Price.TextColor3 = if data.Gold >= row.Item.Price then C.Text else C.Danger
		end
		local item = selected and ItemConfig.get(selected)
		if not item then
			return
		end
		local width = sheetWide - inner * 2
		local textWide = width
		if item.Kind == "Weapon" then
			local size = if compact then 120 else 220
			textWide = width - size - 24
			local picture = UI.new("Frame", content, { Name = "Picture", AnchorPoint = V2(1, 0), Position = scale(1, 0), Size = offset(size, if compact then 190 else 340), BackgroundColor3 = RarityConfig.get(item.Rarity).Color })
			UI.corner(picture)
			UI.fade(picture, 90, { { 0, 0.97 }, { 1, 0.78 } })
			Cells.weapon(picture, item, { ZIndex = 2 }, -14)
		end
		local foot = if compact then 92 else 124
		local body = UI.scroll(content, { Name = "Body", Size = UDim2.new(0, textWide + 8, 1, -foot) })
		local gear = item.Kind == "Weapon" or item.Kind == "Armor" or item.Kind == "Relic"
		local worn = gear and data.Equipment[item.Kind] or ""
		Cells.describe(body, item, { Id = item.Id, Upgrade = 0 }, { Width = textWide - 6, Small = compact, Compare = if worn ~= "" then data.Inventory.Items[worn] else nil })

		local owned = 0
		if gear then
			for _, entry in data.Inventory.Items do
				if entry.Id == item.Id then
					owned += 1
				end
			end
		else
			owned = data.Inventory.Materials[item.Id] or 0
		end
		UI.text(content, if owned > 0 then `You carry {UI.count(owned)}` else "You carry none", "Small", { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 2, 1, if compact then -62 else -76) })
		local buttons = UI.frame(content, { Name = "Buttons", AnchorPoint = V2(0, 1), Position = scale(0, 1), Size = offset(width, if compact then 52 else 58) })
		UI.list(buttons, "H", 10)
		local function offer(count: number, order: number, style: string): any
			local price = item.Price * count
			local button = UI.button(buttons, { Name = "Buy" .. count, Text = if count == 1 then `Buy for {UI.count(price)}` else `{count} for {UI.count(price)}`, Style = style, Height = if compact then 50 else 56, Width = if gear then width else math.floor(width * (if count == 1 then 0.58 else 0.38)), Sound = "Coins" }, function()
				for _ = 1, count do
					Net.send("ShopBuy", shopId, item.Id)
				end
			end, { LayoutOrder = order })
			button:SetEnabled(data.Gold >= price)
			return button
		end
		buyButton = offer(1, 1, "Primary")
		if not gear then
			offer(5, 2, "Quiet")
		end
	end

	trove:Add(State.watch("Gold", function()
		dirty = true
	end))
	trove:Add(State.watch("Inventory", function()
		dirty = true
	end))
	show()
	api.Select = function(id: string)
		selected = id
		dirty = true
	end
	api.Rows = rows
	api.Buy = function(): any
		return buyButton
	end
	api.Focus = if selected and rows[selected] then rows[selected].Row else nil
	function api.Update()
		if dirty then
			show()
		end
	end
	return api
end
