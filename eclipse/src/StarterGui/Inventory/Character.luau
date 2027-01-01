--!nonstrict
--[[
	Character
	Who the player has become: attributes and stats on the left, the character itself in the
	middle with what it wears, and everything it carries on the right.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local Cells = require(script.Parent.Cells)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local StatMath = require(ReplicatedStorage.Shared.StatMath)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local K = Enum.KeyCode

local FILTERS = {
	{ Id = "All", Icon = "Bag", Name = "Everything" },
	{ Id = "Weapon", Icon = "Sword", Name = "Weapons" },
	{ Id = "Armor", Icon = "Armor", Name = "Armor" },
	{ Id = "Relic", Icon = "Relic", Name = "Relics" },
	{ Id = "Material", Icon = "Shard", Name = "Materials" },
	{ Id = "Key", Icon = "Key", Name = "Key items" },
}
local SLOTS = { "Weapon", "Armor", "Relic" }
local EMPTY_ICON = { Weapon = "Sword", Armor = "Armor", Relic = "Relic" }

local filter = "All" -- remembered while the game runs

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local top = if compact then 66 else 122
	local edge = if compact then 20 else 56
	local tall = canvas.Y - top - (if compact then 14 else 48)
	local leftWide = if compact then 340 else 424
	local cellSize = if compact then 76 else 92
	local perRow = if compact then 6 else 6
	local gap = if compact then 6 else 9
	local inner = perRow * cellSize + (perRow - 1) * gap
	local rightWide = inner + (if compact then 34 else 52)
	local bagEdge = (rightWide - inner) / 2

	local api: any = {}
	local selected: string? = nil -- uid, or "M:<id>" / "K:<id>" for materials and keys
	local marking = false
	local marked: any = {} -- uid -> true
	local dirty, dirtySheet = true, true

	----------------------------------------------------------------------------
	-- THE CHARACTER IN THE MIDDLE
	----------------------------------------------------------------------------
	local middleLeft, middleRight = edge + leftWide, canvas.X - edge - rightWide
	local center = ((middleLeft + middleRight) / 2 - canvas.X / 2) / (canvas.X / 2)
	local facing = Client.Movement.facing()
	local yaw = math.atan2(-facing.X, -facing.Z) + math.pi -- look at the face
	local spin, spinRate = 0, 0
	local aspect = canvas.X / canvas.Y
	Client.Camera.direct(function(dt: number)
		local body = Client.Movement.Root
		if not body then
			return workspace.CurrentCamera.CFrame, 40
		end
		spin += spinRate * dt
		local angle = yaw + spin
		local back = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local focus = body.Position + Vector3.new(0, if compact then -0.1 else 0.1, 0)
		local fov, reach = 34, if compact then 13.5 else 14
		local eye = Client.Camera.clear(focus, focus + back * reach + Vector3.new(0, 1.3, 0))
		local away = (eye - focus).Magnitude
		-- Slide sideways so the character stands between the two panels
		local half = math.tan(math.rad(fov / 2)) * away * aspect
		local look = CFrame.lookAt(eye, focus)
		return look * CFrame.new(-center * half, 0, 0), fov
	end, 0.5)
	trove:Add(function()
		Client.Camera.release(0.45)
	end)
	local stage = UI.new("TextButton", root, { Name = "Stage", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Selectable = false, Position = offset(middleLeft, top), Size = offset(middleRight - middleLeft, tall), ZIndex = 0 })
	local held: InputObject? = nil
	local lastX = 0
	stage.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			held = input
			lastX = input.Position.X
		end
	end)
	trove:Connect(UserInputService.InputChanged, function(input: InputObject)
		if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			spin -= (input.Position.X - lastX) / UI.Scale * 0.009
			lastX = input.Position.X
		elseif input.KeyCode == K.Thumbstick2 then
			spinRate = if math.abs(input.Position.X) > 0.18 then -input.Position.X * 3 else 0
		end
	end)
	trove:Connect(UserInputService.InputEnded, function(input: InputObject)
		if held and (input == held or input.UserInputType == held.UserInputType) then
			held = nil
		end
	end)

	----------------------------------------------------------------------------
	-- LEFT: WHO
	----------------------------------------------------------------------------
	local left = UI.panel(root, { Name = "Person", Position = offset(edge, top), Size = offset(leftWide, tall) }, { Solid = if compact then 0.8 else 0.72 })
	local pad = if compact then 16 else 26
	local wide = leftWide - pad * 2
	local person = UI.scroll(left, { Name = "Scroll", Position = offset(pad - 2, if compact then 10 else 20), Size = UDim2.new(1, -pad - 2, 1, if compact then -20 else -36) }, if compact then 5 else 8)
	local player = Players.LocalPlayer

	local name = UI.frame(person, { Name = "Name", LayoutOrder = 1, Size = offset(wide, if compact then 62 else 88) })
	UI.text(name, UI.escape(player.DisplayName), "Heading", { TextSize = if compact then 29 else 38, Size = offset(wide, if compact then 34 else 44), TextTruncate = Enum.TextTruncate.AtEnd })
	local calling = UI.text(name, "", "Small", { Position = offset(1, if compact then 36 else 50), TextSize = if compact then 18 else 21 })

	local levelRow = UI.frame(person, { Name = "Level", LayoutOrder = 2, Size = offset(wide, 40) })
	local levelText = UI.text(levelRow, "", "Strong", {})
	local powerText = UI.text(levelRow, "", "Strong", { AnchorPoint = Vector2.new(1, 0), Position = scale(1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Gold })
	local xp = UI.bar(levelRow, { Position = offset(0, 29), Size = offset(wide, 5) }, { Color = C.Corona, Bright = C.Corona:Lerp(Color3.new(1, 1, 1), 0.4), Trail = false })

	local attributeHead = UI.frame(person, { Name = "Head", LayoutOrder = 3, Size = offset(wide, if compact then 32 else 42) })
	UI.text(attributeHead, "Attributes", "Name", { AnchorPoint = Vector2.new(0, 1), Position = scale(0, 1), TextSize = if compact then 23 else 28 })
	local points = UI.text(attributeHead, "", "Strong", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -2), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.Gold })

	local attributeRows: { [string]: any } = {}
	for index, id in ProgressionConfig.AttributeOrder do
		local info = ProgressionConfig.Attributes[id]
		local high = math.max(if compact then 44 else 56, UI.finger(0) + 2)
		local row = UI.frame(person, { Name = id, LayoutOrder = 3 + index, Size = offset(wide, high) })
		UI.new("Frame", row, { Name = "Mark", AnchorPoint = Vector2.new(0, 0.5), Position = scale(0, 0.5), Size = offset(3, high - 16), BackgroundColor3 = info.Color })
		UI.text(row, info.Name, "Strong", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, if compact then 0.5 else 0.28, 0), TextSize = if compact then 20 else 22 })
		if not compact then
			UI.text(row, info.Description, "Tiny", { Position = offset(14, 29), Size = offset(wide - 150, 20), TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local value = UI.text(row, "0", "Number", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -108, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Right, TextSize = if compact then 23 else 27 })
		local size = UI.finger(38)
		local one = UI.button(row, { Icon = "Plus", Name = "One", Width = size, Height = size, Color = info.Color, IconSize = 19, Sound = "Learn" }, function()
			Net.send("SpendAttribute", id, 1)
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -size - 6, 0.5, 0) })
		local five = UI.button(row, { Text = "5", Name = "Five", Width = size, Height = size, Color = info.Color, TextSize = 18, Sound = "Learn" }, function()
			Net.send("SpendAttribute", id, math.min(5, State.get("AttributePoints") or 0))
		end, { AnchorPoint = Vector2.new(1, 0.5), Position = scale(1, 0.5) })
		attributeRows[id] = { Value = value, One = one, Five = five }
	end
	local respecRow = UI.frame(person, { Name = "Respec", LayoutOrder = 12, Size = offset(wide, UI.finger(42)) })
	local respec = Cells.confirm(respecRow, { Text = "Take all points back", Style = "Ghost", Width = wide, Height = 40, TextSize = 18, Color = C.Faint }, "Press again to confirm", function()
		Net.send("Respec")
	end)

	UI.divider(person, { LayoutOrder = 13 })
	local statLabels: { [string]: TextLabel } = {}
	do
		local perLine = 2
		local cellWide = math.floor((wide - 24) / perLine)
		local line: Frame
		for index, stat in ProgressionConfig.StatLabels do
			if (index - 1) % perLine == 0 then
				line = UI.frame(person, { Name = "Stats", LayoutOrder = 13 + index, Size = offset(wide, if compact then 24 else 29) })
			end
			local cell = UI.frame(line, { Name = stat.Id, Position = offset((index - 1) % perLine * (cellWide + 24), 0), Size = UDim2.new(0, cellWide, 1, 0) })
			UI.text(cell, stat.Name, "Small", { AnchorPoint = Vector2.new(0, 0.5), Position = scale(0, 0.5) })
			statLabels[stat.Id] = UI.text(cell, "", "Strong", { AnchorPoint = Vector2.new(1, 0.5), Position = scale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 19 })
		end
	end

	-- On a phone the same place shows the chosen item
	local itemSheet: any = nil
	if compact then
		itemSheet = UI.panel(root, { Name = "Item", Position = offset(edge, top), Size = offset(leftWide, tall), Visible = false }, { Solid = 0.9 })
	end

	----------------------------------------------------------------------------
	-- MIDDLE: WHAT IS WORN
	----------------------------------------------------------------------------
	local worn: { [string]: any } = {}
	local wornRow = UI.frame(root, { Name = "Worn", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, (middleLeft + middleRight) / 2, 1, if compact then -14 else -48), Size = offset(0, if compact then 92 else 128), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(wornRow, "H", if compact then 10 else 22, "Center")
	local choose: (string?) -> ()
	for index, slot in SLOTS do
		local size = if compact then 72 else 96
		local holder = UI.frame(wornRow, { Name = slot, LayoutOrder = index, Size = offset(size, if compact then 92 else 128) })
		local cell: any
		cell = Cells.new(holder, size, function()
			local uid = State.get("Equipment." .. slot)
			if uid and uid ~= "" then
				choose(uid)
			end
		end)
		local blank = UI.icon(cell.Root, EMPTY_ICON[slot], math.floor(size * 0.42), C.Faint, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) })
		UI.text(holder, slot, "Tiny", { AnchorPoint = Vector2.new(0.5, 1), Position = scale(0.5, 1), TextStrokeTransparency = 0.7, TextSize = if compact then 15 else 17 })
		worn[slot] = { Cell = cell, Blank = blank }
	end

	----------------------------------------------------------------------------
	-- RIGHT: WHAT IS CARRIED
	----------------------------------------------------------------------------
	local sheetHigh = if compact then 0 else math.clamp(tall * 0.43, 300, 400)
	local right = UI.panel(root, { Name = "Bag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -edge, 0, top), Size = offset(rightWide, tall) }, { Solid = if compact then 0.8 else 0.8 })
	local build: () -> ()
	local filters
	local tabHigh = UI.finger(if compact then 42 else 46)
	filters = UI.tabs(right, { Position = offset(bagEdge - 6, if compact then 4 else 14) }, FILTERS, function(id: string)
		filter = id
		dirty = true
	end, { Height = tabHigh, Pad = if compact then 12 else 15, Gap = if UI.Touch then 0 else 2, IconSize = if compact then 22 else 23 })
	filters:Select(filter)
	local count = UI.text(right, "", "Small", { AnchorPoint = Vector2.new(1, 0), Position = offset(rightWide - bagEdge, (if compact then 4 else 14) + tabHigh / 2 - 10), TextXAlignment = Enum.TextXAlignment.Right })
	local gridTop = tabHigh + (if compact then 12 else 28)
	local footHigh = if compact then UI.finger(46) + 10 else 0
	local grid = UI.scroll(right, { Name = "Grid", Position = offset(bagEdge - 3, gridTop), Size = offset(inner + 3 + bagEdge - 4, tall - gridTop - (if compact then footHigh + 4 else sheetHigh + 6)) })
	UI.pad(grid, 3, 3, 3, 8)
	UI.new("UIGridLayout", grid, { CellSize = offset(cellSize, cellSize), CellPadding = offset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	local empty = UI.text(right, "", "Quote", { AnchorPoint = Vector2.new(0.5, 0.5), Position = offset(rightWide / 2, gridTop + 90), Visible = false })

	-- Where the chosen item is described
	local sheetParent, sheetWide
	if compact then
		sheetParent = itemSheet
		sheetWide = leftWide - 32
	else
		UI.divider(right, { Position = offset(bagEdge, tall - sheetHigh), Size = offset(inner, 1) })
		sheetParent = UI.frame(right, { Name = "Sheet", Position = offset(bagEdge, tall - sheetHigh + 16), Size = offset(inner, sheetHigh - 30) })
		sheetWide = inner
	end
	local sheet = UI.frame(sheetParent, { Name = "Content", Size = scale(1, 1), Position = if compact then offset(16, 12) else offset(0, 0) })

	----------------------------------------------------------------------------
	-- ACTIONS
	----------------------------------------------------------------------------
	local function entryOf(key: string?): (any, any)
		if not key then
			return nil, nil
		end
		local short = string.sub(key, 1, 2)
		if short == "M:" or short == "K:" then
			local id = string.sub(key, 3)
			return ItemConfig.get(id), { Id = id }
		end
		local entry = State.get("Inventory.Items." .. key)
		return entry and ItemConfig.get(entry.Id), entry
	end

	local function slotOf(uid: string?): string?
		for _, slot in SLOTS do
			if uid and State.get("Equipment." .. slot) == uid then
				return slot
			end
		end
		return nil
	end

	local function wear(uid: string?)
		local item, entry = entryOf(uid)
		if not item or not entry or not entry.Upgrade then
			return
		end
		local slot = slotOf(uid)
		if not slot then
			Net.send("Equip", uid)
			UI.Sound("Equip")
		elseif slot ~= "Weapon" then
			Net.send("Unequip", slot)
			UI.Sound("Equip")
		end
	end

	local function salvageOf(uid: string): (number, number)
		local item, entry = entryOf(uid)
		if not item then
			return 0, 0
		end
		local rarity = RarityConfig.get(item.Rarity)
		return math.floor(rarity.SalvageGold * (1 + item.Level * 0.06)), rarity.SalvageShards + (entry.Upgrade or 0) * 2
	end

	local function canSalvage(uid: string): boolean
		local item, entry = entryOf(uid)
		return item ~= nil and entry.Upgrade ~= nil and not entry.Locked and not slotOf(uid)
	end

	local cells: { any } = {} -- { Key, Cell, Item }

	local function setMarking(on: boolean)
		marking = on
		table.clear(marked)
		for _, entry in cells do
			entry.Cell:SetMarked(false)
		end
		dirtySheet = true
	end

	local function paintSelection()
		for _, entry in cells do
			entry.Cell:SetSelected(not marking and entry.Key == selected)
			entry.Cell:SetMarked(marked[entry.Key] == true)
		end
	end

	choose = function(key: string?)
		if marking and key then
			if canSalvage(key) then
				marked[key] = if marked[key] then nil else true
			else
				UI.Sound("Denied")
			end
		else
			selected = key
		end
		paintSelection()
		dirtySheet = true
	end

	----------------------------------------------------------------------------
	-- THE SHEET
	----------------------------------------------------------------------------
	local primary: any = nil
	local function buttons(parent: Instance, specs: { any })
		local row = UI.frame(parent, { Name = "Buttons", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, if compact then -24 else 0), Size = offset(sheetWide, UI.finger(44)) })
		UI.list(row, "H", 8)
		for index, spec in specs do
			local made
			if spec.Ask then
				made = Cells.confirm(row, spec, spec.Ask, spec.Run, { LayoutOrder = index })
			else
				made = UI.button(row, spec, spec.Run, { LayoutOrder = index })
			end
			made:SetEnabled(spec.Enabled ~= false)
			if index == 1 then
				primary = made
			end
		end
	end

	local function showMarking()
		local gold, shards, total = 0, 0, 0
		for uid in marked do
			local g, s = salvageOf(uid)
			gold += g
			shards += s
			total += 1
		end
		UI.text(sheet, "Break down", "Name", { TextSize = if compact then 26 else 32 })
		UI.text(sheet, "Choose what you can do without. Worn and locked gear is safe.", "Body", { Position = offset(0, if compact then 36 else 46), Size = offset(sheetWide, 0), Wrap = true, TextColor3 = C.Soft })
		local quick = UI.frame(sheet, { Name = "Quick", Position = offset(0, if compact then 92 else 88), Size = offset(sheetWide, UI.finger(44)) })
		UI.list(quick, "H", 8)
		for index, rarity in { "Common", "Uncommon", "Rare" } do
			local info = RarityConfig.get(rarity)
			UI.button(quick, { Text = info.Name, Color = info.Color, Height = 38, TextSize = 18 }, function()
				local all = true
				local found = {}
				for uid, entry in State.get("Inventory.Items") or {} do
					local item = ItemConfig.get(entry.Id)
					if item and item.Rarity == rarity and canSalvage(uid) then
						table.insert(found, uid)
						all = all and marked[uid] == true
					end
				end
				for _, uid in found do
					marked[uid] = if all then nil else true
				end
				paintSelection()
				dirtySheet = true
			end, { LayoutOrder = index })
		end
		local yield = UI.frame(sheet, { Name = "Yield", Position = offset(0, if compact then 150 else 148), Size = offset(sheetWide, 30) })
		UI.list(yield, "H", 9)
		UI.text(yield, if total == 1 then "1 piece" else `{total} pieces`, "Strong", { LayoutOrder = 1 })
		UI.icon(yield, "Coin", 20, C.Gold, { LayoutOrder = 2 })
		UI.text(yield, UI.count(gold), "Strong", { LayoutOrder = 3 })
		UI.icon(yield, "Shard", 20, C.Corona, { LayoutOrder = 4 })
		UI.text(yield, UI.count(shards), "Strong", { LayoutOrder = 5 })
		buttons(sheet, {
			{
				Text = "Break down",
				Style = "Danger",
				Ask = "Sure?",
				Enabled = total > 0,
				Run = function()
					local uids = {}
					for uid in marked do
						if #uids < 60 then
							table.insert(uids, uid)
						end
					end
					Net.send("Salvage", uids)
					setMarking(false)
				end,
			},
			{
				Text = "Done",
				Run = function()
					setMarking(false)
				end,
			},
		})
	end

	local function showItem(item: any, entry: any)
		local worn_ = slotOf(selected)
		local gear = entry.Upgrade ~= nil
		local compare = nil
		if gear and not worn_ then
			local current = State.get("Equipment." .. item.Kind)
			compare = current and current ~= "" and State.get("Inventory.Items." .. current) or nil
		end
		local textWide = sheetWide
		if not compact and item.Kind == "Weapon" then
			textWide = sheetWide - 176
			local frame = UI.new("Frame", sheet, { Name = "Picture", AnchorPoint = Vector2.new(1, 0), Position = scale(1, 0), Size = offset(160, 220), BackgroundColor3 = RarityConfig.get(item.Rarity).Color, BackgroundTransparency = 0 })
			UI.corner(frame)
			UI.fade(frame, 90, { { 0, 0.97 }, { 1, 0.78 } })
			Cells.weapon(frame, item, { ZIndex = 2 }, -18)
		end
		local holder = UI.scroll(sheet, { Name = "Text", Size = UDim2.new(0, textWide + 8, 1, if gear then (if compact then -86 else -56) else 0) })
		Cells.describe(holder, item, entry, { Width = textWide - 6, Compare = compare, Small = compact, Lore = true })
		if gear then
			local specs = {}
			if not worn_ then
				table.insert(specs, { Text = "Wear", Style = "Primary", Sound = "Hover", Run = function()
					wear(selected)
				end })
			elseif worn_ ~= "Weapon" then
				table.insert(specs, { Text = "Take off", Sound = "Hover", Run = function()
					wear(selected)
				end })
			end
			table.insert(specs, { Text = if entry.Locked then "Unlock" else "Lock", Icon = "Lock", IconSize = 18, Run = function()
				Net.send("LockItem", selected)
			end })
			if not worn_ and not entry.Locked then
				table.insert(specs, { Text = "Break down", Style = "Danger", Ask = "Sure?", Run = function()
					Net.send("Salvage", { selected })
				end })
			end
			if compact then
				for _, spec in specs do
					spec.Icon = nil
					spec.TextSize = 18
				end
			end
			buttons(sheet, specs)
		end
	end

	local manyButton: any
	local function showSheet()
		dirtySheet = false
		primary = nil
		UI.clear(sheet)
		local item, entry = entryOf(selected)
		if marking then
			showMarking()
		elseif item then
			showItem(item, entry)
		elseif not compact then
			UI.text(sheet, "Choose something to look at it closely.", "Quote", { TextColor3 = C.Faint, Position = offset(0, 4) })
		end
		if manyButton then
			manyButton.Root.Visible = not marking
		end
		if compact then
			itemSheet.Visible = marking or item ~= nil
			left.Visible = not itemSheet.Visible
		end
	end

	-- Breaking down many things at once
	if compact then
		manyButton = UI.button(right, { Text = "Break down several", Style = "Ghost", Icon = "Ingot", IconSize = 18, TextSize = 18, Height = 46, Color = C.Soft }, function()
			selected = nil
			setMarking(true)
		end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6) })
		UI.button(itemSheet, { Icon = "Close", Style = "Ghost", Width = 42, Height = 42, Sound = "Hover", Color = C.Soft, IconSize = 18 }, function()
			if marking then
				setMarking(false)
			end
			choose(nil)
		end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), ZIndex = 5 })
	else
		manyButton = UI.button(right, { Icon = "Ingot", Name = "Many", Style = "Ghost", Width = 40, Height = 40, IconSize = 21, Color = C.Soft }, function()
			setMarking(true)
		end, { AnchorPoint = Vector2.new(1, 0), Position = offset(rightWide - bagEdge + 6, 14 + (tabHigh - UI.finger(40)) / 2) })
		count.Position = offset(rightWide - bagEdge - UI.finger(40) - 2, 14 + tabHigh / 2 - 10)
	end

	----------------------------------------------------------------------------
	-- THE GRID
	----------------------------------------------------------------------------
	local building = 0
	local pictures = not compact and Client.Settings.Level ~= "Low"

	build = function()
		dirty = false
		building += 1
		local run = building
		local data = State.Data
		if not data then
			return
		end
		local list = {}
		if filter == "All" or filter == "Weapon" or filter == "Armor" or filter == "Relic" then
			for uid, entry in data.Inventory.Items do
				local item = ItemConfig.get(entry.Id)
				if item and (filter == "All" or item.Kind == filter) then
					table.insert(list, { Uid = uid, Key = uid, Item = item, Entry = entry })
				end
			end
		end
		if filter == "All" or filter == "Material" then
			for id, amount in data.Inventory.Materials do
				local item = ItemConfig.get(id)
				if item and amount > 0 then
					table.insert(list, { Uid = id, Key = "M:" .. id, Item = item, Entry = { Id = id, Count = amount } })
				end
			end
		end
		if filter == "All" or filter == "Key" then
			for id, amount in data.Inventory.Keys do
				local item = ItemConfig.get(id)
				local number = if type(amount) == "number" then amount else 1
				if item and number > 0 then
					table.insert(list, { Uid = id, Key = "K:" .. id, Item = item, Entry = { Id = id, Count = number } })
				end
			end
		end
		table.sort(list, Cells.before)

		local gear = 0
		for _ in data.Inventory.Items do
			gear += 1
		end
		count.Text = `{gear} / 150`
		empty.Visible = #list == 0
		empty.Text = "Nothing here yet."
		local function fill(index: number)
			local info = list[index]
			local slot = cells[index]
			if not info then
				if slot then
					slot.Key = nil
					slot.Cell.Root.Visible = false
				end
				return
			end
			if not slot then
				slot = {}
				slot.Cell = Cells.new(grid, cellSize, function()
					choose(slot.Key)
				end, { LayoutOrder = index })
				slot.Cell.Root.MouseButton2Click:Connect(function()
					if slot.Key and not marking then
						choose(slot.Key)
						wear(slot.Key)
					end
				end)
				cells[index] = slot
			end
			slot.Key = info.Key
			slot.Cell.Root.Visible = true
			slot.Cell:Show(info.Item, { Upgrade = info.Entry.Upgrade, Count = info.Entry.Count, New = info.Entry.New, Locked = info.Entry.Locked, Equipped = slotOf(info.Key) ~= nil, Model = pictures })
			slot.Cell:SetSelected(not marking and info.Key == selected)
			slot.Cell:SetMarked(marked[info.Key] == true)
		end
		-- What can be seen at once, the rest a few at a time
		local total = math.max(#list, #cells)
		local first = math.min(total, 30)
		for index = 1, first do
			fill(index)
		end
		if total > first then
			trove:Spawn(function()
				for index = first + 1, total do
					if index % 8 == 0 then
						task.wait()
						if building ~= run then
							return
						end
					end
					fill(index)
				end
			end)
		end
	end

	----------------------------------------------------------------------------
	-- KEEPING UP
	----------------------------------------------------------------------------
	local function showPerson()
		local data = State.Data
		if not data then
			return
		end
		local title = AchievementConfig.Titles[data.Title]
		local school = AbilityConfig.Schools[data.School]
		local words = {}
		if title then
			table.insert(words, UI.tint(title.Name, title.Color))
		end
		if school then
			table.insert(words, UI.tint(`{school.Name} adept`, school.Color:Lerp(Color3.new(1, 1, 1), 0.25)))
		end
		calling.Text = table.concat(words, "   ")
		levelText.Text = `Level {data.Level}`
		local need = ProgressionConfig.xpToNext(data.Level)
		xp:Set(if need == math.huge then 1 else data.Xp / need, true)
		powerText.Text = `Power {UI.count(StatMath.power(StatMath.derive(data)))}`
		local free = data.AttributePoints
		points.Text = if free == 1 then "1 point" elseif free > 0 then `{free} points` else ""
		local spent = 0
		for id, row in attributeRows do
			row.Value.Text = tostring(data.Attributes[id] or 0)
			row.One.Root.Visible = free > 0
			row.Five.Root.Visible = free >= 5
			row.Value.Position = UDim2.new(1, if free > 0 then -UI.finger(38) * 2 - 24 else 0, 0.5, 0)
			spent += data.Attributes[id] or 0
		end
		respecRow.Visible = spent > 0
		local cost = ProgressionConfig.respecCost(data.Level)
		respec:SetText(`Take all points back for {UI.count(cost)} gold`)
		respec:SetEnabled(data.Gold >= cost)
	end

	local function showStats()
		local stats = State.Stats
		for _, stat in ProgressionConfig.StatLabels do
			local value = stats[stat.Id]
			if value then
				statLabels[stat.Id].Text = Cells.format(stat.Id, value, stat.Id == "CritDamage" or stat.Id == "BossDamage")
			end
		end
	end

	local function showWorn()
		for slot, holder in worn do
			local item, entry = entryOf(State.get("Equipment." .. slot))
			holder.Blank.Frame.Visible = item == nil
			holder.Cell:Show(item, entry and { Upgrade = entry.Upgrade, Model = true })
		end
	end

	trove:Add(State.watch("Inventory", function()
		dirty, dirtySheet = true, true
		showWorn()
	end))
	trove:Add(State.watch("Equipment", function()
		dirty, dirtySheet = true, true
		showWorn()
		showPerson()
	end))
	for _, path in { "AttributePoints", "Attributes", "Level", "Xp", "Gold", "Title" } do
		trove:Add(State.watch(path, showPerson))
	end
	trove:Connect(State.StatsChanged, showStats)
	showStats()

	-- Things count as seen once the player has looked and left
	trove:Add(function()
		for _, entry in State.get("Inventory.Items") or {} do
			if entry.New then
				Net.send("SeenItems")
				break
			end
		end
	end)

	trove:Connect(UserInputService.InputBegan, function(input: InputObject)
		if input.KeyCode == K.ButtonX then
			wear(selected)
		elseif input.KeyCode == K.ButtonY and selected then
			Net.send("LockItem", selected)
		end
	end)

	function api.Back(): boolean
		if marking then
			setMarking(false)
			return true
		end
		return false
	end
	api.Select = choose
	api.Wear = wear
	api.Mark = setMarking
	api.Cells = cells
	api.Filter = function(id: string)
		filter = id
		filters:Select(id)
		dirty = true
	end
	api.Selected = function(): string?
		return selected
	end
	api.Spin = function(): number
		return spin
	end
	selected = State.get("Equipment.Weapon")
	if compact then
		selected = nil
	end
	build()
	showSheet()
	function api.Update()
		if dirty then
			build()
			-- The thing that was open may be gone
			if selected and not entryOf(selected) then
				selected = nil
				dirtySheet = true
			end
		end
		if dirtySheet then
			showSheet()
		end
	end
	local _ = primary
	return api
end
