--!nonstrict
-- What you have found: Tintlings, torn pages and stamps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Districts = require(ReplicatedStorage.Configurations.Districts)
local Net = require(ReplicatedStorage.Modules.Net)
local Secrets = require(ReplicatedStorage.Configurations.Sketches)
local Stamps = require(ReplicatedStorage.Configurations.Stamps)
local Tintlings = require(ReplicatedStorage.Configurations.Tintlings)
local UI = require(ReplicatedStorage.Modules.UI)
local Window = require(ReplicatedStorage.Modules.UI.Window)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme

return function(root: Frame, trove: any, Client: any, argument: any): any
	local window = Window.new(root, trove, Client, "Sketchbook", "Green")
	local compact = UI.Compact
	local side = if compact then 290 else 350
	local body = window.Body
	local low = if compact then 56 else 62
	local page = UI.frame(body, { Name = "Page", Position = UDim2.fromOffset(0, low), Size = UDim2.new(1, 0, 1, -low) })
	local memory = Client.Interface.Memory or {}
	Client.Interface.Memory = memory
	local tab = (argument and argument.Tab) or memory.Sketchbook or "Tintlings"
	local picked = Client.State.get("Companion") or "Fleck"

	local function grid(parent: Instance, width: number, across: number, ratio: number): ScrollingFrame
		local gap = 12
		local scroll = UI.scroll(parent, { Name = "List", Size = UDim2.new(0, width, 1, 0) })
		local cell = math.floor((width - 24 - gap * (across - 1)) / across)
		UI.new("UIGridLayout", scroll, { CellSize = UDim2.fromOffset(cell, math.floor(cell * ratio)), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
		UI.pad(scroll, 4, 6, 14, 12)
		return scroll
	end

	local function tintlings()
		local found = Client.State.get("Tintlings") or {}
		local list = grid(page, window.Wide - side - 18, 4, 1)
		local right = UI.new("Frame", page, { Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0), BackgroundColor3 = C.Page })
		UI.corner(right, 18)
		UI.edge(right)
		local cards = {}
		local function tell()
			UI.clear(right)
			local entry = Tintlings.List[picked]
			local known = found[picked] == true
			local picHigh = if compact then 116 else 190
			local model = ReplicatedStorage.SharedAssets.Tintling[picked]:Clone()
			UI.model(right, model, { Name = "Large", Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, picHigh) }, { Turn = CFrame.Angles(0, 0.4, 0), Dark = not known, Margin = 1.2 })
			local words = UI.frame(right, { Name = "Words", Position = UDim2.fromOffset(20, picHigh + 12), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
			UI.list(words, "V", if compact then 4 else 8)
			UI.text(words, if known then Words.pick(entry.Name) else "???", "Heading", { LayoutOrder = 1, TextSize = if compact then 25 else 32 })
			local hint
			if known then
				hint = Words.pick(entry.Text)
			elseif entry.Hue == "Any" then
				hint = Words.get("LikesAny")
			else
				hint = Words.get("LikesHue", Words.get(entry.Hue))
			end
			UI.text(words, hint, "Body", { LayoutOrder = 2, Size = UDim2.fromScale(1, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 17 else 20 })
			if known and entry.Perk then
				local perk = UI.frame(words, { LayoutOrder = 3, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
				UI.icon(perk, "Spark", 24, Hues.List.Orange.Main, { Thickness = 2.6 })
				UI.text(perk, Words.pick(Tintlings.Perks[entry.Perk]), "Strong", { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -32, 0, 0), Wrap = true, TextSize = if compact then 17 else 19 })
			end
			if known then
				local walks = Client.State.get("Companion") == picked
				local button = UI.button(right, { Text = Words.get(if walks then "Walks" else "Take"), Style = if walks then "Plain" else "Go", Width = side - 40, Height = if compact then 48 else 56 }, function()
					Net.send("Companion", picked)
				end, { Name = "Act", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16) })
				button:SetEnabled(not walks)
			end
			for id, card in cards do
				card.Edge.Color = if id == picked then Hues.List.Blue.Main else C.Ink
				card.Edge.Thickness = if id == picked then 5 else 3
				card.Mark.Root.Visible = id == Client.State.get("Companion")
			end
		end
		for index, id in Tintlings.Order do
			local known = found[id] == true
			local button = UI.new("TextButton", list, { Name = id, Text = "", AutoButtonColor = false, LayoutOrder = index, BackgroundColor3 = C.Page })
			UI.corner(button, 16)
			local edge = UI.edge(button)
			UI.model(button, ReplicatedStorage.SharedAssets.Tintling[id]:Clone(), { Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.88, if compact then 0.92 else 0.76) }, { Turn = CFrame.Angles(0, 0.3, 0), Dark = not known })
			if not compact then
				UI.text(button, if known then Words.pick(Tintlings.List[id].Name) else "?", "Large", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), TextSize = 20, TextColor3 = if known then C.Ink else C.Faint })
			end
			local mark = UI.chip(button, "Yellow", 32, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), ZIndex = 3, Visible = false })
			mark.Icon:Set("Check")
			cards[id] = { Edge = edge, Mark = mark }
			UI.press(button, function(hot)
				button.BackgroundColor3 = if hot then C.White else C.Page
			end, function()
				UI.Sound("Click")
				picked = id
				tell()
			end)
		end
		tell()
	end

	local function pages()
		local found = Client.State.get("Sketches") or {}
		local list = UI.scroll(page, { Name = "List", Size = UDim2.fromScale(1, 1) }, if compact then 10 else 16)
		for index, name in Districts.Order do
			local district = Districts.List[name]
			local ids = Secrets[name] or {}
			local have = 0
			for _, entry in ids do
				have += if found[entry.Id] then 1 else 0
			end
			local row = UI.frame(list, { Name = name, LayoutOrder = index, Size = UDim2.new(1, 0, 0, if compact then 84 else 100) })
			UI.text(row, Words.pick(district.Name), "Large", { Position = UDim2.fromOffset(4, 10), TextSize = if compact then 21 else 24 })
			UI.text(row, Words.get("PagesIn", have, #ids), "Small", { Position = UDim2.fromOffset(4, if compact then 40 else 46) })
			local cards = UI.frame(row, { Name = "Cards", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, if compact then 620 else 740, 1, 0) })
			UI.list(cards, "H", 12, "Right")
			for place, entry in ids do
				local known = found[entry.Id] == true
				local sheet = UI.new("Frame", cards, { Name = entry.Id, LayoutOrder = place, Size = UDim2.fromOffset(if compact then 142 else 172, if compact then 74 else 88), BackgroundColor3 = if known then C.White else C.Page, Rotation = (place % 2 * 2 - 1) * 1.4 })
				UI.corner(sheet, 8)
				UI.edge(sheet, if known then 3 else 2, if known then C.Ink else C.Faint)
				if known then
					UI.icon(sheet, entry.Icon, 38, Hues.List[district.Band].Main, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7) })
					UI.text(sheet, Words.pick(entry.Name), "Strong", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), TextSize = if compact then 14 else 16 })
				else
					UI.text(sheet, Words.pick(entry.Hint), "Small", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 0, 0), Wrap = true, TextSize = if compact then 13 else 15, TextXAlignment = Enum.TextXAlignment.Center })
				end
			end
		end
	end

	local function stamps()
		local have = Client.State.get("Stamps") or {}
		local stats = Client.State.get("Stats") or {}
		local list = grid(page, window.Wide, if compact then 4 else 5, if compact then 0.62 else 0.7)
		for index, id in Stamps.Order do
			local stamp = Stamps.List[id]
			local known = have[id] == true
			local card = UI.new("Frame", list, { Name = id, LayoutOrder = index, BackgroundColor3 = if known then C.White else C.Page })
			UI.corner(card, 14)
			UI.edge(card, if known then 3 else 2, if known then C.Ink else C.Faint)
			local hue = Hues.Order[(index - 1) % #Hues.Order + 1]
			local round = UI.new("Frame", card, { Name = "Round", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 9), Size = UDim2.fromOffset(if compact then 42 else 54, if compact then 42 else 54), BackgroundColor3 = if known then Hues.List[hue].Main else C.Line, Rotation = if known then (index * 37) % 24 - 12 else 0 })
			UI.corner(round, 0.5)
			UI.edge(round, 2.5, if known then C.Ink else C.Faint)
			UI.icon(round, stamp.Icon, if compact then 28 else 36, C.White, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			UI.text(card, Words.pick(stamp.Name), "Strong", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 55 else 68), TextSize = if compact then 17 else 19 })
			UI.text(card, if known then Words.pick(stamp.Text) else `{math.min(stats[stamp.Stat] or 0, stamp.Goal)}/{stamp.Goal}  {Words.pick(stamp.Text)}`, "Small", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 76 else 92), Size = UDim2.new(1, -14, 0, 0), Wrap = true, TextSize = if compact then 13 else 15, TextXAlignment = Enum.TextXAlignment.Center })
		end
	end

	local SHOW: { [string]: () -> () } = { Tintlings = tintlings, Pages = pages, Stamps = stamps }
	local function show(id: string)
		tab = id
		memory.Sketchbook = id
		UI.clear(page)
		SHOW[id]()
	end
	local tabs = UI.tabs(body, { Position = UDim2.fromOffset(2, 0) }, {
		{ Id = "Tintlings", Text = Words.get("Tintlings"), Icon = "Tintling", Hue = "Orange" },
		{ Id = "Pages", Text = Words.get("Pages"), Icon = "Page", Hue = "Blue" },
		{ Id = "Stamps", Text = Words.get("Stamps"), Icon = "Star", Hue = "Violet" },
	}, show)
	tabs:Select(tab)
	show(tab)
	local quiet = true
	for _, path in { "Companion", "Tintlings", "Sketches", "Stamps" } do
		trove:Add(Client.State.watch(path, function()
			if not quiet then
				show(tab)
			end
		end))
	end
	quiet = false
	return { Sheet = window.Sheet }
end
