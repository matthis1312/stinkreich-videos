--!nonstrict
--[[
	What the townsfolk carry and wear, and nobody else does.

	  Belongings.Props[look.Prop](B, kit)     things in the hand or at the belt
	  Belongings.Extras[look.Extra](B, kit)   the details one person is remembered by

	kit: At (Drape over the torso), Head (Drape over the head), Robe, Deep, Pale, Trim, Skin,
	Hair (styles), Broad (boolean)
]]

local M = Enum.Material
local rgb = Color3.fromRGB

local Belongings = {}

local function dye(r: number, g: number, b: number, material: Enum.Material?, extra: any?): any
	local style = extra or {}
	style.Color = rgb(r, g, b)
	style.Material = material or M.Fabric
	style.Shadow = false
	return style
end

local GOLD = dye(226, 190, 120, M.Metal)
local IRON = dye(92, 96, 112, M.Metal)
local LEATHER = dye(104, 74, 52, M.Leather)
local NIGHT = dye(22, 18, 32, M.SmoothPlastic)

local function pin(shape, at, x: number, y: number, lift: number, size: any, style: any, roll: number?)
	local position, angles = at(x, y, lift, roll)
	shape(position, size, style, angles)
end

-- Band that follows the body from spot to spot; spots are x, y seen from the front
local function lay(B, at, spots: { any }, width: number, style: any, lift: number?)
	local last, face
	for _, spot in spots do
		local position, angles = at(spot[1], spot[2], lift or 0.01)
		if last then
			local pitch, yaw = math.rad((face[1] + angles[1]) / 2), math.rad((face[2] + angles[2]) / 2)
			B.strap(last, position, width, 0.07, style, { -math.sin(yaw), math.cos(yaw) * math.sin(pitch), -math.cos(yaw) * math.cos(pitch) })
		end
		last, face = position, angles
	end
end
Belongings.lay = lay

--------------------------------------------------------------------------------
-- IN THE HAND, AT THE BELT
--------------------------------------------------------------------------------
local props = {}
Belongings.Props = props

props.Lantern = function(B)
	B.weapon("HandR", "PilgrimsLantern", 0.82)
end
props.Cane = function(B)
	B.weapon("HandR", "GnarledBranch", 0.62)
end
props.Sword = function(B)
	B.weapon("HandR", "AshgateLongsword", 0.7)
end
props.Hammer = function(B)
	B.on("HandR")
	local wood = dye(104, 74, 52, M.Wood)
	B.rod({ 0, -0.15, 0.5 }, { 0, -0.15, -1.1 }, 0.065, wood)
	B.cyl({ 0, -0.15, 0.3 }, 0.085, 0.34, LEATHER, { 90, 0, 0 })
	B.block({ 0, -0.15, -1.18 }, { 0.36, 0.5, 0.36 }, IRON)
	B.block({ 0, 0.14, -1.18 }, { 0.44, 0.14, 0.44 }, dye(128, 132, 148, M.Metal))
	B.block({ 0, -0.44, -1.18 }, { 0.44, 0.14, 0.44 }, dye(128, 132, 148, M.Metal))
end
props.Katana = function(B)
	-- Sheathed at the left hip, two cords around the sheath
	B.on("Hips")
	B.rod({ -0.66, 0.4, -0.86 }, { -1.24, -0.16, 1.62 }, 0.095, NIGHT)
	B.ball({ -1.245, -0.165, 1.64 }, 0.11, GOLD)
	B.cyl({ -0.655, 0.42, -0.95 }, 0.2, 0.06, GOLD, { 80, 0, 0 })
	B.rod({ -0.645, 0.44, -1 }, { -0.58, 0.64, -1.78 }, 0.08, dye(158, 44, 62))
	B.ball({ -0.575, 0.65, -1.8 }, 0.09, GOLD)
	B.cyl({ -0.79, 0.28, -0.3 }, 0.125, 0.13, dye(206, 58, 76), { 78, 0, 13 })
	B.taper({ -0.82, 0.2, -0.28 }, { -0.9, -0.32, -0.2 }, 0.05, dye(206, 58, 76), 0.1)
