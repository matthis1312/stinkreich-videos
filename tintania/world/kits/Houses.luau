--!nonstrict
--[[
	Inkwell Village: crooked houses in the tones of a single colour, towers that are giant
	pencils, lamps, stalls and the great inkwell. Buildings face the front (−Z).
]]
local roblox = require("@lune/roblox")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Houses = {}

local WOOD = rgb(196, 142, 98)
local WOOD_DARK = rgb(140, 96, 76)
local WINDOW = rgb(255, 226, 140)
local CREAM = rgb(255, 249, 234)
local STONE = rgb(206, 198, 204)
local GOLD = rgb(255, 204, 92)
local PENCIL_WOOD = rgb(246, 208, 158)
Houses.Wood, Houses.WoodDark, Houses.Cream, Houses.Stone, Houses.Gold = WOOD, WOOD_DARK, CREAM, STONE, GOLD

-- A pen line along an edge.
local function line(pen, a, b, width)
	pen:strip("Ink", a, b, width or 0.22, width or 0.22)
end

--------------------------------------------------------------------------------
-- DETAILS
--------------------------------------------------------------------------------
-- A window with a cross and a sill. `at` lies on the wall, facing its front.
function Houses.window(pen, at, width, height, shutters)
	pen:block("Ink", at * CFrame.new(0, 0, -0.04), V(width + 0.5, height + 0.5, 0.2))
	pen:block("Shine", at * CFrame.new(0, 0, -0.1), V(width, height, 0.24), WINDOW)
	pen:block("Pale", at * CFrame.new(0, 0, -0.18), V(0.18, height, 0.22))
	pen:block("Pale", at * CFrame.new(0, height * 0.08, -0.18), V(width, 0.18, 0.22))
	pen:block("Deep", at * CFrame.new(0, -height / 2 - 0.3, -0.35), V(width + 1, 0.3, 0.9))
	if shutters then
		for side = -1, 1, 2 do
			pen:block("Light", at * CFrame.new(side * (width / 2 + 0.72), 0, -0.14) * A(0, rad(side * 14), 0), V(0.9, height + 0.3, 0.2))
		end
	end
end

-- A round window.
function Houses.porthole(pen, at, radius)
	pen:wheel("Ink", at * CFrame.new(0, 0, -0.03), radius + 0.28, 0.2)
	pen:wheel("Shine", at * CFrame.new(0, 0, -0.1), radius, 0.24, WINDOW)
	pen:block("Pale", at * CFrame.new(0, 0, -0.18), V(0.16, radius * 2, 0.2))
	pen:block("Pale", at * CFrame.new(0, 0, -0.18), V(radius * 2, 0.16, 0.2))
end

-- An arched door with two steps.
function Houses.door(pen, at, width, height)
	pen:block("Ink", at * CFrame.new(0, height / 2, -0.04), V(width + 0.7, height, 0.2))
	pen:wheel("Ink", at * CFrame.new(0, height, -0.04), width / 2 + 0.35, 0.2)
	pen:block("Deep", at * CFrame.new(0, height / 2, -0.12), V(width, height, 0.26))
	pen:wheel("Deep", at * CFrame.new(0, height, -0.12), width / 2, 0.26)
	pen:wheel("Shine", at * CFrame.new(0, height + 0.1, -0.2), width * 0.24, 0.2, WINDOW)
	pen:ball("Fix", at * CFrame.new(width * 0.32, height * 0.48, -0.34), 0.2, GOLD)
	pen:with({ Solid = true }, function()
		pen:block("Fix", at * CFrame.new(0, 0.3, -0.9), V(width + 1.6, 0.6, 1.8), STONE)
	end)
end

-- Rows of paper tiles on both sides of a gable. The ridge runs along Z.
local function tiles(pen, at, width, height, length, rows)
	local slope = math.atan2(height, width / 2)
	local long = math.sqrt(height ^ 2 + (width / 2) ^ 2)
	local row = long / rows
	for side = -1, 1, 2 do
		for index = 1, rows do
			local along = (index - 0.5) * row
			local x, y = side * (width / 2 - along * math.cos(slope)), along * math.sin(slope)
			pen:block(
				if index % 2 == 0 then "Light" else "Main",
				at * CFrame.new(x, y, 0) * A(0, 0, -side * slope) * CFrame.new(0, 0.34 - index * 0.02, 0) * A(0, 0, side * rad(4)),
				V(row + 0.5, 0.4, length)
			)
		end
	end
	pen:block("Deep", at * CFrame.new(0, height + 0.34, 0), V(0.9, 0.7, length + 0.5))
