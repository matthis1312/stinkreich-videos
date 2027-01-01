--!nonstrict
-- Petal Meadows: the mill that is a sunflower, beehives, a pond.
local roblox = require("@lune/roblox")
local Houses = require("./Houses")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Meadow = {}

local CREAM = rgb(255, 249, 234)
local GREEN, GREEN_DEEP, GREEN_LIGHT = rgb(96, 178, 88), rgb(52, 132, 84), rgb(156, 214, 112)
local SEED, SEED_DEEP = rgb(150, 92, 58), rgb(112, 66, 52)

-- Landmark of the meadows. Its stem is a tower, its petals catch the wind.
function Meadow.mill(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.7, 0), 9.4, 1.4, rgb(226, 214, 200))
		for index = 0, 6 do
			pen:disc("Fix", V(0, 3.4 + index * 4, 0), 7.4 - index * 0.36, 4.02, if index % 2 == 0 then GREEN else GREEN_LIGHT)
		end
		-- The gallery is a leaf all around
		pen:disc("Fix", V(0, 20.4, 0), 10.4, 0.9, GREEN_DEEP)
		pen:disc("Fix", V(0, 20.9, 0), 9.9, 0.5, GREEN)
		pen:disc("Fix", V(0, 30, 0), 6.2, 1.4, GREEN_DEEP)
		pen:disc("Main", V(0, 31.4, 0), 6.9, 1.4)
		pen:disc("Light", V(0, 32.8, 0), 5.6, 1.4)
		pen:disc("Main", V(0, 34.2, 0), 4, 1.4)
		pen:disc("Deep", V(0, 35.5, 0), 2.2, 1.2)
	end)
	pen:hoop("Ink", V(0, 23.6, 0), 9.7, 0.24, 0.24, 20)
	for index = 0, 19 do
		local angle = (index + 0.5) / 20 * math.pi * 2
		pen:rod("Ink", V(math.cos(angle) * 9.7, 21, math.sin(angle) * 9.7), V(math.cos(angle) * 9.7, 23.6, math.sin(angle) * 9.7), 0.09)
	end
	for side = -1, 1, 2 do
		for index = 1, 2 do
			pen:egg(if index == 1 then "Fix" else "Fix", CFrame.new(side * (9.4 + index), 6 + index * 5, 1.5) * A(0, rad(side * 10), rad(side * (30 + index * 6))), V(9, 0.7, 4.6), if index == 1 then GREEN_LIGHT else GREEN)
		end
	end
	Houses.door(pen, CFrame.new(0, 1.4, -7.4), 3.4, 4.8)
	for _, turn in { 90, -90, 180, 40, -40 } do
		Houses.porthole(pen, A(0, rad(turn), 0) * CFrame.new(0, if math.abs(turn) == 40 then 12 else 15, if math.abs(turn) == 40 then -6.65 else -6.35), 1.15)
	end
	pen:rod("Fix", V(0, 27.4, -4), V(0, 27.4, -8.6), 1.1, SEED_DEEP)
	local wheel = pen:group("Spin", V(0, 27.4, -9), { Speed = 0.55, Axis = "Z" })
	wheel.Hue = pen.Hue
	for index = 0, 11 do
		local turn = A(0, 0, index * math.pi / 6)
		local role = if index % 2 == 0 then "Main" else "Light"
		wheel:block(role, turn * CFrame.new(0, 9.4, if index % 2 == 0 then 0 else 0.3) * A(0, rad(14), 0), V(4, 8.4, 0.4))
		wheel:triangle(role, turn * CFrame.new(0, 13.5, if index % 2 == 0 then 0 else 0.3) * A(0, rad(14), 0), 4, 3, 0.4)
	end
	wheel:wheel("Fix", V(0, 0, -0.5), 6, 1, SEED)
	wheel:wheel("Fix", V(0, 0, -0.7), 4.3, 1.1, SEED_DEEP)
	wheel:wheel("Fix", V(0, 0, -0.9), 2.2, 1.2, SEED)
	for index = 1, 16 do
		local angle, reach = index * 2.4, 1.1 * math.sqrt(index)
		wheel:wheel("Fix", V(math.cos(angle) * reach, math.sin(angle) * reach, -1.3), 0.34, 0.7, rgb(246, 196, 104))
	end
