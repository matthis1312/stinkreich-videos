--!nonstrict
--[[
	Regular enemies. `B.P.Main` and `B.P.Accent` recolour regional variants.
	Each needs to be recognisable as a silhouette at 60 studs before any detail is visible.
]]

local M = Enum.Material
local rgb = Color3.fromRGB
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local function paint(color: Color3, material: Enum.Material?, extra: any?)
	local style = extra or {}
	style.Color = color
	style.Material = material or M.Metal
	return style
end
local function glow(color: Color3, transparency: number?)
	return { Color = color, Material = M.Neon, Transparency = transparency or 0 }
end
local function dark(color: Color3, amount: number): Color3
	return color:Lerp(BLACK, amount)
end
local function light(color: Color3, amount: number): Color3
	return color:Lerp(WHITE, amount)
end

-- Ragged cloth hanging from the current bone
local function rags(B, y: number, z: number, width: number, length: number, style: any, count: number?)
	local n = count or 3
	for index = 1, n do
		local x = (index - (n + 1) / 2) * width / n
		local drop = length * (0.72 + 0.28 * math.abs(math.sin(index * 2.4)))
		B.tri({ x - width / n * 0.55, y, z }, { x + width / n * 0.55, y, z }, { x + 0.06 * math.sin(index), y - drop, z + 0.03 }, 0.08, style)
	end
end

local function cape(B, y: number, z: number, length: number, stiffness: number?)
	local segment = length / 3
	B.dangle("Cape1", "Torso", 0, y, z, segment, stiffness or 80, { 6, 0, 0 })
	B.dangle("Cape2", "Cape1", 0, -segment, 0, segment, 60)
	B.dangle("Cape3", "Cape2", 0, -segment, 0, segment, 50)
	return segment
end
local function drawCape(B, segment: number, width: number, style: any)
	B.on("Cape1")
	B.block({ 0, -segment / 2, 0 }, { width, segment * 1.05, 0.1 }, style)
	B.on("Cape2")
	B.block({ 0, -segment / 2, 0 }, { width * 1.12, segment * 1.05, 0.1 }, style)
	B.on("Cape3")
	rags(B, 0.05, 0, width * 1.16, segment * 1.35, style, 5)
end

--------------------------------------------------------------------------------
-- HOLLOW SOLDIERS
--------------------------------------------------------------------------------
local function armouredBody(B, plate, trim, under, ember, heavy: boolean)
	local wide = if heavy then 1.12 else 1
	B.on("Hips")
	B.egg({ 0, 0.05, 0 }, { 1.2, 0.8, 0.85 }, under)
	B.cyl({ 0, 0.36, 0 }, 0.56 * wide, 0.22, trim)
	-- Tassets: plates over the thighs
	B.pair(function()
		B.block({ 0.44, -0.28, -0.36 }, { 0.62, 0.85, 0.12 }, plate, { 14, 0, 8 })
		B.block({ 0.68, -0.26, 0.05 }, { 0.12, 0.8, 0.66 }, plate, { 0, 0, 14 })
	end)
	B.on("Torso")
	B.egg({ 0, 0.78, 0 }, { 1.5 * wide, 1.9, 1 }, under)
	B.wedge({ 0, 0.98, -0.42 }, { 1.45 * wide, 1.15, 0.34 }, plate, { 6, 180, 0 })
	B.block({ 0, 0.98, 0.36 }, { 1.4 * wide, 1.15, 0.24 }, plate, { -4, 0, 0 })
	B.block({ 0, 0.94, -0.62 }, { 0.09, 0.8, 0.06 }, ember, { 6, 0, 24 })
	B.block({ 0.16, 0.72, -0.6 }, { 0.07, 0.42, 0.06 }, ember, { 6, 0, -38 })
	B.pair(function()
		-- Layered pauldrons
		B.egg({ 1.02 * wide, 1.4, 0 }, { 0.98, 0.62, 1.05 }, plate, { 0, 0, -20 })
		B.egg({ 1.16 * wide, 1.18, 0 }, { 0.78, 0.5, 0.92 }, trim, { 0, 0, -26 })
	end)
	B.cyl({ 0, 1.52, 0 }, 0.34, 0.3, plate)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.78, 0.23, 0.2, under, 0.05)
		B.on("LowerArm" .. suffix)
		B.limb(0.7, 0.21, 0.18, under)
		B.block({ 0.02, -0.36, 0 }, { 0.5, 0.66, 0.52 }, plate, { 0, 0, 3 })
		B.on("Hand" .. suffix)
		B.block({ 0, -0.13, 0 }, { 0.36, 0.42, 0.42 }, trim)
		B.on("UpperLeg" .. suffix)
		B.limb(0.8, 0.29, 0.24, under)
		B.on("LowerLeg" .. suffix)
		B.limb(0.82, 0.24, 0.19, under)
		B.block({ 0, -0.42, -0.07 }, { 0.5, 0.86, 0.48 }, plate)
		B.wedge({ 0, 0.04, -0.3 }, { 0.36, 0.34, 0.24 }, trim, { 0, 180, 0 })
		B.on("Foot" .. suffix)
		B.block({ 0, -0.08, -0.15 }, { 0.46, 0.3, 0.86 }, trim)
	end)
end

local function hollowFace(B, ember)
	-- Nothing inside the helmet but two coals
	B.egg({ 0, 0.6, -0.02 }, { 0.92, 1.06, 0.92 }, paint(rgb(8, 7, 10), M.SmoothPlastic))
	B.pair(function()
		B.egg({ 0.2, 0.6, -0.46 }, { 0.2, 0.11, 0.1 }, ember, { 0, 0, 14 })
	end)
end

local function soldier(B)
	local main, accent = B.P.Main or rgb(104, 98, 104), B.P.Accent or rgb(255, 128, 64)
	local plate, trim = paint(main, M.CorrodedMetal), paint(dark(main, 0.4), M.Metal)
	local under, ember = paint(rgb(34, 30, 38), M.Fabric), glow(accent)
	B.humanoid({ UpperArmR = { 0.92, 1.3, 0 }, UpperArmL = { -0.92, 1.3, 0 }, LowerArmR = { 0.1, -0.76, 0 }, LowerArmL = { -0.1, -0.76, 0 }, UpperLegR = { 0.4, 0, 0 }, UpperLegL = { -0.4, 0, 0 } })
	armouredBody(B, plate, trim, under, ember, false)
	B.on("Hips")
	rags(B, 0.3, -0.5, 0.75, 1.5, paint(rgb(96, 34, 40), M.Fabric))
	rags(B, 0.3, 0.46, 0.9, 1.6, paint(rgb(82, 30, 38), M.Fabric))
	B.on("Head")
	hollowFace(B, ember)
	-- Kettle helm
	B.egg({ 0, 0.92, 0 }, { 1.12, 0.82, 1.12 }, plate)
	B.cyl({ 0, 0.86, 0 }, 0.82, 0.08, plate)
	B.block({ 0, 1.2, 0 }, { 0.09, 0.34, 0.9 }, trim)
	B.cyl({ 0, 0.18, 0 }, 0.44, 0.34, trim)
	B.weapon("HandR", { Length = 3.5, Width = 0.44, Blade = dark(main, -0.1), Material = "CorrodedMetal", Guard = "Cross", Metal = dark(main, 0.5), Grip = rgb(48, 36, 34), Chipped = true })
	-- Battered round shield
	B.on("LowerArmL")
	B.cyl({ -0.34, -0.4, 0 }, 0.98, 0.14, paint(rgb(78, 58, 48), M.WoodPlanks), { 0, 0, 90 })
	B.cyl({ -0.36, -0.4, 0 }, 1.05, 0.08, trim, { 0, 0, 90 })
	B.ball({ -0.46, -0.4, 0 }, 0.26, plate)
	return { Kind = "Humanoid", Gait = "Biped", Height = 5.6, Hit = "EHit", Stagger = "EStagger", Death = "EDeath" }
