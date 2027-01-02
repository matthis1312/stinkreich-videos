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
	local void = soft(P.DarkVoid)
	local B = PartKit.carver(parent, frame, scale, stone)
	B.block({ 0, 0.7, 0 }, { 9, 1.4, 8 }, P.KeepDark)
	B.block({ 0, 1.7, 0 }, { 8, 0.8, 7 }, PartKit.shade(P.KeepDark, 1.25))
	B.block({ 0, 2.5, 0 }, { 7, 0.9, 6.2 }, stone)
	B.solid({ 0, 10.5, 0 }, { 4.4, 15, 3.4 })
	B.eclipse({ 0, 0.72, -4 }, 0.54, soft(stone, 1.1), void)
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
	B.eclipse({ 0, 13.7, -1.72 }, 0.66, soft(stone, 1.1), void)
	B.drum({ 0, 15.6, 0 }, 1.1, 0.9, dark)
	-- Closed helm: a round skull, cheek and brow plates that meet in a ridge, and between
	-- them a slit with little light left in it
	B.drum({ 0, 16.7, 0.05 }, 1.14, 1.7)
	B.egg({ 0, 17.5, 0.05 }, { 2.28, 2.1, 2.28 })
	for _, side in { -1, 1 } do
		B.block({ side * 0.46, 16.35, -0.82 }, { 1.12, 1.4, 0.7 }, pale, { 5, side * -27, 0 })
		B.block({ side * 0.46, 17.54, -0.78 }, { 1.12, 0.46, 0.72 }, dark, { 5, side * -27, 0 })
		B.block({ side * 0.4, 17.18, -0.7 }, { 1, 0.36, 0.62 }, void, { 5, side * -27, 0 })
		if options.Eyes then
			B.block({ side * 0.36, 17.18, -0.76 }, { 0.5, 0.12, 0.62 }, PartKit.shade(options.Eyes, 0.62), { 5, side * -27, 0 })
		end
	end
	-- Narrow crest from the brow to the nape
	B.block({ 0, 18.4, -0.42 }, { 0.34, 0.6, 1.3 }, dark, { -24, 0, 0 })
	if not options.Broken then
		B.block({ 0, 18.62, 0.5 }, { 0.36, 0.74, 1.2 }, dark, { 13, 0, 0 })
		B.block({ 0, 17.75, 1.2 }, { 0.34, 1.7, 0.66 }, dark, { -15, 0, 0 })
	end
	-- Cloak: panels that overlap and spread towards the hem, gathered under the collar
	B.egg({ 0, 15.05, 0.55 }, { 5.2, 1.5, 3.4 }, dark)
	for index = 1, 5 do
		local x = (index - 3) * 1.08
		B.block({ x, 9.1, 1.92 + (1 - index % 2) * 0.3 }, { 1.76, 11.9, 0.5 }, if index % 2 == 0 then deep else dark, { -5.5, x * 7, x * 1.9 })
	end
	-- Greatsword with its point on the plinth
	B.block({ 0, 8.85, -3.05 }, { 1.08, 4.1, 0.3 }, pale)
	B.peak({ 0, 6.82, -3.05 }, { 1.08, 3.86, 0.3 }, pale, { 180, 0, 0 })
	B.block({ 0, 8.5, -3.05 }, { 0.22, 4.4, 0.4 }, deep)
	B.block({ 0, 11, -3.05 }, { 4, 0.5, 0.6 }, dark)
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
	local fold, hem, void = soft(style, 0.86), soft(style, 0.94), soft(P.DarkVoid)
	B.block({ 0, 0.45, 0 }, { 6, 0.9, 6 }, P.KeepDark)
	B.block({ 0, 1.05, 0 }, { 5.2, 0.5, 5.2 }, PartKit.shade(P.KeepDark, 1.25))
	B.solid({ 0, 5, 0.1 }, { 3.8, 7.4, 4 })
	-- Robe: two crossed tents of cloth, so eight creases run down to one even hem
	B.peak({ 0, 1.28, 0.3 }, { 4.3, 7.2, 4.3 }, hem)
	B.peak({ 0, 1.28, 0.3 }, { 3.56, 7.4, 3.56 }, nil, { 0, 45, 0 })
	for index = -2, 2 do
		local angle = rad(index * 38)
		local x, z = math.sin(angle), math.cos(angle)
		B.spike({ x * 1.95, 1.3, 0.25 + z * 1.95 }, { x * 1.1, 6, 0.1 + z * 0.9 }, 0.8, if index % 2 == 0 then fold else hem)
	end
	-- Cloth over the knees, lower legs behind
	B.wedge({ 0, 2.35, -1.5 }, { 3.5, 2.14, 2.1 })
	B.wedge({ 0, 1.9, -1.72 }, { 1.1, 1.24, 1.7 }, fold)
	B.wedge({ 0, 1.85, 2 }, { 3, 1.14, 1 }, hem, { 0, 180, 0 })
	-- Cape that falls from the neck over shoulders and elbows, wide cuffs, cupped hands
	B.peak({ 0, 4, -0.1 }, { 4.5, 4.4, 3 }, nil, { -7, 0, 0 })
	for _, side in { -1, 1 } do
		B.spike({ side * 0.68, 3.95, -2.1 }, { side * 1.7, 4.5, 0 }, 1.3, hem)
		B.egg({ side * 0.3, 4.15, -2.6 }, { 0.44, 0.36, 0.95 }, soft(style, 1.12), { 16, side * 14, side * 26 })
	end
	-- Hood bowed over the light: closed like a small house, the face lost far inside
	local H = B.sub({ 0, 5.7, -0.1 }, { -17, 0, 0 })
	for _, side in { -1, 1 } do
		H.block({ side * 1, 0.9, 0 }, { 0.42, 2.3, 2.3 }, nil, { 0, 0, side * 5 })
		H.block({ side * 0.48, 2.36, 0 }, { 0.42, 1.66, 2.34 }, nil, { 0, 0, side * 44 })
	end
	H.block({ 0, 1.1, 0.95 }, { 1.9, 2.4, 0.5 })
	H.block({ 0, 1.95, 0.92 }, { 1.26, 1.26, 0.48 }, nil, { 0, 0, 45 })
	H.spike({ 0, 2.3, 0.5 }, { 0, 1.7, 2.2 }, 1.5)
	H.block({ 0, 0.95, -0.3 }, { 1.7, 2, 1 }, void)
	H.block({ 0, 1.92, -0.3 }, { 1.06, 1.06, 0.98 }, void, { 0, 0, 45 })
	B.wedge({ 0, 5.4, -1 }, { 1.7, 0.9, 0.7 }, hem)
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
	-- Long gown: two crossed tents of cloth with a straight hem, flat folds laid on top
	B.peak({ 0, 2.76, 0 }, { 3.9, 12, 3.6 })
	B.peak({ 0, 2.76, 0 }, { 3.1, 12, 3.1 }, blue, { 0, 45, 0 })
	for _, turn in { -128, -58, 0, 58, 128, 180 } do
		local x, z = math.sin(rad(turn)), -math.cos(rad(turn))
		B.spike({ x * 1.7, 2.8, z * 1.56 }, { x * 0.8, 10.4, z * 0.7 }, 0.78, if turn % 128 == 0 then marble else blue)
	end
	B.drum({ 0, 9.9, 0 }, 1.22, 0.45, gold)
	B.spike({ 0.1, 9.9, -1 }, { 0.3, 6.6, -1.75 }, 0.4, gold)
	B.egg({ 0, 11.5, 0 }, { 2.9, 3.8, 2.1 })
	B.egg({ 0, 12.9, 0 }, { 4, 1.3, 2.3 }, blue)
	B.rod({ 0, 12.9, 0 }, { 0, 14, -0.05 }, 0.5)
	-- Lowered eyes, a narrow nose, long hair that frames the face
	B.egg({ 0, 14.8, -0.12 }, { 1.5, 1.95, 1.6 })
	B.wedge({ 0, 14.75, -0.94 }, { 0.2, 0.62, 0.26 })
	B.egg({ 0, 15.1, 0.34 }, { 1.95, 2.2, 1.8 }, blue)
	for _, side in { -1, 1 } do
		B.block({ side * 0.34, 15.02, -0.84 }, { 0.42, 0.09, 0.14 }, soft(P.SkyRoof, 0.5), { 0, side * -18, side * -7 })
		B.spike({ side * 0.62, 15.6, -0.3 }, { side * 1, 12.2, -0.75 }, 0.72, blue)
	end
	-- Halo: the rim of the dark sun and nothing in it
	B.ring({ 0, 15.3, 1.1 }, 1.75, 0.24, 0.24, gold, nil, 14)
	-- One arm holds the spear, the other lies over the heart
	B.limb({ { 1.7, 12.8, 0 }, { 2.9, 11.2, -0.6 }, { 2.75, 12.3, -2 } }, { 0.46, 0.4 }, marble, 1.5)
	B.limb({ { -1.7, 12.8, 0 }, { -2.5, 10.9, -0.8 }, { -0.5, 12.1, -1.5 } }, { 0.46, 0.4 }, marble, 1.5)
	B.egg({ 2.75, 12.4, -2.2 }, { 0.8, 0.8, 0.8 })
	B.egg({ -0.3, 12.2, -1.5 }, { 0.9, 0.6, 0.5 }, nil, { 0, 0, 24 })
	B.drum({ 2.75, 9.6, -2.2 }, 0.2, 13.8, gold)
	B.drum({ 2.75, 16.5, -2.2 }, 0.34, 0.34, gold)
	B.peak({ 2.75, 17.3, -2.2 }, { 0.9, 2.5, 0.3 }, gold)
	B.peak({ 2.75, 17.32, -2.2 }, { 0.9, 0.7, 0.3 }, gold, { 180, 0, 0 })
	B.block({ 2.75, 17.7, -2.2 }, { 0.12, 1.3, 0.34 }, P.SkyGlow)
	-- Wings: three rows of feathers fanning out from the bone
	for _, side in { -1, 1 } do
		local broken = brokenWing and side > 0
		local shoulder, wrist, tip = { side * 1, 12.6, 0.9 }, { side * 4.3, 15.5, 1.3 }, { side * 6, 17, 1.4 }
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
			feather(side * (5.9 - t * 1.7), 16.9 - t * 1.6, 1.5 + t * 0.1, 38 + index * 12, 5.3 + t * 0.5, 1.1, if index % 2 == 0 then blue else marble)
		end
		for index = 1, 5 do
			local t = index / 5
			feather(side * (4.3 - t * 3.1), 15.3 - t * 2.5, 1.75, 128 + index * 7, 5.2 - t * 1.5, 1.1, if index % 2 == 0 then marble else blue)
		end
		for index = 1, 5 do
			local t = index / 5
			feather(side * (6 - t * 4.5), 17 - t * 4, 1.05, 88 + index * 11, 2.5, 1, if index % 2 == 0 then blue else marble)
		end
	end