end

-- A nest on a pole, woven from strips, with three eggs as big as a child.
function Meadow.nest(pen, rng)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, -0.2, 0), V(0, 20.4, 0), 1, rgb(172, 122, 92))
		pen:disc("Fix", V(0, 21, 0), 5.4, 1.2, rgb(214, 168, 112))
	end)
	for index, row in { { 5.6, 21.8 }, { 6, 22.7 }, { 5.8, 23.6 } } do
		pen:hoop("Fix", CFrame.new(0, row[2], 0) * A(0, index * 0.3, 0), row[1], 1.3, 0.9, 11, if index % 2 == 0 then rgb(196, 148, 98) else rgb(232, 192, 132))
	end
	for index = 1, 3 do
		local angle = index * 2.1
		pen:egg(if index == 2 then "Light" else "Main", CFrame.new(math.cos(angle) * 2, 23.2, math.sin(angle) * 2) * A(0.3, angle, 0), V(2.6, 3.6, 2.6))
		for dot = 1, 3 do
			pen:ball("Pale", V(math.cos(angle) * 2 + math.cos(dot * 2) * 0.9, 23.6 + dot * 0.3, math.sin(angle) * 2 + math.sin(dot * 2) * 0.9), 0.36)
		end
	end
end

-- A woven hive on a stool.
function Meadow.hive(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 1.5 * size, 0), 2 * size, 0.4 * size, rgb(196, 142, 98))
		for index = 1, 3 do
			local angle = index * 2.1
			pen:rod("Fix", V(math.cos(angle) * 1.5, 0, math.sin(angle) * 1.5) * size, V(math.cos(angle) * 1.2, 1.4, math.sin(angle) * 1.2) * size, 0.2 * size, rgb(150, 104, 82))
		end
		local rows = { 1.7, 1.95, 2, 1.8, 1.4, 0.8 }
		for index, radius in rows do
			pen:disc(if index % 2 == 0 then "Light" else "Main", V(0, (1.4 + index * 0.66) * size, 0), radius * size, 0.68 * size)
		end
	end)
	pen:wheel("Ink", V(0, 2.9, -1.8) * size, 0.5 * size, 0.5 * size)
	pen:wheel("Deep", V(0, 2.9, -1.74) * size, 0.72 * size, 0.5 * size)
	for index = 1, 3 do
		pen:egg("Main", V(math.cos(index * 2) * 3, 3 + index * 0.7, math.sin(index * 2) * 3) * size, V(0.44, 0.44, 0.6) * size)
	end
end

-- A lily pad with a flower, lies on the water.
function Meadow.lily(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.16, 0), 2.6 * size, 0.3, GREEN)
	end)
	pen:disc("Fix", V(0, 0.1, 0), 2.8 * size, 0.24, GREEN_DEEP)
	for index = 0, 5 do
		local turn = A(0, index * math.pi / 3, 0)
		pen:egg(if index % 2 == 0 then "Main" else "Light", turn * CFrame.new(0, 0.7 * size, -0.9 * size) * A(rad(-44), 0, 0), V(0.9, 0.24, 1.8) * size)
	end
	pen:ball("Fix", V(0, 0.8 * size, 0), 0.5 * size, rgb(255, 214, 84))
end

-- A log to balance on.
function Meadow.log(pen, rng, long)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(-long / 2, 1.3, 0), V(long / 2, 1.3, 0), 1.3, rgb(172, 122, 92))
	end)
	for side = -1, 1, 2 do
		local at = CFrame.new(side * (long / 2 + 0.04), 1.3, 0) * A(0, rad(90), 0)
		pen:wheel("Fix", at, 1.1, 0.1, rgb(250, 220, 176))
		pen:wheel("Main", at, 0.74, 0.16)
		pen:wheel("Fix", at, 0.4, 0.22, rgb(250, 220, 176))
	end
	for index = 1, 3 do
		pen:disc("Main", V(-long / 2 + index * long / 4, 2.9 + (index % 2) * 0.3, 0.2), 0.7, 0.24)
		pen:rod("Fix", V(-long / 2 + index * long / 4, 2.2, 0.2), V(-long / 2 + index * long / 4, 2.9 + (index % 2) * 0.3, 0.2), 0.16, CREAM)
	end
end

return Meadow
