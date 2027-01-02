--!nonstrict
--[[
	The five bosses. Built at human scale (Nhal at full size) and enlarged by BossConfig.Scale.
	Parts named "Heart" are where hits spark and where phase changes flare.
]]

local M = Enum.Material
local rgb = Color3.fromRGB
local pi, cos, sin = math.pi, math.cos, math.sin

local function paint(color: Color3, material: Enum.Material?, extra: any?)
	local style = extra or {}
	style.Color = color
	style.Material = material or M.Metal
	return style
end
local function glow(color: Color3, transparency: number?)
	return { Color = color, Material = M.Neon, Transparency = transparency or 0 }
end

local function strips(B, y: number, z: number, width: number, length: number, style: any, count: number)
	for index = 1, count do
		local x = (index - (count + 1) / 2) * width / count
		local drop = length * (0.66 + 0.34 * math.abs(sin(index * 2.1)))
		B.tri({ x - width / count * 0.56, y, z }, { x + width / count * 0.56, y, z }, { x + 0.08 * sin(index * 3), y - drop, z }, 0.08, style)
	end
end

--------------------------------------------------------------------------------
-- ALDRIC, THE HOLLOW KING
--------------------------------------------------------------------------------
local function king(B)
	local plate, dull = paint(rgb(46, 42, 52)), paint(rgb(28, 26, 34))
	local gold, ember = paint(rgb(170, 126, 66)), glow(rgb(255, 124, 56))
	local cloth, deep = paint(rgb(94, 26, 36), M.Fabric), paint(rgb(54, 16, 26), M.Fabric)
	local fur, bone = paint(rgb(150, 142, 146), M.Fabric), paint(rgb(196, 184, 168), M.SmoothPlastic)
	B.humanoid({
		UpperArmR = { 1.12, 1.36, 0 }, UpperArmL = { -1.12, 1.36, 0 }, LowerArmR = { 0.1, -0.8, 0 }, LowerArmL = { -0.1, -0.8, 0 },
		UpperLegR = { 0.44, 0, 0 }, UpperLegL = { -0.44, 0, 0 },
	})
	local segment = 1.3
	B.dangle("Cape1", "Torso", 0, 1.45, 0.62, segment, 70, { 8, 0, 0 })
	B.dangle("Cape2", "Cape1", 0, -segment, 0, segment, 50)
	B.dangle("Cape3", "Cape2", 0, -segment, 0, segment, 40)
	B.dangle("Skirt", "Hips", 0, 0.3, -0.5, 1.4, 90, { -4, 0, 0 })
	B.dangle("Beard", "Head", 0, 0.2, -0.4, 0.8, 80)

	B.on("Hips")
	B.egg({ 0, 0.05, 0 }, { 1.3, 0.85, 0.95 }, dull)
	B.cyl({ 0, 0.38, 0 }, 0.64, 0.26, gold)
	B.block({ 0, 0.38, -0.62 }, { 0.42, 0.42, 0.14 }, gold, { 0, 0, 45 })
	B.pair(function()
		B.block({ 0.5, -0.36, -0.38 }, { 0.68, 1.05, 0.13 }, plate, { 14, 0, 8 })
		B.block({ 0.78, -0.34, 0.06 }, { 0.13, 1, 0.72 }, plate, { 0, 0, 14 })
		B.block({ 0.52, -0.82, -0.5 }, { 0.62, 0.1, 0.15 }, gold, { 14, 0, 8 })
	end)
	B.on("Skirt")
	strips(B, 0.05, 0, 0.8, 1.7, cloth, 3)

	B.on("Torso")
	B.egg({ 0, 0.82, 0 }, { 1.7, 2, 1.12 }, dull)
	-- Breastplate split open: the ember that keeps him moving shows through
	B.pair(function()
		B.wedge({ 0.46, 1, -0.46 }, { 0.76, 1.3, 0.4 }, plate, { 6, 174, 0 })
		B.block({ 0.13, 0.98, -0.64 }, { 0.07, 1.15, 0.08 }, gold, { 6, 0, -8 })
	end)
	B.egg({ 0, 0.95, -0.5 }, { 0.26, 0.95, 0.24 }, ember)
	B.block({ 0.32, 0.62, -0.64 }, { 0.06, 0.6, 0.06 }, ember, { 6, 0, -44 })
	B.block({ -0.3, 1.25, -0.66 }, { 0.06, 0.5, 0.06 }, ember, { 6, 0, -30 })
	B.block({ 0, 1, 0.42 }, { 1.6, 1.3, 0.26 }, plate)
	B.pair(function()
		-- Fur mantle and three-layered pauldrons ending in blades
		B.egg({ 0.62, 1.62, 0.14 }, { 1.1, 0.62, 1.15 }, fur, { 0, 0, -12 })
		B.egg({ 1.22, 1.5, 0 }, { 1.15, 0.72, 1.2 }, plate, { 0, 0, -20 })
		B.egg({ 1.4, 1.24, 0 }, { 0.92, 0.56, 1.02 }, plate, { 0, 0, -28 })
		B.block({ 1.26, 1.7, 0 }, { 0.86, 0.09, 1.24 }, gold, { 0, 0, -20 })
		B.cone({ 1.5, 1.72, 0 }, 0.27, 1.15, 4, plate, { 0, 0, -42 })
		B.cone({ 1.24, 1.82, 0.26 }, 0.2, 0.85, 4, plate, { 16, 0, -24 })
	end)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.8, 0.27, 0.23, dull, 0.05)
		B.on("LowerArm" .. suffix)
		B.limb(0.72, 0.24, 0.2, dull)
		B.block({ 0.03, -0.38, 0 }, { 0.6, 0.76, 0.6 }, plate, { 0, 0, 3 })
		B.cone({ 0.26, -0.12, 0.14 }, 0.13, 0.6, 4, gold, { 24, 0, -36 })
		B.on("Hand" .. suffix)
		B.block({ 0, -0.14, 0 }, { 0.42, 0.46, 0.46 }, plate)
		B.on("UpperLeg" .. suffix)
		B.limb(0.8, 0.33, 0.27, dull)
		B.on("LowerLeg" .. suffix)
		B.block({ 0, -0.42, -0.05 }, { 0.58, 0.92, 0.58 }, plate)
		B.cone({ 0, 0, -0.34 }, 0.2, 0.5, 4, gold, { -18, 0, 0 })
		B.on("Foot" .. suffix)
		B.block({ 0, -0.08, -0.12 }, { 0.54, 0.34, 0.8 }, plate)
		B.wedge({ 0, -0.1, -0.7 }, { 0.44, 0.28, 0.42 }, plate, { 0, 180, 0 })
	end)
	B.on("Head")
	-- A crowned skull with nothing behind the eyes but fire
	B.egg({ 0, 0.64, 0 }, { 0.98, 1.06, 1.02 }, bone)
	B.egg({ 0, 0.34, -0.2 }, { 0.68, 0.56, 0.62 }, bone)
	B.pair(function()
		B.egg({ 0.21, 0.62, -0.44 }, { 0.3, 0.24, 0.16 }, dull, { 0, 0, 14 })
		B.egg({ 0.21, 0.62, -0.5 }, { 0.15, 0.11, 0.08 }, ember, { 0, 0, 14 })
		B.block({ 0.24, 0.78, -0.48 }, { 0.32, 0.1, 0.14 }, bone, { 0, 0, 18 })
		B.block({ 0.44, 0.4, -0.06 }, { 0.14, 0.62, 0.6 }, plate)
	end)
	B.cyl({ 0, 0.98, 0 }, 0.57, 0.26, gold)
	for index = 0, 6 do
		-- One point of the crown was struck off
		if index ~= 5 then
			local angle = index / 7 * pi * 2 - pi / 2
			B.cone({ cos(angle) * 0.53, 1.06, sin(angle) * 0.53 }, 0.15, if index == 0 then 0.95 else 0.66, 4, gold, { sin(angle) * 9, -math.deg(angle), 0 })
		end
	end
	B.ball({ 0, 1.02, -0.56 }, 0.12, ember)
	B.on("Beard")
	strips(B, 0.05, 0, 0.6, 1.1, fur, 3)
	B.on("Cape1")
	B.block({ 0, -segment / 2, 0 }, { 1.9, segment * 1.05, 0.12 }, cloth)
	B.block({ 0, -0.1, -0.02 }, { 2.1, 0.4, 0.3 }, fur)
	B.on("Cape2")
	B.block({ 0, -segment / 2, 0 }, { 2.2, segment * 1.05, 0.12 }, cloth)
	B.on("Cape3")
	strips(B, 0.05, 0, 2.3, 2.2, deep, 6)
	B.weapon("HandR", {
		Length = 5.6, Width = 0.95, Blade = rgb(38, 32, 40), Edge = rgb(255, 134, 64), Guard = "Crown", Metal = rgb(170, 126, 66),
		Grip = rgb(72, 24, 30), GripLength = 2, Shape = "Royal", Runes = rgb(255, 160, 90), Gem = rgb(255, 120, 60),
	})
	return { Kind = "Humanoid", Gait = "Heavy", Height = 6.3, TwoHanded = true, Heart = { "Torso", Vector3.new(0, 0.95, -0.5) }, Hit = "BHit", Stagger = "BStagger", Death = "BDeath" }
