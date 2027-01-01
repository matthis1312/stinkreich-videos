--!nonstrict
--[[
	Everybody who lives in Tintania: the villagers, the animals that wake up when they get
	their colour back, the Blots, and the little Tintlings that follow a player around.
	All of them look to the front (−Z). Parts that move are groups: Head, ArmL, ArmR, Wing...
]]
local roblox = require("@lune/roblox")
local Paper = require("../lib/Paper")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

local Folk = {}

local CREAM = rgb(255, 250, 238)
local INK = Paper.Hues.Ink
local BLUSH = rgb(255, 150, 150)
local WOOD = rgb(196, 142, 98)
local GOLD = rgb(255, 206, 92)
local PENCIL_WOOD = rgb(246, 208, 158)

--[[
	A face on a round head of `radius`. `mood`: Happy, Sleepy, Wow, Sly.
	Eyes are groups, so that they can blink.
]]
local function face(pen, middle, radius, mood, spread)
	spread = spread or 0.36
	local eyes = pen:group("Eyes", middle * CFrame.new(0, radius * 0.06, 0), {})
	eyes.Hue = pen.Hue
	for side = -1, 1, 2 do
		local at = CFrame.new(side * radius * spread, 0, -radius * 0.9)
		eyes:egg("Ink", at, V(radius * 0.26, radius * 0.38, radius * 0.2))
		eyes:egg("Always", at * CFrame.new(-radius * 0.045, radius * 0.1, -radius * 0.08), V(radius * 0.1, radius * 0.12, radius * 0.08), CREAM)
		pen:egg("Fix", middle * CFrame.new(side * radius * 0.6, -radius * 0.24, -radius * 0.78), V(radius * 0.28, radius * 0.18, radius * 0.12), BLUSH)
	end
	if mood == "Wow" then
		pen:egg("Ink", middle * CFrame.new(0, -radius * 0.32, -radius * 0.92), V(radius * 0.2, radius * 0.26, radius * 0.14))
	else
		for step = -1, 1 do
			pen:block("Ink", middle * CFrame.new(step * radius * 0.13, -radius * (0.3 - math.abs(step) * 0.05), -radius * 0.95) * A(0, 0, rad(step * 32)), V(radius * 0.16, radius * 0.065, radius * 0.08))
		end
	end
end
Folk.face = face

--------------------------------------------------------------------------------
-- VILLAGERS
--------------------------------------------------------------------------------
local SKIN = { Light = rgb(255, 218, 186), Warm = rgb(236, 184, 142), Brown = rgb(176, 120, 86), Deep = rgb(126, 84, 66) }

--[[
	A peg doll in a coat of paper layers.
	spec: Skin, Hair, Wide, Tall, Coat = "gown" | "apron" | "tunic", plus what `dress` adds
]]
local function doll(pen, spec, dress)
	local wide, tall = spec.Wide or 1, spec.Tall or 1
	pen:with({ Solid = true }, function()
		pen:disc("Deep", V(0, 0.2, 0), 1.45 * wide, 0.4)
	end)
	pen:body(V(0, 2.4 * tall, 0), V(4.8 * tall, 2.4 * wide, 2.4 * wide), true)
	local rows = { { 1.42, "Main" }, { 1.3, "Light" }, { 1.16, "Main" }, { 1, "Main" }, { 0.86, "Deep" }, { 0.84, "Main" }, { 0.74, "Main" } }
	local y = 0.4
	for index, row in rows do
		local high = (if index == 5 then 0.26 else 0.5) * tall
		pen:disc(row[2], V(0, y + high / 2, 0), row[1] * wide, high + 0.02)
		y += high
	end
	pen:disc("Fix", V(0, y + 0.08, 0), 0.34, 0.3, spec.Skin)
	if spec.Coat == "apron" then
		for index = 0, 2 do
			pen:block("Fix", CFrame.new(0, (0.9 + index * 0.52) * tall, -(1.36 - index * 0.14) * wide), V((1.5 - index * 0.2) * wide, 0.54 * tall, 0.24), CREAM)
		end
	elseif spec.Coat == "gown" then
		for index = 0, 2 do
			pen:ball("Fix", V(0, (0.75 + index * 0.62) * tall, -(1.42 - index * 0.16) * wide), 0.14, GOLD)
		end
	end
	local head = pen:group("Head", V(0, y + 0.95, 0), {})
	head.Hue = pen.Hue
	head:ball("Fix", V(0, 0, 0), 1, spec.Skin)
	face(head, CFrame.new(), 1, spec.Mood)
	head:egg("Fix", V(0, -0.08, -1), V(0.24, 0.22, 0.3), spec.Skin:Lerp(rgb(236, 120, 100), 0.3))
	local arms = {}
	for side = -1, 1, 2 do
		local arm = pen:group(if side < 0 then "ArmR" else "ArmL", CFrame.new(side * 0.78 * wide, y - 0.4, 0) * A(0, 0, rad(side * 26)), {})
		arm.Hue = pen.Hue
		arm:rod("Deep", V(0, 0.05, 0), V(0, -1.5 * tall, 0), 0.27)
		arm:disc("Light", V(0, -1.38 * tall, 0), 0.34, 0.22)
		arm:ball("Fix", V(0, -1.72 * tall, 0), 0.3, spec.Skin)
		arms[side] = arm
	end
	dress(head, arms[-1], arms[1], y)