end
props.Daggers = function(B)
	-- Crossed at the small of the back, easy to draw
	B.on("Hips")
	B.pair(function()
		B.rod({ 0.72, 0.56, 0.52 }, { -0.5, 0.16, 0.56 }, 0.075, NIGHT)
		B.rod({ 0.72, 0.56, 0.52 }, { 1.04, 0.66, 0.5 }, 0.055, dye(70, 50, 92))
		B.ball({ 1.08, 0.675, 0.5 }, 0.08, dye(206, 96, 255, M.Neon))
	end)
end
props.Book = function(B)
	B.on("HandL")
	local cover, page = dye(94, 40, 60), dye(240, 232, 214, M.SmoothPlastic)
	B.block({ 0.3, -0.12, -0.32 }, { 0.62, 0.06, 0.82 }, cover, { 30, 0, 14 })
	B.block({ 0.28, -0.05, -0.34 }, { 0.56, 0.09, 0.74 }, page, { 30, 0, 14 })
	B.block({ -0.28, -0.12, -0.32 }, { 0.62, 0.06, 0.82 }, cover, { 30, 0, -14 })
	B.block({ -0.26, -0.05, -0.34 }, { 0.56, 0.09, 0.74 }, page, { 30, 0, -14 })
	local ink = dye(120, 104, 126, M.SmoothPlastic)
	for index = 0, 2 do
		B.block({ -0.27, 0.0 - index * 0.055, -0.52 + index * 0.17 }, { 0.38 - index * 0.07, 0.02, 0.03 }, ink, { 30, 0, -14 })
	end
	B.taper({ 0.02, 0.06, -0.62 }, { 0.06, -0.3, -0.74 }, 0.035, dye(206, 96, 120), 0)
end
props.Satchel = function(B, kit)
	B.on("Hips")
	B.block({ 0.66, -0.12, 0.1 }, { 0.26, 0.52, 0.66 }, LEATHER, { 0, 0, 7 })
	B.block({ 0.73, 0.02, 0.1 }, { 0.2, 0.28, 0.72 }, dye(128, 92, 64, M.Leather), { 0, 0, 11 })
	B.ball({ 0.83, -0.1, 0.1 }, 0.05, GOLD)
	B.on("Torso")
	lay(B, kit.At, { { -0.44, 1.46 }, { -0.16, 1.06 }, { 0.14, 0.62 }, { 0.38, 0.18 } }, 0.13, LEATHER, 0.05)
end
props.Bow = function(B)
	B.on("Torso")
	local wood = dye(132, 104, 84, M.Wood)
	local last
	for index = -4, 4 do
		local t = index / 4
		local spot = { t * 0.9, 0.7 + t * 1.5, 0.78 + (1 - t * t) * 0.34 }
		if last then
			B.rod(last, spot, 0.06 - math.abs(t) * 0.02, wood)
		end
		last = spot
	end
	B.rod({ -0.9, -0.8, 0.78 }, { 0.9, 2.2, 0.78 }, 0.012, dye(232, 236, 240, M.SmoothPlastic))
	-- Quiver with three arrows
	B.rod({ -0.42, 1.36, 0.62 }, { -0.12, 0.16, 0.66 }, 0.17, dye(66, 48, 60, M.Leather))
	B.cyl({ -0.44, 1.4, 0.62 }, 0.185, 0.1, GOLD, { 3, 0, 14 })
	for index = -1, 1 do
		B.rod({ -0.44 + index * 0.07, 1.4, 0.62 }, { -0.5 + index * 0.1, 1.72, 0.62 + index * 0.04 }, 0.02, wood)
		B.taper({ -0.49 + index * 0.1, 1.62, 0.62 + index * 0.04 }, { -0.53 + index * 0.11, 1.88, 0.62 + index * 0.05 }, 0.06, dye(140, 246, 226), 0)
	end
end

--------------------------------------------------------------------------------
-- WHO THEY ARE
--------------------------------------------------------------------------------
local extras = {}
Belongings.Extras = extras
-- Whose neck is hidden under a shawl or scarf, so that no collar shows
Belongings.Covered = { Oriel = true, Tobin = true }