end

--------------------------------------------------------------------------------
-- CERNWYN, THE STARLIT STAG
--------------------------------------------------------------------------------
local function stag(B)
	local coat, pale = paint(rgb(206, 214, 232), M.SmoothPlastic), paint(rgb(238, 240, 250), M.SmoothPlastic)
	local hoof = paint(rgb(196, 168, 108), M.Metal)
	local star, night = glow(rgb(150, 255, 240)), glow(rgb(120, 170, 255), 0.25)
	local antler = paint(rgb(214, 220, 226), M.Marble)
	B.bone("Body", nil, 0, 3.05, 0)
	B.bone("Chest", "Body", 0, 0.06, -1.15)
	B.bone("Hips", "Body", 0, 0, 1.15)
	B.bone("Neck", "Chest", 0, 0.45, -0.4)
	B.bone("Head", "Neck", 0, 1.35, -0.62)
	B.bone("Jaw", "Head", 0, -0.12, -0.2)
	B.bone("Tail1", "Hips", 0, 0.42, 0.62, { 34, 0, 0 })
	B.bone("Tail2", "Tail1", 0, 0, 0.5)
	B.dangle("Mane1", "Neck", 0, 0.1, -0.3, 0.9, 70)
	B.dangle("Mane2", "Chest", 0, -0.2, -0.55, 0.8, 70)
	for _, side in { 1, -1 } do
		local suffix = if side == 1 then "R" else "L"
		B.leg("F" .. suffix, "Chest", { side * 0.42, -0.35, 0 }, 1.3, 1.45, { side * 0.42, 0.12, -1.25 }, 1, { side * 0.08, 0, 1 })
		B.leg("B" .. suffix, "Hips", { side * 0.44, -0.2, 0.1 }, 1.45, 1.6, { side * 0.44, 0.12, 1.5 }, -1, { side * 0.12, 0, -1 })
	end
	local dusk, lash = paint(rgb(172, 184, 214), M.SmoothPlastic), paint(rgb(52, 58, 92), M.SmoothPlastic)
	-- Barrel: deep at the chest, drawn up towards the flank
	B.on("Body")
	B.egg({ 0, 0.06, 0 }, { 1.16, 1.34, 2.9 }, coat)
	B.egg({ 0, -0.26, -0.35 }, { 0.92, 0.96, 2.2 }, pale, { -7, 0, 0 })
	B.taper({ 0, 0.52, -0.9 }, { 0, 0.56, 1.1 }, 0.24, dusk, 0.1)
	B.pair(function()
		-- A constellation runs along each flank
		local last
		for index = 0, 6 do
			local z = -1.1 + index * 0.38
			local star_ = { 0.575 - math.abs(z) * 0.07, 0.24 + 0.22 * sin(index * 1.9), z }
			B.ball(star_, 0.05 + 0.03 * (index % 2), star)
			if last then
				B.rod(last, star_, 0.014, night)
			end
			last = star_
		end
	end)
	B.on("Chest")
	B.egg({ 0, 0.05, 0.05 }, { 1.24, 1.84, 1.5 }, coat)
	B.egg({ 0, -0.2, -0.42 }, { 0.86, 1.3, 0.86 }, pale, { 10, 0, 0 })
	B.pair(function()
		B.egg({ 0.4, -0.02, 0.04 }, { 0.6, 1.36, 0.98 }, coat, { -16, 0, 6 })
		B.taper({ 0.26, 0.86, -0.1 }, { 0.2, 0.62, 0.9 }, 0.13, dusk, 0.2)
	end)
	-- Withers: the back runs up into the neck without a gap
	B.egg({ 0, 0.66, 0.16 }, { 0.82, 0.86, 2 }, coat, { 13, 0, 0 })
	B.on("Hips")
	B.egg({ 0, 0.1, -0.02 }, { 1.14, 1.42, 1.5 }, coat)
	B.egg({ 0, -0.02, 0.48 }, { 0.74, 1, 0.56 }, pale)

	-- Neck: thick at the withers, slender under the jaw, a ruff of pointed fur in front
	B.on("Neck")
	B.egg({ 0, 0.2, 0.06 }, { 0.94, 1.5, 1.24 }, coat, { 26, 0, 0 })
	B.egg({ 0, 0.86, -0.34 }, { 0.62, 1.4, 0.78 }, coat, { 25, 0, 0 })
	B.pair(function()
		B.taper({ 0.08, 1.26, -0.04 }, { 0.1, 0.5, 0.54 }, 0.12, dusk, 0.1)
	end)
	-- Three staggered rows of pointed fur around the throat, tips off the neck
	local rows = { { 0.98, -0.5, 0.3, 0.37, 0.5 }, { 0.68, -0.34, 0.36, 0.46, 0.58 }, { 0.36, -0.16, 0.44, 0.58, 0.66 } }
	for index, row in rows do
		for turn = -2, 2 do
			local angle = math.rad(turn * 42 + (if index % 2 == 0 then 21 else 0))
			local x, z = sin(angle), -math.cos(angle)
			B.spike(
				{ x * row[3] * 0.9, row[1], row[2] + z * row[4] * 0.9 },
				{ x * (row[3] + 0.17), row[1] - row[5], row[2] + z * (row[4] + 0.1) + 0.14 },
				0.25,
				if (turn + index) % 2 == 0 then pale else dusk
			)
		end
	end
	B.on("Mane1")
	for index = -1, 1 do
		B.spike({ index * 0.17, 0.3, -0.24 }, { index * 0.28, -0.62 + math.abs(index) * 0.16, -0.22 }, 0.27, if index == 0 then dusk else pale)
	end
	B.on("Mane2")
	for index = -1, 1 do
		B.spike({ index * 0.24, 0.36, -0.1 }, { index * 0.34, -0.72 + math.abs(index) * 0.22, -0.1 }, 0.3, if index == 0 then pale else dusk)
	end

	B.on("Head")
	B.egg({ 0, 0.04, -0.06 }, { 0.58, 0.62, 0.82 }, coat)
	B.egg({ 0, -0.03, -0.55 }, { 0.38, 0.4, 0.98 }, coat, { -7, 0, 0 })
	B.taper({ 0, 0.2, -0.3 }, { 0, 0.02, -1.06 }, 0.1, pale, 0.1)
	B.egg({ 0, -0.07, -0.99 }, { 0.3, 0.27, 0.3 }, pale)
	B.egg({ 0, -0.02, -1.13 }, { 0.2, 0.15, 0.13 }, lash)
	B.crystal({ 0, 0.27, -0.3 }, 0.09, 0.5, star, { -20, 0, 0 })
	B.pair(function()
		-- Calm eyes under a long lash
		B.egg({ 0.25, 0.06, -0.3 }, { 0.12, 0.2, 0.27 }, lash, { 0, 10, 0 })
		B.egg({ 0.275, 0.05, -0.31 }, { 0.1, 0.14, 0.19 }, star, { 0, 10, 0 })
		B.taper({ 0.27, 0.17, -0.44 }, { 0.3, 0.13, -0.1 }, 0.035, lash, 0.2)
		-- Ears like leaves
		B.taper({ 0.24, 0.2, 0.08 }, { 0.92, 0.4, 0.24 }, 0.14, coat, 0.1)
		B.taper({ 0.34, 0.22, 0.03 }, { 0.84, 0.37, 0.15 }, 0.085, dusk, 0)
		-- Antlers: a beam that climbs and curls inward, with tines catching stars
		local beam = { { 0.14, 0.28, 0 }, { 0.5, 0.85, 0.22 }, { 1.1, 1.42, 0.26 }, { 1.62, 2.12, 0.08 }, { 1.74, 2.95, -0.16 }, { 1.42, 3.65, -0.3 } }
		B.egg({ 0.15, 0.3, 0.01 }, { 0.34, 0.2, 0.34 }, antler, { 0, 0, -28 })
		for index = 1, #beam - 1 do
			B.tube(beam[index], beam[index + 1], 0.145 - index * 0.018, 0.127 - index * 0.018, antler, true)
		end
		local tines = { { 2, 0.55, 1.5, -0.35 }, { 3, 0.95, 2.4, -0.2 }, { 3, 1.95, 1.75, 0.5 }, { 4, 2.35, 2.75, 0.1 }, { 5, 2.2, 3.7, -0.1 }, { 4, 1.18, 3, -0.4 } }
		for index, tine in tines do
			local from = beam[tine[1]]
			local tip = { tine[2], tine[3], tine[4] }
			B.taper(from, tip, 0.085, antler, 0.2)
			B.ball(tip, 0.1 + 0.035 * (index % 2), star)
		end
		B.ball(beam[6], 0.15, star)
		-- Threads of light between the points
		B.rod({ 0.95, 2.4, -0.2 }, { 1.18, 3, -0.4 }, 0.018, night)
		B.rod({ 1.18, 3, -0.4 }, { 1.42, 3.65, -0.3 }, 0.018, night)
		B.rod({ 1.42, 3.65, -0.3 }, { 2.2, 3.7, -0.1 }, 0.018, night)
		B.rod({ 2.2, 3.7, -0.1 }, { 2.35, 2.75, 0.1 }, 0.018, night)
		B.rod({ 2.35, 2.75, 0.1 }, { 1.95, 1.75, 0.5 }, 0.018, night)
	end)
	-- The last constellation, carried between the antlers
	local crown = { { -0.7, 3.4, -0.3 }, { -0.3, 3.95, -0.34 }, { 0.12, 3.5, -0.3 }, { 0.55, 4.1, -0.32 }, { 0.2, 4.6, -0.36 } }
	for index, spot in crown do
		B.ball(spot, if index == 3 then 0.17 else 0.1, star)
		if index > 1 then
			B.rod(crown[index - 1], spot, 0.02, night)
		end
	end
	B.on("Jaw")
	B.egg({ 0, -0.13, -0.38 }, { 0.3, 0.2, 0.86 }, pale, { -3, 0, 0 })
	B.on("Tail1")
	-- Short and leaf-shaped, silver-blue below
	B.spike({ 0, 0.05, -0.12 }, { 0, 0, 0.66 }, 0.34, pale)
	B.spike({ 0, -0.05, -0.1 }, { 0, -0.1, 0.58 }, 0.27, dusk)
	for _, name in { "FR", "FL", "BR", "BL" } do
		local back = string.sub(name, 1, 1) == "B"
		local lower = if back then 1.6 else 1.45
		B.on(name .. "1")
		if back then
			-- Haunch: a broad thigh that runs out into the hock
			B.egg({ 0, -0.2, -0.05 }, { 0.7, 1.66, 1.2 }, coat, { 8, 0, 0 })
			B.taper({ 0, -0.3, 0 }, { 0, -1.78, 0 }, 0.34, coat, 0.2)
		else
			B.egg({ 0, -0.24, 0 }, { 0.54, 1.36, 0.8 }, coat)
			B.taper({ 0, -0.3, 0 }, { 0, -1.6, 0 }, 0.28, coat, 0.2)
		end
		B.on(name .. "2")
		-- The shank starts inside the thigh, the knee is only a flat swelling
		B.taper({ 0, 0.34, 0 }, { 0, -1.02, 0 }, 0.17, coat, 0)
		B.tube({ 0, 0, 0 }, { 0, -lower + 0.24, 0 }, 0.135, 0.095, dusk, true)
		B.ball({ 0, -0.7, -0.1 }, 0.055, star)
		-- Feathered fetlock
		B.taper({ 0, -lower + 0.5, 0.04 }, { 0, -lower + 0.02, 0.2 }, 0.13, pale, 0.2)
		B.on(name .. "3")
		B.egg({ 0, 0.1, 0 }, { 0.28, 0.24, 0.3 }, dusk)
		for side = -1, 1, 2 do
			-- Cloven: two narrow claws that slope to the front
			B.block({ side * 0.08, -0.01, 0.03 }, { 0.14, 0.24, 0.22 }, hoof, { 0, side * -5, 0 })
			B.wedge({ side * 0.085, -0.01, -0.18 }, { 0.14, 0.24, 0.22 }, hoof, { 0, side * -5, 0 })
		end
	end
	return { Kind = "Beast", Gait = "Quad", Grounded = true, Height = 6.6, Stride = 7, Reach = 1.25, Lift = 0.75, Heart = { "Chest", Vector3.new(0, 0, -0.6) }, Hit = "QHit", Stagger = "QStagger", Death = "StDeath" }
