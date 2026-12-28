--!nonstrict
--[[
	Gothic kit: curtain walls, towers, halls and ornament for the Fallen Kingdom.
	Frames sit at ground level with their front facing -Z (the CFrame's LookVector).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Particles = require(ReplicatedStorage.Modules.Particles)
local P = require(script.Parent.Palette)

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad

local Gothic = {}

-- Pointed window. The frame's -Z faces outward.
function Gothic.lancet(parent, frame, width, height, glass, trim)
	trim = trim or P.KeepTrim
	local jamb = width * 0.2
	local shaft = height - width * 0.8
	PartKit.block(parent, frame * CF(0, shaft / 2, -0.1), V3(width, shaft, 0.7), glass)
	-- Pointed head: two rotated slabs meeting at the apex
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * (width / 2 + jamb / 2), shaft / 2, -0.35), V3(jamb, shaft + 0.4, 1.3), trim)
		PartKit.block(
			parent,
			frame * CF(side * width * 0.32, shaft + width * 0.42, -0.35) * A(0, 0, side * rad(36)),
			V3(jamb, width * 1.12, 1.3),
			trim
		)
		PartKit.wedge(
			parent,
			frame * CF(side * width * 0.25, shaft + width * 0.36, -0.1) * A(0, -side * rad(90), 0),
			V3(0.6, width * 0.72, width * 0.5),
			glass
		)
	end
	PartKit.block(parent, frame * CF(0, -0.35, -0.7), V3(width + jamb * 3, 0.7, 1.9), trim)
	if width > 3 then
		PartKit.block(parent, frame * CF(0, shaft / 2, -0.4), V3(width * 0.1, shaft, 1), trim)
	end
end

-- Pointed archway with voussoirs; the opening is left free. `depth` runs along Z.
function Gothic.arch(parent, frame, width, height, depth, style, trim)
	style = style or P.KeepStone
	trim = trim or P.KeepTrim
	local spring = height - width * 0.72
	local pier = math.max(2, width * 0.16)
	for _, side in { -1, 1 } do
		PartKit.block(parent, frame * CF(side * (width / 2 + pier / 2), spring / 2, 0), V3(pier, spring, depth), style)
		PartKit.block(parent, frame * CF(side * (width / 2 + pier / 2), spring, 0), V3(pier + 1, 1.2, depth + 1), trim)
		PartKit.block(parent, frame * CF(side * (width / 2 + pier / 2), 1, 0), V3(pier + 1.2, 2, depth + 1.2), P.KeepDark)
		-- Arc centred on the opposite springing point: the classic equilateral arch
		local radius = width
		local segments = 5
		for index = 1, segments do
			local angle = (index - 0.5) / segments * rad(60)
			local x = side * (-width / 2 + math.cos(angle) * (radius + pier / 2))
			local y = spring + math.sin(angle) * (radius + pier / 2) * 0.83
			PartKit.block(
				parent,
				frame * CF(x, y, 0) * A(0, 0, side * (angle * 0.95)),
				V3(pier, radius * rad(60) / segments * 1.12, depth),
				if index % 2 == 0 then style else trim
			)
		end
	end
	PartKit.block(parent, frame * CF(0, height + pier * 0.62, 0) * A(0, 0, rad(45)), V3(pier, pier, depth + 0.8), trim)
end

-- Curtain wall from a to b (ground points). Outer side is to the right of a -> b.
function Gothic.wall(parent, a, b, height, thickness, options)
	options = options or {}
	local style = options.Style or P.KeepStone
	local delta = V3(b.X - a.X, 0, b.Z - a.Z)
	local length = delta.Magnitude
	local frame = CFrame.lookAt((a + b) / 2, (a + b) / 2 + delta) * A(0, rad(90), 0) -- X runs along the wall
	local outward = if options.Flip then -1 else 1
	PartKit.block(parent, frame * CF(0, height / 2 - 4, 0), V3(length, height + 8, thickness), style)
	PartKit.block(parent, frame * CF(0, 0.5, 0), V3(length, 9, thickness + 3), P.KeepDark)
	PartKit.block(parent, frame * CF(0, height - 0.6, 0), V3(length, 1.6, thickness + 3.4), P.KeepTrim)
	-- Parapet
	PartKit.block(parent, frame * CF(0, height + 1.1, outward * (thickness / 2 + 1)), V3(length, 2, 1.4), style)
	if options.Crenels ~= false then
		local count = math.floor(length / 7)
		for index = 1, count do
			local x = -length / 2 + (index - 0.5) * length / count
			PartKit.block(parent, frame * CF(x, height + 3.5, outward * (thickness / 2 + 1)), V3(3.6, 3, 1.4), style)
		end
	end
	local spacing = options.Spacing or 26
	local bays = math.max(1, math.floor(length / spacing))
	for index = 0, bays do
		local x = -length / 2 + index * length / bays
		if index > 0 and index < bays then
			local z = outward * (thickness / 2 + 1.6)
			PartKit.block(parent, frame * CF(x, height * 0.36, z), V3(4, height * 0.72, 4), style)
			PartKit.wedge(
				parent,
				frame * CF(x, height * 0.72 + 2, z) * (if outward > 0 then A(0, rad(180), 0) else CFrame.identity),
				V3(4, 4, 4),
				P.KeepTrim
			)
		end
		if index < bays and options.Windows ~= false then
			local middle = x + length / bays / 2
			Gothic.lancet(
				parent,
				frame * CF(middle, height * 0.42, outward * (thickness / 2)) * (if outward > 0 then A(0, rad(180), 0) else CFrame.identity),
				1.5,
				7,
				options.Glass or P.DarkVoid
			)
		end
	end
	return frame
end

function Gothic.finial(parent, position, height, style)
	style = style or P.Gold
	PartKit.cylinder(parent, CF(position + V3(0, height / 2, 0)), 0.22, height, PartKit.with(style, { Collide = false }))
	PartKit.ball(parent, position + V3(0, height * 0.35, 0), 0.7, PartKit.with(style, { Collide = false }))
	PartKit.block(parent, CF(position + V3(0, height * 0.8, 0)), V3(2.2, 0.3, 0.3), PartKit.with(style, { Collide = false }))
end

function Gothic.spireRoof(parent, position, radius, height, options)
	options = options or {}
	PartKit.cone(parent, CF(position), radius, height, options.Sides or 8, options.Roof or P.KeepRoof, options.Flare)
	Gothic.finial(parent, position + V3(0, height - 1, 0), math.max(5, height * 0.16), options.Finial)
end

-- Round tower. `base` is the ground centre.
function Gothic.tower(parent, base, radius, height, options)
	options = options or {}
	local style = options.Style or P.KeepStone
	PartKit.cylinder(parent, CF(base + V3(0, 0, 0)), radius + 2, 14, P.KeepDark)
	PartKit.cylinder(parent, CF(base + V3(0, height / 2 - 4, 0)), radius, height + 8, style)
	for _, fraction in options.Bands or { 0.34, 0.68 } do
		PartKit.cylinder(parent, CF(base + V3(0, height * fraction, 0)), radius + 0.7, 1.6, P.KeepTrim)
	end
	-- Corbelled head
	PartKit.cylinder(parent, CF(base + V3(0, height - 1.4, 0)), radius + 1.3, 1.6, P.KeepTrim)
	PartKit.cylinder(parent, CF(base + V3(0, height + 0.4, 0)), radius + 2.6, 2.2, P.KeepTrim)
	if options.Ruined then
		local rng = Random.new(math.floor(base.X * 7 + base.Z * 3))
		for index = 1, 7 do
			local angle = index / 7 * math.pi * 2
			local h = rng:NextNumber(2, 13) * (0.5 + 0.5 * math.sin(angle + rng:NextNumber()))
			if h > 2 then
				PartKit.block(
					parent,
					CF(base + V3(math.cos(angle) * radius, height + h / 2, math.sin(angle) * radius)) * A(0, -angle, rng:NextNumber(-0.06, 0.06)),
					V3(2.2, h, radius * 0.82),
					style
				)
			end
		end
	else
		local merlons = math.max(8, math.floor(radius * 0.9))
		for index = 1, merlons do
			local angle = index / merlons * math.pi * 2
			PartKit.block(
				parent,
				CF(base + V3(math.cos(angle) * (radius + 1.9), height + 3, math.sin(angle) * (radius + 1.9))) * A(0, -angle, 0),
				V3(1.4, 3.4, math.min(4, radius * 0.42)),
				style
			)
		end
		local roofHeight = options.RoofHeight or radius * 2.9
		if options.Lantern then
			-- Narrow upper stage under the roof
			local stage = options.Lantern
			PartKit.cylinder(parent, CF(base + V3(0, height + stage / 2, 0)), radius * 0.74, stage, style)
			for index = 1, 6 do
				local angle = index / 6 * math.pi * 2
				Gothic.lancet(
					parent,
					CF(base + V3(0, height + 1, 0)) * A(0, angle, 0) * CF(0, stage * 0.18, -radius * 0.74),
					radius * 0.26,
					stage * 0.62,
					options.Glass or P.WindowMoon
				)
			end
			PartKit.cylinder(parent, CF(base + V3(0, height + stage, 0)), radius * 0.74 + 1.4, 1.6, P.KeepTrim)
			Gothic.spireRoof(parent, base + V3(0, height + stage + 0.6, 0), radius * 0.74 + 2, roofHeight, options)
		else
			PartKit.cylinder(parent, CF(base + V3(0, height + 3, 0)), radius * 0.86, 6, style)
			Gothic.spireRoof(parent, base + V3(0, height + 5.6, 0), radius + 0.8, roofHeight, options)
		end
	end
	for index = 1, options.Windows or 4 do
		local angle = (index + 0.5) / (options.Windows or 4) * math.pi * 2 + (options.Turn or 0)
		for _, fraction in options.WindowRows or { 0.46, 0.8 } do
			Gothic.lancet(
				parent,
				CF(base + V3(0, height * fraction - 4, 0)) * A(0, angle, 0) * CF(0, 0, -radius + 0.25),
				math.min(2.6, radius * 0.2),
				math.min(10, height * 0.12),
				if fraction > 0.7 or options.LitAll then options.Glass or P.WindowMoon else P.DarkVoid
			)
		end
	end
end

-- Square tower with corner pilasters, pinnacles and a pyramid spire.
function Gothic.squareTower(parent, base, width, height, options)
	options = options or {}
	local style = options.Style or P.KeepStone
	local half = width / 2
	PartKit.block(parent, CF(base + V3(0, 1, 0)), V3(width + 5, 12, width + 5), P.KeepDark)
	PartKit.block(parent, CF(base + V3(0, height / 2 - 3, 0)), V3(width, height + 6, width), style)
	for _, fraction in { 0.3, 0.58, 0.86 } do
		PartKit.block(parent, CF(base + V3(0, height * fraction, 0)), V3(width + 2, 1.5, width + 2), P.KeepTrim)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local corner = base + V3(x * half, 0, z * half)
			PartKit.block(parent, CF(corner + V3(0, height * 0.5, 0)), V3(4.2, height * 1.02, 4.2), P.KeepDark)
			PartKit.cone(parent, CF(corner + V3(0, height * 1.01, 0)), 3.1, options.Pinnacle or 13, 4, P.KeepRoofDark)
		end
	end
	PartKit.block(parent, CF(base + V3(0, height + 1, 0)), V3(width + 3, 2.4, width + 3), P.KeepTrim)
	PartKit.cone(parent, CF(base + V3(0, height + 2, 0)), half * 1.32, options.RoofHeight or width * 1.9, 4, options.Roof or P.KeepRoof)
	Gothic.finial(parent, base + V3(0, height + (options.RoofHeight or width * 1.9), 0), options.Finial or 9)
	for side = 0, 3 do
		local face = CF(base) * A(0, side * rad(90), 0)
		for _, fraction in options.WindowRows or { 0.36, 0.64 } do
			for _, x in options.WindowColumns or { -0.2, 0.2 } do
				Gothic.lancet(
					parent,
					face * CF(x * width, height * fraction, -half),
					width * 0.14,
					height * 0.15,
					if fraction > 0.6 then options.Glass or P.WindowMoon else P.DarkVoid
				)
			end
		end
	end
end

-- Pitched-roof hall. Length runs along Z, the gable front faces -Z.
function Gothic.hall(parent, frame, width, length, height, options)
	options = options or {}
	local style = options.Style or P.KeepStone
	local rise = options.Rise or width * 0.72
	PartKit.block(parent, frame * CF(0, 1, 0), V3(width + 4, 6, length + 4), P.KeepDark)
	if options.Hollow then
		for _, side in { -1, 1 } do
			PartKit.block(parent, frame * CF(side * (width / 2 - 1), height / 2, 0), V3(2, height, length), style)
		end
		PartKit.block(parent, frame * CF(0, height / 2, length / 2 - 1), V3(width, height, 2), style)
	else
		PartKit.block(parent, frame * CF(0, height / 2, 0), V3(width, height, length), style)
	end
	-- Gables
	for _, z in { -1, 1 } do
		if not (options.Hollow and z == -1) then
			for _, side in { -1, 1 } do
				PartKit.wedge(
					parent,
					frame * CF(side * width / 4, height + rise / 2, z * (length / 2 - 1)) * A(0, -side * rad(90), 0),
					V3(2, rise, width / 2),
					style
				)
			end
		end
	end
	if not options.Roofless then
		local slope = math.sqrt((width / 2 + 2) ^ 2 + (rise * (1 + 4 / width)) ^ 2)
		local pitch = math.atan2(rise, width / 2)
		for _, side in { -1, 1 } do
			PartKit.block(
				parent,
				frame * CF(side * (width / 4 + 0.9), height + rise / 2 - 0.4, 0) * A(0, 0, -side * pitch),
				V3(slope, 1.4, length + 4),
				options.Roof or P.KeepRoof
			)
		end
		PartKit.block(parent, frame * CF(0, height + rise + 0.7, 0), V3(1.4, 1.6, length + 5), P.KeepTrim)
	end
	-- Buttressed bays with windows
	local bays = math.max(2, math.floor(length / 15))
	for index = 0, bays do
		local z = -length / 2 + index * length / bays
		for _, side in { -1, 1 } do
			PartKit.block(parent, frame * CF(side * (width / 2 + 1.4), height * 0.42, z), V3(3.6, height * 0.84, 3), P.KeepDark)
			PartKit.wedge(
				parent,
				frame * CF(side * (width / 2 + 1.4), height * 0.84 + 1.8, z) * A(0, -side * rad(90), 0),
				V3(3, 3.6, 3.6),
				P.KeepTrim
			)
			if index < bays then
				Gothic.lancet(
					parent,
					frame * CF(side * width / 2, height * 0.28, z + length / bays / 2) * A(0, -side * rad(90), 0),
					math.min(4, length / bays * 0.32),
					height * 0.56,
					options.Glass or P.WindowMoon
				)
			end
		end
	end
	if options.Rose then
		Gothic.rose(parent, frame * CF(0, height * 0.86, -length / 2 - 0.2), width * 0.24, options.Glass or P.WindowMoon)
	end
end

-- Circular tracery window facing -Z.
function Gothic.rose(parent, frame, radius, glass)
	PartKit.cylinder(parent, frame * A(rad(90), 0, 0), radius, 0.8, glass)
	for index = 1, 12 do
		local angle = index / 12 * math.pi * 2
		PartKit.block(
			parent,
			frame * A(0, 0, angle) * CF(0, radius + 0.4, -0.2),
			V3(radius * 0.56, 1.3, 1.6),
			P.KeepTrim
		)
		if index % 2 == 0 then
			PartKit.block(parent, frame * A(0, 0, angle) * CF(0, radius * 0.55, -0.4), V3(0.5, radius * 0.95, 0.9), P.KeepTrim)
		end
	end
	PartKit.cylinder(parent, frame * CF(0, 0, -0.5) * A(rad(90), 0, 0), radius * 0.24, 0.9, P.KeepTrim)
end

-- Flying buttress leaning from the ground onto a wall point.
function Gothic.flyingButtress(parent, foot, top, style)
	style = style or P.KeepStone
	local pierHeight = (top.Y - foot.Y) * 0.62
	PartKit.block(parent, CF(foot + V3(0, pierHeight / 2, 0)), V3(5, pierHeight, 5), style)
	PartKit.cone(parent, CF(foot + V3(0, pierHeight, 0)), 3.8, 11, 4, P.KeepRoofDark)
	local start = foot + V3(0, pierHeight - 3, 0)
	local previous = start
	for index = 1, 4 do
		local t = index / 4
		local point = start:Lerp(top, t) + V3(0, math.sin(t * math.pi * 0.5) * 5 * (1 - t) + math.sin(t * math.pi) * 3, 0)
		PartKit.bar(parent, previous, point, 2.4, 3, style)
		previous = point
	end
end

function Gothic.pillar(parent, position, height, radius, options)
	options = options or {}
	local style = options.Style or P.KeepTrim
	local broken = options.Broken
	PartKit.block(parent, CF(position + V3(0, 0.8, 0)), V3(radius * 3, 1.6, radius * 3), P.KeepDark)
	PartKit.cylinder(parent, CF(position + V3(0, height / 2 + 1, 0)), radius, height, style)
	-- Four attached shafts give the clustered gothic profile
	for index = 0, 3 do
		local angle = index * rad(90) + rad(45)
		PartKit.cylinder(
			parent,
			CF(position + V3(math.cos(angle) * radius, height * (if broken then 0.42 else 0.5) + 1, math.sin(angle) * radius)),
			radius * 0.34,
			height * (if broken then 0.84 else 1),
			style
		)
	end
	if broken then
		local rng = Random.new(math.floor(position.X * 13 + position.Z * 5))
		PartKit.block(
			parent,
			CF(position + V3(0, height + 1.4, 0)) * A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
			V3(radius * 1.5, radius * 1.4, radius * 1.4),
			style
		)
	else
		PartKit.block(parent, CF(position + V3(0, height + 1.6, 0)), V3(radius * 3.2, 1.6, radius * 3.2), P.KeepDark)
	end
end

-- Broad steps climbing towards +Z -> -Z (front to back of the frame) by `rise`.
function Gothic.stairs(parent, frame, width, rise, run, style, steps)
	style = style or P.KeepTrim
	steps = steps or math.max(3, math.floor(rise / 0.9))
	for index = 1, steps do
		local h = rise * index / steps
		local depth = run * (1 - (index - 1) / steps)
		PartKit.block(parent, frame * CF(0, h - rise / steps / 2, -run + depth / 2), V3(width, rise / steps, depth), style)
	end
end

-- Hanging cloth with the kingdom's black-sun emblem. Faces -Z.
function Gothic.banner(parent, frame, width, height, cloth, emblem)
	cloth = cloth or P.BannerCrimson
	emblem = emblem or P.Gold
	PartKit.cylinder(parent, frame * CF(0, 0.4, 0) * A(0, 0, rad(90)), 0.25, width + 1.4, PartKit.with(P.Iron, { Collide = false }))
	PartKit.block(parent, frame * CF(0, -height * 0.42, 0), V3(width, height * 0.84, 0.18), cloth)
	for _, side in { -1, 1 } do
		PartKit.wedge(
			parent,
			frame * CF(side * width / 4, -height * 0.92, 0) * A(0, side * rad(90), rad(180)),
			V3(0.18, height * 0.16, width / 2),
			cloth
		)
		PartKit.block(parent, frame * CF(side * (width / 2 - 0.2), -height * 0.42, -0.06), V3(0.3, height * 0.84, 0.2), PartKit.with(emblem, { Collide = false }))
	end
	local center = frame * CF(0, -height * 0.4, -0.16)
	PartKit.cylinder(parent, center * A(rad(90), 0, 0), width * 0.24, 0.12, PartKit.with(emblem, { Collide = false }))
	PartKit.cylinder(parent, center * CF(0, 0, -0.05) * A(rad(90), 0, 0), width * 0.18, 0.12, PartKit.with(P.DarkVoid, { Collide = false }))
	for index = 0, 7 do
		PartKit.block(
			parent,
			center * A(0, 0, index * rad(45)) * CF(0, width * 0.33, 0),
			V3(width * 0.035, width * (if index % 2 == 0 then 0.16 else 0.09), 0.1),
			PartKit.with(emblem, { Collide = false })
		)
	end
end

-- Standing fire bowl. Returns the bowl so callers can tag it.
function Gothic.brazier(parent, position, scale, lit, color)
	scale = scale or 1
	color = color or Color3.fromRGB(255, 150, 74)
	for index = 0, 2 do
		local angle = index / 3 * math.pi * 2
		PartKit.rod(
			parent,
			position + V3(math.cos(angle) * 1.5, 0, math.sin(angle) * 1.5) * scale,
			position + V3(math.cos(angle) * 0.7, 3.4, math.sin(angle) * 0.7) * scale,
			0.16 * scale,
			P.Iron
		)
	end
	local bowl = PartKit.cylinder(parent, CF(position + V3(0, 3.8, 0) * scale), 1.5 * scale, 0.9 * scale, P.Iron)
	bowl.Name = "Bowl"
	PartKit.cylinder(parent, CF(position + V3(0, 4.3, 0) * scale), 1.7 * scale, 0.3 * scale, P.Rust)
	local coals = PartKit.cylinder(
		parent,
		CF(position + V3(0, 4.42, 0) * scale),
		1.3 * scale,
		0.2 * scale,
		PartKit.with(P.Magma, { Color = if lit ~= false then color else Color3.fromRGB(40, 34, 40) })
	)
	coals.Name = "Coals"
	local fire = Particles.world(coals, "Fire", { Enabled = lit ~= false })
	fire.Size = Particles.curve({ { 0, 1.6 * scale }, { 0.4, 2.5 * scale }, { 1, 0.4 * scale } })
	Particles.world(coals, "Embers", { Enabled = lit ~= false })
	local light = PartKit.light(coals, color, 2.2, 26 * scale, false)
	light.Name = "FireLight"
	light.Enabled = lit ~= false
	light:SetAttribute("Flicker", true)
	light:AddTag("FlickerLight")
	return bowl, coals
end

-- Wall or pole torch.
function Gothic.torch(parent, position, color)
	color = color or Color3.fromRGB(255, 156, 82)
	PartKit.cylinder(parent, CF(position + V3(0, 2.6, 0)), 0.2, 5.2, P.TimberDark)
	PartKit.cylinder(parent, CF(position + V3(0, 5.2, 0)), 0.45, 0.9, P.Iron)
	local flame = PartKit.ball(parent, position + V3(0, 5.8, 0), 0.4, PartKit.with(P.Magma, { Color = color }))
	Particles.world(flame, "Fire", { Rate = 14, Size = Particles.curve({ { 0, 0.8 }, { 0.4, 1.2 }, { 1, 0.2 } }) })
	local light = PartKit.light(flame, color, 1.6, 20, false)
	light:AddTag("FlickerLight")
	return flame
end

-- Colossal knight resting on a greatsword; `scale` 1 is roughly 20 studs tall.
function Gothic.knightStatue(parent, frame, scale, options)
	options = options or {}
	local stone = options.Style or P.KeepTrim
	local dark = P.KeepDark
	local function b(x, y, z, sx, sy, sz, style, rx, ry, rz)
		PartKit.block(
			parent,
			frame * CF(x * scale, y * scale, z * scale) * A(rx or 0, ry or 0, rz or 0),
			V3(sx, sy, sz) * scale,
			style or stone
		)
	end
	b(0, 1, 0, 9, 2, 8, dark)
	b(0, 2.4, 0, 7.6, 1, 6.6, stone)
	for _, side in { -1, 1 } do
		b(side * 1.3, 5.2, 0, 1.9, 5, 2.2)
		b(side * 1.3, 3.3, -0.5, 2.1, 0.9, 3)
		b(side * 1.35, 7.4, -0.3, 2.2, 1.1, 2.4, dark)
		-- Pauldrons and arms folded onto the hilt
		b(side * 3, 13.6, 0, 2.6, 2, 3, dark, 0, 0, side * -0.3)
		b(side * 2.7, 11.6, -0.8, 1.5, 3.4, 1.6, stone, 0.6, 0, side * 0.25)
		b(side * 1.4, 10, -2.2, 1.3, 1.4, 2.8, stone, 0.25, side * -0.6, 0)
	end
	b(0, 9.2, 0, 4.2, 3, 2.6, dark)
	b(0, 12, 0, 4.8, 4.2, 3.1)
	b(0, 12.4, -1.6, 2.4, 2.8, 0.4, dark)
	b(0, 9.6, 1.9, 5.4, 11, 0.5, dark, 0.08) -- cape
	b(0, 15.8, 0, 2.3, 2.7, 2.5)
	b(0, 15.7, -1.25, 0.5, 2.3, 0.3, dark)
	b(0, 15.9, -1.3, 1.9, 0.35, 0.3, options.Eyes or dark)
	for index = -1, 1 do
		b(index * 0.8, 17.7 + (if index == 0 then 0.5 else 0), 0, 0.35, 1.8, 1.6, dark, 0, 0, -index * 0.2)
	end
	b(0, 6.2, -3, 1.3, 8.2, 0.5, dark) -- blade
	b(0, 10.4, -3, 4, 0.6, 0.8)
	b(0, 11.5, -3, 0.6, 2, 0.6, dark)
	if options.Broken then
		b(4.6, 2.6, -3.6, 2.1, 2.1, 2.1, stone, 0.5, 0.8, 0.3)
	end
end

-- Kneeling hooded mourner.
function Gothic.mourner(parent, frame, scale, style)
	style = style or P.KeepTrim
	local function b(x, y, z, sx, sy, sz, s, rx, ry, rz)
		PartKit.block(parent, frame * CF(x * scale, y * scale, z * scale) * A(rx or 0, ry or 0, rz or 0), V3(sx, sy, sz) * scale, s or style)
	end
	b(0, 0.6, 0, 6, 1.2, 6, P.KeepDark)
	b(0, 2.4, 0.5, 4, 2.8, 4.4)
	b(0, 4.8, 0.2, 3, 3.4, 2.6, style, -0.25)
	b(0, 7.2, -0.8, 1.9, 2, 2, style, -0.35)
	b(0, 7.5, -0.3, 2.5, 2.5, 2.3, style, -0.35)
	for _, side in { -1, 1 } do
		b(side * 1.5, 4.6, -1.3, 0.9, 0.9, 3, style, 0.5, side * 0.35)
	end
	b(0, 4.6, -2.6, 1, 1.4, 1)
end

-- Collapsed masonry.
function Gothic.rubble(parent, center, radius, count, style, rng)
	style = style or P.KeepStone
	for _ = 1, count do
		local angle, distance = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * radius
		local size = rng:NextNumber(1, 3.6)
		PartKit.block(
			parent,
			CF(center + V3(math.cos(angle) * distance, size * 0.22, math.sin(angle) * distance))
				* A(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5)),
			V3(size * rng:NextNumber(0.7, 1.7), size * rng:NextNumber(0.6, 1.1), size),
			PartKit.vary(style, rng, 0.1)
		)
	end
end

function Gothic.chandelier(parent, position, radius)
	PartKit.cylinder(parent, CF(position + V3(0, 6, 0)), 0.15, 12, PartKit.with(P.Iron, { Collide = false }))
	for index = 1, 8 do
		local angle = index / 8 * math.pi * 2
		local point = position + V3(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		PartKit.block(parent, CF(point) * A(0, -angle, 0), V3(0.4, 0.5, radius * 0.8), PartKit.with(P.Iron, { Collide = false }))
		PartKit.cylinder(parent, CF(point + V3(0, 0.8, 0)), 0.2, 1, PartKit.with(P.WindowWarm, {}))
	end
	local core = PartKit.ball(parent, position, 0.5, PartKit.with(P.Gold, { Collide = false }))
	PartKit.light(core, Color3.fromRGB(255, 184, 110), 1.6, 40, false)
end

return Gothic
