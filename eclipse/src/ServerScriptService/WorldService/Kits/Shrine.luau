--!nonstrict
--[[
	Shrine kit: torii, stone lanterns, pagodas and halls with upswept eaves. Used by the
	Shrine of First Light and the Celestial Forest. Frames face -Z.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Shrine = {}

function Shrine.torii(parent, frame, width, height, options)
	options = options or {}
	local red = options.Style or P.Vermilion
	local dark = options.Dark or P.ShrineBlack
	local radius = width * 0.055
	for _, side in { -1, 1 } do
		local foot = frame * CF(side * width * 0.42, 0, 0)
		PartKit.cylinder(parent, foot * CF(0, height * 0.43, 0) * A(0, 0, side * rad(2.4)), radius, height * 0.9, red)
		PartKit.cylinder(parent, foot * CF(0, height * 0.05, 0), radius * 1.3, height * 0.12, dark)
		PartKit.block(parent, foot * CF(0, -0.6, 0), V3(radius * 3.4, 2, radius * 3.4), P.ShrineStone)
	end
	-- Kasagi: five segments sweeping upward toward the tips
	local segments = 7
	local span = width * 1.24
	for index = 1, segments do
		local t = (index - 0.5) / segments * 2 - 1
		local lift = t * t * height * 0.075
		local slope = 2 * t * height * 0.075 / (span / 2)
		local piece = frame * CF(t * span / 2, height * 0.93 + lift, 0) * A(0, 0, math.atan(slope))
		PartKit.block(parent, piece * CF(0, 0.05 * height, 0), V3(span / segments * 1.06, height * 0.055, radius * 4.2), dark)
		PartKit.block(parent, piece, V3(span / segments * 1.05, height * 0.06, radius * 3), red)
	end
	PartKit.block(parent, frame * CF(0, height * 0.73, 0), V3(width * 1.06, height * 0.055, radius * 1.7), red)
	PartKit.block(parent, frame * CF(0, height * 0.82, 0), V3(width * 0.09, height * 0.12, radius * 1.2), dark)
	PartKit.block(parent, frame * CF(0, height * 0.825, -radius * 0.7), V3(width * 0.065, height * 0.09, 0.15), PartKit.with(P.Gold, { Collide = false }))
	if options.Rope ~= false then
		-- Shimenawa: a sagging straw rope with paper streamers
		local previous
		for index = 0, 6 do
			local t = index / 6
			local x = -width * 0.4 + t * width * 0.8
			local point = (frame * CF(x, height * 0.7 - math.sin(t * math.pi) * height * 0.06, -radius * 1.2)).Position
			if previous then
				PartKit.rod(parent, previous, point, 0.32 + math.sin(t * math.pi) * 0.3, P.Rope)
			end
			if index % 2 == 1 then
				PartKit.block(parent, CF(point + V3(0, -1.5, 0)) * (frame - frame.Position), V3(0.8, 2.2, 0.08), PartKit.with(P.ShrineWall, { Collide = false }))
			end
			previous = point
		end
	end
end

function Shrine.stoneLantern(parent, frame, scale, lit, color)
	scale = scale or 1
	color = color or Color3.fromRGB(255, 190, 120)
	local function b(y, sx, sy, style)
		return PartKit.block(parent, frame * CF(0, y * scale, 0), V3(sx, sy, sx) * scale, style)
	end
	b(0.3, 2.8, 0.8, P.ShrineStone)
	b(1, 2, 0.6, P.ShrineMoss)
	PartKit.cylinder(parent, frame * CF(0, 2.8 * scale, 0), 0.55 * scale, 3 * scale, P.ShrineStone)
	b(4.5, 2.4, 0.5, P.ShrineStone)
	local fire = b(5.4, 1.25, 1.2, PartKit.with(P.Paper, { Color = if lit == false then Color3.fromRGB(50, 48, 60) else color }))
	fire.Name = "LanternFire"
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			PartKit.block(parent, frame * CF(x * 0.72 * scale, 5.4 * scale, z * 0.72 * scale), V3(0.3, 1.4, 0.3) * scale, P.ShrineStone)
		end
	end
	b(6.2, 3.1, 0.35, P.ShrineMoss)
	PartKit.cone(parent, frame * CF(0, 6.3 * scale, 0), 2 * scale, 1.3 * scale, 4, P.ShrineStone)
	PartKit.ball(parent, (frame * CF(0, 7.7 * scale, 0)).Position, 0.34 * scale, P.ShrineStone)
	if lit ~= false then
		PartKit.light(fire, color, 1.5, 20 * scale, false)
	end
	return fire
end

-- Curved hip roof: a square pyramid whose edges sweep out into raised eaves.
function Shrine.roof(parent, frame, width, depth, height, options)
	options = options or {}
	local style = options.Style or P.ShrineRoof
	local trim = options.Trim or P.ShrineBlack
	local overhang = options.Overhang or 4
	local lift = options.Lift or 1.6
	local ridge = options.Ridge or math.max(0, (width - depth)) + 2
	local w, d = width / 2 + overhang, depth / 2 + overhang
	local iw, id = width / 2 * 0.82, depth / 2 * 0.72
	local function p(x, y, z)
		return frame:PointToWorldSpace(V3(x, y, z))
	end
	local low, mid = 0, height * 0.36
	-- Lower skirt (shallow) with lifted corners, upper roof (steep)
	for _, side in { -1, 1 } do
		local a, b = p(-w, low + lift, side * d), p(w, low + lift, side * d)
		local m = p(0, low, side * d)
		local c, e = p(iw, mid, side * id), p(-iw, mid, side * id)
		PartKit.triangle(parent, a, m, e, 0.7, style)
		PartKit.triangle(parent, m, c, e, 0.7, style)
		PartKit.triangle(parent, m, b, c, 0.7, style)
		PartKit.bar(parent, a, m, 0.9, 0.6, trim)
		PartKit.bar(parent, m, b, 0.9, 0.6, trim)
		local a2, b2 = p(side * w, low + lift, -d), p(side * w, low + lift, d)
		local m2 = p(side * w, low, 0)
		local c2, e2 = p(side * iw, mid, id), p(side * iw, mid, -id)
		PartKit.triangle(parent, a2, m2, e2, 0.7, style)
		PartKit.triangle(parent, m2, c2, e2, 0.7, style)
		PartKit.triangle(parent, m2, b2, c2, 0.7, style)
		PartKit.bar(parent, a2, m2, 0.9, 0.6, trim)
		PartKit.bar(parent, m2, b2, 0.9, 0.6, trim)
	end
	local r1, r2 = p(-ridge / 2, height, 0), p(ridge / 2, height, 0)
	if options.Point then
		r1, r2 = p(0, height, 0), p(0, height, 0)
	end
	for _, side in { -1, 1 } do
		local c, e = p(iw, mid, side * id), p(-iw, mid, side * id)
		if options.Point then
			PartKit.triangle(parent, c, e, r1, 0.7, style)
		else
			PartKit.triangle(parent, e, c, r2, 0.7, style)
			PartKit.triangle(parent, e, r2, r1, 0.7, style)
		end
		local peak = if side > 0 then r2 else r1
		PartKit.triangle(parent, p(side * iw, mid, -id), p(side * iw, mid, id), peak, 0.7, style)
		PartKit.bar(parent, p(side * w, low + lift, -d), p(side * iw, mid, -id), 0.8, 0.8, trim)
		PartKit.bar(parent, p(side * w, low + lift, d), p(side * iw, mid, id), 0.8, 0.8, trim)
		PartKit.bar(parent, p(side * iw, mid, -id), peak, 0.8, 0.8, trim)
		PartKit.bar(parent, p(side * iw, mid, id), peak, 0.8, 0.8, trim)
	end
	if not options.Point then
		PartKit.bar(parent, p(-ridge / 2 - 1.4, height + 0.6, 0), p(ridge / 2 + 1.4, height + 0.6, 0), 1.3, 1.5, trim)
		for _, side in { -1, 1 } do
			PartKit.block(parent, frame * CF(side * (ridge / 2 + 1.4), height + 1.8, 0) * A(0, 0, side * -0.35), V3(0.7, 2.6, 0.8), PartKit.with(P.Gold, { Collide = false }))
		end
	end
end

-- Raised shrine hall open to the front.
function Shrine.hall(parent, frame, width, depth, height, options)
	options = options or {}
	local red = options.Style or P.Vermilion
	local floorY = options.Floor or 3
	PartKit.block(parent, frame * CF(0, floorY / 2 - 0.5, 0), V3(width + 7, floorY + 1, depth + 7), P.ShrineStone)
	PartKit.block(parent, frame * CF(0, floorY + 0.3, 0), V3(width + 3, 0.6, depth + 3), P.Planks)
	for index = 1, 3 do
		PartKit.block(parent, frame * CF(0, floorY * (index - 0.5) / 3, -depth / 2 - 5.2 + index * 1.1), V3(width * 0.44, floorY / 3, 1.3), P.ShrineStone)
	end
	for _, x in { -1, -0.33, 0.33, 1 } do
		for _, z in { -1, 1 } do
			PartKit.cylinder(parent, frame * CF(x * width / 2, floorY + height / 2, z * depth / 2), 0.62, height, red)
			PartKit.block(parent, frame * CF(x * width / 2, floorY + height - 0.7, z * depth / 2), V3(2, 0.7, 2), P.ShrineBlack)
		end
	end
	PartKit.block(parent, frame * CF(0, floorY + height / 2, depth / 2 - 0.3), V3(width, height, 0.5), P.ShrineWall)
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * (width / 2 - 0.2), floorY + height / 2, depth * 0.18), V3(0.5, height, depth * 0.64), P.ShrineWall)
		PartKit.block(parent, frame * CF(side * width / 2, floorY + height * 0.78, 0), V3(0.7, 0.8, depth), red)
	end
	PartKit.block(parent, frame * CF(0, floorY + height - 1.4, -depth / 2), V3(width, 0.9, 0.7), red)
	PartKit.block(parent, frame * CF(0, floorY + height - 1.4, depth / 2), V3(width, 0.9, 0.7), red)
	Shrine.roof(parent, frame * CF(0, floorY + height, 0), width, depth, options.RoofHeight or width * 0.5, options)
	for _, side in { -1, 1 } do
		Shrine.paperLantern(parent, (frame * CF(side * width * 0.33, floorY + height - 3.4, -depth / 2 - 1.2)).Position, 1, options.LanternColor, nil, 2.2)
	end
