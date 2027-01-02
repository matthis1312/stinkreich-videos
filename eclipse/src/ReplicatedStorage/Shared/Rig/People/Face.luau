--!nonstrict
--[[
	Faces of the townsfolk: big eyes, brows that say what somebody thinks, a small mouth.

	Two bones bring them to life. `Lids` and `Mouth` rest hidden inside the head; the Animator
	moves them forward to close the eyes or open the mouth.
]]

local Drape = require(script.Parent.Drape)

local M = Enum.Material
local rgb = Color3.fromRGB

local Face = {}

local HEAD = { { { 0, 0.62, 0 }, { 1.08, 1.2, 1.06 } } }

-- Brow angle (up = stern), height of the brow, and the strokes of the mouth: x, y, width, angle
Face.Moods = {
	Kind = { Brow = -7, Lift = 0.02, Mouth = { { 0.05, 0.33, 0.12, 16 } } },
	Calm = { Brow = 0, Lift = 0, Mouth = { { 0.035, 0.335, 0.09, 4 } } },
	Stern = { Brow = 15, Lift = -0.035, Mouth = { { 0.045, 0.325, 0.11, -9 } } },
	Cocky = { Brow = 9, Lift = 0, Mouth = { { 0.06, 0.335, 0.15, 14 } }, Crooked = true },
	Bright = { Brow = -12, Lift = 0.055, Mouth = { { 0.055, 0.345, 0.13, 24 } }, Teeth = true },
	Wise = { Brow = -14, Lift = 0.01, Mouth = { { 0.04, 0.33, 0.1, 12 } }, Squint = true },
}

local function paint(color: Color3, material: Enum.Material?): any
	return { Color = color, Material = material or M.SmoothPlastic, Shadow = false }
end

-- style: Skin and Hair (styles), Iris (style), Mood, Blush, Bearded
function Face.draw(B, style)
	local mood = Face.Moods[style.Mood] or Face.Moods.Calm
	local at = Drape.over(HEAD)
	local function pin(shape, x, y, lift, size, look, roll)
		local position, angles = at(x, y, lift, roll)
		shape(position, size, look, angles)
	end
	local skin = style.Skin
	local dark = paint(rgb(34, 26, 42))
	local lip = paint(skin.Color:Lerp(rgb(96, 30, 44), 0.62))
	local blush = paint(skin.Color:Lerp(rgb(236, 92, 104), 0.34))
	blush.Transparency = skin.Transparency
	local squint = mood.Squint

	B.on("Head")
	B.egg(HEAD[1][1], HEAD[1][2], skin)
	B.pair(function()
		B.egg({ 0.535, 0.58, 0.03 }, { 0.15, 0.28, 0.2 }, skin, { 0, 14, -8 })
		-- Eye: dark rim, colour, one glint; the lash line gives it a shape
		pin(B.egg, 0.225, 0.575, 0, { 0.21, if squint then 0.2 else 0.31, 0.07 }, dark)
		pin(B.egg, 0.222, 0.555, 0.028, { 0.155, if squint then 0.13 else 0.22, 0.05 }, style.Iris)
		pin(B.egg, 0.185, 0.632, 0.056, { 0.065, if squint then 0.045 else 0.085, 0.03 }, paint(rgb(255, 255, 255), M.Neon))
		pin(B.block, 0.24, if squint then 0.68 else 0.735, 0.03, { 0.27, 0.05, 0.05 }, dark, -7)
		pin(B.block, 0.235, 0.875 + mood.Lift, 0.02, { 0.25, 0.055, 0.05 }, style.Hair, mood.Brow)
		if style.Blush ~= false then
			pin(B.egg, 0.35, 0.43, -0.005, { 0.19, 0.1, 0.03 }, blush)
		end
	end)
	pin(B.egg, 0, 0.475, 0, { 0.085, 0.085, 0.09 }, skin)
	if not style.Bearded then
		for _, stroke in mood.Mouth do
			B.pair(function(side)
				local angle = if mood.Crooked and side < 0 then -stroke[4] * 0.2 else stroke[4]
				pin(B.block, stroke[1], stroke[2], 0.008, { stroke[3], 0.032, 0.03 }, lip, angle)
			end)
		end
		if mood.Teeth then
			pin(B.block, 0.02, 0.35, 0.012, { 0.055, 0.045, 0.03 }, paint(rgb(252, 250, 244)))
		end
	end

	-- Hidden until somebody blinks or speaks
	B.on("Lids")
	B.pair(function()
		pin(B.egg, 0.225, 0.58, -0.135, { 0.25, 0.34, 0.2 }, skin)
		pin(B.block, 0.225, 0.475, -0.075, { 0.22, 0.035, 0.05 }, dark, 8)
	end)
	B.on("Mouth")
	pin(B.egg, 0, if style.Bearded then 0.3 else 0.33, -0.1, { 0.17, 0.13, 0.1 }, lip)
	B.on("Head")
end

return Face
