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

function Village.stall(parent, frame, cloth, rng)
	for _, x in { -1, 1 } do
		PartKit.block(parent, frame * CF(x * 4.4, 4.2, -2.6), V3(0.5, 8.4, 0.5), P.Timber)
		PartKit.block(parent, frame * CF(x * 4.4, 5, 2.6), V3(0.5, 10, 0.5), P.Timber)
	end
	PartKit.block(parent, frame * CF(0, 1.8, -1.6), V3(9.4, 3.6, 3), P.Planks)
	PartKit.block(parent, frame * CF(0, 3.8, -1.7), V3(10, 0.4, 3.6), P.PlanksDark)
	for index = -2, 2 do
		PartKit.block(
			parent,
			frame * CF(index * 2.1, 9.3, 0) * A(rad(-16), 0, 0),
			V3(2.12, 0.22, 8.2),
			if index % 2 == 0 then cloth else PartKit.with(P.Plaster, { Collide = false })
		)
	end
	for index = 1, 5 do
		local style = ({ P.RoofClay, P.Straw, P.CanvasBlue, P.Gold, P.LeafAutumn })[index]
		PartKit.block(
			parent,
			frame * CF(-3.6 + index * 1.4, 4.4, -1.7 + rng:NextNumber(-0.7, 0.7)) * A(0, rng:NextNumber(0, 3), 0),
			V3(1.1, rng:NextNumber(0.6, 1.2), 1.1),
			PartKit.with(style, { Collide = false })
		)
	end
end

function Village.crate(parent, frame, size)
	PartKit.block(parent, frame * CF(0, size / 2, 0), V3(size, size, size), P.Planks)
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * size * 0.46, size / 2, 0), V3(size * 0.14, size * 1.03, size * 1.03), P.TimberDark)
	end
end

function Village.barrel(parent, position, scale)
	scale = scale or 1
	PartKit.cylinder(parent, CF(position + V3(0, 1.7 * scale, 0)), 1.25 * scale, 3.4 * scale, P.Planks)
	for _, y in { 0.7, 2.7 } do
		PartKit.cylinder(parent, CF(position + V3(0, y * scale, 0)), 1.32 * scale, 0.3 * scale, P.Rust)
	end
end

function Village.cart(parent, frame, broken)
	local tilt = if broken then A(0, 0, rad(14)) else CFrame.identity
	local body = frame * tilt
	PartKit.block(parent, body * CF(0, 3, 0), V3(5, 0.5, 9), P.Planks)
	for _, side in { -1, 1 } do
		PartKit.block(parent, body * CF(side * 2.4, 4, 0), V3(0.4, 1.8, 9), P.PlanksDark)
		PartKit.cylinder(parent, body * CF(side * 3, 2.2, 1.6) * A(0, 0, rad(90)), 2.2, 0.5, P.TimberDark)
		PartKit.cylinder(parent, body * CF(side * 3.1, 2.2, 1.6) * A(0, 0, rad(90)), 0.6, 0.8, P.Iron)
		PartKit.block(parent, body * CF(side * 1.4, 2.6, -7) * A(rad(-10), 0, 0), V3(0.4, 0.4, 6), P.Timber)
	end
	PartKit.block(parent, body * CF(0, 4.2, 1.4), V3(4.2, 2, 5), P.Straw)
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
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		PartKit.block(parent, CF(position + V3(math.cos(angle) * 3.6, 1.5, math.sin(angle) * 3.6)) * A(0, -angle, 0), V3(1.3, 3.4, 2.5), P.Foundation)
	end
	PartKit.cylinder(parent, CF(position + V3(0, 0.6, 0)), 3.2, 0.4, P.Water)
	for _, side in { -1, 1 } do
		PartKit.block(parent, CF(position + V3(side * 3.4, 5, 0)), V3(0.6, 9, 0.6), P.Timber)
		PartKit.block(parent, CF(position + V3(0, 10.2, side * 1.7)) * A(side * rad(36), 0, 0), V3(9, 0.4, 4.6), P.RoofSlate)
	end
	PartKit.cylinder(parent, CF(position + V3(0, 8, 0)) * A(0, 0, rad(90)), 0.35, 7, P.TimberDark)
	PartKit.cylinder(parent, CF(position + V3(0, 6, 0)), 0.08, 4, P.Rope)
end

