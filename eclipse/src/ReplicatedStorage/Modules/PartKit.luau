--!strict
--[[
	PartKit
	The construction vocabulary shared by the world builder, weapons, armor and creature
	rigs. Everything visible in the game is assembled from these primitives, so no
	uploaded meshes are required and every shape stays editable in Studio.

	A Style describes the surface; shapes only describe geometry.
]]

export type Style = {
	Material: Enum.Material,
	Color: Color3,
	Transparency: number?,
	Reflectance: number?,
	Collide: boolean?,
	Shadow: boolean?,
	Query: boolean?,
	Name: string?,
}

local PartKit = {}

PartKit.Created = 0

local PLASTIC = Enum.Material.SmoothPlastic
local HALF_PI = math.pi / 2
local CYLINDER_UP = CFrame.Angles(0, 0, HALF_PI)

function PartKit.style(material: Enum.Material, r: number, g: number, b: number, extra: any?): Style
	local style: any = extra and table.clone(extra) or {}
	style.Material = material
	style.Color = Color3.fromRGB(r, g, b)
	return style
end

-- A copy of a style with some fields replaced.
function PartKit.with(style: Style, changes: any): Style
	local copy: any = table.clone(style)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

-- Slight per-piece colour variation keeps large surfaces from looking stamped out.
function PartKit.vary(style: Style, rng: Random, amount: number?): Style
	local spread = amount or 0.06
	local shift = 1 + (rng:NextNumber() * 2 - 1) * spread
	local color = style.Color
	return PartKit.with(style, {
		Color = Color3.new(
			math.clamp(color.R * shift, 0, 1),
			math.clamp(color.G * shift, 0, 1),
			math.clamp(color.B * (shift + (rng:NextNumber() - 0.5) * spread * 0.5), 0, 1)
		),
	})
end

-- Details below this size never cast shadows: invisible at play distance, costly on phones.
local SMALL = 2.2

local function finish(part: any, style: Style, parent: Instance?): any
	part.Anchored = true
	part.CanTouch = false
	part.Material = style.Material or PLASTIC
	part.Color = style.Color
	if style.Transparency then
		part.Transparency = style.Transparency
	end
	if style.Reflectance then
		part.Reflectance = style.Reflectance
	end
	if style.Collide == false then
		part.CanCollide = false
		if style.Query == nil then
			part.CanQuery = false
		end
	end
	if style.Query ~= nil then
		part.CanQuery = style.Query
	end
	local size = part.Size
	if style.Shadow == false or (style.Shadow == nil and math.max(size.X, size.Y, size.Z) < SMALL) then
		part.CastShadow = false
	end
	if style.Name then
		part.Name = style.Name
	end
	part.Parent = parent
	PartKit.Created += 1
	return part
end

function PartKit.block(parent: Instance?, cframe: CFrame, size: Vector3, style: Style): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	return finish(part, style, parent)
end

-- Tall face towards +Z of the CFrame, sloping down to -Z.
function PartKit.wedge(parent: Instance?, cframe: CFrame, size: Vector3, style: Style): WedgePart
	local part = Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	return finish(part, style, parent)
end

-- Quarter of a pyramid: a full base whose only peak stands above the corner (+X, -Z).
function PartKit.corner(parent: Instance?, cframe: CFrame, size: Vector3, style: Style): CornerWedgePart
	local part = Instance.new("CornerWedgePart")
	part.Size = size
	part.CFrame = cframe
	return finish(part, style, parent)
end

