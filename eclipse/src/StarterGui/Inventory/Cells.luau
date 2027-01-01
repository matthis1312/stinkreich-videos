--!nonstrict
--[[
	Cells
	How an item looks in the interface: the square with its picture, and the sheet with
	everything there is to know about it. Used by the bag, the shop and the forge.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local StatMath = require(ReplicatedStorage.Shared.StatMath)
local UI = require(ReplicatedStorage.Modules.UI)
local WeaponBuilder = require(ReplicatedStorage.Shared.Rig.WeaponBuilder)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

local Cells = {}

Cells.TypeNames = { Sword = "Sword", Greatsword = "Greatsword", Daggers = "Daggers", Staff = "Staff", DualBlades = "Dual Blades" }
Cells.KindOrder = { Weapon = 1, Armor = 2, Relic = 3, Material = 4, Key = 5 }

-- Stats that only items have are named here, everything else in ProgressionConfig
local LABELS: { [string]: { string } } = {
	AttackMul = { "Attack", "pct" },
	HealthRegen = { "Health Regen", "dec" },
	DodgeRecovery = { "Dodge Recovery", "pct" },
	Poise = { "Poise", "int" },
	GoldFind = { "Gold Find", "pct" },
	XpBonus = { "Experience", "pct" },
	DamageBonus = { "Damage", "pct" },
}
local RANK: { [string]: number } = { Attack = 1, AttackMul = 1.5 }
for index, stat in ProgressionConfig.StatLabels do
	LABELS[stat.Id] = { stat.Name, stat.Format }
	RANK[stat.Id] = RANK[stat.Id] or index + 2
end

-- "+12", "+5%", "+1.2"
function Cells.format(stat: string, value: number, signed: boolean?): string
	local kind = (LABELS[stat] or { stat, "int" })[2]
	local sign = if signed ~= false and value >= 0 then "+" else ""
	if kind == "pct" then
		local percent = value * 100
		return if math.abs(percent - math.round(percent)) < 0.05 then `{sign}{math.round(percent)}%` else string.format("%s%.1f%%", sign, percent)
	elseif kind == "dec" then
		return string.format("%s%.1f", sign, value)
	end
	return sign .. UI.count(value)
end

function Cells.statName(stat: string): string
	return (LABELS[stat] or { stat })[1]
end

-- Icon and color for an item
function Cells.look(item: any): (string, Color3)
	if item.Kind == "Weapon" then
		return item.WeaponType, RarityConfig.get(item.Rarity).Color:Lerp(Color3.new(1, 1, 1), 0.3)
	elseif item.Kind == "Armor" then
		return "Armor", RarityConfig.get(item.Rarity).Color:Lerp(Color3.new(1, 1, 1), 0.3)
	end
	return item.Visual.Icon, item.Visual.Color
end

-- "Epic Greatsword", "Rare Relic"
function Cells.kindName(item: any): string
	local kind = if item.Kind == "Weapon" then Cells.TypeNames[item.WeaponType] elseif item.Kind == "Key" then "Key Item" else item.Kind
	return `{RarityConfig.get(item.Rarity).Name} {kind}`
end

-- Sorts { Item, Entry } by kind, rarity, level and upgrade.
function Cells.before(a: any, b: any): boolean
	local kindA, kindB = Cells.KindOrder[a.Item.Kind], Cells.KindOrder[b.Item.Kind]
	if kindA ~= kindB then
		return kindA < kindB
	end
	local rarityA, rarityB = RarityConfig.get(a.Item.Rarity).Order, RarityConfig.get(b.Item.Rarity).Order
	if rarityA ~= rarityB then
		return rarityA > rarityB
	elseif a.Item.Level ~= b.Item.Level then
		return a.Item.Level > b.Item.Level
	elseif (a.Entry.Upgrade or 0) ~= (b.Entry.Upgrade or 0) then
		return (a.Entry.Upgrade or 0) > (b.Entry.Upgrade or 0)
	elseif a.Item.Name ~= b.Item.Name then
		return a.Item.Name < b.Item.Name
	end
	return a.Uid < b.Uid
end

-- A weapon as it looks in the hand, turned so its silhouette reads best.
function Cells.weapon(parent: Instance, item: any, props: { [string]: any }?, tilt: number?): ViewportFrame?
	local weapon = WeaponBuilder.build(item.Id)
	if not weapon then
		return nil
	end
	-- Weapons are built edge on to the viewer; a quarter turn shows the flat of the blade
	local flat = CFrame.Angles(0, math.pi / 2, 0)
	if item.WeaponType == "Daggers" or item.WeaponType == "DualBlades" then
		-- Both blades, crossed in the middle
		local pair = Instance.new("Model")
		for index, blade in { weapon, WeaponBuilder.build(item.Id, nil, true) or weapon } do
			local lean = math.rad(if index == 1 then 36 else -36)
			local half = weapon.Length * 0.5
			blade.Model:PivotTo(CFrame.new(math.sin(lean) * half, -math.cos(lean) * half, (index - 1.5) * 0.5) * CFrame.Angles(0, 0, lean) * flat)
			blade.Model.Parent = pair
		end
		return UI.model(parent, pair, props, { Margin = 1.06 })
	end
	return UI.model(parent, weapon.Model, props, { Turn = CFrame.Angles(0, 0, math.rad(tilt or -42)) * flat, Margin = 1.04 })
end

--------------------------------------------------------------------------------
-- THE SQUARE
--------------------------------------------------------------------------------
--[[
	A button that can show any item. :Show(item, state) with
	state = { Upgrade, Count, New, Locked, Equipped, Model }; :Show(nil) empties it.
]]
function Cells.new(parent: Instance?, size: number, click: (() -> ())?, props: { [string]: any }?): any
	local root = UI.new("TextButton", nil, { Name = "Cell", Text = "", AutoButtonColor = false, Size = offset(size, size), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.25, ClipsDescendants = false })
	for key, value in props or {} :: { [string]: any } do
		root[key] = value
	end
	UI.corner(root)
	local edge = UI.stroke(root, C.Line, 0.75)
	-- Light in the color of the rarity rises from below
	local glow = UI.new("Frame", root, { Name = "Glow", Size = scale(1, 1), BackgroundColor3 = C.Line, Visible = false })
	UI.corner(glow)
	UI.fade(glow, 90, { { 0, 0.97 }, { 0.45, 0.88 }, { 1, 0.5 } })
	local foot = UI.new("Frame", root, { Name = "Foot", AnchorPoint = Vector2.new(0.5, 1), Position = scale(0.5, 1), Size = UDim2.new(1, -4, 0, 2), BackgroundColor3 = C.Line, Visible = false })
	local picture: any, model: ViewportFrame?
	local amount = UI.text(root, "", "Strong", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -5), TextSize = math.max(math.floor(size * 0.19), 15), TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.5, ZIndex = 4 })
	local marks = UI.frame(root, { Name = "Marks", Position = offset(6, 6), Size = offset(20, 20), ZIndex = 4 })

	local cell: any = { Root = root, Item = nil, Selected = false, Marked = false }
	local hot, down = false, false
	local color = C.Line
	local function paint()
		local bright = cell.Selected or cell.Marked
		edge.Color = if cell.Marked then C.Danger elseif cell.Selected then C.Text else color
		edge.Thickness = if bright then 2 else 1
		edge.Transparency = if bright then 0 elseif hot then 0.15 elseif cell.Item then 0.55 else 0.8
		root.BackgroundTransparency = if down then 0.05 elseif hot then 0.12 else 0.25
	end
	UI.press(root, function(isHot, isDown)
		hot, down = isHot, isDown
		paint()
	end, function()
		UI.Sound("Click")
		if click then
			click()
		end
	end)

	function cell:Show(item: any, state: any)
		state = state or {}
		local same = cell.Item == item
		cell.Item = item
		local there = item ~= nil
		glow.Visible = there
		foot.Visible = there
		if not same then
			if picture then
				picture.Frame:Destroy()
				picture = nil
			end
			if model then
				model:Destroy()
				model = nil
			end
		end
		if there then
			color = RarityConfig.get(item.Rarity).Color
			glow.BackgroundColor3 = color
			foot.BackgroundColor3 = color
			if item.Kind == "Weapon" and state.Model and not model then
				model = Cells.weapon(root, item, { Size = scale(0.9, 0.9), Position = scale(0.05, 0.05), ZIndex = 2 })
			end
			if not model and not picture then
				local icon, tint = Cells.look(item)
				picture = UI.icon(root, icon, math.floor(size * 0.52), tint, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.48), ZIndex = 2 })
			end
		else
			color = C.Line
		end
		local upgrade = state.Upgrade or 0
		amount.Text = if (state.Count or 1) > 1 then UI.count(state.Count) elseif upgrade > 0 then `+{upgrade}` else ""
		amount.TextColor3 = if upgrade > 0 then C.Gold else C.Text
		UI.clear(marks)
		if state.Equipped then
			UI.icon(marks, "Check", 17, C.Corona, { Thickness = 2.4 })
		elseif state.Locked then
			UI.icon(marks, "Lock", 16, C.Soft)
		elseif state.New then
			UI.diamond(marks, 9, C.Gold, { Position = offset(7, 7) })
		end
		paint()
	end
	function cell:SetSelected(on: boolean)
		cell.Selected = on
		paint()
	end
	function cell:SetMarked(on: boolean)
		cell.Marked = on
		paint()
	end
	paint()
	root.Parent = parent
	return cell
