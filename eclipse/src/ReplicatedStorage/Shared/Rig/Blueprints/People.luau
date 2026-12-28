--!nonstrict
--[[
	Townsfolk and the figure shown in the menus. One body, dressed by a `Look` table:
	Build, Robe, Trim, Skin, Hair, Style, Prop, Cape, Glow (see NpcConfig).
]]

local M = Enum.Material
local rgb = Color3.fromRGB

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

local function dye(color: Color3, material: Enum.Material?, extra: any?)
	local style = extra or {}
	style.Color = color
	style.Material = material or M.Fabric
	return style
end

local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local hair = {}
hair.Base = function(B, color)
	B.egg({ 0, 0.78, 0.09 }, { 1.24, 1.12, 1.2 }, color)
	-- Fringe: five overlapping locks
	for index = -2, 2 do
		B.tri({ index * 0.2 - 0.14, 1.12, -0.48 }, { index * 0.2 + 0.16, 1.1, -0.5 }, { index * 0.25 + 0.05, 0.66 - math.abs(index) * 0.06, -0.62 + math.abs(index) * 0.05 }, 0.1, color)
	end
	B.pair(function(side)
		B.tri({ 0.5, 1, -0.3 }, { 0.6, 0.95, 0.1 }, { 0.6, 0.2, -0.28 }, 0.12, color)
	end)
end
hair.Short = function(B, color)
	hair.Base(B, color)
	for index = -1, 1 do
		B.cone({ index * 0.24, 1.18, 0.12 }, 0.2, 0.34, 4, color, { 32 + index * 6, 0, -index * 22 })
	end
end
hair.Bun = function(B, color)
	hair.Base(B, color)
	B.ball({ 0, 1.32, 0.34 }, 0.34, color)
	B.rod({ -0.5, 1.42, 0.34 }, { 0.5, 1.28, 0.34 }, 0.035, dye(rgb(226, 190, 120), M.Metal))
end
hair.Beard = function(B, color)
	hair.Base(B, color)
	B.egg({ 0, 0.22, -0.34 }, { 0.92, 0.7, 0.5 }, color)
	B.cone({ 0, 0.12, -0.36 }, 0.34, 0.75, 5, color, { 180, 0, 0 })
	B.pair(function()
		B.egg({ 0.2, 0.4, -0.55 }, { 0.36, 0.13, 0.14 }, color, { 0, 0, -16 })
	end)
end
hair.Hat = function(B, color)
	B.egg({ 0, 0.72, 0.1 }, { 1.2, 0.96, 1.16 }, color)
	local straw = dye(rgb(196, 166, 104), M.WoodPlanks)
	B.cone({ 0, 0.96, 0 }, 1.25, 0.72, 8, straw)
	B.egg({ 0, 0.2, -0.36 }, { 0.7, 0.5, 0.4 }, color)
end
hair.Ponytail = function(B, color)
	hair.Base(B, color)
	B.ball({ 0, 1.14, 0.5 }, 0.2, dye(rgb(196, 62, 78)))
	B.on("Hair1")
	B.egg({ 0, -0.34, 0 }, { 0.4, 0.86, 0.36 }, color)
	B.on("Hair2")
	B.cone({ 0, 0.1, 0 }, 0.2, 0.95, 5, color, { 180, 0, 0 })
	B.on("Head")
end
hair.Braid = function(B, color)
	hair.Base(B, color)
	B.on("Hair1")
	for index = 0, 2 do
		B.ball({ 0, -index * 0.24, 0 }, 0.18 - index * 0.01, color)
	end
	B.on("Hair2")
	for index = 0, 2 do
		B.ball({ 0, -index * 0.22, 0 }, 0.15 - index * 0.025, color)
	end
	B.on("Head")
end
hair.Long = function(B, color)
	hair.Base(B, color)
	B.on("Hair1")
	B.block({ 0, -0.36, 0 }, { 1.05, 0.85, 0.24 }, color)
	B.on("Hair2")
	for index = -1, 1 do
		B.tri({ index * 0.34 - 0.2, 0.1, 0 }, { index * 0.34 + 0.2, 0.1, 0 }, { index * 0.36, -0.85 + math.abs(index) * 0.2, 0.04 }, 0.18, color)
	end
	B.on("Head")
