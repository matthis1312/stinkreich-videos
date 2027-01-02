--!nonstrict
-- A small note with what the story asks for next, or a task of today once it is told.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Errands = require(ReplicatedStorage.Configurations.Errands)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme

local ICONS = { Fill = "Drop", Thing = "Brush", Talk = "Talk", Visit = "Map", NewPlace = "Map", Blot = "Blot", Sketch = "Page", Bloom = "Flower", Buy = "Shop", Great = "Crown", Splash = "Drop" }

return function(root: Frame, trove: any, Client: any): any
	local wide = if UI.Compact then 250 else 310
	local outer = UI.new("TextButton", root, { Name = "Tracker", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(18, UI.Top + (if UI.Compact then 80 else 98)), Size = UDim2.fromOffset(wide, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local paper = UI.new("Frame", outer, { Name = "Paper", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Paper })
	UI.corner(paper, 14)
	UI.edge(paper)
	UI.pad(paper, 12, 10)
	UI.list(paper, "V", 8)
	local line = UI.frame(paper, { Name = "Line", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local icon = UI.icon(line, "Brush", 30, C.Ink, { Position = UDim2.fromOffset(0, 2) })
	local text = UI.text(line, "", "Strong", { Name = "Text", Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 0, 0), Wrap = true, TextYAlignment = Enum.TextYAlignment.Center, TextSize = if UI.Compact then 18 else 20 })
	UI.new("UISizeConstraint", text, { MinSize = Vector2.new(0, 34) })
	local low = UI.frame(paper, { Name = "Low", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 16) })
	local bar = UI.bar(low, { Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -66, 0, 14) }, { Color = Hues.List.Green.Main, Edge = 2.5 })
	local amount = UI.text(low, "", "Large", { Name = "Amount", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right })

	local current = nil

	-- { Key, Text, Deed, Count, Goal }
	local function wish(): any
		local story = Client.State.get("Story")
		local step = story and Errands.Story[story.Step]
		if step then
			return { Key = step.Id, Text = Words.pick(step.Text), Deed = step.Deed, Count = story.Count, Goal = step.Goal }
		end
		local daily = Client.State.get("Daily")
		if daily and daily.Day > 0 then
			for index, errand in Errands.ofDay(daily.Day) do
				local count = daily.Counts[index] or 0
				if count < errand.Goal then
					return { Key = "Daily" .. index, Text = string.format(Words.pick(errand.Text), errand.Goal), Deed = errand.Deed, Count = count, Goal = errand.Goal }
				end
			end
		end
		return nil
	end

	local function show()
		local entry = wish()
		outer.Visible = entry ~= nil
		if not entry then
			return
		end
		if current ~= entry.Key then
			if current then
				UI.popIn(outer, 0.8)
			end
			current = entry.Key
			text.Text = entry.Text
			icon:Set(ICONS[entry.Deed] or "Star")
			bar:Set(entry.Count / entry.Goal, true)
		end
		low.Visible = entry.Goal > 1
		bar:Set(entry.Count / entry.Goal)
		amount.Text = `{entry.Count}/{entry.Goal}`
	end
	trove:Add(Client.State.watch("Story", show))
	trove:Add(Client.State.watch("Daily", show))
	UI.press(outer, function(hot)
		paper.BackgroundColor3 = if hot then C.White else C.Paper
	end, function()
		Client.Interface.open("Tasks")
	end)
	return {}
end