end

-- Paper lantern; `position` is its middle, `cord` the length of string above it.
function Shrine.paperLantern(parent, position, scale, color, light, cord)
	color = color or Color3.fromRGB(255, 170, 96)
	scale = scale or 1
	local top = 1.17 * scale
	cord = cord or 0.5 * scale
	local hook = position + V3(0, top + cord, 0)
	local lantern = PartKit.hanging(parent, "PaperLantern", CF(hook), { Reach = top + cord, Loose = 26, Voice = "HangPaper" })
	local body = PartKit.cylinder(lantern, CF(position), 0.85 * scale, 2 * scale, PartKit.with(P.Paper, { Color = color, Collide = false, Shadow = false }))
	for _, side in { -1, 1 } do
		PartKit.cylinder(lantern, CF(position + V3(0, side * 1.05 * scale, 0)), 0.6 * scale, 0.25 * scale, PartKit.with(P.ShrineBlack, { Collide = false }))
	end
	PartKit.rod(lantern, hook, position + V3(0, top, 0), 0.05, PartKit.with(P.Rope, { Collide = false, Shadow = false }))
	if light ~= false then
		PartKit.light(body, color, 1.4, 18 * scale, false)
	end
	return body
end

-- Lantern garland between two points.
function Shrine.garland(parent, a, b, count, sag, color)
	local previous = a
	for index = 1, count * 2 do
		local t = index / (count * 2)
		local point = a:Lerp(b, t) - V3(0, math.sin(t * math.pi) * sag, 0)
		PartKit.rod(parent, previous, point, 0.07, P.Rope)
		if index % 2 == 1 then
			Shrine.paperLantern(parent, point - V3(0, 1.3, 0), 0.62, color, index % 4 == 1, 0.57)
		end
		previous = point
	end