-- Keeper of the First Light: a shawl, and the sun she remembers on a chain
extras.Oriel = function(B, kit)
	B.on("Torso")
	B.pair(function()
		B.egg({ 0.42, 1.3, 0.02 }, { 0.98, 0.72, 1.06 }, kit.Pale, { 0, 0, -20 })
		lay(B, kit.At, { { 0.3, 1.5 }, { 0.2, 1.1 }, { 0.02, 0.74 } }, 0.035, GOLD, 0.07)
	end)
	-- It falls to a point between the shoulder blades
	B.egg({ 0, 1.24, 0.24 }, { 1.36, 0.8, 0.72 }, kit.Pale)
	B.tri({ -0.66, 1.16, 0.5 }, { 0.66, 1.16, 0.5 }, { 0, 0.3, 0.6 }, 0.09, kit.Pale)
	B.pair(function()
		B.strap({ 0.68, 1.15, 0.52 }, { 0, 0.28, 0.62 }, 0.09, 0.1, dye(232, 200, 138), { 0, 0, 1 })
	end)
	B.taper({ 0, 0.32, 0.62 }, { 0, 0.02, 0.64 }, 0.06, dye(232, 200, 138), 0.1)
	local position, angles = kit.At(0, 0.64, 0.05)
	B.eclipse(position, 0.15, GOLD, dye(255, 206, 130, M.Neon), 8, angles)
end

-- A captain who has not slept: gorget, the scar, grey at the temples
extras.Rourke = function(B, kit)
	B.on("Head")
	pin(B.block, kit.Head, 0.25, 0.64, 0.045, { 0.035, 0.46, 0.03 }, dye(146, 96, 84, M.SmoothPlastic), 12)
	B.pair(function()
		B.taper({ 0.54, 0.84, 0.02 }, { 0.5, 1.02, 0.34 }, 0.085, dye(150, 146, 150, M.SmoothPlastic), 0.1)
	end)
	B.on("Torso")
	B.egg({ 0, 1.56, 0.02 }, { 0.86, 0.34, 0.8 }, IRON)
	local position, angles = kit.At(0, 1.06, 0.12)
	B.eclipse(position, 0.24, GOLD, NIGHT, 8, angles)
	B.on("Hips")
	B.ball({ 0.5, 0.2, -0.3 }, 0.1, GOLD)
	for index = -1, 1 do
		-- Keys of a town that has hardly any doors left
		B.rod({ 0.52, 0.14, -0.32 }, { 0.54 + index * 0.05, -0.16, -0.36 + index * 0.06 }, 0.018, IRON)
	end
end

-- Goggles pushed up, soot, tools in the apron
extras.Bram = function(B, kit)
	B.on("Head")
	B.pair(function()
		local position, angles = kit.Head(0.2, 1.0, 0.14)
		B.cyl(position, 0.15, 0.13, IRON, { angles[1] + 90, angles[2], 0 })
		local front, turn = kit.Head(0.2, 1.0, 0.19)
		B.cyl(front, 0.11, 0.08, dye(255, 170, 84, M.Neon), { turn[1] + 90, turn[2], 0 })
	end)
	B.egg({ 0, 0.98, 0.04 }, { 1.27, 0.15, 1.24 }, LEATHER, { -6, 0, 0 })
	pin(B.egg, kit.Head, 0.36, 0.5, 0, { 0.16, 0.1, 0.03 }, dye(66, 50, 48, M.SmoothPlastic), 20)
	B.on("Hips")
	B.rod({ 0.5, 0.3, -0.34 }, { 0.72, -0.42, -0.5 }, 0.035, IRON)
	B.rod({ 0.42, 0.3, -0.38 }, { 0.62, -0.42, -0.64 }, 0.035, IRON)
	B.block({ -0.5, 0.16, -0.36 }, { 0.14, 0.3, 0.12 }, dye(168, 64, 52), { 0, 20, 8 })
end

