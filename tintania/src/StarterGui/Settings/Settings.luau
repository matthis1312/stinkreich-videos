--!nonstrict
-- One row for everything in Configurations/Options.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Options = require(ReplicatedStorage.Configurations.Options)
local UI = require(ReplicatedStorage.Modules.UI)
local Window = require(ReplicatedStorage.Modules.UI.Window)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme

return function(root: Frame, trove: any, Client: any): any
	local window = Window.new(root, trove, Client, "Settings", "Violet")
	local compact = UI.Compact
	local list = UI.scroll(window.Body, { Name = "List", Size = UDim2.fromScale(1, 1) }, if compact then 6 else 10)
	for index, option in Options.List do
		local row = UI.new("Frame", list, { Name = option.Id, LayoutOrder = index, Size = UDim2.new(1, 0, 0, if compact then 62 else 74), BackgroundColor3 = if index % 2 == 1 then C.Page else C.Paper })
		UI.corner(row, 14)
		UI.pad(row, 18, 6)
		local words = UI.frame(row, { Name = "Words", Size = UDim2.new(1, -320, 1, 0) })
		UI.list(words, "V", 0, "Left", "Center")
		UI.text(words, Words.pick(option.Name), "Large", { LayoutOrder = 1, TextSize = if compact then 21 else 24 })
		if option.Text then
			UI.text(words, Words.pick(option.Text), "Small", { LayoutOrder = 2, Size = UDim2.fromScale(1, 0), Wrap = true, TextSize = if compact then 14 else 16 })
		end
		local value = Client.Settings.get(option.Id)
		local function change(nextValue: any)
			Client.Settings.set(option.Id, nextValue)
		end
		local control
		if option.Kind == "Switch" then
			control = UI.toggle(row, value, change)
		elseif option.Kind == "Slider" then
			control = UI.slider(row, value, change)
		else
			local names = {}
			for _, choice in option.Choices or {} do
				table.insert(names, Words.pick(choice))
			end
			control = UI.choice(row, names, value, change)
		end
		control.Root.AnchorPoint = Vector2.new(1, 0.5)
		control.Root.Position = UDim2.fromScale(1, 0.5)
	end
	return { Sheet = window.Sheet }
end
