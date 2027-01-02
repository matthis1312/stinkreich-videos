--!strict
--[[
	WeaponBuilder
	Assembles every weapon from the `Visual` table in ItemConfig.

	Weapon space: origin in the palm, blade along +Y, edges along +-Z, flat along +-X.
	To use a custom mesh instead, put a Model named after the item id (or `<id>Left` for the
	off hand) into ReplicatedStorage/Assets/Weapons, with a PrimaryPart named Handle that
	follows the same axes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartKit = require(ReplicatedStorage.Modules.PartKit)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)

local WeaponBuilder = {}

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rad, pi = math.rad, math.pi

export type Weapon = {
	Model: Model,
	Handle: BasePart,
	Base: Attachment,
	Tip: Attachment,
	Length: number,
	Aura: Color3?,
	Glow: Color3?,
}

local function style(color: Color3, material: Enum.Material?, extra: any?): any
	local result: any = extra or {}
	result.Color = color
	result.Material = material or Enum.Material.Metal
	result.Collide = false
	result.Query = false
	result.Shadow = result.Shadow == true
	return result
end

local function neon(color: Color3): any
	return style(color, Enum.Material.Neon)
end

local function shade(color: Color3, amount: number): Color3
	return Color3.new(math.clamp(color.R * amount, 0, 1), math.clamp(color.G * amount, 0, 1), math.clamp(color.B * amount, 0, 1))
end

--------------------------------------------------------------------------------
-- BLADES
--------------------------------------------------------------------------------
type Context = { Parent: Instance, Visual: any, Blade: any, Edge: any?, Metal: any, Rng: Random }

-- Flat pointed tip in the YZ plane.
local function point(ctx: Context, frame: CFrame, width: number, height: number, thickness: number, surface: any, skew: number?)
	local a = frame * V3(0, 0, -width / 2)
	local b = frame * V3(0, 0, width / 2)
	local c = frame * V3(0, height, (skew or 0) * width)
	PartKit.triangle(ctx.Parent, a, b, c, thickness, surface)
end

local function edges(ctx: Context, frame: CFrame, width: number, length: number, both: boolean)
	if not ctx.Edge then
		return
	end
	local size = V3(0.05, length, 0.07)
	PartKit.block(ctx.Parent, frame * CF(0, length / 2, width / 2), size, ctx.Edge)
	if both then
		PartKit.block(ctx.Parent, frame * CF(0, length / 2, -width / 2), size, ctx.Edge)
	end
end

local shapes: { [string]: (Context, number, number, number) -> () } = {}

shapes.Straight = function(ctx, base, length, width)
	local visual = ctx.Visual
	local curve = visual.Curve
	local tip = math.min(length * 0.16, width * 1.7)
	if curve then
		-- Curved blades are single-edged and built from short overlapping segments
		local count = 5
		local step = (length - tip) / count
		local frame = CF(0, base, 0)
		for index = 1, count do
			local taper = width * (1 - 0.06 * (index - 1))
			PartKit.block(ctx.Parent, frame * CF(0, step / 2, 0), V3(0.11, step * 1.06, taper), ctx.Blade)
			edges(ctx, frame, taper, step * 1.04, false)
			frame = frame * CF(0, step, 0) * A(rad(-curve / count), 0, 0)
		end
		point(ctx, frame, width * 0.72, tip * 1.15, 0.1, ctx.Edge or ctx.Blade, -0.42)
		return
	end
	local body = length - tip
	if visual.Chipped then
		-- Broken edge: uneven segments and a snapped point
		local count = 4
		local step = body / count
		for index = 1, count do
			local w = width * ctx.Rng:NextNumber(0.8, 1.02)
			PartKit.block(ctx.Parent, CF(0, base + step * (index - 0.5), ctx.Rng:NextNumber(-0.03, 0.03)), V3(0.12, step * 1.02, w), ctx.Blade)
		end
		point(ctx, CF(0, base + body, 0), width * 0.86, tip * 0.7, 0.11, ctx.Blade, 0.36)
		return
	end
	PartKit.block(ctx.Parent, CF(0, base + body / 2, 0), V3(0.12, body, width), ctx.Blade)
	edges(ctx, CF(0, base, 0), width, body, true)
	point(ctx, CF(0, base + body, 0), width, tip, 0.11, ctx.Edge or ctx.Blade)
end

shapes.Cleaver = function(ctx, base, length, width)
	local body = length * 0.82
	PartKit.block(ctx.Parent, CF(0, base + body / 2, 0), V3(0.16, body, width), ctx.Blade)
	PartKit.block(ctx.Parent, CF(0, base + body * 0.55, width * 0.56), V3(0.1, body * 0.9, width * 0.16), style(shade(ctx.Visual.Blade, 1.25)))
	point(ctx, CF(0, base + body, 0), width, length - body, 0.15, ctx.Blade, 0.5)
	for index = 1, 3 do
		PartKit.cylinder(ctx.Parent, CF(0, base + body * (0.62 + index * 0.1), -width * 0.24) * A(0, 0, pi / 2), 0.09, 0.18, style(Color3.fromRGB(20, 20, 26)))
	end
end

shapes.Royal = function(ctx, base, length, width)
	local body = length * 0.86
	PartKit.block(ctx.Parent, CF(0, base + body * 0.12, 0), V3(0.2, body * 0.24, width * 0.62), ctx.Blade)
	PartKit.block(ctx.Parent, CF(0, base + body * 0.6, 0), V3(0.15, body * 0.78, width), ctx.Blade)
	edges(ctx, CF(0, base + body * 0.21, 0), width, body * 0.78, true)
	point(ctx, CF(0, base + body, 0), width, length - body, 0.13, ctx.Edge or ctx.Blade)
	for _, side in { -1, 1 } do
		-- Parrying hooks below the flare
		PartKit.triangle(
			ctx.Parent,
			V3(0, base + body * 0.2, side * width * 0.3),
			V3(0, base + body * 0.32, side * width * 0.5),
			V3(0, base + body * 0.36, side * width * 0.92),
			0.13,
			ctx.Metal
		)
	end
end

-- A shard: flat shaft with a chisel point, cheaper and sharper than PartKit.crystal
local function shard(ctx: Context, frame: CFrame, width: number, length: number, thickness: number, surface: any)
	local shaft = length * 0.6
	PartKit.block(ctx.Parent, frame * CF(0, shaft / 2, 0), V3(thickness, shaft, width), surface)
	PartKit.triangle(ctx.Parent, frame * V3(0, shaft, -width / 2), frame * V3(0, shaft, width / 2), frame * V3(0, length, width * 0.12), thickness, surface)
end

shapes.Crystal = function(ctx, base, length, width)
	local rng = ctx.Rng
	shard(ctx, CF(0, base - 0.1, 0), width * 0.62, length + 0.1, 0.16, ctx.Blade)
	for index = 1, 5 do
		local side = if index % 2 == 0 then 1 else -1
		local height = base + length * (0.08 + index * 0.13)
		shard(
			ctx,
			CF(0, height, side * width * 0.16) * A(rad(side * rng:NextNumber(14, 26)), 0, 0),
			width * 0.34,
			length * rng:NextNumber(0.2, 0.32),
			0.12,
			if index % 2 == 0 then ctx.Edge or ctx.Blade else ctx.Blade
		)
	end
end

shapes.Flame = function(ctx, base, length, width)
	local count = 8
	local step = length * 0.86 / count
	for index = 1, count do
		local w = width * (1 - 0.055 * index)
		local shift = math.sin(index * 1.7) * width * 0.13
		PartKit.block(ctx.Parent, CF(0, base + step * (index - 0.5), shift) * A(rad(math.cos(index * 1.7) * 13), 0, 0), V3(0.14, step * 1.25, w), ctx.Blade)
		if ctx.Edge then
			for _, side in { -1, 1 } do
				PartKit.block(
					ctx.Parent,
					CF(0, base + step * (index - 0.5), shift + side * w * 0.5) * A(rad(math.cos(index * 1.7) * 13), 0, 0),
					V3(0.06, step * 1.2, 0.08),
					ctx.Edge
				)
			end
		end
	end
	point(ctx, CF(0, base + length * 0.85, math.sin(9 * 1.7) * width * 0.1), width * 0.55, length * 0.17, 0.12, ctx.Edge or ctx.Blade)
end

shapes.Bolt = function(ctx, base, length, width)
	-- A blade that zigzags like the thing it calls down
	local count = 5
	local step = length * 0.86 / count
	local z = 0
	for index = 1, count do
		local nextZ = (if index % 2 == 0 then -1 else 1) * width * 0.32
		if index == count then
			nextZ = 0
		end
		local a, b = V3(0, base + step * (index - 1), z), V3(0, base + step * index, nextZ)
		local delta = b - a
		local frame = CFrame.fromMatrix((a + b) / 2, Vector3.xAxis, delta.Unit, Vector3.xAxis:Cross(delta.Unit))
		PartKit.block(ctx.Parent, frame, V3(0.12, delta.Magnitude * 1.12, width * 0.72), ctx.Blade)
		if ctx.Edge then
			PartKit.block(ctx.Parent, frame * CF(0, 0, width * 0.36), V3(0.06, delta.Magnitude * 1.1, 0.07), ctx.Edge)
			PartKit.block(ctx.Parent, frame * CF(0, 0, -width * 0.36), V3(0.06, delta.Magnitude * 1.1, 0.07), ctx.Edge)
		end
		z = nextZ
	end
	point(ctx, CF(0, base + length * 0.86, 0), width * 0.66, length * 0.16, 0.11, ctx.Edge or ctx.Blade)
end

shapes.Feather = function(ctx, base, length, width)
	local curve = ctx.Visual.Curve or 0
	local count = 7
	local step = length / count
	local frame = CF(0, base, 0)
	for index = 1, count do
		local reach = width * (1.25 - 0.09 * index)
		PartKit.block(ctx.Parent, frame * CF(0, step / 2, 0), V3(0.1, step * 1.08, width * 0.3), ctx.Metal)
		-- Vanes sweep up and back from the spine
		PartKit.triangle(ctx.Parent, frame * V3(0, 0, 0.05), frame * V3(0, step * 1.5, 0.05), frame * V3(0, step * 1.75, reach), 0.07, ctx.Blade)
		PartKit.triangle(ctx.Parent, frame * V3(0, 0, -0.05), frame * V3(0, step * 1.5, -0.05), frame * V3(0, step * 1.55, -reach * 0.55), 0.07, ctx.Blade)
		if ctx.Edge and index % 2 == 0 then
			PartKit.block(ctx.Parent, frame * CF(0, step * 0.5, 0), V3(0.13, step * 0.8, 0.07), ctx.Edge)
		end
		frame = frame * CF(0, step, 0) * A(rad(-curve / count), 0, 0)
	end
	point(ctx, frame, width * 0.5, length * 0.12, 0.09, ctx.Edge or ctx.Blade, -0.3)
end

--------------------------------------------------------------------------------
-- GUARDS
--------------------------------------------------------------------------------
local guards: { [string]: (Context, number, number) -> () } = {}

guards.Cross = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.2, 0.16, width * 3), ctx.Metal)
	for _, side in { -1, 1 } do
		PartKit.ball(ctx.Parent, V3(0, y, side * width * 1.5), 0.13, ctx.Metal)
	end