end

local Villagers = {}
Folk.Villagers = Villagers

-- Teaches new painters. His hat is the tip of a pencil.
function Villagers.Quill(pen)
	local beard = rgb(244, 240, 246)
	doll(pen, { Skin = SKIN.Light, Coat = "gown", Tall = 1.16 }, function(head, right)
		head:disc("Main", V(0, 0.74, 0), 1.16, 0.3)
		for index, row in { { 0.96, "Fix" }, { 0.76, "Fix" }, { 0.56, "Fix" }, { 0.36, "Main" }, { 0.16, "Main" } } do
			head:disc(row[2], CFrame.new(index * 0.03, 0.74 + index * 0.42, 0), row[1], 0.43, PENCIL_WOOD)
		end
		for side = -1, 1, 2 do
			head:egg("Fix", CFrame.new(side * 0.34, -0.3, -0.98) * A(0, 0, rad(side * -24)), V(0.72, 0.28, 0.24), beard)
			head:egg("Fix", CFrame.new(side * 0.36, 0.42, -0.94) * A(0, 0, rad(side * 14)), V(0.44, 0.16, 0.16), beard)
			head:ball("Fix", V(side * 0.92, 0.1, 0.12), 0.34, beard)
		end
		head:egg("Fix", V(0, -0.86, -0.66), V(1.1, 1.3, 0.6), beard)
		head:egg("Fix", V(0, -1.5, -0.62), V(0.6, 0.9, 0.4), beard)
		-- A pencil as tall as himself
		right:rod("Light", V(0, 1.9, -0.5), V(0, -2.6, -0.5), 0.18)
		right:rod("Fix", V(0, -2.6, -0.5), V(0, -2.95, -0.5), 0.12, PENCIL_WOOD)
		right:rod("Fix", V(0, 1.9, -0.5), V(0, 2.15, -0.5), 0.2, rgb(206, 212, 226))
		right:rod("Fix", V(0, 2.15, -0.5), V(0, 2.5, -0.5), 0.19, rgb(255, 150, 160))
	end)
end

-- Runs the Atelier.
function Villagers.Palette(pen)
	local hair = rgb(86, 52, 74)
	doll(pen, { Skin = SKIN.Warm, Coat = "gown", Tall = 1.08, Wide = 0.96 }, function(head, right, left)
		head:ball("Fix", V(0, 0.16, 0.22), 1.06, hair)
		head:egg("Fix", CFrame.new(-0.3, 0.66, -0.5) * A(0, 0, rad(24)), V(1.3, 0.6, 0.9), hair)
		for side = -1, 1, 2 do
			head:ball("Fix", V(side * 0.95, -0.42, 0.24), 0.42, hair)
			head:ball("Fix", V(side * 1, -0.66, -0.06), 0.16, GOLD)
		end
		-- Beret
		head:disc("Deep", CFrame.new(0.16, 0.92, 0.06) * A(0, 0, rad(-12)), 0.9, 0.24)
		head:egg("Main", CFrame.new(0.34, 1.14, 0.06) * A(0, 0, rad(-12)), V(2.5, 0.62, 2.3))
		head:rod("Deep", V(0.4, 1.4, 0.06), V(0.46, 1.66, 0.06), 0.08)
		-- Palette and brush
		local plate = CFrame.new(-0.1, -1.9, -0.62) * A(rad(-52), rad(18), 0)
		left:egg("Fix", plate, V(1.9, 1.4, 0.16), WOOD)
		for index, color in { rgb(238, 76, 86), rgb(255, 204, 52), rgb(52, 146, 240), rgb(74, 188, 98), rgb(148, 98, 232) } do
			local angle = index * 1.05 + 0.3
			left:egg("Fix", plate * CFrame.new(math.cos(angle) * 0.6, math.sin(angle) * 0.42, -0.1), V(0.3, 0.26, 0.14), color)
		end
		right:rod("Fix", V(0, -1.9, 0.1), V(0, -1.7, -1.3), 0.07, WOOD)
		right:egg("Glow", CFrame.new(0, -1.68, -1.5) * A(rad(-8), 0, 0), V(0.22, 0.22, 0.5))
	end)
end

-- Bakes, and sells buns.
function Villagers.Crumb(pen)
	local brown = rgb(150, 92, 62)
	doll(pen, { Skin = SKIN.Light, Coat = "apron", Wide = 1.24, Tall = 0.98 }, function(head, right, left)
		head:disc("Fix", V(0, 0.84, 0), 0.9, 0.5, CREAM)
		for index = 1, 5 do
			local angle = index * math.pi * 2 / 5
			head:ball("Fix", V(math.cos(angle) * 0.55, 1.5, math.sin(angle) * 0.55), 0.6, CREAM)
		end
		head:ball("Fix", V(0, 1.8, 0), 0.62, CREAM)
		for side = -1, 1, 2 do
			head:egg("Fix", CFrame.new(side * 0.3, -0.24, -1) * A(0, 0, rad(side * 22)), V(0.64, 0.3, 0.24), brown)
			head:ball("Fix", V(side * 0.92, 0.2, 0.3), 0.36, brown)
		end
		-- A tray of buns
		left:disc("Fix", V(-0.5, -1.86, -0.6), 0.9, 0.12, rgb(206, 212, 226))
		for index = 1, 4 do
			left:egg("Fix", V(-0.5 + math.cos(index * 1.6) * 0.42, -1.64, -0.6 + math.sin(index * 1.6) * 0.42), V(0.56, 0.4, 0.56), rgb(228, 160, 90))
		end
	end)
