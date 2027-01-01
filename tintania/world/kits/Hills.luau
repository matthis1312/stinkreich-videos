--!nonstrict
-- Ember Hills: clay houses with painted patterns, balloons, kites, quilts, folded trees.
local roblox = require("@lune/roblox")
local Houses = require("./Houses")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Hills = {}

local CREAM = rgb(255, 249, 234)
local CLAY = rgb(240, 198, 158)
local WOOD = rgb(190, 132, 92)
local WOOD_DARK = rgb(136, 90, 72)
local BASKET = rgb(222, 168, 106)
local GOLD = rgb(255, 204, 92)

-- A row of triangles along a wall, `at` is the middle of its foot.
local function zigzag(pen, at, width, height, count, a, b)
	local step = width / count
	for index = 1, count do
		pen:triangle(if index % 2 == 0 then a else b, at * CFrame.new(-width / 2 + (index - 0.5) * step, 0, 0), step, height, 0.24)
	end
end

-- Boxes of clay on top of each other, each with its own pattern, and a dome.
function Hills.clayhouse(pen, rng)
	pen:with({ Solid = true }, function()
		pen:block("Pale", V(0, 4, 0), V(13, 8, 11))
		pen:block("Pale", V(-2.2, 11.2, 0.8), V(8.4, 6.4, 8.6))
		pen:block("Main", V(0, 8.2, 0), V(13.8, 0.8, 11.8))
		pen:block("Main", V(-2.2, 14.7, 0.8), V(9.2, 0.8, 9.4))
		pen:block("Deep", V(0, 0.5, 0), V(13.6, 1, 11.6))
	end)
	-- The dome: a ball sunk into the roof
	pen:with({ Solid = true }, function()
		pen:ball("Light", V(-2.2, 14.8, 0.8), 3.7)
	end)
	pen:rod("Deep", V(-2.2, 18, 0.8), V(-2.2, 20, 0.8), 0.24)
	pen:ball("Fix", V(-2.2, 20.3, 0.8), 0.6, GOLD)
	zigzag(pen, CFrame.new(0, 6, -5.54), 12.6, 1.7, 9, "Main", "Deep")
	zigzag(pen, CFrame.new(-2.2, 12.9, -3.54), 8, 1.3, 7, "Deep", "Light")
	Houses.door(pen, CFrame.new(2.4, 1, -5.5), 3, 3.2)
	Houses.window(pen, CFrame.new(-3, 3.4, -5.5), 2.2, 2.2)
	Houses.porthole(pen, CFrame.new(-2.2, 10.7, -3.5), 1.1)
	Houses.window(pen, CFrame.new(6.5, 3.6, 1) * A(0, rad(-90), 0), 2.2, 2.2)
	Houses.window(pen, CFrame.new(-6.5, 3.6, 0) * A(0, rad(90), 0), 2.2, 2.2)
	-- A ladder to the terrace, and pots on it
	for _, x in { 5.2, 6.6 } do
		pen:rod("Fix", V(x, 0, 6.6), V(x, 10, 5.4), 0.14, WOOD)
	end
	for index = 1, 7 do
		pen:rod("Fix", V(5.2, index * 1.3, 6.6 - index * 0.15), V(6.6, index * 1.3, 6.6 - index * 0.15), 0.1, WOOD)
	end
	for index, x in { 3.6, 5.3 } do
		pen:disc("Fix", V(x, 9.2, -3.9), 0.7, 1.3, rgb(214, 112, 84))
		pen:ball("Main", V(x, 10.5, -3.9), 0.8 + index * 0.08)
	end
end

-- A balloon made of stacked sheets. `line` is how far it floats above its anchor.
function Hills.balloon(pen, rng, size, line)
	size, line = size or 1, line or 12
	local group = pen:group("Bob", V(0, line, 0), { Height = 1.6, Speed = 0.55 })
	group.Hue = pen.Hue
	local y = 5.2 * size
	local rows = { 1.3, 2.9, 4.2, 5.2, 5.8, 5.9, 5.5, 4.6, 3, 1.2 }
	local roles = { "Deep", "Main", "Light", "Main", "Pale", "Main", "Light", "Main", "Deep", "Main" }
	for index, radius in rows do
		group:disc(roles[index], V(0, y, 0), radius * size, 1.36 * size)
		y += 1.34 * size
	end
	group:with({ Solid = true }, function()
		group:block("Fix", V(0, 0, 0), V(3, 2.2, 3) * size, BASKET)
	end)
	group:block("Fix", V(0, 1.15, 0) * size, V(3.5, 0.5, 3.5) * size, WOOD_DARK)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1.4, 1.4 } do
			group:rod("Ink", V(x, 1.3, z) * size, V(x * 0.9, 4.8, z * 0.9) * size, 0.08)
		end
	end
	for index = 1, 4 do
		group:disc("Main", V(math.cos(index * 1.57 + 0.78) * 2.05, 0.1, math.sin(index * 1.57 + 0.78) * 2.05) * size, 0.34 * size, 1 * size)
	end
	if line > 3 then
		pen:rod("Ink", V(0, 0.6, 0), V(0, line - 1, 0), 0.08)
		pen:disc("Deep", V(0, 0.4, 0), 1.1, 0.8)
	end