end
guards.Disc = function(ctx, y, width)
	PartKit.cylinder(ctx.Parent, CF(0, y, 0), width * 1.25, 0.09, ctx.Metal)
	PartKit.cylinder(ctx.Parent, CF(0, y, 0), width * 0.8, 0.13, style(shade(ctx.Visual.Metal, 1.5)))
end
guards.Bar = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.34, 0.26, width * 1.5), ctx.Metal)
	for _, side in { -1, 1 } do
		PartKit.block(ctx.Parent, CF(0, y + 0.05, side * width * 0.8), V3(0.4, 0.4, 0.24), ctx.Metal)
	end
end
guards.Wing = function(ctx, y, width)
	for _, side in { -1, 1 } do
		for index = 1, 3 do
			local reach = width * (2.3 - index * 0.42)
			PartKit.triangle(
				ctx.Parent,
				V3(0, y - 0.12 + index * 0.1, side * 0.08),
				V3(0, y + 0.1 + index * 0.1, side * 0.08),
				V3(0, y + 0.06 + index * 0.26, side * reach),
				0.12,
				ctx.Metal
			)
		end
	end
end
guards.Sun = function(ctx, y, width)
	PartKit.cylinder(ctx.Parent, CF(0, y, 0) * A(0, 0, pi / 2), width * 0.62, 0.16, ctx.Metal)
	for index = 0, 9 do
		local angle = index / 10 * pi * 2
		local out = V3(0, math.sin(angle), math.cos(angle))
		local side = V3(0, math.cos(angle), -math.sin(angle))
		local center = V3(0, y, 0)
		local reach = width * (if index % 2 == 0 then 1.55 else 1.1)
		PartKit.triangle(ctx.Parent, center + out * width * 0.55 + side * 0.09, center + out * width * 0.55 - side * 0.09, center + out * reach, 0.1, ctx.Metal)
	end