end

-- A child whose kite has lost its colour.
function Villagers.Pip(pen)
	local hair = rgb(226, 140, 66)
	doll(pen, { Skin = SKIN.Light, Coat = "tunic", Tall = 0.76, Wide = 0.82, Mood = "Wow" }, function(head, right)
		head:ball("Fix", V(0, 0.2, 0.16), 1.03, hair)
		for index = -1, 1 do
			head:egg("Fix", CFrame.new(index * 0.4, 0.78, -0.62) * A(rad(-20), 0, rad(index * -26)), V(0.44, 0.6, 0.3), hair)
		end
		head:disc("Main", V(0, 1, 0.1), 0.92, 0.26)
		head:egg("Main", V(0, 1.1, 0.1), V(1.8, 0.9, 1.8))
		head:egg("Deep", CFrame.new(0, 0.98, -0.86) * A(rad(8), 0, 0), V(1.3, 0.14, 1))
		head:ball("Light", V(0, 1.58, 0.1), 0.18)
		right:wheel("Fix", V(0, -1.36, -0.3), 0.3, 0.24, WOOD)
	end)
end

-- Knows the bay.
function Villagers.Fold(pen)
	local beard = rgb(236, 232, 240)
	doll(pen, { Skin = SKIN.Brown, Coat = "gown", Tall = 1.06, Wide = 1.1 }, function(head, right, left)
		-- The hat is a folded boat
		for side = -1, 1, 2 do
			head:_part("Part", if side < 0 then "Light" else "Main", CFrame.new(0, 1, side * 0.5) * A(rad(side * -20), 0, 0), V(2.1, 0.74, 0.14))
			head:triangle(if side < 0 then "Light" else "Main", CFrame.new(side * 1.05, 0.72, 0) * A(0, 0, rad(side * -18)), 0.7, 0.8, 0.7)
		end
		head:triangle("Main", CFrame.new(0, 1.1, 0), 1.7, 1.2, 0.3)
		head:egg("Fix", V(0, -0.66, -0.5), V(1.7, 1.3, 1), beard)
		head:egg("Fix", V(0, -0.24, -0.98), V(0.9, 0.24, 0.2), beard)
		for side = -1, 1, 2 do
			head:ball("Fix", V(side * 0.88, -0.2, 0), 0.4, beard)
		end
		-- A spyglass
		right:rod("Fix", V(0, -1.9, 0.1), V(0, -1.9, -0.8), 0.17, GOLD)
		right:rod("Fix", V(0, -1.9, -0.7), V(0, -1.9, -1.4), 0.23, WOOD)
		right:rod("Fix", V(0, -1.9, -1.35), V(0, -1.9, -1.5), 0.28, GOLD)
	end)
end

-- Sews the patches of the hills together.
function Villagers.Stitch(pen)
	local hair = rgb(214, 208, 222)
	doll(pen, { Skin = SKIN.Deep, Coat = "apron", Tall = 0.9, Wide = 1.12 }, function(head, right, left)
		head:ball("Fix", V(0, 0.18, 0.16), 1.05, hair)
		head:ball("Fix", V(0, 1.28, 0.2), 0.56, hair)
		head:rod("Fix", V(-0.9, 1.5, 0.1), V(0.9, 1.1, 0.1), 0.06, rgb(206, 214, 228))
		head:ball("Main", V(-0.92, 1.5, 0.1), 0.15)
		for side = -1, 1, 2 do
			head:arc("Ink", CFrame.new(side * 0.37, 0.05, -1.04), 0.3, 0.05, 0.05, 10)
		end
		-- A shawl and her needle with its thread
		head:disc("Pale", V(0, -1, 0), 1.02, 0.3)
		head:disc("Light", V(0, -1.2, 0), 1.2, 0.2)
		right:rod("Fix", V(0, -0.9, -0.5), V(0, -2.9, -0.5), 0.07, rgb(206, 214, 228))
		left:ball("Light", V(0, -2, -0.2), 0.44)
		left:hoop("Main", CFrame.new(0, -2, -0.2) * A(0.5, 0, 0.4), 0.42, 0.08, 0.1, 10)
		left:hoop("Deep", CFrame.new(0, -2, -0.2) * A(-0.7, 0, -0.3), 0.42, 0.08, 0.1, 10)
	end)
end

