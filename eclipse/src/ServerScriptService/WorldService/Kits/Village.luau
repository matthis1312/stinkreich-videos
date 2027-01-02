--!nonstrict
--[[
	Village kit: timber-framed houses in every state of ruin, market stalls and clutter.
	House frames sit at ground level, front door facing -Z.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Village = {}

-- options: Ruin 0..1, Floors, Roof style, Lit, Plaster style, Seed
function Village.house(parent, frame, width, length, options)
	options = options or {}
	local rng = Random.new(options.Seed or math.floor(frame.X * 3 + frame.Z * 7))
	local ruin = options.Ruin or 0
	local floors = options.Floors or 1
	local storey = 10
	local height = 2 + storey * floors
	local plaster = PartKit.vary(options.Plaster or P.PlasterCold, rng, 0.08)
	local timber = if ruin > 0.7 then P.Burnt else P.Timber
	local rise = width * 0.62
	local half, deep = width / 2, length / 2

	PartKit.block(parent, frame * CF(0, 0, 0), V3(width + 1.4, 5, length + 1.4), P.Foundation)
	PartKit.block(parent, frame * CF(0, 2.6, 0), V3(width, 0.4, length), P.PlanksDark)

	local function wallHeight()
		return if ruin > 0.3 then height * math.clamp(1 - ruin * rng:NextNumber(0.35, 1.05), 0.16, 1) else height
	end
	-- Side walls
	for _, side in { -1, 1 } do
		local h = wallHeight()
		PartKit.block(parent, frame * CF(side * (half - 0.4), 2 + h / 2, 0), V3(0.8, h, length), plaster)
		for index = 0, 3 do
			local z = -deep + index * length / 3
			PartKit.block(parent, frame * CF(side * half, 2 + h / 2, z), V3(1.1, h, 1), timber)
			if index < 3 and h > height * 0.8 then
				-- Diagonal bracing
				local span = length / 3
				PartKit.block(
					parent,
					frame * CF(side * (half + 0.05), 2 + storey * 0.5, z + span / 2) * A(rad(if index % 2 == 0 then 48 else -48), 0, 0),
					V3(0.5, 0.7, span * 1.2),
					timber
				)
			end
		end
		PartKit.block(parent, frame * CF(side * half, 2 + math.min(h, storey), 0), V3(1.2, 1, length + 0.6), timber)
		if h > height * 0.8 then
			local lit = options.Lit and rng:NextNumber() < 0.75
			Village.window(parent, frame * CF(side * half, 7, -length * 0.18) * A(0, -side * rad(90), 0), 3, 3.6, lit)
			Village.window(parent, frame * CF(side * half, 7, length * 0.2) * A(0, -side * rad(90), 0), 3, 3.6, options.Lit)
		end
	end
	-- Back wall
	local back = wallHeight()
	PartKit.block(parent, frame * CF(0, 2 + back / 2, deep - 0.4), V3(width, back, 0.8), plaster)
	-- Front wall leaves a door opening
	local front = wallHeight()
	local door = 4.6
	local wing = (width - door) / 2
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * (door / 2 + wing / 2), 2 + front / 2, -deep + 0.4), V3(wing, front, 0.8), plaster)
		PartKit.block(parent, frame * CF(side * (door / 2 + 0.3), 2 + math.min(front, 8.4) / 2, -deep), V3(0.9, math.min(front, 8.4), 1.2), timber)
		if front > height * 0.7 then
			Village.window(parent, frame * CF(side * (door / 2 + wing / 2), 7, -deep), 2.8, 3.4, options.Lit)
		end
	end
	if front > 9 then
		PartKit.block(parent, frame * CF(0, 2 + 8.4 + (front - 8.4) / 2, -deep + 0.4), V3(door, front - 8.4, 0.8), plaster)
		PartKit.block(parent, frame * CF(0, 10.6, -deep), V3(door + 1.6, 1, 1.3), timber)
	end
	PartKit.block(parent, frame * CF(0, 1.3, -deep - 1.4), V3(door + 1.6, 1.4, 2.6), P.Foundation)
	if ruin < 0.35 then
		PartKit.block(
			parent,
			frame * CF(-door / 2 + 0.5, 6.4, -deep - 1.7) * A(0, rad(74), 0),
			V3(door - 0.4, 7.6, 0.4),
			P.Planks
		)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local h = if ruin > 0.3 then height * rng:NextNumber(0.4, 1.1) else height
			PartKit.block(parent, frame * CF(x * half, 2 + h / 2, z * deep), V3(1.4, h, 1.4), timber)
		end
	end

	local top = 2 + height
	local pitch = math.atan2(rise, half)
	local slope = math.sqrt((half + 2) ^ 2 + (rise * (1 + 2 / half)) ^ 2)
	local roof = options.Roof or P.RoofSlate
	if ruin < 0.3 then
		for _, side in { -1, 1 } do
			PartKit.block(
				parent,
				frame * CF(side * (half / 2 + 0.8), top + rise / 2 - 0.5, 0) * A(0, 0, -side * pitch),
				V3(slope, 1.1, length + 4),
				PartKit.vary(roof, rng, 0.08)
			)
			for _, z in { -1, 1 } do
				PartKit.wedge(
					parent,
					frame * CF(side * half / 2, top + rise / 2, z * (deep - 0.4)) * A(0, -side * rad(90), 0),
					V3(0.8, rise, half),
					plaster
				)
				PartKit.block(
					parent,
					frame * CF(side * (half / 2 + 0.6), top + rise / 2 - 0.2, z * (deep + 1.9)) * A(0, 0, -side * pitch),
					V3(slope, 0.9, 0.6),
					timber
				)
			end
		end
		PartKit.block(parent, frame * CF(0, top + rise + 0.4, 0), V3(1, 1, length + 4.6), timber)
	elseif ruin < 0.95 then
		-- Charred rafters and one surviving patch of roof
		for index = 0, 5 do
			local z = -deep + index * length / 5
			for _, side in { -1, 1 } do
				if rng:NextNumber() > ruin * 0.55 then
					PartKit.block(
						parent,
						frame * CF(side * (half / 2 + 0.4), top + rise / 2, z) * A(rng:NextNumber(-0.05, 0.05), 0, -side * pitch),
						V3(slope * rng:NextNumber(0.6, 1), 0.7, 0.7),
						timber
					)
				end
			end
		end
		local side = if rng:NextNumber() > 0.5 then 1 else -1
		PartKit.block(
			parent,
			frame * CF(side * (half / 2 + 0.8), top + rise / 2, deep * 0.5) * A(0.04, 0, -side * pitch),
			V3(slope * 0.9, 1, length * 0.42),
			PartKit.vary(roof, rng, 0.1)
		)
		PartKit.block(
			parent,
			frame * CF(rng:NextNumber(-3, 3), 3.4, rng:NextNumber(-3, 3)) * A(0.35, rng:NextNumber(0, 3), 0.2),
			V3(slope * 0.6, 0.9, length * 0.3),
			roof
		)
	end
	if options.Chimney ~= false then
		PartKit.block(parent, frame * CF(half * 0.5, (top + rise + 3) / 2, deep + 0.8), V3(3.4, top + rise + 3, 2.8), P.Foundation)
		if options.Lit then
			local vent = PartKit.block(parent, frame * CF(half * 0.5, top + rise + 3.2, deep + 0.8), V3(2, 0.5, 1.6), P.KeepDark)
			Particles.world(vent, "Smoke", { Rate = 3 })
		end
	end
	if options.Lit then
		local glow = PartKit.block(parent, frame * CF(0, 8, 0), V3(0.6, 0.6, 0.6), P.WindowWarm)
		glow.Transparency = 0.4
		PartKit.light(glow, Color3.fromRGB(255, 176, 104), 1.4, 26, false)
	end
end

function Village.window(parent, frame, width, height, lit)
	local pane = PartKit.block(parent, frame * CF(0, 0, -0.1), V3(width, height, 0.5), if lit then P.WindowWarm else P.DarkVoid)
	if lit then
		-- Somebody may look out (Controllers/Alive)
		pane:AddTag("Window")
	end
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * width / 2, 0, -0.35), V3(0.4, height + 0.8, 0.6), P.TimberDark)
		PartKit.block(parent, frame * CF(0, side * height / 2, -0.35), V3(width + 0.8, 0.4, 0.6), P.TimberDark)
		PartKit.block(parent, frame * CF(side * (width * 0.76), 0, -0.4) * A(0, side * rad(16), 0), V3(width * 0.44, height, 0.2), P.PlanksDark)
	end
	PartKit.block(parent, frame * CF(0, 0, -0.35), V3(0.25, height, 0.4), P.TimberDark)
	PartKit.block(parent, frame * CF(0, 0, -0.35), V3(width, 0.25, 0.4), P.TimberDark)