end
guards.Crescent = function(ctx, y, width)
	local count = 7
	local radius = width * 1.5
	local last: Vector3? = nil
	for index = 0, count do
		local angle = rad(200 + index / count * 140)
		local spot = V3(0, y + radius * 0.95 + math.sin(angle) * radius, math.cos(angle) * radius)
		if last then
			PartKit.bar(ctx.Parent, last, spot, 0.12, 0.16 * math.sin((index - 0.5) / count * pi) + 0.05, ctx.Metal)
		end
		last = spot
	end
end
guards.Crown = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.3, 0.2, width * 1.7), ctx.Metal)
	for index = -2, 2 do
		local z = index * width * 0.4
		local height = 0.34 + 0.12 * math.abs(index)
		PartKit.triangle(ctx.Parent, V3(0, y + 0.08, z - 0.12), V3(0, y + 0.08, z + 0.12), V3(0, y + height, z * 1.25), 0.24, ctx.Metal)
	end
end
guards.Thorn = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.18, 0.18, width * 1.1), ctx.Metal)
	for _, side in { -1, 1 } do
		PartKit.triangle(ctx.Parent, V3(0, y - 0.1, side * width * 0.4), V3(0, y + 0.12, side * width * 0.4), V3(0, y + 0.5, side * width * 2), 0.13, ctx.Metal)
		PartKit.triangle(ctx.Parent, V3(0, y - 0.12, side * width * 0.3), V3(0, y + 0.04, side * width * 0.5), V3(0, y - 0.42, side * width * 1.4), 0.12, ctx.Metal)
	end