-- Lives among the stars.
function Villagers.Orbit(pen)
	local hair = rgb(92, 84, 140)
	doll(pen, { Skin = SKIN.Warm, Coat = "gown", Tall = 1.1, Wide = 0.94 }, function(head, right)
		for index = 1, 7 do
			local angle = rad(index * 30 - 30)
			head:ball("Fix", V(math.cos(angle) * 0.86, 0.26 + math.sin(angle) * 0.3, 0.34 + math.sin(angle) * 0.2), 0.42, hair)
		end
		head:hoop("Glow", CFrame.new(0, 0.5, 0) * A(0, 0, rad(16)), 1.62, 0.32, 0.1, 18)
		head:disc("Main", V(0, 0.78, 0), 1, 0.3)
		for index = 1, 4 do
			head:disc(if index % 2 == 0 then "Light" else "Main", CFrame.new(index * 0.05, 0.84 + index * 0.4, 0.04 * index), 0.94 - index * 0.2, 0.42)
		end
		head:ball("Shine", V(0.26, 2.66, 0.16), 0.24, GOLD)
		for side = -1, 1, 2 do
			head:arc("Fix", CFrame.new(side * 0.36, 0.05, -1.03), 0.29, 0.06, 0.05, 8, GOLD)
		end
		right:rod("Fix", V(0, -1, -0.3), V(0, -2.9, -0.3), 0.08, WOOD)
		right:ball("Shine", V(0, -0.84, -0.3), 0.26, GOLD)
	end)
end

-- Grinds the wind and the grain of the meadows.
function Villagers.Poppy(pen)
	local hair = rgb(232, 176, 76)
	doll(pen, { Skin = SKIN.Light, Coat = "apron", Tall = 1, Wide = 1 }, function(head, right, left)
		head:ball("Fix", V(0, 0.16, 0.18), 1.04, hair)
		for side = -1, 1, 2 do
			for index = 1, 3 do
				head:ball("Fix", V(side * (0.92 + index * 0.06), -0.2 - index * 0.4, 0.1), 0.34 - index * 0.04, hair)
			end
			head:ball("Main", V(side * 1.1, -1.66, 0.1), 0.18)
		end
		head:disc("Fix", CFrame.new(0, 0.78, 0.06) * A(rad(-6), 0, 0), 1.8, 0.16, rgb(250, 220, 140))
		head:disc("Fix", CFrame.new(0, 1.02, 0.08) * A(rad(-6), 0, 0), 0.9, 0.5, rgb(244, 206, 120))
		head:disc("Main", CFrame.new(0, 0.9, 0.08) * A(rad(-6), 0, 0), 0.95, 0.18)
		for index = 1, 4 do
			head:ball("Fix", V(0.6 + math.cos(index * 1.57) * 0.2, 1, -0.74 + math.sin(index * 1.57) * 0.16), 0.2, rgb(238, 76, 86))
		end
		head:ball("Ink", V(0.6, 1.1, -0.8), 0.12)
		for index = -1, 1 do
			left:rod("Fix", V(0, -2.3, -0.2), V(index * 0.3, -0.7, -0.5), 0.06, rgb(244, 206, 120))
			left:egg("Fix", V(index * 0.34, -0.5, -0.54), V(0.24, 0.6, 0.24), rgb(250, 214, 110))
		end
	end)
end

-- Collects Tintlings. Covered in paint from head to toe.
function Villagers.Smudge(pen)
	local hair = rgb(70, 128, 122)
	doll(pen, { Skin = SKIN.Brown, Coat = "tunic", Tall = 0.86, Wide = 0.94 }, function(head, right, left)
		head:ball("Fix", V(0, 0.2, 0.18), 1.02, hair)
		for index = 1, 7 do
			local angle = rad(index * 26 - 14)
			head:egg("Fix", CFrame.new(math.cos(angle) * 0.72, 0.5 + math.sin(angle) * 0.62, 0) * A(0, 0, angle - math.pi / 2), V(0.5, 0.9, 0.5), hair)
		end
		-- Goggles pushed up
		head:disc("Ink", CFrame.new(0, 0.62, 0) * A(rad(-14), 0, 0), 1.06, 0.18)
		for side = -1, 1, 2 do
			head:wheel("Fix", CFrame.new(side * 0.36, 0.66, -0.98) * A(rad(20), 0, 0), 0.32, 0.3, GOLD)
			head:wheel("Glow", CFrame.new(side * 0.36, 0.66, -1.06) * A(rad(20), 0, 0), 0.23, 0.24)
		end
		head:egg("Fix", V(0.5, -0.5, -0.76), V(0.36, 0.28, 0.14), rgb(52, 146, 240))
		head:egg("Fix", V(-0.2, 0.34, -0.96), V(0.24, 0.2, 0.1), rgb(238, 76, 86))
		-- A net to play with
		right:rod("Fix", V(0, -0.3, -0.4), V(0, -3, -0.4), 0.09, WOOD)
		right:arc("Ink", CFrame.new(0, 0.3, -0.4), 0.6, 0.08, 0.08, 10)
		right:egg("Always", V(0, 0.2, -0.1), V(1.06, 1.06, 0.7), CREAM)
	end)
end

Folk.VillagerNames = { "Quill", "Palette", "Crumb", "Pip", "Fold", "Stitch", "Orbit", "Poppy", "Smudge" }