end

function Shrine.pagoda(parent, frame, width, levels, options)
	options = options or {}
	local red = options.Style or P.Vermilion
	local y = 3
	PartKit.block(parent, frame * CF(0, 1, 0), V3(width + 9, 5, width + 9), P.ShrineStone)
	for level = 1, levels do
		local w = width * (1 - (level - 1) * 0.15)
		local h = (options.Storey or 9) * (1 - (level - 1) * 0.08)
		PartKit.block(parent, frame * CF(0, y + h / 2, 0), V3(w * 0.84, h, w * 0.84), P.ShrineWall)
		for side = 0, 3 do
			local face = frame * A(0, side * rad(90), 0)
			for _, x in { -0.5, -0.17, 0.17, 0.5 } do
				PartKit.cylinder(parent, face * CF(x * w * 0.92, y + h / 2, -w * 0.46), 0.5, h, red)
			end
			PartKit.block(parent, face * CF(0, y + h * 0.46, -w * 0.43), V3(w * 0.22, h * 0.6, 0.3), if options.Lit then P.WindowWarm else P.ShrineBlack)
			PartKit.block(parent, face * CF(0, y + 1.1, -w * 0.52), V3(w * 1.06, 0.4, 0.4), red)
		end
		Shrine.roof(parent, frame * CF(0, y + h, 0), w, w, if level == levels then w * 0.6 else w * 0.32, {
			Overhang = w * 0.24,
			Lift = 1.3,
			Point = level == levels,
			Ridge = 0,
			Style = options.Roof,
		})
		y += h + w * 0.11
	end
	local top = y + width * (1 - (levels - 1) * 0.15) * 0.42
	PartKit.cylinder(parent, frame * CF(0, top + 4, 0), 0.35, 12, P.Gold)
	for index = 1, 5 do
		PartKit.cylinder(parent, frame * CF(0, top + 1 + index * 1.5, 0), 1.5 - index * 0.18, 0.35, P.Gold)
	end
	return top + 10
