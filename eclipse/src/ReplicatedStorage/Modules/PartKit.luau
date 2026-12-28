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

-- A crystal shard: hexagonal-looking prism from two crossed blocks and a pointed cap.
function PartKit.crystal(parent: Instance?, cframe: CFrame, radius: number, height: number, style: Style): Part
	local shaft = height * 0.68
	local body = PartKit.block(parent, cframe * CFrame.new(0, shaft / 2, 0), Vector3.new(radius * 1.5, shaft, radius * 1.5), style)
	PartKit.block(
		parent,
		cframe * CFrame.new(0, shaft / 2, 0) * CFrame.Angles(0, math.pi / 4, 0),
		Vector3.new(radius * 1.5, shaft * 0.99, radius * 1.5),
		style
	)
	PartKit.cone(parent, cframe * CFrame.new(0, shaft * 0.985, 0), radius * 1.08, height - shaft, 4, style)
	return body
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

function PartKit.folder(parent: Instance?, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

return PartKit
