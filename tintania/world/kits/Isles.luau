--!nonstrict
-- Starlight Isles: swirls of wind, star lamps, planets on strings, a library of clouds.
local roblox = require("@lune/roblox")
local Houses = require("./Houses")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Isles = {}

local CREAM = rgb(255, 249, 234)
local GOLD = rgb(255, 214, 104)
local STONE = rgb(216, 210, 236)
local BRASS = rgb(238, 186, 88)

-- A star of five folded points. Faces the front.
function Isles.star(pen, role, at, size, depth, second)
	for index = 0, 4 do
		pen:triangle(if second and index % 2 == 1 then second else role, at * A(0, 0, index * math.pi * 2 / 5) * CFrame.new(0, 0.32 * size, 0), 0.86 * size, 1 * size, depth)
	end
	pen:wheel(role, at, 0.52 * size, depth)
end

-- A lamp with a star in it.
function Isles.starlamp(pen, rng, height)
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.4, 0), 1.3, 0.8)
		pen:rod("Ink", V(0, 0.5, 0), V(0, height - 2, 0), 0.22)
	end)
	pen:arc("Ink", CFrame.new(0, height, 0), 2.2, 0.26, 0.26, 16)
	Isles.star(pen, "Glow", CFrame.new(0, height, 0) * A(0, 0, rad(6)), 1.45, 0.6)
	pen:ball("Main", V(0, height + 2.4, 0), 0.4)
	pen:point("Light", V(0, height, 0))
end

-- Wind drawn as rings that do not close. The game turns them.
function Isles.swirl(pen, rng, size)
	local hub = CFrame.new(0, 4.6 * size, 0) * A(0, rad(rng:NextInteger(-16, 16)), 0)
	local rows = { { 4, "Deep", 0.9, 1.7 }, { 3.1, "Main", 0.8, 0 }, { 2.2, "Light", 0.7, 3.6 }, { 1.3, "Pale", 0.6, 5 } }
	for index, row in rows do
		local group = pen:group("Spin", hub, { Speed = (if index % 2 == 0 then 1 else -1) * (0.25 + index * 0.14), Axis = "Z" })
		group.Hue = pen.Hue
		local long = math.pi * 1.5
		for step = 0, 11 do
			local t = step / 11
			local angle = row[4] + t * long
			-- Thin at both ends like a brush stroke
			local wide = row[3] * size * (0.35 + 0.65 * math.sin((t * 0.86 + 0.07) * math.pi))
			group:block(row[2], A(0, 0, angle) * CFrame.new(row[1] * size, 0, 0), V(wide, row[1] * size * long / 11 + 0.1, 0.5 * size))
		end
	end
	pen:with({ Solid = true }, function()
		pen:rod("Ink", V(0, 0, 0.5 * size), V(0, 4.6 * size, 0.5 * size), 0.2 * size)
	end)
	pen:wheel("Fix", hub, 0.6 * size, 0.7 * size, GOLD)
	pen:disc("Deep", V(0, 0.3 * size, 0.5 * size), 1.1 * size, 0.6 * size)
end

-- A planet with a ring and moons, held by a hook.
function Isles.planet(pen, rng, size)
	local middle = V(0, 6 * size, 0)
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.4, 0), 1.6 * size, 0.8)
		pen:rod("Ink", V(0, 0.6, 0), middle - V(0, 2 * size, 0), 0.2)
	end)
	pen:ball("Main", middle, 2.2 * size)
	pen:disc("Light", middle + V(0, 0.7 * size, 0), 2.14 * size, 0.4 * size)
	pen:disc("Deep", middle - V(0, 0.5 * size, 0), 2.2 * size, 0.34 * size)
	local group = pen:group("Spin", CFrame.new(middle) * A(0, 0, rad(18)), { Speed = 0.5, Axis = "Y" })
	group.Hue = pen.Hue
	group:hoop("Pale", V(0, 0, 0), 3.5 * size, 0.8 * size, 0.16, 20)
	group:hoop("Light", V(0, 0, 0), 4.3 * size, 0.4 * size, 0.16, 22)
	group:ball("Fix", V(5.2 * size, 0.5, 0), 0.6 * size, GOLD)
	group:ball("Fix", V(-3.4 * size, 0, 4.2 * size), 0.42 * size, CREAM)
end