-- Flowers behind the ear, half the shop on her belt
extras.Mira = function(B, kit)
	B.on("Head")
	for index = 0, 4 do
		local angle = index / 5 * math.pi * 2 + 0.3
		B.egg({ -0.57, 0.9 + math.sin(angle) * 0.13, -0.2 + math.cos(angle) * 0.13 }, { 0.07, 0.17, 0.17 }, dye(246, 206, 226))
	end
	B.ball({ -0.6, 0.9, -0.2 }, 0.07, dye(255, 214, 120))
	B.taper({ -0.55, 0.84, -0.1 }, { -0.58, 0.66, 0.16 }, 0.07, dye(96, 156, 104), 0.1)
	for _, spot in { { 0.3, 0.5 }, { 0.4, 0.51 }, { -0.31, 0.49 }, { -0.41, 0.51 } } do
		pin(B.egg, kit.Head, spot[1], spot[2], 0.004, { 0.03, 0.03, 0.02 }, dye(190, 130, 104, M.SmoothPlastic))
	end
	B.on("Hips")
	local glass = { dye(140, 246, 196, M.Neon), dye(255, 150, 190, M.Neon), dye(255, 206, 110, M.Neon) }
	for index, drink in glass do
		local angle = math.rad(-58 + index * 20)
		local x, z = math.sin(angle) * 0.62, -math.cos(angle) * 0.56
		B.ball({ x, 0.12, z }, 0.095, drink)
		B.cyl({ x, 0.24, z }, 0.045, 0.14, dye(196, 166, 120, M.Wood))
	end
	-- Apron
	B.block({ 0, -0.14, -0.6 }, { 0.5, 0.82, 0.05 }, dye(232, 236, 220), { 16, 0, 0 })
	B.block({ 0, -0.24, -0.655 }, { 0.3, 0.26, 0.04 }, dye(206, 214, 196), { 16, 0, 0 })
end

-- Patches, and one turnip for luck
extras.Tobin = function(B, kit)
	B.on("Head")
	B.ball({ -0.5, 1.2, -0.3 }, 0.15, dye(236, 226, 236, M.SmoothPlastic))
	B.egg({ -0.53, 1.27, -0.33 }, { 0.26, 0.2, 0.26 }, dye(170, 92, 156, M.SmoothPlastic), { 0, 0, 20 })
	for index = -1, 1 do
		B.taper({ -0.55, 1.34, -0.34 }, { -0.66 + index * 0.12, 1.66 - math.abs(index) * 0.06, -0.36 + index * 0.1 }, 0.055, dye(96, 168, 92), 0.1)
	end
	B.on("Torso")
	B.egg({ 0, 1.34, 0 }, { 1.62, 0.7, 1.08 }, dye(132, 74, 56))
	B.ball({ 0, 1.3, -0.54 }, 0.085, dye(96, 62, 44, M.Wood))
	B.pair(function()
		B.taper({ 0.3, 1.36, -0.36 }, { 0.2, 0.5, -0.5 }, 0.2, dye(132, 74, 56), 0.1)
	end)
	B.on("Hips")
	B.block({ 0.3, -0.44, -0.74 }, { 0.34, 0.32, 0.05 }, dye(86, 104, 122), { 17, -18, 9 })
	B.block({ -0.5, -0.72, -0.66 }, { 0.28, 0.3, 0.05 }, dye(148, 116, 72), { 15, 32, -12 })
end

-- Headband, scarf, bandaged arms: somebody who expects to be hit
extras.Kaede = function(B, kit)
	local red = dye(206, 58, 76)
	B.on("Head")
	-- Half sunk into the hair, so that it holds something back
	B.cyl({ 0, 0.98, 0.035 }, 0.597, 0.15, red, { -9, 0, 0 })
	B.on("Torso")
	B.egg({ 0, 1.54, -0.02 }, { 0.94, 0.34, 0.86 }, red, { -5, 0, 4 })
	B.egg({ 0.02, 1.42, -0.06 }, { 0.88, 0.28, 0.82 }, dye(168, 42, 60), { 4, 0, -7 })
	B.pair(function(side, suffix)
		B.on("LowerArm" .. suffix)
		for index = 0, 2 do
			B.cyl({ 0, -0.2 - index * 0.15, 0 }, 0.196, 0.09, dye(226, 218, 204), { 0, 0, if index % 2 == 0 then 10 else -10 })
		end
	end)
end

-- The black sun behind a face nobody remembers
extras.Veiled = function(B, kit)
	B.on("Head")
	local silver = dye(214, 220, 255, M.Neon)
	for index = 0, 11 do
		local angle = index / 12 * math.pi * 2
		local long = if index % 3 == 0 then 0.5 else 0.24
		local c, s = math.cos(angle), math.sin(angle)
		B.taper({ c * 1.08, 0.78 + s * 1.08, 0.62 }, { c * (1.14 + long), 0.78 + s * (1.14 + long), 0.66 }, 0.05, silver, 0)
	end
	local last
	for index = 0, 12 do
		local angle = index / 12 * math.pi * 2
		local spot = { math.cos(angle) * 1.02, 0.78 + math.sin(angle) * 1.02, 0.62 }
		if last then
			B.rod(last, spot, 0.035, silver)
		end
		last = spot
	end
	pin(B.egg, kit.Head, 0, 0.94, 0.05, { 0.1, 0.16, 0.04 }, silver)