end

local function archer(B)
	local main, accent = B.P.Main or rgb(74, 66, 78), B.P.Accent or rgb(255, 128, 64)
	local cloth, leather = paint(main, M.Fabric), paint(rgb(70, 50, 44), M.Leather)
	local deep, ember = paint(dark(main, 0.45), M.Fabric), glow(accent)
	B.humanoid({ UpperArmR = { 0.8, 1.3, 0 }, UpperArmL = { -0.8, 1.3, 0 }, LowerArmR = { 0.08, -0.76, 0 }, LowerArmL = { -0.08, -0.76, 0 }, UpperLegR = { 0.36, 0, 0 }, UpperLegL = { -0.36, 0, 0 } })
	local segment = cape(B, 1.35, 0.46, 2.6)
	B.on("Hips")
	B.egg({ 0, 0.08, 0 }, { 1.1, 0.8, 0.8 }, deep)
	B.cyl({ 0, 0.36, 0 }, 0.5, 0.2, leather)
	rags(B, 0.28, -0.42, 1, 1.2, cloth, 4)
	B.on("Torso")
	B.egg({ 0, 0.8, 0 }, { 1.3, 1.85, 0.88 }, cloth)
	B.block({ 0, 0.86, -0.42 }, { 0.16, 1.7, 0.08 }, leather, { 0, 0, 36 })
	-- Quiver
	B.cyl({ 0.3, 0.95, 0.62 }, 0.24, 1.5, leather, { 0, 0, -24 })
	for index = -1, 1 do
		B.rod({ 0.6 + index * 0.1, 1.6, 0.6 + index * 0.05 }, { 0.78 + index * 0.13, 2.15, 0.6 }, 0.035, paint(rgb(170, 160, 150), M.Wood))
	end
	B.pair(function()
		B.egg({ 0.84, 1.42, 0 }, { 0.72, 0.46, 0.8 }, leather, { 0, 0, -18 })
	end)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.78, 0.2, 0.17, cloth, 0.04)
		B.on("LowerArm" .. suffix)
		B.limb(0.68, 0.18, 0.15, deep)
		B.cyl({ 0, -0.42, 0 }, 0.22, 0.5, leather)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.13, 0 }, { 0.3, 0.42, 0.34 }, deep)
		B.on("UpperLeg" .. suffix)
		B.limb(0.8, 0.27, 0.22, deep)
		B.on("LowerLeg" .. suffix)
		B.limb(0.82, 0.23, 0.18, leather)
		B.on("Foot" .. suffix)
		B.egg({ 0, -0.08, -0.13 }, { 0.4, 0.32, 0.82 }, leather)
	end)
	B.on("Head")
	hollowFace(B, ember)
	B.egg({ 0, 0.7, 0.12 }, { 1.24, 1.3, 1.18 }, cloth)
	B.cone({ 0, 1, 0.36 }, 0.48, 0.95, 6, cloth, { 58, 0, 0 })
	B.block({ 0, 0.3, -0.38 }, { 0.8, 0.36, 0.28 }, deep)
	drawCape(B, segment, 1.2, cloth)
	-- Bow in the left hand, string towards the archer
	B.on("HandL")
	local wood = paint(rgb(88, 62, 52), M.Wood)
	local last
	for index = -5, 5 do
		local t = index / 5
		local spot = { 0, -0.15 - (1 - t * t) * 0.42 + 0.42, -t * 2.1 }
		if last then
			B.rod(last, spot, 0.08 - math.abs(t) * 0.035, wood)
		end
		last = spot
	end
	B.rod({ 0, 0.27, -2.1 }, { 0, 0.27, 2.1 }, 0.018, glow(accent, 0.25))
	return { Kind = "Humanoid", Gait = "Biped", Height = 5.6, Bow = true, Hit = "EHit", Stagger = "EStagger", Death = "EDeath" }
end

local function knight(B)
	local main, accent = B.P.Main or rgb(58, 56, 68), B.P.Accent or rgb(255, 96, 60)
	local plate, trim = paint(main, M.Metal), paint(if B.P.Main then light(main, 0.25) else rgb(128, 100, 72), M.Metal)
	local under, ember = paint(rgb(24, 22, 30), M.Fabric), glow(accent)
	B.humanoid({ UpperArmR = { 1.05, 1.32, 0 }, UpperArmL = { -1.05, 1.32, 0 }, LowerArmR = { 0.1, -0.78, 0 }, LowerArmL = { -0.1, -0.78, 0 }, UpperLegR = { 0.44, 0, 0 }, UpperLegL = { -0.44, 0, 0 } })
	local segment = cape(B, 1.4, 0.56, 3.3)
	armouredBody(B, plate, trim, under, ember, true)
	B.on("Torso")
	B.pair(function()
		-- Spiked shoulders
		B.cone({ 1.25, 1.62, 0 }, 0.24, 0.8, 4, plate, { 0, 0, -34 })
		B.cone({ 1, 1.66, 0.24 }, 0.17, 0.55, 4, plate, { 14, 0, -18 })
	end)
	B.block({ 0, 1.62, 0.3 }, { 1.1, 0.5, 0.18 }, plate, { -16, 0, 0 })
	B.on("Hips")
	rags(B, 0.28, -0.52, 0.8, 1.9, paint(dark(accent, 0.62), M.Fabric))
	B.on("Head")
	hollowFace(B, ember)
	-- Great helm: visor slit and swept horns
	B.block({ 0, 0.28, -0.42 }, { 0.72, 0.5, 0.34 }, plate, { -8, 0, 0 })
	B.wedge({ 0, 0.3, -0.62 }, { 0.3, 0.55, 0.22 }, plate, { 0, 180, 0 })
	B.egg({ 0, 0.86, 0.04 }, { 1.14, 1.02, 1.18 }, plate)
	B.block({ 0, 0.79, -0.5 }, { 0.98, 0.18, 0.2 }, trim, { -6, 0, 0 })
	B.block({ 0, 1.32, 0.04 }, { 0.1, 0.36, 1.05 }, trim)
	B.pair(function()
		B.rod({ 0.5, 0.95, 0.02 }, { 0.92, 1.2, 0.1 }, 0.13, trim)
		B.rod({ 0.92, 1.2, 0.1 }, { 1.06, 1.66, 0.02 }, 0.1, trim)
		B.cone({ 1.055, 1.6, 0.025 }, 0.1, 0.5, 5, trim, { 4, 0, 8 })
	end)
	drawCape(B, segment, 1.5, paint(dark(accent, 0.7), M.Fabric))
	B.weapon("HandR", { Length = 4.7, Width = 0.8, Blade = dark(main, 0.25), Edge = accent, Guard = "Fang", Metal = trim.Color, Grip = rgb(40, 28, 30), GripLength = 1.9, Shape = "Cleaver", Runes = accent })
	return { Kind = "Humanoid", Gait = "Biped", Height = 5.9, TwoHanded = true, Hit = "EHit", Stagger = "EStagger", Death = "EDeath" }
end

