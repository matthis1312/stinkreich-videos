--!nonstrict
-- Ripple Bay: folded boats, striped umbrellas, paper waves, huts on stilts, a lighthouse.
local roblox = require("@lune/roblox")
local Houses = require("./Houses")
local Toys = require("./Toys")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Shore = {}

local CREAM = rgb(255, 249, 234)
local WOOD = rgb(214, 168, 122)
local WOOD_DARK = rgb(158, 114, 90)
local ROPE = rgb(236, 210, 160)
local GOLD = rgb(255, 204, 92)

-- The boat every child has folded, `long` studs from tip to tip. One can stand in it.
function Shore.boat(pen, rng, long)
	long = long or 14
	local wide, high = long * 0.42, long * 0.24
	local lean = rad(24)
	pen:with({ Solid = true }, function()
		pen:block("Pale", V(0, high * 0.3, 0), V(wide * 0.66, high * 0.5, long * 0.56))
		for side = -1, 1, 2 do
			local role = if side < 0 then "Light" else "Main"
			-- The folded sides lean outwards and meet at the two tips, which point up
			pen:block(role, CFrame.new(side * wide * 0.42, high * 0.62, 0) * A(0, 0, -side * lean), V(0.36, high * 1.2, long * 0.42))
			for way = -1, 1, 2 do
				local from = V(side * wide * 0.44, high * 0.66, way * long * 0.19)
				local to = V(0, high * 0.98, way * long * 0.52)
				pen:_part("Part", if side * way < 0 then "Main" else "Deep", CFrame.lookAt((from + to) / 2, to, V(side * math.sin(lean * 0.7), math.cos(lean * 0.7), 0)), V(0.34, high * 1.16, (to - from).Magnitude + 0.3))
			end
		end
	end)
	for side = -1, 1, 2 do
		pen:block("Deep", CFrame.new(side * wide * 0.53, high * 1.17, 0) * A(0, 0, -side * lean), V(0.42, 0.3, long * 0.42))
	end
	-- The sail is the middle fold
	pen:triangle("Light", CFrame.new(0, high * 0.5, 0) * A(0, rad(90), 0), long * 0.46, long * 0.5, 0.4)
	pen:triangle("Main", CFrame.new(0.16, high * 0.5, 0) * A(0, rad(90), 0), long * 0.3, long * 0.32, 0.5)
	pen:rod("Ink", V(0, high, 0), V(0, high * 0.5 + long * 0.62, 0), 0.1)
	pen:triangle("Deep", CFrame.new(0, high * 0.5 + long * 0.57, 0) * A(0, rad(90), 0) * A(0, 0, rad(-90)), 1.2, 1.9, 0.14)
end

-- A parasol in the sand with a towel.
function Shore.umbrella(pen, rng)
	pen:with({ Solid = true }, function()
		pen:rod("Fix", V(0, 0, 0), V(0.5, 8, 0), 0.17, CREAM)
	end)
	local top = CFrame.new(0.5, 7.6, 0) * A(0, 0, rad(-5))
	local rows = { { 4.4, "Main" }, { 3.5, "Pale" }, { 2.5, "Main" }, { 1.5, "Pale" }, { 0.7, "Deep" } }
	for index, row in rows do
		pen:disc(row[2], top * CFrame.new(0, (index - 1) * 0.46, 0), row[1], 0.5)
	end
	pen:ball("Deep", top * CFrame.new(0, 2.5, 0), 0.34)
	local towel = CFrame.new(-1.6, 0.08, -1.4) * A(0, rad(rng:NextInteger(-24, 24)), 0)
	for index = 0, 4 do
		pen:block(if index % 2 == 0 then "Main" else "Pale", towel * CFrame.new(0, 0, (index - 2) * 1.2), V(2.9, 0.12, 1.2))
	end
	pen:ball("Fix", V(2.6, 0.75, -1.9), 0.75, rgb(255, 204, 82))
	pen:disc("Fix", CFrame.new(2.6, 0.75, -1.9) * A(0.5, 0, 0.6), 0.78, 0.4, CREAM)
end

-- A sheet of paper waves, one behind the other. The game lets them roll.
function Shore.wave(pen, rng, size)
	local rows = { { 1.1, "Deep", 1 }, { 0, "Main", 0.84 }, { -1.1, "Light", 0.62 } }
	for index, row in rows do
		local group = pen:group("Roll", V(0, 0, row[1] * size), { Phase = index * 0.9, Swing = 0.5 + index * 0.25 })
		group.Hue = pen.Hue
		for step = -1, 1 do
			local at = V((step * 3.3 + index * 0.9 - 1.8) * size, 0, 0)
			local r = 1.9 * size * row[3]
			group:wheel(row[2], at, r, 0.5 * size)
			-- The crest curls over
			group:arc("Pale", CFrame.new(at + V(-r * 0.1, r * 0.72, -0.1 * size)), r * 0.5, 0.34 * size, 0.56 * size, 5, nil, rad(20), rad(215))
		end
	end