end
guards.Fang = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.2, 0.16, width * 1.3), ctx.Metal)
	for _, side in { -1, 1 } do
		PartKit.triangle(ctx.Parent, V3(0, y - 0.08, side * width * 0.5), V3(0, y + 0.1, side * width * 0.75), V3(0, y + 0.55, side * width * 1.05), 0.12, ctx.Metal)
	end
end
guards.None = function(ctx, y, width)
	PartKit.block(ctx.Parent, CF(0, y, 0), V3(0.17, 0.12, width * 0.9), ctx.Metal)
end

--------------------------------------------------------------------------------
-- STAFF HEADS
--------------------------------------------------------------------------------
local heads: { [string]: (Context, number, any) -> () } = {}

-- Ring in the plane facing X, built from short bars.
local function ring(ctx: Context, center: CFrame, radius: number, count: number, thickness: number, surface: any, from: number?, to: number?)
	local start, stop = from or 0, to or pi * 2
	local last: Vector3? = nil
	for index = 0, count do
		local angle = start + (stop - start) * index / count
		local spot = center * V3(0, math.sin(angle) * radius, math.cos(angle) * radius)
		if last then
			PartKit.bar(ctx.Parent, last, spot, thickness, thickness, surface)
		end
		last = spot
	end
end

-- The branch itself curls around its light
heads.Crook = function(ctx, y, gem)
	local center = V3(0, y + 0.66, 0.06)
	local last = V3(0, y - 0.12, 0.06)
	for index = 1, 9 do
		local angle, radius = rad(-96 - index * 32), 0.64 - index * 0.032
		local spot = center + V3(math.sin(index * 1.3) * 0.05, math.sin(angle) * radius, math.cos(angle) * radius)
		PartKit.taper(ctx.Parent, last - (spot - last) * 0.3, spot + (spot - last) * 0.3, 0.155 - index * 0.011, ctx.Metal, 0)
		last = spot
	end
	PartKit.ball(ctx.Parent, center, 0.21, gem)
