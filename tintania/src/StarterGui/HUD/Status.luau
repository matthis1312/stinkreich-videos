--!nonstrict
-- Who you are: the level, how far it is to the next one, and your drops of colour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Levels = require(ReplicatedStorage.Modules.Levels)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme

return function(root: Frame, trove: any, Client: any): any
	local large = if UI.Compact then 54 else 66
	local holder = UI.frame(root, { Name = "Status", Position = UDim2.fromOffset(18, UI.Top + 10), Size = UDim2.fromOffset(290, large) })
	local bar = UI.bar(holder, { Position = UDim2.fromOffset(large - 14, 5), Size = UDim2.fromOffset(if UI.Compact then 160 else 200, 20) }, { Color = Hues.List.Violet.Main, Back = C.Paper })

	local purse = UI.new("Frame", holder, { Name = "Drops", Position = UDim2.fromOffset(large - 8, large - 30), Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Paper })
	UI.corner(purse, 0.5)
	UI.edge(purse)
	UI.pad(purse, 20, 0, 14, 0)
	UI.list(purse, "H", 5)
	UI.icon(purse, "Drop", 22, Hues.List.Blue.Main, { Thickness = 3 })
	local count = UI.text(purse, "0", "Large", { Name = "Count", TextSize = 22, LayoutOrder = 1 })

	local badge = UI.new("Frame", holder, { Name = "Level", Size = UDim2.fromOffset(large, large), BackgroundColor3 = C.Go, ZIndex = 3 })
	UI.corner(badge, 0.5)
	UI.edge(badge, 4)
	local level = UI.text(badge, "1", "Large", { Name = "Number", Size = UDim2.fromScale(1, 1), TextSize = math.floor(large * 0.5), TextXAlignment = Enum.TextXAlignment.Center })

	local shown = Client.State.get("Drops") or 0
	local goal = shown
	count.Text = Words.count(shown)

	local function experience(instant: boolean?)
		local now = Client.State.get("Level") or 1
		bar:Set((Client.State.get("Xp") or 0) / Levels.need(now), instant)
		if level.Text ~= tostring(now) then
			level.Text = tostring(now)
			if not instant then
				UI.popIn(badge, 1.5)
			end
		end
	end
	experience(true)
	trove:Add(Client.State.watch("Xp", function()
		experience()
	end))
	trove:Add(Client.State.watch("Level", function()
		experience()
	end))
	trove:Add(Client.State.watch("Drops", function(drops: number?)
		if drops and drops > goal then
			UI.popIn(purse, 1.14)
		end
		goal = drops or 0
	end))

	return {
		Update = function(dt: number)
			if shown ~= goal then
				local step = math.max(1, math.abs(goal - shown) * dt * 7)
				shown = if math.abs(goal - shown) <= step then goal else shown + math.sign(goal - shown) * step
				count.Text = Words.count(shown)
			end
		end,
	}
end