end
hair.Tuft = function(B, color)
	hair.Base(B, color)
	for index = -2, 2 do
		B.cone({ index * 0.17, 1.2, 0.1 }, 0.17, 0.46 - math.abs(index) * 0.07, 4, color, { 14, 0, -index * 24 })
	end
end
hair.Hood = function(B, color, cloth)
	B.egg({ 0, 0.74, 0.12 }, { 1.4, 1.44, 1.32 }, cloth)
	B.cone({ 0, 1.02, 0.42 }, 0.5, 0.86, 6, cloth, { 62, 0, 0 })
	for index = -2, 2 do
		B.tri({ index * 0.18 - 0.12, 1.1, -0.48 }, { index * 0.18 + 0.14, 1.08, -0.5 }, { index * 0.24, 0.72, -0.6 }, 0.09, color)
	end
end
hair.Veil = function(B, color)
	local gauze = dye(color.Color, M.Fabric, { Transparency = 0.25 })
	B.egg({ 0, 0.72, 0 }, { 1.36, 1.4, 1.3 }, gauze)
	B.on("Hair1")
	B.block({ 0, -0.5, 0 }, { 1.4, 1.2, 0.1 }, gauze)
	B.on("Hair2")
	B.block({ 0, -0.5, 0 }, { 1.5, 1.1, 0.08 }, dye(color.Color, M.Fabric, { Transparency = 0.5 }))
	B.on("Head")
end

local props = {}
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
	local wood, iron = dye(rgb(98, 72, 52), M.Wood), dye(rgb(70, 72, 82), M.Metal)
	B.rod({ 0, -0.15, 0.5 }, { 0, -0.15, -1.2 }, 0.07, wood)
	B.block({ 0, -0.15, -1.2 }, { 0.42, 0.9, 0.42 }, iron)
end
props.Katana = function(B)
	-- Sheathed at the left hip
	B.on("Hips")
	B.rod({ -0.72, 0.35, -0.9 }, { -0.95, -0.35, 2 }, 0.1, dye(rgb(30, 26, 40), M.SmoothPlastic))
	B.cyl({ -0.7, 0.4, -1.05 }, 0.2, 0.07, dye(rgb(196, 160, 92), M.Metal), { 80, 0, 0 })
	B.rod({ -0.69, 0.42, -1.1 }, { -0.62, 0.62, -1.9 }, 0.085, dye(rgb(158, 44, 62)))
end
props.Daggers = function(B)
	B.on("Hips")
	B.pair(function(side)
		B.rod({ 0.55, 0.25, 0.5 }, { 0.95, -0.55, 0.62 }, 0.07, dye(rgb(26, 20, 34), M.SmoothPlastic))
		B.ball({ 0.52, 0.32, 0.49 }, 0.1, dye(rgb(206, 96, 255), M.Neon))
	end)
end
props.Book = function(B)
	B.on("HandL")
	local cover, page = dye(rgb(94, 40, 60)), dye(rgb(240, 232, 214), M.SmoothPlastic)
	B.block({ 0.3, -0.12, -0.32 }, { 0.62, 0.07, 0.8 }, cover, { 30, 0, 14 })
	B.block({ 0.28, -0.05, -0.34 }, { 0.54, 0.08, 0.72 }, page, { 30, 0, 14 })
	B.block({ -0.28, -0.12, -0.32 }, { 0.62, 0.07, 0.8 }, cover, { 30, 0, -14 })
	B.block({ -0.26, -0.05, -0.34 }, { 0.54, 0.08, 0.72 }, page, { 30, 0, -14 })
end
props.Satchel = function(B)
	B.on("Hips")
	B.block({ 0.72, -0.1, 0.1 }, { 0.3, 0.62, 0.72 }, dye(rgb(110, 78, 54), M.Leather))
	B.on("Torso")
	B.block({ 0, 0.8, -0.5 }, { 0.14, 1.9, 0.08 }, dye(rgb(92, 64, 44), M.Leather), { 0, 0, 34 })
end
props.Bow = function(B)
	B.on("Torso")
	local wood = dye(rgb(120, 96, 80), M.Wood)
	local last
	for index = -4, 4 do
		local t = index / 4
		local spot = { t * 0.9, 0.7 + t * 1.5, 0.72 + (1 - t * t) * 0.34 }
		if last then
			B.rod(last, spot, 0.06 - math.abs(t) * 0.02, wood)
		end
		last = spot
	end
	B.cyl({ -0.35, 0.9, 0.72 }, 0.2, 1.2, dye(rgb(66, 48, 60), M.Leather), { 0, 0, 24 })