-- Iron lamp post with a hanging lantern.
function Village.lamp(parent, frame, color, height)
	color = color or Color3.fromRGB(255, 178, 104)
	height = height or 11
	PartKit.block(parent, frame * CF(0, 0.5, 0), V3(1.6, 1, 1.6), P.KeepDark)
	PartKit.cylinder(parent, frame * CF(0, height / 2, 0), 0.24, height, P.Iron)
	PartKit.block(parent, frame * CF(0, height, -1.2), V3(0.3, 0.3, 2.8), P.Iron)
	PartKit.block(parent, frame * CF(0, height - 0.8, -0.8) * A(rad(40), 0, 0), V3(0.24, 0.24, 2), P.Iron)
	local glass = PartKit.block(parent, frame * CF(0, height - 1.7, -2.4), V3(0.95, 1.4, 0.95), PartKit.with(P.WindowWarm, { Color = color }))
	PartKit.block(parent, frame * CF(0, height - 0.85, -2.4), V3(1.5, 0.3, 1.5), PartKit.with(P.Iron, { Collide = false }))
	PartKit.block(parent, frame * CF(0, height - 2.5, -2.4), V3(1.3, 0.25, 1.3), PartKit.with(P.Iron, { Collide = false }))
	local light = PartKit.light(glass, color, 1.7, 28, false)
	light:AddTag("FlickerLight")
	return glass
end

local EPITAPHS = 0
function Village.gravestone(parent, frame, rng)
	EPITAPHS += 1
	local height = rng:NextNumber(3, 5)
	local tilt = A(rng:NextNumber(-0.12, 0.12), rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.14, 0.14))
	local style = PartKit.vary(P.KeepTrim, rng, 0.14)
	local base = frame * tilt
	local kind = rng:NextInteger(1, 3)
	if kind == 1 then
		PartKit.block(parent, base * CF(0, height / 2, 0), V3(2.6, height, 0.8), style)
		PartKit.cylinder(parent, base * CF(0, height, 0) * A(rad(90), 0, 0), 1.3, 0.8, style)
	elseif kind == 2 then
		PartKit.block(parent, base * CF(0, height * 0.6, 0), V3(0.8, height * 1.2, 0.8), style)
		PartKit.block(parent, base * CF(0, height * 0.86, 0), V3(2.8, 0.8, 0.8), style)
	else
		PartKit.block(parent, base * CF(0, height / 2, 0), V3(2.2, height, 1), style)
		PartKit.cone(parent, base * CF(0, height, 0), 1.6, 1.8, 4, style)
	end
	PartKit.block(parent, frame * CF(0, 0.2, 2.6), V3(2.8, 0.7, 5), P.Foundation)
end

-- Notice board
function Village.board(parent, frame)
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * 3.6, 4, 0), V3(0.6, 8, 0.6), P.Timber)
		PartKit.block(parent, frame * CF(0, 8.6, side * 0.9) * A(side * rad(32), 0, 0), V3(9, 0.3, 2.4), P.RoofSlate)
	end
	PartKit.block(parent, frame * CF(0, 5, 0), V3(6.8, 4.6, 0.4), P.Planks)
	for index = 1, 6 do
		PartKit.block(
			parent,
			frame * CF(-2.6 + (index - 1) % 3 * 2.3, 6 - (index - 1) // 3 * 2, -0.26) * A(0, 0, (index % 3 - 1) * 0.08),
			V3(1.5, 1.6, 0.06),
			PartKit.with(P.Plaster, { Collide = false, Shadow = false })
		)
	end
end

function Village.windmill(parent, frame)
	PartKit.cylinder(parent, frame * CF(0, 2, 0), 10, 8, P.Foundation)
	for index = 0, 3 do
		PartKit.cylinder(parent, frame * CF(0, 9 + index * 7, 0), 8.6 - index * 0.9, 7.2, if index % 2 == 0 then P.PlasterCold else P.Plaster)
		PartKit.cylinder(parent, frame * CF(0, 5.6 + index * 7, 0), 9 - index * 0.9, 0.7, P.Timber)
	end
	PartKit.cone(parent, frame * CF(0, 33.6, 0), 7.6, 10, 8, P.RoofSlate)
	local hub = frame * CF(0, 31, -8)
	PartKit.cylinder(parent, hub * A(rad(90), 0, 0), 0.9, 4, P.TimberDark)
	for index = 0, 3 do
		local sail = hub * CF(0, 0, -1.8) * A(0, 0, rad(18 + index * 90))
		PartKit.block(parent, sail * CF(0, 9.4, 0), V3(0.6, 18, 0.5), P.Timber)
		if index ~= 2 then
			for row = 0, 4 do
				PartKit.block(parent, sail * CF(1.7, 4.5 + row * 3, 0), V3(3.2, 0.3, 0.3), PartKit.with(P.TimberDark, { Collide = false }))
			end
			PartKit.block(parent, sail * CF(1.8, 11, 0.1), V3(2.8, if index == 1 then 7 else 12, 0.1), PartKit.with(P.Plaster, { Collide = false }))
		end
	end
end

return Village