--------------------------------------------------------------------------------
-- SHADES AND MAGES
--------------------------------------------------------------------------------
local function shade(B)
	local main, accent = B.P.Main or rgb(30, 24, 44), B.P.Accent or rgb(186, 96, 255)
	local body = paint(main, M.Fabric, { Transparency = 0.04 })
	local mist = paint(light(main, 0.1), M.Fabric, { Transparency = 0.42 })
	local eye, claw = glow(light(accent, 0.45)), glow(accent)
	B.humanoid({ UpperArmR = { 0.78, 1.3, 0 }, UpperArmL = { -0.78, 1.3, 0 }, LowerArmR = { 0.05, -1, 0 }, LowerArmL = { -0.05, -1, 0 }, HandR = { 0, -1.05, 0 }, HandL = { 0, -1.05, 0 } })
	for index = 1, 4 do
		local angle = index / 4 * math.pi * 2 + 0.7
		B.dangle("Rag" .. index, "Hips", math.cos(angle) * 0.42, -0.35, math.sin(angle) * 0.34, 1.3, 34, { math.sin(angle) * -14, 0, math.cos(angle) * 14 })
		B.dangle("Tip" .. index, "Rag" .. index, 0, -1.3, 0, 1.2, 26)
	end
	B.on("Hips")
	B.cone({ 0, -0.85, 0 }, 0.78, 2.5, 7, body)
	B.on("Torso")
	B.egg({ 0, 0.75, 0 }, { 1.25, 2, 0.95 }, body)
	B.egg({ 0, 1.32, 0.06 }, { 1.7, 0.8, 1 }, body)
	B.ball({ 0, 0.86, -0.36 }, 0.2, claw)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(1, 0.2, 0.13, body)
		B.on("LowerArm" .. suffix)
		B.limb(1.02, 0.14, 0.1, body)
		rags(B, -0.1, 0.12, 0.5, 1.2, mist, 2)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.12, 0 }, { 0.34, 0.4, 0.3 }, body)
		for index = -1, 1 do
			B.rod({ index * 0.12, -0.25, -0.02 }, { index * 0.2, -0.78, -0.14 }, 0.055, body)
			B.cone({ index * 0.2, -0.76, -0.14 }, 0.06, 0.5, 4, claw, { 194, 0, index * 5 })
		end
	end)
	B.on("Head")
	B.egg({ 0, 0.55, 0 }, { 1.05, 1.3, 1.05 }, body)
	B.cone({ 0, 0.85, 0.4 }, 0.5, 1.4, 6, body, { 60, 0, 0 })
	B.pair(function()
		B.egg({ 0.23, 0.58, -0.48 }, { 0.3, 0.14, 0.1 }, eye, { 0, 0, 24 })
		B.cone({ 0.36, 1.06, 0 }, 0.14, 0.7, 4, body, { -8, 0, -24 })
	end)
	for index = 1, 4 do
		B.on("Rag" .. index)
		B.block({ 0, -0.65, 0 }, { 0.5, 1.35, 0.08 }, body)
		B.on("Tip" .. index)
		B.tri({ -0.26, 0.05, 0 }, { 0.26, 0.05, 0 }, { 0, -1.3, 0 }, 0.07, mist)
	end
	return { Kind = "Humanoid", Gait = "Hover", Height = 5.8, Legless = true, Hit = "SHit", Stagger = "SStagger", Death = "SDeath" }
end

local function mage(B)
	local main, accent = B.P.Main or rgb(62, 58, 96), B.P.Accent or rgb(140, 160, 255)
	local robe, deep = paint(main, M.Fabric), paint(dark(main, 0.45), M.Fabric)
	local trim, spark = paint(if B.P.Main then light(main, 0.35) else rgb(190, 156, 96), M.Metal), glow(accent)
	local mask = paint(rgb(226, 218, 206), M.Marble)
	B.humanoid({ UpperArmR = { 0.74, 1.3, 0 }, UpperArmL = { -0.74, 1.3, 0 }, LowerArmR = { 0.08, -0.8, 0 }, LowerArmL = { -0.08, -0.8, 0 } })
	B.dangle("Train1", "Hips", 0, -0.6, 0.45, 1.3, 40, { 16, 0, 0 })
	B.dangle("Train2", "Train1", 0, -1.3, 0, 1.2, 30)
	for index = 1, 3 do
		B.bone("Orbit" .. index, "Torso", 0, 0.9, 0, { 0, index * 120, 0 })
	end
	B.on("Hips")
	B.cone({ 0, -0.9, 0 }, 0.95, 2.9, 8, robe)
	B.cyl({ 0, 0.4, 0 }, 0.5, 0.2, trim)
	B.block({ 0, -0.85, -0.66 }, { 0.34, 2.1, 0.06 }, deep, { 14, 0, 0 })
	B.on("Torso")
	B.egg({ 0, 0.78, 0 }, { 1.3, 1.9, 0.88 }, robe)
	B.pair(function()
		B.egg({ 0.62, 1.42, 0 }, { 0.95, 0.5, 0.9 }, deep, { 0, 0, -20 })
		B.tri({ 0.5, 1.6, 0.1 }, { 1, 1.5, 0.1 }, { 1.15, 2.5, 0.35 }, 0.09, deep)
	end)
	B.crystal({ 0, 0.86, -0.52 }, 0.13, 0.5, spark)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.8, 0.19, 0.16, robe)
		B.on("LowerArm" .. suffix)
		B.cone({ 0, -0.85, 0 }, 0.5, 1.5, 6, robe)
		B.cyl({ 0, -0.82, 0 }, 0.42, 0.09, trim)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.12, 0 }, { 0.26, 0.4, 0.3 }, paint(rgb(196, 188, 180), M.SmoothPlastic))
	end)
	B.on("Head")
	B.egg({ 0, 0.62, 0.08 }, { 1.12, 1.2, 1.08 }, deep)
	-- Porcelain mask with one burning eye slit
	B.egg({ 0, 0.55, -0.3 }, { 0.84, 1.08, 0.56 }, mask)
	B.pair(function()
		B.egg({ 0.19, 0.62, -0.55 }, { 0.2, 0.08, 0.08 }, spark, { 0, 0, -12 })
	end)
	B.block({ 0, 0.3, -0.58 }, { 0.05, 0.5, 0.05 }, glow(accent, 0.2))
	-- Wide pointed hat, bent at the tip
	B.cyl({ 0, 1.04, 0.05 }, 1.15, 0.09, deep, { -5, 0, 0 })
	B.cyl({ 0, 1.14, 0.05 }, 0.64, 0.16, trim, { -5, 0, 0 })
	B.cone({ 0, 1.1, 0.06 }, 0.62, 1.2, 7, deep, { -6, 0, 0 })
	B.cone({ 0, 1.95, 0.22 }, 0.26, 0.95, 6, deep, { -48, 0, 0 })
	B.on("Train1")
	B.block({ 0, -0.65, 0 }, { 1.1, 1.35, 0.1 }, robe)
	B.on("Train2")
	rags(B, 0.05, 0, 1.2, 1.4, robe, 4)
	for index = 1, 3 do
		B.on("Orbit" .. index)
		B.crystal({ 0, -0.3, -1.5 }, 0.12, 0.55, spark)
	end
	B.weapon("HandR", { Length = 5.4, Width = 0.3, Grip = rgb(46, 40, 56), Metal = trim.Color, Head = "Halo", Gem = accent, Runes = accent })
	return { Kind = "Humanoid", Gait = "Hover", Height = 6.2, Legless = true, Orbit = 3, Hit = "SHit", Stagger = "SStagger", Death = "SDeath" }
end