end

-- A kite on a long string.
function Hills.kite(pen, rng, height)
	height = height or 16
	pen:disc("Deep", V(0, 0.5, 0), 0.9, 1)
	local top = V(5, height, 2)
	pen:rod("Ink", V(0, 1, 0), top, 0.05)
	local group = pen:group("Flutter", CFrame.new(top) * A(rad(18), 0, 0), { Speed = 1.1 })
	group.Hue = pen.Hue
	for side = -1, 1, 2 do
		group:wedge(if side < 0 then "Main" else "Light", CFrame.new(side * 1.05, 1.1, 0) * A(0, side * -math.pi / 2, 0), V(0.16, 2.2, 2.1))
		group:wedge(if side < 0 then "Light" else "Main", CFrame.new(side * 1.05, -1.7, 0) * A(0, side * -math.pi / 2, 0) * A(0, 0, math.pi), V(0.16, 3.4, 2.1))
	end
	group:strip("Deep", V(0, 2.3, -0.1), V(0, -3.5, -0.1), 0.18, 0.18)
	group:strip("Deep", V(-2.1, 0, -0.1), V(2.1, 0, -0.1), 0.18, 0.18)
	local last = V(0, -3.4, 0)
	for index = 1, 5 do
		local point = V(math.sin(index * 1.4) * 0.7, -3.4 - index * 1.1, 0.3 * index)
		group:rod("Ink", last, point, 0.05)
		group:block(if index % 2 == 0 then "Main" else "Pale", CFrame.new(point) * A(0, 0, index * 0.7), V(1, 0.4, 0.14))
		last = point
	end
end

-- A quilt spread over the slope: nine squares, each sewn from two colours.
function Hills.quilt(pen, rng, size)
	size = size or 4
	local sets = {
		{ rgb(238, 88, 92), rgb(255, 226, 190) }, { rgb(255, 178, 66), rgb(255, 240, 200) }, { rgb(98, 176, 214), rgb(228, 244, 255) },
		{ rgb(126, 196, 108), rgb(240, 250, 214) }, { rgb(244, 136, 70), rgb(255, 232, 206) }, { rgb(160, 116, 226), rgb(240, 230, 255) },
		{ rgb(255, 204, 72), rgb(238, 88, 92) }, { rgb(70, 160, 168), rgb(255, 226, 190) }, { rgb(226, 88, 138), rgb(255, 236, 226) },
	}
	for row = 0, 2 do
		for column = 0, 2 do
			local set = sets[row * 3 + column + 1]
			local at = V((column - 1) * size, 0.2, (row - 1) * size)
			pen:block("Fix", at, V(size - 0.16, 0.3, size - 0.16), set[1])
			local kind = (row + column * 2) % 3
			if kind == 0 then
				pen:block("Fix", CFrame.new(at + V(0, 0.18, 0)) * A(0, rad(45), 0), V(size * 0.6, 0.08, size * 0.6), set[2])
			elseif kind == 1 then
				pen:disc("Fix", at + V(0, 0.18, 0), size * 0.36, 0.08, set[2])
				pen:disc("Fix", at + V(0, 0.22, 0), size * 0.18, 0.08, set[1])
			else
				for side = -1, 1, 2 do
					pen:block("Fix", at + V(side * size * 0.24, 0.18, 0), V(size * 0.16, 0.08, size * 0.8), set[2])
				end
			end
		end
	end
	for index = -1, 2 do
		pen:block("Ink", V((index - 0.5) * size, 0.36, 0), V(0.1, 0.06, size * 3))
		pen:block("Ink", V(0, 0.36, (index - 0.5) * size), V(size * 3, 0.06, 0.1))
	end
	-- The needle is still in it
	pen:rod("Fix", V(size * 1.2, 0.3, size * 1.1), V(size * 1.5, 5.4, size * 1.4), 0.15, rgb(206, 214, 228))
	pen:arc("Ink", CFrame.new(size * 1.28, 2, size * 0.5) * A(0, rad(90), 0), 2, 0.1, 0.1, 9, nil, 0, math.pi)