-- Solid four-sided pyramid standing on `base`. `x` and `z` (-0.5 to 0.5) push its peak off
-- the middle; every side stays flat, which makes chipped stone and crystal tips from 4 parts.
function PartKit.peak(parent: Instance?, base: CFrame, size: Vector3, style: Style, x: number?, z: number?)
	local px, pz = (x or 0) * size.X, (z or 0) * size.Z
	local left, right = size.X / 2 + px, size.X / 2 - px
	local front, back = size.Z / 2 + pz, size.Z / 2 - pz
	local half = size.Y / 2
	local function quarter(turn: number, along: number, across: number, offsetX: number, offsetZ: number)
		if along > 0.04 and across > 0.04 then
			PartKit.corner(
				parent,
				base * CFrame.new(px + offsetX / 2, half, pz + offsetZ / 2) * CFrame.Angles(0, turn, 0),
				Vector3.new(along, size.Y, across),
				style
			)
		end
	end
	quarter(0, left, back, -left, back)
	quarter(HALF_PI, back, right, right, back)
	quarter(math.pi, right, front, right, -front)
	quarter(-HALF_PI, front, left, -left, -front)
end

-- Axis runs along the CFrame's Y axis.
function PartKit.cylinder(parent: Instance?, cframe: CFrame, radius: number, height: number, style: Style): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, radius * 2, radius * 2)
	part.CFrame = cframe * CYLINDER_UP
	return finish(part, style, parent)
end

function PartKit.ball(parent: Instance?, position: Vector3, radius: number, style: Style): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
	part.CFrame = CFrame.new(position)
	return finish(part, style, parent)
end

-- Stretched sphere. The collision box stays a block, so these are normally decoration.
function PartKit.ellipsoid(parent: Instance?, cframe: CFrame, size: Vector3, style: Style): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return finish(part, style, parent)
end

-- Straight bar between two points. `width` is horizontal, `depth` vertical.
function PartKit.bar(parent: Instance?, a: Vector3, b: Vector3, width: number, depth: number, style: Style): Part
	local delta = b - a
	local length = delta.Magnitude
	local up = if math.abs(delta.X) + math.abs(delta.Z) < 1e-3 then Vector3.xAxis else Vector3.yAxis
	local cframe = CFrame.lookAt((a + b) / 2, b, up)
	return PartKit.block(parent, cframe, Vector3.new(width, depth, length), style)
end

-- Round bar between two points.
function PartKit.rod(parent: Instance?, a: Vector3, b: Vector3, radius: number, style: Style): Part
	local delta = b - a
	local up = if math.abs(delta.X) + math.abs(delta.Z) < 1e-3 then Vector3.xAxis else Vector3.yAxis
	local cframe = CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(HALF_PI, 0, 0)
	return PartKit.cylinder(parent, cframe, radius, delta.Magnitude, style)
end

-- Pointed limb from `a` to `b`. `sink` is the share of its length that reaches back behind
-- `a`, into the trunk or the ground it grows from.
function PartKit.taper(parent: Instance?, a: Vector3, b: Vector3, radius: number, style: Style, sink: number?): Part
	local delta = b - a
	local back = sink or 0.2
	local up = if math.abs(delta.X) + math.abs(delta.Z) < 1e-3 then Vector3.xAxis else Vector3.yAxis
	local cframe = CFrame.lookAt(a + delta * (1 - back) / 2, b + delta * 0.01, up)
	return PartKit.ellipsoid(parent, cframe, Vector3.new(radius * 2, radius * 2, delta.Magnitude * (1 + back)), style)
end

-- Thorn made of a single part: `width` thick where it starts inside `a`, a point at `b`.
-- Its ridge looks up; `roll` turns it around its axis. Roots, twigs, needles, splinters.
function PartKit.spike(parent: Instance?, a: Vector3, b: Vector3, width: number, style: Style, roll: number?): CornerWedgePart
	local delta = b - a
	local length = delta.Magnitude
	local wide = math.min(width, length * 0.9)
	local high = math.sqrt(length * length - wide * wide / 2)
	-- Where its point lies, seen from the middle of its base
	local inner = CFrame.lookAlong(Vector3.zero, Vector3.new(wide / 2, high, -wide / 2), Vector3.new(1, 0, -1))
	local up = if math.abs(delta.X) + math.abs(delta.Z) < 1e-3 * length then Vector3.xAxis else Vector3.yAxis
	local outer = CFrame.lookAlong(Vector3.zero, delta, up) * CFrame.Angles(0, 0, roll or 0)
	return PartKit.corner(parent, (outer * inner:Inverse() + a) * CFrame.new(0, high / 2, 0), Vector3.new(wide, high, wide), style)