end
heads.Lantern = function(ctx, y, gem)
	PartKit.bar(ctx.Parent, V3(0, y, 0), V3(0, y + 0.25, 0.75), 0.13, 0.13, ctx.Metal)
	PartKit.rod(ctx.Parent, V3(0, y + 0.22, 0.7), V3(0, y - 0.06, 0.7), 0.03, ctx.Metal)
	local center = CF(0, y - 0.42, 0.7)
	PartKit.cone(ctx.Parent, center * CF(0, 0.28, 0), 0.36, 0.24, 6, ctx.Metal)
	PartKit.cylinder(ctx.Parent, center * CF(0, -0.32, 0), 0.3, 0.09, ctx.Metal)
	PartKit.ball(ctx.Parent, center.Position, 0.2, gem)
	for index = 0, 3 do
		local angle = index * pi / 2 + pi / 4
		PartKit.block(ctx.Parent, center * CF(math.cos(angle) * 0.27, 0, math.sin(angle) * 0.27), V3(0.05, 0.6, 0.05), ctx.Metal)
	end
end
heads.Halo = function(ctx, y, gem)
	ring(ctx, CF(0, y + 0.72, 0), 0.68, 16, 0.12, ctx.Metal)
	ring(ctx, CF(0, y + 0.72, 0), 0.5, 14, 0.05, gem)
	PartKit.ball(ctx.Parent, V3(0, y + 0.72, 0), 0.19, gem)
	PartKit.triangle(ctx.Parent, V3(0, y + 1.32, -0.12), V3(0, y + 1.32, 0.12), V3(0, y + 1.85, 0), 0.1, ctx.Metal)
end
heads.Antler = function(ctx, y, gem)
	for _, side in { -1, 1 } do
		local last = V3(0, y, side * 0.05)
		for index = 1, 6 do
			local spot = V3(math.sin(index) * 0.06, y + index * 0.26, side * (0.12 + math.sin(index / 6 * 2.2) * 0.62))
			PartKit.bar(ctx.Parent, last, spot, 0.17 - index * 0.018, 0.17 - index * 0.018, ctx.Metal)
			if index >= 2 then
				PartKit.bar(ctx.Parent, spot, spot + V3(0, 0.34, side * 0.26), 0.07, 0.07, ctx.Metal)
			end
			last = spot
		end
	end
	PartKit.ellipsoid(ctx.Parent, CF(0, y + 0.72, 0), V3(0.3, 0.78, 0.3), gem)
end
heads.Orrery = function(ctx, y, gem)
	local center = CF(0, y + 0.75, 0)
	ring(ctx, center, 0.72, 16, 0.08, ctx.Metal)
	ring(ctx, center * A(0, rad(70), rad(24)), 0.55, 14, 0.06, ctx.Metal)
	ring(ctx, center * A(rad(50), rad(-50), 0), 0.38, 12, 0.05, ctx.Metal)
	PartKit.ball(ctx.Parent, center.Position, 0.2, gem)
	PartKit.ball(ctx.Parent, center * V3(0, 0.51, 0.51), 0.1, gem)
	PartKit.ball(ctx.Parent, center * V3(0.2, -0.3, -0.42), 0.08, ctx.Metal)
end

