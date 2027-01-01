--!nonstrict
--[[
	What a player holds and wears: brushes, parasols, hats. The root of every model is where
	the hand or the top of the head is; +Y is up, −Z is where the player looks.
]]
local roblox = require("@lune/roblox")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Wardrobe = { Brush = {}, Parasol = {}, Hat = {} }

local CREAM = rgb(255, 250, 238)
local WOOD = rgb(214, 158, 108)
local STEEL = rgb(206, 214, 228)
local GOLD = rgb(255, 206, 92)
local INK = Paper.Hues.Ink
local SIX = {}
for _, name in Paper.Hues.Order do
	table.insert(SIX, Paper.Hues.List[name].Main)
end

--------------------------------------------------------------------------------
-- BRUSHES. Parts called Tip take the colour of the chosen pot. The point "Tip" is where
-- the splash leaves the brush.
--------------------------------------------------------------------------------
local function bristles(pen, y, size, base)
	pen:disc("Fix", V(0, y, 0), 0.24 * size, 0.5 * size, base or STEEL)
	pen:egg("Tip", V(0, y + 0.62 * size, 0), V(0.72, 1.1, 0.72) * size, SIX[1])
	pen:egg("Tip", CFrame.new(0.06 * size, y + 1.14 * size, 0) * A(0, 0, rad(-14)), V(0.34, 0.7, 0.34) * size, SIX[1])
	pen:point("Tip", V(0, y + 1.3 * size, 0))
end

function Wardrobe.Brush.Doodler(pen)
	pen:rod("Fix", V(0, -0.9, 0), V(0, 1.5, 0), 0.13, WOOD)
	pen:ball("Fix", V(0, -0.95, 0), 0.17, rgb(238, 90, 86))
	bristles(pen, 1.7, 0.8)
end

function Wardrobe.Brush.Swift(pen)
	pen:rod("Fix", V(0, -0.7, 0), V(0, 1.6, 0), 0.11, rgb(255, 204, 72))
	for index = 0, 2 do
		pen:disc("Fix", V(0, 0.2 + index * 0.42, 0), 0.15, 0.14, rgb(255, 140, 48))
	end
	for side = -1, 1, 2 do
		pen:egg("Fix", CFrame.new(side * 0.34, 1.5, 0) * A(0, 0, rad(side * -38)), V(0.24, 0.9, 0.1), CREAM)
	end
	bristles(pen, 1.8, 0.72, rgb(255, 140, 48))
end

function Wardrobe.Brush.Longhand(pen)
	pen:rod("Fix", V(0, -1.8, 0), V(0, 2.7, 0), 0.12, rgb(120, 180, 236))
	for index = 0, 3 do
		pen:disc("Fix", V(0, -1.2 + index * 1.1, 0), 0.16, 0.2, rgb(40, 96, 190))
	end
	pen:ball("Fix", V(0, -1.9, 0), 0.2, GOLD)
	bristles(pen, 2.9, 0.84, GOLD)
end

function Wardrobe.Brush.Roller(pen)
	pen:rod("Fix", V(0, -0.8, 0), V(0, 0.9, 0), 0.19, rgb(74, 188, 98))
	pen:rod("Fix", V(0, 0.9, 0), V(0, 1.5, 0), 0.07, STEEL)
	pen:rod("Fix", V(0, 1.5, 0), V(1, 1.5, 0), 0.07, STEEL)
	pen:rod("Fix", V(1, 1.46, 0), V(1, 2.3, 0), 0.07, STEEL)
	pen:rod("Fix", V(1, 2.28, 0), V(0.8, 2.28, 0), 0.07, STEEL)
	pen:rod("Tip", V(-0.9, 2.28, 0), V(0.84, 2.28, 0), 0.46, SIX[1])
	for side = -1, 1, 2 do
		pen:rod("Fix", V(-0.04 + side * 0.9, 2.28, 0), V(-0.04 + side * 0.96, 2.28, 0), 0.3, STEEL)
	end
	pen:point("Tip", V(0, 2.6, 0))
end

function Wardrobe.Brush.Fountain(pen)
	pen:rod("Fix", V(0, -1, 0), V(0, 1.1, 0), 0.22, rgb(64, 62, 128))
	pen:disc("Fix", V(0, -1.05, 0), 0.25, 0.2, GOLD)
	pen:disc("Fix", V(0, 0.4, 0), 0.26, 0.16, GOLD)
	pen:disc("Tip", V(0, 0.76, 0), 0.24, 0.5, SIX[1])
	pen:disc("Fix", V(0, 1.16, 0), 0.25, 0.18, GOLD)
	pen:egg("Fix", V(0, 1.7, 0), V(0.56, 1.3, 0.2), GOLD)
	pen:egg("Fix", V(0, 2.2, 0), V(0.24, 0.8, 0.14), rgb(255, 232, 160))
	pen:ball("Tip", V(0, 2.64, 0), 0.16, SIX[1])
	pen:point("Tip", V(0, 2.7, 0))
end

