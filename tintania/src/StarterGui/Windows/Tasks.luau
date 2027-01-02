--!nonstrict
-- The story, page by page, what is wished for today, and the rainbow everybody works on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Districts = require(ReplicatedStorage.Configurations.Districts)
local Errands = require(ReplicatedStorage.Configurations.Errands)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local UI = require(ReplicatedStorage.Modules.UI)
local Window = require(ReplicatedStorage.Modules.UI.Window)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local BOW, ROUND = 104, 52

return function(root: Frame, trove: any, Client: any): any
	local window = Window.new(root, trove, Client, "Tasks", "Orange")
	local compact = UI.Compact
	local gap = 22
	local half = math.floor((window.Wide - gap) / 2)
	local low = if compact then 0 else BOW + 16 -- the rainbow stands below both columns; a phone has no room for it
	local left = UI.frame(window.Body, { Name = "Story", Size = UDim2.new(0, half, 1, -low) })
	local right = UI.frame(window.Body, { Name = "Today", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, half, 1, -low) })

	local function reward(parent: Instance, drops: number, props: any)
		local row = UI.frame(parent, { Name = "Reward", Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X })
		for key, value in props do
			(row :: any)[key] = value
		end
		UI.list(row, "H", 4)
		UI.icon(row, "Drop", 21, Hues.List.Blue.Main, { Thickness = 3 })
		UI.text(row, `+{drops}`, "Large", { LayoutOrder = 1, TextSize = 19 })
	end

	local function card(parent: Instance, order: number, text: string, count: number, goal: number, drops: number, hue: string, high: number)
		local done = count >= goal
		local item = UI.new("Frame", parent, { Name = "Card" .. order, LayoutOrder = order, Size = UDim2.new(1, 0, 0, high), BackgroundColor3 = if done then Hues.List.Green.Pale else C.White })
		UI.corner(item, 16)
		UI.edge(item)
		UI.pad(item, 16, 10)
		UI.text(item, text, "Strong", { Name = "Text", Size = UDim2.new(1, -72, 0, 0), Wrap = true, TextSize = if compact then 18 else 21 })
		reward(item, drops, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0) })
		local bar = UI.bar(item, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, -74, 0, 16) }, { Color = Hues.List[hue].Main, Edge = 2.5 })
		bar:Set(count / goal, true)
		if done then
			UI.icon(item, "Check", 30, Hues.List.Green.Deep, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 7), Thickness = 3.4 })
		else
			UI.text(item, `{count}/{goal}`, "Large", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 3), TextSize = 19 })
		end
	end

	local function story()
		UI.clear(left)
		local progress = Client.State.get("Story")
		if not progress then
			return
		end
		UI.text(left, Words.get("Story"), "Heading", { TextSize = if compact then 25 else 32 })
		local step = Errands.Story[progress.Step]
		local top = if compact then 38 else 50
		local list = UI.scroll(left, { Name = "List", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top) }, 8)
		if step then
			card(list, 1, Words.pick(step.Text), progress.Count, step.Goal, step.Drops, "Yellow", if compact then 92 else 108)
		else
			UI.text(list, Words.get("StoryDone"), "Large", { LayoutOrder = 1, Size = UDim2.fromScale(1, 0), Wrap = true })
		end
		-- What is behind you, the newest first
		for index = progress.Step - 1, 1, -1 do
			local entry = Errands.Story[index]
			if entry then
				local row = UI.frame(list, { Name = entry.Id, LayoutOrder = 100 - index, Size = UDim2.new(1, 0, 0, 30) })
				UI.icon(row, "Check", 24, Hues.List.Green.Main, { Position = UDim2.fromOffset(6, 3), Thickness = 3.4 })
				UI.text(row, Words.pick(entry.Text), "Body", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0), TextColor3 = C.Soft, TextSize = if compact then 17 else 19, TextTruncate = Enum.TextTruncate.AtEnd })
			end
		end
	end

	local function today()
		UI.clear(right)
		local daily = Client.State.get("Daily")
		if not daily or daily.Day == 0 then
			return
		end
		UI.text(right, Words.get("Today"), "Heading", { TextSize = if compact then 25 else 32 })
		local top = if compact then 38 else 50
		local list = UI.scroll(right, { Name = "List", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top) }, if compact then 8 else 12)
		local done = 0
		local high = if compact then 76 else 92
		for index, errand in Errands.ofDay(daily.Day) do
			local count = daily.Counts[index] or 0
			done += if count >= errand.Goal then 1 else 0
			card(list, index, string.format(Words.pick(errand.Text), errand.Goal), count, errand.Goal, errand.Drops, "Orange", high)
		end
		card(list, 9, Words.get("TodayBonus"), done, Errands.PerDay, Errands.AllDone.Drops, "Violet", high)
		UI.text(list, Words.get("TodayText"), "Small", { LayoutOrder = 10, Size = UDim2.fromScale(1, 0), Wrap = true, TextSize = 16 })
	end

	local function rainbow()
		local item = UI.new("Frame", window.Body, { Name = "Rainbow", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, BOW), BackgroundColor3 = C.Page })
		UI.corner(item, 18)
		UI.edge(item)
		local across = #Districts.Bands * (ROUND + 12) - 12
		local words = UI.frame(item, { Name = "Words", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 20, 0.5, 0), Size = UDim2.new(1, -across - 64, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.list(words, "V", 2)
		UI.text(words, Words.get("Rainbow"), "Large", { LayoutOrder = 1 })
		UI.text(words, Words.get("RainbowHow", Rules.Reward.RainbowSeconds // 60), "Small", { LayoutOrder = 2, Size = UDim2.fromScale(1, 0), Wrap = true })
		local row = UI.frame(item, { Name = "Stripes", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(across, ROUND) })
		UI.list(row, "H", 12, "Right")
		local stripes = {}
		for index, id in Districts.Bands do
			local place = Districts.List[id]
			local round = UI.new("Frame", row, { Name = id, LayoutOrder = index, Size = UDim2.fromOffset(ROUND, ROUND) })
			UI.corner(round, 0.5)
			UI.edge(round, 3)
			stripes[id] = { Round = round, Hue = Hues.List[Hues.Order[index]], Icon = UI.icon(round, if place then place.Icon else "Blot", 31, C.Faint, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }) }
		end
		local world = Client.State.World
		local function paint()
			for id, stripe in stripes do
				local lit = world:GetAttribute("Band_" .. id) == true
				stripe.Round.BackgroundColor3 = if lit then stripe.Hue.Main else C.Paper
				stripe.Icon:SetColor(if lit then C.White else C.Faint)
			end
		end
		paint()
		trove:Connect(world.AttributeChanged, paint)
	end
	if not compact then
		rainbow()
	end
	trove:Add(Client.State.watch("Story", story))
	trove:Add(Client.State.watch("Daily", today))
	return { Sheet = window.Sheet }
end