end

-- Bent limb through `points` without visible joints: overlapping spindles form the skin,
-- invisible bars inside carry players if the style collides. Thick limbs reach far into
-- their neighbours, thin ones only a little (their ends would show at every bend) and get
-- a knuckle instead. `overlap` sets the length of a spindle by hand.
function PartKit.limb(parent: Instance?, points: { Vector3 }, radii: { number }, style: Style, overlap: number?)
	local skin = PartKit.with(style, { Collide = false })
	local core = PartKit.with(style, { Transparency = 1, Shadow = false })
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local slim = radii[index] / (b - a).Magnitude
		local reach = if overlap then (overlap - 1) / 2 else math.min(1.6, slim * 2.2)
		PartKit.taper(parent, a - (b - a) * reach, b + (b - a) * reach, radii[index], skin, 0)
		if not overlap and reach < 0.7 and index < #points - 1 then
			PartKit.ball(parent, b, math.min(radii[index], radii[index + 1]) * 0.94, skin)
		end
		if style.Collide ~= false then
			PartKit.rod(parent, a, b, radii[index] * 0.94, core)
		end
	end
end

-- Tapering limb on a curve through `points`. What is seen are long spindles that overlap so
-- far that they read as one body; what is stood on are slimmer bars inside them. It runs out
-- into a point. Returns where the bars meet and how thick the limb is there.
function PartKit.bough(parent: Instance?, points: { Vector3 }, from: number, to: number, steps: number, style: Style): ({ Vector3 }, { number })
	local solid = style.Collide ~= false
	local skin = if solid then PartKit.with(style, { Collide = false, Shadow = false }) else style
	local last = #points - 1
	local function curve(t: number): Vector3
		local index = math.min(math.floor(t * last), last - 1)
		local f = t * last - index
		local b, c = points[index + 1], points[index + 2]
		local a, d = points[index] or b * 2 - c, points[index + 3] or c * 2 - b
		return (b * 2 + (c - a) * f + (a * 2 - b * 5 + c * 4 - d) * (f * f) + (b * 3 - a - c * 3 + d) * (f * f * f)) / 2
	end
	local spots, widths = { points[1] }, { from }
	for index = 1, steps do
		spots[index + 1] = curve(index / steps)
		widths[index + 1] = from * (to / from) ^ (index / (steps - 1))
		local a, b = spots[index], spots[index + 1]
		if index == steps then
			-- Half a spindle: as thick as the last bar where it leaves it
			PartKit.taper(parent, a, b, widths[index], skin, 1)
		else
			local along, width = b - a, widths[index]
			local up = if math.abs(along.X) + math.abs(along.Z) < 1e-3 then Vector3.xAxis else Vector3.yAxis
			PartKit.ellipsoid(parent, CFrame.lookAt((a + b) / 2, b, up), Vector3.new(width * 2, width * 2, along.Magnitude * 3.4), skin)
			if solid then
				PartKit.rod(parent, a, b, width * 0.9, style)
			end
		end
	end
	return spots, widths
end

-- Gently bent trunk of one thickness: every bar reaches just far enough into the next one
-- that neither a gap nor a step shows at the bend.
function PartKit.trunk(parent: Instance?, points: { Vector3 }, radius: number, style: Style)
	local last = #points - 1
	for index = 1, last do
		local a, b = points[index], points[index + 1]
		local along = (b - a).Unit
		if index > 1 then
			a -= along * radius * math.tan(math.acos(math.clamp(along:Dot((points[index] - points[index - 1]).Unit), -1, 1)) / 2)
		end
		if index < last then
			b += along * radius * math.tan(math.acos(math.clamp(along:Dot((points[index + 2] - points[index + 1]).Unit), -1, 1)) / 2)
		end
		PartKit.rod(parent, a, b, radius, style)
	end
end

