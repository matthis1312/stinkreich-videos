--!nonstrict
--[[
	The things with a power. Each hue does one thing everywhere in the land:
	  Yellow Bounce   Green Grow   Blue Stream   Red Lift   Orange Rush   Violet Float
	and the springs, where the brush is filled. Springs are never grey: in a land without
	colour they are what the eye finds first.
]]
local roblox = require("@lune/roblox")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles
local Hues = Paper.Hues

local Toys = {}

local CREAM = rgb(255, 249, 234)
local WOOD = rgb(196, 142, 98)
local STONE = rgb(214, 206, 212)
local METAL = rgb(206, 212, 226)

--------------------------------------------------------------------------------
-- YELLOW: BOUNCE
--------------------------------------------------------------------------------
-- A drum. Attributes: Height (how high it throws), Radius.
function Toys.drum(pen, rng, radius)
	radius = radius or 4
	pen.Model:SetAttribute("Radius", radius * pen.S)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 1.5, 0), radius, 2.6)
		pen:disc("Deep", V(0, 0.35, 0), radius + 0.35, 0.7)
		pen:disc("Deep", V(0, 2.75, 0), radius + 0.35, 0.6)
		pen:disc("Pale", V(0, 3, 0), radius - 0.1, 0.5)
	end)
	pen:disc("Light", V(0, 3.28, 0), radius * 0.55, 0.06)
	pen:disc("Main", V(0, 3.32, 0), radius * 0.26, 0.06)
	local count = math.floor(radius * 2.6)
	for index = 1, count do
		local turn = A(0, index / count * math.pi * 2, 0)
		pen:triangle(if index % 2 == 0 then "Pale" else "Light", turn * CFrame.new(0, 0.72, -radius - 0.02), radius * 6.2 / count, 1.7, 0.24)
	end
	pen:point("Top", V(0, 3.3, 0))
end

-- A toadstool to jump on.
function Toys.mushroom(pen, rng, height, radius)
	height, radius = height or 5, radius or 4
	pen.Model:SetAttribute("Radius", radius * pen.S)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, height * 0.28, 0), radius * 0.4, height * 0.58, rgb(255, 244, 224))
		pen:disc("Fix", V(0, height * 0.66, 0), radius * 0.32, height * 0.5, rgb(255, 244, 224))
		pen:disc("Deep", V(0, height - 0.9, 0), radius * 0.98, 0.5)
		pen:disc("Main", V(0, height - 0.35, 0), radius, 0.9)
		pen:disc("Main", V(0, height + 0.45, 0), radius * 0.86, 0.8)
		pen:disc("Light", V(0, height + 1.05, 0), radius * 0.6, 0.5)
	end)
	for index = 1, 7 do
		local angle = index * 2.4 + 0.5
		local reach = radius * (if index % 2 == 0 then 0.72 else 0.93)
		local y = if index % 2 == 0 then height + 0.87 else height + 0.12
		pen:disc("Pale", V(math.cos(angle) * reach, y, math.sin(angle) * reach), radius * (0.1 + (index % 3) * 0.035), 0.14)
	end
	pen:hoop("Fix", V(0, height * 0.52, 0), radius * 0.42, 0.7, 0.3, 10, rgb(240, 222, 196))
	pen:point("Top", V(0, height + 1.3, 0))
end

--------------------------------------------------------------------------------
-- GREEN: GROW
--------------------------------------------------------------------------------
-- One step of a climbing plant: a round leaf with veins.
local function pad(pen, frame, radius)
	pen:with({ Solid = true }, function()
		pen:disc("Main_Leaf", frame, radius, 0.6)
	end)
	pen:disc("Deep_Leaf", frame * CFrame.new(0, -0.16, 0), radius + 0.35, 0.4)
	pen:block("Light_Leaf", frame * CFrame.new(0, 0.32, 0), V(radius * 1.7, 0.06, 0.34))
	for side = -1, 1, 2 do
		pen:block("Light_Leaf", frame * CFrame.new(radius * 0.3, 0.32, 0) * A(0, side * 0.8, 0) * CFrame.new(radius * 0.3, 0, 0), V(radius * 0.62, 0.06, 0.24))
		pen:block("Light_Leaf", frame * CFrame.new(-radius * 0.35, 0.32, 0) * A(0, side * 0.8, 0) * CFrame.new(radius * 0.3, 0, 0), V(radius * 0.62, 0.06, 0.24))
	end
