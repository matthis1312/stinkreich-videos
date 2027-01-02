--!nonstrict
--[[
	Hair styles of the townsfolk. Every style is made of soft pointed locks that hug the
	head; long hair continues on the swinging bones Hair1 and Hair2 (see Hair.Swinging).
	style: Color (style), Dark (style), Cloth (style of the robe)
]]

local M = Enum.Material
local rgb = Color3.fromRGB

local Hair = {}

-- Where the swinging part starts, seen from the head: y, z
Hair.Swinging = {
	Ponytail = { 1.12, 0.62 },
	Braid = { 0.42, 0.52 },
	Long = { 0.62, 0.5 },
	Veil = { 0.9, 0.5 },
}

local function dye(r: number, g: number, b: number, material: Enum.Material?): any
	return { Color = rgb(r, g, b), Material = material or M.Fabric, Shadow = false }
end

local function cap(B, color)
	B.egg({ 0, 0.79, 0.1 }, { 1.2, 1.12, 1.15 }, color)
end

-- Five locks over the forehead; `sweep` blows them to one side
local function fringe(B, color, sweep: number, drop: number?)
	for index = -2, 2 do
		local side = math.abs(index)
		B.taper(
			{ index * 0.16 - sweep * 0.14, 1.2 - side * 0.05, -0.27 },
			{ index * 0.225 + sweep * 0.1, 0.8 - (drop or 0) - (if side == 2 then 0.14 else side * 0.03), -0.6 + side * 0.055 },
			0.145 - side * 0.01,
			color,
			0.3
		)
	end
end

local function besideFace(B, color, drop: number, radius: number?)
	B.pair(function()
		B.taper({ 0.48, 1.02, -0.12 }, { 0.575, drop, -0.24 }, radius or 0.12, color, 0.25)
	end)
end

local function nape(B, color, drop: number)
	for index = -1, 1 do
		B.taper({ index * 0.28, 0.8, 0.42 }, { index * 0.34, drop + math.abs(index) * 0.08, 0.52 }, 0.2, color, 0.2)
	end
end

-- Combed straight back, a few strands out of line
Hair.Short = function(B, style)
	local color = style.Color
	cap(B, color)
	for index = 0, 3 do
		B.taper({ -0.34 + index * 0.17, 1.24, -0.2 }, { -0.1 + index * 0.2, 0.94 - index * 0.05, -0.56 + index * 0.055 }, 0.13, color, 0.3)
	end
	B.taper({ -0.36, 1.16, -0.18 }, { -0.52, 0.82, -0.36 }, 0.11, color, 0.3)
	for index = -1, 1 do
		B.taper({ index * 0.24, 1.14, 0.22 }, { index * 0.4 + 0.05, 1.34 - math.abs(index) * 0.14, 0.74 }, 0.16, color, 0.2)
	end
	B.pair(function()
		B.taper({ 0.5, 0.86, 0 }, { 0.53, 0.42, -0.1 }, 0.085, color, 0.2)
	end)
	nape(B, color, 0.22)
end

-- Parted in the middle and wound up at the back
Hair.Bun = function(B, style)
	local color = style.Color
	cap(B, color)
	B.pair(function()
		B.taper({ 0.02, 1.27, -0.16 }, { 0.42, 0.9, -0.5 }, 0.17, color, 0.15)
		B.taper({ 0.16, 1.22, -0.1 }, { 0.585, 0.62, -0.24 }, 0.17, color, 0.15)
		B.taper({ 0.5, 0.78, -0.16 }, { 0.545, 0.14, -0.27 }, 0.06, color, 0.15)
	end)
	B.ball({ 0, 1.38, 0.42 }, 0.33, color)
	B.egg({ 0, 1.4, 0.42 }, { 0.74, 0.24, 0.7 }, style.Dark, { -16, 0, 24 })
	B.egg({ 0, 1.38, 0.42 }, { 0.7, 0.2, 0.74 }, color, { 20, 0, -28 })
	local gold = dye(226, 190, 120, M.Metal)
	B.rod({ -0.58, 1.58, 0.4 }, { 0.56, 1.24, 0.44 }, 0.032, gold)
	B.ball({ -0.6, 1.585, 0.4 }, 0.075, gold)
end

