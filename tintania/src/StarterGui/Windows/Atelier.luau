--!nonstrict
-- Madame Palette's shop: brushes, parasols, hats, footprints and bigger pots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Configurations.Atelier)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local UI = require(ReplicatedStorage.Modules.UI)
local Window = require(ReplicatedStorage.Modules.UI.Window)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local TABS = {
	{ Id = "Brush", Icon = "Brush", Hue = "Red" },
	{ Id = "Parasol", Icon = "Parasol", Hue = "Orange" },
	{ Id = "Hat", Icon = "Hat", Hue = "Green" },
	{ Id = "Trail", Icon = "Step", Hue = "Blue" },
	{ Id = "Pots", Icon = "Pot", Hue = "Violet" },
}
-- Footprints are drawn, they have no model
local PRINTS: { [string]: any } = {
	Dots = { "Drop", "Blue" },
	Hearts = { "Heart", "Red" },
	Stars = { "Star", "Yellow" },
	Petals = { "Flower", "Violet" },
	Spectrum = { "Rainbow", "Green" },
}
local TURNS = {
	Brush = CFrame.Angles(0, 0.6, 0) * CFrame.Angles(0, 0, -0.62),
	Parasol = CFrame.Angles(0.42, 0.5, 0.2),
	Hat = CFrame.Angles(0.24, 0.5, 0),
}

-- A picture of an item, for the cards and, larger, for the page beside them
local function picture(parent: Instance, id: string, props: any, options: any?): GuiObject
	local item = Config.List[id]
	if item.Kind == "Trail" then
		local holder = UI.frame(parent, props)
		local look = PRINTS[id]
		for index = 0, 2 do
			local size = 0.3
			UI.icon(holder, look[1], 10, Hues.List[if id == "Spectrum" then Hues.Order[index * 2 + 1] else look[2]].Main, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(size, size), SizeConstraint = Enum.SizeConstraint.RelativeYY, Position = UDim2.fromScale(0.24 + index * 0.26, if index % 2 == 0 then 0.62 else 0.36), Rotation = index * 14 - 10 })
		end
		return holder
	end
	local asset = ReplicatedStorage.SharedAssets[item.Kind]:FindFirstChild(id)
	local model = asset:Clone()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Tip" then
			part.Color = Hues.List.Red.Main
		end
	end
	return UI.model(parent, model, props, { Turn = (TURNS :: any)[item.Kind], Dark = options and options.Dark, Margin = 1.1 })
end