--------------------------------------------------------------------------------
-- BEASTS
--------------------------------------------------------------------------------
local function quadruped(B, spec)
	-- spec: H shoulder height, L body length, W stance width, U/K leg lengths
	B.bone("Body", nil, 0, spec.H, 0)
	B.bone("Chest", "Body", 0, 0, -spec.L * 0.5)
	B.bone("Hips", "Body", 0, 0, spec.L * 0.5)
	B.bone("Neck", "Chest", 0, spec.NeckY or 0.35, -(spec.NeckZ or 0.4))
	B.bone("Head", "Neck", 0, spec.HeadY or 0.6, -(spec.HeadZ or 0.7))
	B.bone("Jaw", "Head", 0, spec.JawY or -0.18, -(spec.JawZ or 0.1))
	B.bone("Tail1", "Hips", 0, 0.15, 0.5, { -30, 0, 0 })
	B.bone("Tail2", "Tail1", 0, 0, spec.Tail or 0.9, { 14, 0, 0 })
	for _, side in { 1, -1 } do
		local suffix = if side == 1 then "R" else "L"
		B.leg("F" .. suffix, "Chest", { side * spec.W, -0.1, -0.05 }, spec.FU, spec.FK, { side * spec.W, 0.12, -spec.L * 0.5 - 0.15 }, 1, { side * 0.1, 0, 1 })
		B.leg("B" .. suffix, "Hips", { side * spec.W, 0, 0.1 }, spec.BU, spec.BK, { side * spec.W, 0.12, spec.L * 0.5 + 0.3 }, -1, { side * 0.15, 0, -1 })
	end
end

local function wolf(B)
	local main, accent = B.P.Main or rgb(54, 48, 62), B.P.Accent or rgb(236, 44, 168)
	local fur, deep = paint(main, M.Fabric), paint(dark(main, 0.45), M.Fabric)
	local bone, vein = paint(rgb(206, 196, 184), M.SmoothPlastic), glow(accent)
	quadruped(B, { H = 2.25, L = 2.2, W = 0.46, FU = 1.05, FK = 1.1, BU = 1.2, BK = 1.25, NeckY = 0.35, NeckZ = 0.55, HeadY = 0.45, HeadZ = 0.6 })
	local rough, tip = paint(light(main, 0.1), M.Fabric), paint(light(main, 0.34), M.Fabric)
	-- Bristle that lies backwards; the long ones are bleached at the point
	local function bristle(a, b, width, style, bleached)
		B.spike(a, b, width, style)
		if bleached then
			local function along(t)
				return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
			end
			B.spike(along(0.6), along(1.03), width * 0.47, tip)
		end
	end
	-- The corruption breaks through the hide: a crack that forks. Spots are y, z on a side
	-- that lies `x` from the middle.
	local function crack(x, spots, fork)
		for index = 2, #spots do
			local from, to = spots[index - 1], spots[index]
			B.strap({ x, from[1], from[2] }, { x, to[1], to[2] }, 0.05 - index * 0.006, 0.05, vein, { 1, 0, 0 })
		end
		B.strap({ x, fork[1], fork[2] }, { x, fork[3], fork[4] }, 0.028, 0.05, vein, { 1, 0, 0 })
	end
	B.on("Body")
	B.egg({ 0, 0.05, 0 }, { 0.94, 1.08, 2.5 }, fur)
	B.egg({ 0, -0.2, -0.5 }, { 0.8, 0.86, 1.5 }, deep, { -10, 0, 0 })
	B.pair(function()
		crack(0.45, { { 0.26, 0.2 }, { 0.08, 0.34 }, { -0.06, 0.24 }, { -0.24, 0.42 } }, { 0.08, 0.34, 0.14, 0.56 })
	end)
	B.on("Chest")
	B.egg({ 0, 0.02, 0.04 }, { 1.06, 1.5, 1.5 }, fur)
	B.pair(function()
		B.egg({ 0.36, -0.06, 0 }, { 0.5, 1.14, 0.86 }, fur, { -14, 0, 6 })
		crack(0.62, { { 0.5, 0.16 }, { 0.26, -0.02 }, { 0.04, 0.14 }, { -0.3, -0.04 } }, { 0.26, -0.02, 0.16, -0.24 })
	end)
	-- Bristles from the withers to the tail, tallest over the shoulders
	for index = 0, 3 do
		local side = (index % 2 - 0.5) * 0.14
		bristle({ side, 0.56, -0.42 + index * 0.34 }, { side * 1.6, 1.14 - index * 0.1, 0.28 + index * 0.36 }, 0.3 - index * 0.03, if index % 2 == 0 then deep else rough, index < 3)
	end
	B.on("Hips")
	B.egg({ 0, 0.04, 0 }, { 0.96, 1.18, 1.3 }, fur)
	for index = 0, 2 do
		local side = (index % 2 - 0.5) * 0.1
		bristle({ side, 0.5 - index * 0.03, -0.54 + index * 0.34 }, { side, 0.82 - index * 0.08, -0.02 + index * 0.34 }, 0.2 - index * 0.025, if index % 2 == 0 then deep else rough)
	end

	-- Neck and ruff: ragged fur that points backwards
	B.on("Neck")
	B.egg({ 0, 0.2, -0.16 }, { 0.84, 1.08, 1.3 }, fur, { 34, 0, 0 })
	B.pair(function()
		-- Three rows of tufts, the nape highest
		bristle({ 0.1, 0.66, -0.42 }, { 0.16, 1.24, 0.36 }, 0.3, deep, true)
		bristle({ 0.28, 0.56, -0.36 }, { 0.6, 0.62, 0.52 }, 0.3, rough)
		bristle({ 0.36, 0.26, -0.44 }, { 0.72, 0.02, 0.42 }, 0.3, deep)
		bristle({ 0.32, 0, -0.5 }, { 0.58, -0.44, 0.2 }, 0.27, fur)
		bristle({ 0.14, -0.12, -0.56 }, { 0.22, -0.72, -0.1 }, 0.25, rough)
	end)
	B.on("Head")
	B.egg({ 0, 0.07, -0.06 }, { 0.72, 0.64, 0.88 }, fur)
	B.egg({ 0, 0.01, -0.66 }, { 0.36, 0.32, 0.92 }, rough, { -5, 0, 0 })
	B.taper({ 0, 0.26, -0.26 }, { 0, 0.14, -0.98 }, 0.12, deep, 0.2)
	B.egg({ 0, 0.07, -1.1 }, { 0.2, 0.16, 0.16 }, deep)
	B.pair(function()
		-- Hollow sockets, slanted eyes
		B.egg({ 0.24, 0.13, -0.38 }, { 0.16, 0.2, 0.3 }, deep, { 0, 16, 18 })
		B.taper({ 0.2, 0.1, -0.54 }, { 0.36, 0.21, -0.3 }, 0.045, vein, 0.1)
		B.taper({ 0.15, 0.2, -0.64 }, { 0.37, 0.32, -0.2 }, 0.085, fur, 0.1)
		B.cone({ 0.24, 0.28, 0.1 }, 0.18, 0.66, 4, fur, { 16, 0, -16 })
		B.taper({ 0.28, 0.34, -0.02 }, { 0.38, 0.78, 0.1 }, 0.06, deep, 0)
		-- Cheek fur
		B.spike({ 0.27, 0.04, -0.24 }, { 0.58, -0.2, 0.34 }, 0.24, deep)
		B.spike({ 0.25, -0.1, -0.28 }, { 0.46, -0.44, 0.14 }, 0.2, rough)
		-- A fang, and four teeth with gaps between them
		B.spike({ 0.1, -0.06, -0.99 }, { 0.115, -0.33, -1.02 }, 0.09, bone)
		for index = 0, 3 do
			B.spike({ 0.13 + index * 0.012, -0.08, -0.85 + index * 0.13 }, { 0.14 + index * 0.014, -0.22, -0.85 + index * 0.13 }, 0.065, bone)
		end
	end)
	B.on("Jaw")
	B.egg({ 0, -0.04, -0.5 }, { 0.3, 0.18, 0.8 }, deep, { -3, 0, 0 })
	B.pair(function()
		for index = 0, 3 do
			B.spike({ 0.11 + index * 0.008, 0, -0.8 + index * 0.13 }, { 0.115 + index * 0.01, if index == 0 then 0.2 else 0.12, -0.8 + index * 0.13 }, 0.065, bone)
		end
	end)
	-- Tail: tufts that overlap, shorter towards the end, ragged below
	B.on("Tail1")
	B.taper({ 0, 0, 0 }, { 0, 0, 1.04 }, 0.15, fur, 0.3)
	B.spike({ 0, 0.06, 0.1 }, { 0, 0.02, 1.16 }, 0.36, fur)
	B.spike({ 0, -0.04, 0.3 }, { 0.04, -0.3, 1.14 }, 0.3, deep)
	B.on("Tail2")
	B.spike({ 0, 0.04, -0.16 }, { 0, 0.06, 1.16 }, 0.38, fur)
	B.spike({ -0.05, -0.04, -0.1 }, { -0.1, -0.36, 0.68 }, 0.3, rough)
	B.spike({ 0.06, -0.02, 0.2 }, { 0.1, -0.24, 0.96 }, 0.26, deep)
	for _, name in { "FR", "FL", "BR", "BL" } do
		local back = string.sub(name, 1, 1) == "B"
		B.on(name .. "1")
		if back then
			B.egg({ 0, -0.24, -0.02 }, { 0.5, 1.04, 0.84 }, fur, { 8, 0, 0 })
			B.taper({ 0, -0.3, 0 }, { 0, -1.34, 0 }, 0.21, fur, 0.2)
			if string.sub(name, 2, 2) == "R" then
				crack(0.245, { { 0.02, -0.12 }, { -0.16, 0.08 }, { -0.34, -0.06 } }, { -0.16, 0.08, -0.12, 0.26 })
			else
				crack(-0.245, { { 0.02, -0.12 }, { -0.16, 0.08 }, { -0.34, -0.06 } }, { -0.16, 0.08, -0.12, 0.26 })
			end
		else
			B.egg({ 0, -0.26, 0 }, { 0.42, 0.94, 0.56 }, fur)
			B.taper({ 0, -0.3, 0 }, { 0, -1.18, 0 }, 0.18, fur, 0.2)
		end
		local lower = if back then 1.25 else 1.1
		B.on(name .. "2")
		B.tube({ 0, 0, 0 }, { 0, -lower + 0.1, 0 }, 0.13, 0.1, deep)
		-- Torn fur at the heel
		B.taper({ 0, -0.1, 0.06 }, { 0, -0.62, 0.22 }, 0.1, rough, 0.2)
		B.on(name .. "3")
		B.egg({ 0, 0, -0.04 }, { 0.32, 0.26, 0.4 }, deep)
		for index = -1, 1, 2 do
			B.egg({ index * 0.085, -0.03, -0.2 }, { 0.17, 0.19, 0.32 }, deep)
			B.cone({ index * 0.09, -0.05, -0.34 }, 0.04, 0.17, 4, bone, { -102, 0, 0 })
		end
	end
	return { Kind = "Beast", Gait = "Quad", Grounded = true, Height = 3.6, Stride = 5.2, Reach = 0.95, Lift = 0.55, Hit = "QHit", Stagger = "QStagger", Death = "QDeath" }