end

-- Seated king of the Depths, carved from the cavern wall: about 34 studs tall at scale 1.
function Statues.colossus(parent, frame, scale, glow)
	local stone, trim, dark = soft(P.DeepStone), soft(P.DeepTrim), soft(P.DeepStoneDark)
	local bronze, shade, void = soft(P.DeepBronze), soft(P.DeepStone, 0.82), soft(P.DarkVoid)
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
	B.eclipse({ 0, 17.4, -3.5 }, 2.3, bronze, void)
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
		B.rod({ side * 5.3, 8, -8.8 }, { side * 5.3, 1, -8.4 }, 2.2, shade)
		B.block({ side * 5.3, 4, -10.2 }, { 2.6, 5, 1.2 }, stone, { -3, 0, 0 })
		-- Foot: sole, instep under two crossed straps, five toes
		B.block({ side * 5.3, 0.3, -11.4 }, { 5.3, 0.6, 9.4 }, dark)
		B.wedge({ side * 5.3, 1.9, -11.2 }, { 4.4, 2.8, 5.4 }, trim)
		B.block({ side * 5.3, 1, -8 }, { 4.2, 1.4, 2.4 }, trim)
		for toe = -2, 2 do
			local big = if toe == -2 * side then 1 else 0
			B.egg({ side * 5.3 + toe * 1 - side * big * 0.1, 1.05 + big * 0.1, -14.3 - big * 0.4 + math.abs(toe + side * 0.8) * 0.2 }, { 1.06 + big * 0.3, 1.2 + big * 0.24, 2.6 }, trim)
		end
		for _, cross in { -1, 1 } do
			B.block({ side * 5.3, 2.02, -11.35 }, { 5.3, 0.4, 0.7 }, bronze, { -27, cross * 32, 0 })
		end
	end
	B.block({ 0, 7.6, -7 }, { 5, 9.6, 0.8 }, dark, { -4, 0, 0 })
	B.block({ 0, 3.4, -7.5 }, { 5.2, 1, 0.9 }, bronze, { -4, 0, 0 })
	-- Head: heavy brow, glowing eyes, braided beard, bronze crown
	B.drum({ 0, 24.6, 1 }, 2.6, 4, shade)
	B.egg({ 0, 28, 0.6 }, { 7, 8.4, 7.4 })
	B.block({ 0, 29.1, -2.4 }, { 5.8, 1.2, 2.2 }, trim, { 10, 0, 0 })
	B.wedge({ 0, 27.5, -3.4 }, { 1.3, 2.6, 1.4 }, trim)
	for _, side in { -1, 1 } do
		B.egg({ side * 1.6, 28.1, -2.9 }, { 1.7, 0.7, 0.8 }, glow, { 0, 0, side * 8 })
		B.egg({ side * 3.5, 27.6, 0.4 }, { 1, 2.4, 1.8 }, trim)
		-- Moustache and one short strand of beard on each side
		B.spike({ side * 0.2, 26.3, -3.3 }, { side * 3.1, 24.9, -2.9 }, 1, trim)
		B.spike({ side * 1.9, 25.8, -2.5 }, { side * 2.5, 22, -3.9 }, 1.7, trim)
	end
	-- Beard: one thick braid that ends in a bronze ring
	B.block({ 0, 25.1, -2.9 }, { 3.4, 1.7, 1.7 }, trim)
	for index = 0, 4 do
		local wide = 1.84 - index * 0.2
		B.block({ 0, 24.2 - index * 1.02, -3.66 - index * 0.2 }, { wide, wide, wide * 0.86 }, if index % 2 == 0 then trim else stone, { 10, 0, 45 })
	end
	B.drum({ 0, 19.35, -4.55 }, 0.7, 0.7, bronze, { 10, 0, 0 })
	B.peak({ 0, 19.1, -4.6 }, { 1.1, 1.5, 1 }, trim, { 190, 0, 0 })
	-- Crown: a band that sits on the brow, with points all the way round
	B.drum({ 0, 30.4, 0.6 }, 3.5, 1.7, bronze)
	for index = 0, 9 do
		local angle = index / 10 * math.pi * 2
		local tall = if index % 2 == 0 then 3.1 else 2
		B.peak({ math.sin(angle) * 3.1, 31, 0.6 - math.cos(angle) * 3.1 }, { 1.7, tall, 0.8 }, bronze, { 0, -math.deg(angle), 0 })
	end
	-- What the centuries did
	local scar = PartKit.with(void, { Shadow = false })
	B.crack({ -7.6, 22.6, 2 }, { 7.6, 6.2, 8 }, { { -52, 34 }, { -34, 20 }, { -42, 4 }, { -18, -4 }, { -24, -22 } }, 0.3, scar, { 0, 0, 14 })
	B.crack({ 0, 18, 2 }, { 14, 14, 9.4 }, { { 62, 26 }, { 54, 14 }, { 60, 6 }, { 50, -8 } }, 0.3, scar)
	B.line({ { 5.9, 6.4, -10.95 }, { 5.2, 5.1, -10.9 }, { 5.8, 4.1, -10.85 }, { 4.9, 2.6, -10.75 } }, 0.28, scar)