end

-- Soft versions of common surfaces: seen, never bumped into
local function soft(style, shade)
	return PartKit.with(if shade then PartKit.shade(style, shade) else style, { Collide = false })
end

-- Market stall: sagging striped awning with scalloped edge, goods that can be told apart.
function Village.stall(parent, frame, cloth, rng)
	local B = PartKit.carver(parent, frame, 1, P.Timber)
	local pale, dark = soft(P.Plaster), soft(P.TimberDark)
	for _, x in { -1, 1 } do
		B.block({ x * 4.4, 4, -2.6 }, { 0.5, 8, 0.5 }, P.Timber)
		B.block({ x * 4.4, 4.8, 2.6 }, { 0.5, 9.6, 0.5 }, P.Timber)
		B.rod({ x * 4.4, 6.4, -2.6 }, { x * 3, 7.9, -2.6 }, 0.16, dark)
		B.rod({ x * 4.4, 7.8, 2.6 }, { x * 4.4, 7.8, -2.4 }, 0.16, dark)
	end
	B.rod({ -4.9, 7.9, -2.6 }, { 4.9, 7.9, -2.6 }, 0.17, dark)
	B.rod({ -4.9, 9.58, 2.6 }, { 4.9, 9.58, 2.6 }, 0.17, dark)
	-- Counter of planks with crossed braces
	B.block({ 0, 1.8, -1.6 }, { 9.2, 3.6, 2.8 }, P.Planks)
	B.block({ 0, 3.8, -1.7 }, { 10, 0.36, 3.6 }, P.PlanksDark)
	for _, x in { -1, 1 } do
		for _, lean in { -1, 1 } do
			B.block({ x * 2.3, 1.8, -3.04 }, { 0.34, 5, 0.14 }, dark, { 0, 0, lean * 56 })
		end
		B.block({ x * 4.5, 1.8, -3.04 }, { 0.4, 3.6, 0.2 }, dark)
	end
	B.block({ 0, 1.8, -3.06 }, { 0.4, 3.6, 0.2 }, dark)
	-- Awning: every strip sags in the middle and ends in a round tongue
	for index = -2, 2 do
		local style = if index % 2 == 0 then cloth else pale
		B.block({ index * 2.1, 9.47, 1.25 }, { 2.12, 0.11, 4 }, style, { -17, 0, 0 })
		B.block({ index * 2.1, 8.53, -1.56 }, { 2.12, 0.2, 3.5 }, style, { -18, 0, 0 })
		B.block({ index * 2.1, 7.54, -3.06 }, { 2.12, 0.9, 0.22 }, style)
		B.drum({ index * 2.1, 7.06, -3.06 }, 1.04, 0.14, style, { 90, 0, 0 })
	end
	-- Goods, left to right: apples, bread, jars, lamps, a pumpkin
	for index = 1, 5 do
		local z, turn, tall = -1.7 + rng:NextNumber(-0.7, 0.7), math.deg(rng:NextNumber(0, 3)), rng:NextNumber(0.6, 1.2)
		local x = -4.2 + index * 1.45
		if index == 1 then
			-- Basket: wider at the top, held by three darker rings
			B.drum({ x, 4.14, z }, 0.6, 0.34, soft(P.Straw, 0.94))
			B.drum({ x, 4.44, z }, 0.72, 0.34, soft(P.Straw))
			for band = 0, 2 do
				B.drum({ x, 4.06 + band * 0.27, z }, 0.65 + band * 0.08, 0.09, soft(P.Straw, 0.6))
			end
			for apple = 1, 4 do
				local angle = apple * 1.6 + turn
				B.ball({ x + math.cos(angle) * 0.34, 4.72 + (apple % 2) * 0.1, z + math.sin(angle) * 0.34 }, 0.3, soft(PartKit.style(Enum.Material.SmoothPlastic, 176, 52, 54), 1 + (apple % 2) * 0.16))
			end
		elseif index == 2 then
			B.block({ x, 4.05, z }, { 1.5, 0.12, 1.2 }, dark, { 0, turn / 4, 0 })
			for loaf = -1, 1 do
				B.egg({ x + loaf * 0.42, 4.34, z + math.abs(loaf) * 0.16 }, { 0.5, 0.48, 1.1 }, soft(PartKit.style(Enum.Material.SmoothPlastic, 190, 128, 72)), { 0, loaf * 14 + 8, 0 })
			end
		elseif index == 3 then
			for jar = 0, 2 do
				local glaze = soft(P.CanvasBlue, 1 + jar * 0.22)
				local jx, jz = x + (jar - 1) * 0.52, z + (jar % 2) * 0.5
				B.egg({ jx, 4.4, jz }, { 0.56, 0.9 + tall * 0.2, 0.56 }, glaze)
				B.drum({ jx, 4.9 + tall * 0.1, jz }, 0.18, 0.28, soft(P.Plaster))
			end
		elseif index == 4 then
			B.drum({ x, 4.1, z }, 0.34, 0.16, soft(P.Gold))
			B.drum({ x, 4.5, z }, 0.22, 0.68, P.WindowWarm)
			B.peak({ x, 4.82, z }, { 0.66, 0.4, 0.66 }, soft(P.Gold))
		else
			local rind = PartKit.style(Enum.Material.SmoothPlastic, 206, 118, 50)
			for slice = 0, 2 do
				B.egg({ x, 4.5, z }, { 1.3, 0.94, 0.62 }, soft(rind, 1 - slice * 0.08), { 0, turn + slice * 60, 0 })
			end
			B.rod({ x, 4.9, z }, { x + 0.12, 5.2, z }, 0.08, dark)
		end
	end
	-- A pot and garlic on the front beam, a lantern on a hook beside them
	local function hung(name, x, y, z, reach, loose, voice)
		return PartKit.carver(PartKit.hanging(parent, name, frame * CF(x, y, z), { Reach = reach, Loose = loose, Voice = voice }), frame, 1, P.Timber)
	end
	local cord = PartKit.with(P.Rope, { Collide = false, Shadow = false })
	local H = hung("Pot", -3.3, 7.8, -2.3, 1.9, 24, "HangWood")
	H.rod({ -3.3, 7.8, -2.3 }, { -3.3, 6.2, -2.3 }, 0.05, cord)
	H.egg({ -3.3, 5.9, -2.3 }, { 0.9, 0.84, 0.9 }, soft(P.RoofClay))
	H.drum({ -3.3, 6.24, -2.3 }, 0.34, 0.16, soft(P.RoofClay, 0.8))
	H = hung("Garlic", -1.1, 7.8, -2.3, 1.7, 30)
	H.rod({ -1.1, 7.8, -2.3 }, { -1.1, 6.2, -2.3 }, 0.05, cord)
	for bulb = 0, 3 do
		H.egg({ -1.1 + (bulb % 2 - 0.5) * 0.24, 6.3 - bulb * 0.24, -2.3 }, { 0.34, 0.38, 0.34 }, pale)
	end
	B.rod({ 4.4, 6.5, -2.7 }, { 4.4, 6.9, -3.9 }, 0.08, soft(P.Iron))
	H = hung("Lantern", 4.4, 6.9, -3.8, 1.3, 20, "HangIron")
	H.rod({ 4.4, 6.9, -3.8 }, { 4.4, 6.3, -3.8 }, 0.04, soft(P.Iron))
	H.peak({ 4.4, 5.98, -3.8 }, { 0.84, 0.4, 0.84 }, soft(P.Iron))
	H.block({ 4.4, 5.6, -3.8 }, { 0.5, 0.74, 0.5 }, PartKit.with(P.Paper, { Collide = false, Shadow = false }))
	H.block({ 4.4, 5.18, -3.8 }, { 0.7, 0.12, 0.7 }, soft(P.Iron))
	B.block({ 3.3, 2.5, -3.2 }, { 1.7, 1.1, 0.12 }, soft(P.Planks, 1.3), { 0, 0, -4 })
	B.eclipse({ 3.3, 2.5, -3.27 }, 0.36, soft(P.Gold), soft(P.DarkVoid))
end

-- Wood that gives way to a blade. Controllers/Alive breaks it on the screens of those who
-- see it, and lets it stand again when nobody is looking.
local function breakable(parent, name, frame)
	local model = PartKit.model(parent, name)
	model.WorldPivot = frame
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:AddTag("Breakable")
	return model