-- Chiselled boulder standing on `base`: three sides lean in by different amounts, the
-- fourth broke off steeply. `slant` holds the widths of the slopes (left, right, front).
-- `crest` raises a blunt peak of that height on its top, `x` and `z` push it off the middle.
function PartKit.boulder(parent: Instance?, base: CFrame, size: Vector3, slant: Vector3, top: Style, side: Style, crest: number?, x: number?, z: number?)
	local l, r, f = slant.X * size.X, slant.Y * size.X, slant.Z * size.Z
	local h, half = size.Y, size.Y / 2
	local wide, deep = size.X - l - r, size.Z - f
	local mx, mz = (l - r) / 2, f / 2
	local core = if crest then PartKit.with(side, { Shadow = top.Shadow }) else top
	PartKit.block(parent, base * CFrame.new(mx, half, mz), Vector3.new(wide, h, deep), core)
	-- The core alone throws a shadow that nobody can tell from the real one
	side = PartKit.with(side, { Shadow = false })
	PartKit.wedge(parent, base * CFrame.new((l - size.X) / 2, half, mz) * CFrame.Angles(0, HALF_PI, 0), Vector3.new(deep, h, l), side)
	PartKit.wedge(parent, base * CFrame.new((size.X - r) / 2, half, mz) * CFrame.Angles(0, -HALF_PI, 0), Vector3.new(deep, h, r), side)
	PartKit.wedge(parent, base * CFrame.new(mx, half, (f - size.Z) / 2), Vector3.new(wide, h, f), side)
	PartKit.corner(parent, base * CFrame.new((l - size.X) / 2, half, (f - size.Z) / 2) * CFrame.Angles(0, -HALF_PI, 0), Vector3.new(f, h, l), side)
	PartKit.corner(parent, base * CFrame.new((size.X - r) / 2, half, (f - size.Z) / 2) * CFrame.Angles(0, math.pi, 0), Vector3.new(r, h, f), side)
	if crest then
		PartKit.peak(parent, base * CFrame.new(mx, h, mz), Vector3.new(wide, crest, deep), PartKit.with(top, { Shadow = false }), x, z)
	end
end

-- A lighter or darker copy of a style, for faces that catch the light or lie in shade.
function PartKit.shade(style: Style, factor: number): Style
	local color = style.Color
	return PartKit.with(style, {
		Color = Color3.new(math.min(color.R * factor, 1), math.min(color.G * factor, 1), math.min(color.B * factor, 1)),
	})
end

-- A style whose colour lies between two others.
function PartKit.blend(style: Style, other: Style, amount: number): Style
	return PartKit.with(style, { Color = style.Color:Lerp(other.Color, amount) })
end

-- Any triangle from two wedges.
function PartKit.triangle(parent: Instance?, a: Vector3, b: Vector3, c: Vector3, thickness: number, style: Style)
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	-- Rotate so that the longest edge runs a -> c
	if ab >= bc and ab >= ca then
		a, b, c = b, c, a
	elseif bc >= ab and bc >= ca then
		a, b, c = c, a, b
	end
	local longest, other = c - a, b - a
	local length = longest.Magnitude
	if length < 1e-3 then
		return
	end
	local along = longest / length
	local w1 = other:Dot(along)
	local w2 = length - w1
	local height = (other - along * w1).Magnitude
	if height < 1e-3 then
		return
	end
	local right = longest:Cross(other).Unit
	local up = right:Cross(longest).Unit
	if w1 > 1e-2 then
		PartKit.wedge(
			parent,
			CFrame.fromMatrix(a + other * 0.5, -right, up, along),
			Vector3.new(thickness, height, w1),
			style
		)
	end
	if w2 > 1e-2 then
		PartKit.wedge(
			parent,
			CFrame.fromMatrix(b + (c - b) * 0.5, right, up, -along),
			Vector3.new(thickness, height, w2),
			style
		)
	end
end