end

--[[
	A bridge of leaves through `points` (relative to the model). Two vines carry it. Every
	leaf overlaps the next, and none is more than a step higher than the one before.
]]
function Toys.leafbridge(pen, rng, points, radius)
	radius = radius or 5
	local pieces = {}
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local count = math.max(1, math.ceil((b - a).Magnitude / (radius * 1.45)))
		for step = 0, count - 1 do
			table.insert(pieces, a:Lerp(b, step / count))
		end
	end
	table.insert(pieces, points[#points])
	for index, at in pieces do
		local ahead = (pieces[index + 1] or at) - (if pieces[index + 1] then at else pieces[index - 1])
		local turn = math.atan2(-ahead.Z, ahead.X)
		pad(pen, CFrame.new(at) * A(0, turn, 0), radius * (if index % 2 == 0 then 0.94 else 1))
	end
	for side = -1, 1, 2 do
		local last
		for index, at in pieces do
			local ahead = (pieces[index + 1] or at) - (if pieces[index + 1] then at else pieces[index - 1])
			local flat = V(ahead.X, 0, ahead.Z).Unit
			local across = V(-flat.Z, 0, flat.X) * side * (radius + 0.5)
			local point = at + across + V(0, 2.6 + (index % 2) * 0.5, 0)
			pen:rod("Deep_Leaf", at + across * 0.96 - V(0, 0.2, 0), point, 0.2)
			pen:ball("Light_Leaf", point + V(0, 0.2, 0), 0.42)
			if last then
				pen:rod("Main_Leaf", last, point, 0.17)
			end
			last = point
		end
	end
	-- The sleeping bud at each end tells what it will become
	for _, at in { points[1], points[#points] } do
		pen:egg("Main", at + V(0, 0.2, 0), V(2.2, 1, 2.2))
	end
end

-- Leaves that wind up around something round. Climbs `rise` studs with each leaf.
function Toys.leafstairs(pen, rng, radius, from, to, start, size)
	size = size or 2.9
	local steps = math.ceil((to - from) / 1.35)
	local turn = size * 1.5 / radius
	local last
	for index = 0, steps do
		local angle = (start or 0) + index * turn
		local y = from + (to - from) * index / steps
		local at = V(math.cos(angle) * radius, y, math.sin(angle) * radius)
		pen:with({ Solid = true }, function()
			pen:disc(if index % 2 == 0 then "Main_Leaf" else "Light_Leaf", at, size, 0.5)
		end)
		pen:disc("Deep_Leaf", at - V(0, 0.15, 0), size + 0.3, 0.34)
		local stem = V(math.cos(angle) * (radius - size * 0.8), y - 0.5, math.sin(angle) * (radius - size * 0.8))
		if last then
			pen:rod("Deep_Leaf", last, stem, 0.3)
		end
		last = stem
	end
	return (start or 0) + steps * turn
end

--------------------------------------------------------------------------------
-- BLUE: STREAM
--------------------------------------------------------------------------------
-- A point on a smooth curve through `points`.
local function curve(points, t)
	local count = #points - 1
	local index = math.clamp(math.floor(t * count) + 1, 1, count)
	local u = t * count - (index - 1)
	local p1, p2 = points[index], points[index + 1]
	local p0, p3 = points[index - 1] or (p1 * 2 - p2), points[index + 2] or (p2 * 2 - p1)
	return ((p1 * 2) + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u ^ 2 + (p1 * 3 - p0 - p2 * 3 + p3) * u ^ 3) * 0.5
end
Toys.curve = curve

--[[
	A ribbon of water through the air. Whoever steps on either end is carried to the other.
	The points P1, P2 ... are read by the game. `step` is the length of one piece.
]]
function Toys.stream(pen, rng, points, width, step)
	width = width or 5
	local long = 0
	for index = 1, #points - 1 do
		long += (points[index + 1] - points[index]).Magnitude
	end
	for index, point in points do
		pen:point("P" .. index, point)
	end
	local count = math.ceil(long / (step or 6))
	local last = curve(points, 0)
	for index = 1, count do
		local point = curve(points, index / count)
		local middle = (last + point) / 2
		local frame = CFrame.lookAt(middle, point)
		local length = (point - last).Magnitude + 0.7
		pen:block(if index % 2 == 0 then "Main" else "Light", frame * CFrame.new(0, -0.3, 0), V(width, 0.4, length))
		for side = -1, 1, 2 do
			pen:block("Deep", frame * CFrame.new(side * (width / 2 + 0.2), 0.1, 0), V(0.6, 1, length))
		end
		if index % 3 == 0 then
			pen:block("Pale", frame * CFrame.new(((index // 3) % 3 - 1) * width * 0.25, -0.06, 0), V(0.5, 0.1, length * 0.8))
		end
		last = point
	end
	-- A round pool at both ends to step into
	for _, at in { points[1], points[#points] } do
		pen:disc("Deep", at - V(0, 0.9, 0), width * 0.86, 1)
		pen:disc("Light", at - V(0, 0.5, 0), width * 0.7, 0.5)
		pen:disc("Main", at - V(0, 0.36, 0), width * 0.4, 0.4)
	end
end

--------------------------------------------------------------------------------
-- RED: LIFT
--------------------------------------------------------------------------------
-- A stove whose warm air carries a parasol up. Attributes: Height, Radius.
function Toys.stove(pen, rng, height, radius)
	height, radius = height or 40, radius or 4.5
	pen.Model:SetAttribute("Height", height)
	pen.Model:SetAttribute("Radius", radius)
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.6, 0), radius + 1, 1.2, STONE)
		pen:disc("Main", V(0, 1.5, 0), radius, 0.9)
	end)
	pen:hoop("Deep", V(0, 2, 0), radius - 0.5, 1, 1.1, 14)
	pen:disc("Glow", V(0, 2, 0), radius - 1, 0.3)
	for index = 0, 2 do
		pen:arc("Deep", CFrame.new(0, 2.2, 0) * A(rad(90), 0, 0), 0.8 + index, 0.3, 0.2, 5, nil, index * 2, index * 2 + 4.4)
	end
	for index = 1, 6 do
		pen:block("Ink", A(0, index * math.pi / 3, 0) * CFrame.new(0, 0.6, -radius - 0.96), V(0.9, 0.4, 0.2))
	end
	-- Rings of warm air, shown and moved by the game
	for index = 1, 4 do
		local ring = pen:group("Air", V(0, 2.5, 0), { Phase = (index - 1) / 4, Height = height })
		ring.Hue = pen.Hue
		ring.Shadow = false
		ring:hoop(if index % 2 == 0 then "Light_Bloom" else "Pale_Bloom", V(0, (index - 0.5) * height / 4, 0), radius * (0.6 + (index % 3) * 0.14), 0.36, 0.24, 9)
	end
end

--------------------------------------------------------------------------------
-- ORANGE: RUSH
--------------------------------------------------------------------------------
-- A strip with arrows, runs along −Z.
function Toys.rush(pen, rng, length, width)
	length, width = length or 24, width or 7
	pen.Model:SetAttribute("Length", length)
	pen.Model:SetAttribute("Width", width)
	pen:with({ Solid = true }, function()
		pen:block("Main", V(0, 0.08, 0), V(width, 0.26, length))
	end)
	for side = -1, 1, 2 do
		pen:block("Deep", V(side * (width / 2 - 0.25), 0.2, 0), V(0.6, 0.22, length))
	end
	local count = math.floor(length / 5)
	for index = 1, count do
		local z = length / 2 - (index - 0.5) * length / count
		for side = -1, 1, 2 do
			pen:block(if index % 2 == 0 then "Pale" else "Light", CFrame.new(side * width * 0.17, 0.24, z) * A(0, side * 0.8, 0), V(width * 0.48, 0.08, 1))
		end
	end
	-- A little arch over the start
	for side = -1, 1, 2 do
		pen:rod("Deep", V(side * (width / 2 + 0.5), 0, length / 2 - 0.6), V(side * (width / 2 + 0.5), 7, length / 2 - 0.6), 0.28)
	end
	pen:block("Main", V(0, 7.4, length / 2 - 0.6), V(width + 2, 1.4, 0.5))
	pen:triangle("Pale", CFrame.new(0, 6.95, length / 2 - 0.95), 1.8, 1, 0.2)
end

--------------------------------------------------------------------------------
-- VIOLET: FLOAT
--------------------------------------------------------------------------------
-- A moon on a stand; everything around it loses its weight. Attribute: Radius.
function Toys.moonlamp(pen, rng, radius)
	radius = radius or 20
	pen.Model:SetAttribute("Radius", radius)
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.4, 0), 2.2, 0.8)
		pen:disc("Main", V(0, 1, 0), 1.5, 0.6)
		pen:rod("Ink", V(0, 1, 0), V(0, 7, 0), 0.24)
	end)
	local middle = CFrame.new(0, 9.6, 0) * A(0, 0, rad(18))
	-- A crescent: an arc that is thick in the middle and thin at its ends
	for index = -5, 5 do
		local wide = 1.7 * math.cos(index / 5.6 * math.pi / 2) + 0.15
		pen:block("Glow", middle * A(0, 0, math.pi + index * 0.25) * CFrame.new(2.3 - wide * 0.3, 0, 0), V(wide, 0.74, 0.8))
	end
	pen:ball("Pale", (middle * CFrame.new(0.9, 0.2, 0)).Position, 0.42)
	pen:ball("Light", (middle * CFrame.new(1.7, 1.4, 0)).Position, 0.28)
	pen:arc("Main", CFrame.new(0, 9.6, 0) * A(rad(72), 0, 0), 3.9, 0.16, 0.16, 20)
	pen:ball("Main", V(3.8, 9.6, 0.6), 0.4)
	pen:point("Light", V(0, 9.6, 0))
end

--------------------------------------------------------------------------------
-- SPRINGS
--------------------------------------------------------------------------------
--[[
	A bucket of paint that never runs empty: it pours into a basin. `hue` is one of the
	three colours of the pots. Everything wet is "Always", never grey.
]]
function Toys.spring(pen, rng, hue)
	local list = Hues.List[hue]
	local paint, light, deep = list.Main, list.Light, list.Deep
	pen:with({ Solid = true }, function()
		pen:disc("Fix", V(0, 0.55, 0), 5.2, 1.1, STONE)
	end)
	pen:disc("Fix", V(0, 1.36, 0), 5, 0.6, rgb(234, 228, 234))
	pen:disc("Always", V(0, 1.55, 0), 4.3, 0.3, paint)
	pen:disc("Always", V(0.3, 1.7, -0.9), 2.2, 0.06, light)
	pen:disc("Always", V(0.4, 1.74, -1), 1.1, 0.06, paint)
	-- Paint that ran over the rim
	for index, turn in { 20, 65, 150, 200, 320 } do
		local long = 0.7 + (index % 3) * 0.3
		pen:block("Always", A(0, rad(turn), 0) * CFrame.new(0, 1.66 - long / 2, -5.1), V(0.9, long, 0.34), paint)
		pen:wheel("Always", A(0, rad(turn), 0) * CFrame.new(0, 1.66 - long, -5.1), 0.45, 0.34, paint)
	end
	-- The bucket leans over the basin from a stack of books
	pen:with({ Solid = true }, function()
		pen:block("Fix", CFrame.new(0, 1.9, 4.6) * A(0, rad(6), 0), V(5, 1.4, 3.6), rgb(226, 120, 112))
		pen:block("Fix", CFrame.new(0.2, 3.2, 4.7) * A(0, rad(-8), 0), V(4.5, 1.2, 3.2), rgb(104, 156, 214))
		pen:block("Fix", CFrame.new(-0.1, 4.3, 4.7) * A(0, rad(4), 0), V(4, 1, 3), rgb(238, 196, 100))
	end)
	pen:block("Fix", CFrame.new(0, 1.9, 4.5) * A(0, rad(6), 0), V(4.8, 1, 3.7), CREAM)
	pen:block("Fix", CFrame.new(0.2, 3.2, 4.6) * A(0, rad(-8), 0), V(4.3, 0.8, 3.3), CREAM)
	local bucket = CFrame.new(0, 7, 3.1) * A(rad(-66), 0, 0)
	pen:disc("Fix", bucket, 2, 3.6, METAL)
	pen:disc("Fix", bucket * CFrame.new(0, 1.7, 0), 2.2, 0.4, rgb(232, 236, 244))
	pen:disc("Fix", bucket * CFrame.new(0, -1.6, 0), 2.1, 0.4, rgb(176, 184, 204))
	pen:disc("Always", bucket * CFrame.new(0, 0.2, 0), 2.06, 1.3, paint)
	pen:disc("Always", bucket * CFrame.new(0, 1.84, 0), 1.9, 0.2, light)
	pen:arc("Ink", bucket * CFrame.new(0, 1.5, 0) * A(rad(-38), 0, 0), 2.3, 0.16, 0.16, 9, nil, 0, math.pi)
	-- The pouring paint
	local lip = (bucket * CFrame.new(0, 1.9, -1.5)).Position
	local points = { lip + V(0, 0.2, 0.2), lip + V(0, -0.1, -0.7), lip + V(0, -1.6, -1.2), V(0, 1.6, lip.Z - 1.3) }
	for index = 1, 3 do
		pen:strip("Always", points[index], points[index + 1], 1.9 - index * 0.2, 0.5, if index == 2 then light else paint, if index == 1 then Vector3.yAxis else Vector3.zAxis)
	end
	pen:ball("Always", points[2], 0.6, paint)
	for index = 1, 4 do
		local angle = index * 1.7
		pen:ball("Always", V(math.cos(angle) * 2.6, 1.76, math.sin(angle) * 2.2 - 0.6), 0.28 + (index % 2) * 0.16, light)
	end
	pen:point("Paint", V(0, 1.9, 0))
	pen:point("Pour", CFrame.new(points[4]))
end

--------------------------------------------------------------------------------
-- PRACTICE EASEL
--------------------------------------------------------------------------------
function Toys.easel(pen, rng)
	pen:with({ Solid = true }, function()
		for _, x in { -1.9, 1.9 } do
			pen:rod("Fix", V(x, 0, -0.5), V(x * 0.3, 8.4, 0.5), 0.2, WOOD)
		end
		pen:rod("Fix", V(0, 0, 2.6), V(0, 8.2, 0.5), 0.2, WOOD)
		pen:block("Fix", V(0, 2.1, -0.5), V(5.4, 0.34, 0.9), WOOD)
	end)
	local board = CFrame.new(0, 4.9, -0.35) * A(rad(-6), 0, 0)
	pen:block("Ink", board * CFrame.new(0, 0, 0.1), V(5.3, 5.3, 0.3))
	pen:block("Always", board * CFrame.new(0, 0, -0.06), V(5, 5, 0.3), CREAM)
	-- A sun nobody has coloured in
	pen:wheel("Main", board * CFrame.new(0, 0.1, -0.2), 1.15, 0.24)
	pen:wheel("Light", board * CFrame.new(0, 0.1, -0.24), 0.78, 0.24)
	for index = 1, 8 do
		pen:block("Main", board * CFrame.new(0, 0.1, -0.18) * A(0, 0, index * math.pi / 4) * CFrame.new(0, 1.72, 0), V(0.34, 0.66, 0.2))
	end
end

return Toys