end

local function person(B)
	local look = B.Options.Look or {}
	local build = look.Build or "Villager"
	local child, elder = build == "Child", build == "Elder"
	local broad = build == "Smith" or build == "Guard"
	local robed = elder or build == "Scholar" or build == "Spirit" or build == "Villager"
	local robe = dye(look.Robe or rgb(80, 80, 100), M.Fabric, { Shadow = true })
	local deep = dye(mix(look.Robe or rgb(80, 80, 100), BLACK, 0.35))
	local pale = dye(mix(look.Robe or rgb(80, 80, 100), WHITE, 0.14))
	local trim = dye(look.Trim or rgb(200, 180, 140), if broad then M.Leather else M.Fabric)
	local spirit = build == "Spirit"
	local skin = dye(look.Skin or rgb(226, 190, 166), M.SmoothPlastic, { Transparency = if spirit then 0.2 else 0 })
	local locks = dye(look.Hair or rgb(60, 50, 60), M.SmoothPlastic)

	B.humanoid({
		UpperArmR = { if broad then 0.86 else 0.72, 1.3, 0 },
		UpperArmL = { if broad then -0.86 else -0.72, 1.3, 0 },
		LowerArmR = { 0.13, -0.78, 0 },
		LowerArmL = { -0.13, -0.78, 0 },
		UpperLegR = { 0.36, 0, 0 },
		UpperLegL = { -0.36, 0, 0 },
	})
	if look.Style == "Ponytail" or look.Style == "Braid" or look.Style == "Long" or look.Style == "Veil" then
		B.dangle("Hair1", "Head", 0, if look.Style == "Ponytail" then 1.12 elseif look.Style == "Veil" then 0.9 else 0.55, if look.Style == "Braid" then 0.5 else 0.56, 0.72, 60)
		B.dangle("Hair2", "Hair1", 0, -0.72, 0, 0.8, 50)
	end
	if look.Cape then
		B.dangle("Cape1", "Torso", 0, 1.42, 0.5, 1.2, 80, { 5, 0, 0 })
		B.dangle("Cape2", "Cape1", 0, -1.2, 0, 1.2, 60)
		B.dangle("Cape3", "Cape2", 0, -1.2, 0, 0.9, 50)
	end

	-- Hips and robe
	B.on("Hips")
	B.egg({ 0, 0.12, 0 }, { 1.2, 0.8, 0.86 }, robe)
	B.cyl({ 0, 0.42, 0 }, 0.52, 0.24, trim)
	if robed then
		local hem = if elder or spirit then 1.72 else 1.25
		B.cone({ 0, 0.4 - hem - 0.1, 0 }, 0.98, hem * 2.1, 8, robe)
		if spirit then
			B.cone({ 0, -1.9, 0 }, 1.1, 1.4, 8, dye(look.Robe, M.Fabric, { Transparency = 0.45 }))
		end
		B.block({ 0, 0.4 - hem / 2, -0.74 }, { 0.32, hem, 0.06 }, trim, { 17, 0, 0 })
	else
		for index = 0, 3 do
			local angle = index * 90 + 45
			local x, z = math.sin(math.rad(angle)), math.cos(math.rad(angle))
			B.block({ x * 0.52, -0.18, z * 0.44 }, { 0.72, 0.85, 0.12 }, if index % 2 == 0 then robe else deep, { if z > 0 then -12 else 12, 0, x * 9 })
		end
	end

	-- Torso
	B.on("Torso")
	B.egg({ 0, 0.82, 0 }, { if broad then 1.75 else 1.42, 1.9, if broad then 1.12 else 0.92 }, robe)
	B.egg({ 0, 1.24, 0 }, { if broad then 1.95 else 1.55, 0.72, 0.86 }, pale)
	B.pair(function(side)
		-- Crossed collar
		B.block({ 0.2, 1.02, -0.45 }, { 0.16, 1.05, 0.09 }, trim, { 4, 0, 26 })
	end)
	if broad then
		B.block({ 0, 0.62, -0.5 }, { 1.05, 1.15, 0.1 }, dye(mix(look.Trim or BLACK, BLACK, 0.2), M.Leather), { 3, 0, 0 })
	end
	if build == "Guard" then
		local plate = dye(rgb(128, 132, 148), M.Metal, { Shadow = true })
		B.egg({ 0, 1.02, -0.06 }, { 1.72, 1.35, 1.12 }, plate)
		B.pair(function()
			B.egg({ 0.95, 1.42, 0 }, { 0.92, 0.6, 0.98 }, plate, { 0, 0, -16 })
		end)
	end
	B.cyl({ 0, 1.62, 0 }, 0.22, 0.34, skin)

	-- Arms
	B.pair(function(side, suffix)
		local thick = if broad then 0.27 else 0.21
		B.on("UpperArm" .. suffix)
		B.limb(0.78, thick, thick * 0.92, if build == "Smith" then skin else robe, 0.06)
		B.on("LowerArm" .. suffix)
		if robed and not child then
			-- Wide sleeves
			B.cone({ 0, -0.72, 0 }, 0.36, 1.2, 6, robe)
			B.cyl({ 0, -0.68, 0 }, 0.31, 0.1, trim)
		else
			B.limb(0.66, thick * 0.92, thick * 0.8, if build == "Smith" then skin else deep)
			B.cyl({ 0, -0.42, 0 }, thick * 1.05, 0.36, trim)
		end
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.13, 0 }, { 0.32, 0.42, 0.36 }, if build == "Guard" then deep else skin)
	end)

	-- Legs
	if not spirit then
		B.pair(function(side, suffix)
			B.on("UpperLeg" .. suffix)
			B.limb(0.8, 0.3, 0.24, deep)
			B.on("LowerLeg" .. suffix)
			B.limb(0.8, 0.24, 0.19, if robed then deep else trim)
			B.on("Foot" .. suffix)
			B.egg({ 0, -0.08, -0.13 }, { 0.42, 0.34, 0.82 }, dye(mix(look.Trim or BLACK, BLACK, 0.55), M.Leather))
		end)
	end

	-- Head
	B.on("Head")
	B.egg({ 0, 0.62, 0 }, { 1.08, 1.2, 1.06 }, skin)
	local iris = dye(look.Glow or rgb(90, 110, 150), if look.Glow then M.Neon else M.SmoothPlastic)
	B.pair(function()
		B.egg({ 0.23, 0.6, -0.49 }, { 0.17, 0.27, 0.08 }, dye(rgb(30, 26, 40), M.SmoothPlastic))
		B.egg({ 0.235, 0.57, -0.525 }, { 0.11, 0.16, 0.05 }, iris)
		B.egg({ 0.2, 0.66, -0.545 }, { 0.045, 0.06, 0.03 }, dye(WHITE, M.Neon))
		B.block({ 0.24, 0.8, -0.5 }, { 0.24, 0.045, 0.06 }, locks, { 0, 0, if build == "Ronin" or build == "Guard" then 12 else -6 })
	end)
	local make = hair[look.Style or "Short"] or hair.Short
	make(B, locks, robe)

	if look.Cape then
		local cape = dye(look.Cape, M.Fabric, { Shadow = true })
		B.on("Torso")
		B.pair(function()
			B.egg({ 0.62, 1.44, 0.16 }, { 0.72, 0.36, 0.72 }, cape, { 0, 0, -14 })
		end)
		B.on("Cape1")
		B.block({ 0, -0.6, 0 }, { 1.5, 1.24, 0.1 }, cape)
		B.on("Cape2")
		B.block({ 0, -0.6, 0 }, { 1.72, 1.24, 0.1 }, cape)
		B.on("Cape3")
		for index = -1, 1 do
			B.tri({ index * 0.6 - 0.32, 0.05, 0 }, { index * 0.6 + 0.32, 0.05, 0 }, { index * 0.62, -0.72 - (index % 2) * 0.26, 0 }, 0.1, cape)
		end
	end
	local prop = props[look.Prop or ""]
	if prop then
		prop(B)
	end
	-- The menu figure carries whatever the player has equipped
	local weapon = B.Options.Weapon
	if weapon then
		B.weapon("HandR", weapon)
		if B.Options.Dual then
			B.weapon("HandL", weapon)
		end
	end
	return { Kind = "Humanoid", Height = 5.4 }
end

-- A weapon on its own, upright; used by inventory previews
local function weaponStand(B)
	B.bone("Mount", nil, 0, 1.6, 0, { 90, 0, 0 })
	B.weapon("Mount", B.Options.Weapon)
	return { Kind = "Prop", Height = 7, Grounded = true }
end

return { Person = person, WeaponStand = weaponStand }