-- Planar quad (a, b, c, d in order) built from one block when rectangular, else two triangles.
function PartKit.quad(parent: Instance?, a: Vector3, b: Vector3, c: Vector3, d: Vector3, thickness: number, style: Style)
	local u, v = b - a, d - a
	if math.abs(u:Dot(v)) < 1e-2 * u.Magnitude * v.Magnitude and (a + c - b - d).Magnitude < 1e-2 then
		local normal = u:Cross(v).Unit
		PartKit.block(
			parent,
			CFrame.fromMatrix((a + c) / 2, u.Unit, normal, u.Unit:Cross(normal)),
			Vector3.new(u.Magnitude, thickness, v.Magnitude),
			style
		)
		return
	end
	PartKit.triangle(parent, a, b, c, thickness, style)
	PartKit.triangle(parent, a, c, d, thickness, style)
end

-- Faceted cone standing on `base` (its Y axis is the cone axis).
function PartKit.cone(parent: Instance?, base: CFrame, radius: number, height: number, sides: number, style: Style, flare: number?)
	local apex = base:PointToWorldSpace(Vector3.new(0, height, 0))
	local step = math.pi * 2 / sides
	local flared = flare or 0
	if sides == 4 and flared == 0 then
		PartKit.peak(parent, base, Vector3.new(radius * math.sqrt(2), height, radius * math.sqrt(2)), style)
		return
	end
	local thickness = math.clamp(radius * 0.17, 0.05, 0.5)
	local function rim(index: number, r: number, y: number): Vector3
		local angle = index * step + step / 2
		return base:PointToWorldSpace(Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r))
	end
	for index = 0, sides - 1 do
		if flared > 0 then
			-- A shallow skirt below the main slope gives roofs a graceful witch-hat profile.
			local inner, outer = radius * 0.72, radius * (1 + flared)
			local y = height * 0.2
			PartKit.quad(parent, rim(index, outer, 0), rim(index + 1, outer, 0), rim(index + 1, inner, y), rim(index, inner, y), thickness, style)
			PartKit.triangle(parent, rim(index, inner, y), rim(index + 1, inner, y), apex, thickness, style)
		else
			PartKit.triangle(parent, rim(index, radius, 0), rim(index + 1, radius, 0), apex, thickness, style)
		end
	end
end

-- A crystal shard: a slightly flat shaft under a tip that sits off the middle. Where it
-- stands decides how the tip leans, so neighbours never look alike. `vein` is the light
-- that shines through two of its sides, or through all four if `bright`.
function PartKit.crystal(parent: Instance?, cframe: CFrame, radius: number, height: number, style: Style, vein: Style?, bright: boolean?): Part
	local seed = math.abs(cframe.X * 0.731 + cframe.Z * 1.173 + height * 0.37) % 1
	local shaft = height * (0.62 + seed * 0.12)
	local width, depth = radius * 1.9, radius * 1.6
	-- Opaque: through clear stone the seams inside the tip would show
	style = PartKit.with(style, { Transparency = 0 })
	local body = PartKit.block(parent, cframe * CFrame.new(0, shaft / 2, 0), Vector3.new(width, shaft, depth), style)
	PartKit.peak(
		parent,
		cframe * CFrame.new(0, shaft, 0),
		Vector3.new(width, height - shaft, depth),
		PartKit.shade(style, 1.12),
		0.28 - seed * 0.5,
		if seed > 0.5 then 0.2 else -0.24
	)
	if vein then
		local off = (seed - 0.5) * width * 0.3
		PartKit.block(parent, cframe * CFrame.new(off, shaft * 0.5, 0), Vector3.new(width * 0.15, shaft * 0.8, depth * 1.02), vein)
		if bright then
			PartKit.block(parent, cframe * CFrame.new(0, shaft * 0.44, off), Vector3.new(width * 1.02, shaft * 0.66, depth * 0.15), vein)
		end
	end
	return body
end