end

local function chimney(pen, at, height)
	pen:with({ Solid = true }, function()
		pen:block("Fix", at * CFrame.new(0, height / 2, 0), V(1.7, height, 1.7), rgb(224, 128, 108))
	end)
	pen:block("Deep", at * CFrame.new(0, height, 0), V(2.2, 0.5, 2.2))
	pen:point("Smoke", at * CFrame.new(0, height + 0.5, 0))
end

--------------------------------------------------------------------------------
-- HOUSES
--------------------------------------------------------------------------------
-- Narrow and tall, its upper floor leans over the street.
function Houses.tallhouse(pen, rng)
	local lean = A(0, 0, rad(rng:NextNumber(-2.2, 2.2)))
	pen:with({ Solid = true }, function()
		pen:block("Deep", V(0, 0.6, 0), V(11, 1.4, 10))
		pen:block("Pale", V(0, 5.4, 0), V(10, 8.6, 9))
	end)
	local upper = CFrame.new(0, 9.6, 0) * lean
	pen:with({ Solid = true }, function()
		pen:block("Main", upper * CFrame.new(0, 0.3, 0), V(11.8, 0.9, 10.8))
		pen:block("Pale", upper * CFrame.new(0, 4.6, 0), V(11, 7.8, 10))
	end)
	-- Beams of the upper floor
	for side = -1, 1, 2 do
		pen:block("Deep", upper * CFrame.new(side * 5.2, 4.6, -5.06), V(0.7, 7.8, 0.3))
		pen:strip("Deep", (upper * CFrame.new(side * 4.9, 1, -5.06)).Position, (upper * CFrame.new(side * 2.2, 4, -5.06)).Position, 0.3, 0.5, nil, Vector3.zAxis)
	end
	local roof = upper * CFrame.new(0, 8.5, 0)
	pen:roof("Pale", roof, 11, 7.6, 10)
	pen:with({ Solid = true }, function()
		tiles(pen, roof * CFrame.new(0, -0.5, 0), 13.4, 9, 12.4, 5)
	end)
	Houses.door(pen, CFrame.new(-1.6, 1.3, -4.5), 2.8, 4.2)
	Houses.window(pen, CFrame.new(2.7, 5.9, -4.5), 2.2, 2.6)
	Houses.window(pen, upper * CFrame.new(0, 4.8, -5), 2.6, 3.2, true)
	Houses.porthole(pen, roof * CFrame.new(0, 2.7, -5), 1.2)
	Houses.window(pen, CFrame.new(5, 5.9, 0.6) * A(0, rad(-90), 0), 2.2, 2.6)
	Houses.window(pen, upper * CFrame.new(-5.5, 4.8, 0.4) * A(0, rad(90), 0), 2.4, 2.8, true)
	chimney(pen, upper * CFrame.new(3.4, 10.4, 2.4) * lean:Inverse(), 5.2)
	-- A box of flowers under the window
	for index = -1, 1 do
		pen:ball(if index == 0 then "Light" else "Main", upper * CFrame.new(index * 1.1, 3.3, -5.7), 0.5)
	end
end