end

local function beast(B)
	local main, accent = B.P.Main or rgb(34, 26, 48), B.P.Accent or rgb(222, 84, 255)
	local hide, deep = paint(main, M.Slate), paint(dark(main, 0.5), M.Slate)
	local horn, vein = paint(rgb(92, 78, 112), M.Marble), glow(accent)
	quadruped(B, { H = 2.7, L = 2.3, W = 0.85, FU = 1.35, FK = 1.35, BU = 1.15, BK = 1.25, NeckY = 0.2, NeckZ = 0.8, HeadY = 0.05, HeadZ = 0.7, JawY = -0.3, JawZ = 0, Tail = 1.1 })
	for index = 1, 2 do
		local side = if index == 1 then 1 else -1
		B.dangle("Tendril" .. index, "Chest", side * 0.7, 1, 0.1, 1.5, 24, { 60, 0, side * -30 })
	end
	B.on("Body")
	B.egg({ 0, 0, 0 }, { 1.6, 1.5, 2.5 }, hide)
	B.on("Chest")
	B.egg({ 0, 0.25, 0 }, { 2.5, 2.4, 2.1 }, hide)
	B.pair(function()
		B.block({ 0.8, 0.3, -0.62 }, { 0.09, 1.3, 0.1 }, vein, { 24, 0, 30 })
		B.block({ 0.42, 0.05, -0.98 }, { 0.08, 0.9, 0.1 }, vein, { 10, 0, -24 })
	end)
	for index = 0, 6 do
		local side = (index % 2) * 2 - 1
		B.crystal({ side * (0.32 + (index % 3) * 0.14), 1.05 - index * 0.05, -0.6 + index * 0.3 }, 0.2, 1.7 - index * 0.13, if index % 3 == 1 then vein else horn, { 26 + index * 5, 0, side * -20 })
	end
	B.on("Hips")
	B.egg({ 0, -0.05, 0 }, { 1.4, 1.45, 1.4 }, hide)
	B.on("Neck")
	B.egg({ 0, 0, -0.3 }, { 1.5, 1.5, 1.5 }, hide)
	B.on("Head")
	B.egg({ 0, 0, -0.35 }, { 1.35, 1.05, 1.5 }, deep)
	B.wedge({ 0, 0.05, -1.15 }, { 0.95, 0.5, 0.8 }, deep, { 0, 180, 0 })
	B.pair(function()
		-- Six eyes, because two were not enough to see the end coming
		B.egg({ 0.36, 0.24, -0.82 }, { 0.24, 0.13, 0.12 }, vein, { 0, 0, 20 })
		B.egg({ 0.5, 0.06, -0.72 }, { 0.17, 0.1, 0.12 }, vein, { 0, 0, 10 })
		B.egg({ 0.2, 0.36, -0.86 }, { 0.14, 0.09, 0.1 }, vein, { 0, 0, 30 })
		B.rod({ 0.5, 0.35, -0.3 }, { 1.05, 0.75, -0.5 }, 0.19, horn)
		B.rod({ 1.05, 0.75, -0.5 }, { 1.22, 1.05, -1.15 }, 0.14, horn)
		B.cone({ 1.21, 1.03, -1.1 }, 0.14, 0.8, 5, horn, { -76, 0, 6 })
		B.cone({ 0.3, -0.18, -1.32 }, 0.09, 0.5, 4, horn, { 180, 0, 0 })
		B.cone({ 0.42, -0.15, -1 }, 0.08, 0.36, 4, horn, { 180, 0, 0 })
	end)
	B.on("Jaw")
	B.block({ 0, -0.12, -0.75 }, { 0.8, 0.26, 1.2 }, deep, { 5, 0, 0 })
	B.block({ 0, 0.03, -0.72 }, { 0.5, 0.05, 0.95 }, vein, { 5, 0, 0 })
	B.pair(function()
		B.cone({ 0.32, 0, -1.2 }, 0.09, 0.5, 4, horn)
	end)
	B.on("Tail1")
	B.egg({ 0, 0, 0.5 }, { 0.6, 0.6, 1.4 }, hide)
	B.on("Tail2")
	B.cone({ 0, 0, -0.1 }, 0.3, 1.6, 5, deep, { 90, 0, 0 })
	B.crystal({ 0, 0, 1.2 }, 0.17, 0.95, vein, { 90, 0, 0 })
	for index = 1, 2 do
		B.on("Tendril" .. index)
		B.cone({ 0, 0, 0 }, 0.14, 1.6, 5, deep, { 180, 0, 0 })
		B.ball({ 0, -1.5, 0 }, 0.1, vein)
	end
	for _, name in { "FR", "FL", "BR", "BL" } do
		local back = string.sub(name, 1, 1) == "B"
		B.on(name .. "1")
		B.limb(if back then 1.15 else 1.35, if back then 0.4 else 0.52, 0.3, hide)
		B.on(name .. "2")
		B.limb(if back then 1.25 else 1.35, 0.32, 0.24, deep)
		if not back then
			B.crystal({ 0, -0.4, 0.2 }, 0.12, 0.7, horn, { 60, 0, 0 })
		end
		B.on(name .. "3")
		B.egg({ 0, 0, -0.15 }, { 0.72, 0.36, 0.95 }, deep)
		for index = -1, 1 do
			B.cone({ index * 0.2, -0.04, -0.56 }, 0.08, 0.4, 4, horn, { -100, 0, 0 })
		end
	end
	return { Kind = "Beast", Gait = "Quad", Grounded = true, Height = 4.2, Stride = 5.6, Reach = 1.1, Lift = 0.6, Hit = "QHit", Stagger = "QStagger", Death = "QDeath" }