end

--------------------------------------------------------------------------------
-- GORRATH, THE DEEPFORGED
--------------------------------------------------------------------------------
local function colossus(B)
	local iron, black = paint(rgb(72, 66, 70), M.CorrodedMetal), paint(rgb(38, 34, 40), M.Basalt)
	local brass, magma = paint(rgb(156, 104, 58)), glow(rgb(255, 132, 48))
	local heat = glow(rgb(255, 214, 130))
	B.humanoid({
		Head = { 0, 1.5, -0.5 },
		UpperArmR = { 1.72, 1.36, 0 }, UpperArmL = { -1.72, 1.36, 0 },
		LowerArmR = { 0.12, -1.1, 0 }, LowerArmL = { -0.12, -1.1, 0 }, HandR = { 0, -1.2, 0 }, HandL = { 0, -1.2, 0 },
		UpperLegR = { 0.62, 0, 0 }, UpperLegL = { -0.62, 0, 0 },
	})
	for index, x in { -0.55, 0.55 } do
		B.dangle("Chain" .. index, "Hips", x, 0.1, -0.7, 1, 40)
	end
	B.on("Hips")
	B.block({ 0, 0.05, 0 }, { 2.1, 0.95, 1.4 }, black)
	B.block({ 0, 0.36, 0 }, { 2.3, 0.3, 1.6 }, brass)
	B.on("Torso")
	B.egg({ 0, 0.95, 0.05 }, { 3.3, 2.5, 2.3 }, iron)
	B.block({ 0, 1.45, 0.15 }, { 3.3, 1.05, 1.9 }, iron, { 6, 0, 0 })
	-- Furnace: brass frame, grille, white heat behind
	B.cyl({ 0, 0.86, -0.92 }, 0.82, 0.34, brass, { 90, 0, 0 })
	B.cyl({ 0, 0.86, -0.98 }, 0.66, 0.34, magma, { 90, 0, 0 })
	B.ball({ 0, 0.86, -1.02 }, 0.4, heat)
	for index = -2, 2 do
		B.block({ index * 0.26, 0.86, -1.18 }, { 0.08, 1.35 - math.abs(index) * 0.22, 0.08 }, black)
	end
	B.pair(function()
		B.block({ 1.05, 1.5, -0.86 }, { 0.1, 1, 0.12 }, magma, { 4, 0, 52 })
		B.block({ 0.98, 0.3, -0.95 }, { 0.09, 0.8, 0.12 }, magma, { -6, 0, -34 })
		-- Anvil shoulders with exhaust stacks
		B.block({ 1.85, 1.72, 0 }, { 1.5, 1.05, 1.75 }, iron, { 0, 4, -12 })
		B.block({ 1.92, 2.22, 0 }, { 1.62, 0.22, 1.9 }, brass, { 0, 4, -12 })
		B.cyl({ 1.4, 2.6, 0.7 }, 0.24, 1.5, black, { 14, 0, -8 })
		B.cyl({ 1.42, 3.34, 0.88 }, 0.19, 0.1, magma, { 14, 0, -8 })
		B.cyl({ 0.85, 2.45, 0.85 }, 0.2, 1.2, black, { 16, 0, -4 })
	end)
	B.on("Head")
	B.block({ 0, 0.36, 0 }, { 1.05, 0.95, 1.05 }, iron, { 4, 0, 0 })
	B.block({ 0, 0.86, 0.02 }, { 1.2, 0.2, 1.2 }, brass, { 4, 0, 0 })
	B.pair(function()
		B.block({ 0.24, 0.46, -0.54 }, { 0.3, 0.15, 0.1 }, heat, { 4, 0, 8 })
		B.cone({ 0.56, 0.7, 0 }, 0.22, 0.95, 4, black, { 0, 0, -58 })
	end)
	B.block({ 0, 0.08, -0.52 }, { 0.72, 0.28, 0.2 }, black, { 4, 0, 0 })
	for index = -1, 1 do
		B.block({ index * 0.2, 0.09, -0.6 }, { 0.09, 0.2, 0.09 }, magma)
	end
	for index = 1, 2 do
		B.on("Chain" .. index)
		for link = 0, 3 do
			B.block({ 0, -0.14 - link * 0.28, 0 }, { 0.2, 0.32, 0.09 }, black, { 0, link * 90, 0 })
		end
		B.block({ 0, -1.3, 0 }, { 0.36, 0.42, 0.36 }, brass)
	end
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.block({ 0.1, -0.52, 0 }, { 0.86, 1.2, 0.86 }, black)
		B.cyl({ 0.12, -1.06, 0 }, 0.42, 0.95, brass, { 0, 0, 90 })
		B.on("LowerArm" .. suffix)
		B.block({ 0, -0.6, 0 }, { 1.2, 1.35, 1.2 }, iron, { 0, 8, 0 })
		B.block({ 0.61, -0.6, 0 }, { 0.1, 1, 0.4 }, magma, { 0, 8, 0 })
		B.block({ 0, -1.12, 0 }, { 1.3, 0.2, 1.3 }, brass, { 0, 8, 0 })
		B.on("UpperLeg" .. suffix)
		B.block({ 0.06, -0.36, 0 }, { 0.98, 1, 1 }, black)
		B.on("LowerLeg" .. suffix)
		B.block({ 0.06, -0.42, 0 }, { 1.2, 1.1, 1.2 }, iron, { 0, 5, 0 })
		B.block({ 0.06, -0.4, -0.62 }, { 0.5, 0.7, 0.1 }, brass, { 0, 5, 0 })
		B.on("Foot" .. suffix)
		B.block({ 0.06, -0.04, -0.2 }, { 1.36, 0.46, 1.65 }, black)
	end)
	B.on("HandL")
	B.block({ 0, -0.42, 0 }, { 1.25, 1, 1.25 }, black, { 0, 8, 0 })
	for index = -1, 1 do
		B.block({ index * 0.38, -0.95, -0.32 }, { 0.34, 0.5, 0.56 }, iron, { 24, 0, 0 })
	end
	-- The right hand was replaced by the hammer it held for a thousand years
	B.on("HandR")
	B.block({ 0, -0.3, 0 }, { 0.9, 0.7, 0.9 }, brass)
	B.block({ 0, -1.05, 0 }, { 1.7, 1.15, 2.5 }, black)
	B.block({ 0, -1.05, 0 }, { 1.84, 0.3, 2.62 }, brass)
	B.pair(function()
		B.block({ 0, -1.05, 1.3 }, { 1.9, 1.35, 0.24 }, iron)
	end)
	B.block({ 0, -1.05, -1.3 }, { 1.9, 1.35, 0.24 }, iron)
	B.block({ 0, -1.05, -1.43 }, { 1, 0.16, 0.06 }, magma, { 0, 0, 30 })
	B.trail("HandR", { 0, -0.4, 0 }, { 0, -1.6, 0 })
	return { Kind = "Humanoid", Gait = "Heavy", Height = 6.1, Heart = { "Torso", Vector3.new(0, 0.86, -1.1) }, Hit = "GHit", Stagger = "GStagger", Death = "GDeath" }
