--!strict
--[[
	Theme
	The look of the interface in one place: moonlight on ink. Panels are nearly black with a
	trace of violet, type is pale, and one color at a time is allowed to glow.
]]

local rgb = Color3.fromRGB

local Theme = {}

Theme.Ink = rgb(8, 6, 14)
Theme.Panel = rgb(17, 14, 28)
Theme.Raised = rgb(33, 28, 50)
Theme.Line = rgb(156, 142, 204)
Theme.Text = rgb(240, 236, 250)
Theme.Soft = rgb(186, 178, 210)
Theme.Faint = rgb(134, 125, 162)

Theme.Corona = rgb(206, 172, 255) -- the accent
Theme.Gold = rgb(255, 210, 108) -- the way on and its rewards, as in the world (ColorConfig.Guide)
Theme.Danger = rgb(238, 78, 110)
Theme.Asleep = rgb(74, 70, 92) -- not possible yet: no colour, so no call
Theme.Good = rgb(146, 232, 184)

Theme.Health = rgb(214, 48, 88)
Theme.HealthBright = rgb(255, 138, 150)
Theme.Energy = rgb(74, 124, 240)
Theme.EnergyBright = rgb(156, 206, 255)
Theme.Shield = rgb(172, 236, 255)
Theme.Awakening = rgb(255, 122, 206)

-- Two families: one for names and stories, one for everything that has to be read fast.
-- (The engine's Garamond has a single weight.)
local function face(font: Enum.Font, weight: Enum.FontWeight): Font
	local value = Font.fromEnum(font)
	value.Weight = weight
	return value
end
Theme.Fonts = {
	Title = Font.fromEnum(Enum.Font.Garamond),
	Body = face(Enum.Font.SourceSans, Enum.FontWeight.Regular),
	Strong = face(Enum.Font.SourceSans, Enum.FontWeight.SemiBold),
	Bold = face(Enum.Font.SourceSans, Enum.FontWeight.Bold),
} :: { [string]: Font }

-- The engine counts text size as the height of a line, so letters are about a fifth smaller
Theme.Size = { Tiny = 16, Small = 18, Body = 20, Large = 24, Heading = 32, Title = 46, Display = 76 }
Theme.Radius = 4
Theme.Gap = 10

-- Motion: quick to answer, slow to settle
Theme.Fast = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Theme.Smooth = TweenInfo.new(0.34, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
Theme.Slow = TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

return Theme