-- Upright ring of straight pieces around the middle of `face`, `thick` from its inner to its
-- outer edge. `from` and `to` (0..1 of a turn, starting at the top) leave the rest open.
function PartKit.ring(parent: Instance?, face: CFrame, radius: number, thick: number, depth: number, style: Style, sides: number?, from: number?, to: number?)
	local count = sides or 16
	local long = (radius + thick / 2) * math.tan(math.pi / count) * 2
	for index = 0, count - 1 do
		local turn = (index + 0.5) / count
		if turn >= (from or 0) and turn <= (to or 1) then
			PartKit.block(
				parent,
				face * CFrame.Angles(0, 0, turn * math.pi * 2) * CFrame.new(0, radius, 0),
				-- Neighbours differ a little in depth, so their overlapping ends cannot flicker
				Vector3.new(long, thick, depth * (if index % 2 == 0 then 1 else 0.92)),
				style
			)
		end
	end
end

-- The sign of this world, everywhere the same: a near-black sun in a thin bright ring, seen
-- from -Z and from +Z of `face`. Rays, where there is room for them, are pointed and take
-- turns, long and short. Returns the ring.
function PartKit.eclipse(parent: Instance?, face: CFrame, radius: number, ring: Style, disc: Style, rays: number?): Part
	local flat = CFrame.Angles(HALF_PI, 0, 0)
	local depth = math.max(0.1, radius * 0.16)
	local rim = PartKit.cylinder(parent, face * flat, radius, depth, ring)
	PartKit.cylinder(parent, face * flat, radius * 0.84, depth * 1.5, disc)
	local count = rays or 0
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local out = face:VectorToWorldSpace(Vector3.new(math.sin(angle), math.cos(angle), 0))
		PartKit.spike(
			parent,
			face.Position + out * radius * 0.9,
			face.Position + out * radius * (if index % 2 == 0 then 1.62 else 1.36),
			radius * 0.26,
			ring
		)
	end
	return rim
end