end

-- Feathers and fur: the forest lends her its clothes
extras.Nihla = function(B, kit)
	B.on("Head")
	for index = 0, 1 do
		B.taper({ -0.52, 0.94 - index * 0.06, 0.02 }, { -0.8 - index * 0.1, 0.5 - index * 0.22, 0.24 + index * 0.12 }, 0.1, if index == 0 then dye(232, 240, 240) else dye(96, 196, 184), 0.1)
	end
	B.pair(function()
		pin(B.block, kit.Head, 0.27, 0.4, 0.006, { 0.2, 0.03, 0.02 }, dye(140, 246, 226, M.Neon), 10)
		pin(B.block, kit.Head, 0.27, 0.34, 0.006, { 0.13, 0.03, 0.02 }, dye(140, 246, 226, M.Neon), 10)
	end)
	B.on("Torso")
	B.egg({ 0, 1.56, 0.03 }, { 1.06, 0.3, 0.94 }, dye(176, 190, 198), { -6, 0, 0 })
	for index = 0, 9 do
		local angle = math.rad(18 + index * 36)
		local x, z = math.sin(angle), -math.cos(angle)
		B.taper({ x * 0.34, 1.6, z * 0.3 }, { x * 0.6, 1.36 - (index % 2) * 0.05, z * 0.52 }, 0.125, if index % 2 == 0 then dye(226, 232, 236) else dye(190, 204, 210), 0.3)
	end
	lay(B, kit.At, { { 0.42, 1.4 }, { 0.16, 1.04 }, { -0.14, 0.62 }, { -0.36, 0.2 } }, 0.12, LEATHER, 0.03)
	pin(B.ball, kit.At, 0.16, 1.04, 0.06, 0.075, GOLD)
end

-- A scarf two sizes too big and a star that will not stay in
extras.Fen = function(B, kit)
	local wool, stripe = dye(255, 214, 128), dye(120, 224, 212)
	B.on("Head")
	for index = 0, 4 do
		local angle = index / 5 * math.pi * 2 + math.pi / 2
		B.taper({ -0.42, 1.06, -0.36 }, { -0.42 + math.cos(angle) * 0.19, 1.06 + math.sin(angle) * 0.19, -0.4 }, 0.06, dye(255, 232, 150, M.Neon), 0.1)
	end
	B.on("Torso")
	B.egg({ 0, 1.5, -0.02 }, { 1.06, 0.42, 1 }, wool, { -5, 0, 5 })
	B.egg({ 0, 1.34, -0.04 }, { 1.02, 0.34, 0.98 }, stripe, { 5, 0, -6 })
	-- One end hangs flat over the coat, striped, with a fringe
	lay(B, kit.At, { { 0.33, 1.28 }, { 0.38, 0.94 }, { 0.4, 0.6 } }, 0.2, wool, 0.07)
	for index = 0, 1 do
		local y = 1.04 - index * 0.25
		lay(B, kit.At, { { 0.366 + index * 0.024, y }, { 0.372 + index * 0.024, y - 0.05 } }, 0.21, stripe, 0.09)
	end
	for index = -1, 1 do
		local top, low = kit.At(0.4 + index * 0.06, 0.58, 0.08), kit.At(0.405 + index * 0.075, 0.4, 0.09)
		B.taper(top, low, 0.04, wool, 0.2)
	end
	-- Star charts, carried everywhere
	B.rod({ -0.62, 1.3, 0.5 }, { 0.56, 0.5, 0.52 }, 0.13, dye(236, 226, 204, M.SmoothPlastic))
	B.cyl({ -0.3, 1.08, 0.505 }, 0.145, 0.09, dye(206, 58, 76), { 0, 0, 55.8 })
	B.pair(function(side, suffix)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.15, 0 }, { 0.38, 0.44, 0.42 }, wool)
		B.cyl({ 0, 0.06, 0 }, 0.2, 0.12, stripe)
	end)