end

local function post(pen, x, z, top, bottom)
	pen:rod("Fix", V(x, bottom, z), V(x, top, z), 0.42, WOOD_DARK)
end

-- A hut on stilts; its roof is an old boat turned upside down.
function Shore.hut(pen, rng, depth)
	depth = depth or 6
	pen:with({ Solid = true }, function()
		pen:block("Fix", V(0, 1.1, -1), V(13, 0.6, 14), WOOD)
		pen:block("Pale", V(0, 5.3, 1), V(9.6, 7.8, 8))
		for _, x in { -6, 6 } do
			for _, z in { -7.4, 0, 5.4 } do
				post(pen, x, z, 2.2, -depth)
			end
		end
	end)
	for index = -5, 5 do
		pen:block("Ink", V(index * 1.18, 1.42, -1), V(0.07, 0.05, 14))
	end
	for index = -2, 2 do
		pen:block(if index % 2 == 0 then "Light" else "Main", V(index * 1.92, 5.3, -3.06), V(1.92, 7.8, 0.3))
	end
	Houses.door(pen, CFrame.new(-2, 1.4, -3.2), 2.6, 4)
	Houses.porthole(pen, CFrame.new(2.3, 5.6, -3.2), 1.25)
	Houses.porthole(pen, CFrame.new(4.8, 5.6, 1) * A(0, rad(-90), 0), 1.25)
	Houses.porthole(pen, CFrame.new(-4.8, 5.6, 1) * A(0, rad(90), 0), 1.25)
	-- The boat
	pen:with({ Solid = true }, function()
		for side = -1, 1, 2 do
			pen:block("Main", CFrame.new(side * 3.1, 11, 0.4) * A(0, 0, rad(-side * 42)), V(8.8, 0.5, 11))
			pen:block("Deep", CFrame.new(side * 5.7, 8.7, 0.4) * A(0, 0, rad(-side * 42)), V(1, 0.7, 11.4))
			pen:wedge("Main", CFrame.new(0, 11, 0.4 + side * 7) * A(0, if side > 0 then math.pi else 0, 0), V(7, 5.2, 3.6))
		end
	end)
	pen:block("Deep", V(0, 14.1, 0.4), V(0.8, 0.8, 11.2))
	pen:hoop("Fix", CFrame.new(6.2, 4.8, -7.5) * A(rad(90), 0, 0), 1.1, 0.5, 0.5, 12, rgb(255, 108, 100))
	pen:rod("Fix", V(-6, 3, -7.4), V(6, 3, -7.4), 0.14, ROPE)
end

-- A palm with leaves of folded strips.
function Shore.palm(pen, rng, height)
	local bend = rng:NextNumber(-2.4, 2.4)
	local last = V(0, -0.2, 0)
	pen:with({ Solid = true }, function()
		for index = 1, 5 do
			local t = index / 5
			local point = V(bend * t * t, height * t, 0)
			pen:rod("Fix", last, point, 0.62 - t * 0.2, if index % 2 == 0 then rgb(206, 158, 116) else rgb(186, 138, 102))
			last = point
		end
	end)
	for index = 1, 8 do
		local turn = CFrame.new(last) * A(0, index * math.pi / 4 + 0.2, 0)
		local a, b, c = turn * CFrame.new(0, 0.2, 0), turn * CFrame.new(0, 1.15, -2.9), turn * CFrame.new(0, -0.7, -5.8)
		local role = if index % 2 == 0 then "Main" else "Deep"
		pen:strip(role, a.Position, b.Position, 1.5, 0.2)
		pen:strip(if index % 2 == 0 then "Light" else "Main", b.Position, c.Position, 1.15, 0.2)
	end
	for index = 1, 3 do
		pen:ball("Fix", last + V(math.cos(index * 2.1) * 0.7, -0.4, math.sin(index * 2.1) * 0.7), 0.5, rgb(170, 108, 78))
	end
end