--------------------------------------------------------------------------------
-- ANIMALS. They sleep until they are painted.
--------------------------------------------------------------------------------
function Folk.snail(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 1.9 * size, 0.5 * size), 0.01, 0.01)
		pen:wheel("Main", CFrame.new(0, 1.95 * size, 0.5 * size) * A(0, rad(90), 0), 1.75 * size, 1.5 * size)
	end)
	local shell = CFrame.new(0, 1.95 * size, 0.5 * size) * A(0, rad(90), 0)
	pen:wheel("Deep", shell, 1.36 * size, 1.66 * size)
	pen:wheel("Light", shell * CFrame.new(0.1 * size, 0, 0), 0.98 * size, 1.8 * size)
	pen:wheel("Deep", shell * CFrame.new(0.2 * size, 0, 0), 0.6 * size, 1.92 * size)
	pen:wheel("Pale", shell * CFrame.new(0.26 * size, 0, 0), 0.28 * size, 2.02 * size)
	local skin = rgb(255, 224, 170)
	pen:egg("Fix", V(0, 0.42 * size, 0.1 * size), V(1.7, 0.95, 5) * size, skin)
	local head = pen:group("Head", V(0, 0.9 * size, -2 * size), {})
	head.Hue = pen.Hue
	head:egg("Fix", V(0, 0.4 * size, 0), V(1.4, 1.6, 1.3) * size, skin)
	face(head, CFrame.new(0, 0.5 * size, 0), 0.66 * size)
	for side = -1, 1, 2 do
		head:rod("Fix", V(side * 0.3, 1, 0) * size, V(side * 0.5, 1.8, -0.1) * size, 0.1 * size, skin)
		head:ball("Main", V(side * 0.52, 1.9, -0.1) * size, 0.2 * size)
	end
end

function Folk.bee(pen, rng, size)
	local body = pen:group("Flight", V(0, 3.4 * size, 0), {})
	body.Hue = pen.Hue
	body:egg("Main", V(0, 0, 0), V(1.7, 1.7, 2.5) * size)
	for index = 0, 1 do
		body:wheel("Ink", V(0, 0, (0.1 + index * 0.62) * size), (0.86 - index * 0.12) * size, 0.3 * size)
	end
	body:ball("Light", V(0, 0.14, -1.24) * size, 0.72 * size)
	face(body, CFrame.new(0, 0.14 * size, -1.24 * size), 0.72 * size)
	body:egg("Ink", V(0, 0, 1.36) * size, V(0.24, 0.24, 0.6) * size)
	for side = -1, 1, 2 do
		body:rod("Ink", V(side * 0.24, 0.7, -1.3) * size, V(side * 0.46, 1.3, -1.6) * size, 0.05 * size)
		body:ball("Ink", V(side * 0.46, 1.3, -1.6) * size, 0.1 * size)
		local wing = body:group(if side < 0 then "WingR" else "WingL", CFrame.new(side * 0.5 * size, 0.7 * size, -0.1 * size), { Side = side })
		wing:egg("Pale", CFrame.new(side * 0.9 * size, 0.24 * size, 0.1 * size) * A(0, rad(side * 24), rad(side * 16)), V(1.9, 0.1, 1.1) * size)
	end
	pen:disc("Deep", V(0, 0.14, 0), 0.7 * size, 0.28)
	pen:rod("Ink", V(0, 0.2, 0), V(0, 2.6 * size, 0), 0.05)
end

function Folk.crab(pen, rng, size)
	pen:with({ Solid = true }, function()
		pen:disc("Main", V(0, 1.1 * size, 0), 1.5 * size, 0.8 * size)
	end)
	pen:disc("Light", V(0, 1.56 * size, 0.1 * size), 1.15 * size, 0.3 * size)
	pen:disc("Deep", V(0, 0.66 * size, 0), 1.3 * size, 0.3 * size)
	for side = -1, 1, 2 do
		for index = -1, 1 do
			pen:rod("Deep", V(side * 1.2, 0.8, index * 0.6) * size, V(side * 2.1, 0, index * 0.9) * size, 0.13 * size)
		end
		pen:rod("Ink", V(side * 0.5, 1.5, -1) * size, V(side * 0.6, 2.1, -1.1) * size, 0.08 * size)
		pen:ball("Always", V(side * 0.6, 2.3, -1.1) * size, 0.34 * size, CREAM)
		pen:ball("Ink", V(side * 0.58, 2.32, -1.34) * size, 0.18 * size)
		local claw = pen:group(if side < 0 then "ArmR" else "ArmL", V(side * 1.5, 1.1, -0.9) * size, {})
		claw.Hue = pen.Hue
		claw:rod("Main", V(0, 0, 0), V(side * 0.5, 0.3, -0.8) * size, 0.2 * size)
		claw:egg("Main", CFrame.new(V(side * 0.6, 0.5, -1.3) * size) * A(rad(30), 0, 0), V(0.9, 1.1, 1.1) * size)
		claw:egg("Light", CFrame.new(V(side * 0.3, 1.1, -1.6) * size) * A(rad(20), 0, rad(side * 20)), V(0.34, 1, 0.5) * size)
		claw:egg("Light", CFrame.new(V(side * 0.9, 1.1, -1.5) * size) * A(rad(20), 0, rad(side * -20)), V(0.34, 1, 0.5) * size)
	end
	for step = -1, 1 do
		pen:block("Ink", CFrame.new(V(step * 0.22, 1 - math.abs(step) * -0.06, -1.48) * size) * A(0, 0, rad(step * 24)), V(0.24, 0.08, 0.14) * size)
	end
end

