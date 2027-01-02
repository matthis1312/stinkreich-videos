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
	PartKit.block(parent, frame * CF(0, 0, -0.1), V3(width, height, 0.5), if lit then P.WindowWarm else P.DarkVoid)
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
		B.block({ index * 2.1, 9.55, 1.5 }, { 2.12, 0.2, 3.4 }, style, { -17, 0, 0 })
		B.block({ index * 2.1, 8.55, -1.5 }, { 2.12, 0.2, 3.3 }, style, { -18, 0, 0 })
		B.block({ index * 2.1, 7.75, -3.06 }, { 2.12, 0.9, 0.14 }, style)
		B.drum({ index * 2.1, 7.34, -3.06 }, 1.05, 0.14, style, { 90, 0, 0 })
	end
	-- Goods, left to right: apples, bread, jars, lamps, a pumpkin
	for index = 1, 5 do
		local z, turn, tall = -1.7 + rng:NextNumber(-0.7, 0.7), math.deg(rng:NextNumber(0, 3)), rng:NextNumber(0.6, 1.2)
		local x = -4.2 + index * 1.45
		if index == 1 then
			B.drum({ x, 4.3, z }, 0.74, 0.66, soft(P.Straw))
			B.drum({ x, 4.6, z }, 0.8, 0.14, soft(P.Straw, 0.7))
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
			for lamp = 0, 1 do
				local lx, lz = x + lamp * 0.7 - 0.3, z + lamp * 0.3
				B.drum({ lx, 4.1, lz }, 0.3, 0.16, soft(P.Gold))
				B.drum({ lx, 4.46, lz }, 0.2, 0.6, P.WindowWarm)
				B.drum({ lx, 4.8, lz }, 0.28, 0.14, soft(P.Gold))
				B.ball({ lx, 4.96, lz }, 0.1, soft(P.Gold))
			end
		else
			local rind = PartKit.style(Enum.Material.SmoothPlastic, 206, 118, 50)
			for slice = 0, 2 do
				B.egg({ x, 4.5, z }, { 1.3, 0.94, 0.62 }, soft(rind, 1 - slice * 0.08), { 0, turn + slice * 60, 0 })
			end
			B.rod({ x, 4.9, z }, { x + 0.12, 5.2, z }, 0.08, dark)
		end
	end
	-- Pots, garlic and a lantern on the front beam
	for index, x in { -3.3, -1.1, 3.2 } do
		B.rod({ x, 8.2, -2.3 }, { x, 7.2, -2.3 }, 0.05, P.Rope)
		if index == 1 then
			B.egg({ x, 6.9, -2.3 }, { 0.9, 0.84, 0.9 }, soft(P.RoofClay))
			B.drum({ x, 7.24, -2.3 }, 0.34, 0.16, soft(P.RoofClay, 0.8))
		elseif index == 2 then
			for bulb = 0, 3 do
				B.egg({ x + (bulb % 2 - 0.5) * 0.24, 7.2 - bulb * 0.24, -2.3 }, { 0.34, 0.38, 0.34 }, pale)
			end
		else
			B.egg({ x, 6.8, -2.3 }, { 0.7, 0.94, 0.7 }, P.Paper)
			B.drum({ x, 7.24, -2.3 }, 0.2, 0.12, dark)
			B.drum({ x, 6.36, -2.3 }, 0.2, 0.12, dark)
		end
	end
	B.block({ 3.3, 2.5, -3.2 }, { 1.7, 1.1, 0.12 }, soft(P.Planks, 1.3), { 0, 0, -4 })
	B.eclipse({ 3.3, 2.5, -3.27 }, 0.34, dark, soft(P.Gold))
end

