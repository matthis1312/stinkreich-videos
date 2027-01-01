--!nonstrict
-- Flowers, trees and bushes, cut out of paper.
local roblox = require("@lune/roblox")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V = Color3.fromRGB, math.rad, Vector3.new

local Plants = {}

local STEM = rgb(86, 160, 84)
local LEAF = rgb(112, 192, 96)
local BARK = rgb(150, 104, 82)
local BARK_DARK = rgb(116, 78, 70)
local HEART = rgb(255, 214, 84)
local CREAM = rgb(255, 250, 238)
Plants.Meadow = rgb(140, 214, 104)

local SPROUTS = { rgb(255, 128, 150), rgb(255, 212, 84), rgb(132, 196, 255), rgb(196, 156, 255), rgb(255, 250, 240), rgb(255, 164, 92) }

-- Small flowers that come up around a thing once it is painted.
function Plants.sprouts(pen, rng, radius, count)
	pen:with({ Solid = false, Shadow = false }, function()
		local turn = rng:NextNumber() * math.pi * 2
		for index = 1, count do
			local angle = turn + index * 2.4
			local reach = radius * (0.55 + rng:NextNumber() * 0.4)
			local at = V(math.cos(angle) * reach, 0, math.sin(angle) * reach)
			local size = 0.42 + rng:NextNumber() * 0.3
			local color = SPROUTS[rng:NextInteger(1, #SPROUTS)]
			local tilt = CFrame.new(at + V(0, 0.55 + size, 0)) * CFrame.Angles(rad(rng:NextInteger(-24, 24)), 0, rad(rng:NextInteger(-24, 24)))
			pen:disc("Fix_Bloom", tilt, size, 0.16, color)
			pen:disc("Fix_Bloom", tilt, size * 0.42, 0.3, if color == SPROUTS[2] then CREAM else HEART)
			pen:rod("Fix_Bloom", at, at + V(0, 0.55 + size, 0), 0.08, STEM)
		end
	end)
end

-- A leaf lying in a direction, made of one flat egg and a pen line.
local function leaf(pen, role, from, to, width, color)
	local middle = (from + to) / 2
	pen:egg(role, CFrame.lookAt(middle, to), V(width, 0.16, (to - from).Magnitude), color)
end
Plants.leaf = leaf

-- A stem that leans into a curve; returns where it ends and the direction it points to.
local function stem(pen, height, lean, radius, color)
	local a, b, c = V(0, 0, 0), V(lean * 0.35, height * 0.55, 0), V(lean, height, 0)
	pen:rod("Fix", a, b, radius, color or STEM)
	pen:rod("Fix", b, c, radius * 0.9, color or STEM)
	return c
end

function Plants.daisy(pen, rng, height)
	local lean = rng:NextNumber(-0.5, 0.5)
	pen:with({ Solid = true }, function()
		stem(pen, height, lean, 0.24)
	end)
	leaf(pen, "Fix", V(0, height * 0.2, 0), V(1.7, height * 0.42, -0.3), 0.9, LEAF)
	leaf(pen, "Fix", V(0, height * 0.3, 0), V(-1.6, height * 0.5, 0.2), 0.85, LEAF)
	local head = CFrame.new(lean, height + 0.1, -0.42) * CFrame.Angles(rad(14), 0, 0)
	local size = 1.1 + height * 0.11
	for index = 1, 8 do
		local angle = index * math.pi / 4
		pen:wheel(if index % 2 == 0 then "Main" else "Light", head * CFrame.new(math.cos(angle) * size, math.sin(angle) * size, if index % 2 == 0 then 0 else 0.12), size * 0.52, 0.28)
	end
	pen:wheel("Deep", head * CFrame.new(0, 0, -0.06), size * 0.78, 0.4)
	pen:wheel("Fix", head * CFrame.new(0, 0, -0.16), size * 0.5, 0.5, HEART)
end

function Plants.tulip(pen, rng, height)
	local lean = rng:NextNumber(-0.4, 0.4)
	pen:with({ Solid = true }, function()
		stem(pen, height, lean, 0.26)
	end)
	leaf(pen, "Fix", V(0, 0.2, 0), V(1.5, height * 0.62, 0.3), 1.1, LEAF)
	leaf(pen, "Fix", V(0, 0.2, 0), V(-1.3, height * 0.55, -0.4), 1, LEAF)
	local size = 1 + height * 0.09
	local base = CFrame.new(lean, height + size * 0.55, 0)
	-- Two flat cut-outs pushed into each other, like a pop-up card
	for index = 0, 1 do
		local plate = base * CFrame.Angles(0, index * math.pi / 2 + 0.3, 0)
		local role = if index == 0 then "Main" else "Deep"
		pen:wheel(role, plate, size, 0.34)
		pen:triangle(role, plate * CFrame.new(-size * 0.62, size * 0.05, 0), size * 0.76, size * 1.5, 0.34)
		pen:triangle(role, plate * CFrame.new(size * 0.62, size * 0.05, 0), size * 0.76, size * 1.5, 0.34)
	end
	pen:egg("Light", base * CFrame.new(0, size * 0.5, 0), V(size * 1.0, size * 1.9, size * 1.0))
end

function Plants.poppy(pen, rng, height)
	local lean = rng:NextNumber(-0.9, 0.9)
	pen:with({ Solid = true }, function()
		stem(pen, height, lean, 0.2)
	end)
	local size = 1.35 + height * 0.14
	local head = CFrame.new(lean, height + 0.1, 0) * CFrame.Angles(rad(-16), 0, rad(-lean * 8))
	for index = 1, 4 do
		local angle = index * math.pi / 2 + 0.4
		pen:disc(if index % 2 == 0 then "Main" else "Light", head * CFrame.new(math.cos(angle) * size * 0.5, 0.12 * (index % 2), math.sin(angle) * size * 0.5) * CFrame.Angles(math.sin(angle) * 0.24, 0, -math.cos(angle) * 0.24), size * 0.78, 0.18)
	end
	pen:disc("Deep", head * CFrame.new(0, 0.3, 0), size * 0.46, 0.34)
	pen:ball("Ink", head * CFrame.new(0, 0.55, 0), size * 0.2)
	-- A second one that has not opened yet
	local bud = V(-lean * 0.7 - 0.9, height * 0.66, 0.4)
	pen:rod("Fix", V(0, height * 0.3, 0), bud, 0.12, STEM)
	pen:egg("Main", bud + V(0, 0.3, 0), V(0.8, 1.1, 0.8))
end

-- A bell that hangs from a bent stem.
function Plants.bell(pen, rng, height)
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local points = { V(0, 0, 0), V(-side * 0.5, height * 0.5, 0), V(-side * 0.1, height * 0.9, 0), V(side * 1.1, height * 1.04, 0), V(side * 2.1, height * 0.94, 0) }
	pen:with({ Solid = true }, function()
		for index = 1, #points - 1 do
			pen:rod("Fix", points[index], points[index + 1], 0.24 - index * 0.02, STEM)
		end
	end)
	leaf(pen, "Fix", V(0, 0.2, 0), V(-side * 2, height * 0.4, 0.3), 1, LEAF)
	leaf(pen, "Fix", V(0, 0.2, 0), V(side * 1.5, height * 0.32, -0.4), 0.9, LEAF)
	local top = points[5]
	local size = 0.8 + height * 0.085
	local rows = { { 0.45, "Deep" }, { 0.78, "Main" }, { 0.95, "Main" }, { 1.06, "Light" }, { 1.34, "Main" } }
	for index, row in rows do
		pen:disc(row[2], top - V(0, (index - 0.3) * size * 0.42, 0), size * row[1], size * 0.43)
	end
	pen:ball("Fix", top - V(0, size * 2.3, 0), size * 0.34, HEART)
end

-- A flat spiral sweet on a stick: rings in rings.
function Plants.ringflower(pen, rng, height)
	local lean = rng:NextNumber(-0.3, 0.3)
	pen:with({ Solid = true }, function()
		stem(pen, height, lean, 0.22)
	end)
	leaf(pen, "Fix", V(0, height * 0.25, 0), V(1.5, height * 0.5, 0), 0.9, LEAF)
	local size = 1.2 + height * 0.12
	local head = CFrame.new(lean, height + size * 0.6, 0) * CFrame.Angles(rad(-8), rad(rng:NextInteger(-20, 20)), 0)
	for index, row in { { 1, "Deep" }, { 0.8, "Main" }, { 0.56, "Pale" }, { 0.34, "Main" }, { 0.16, "Fix" } } do
		pen:wheel(row[2], head, size * row[1], 0.24 + index * 0.1, HEART)
	end
end

--------------------------------------------------------------------------------
-- TREES
--------------------------------------------------------------------------------
-- Rings in rings, as on a famous study of colours: the tree of Tintania.
local function rings(pen, frame, radius, order)
	for index, role in order do
		pen:wheel(role, frame, radius * (1 - (index - 1) * 0.24), 0.9 + index * 0.16)
	end
end

function Plants.circletree(pen, rng, size)
	local height = 5.2 * size
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, -0.2, 0), V(0.25 * size, height * 0.62, 0), 0.62 * size, BARK)
		pen:rod("Fix", V(0.25 * size, height * 0.58, 0), V(0, height * 1.3, 0), 0.46 * size, BARK)
	end)
	pen:rod("Fix", V(0.2 * size, height * 0.6, 0), V(2.1 * size, height * 1.02, -0.3 * size), 0.28 * size, BARK_DARK)
	pen:rod("Fix", V(0.1 * size, height * 0.72, 0), V(-2 * size, height * 1.16, 0.3 * size), 0.26 * size, BARK_DARK)
	rings(pen, CFrame.new(0, height * 1.55, 0) * CFrame.Angles(0, rad(8), 0), 2.9 * size, { "Main", "Light", "Deep", "Pale" })
	rings(pen, CFrame.new(2.5 * size, height * 1.16, -0.75 * size) * CFrame.Angles(0, rad(-16), 0), 1.95 * size, { "Deep", "Main", "Pale", "Main" })
	rings(pen, CFrame.new(-2.5 * size, height * 1.26, 0.7 * size) * CFrame.Angles(0, rad(20), 0), 1.75 * size, { "Light", "Deep", "Main", "Pale" })