end

-- Crate: planks with gaps between them, held by a frame and one brace per side; the
-- kingdom's brand is on the front.
function Village.crate(region, frame, size)
	local parent = breakable(region, "Crate", frame)
	local wood = soft(P.Planks, 0.74)
	local B = PartKit.carver(parent, frame, size, wood)
	local gap = PartKit.with(soft(P.TimberDark, 0.5), { Shadow = false })
	B.block({ 0, 0.49, 0 }, { 0.94, 0.96, 0.94 }, P.Planks)
	-- Thin dark boards run all the way through and show as gaps on every side and on top
	for _, x in { -0.15, 0.15 } do
		B.block({ x, 0.49, 0 }, { 0.024, 0.968, 0.95 }, gap)
		B.block({ 0, 0.49, x }, { 0.95, 0.9, 0.024 }, gap)
	end
	B.block({ 0, 0.07, 0 }, { 1, 0.14, 1 })
	for _, side in { -1, 1 } do
		B.block({ 0, 0.93, side * 0.43 }, { 1, 0.15, 0.14 })
		B.block({ side * 0.43, 0.93, 0 }, { 0.136, 0.145, 0.74 })
		for _, z in { -1, 1 } do
			B.block({ side * 0.435, 0.5, z * 0.435 }, { 0.146, 0.74, 0.146 })
		end
	end
	B.eclipse({ 0, 0.5, -0.47 }, 0.17, soft(P.Burnt), soft(P.DarkVoid), nil, 8)
	for index = 1, 3 do
		local turn = CFrame.Angles(0, rad(index * 90), 0)
		PartKit.block(parent, frame * CF(0, size * 0.5, 0) * turn * CF(0, 0, -size * 0.462) * A(0, 0, rad(45)), V3(size * 0.12, size * 1.02, size * 0.05), wood)
	end
end

-- Barrel: staves that swell towards the middle, an iron hoop on every step, a sunken lid.
function Village.barrel(region, position, scale)
	scale = scale or 1
	local parent = breakable(region, "Barrel", CF(position))
	local B = PartKit.carver(parent, CF(position), scale, P.Iron)
	B.drum({ 0, 1.7, 0 }, 1.18, 3.4, P.Planks)
	B.drum({ 0, 1.7, 0 }, 1.25, 2.56, soft(P.Planks, 1.04))
	B.drum({ 0, 1.7, 0 }, 1.31, 1.4, soft(P.Planks, 1.08))
	for _, y in { 0.42, 1, 2.4, 2.98 } do
		B.drum({ 0, y, 0 }, if y > 0.9 and y < 2.9 then 1.34 else 1.28, 0.2, soft(P.Iron, 1.4))
	end
	B.drum({ 0, 3.38, 0 }, 1.02, 0.06, soft(P.PlanksDark, 0.7))
	B.drum({ 0.1, 1.7, -1.3 }, 0.16, 0.2, soft(P.TimberDark), { 90, 0, 0 })
end

-- Spoked wheel in the plane of the frame's Y and Z axes.
function Village.wheel(parent, frame, radius)
	PartKit.ring(parent, frame * A(0, rad(90), 0), radius * 0.91, radius * 0.17, 0.44, soft(P.Timber, 0.8), 12)
	for index = 1, 4 do
		PartKit.block(parent, frame * A(index * rad(45) + rad(15), 0, 0), V3(0.24 - index * 0.01, radius * 1.74, radius * 0.11), soft(P.Timber))
	end
	PartKit.cylinder(parent, frame * A(0, 0, rad(90)), radius * 0.26, 0.9, soft(P.Iron))
	return frame
end

-- Hay cart at rest, its shafts on the ground. A broken one has lost a wheel and lies on the
-- edge of its bed, the hay half spilled.
function Village.cart(parent, frame, broken)
	local lean = if broken then rad(26) else 0
	-- Tips over the foot of the wheel that is left
	local body = frame * CF(-3, 0.1, 0) * A(0, 0, -lean) * CF(3, -0.1, 0)
	local B = PartKit.carver(parent, body, 1, P.PlanksDark)
	local timber, straw = soft(P.Timber), PartKit.with(P.Straw, { Collide = false })
	B.block({ 0, 3, 0 }, { 5, 0.4, 9 }, P.Planks)
	for _, side in { -1, 1 } do
		B.block({ side * 2.4, 3.5, 0 }, { 0.3, 0.7, 9 }, P.PlanksDark)
		B.block({ side * 2.5, 4.7, 0 }, { 0.26, 0.34, 9.2 })
		for index = -1, 1 do
			B.block({ side * 2.5, 4, index * 4.2 }, { 0.34, 2, 0.34 }, timber)
		end
		-- Shafts reach forward and down to the ground, however the cart lies
		local tip = side * 1.3
		B.rod({ side * 1.6, 2.9, -4 }, { tip, 0.1 + (0.1 + (tip + 3) * math.sin(lean)) / math.cos(lean), -10.4 }, 0.2, timber)
	end
	B.block({ 0, 4, 4.5 }, { 5, 1.9, 0.26 })
	B.rod({ -1.5, 2.2, -6.4 }, { 1.5, if broken then 2.5 else 2.2, -6.4 }, 0.15, timber)
	B.rod({ -3.3, 2.3, 1.6 }, { if broken then 1.3 else 3.3, 2.3, 1.6 }, 0.24, P.Iron)
	Village.wheel(parent, body * CF(-3, 2.3, 1.6), 2.2)
	if broken then
		Village.wheel(parent, frame * CF(6.2, 0.34, 3.2) * A(0, 0.4, rad(86)), 2.2)
	else
		Village.wheel(parent, body * CF(3, 2.3, 1.6), 2.2)
	end
	-- Hay: flat lumps pressed into each other, stalks sticking out on every side
	local slid = if broken then 0.7 else 0
	for index, heap in { { 0, 3.7, 1.7, 4, 1.9, 4.8 }, { -0.6, 4.2, 2.5, 3, 1.5, 3 }, { 0.7, 4.05, -0.2, 2.8, 1.5, 3.4 }, { 0.3, 4.7, 1.5, 2.2, 1.2, 2.4 } } do
		B.egg({ heap[1] + slid * 0.6, heap[2], heap[3] }, { heap[4], heap[5], heap[6] }, PartKit.shade(straw, 0.8 + index * 0.08), { 4 - index * 3, index * 40, index * 5 - 12 })
	end
	local function stalks(tools, x, y, z, reach, count, rise)
		for index = 1, count do
			local angle = index / count * math.pi * 2 + 0.3
			local out = reach * (0.86 + (index * 7 % 5) * 0.09)
			tools.spike(
				{ x + math.cos(angle) * out * 0.45, y, z + math.sin(angle) * out * 0.5 },
				{ x + math.cos(angle) * out, y + rise * (0.4 + (index * 3 % 4) * 0.3), z + math.sin(angle) * out * 1.1 },
				0.2,
				PartKit.with(PartKit.shade(straw, 0.76 + (index % 3) * 0.16), { Shadow = false })
			)
		end
	end
	stalks(B, slid * 0.6, 4.4, 1.5, 2.9, 11, 0.9)
	stalks(B, slid * 0.6, 5, 1.6, 1.6, 6, 0.7)
	-- Fork stuck in by its handle, so its tines stand against the sky
	local F = B.sub({ 0.9, 4.2, 2.9 }, { 10, 0, if broken then 30 else -8 })
	F.rod({ 0, -0.4, 0 }, { 0, 3.4, 0 }, 0.11, timber)
	F.block({ 0, 3.45, 0 }, { 1.2, 0.16, 0.18 }, soft(P.Iron))
	for tine = -1, 1 do
		F.spike({ tine * 0.5, 3.45, 0 }, { tine * 0.52, 4.9, -0.1 }, 0.2, soft(P.Iron))
	end
	if broken then
		local G = PartKit.carver(parent, frame * CF(4.6, 0, -1.8), 1, P.Straw)
		G.egg({ 0, 0.15, 0 }, { 3.2, 1.2, 3.6 }, PartKit.shade(straw, 0.84), { 0, 20, 0 })
		G.egg({ -0.5, 0.5, 0.3 }, { 2, 0.9, 2.2 }, PartKit.shade(straw, 0.98))
		stalks(G, 0, 0.3, 0, 2.5, 9, 0.1)
	end
end