end

--------------------------------------------------------------------------------
-- SERAPHINE, THE BROKEN WING
--------------------------------------------------------------------------------
local function seraph(B)
	local silk, plate = paint(rgb(240, 236, 246), M.Fabric), paint(rgb(224, 222, 236))
	local gold, skin = paint(rgb(222, 178, 96)), paint(rgb(244, 224, 212), M.SmoothPlastic)
	local sun, feather = glow(rgb(255, 226, 150)), paint(rgb(248, 246, 252), M.SmoothPlastic)
	local shade, hair = paint(rgb(186, 184, 214), M.Fabric), paint(rgb(250, 236, 206), M.SmoothPlastic)
	B.humanoid({ UpperArmR = { 0.74, 1.3, 0 }, UpperArmL = { -0.74, 1.3, 0 }, LowerArmR = { 0.08, -0.8, 0 }, LowerArmL = { -0.08, -0.8, 0 }, UpperLegR = { 0.3, 0, 0 }, UpperLegL = { -0.3, 0, 0 } })
	B.bone("WingR", "Torso", 0.3, 1.3, 0.42)
	B.bone("WingL", "Torso", -0.3, 1.3, 0.42)
	B.dangle("Hair1", "Head", 0, 0.7, 0.45, 1.2, 46, { 8, 0, 0 })
	B.dangle("Hair2", "Hair1", 0, -1.2, 0, 1.2, 36)
	for index = 1, 3 do
		local x = (index - 2) * 0.5
		B.dangle("Silk" .. index, "Hips", x, 0.15, if index == 2 then 0.45 else 0.1, 1.6, 34, { if index == 2 then 14 else 0, 0, x * 14 })
		B.dangle("Hem" .. index, "Silk" .. index, 0, -1.6, 0, 1.5, 26)
	end
	B.on("Hips")
	B.egg({ 0, 0.1, 0 }, { 1.05, 0.8, 0.78 }, silk)
	B.cyl({ 0, 0.36, 0 }, 0.46, 0.18, gold)
	B.tri({ -0.4, 0.3, -0.36 }, { 0.4, 0.3, -0.36 }, { 0, -1.6, -0.5 }, 0.08, silk)
	B.on("Torso")
	B.egg({ 0, 0.8, 0 }, { 1.2, 1.8, 0.82 }, silk)
	B.wedge({ 0, 1.02, -0.36 }, { 1.02, 0.85, 0.26 }, plate, { 5, 180, 0 })
	B.crystal({ 0, 0.75, -0.46 }, 0.1, 0.55, sun)
	B.pair(function()
		B.egg({ 0.8, 1.42, 0 }, { 0.72, 0.44, 0.76 }, plate, { 0, 0, -16 })
		B.tri({ 0.7, 1.5, 0 }, { 1, 1.42, 0 }, { 1.35, 2, 0.12 }, 0.1, gold)
	end)
	B.cyl({ 0, 1.64, 0 }, 0.19, 0.3, skin)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.8, 0.17, 0.14, skin)
		B.on("LowerArm" .. suffix)
		B.limb(0.72, 0.16, 0.13, plate)
		B.cyl({ 0, -0.2, 0 }, 0.2, 0.12, gold)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.13, 0 }, { 0.24, 0.4, 0.28 }, skin)
		B.on("UpperLeg" .. suffix)
		B.limb(0.8, 0.25, 0.19, silk)
		B.on("LowerLeg" .. suffix)
		B.limb(0.82, 0.2, 0.14, plate)
		B.on("Foot" .. suffix)
		B.wedge({ 0, -0.1, -0.12 }, { 0.32, 0.3, 0.75 }, gold, { 0, 180, 0 })
	end)
	-- The whole wing: three rows of feathers fanned from the shoulder
	B.on("WingR")
	B.rod({ 0, 0, 0 }, { 1.7, 1.5, 0.1 }, 0.13, gold)
	B.rod({ 1.7, 1.5, 0.1 }, { 3.1, 1.1, 0.15 }, 0.1, gold)
	for index = 0, 9 do
		local t = index / 9
		local root = if t < 0.5 then { 3.4 * t, 3 * t, 0.08 } else { 1.7 + (t - 0.5) * 2.8, 1.5 - (t - 0.5) * 0.8, 0.12 }
		local length = 1.5 + 2.2 * sin(t * 2.2)
		local angle = math.rad(-86 + t * 78)
		local tip = { root[1] + cos(angle) * length, root[2] + sin(angle) * length, 0.18 + index * 0.012 }
		B.tri({ root[1] - 0.2, root[2] + 0.06, root[3] }, { root[1] + 0.24, root[2] + 0.02, root[3] }, tip, 0.06, if index % 3 == 2 then sun else feather)
	end
	for index = 0, 5 do
		local t = index / 5
		local root = { 0.2 + t * 2.3, 0.35 + sin(t * 2.4) * 1.05, 0.02 }
		local angle = math.rad(-80 + t * 70)
		B.tri({ root[1] - 0.22, root[2], root[3] }, { root[1] + 0.22, root[2], root[3] }, { root[1] + cos(angle) * 1.3, root[2] + sin(angle) * 1.3, 0.04 }, 0.06, feather)
	end
	-- The broken one: snapped bone, few feathers, light leaking where the rest should be
	B.on("WingL")
	B.rod({ 0, 0, 0 }, { -1.3, 1.1, 0.12 }, 0.13, gold)
	B.crystal({ -1.25, 1.05, 0.12 }, 0.1, 0.9, sun, { 0, 0, 58 })
	for index = 0, 3 do
		local t = index / 3
		local root = { -0.25 - t * 0.9, 0.2 + t * 0.75, 0.08 }
		B.tri({ root[1] - 0.2, root[2], root[3] }, { root[1] + 0.2, root[2], root[3] }, { root[1] - 0.35 - t * 0.5, root[2] - 1.5 + t * 0.6, 0.16 }, 0.06, if index == 1 then shade else feather)
	end
	for index = 1, 3 do
		B.block({ -1.7 - index * 0.36, 1.45 - index * 0.5, 0.2 }, { 0.12, 0.42, 0.05 }, sun, { 0, 0, 30 + index * 25 })
	end
	B.on("Head")
	B.egg({ 0, 0.6, 0 }, { 0.94, 1.1, 0.96 }, skin)
	-- Blindfold: she looked at the sun once
	B.block({ 0, 0.66, -0.06 }, { 0.98, 0.22, 0.98 }, silk)
	B.block({ 0, 0.66, -0.56 }, { 0.5, 0.05, 0.04 }, sun)
	B.egg({ 0, 0.8, 0.12 }, { 1.14, 1.06, 1.1 }, hair)
	B.pair(function()
		B.tri({ 0.42, 1.05, -0.36 }, { 0.56, 1, 0.1 }, { 0.6, -0.1, -0.24 }, 0.1, hair)
		B.tri({ 0.05, 1.16, -0.44 }, { 0.42, 1.1, -0.42 }, { 0.34, 0.76, -0.6 }, 0.09, hair)
		B.cone({ 0.5, 1.02, -0.12 }, 0.12, 0.8, 4, gold, { 0, 0, -38 })
	end)
	for index = 0, 15 do
		local a, b = index / 16 * pi * 2, (index + 1) / 16 * pi * 2
		if index ~= 5 and index ~= 6 then
			B.rod({ cos(a) * 0.95, 1.5 + sin(a) * 0.4, 0.3 + sin(a) * 0.85 }, { cos(b) * 0.95, 1.5 + sin(b) * 0.4, 0.3 + sin(b) * 0.85 }, 0.045, sun)
		end
	end
	B.on("Hair1")
	B.block({ 0, -0.6, 0 }, { 0.9, 1.25, 0.2 }, hair)
	B.on("Hair2")
	strips(B, 0.05, 0, 0.95, 1.7, hair, 3)
	for index = 1, 3 do
		B.on("Silk" .. index)
		B.block({ 0, -0.8, 0 }, { 0.62, 1.65, 0.07 }, silk)
		B.on("Hem" .. index)
		strips(B, 0.05, 0, 0.7, 1.9, if index == 2 then silk else shade, 2)
	end
	-- Spear of the last watch
	B.on("HandR")
	B.rod({ 0, -0.15, 2.8 }, { 0, -0.15, -2.9 }, 0.065, gold)
	B.crystal({ 0, -0.15, -2.8 }, 0.2, 2.2, sun, { -90, 0, 0 })
	B.pair(function()
		B.tri({ 0.04, -0.15, -2.6 }, { 0.04, -0.15, -3.1 }, { 0.85, -0.15, -2.4 }, 0.08, plate)
		B.tri({ 0.04, -0.15, -2.3 }, { 0.04, -0.15, -2.7 }, { 0.6, -0.15, -1.9 }, 0.08, gold)
	end)
	B.trail("HandR", { 0, -0.15, -2.6 }, { 0, -0.15, -5 })
	return { Kind = "Humanoid", Gait = "Hover", Height = 6.8, Wings = true, Heart = { "Torso", Vector3.new(0, 0.9, -0.4) }, Hit = "SHit", Stagger = "SStagger", Death = "SDeath" }