end

-- A cone of stacked sheets.
function Plants.stacktree(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, -0.2, 0), V(0, 2.4 * size, 0), 0.55 * size, BARK)
	end)
	local roles = { "Deep", "Main", "Light" }
	local y = 2.1 * size
	for index = 1, 7 do
		local radius = (3.1 - index * 0.4) * size
		local thick = (if index % 2 == 0 then 0.55 else 0.85) * size
		y += thick / 2
		pen:disc(roles[(index - 1) % 3 + 1], V(math.sin(index * 2.1) * 0.16 * size, y, math.cos(index * 2.1) * 0.16 * size), radius, thick)
		y += thick / 2 + 0.16 * size
	end
	pen:ball("Fix", V(0, y + 0.3 * size, 0), 0.42 * size, HEART)
end

-- Two triangles pushed into each other.
function Plants.foldtree(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, -0.2, 0), V(0, 2.2 * size, 0), 0.5 * size, BARK)
	end)
	for index = 0, 1 do
		local plate = CFrame.Angles(0, index * math.pi / 2, 0)
		local role = if index == 0 then "Main" else "Deep"
		pen:triangle(role, plate * CFrame.new(0, 1.7 * size, 0), 5 * size, 4.6 * size, 0.42 * size)
		pen:triangle(if index == 0 then "Light" else "Main", plate * CFrame.new(0, 4.4 * size, 0), 3.9 * size, 4.2 * size, 0.42 * size)
	end