end

-- Arched footbridge from a to b.
function Shrine.bridge(parent, a, b, width, arch, options)
	options = options or {}
	local red = options.Style or P.Vermilion
	local segments = math.max(6, math.floor((b - a).Magnitude / 4))
	local side = (b - a).Unit:Cross(Vector3.yAxis).Unit
	local function at(t)
		return a:Lerp(b, t) + V3(0, math.sin(t * math.pi) * arch, 0)
	end
	for index = 1, segments do
		local p, q = at((index - 1) / segments), at(index / segments)
		PartKit.bar(parent, p, q + (q - p).Unit * 0.2, width, 0.7, P.Planks)
		for _, s in { -1, 1 } do
			local offset = side * s * (width / 2)
			PartKit.bar(parent, p + offset + V3(0, 3.6, 0), q + offset + V3(0, 3.6, 0), 0.5, 0.5, red)
			PartKit.bar(parent, p + offset + V3(0, 1.8, 0), q + offset + V3(0, 1.8, 0), 0.3, 0.3, red)
			if index % 2 == 1 then
				PartKit.block(parent, CF(p + offset + V3(0, 2, 0)), V3(0.7, 4.6, 0.7), red)
				PartKit.ball(parent, p + offset + V3(0, 4.6, 0), 0.45, P.Gold)
			end
		end
	end
	for _, t in { 0.25, 0.75 } do
		local p = at(t)
		for _, s in { -1, 1 } do
			PartKit.cylinder(parent, CF(p + side * s * width * 0.36 - V3(0, 9, 0)), 0.8, 18, red)
		end
	end
end

function Shrine.steps(parent, frame, width, rise, run, steps)
	for index = 1, steps do
		local h = rise * index / steps
		local depth = run * (1 - (index - 1) / steps)
		PartKit.block(parent, frame * CF(0, h - rise / steps / 2, -run + depth / 2), V3(width, rise / steps + 0.05, depth), if index % 3 == 0 then P.ShrineMoss else P.ShrineStone)
	end
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * (width / 2 + 0.8), rise / 2, -run / 2) * A(math.atan2(rise, run), 0, 0), V3(1.6, 1.6, math.sqrt(run * run + rise * rise)), P.ShrineStone)
	end
end