-- A fan-shaped shell.
function Shore.shell(pen, rng, size)
	for index = -3, 3 do
		local tilt = CFrame.new(0, 0.1, 0) * A(rad(-22), 0, 0) * A(0, 0, rad(-index * 23))
		pen:strip(
			if index % 2 == 0 then "Main" else "Light",
			(tilt * CFrame.new(0, 0, math.abs(index) * 0.06)).Position,
			(tilt * CFrame.new(0, (2.9 - math.abs(index) * 0.22) * size, math.abs(index) * 0.06)).Position,
			0.98 * size,
			0.42 * size,
			nil,
			tilt.LookVector
		)
		pen:wheel("Pale", tilt * CFrame.new(0, (2.9 - math.abs(index) * 0.22) * size, math.abs(index) * 0.06), 0.49 * size, 0.42 * size)
	end
	pen:egg("Deep", V(0, 0.3 * size, 0), V(1.7 * size, 0.9 * size, 0.9 * size))
	pen:body(V(0, 1.2 * size, 0.3), V(3.4 * size, 2.4 * size, 1 * size))
end

-- A starfish leaning on a stone.
function Shore.starfish(pen, rng, size)
	local lean = CFrame.new(0, 1.5 * size, 0) * A(rad(-34), 0, rad(rng:NextInteger(0, 60)))
	for index = 1, 5 do
		local arm = lean * A(0, 0, index * math.pi * 2 / 5)
		pen:triangle("Main", arm * CFrame.new(0, 0.5 * size, 0), 1.35 * size, 1.9 * size, 0.5 * size)
		pen:ball("Light", arm * CFrame.new(0, 1.15 * size, -0.24 * size), 0.17 * size)
	end
	pen:wheel("Main", lean, 0.86 * size, 0.56 * size)
	pen:wheel("Light", lean, 0.46 * size, 0.66 * size)
	pen:egg("Fix", V(0, 0.5 * size, 1 * size), V(3 * size, 1.8 * size, 1.8 * size), rgb(206, 200, 212))
end

-- Coral: branches that fork.
function Shore.coral(pen, rng, size)
	local function branch(from, direction, long, thick, depth)
		local to = from + direction * long
		pen:rod(if depth == 3 then "Deep" elseif depth == 2 then "Main" else "Light", from, to, thick)
		pen:ball(if depth == 3 then "Deep" elseif depth == 2 then "Main" else "Pale", to, thick * 1.12)
		if depth > 1 then
			for side = -1, 1, 2 do
				local turn = A(0, rng:NextNumber(0, 2), rad(side * rng:NextNumber(24, 40)))
				branch(to, (turn * CFrame.new(direction)).Position.Unit, long * 0.72, thick * 0.72, depth - 1)
			end
		end
	end
	for index = 1, 3 do
		local angle = index * 2.1
		branch(V(math.cos(angle) * 0.5 * size, 0, math.sin(angle) * 0.5 * size), V(math.cos(angle) * 0.34, 1, math.sin(angle) * 0.34).Unit, 1.5 * size, 0.34 * size, 3)
	end
	pen:body(V(0, 1.6 * size, 0), V(3.2 * size, 2 * size, 2 * size), true)
end

-- A castle of sand with flags of paper.
function Shore.sandcastle(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 0.7, 0), 6.6, 1.4)
		pen:disc("Light", V(0, 1.9, 0), 5.4, 1.2)
		pen:disc("Main", V(0, 5, 0), 2.9, 5.4)
		pen:disc("Light", V(0, 8, 0), 3.3, 0.9)
		for index = 1, 4 do
			local angle = index * math.pi / 2 + math.pi / 4
			local at = V(math.cos(angle) * 4.3, 0, math.sin(angle) * 4.3)
			pen:disc(if index % 2 == 0 then "Main" else "Light", at + V(0, 3.4, 0), 1.5, 4.4)
			pen:disc("Deep", at + V(0, 5.8, 0), 1.75, 0.6)
			for step = 0, 1 do
				pen:disc("Main", at + V(0, 6.4 + step * 0.7, 0), 1.2 - step * 0.5, 0.72)
			end
		end
	end)
	for index = 0, 5 do
		pen:block("Main", A(0, index * math.pi / 3, 0) * CFrame.new(0, 8.9, -2.8), V(1.1, 1, 0.9))
	end
	pen:block("Ink", V(0, 3.4, -2.86), V(1.5, 2, 0.24))
	pen:wheel("Ink", V(0, 4.4, -2.86), 0.75, 0.24)
	pen:rod("Ink", V(0, 8, 0), V(0, 13, 0), 0.12)
	pen:triangle("Fix", CFrame.new(1.3, 12, 0) * A(0, 0, rad(-90)) * CFrame.new(0, -1.2, 0), 1.8, 2.6, 0.14, rgb(238, 90, 86))
	-- Bucket and spade
	pen:disc("Fix", CFrame.new(7.6, 1, -2) * A(0, 0, rad(12)), 1.1, 1.9, rgb(90, 170, 240))
	pen:disc("Fix", CFrame.new(7.4, 2, -2) * A(0, 0, rad(12)), 1.25, 0.3, rgb(140, 204, 255))
	pen:rod("Fix", V(5.6, 0, -5), V(6.2, 3.6, -5.6), 0.16, rgb(255, 204, 72))