-- Crate: planks in a frame with one brace per side; the kingdom's brand is on the front.
function Village.crate(parent, frame, size)
	local B = PartKit.carver(parent, frame, size, P.TimberDark)
	B.block({ 0, 0.5, 0 }, { 0.94, 0.96, 0.94 }, P.Planks)
	for _, y in { 0.07, 0.93 } do
		B.block({ 0, y, 0 }, { 1, 0.14, 1 })
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			B.block({ x * 0.435, 0.5, z * 0.435 }, { 0.15, 0.74, 0.15 })
		end
	end
	for index = 0, 3 do
		local turn = CFrame.Angles(0, rad(index * 90), 0)
		if index == 0 then
			PartKit.eclipse(parent, frame * CF(0, size * 0.5, -size * 0.47), size * 0.17, soft(P.Burnt), soft(P.Planks, 0.8))
		else
			PartKit.block(parent, frame * CF(0, size * 0.5, 0) * turn * CF(0, 0, -size * 0.465) * A(0, 0, rad(43)), V3(size * 0.13, size * 0.96, size * 0.05), soft(P.TimberDark))
		end
	end
end

-- Barrel with a belly, hoops and a sunken lid.
function Village.barrel(parent, position, scale)
	scale = scale or 1
	local B = PartKit.carver(parent, CF(position), scale, P.Rust)
	local stave = soft(P.Planks, 0.9)
	B.drum({ 0, 1.7, 0 }, 1.1, 3.36, P.Planks)
	B.drum({ 0, 1.7, 0 }, 1.24, 2.3, stave)
	B.drum({ 0, 1.7, 0 }, 1.33, 1.2, soft(P.Planks))
	for _, y in { 0.24, 1.06, 2.34, 3.16 } do
		B.drum({ 0, y, 0 }, if y > 1 and y < 3 then 1.34 else 1.2, 0.24)
	end
	B.drum({ 0, 3.38, 0 }, 0.98, 0.06, soft(P.PlanksDark, 0.8))
	B.drum({ 0.1, 1.7, -1.3 }, 0.16, 0.2, soft(P.TimberDark), { 90, 0, 0 })
end

-- Spoked wheel in the plane of the frame's Y and Z axes.
function Village.wheel(parent, frame, radius)
	local rim, hub = soft(P.TimberDark), soft(P.Iron)
	local sides = 10
	for index = 1, sides do
		local piece = frame * A(index / sides * math.pi * 2, 0, 0) * CF(0, radius * 0.9, 0)
		PartKit.block(parent, piece, V3(0.44, radius * 0.16, radius * 0.66), rim)
	end
	for index = 1, 4 do
		PartKit.block(parent, frame * A(index * rad(45), 0, 0), V3(0.24, radius * 1.74, radius * 0.11), soft(P.Timber))
	end
	PartKit.cylinder(parent, frame * A(0, 0, rad(90)), radius * 0.26, 0.9, hub)
	return frame
end