-- Swept back from a high forehead; the beard is as thick as the man
Hair.Beard = function(B, style)
	local color = style.Color
	cap(B, color)
	for index = -1, 1 do
		B.taper({ index * 0.2, 1.06, -0.42 }, { index * 0.34, 1.34, 0.34 }, 0.17, color, 0.1)
	end
	nape(B, color, 0.16)
	B.pair(function()
		B.taper({ 0.52, 0.86, -0.04 }, { 0.42, 0.16, -0.28 }, 0.15, color, 0.15)
		-- Moustache over the chin
		B.taper({ 0.03, 0.42, -0.55 }, { 0.42, 0.27, -0.5 }, 0.085, color, 0.15)
	end)
	for index = -2, 2 do
		local side = math.abs(index)
		B.taper({ index * 0.17, 0.32 + side * 0.03, -0.4 + side * 0.06 }, { index * 0.13, -0.28 + side * 0.14, -0.52 + side * 0.05 }, 0.185, if index % 2 == 0 then color else style.Dark, 0.3)
	end
end

-- A straw hat that has seen better summers
Hair.Hat = function(B, style)
	local color = style.Color
	local straw, band = dye(206, 174, 108, M.WoodPlanks), dye(122, 62, 48)
	B.egg({ 0, 0.68, 0.11 }, { 1.18, 0.9, 1.12 }, color)
	besideFace(B, color, 0.3, 0.1)
	nape(B, color, 0.24)
	B.cyl({ 0, 1.0, 0.02 }, 1.02, 0.07, straw, { -5, 0, 3 })
	B.egg({ 0, 1.06, 0.06 }, { 1.24, 0.92, 1.2 }, straw, { -5, 0, 3 })
	B.cyl({ 0, 1.1, 0.06 }, 0.64, 0.14, band, { -5, 0, 3 })
	for index = 0, 5 do
		-- Straws that came loose
		local angle = index * 1.07 + 0.5
		local x, z = math.cos(angle), math.sin(angle)
		B.taper({ x * 0.9, 1.0 + x * 0.05 + z * 0.08, z * 0.9 }, { x * 1.2, 1.0 + x * 0.06 + z * 0.1 + (index % 3) * 0.035, z * 1.2 }, 0.055, straw, 0.5)
	end
	B.block({ 0.33, 1.36, -0.3 }, { 0.26, 0.24, 0.05 }, dye(86, 104, 122), { 40, -32, 8 })
	-- Moustache and a short beard
	B.pair(function()
		B.taper({ 0.02, 0.43, -0.55 }, { 0.36, 0.3, -0.5 }, 0.075, color, 0.15)
	end)
	for index = -1, 1 do
		B.taper({ index * 0.16, 0.26, -0.36 }, { index * 0.1, -0.1 + math.abs(index) * 0.1, -0.46 }, 0.14, color, 0.3)
	end
end

-- Tied up high, one lock that never stays where it should
Hair.Ponytail = function(B, style)
	local color = style.Color
	local ribbon = dye(206, 58, 76)
	cap(B, color)
	fringe(B, color, 0.5, 0.02)
	besideFace(B, color, 0.06, 0.105)
	B.taper({ 0.02, 1.3, -0.2 }, { 0.2, 0.62, -0.66 }, 0.06, color, 0.1)
	B.taper({ 0, 1.1, 0.3 }, { 0, 1.16, 0.72 }, 0.24, color, 0.3)
	B.cyl({ 0, 1.15, 0.62 }, 0.17, 0.14, ribbon, { 90, 0, 0 })
	B.pair(function()
		B.taper({ 0.08, 1.2, 0.62 }, { 0.46, 1.42, 0.68 }, 0.11, ribbon, 0.1)
		B.taper({ 0.06, 1.12, 0.66 }, { 0.3, 0.66, 0.78 }, 0.06, ribbon, 0.1)
	end)
	B.on("Hair1")
	B.taper({ 0, 0.12, 0 }, { 0, -0.86, 0.06 }, 0.24, color, 0.1)
	B.on("Hair2")
	B.taper({ 0, 0.2, 0 }, { 0.04, -0.84, 0.02 }, 0.19, color, 0.1)
	B.taper({ 0.06, 0.1, 0 }, { 0.24, -0.5, 0.04 }, 0.1, color, 0.1)
	B.on("Head")
end