end

-- The stone has started to grow on him; he has started to like it
extras.Durn = function(B, kit)
	local shard = dye(96, 214, 255, M.Neon)
	B.on("Head")
	B.taper({ 0, 0, -0.5 }, { 0, -0.72, -0.56 }, 0.17, kit.Hair, 0.2)
	B.cyl({ 0, -0.38, -0.54 }, 0.145, 0.13, GOLD)
	B.ball({ 0, -0.72, -0.57 }, 0.085, shard)
	B.egg({ 0, 1.0, 0.04 }, { 1.26, 0.15, 1.22 }, LEATHER, { -6, 0, 0 })
	local position, angles = kit.Head(0, 1.02, 0.15)
	B.cyl(position, 0.17, 0.14, IRON, { angles[1] + 90, 0, 0 })
	local front, turn = kit.Head(0, 1.02, 0.2)
	B.cyl(front, 0.12, 0.08, shard, { turn[1] + 90, 0, 0 })
	B.on("Torso")
	B.crystal({ 0.62, 1.5, 0.12 }, 0.13, 0.62, shard, { 10, 0, -26 })
	B.crystal({ 0.84, 1.42, 0.2 }, 0.1, 0.4, shard, { 16, 0, -48 })
	B.crystal({ 0.5, 1.5, 0.34 }, 0.09, 0.36, shard, { 34, 0, -12 })
end

-- Monocle, quill, ink on the cuffs
extras.Thessaly = function(B, kit)
	B.on("Head")
	local position = kit.Head(0.225, 0.575, 0.075)
	local last
	for index = 0, 8 do
		local angle = index / 8 * math.pi * 2
		local spot = { position[1] + math.cos(angle) * 0.17, position[2] + math.sin(angle) * 0.19, position[3] + math.cos(angle) * 0.07 }
		if last then
			B.rod(last, spot, 0.018, GOLD)
		end
		last = spot
	end
	B.rod({ 0.39, 0.5, -0.45 }, { 0.5, 0.1, -0.34 }, 0.012, GOLD)
	B.taper({ -0.56, 0.7, -0.3 }, { -0.66, 1.26, 0.28 }, 0.1, dye(246, 244, 236), 0.1)
	B.rod({ -0.56, 0.7, -0.3 }, { -0.53, 0.52, -0.5 }, 0.018, dye(94, 74, 122, M.SmoothPlastic))
	B.on("Torso")
	B.pair(function()
		lay(B, kit.At, { { 0.5, 1.42 }, { 0.36, 1.02 }, { 0.32, 0.4 } }, 0.2, GOLD, 0.02)
	end)
	B.on("Hips")
	for index = 0, 1 do
		B.rod({ -0.72 - index * 0.1, 0.4 - index * 0.16, -0.24 }, { -0.78 - index * 0.1, 0.24 - index * 0.16, 0.52 }, 0.09, dye(240, 232, 214, M.SmoothPlastic))
	end
	B.cyl({ -0.77, 0.24, 0.12 }, 0.17, 0.08, dye(94, 40, 60), { 90, 0, 0 })
end

-- A mask, because the air out there has opinions
extras.Vesper = function(B, kit)
	B.on("Head")
	B.egg({ 0, 0.34, -0.1 }, { 1.02, 0.5, 0.96 }, kit.Deep)
	pin(B.block, kit.Head, 0, 0.42, 0.06, { 0.05, 0.28, 0.05 }, dye(206, 96, 255, M.Neon))
	B.on("Torso")
	B.pair(function()
		B.crystal({ 0.5, 1.48, -0.3 }, 0.085, 0.34, dye(206, 96, 255, M.Neon), { -24, 0, -34 })
	end)
	lay(B, kit.At, { { 0.44, 1.4 }, { 0.16, 1.04 }, { -0.14, 0.62 }, { -0.36, 0.2 } }, 0.11, NIGHT, 0.03)
	lay(B, kit.At, { { -0.44, 1.4 }, { -0.16, 1.04 }, { 0.14, 0.62 }, { 0.36, 0.2 } }, 0.11, NIGHT, 0.05)
	pin(B.ball, kit.At, 0, 0.84, 0.08, 0.085, dye(206, 96, 255, M.Neon))
end

return Belongings