-- A tree like a flame of wind: rings on a spiral.
function Isles.spiraltree(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, -0.2, 0), V(0, 4 * size, 0), 0.5 * size, rgb(120, 98, 150))
	end)
	local roles = { "Deep", "Main", "Light", "Main" }
	for index = 1, 9 do
		local t = (index - 1) / 8
		local angle = index * 1.25
		local reach = (1 - t) * 1.1 * size
		pen:disc(roles[index % 4 + 1], CFrame.new(math.cos(angle) * reach, (2.6 + index * 0.95) * size, math.sin(angle) * reach) * A(math.sin(angle) * 0.2, 0, -math.cos(angle) * 0.2), (2.5 - t * 1.9) * size, 0.6 * size)
	end
	Isles.star(pen, "Shine", CFrame.new(0, 12.6 * size, 0), 0.8 * size, 0.34 * size)
end

-- A telescope anyone may look through.
function Isles.telescope(pen, rng)
	pen:with({ Solid = true }, function()
		for index = 0, 2 do
			local angle = index * math.pi * 2 / 3 + 0.5
			pen:rod("Fix", V(math.cos(angle) * 2, 0, math.sin(angle) * 2), V(0, 4.4, 0), 0.16, rgb(190, 132, 92))
		end
	end)
	local tube = CFrame.new(0, 5, 0) * A(rad(34), 0, 0)
	pen:wheel("Main", tube * CFrame.new(0, 0, -1), 0.85, 4)
	pen:wheel("Deep", tube * CFrame.new(0, 0, 1.6), 0.62, 2.4)
	pen:wheel("Fix", tube * CFrame.new(0, 0, -3.1), 1.05, 0.5, BRASS)
	pen:wheel("Fix", tube * CFrame.new(0, 0, 0.9), 0.96, 0.4, BRASS)
	pen:wheel("Fix", tube * CFrame.new(0, 0, 2.9), 0.5, 0.4, BRASS)
	pen:wheel("Glow", tube * CFrame.new(0, 0, -3.3), 0.8, 0.2)
	pen:ball("Fix", V(0, 4.5, 0), 0.5, BRASS)
end

-- Books that fly once they have their colours back.
function Isles.books(pen, rng, count)
	pen:with({ Solid = true }, function()
		for index = 0, 2 do
			pen:block(if index % 2 == 0 then "Main" else "Deep", CFrame.new(rng:NextNumber(-0.2, 0.2), 0.6 + index * 1.15, 0) * A(0, rng:NextNumber(-0.3, 0.3), 0), V(4.4 - index * 0.5, 1.1, 3.2 - index * 0.3))
		end
	end)
	for index = 1, count do
		local angle = index * math.pi * 2 / count
		local group = pen:group("Book", CFrame.new(math.cos(angle) * 2.9, 6 + index * 0.9, math.sin(angle) * 2.9) * A(0, -angle, 0), { Phase = index * 1.3 })
		group.Hue = pen.Hue
		for side = -1, 1, 2 do
			group:block(if index % 2 == 0 then "Main" else "Light", CFrame.new(side * 0.85, 0.3, 0) * A(0, 0, rad(side * 26)), V(1.8, 0.16, 2.3))
			group:block("Fix", CFrame.new(side * 0.8, 0.5, 0) * A(0, 0, rad(side * 22)), V(1.55, 0.3, 2), CREAM)
		end
	end
end

-- A bell tree: wind chimes that ring when somebody walks by.
function Isles.chimes(pen, rng)
	pen:with({ Solid = true }, function()
		pen:rod("Ink", V(0, 0, 0), V(0, 8.4, 0), 0.26)
		pen:disc("Deep", V(0, 0.35, 0), 1.5, 0.7)
	end)
	pen:hoop("Main", V(0, 8.4, 0), 2.6, 0.34, 0.34, 14)
	for index = 0, 1 do
		pen:block("Main", CFrame.new(0, 8.4, 0) * A(0, index * math.pi / 2, 0), V(5.2, 0.26, 0.26))
	end
	for index = 1, 6 do
		local angle = index * math.pi / 3
		local at = V(math.cos(angle) * 2.6, 8.2, math.sin(angle) * 2.6)
		local long = 1.6 + index * 0.45
		local group = pen:group("Swing", CFrame.new(at), { Phase = index })
		group.Hue = pen.Hue
		group:rod("Ink", V(0, 0, 0), V(0, -0.8, 0), 0.04)
		group:rod(if index % 2 == 0 then "Light" else "Main", V(0, -0.8, 0), V(0, -0.8 - long, 0), 0.24)
	end
	Isles.star(pen, "Shine", CFrame.new(0, 9.9, 0), 0.9, 0.34)