function Village.fence(parent, points, broken, rng)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = (b - a).Magnitude
		local posts = math.max(1, math.floor(length / 6))
		for step = 0, posts do
			local p = a:Lerp(b, step / posts)
			PartKit.block(parent, CF(p + V3(0, 1.8, 0)) * A(rng:NextNumber(-0.08, 0.08), rng:NextNumber(0, 1), rng:NextNumber(-0.08, 0.08)), V3(0.5, 4.4, 0.5), P.TimberDark)
			if step < posts and not (broken and rng:NextNumber() < 0.35) then
				local q = a:Lerp(b, (step + 1) / posts)
				for _, y in { 1.6, 3 } do
					PartKit.bar(parent, p + V3(0, y + rng:NextNumber(-0.2, 0.2), 0), q + V3(0, y + rng:NextNumber(-0.2, 0.2), 0), 0.25, 0.5, P.Timber)
				end
			end
		end
	end
end

function Village.well(parent, position)
	local B = PartKit.carver(parent, CF(position), 1, P.Foundation)
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		PartKit.block(parent, CF(position + V3(math.cos(angle) * 3.6, 1.5, math.sin(angle) * 3.6)) * A(0, -angle, 0), V3(1.3, 3.4, 2.5), P.Foundation)
		-- Worn capping stones, each a little different
		PartKit.block(
			parent,
			CF(position + V3(math.cos(angle) * 3.55, 3.3, math.sin(angle) * 3.55)) * A(0, -angle + (index % 3 - 1) * 0.05, 0),
			V3(1.8, 0.5, 2.5),
			PartKit.shade(soft(P.KeepTrim), 0.86 + (index % 3) * 0.06)
		)
	end
	B.drum({ 0, 0.6, 0 }, 3.2, 0.4, P.Water)
	for _, side in { -1, 1 } do
		B.block({ side * 3.4, 5, 0 }, { 0.6, 9, 0.6 }, P.Timber)
		B.rod({ side * 3.4, 7.6, 0 }, { side * 3.4, 9.2, 1.7 }, 0.16, soft(P.TimberDark))
		B.rod({ side * 3.4, 7.6, 0 }, { side * 3.4, 9.2, -1.7 }, 0.16, soft(P.TimberDark))
		for course = 0, 2 do
			PartKit.block(
				parent,
				CF(position + V3(0, 10.2, side * 1.7)) * A(side * rad(36), 0, 0) * CF(0, course * 0.12, side * (1.5 - course * 1.5)),
				V3(9.2 - course * 0.2, 0.3, 1.8),
				PartKit.shade(P.RoofSlate, 0.9 + course * 0.1)
			)
		end
	end
	B.block({ 0, 11.7, 0 }, { 9.4, 0.4, 0.6 }, soft(P.TimberDark))
	-- Windlass with a crank, rope and bucket
	B.drum({ 0, 7.4, 0 }, 0.35, 7, soft(P.TimberDark), { 0, 0, 90 })
	B.drum({ 0, 7.4, 0 }, 0.52, 1.6, P.Rope, { 0, 0, 90 })
	B.rod({ 3.7, 7.4, 0 }, { 4.1, 7.4, 0 }, 0.14, soft(P.Iron))
	B.rod({ 4.1, 7.4, 0 }, { 4.1, 6.4, 0.5 }, 0.12, soft(P.Iron))
	B.rod({ 4, 6.4, 0.5 }, { 4.9, 6.4, 0.5 }, 0.14, soft(P.Timber))
	local hook = CF(position + V3(0, 7.2, 0.4))
	local H = PartKit.carver(PartKit.hanging(parent, "Bucket", hook, { Reach = 2.6, Loose = 16, Voice = "HangWood" }), CF(position), 1, P.Planks)
	H.rod({ 0, 7.2, 0.4 }, { 0, 5.4, 0.4 }, 0.08, PartKit.with(P.Rope, { Collide = false, Shadow = false }))
	H.drum({ 0, 4.5, 0.4 }, 0.7, 1.1, soft(P.Planks))
	H.drum({ 0, 4.9, 0.4 }, 0.76, 0.16, soft(P.Rust))
	H.drum({ 0, 4.1, 0.4 }, 0.74, 0.16, soft(P.Rust))
	H.rod({ -0.68, 5, 0.4 }, { 0, 5.5, 0.4 }, 0.06, soft(P.Iron))
	H.rod({ 0.68, 5, 0.4 }, { 0, 5.5, 0.4 }, 0.06, soft(P.Iron))
end

-- Street lamp: the lantern hangs in an iron ring, a small dark sun over every road.
-- Returns the glass.
function Village.lamp(parent, frame, color, height)
	color = color or Color3.fromRGB(255, 178, 104)
	height = height or 11
	local iron = PartKit.with(P.Iron, { Collide = false, Shadow = false })
	PartKit.block(parent, frame * CF(0, 0.3, 0), V3(2, 0.7, 2), P.KeepDark)
	PartKit.block(parent, frame * CF(0, 0.9, 0) * A(0, rad(45), 0), V3(1.2, 0.6, 1.2), soft(P.KeepTrim, 0.8))
	PartKit.cylinder(parent, frame * CF(0, height / 2, 0), 0.22, height, P.Iron)
	for _, y in { 0.3, 0.66 } do
		PartKit.cylinder(parent, frame * CF(0, height * y, 0), 0.36, 0.26, iron)
	end
	PartKit.ball(parent, (frame * CF(0, height + 0.1, 0)).Position, 0.34, iron)
	-- Ring around the lantern, carried by two bent braces
	local middle = frame * CF(0, height - 1.5, -2)
	PartKit.ring(parent, middle * A(0, rad(90), 0), 1.88, 0.2, 0.22, iron, 16)
	for _, side in { -1, 1 } do
		local last = (middle * CF(0, side * 0.9, 2)).Position
		for _, point in { { 1.58, 1.72 }, { 1.72, 0.9 } } do
			local here = (middle * CF(0, side * point[1], point[2])).Position
			PartKit.rod(parent, last, here, 0.1, iron)
			last = here
		end
	end
	-- The dark sun on top, under a spike
	PartKit.eclipse(parent, middle * CF(0, 2.32, 0) * A(0, rad(90), 0), 0.38, soft(P.Gold), soft(P.DarkVoid))
	PartKit.spike(parent, (middle * CF(0, 2.66, 0)).Position, (middle * CF(0, 3.3, 0)).Position, 0.2, iron)
	-- Four-sided lantern with a pointed roof, free to swing inside its ring
	local lantern = PartKit.hanging(parent, "Lantern", middle * CF(0, 1.76, 0), { Reach = 1.9, Loose = 13, Voice = "HangIron" })
	PartKit.cylinder(lantern, middle * CF(0, 1.4, 0), 0.06, 0.8, iron)
	local glass = PartKit.block(lantern, middle * CF(0, -0.1, 0), V3(0.86, 1.3, 0.86), PartKit.with(P.WindowWarm, { Color = color, Collide = false, Shadow = false }))
	PartKit.peak(lantern, middle * CF(0, 0.55, 0), V3(1.5, 0.66, 1.5), iron)
	PartKit.block(lantern, middle * CF(0, -0.84, 0), V3(1.16, 0.2, 1.16), iron)
	for _, turn in { 45, 135, 225, 315 } do
		PartKit.block(lantern, middle * A(0, rad(turn), 0) * CF(0, -0.1, -0.62), V3(0.12, 1.4, 0.12), iron)
	end
	local light = PartKit.light(glass, color, 1.7, 28, false)
	light:AddTag("FlickerLight")
	return glass
end