end

-- A pumpkin made of folded slices.
function Hills.pumpkin(pen, rng, size)
	for index = 1, 7 do
		local angle = index * math.pi * 2 / 7
		pen:egg(if index % 2 == 0 then "Main" else "Light", CFrame.new(math.cos(angle) * 0.9 * size, 1.15 * size, math.sin(angle) * 0.9 * size) * A(0, -angle, 0), V(1.7, 2.3, 1.5) * size)
	end
	pen:egg("Deep", V(0, 1.15 * size, 0), V(1.8, 2.1, 1.8) * size)
	pen:rod("Fix", V(0, 2.1 * size, 0), V(0.25 * size, 3 * size, 0), 0.2 * size, rgb(104, 152, 80))
	pen:egg("Fix", CFrame.new(0.9 * size, 2.6 * size, 0) * A(0, 0, rad(-20)), V(1.5, 0.14, 1) * size, rgb(124, 184, 92))
	pen:body(V(0, 1.1 * size, 0), V(2.1 * size, 3.2 * size, 3.2 * size), true)
end

-- A sheaf of straw tied with a ribbon.
function Hills.sheaf(pen, rng, size)
	for index = 1, 9 do
		local angle = index * math.pi * 2 / 9
		local out = V(math.cos(angle), 0, math.sin(angle))
		pen:rod(if index % 2 == 0 then "Light" else "Main", out * 1.2 * size, out * 0.5 * size + V(0, 2.3 * size, 0), 0.34 * size)
		pen:rod(if index % 2 == 0 then "Main" else "Light", out * 0.5 * size + V(0, 2.2 * size, 0), out * 1.3 * size + V(0, 4.3 * size, 0), 0.26 * size)
	end
	pen:disc("Deep", V(0, 2.25 * size, 0), 0.95 * size, 0.5 * size)
	pen:egg("Deep", CFrame.new(0.5 * size, 2.3 * size, -0.95 * size) * A(0, 0, rad(28)), V(1.1, 0.5, 0.24) * size)
	pen:egg("Deep", CFrame.new(-0.5 * size, 2.3 * size, -0.95 * size) * A(0, 0, rad(-28)), V(1.1, 0.5, 0.24) * size)
	pen:body(V(0, 2 * size, 0), V(4 * size, 2 * size, 2 * size), true)
end

-- A striped tent.
function Hills.tent(pen, rng)
	local count = 10
	for index = 0, count - 1 do
		local angle = index / count * math.pi * 2
		local turn = A(0, angle, 0)
		pen:block(if index % 2 == 0 then "Main" else "Pale", turn * CFrame.new(0, 2.6, -5.2), V(3.44, 5.2, 0.3))
		pen:block(if index % 2 == 0 then "Main" else "Pale", turn * CFrame.new(0, 7.1, -3) * A(rad(50), 0, 0), V(2.5, 6.2, 0.3))
		pen:wheel(if index % 2 == 0 then "Deep" else "Main", turn * CFrame.new(0, 5.0, -5.3), 0.95, 0.24)
	end
	pen:disc("Deep", V(0, 9.3, 0), 1.5, 0.6)
	pen:rod("Ink", V(0, 9, 0), V(0, 13, 0), 0.14)
	pen:triangle("Light", CFrame.new(1.2, 12, 0) * A(0, 0, rad(-90)) * CFrame.new(0, -1.1, 0), 1.6, 2.4, 0.16)
	pen:block("Ink", V(0, 2.2, -5.4), V(2.4, 4.4, 0.24))
	pen:triangle("Ink", CFrame.new(0, 4.3, -5.4), 2.4, 1.4, 0.24)
	pen:body(V(0, 3, 0), V(6, 10.4, 10.4), true)
end