function Folk.butterfly(pen, rng, size)
	local body = pen:group("Flight", V(0, 3.2 * size, 0), {})
	body.Hue = pen.Hue
	body:egg("Ink", V(0, 0, 0), V(0.34, 0.34, 2.2) * size)
	body:ball("Ink", V(0, 0.1, -1.1) * size, 0.3 * size)
	for side = -1, 1, 2 do
		body:rod("Ink", V(side * 0.08, 0.2, -1.2) * size, V(side * 0.5, 0.7, -1.9) * size, 0.04 * size)
		local wing = body:group(if side < 0 then "WingR" else "WingL", CFrame.new(side * 0.12 * size, 0.06 * size, 0), { Side = side })
		wing:egg("Main", CFrame.new(V(side * 1.3, 0, -0.6) * size) * A(0, rad(side * 28), 0), V(2.5, 0.12, 1.9) * size)
		wing:egg("Light", CFrame.new(V(side * 0.95, 0, 0.8) * size) * A(0, rad(side * -34), 0), V(1.8, 0.12, 1.4) * size)
		wing:egg("Pale", CFrame.new(V(side * 1.5, 0.03, -0.7) * size), V(1, 0.12, 0.8) * size)
		wing:egg("Deep", CFrame.new(V(side * 1.05, 0.03, 0.9) * size), V(0.6, 0.12, 0.6) * size)
	end
	pen:disc("Deep", V(0, 0.14, 0), 0.6 * size, 0.28)
	pen:rod("Ink", V(0, 0.2, 0), V(0, 3 * size, 0), 0.05)
end

-- An origami crane.
function Folk.crane(pen, rng, size)
	local body = pen:group("Flight", V(0, 4 * size, 0), {})
	body.Hue = pen.Hue
	body:wedge("Main", CFrame.new(0, 0, 0.5 * size), V(0.7, 1.1, 1.9) * size)
	body:wedge("Light", CFrame.new(0, 0, -0.9 * size) * A(0, math.pi, 0), V(0.7, 1.1, 1) * size)
	body:strip("Main", V(0, 0, -1) * size, V(0, 1.7, -2.5) * size, 0.3 * size, 0.24 * size)
	body:wedge("Deep", CFrame.new(V(0, 1.72, -2.9) * size) * A(rad(-20), 0, 0), V(0.3, 0.36, 1) * size)
	body:strip("Deep", V(0, 0.1, 1.2) * size, V(0, 1.5, 3) * size, 0.36 * size, 0.2 * size)
	for side = -1, 1, 2 do
		local wing = body:group(if side < 0 then "WingR" else "WingL", CFrame.new(side * 0.3 * size, 0.3 * size, 0), { Side = side })
		wing:_part("Part", "Light", CFrame.new(V(side * 0.9, 0.3, 0) * size) * A(0, 0, rad(side * 18)), V(1.8, 0.1, 1.9) * size)
		wing:_part("WedgePart", "Pale", CFrame.new(V(side * 2.5, 0.84, 0) * size) * A(0, 0, rad(side * 18)) * A(0, side * math.pi / 2, math.pi / 2), V(0.1, 1.9, 1.7) * size)
	end
	pen:disc("Deep", V(0, 0.14, 0), 0.7 * size, 0.28)
	pen:rod("Ink", V(0, 0.2, 0), V(0, 3.7 * size, 0), 0.05)
end

--------------------------------------------------------------------------------
-- BLOTS
--------------------------------------------------------------------------------
--[[
	A drop of spilled ink with an appetite for colour. Parts called Skin take the colour it
	has drunk, or its new hue once it has become a friend.
]]
function Folk.blot(pen, size)
	local S = size or 1
	local body = pen:group("Head", V(0, 0, 0), {})
	body:egg("Skin", V(0, 1.1, 0) * S, V(2.9, 2.2, 2.9) * S, INK)
	body:egg("Skin", V(0, 1.9, 0.05) * S, V(2, 1.9, 2) * S, INK)
	body:egg("Skin", CFrame.new(V(0.12, 2.9, 0.1) * S) * A(0, 0, rad(-16)), V(0.9, 1.4, 0.9) * S, INK)
	body:egg("Skin", CFrame.new(V(0.42, 3.5, 0.12) * S) * A(0, 0, rad(-42)), V(0.42, 0.8, 0.42) * S, INK)
	body:egg("Sheen", CFrame.new(V(-0.62, 2.1, -0.5) * S) * A(0, 0, rad(-28)), V(0.24, 0.6, 0.2) * S, rgb(128, 118, 168))
	local eyes = body:group("Eyes", V(0, 1.72, -0.9) * S, {})
	for side = -1, 1, 2 do
		eyes:egg("Always", V(side * 0.48, 0, 0) * S, V(0.86, 1.04, 0.5) * S, CREAM)
		eyes:egg("Ink", V(side * 0.42, -0.06, -0.2) * S, V(0.42, 0.56, 0.26) * S)
		eyes:ball("Always", V(side * 0.42 - 0.1, 0.12, -0.32) * S, 0.08 * S, CREAM)
	end
	-- A mouth that wants more
	body:egg("Tongue", CFrame.new(V(0, 0.96, -1.34) * S), V(0.8, 0.3, 0.3) * S, rgb(238, 110, 140))
	for index = 1, 5 do
		local angle = index * math.pi * 2 / 5 + 0.3
		body:egg("Skin", V(math.cos(angle) * 1.35, 0.3, math.sin(angle) * 1.35) * S, V(0.9, 0.6, 0.9) * S, INK)
	end
