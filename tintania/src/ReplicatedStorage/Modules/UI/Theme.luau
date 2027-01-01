--!strict
--[[
	Theme
	The look of the interface in one place: stickers and sheets cut out of paper, with a
	thick pen line around them. Colour is kept for what can be pressed or is worth looking
	at; the six hues always mean the same as in the world.
]]
local Hues = require(script.Parent.Parent.Parent.Configurations.Hues)

local rgb = Color3.fromRGB

local Theme = {}

Theme.Ink = Hues.Ink
Theme.Paper = rgb(255, 250, 239)
Theme.Page = rgb(247, 238, 220) -- a second sheet on the first
Theme.Line = rgb(219, 205, 182)
Theme.Soft = rgb(112, 102, 128) -- text that is not important
Theme.Faint = rgb(160, 150, 168)
Theme.White = rgb(255, 255, 255)

Theme.Go = rgb(255, 204, 52) -- the button one usually wants
Theme.GoDeep = rgb(226, 152, 26)
Theme.Good = Hues.List.Green.Main
Theme.Bad = Hues.List.Red.Main

local function face(name: string, weight: Enum.FontWeight): Font
	return Font.new(`rbxasset://fonts/families/{name}.json`, weight, Enum.FontStyle.Normal)
end

Theme.Fonts = {
	Title = face("FredokaOne", Enum.FontWeight.Regular),
	Body = face("Nunito", Enum.FontWeight.SemiBold),
	Strong = face("Nunito", Enum.FontWeight.ExtraBold),
} :: { [string]: Font }

-- The height of a line, not of a letter
Theme.Size = { Tiny = 15, Small = 18, Body = 21, Large = 26, Heading = 34, Title = 46, Display = 92 }
Theme.Radius = 18
Theme.Edge = 3

Theme.Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Theme.Smooth = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
Theme.Pop = TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
Theme.Slow = TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

return Theme