function Village.gravestone(parent, frame, rng)
	local height = rng:NextNumber(3, 5)
	local tilt = A(rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.14, 0.14))
	local style = PartKit.vary(P.KeepTrim, rng, 0.14)
	local base = frame * tilt
	local kind = rng:NextInteger(1, 3)
	local carved, dark = soft(style, 1.18), soft(P.KeepDark, 0.7)
	local B = PartKit.carver(parent, base, 1, style)
	local own = Random.new(math.floor(frame.X * 7 + frame.Z * 13))
	PartKit.block(parent, frame * CF(0, 0.2, 0), V3(3.4, 0.9, 1.7), P.KeepDark)
	if kind == 1 then
		-- Round slab with the dark sun in relief; one shoulder of it broke off long ago
		B.block({ 0, height / 2, 0 }, { 2.6, height, 0.78 }, style)
		B.drum({ 0, height, 0 }, 1.3, 0.72, style, { 90, 0, 0 })
		B.eclipse({ 0, height - 0.05, -0.39 }, 0.74, carved, soft(P.DarkVoid))
		for line = 1, 3 do
			B.block({ 0.14, height * (0.62 - line * 0.11), -0.39 }, { 1.4 - line * 0.16, 0.13, 0.1 }, dark)
		end
		B.line({ { -1.3, height * 0.72, -0.4 }, { -0.9, height * 0.62, -0.41 }, { -1, height * 0.46, -0.41 }, { -0.6, height * 0.34, -0.41 }, { -0.74, height * 0.2, -0.4 } }, 0.09, dark)
	elseif kind == 2 then
		-- Cross in a ring, one arm shorter than the other
		B.block({ 0, height * 0.6, 0 }, { 0.8, height * 1.2, 0.7 }, style)
		B.block({ 0.2, height * 0.86, 0 }, { 2.4, 0.8, 0.66 }, style)
		B.ring({ 0, height * 0.86, 0 }, 1.06, 0.26, 0.5, carved, nil, 12)
		B.line({ { -0.4, height * 0.5, -0.36 }, { 0, height * 0.43, -0.37 }, { -0.1, height * 0.33, -0.37 }, { 0.36, height * 0.26, -0.36 } }, 0.09, dark)
	else
		-- Small obelisk, its tip worn to one side
		B.block({ 0, height / 2, 0 }, { 1.7, height, 1.1 }, style)
		B.block({ 0, height * 0.24, 0 }, { 2.1, height * 0.3, 1.4 }, soft(style, 0.88))
		B.block({ 0, height, 0 }, { 2, 0.3, 1.4 }, carved)
		B.peak({ 0, height + 0.1, 0 }, { 1.6, 1.5, 1 }, style, nil, 0.16, 0)
		B.eclipse({ 0, height * 0.72, -0.57 }, 0.46, carved, soft(P.DarkVoid))
		B.line({ { 0.85, height * 0.9, -0.56 }, { 0.62, height * 0.8, -0.57 }, { 0.74, height * 0.64, -0.57 }, { 0.56, height * 0.5, -0.56 } }, 0.09, dark)
	end
	-- Chip that broke off, moss at the foot
	local side = if own:NextNumber() < 0.5 then -1 else 1
	B.wedge({ side * 1.1, height * 0.16, -0.34 }, { 0.34, 0.8, 0.4 }, dark, { 0, side * 40, 0 })
	PartKit.wedge(parent, frame * CF(side * 1.9, 0.2, -1.1) * A(0, own:NextNumber(0, 3), rad(90)), V3(0.5, 0.9, 0.7), soft(style, 0.94))
	for index = -1, 1, 2 do
		PartKit.ellipsoid(parent, frame * CF(index * own:NextNumber(0.9, 1.4), 0.62, -0.5), V3(own:NextNumber(0.9, 1.4), 0.3, 0.8), soft(P.RockMoss, 0.9 + index * 0.08))
	end
	if kind == 3 then
		-- Poor man's grave: trodden earth between field stones
		local earth = PartKit.style(Enum.Material.Mud, 66, 60, 66, { Collide = false })
		PartKit.ellipsoid(parent, frame * CF(0, 0.02, 3.2), V3(3, 0.9, 5), earth)
		PartKit.ellipsoid(parent, frame * CF(0.3, 0.16, 2.4) * A(0, 0.4, 0), V3(2, 0.8, 2.6), PartKit.shade(earth, 1.14))
		PartKit.ellipsoid(parent, frame * CF(-0.3, 0.12, 4.1) * A(0, -0.3, 0), V3(2.1, 0.7, 2.2), PartKit.shade(earth, 0.88))
		for index = 0, 6 do
			local angle = rad(-20 + index * 36.7)
			PartKit.wedge(
				parent,
				frame * CF(math.cos(angle) * 1.6, 0.16, 3.2 + math.sin(angle) * 2.5) * A(0, own:NextNumber(0, 6), 0),
				V3(own:NextNumber(0.5, 0.8), own:NextNumber(0.4, 0.66), own:NextNumber(0.6, 0.9)),
				soft(P.KeepTrim, own:NextNumber(0.66, 0.86))
			)
		end
	else
		-- Stone lid that sank on one side
		local lid = frame * CF(0, 0.16, 3.3) * A(rad(-2), 0, rad(side * 3))
		PartKit.block(parent, lid, V3(3.1, 0.3, 5), soft(P.KeepDark, 1.1))
		PartKit.block(parent, lid * CF(0, 0.22, 0), V3(2.5, 0.34, 4.4), soft(style, 0.86))
		if height > 4 then
			-- Someone still brings candles
			for index = 0, 1 do
				PartKit.cylinder(parent, lid * CF(0.5 + index * 0.4, 0.66 - index * 0.1, -1.5 + index * 0.3), 0.14, 0.7 - index * 0.2, soft(P.Plaster))
				PartKit.ellipsoid(parent, lid * CF(0.5 + index * 0.4, 1.16 - index * 0.2, -1.5 + index * 0.3), V3(0.16, 0.34, 0.16), P.WindowWarm)
			end
		end
	end
end

-- Four iron mouths around a fountain's pillar; `level` stands on the water. What comes out is
-- as dark as the sky it was named after.
function Village.spouts(parent, basin, level)
	local B = PartKit.carver(parent, level, 1, PartKit.with(P.Iron, { Collide = false }))
	local black = PartKit.with(P.Water, { Color = Color3.fromRGB(54, 50, 98), Transparency = 0.25 })
	local foam = PartKit.with(P.Water, { Color = Color3.fromRGB(168, 176, 226), Transparency = 0.5 })
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		local x, z = math.cos(angle), math.sin(angle)
		B.egg({ x * 1.66, 2.1, z * 1.66 }, { 1, 1.1, 1 })
		B.rod({ x * 1.9, 2, z * 1.9 }, { x * 2.5, 2.1, z * 2.5 }, 0.24)
		B.rod({ x * 2.45, 2.09, z * 2.45 }, { x * 2.6, 2.11, z * 2.6 }, 0.32)
		-- The stream: three falling pieces, a ring where it lands
		B.taper({ x * 2.4, 2.1, z * 2.4 }, { x * 3.5, 1.7, z * 3.5 }, 0.2, black, 0.1)
		B.taper({ x * 3.2, 1.86, z * 3.2 }, { x * 4.1, 0.86, z * 4.1 }, 0.19, black, 0.1)
		B.taper({ x * 3.9, 1.16, z * 3.9 }, { x * 4.34, -0.2, z * 4.34 }, 0.18, black, 0.1)
		B.drum({ x * 4.34, 0.03, z * 4.34 }, 0.72, 0.05, foam)
		local splash = B.drum({ x * 4.34, 0.08, z * 4.34 }, 0.4, 0.04, foam)
		Particles.world(splash, "Waterfall", { Rate = 5, Size = Particles.curve({ { 0, 0.3 }, { 1, 1.3 } }), Speed = NumberRange.new(0.6, 1.8), Lifetime = NumberRange.new(0.5, 1) })
	end
	basin:SetAttribute("Ambient", "Fountain")
	basin:AddTag("AmbientSound")
end