end

-- The one that emptied the great inkwell.
function Folk.greatblot(pen)
	local body = pen:group("Head", V(0, 0, 0), {})
	body:egg("Skin", V(0, 6, 0), V(25, 13, 25), INK)
	body:egg("Skin", V(0, 12, 0.6), V(20, 14, 20), INK)
	body:egg("Skin", V(0, 18.6, 0.8), V(14, 12, 14), INK)
	for index = 1, 9 do
		local angle = index * math.pi * 2 / 9
		body:egg("Skin", V(math.cos(angle) * 11.4, 2 + index % 2, math.sin(angle) * 11.4), V(7, 5 + index % 3, 7), INK)
	end
	-- A crown of drips that stand up instead of falling
	for index = 1, 7 do
		local angle = index * math.pi * 2 / 7
		local out = V(math.cos(angle), 0, math.sin(angle))
		body:egg("Skin", CFrame.new(out * 4.6 + V(0, 24.2, 0.8)) * A(math.sin(angle) * 0.4, 0, -math.cos(angle) * 0.4), V(2.2, 6.4, 2.2), INK)
		body:ball("Gem", out * 5.8 + V(0, 27.4, 0.8), 0.9, GOLD)
	end
	local eyes = body:group("Eyes", V(0, 18.4, -5.6), {})
	for side = -1, 1, 2 do
		eyes:egg("Always", V(side * 2.9, 0, 0), V(4.8, 5.6, 2.6), CREAM)
		eyes:egg("Ink", V(side * 2.6, -0.3, -1.1), V(2.3, 3, 1.2))
		eyes:ball("Always", V(side * 2.6 - 0.6, 0.7, -1.7), 0.44, CREAM)
	end
	-- The mark on its belly shows which colour it cannot stand right now
	local belly = CFrame.new(0, 8.8, -11) * A(rad(24), 0, 0)
	body:wheel("Mark", belly * CFrame.new(0, 0, -1.1), 4.1, 0.5, CREAM)
	body:wheel("Ink", belly * CFrame.new(0, 0, -0.4), 4.7, 1.4)
	body:egg("Tongue", V(0, 14.6, -8.3), V(5.4, 1.9, 2), rgb(238, 110, 140))
	body:point("Mark", belly * CFrame.new(0, 0, -1.6))
	for side = -1, 1, 2 do
		local arm = body:group(if side < 0 then "ArmR" else "ArmL", V(side * 9.4, 13, -1), {})
		arm:egg("Skin", CFrame.new(side * 3, -1.4, -0.6) * A(0, 0, rad(side * -40)), V(8, 4.4, 4.4), INK)
		arm:egg("Skin", CFrame.new(side * 5.6, -4.4, -1.4) * A(0, 0, rad(side * -74)), V(7, 4, 4), INK)
		for index = -1, 1 do
			arm:egg("Skin", V(side * 6.4, -8, -1.6 + index * 1.5), V(1.9, 3.4, 1.6), INK)
		end
	end
end