end

-- A cloud to stand on: three discs of cotton paper.
function Isles.cloudpad(pen, rng, radius)
	local WHITE, SHADE, UNDER = rgb(255, 253, 250), rgb(226, 220, 250), rgb(188, 178, 236)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0, 0), radius, 1.5, WHITE)
		pen:disc("Fix", V(radius * 0.72, -0.25, radius * 0.24), radius * 0.62, 1.2, WHITE)
		pen:disc("Fix", V(-radius * 0.7, -0.2, -radius * 0.3), radius * 0.66, 1.2, WHITE)
	end)
	pen:disc("Fix", V(0, -0.9, 0), radius * 0.86, 0.9, SHADE)
	pen:disc("Fix", V(radius * 0.6, -1, radius * 0.2), radius * 0.5, 0.7, SHADE)
	pen:disc("Fix", V(-radius * 0.3, -1.5, -radius * 0.1), radius * 0.5, 0.6, UNDER)
end

-- Landmark of the isles: a dome that opens to the stars.
function Isles.observatory(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.9, 0), 17, 1.8, STONE)
		pen:disc("Fix", V(0, 2.4, 0), 15.2, 1.2, rgb(232, 228, 246))
		pen:disc("Pale", V(0, 9, 0), 13, 12)
		pen:disc("Main", V(0, 15.4, 0), 14, 1.2)
		pen:disc("Deep", V(0, 3.6, 0), 13.6, 1.4)
	end)
	for index = 0, 11 do
		local turn = A(0, index * math.pi / 6 + math.pi / 12, 0)
		pen:disc("Fix", turn * CFrame.new(0, 9, -13.1), 0.7, 11.6, CREAM)
		pen:disc("Fix", turn * CFrame.new(0, 14.4, -13.1), 1.1, 0.8, GOLD)
	end
	Houses.door(pen, CFrame.new(0, 3, -13), 4.4, 5.4)
	for index = 1, 10 do
		if index ~= 0 then
			Houses.porthole(pen, A(0, (index + 0.5) * math.pi / 5.5, 0) * CFrame.new(0, 10, -12.95), 1.4)
		end
	end
	-- The dome is a stack of rings, open at the front
	local group = pen:group("Spin", V(0, 16, 0), { Speed = 0.12, Axis = "Y" })
	group.Hue = pen.Hue
	local level = 8
	for index = 0, level - 1 do
		local a = (index + 0.5) / level * math.pi / 2
		local radius = 12.6 * math.cos(a)
		group:hoop(if index % 3 == 0 then "Deep" elseif index % 3 == 1 then "Main" else "Light", V(0, 12.6 * math.sin(a), 0), radius - 0.5, 1, 12.6 * math.pi / 2 / level * (0.45 + 0.55 * math.cos(a)) + 0.3, 18, nil, rad(-90 + 13 + index), rad(270 - 13 - index))
	end
	group:with({ Solid = true }, function()
		group:disc("Deep", V(0, 12.4, 0), 3.4, 0.8)
	end)
	-- The great telescope looks through the gap
	local tube = CFrame.new(0, 7, -3.5) * A(rad(40), 0, 0)
	group:wheel("Fix", tube * CFrame.new(0, 0, -5.4), 2, 11, BRASS)
	group:wheel("Main", tube * CFrame.new(0, 0, -10.6), 2.5, 1.2)
	group:wheel("Shine", tube * CFrame.new(0, 0, -11.2), 2, 0.4, rgb(210, 236, 255))
	group:wheel("Deep", tube * CFrame.new(0, 0, 1.4), 1.4, 3)
	-- Stars of stone around the yard
	for index = 0, 5 do
		local turn = A(0, index * math.pi / 3 + math.pi / 6, 0)
		pen:rod("Ink", (turn * CFrame.new(0, 3, -15.9)).Position, (turn * CFrame.new(0, 7, -15.9)).Position, 0.18)
		Isles.star(pen, "Shine", turn * CFrame.new(0, 7.9, -15.9), 0.9, 0.4)
	end
	pen:point("Light", V(0, 10, 0))
end

return Isles
