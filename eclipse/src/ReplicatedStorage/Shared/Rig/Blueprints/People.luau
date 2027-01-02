--!nonstrict
--[[
	Townsfolk and the figure shown in the menus. One body, dressed by a `Look` table (see
	NpcConfig): Build, Robe, Trim, Skin, Hair, Style, Prop, Cape, Glow, Mood and Extra.

	People/Hair cuts the hair, People/Face draws the face, People/Belongings holds what one
	person carries and is remembered by. People/Drape keeps everything worn on the surface.
]]

local People = script.Parent.Parent.People
local Belongings = require(People.Belongings)
local Drape = require(People.Drape)
local Face = require(People.Face)
local Hair = require(People.Hair)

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
local DEFAULT = rgb(80, 80, 100)

local function person(B)
	local look = B.Options.Look or {}
	local build = look.Build or "Villager"
	local child, elder, spirit = build == "Child", build == "Elder", build == "Spirit"
	local guard, smith = build == "Guard", build == "Smith"
	local broad = smith or guard
	local robed = elder or spirit or build == "Scholar" or build == "Villager"

	local cloth, border = look.Robe or DEFAULT, look.Trim or rgb(200, 180, 140)
	local robe = dye(cloth, M.Fabric, { Shadow = true })
	local deep = dye(mix(cloth, BLACK, 0.38))
	local pale = dye(mix(cloth, WHITE, 0.16))
	local trim = dye(border, if broad then M.Leather else M.Fabric)
	local lining = dye(mix(border, WHITE, 0.3))
	local boot = dye(mix(border, BLACK, 0.62), M.Leather)
	local sole = dye(mix(border, BLACK, 0.8), M.Leather)
	local skin = dye(look.Skin or rgb(226, 190, 166), M.SmoothPlastic, { Transparency = if spirit then 0.2 else 0 })
	local locks = dye(look.Hair or rgb(60, 50, 60), M.SmoothPlastic)
	local shadowed = dye(mix(locks.Color, BLACK, 0.24), M.SmoothPlastic)

	local reach = if broad then 0.88 elseif child then 0.66 else 0.7
	B.humanoid({
		UpperArmR = { reach, 1.3, 0 },
		UpperArmL = { -reach, 1.3, 0 },
		LowerArmR = { 0.13, -0.78, 0 },
		LowerArmL = { -0.13, -0.78, 0 },
		UpperLegR = { 0.31, 0, 0 },
		UpperLegL = { -0.31, 0, 0 },
	})
	B.bone("Lids", "Head", 0, 0, 0)
	B.bone("Mouth", "Head", 0, 0, 0)
	local swing = Hair.Swinging[look.Style or ""]
	if swing then
		B.dangle("Hair1", "Head", 0, swing[1], swing[2], 0.72, 60)
		B.dangle("Hair2", "Hair1", 0, -0.72, 0, 0.8, 50)
	end
	if look.Cape then
		B.dangle("Cape1", "Torso", 0, 1.42, 0.5, 1.2, 80, { 5, 0, 0 })
		B.dangle("Cape2", "Cape1", 0, -1.2, 0, 1.2, 60)
		B.dangle("Cape3", "Cape2", 0, -1.2, 0, 0.9, 50)
	end

	-- Trunk: a chest over a slimmer waist
	local chest, waist
	if broad then
		chest, waist = { { 0, 1.06, 0 }, { 1.72, 1.36, 1.12 } }, { { 0, 0.5, 0 }, { 1.5, 1.56, 1.04 } }
	elseif child then
		chest, waist = { { 0, 0.9, 0 }, { 1.18, 1.66, 0.92 } }, { { 0, 0.42, 0 }, { 1.14, 1.3, 0.9 } }
	else
		chest, waist = { { 0, 1.08, 0 }, { 1.32, 1.24, 0.9 } }, { { 0, 0.55, 0 }, { 1.16, 1.66, 0.84 } }
	end
	local at = Drape.over({ chest, waist })
	local kit = {
		At = at,
		Head = Drape.over({ { { 0, 0.62, 0 }, { 1.08, 1.2, 1.06 } } }),
		Robe = robe,
		Deep = deep,
		Pale = pale,
		Trim = trim,
		Skin = skin,
		Hair = locks,
		Broad = broad,
	}

	----------------------------------------------------------------------------
	-- HIPS
	----------------------------------------------------------------------------
	B.on("Hips")
	local girth = if broad then 1.28 else 1
	B.egg({ 0, 0.12, 0 }, { 1.02 * girth, 0.78, 0.8 * girth }, if robed then robe else deep)
	-- Sash: two soft rolls, a knot and its tails
	B.egg({ 0, 0.51, 0 }, { 1.06 * girth, 0.25, 0.84 * girth }, trim, { 3, 0, 2 })
	B.egg({ 0, 0.37, 0 }, { 1.12 * girth, 0.27, 0.9 * girth }, trim, { -3, 0, -3 })
	if guard or smith then
		B.block({ 0, 0.43, -0.45 * girth }, { 0.34, 0.3, 0.1 }, dye(rgb(226, 190, 120), M.Metal), { 4, 0, 0 })
	elseif not spirit then
		B.ball({ 0.16, 0.43, -0.45 }, 0.1, trim)
		B.taper({ 0.15, 0.4, -0.48 }, { 0.06, -0.28, -0.68 }, 0.075, trim, 0.1)
		B.taper({ 0.18, 0.4, -0.48 }, { 0.3, -0.16, -0.64 }, 0.07, trim, 0.1)
	end
	if robed then
		local hem = if elder or spirit then 1.74 else 1.36
		-- Flares out below the hips; its tip stays inside the waist however far someone leans
		B.cone({ 0, 0.3 - hem, 0 }, 0.98, hem + 0.66, 8, robe)
		if spirit then
			B.cone({ 0, -1.9, 0 }, 1.1, 1.4, 8, dye(cloth, M.Fabric, { Transparency = 0.45 }))
		else
			-- Hem in the second colour
			local low, r = 0.33 - hem, 1.075
			for index = 0, 7 do
				local from, to = math.rad(index * 45 + 22.5), math.rad(index * 45 + 67.5)
				local middle = (from + to) / 2
				B.strap(
					{ math.cos(from) * r, low, math.sin(from) * r },
					{ math.cos(to) * r, low, math.sin(to) * r },
					0.16,
					0.05,
					trim,
					{ math.cos(middle), 0.45, math.sin(middle) }
				)
			end
		end
	else
		local long = if child then 0.62 else 0.84
		-- Skirts of a coat: front, back and both sides, each free to fall on its own
		if not smith then
			B.block({ 0, 0.3 - long / 2, -0.47 * girth }, { 0.46 * girth, long, 0.07 }, robe, { 9, 0, 0 })
			B.block({ 0, 0.34 - long, -0.545 * girth }, { 0.47 * girth, 0.11, 0.08 }, trim, { 9, 0, 0 })
		end
		if not look.Cape then
			B.block({ 0, 0.3 - long / 2, 0.45 * girth }, { 0.78 * girth, long, 0.08 }, robe, { -9, 0, 0 })
		end
		B.pair(function()
			B.block({ 0.5 * girth, 0.32 - long * 0.46, 0.02 }, { 0.1, long * 0.94, 0.66 * girth }, robe, { 0, 0, 13 })
			B.block({ 0.415 * girth, 0.32 - long * 0.44, -0.4 * girth }, { 0.3, long * 0.9, 0.08 }, deep, { 10, 34, 5 })
		end)
	end

	----------------------------------------------------------------------------
	-- TORSO
	----------------------------------------------------------------------------
	B.on("Torso")
	B.egg(waist[1], waist[2], robe)
	B.egg(chest[1], chest[2], robe)
	B.cyl({ 0, 1.62, 0 }, 0.2, 0.36, skin)
	if guard then
		-- Breastplate, a ridge down the middle, two lames over each shoulder
		local plate, edge = dye(rgb(128, 132, 148), M.Metal, { Shadow = true }), dye(rgb(164, 168, 184), M.Metal)
		B.egg({ 0, 1.04, -0.03 }, { 1.82, 1.34, 1.24 }, plate)
		B.egg({ 0, 0.42, -0.02 }, { 1.5, 0.62, 1.12 }, edge)
		B.pair(function(side, suffix)
			B.on("UpperArm" .. suffix)
			B.egg({ 0.06, 0.1, 0 }, { 0.84, 0.56, 0.9 }, plate, { 0, 0, -18 })
			B.egg({ 0.12, -0.1, 0 }, { 0.72, 0.46, 0.8 }, edge, { 0, 0, -20 })
			B.egg({ 0.16, -0.28, 0 }, { 0.6, 0.4, 0.7 }, plate, { 0, 0, -22 })
		end)
		B.on("Torso")
	elseif smith then
		-- Leather apron that hangs from the neck
		local hide, seam = dye(look.Apron or mix(border, BLACK, 0.1), M.Leather), trim
		B.egg({ 0, 0.76, -0.1 }, { 1.38, 1.66, 1.17 }, hide)
		B.pair(function()
			Belongings.lay(B, at, { { 0.24, 1.26 }, { 0.32, 1.62 } }, 0.13, hide, 0.07)
			B.ball({ 0.26, 1.27, -0.62 }, 0.055, dye(rgb(226, 190, 120), M.Metal))
		end)
		B.on("Hips")
		B.block({ 0, -0.1, -0.58 }, { 0.86, 1, 0.09 }, hide, { 7, 0, 0 })
		B.block({ 0, -0.58, -0.645 }, { 0.87, 0.08, 0.1 }, seam, { 7, 0, 0 })
		B.on("Torso")
	else
		-- Undershirt, and a collar that crosses below the neck: left over right
		if not Belongings.Covered[look.Extra or ""] then
			B.egg({ 0, 1.4, -0.11 }, { 0.5, 0.62, 0.5 }, lining)
			Belongings.lay(B, at, { { -0.29, 1.56 }, { -0.17, 1.24 }, { 0.07, 0.88 } }, 0.17, trim, 0.02)
			Belongings.lay(B, at, { { 0.29, 1.56 }, { 0.17, 1.24 }, { -0.07, 0.88 }, { -0.19, 0.56 } }, 0.17, trim, 0.05)
		end
	end

	----------------------------------------------------------------------------
	-- ARMS AND LEGS
	----------------------------------------------------------------------------
	local thick = if broad then 0.27 elseif child then 0.2 else 0.205
	local sleeve = if smith then skin else robe
	B.pair(function(side, suffix)
		B.on("UpperArm" .. suffix)
		if smith then
			B.egg({ 0, 0, 0 }, { 0.68, 0.72, 0.72 }, robe)
			B.cyl({ 0.045, -0.27, 0 }, 0.3, 0.12, deep, { 0, 0, 9 })
		end
		B.tube({ 0, 0, 0 }, { 0.13, -0.78, 0 }, thick, thick * 0.9, sleeve)
		B.on("LowerArm" .. suffix)
		if robed then
			-- Wide sleeve, open at the wrist
			B.taper({ 0, -0.12, 0 }, { 0, -0.76, 0.07 }, 0.3, robe, 0.3)
			B.cyl({ 0, -0.6, 0.05 }, 0.3, 0.13, trim, { -6, 0, 0 })
			B.cyl({ 0, -0.68, 0.05 }, 0.26, 0.06, deep, { -6, 0, 0 })
		else
			B.tube({ 0, 0, 0 }, { 0, -0.66, 0 }, thick * 0.9, thick * 0.78, if smith then skin else deep, true)
			if not child then
				B.cyl({ 0, -0.4, 0 }, thick * 1.02, 0.4, trim)
				B.cyl({ 0, -0.22, 0 }, thick * 1.1, 0.07, if guard then dye(rgb(164, 168, 184), M.Metal) else deep)
				B.cyl({ 0, -0.58, 0 }, thick * 1.06, 0.07, if guard then dye(rgb(164, 168, 184), M.Metal) else deep)
			end
		end
		-- Palm, closed fingers, thumb
		local hand = if guard then boot else skin
		B.on("Hand" .. suffix)
		B.egg({ 0, -0.1, 0 }, { 0.26, 0.34, 0.32 }, hand)
		B.egg({ 0, -0.25, -0.01 }, { 0.25, 0.25, 0.3 }, hand)
		B.taper({ -0.04, -0.06, -0.1 }, { -0.1, -0.24, -0.19 }, 0.065, hand, 0.25)
	end)
	if not spirit then
		B.pair(function(side, suffix)
			B.on("UpperLeg" .. suffix)
			if not robed then
				B.tube({ 0, 0, 0 }, { 0, -0.82, 0 }, if broad then 0.33 else 0.29, 0.235, deep)
			end
			B.on("LowerLeg" .. suffix)
			if robed then
				B.cyl({ 0, -0.5, 0 }, 0.19, 0.8, deep)
			else
				B.tube({ 0, 0, 0 }, { 0, -0.84, 0 }, 0.235, 0.19, boot, true)
			end
			if not robed then
				B.cyl({ 0, -0.22, 0 }, 0.27, 0.13, trim)
				B.cyl({ 0, -0.68, 0 }, 0.235, 0.1, trim)
			end
			B.on("Foot" .. suffix)
			B.egg({ 0, -0.07, 0.04 }, { 0.38, 0.38, 0.46 }, boot)
			B.egg({ 0, -0.11, -0.22 }, { 0.42, 0.3, 0.58 }, boot)
			B.egg({ 0, -0.2, -0.11 }, { 0.44, 0.1, 0.88 }, sole)
		end)
	end

	----------------------------------------------------------------------------
	-- HEAD
	----------------------------------------------------------------------------
	local bearded = look.Style == "Beard" or look.Style == "Hat"
	Face.draw(B, {
		Skin = skin,
		Hair = shadowed,
		Iris = dye(look.Glow or look.Eyes or rgb(90, 110, 150), if look.Glow then M.Neon else M.SmoothPlastic),
		Mood = look.Mood,
		Blush = not spirit,
		Bearded = bearded,
	})
	local cut = Hair[look.Style or "Short"] or Hair.Short
	cut(B, { Color = locks, Dark = shadowed, Cloth = robe, Lining = dye(mix(border, cloth, 0.45)) })

	if look.Cape then
		local cape, inside = dye(look.Cape, M.Fabric, { Shadow = true }), dye(mix(look.Cape, BLACK, 0.25))
		B.on("Torso")
		B.pair(function()
			B.egg({ if broad then 0.62 else 0.5, 1.44, 0.16 }, { 0.72, 0.36, 0.76 }, cape, { 0, 0, -14 })
			B.ball({ if broad then 0.5 else 0.4, 1.46, -0.26 }, 0.075, dye(rgb(226, 190, 120), M.Metal))
		end)
		-- Three folds wide; the middle one lies deeper
		for index, width in { 1.42, 1.5, 1.57 } do
			B.on("Cape" .. index)
			local high = if index == 3 then 0.5 else 1.24
			B.block({ 0, -high / 2, 0.05 }, { width * 0.42, high, 0.08 }, inside)
			B.pair(function()
				B.block({ width * 0.345, -high / 2, 0 }, { width * 0.36, high, 0.1 }, cape, { 0, 16, 0 })
			end)
		end
		for index = -1, 1 do
			B.tri({ index * 0.53 - 0.27, -0.48, 0 }, { index * 0.53 + 0.27, -0.48, 0 }, { index * 0.57, -1.02 - (index % 2) * 0.2, 0 }, 0.1, if index == 0 then inside else cape)
		end
	end
	local prop = Belongings.Props[look.Prop or ""]
	if prop then
		prop(B, kit)
	end
	local extra = Belongings.Extras[look.Extra or ""]
	if extra then
		extra(B, kit)
	end
	-- The menu figure carries whatever the player has equipped
	local weapon = B.Options.Weapon
	if weapon then
		B.weapon("HandR", weapon)
		if B.Options.Dual then
			B.weapon("HandL", weapon)
		end
	end
	return { Kind = "Humanoid", Height = 5.4, Face = true }
end

-- A weapon on its own, upright; used by inventory previews
local function weaponStand(B)
	B.bone("Mount", nil, 0, 1.6, 0, { 90, 0, 0 })
	B.weapon("Mount", B.Options.Weapon)
	return { Kind = "Prop", Height = 7, Grounded = true }
end

return { Person = person, WeaponStand = weaponStand }
