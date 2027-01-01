--!nonstrict
--[[
	Forge
	Tempering: pick a piece, see what it would become and what that costs.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cells = require(script.Parent.Cells)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local edge, top = if compact then 20 else 56, if compact then 66 else 122
	local tall = canvas.Y - top - (if compact then 14 else 48)
	local cellSize, gap = if compact then 74 else 96, if compact then 6 else 10
	local perRow = if compact then 5 else 6
	local gridWide = perRow * cellSize + (perRow - 1) * gap
	local pad = if compact then 16 else 30
	local listWide = gridWide + pad * 2
	local sheetWide = math.min(canvas.X - edge * 2 - listWide - (if compact then 12 else 22), 780)
	local left = math.floor((canvas.X - listWide - sheetWide - (if compact then 12 else 22)) / 2)
	local api: any = {}
	local selected: string? = nil
	local dirty, dirtyGrid = true, true

	local bag = UI.panel(root, { Name = "Gear", Position = offset(left, top), Size = offset(listWide, tall) })
	local grid = UI.scroll(bag, { Name = "Grid", Position = offset(pad - 3, if compact then 12 else 26), Size = UDim2.new(1, -pad, 1, if compact then -22 else -50) })
	UI.pad(grid, 3, 3, 3, 8)
	UI.new("UIGridLayout", grid, { CellSize = offset(cellSize, cellSize), CellPadding = offset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	local sheet = UI.panel(root, { Name = "Sheet", Position = offset(left + listWide + (if compact then 12 else 22), top), Size = offset(sheetWide, tall) })
	local inner = if compact then 18 else 34
	local content = UI.frame(sheet, { Name = "Content", Position = offset(inner, if compact then 12 else 28), Size = UDim2.new(1, -inner * 2, 1, if compact then -26 else -60) })
	local glow = UI.new("Frame", sheet, { Name = "Heat", Size = scale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 150, 70), BackgroundTransparency = 1, ZIndex = 6 })
	UI.corner(glow)
	UI.fade(glow, 90, { { 0, 1 }, { 1, 0.35 } })

	local cells: { any } = {}
	local function build()
		dirtyGrid = false
		local data = State.Data
		if not data then
			return
		end
		local list = {}
		local worn: { [string]: boolean } = {}
		for _, uid in data.Equipment do
			worn[uid] = true
		end
		for uid, entry in data.Inventory.Items do
			local item = ItemConfig.get(entry.Id)
			if item then
				table.insert(list, { Uid = uid, Item = item, Entry = entry, Worn = worn[uid] == true })
			end
		end
		table.sort(list, function(a, b)
			if a.Worn ~= b.Worn then
				return a.Worn
			end
			return Cells.before(a, b)
		end)
		if selected and not data.Inventory.Items[selected] then
			selected = nil
		end
		selected = selected or (list[1] and list[1].Uid)
		for index = 1, math.max(#list, #cells) do
			local info = list[index]
			local slot = cells[index]
			if info then
				if not slot then
					slot = {}
					slot.Cell = Cells.new(grid, cellSize, function()
						selected = slot.Uid
						dirty = true
					end, { LayoutOrder = index })
					cells[index] = slot
				end
				slot.Uid = info.Uid
				slot.Cell.Root.Visible = true
				slot.Cell:Show(info.Item, { Upgrade = info.Entry.Upgrade, Equipped = info.Worn, Locked = info.Entry.Locked, Model = not compact and Client.Settings.Level ~= "Low" })
			else
				slot.Uid = nil
				slot.Cell.Root.Visible = false
			end
		end
	end

	local temperButton: any = nil
	local function show()
		dirty = false
		UI.clear(content)
		for _, slot in cells do
			slot.Cell:SetSelected(slot.Uid ~= nil and slot.Uid == selected)
		end
		local data = State.Data
		local entry = selected and data.Inventory.Items[selected]
		local item = entry and ItemConfig.get(entry.Id)
		temperButton = nil
		if not item then
			UI.text(content, "You carry nothing that could be tempered.", "Quote", { TextColor3 = C.Faint })
			return
		end
		local rarity = RarityConfig.get(item.Rarity)
		local width = sheetWide - inner * 2
		local cost = ItemConfig.upgradeCost(item, entry.Upgrade)
		local textWide = width
		if item.Kind == "Weapon" and not compact then
			textWide = width - 210
			local picture = UI.new("Frame", content, { Name = "Picture", AnchorPoint = V2(1, 0), Position = scale(1, 0), Size = offset(186, 300), BackgroundColor3 = rarity.Color })
			UI.corner(picture)
			UI.fade(picture, 90, { { 0, 0.97 }, { 1, 0.78 } })
			Cells.weapon(picture, item, { ZIndex = 2 }, -14)
		end
		local foot = if compact then 190 else 306
		local body = UI.scroll(content, { Name = "Body", Size = UDim2.new(0, textWide + 8, 1, -foot) })
		Cells.describe(body, item, entry, { Width = textWide - 6, Small = compact, After = if cost then entry.Upgrade + 1 else nil, Lore = not compact })

		local lower = UI.frame(content, { Name = "Lower", AnchorPoint = V2(0, 1), Position = scale(0, 1), Size = offset(width, foot - 8) })
		-- How far it has come
		local steps = UI.frame(lower, { Name = "Steps", Size = offset(width, 24) })
		UI.list(steps, "H", 5)
		local stepWide = math.floor((width - 96 - rarity.MaxUpgrade * 5) / rarity.MaxUpgrade)
		for index = 1, rarity.MaxUpgrade do
			UI.new("Frame", steps, { LayoutOrder = index, Size = offset(stepWide, 5), BackgroundColor3 = if index <= entry.Upgrade then C.Gold else C.Line, BackgroundTransparency = if index <= entry.Upgrade then 0 elseif index == entry.Upgrade + 1 then 0.35 else 0.75 })
		end
		UI.text(steps, `  {entry.Upgrade} / {rarity.MaxUpgrade}`, "Strong", { LayoutOrder = 99, TextColor3 = C.Gold })

		local able = cost ~= nil
		if cost then
			local needs = UI.frame(lower, { Name = "Needs", Position = offset(0, if compact then 32 else 46), Size = offset(width, if compact then 86 else 160) })
			UI.list(needs, "V", if compact then 2 else 6)
			local function need(order: number, icon: string, color: Color3, name: string, have: number, amount: number)
				local enough = have >= amount
				able = able and enough
				local row = UI.frame(needs, { Name = name, LayoutOrder = order, Size = offset(width, if compact then 27 else 38) })
				UI.icon(row, icon, if compact then 20 else 25, color, { AnchorPoint = V2(0, 0.5), Position = scale(0, 0.5) })
				UI.text(row, name, "Body", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 38, 0.5, 0), TextSize = if compact then 19 else 22 })
				UI.text(row, `{UI.tint(UI.count(have), if enough then C.Good else C.Danger)} / {UI.count(amount)}`, "Strong", { AnchorPoint = V2(1, 0.5), Position = scale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextSize = if compact then 19 else 22 })
			end
			need(1, "Coin", C.Gold, "Gold", data.Gold, cost.Gold)
			local order = 2
			for _, id in { "EclipseShard", "GraveIron", "MoonDew", "DeepCrystal", "SkyFeather", "VoidEssence" } do
				local amount = cost.Materials[id]
				local material = ItemConfig.get(id)
				if amount and material then
					need(order, material.Visual.Icon, material.Visual.Color, material.Name, data.Inventory.Materials[id] or 0, amount)
					order += 1
				end
			end
		else
			UI.text(lower, "There is nothing left to improve. Bram would frame it.", "Quote", { Position = offset(0, 46), Size = offset(width, 0), Wrap = true })
		end
		temperButton = UI.button(lower, { Text = if cost then `Temper to +{entry.Upgrade + 1}` else "Finished", Icon = "Anvil", Style = "Primary", Width = width, Height = if compact then 50 else 60, TextSize = 22, Sound = "Hover" }, function()
			Net.send("UpgradeItem", selected)
		end, { AnchorPoint = V2(0, 1), Position = scale(0, 1) })
		temperButton:SetEnabled(able)
	end

	trove:Connect(State.Patched, function(path: string, value: any, previous: any)
		-- The blade glows for a moment when the hammer was kind
		if selected and path == "Inventory.Items." .. selected and value and previous and value.Upgrade ~= previous.Upgrade then
			UI.Sound("Forge")
			glow.BackgroundTransparency = 0.25
			UI.tween(glow, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		end
	end)
	trove:Add(State.watch("Inventory", function()
		dirty, dirtyGrid = true, true
	end))
	trove:Add(State.watch("Gold", function()
		dirty = true
	end))
	build()
	show()
	api.Cells = cells
	api.Select = function(uid: string)
		selected = uid
		dirty = true
	end
	api.Temper = function(): any
		return temperButton
	end
	function api.Update()
		if dirtyGrid then
			build()
			dirty = true
		end
		if dirty then
			show()
		end
	end
	return api
end