end

-- Scenery of a paper theatre: half discs in rows, the brightest in front.
function Plants.bush(pen, rng, size)
	local rows = {
		{ 0, 2.1, 0.7, "Deep" },
		{ -1.7, 1.5, 0.15, "Main" },
		{ 1.6, 1.35, 0.05, "Main" },
		{ 0.35, 1.25, -0.55, "Light" },
		{ -1, 0.85, -0.95, "Pale" },
	}
	for _, row in rows do
		pen:wheel(row[4], V(row[1] * size, 0.1, row[3] * size), row[2] * size, 1 * size)
	end
	pen:body(V(0, 0.9 * size, 0), V(1.8 * size, 4 * size, 4 * size), true)
end

--[[
	Scenery that belongs to the ground. It has no hue of its own (role Fix) and takes its
	colour together with the district.
]]
function Plants.hedge(pen, rng, size, greens)
	local rows = { { 0, 1.9, 0.5, 1 }, { -1.5, 1.35, 0, 2 }, { 1.45, 1.2, -0.1, 2 }, { 0.3, 1, -0.6, 3 } }
	for _, row in rows do
		pen:wheel("Fix", V(row[1] * size, 0, row[3] * size), row[2] * size, 0.9 * size, greens[row[4]])
	end
	pen:body(V(0, 0.8 * size, 0), V(1.6 * size, 3.6 * size, 3.6 * size), true)