-- Notice board: shingled roof, curled notes, a candle lantern.
function Village.board(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Timber)
	local dark, wax = soft(P.TimberDark), soft(P.Vermilion)
	for _, side in { -1, 1 } do
		B.block({ side * 3.6, 4, 0 }, { 0.6, 8, 0.6 }, P.Timber)
		B.block({ side * 3.6, 0.3, 0 }, { 1.3, 0.8, 1.3 }, P.KeepDark)
		B.rod({ side * 3.6, 6.9, -0.1 }, { side * 2.2, 8.2, -0.1 }, 0.14, dark)
		for course = 0, 1 do
			PartKit.block(parent, frame * CF(0, 8.6, side * 0.9) * A(side * rad(32), 0, 0) * CF(0, course * 0.14, side * (0.7 - course * 1.1)), V3(9.2 - course * 0.3, 0.26, 1.4), PartKit.shade(soft(P.RoofSlate), 0.9 + course * 0.14))
		end
	end
	B.block({ 0, 9.24, 0 }, { 9.5, 0.3, 0.46 }, dark)
	B.block({ 0, 5, 0 }, { 6.8, 4.6, 0.3 }, P.Planks)
	for _, y in { 2.7, 7.3 } do
		B.block({ 0, y, -0.06 }, { 7.2, 0.36, 0.5 }, dark)
	end
	-- Notes: position, size, angle. The large one is the call for hunters.
	local notes = { { -2.4, 6, 1.5, 1.9, 5 }, { -0.5, 5.6, 1.9, 2.4, -3 }, { 2, 6.2, 1.6, 1.3, 7 }, { -2.5, 3.9, 1.7, 1.3, -8 }, { 1.5, 4.5, 1.3, 1.7, -6 }, { 2.9, 4, 1, 1.3, 10 } }
	for index, note in notes do
		local sheet = PartKit.with(PartKit.shade(P.ShrineWall, 0.78 + (index % 3) * 0.09), { Collide = false, Shadow = false })
		local at = frame * CF(note[1], note[2], -0.2 - index * 0.012) * A(0, 0, rad(note[5]))
		PartKit.block(parent, at, V3(note[3], note[4], 0.06), sheet)
		-- The lower edge curls away from the wood
		PartKit.block(parent, at * CF(0, -note[4] / 2 - 0.08, -0.07) * A(rad(-50), 0, 0), V3(note[3], 0.24, 0.05), PartKit.shade(sheet, 1.14))
		PartKit.ball(parent, (at * CF(0, note[4] / 2 - 0.16, -0.06)).Position, 0.09, if index == 2 then wax else soft(P.Iron))
		if index == 2 then
			PartKit.eclipse(parent, at * CF(0, 0.5, -0.04), 0.5, soft(P.DarkVoid), sheet)
			PartKit.cylinder(parent, at * CF(0.56, -0.84, -0.06) * A(rad(90), 0, 0), 0.24, 0.1, wax)
		end
		for line = 1, if index == 2 then 2 else 3 do
			PartKit.block(parent, at * CF(-note[3] * 0.06, note[4] * ((if index == 2 then -0.06 else 0.28) - line * 0.15), -0.04), V3(note[3] * (0.72 - line % 2 * 0.16), 0.07, 0.03), PartKit.with(P.DarkVoid, { Collide = false, Shadow = false }))
		end
	end
	local H = PartKit.carver(PartKit.hanging(parent, "Lantern", frame * CF(3, 8.6, -1), { Reach = 1.1, Loose = 22, Voice = "HangIron" }), frame, 1, P.Timber)
	local glass = H.drum({ 3, 7.5, -1 }, 0.22, 0.6, PartKit.with(P.WindowWarm, { Collide = false, Shadow = false }))
	H.drum({ 3, 7.9, -1 }, 0.34, 0.14, soft(P.Iron))
	H.drum({ 3, 7.14, -1 }, 0.3, 0.12, soft(P.Iron))
	H.rod({ 3, 7.9, -1 }, { 3, 8.6, -1 }, 0.04, soft(P.Iron))
	PartKit.light(glass, P.WindowWarm.Color, 0.9, 12, false):AddTag("FlickerLight")
end

-- Windmill. The sails are a model of their own that the client keeps turning.
function Village.windmill(parent, frame)
	PartKit.cylinder(parent, frame * CF(0, 2, 0), 10, 8, P.Foundation)
	for index = 0, 3 do
		PartKit.cylinder(parent, frame * CF(0, 9 + index * 7, 0), 8.6 - index * 0.9, 7.2, if index % 2 == 0 then P.PlasterCold else P.Plaster)
		PartKit.cylinder(parent, frame * CF(0, 5.6 + index * 7, 0), 9 - index * 0.9, 0.7, P.Timber)
	end
	PartKit.cone(parent, frame * CF(0, 33.6, 0), 7.6, 10, 8, P.RoofSlate)
	-- Door and two lit windows
	PartKit.block(parent, frame * CF(0, 8.6, -8.4), V3(3.4, 6, 0.8), soft(P.PlanksDark))
	PartKit.cylinder(parent, frame * CF(0, 11.6, -8.4) * A(rad(90), 0, 0), 1.7, 0.8, soft(P.PlanksDark))
	for index, y in { 17.5, 24.5 } do
		local out = -(8.55 - index * 0.9)
		PartKit.block(parent, frame * CF(0, y, out), V3(1.9, 2.6, 0.5), soft(P.TimberDark))
		PartKit.block(parent, frame * CF(0, y, out - 0.1), V3(1.3, 2, 0.5), P.WindowWarm)
		PartKit.block(parent, frame * CF(0, y, out - 0.16), V3(0.18, 2, 0.5), soft(P.TimberDark))
	end
	local hub = frame * CF(0, 31, -8)
	PartKit.cylinder(parent, hub * CF(0, 0, 1) * A(rad(90), 0, 0), 0.9, 5, P.TimberDark)
	local sails = PartKit.model(parent, "Sails")
	local canvas, lath = soft(P.Plaster, 1.1), PartKit.with(P.TimberDark, { Collide = false, Shadow = false })
	PartKit.cylinder(sails, hub * CF(0, 0, -2) * A(rad(90), 0, 0), 1.3, 1.4, soft(P.Iron))
	for index = 0, 3 do
		local sail = hub * CF(0, 0, -2) * A(0, 0, rad(18 + index * 90)) * A(0, rad(-12), 0)
		PartKit.block(sails, sail * CF(0, 10.6, 0), V3(0.6, 21, 0.5), soft(P.Timber))
		PartKit.block(sails, sail * CF(3.6, 12, 0), V3(0.24, 16, 0.24), lath)
		for row = 0, 7 do
			PartKit.block(sails, sail * CF(1.9, 4.4 + row * 2.2, 0), V3(3.8, 0.22, 0.24), lath)
		end
		-- One sail is torn
		local cover = if index == 2 then 6 else 15
		PartKit.block(sails, sail * CF(1.9, 19.6 - cover / 2, 0.16), V3(3.5, cover, 0.12), canvas)
		if index == 2 then
			PartKit.wedge(sails, sail * CF(1.2, 12.4, 0.16) * A(0, rad(90), rad(180)), V3(0.12, 2.4, 2), canvas)
		end
	end
	sails.WorldPivot = hub * A(rad(90), 0, 0)
	sails:SetAttribute("SpinSpeed", 11)
	sails.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	sails:AddTag("Spinner")
end

--------------------------------------------------------------------------------
-- WORK AND WAR
--------------------------------------------------------------------------------
-- Anvil on a stump, a hammer left on it. About 4.5 studs tall.
function Village.anvil(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Iron)
	local timber = soft(P.Timber)
	B.drum({ 0, 1.1, 0 }, 1.15, 2.4, P.Timber)
	B.drum({ 0, 1.8, 0 }, 1.24, 0.24)
	local body, worn = soft(P.Iron, 1.4), soft(P.Steel)
	-- Foot, waist and body run into each other over sloping flanks
	B.block({ 0, 2.5, 0 }, { 1.4, 0.34, 2.4 }, body)
	B.block({ 0, 3.06, 0.1 }, { 0.8, 0.9, 0.9 }, body)
	for _, side in { -1, 1 } do
		local turn = if side < 0 then 0 else 180
		B.wedge({ 0, 2.84, 0.1 + side * 0.72 }, { 0.84, 0.4, 0.6 }, body, { 0, turn, 0 })
		B.wedge({ 0, 3.28, 0.1 + side * 0.78 }, { 0.84, 0.44, 0.74 }, body, if side < 0 then { 0, 0, 180 } else { 180, 0, 0 })
	end
	B.block({ 0, 3.8, 0.2 }, { 1.3, 0.66, 2.8 }, PartKit.with(body, { Collide = true }))
	B.block({ 0, 4.18, 0.2 }, { 1.34, 0.16, 2.84 }, worn)
	B.peak({ 0, 3.9, -1.1 }, { 1.2, 2.1, 0.7 }, worn, { -90, 0, 0 }, 0, 0.3)
	B.rod({ 0.3, 4.4, 1.1 }, { -0.9, 4.5, -0.5 }, 0.12, timber)
	B.block({ 0.34, 4.5, 1.2 }, { 0.5, 0.5, 1 }, soft(P.Iron, 1.3), { 0, 53, 0 })
end