-- Wide and low with a striped awning and a sign.
function Houses.shop(pen, rng, sign)
	pen:with({ Solid = true }, function()
		pen:block("Deep", V(0, 0.6, 0), V(17, 1.4, 12))
		pen:block("Pale", V(0, 5.9, 0), V(16, 9.6, 11))
	end)
	local roof = CFrame.new(0, 10.7, 0) * A(0, rad(90), 0)
	pen:roof("Pale", roof, 11, 5.6, 16)
	pen:with({ Solid = true }, function()
		tiles(pen, roof * CFrame.new(0, -0.5, 0), 13.6, 6.9, 18, 4)
	end)
	-- The shop window and its awning
	Houses.window(pen, CFrame.new(3, 5, -5.5), 6.6, 4.2)
	Houses.door(pen, CFrame.new(-4.7, 1.3, -5.5), 3, 4.4)
	for index = 0, 9 do
		pen:block(if index % 2 == 0 then "Main" else "Fix", CFrame.new(-7.2 + index * 1.6, 8.7, -7) * A(rad(-24), 0, 0), V(1.6, 0.3, 3.6), CREAM)
		pen:wheel(if index % 2 == 0 then "Main" else "Fix", CFrame.new(-7.2 + index * 1.6, 7.9, -8.6), 0.8, 0.28, CREAM)
	end
	-- Dormers
	for side = -1, 1, 2 do
		local at = CFrame.new(side * 4, 12.4, -4.2)
		pen:block("Pale", at * CFrame.new(0, 0.6, 1), V(3, 2.6, 3))
		pen:roof("Main", at * CFrame.new(0, 1.9, 0.8), 4.2, 1.9, 4)
		Houses.porthole(pen, at * CFrame.new(0, 0.7, -0.5), 0.8)
	end
	chimney(pen, CFrame.new(-5.2, 13, 2.2), 5)
	-- The sign hangs from an arm beside the door
	pen:rod("Ink", V(-8, 8.6, -5.5), V(-8, 8.6, -9.4), 0.14)
	local plate = CFrame.new(-8, 7, -8.2) * A(0, rad(90), 0)
	pen:rod("Ink", V(-8, 8.6, -7.6), V(-8, 7.9, -7.6), 0.06)
	pen:rod("Ink", V(-8, 8.6, -8.8), V(-8, 7.9, -8.8), 0.06)
	pen:wheel("Deep", plate, 1.35, 0.34)
	pen:wheel("Fix", plate, 1.1, 0.44, CREAM)
	if sign == "palette" then
		for index, color in { rgb(238, 76, 86), rgb(255, 204, 52), rgb(52, 146, 240), rgb(74, 188, 98) } do
			local angle = index * 1.2
			pen:wheel("Fix", plate * CFrame.new(math.cos(angle) * 0.62, math.sin(angle) * 0.62, 0), 0.24, 0.56, color)
		end
	elseif sign == "bread" then
		pen:egg("Fix", plate, V(1.7, 0.9, 0.6), rgb(222, 152, 84))
		for index = -1, 1 do
			pen:block("Fix", plate * CFrame.new(index * 0.42, 0.08, 0) * A(0, 0, rad(-24)), V(0.12, 0.6, 0.66), CREAM)
		end
	else
		pen:egg("Main", plate, V(1, 1.3, 0.56))
	end
end

-- A round tower house with a hat of stacked sheets.
function Houses.roundhouse(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.6, 0), 6.5, 1.4)
		pen:disc("Pale", V(0, 5.2, 0), 5.8, 8)
		pen:disc("Main", V(0, 9.5, 0), 6.5, 0.8)
		pen:disc("Pale", V(0.3, 13, 0), 5.9, 6.4)
		local roles = { "Deep", "Main", "Light", "Main", "Deep", "Main", "Light", "Main" }
		for index, role in roles do
			pen:disc(role, V(0.3 + index * 0.06, 15.8 + index * 1.05, 0), 7.5 - index * 0.84, 1.1)
		end
	end)
	pen:rod("Ink", V(0.8, 24, 0), V(0.8, 28.4, 0), 0.14)
	pen:triangle("Light", CFrame.new(2, 27, 0) * A(0, 0, rad(-90)) * CFrame.new(0, -1.1, 0), 1.6, 2.4, 0.2)
	Houses.door(pen, CFrame.new(0, 1.3, -5.7), 2.9, 4.2)
	for index, turn in { 62, -62, 180 } do
		Houses.window(pen, A(0, rad(turn), 0) * CFrame.new(0, 5.8, -5.72), 1.8, 2.4)
	end
	for _, turn in { 0, 118, -118 } do
		Houses.window(pen, CFrame.new(0.3, 0, 0) * A(0, rad(turn), 0) * CFrame.new(0, 13, -5.82), 2, 2.6)
	end
end

