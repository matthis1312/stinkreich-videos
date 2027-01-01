--!nonstrict
--[[
	Statue kit: every carved figure of the world. Figures look towards -Z of their frame and
	stand on the ground at its origin. Plinths and thrones carry players, the figures do not.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Statues = {}

local function soft(style, shade)
	return PartKit.with(if shade then PartKit.shade(style, shade) else style, { Collide = false })
end

-- Knight resting on his greatsword; scale 1 is roughly 19 studs tall.
-- options: Broken, Eyes, Style
function Statues.knight(parent, frame, scale, options)
	options = options or {}
	local stone = options.Style or P.KeepTrim
	local pale, dark, deep = soft(stone), soft(P.KeepDark, 1.15), soft(P.KeepDark, 0.8)
	local B = PartKit.carver(parent, frame, scale, stone)
	B.block({ 0, 0.7, 0 }, { 9, 1.4, 8 }, P.KeepDark)
	B.block({ 0, 1.7, 0 }, { 8, 0.8, 7 }, PartKit.shade(P.KeepDark, 1.25))
	B.block({ 0, 2.5, 0 }, { 7, 0.9, 6.2 }, stone)
	B.solid({ 0, 10.5, 0 }, { 4.4, 15, 3.4 })
	B.eclipse({ 0, 1.3, -4 }, 0.75, soft(stone, 1.1), deep)
	for _, side in { -1, 1 } do
		-- Sabatons, greaves, knees, thighs
		B.wedge({ side * 1.3, 3.5, -0.7 }, { 1.5, 1.1, 2.8 }, dark)
		B.rod({ side * 1.35, 3.2, 0.1 }, { side * 1.3, 6.6, 0 }, 0.78)
		B.egg({ side * 1.3, 6.7, -0.25 }, { 1.9, 1.6, 2 }, dark)
		B.rod({ side * 1.3, 6.6, 0 }, { side * 1, 9.9, 0 }, 0.95)
		-- Skirt of plates
		B.block({ side * 1, 9, -1.15 }, { 1.9, 2.9, 0.4 }, pale, { 9, side * 12, side * 4 })
		B.block({ side * 2, 9.1, 0.1 }, { 0.4, 2.6, 2.2 }, dark, { 0, 0, side * 9 })
		-- Two plates on each shoulder, arms folded onto the hilt
		B.egg({ side * 2.8, 14.9, 0 }, { 2.9, 1.9, 3 }, dark, { 0, 0, side * -16 })
		B.egg({ side * 3.1, 14, 0 }, { 2.3, 1.7, 2.6 }, pale, { 0, 0, side * -10 })
		if not (options.Broken and side > 0) then
			B.rod({ side * 2.95, 14, -0.2 }, { side * 2.8, 11.9, -1.5 }, 0.74)
			B.egg({ side * 2.8, 11.8, -1.5 }, { 1.5, 1.5, 1.6 }, dark)
			B.rod({ side * 2.8, 11.8, -1.5 }, { side * 0.6, 11.9, -3 }, 0.62)
			B.egg({ side * 0.4, 12 + side * 0.25, -3.05 }, { 1.3, 1, 1.3 }, dark)
		end
	end
	B.block({ 0, 10.4, 0 }, { 3.5, 0.8, 2.5 }, dark)
	B.drum({ 0, 10.4, -1.3 }, 0.55, 0.3, pale, { 90, 0, 0 })
	B.egg({ 0, 11.6, 0 }, { 3.3, 3.2, 2.3 })
	B.egg({ 0, 13.5, -0.1 }, { 4.7, 4, 3.3 })
	B.eclipse({ 0, 13.6, -1.72 }, 0.72, pale, deep)
	B.drum({ 0, 15.6, 0 }, 1.1, 0.9, dark)
	-- Closed helm with a crest
	B.egg({ 0, 17, 0 }, { 2.3, 2.9, 2.5 })
	B.block({ 0, 16.5, -0.8 }, { 1.7, 2, 1 }, pale, { 6, 0, 0 })
	B.block({ 0, 17.1, -1.27 }, { 1.7, 0.24, 0.2 }, options.Eyes or deep, { 6, 0, 0 })
	B.block({ 0, 16.1, -1.36 }, { 0.16, 1, 0.14 }, deep, { 6, 0, 0 })
	if not options.Broken then
		B.egg({ 0, 18.5, 0.5 }, { 0.5, 2, 3.4 }, dark, { -16, 0, 0 })
	end
	-- Cloak in folds
	B.egg({ 0, 15.1, 0.5 }, { 4.9, 1.1, 2.9 }, dark)
	for index, fold in { { -1.9, 11, 12 }, { -0.7, 11.6, 4 }, { 0.7, 11.3, -5 }, { 1.9, 10.8, -12 } } do
		B.block({ fold[1], 15.2 - fold[2] / 2, 1.85 + (index % 2) * 0.22 }, { 1.5, fold[2], 0.5 }, if index % 2 == 0 then dark else deep, { -6, fold[3], fold[1] * 1.2 })
	end
	-- Greatsword
	B.block({ 0, 6.9, -3.05 }, { 1, 8, 0.3 }, dark)
	B.block({ 0, 7.2, -3.05 }, { 0.3, 7, 0.42 }, pale)
	B.block({ 0, 11, -3.05 }, { 4, 0.5, 0.6 })
	for _, side in { -1, 1 } do
		B.ball({ side * 2, 11, -3.05 }, 0.42)
	end
	B.drum({ 0, 12, -3.05 }, 0.26, 2, dark)
	B.ball({ 0, 13.1, -3.05 }, 0.5)
	if options.Broken then
		-- What the years knocked off lies where it fell
		B.egg({ 4.9, 1, -4 }, { 0.6, 2, 3.2 }, dark, { 20, 50, 78 })
		B.rod({ 3.4, 0.5, -5 }, { 5.6, 0.6, -5.4 }, 0.62)
		B.egg({ 5.9, 0.6, -5.5 }, { 1.3, 1, 1.3 }, dark)
	end
end

-- Kneeling mourner who shelters a small light in cupped hands.
function Statues.mourner(parent, frame, scale, style)
	style = style or P.KeepTrim
	local B = PartKit.carver(parent, frame, scale, style)
	local fold, hem, deep = soft(style, 0.84), soft(style, 0.92), soft(P.DarkVoid)
	B.block({ 0, 0.45, 0 }, { 6, 0.9, 6 }, P.KeepDark)
	B.block({ 0, 1.05, 0 }, { 5.2, 0.5, 5.2 }, PartKit.shade(P.KeepDark, 1.25))
	B.solid({ 0, 5, 0.1 }, { 3.8, 7.4, 4 })
	-- Robe: wide at the ground, narrow at the shoulders, creased from top to hem
	B.egg({ 0, 1.5, 0.45 }, { 4.9, 6.2, 4.9 }, hem)
	B.egg({ 0, 4.3, 0.3 }, { 3.2, 5.6, 2.8 }, nil, { -9, 0, 0 })
	B.egg({ 0, 1.7, -1.1 }, { 4.2, 2.5, 3.6 })
	for index = -1, 1 do
		B.taper({ index * 0.6, 2.8, -1.1 }, { index * 1.2, 1.3, -2.8 }, 0.2, fold, 0)
	end
	for index = 0, 8 do
		local angle = math.rad(-116 + index * 29)
		local x, z = math.sin(angle), math.cos(angle)
		B.taper({ x * 1.3, 6, 0.1 + z * 1.05 }, { x * 2.5, 1.2, 0.45 + z * 2.5 }, if index % 2 == 0 then 0.3 else 0.22, if index % 2 == 0 then fold else nil, 0)
	end
	for _, side in { -1, 1 } do
		-- Wide sleeves, bent arms, cupped hands
		B.taper({ side * 1.45, 6, 0 }, { side * 1.9, 3.7, -0.9 }, 0.66, nil, 0.2)
		B.taper({ side * 0.75, 4, -1.9 }, { side * 2, 4.2, -0.3 }, 0.56, hem, 0.5)
		B.egg({ side * 0.3, 4.15, -2.6 }, { 0.44, 0.36, 0.95 }, soft(style, 1.12), { 16, side * 14, side * 26 })
	end
	B.egg({ 0, 5.9, 0 }, { 3.5, 2.3, 2.6 }, nil, { -12, 0, 0 })
	-- Long cowl bowed over the light: crown, a fall of cloth down the back, and two edges
	-- that close to a point above the brow; the face is lost in their shadow
	B.egg({ 0, 7.1, -0.35 }, { 2.3, 3, 2.5 }, nil, { -24, 0, 0 })
	B.egg({ 0, 6.2, 0.5 }, { 3, 3, 1.9 }, nil, { -24, 0, 0 })
	for _, side in { -1, 1 } do
		B.taper({ side * 0.24, 8.3, -1 }, { side * 1.04, 5.9, -1.2 }, 0.36, hem, 0.06)
		B.taper({ side * 1.1, 7.2, 0.1 }, { side * 1.5, 5, 0.5 }, 0.3, fold, 0.2)
	end
	B.egg({ 0, 6.95, -1.2 }, { 1.5, 2.1, 0.9 }, deep, { -20, 0, 0 })
	local light = B.egg({ 0, 4.62, -2.6 }, { 0.46, 0.76, 0.46 }, P.WindowWarm)
	light.Name = "HeldLight"
end

-- Winged warden of Aetherion with a tall spear; scale 1 is roughly 22 studs to the wingtip.
function Statues.winged(parent, frame, scale, brokenWing)
	local marble, blue, gold = soft(P.SkyMarble), soft(P.SkyMarbleBlue), soft(P.SkyGold)
	local B = PartKit.carver(parent, frame, scale, P.SkyMarble)
	B.block({ 0, 0.8, 0 }, { 8, 1.6, 8 }, P.SkyMarbleBlue)
	B.block({ 0, 2, 0 }, { 7, 0.8, 7 }, P.SkyMarble)
	B.block({ 0, 2.6, 0 }, { 6.4, 0.4, 6.4 }, P.SkyGold)
	B.solid({ 0, 9.2, 0 }, { 3.6, 12.8, 3.2 })
	-- Long gown in folds
	B.egg({ 0, 6.3, 0 }, { 2.9, 9.4, 2.6 })
	for index = 0, 6 do
		local angle = index / 7 * math.pi * 2
		local x, z = math.sin(angle), -math.cos(angle)
		B.taper({ x * 0.7, 9.6, z * 0.6 }, { x * 2.3, 2.7, z * 2.1 }, 0.74, if index % 2 == 0 then marble else blue, 0.1)
	end
	B.drum({ 0, 9.9, 0 }, 1.22, 0.45, gold)
	B.egg({ 0, 11.5, 0 }, { 2.9, 3.8, 2.1 })
	B.egg({ 0, 12.9, 0 }, { 4, 1.3, 2.3 }, blue)
	B.rod({ 0, 12.9, 0 }, { 0, 14, -0.05 }, 0.5)
	B.egg({ 0, 14.8, -0.1 }, { 1.5, 1.95, 1.6 })
	B.egg({ 0, 14.95, 0.35 }, { 1.95, 2.3, 1.7 }, blue)
	-- Halo: the eclipse, cast in gold
	B.eclipse({ 0, 15, 1.35 }, 2.1, gold, soft(P.SkyRoof, 0.7))
	-- One arm holds the spear, the other lies over the heart
	B.limb({ { 1.7, 12.8, 0 }, { 2.9, 11.2, -0.6 }, { 2.75, 12.3, -2 } }, { 0.46, 0.4 }, marble, 1.5)
	B.limb({ { -1.7, 12.8, 0 }, { -2.5, 10.9, -0.8 }, { -0.5, 12.1, -1.5 } }, { 0.46, 0.4 }, marble, 1.5)
	B.egg({ 2.75, 12.4, -2.2 }, { 0.8, 0.8, 0.8 })
	B.egg({ -0.3, 12.2, -1.5 }, { 0.9, 0.6, 0.5 }, nil, { 0, 0, 24 })
	B.drum({ 2.75, 9.6, -2.2 }, 0.2, 13.8, gold)
	B.block({ 2.75, 16.5, -2.2 }, { 1.7, 0.3, 0.3 }, gold)
	B.peak({ 2.75, 16.6, -2.2 }, { 1, 2.8, 0.4 }, P.SkyGlow)
	-- Wings: three rows of feathers fanning out from the bone
	for _, side in { -1, 1 } do
		local broken = brokenWing and side > 0
		local shoulder, wrist, tip = { side * 1, 12.6, 0.9 }, { side * 4.2, 16.4, 1.3 }, { side * 5.8, 18.6, 1.4 }
		local function feather(x, y, z, angle, length, wide, tone)
			local a = rad(angle)
			B.egg({ x + side * math.sin(a) * length / 2, y + math.cos(a) * length / 2, z }, { wide, length, 0.3 }, tone, { 0, 0, -side * angle })
		end
		if broken then
			B.rod(shoulder, { side * 2.9, 14.9, 1.1 }, 0.5)
			for index = 1, 3 do
				feather(side * (1 + index * 0.6), 12.6 + index * 0.7, 1.1, 146 - index * 16, 3.4 - index * 0.5, 0.95, if index % 2 == 0 then blue else marble)
			end
			-- Feathers of the fallen half lie at the foot of the plinth
			for index = 1, 4 do
				B.egg({ side * (4.9 + index * 0.35), 0.24 + index * 0.1, -2.6 + index * 1.15 }, { 1, 0.3, 4.6 - index * 0.5 }, if index % 2 == 0 then blue else marble, { 4, 40 + index * 23, 0 })
			end
			continue
		end
		B.limb({ shoulder, wrist, tip }, { 0.55, 0.42 }, marble, 1.5)
		for index = 1, 7 do
			local t = (index - 1) / 6
			feather(side * (5.9 - t * 1.9), 18.5 - t * 2.6, 1.5 + t * 0.1, 22 + index * 13, 7.6 - t * 1.9, 1.15, if index % 2 == 0 then blue else marble)
		end
		for index = 1, 5 do
			local t = index / 5
			feather(side * (4.1 - t * 2.9), 16.2 - t * 3.1, 1.75, 118 + index * 7, 5.2 - t * 1.5, 1.1, if index % 2 == 0 then marble else blue)
		end
		for index = 1, 5 do
			local t = index / 5
			feather(side * (5.9 - t * 4.4), 18.6 - t * 5.2, 1.05, 74 + index * 11, 2.7, 1, if index % 2 == 0 then blue else marble)
		end
	end
end

-- Seated king of the Depths, carved from the cavern wall: about 34 studs tall at scale 1.
function Statues.colossus(parent, frame, scale, glow)
	local stone, trim, dark = soft(P.DeepStone), soft(P.DeepTrim), soft(P.DeepStoneDark)
	local bronze, shade = soft(P.DeepBronze), soft(P.DeepStone, 0.82)
	local B = PartKit.carver(parent, frame, scale, P.DeepStone)
	-- Throne
	B.block({ 0, 1.2, 1 }, { 22, 3.4, 20 }, P.DeepStoneDark)
	B.block({ 0, 3.6, 2 }, { 19, 2.4, 16 }, PartKit.shade(P.DeepStoneDark, 1.15))
	B.block({ 0, 11, 7 }, { 17, 16, 6 }, P.DeepStoneDark)
	B.peak({ 0, 19, 8 }, { 17, 12, 4 }, dark)
	for _, side in { -1, 1 } do
		B.block({ side * 8.8, 8, 2.5 }, { 3, 7, 13 }, P.DeepStoneDark)
		B.egg({ side * 8.8, 11.6, -3.6 }, { 3.6, 2.4, 3 }, bronze)
	end
	B.solid({ 0, 19.6, 1.4 }, { 15, 25, 9 })
	B.solid({ 0, 6, -6 }, { 15, 10, 10 })
	-- Trunk
	B.egg({ 0, 10.4, 2 }, { 12, 8, 9 }, shade)
	B.egg({ 0, 18, 2 }, { 14, 14, 9.4 })
	B.egg({ 0, 18.8, -0.4 }, { 10.6, 9, 6.4 }, bronze)
	B.eclipse({ 0, 17.4, -3.5 }, 2.3, bronze, dark)
	B.peak({ 0, 17.4, -3.9 }, { 1.9, 1.9, 0.7 }, glow)
	B.peak({ 0, 17.4, -3.9 }, { 1.9, 1.9, 0.7 }, glow, { 0, 0, 180 })
	B.drum({ 0, 12.4, 1.2 }, 5, 1.6, bronze)
	for _, side in { -1, 1 } do
		-- Shoulders, arms laid along the throne, hands on the knees
		B.egg({ side * 7.6, 22.6, 2 }, { 7.6, 6.2, 8 }, trim, { 0, 0, side * -14 })
		B.egg({ side * 8, 20.6, 2 }, { 7.2, 3.2, 7.4 }, bronze, { 0, 0, side * -14 })
		B.limb({ { side * 9, 21, 2 }, { side * 9.6, 14.2, 1 }, { side * 5.8, 12, -7.4 } }, { 2.3, 1.95 }, stone, 1.5)
		B.egg({ side * 5.4, 11.6, -8.9 }, { 4.4, 2.4, 5 }, trim)
		for finger = 0, 3 do
			if not (side > 0 and finger == 2) then
				B.egg({ side * 5.4 + (finger - 1.5) * 1.1, 10.7, -11.4 }, { 1, 2.9, 1.1 }, trim, { 18, 0, 0 })
			end
		end
		-- Legs
		B.limb({ { side * 4.4, 8.4, 1 }, { side * 5.3, 8.6, -8.4 } }, { 3.1 }, stone, 1.3)
		B.egg({ side * 5.3, 8.6, -8.9 }, { 6.2, 5.8, 5.6 }, bronze)
		B.rod({ side * 5.3, 8, -9 }, { side * 5.3, 1.4, -8.6 }, 2.3, shade)
		B.egg({ side * 5.3, 4.6, -9.4 }, { 5, 7.4, 4 }, stone)
		B.block({ side * 5.3, 1.1, -11 }, { 5, 2.2, 7.4 }, trim)
		B.wedge({ side * 5.3, 1.1, -15.4 }, { 5, 2.2, 1.6 }, trim)
		B.block({ side * 5.3, 1.7, -12 }, { 5.4, 1.6, 1.2 }, bronze)
	end
	B.block({ 0, 7.6, -7 }, { 5, 9.6, 0.8 }, dark, { -4, 0, 0 })
	B.block({ 0, 3.4, -7.5 }, { 5.2, 1, 0.9 }, bronze, { -4, 0, 0 })
	-- Head: heavy brow, glowing eyes, braided beard, bronze crown
	B.drum({ 0, 24.6, 1 }, 2.6, 4, shade)
	B.egg({ 0, 28, 0.6 }, { 7, 8.4, 7.4 })
	B.block({ 0, 29.3, -2.4 }, { 5.8, 1.3, 2.2 }, trim, { 10, 0, 0 })
	B.wedge({ 0, 27.5, -3.4 }, { 1.3, 2.6, 1.4 }, trim, { 0, 180, 0 })
	for _, side in { -1, 1 } do
		B.egg({ side * 1.6, 28.2, -2.9 }, { 1.7, 0.7, 0.8 }, glow, { 0, 0, side * 8 })
		B.taper({ side * 1.7, 26, -2.5 }, { side * 2.9, 21.6, -3.9 }, 1.05, trim, 0.1)
		B.egg({ side * 3.5, 27.6, 0.4 }, { 1, 2.4, 1.8 }, trim)
	end
	B.taper({ 0, 25.8, -2.9 }, { 0, 19.9, -4.8 }, 1.5, trim, 0.1)
	B.egg({ 0, 22.2, -4.3 }, { 2.6, 0.9, 1.9 }, bronze)
	B.egg({ 0, 25.7, -3.3 }, { 4, 1.5, 1.7 }, trim)
	B.drum({ 0, 31.2, 0.7 }, 3.7, 1.6, bronze)
	for index = -2, 2 do
		local angle = index * 0.62
		B.peak({ math.sin(angle) * 3.3, 31.6, 0.7 - math.cos(angle) * 3.3 }, { 1.9, 3.7 - math.abs(index) * 0.6, 0.9 }, bronze, { 0, -math.deg(angle), 0 })
	end
end

-- Gorrath's younger brother, never finished: the same body as the boss (Blueprints/Bosses)
-- in bare stone. It lies on its back, the head towards -Z, the empty furnace open to the sky.
function Statues.golem(parent, frame)
	local stone, trim, dark = soft(P.DeepStone), soft(P.DeepTrim), soft(P.DeepStoneDark)
	local bronze, void, iron = soft(P.DeepBronze), soft(P.DarkVoid), soft(P.Iron)
	PartKit.block(parent, frame * CF(0, 1.4, -2), V3(13, 7, 11), PartKit.with(P.DeepStone, { Transparency = 1, Shadow = false }))
	PartKit.block(parent, frame * CF(0, 0.6, 9), V3(8, 5, 11), PartKit.with(P.DeepStone, { Transparency = 1, Shadow = false }))
	-- From here on as if it stood upright and looked at -Z
	local B = PartKit.carver(parent, frame * CF(0, 1.6, 4) * A(0, math.pi, 0) * A(rad(90), 0, 0), 4.1, P.DeepStone)
	B.block({ 0, 0.05, 0 }, { 2.1, 0.95, 1.4 }, dark)
	B.block({ 0, 0.36, 0 }, { 2.3, 0.3, 1.6 }, bronze)
	B.egg({ 0, 1.45, 0.05 }, { 3.3, 2.5, 2.3 }, stone)
	B.block({ 0, 1.95, 0.15 }, { 3.3, 1.05, 1.9 }, stone, { 6, 0, 0 })
	-- Furnace without a fire, two of five bars in place
	B.drum({ 0, 1.36, -0.92 }, 0.82, 0.4, bronze, { 90, 0, 0 })
	B.drum({ 0, 1.36, -0.97 }, 0.66, 0.4, void, { 90, 0, 0 })
	B.block({ -0.44, 1.36, -1.2 }, { 0.1, 1, 0.08 }, iron)
	B.block({ -0.2, 1.36, -1.2 }, { 0.1, 1.25, 0.08 }, iron)
	B.block({ 1.15, 0.5, -0.86 }, { 0.1, 1.3, 0.08 }, iron, { 30, 10, 40 })
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		B.ball({ math.cos(angle) * 0.74, 1.36 + math.sin(angle) * 0.74, -1.14 }, 0.075, iron)
	end
	-- Head: brow plate, closed eyes, one horn
	B.block({ 0, 2.5, -0.35 }, { 1.05, 0.95, 1.05 }, trim, { 4, 0, 0 })
	B.block({ 0, 3, -0.33 }, { 1.2, 0.2, 1.2 }, bronze, { 4, 0, 0 })
	B.block({ 0, 2.22, -0.88 }, { 0.72, 0.28, 0.2 }, dark, { 4, 0, 0 })
	B.taper({ 0.5, 2.8, -0.35 }, { 1.3, 3.3, -0.35 }, 0.2, dark, 0.1)
	for _, side in { -1, 1 } do
		B.block({ side * 0.25, 2.58, -0.9 }, { 0.32, 0.08, 0.1 }, void, { 4, 0, side * 8 })
		B.block({ side * 1.85, 2.15, 0 }, { 1.5, 1.05, 1.75 }, stone, { 0, side * 4, side * -12 })
		B.block({ side * 2, 1.3, 0.1 }, { 0.86, 1.2, 0.86 }, dark)
		B.drum({ side * 2.05, 0.8, 0.1 }, 0.42, 0.95, bronze, { 0, 0, 90 })
		B.block({ side * 2.15, 0.15, 0.1 }, { 1.2, 1.35, 1.2 }, stone, { 0, 8, side * 5 })
		B.block({ side * 2.2, -0.42, 0.1 }, { 1.3, 0.2, 1.3 }, bronze, { 0, 8, side * 5 })
		B.block({ side * 0.68, -0.5, 0 }, { 0.98, 1, 1 }, dark)
		B.block({ side * 0.7, -1.45, 0 }, { 1.2, 1.1, 1.2 }, stone, { 0, side * 5, 0 })
		B.block({ side * 0.7, -1.43, -0.62 }, { 0.5, 0.7, 0.1 }, bronze, { 0, side * 5, 0 })
	end
	B.block({ -1.92, 2.68, 0 }, { 1.62, 0.22, 1.9 }, bronze, { 0, -4, 12 })
	B.drum({ -1.4, 3.06, 0.5 }, 0.24, 1.3, dark, { 14, 0, 8 })
	-- One hand, one foot; the other foot still waits beside the leg
	B.block({ -2.25, -0.98, 0.1 }, { 1.2, 0.95, 1.2 }, trim, { 0, 8, -5 })
	for index = -1, 1 do
		B.block({ -2.25 + index * 0.38, -1.5, -0.2 }, { 0.33, 0.5, 0.5 }, stone, { 20, 0, 0 })
	end
	B.drum({ 2.25, -0.75, 0.1 }, 0.4, 0.5, iron)
	B.block({ -0.7, -2.2, -0.2 }, { 1.36, 0.46, 1.65 }, dark)
	B.block({ 1.35, -2.6, 0.55 }, { 1.36, 0.46, 1.65 }, dark, { 70, 30, 0 })
	-- Chisel and mallet where the last shift left them
	B.rod({ 0.5, 1.9, -1.2 }, { 0.66, 2.2, -1.2 }, 0.05, iron)
	B.rod({ 1.1, 1.5, -1.05 }, { 1.5, 1.2, -0.95 }, 0.05, soft(P.Timber))
	B.block({ 1.06, 1.53, -1.06 }, { 0.3, 0.2, 0.2 }, iron, { 0, 0, -36 })
end

return Statues