--------------------------------------------------------------------------------
-- ASSEMBLY
--------------------------------------------------------------------------------
local function buildStaff(ctx: Context): number
	local visual = ctx.Visual
	local length = visual.Length
	local bottom = -length * 0.42
	local top = length * 0.58
	local grip = style(visual.Grip, Enum.Material.Wood)
	if visual.Crooked then
		-- Straight only where hands hold it; knots at the bends, a stub and one last leaf
		local spine = { V3(0.03, bottom, 0.14), V3(-0.03, bottom + 1, -0.08), V3(0, -0.66, 0.03), V3(0, 0.7, -0.02), V3(0.05, 1.5, 0.17), V3(-0.04, 2.45, -0.1), V3(0, top, 0.06) }
		local bark = style(visual.Grip, Enum.Material.Wood)
		PartKit.limb(ctx.Parent, spine, { 0.12, 0.13, 0.13, 0.13, 0.135, 0.13, 0.15 }, bark, 1.8)
		for _, index in { 2, 5, 6 } do
			PartKit.ellipsoid(ctx.Parent, CFrame.new(spine[index] + V3(0.03, 0, 0.03)) * A(0.3, index, 0.2), V3(0.26, 0.42, 0.28), ctx.Metal)
		end
		PartKit.taper(ctx.Parent, spine[5], V3(0.14, 2.02, 0.66), 0.07, bark, 0.2)
		PartKit.taper(ctx.Parent, spine[2], V3(-0.1, bottom + 1.24, -0.42), 0.07, bark, 0.2)
		PartKit.taper(ctx.Parent, V3(0.13, 1.98, 0.6), V3(0.16, 2.02, 1.02), 0.1, style(visual.Crooked, Enum.Material.Grass), 0)
	else
		PartKit.cylinder(ctx.Parent, CF(0, (bottom + top) / 2, 0), 0.115, length, grip)
		PartKit.cylinder(ctx.Parent, CF(0, bottom + 0.12, 0), 0.16, 0.24, ctx.Metal)
		PartKit.cylinder(ctx.Parent, CF(0, top - 0.1, 0), 0.17, 0.3, ctx.Metal)
		PartKit.cylinder(ctx.Parent, CF(0, 0.55, 0), 0.14, 0.12, ctx.Metal)
		PartKit.cylinder(ctx.Parent, CF(0, -0.6, 0), 0.14, 0.12, ctx.Metal)
	end
	if visual.Runes then
		for index = 1, 4 do
			PartKit.cylinder(ctx.Parent, CF(0, 0.8 + index * 0.42, 0), 0.128, 0.06, neon(visual.Runes))
		end
	end
	local head = heads[visual.Head] or heads.Crook
	head(ctx, top, neon(visual.Gem or Color3.fromRGB(200, 200, 255)))
	return top + 1
end

local function buildBlade(ctx: Context): number
	local visual = ctx.Visual
	local gripLength = visual.GripLength or 1.25
	local width = visual.Width
	local guardY = gripLength * 0.42
	local base = guardY + 0.05
	local grip = style(visual.Grip, Enum.Material.Fabric)
	PartKit.cylinder(ctx.Parent, CF(0, guardY - gripLength / 2, 0), 0.115, gripLength, grip)
	if visual.Wrap then
		local count = math.floor(gripLength / 0.24)
		for index = 1, count do
			PartKit.cylinder(ctx.Parent, CF(0, guardY - index * 0.24 + 0.06, 0) * A(rad(18), 0, 0), 0.127, 0.07, style(visual.Wrap, Enum.Material.Fabric))
		end
	end
	-- Pommel
	local pommel = guardY - gripLength
	if visual.Gem then
		PartKit.ball(ctx.Parent, V3(0, pommel - 0.08, 0), 0.16, neon(visual.Gem))
		PartKit.cylinder(ctx.Parent, CF(0, pommel + 0.03, 0), 0.17, 0.1, ctx.Metal)
	else
		PartKit.ball(ctx.Parent, V3(0, pommel - 0.02, 0), 0.17, ctx.Metal)
	end
	local guard = guards[visual.Guard or "Cross"] or guards.Cross
	guard(ctx, guardY, width)
	if visual.Gem then
		PartKit.ball(ctx.Parent, V3(0, guardY + 0.02, 0), 0.15, neon(visual.Gem))
	end
	local shape = shapes[visual.Shape or "Straight"] or shapes.Straight
	shape(ctx, base, visual.Length, width)
	if visual.Fuller then
		PartKit.block(ctx.Parent, CF(0, base + visual.Length * 0.36, 0), V3(0.135, visual.Length * 0.62, width * 0.2), style(shade(visual.Blade, 0.55)))
	end
	if visual.Runes and not visual.Curve then
		for index = 1, 5 do
			PartKit.block(
				ctx.Parent,
				CF(0, base + visual.Length * (0.1 + index * 0.12), 0) * A(rad(if index % 2 == 0 then 38 else -38), 0, 0),
				V3(0.17, 0.05, width * 0.3),
				neon(visual.Runes)
			)
		end
	elseif visual.Runes then
		for index = 1, 3 do
			PartKit.block(ctx.Parent, CF(0, base + visual.Length * (0.06 + index * 0.08), -0.02 * index), V3(0.15, 0.14, width * 0.18), neon(visual.Runes))
		end
	end
	if visual.Shards then
		for index = 1, 4 do
			local y = base + visual.Length * (0.3 + index * 0.17)
			local z = (if index % 2 == 0 then 1 else -1) * width * ctx.Rng:NextNumber(0.95, 1.4)
			PartKit.block(ctx.Parent, CF(0, y, z) * A(rad(ctx.Rng:NextNumber(-40, 40)), 0, 0), V3(0.07, 0.34, 0.14), ctx.Edge or ctx.Blade)
		end
	end
	return base + visual.Length