end

local function thornling(B)
	local main, accent = B.P.Main or rgb(70, 104, 70), B.P.Accent or rgb(255, 128, 190)
	local bark, leaf = paint(dark(main, 0.35), M.Wood), paint(main, M.Grass)
	local petal, eye = paint(accent, M.SmoothPlastic), glow(light(accent, 0.5))
	B.bone("Body", nil, 0, 1.15, 0)
	B.bone("Head", "Body", 0, 0.75, 0)
	B.bone("Tail1", "Body", 0, 0.1, 0.4)
	B.bone("Bloom", "Head", 0, 0.8, 0)
	for _, side in { 1, -1 } do
		local suffix = if side == 1 then "R" else "L"
		B.bone("Arm" .. suffix, "Body", side * 0.42, 0.42, 0, { 0, 0, side * 50 })
		B.leg("F" .. suffix, "Body", { side * 0.26, -0.15, -0.15 }, 0.6, 0.62, { side * 0.5, 0.08, -0.4 }, -1, { side * 0.6, 0, -1 })
		B.leg("B" .. suffix, "Body", { side * 0.26, -0.15, 0.2 }, 0.6, 0.62, { side * 0.5, 0.08, 0.5 }, -1, { side * 0.8, 0, 0.6 })
	end
	B.on("Body")
	B.egg({ 0, 0.2, 0 }, { 0.95, 1.1, 0.9 }, bark)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local x, z = math.cos(angle), math.sin(angle)
		B.tri({ x * 0.3 - z * 0.22, 0.45, z * 0.3 + x * 0.22 }, { x * 0.3 + z * 0.22, 0.45, z * 0.3 - x * 0.22 }, { x * 0.95, -0.25, z * 0.95 }, 0.06, leaf)
	end
	B.on("Head")
	B.egg({ 0, 0.35, 0 }, { 1.05, 0.95, 1 }, leaf)
	B.pair(function()
		B.egg({ 0.25, 0.36, -0.44 }, { 0.24, 0.3, 0.12 }, eye, { 0, 0, 12 })
	end)
	B.tri({ -0.16, 0.12, -0.5 }, { 0.16, 0.12, -0.5 }, { 0, 0, -0.52 }, 0.05, paint(rgb(20, 24, 20), M.SmoothPlastic))
	B.on("Bloom")
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local x, z = math.cos(angle), math.sin(angle)
		B.tri({ -z * 0.24, 0, x * 0.24 }, { z * 0.24, 0, -x * 0.24 }, { x * 0.72, 0.52, z * 0.72 }, 0.06, petal)
	end
	B.ball({ 0, 0.14, 0 }, 0.17, eye)
	B.pair(function(side, suffix)
		B.on("Arm" .. suffix)
		B.rod({ 0, 0, 0 }, { 0, -0.7, 0 }, 0.09, bark)
		B.cone({ 0, -0.62, 0 }, 0.16, 0.9, 4, paint(light(main, 0.2), M.Wood), { 180, 0, 0 })
	end)
	B.on("Tail1")
	B.tri({ -0.16, 0, 0 }, { 0.16, 0, 0 }, { 0, 0.3, 0.9 }, 0.06, leaf)
	for _, name in { "FR", "FL", "BR", "BL" } do
		B.on(name .. "1")
		B.limb(0.6, 0.12, 0.09, bark)
		B.on(name .. "2")
		B.cone({ 0, 0.05, 0 }, 0.1, 0.75, 4, bark, { 180, 0, 0 })
	end
	return { Kind = "Beast", Gait = "Quad", Grounded = true, Height = 2.9, Stride = 2.6, Reach = 0.4, Lift = 0.3, Hit = "THit", Stagger = "THit", Death = "TDeath" }
end

local function crawler(B)
	local main, accent = B.P.Main or rgb(52, 58, 82), B.P.Accent or rgb(96, 226, 255)
	local shell, deep = paint(main, M.Slate), paint(dark(main, 0.45), M.Slate)
	local shard, edge = { Color = accent, Material = M.Glass, Transparency = 0.12 }, glow(accent)
	B.bone("Body", nil, 0, 1.75, 0)
	B.bone("Head", "Body", 0, 0, -1)
	B.bone("Jaw", "Head", 0, -0.2, -0.45)
	B.bone("Tail1", "Body", 0, 0.1, 0.85)
	for _, side in { 1, -1 } do
		local suffix = if side == 1 then "R" else "L"
		for index = 1, 3 do
			local z = -0.75 + (index - 1) * 0.75
			B.leg(suffix .. index, "Body", { side * 0.7, 0, z }, 1.5, 2.05, { side * 2.25, 0.05, z * 1.9 }, -1, { side, 1.3, 0 })
		end
	end
	B.on("Body")
	B.egg({ 0, 0, 0 }, { 1.9, 1.1, 2.4 }, shell)
	B.egg({ 0, 0.28, -0.1 }, { 1.6, 0.9, 1.8 }, deep)
	B.on("Head")
	B.egg({ 0, 0, -0.2 }, { 1.15, 0.8, 1.1 }, shell)
	B.pair(function()
		for index = 0, 2 do
			B.ball({ 0.14 + index * 0.17, 0.16 + index * 0.05, -0.66 + index * 0.12 }, 0.09 - index * 0.012, edge)
		end
	end)
	B.on("Jaw")
	B.pair(function()
		B.rod({ 0.22, 0, -0.1 }, { 0.42, -0.1, -0.6 }, 0.1, deep)
		B.cone({ 0.42, -0.1, -0.55 }, 0.1, 0.6, 4, paint(rgb(200, 196, 210), M.SmoothPlastic), { -100, 24, 0 })
	end)
	B.on("Tail1")
	B.egg({ 0, 0.1, 0.75 }, { 2, 1.6, 2.1 }, shell)
	-- Geode of singing crystal
	for index = 0, 8 do
		local angle, ring = index * 2.4, 0.25 + (index % 3) * 0.28
		B.crystal(
			{ math.cos(angle) * ring, 0.55, 0.75 + math.sin(angle) * ring },
			0.2 - (index % 3) * 0.03,
			1.7 - ring * 1.1,
			if index % 3 == 0 then edge else shard,
			{ math.sin(angle) * 34 * ring + 8, 0, -math.cos(angle) * 40 * ring }
		)
	end
	for _, suffix in { "R", "L" } do
		for index = 1, 3 do
			B.on(suffix .. index .. "1")
			B.limb(1.5, 0.2, 0.15, shell)
			B.on(suffix .. index .. "2")
			B.ball({ 0, 0, 0 }, 0.2, edge)
			B.cone({ 0, 0, 0 }, 0.17, 2.1, 5, deep, { 180, 0, 0 })
		end
	end
	return { Kind = "Beast", Gait = "Hex", Grounded = true, Height = 3.4, Stride = 4.6, Reach = 0.95, Lift = 0.6, Hit = "CHit", Stagger = "CStagger", Death = "CDeath" }