--------------------------------------------------------------------------------
-- PENCILS
--------------------------------------------------------------------------------
-- A pencil standing on its flat end. `frame` is its foot, `long` includes the tip.
function Houses.pencil(pen, frame, long, radius, role, color)
	local cone = radius * 2.6
	local body = long - cone
	pen:with({ Solid = true }, function()
		pen:disc(role, frame * CFrame.new(0, body / 2, 0), radius, body, color)
	end)
	local steps = if radius > 1.5 then 6 else 2
	for index = 1, steps do
		local t = (index - 0.5) / steps
		local wood = index <= steps - (if steps > 2 then 2 else 0)
		pen:disc(if wood then "Fix" else role, frame * CFrame.new(0, body + cone * t, 0), radius * (1 - t * 0.9), cone / steps + 0.02, if wood then PENCIL_WOOD else color)
	end
	if steps == 2 then
		pen:disc(role, frame * CFrame.new(0, long - cone * 0.06, 0), radius * 0.3, cone * 0.3, color)
	end
end

-- One tower of the Pencil Castle: a giant coloured pencil with a door, windows and a walk.
function Houses.pencilTower(pen, rng, long, radius)
	local body = long - radius * 2.6
	Houses.pencil(pen, CFrame.new(0, 0, 0), long, radius, "Main")
	-- The edges of a pencil
	for index = 0, 5 do
		local angle = index * math.pi / 3
		pen:block("Light", A(0, angle, 0) * CFrame.new(0, body / 2 + 0.4, -radius + 0.1), V(radius * 0.34, body - 1.6, 0.5))
	end
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.8, 0), radius + 0.9, 1.8)
		pen:disc("Deep", V(0, body - 1.2, 0), radius + 1.3, 0.8)
		pen:disc("Fix", V(0, body * 0.42, 0), radius + 0.35, 1.2, GOLD)
	end)
	for index = 0, 7 do
		pen:block("Pale", A(0, index * math.pi / 4, 0) * CFrame.new(0, body - 0.1, -radius - 0.9), V(radius * 0.42, 1.5, 0.6))
	end
	Houses.porthole(pen, CFrame.new(0, body * 0.66, -radius - 0.2), radius * 0.28)
	Houses.porthole(pen, A(0, rad(140), 0) * CFrame.new(0, body * 0.56, -radius - 0.2), radius * 0.26)
	Houses.porthole(pen, A(0, rad(-140), 0) * CFrame.new(0, body * 0.76, -radius - 0.2), radius * 0.26)
end

-- The front of the castle: walls are rulers, the arch is a bent one.
function Houses.castlegate(pen)
	local RULER, RULER_DEEP = rgb(250, 214, 132), rgb(232, 180, 92)
	pen:with({ Solid = true }, function()
		for side = -1, 1, 2 do
			pen:block("Fix", V(side * 10.4, 4.5, 0), V(8.6, 10, 1.6), RULER)
			pen:block("Fix", V(side * 10.4, 9.8, 0), V(9, 0.8, 2.2), RULER_DEEP)
			pen:block("Deep", V(side * 5.2, 5.4, 0), V(2.4, 11.8, 2.6))
		end
	end)
	for side = -1, 1, 2 do
		for index = 0, 9 do
			pen:block("Ink", V(side * (6.7 + index * 0.84), 8.9 - (if index % 5 == 0 then 0.9 else 0.5), -0.84), V(0.13, if index % 5 == 0 then 1.8 else 1, 0.1))
		end
		pen:ball("Main", V(side * 5.2, 12.2, 0), 1.3)
		pen:block("Main", V(side * 10.4, 5, -0.95), V(2.6, 4.6, 0.2))
		pen:triangle("Main", CFrame.new(side * 10.4, 2.7, -0.95) * A(0, 0, math.pi), 2.6, 1.6, 0.2)
		pen:ball("Fix", V(side * 10.4, 5.6, -1), 0.7, GOLD)
	end
	pen:arc("Main", CFrame.new(0, 9.4, 0), 4.9, 1.7, 2, 12, nil, 0, math.pi)
	pen:arc("Light", CFrame.new(0, 9.4, 0), 6, 0.6, 2.4, 12, nil, 0, math.pi)
	pen:wheel("Fix", V(0, 15.2, -0.4), 1.5, 2.4, GOLD)
	pen:wheel("Main", V(0, 15.2, -0.5), 0.9, 2.5)