end

local function custom(id: string, left: boolean): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Weapons")
	if not folder then
		return nil
	end
	local found = (left and folder:FindFirstChild(id .. "Left")) or folder:FindFirstChild(id)
	return if found and found:IsA("Model") and found.PrimaryPart then found:Clone() else nil
end

local function assemble(model: Model, visual: any, seed: number): (BasePart, number)
	local handle = PartKit.block(model, CFrame.identity, V3(0.2, 0.2, 0.2), style(visual.Metal, nil, { Transparency = 1, Name = "Handle" }))
	model.PrimaryPart = handle
	local material = if visual.Material then (Enum.Material :: any)[visual.Material] else Enum.Material.Metal
	local ctx: Context = {
		Parent = model,
		Visual = visual,
		Blade = style(visual.Blade or visual.Grip, material),
		Edge = if visual.Edge then neon(visual.Edge) else nil,
		Metal = style(visual.Metal, if visual.Crooked then Enum.Material.Wood else nil),
		Rng = Random.new(seed),
	}
	return handle, if visual.Head then buildStaff(ctx) else buildBlade(ctx)
end

local function finishWeapon(model: Model, handle: BasePart, length: number, visual: any): Weapon
	model.Name = "Weapon"
	return {
		Model = model,
		Handle = handle,
		Base = PartKit.attachment(handle, V3(0, length * (if visual.Head then 0.7 else 0.22), 0), "TrailBase"),
		Tip = PartKit.attachment(handle, V3(0, length, 0), "TrailTip"),
		Length = length,
		Aura = visual.Aura,
		Glow = visual.Edge or visual.Gem,
	}
end

-- Weapons carried by enemies are described inline by their blueprint.
function WeaponBuilder.fromVisual(visual: any): Weapon
	local model = Instance.new("Model")
	local handle, length = assemble(model, visual, 17)
	return finishWeapon(model, handle, length, visual)
end

--[[
	Builds one hand's weapon. With `welded` the parts are loose and welded to the handle,
	ready to be attached to a character; otherwise they stay anchored around the origin.
]]
function WeaponBuilder.build(id: string, parent: Instance?, left: boolean?, welded: boolean?): Weapon?
	local item = ItemConfig.get(id)
	if not item or item.Kind ~= "Weapon" then
		return nil
	end
	local visual = item.Visual
	local replacement = custom(id, left == true)
	local model: Model = replacement or Instance.new("Model")
	local handle: BasePart, length: number
	if replacement then
		handle = replacement.PrimaryPart :: BasePart
		length = replacement:GetExtentsSize().Y * 0.75
	else
		handle, length = assemble(model, visual, #id * 131 + (string.byte(id, 1)))
	end
	model:SetAttribute("Item", id)
	if welded then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.Massless = true
				if part ~= handle then
					local weld = Instance.new("Weld")
					weld.Part0 = handle
					weld.Part1 = part
					weld.C0 = handle.CFrame:ToObjectSpace(part.CFrame)
					weld.Parent = part
				end
				part.Anchored = false
			end
		end
	end
	model.Parent = parent
	return finishWeapon(model, handle, length, visual)
end

return WeaponBuilder