-- Hay cart. A broken one has lost a wheel and leans on its axle.
function Village.cart(parent, frame, broken)
	local body = frame * (if broken then A(0, 0, rad(14)) else CFrame.identity)
	local B = PartKit.carver(parent, body, 1, P.PlanksDark)
	local timber = soft(P.Timber)
	B.block({ 0, 3, 0 }, { 5, 0.4, 9 }, P.Planks)
	for _, side in { -1, 1 } do
		B.block({ side * 2.4, 3.5, 0 }, { 0.3, 0.7, 9 }, P.PlanksDark)
		B.block({ side * 2.5, 4.7, 0 }, { 0.26, 0.34, 9.2 })
		for index = -1, 1 do
			B.block({ side * 2.5, 4, index * 4.2 }, { 0.34, 2, 0.34 }, timber)
		end
		-- Shafts reach forward and down to the ground
		B.rod({ side * 1.6, 2.9, -4 }, { side * 1.3, 1.5, -10.4 }, 0.2, timber)
	end
	B.block({ 0, 4, 4.5 }, { 5, 1.9, 0.26 })
	B.rod({ -1.5, 2.1, -8 }, { 1.5, 2.1, -8 }, 0.16, timber)
	B.rod({ -3.3, 2.3, 1.6 }, { 3.3, 2.3, 1.6 }, 0.24, P.Iron)
	Village.wheel(parent, body * CF(-3, 2.3, 1.6), 2.2)
	if broken then
		Village.wheel(parent, frame * CF(5.4, 0.3, 3.4) * A(0, 0.4, rad(86)), 2.2)
	else
		Village.wheel(parent, body * CF(3, 2.3, 1.6), 2.2)
	end
	-- Hay in three shades, a fork stuck in it
	for index, heap in { { 0, 4.1, 1.6, 4.4, 2.6, 5 }, { -0.5, 4.7, 2.6, 3, 2.2, 3 }, { 0.8, 4.3, -0.4, 2.8, 1.8, 3.2 } } do
		B.egg({ heap[1], heap[2], heap[3] }, { heap[4], heap[5], heap[6] }, soft(P.Straw, 0.84 + index * 0.1), { 6, index * 40, 0 })
	end
	-- Loose stalks break the outline
	for index = 1, 12 do
		local angle = index * 2.4
		local reach = 1 + (index % 3) * 0.4
		local x, z = math.cos(angle) * reach, 1.4 + math.sin(angle) * reach * 1.2
		B.block({ x, 5.1 - reach * 0.34 + (index % 2) * 0.3, z }, { 0.16, 0.1, 1.5 + (index % 4) * 0.2 }, PartKit.with(PartKit.shade(P.Straw, 0.8 + (index % 3) * 0.16), { Collide = false, Shadow = false }), { -20 + (index % 5) * 16, index * 70, 0 })
	end
	for _, side in { -1, 1 } do
		for index = 0, 1 do
			B.block({ side * 2.64, 3.7 - index * 0.2, 0.4 + index * 2.2 }, { 0.1, 1.5, 0.16 }, soft(P.Straw, 0.9 + index * 0.2), { side * 14, 0, side * -12 })
		end
	end
	local fork = body * CF(1.2, 4.6, 2.4) * A(rad(14), 0, rad(-16))
	PartKit.cylinder(parent, fork * CF(0, 2, 0), 0.12, 5, timber)
	if broken then
		for index = 1, 3 do
			PartKit.ellipsoid(parent, frame * CF(3.6 + index * 0.8, 0.24, -2.4 + index * 1.5), V3(2.2, 0.7, 1.8), soft(P.Straw, 0.8 + index * 0.1))
		end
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
	B.rod({ 0, 7.2, 0.4 }, { 0, 5.4, 0.4 }, 0.08, P.Rope)
	B.drum({ 0, 4.5, 0.4 }, 0.7, 1.1, soft(P.Planks))
	B.drum({ 0, 4.9, 0.4 }, 0.76, 0.16, soft(P.Rust))
	B.drum({ 0, 4.1, 0.4 }, 0.74, 0.16, soft(P.Rust))
	B.rod({ -0.68, 5, 0.4 }, { 0, 5.5, 0.4 }, 0.06, soft(P.Iron))
	B.rod({ 0.68, 5, 0.4 }, { 0, 5.5, 0.4 }, 0.06, soft(P.Iron))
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
	-- Ring around the lantern, held by the post
	local middle = frame * CF(0, height - 1.5, -2)
	local sides = 10
	for index = 1, sides do
		PartKit.block(parent, middle * A(index / sides * math.pi * 2, 0, 0) * CF(0, 1.88, 0), V3(0.24, 0.26, 1.26), iron)
	end
	PartKit.triangle(parent, (middle * CF(0, 1.95, -0.26)).Position, (middle * CF(0, 1.95, 0.26)).Position, (middle * CF(0, 2.95, 0)).Position, 0.24, iron)
	PartKit.cylinder(parent, middle * CF(0, 1.4, 0), 0.06, 0.8, iron)
	-- Four-sided lantern with a pointed roof
	local glass = PartKit.block(parent, middle * CF(0, -0.1, 0), V3(0.86, 1.3, 0.86), PartKit.with(P.WindowWarm, { Color = color }))
	PartKit.peak(parent, middle * CF(0, 0.55, 0), V3(1.5, 0.66, 1.5), iron)
	PartKit.block(parent, middle * CF(0, -0.84, 0), V3(1.16, 0.2, 1.16), iron)
	for _, turn in { 45, 135, 225, 315 } do
		PartKit.block(parent, middle * A(0, rad(turn), 0) * CF(0, -0.1, -0.62), V3(0.12, 1.4, 0.12), iron)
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
	local carved, dark, earth = soft(style, 1.18), soft(P.KeepDark), PartKit.style(Enum.Material.Mud, 66, 60, 66, { Collide = false })
	PartKit.block(parent, frame * CF(0, 0.2, 0), V3(3.4, 0.9, 1.7), P.KeepDark)
	if kind == 1 then
		-- Round slab with the dark sun in relief
		PartKit.block(parent, base * CF(0, height / 2, 0), V3(2.6, height, 0.8), style)
		PartKit.cylinder(parent, base * CF(0, height, 0) * A(rad(90), 0, 0), 1.3, 0.8, style)
		PartKit.eclipse(parent, base * CF(0, height - 0.1, -0.42), 0.72, carved, dark)
		for line = 1, 3 do
			PartKit.block(parent, base * CF((line % 2) * 0.14, height * (0.62 - line * 0.11), -0.4), V3(1.5 - line * 0.16, 0.14, 0.1), dark)
		end
	elseif kind == 2 then
		-- Cross in a ring
		PartKit.block(parent, base * CF(0, height * 0.6, 0), V3(0.8, height * 1.2, 0.7), style)
		PartKit.block(parent, base * CF(0, height * 0.86, 0), V3(2.8, 0.8, 0.66), style)
		for index = 0, 7 do
			PartKit.block(parent, base * CF(0, height * 0.86, 0) * A(0, 0, rad(22.5 + index * 45)) * CF(0, 1.04, 0), V3(0.84, 0.26, 0.5), carved)
		end
	else
		-- Small obelisk, its tip worn to one side
		PartKit.block(parent, base * CF(0, height / 2, 0), V3(1.7, height, 1.1), style)
		PartKit.block(parent, base * CF(0, height * 0.24, 0), V3(2.1, height * 0.3, 1.4), soft(style, 0.88))
		PartKit.block(parent, base * CF(0, height, 0), V3(2, 0.3, 1.4), carved)
		PartKit.peak(parent, base * CF(0, height + 0.1, 0), V3(1.6, 1.5, 1), style, 0.16, 0)
		PartKit.eclipse(parent, base * CF(0, height * 0.72, -0.57), 0.46, carved, dark)
	end
	-- Sunken mound; someone still brings candles
	PartKit.ellipsoid(parent, frame * CF(0, 0.06, 3.1), V3(3.2, 1.1, 5.2), earth)
	if kind ~= 3 and height > 4 then
		for index = 0, 1 do
			PartKit.cylinder(parent, frame * CF(0.8 + index * 0.4, 0.8 - index * 0.1, 1.1 + index * 0.3), 0.14, 0.7 - index * 0.2, soft(P.Plaster))
			PartKit.ellipsoid(parent, frame * CF(0.8 + index * 0.4, 1.3 - index * 0.2, 1.1 + index * 0.3), V3(0.16, 0.34, 0.16), P.WindowWarm)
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
	local glass = B.drum({ 3, 7.5, -1 }, 0.22, 0.6, P.WindowWarm)
	B.drum({ 3, 7.9, -1 }, 0.34, 0.14, soft(P.Iron))
	B.drum({ 3, 7.14, -1 }, 0.3, 0.12, soft(P.Iron))
	B.rod({ 3, 7.9, -1 }, { 3, 8.6, -1 }, 0.04, soft(P.Iron))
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
	B.block({ 0, 2.6, 0 }, { 1.3, 0.5, 2.2 })
	B.block({ 0, 3.1, 0 }, { 0.8, 0.8, 1.2 })
	B.block({ 0, 3.8, 0.2 }, { 1.3, 0.8, 2.8 }, P.Iron)
	B.peak({ 0, 3.86, -1.1 }, { 1.24, 2.1, 0.7 }, nil, { -90, 0, 0 }, 0, 0.3)
	B.block({ 0, 4.22, 0.2 }, { 1.24, 0.08, 2.7 }, soft(P.Iron, 1.7))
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
	local steel, grip = soft(P.Iron, 1.9), soft(P.BannerCrimson)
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
	piece(-1.5, 2.4, V3(0.44, 3.6, 0.12), steel)
	piece(-1.5, 2.4, V3(0.1, 3.4, 0.18), soft(P.Iron))
	piece(-1.5, 4.3, V3(1.5, 0.22, 0.3), soft(P.Gold))
	piece(-1.5, 4.9, V3(0.22, 1, 0.22), grip)
	PartKit.ball(parent, (lean * CF(-1.5, 5.5, 0)).Position, 0.2, soft(P.Gold))
	-- Axe
	piece(0.1, 2.7, V3(0.22, 5.2, 0.22), soft(P.Timber))
	PartKit.wedge(parent, lean * CF(0.72, 4.7, 0) * A(0, rad(90), 0), V3(0.16, 1.3, 1.1), steel)
	PartKit.wedge(parent, lean * CF(0.72, 3.7, 0) * A(rad(180), rad(-90), 0), V3(0.16, 0.7, 1.1), steel)
	piece(-0.3, 4.4, V3(0.5, 0.4, 0.3), soft(P.Iron))
	-- Spear
	piece(1.7, 3, V3(0.18, 6.2, 0.18), soft(P.Timber, 1.2))
	PartKit.peak(parent, lean * CF(1.7, 6, 0), V3(0.5, 1.3, 0.18), steel)
	piece(1.7, 5.7, V3(0.3, 0.4, 0.3), grip)