end

-- A fan of grass, three sheets cut to a point.
function Plants.grass(pen, rng, size, greens)
	pen.Shadow = false
	for index = -1, 1 do
		local tall = (2.6 - math.abs(index) * 0.7) * size
		local side = if index > 0 then 1 else -1
		pen:wedge("Fix", CFrame.new(index * 0.7 * size, tall / 2 - 0.1, math.abs(index) * 0.24) * CFrame.Angles(0, index * 0.5, rad(-index * 16)) * CFrame.Angles(0, side * math.pi / 2, 0), V(0.14, tall, 0.85 * size), greens[index + 2])
	end
end

-- A handful of small flowers, flat like stickers.
function Plants.stickers(pen, rng, size, colors)
	pen.Shadow = false
	for index = 1, 4 do
		local angle = index * 1.7 + rng:NextNumber()
		local at = V(math.cos(angle) * index * 0.55 * size, 0, math.sin(angle) * index * 0.5 * size)
		local color = colors[rng:NextInteger(1, #colors)]
		local tall = rng:NextNumber(0.5, 1.1) * size
		local tilt = CFrame.new(at + V(0, tall, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4))
		pen:disc("Fix", tilt, 0.5 * size, 0.12, color)
		pen:disc("Fix", tilt, 0.2 * size, 0.24, HEART)
	end
end

-- Crumpled paper.
function Plants.stone(pen, rng, size, color)
	color = color or rgb(226, 220, 226)
	local turn = CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0)
	pen:with({ Solid = true }, function()
		pen:block("Fix", CFrame.new(0, 0.7 * size, 0) * turn, V(2, 1.7, 1.8) * size, color)
	end)
	pen:wedge("Fix", CFrame.new(0.5 * size, 0.6 * size, 0.3 * size) * CFrame.Angles(0.4, rng:NextNumber(0, 6), 0.9), V(1.8, 1.4, 1.6) * size, color:Lerp(Color3.new(1, 1, 1), 0.3))
	pen:wedge("Fix", CFrame.new(-0.5 * size, 0.5 * size, -0.4 * size) * CFrame.Angles(0.9, rng:NextNumber(0, 6), 0.3), V(1.6, 1.2, 1.5) * size, color:Lerp(Color3.new(0, 0, 0), 0.08))
end

-- Blades of grass, always the colour of the pen: a doodle on the margin.
function Plants.tuft(pen, rng, size)
	for index = -1, 1 do
		local tilt = index * 20 + rng:NextInteger(-6, 6)
		pen:wedge("Ink", CFrame.new(index * 0.28 * size, 0.55 * size, 0) * CFrame.Angles(0, 0, rad(-tilt)) * CFrame.Angles(0, math.pi / 2 * (if index < 0 then 1 else -1), 0), V(0.1, (1.3 - math.abs(index) * 0.35) * size, 0.3 * size))
	end
end

-- A snail, a toadstool and a log are in Creatures and Toys.
Plants.Flowers = { "daisy", "tulip", "poppy", "bell", "ringflower" }

return Plants