-- Smith's tools on a board. Hangs on a wall that faces -Z of the frame.
function Village.tools(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Iron)
	local timber, bright = soft(P.Timber), soft(P.Iron, 1.6)
	B.block({ 0, 0.9, 0 }, { 6, 0.5, 0.3 }, timber)
	B.block({ 0, -1.9, 0 }, { 6, 0.3, 0.3 }, timber)
	for index = -2, 2 do
		B.rod({ index * 1.2, 0.9, 0 }, { index * 1.2, 0.95, -0.4 }, 0.06)
	end
	-- Tongs, hammer, unfinished blade, horseshoe, ladle
	B.rod({ -2.5, -1.6, -0.3 }, { -2.3, 0.8, -0.3 }, 0.07)
	B.rod({ -2.3, -1.6, -0.34 }, { -2.5, 0.8, -0.34 }, 0.07)
	B.rod({ -1.2, -1.4, -0.3 }, { -1.2, 0.8, -0.3 }, 0.09, timber)
	B.block({ -1.2, 0.5, -0.34 }, { 0.9, 0.44, 0.44 })
	B.block({ 0, -0.5, -0.3 }, { 0.4, 2.8, 0.1 }, bright)
	B.block({ 0, 0.95, -0.3 }, { 0.16, 0.5, 0.1 }, bright)
	for index = -2, 2 do
		local angle = rad(index * 44)
		B.block({ 1.2 + math.sin(angle) * 0.42, 0.3 + math.cos(angle) * 0.42, -0.3 }, { 0.38, 0.16, 0.12 }, bright, { 0, 0, -index * 44 })
	end
	B.rod({ 2.4, -1, -0.3 }, { 2.4, 0.9, -0.3 }, 0.06)
	B.egg({ 2.4, -1.2, -0.4 }, { 0.6, 0.5, 0.6 })
end

-- Weapon rack with sword, axe and spear leaning against it.
function Village.rack(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Timber)
	local steel, grip = soft(P.Steel, 0.86), soft(P.BannerCrimson)
	for _, side in { -1, 1 } do
		B.rod({ side * 2.5, -0.1, 0.9 }, { side * 2.5, 4.6, 0.1 }, 0.19, P.Timber)
		B.rod({ side * 2.5, -0.1, -1 }, { side * 2.5, 2.4, 0.4 }, 0.16)
	end
	B.rod({ -2.9, 4.2, 0.1 }, { 2.9, 4.2, 0.1 }, 0.18)
	B.rod({ -2.9, 1, -0.3 }, { 2.9, 1, -0.3 }, 0.18)
	local lean = frame * CF(0, 0, -0.5) * A(rad(7), 0, 0)
	local function piece(x, y, size, style, roll)
		PartKit.block(parent, lean * CF(x, y, 0) * A(0, 0, rad(roll or 0)), size, style)
	end
	-- Sword, point down
	local bright = soft(P.Steel, 1.2)
	piece(-1.5, 3.2, V3(0.46, 2, 0.12), steel)
	PartKit.peak(parent, lean * CF(-1.5, 2.22, 0) * A(math.pi, 0, 0), V3(0.46, 1.8, 0.12), steel)
	piece(-1.5, 2.9, V3(0.1, 2.5, 0.18), soft(P.Iron))
	piece(-1.5, 4.3, V3(1.5, 0.22, 0.3), soft(P.Gold))
	piece(-1.5, 4.9, V3(0.22, 1, 0.22), grip)
	PartKit.ball(parent, (lean * CF(-1.5, 5.5, 0)).Position, 0.2, soft(P.Gold))
	-- Axe: a short neck that widens to an upright edge, a small poll behind the shaft
	piece(-0.1, 3, V3(0.22, 5.8, 0.22), soft(P.Timber))
	piece(0.48, 5.3, V3(1, 0.42, 0.18), steel)
	PartKit.wedge(parent, lean * CF(0.62, 5.72, 0) * A(0, rad(90), 0), V3(0.16, 0.44, 0.74), steel)
	PartKit.wedge(parent, lean * CF(0.62, 4.88, 0) * A(rad(180), 0, 0) * A(0, rad(90), 0), V3(0.16, 0.44, 0.74), steel)
	piece(1, 5.3, V3(0.1, 1.38, 0.1), bright)
	piece(-0.34, 5.3, V3(0.3, 0.34, 0.28), steel)
	-- Spear: a closed leaf on the shaft
	piece(1.7, 3, V3(0.18, 6, 0.18), soft(P.Timber, 1.2))
	PartKit.peak(parent, lean * CF(1.7, 5.9, 0), V3(0.6, 1.36, 0.3), bright)
	PartKit.peak(parent, lean * CF(1.7, 5.92, 0) * A(math.pi, 0, 0), V3(0.6, 0.5, 0.3), bright)
	piece(1.7, 5.2, V3(0.3, 0.4, 0.3), grip)
end

-- Practice figure: straw body tied with rope, dented helmet, shield arm, painted target.
function Village.dummy(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Straw)
	local straw, timber = soft(P.Straw), soft(P.Timber)
	B.drum({ 0, 2.4, 0 }, 0.26, 5.2, P.Timber)
	B.block({ 0, 0.14, 0 }, { 2.8, 0.3, 0.4 }, timber)
	B.block({ 0, 0.14, 0 }, { 0.4, 0.3, 2.8 }, timber)
	B.egg({ 0, 3, 0 }, { 1.8, 2.8, 1.66 }, straw)
	B.egg({ 0, 3.9, 0 }, { 2.3, 1.1, 1.5 }, soft(P.Straw, 1.1))
	B.drum({ 0, 2.3, 0 }, 0.83, 0.16, P.Rope)
	B.drum({ 0, 3.3, 0 }, 0.93, 0.16, P.Rope)
	-- What the ropes cannot hold: straw below the last knot and out of the collar
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2
		local x, z = math.cos(angle), math.sin(angle)
		B.spike({ x * 0.5, 2.4, z * 0.46 }, { x * 1.02, 1.3 + (index * 3 % 4) * 0.14, z * 0.94 }, 0.5, soft(P.Straw, 0.86 + (index % 3) * 0.1))
		if index % 2 == 0 then
			B.spike({ x * 0.3, 4.3, z * 0.3 }, { x * 0.96, 4.7, z * 0.8 }, 0.3, soft(P.Straw, 0.9))
		end
	end
	B.rod({ -2.1, 3.9, 0 }, { 2.1, 3.9, 0 }, 0.18, timber)
	B.egg({ 1.9, 3.9, 0 }, { 0.9, 0.7, 0.7 }, straw)
	-- Head with an old helmet pulled down crooked, dented where the recruits keep hitting it
	local iron = PartKit.style(Enum.Material.Slate, 84, 82, 96, { Collide = false })
	B.egg({ 0, 5, 0 }, { 1.2, 1.3, 1.2 }, straw)
	local H = B.sub({ 0.04, 5.3, 0 }, { 4, 0, -10 })
	H.egg({ 0, 0, 0 }, { 1.5, 1.2, 1.5 }, iron)
	H.drum({ 0, -0.2, 0 }, 0.8, 0.16, PartKit.shade(iron, 0.76))
	H.block({ 0, -0.3, -0.76 }, { 0.17, 0.8, 0.12 }, PartKit.shade(iron, 0.76))
	H.egg({ 0.42, 0.34, -0.42 }, { 0.5, 0.4, 0.34 }, PartKit.shade(iron, 0.5), { -30, -40, 20 })
	-- Target on the chest, round shield on the left arm
	B.drum({ 0, 3, -0.9 }, 0.8, 0.24, soft(P.Plaster), { 90, 0, 0 })
	B.drum({ 0, 3, -0.95 }, 0.55, 0.24, soft(P.Vermilion), { 90, 0, 0 })
	B.drum({ 0, 3, -1 }, 0.24, 0.24, soft(P.Plaster), { 90, 0, 0 })
	B.drum({ -2, 3.7, -0.3 }, 1, 0.2, soft(P.Planks), { 90, 0, 8 })
	B.drum({ -2, 3.7, -0.36 }, 1.1, 0.12, soft(P.Iron), { 90, 0, 8 })
	B.drum({ -2, 3.7, -0.4 }, 0.9, 0.14, soft(P.PlanksDark, 1.2), { 90, 0, 8 })
	B.egg({ -2, 3.7, -0.5 }, { 0.5, 0.5, 0.3 }, soft(P.Iron, 1.5))
end