end

-- A fence of short pencils in every colour.
function Houses.fence(pen, rng, length)
	local colors = { rgb(238, 76, 86), rgb(255, 140, 48), rgb(255, 204, 52), rgb(74, 188, 98), rgb(52, 146, 240), rgb(148, 98, 232) }
	local count = math.floor(length / 1.25)
	pen:body(V(0, 1.4, 0), V(length, 2.8, 0.7))
	for index = 1, count do
		local x = -length / 2 + (index - 0.5) * length / count
		local tall = 2.9 + rng:NextNumber() * 0.9
		local color = colors[(index - 1) % 6 + 1]
		local frame = CFrame.new(x, -0.1, 0) * A(0, 0, rad(rng:NextNumber(-4, 4)))
		pen:disc("Fix", frame * CFrame.new(0, tall / 2, 0), 0.4, tall, color)
		pen:disc("Fix", frame * CFrame.new(0, tall + 0.22, 0), 0.26, 0.44, PENCIL_WOOD)
		pen:ball("Fix", frame * CFrame.new(0, tall + 0.5, 0), 0.15, color)
	end
	pen:block("Deep", V(0, 1.3, 0.36), V(length, 0.34, 0.2))
end

--------------------------------------------------------------------------------
-- STREET
--------------------------------------------------------------------------------
-- A paper lantern on a bent post.
function Houses.lamp(pen, rng)
	pen:with({ Solid = true }, function()
		pen:rod("Ink", V(0, 0, 0), V(0, 9, 0), 0.26)
	end)
	pen:disc("Ink", V(0, 0.3, 0), 0.9, 0.6)
	pen:arc("Ink", CFrame.new(1.3, 9, 0), 1.3, 0.34, 0.34, 5, nil, 0, math.pi)
	pen:rod("Ink", V(2.6, 9.1, 0), V(2.6, 8.2, 0), 0.08)
	local at = V(2.6, 6.9, 0)
	pen:ball("Glow", at, 1.15)
	for index, y in { -0.95, -0.35, 0.35, 0.95 } do
		pen:disc("Main", at + V(0, y, 0), math.sqrt(1.33 - y * y) + 0.16, 0.14)
	end
	pen:disc("Deep", at + V(0, 1.16, 0), 0.5, 0.34)
	pen:disc("Deep", at - V(0, 1.16, 0), 0.5, 0.34)
	pen:rod("Main", at - V(0, 1.3, 0), at - V(0, 2.1, 0), 0.1)
	pen:point("Light", CFrame.new(at))
end

-- A stall with a striped roof and something to sell.
function Houses.stall(pen, rng)
	pen:with({ Solid = true }, function()
		pen:block("Fix", V(0, 1.6, 0), V(8, 3.2, 3), WOOD)
		pen:block("Fix", V(0, 3.4, -0.2), V(8.8, 0.4, 3.8), rgb(222, 172, 124))
		for _, x in { -3.9, 3.9 } do
			pen:rod("Deep", V(x, 0, -1.7), V(x, 8.2, -1.7), 0.18)
			pen:rod("Deep", V(x, 0, 1.9), V(x, 9.6, 1.9), 0.18)
		end
	end)
	for index = 0, 5 do
		local x = -4.2 + (index + 0.5) * 1.4
		pen:block(if index % 2 == 0 then "Main" else "Fix", CFrame.new(x, 8.9, 0) * A(rad(-19), 0, 0), V(1.4, 0.26, 5), CREAM)
		pen:wheel(if index % 2 == 0 then "Main" else "Fix", V(x, 8, -2.36), 0.7, 0.24, CREAM)
	end
	-- Three baskets
	local goods = { rgb(238, 90, 86), rgb(255, 190, 60), rgb(126, 200, 90) }
	for index, color in goods do
		local x = (index - 2) * 2.5
		pen:disc("Fix", V(x, 3.9, -0.5), 1, 0.7, WOOD_DARK)
		for ball = 1, 4 do
			local angle = ball * math.pi / 2 + index
			pen:ball("Fix", V(x + math.cos(angle) * 0.42, 4.5, -0.5 + math.sin(angle) * 0.42), 0.44, color)
		end
	end