-- A cactus with a flower, in a pot.
function Hills.cactus(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.9 * size, 0), 1.5 * size, 1.8 * size, rgb(222, 120, 88))
		pen:disc("Fix", V(0, 1.8 * size, 0), 1.75 * size, 0.5 * size, rgb(240, 150, 112))
		pen:disc("Main", V(0, 4.3 * size, 0), 1 * size, 5 * size)
	end)
	pen:ball("Main", V(0, 6.8 * size, 0), 1 * size)
	for side = -1, 1, 2 do
		local y = (if side < 0 then 4 else 5) * size
		pen:rod("Main", V(0, y, 0), V(side * 1.9 * size, y, 0), 0.5 * size)
		pen:ball("Main", V(side * 1.9 * size, y, 0), 0.5 * size)
		pen:rod("Main", V(side * 1.9 * size, y, 0), V(side * 1.9 * size, y + 1.5 * size, 0), 0.5 * size)
		pen:ball("Light", V(side * 1.9 * size, y + 1.5 * size, 0), 0.5 * size)
	end
	for index = 0, 5 do
		pen:block("Light", A(0, index * math.pi / 3, 0) * CFrame.new(0, 4.4 * size, -0.96 * size), V(0.2 * size, 4.6 * size, 0.2 * size))
	end
	for index = 1, 5 do
		local angle = index * math.pi * 2 / 5
		pen:disc("Fix", CFrame.new(math.cos(angle) * 0.45 * size, 7.85 * size, math.sin(angle) * 0.45 * size), 0.42 * size, 0.18 * size, rgb(255, 128, 162))
	end
	pen:ball("Fix", V(0, 7.95 * size, 0), 0.3 * size, GOLD)
end

-- Landmark of the hills: a balloon as big as a house, waiting for warm air.
function Hills.grandballoon(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.8, 0), 13, 1.6, CLAY)
		pen:disc("Fix", V(0, 2, 0), 11, 1, rgb(250, 218, 184))
	end)
	for index = 0, 15 do
		pen:triangle(if index % 2 == 0 then "Deep" else "Light", A(0, index * math.pi / 8, 0) * CFrame.new(0, 0.1, -12.9), 4.8, 1.4, 0.3)
	end
	local group = pen:group("Bob", V(0, 7, 0), { Height = 2.4, Speed = 0.4 })
	group.Hue = pen.Hue
	local y = 15
	local rows = { 3.2, 6.4, 9.4, 12, 14, 15.4, 16.2, 16.4, 16, 15, 13.2, 10.6, 7, 3 }
	local roles = { "Deep", "Main", "Main", "Fix", "Main", "Main", "Light", "Pale", "Light", "Main", "Main", "Fix", "Main", "Deep" }
	for index, radius in rows do
		group:disc(roles[index], V(0, y, 0), radius, 2.72, GOLD)
		y += 2.7
	end
	-- Suns around its belly
	for index = 0, 5 do
		local turn = A(0, index * math.pi / 3, 0)
		group:wheel("Fix", turn * CFrame.new(0, 33.9, -16.1), 2.5, 0.8, GOLD)
		group:wheel("Main", turn * CFrame.new(0, 33.9, -16.1), 1.6, 1.1)
	end
	group:with({ Solid = true }, function()
		group:block("Fix", V(0, -2.6, 0), V(9, 0.8, 9), WOOD)
		for side = -1, 1, 2 do
			group:block("Fix", V(side * 4.4, -0.6, 0), V(0.7, 4, 9), BASKET)
			group:block("Fix", V(0, -0.6, side * 4.4), V(if side < 0 then 0.1 else 9, 4, 0.7), BASKET)
		end
		for side = -1, 1, 2 do
			group:block("Fix", V(side * 3.3, -0.6, -4.4), V(2.6, 4, 0.7), BASKET)
		end
	end)
	for side = -1, 1, 2 do
		group:block("Deep", V(side * 4.4, 1.6, 0), V(1, 0.6, 9.8))
		group:block("Fix", V(side * 4.8, -0.6, 0), V(0.16, 1.6, 8.6), CREAM)
		for _, z in { -4.2, 4.2 } do
			group:rod("Ink", V(side * 4.3, 1.6, z), V(side * 2.4, 14, z * 0.56), 0.14)
		end
	end
	group:disc("Fix", V(0, 9.6, 0), 1.5, 1.6, rgb(206, 212, 226))
	group:egg("Glow_Bloom", V(0, 12, 0), V(1.9, 4, 1.9))
	group:point("Fire", V(0, 11, 0))
	for index = 0, 3 do
		local turn = A(0, index * math.pi / 2 + 0.78, 0)
		local from = (turn * CFrame.new(0, 2.5, -10.6)).Position
		pen:rod("Ink", from, (turn * CFrame.new(0, 5, -6.3)).Position, 0.12)
		pen:disc("Fix", from, 0.7, 1.2, WOOD_DARK)
	end
end

return Hills
