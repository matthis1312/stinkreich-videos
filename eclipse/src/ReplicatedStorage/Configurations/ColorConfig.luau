--!strict
--[[
	ColorConfig
	What colours mean. The world is violet, blue and cyan; these few are kept for things the
	player has to notice, and each of them always says the same. Before changing one, run
	tests/specs/color_signals: it measures how far every signal is from the lights of every
	region, so that none can drown in its surroundings.

	The thinking behind it is in docs/COLOR.md.
]]

local rgb = Color3.fromRGB

local ColorConfig = {}

ColorConfig.Danger = rgb(255, 46, 92) -- about to hurt; nothing friendly is ever crimson
ColorConfig.Hot = rgb(255, 250, 236) -- white-hot rim around crimson: goes through a guard
ColorConfig.Safe = rgb(120, 255, 150) -- stand here; healing
ColorConfig.Guide = rgb(255, 206, 64) -- the way on, and everything that waits to be found
ColorConfig.Known = rgb(128, 146, 255) -- already found: fades into the blue of the night
ColorConfig.Key = rgb(255, 222, 188) -- warm light on the player in a cold world
ColorConfig.Life = rgb(255, 176, 156) -- the dawn that returns to a freed region

-- Crowded pictures need one main actor: other people's spells lose this much of their colour
ColorConfig.Others = 0.4
ColorConfig.Quiet = rgb(150, 146, 172)

return ColorConfig