end

-- A tub with flowers.
function Houses.planter(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.8, 0), 1.5, 1.6, rgb(232, 136, 100))
		pen:disc("Fix", V(0, 1.7, 0), 1.75, 0.5, rgb(244, 160, 120))
	end)
	for index = 1, 6 do
		local angle = index * math.pi / 3
		local reach = if index % 2 == 0 then 1.1 else 0.6
		local at = V(math.cos(angle) * reach, 2.7 + (index % 3) * 0.45, math.sin(angle) * reach)
		pen:rod("Fix", V(at.X * 0.5, 1.8, at.Z * 0.5), at, 0.1, rgb(86, 160, 84))
		pen:disc(if index % 2 == 0 then "Main" else "Light", CFrame.new(at) * A(math.sin(angle) * 0.5, 0, -math.cos(angle) * 0.5), 0.72, 0.18)
		pen:ball("Fix", at + V(0, 0.16, 0), 0.24, rgb(255, 214, 84))
	end
end

-- Flags on a line from a to b (relative to the model).
function Houses.bunting(pen, a, b, sag, step)
	step = step or 2.6
	local count = math.max(4, math.floor((b - a).Magnitude / step))
	local last = a
	local roles = { "Main", "Pale", "Deep", "Light" }
	local across = (b - a) * V(1, 0, 1)
	for index = 1, count do
		local t = index / count
		local point = a:Lerp(b, t) - V(0, math.sin(t * math.pi) * sag, 0)
		pen:rod("Ink", last, point, 0.07)
		local middle = (last + point) / 2
		pen:triangle(roles[index % 4 + 1], CFrame.lookAt(middle, middle + V(-across.Z, 0, across.X)) * A(0, 0, math.pi) * CFrame.new(0, 0.05, 0), step * 0.58, step * 0.73, 0.12)
		last = point
	end
end

-- A post for lines and signs.
function Houses.post(pen, height)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, 0, 0), V(0, height, 0), 0.34, WOOD)
	end)
	pen:ball("Main", V(0, height + 0.5, 0), 0.72)
end

-- A well with a little roof.
function Houses.well(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 1.4, 0), 2.9, 2.8, STONE)
		for side = -1, 1, 2 do
			pen:rod("Fix", V(side * 2.5, 2.6, 0), V(side * 2.5, 7.4, 0), 0.24, WOOD)
		end
	end)
	pen:disc("Fix", V(0, 2.9, 0), 3.2, 0.5, rgb(228, 222, 228))
	pen:disc("Ink", V(0, 3.08, 0), 2.3, 0.3)
	pen:disc("Light", V(0, 3.14, 0), 2.1, 0.3)
	for index = 0, 7 do
		pen:block("Ink", A(0, index * math.pi / 4, 0) * CFrame.new(0, 1.4 + (index % 2) * 0.5, -2.86), V(1.1, 0.12, 0.16))
	end
	pen:rod("Fix", V(-2.5, 6.4, 0), V(2.5, 6.4, 0), 0.26, WOOD_DARK)
	pen:rod("Ink", V(0.4, 6.4, 0), V(0.4, 4.6, 0), 0.06)
	pen:disc("Fix", V(0.4, 4.2, 0), 0.6, 0.9, WOOD)
	pen:roof("Main", CFrame.new(0, 7.3, 0) * A(0, rad(90), 0), 5, 2.4, 6.6)
	pen:block("Deep", V(0, 9.7, 0), V(7, 0.4, 0.5))
end

-- A bench: a ruler on two erasers.
function Houses.bench(pen, rng)
	pen:with({ Solid = true }, function()
		for side = -1, 1, 2 do
			pen:block("Fix", V(side * 2.1, 0.7, 0), V(1, 1.4, 1.5), rgb(255, 150, 160))
			pen:block("Fix", V(side * 2.1, 0.35, 0), V(1.04, 0.7, 1.54), rgb(96, 150, 220))
		end
		pen:block("Fix", V(0, 1.6, 0), V(6.4, 0.4, 2), rgb(250, 214, 132))
	end)
	for index = 0, 11 do
		pen:block("Ink", V(-2.9 + index * 0.53, 1.81, -0.7), V(0.08, 0.06, if index % 2 == 0 then 0.6 else 0.35))
	end