-- Altar: a carved block under a cloth, and on its back edge a broken ring of stone in which
-- the black sun hangs as it did on the last day. Returns the sun's ring, the only light.
function Shrine.altar(parent, frame, color)
	local B = PartKit.carver(parent, frame, 1, P.ShrineStone)
	local pale, deep = PartKit.with(PartKit.shade(P.ShrineStone, 1.16), { Collide = false }), PartKit.shade(P.ShrineStone, 0.74)
	local gold, cloth, dark = PartKit.with(P.Gold, { Collide = false }), P.BannerIndigo, PartKit.with(P.DarkVoid, { Collide = false })
	B.block({ 0, 0.5, 0 }, { 8, 1, 5 }, P.ShrineStone)
	B.block({ 0, 2, 0 }, { 6, 2.4, 3.4 }, deep)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			B.block({ x * 2.9, 2.05, z * 1.6 }, { 0.8, 2.3, 0.8 })
		end
		-- The table top turns up at both ends
		B.block({ x * 3.84, 3.66, 0 }, { 0.5, 0.9, 4.5 }, pale, { 0, 0, x * -24 })
		B.block({ x * 1.66, 2, -1.72 }, { 1.3, 1.5, 0.14 }, PartKit.with(PartKit.shade(deep, 0.8), { Collide = false }))
	end
	B.block({ 0, 3.4, 0 }, { 7.5, 0.5, 4.6 }, P.ShrineStone)
	-- Runner with the sign of the dark sun
	B.block({ 0, 3.68, 0 }, { 2.1, 0.08, 4.72 }, cloth)
	B.block({ 0, 2.8, -2.36 }, { 2.1, 1.7, 0.1 }, cloth)
	B.sheet({ -1.05, 1.95, -2.36 }, { 1.05, 1.95, -2.36 }, { 0, 1.2, -2.36 }, 0.1, cloth)
	B.block({ 0, 3.5, -2.4 }, { 2.14, 0.12, 0.08 }, gold)
	B.eclipse({ 0, 2.66, -2.42 }, 0.66, gold, dark)
	-- Stone ring on two footing stones; part of its right side is gone
	B.block({ -0.9, 3.96, 1.4 }, { 1.7, 0.8, 1.3 }, nil, { 0, 6, 0 })
	B.block({ 0.9, 3.9, 1.4 }, { 1.6, 0.66, 1.24 }, pale, { 0, -5, 0 })
	for index = 0, 17 do
		if index < 9 or index > 12 then
			-- Counted from the top towards -X, each stone a little into the next
			local turn = frame * CF(0, 5.8, 1.4) * A(0, 0, rad(-60 + index * 20))
			PartKit.block(parent, turn * CF(0, 2.16, 0), V3(0.94, 0.56, if index % 2 == 0 then 0.8 else 0.74), PartKit.shade(pale, 0.86 + (index * 5 % 4) * 0.07))
		end
	end
	local open = frame * CF(0, 5.8, 1.4)
	PartKit.wedge(parent, open * A(0, 0, rad(-77)) * CF(0, 2.16, 0) * A(0, rad(90), 0), V3(0.72, 0.54, 0.5), PartKit.shade(pale, 0.9))
	B.block({ 2.9, 3.94, 1.3 }, { 0.9, 0.56, 0.7 }, PartKit.shade(pale, 0.94), { 0, 32, 8 })
	B.wedge({ 3.5, 1.24, 2.1 }, { 0.8, 0.56, 0.7 }, PartKit.shade(pale, 0.84), { 0, 130, 0 })
	-- Moss where rain collects
	local moss = PartKit.with(P.RockMoss, { Collide = false, Shadow = false })
	for index, spot in { { -1.5, 7.42, 1.4, 1.1, 0.26, 0.9, 34 }, { -3.3, 3.74, 1.5, 1.5, 0.24, 1.1, 0 }, { 3, 1.04, -1.9, 1.7, 0.3, 1, 0 }, { -3.2, 1.04, -2, 1.3, 0.28, 0.9, 0 }, { -1.3, 1.02, 2.1, 1.5, 0.26, 0.8, 0 } } do
		B.egg({ spot[1], spot[2], spot[3] }, { spot[4], spot[5], spot[6] }, PartKit.shade(moss, 0.86 + index * 0.06), { 0, index * 50, spot[7] })
	end
	local orb = B.eclipse({ 0, 5.8, 0.9 }, 1, PartKit.with(P.WindowMoon, { Color = color }), dark, nil, 8)
	-- Low bowl for what people can spare
	B.drum({ 0, 3.82, -0.9 }, 0.3, 0.24, gold)
	B.drum({ 0, 4, -0.9 }, 0.62, 0.2, gold)
	B.drum({ 0, 4.02, -0.9 }, 0.5, 0.2, dark)
	-- Candles burnt down to different heights, a bowl of rice
	for _, candle in { { -2.3, -0.8, 1.1 }, { -2.8, 0.1, 0.7 }, { -2.1, 0.5, 0.4 }, { 2.7, 0.7, 0.9 } } do
		B.drum({ candle[1], 3.66 + candle[3] / 2, candle[2] }, 0.16, candle[3], PartKit.with(P.ShrineWall, { Collide = false, Shadow = false }))
		B.egg({ candle[1], 3.86 + candle[3], candle[2] }, { 0.16, 0.36, 0.16 }, P.WindowWarm)
	end
	B.drum({ 2.3, 3.84, -0.5 }, 0.56, 0.36, PartKit.with(P.VermilionDark, { Collide = false }))
	B.egg({ 2.3, 4.02, -0.5 }, { 0.9, 0.5, 0.9 }, PartKit.with(P.ShrineWall, { Collide = false }))
	Particles.world(orb, "Halo", { Color = Particles.colors(color) })
	Particles.world(orb, "Sparkle", { Color = Particles.colors(color) })
	PartKit.light(orb, color, 2.2, 30, false)
	return orb
end

return Shrine