-- Scarecrow with a crooked hat. Its head is a model of its own: the client lets it look
-- after whoever walks past.
function Village.scarecrow(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Straw)
	local straw, coat, patch = soft(P.Straw), soft(P.Canvas), soft(P.CanvasBlue)
	local dark = soft(P.DarkVoid)
	B.drum({ 0, 4, 0 }, 0.24, 8, P.TimberDark)
	B.rod({ -3.1, 5.9, 0 }, { 3.1, 6.1, 0 }, 0.18, soft(P.TimberDark))
	-- Patched coat, sleeves with straw hands
	B.egg({ 0, 5, 0 }, { 2.1, 3.1, 1.4 }, coat)
	for index = 0, 7 do
		-- Torn skirt: every rag ends somewhere else
		local angle = (index + 0.5) / 8 * math.pi * 2
		local x, z = math.cos(angle), math.sin(angle)
		B.spike({ x * 0.56, 4.5, z * 0.4 }, { x * 1.24, 2.1 + (index * 3 % 4) * 0.32, z * 0.9 }, 1.02, if index % 2 == 0 then coat else soft(P.Canvas, 0.82))
	end
	B.block({ 0.5, 5.2, -0.66 }, { 0.8, 0.8, 0.12 }, patch, { 8, 0, 10 })
	B.block({ -0.56, 4.1, -0.62 }, { 0.6, 0.7, 0.12 }, soft(P.LeafAutumn), { -6, 0, -8 })
	B.drum({ 0, 4.3, 0 }, 1, 0.18, P.Rope)
	for _, side in { -1, 1 } do
		-- Sleeve: wide at the wrist, its lower edge in rags
		B.spike({ side * 2.7, 5.84 + side * 0.1, 0 }, { side * -0.5, 6.1, 0 }, 1.05, coat)
		for rag = 0, 2 do
			B.spike({ side * (2.5 - rag * 0.5), 5.8 + side * 0.1, 0 }, { side * (2.64 - rag * 0.52), 4.5 + (rag * 2 % 3) * 0.3, 0.06 }, 0.62, if rag == 1 then coat else soft(P.Canvas, 0.82))
		end
		for finger = -1, 1 do
			B.rod({ side * 2.6, 5.95 + side * 0.1, 0 }, { side * 3.5, 5.9 + finger * 0.34 + side * 0.1, finger * 0.2 }, 0.08, straw)
		end
	end
	local head = PartKit.model(parent, "ScarecrowHead")
	local H = PartKit.carver(head, frame * CF(0, 7.3, 0), 1, P.Straw)
	H.egg({ 0, 0, 0 }, { 1.7, 1.8, 1.6 }, soft(P.Rope, 1.2))
	H.drum({ 0, -0.8, 0 }, 0.5, 0.3, P.Rope)
	for _, side in { -1, 1 } do
		H.drum({ side * 0.34, 0.14, -0.74 }, if side > 0 then 0.2 else 0.15, 0.12, dark, { 90, 0, 0 })
		H.block({ side * 0.34, 0.14, -0.82 }, { 0.3, 0.04, 0.04 }, soft(P.Plaster), { 0, 0, 45 })
	end
	-- Stitched smile, higher on one side
	for index = -2, 2 do
		H.block({ index * 0.2, -0.34 + math.abs(index) * 0.07 + index * 0.03, -0.72 }, { 0.22, 0.05, 0.08 }, dark, { 0, 0, index * 16 })
		H.block({ index * 0.2, -0.34 + math.abs(index) * 0.07 + index * 0.03, -0.74 }, { 0.05, 0.2, 0.06 }, dark)
	end
	-- Hat: a wide brim, and a point that gave up and fell over
	local felt = soft(P.TimberDark, 1.3)
	H.drum({ 0, 0.66, 0 }, 1.5, 0.14, felt, { 6, 0, -8 })
	H.drum({ 0.03, 0.84, 0 }, 0.84, 0.3, patch, { 6, 0, -10 })
	H.peak({ 0.03, 0.9, 0 }, { 1.44, 2, 1.44 }, felt, { 4, 20, -14 })
	H.spike({ 0.2, 1.75, 0 }, { 1.05, 2.3, 0.1 }, 0.62, felt)
	H.spike({ 0.8, 2.16, 0.07 }, { 1.72, 1.8, 0.2 }, 0.34, soft(P.TimberDark, 1.15))
	head.WorldPivot = frame * CF(0, 6.4, 0)
	head.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	head:SetAttribute("Curious", 40)
	head:AddTag("Watcher")
	return head
end

-- Ridge tent of sagging cloth with an open flap, guy ropes and a bedroll. Opens towards -Z.
function Village.tent(parent, frame, width, height, length, cloth)
	local B = PartKit.carver(parent, frame, 1, cloth)
	local pole, rope = soft(P.Timber), PartKit.with(P.Rope, { Shadow = false })
	local seam = PartKit.with(soft(cloth, 0.66), { Shadow = false })
	local half, back = width / 2, length / 2
	local slope = math.atan2(half, height)
	local reach = math.sqrt(half * half + height * height)
	local sag = height * 0.055
	local droop = math.atan2(sag, back)
	for _, side in { -1, 1 } do
		-- Two planes per side, the lower one flares, so the cloth looks soft; the upper one
		-- is in two halves that sink towards the middle of the ridge
		for _, turn in { -1, 1 } do
			local upper = frame * CF(side * half * 0.24, height * 0.75 - sag / 2, turn * (back / 2 - 0.14)) * A(turn * -droop, 0, 0) * A(0, 0, side * (slope - 0.1))
			PartKit.block(parent, upper, V3(0.22, reach * 0.56, back + 0.34), cloth)
			PartKit.block(parent, upper * CF(side * 0.1, 0, -turn * back * 0.16), V3(0.06, reach * 0.56, 0.14), seam)
			if side * turn > 0 then
				-- Patch sewn flat onto the cloth
				local patch = upper * CF(side * 0.1, -reach * 0.06, turn * back * 0.14)
				PartKit.block(parent, patch, V3(0.07, 1.3, 1.5), soft(cloth, 1.3))
				for stitch = 0, 3 do
					local angle = stitch * math.pi / 2
					PartKit.block(parent, patch * CF(side * 0.02, math.cos(angle) * 0.62, math.sin(angle) * 0.72) * A(angle, 0, 0), V3(0.06, 0.34, 0.07), seam)
				end
			end
		end
		local lower = frame * CF(side * half * 0.76, height * 0.26, 0) * A(0, 0, side * (slope + 0.16))
		PartKit.block(parent, lower, V3(0.22, reach * 0.56, length), PartKit.shade(cloth, 0.9))
		-- Crossed poles outside both ends, from the ground to where they meet
		for _, z in { -back - 0.2, back + 0.24 } do
			B.rod({ -side * 0.5, height + 0.9, z }, { side * half * 1.06, 0, z }, 0.14, pole)
		end
		for _, z in { -back * 0.16, back * 0.16 } do
			PartKit.block(parent, lower * CF(side * 0.1, 0, z), V3(0.06, reach * 0.56, 0.14), seam)
		end
		-- Flap pulled open to the side, ropes and pegs
		B.sheet({ side * 0.1, height * 0.96, -back - 0.1 }, { side * half * 0.98, 0.1, -back - 0.1 }, { side * half * 0.46, 0.2, -back - 1.5 }, 0.16, PartKit.shade(cloth, 1.12))
		for _, z in { -back * 0.7, back * 0.7 } do
			B.rod({ side * half * 0.5, height * 0.5, z }, { side * (half + 2), 0.2, z * 1.1 }, 0.05, rope)
			B.rod({ side * (half + 1.9), 0.5, z * 1.1 }, { side * (half + 2.1), -0.2, z * 1.1 }, 0.1, pole)
		end
	end
	for _, turn in { -1, 1 } do
		B.rod({ 0, height, turn * (back + 0.5) }, { 0, height - sag, 0 }, 0.15, pole)
	end
	B.peak({ 0, 0, back }, { width * 0.96, height, 0.3 }, PartKit.shade(cloth, 0.72))
	-- Bedroll inside, and a rolled blanket with two straps by the entrance
	B.block({ 0.3, 0.2, 0.4 }, { 2, 0.3, length * 0.6 }, soft(P.BannerIndigo, 1.2))
	B.drum({ 0.3, 0.6, length * 0.3 }, 0.46, 2, soft(P.Straw), { 0, 0, 90 })
	local roll = B.sub({ -half * 0.2, 0.56, -back - 0.7 }, { 0, 14, 90 })
	roll.drum({ 0, 0, 0 }, 0.56, 2.3, soft(P.CanvasBlue, 1.1))
	for _, side in { -1, 1 } do
		roll.drum({ 0, side * 0.66, 0 }, 0.6, 0.16, soft(P.TimberDark))
		roll.drum({ 0, side * 1.16, 0 }, 0.36, 0.06, soft(P.CanvasBlue, 0.7))
	end
	B.eclipse({ 0, height + 0.2, -back - 0.42 }, 0.5, soft(P.Gold), soft(P.DarkVoid))
end

return Village