end

-- A deck chair.
function Shore.chair(pen, rng)
	for _, x in { -1.3, 1.3 } do
		pen:rod("Fix", V(x, 0, -2), V(x, 4.2, 1.8), 0.14, WOOD)
		pen:rod("Fix", V(x, 0, 1.6), V(x, 1.9, -0.8), 0.14, WOOD)
	end
	for index = 0, 5 do
		local t = (index + 0.5) / 6
		pen:block(if index % 2 == 0 then "Main" else "Pale", CFrame.new(0, 0.75 + t * 3.1, -1.5 + t * 3) * A(rad(46), 0, 0), V(2.4, 0.72, 0.16))
	end
	pen:body(CFrame.new(0, 1.6, 0) * A(rad(46), 0, 0), V(2.6, 0.5, 3.4))
end

-- Planks on posts, `long` studs along Z.
function Shore.pier(pen, rng, long, width, depth)
	pen:with({ Solid = true }, function()
		pen:block("Fix", V(0, -0.3, 0), V(width, 0.6, long), WOOD)
		local count = math.max(1, math.floor(long / 12))
		for index = 0, count do
			local z = -long / 2 + 1 + index * (long - 2) / count
			for side = -1, 1, 2 do
				post(pen, side * (width / 2 - 0.3), z, 1.3, -depth)
			end
		end
	end)
	for index = 1, math.floor(long / 2.4) do
		pen:block("Ink", V(0, 0.02, -long / 2 + index * 2.4), V(width, 0.05, 0.1))
	end
end

-- Landmark of the bay. Its stripes are stacked sheets; the lamp turns once the bay blooms.
function Shore.lighthouse(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 1, 0), 12, 2, rgb(226, 218, 228))
		pen:disc("Fix", V(0, 2.6, 0), 10, 1.4, rgb(240, 234, 240))
		for index = 0, 7 do
			pen:disc(if index % 2 == 0 then "Main" else "Fix", V(0, 6.3 + index * 6, 0), 7.4 - index * 0.42, 6.02, CREAM)
		end
		pen:disc("Deep", V(0, 51.9, 0), 7.2, 1.2)
		pen:disc("Deep", V(0, 62.9, 0), 5.4, 1)
		pen:disc("Main", V(0, 63.9, 0), 4.7, 1.2)
		pen:disc("Main", V(0, 65, 0), 3.4, 1.2)
		pen:disc("Main", V(0, 66.1, 0), 2, 1.2)
	end)
	pen:ball("Fix", V(0, 67.6, 0), 1, GOLD)
	pen:rod("Ink", V(0, 68, 0), V(0, 71.5, 0), 0.14)
	-- Rail of the gallery, with a gap for the slide
	pen:hoop("Ink", V(0, 55.4, 0), 6.9, 0.24, 0.24, 13, nil, rad(337.5), rad(630))
	for index = 15, 28 do
		local angle = index / 16 * math.pi * 2
		pen:rod("Ink", V(math.cos(angle) * 6.9, 52.4, math.sin(angle) * 6.9), V(math.cos(angle) * 6.9, 55.4, math.sin(angle) * 6.9), 0.1)
	end
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		pen:rod("Ink", V(math.cos(angle) * 3.9, 52.4, math.sin(angle) * 3.9), V(math.cos(angle) * 3.9, 62.6, math.sin(angle) * 3.9), 0.16)
	end
	pen:with({ Solid = true }, function()
		pen:disc("Shine", V(0, 57.4, 0), 2.6, 6.4, rgb(255, 236, 160))
	end)
	local lamp = pen:group("Spin", V(0, 57.4, 0), { Speed = 0.7 })
	for side = -1, 1, 2 do
		lamp:block("Fix", V(side * 2.5, 0, 0), V(0.7, 5.4, 3), GOLD)
	end
	lamp:point("BeamA", CFrame.new(0, 0, -2.6))
	lamp:point("BeamB", CFrame.new(0, 0, 2.6) * A(0, math.pi, 0))
	Houses.door(pen, CFrame.new(0, 3.3, -7.4), 3.4, 4.8)
	for index, turn in { 40, -50, 120, -140, 10 } do
		Houses.porthole(pen, A(0, rad(turn), 0) * CFrame.new(0, 12 + index * 7, -7.42 + (6 + index * 7) * 0.07 + 0.34), 1.05)
	end
	pen:point("Light", V(0, 57.4, 0))