--------------------------------------------------------------------------------
-- TINTLINGS
--------------------------------------------------------------------------------
--[[
	spec: Body, Belly (colours), Shape = round | tall | wide | drop, Ears, Extra, Mood
	About two studs tall, made of very few parts: many players, many Tintlings.
]]
function Folk.tintling(pen, spec)
	local body = spec.Body
	local sizes = { round = V(2, 1.9, 1.9), tall = V(1.6, 2.4, 1.6), wide = V(2.5, 1.6, 1.9), drop = V(2, 1.8, 2) }
	local size = sizes[spec.Shape or "round"]
	local y = size.Y / 2
	pen:egg("Fix", V(0, y, 0), size, body)
	if spec.Belly then
		pen:egg("Fix", V(0, y * 0.72, -size.Z * 0.16), V(size.X * 0.72, size.Y * 0.62, size.Z * 0.76), spec.Belly)
	end
	local top = size.Y
	local accent = spec.Accent or spec.Belly or body
	if spec.Shape == "drop" then
		pen:egg("Fix", CFrame.new(0.08, top + 0.14, 0) * A(0, 0, rad(-10)), V(0.9, 1.3, 0.9), body)
		pen:egg("Fix", CFrame.new(0.3, top + 0.72, 0) * A(0, 0, rad(-34)), V(0.36, 0.7, 0.36), body)
	end
	if spec.Ears == "cat" then
		for side = -1, 1, 2 do
			pen:triangle("Fix", CFrame.new(side * size.X * 0.3, top - 0.34, 0) * A(0, 0, rad(side * -18)), 0.8, 0.9, 0.34, body)
			pen:triangle("Fix", CFrame.new(side * size.X * 0.3, top - 0.28, -0.1) * A(0, 0, rad(side * -18)), 0.44, 0.56, 0.3, accent)
		end
	elseif spec.Ears == "bunny" then
		for side = -1, 1, 2 do
			pen:egg("Fix", CFrame.new(side * 0.42, top + 0.7, 0.1) * A(0, 0, rad(side * -12)), V(0.5, 1.8, 0.4), body)
			pen:egg("Fix", CFrame.new(side * 0.42, top + 0.7, -0.06) * A(0, 0, rad(side * -12)), V(0.26, 1.3, 0.3), accent)
		end
	elseif spec.Ears == "bear" then
		for side = -1, 1, 2 do
			pen:wheel("Fix", V(side * size.X * 0.36, top - 0.12, 0), 0.4, 0.34, body)
			pen:wheel("Fix", V(side * size.X * 0.36, top - 0.12, -0.06), 0.22, 0.34, accent)
		end
	elseif spec.Ears == "horn" then
		for index = 0, 2 do
			pen:disc("Shine", V(0, top + 0.02 + index * 0.34, -0.3), 0.3 - index * 0.09, 0.36, accent)
		end
	end
	local extra = spec.Extra
	if extra == "leaf" then
		pen:rod("Fix", V(0, top - 0.1, 0), V(0.1, top + 0.5, 0), 0.07, rgb(86, 160, 84))
		for side = -1, 1, 2 do
			pen:egg("Fix", CFrame.new(side * 0.44 + 0.1, top + 0.62, 0) * A(0, 0, rad(side * 24)), V(0.9, 0.12, 0.46), rgb(124, 200, 92))
		end
	elseif extra == "flower" then
		for index = 1, 5 do
			local angle = index * math.pi * 2 / 5
			pen:egg("Fix", V(math.cos(angle) * 0.42, top + 0.12, math.sin(angle) * 0.42), V(0.56, 0.2, 0.56), accent)
		end
		pen:ball("Fix", V(0, top + 0.2, 0), 0.22, GOLD)
	elseif extra == "sun" then
		for index = 0, 7 do
			pen:triangle("Shine", CFrame.new(0, y, 0.3) * A(0, 0, index * math.pi / 4) * CFrame.new(0, size.Y * 0.5, 0), 0.5, 0.66, 0.2, accent)
		end
	elseif extra == "stripes" then
		for index = -1, 1 do
			local height = y + index * 0.42
			local reach = math.sqrt(math.max(0, 1 - ((height - y) / (size.Y / 2)) ^ 2)) * size.X / 2
			pen:disc("Fix", V(0, height, 0.06), reach + 0.03, 0.2, accent)
		end
	elseif extra == "dots" then
		for index = 1, 7 do
			local angle = index * 2.4
			local lift = -0.5 + index * 0.16
			local round = math.sqrt(1 - (lift) ^ 2 * 0.9)
			pen:ball("Fix", V(math.cos(angle) * size.X * 0.45 * round, y + lift * size.Y * 0.5, math.sin(angle) * size.Z * 0.4 * round + 0.2), 0.2, accent)
		end
	elseif extra == "cloud" then
		for index = 1, 5 do
			local angle = index * math.pi * 2 / 5
			pen:ball("Fix", V(math.cos(angle) * 0.86, y - 0.3, math.sin(angle) * 0.6 + 0.16), 0.62, body)
		end
	elseif extra == "moon" then
		for index = -2, 2 do
			pen:block("Shine", CFrame.new(0, top + 0.72, 0) * A(0, 0, math.pi * 1.25 + index * 0.5) * CFrame.new(0.5, 0, 0), V(0.3 - math.abs(index) * 0.1, 0.3, 0.24), accent)
		end
	elseif extra == "quilt" then
		for _, index in { 0, 1, 2, 4, 5 } do -- not over the face
			pen:block("Fix", CFrame.new(0, y, 0.04) * A(0, index * math.pi / 3, 0) * CFrame.new(0, (index % 2) * 0.4 - 0.2, size.Z * 0.46), V(0.56, 0.56, 0.14), if index % 2 == 0 then accent else CREAM)
		end
	elseif extra == "rainbow" then
		for index, color in { rgb(238, 76, 86), rgb(255, 204, 52), rgb(74, 188, 98), rgb(52, 146, 240) } do
			pen:arc("Shine", CFrame.new(0, top - 0.5, 0.2), 1.5 - index * 0.16, 0.17, 0.2, 8, color, 0.2, math.pi - 0.2)
		end
	elseif extra == "star" then
		for index = 0, 4 do
			pen:triangle("Shine", CFrame.new(0, top + 0.5, 0) * A(0, 0, index * math.pi * 2 / 5) * CFrame.new(0, 0.1, 0), 0.34, 0.5, 0.2, accent)
		end
	end
	local look = CFrame.new(0, y * 1.06, 0)
	local reach = size.Z * 0.5
	for side = -1, 1, 2 do
		pen:egg("Ink", look * CFrame.new(side * size.X * 0.2, 0.06, -reach * 0.9), V(0.3, 0.42, 0.24))
		pen:ball("Always", look * CFrame.new(side * size.X * 0.2 - 0.05, 0.16, -reach * 0.9 - 0.1), 0.07, CREAM)
		pen:egg("Fix", look * CFrame.new(side * size.X * 0.34, -0.2, -reach * 0.76), V(0.3, 0.18, 0.16), BLUSH)
		pen:egg("Fix", V(side * 0.42, 0.06, -0.24), V(0.5, 0.3, 0.7), accent)
	end
	pen:egg("Ink", look * CFrame.new(0, -0.16, -reach * 0.97), V(0.22, 0.12, 0.12))
end

return Folk