end

--------------------------------------------------------------------------------
-- CONSTRUCTS
--------------------------------------------------------------------------------
local function golem(B)
	local main, accent = B.P.Main or rgb(96, 100, 116), B.P.Accent or rgb(120, 220, 255)
	local stone, pale = paint(main, M.Slate), paint(light(main, 0.14), M.Slate)
	local deep, core = paint(dark(main, 0.4), M.Basalt), glow(accent)
	local moss, fern = paint(rgb(82, 118, 88), M.Grass), paint(rgb(116, 164, 106), M.Grass)
	local shaded, night = paint(rgb(70, 102, 80), M.Grass), paint(rgb(12, 9, 18), M.SmoothPlastic)
	B.humanoid({
		Head = { 0, 1.42, -0.42 },
		UpperArmR = { 1.45, 1.28, 0 }, UpperArmL = { -1.45, 1.28, 0 },
		LowerArmR = { 0.1, -1.05, 0 }, LowerArmL = { -0.1, -1.05, 0 }, HandR = { 0, -1.1, 0 }, HandL = { 0, -1.1, 0 },
	})
	-- A weathered stone: two blocks turned against each other leave it without a straight edge
	local stones = 0
	local function rock(at, size, style, angles)
		stones += 1
		local a, lean = angles or { 0, 0, 0 }, if stones % 2 == 0 then 1 else -1
		B.block(at, { size[1] * 0.97, size[2] * 0.97, size[3] * 0.97 }, style, a)
		B.block(at, { size[1] * 0.95, size[2] * 0.93, size[3] * 0.96 }, style, { a[1] + 10 * lean, a[2] + 17 * lean, a[3] - 9 * lean })
	end
	-- Three flat strands of moss side by side, and a fern of thin fronds
	local function strand(x, y, z, length, yaw)
		for index = -1, 1 do
			local long = length * (if index == 0 then 1 elseif index == 1 then 0.72 else 0.56)
			local turn = math.rad(yaw or 0)
			B.wedge(
				{ x + index * 0.19 * math.cos(turn), y - long / 2, z - index * 0.19 * math.sin(turn) },
				{ 0.07, long, 0.26 },
				if index == 0 then moss else shaded,
				{ 0, (yaw or 0) + (if index < 0 then 90 else -90), 180 }
			)
		end
	end
	local function frond(x, y, z, size)
		for index = 0, 4 do
			local angle = index * 1.26 + x
			B.spike({ x, y, z }, { x + math.cos(angle) * size * 0.62, y + size * (0.62 + (index % 2) * 0.3), z + math.sin(angle) * size * 0.62 }, size * 0.2, fern)
		end
	end
	B.on("Hips")
	rock({ 0, 0.1, 0.02 }, { 1.62, 0.86, 1.16 }, deep)
	B.wedge({ 0, -0.02, -0.66 }, { 0.72, 0.98, 0.3 }, stone, { 180, 0, 0 })

	B.on("Torso")
	-- A dark core in plates with slanted edges: breast, flanks, back
	B.block({ 0, 0.84, 0.06 }, { 2.3, 1.94, 1.4 }, deep)
	B.block({ 0, 1.42, 0.24 }, { 2.66, 0.86, 1.4 }, stone, { 12, 0, 0 })
	B.pair(function()
		B.block({ 0.66, 1.02, -0.66 }, { 1.3, 1.12, 0.44 }, stone, { -7, -15, 4 })
		B.block({ 0.58, 0.16, -0.58 }, { 1.06, 0.66, 0.44 }, pale, { 9, -13, -7 })
		B.block({ 1.2, 0.72, 0.04 }, { 0.46, 1.5, 1.3 }, stone, { 0, 5, -9 })
		B.block({ 0.62, 0.98, 0.84 }, { 1.22, 1.3, 0.42 }, stone, { 6, 13, 5 })
		B.block({ 0.5, 0.14, 0.72 }, { 0.98, 0.7, 0.42 }, pale, { -10, 11, -6 })
	end)
	-- The black sun it was built to watch
	B.eclipse({ 0, 0.84, -1.04 }, 0.46, core, night, 8, { -5, 0, 0 })
	B.pair(function(side)
		B.strap({ 0.74, 1.14, -0.9 }, { 0.96, 1.22, -0.84 }, 0.05, 0.1, core)
		B.strap({ 0.96, 1.22, -0.84 }, { 1.02, 1.42, -0.8 }, 0.045, 0.1, core)
		B.strap({ 1.02, 1.42, -0.8 }, { 1.2, 1.56, -0.74 }, 0.035, 0.1, core)
		rock({ 1.5, 1.54, 0 }, { 1.16, 0.94, 1.36 }, stone, { 0, 6, -14 })
		B.egg({ 1.46, 1.9, 0.1 }, { 1.12, 0.62, 1.2 }, moss, { 0, 6, -14 })
		B.egg({ 1.74, 1.84, -0.3 }, { 0.72, 0.5, 0.74 }, moss, { 0, 30, -20 })
	end)
	B.egg({ 0.1, 1.68, 0.44 }, { 1.9, 0.5, 1.06 }, moss, { 10, 0, 3 })
	strand(-1.46, 1.94, -0.72, 0.9, 0)
	strand(1.5, 1.94, -0.72, 0.72, 0)
	strand(-0.1, 1.72, 1, 1, 0)
	strand(2.06, 1.84, 0.04, 0.84, 90)
	strand(-2.06, 1.84, 0.1, 0.7, 90)
	frond(1.24, 2.06, -0.24, 0.5)
	frond(-1.02, 2.0, 0.34, 0.44)
	frond(0.24, 1.9, 0.62, 0.52)
	-- Long watches: crystals grew on one shoulder, a young tree on the other
	B.crystal({ 1.5, 2.02, 0.3 }, 0.17, 0.8, core, { 20, 0, -24 })
	B.crystal({ 1.78, 1.96, 0.02 }, 0.12, 0.5, core, { -12, 0, -38 })
	B.tube({ -1.5, 2.06, 0.16 }, { -1.58, 2.5, 0.12 }, 0.07, 0.05, paint(rgb(104, 82, 76), M.Wood), true)
	B.tube({ -1.58, 2.5, 0.12 }, { -1.42, 2.84, 0.2 }, 0.05, 0.04, paint(rgb(104, 82, 76), M.Wood), true)
	B.egg({ -1.34, 2.94, 0.22 }, { 0.86, 0.6, 0.84 }, fern, { 0, 0, 10 })
	B.egg({ -1.72, 2.78, 0.04 }, { 0.66, 0.5, 0.64 }, paint(rgb(96, 140, 96), M.Grass), { 0, 0, -12 })
	B.egg({ -1.48, 3.2, 0.1 }, { 0.58, 0.44, 0.58 }, paint(rgb(138, 184, 120), M.Grass))
	B.ball({ -1.16, 2.9, -0.16 }, 0.07, core)
	B.ball({ -1.84, 2.72, -0.22 }, 0.06, core)
	B.ball({ -1.5, 3.3, -0.14 }, 0.06, core)

	-- A face somebody took their time over: heavy brow, straight nose, closed mouth
	B.on("Head")
	rock({ 0, 0.36, 0.02 }, { 0.98, 0.92, 0.92 }, stone, { 4, 0, 0 })
	B.block({ 0, 0.68, -0.18 }, { 1.16, 0.26, 0.98 }, pale, { 8, 0, 0 })
	B.wedge({ 0, 0.38, -0.56 }, { 0.2, 0.44, 0.22 }, pale, { 0, 180, 0 })
	B.block({ 0, 0.08, -0.5 }, { 0.46, 0.05, 0.1 }, deep)
	B.pair(function()
		B.egg({ 0.25, 0.47, -0.49 }, { 0.25, 0.15, 0.14 }, core, { 0, 0, -7 })
		B.block({ 0.53, 0.3, 0 }, { 0.16, 0.5, 0.34 }, deep)
	end)
	B.egg({ 0.04, 0.8, 0.04 }, { 1.02, 0.4, 0.92 }, moss)
	strand(-0.56, 0.86, 0.02, 0.5, 90)

	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		rock({ 0.1, -0.5, 0 }, { 0.76, 1.12, 0.78 }, deep)
		B.on("LowerArm" .. suffix)
		rock({ 0, -0.5, 0 }, { 1.02, 1.3, 1.04 }, stone, { 0, 12, 0 })
		B.block({ 0, -0.98, 0 }, { 1.16, 0.18, 1.18 }, pale, { 0, 12, 0 })
		for index, spot in { { -0.1, -0.2, -0.3, 0.04 }, { -0.3, 0.04, -0.54, -0.1 }, { -0.54, -0.1, -0.8, 0.08 } } do
			B.strap({ 0.58, spot[1], spot[2] }, { 0.58, spot[3], spot[4] }, 0.07 - index * 0.012, 0.1, core, { 1, 0, 0 })
		end
		B.on("Hand" .. suffix)
		rock({ 0, -0.3, 0 }, { 0.98, 0.72, 0.98 }, deep, { 0, 8, 0 })
		for index = -1, 1 do
			B.block({ index * 0.36, -0.7, -0.24 }, { 0.3, 0.46, 0.38 }, stone, { 18, index * -6, index * 7 })
			B.block({ index * 0.38, -1, -0.12 }, { 0.25, 0.4, 0.3 }, pale, { -20, index * -6, index * 4 })
		end
		B.block({ -0.56, -0.5, -0.24 }, { 0.28, 0.52, 0.3 }, stone, { 12, 0, 24 })
		B.on("UpperLeg" .. suffix)
		rock({ 0.08, -0.36, 0 }, { 0.84, 0.98, 0.88 }, deep)
		B.on("LowerLeg" .. suffix)
		rock({ 0.08, -0.42, 0 }, { 0.98, 1.06, 1 }, stone, { 0, 6, 0 })
		B.on("Foot" .. suffix)
		B.block({ 0.08, -0.04, -0.04 }, { 1.08, 0.44, 1.1 }, deep)
		for index = -1, 1 do
			B.wedge({ 0.08 + index * 0.35, -0.07, -0.74 }, { 0.32, 0.38, 0.4 }, stone, { 0, index * -5, 0 })
		end
	end)
	return { Kind = "Humanoid", Gait = "Heavy", Height = 5.8, Hit = "GHit", Stagger = "GStagger", Death = "GDeath" }