end

-- Practice figure: straw body tied with rope, dented helmet, shield arm, painted target.
function Village.dummy(parent, frame)
	local B = PartKit.carver(parent, frame, 1, P.Straw)
	local straw, timber = soft(P.Straw), soft(P.Timber)
	B.drum({ 0, 2.4, 0 }, 0.26, 5.2, P.Timber)
	B.block({ 0, 0.14, 0 }, { 2.8, 0.3, 0.4 }, timber)
	B.block({ 0, 0.14, 0 }, { 0.4, 0.3, 2.8 }, timber)
	B.egg({ 0, 3, 0 }, { 1.9, 2.9, 1.5 }, straw)
	B.egg({ 0, 3.9, 0 }, { 2.3, 1.1, 1.5 }, soft(P.Straw, 1.1))
	for _, y in { 2.3, 3.4 } do
		B.drum({ 0, y, 0 }, 0.94, 0.16, P.Rope)
	end
	B.rod({ -2.1, 3.9, 0 }, { 2.1, 3.9, 0 }, 0.18, timber)
	B.egg({ 1.9, 3.9, 0 }, { 0.9, 0.7, 0.7 }, straw)
	-- Head with an old helmet pulled down crooked
	B.egg({ 0, 5, 0 }, { 1.2, 1.3, 1.2 }, straw)
	B.egg({ 0.05, 5.3, 0 }, { 1.5, 1.2, 1.5 }, soft(P.Iron, 1.5), { 4, 0, -10 })
	B.drum({ 0.02, 5.1, 0 }, 0.82, 0.16, soft(P.Iron), { 4, 0, -10 })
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
	for index = -2, 2 do
		B.block({ index * 0.52, 3.3 - (index % 2) * 0.24, 0 }, { 0.56, 1.5, 0.9 - math.abs(index) * 0.16 }, if index % 2 == 0 then coat else soft(P.Canvas, 0.84), { 0, 0, index * 5 })
	end
	B.block({ 0.5, 5.2, -0.66 }, { 0.8, 0.8, 0.12 }, patch, { 8, 0, 10 })
	B.block({ -0.56, 4.1, -0.62 }, { 0.6, 0.7, 0.12 }, soft(P.LeafAutumn), { -6, 0, -8 })
	B.drum({ 0, 4.3, 0 }, 1, 0.18, P.Rope)
	for _, side in { -1, 1 } do
		B.taper({ side * 0.6, 6, 0 }, { side * 2.9, 5.9 + side * 0.1, 0 }, 0.6, coat, 0.1)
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
	H.drum({ 0, 0.66, 0 }, 1.5, 0.16, soft(P.TimberDark, 1.3), { 6, 0, -8 })
	H.taper({ 0.06, 0.7, 0 }, { 0.5, 1.9, 0.1 }, 0.84, soft(P.TimberDark, 1.3), 0.5)
	H.taper({ 0.4, 1.6, 0.1 }, { 1.3, 1.9, 0.2 }, 0.34, soft(P.TimberDark, 1.3), 0.2)
	H.drum({ 0.1, 0.9, 0 }, 0.86, 0.2, patch, { 6, 0, -12 })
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
	local half, back = width / 2, length / 2
	local slope = math.atan2(half, height)
	local reach = math.sqrt(half * half + height * height)
	for _, side in { -1, 1 } do
		-- Two planes per side: the lower one flares, so the cloth looks soft
		local upper = frame * CF(side * half * 0.24, height * 0.75, 0) * A(0, 0, side * (slope - 0.1))
		local lower = frame * CF(side * half * 0.76, height * 0.26, 0) * A(0, 0, side * (slope + 0.16))
		PartKit.block(parent, upper, V3(0.22, reach * 0.56, length), cloth)
		PartKit.block(parent, lower, V3(0.22, reach * 0.56, length * 1.02), PartKit.shade(cloth, 0.9))
		-- Crossed poles at both ends
		for _, z in { -back, back } do
			B.rod({ -side * 0.5, height + 0.9, z }, { side * half * 1.02, 0, z }, 0.14, pole)
		end
		-- Flap pulled open to the side, ropes and pegs
		B.sheet({ side * 0.1, height * 0.96, -back - 0.1 }, { side * half * 0.98, 0.1, -back - 0.1 }, { side * half * 0.46, 0.2, -back - 1.5 }, 0.16, PartKit.shade(cloth, 1.12))
		for _, z in { -back * 0.7, back * 0.7 } do
			B.rod({ side * half * 0.5, height * 0.5, z }, { side * (half + 2), 0.2, z * 1.1 }, 0.05, rope)
			B.rod({ side * (half + 1.9), 0.5, z * 1.1 }, { side * (half + 2.1), -0.2, z * 1.1 }, 0.1, pole)
		end
	end
	B.rod({ 0, height, -back - 0.5 }, { 0, height, back + 0.5 }, 0.15, pole)
	B.peak({ 0, 0, back }, { width * 0.96, height, 0.3 }, PartKit.shade(cloth, 0.72))
	B.block({ half * 0.5, height * 0.62, length * 0.16 }, { 0.12, 1.5, 1.7 }, soft(P.CanvasBlue), { 0, 0, math.deg(slope - 0.1) })
	-- Bedroll and blanket
	B.block({ 0.3, 0.2, 0.4 }, { 2, 0.3, length * 0.6 }, soft(P.BannerIndigo, 1.2))
	B.drum({ 0.3, 0.6, length * 0.3 }, 0.46, 2, soft(P.Straw), { 0, 0, 90 })
	B.eclipse({ 0, height + 0.2, -back - 0.3 }, 0.5, soft(P.Gold), soft(P.DarkVoid))
end

return Village