end

--------------------------------------------------------------------------------
-- NHAL, THE UNMADE
--------------------------------------------------------------------------------
local function unmade(B)
	local void, shell = paint(rgb(12, 8, 20), M.Slate), paint(rgb(26, 18, 40), M.Slate)
	local bone, violet = paint(rgb(214, 206, 226), M.Marble), glow(rgb(214, 96, 255))
	local white, dim = glow(rgb(255, 236, 255)), glow(rgb(150, 60, 210), 0.35)
	B.bone("Core", nil, 0, 6, 4)
	B.bone("Chest", "Core", 0, 9, 0)
	B.bone("Head", "Chest", 0, 9.5, -3)
	B.bone("Eye", "Head", 0, 0, 0)
	B.bone("Corona", "Chest", 0, 9.5, 2.5)
	B.reach("HandR", 15, 8, -15)
	B.reach("HandL", -15, 8, -15)
	for _, suffix in { "R", "L" } do
		local side = if suffix == "R" then 1 else -1
		for finger = 1, 4 do
			B.bone("Finger" .. suffix .. finger, "Hand" .. suffix, side * (finger - 2.5) * -1.5, 0, -2.6, { 0, side * (finger - 2.5) * -7, 0 })
			B.bone("Tip" .. suffix .. finger, "Finger" .. suffix .. finger, 0, 0, -2.6)
		end
		B.bone("Thumb" .. suffix, "Hand" .. suffix, side * -2.7, -0.2, -0.4, { 0, side * 52, 0 })
	end
	for index = 1, 6 do
		local angle = (index - 0.5) / 6 * pi
		B.dangle("Shroud" .. index, "Chest", cos(angle) * 7, 1 + sin(index * 3) * 1.4, -2.2 - sin(angle) * 1.6, 9, 9, { -6, 0, cos(angle) * 8 })
	end

	B.on("Core")
	B.cone({ 0, -14, 0 }, 11, 26, 9, void)
	B.on("Chest")
	B.egg({ 0, 1, 0 }, { 17, 13, 9 }, shell)
	B.egg({ 0, 6, -0.6 }, { 8, 6, 6 }, void)
	B.pair(function()
		B.crystal({ 6, 4.5, 0.5 }, 1.3, 9, shell, { 6, 0, -30 })
		B.crystal({ 8, 2.5, 0 }, 1, 6.5, void, { 0, 0, -52 })
		B.block({ 3.2, 1.6, -4.2 }, { 0.3, 6, 0.4 }, violet, { 8, 0, 30 })
		B.block({ 5.2, 3.2, -3.4 }, { 0.22, 4.4, 0.4 }, violet, { 6, 0, 58 })
	end)
	-- A hole where a heart would be
	B.cyl({ 0, 1.4, -4.4 }, 1.9, 0.5, violet, { 90, 0, 0 })
	B.cyl({ 0, 1.4, -4.6 }, 1.6, 0.5, void, { 90, 0, 0 })
	B.on("Head")
	-- A mask broken into five plates that never quite meet
	B.egg({ 0, 0, 0.8 }, { 6, 8, 5 }, void)
	B.wedge({ -1.4, 1.6, -1.7 }, { 2.6, 4, 0.9 }, bone, { 6, 174, 4 })
	B.wedge({ 1.5, 1.7, -1.7 }, { 2.4, 3.8, 0.9 }, bone, { 6, 186, -5 })
	B.block({ -1.2, -1.7, -1.7 }, { 1.9, 2.4, 0.7 }, bone, { -4, 6, -9 })
	B.block({ 1.1, -1.9, -1.7 }, { 1.7, 2.2, 0.7 }, bone, { -4, -6, 12 })
	B.tri({ -1, -3, -1.6 }, { 1, -3, -1.6 }, { 0.1, -5.2, -1.3 }, 0.6, bone)
	B.pair(function()
		B.crystal({ 1.6, 3.2, 0 }, 0.7, 5.4, bone, { 8, 0, -22 })
		B.crystal({ 2.7, 1.8, 0.4 }, 0.55, 4, bone, { 6, 0, -50 })
		B.block({ 1.35, -0.2, -2.25 }, { 1.2, 0.26, 0.2 }, violet, { 0, 0, 16 })
	end)
	B.on("Eye")
	-- One eye that is an eclipse
	B.cyl({ 0, 0.9, -2.35 }, 1.15, 0.24, white, { 90, 0, 0 })
	B.cyl({ 0, 0.9, -2.5 }, 0.92, 0.24, void, { 90, 0, 0 })
	B.ball({ 0, 0.9, -2.66 }, 0.26, violet)
	B.on("Corona")
	for index = 0, 23 do
		local a, b = index / 24 * pi * 2, (index + 1) / 24 * pi * 2
		B.rod({ cos(a) * 9, sin(a) * 9, 0 }, { cos(b) * 9, sin(b) * 9, 0 }, 0.2, violet)
	end
	for index = 0, 11 do
		local angle = index / 12 * pi * 2 + 0.13
		local length = if index % 3 == 0 then 6.5 elseif index % 2 == 0 then 4 else 2.6
		local reach = 9.8 + length / 2
		B.block({ cos(angle) * reach, sin(angle) * reach, 0 }, { length, 0.34, 0.2 }, if index % 3 == 0 then white else dim, { 0, 0, math.deg(angle) })
	end
	for index = 1, 6 do
		B.on("Shroud" .. index)
		B.tri({ -1.7, 0, 0 }, { 1.7, 0, 0 }, { 0.4 * sin(index), -11 - 2.5 * sin(index * 2.3), 0 }, 0.4, shell)
	end
	for _, suffix in { "R", "L" } do
		local side = if suffix == "R" then 1 else -1
		B.on("Hand" .. suffix)
		B.egg({ 0, 0, 0 }, { 6.6, 2.3, 6.4 }, shell)
		B.egg({ 0, 0.5, 0.6 }, { 5, 2.2, 5 }, void)
		B.block({ 0, 1.36, 0 }, { 0.3, 0.3, 4 }, violet, { 0, 24 * side, 0 })
		B.block({ 0.9, 1.3, 0.6 }, { 0.24, 0.3, 2.6 }, violet, { 0, -40 * side, 0 })
		B.crystal({ 0, 0.4, 2.8 }, 1, 6, shell, { 66, 0, 0 })
		B.crystal({ side * 1.4, 0.3, 2.6 }, 0.7, 4, void, { 70, 20 * side, 0 })
		for finger = 1, 4 do
			B.on("Finger" .. suffix .. finger)
			B.egg({ 0, 0, -1.3 }, { 1.4, 1.3, 3.1 }, shell)
			B.on("Tip" .. suffix .. finger)
			B.ball({ 0, 0, 0 }, 0.62, violet)
			B.egg({ 0, 0, -1 }, { 1.15, 1.05, 2.4 }, void)
			B.crystal({ 0, 0, -1.6 }, 0.42, 2.3, bone, { -98, 0, 0 })
		end
		B.on("Thumb" .. suffix)
		B.egg({ 0, 0, -1.3 }, { 1.5, 1.4, 3.4 }, shell)
		B.crystal({ 0, 0, -2.6 }, 0.46, 2, bone, { -98, 0, 0 })
	end
	return { Kind = "Beast", Gait = "None", Grounded = true, Height = 30, Heart = { "Head", Vector3.new(0, 0.9, -2.4) }, Hit = "NHit", Stagger = "NStagger", Death = "NDeath" }
end

return { King = king, Stag = stag, Colossus = colossus, Seraph = seraph, Unmade = unmade }