-- A sculptor's tools for one figure. Positions and sizes are in studs at scale 1, angles in
-- degrees, both as { x, y, z }; without a style everything takes the figure's own, which
-- cannot be walked against.
function PartKit.carver(parent: Instance?, frame: CFrame, scale: number, style: Style): any
	local own = PartKit.with(style, { Collide = false })
	local tools: any = {}
	local function at(p: { number }, angles: { number }?): CFrame
		local result = frame * CFrame.new(p[1] * scale, p[2] * scale, p[3] * scale)
		if angles then
			result *= CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
		end
		return result
	end
	local function size(s: { number }): Vector3
		return Vector3.new(s[1], s[2], s[3]) * scale
	end
	local function spot(p: { number }): Vector3
		return at(p).Position
	end
	tools.At, tools.Spot = at, spot
	function tools.block(p, s, surface, angles)
		return PartKit.block(parent, at(p, angles), size(s), surface or own)
	end
	function tools.wedge(p, s, surface, angles)
		return PartKit.wedge(parent, at(p, angles), size(s), surface or own)
	end
	function tools.egg(p, s, surface, angles)
		return PartKit.ellipsoid(parent, at(p, angles), size(s), surface or own)
	end
	function tools.drum(p, radius, height, surface, angles)
		return PartKit.cylinder(parent, at(p, angles), radius * scale, height * scale, surface or own)
	end
	function tools.peak(p, s, surface, angles, x, z)
		PartKit.peak(parent, at(p, angles), size(s), surface or own, x, z)
	end
	-- Flat triangle: a flame of iron, a flap of cloth
	function tools.sheet(a, b, c, thickness, surface)
		PartKit.triangle(parent, spot(a), spot(b), spot(c), thickness * scale, surface or own)
	end
	-- Crown of pointed flames on a round rim, every second one shorter: the dark sun's corona
	function tools.corona(y, radius, count, tall, surface, lean)
		local half = math.pi / count * 0.62
		for index = 0, count - 1 do
			local angle = (index + 0.5) / count * math.pi * 2
			local high = if index % 2 == 0 then tall else tall * 0.66
			local out = radius + high * (lean or 0.3)
			tools.sheet(
				{ math.cos(angle - half) * radius, y, math.sin(angle - half) * radius },
				{ math.cos(angle + half) * radius, y, math.sin(angle + half) * radius },
				{ math.cos(angle) * out, y + high, math.sin(angle) * out },
				0.14,
				surface
			)
		end
	end
	function tools.ball(p, radius, surface)
		return PartKit.ball(parent, spot(p), radius * scale, surface or own)
	end
	function tools.rod(a, b, radius, surface)
		return PartKit.rod(parent, spot(a), spot(b), radius * scale, surface or own)
	end
	function tools.taper(a, b, radius, surface, sink)
		return PartKit.taper(parent, spot(a), spot(b), radius * scale, surface or own, sink)
	end
	function tools.spike(a, b, width, surface, roll)
		return PartKit.spike(parent, spot(a), spot(b), width * scale, surface or own, roll and math.rad(roll))
	end
	function tools.ring(p, radius, thick, depth, surface, angles, sides, from, to)
		PartKit.ring(parent, at(p, angles), radius * scale, thick * scale, depth * scale, surface or own, sides, from, to)
	end
	-- Thin line through points: seams, cracks, stitches
	function tools.line(points, width, surface)
		for index = 1, #points - 1 do
			PartKit.rod(parent, spot(points[index]), spot(points[index + 1]), width / 2 * scale, surface or own)
		end
	end
	-- The same on the skin of an egg with this middle, size and tilt. Its way is a list of
	-- { degrees to the right of the front, degrees above the middle }.
	function tools.crack(p, s, way, width, surface, angles)
		local egg, last = at(p, angles), nil
		for _, step in way do
			local turn, rise = math.rad(step[1]), math.rad(step[2])
			local flat = math.cos(rise)
			local here = egg * (Vector3.new(math.sin(turn) * flat * s[1], math.sin(rise) * s[2], -math.cos(turn) * flat * s[3]) * (scale / 2))
			if last then
				PartKit.rod(parent, last, here, width / 2 * scale, surface or own)
			end
			last = here
		end
	end
	-- Tools for a part of the figure that leans as a whole
	function tools.sub(p, angles)
		return PartKit.carver(parent, at(p, angles), scale, style)
	end
	function tools.limb(points, radii, surface, overlap)
		local path, widths = {}, {}
		for index, p in points do
			path[index] = spot(p)
		end
		for index, radius in radii do
			widths[index] = radius * scale
		end
		PartKit.limb(parent, path, widths, surface or own, overlap)
	end
	function tools.eclipse(p, radius, ring, disc, angles, rays)
		return PartKit.eclipse(parent, at(p, angles), radius * scale, ring, disc, rays)
	end
	-- Unseen body that players bump into, so no carved detail has to collide
	function tools.solid(p, s, angles)
		return PartKit.block(parent, at(p, angles), size(s), PartKit.with(style, { Transparency = 1, Shadow = false, Collide = true }))
	end
	return tools
end

function PartKit.light(part: Instance, color: Color3, brightness: number, range: number, shadows: boolean?): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = shadows or false
	light.Parent = part
	return light
end

function PartKit.attachment(part: Instance, offset: Vector3?, name: string?): Attachment
	local attachment = Instance.new("Attachment")
	if offset then
		attachment.Position = offset
	end
	if name then
		attachment.Name = name
	end
	attachment.Parent = part
	return attachment
end

function PartKit.model(parent: Instance?, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

--[[
	A model that hangs from `hook` and may swing around it: a lantern, a pot, a strand of
	lights, cloth. Controllers/Alive moves it in the wind, when somebody brushes past and
	when a blow lands close by. Nobody can stand on it and it throws no shadow.
	  Reach  from the hook to the middle of its weight, in studs
	  Loose  how far it may swing, in degrees
	  Flat   cloth: it only swings along the look of the hook
	  Wall   and never backwards, because there is a wall
	  Voice  the cue that is heard when it is hit
]]
function PartKit.hanging(parent: Instance?, name: string, hook: CFrame, options: { [string]: any }): Model
	local model = PartKit.model(parent, name)
	model.WorldPivot = hook
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for key, value in options do
		model:SetAttribute(key, value)
	end
	model:AddTag("Sway")
	return model
end

function PartKit.folder(parent: Instance?, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

return PartKit