end

--------------------------------------------------------------------------------
-- THE GREAT INKWELL
--------------------------------------------------------------------------------
-- Landmark of the village: a bottle of ink as big as a house with a pen leaning in it.
function Houses.inkwell(pen, rng)
	local GLASS = rgb(112, 132, 196)
	local GLASS_LIGHT = rgb(156, 178, 232)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.9, 0), 14.5, 1.8, rgb(236, 220, 196))
		pen:disc("Fix", V(0, 2.3, 0), 12.6, 1.4, rgb(248, 234, 212))
		pen:disc("Fix", V(0, 6.2, 0), 11, 7, GLASS)
		pen:disc("Fix", V(0, 10.2, 0), 10.2, 1.4, GLASS)
		pen:disc("Fix", V(0, 11.3, 0), 8.6, 1.2, GLASS_LIGHT)
		pen:disc("Fix", V(0, 12.6, 0), 7.2, 1.8, GLASS)
	end)
	pen:disc("Ink", V(0, 2.94, 0), 11.5, 0.14)
	pen:disc("Ink", V(0, 13.56, 0), 6.7, 0.2) -- the ink
	pen:hoop("Fix", V(0, 13.9, 0), 7.1, 1, 1.1, 18, GLASS_LIGHT)
	-- The label
	for index = -2, 2 do
		local turn = A(0, rad(index * 15), 0)
		pen:block("Fix", turn * CFrame.new(0, 6.2, -11.0), V(2.9, 5, 0.5), CREAM)
		pen:block("Ink", turn * CFrame.new(0, 8.3, -11.1), V(2.9, 0.16, 0.5))
		pen:block("Ink", turn * CFrame.new(0, 4.1, -11.1), V(2.9, 0.16, 0.5))
	end
	-- A drop on the label, the sign of the village
	pen:ball("Main", V(0, 5.6, -11.1), 1.1)
	pen:block("Main", CFrame.new(0, 6.5, -11.2) * A(0, 0, rad(45)), V(1.5, 1.5, 0.8))
	-- Blots running down the glass
	for index, turn in { 70, 100, 160, 205, 260, 290 } do
		local long = 2.4 + index % 3 * 1.5
		pen:block("Ink", A(0, rad(turn), 0) * CFrame.new(0, 10.6 - long / 2, -11), V(1.1, long, 0.5))
		pen:wheel("Ink", A(0, rad(turn), 0) * CFrame.new(0, 10.6 - long, -11), 0.55, 0.5)
	end
end

-- The pen in the inkwell: nib down, feather up. Base point is where it meets the ink.
function Houses.quill(pen, rng)
	local way = CFrame.Angles(0, rad(24), 0) * CFrame.Angles(0, 0, rad(-24))
	local function at(y)
		return (way * CFrame.new(0, y, 0)).Position
	end
	pen:with({ Solid = true }, function()
		pen:rod("Fix", at(-1), at(7), 0.9, GOLD)
		pen:rod("Deep", at(7), at(16), 1.25)
		pen:rod("Main", at(16), at(30), 0.95)
	end)
	pen:rod("Fix", at(6.6), at(7.6), 1.5, GOLD)
	pen:rod("Fix", at(15.6), at(16.4), 1.5, GOLD)
	-- The feather: strips that get longer and shorter again
	for index = 0, 12 do
		local y = 18 + index * 1.7
		local wide = 1.6 + math.sin((index + 1) / 14 * math.pi) * 5.2
		for side = -1, 1, 2 do
			pen:block(
				if index % 3 == 1 then "Pale" elseif index % 2 == 0 then "Light" else "Main",
				way * CFrame.new(0, y, 0) * A(0, 0, rad(side * 38)) * CFrame.new(side * wide / 2, 0, 0),
				V(wide, 1.75, 0.36)
			)
		end
	end
end

return Houses