end

-- Gorrath's younger brother, never finished: the same kind of body as the boss
-- (Blueprints/Bosses) in bare stone. It lies on its back, the head towards -Z, arms at its
-- sides, and where the furnace would burn there is only a dark socket.
function Statues.golem(parent, frame)
	local stone, trim, dark = soft(P.DeepStone), soft(P.DeepTrim), soft(P.DeepStoneDark, 1.15)
	local bronze, void = soft(P.DeepBronze), soft(P.DarkVoid)
	PartKit.block(parent, frame * CF(0, 1.4, -2), V3(13, 7, 11), PartKit.with(P.DeepStone, { Transparency = 1, Shadow = false }))
	PartKit.block(parent, frame * CF(0, 0.6, 9), V3(8, 5, 11), PartKit.with(P.DeepStone, { Transparency = 1, Shadow = false }))
	-- From here on as if it stood upright and looked at -Z
	local B = PartKit.carver(parent, frame * CF(0, 1.6, 4) * A(0, math.pi, 0) * A(rad(90), 0, 0), 4.1, P.DeepStone)
	B.block({ 0, -0.4, -0.25 }, { 1.7, 0.8, 1.15 }, dark)
	B.block({ 0, 0.06, -0.28 }, { 1.95, 0.28, 1.3 }, bronze)
	-- Belly, and a chest that widens towards the shoulders
	B.block({ 0, 0.55, -0.28 }, { 1.9, 0.8, 1.2 }, stone)
	B.block({ 0, 1.5, -0.3 }, { 2.7, 1.3, 1.45 }, stone)
	B.peak({ 0, 2.1, -0.3 }, { 2.7, 0.9, 1.45 }, stone)
	B.eclipse({ 0, 1.46, -1.05 }, 0.62, bronze, void)
	-- Long neck, and a round head that has rolled to one side: brow, two empty sockets, jaw
	B.drum({ 0, 2.7, -0.2 }, 0.4, 1, dark)
	local H = B.sub({ 0, 3.62, -0.2 }, { 0, 34, 0 })
	H.egg({ 0, 0, 0 }, { 1.44, 1.5, 1.4 }, trim)
	H.block({ 0, 0.22, -0.6 }, { 1.24, 0.24, 0.36 }, stone, { 8, 0, 0 })
	H.wedge({ 0, -0.14, -0.72 }, { 0.22, 0.5, 0.24 }, trim)
	H.block({ 0, -0.5, -0.5 }, { 0.84, 0.36, 0.56 }, stone)
	for _, side in { -1, 1 } do
		H.block({ side * 0.32, 0, -0.62 }, { 0.34, 0.24, 0.2 }, void)
		-- Arms along the body, fists closed
		B.block({ side * 1.72, 1.7, -0.1 }, { 1.06, 1.2, 1.2 }, trim, { 0, side * -8, side * -10 })
		B.rod({ side * 1.84, 1.5, -0.16 }, { side * 1.94, 0.5, -0.16 }, 0.36, dark)
		B.block({ side * 1.98, -0.06, -0.18 }, { 0.8, 1.24, 0.9 }, stone, { 0, 0, side * 2 })
		B.block({ side * 2, -0.66, -0.18 }, { 0.92, 0.2, 1.02 }, bronze, { 0, 0, side * 2 })
		B.block({ side * 2.02, -1.08, -0.2 }, { 0.76, 0.66, 0.84 }, trim)
		-- Legs, feet upright
		B.rod({ side * 0.6, -0.6, -0.2 }, { side * 0.66, -1.5, -0.2 }, 0.42, dark)
		B.block({ side * 0.66, -1.42, -0.36 }, { 0.9, 0.7, 1 }, trim, { 0, 45, 0 })
		B.block({ side * 0.68, -2.1, -0.22 }, { 0.96, 1.1, 1.06 }, stone)
		B.block({ side * 0.7, -2.86, -0.4 }, { 1.06, 0.46, 1.56 }, trim)
	end
	for finger = -1, 1 do
		B.block({ -2.02 + finger * 0.25, -1.1, -0.64 }, { 0.2, 0.6, 0.12 }, stone)
		B.block({ 2.02 + finger * 0.25, -1.1, -0.64 }, { 0.2, 0.6, 0.12 }, stone)
	end
end

return Statues