return function(root: Frame, trove: any, Client: any, argument: any): any
	local window = Window.new(root, trove, Client, "Atelier", "Red", true)
	local compact = UI.Compact
	local entries = {}
	for index, tab in TABS do
		entries[index] = { Id = tab.Id, Icon = tab.Icon, Hue = tab.Hue, Text = if compact then "" else Words.get(tab.Id) }
	end
	local side = if compact then 300 else 360
	local left = UI.frame(window.Body, { Name = "Left", Size = UDim2.new(1, -side - 18, 1, 0) })
	local right = UI.new("Frame", window.Body, { Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0), BackgroundColor3 = C.Page })
	UI.corner(right, 18)
	UI.edge(right)

	local pages = Client.Interface.Memory
	if not pages then
		pages = {}
		Client.Interface.Memory = pages
	end
	local kind = (argument and argument.Kind) or pages.Atelier or "Brush"
	local picked: string? = nil
	local scroll: ScrollingFrame? = nil
	local cards: { [string]: any } = {}
	local pageTrove = trove:Extend()
	local fillRight: () -> ()

	local function state(id: string): (boolean, boolean, boolean, boolean)
		local data = Client.State.Data
		local item = Config.List[id]
		return data.Owned[id] == true, data.Wearing[item.Kind] == id, data.Level >= (item.Level or 1), data.Drops >= item.Price
	end

	local function paint(id: string)
		local card = cards[id]
		if not card then
			return
		end
		local item = Config.List[id]
		local owned, worn, open, rich = state(id)
		card.Face.BackgroundColor3 = if picked == id then C.White else C.Page
		card.Edge.Color = if picked == id then Hues.List.Blue.Main else C.Ink
		card.Edge.Thickness = if picked == id then 5 else 3
		card.Check.Root.Visible = worn
		card.Price.Visible = not owned
		card.Price.Text = if open then Words.count(item.Price) else Words.get("NeedLevel", item.Level)
		card.Price.TextColor3 = if open and rich then C.Ink else C.Faint
		card.Owned.Visible = owned and not worn
	end

	local function paintAll()
		for id in cards do
			paint(id)
		end
	end

	local function shelf()
		cards = {}
		local across = if compact then 3 else 4
		local gap = 12
		local width = math.floor((window.Wide - side - 18 - 24 - gap * (across - 1)) / across)
		local height = math.floor(width * 1.06)
		scroll = UI.scroll(left, { Name = "Shelf", Position = UDim2.fromOffset(0, if compact then 56 else 62), Size = UDim2.new(1, 0, 1, if compact then -56 else -62) })
		local grid = UI.new("UIGridLayout", scroll, { CellSize = UDim2.fromOffset(width, height), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
		grid.Name = "Grid"
		UI.pad(scroll :: any, 4, 6, 14, 12)
		for index, id in Config.Order do
			local item = Config.List[id]
			if item.Kind ~= kind then
				continue
			end
			local button = UI.new("TextButton", scroll, { Name = id, Text = "", AutoButtonColor = false, LayoutOrder = index, BackgroundColor3 = C.Page })
			UI.corner(button, 16)
			local edge = UI.edge(button)
			local owned = state(id)
			local _, _, open = state(id)
			picture(button, id, { Name = "Picture", Position = UDim2.fromScale(0.08, 0.04), Size = UDim2.fromScale(0.84, 0.72) }, { Dark = not owned and not open })
			local price = UI.text(button, "", "Large", { Name = "Price", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), TextSize = 21 })
			local have = UI.icon(button, "Check", 24, Hues.List.Green.Main, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), Thickness = 3.4 })
			local check = UI.chip(button, "Yellow", 34, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), ZIndex = 3 })
			check.Icon:Set("Check")
			cards[id] = { Face = button, Edge = edge, Price = price, Owned = have.Frame, Check = check }
			UI.press(button, function(hot)
				if picked ~= id then
					button.BackgroundColor3 = if hot then C.White else C.Page
				end
			end, function()
				UI.Sound("Click")
				picked = id
				paintAll()
				fillRight()
			end)
		end
	end

	local function stat(parent: Instance, name: string, share: number, hue: string)
		local line = UI.frame(parent, { Name = name, Size = UDim2.new(1, 0, 0, 24) })
		UI.text(line, Words.get(name), "Small", { Position = UDim2.fromScale(0, 0.5), AnchorPoint = Vector2.new(0, 0.5), TextSize = 17 })
		local bar = UI.bar(line, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.new(0.56, 0, 0, 14) }, { Color = Hues.List[hue].Main, Back = C.Paper, Edge = 2.5 })
		bar:Set(share, true)
	end

	local function potsPage()
		local data = Client.State.Data
		local now, larger = Config.Pots[data.Pots], Config.Pots[data.Pots + 1]
		local stage = UI.frame(left, { Name = "Shelf", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62) })
		UI.list(stage, "V", 18, "Center", "Center")
		local row = UI.frame(stage, { Size = UDim2.fromOffset(0, 150), AutomaticSize = Enum.AutomaticSize.X })
		UI.list(row, "H", 22, "Center", "Bottom")
		for index, base in Hues.Base do
			local high = 84 + data.Pots * 10
			local pot = UI.new("Frame", row, { LayoutOrder = index, Size = UDim2.fromOffset(high * 0.82, high), BackgroundColor3 = Hues.List[base].Main })
			UI.corner(pot, 18)
			UI.edge(pot, 4)
			UI.label(pot, tostring(now.Size), 38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		end
		UI.text(stage, Words.get("PotSize", now.Size), "Large", { LayoutOrder = 1 })
		UI.text(right, if larger then Words.get("PotNext", larger.Size) else Words.get("PotMost"), "Large", { Name = "Next", Position = UDim2.fromOffset(22, 26), Size = UDim2.new(1, -44, 0, 0), Wrap = true })
		if larger then
			local rich = data.Drops >= larger.Price
			local buy = UI.button(right, { Text = `{Words.get("Buy")}  {Words.count(larger.Price)}`, Icon = "Drop", Style = "Go", Width = side - 40, Height = 54 }, function()
				Net.send("BuyPots")
			end, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18) })
			buy:SetEnabled(rich)
			if not rich then
				UI.text(right, Words.get("NotEnough", larger.Price - data.Drops), "Small", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -82) })
			end
		end
	end

	fillRight = function()
		UI.clear(right)
		if kind == "Pots" or not picked then
			return
		end
		local id: string = picked
		local item = Config.List[id]
		local owned, worn, open, rich = state(id)
		local picHigh = if compact then 118 else 200
		picture(right, id, { Name = "Large", Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, picHigh) })
		local words = UI.frame(right, { Name = "Words", Position = UDim2.fromOffset(20, picHigh + 16), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.list(words, "V", if compact then 4 else 8)
		UI.text(words, Words.pick(item.Name), "Heading", { LayoutOrder = 1, TextSize = if compact then 25 else 32 })
		UI.text(words, Words.pick(item.Text), "Body", { LayoutOrder = 2, Size = UDim2.fromScale(1, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 17 else 20 })
		if item.Stats then
			local stats = UI.frame(words, { Name = "Stats", LayoutOrder = 3, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
			UI.list(stats, "V", 2)
			stat(stats, "StatRange", (item.Stats.Range - 30) / 40, "Blue")
			stat(stats, "StatSpeed", (0.5 - item.Stats.Cooldown) / 0.25, "Red")
			if item.Stats.Spill then
				stat(stats, "StatSpill", item.Stats.Spill / 18, "Green")
			end
			if item.Stats.Pot then
				UI.text(stats, Words.get("StatPot", item.Stats.Pot), "Small", { TextSize = 17, TextColor3 = C.Ink })
			end
		end
		local options, enabled, act
		if worn then
			local canTake = Config.Start[item.Kind] == ""
			options = { Text = Words.get(if canTake then "TakeOff" else "Worn"), Style = "Plain" }
			enabled = canTake
			act = function()
				Net.send("Wear", item.Kind, nil)
			end
		elseif owned then
			options = { Text = Words.get("Wear"), Style = "Green" }
			enabled = true
			act = function()
				Net.send("Wear", item.Kind, id)
			end
		else
			options = { Text = if open then `{Words.get("Buy")}  {Words.count(item.Price)}` else Words.get("NeedLevel", item.Level), Icon = if open then "Drop" else "Lock", Style = "Go" }
			enabled = open and rich
			act = function()
				Net.send("Buy", id)
			end
		end
		options.Width = side - 40
		options.Height = if compact then 48 else 56
		local button = UI.button(right, options, act, { Name = "Act", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16) })
		button:SetEnabled(enabled)
		if not owned and open and not rich then
			UI.text(right, Words.get("NotEnough", item.Price - Client.State.Data.Drops), "Small", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -68 else -80), TextSize = 17 })
		end
	end

	local function show(nextKind: string)
		kind = nextKind
		pages.Atelier = kind
		pageTrove:Clean()
		if left:FindFirstChild("Shelf") then
			left.Shelf:Destroy()
		end
		UI.clear(right)
		cards = {}
		if kind == "Pots" then
			potsPage()
			return
		end
		picked = Client.State.Data.Wearing[kind]
		if not picked or picked == "" then
			picked = nil
			for _, id in Config.Order do
				if Config.List[id].Kind == kind then
					picked = id
					break
				end
			end
		end
		shelf()
		paintAll()
		fillRight()
	end

	local tabs = UI.tabs(left, { Position = UDim2.fromOffset(2, 0) }, entries, show)
	tabs:Select(kind)
	show(kind)
	local function refresh()
		if kind == "Pots" then
			show("Pots")
		else
			paintAll()
			fillRight()
		end
	end
	local quiet = true
	for _, path in { "Owned", "Wearing", "Drops", "Level", "Pots" } do
		trove:Add(Client.State.watch(path, function()
			if not quiet then
				refresh()
			end
		end))
	end
	quiet = false
	return { Sheet = window.Sheet }
end