end

local function sentinel(B)
	local main, accent = B.P.Main or rgb(222, 222, 238), B.P.Accent or rgb(255, 212, 122)
	local plate, gold = paint(main, M.Metal), paint(rgb(214, 172, 92), M.Metal)
	local lightStyle, veil = glow(accent), glow(accent, 0.5)
	B.humanoid({ UpperArmR = { 0.92, 1.32, 0 }, UpperArmL = { -0.92, 1.32, 0 }, LowerArmR = { 0.08, -0.8, 0 }, LowerArmL = { -0.08, -0.8, 0 } })
	B.bone("WingR", "Torso", 0.35, 1.3, 0.5)
	B.bone("WingL", "Torso", -0.35, 1.3, 0.5)
	B.on("Hips")
	-- No legs: the armour narrows to a point of light
	B.cone({ 0, 0.3, 0 }, 0.62, 2.6, 6, plate, { 180, 0, 0 })
	B.crystal({ 0, -1.5, 0 }, 0.15, 1.3, lightStyle, { 180, 0, 0 })
	B.pair(function()
		B.tri({ 0.4, 0.3, -0.1 }, { 0.62, 0.2, 0.3 }, { 0.72, -1.5, 0.25 }, 0.1, gold)
	end)
	B.cyl({ 0, 0.32, 0 }, 0.6, 0.18, gold)
	B.on("Torso")
	B.egg({ 0, 0.86, 0 }, { 1.45, 1.75, 0.98 }, plate)
	B.wedge({ 0, 1.02, -0.45 }, { 1.2, 0.95, 0.28 }, plate, { 5, 180, 0 })
	B.crystal({ 0, 0.62, -0.58 }, 0.13, 0.75, lightStyle)
	B.pair(function()
		B.egg({ 0.98, 1.46, 0 }, { 0.92, 0.56, 0.96 }, plate, { 0, 0, -18 })
		B.tri({ 0.8, 1.6, 0 }, { 1.2, 1.5, 0 }, { 1.65, 2.2, 0.1 }, 0.12, gold)
	end)
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		B.limb(0.8, 0.2, 0.16, plate)
		B.on("LowerArm" .. suffix)
		B.limb(0.72, 0.2, 0.15, plate)
		B.cyl({ 0, -0.55, 0 }, 0.23, 0.16, gold)
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.13, 0 }, { 0.3, 0.42, 0.34 }, gold)
		-- Wings are blades of light held in formation
		B.on("Wing" .. suffix)
		for index = 1, 5 do
			local spread = 14 + index * 24
			local length = 3 - math.abs(index - 2.5) * 0.36
			B.block({ math.sin(math.rad(spread)) * length * 0.62, math.cos(math.rad(spread)) * length * 0.62, 0.05 * index }, { 0.26, length, 0.06 }, if index % 2 == 0 then veil else lightStyle, { 0, 0, -spread })
		end
	end)
	B.on("Head")
	B.egg({ 0, 0.6, 0 }, { 0.92, 1.12, 1 }, plate)
	B.block({ 0, 0.62, -0.46 }, { 0.1, 0.62, 0.12 }, lightStyle)
	B.block({ 0, 0.72, -0.45 }, { 0.6, 0.09, 0.14 }, lightStyle)
	B.tri({ 0, 1.05, -0.3 }, { 0, 1.05, 0.42 }, { 0, 1.9, 0.5 }, 0.1, gold)
	for index = 0, 11 do
		local a, b = index / 12 * math.pi * 2, (index + 1) / 12 * math.pi * 2
		B.rod({ math.cos(a) * 0.92, 0.78 + math.sin(a) * 0.92, 0.5 }, { math.cos(b) * 0.92, 0.78 + math.sin(b) * 0.92, 0.5 }, 0.045, lightStyle)
	end
	-- Lance
	B.on("HandR")
	B.rod({ 0, -0.15, 2.4 }, { 0, -0.15, -2.4 }, 0.075, gold)
	B.crystal({ 0, -0.15, -2.2 }, 0.2, 1.9, lightStyle, { -90, 0, 0 })
	B.pair(function()
		B.tri({ 0.05, -0.15, -2.1 }, { 0.05, -0.15, -2.5 }, { 0.6, -0.15, -2 }, 0.08, gold)
	end)
	B.trail("HandR", { 0, -0.15, -2.2 }, { 0, -0.15, -4 })
	return { Kind = "Humanoid", Gait = "Hover", Height = 6.6, Legless = true, Wings = true, Hit = "SHit", Stagger = "SStagger", Death = "SDeath" }
end

return {
	Soldier = soldier,
	Archer = archer,
	Knight = knight,
	Shade = shade,
	Mage = mage,
	Wolf = wolf,
	Beast = beast,
	Thornling = thornling,
	Crawler = crawler,
	Golem = golem,
	Sentinel = sentinel,
}