function Wardrobe.Brush.Rainbow(pen)
	for index, color in SIX do
		pen:disc("Fix", V(0, -1 + index * 0.36, 0), 0.17, 0.37, color)
	end
	pen:ball("Shine", V(0, -0.94, 0), 0.24, GOLD)
	pen:hoop("Shine", V(0, 1.5, 0), 0.4, 0.1, 0.1, 10, GOLD)
	bristles(pen, 1.5, 0.94, GOLD)
	for index = 1, 3 do
		pen:ball("Shine", V(math.cos(index * 2.1) * 0.6, 2.2 + index * 0.16, math.sin(index * 2.1) * 0.6), 0.1, CREAM)
	end
end

--------------------------------------------------------------------------------
-- PARASOLS. The hand holds the lower end.
--------------------------------------------------------------------------------
local function parasol(pen, rows, options)
	options = options or {}
	pen:rod("Fix", V(0, -0.5, 0), V(0, 4.9, 0), 0.08, options.Stick or WOOD)
	pen:arc("Fix", CFrame.new(0.24, -0.5, 0), 0.24, 0.13, 0.13, 6, options.Stick or WOOD, math.pi, math.pi * 2)
	for index, row in rows do
		pen:disc("Fix", V(0, 4.1 + index * 0.24, 0), row[1], 0.26, row[2])
	end
	pen:ball("Fix", V(0, 4.3 + #rows * 0.24 + 0.1, 0), 0.16, options.Knob or GOLD)
	pen:point("Top", V(0, 4.6, 0))
end

local function scallops(pen, count, radius, size, colors)
	for index = 1, count do
		local angle = index / count * math.pi * 2
		pen:disc("Fix", V(math.cos(angle) * radius, 4.3, math.sin(angle) * radius), size, 0.18, colors[index % #colors + 1])
	end
end

function Wardrobe.Parasol.Paper(pen)
	scallops(pen, 10, 2.3, 0.66, { CREAM, rgb(238, 90, 86) })
	parasol(pen, { { 2.4, CREAM }, { 2.1, rgb(238, 90, 86) }, { 1.6, CREAM }, { 1.1, rgb(238, 90, 86) }, { 0.5, CREAM } })
end

function Wardrobe.Parasol.Daisy(pen)
	scallops(pen, 11, 1.95, 0.86, { CREAM })
	parasol(pen, { { 1.5, CREAM }, { 1.1, GOLD }, { 0.8, rgb(255, 226, 120) } }, { Stick = rgb(86, 160, 84) })
end

function Wardrobe.Parasol.Melon(pen)
	parasol(pen, { { 2.7, rgb(40, 130, 84) }, { 2.56, rgb(200, 240, 190) }, { 2.4, rgb(255, 96, 104) }, { 1.9, rgb(255, 116, 120) }, { 1.1, rgb(255, 140, 140) } }, { Stick = rgb(86, 160, 84), Knob = INK })
	for index = 1, 8 do
		local angle = index * 2.4
		local reach = 0.9 + (index % 3) * 0.55
		pen:egg("Ink", V(math.cos(angle) * reach, 4.98 - (index % 3) * 0.1 + (if index % 3 == 0 then 0.22 else 0), math.sin(angle) * reach), V(0.18, 0.1, 0.28))
	end
end

function Wardrobe.Parasol.Circus(pen)
	scallops(pen, 12, 2.3, 0.6, { GOLD, rgb(148, 98, 232) })
	parasol(pen, { { 2.4, rgb(148, 98, 232) }, { 2, GOLD }, { 1.6, rgb(148, 98, 232) }, { 1.2, GOLD }, { 0.8, rgb(148, 98, 232) }, { 0.4, GOLD } })
	pen:rod("Ink", V(0, 5.8, 0), V(0, 6.9, 0), 0.05)
	pen:triangle("Fix", CFrame.new(0.5, 6.6, 0) * A(0, 0, rad(-90)) * CFrame.new(0, -0.5, 0), 0.6, 1, 0.08, rgb(238, 90, 86))
end

function Wardrobe.Parasol.Moon(pen)
	parasol(pen, { { 2.6, rgb(48, 50, 112) }, { 2.2, rgb(68, 72, 150) }, { 1.7, rgb(96, 102, 190) }, { 1, rgb(134, 142, 226) } }, { Stick = STEEL, Knob = rgb(255, 236, 160) })
	for index = 1, 7 do
		local angle = index * 2.4
		pen:ball("Shine", V(math.cos(angle) * (0.9 + index % 3 * 0.6), 4.5 + (2 - index % 3) * 0.24, math.sin(angle) * (0.9 + index % 3 * 0.6)), 0.12, rgb(255, 240, 180))
	end
	for index = -2, 2 do
		pen:block("Shine", CFrame.new(0, 6, 0) * A(0, 0, math.pi + index * 0.5) * CFrame.new(0.42, 0, 0), V(0.3 - math.abs(index) * 0.1, 0.3, 0.16), rgb(255, 236, 160))
	end
end

function Wardrobe.Parasol.Prism(pen)
	local rows = {}
	for index, color in SIX do
		table.insert(rows, { 2.8 - index * 0.4, color })
	end
	parasol(pen, rows, { Stick = CREAM })
	scallops(pen, 12, 2.34, 0.5, SIX)
end

--------------------------------------------------------------------------------
-- HATS. The root is the top of the head, which is about 1.2 studs wide.
--------------------------------------------------------------------------------
function Wardrobe.Hat.Boat(pen)
	for side = -1, 1, 2 do
		pen:_part("Part", "Fix", CFrame.new(0, 0.28, side * 0.5) * A(rad(side * -20), 0, 0), V(1.9, 0.66, 0.1), if side < 0 then CREAM else rgb(236, 230, 222))
		pen:triangle("Fix", CFrame.new(side * 0.98, 0.02, 0) * A(0, 0, rad(side * -18)), 0.66, 0.76, 0.7, CREAM)
	end
	pen:triangle("Fix", CFrame.new(0, 0.36, 0), 1.5, 1.1, 0.24, rgb(236, 230, 222))
	pen:block("Fix", V(0, 0.28, -0.66), V(1, 0.1, 0.06), rgb(238, 90, 86))
end

function Wardrobe.Hat.Party(pen)
	for index = 0, 5 do
		pen:disc("Fix", V(0, 0.1 + index * 0.3, 0), 0.62 - index * 0.1, 0.31, SIX[index + 1])
	end
	pen:ball("Fix", V(0, 1.86, 0), 0.24, CREAM)
end

function Wardrobe.Hat.Beret(pen)
	local tilt = A(0, 0, rad(-12))
	pen:disc("Fix", tilt * CFrame.new(0, 0, 0), 0.66, 0.2, rgb(168, 40, 66))
	pen:egg("Fix", tilt * CFrame.new(0.14, 0.18, 0), V(1.86, 0.5, 1.76), rgb(226, 66, 84))
	pen:rod("Fix", V(0.16, 0.36, 0), V(0.2, 0.62, 0), 0.06, rgb(168, 40, 66))
end

function Wardrobe.Hat.Straw(pen)
	pen:disc("Fix", V(0, 0, 0), 1.42, 0.12, rgb(250, 220, 140))
	pen:disc("Fix", V(0, 0.28, 0), 0.72, 0.5, rgb(244, 206, 120))
	pen:disc("Fix", V(0, 0.14, 0), 0.76, 0.18, rgb(238, 76, 86))
	for index = 1, 4 do
		pen:ball("Fix", V(0.5 + math.cos(index * 1.57) * 0.14, 0.24, -0.58 + math.sin(index * 1.57) * 0.12), 0.15, rgb(255, 140, 160))
	end
	pen:ball("Fix", V(0.5, 0.3, -0.64), 0.1, GOLD)
end

function Wardrobe.Hat.Chef(pen)
	pen:disc("Fix", V(0, 0.16, 0), 0.64, 0.46, CREAM)
	for index = 1, 5 do
		local angle = index * math.pi * 2 / 5
		pen:ball("Fix", V(math.cos(angle) * 0.4, 0.66, math.sin(angle) * 0.4), 0.46, CREAM)
	end
	pen:ball("Fix", V(0, 0.88, 0), 0.46, CREAM)
end

function Wardrobe.Hat.Wreath(pen)
	pen:hoop("Fix", V(0, 0, 0), 0.68, 0.16, 0.18, 12, rgb(86, 160, 84))
	for index = 0, 8 do
		local angle = index * math.pi * 2 / 9
		local at = V(math.cos(angle) * 0.72, 0.1, math.sin(angle) * 0.72)
		pen:egg("Fix", at, V(0.5, 0.26, 0.5), SIX[index % 6 + 1])
		pen:ball("Fix", at + V(0, 0.12, 0), 0.1, if index % 6 == 2 then CREAM else GOLD)
	end
end

function Wardrobe.Hat.Bottle(pen)
	pen:disc("Fix", V(0, 0.04, 0), 0.98, 0.14, rgb(64, 78, 140))
	pen:disc("Fix", V(0, 0.5, 0), 0.68, 0.84, rgb(112, 132, 196))
	pen:disc("Fix", V(0, 1, 0), 0.44, 0.24, rgb(156, 178, 232))
	pen:disc("Fix", V(0, 1.2, 0), 0.5, 0.2, rgb(112, 132, 196))
	pen:disc("Ink", V(0, 1.29, 0), 0.36, 0.08)
	pen:block("Fix", V(0, 0.48, -0.62), V(0.7, 0.5, 0.16), CREAM)
	pen:ball("Fix", V(0, 0.44, -0.7), 0.12, rgb(238, 76, 86))
end

function Wardrobe.Hat.Crown(pen)
	pen:disc("Shine", V(0, 0.1, 0), 0.7, 0.26, GOLD)
	for index = 0, 5 do
		local angle = index * math.pi / 3
		local at = CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.2, -0.6)
		pen:disc("Fix", at * CFrame.new(0, 0.36, 0), 0.17, 0.72, SIX[index + 1])
		pen:disc("Fix", at * CFrame.new(0, 0.8, 0), 0.12, 0.18, rgb(246, 208, 158))
		pen:ball("Fix", at * CFrame.new(0, 0.94, 0), 0.08, SIX[index + 1])
	end
end

return Wardrobe