-- A parting at the side and one thick braid down the back
Hair.Braid = function(B, style)
	local color = style.Color
	cap(B, color)
	fringe(B, color, -0.9, 0)
	besideFace(B, color, 0.16, 0.11)
	nape(B, color, 0.3)
	B.on("Hair1")
	for index = 0, 2 do
		B.egg({ 0, -index * 0.25, 0 }, { 0.42 - index * 0.02, 0.34, 0.36 }, if index % 2 == 0 then color else style.Dark, { 0, 0, if index % 2 == 0 then 16 else -16 })
	end
	B.on("Hair2")
	for index = 0, 1 do
		B.egg({ 0, -index * 0.24, 0 }, { 0.35 - index * 0.05, 0.32, 0.3 }, if index % 2 == 0 then style.Dark else color, { 0, 0, if index % 2 == 0 then -16 else 16 })
	end
	B.cyl({ 0, -0.42, 0 }, 0.105, 0.1, dye(214, 92, 118))
	B.taper({ 0, -0.44, 0 }, { 0, -0.84, 0.02 }, 0.12, color, 0.1)
	B.on("Head")
end

-- Falls straight down to the shoulder blades, two strands in front
Hair.Long = function(B, style)
	local color = style.Color
	cap(B, color)
	fringe(B, color, 0.25, 0.02)
	besideFace(B, color, -0.5, 0.125)
	B.pair(function()
		B.taper({ 0.5, 0.86, 0.14 }, { 0.58, -0.2, 0.3 }, 0.19, color, 0.2)
	end)
	B.on("Hair1")
	for index = -1, 1 do
		B.taper({ index * 0.3, 0.24, 0 }, { index * 0.36, -1, 0.02 }, 0.26, if index == 0 then style.Dark else color, 0.05)
	end
	B.on("Hair2")
	for index = -1, 1 do
		B.taper({ index * 0.3, 0.24, 0 }, { index * 0.28, -0.72 + math.abs(index) * 0.22, 0.03 }, 0.22, if index == 0 then style.Dark else color, 0.05)
	end
	B.on("Head")
end

-- Straight out of bed
Hair.Tuft = function(B, style)
	local color = style.Color
	cap(B, color)
	fringe(B, color, 0.15, -0.02)
	besideFace(B, color, 0.34, 0.12)
	nape(B, color, 0.24)
	for index = -2, 2 do
		local side = math.abs(index)
		B.taper({ index * 0.18, 1.1, 0.06 + side * 0.04 }, { index * 0.36 + 0.06, 1.72 - side * 0.17, 0.2 + (index % 2) * 0.16 }, 0.17, color, 0.15)
	end
	B.pair(function()
		B.taper({ 0.48, 0.9, 0.2 }, { 0.86, 0.96, 0.34 }, 0.14, color, 0.15)
	end)
end

-- A hood drawn deep; only a few strands escape
Hair.Hood = function(B, style)
	local cloth = style.Cloth
	B.egg({ 0, 0.74, 0.13 }, { 1.38, 1.42, 1.28 }, cloth)
	B.taper({ 0, 1.2, 0.3 }, { 0, 1.06, 1.02 }, 0.46, cloth, 0.3)
	B.taper({ 0, 1.1, 0.82 }, { 0, 0.66, 1.26 }, 0.22, cloth, 0.3)
	-- Rolled rim around the face
	local last
	for index = 0, 6 do
		local angle = math.rad(-22 + index * 37.3)
		local spot = { math.cos(angle) * 0.6, 0.72 + math.sin(angle) * 0.62, -0.42 + math.abs(math.sin(angle)) * 0.03 }
		if last then
			B.taper(last, spot, 0.105, style.Lining, 0.3)
		end
		last = spot
	end
	fringe(B, style.Color, 0.6, 0.02)
end

-- Gauze over the head, heavier towards the hem
Hair.Veil = function(B, style)
	local color = style.Color.Color
	local function gauze(transparency: number)
		return { Color = color, Material = M.Fabric, Transparency = transparency, Shadow = false }
	end
	B.egg({ 0, 0.72, 0.05 }, { 1.34, 1.38, 1.26 }, gauze(0.35))
	B.pair(function()
		B.taper({ 0.4, 1.2, -0.2 }, { 0.68, 0.06, -0.18 }, 0.14, gauze(0.2), 0.1)
	end)
	B.on("Hair1")
	B.pair(function()
		B.taper({ 0.3, 0.2, 0 }, { 0.5, -1, 0.04 }, 0.34, gauze(0.3), 0.05)
	end)
	B.on("Hair2")
	B.pair(function()
		B.taper({ 0.3, 0.3, 0 }, { 0.42, -0.9, 0.05 }, 0.3, gauze(0.5), 0.05)
	end)
	B.on("Head")
end

return Hair