end

--------------------------------------------------------------------------------
-- THE SHEET
--------------------------------------------------------------------------------
--[[
	Everything about one item, written into `parent` (which has to be empty).
	  entry     { Id, Upgrade }
	  options   Width, Data (profile), Compare (the equipped entry of the same kind, if
	            another one), After (upgrade level to preview), Lore = false, Small
	Returns the height used.
]]
function Cells.describe(parent: Instance, item: any, entry: any, options: any): number
	local wide = options.Width
	local small = options.Small == true
	local rarity = RarityConfig.get(item.Rarity)
	local upgrade = entry.Upgrade or 0
	local column = UI.frame(parent, { Name = "Sheet", Size = offset(wide, 0), AutomaticSize = Enum.AutomaticSize.Y })
	UI.list(column, "V", if small then 3 else 5)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local head = UI.frame(column, { Name = "Head", LayoutOrder = nextOrder(), Size = offset(wide, if small then 58 else 76) })
	UI.text(head, item.Name .. (if upgrade > 0 then UI.tint(` +{upgrade}`, C.Gold) else ""), "Name", { TextColor3 = rarity.Color:Lerp(Color3.new(1, 1, 1), 0.3), TextSize = if small then 25 else 32, Size = offset(wide, if small then 30 else 38), TextTruncate = Enum.TextTruncate.AtEnd })
	local second = UI.frame(head, { Position = offset(0, if small then 31 else 42), Size = offset(wide, 24) })
	UI.list(second, "H", 10)
	UI.text(second, Cells.kindName(item), "Small", { TextColor3 = rarity.Color, TextSize = if small then 17 else 19 })
	if item.Kind == "Weapon" or item.Kind == "Armor" or item.Kind == "Relic" then
		UI.text(second, `Level {item.Level}`, "Small", { LayoutOrder = 1, TextSize = if small then 17 else 19 })
	end

	local gear = item.Kind == "Weapon" or item.Kind == "Armor" or item.Kind == "Relic"
	if gear then
		local now = ItemConfig.itemStats(item, upgrade)
		local after = if options.After then ItemConfig.itemStats(item, options.After) else nil
		local rival: any = if options.Compare then ItemConfig.get(options.Compare.Id) else nil
		local other = if rival then ItemConfig.itemStats(rival, options.Compare.Upgrade or 0) else nil
		local names = {}
		for stat in now do
			table.insert(names, stat)
		end
		for stat in other or {} do
			if now[stat] == nil then
				table.insert(names, stat)
			end
		end
		table.sort(names, function(a, b)
			return (RANK[a] or 50) < (RANK[b] or 50) or ((RANK[a] or 50) == (RANK[b] or 50) and a < b)
		end)
		for _, stat in names do
			local value = now[stat] or 0
			local row = UI.frame(column, { Name = stat, LayoutOrder = nextOrder(), Size = offset(wide, if small then 23 else 27) })
			UI.text(row, Cells.statName(stat), "Body", { AnchorPoint = Vector2.new(0, 0.5), Position = scale(0, 0.5), TextColor3 = C.Soft, TextSize = if small then 18 else 20 })
			local text = if now[stat] then Cells.format(stat, value) else "-"
			local change = nil
			if after then
				change = (after[stat] or 0) - value
				if math.abs(change) > 1e-4 then
					text ..= UI.tint(`   {Cells.format(stat, after[stat] or 0)}`, C.Good)
				end
				change = nil
			elseif other then
				change = value - (other[stat] or 0)
			end
			local right = UI.text(row, text, "Strong", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, if other then -96 else 0, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Right, TextSize = if small then 18 else 21 })
			right.Name = "Value"
			if change and math.abs(change) > 1e-4 then
				UI.text(row, Cells.format(stat, change), "Strong", { Name = "Change", AnchorPoint = Vector2.new(1, 0.5), Position = scale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextSize = if small then 17 else 19, TextColor3 = if change > 0 then C.Good else C.Danger })
			end
		end
		local passive = item.Passive and ItemConfig.Passives[item.Passive]
		if passive then
			UI.text(column, `{UI.tint(passive.Name, C.Corona)}  {passive.Description}`, "Body", { Name = "Passive", LayoutOrder = nextOrder(), Size = offset(wide, 0), Wrap = true, TextSize = if small then 18 else 20 })
		end
	end
	if options.Lore ~= false and item.Lore then
		UI.text(column, item.Lore, "Quote", { Name = "Lore", LayoutOrder = nextOrder(), Size = offset(wide, 0), Wrap = true, TextColor3 = C.Faint, TextSize = if small then 19 else 23 })
	end
	return order
end

-- What the character's overall strength would become with `entry` worn instead.
function Cells.powerWith(data: any, slot: string, entry: any): (number, number)
	local now = StatMath.power(StatMath.derive(data))
	local after = StatMath.power(StatMath.derive(data, nil, { [slot] = entry }))
	return now, after
end

-- A button that asks once more before it acts.
function Cells.confirm(parent: Instance, options: any, question: string, act: () -> (), props: { [string]: any }?): any
	local asked = 0
	local button: any
	button = UI.button(parent, options, function()
		if os.clock() < asked then
			asked = 0
			button:SetText(options.Text)
			act()
			return
		end
		asked = os.clock() + 2.6
		button:SetText(question)
		task.delay(2.65, function()
			if button.Root.Parent and os.clock() >= asked then
				button:SetText(options.Text)
			end
		end)
	end, props)
	return button
end

return Cells