end

-- Water that winds around the lighthouse, up to its gallery: a slide for both directions.
-- It stands in the same place and looks the same way as the lighthouse.
function Shore.slide(pen, rng)
	local function at(degrees, radius, y)
		return V(math.cos(rad(degrees)) * radius, y, math.sin(rad(degrees)) * radius)
	end
	local points = { at(78, 17.5, 1.1), at(123, 14.4, 6.2) }
	for index = 2, 11 do
		table.insert(points, at(78 + index * 45, 13, 1.6 + index * 4.5))
	end
	-- Inwards through the gap in the rail
	table.insert(points, at(608, 12.6, 53))
	table.insert(points, at(638, 10.4, 53.6))
	table.insert(points, at(661, 6.8, 53.6))
	Toys.stream(pen, rng, points, 5, 4.2)
	for index = 2, 11 do
		local point = points[index + 1]
		pen:rod("Ink", at(78 + index * 45, 7.4 - (point.Y - 6.3) * 0.07 - 0.4, point.Y - 2.6), point - V(0, 0.5, 0), 0.24)
	end
end

-- A buoy that nods in the water.
function Shore.buoy(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 0.5, 0), 2, 1.4)
		pen:disc("Pale", V(0, 1.6, 0), 1.6, 0.9)
		pen:disc("Main", V(0, 2.5, 0), 1.2, 0.9)
		pen:disc("Pale", V(0, 3.3, 0), 0.8, 0.8)
	end)
	pen:ball("Glow", V(0, 4.3, 0), 0.6)
	pen:point("Light", V(0, 4.3, 0))
end

-- A paper whale. Painted, it blows warm air from its back.
function Shore.whale(pen, rng)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 2.6, 0), 11, 3)
		pen:disc("Main", V(0, 5.2, 1), 9.6, 2.4)
		pen:disc("Light", V(0, 7, 2), 7.4, 1.4)
		pen:disc("Main", V(0, 2.6, 11), 8, 2.8)
		pen:disc("Main", V(0, 3, 19), 5, 2.4)
		pen:disc("Main", V(0, 4, 25), 3, 2)
	end)
	pen:disc("Pale", V(0, 0.5, -0.6), 11.3, 1.4)
	for index = -4, 4 do
		pen:block("Deep", A(0, rad(index * 11), 0) * CFrame.new(0, 0.9, -11.2), V(0.34, 1.8, 0.5))
	end
	for side = -1, 1, 2 do
		pen:wheel("Always", A(0, rad(side * -46), 0) * CFrame.new(0, 4, -10.4), 1.5, 0.8, CREAM)
		pen:wheel("Ink", A(0, rad(side * -46), 0) * CFrame.new(side * 0.1, 3.9, -10.5), 0.9, 1)
		pen:wheel("Always", A(0, rad(side * -46), 0) * CFrame.new(side * 0.1 - 0.3, 4.3, -10.6), 0.3, 1, CREAM)
		pen:egg("Deep", CFrame.new(side * 12.4, 1.8, 2) * A(0, rad(side * -24), rad(side * -14)), V(8, 1, 5))
		pen:egg("Deep", CFrame.new(side * 3.2, 5.5, 28) * A(rad(-14), rad(side * 30), rad(side * 12)), V(7.6, 0.9, 4.4))
	end
	pen:arc("Ink", CFrame.new(0, 3.4, -10.9), 3.2, 0.3, 0.4, 8, nil, math.pi * 1.15, math.pi * 1.85)
	-- The blowhole is a stove for a parasol
	pen:disc("Ink", V(0, 7.8, 2), 2.2, 0.24)
	pen.Model:SetAttribute("Height", 46)
	pen.Model:SetAttribute("Radius", 4.5)
	pen:point("Lift", V(0, 7.8, 2))
	for index = 1, 5 do
		local y = 8 + index * 3.4
		pen:hoop(if index % 2 == 0 then "Pale_Bloom" else "Light_Bloom", V(0, y, 2), 1 + index * 0.55, 0.5, 0.5, 10)
	end
end

return Shore
