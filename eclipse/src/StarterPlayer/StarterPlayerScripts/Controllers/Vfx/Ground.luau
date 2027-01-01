--!nonstrict
--[[
	Ground
	Flat light on the floor: warning zones, spell circles, scorch marks. Each one is a thin
	part lying on the ground with a SurfaceGui, drawn from plain interface shapes, so no
	image assets are needed and everything stays crisp at any size.

		local mark = Ground.take("Sector", color)
		mark:Place(position, yaw, normal)
		mark:Size(radius, arcDegrees)            Disc and Sector
		mark:Size(length, width)                 Strip
		mark:Fill(alpha)                         how full the warning is
		mark:Fade(opacity)
		mark:Release()

	"Sigil" draws a rotating spell circle whose geometry depends on the school.
]]

local Client = require(script.Parent.Parent)
local Pool = require(script.Parent.Pool)

local Ground = {}
Ground.__index = Ground

local CANVAS = 600
local V3 = Vector3.new
local free: { [string]: { any } } = { Disc = {}, Sector = {}, Strip = {}, Sigil = {} }
Ground.Live = 0

local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item: any = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function frame(parent: Instance, props: { [string]: any }): any
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.new(1, 1, 1)
	return make("Frame", parent, props)
end

local function round(parent: Instance)
	make("UICorner", parent, { CornerRadius = UDim.new(0.5, 0) })
end

local function stroke(parent: Instance, thickness: number, transparency: number): any
	return make("UIStroke", parent, { Thickness = thickness, Transparency = transparency, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Fully visible on one side of the middle, nothing on the other.
local function cut(rotation: number): any
	return make("UIGradient", nil, {
		Rotation = rotation,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.499, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
end

local function base(): (any, any)
	local part = Instance.new("Part")
	part.Name = "GroundLight"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = V3(1, 1, 0.05)
	part.Parent = Pool.Folder
	local surface = make("SurfaceGui", part, {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(CANVAS, CANVAS),
		LightInfluence = 0,
		Brightness = 2,
		ClipsDescendants = false,
		ResetOnSpawn = false,
	})
	return part, surface
end

local builders: { [string]: (any, any) -> () } = {}

builders.Disc = function(self, surface)
	local outer = frame(surface, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.86 })
	round(outer)
	local edge = frame(surface, { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1 })
	round(edge)
	self.Edge = stroke(edge, 6, 0.1)
	self.Soft = frame(surface, { Size = UDim2.fromScale(0, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.62 })
	round(self.Soft)
	self.Rim = stroke(self.Soft, 4, 0.35)
	self.Back = outer
	self.Tinted = { outer, self.Soft }
end

-- Two half discs, each cut by a gradient; together they show any slice up to a full circle.
builders.Sector = function(self, surface)
	self.Tinted, self.Cuts, self.Fills, self.Strokes = {}, {}, {}, {}
	for side = 0, 1 do
		local half = frame(surface, { Size = UDim2.fromScale(0.5, 1), Position = UDim2.fromScale(side * 0.5, 0), BackgroundTransparency = 1, ClipsDescendants = true })
		local disc = frame(half, { Size = UDim2.fromScale(2, 1), Position = UDim2.fromScale(-side, 0), BackgroundTransparency = 0.82 })
		round(disc)
		local cuts = {}
		local first = cut(0)
		first.Parent = disc
		table.insert(cuts, first)
		local edge = frame(half, { Size = UDim2.new(2, -12, 1, -12), Position = UDim2.new(-side, 6, 0, 6), BackgroundTransparency = 1 })
		round(edge)
		local line = stroke(edge, 6, 0.1)
		local second = cut(0)
		second.Parent = line
		table.insert(cuts, second)
		local fill = frame(half, { Size = UDim2.fromScale(0, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1 - side, 0.5), BackgroundTransparency = 0.58 })
		round(fill)
		local third = cut(0)
		third.Parent = fill
		table.insert(cuts, third)
		self.Cuts[side] = cuts
		table.insert(self.Tinted, disc)
		table.insert(self.Tinted, fill)
		table.insert(self.Fills, fill)
		table.insert(self.Strokes, line)
		-- The straight edges of the slice
		local ray = frame(surface, { Size = UDim2.new(0, 5, 0.5, 0), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 })
		local arm = frame(ray, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.25 })
		self["Ray" .. side] = ray
		self["Arm" .. side] = arm
	end
end

builders.Strip = function(self, surface)
	local back = frame(surface, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.84 })
	local fill = frame(surface, { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 0.6 })
	make("UIGradient", fill, { Rotation = -90, Transparency = NumberSequence.new(0.5, 0) })
	local left = frame(surface, { Size = UDim2.fromScale(0.03, 1), BackgroundTransparency = 0.1 })
	local right = frame(surface, { Size = UDim2.fromScale(0.03, 1), Position = UDim2.fromScale(0.97, 0), BackgroundTransparency = 0.1 })
	self.Soft = fill
	self.Tinted = { back, fill }
	self.Lines = { left, right }
end

--------------------------------------------------------------------------------
-- SIGILS
--------------------------------------------------------------------------------
local function ring(parent: any, size: number, thickness: number, transparency: number): any
	local item = frame(parent, { Size = UDim2.fromScale(size, size), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
	round(item)
	return stroke(item, thickness, transparency)
end

-- A straight line between two points given in polar form (degrees clockwise from the top).
local function line(parent: any, angleA: number, radiusA: number, angleB: number, radiusB: number, thickness: number, transparency: number): any
	local ax, ay = math.sin(math.rad(angleA)) * radiusA, -math.cos(math.rad(angleA)) * radiusA
	local bx, by = math.sin(math.rad(angleB)) * radiusB, -math.cos(math.rad(angleB)) * radiusB
	local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
	return frame(parent, {
		Size = UDim2.new(length, 0, 0, thickness),
		Position = UDim2.fromScale(0.5 + (ax + bx) / 2, 0.5 + (ay + by) / 2),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = math.deg(math.atan2(by - ay, bx - ax)),
		BackgroundTransparency = transparency,
	})
end

local function polygon(parent: any, sides: number, radius: number, skip: number, thickness: number, transparency: number, offset: number?): { any }
	local lines = {}
	for index = 0, sides - 1 do
		local from = (offset or 0) + index * 360 / sides
		table.insert(lines, line(parent, from, radius, from + skip * 360 / sides, radius, thickness, transparency))
	end
	return lines
end

-- Runes are little strokes; each is two or three lines around a stem.
local function runes(parent: any, count: number, radius: number, height: number, seed: number, transparency: number): { any }
	local rng = Random.new(seed)
	local all = {}
	for index = 0, count - 1 do
		local angle = index * 360 / count
		local function at(x: number, y: number): (number, number)
			local r = radius + y * height
			return angle + math.deg(x * height / r), r
		end
		local function dash(x0: number, y0: number, x1: number, y1: number)
			local a0, r0 = at(x0, y0)
			local a1, r1 = at(x1, y1)
			table.insert(all, line(parent, a0, r0, a1, r1, 4, transparency))
		end
		dash(0, -0.5, 0, 0.5)
		for _ = 1, 2 do
			local y = rng:NextNumber(-0.4, 0.4)
			local side = if rng:NextNumber() > 0.5 then 1 else -1
			dash(0, y, side * 0.45, y + rng:NextNumber(-0.35, 0.35))
		end
	end
	return all
end

local sigils: { [string]: (any, any) -> { any } } = {}

-- Crescents turning around an empty middle: an eclipse drawn from above
sigils.Shadow = function(slow, fast)
	local parts: { any } = { ring(slow, 0.97, 5, 0.1), ring(slow, 0.9, 2, 0.4), ring(fast, 0.52, 4, 0.2) }
	for index = 0, 5 do
		local angle = index * 60
		local x, y = math.sin(math.rad(angle)) * 0.36, -math.cos(math.rad(angle)) * 0.36
		local moon = frame(slow, { Size = UDim2.fromScale(0.15, 0.15), Position = UDim2.fromScale(0.5 + x, 0.5 + y), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.3, Rotation = angle })
		round(moon)
		make("UIGradient", moon, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.42, 0.1), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) }) })
		table.insert(parts, moon)
	end
	for _, item in polygon(fast, 3, 0.26, 1, 4, 0.25) do
		table.insert(parts, item)
	end
	for _, item in polygon(fast, 3, 0.26, 1, 2, 0.5, 60) do
		table.insert(parts, item)
	end
	return parts
end

-- Teeth of fire around a triangle
sigils.Flame = function(slow, fast)
	local parts: { any } = { ring(slow, 0.86, 6, 0.1), ring(slow, 0.78, 2, 0.45), ring(fast, 0.4, 4, 0.2) }
	for index = 0, 15 do
		local angle = index * 22.5
		table.insert(parts, line(slow, angle - 7, 0.43, angle, 0.5, 5, 0.15))
		table.insert(parts, line(slow, angle, 0.5, angle + 7, 0.43, 5, 0.15))
	end
	for _, item in polygon(fast, 3, 0.39, 1, 6, 0.15) do
		table.insert(parts, item)
	end
	for _, item in polygon(slow, 9, 0.39, 4, 2, 0.55) do
		table.insert(parts, item)
	end
	return parts
end

-- Hexagons and broken lines, like a circuit
sigils.Lightning = function(slow, fast)
	local parts: { any } = { ring(slow, 0.96, 4, 0.15) }
	for _, item in polygon(slow, 6, 0.44, 1, 6, 0.1) do
		table.insert(parts, item)
	end
	for _, item in polygon(fast, 6, 0.3, 1, 4, 0.25, 30) do
		table.insert(parts, item)
	end
	for index = 0, 5 do
		local angle = index * 60
		table.insert(parts, line(slow, angle, 0.44, angle + 9, 0.38, 4, 0.1))
		table.insert(parts, line(slow, angle + 9, 0.38, angle - 7, 0.33, 4, 0.1))
		table.insert(parts, line(slow, angle - 7, 0.33, angle + 2, 0.27, 4, 0.1))
	end
	return parts
end

-- An astrolabe: nested rings, an eight-pointed star and a band of writing
sigils.Arcane = function(slow, fast)
	local parts: { any } = { ring(slow, 0.98, 5, 0.1), ring(slow, 0.82, 3, 0.25), ring(fast, 0.62, 2, 0.35), ring(fast, 0.24, 4, 0.15) }
	for _, item in polygon(fast, 8, 0.31, 3, 3, 0.25) do
		table.insert(parts, item)
	end
	for _, item in polygon(slow, 4, 0.41, 1, 2, 0.4) do
		table.insert(parts, item)
	end
	for _, item in runes(slow, 18, 0.45, 0.05, 11, 0.15) do
		table.insert(parts, item)
	end
	return parts
end

builders.Sigil = function(self, surface)
	self.Surface = surface
	self.Designs = {}
end

local function design(self: any, school: string): any
	local found = self.Designs[school]
	if not found then
		local holder = frame(self.Surface, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
		local glow = frame(holder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.4 })
		round(glow)
		make("UIGradient", glow, { Transparency = NumberSequence.new(0.55, 0.85), Rotation = 90 })
		local slow = frame(holder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		local fast = frame(holder, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		local parts = (sigils[school] or sigils.Arcane)(slow, fast)
		-- Each part remembers how solid it was drawn, so fading keeps the proportions
		local base_ = {}
		for index, part in parts do
			base_[index] = if part:IsA("UIStroke") then part.Transparency else part.BackgroundTransparency
		end
		found = { Holder = holder, Glow = glow, Slow = slow, Fast = fast, Parts = parts, Base = base_ }
		self.Designs[school] = found
	end
	return found
end

--------------------------------------------------------------------------------
-- PUBLIC
--------------------------------------------------------------------------------
-- `rim` is the colour of the outline; left out, it is a paler shade of `color`.
function Ground.take(kind: string, color: Color3, school: string?, rim: Color3?): any
	if Ground.Live > 70 then
		return nil
	end
	Ground.Live += 1
	local self = table.remove(free[kind])
	if not self then
		local part, surface = base()
		self = setmetatable({ Kind = kind, Part = part, Gui = surface }, Ground)
		builders[kind](self, surface)
	end
	self.Gui.Enabled = true
	self.Opacity = 1
	if kind == "Sigil" then
		for name, other in self.Designs do
			other.Holder.Visible = name == school
		end
		self.Design = design(self, school or "Arcane")
		self.Design.Holder.Visible = true
	end
	self:Tint(color, rim)
	return self
end

function Ground.Tint(self: any, color: Color3, rim: Color3?)
	self.Color = color
	local bright = rim or color:Lerp(Color3.new(1, 1, 1), 0.45)
	if self.Kind == "Sigil" then
		for _, part in self.Design.Parts do
			if part:IsA("UIStroke") then
				part.Color = bright
			else
				part.BackgroundColor3 = bright
			end
		end
		self.Design.Glow.BackgroundColor3 = color
		return
	end
	for _, item in self.Tinted do
		item.BackgroundColor3 = color
	end
	if self.Edge then
		self.Edge.Color = bright
		self.Rim.Color = bright
	end
	for _, item in self.Strokes or {} do
		item.Color = bright
	end
	for _, item in self.Lines or {} do
		item.BackgroundColor3 = bright
	end
	if self.Arm0 then
		self.Arm0.BackgroundColor3 = bright
		self.Arm1.BackgroundColor3 = bright
	end
end

-- Lays the mark on the ground, its top pointing along `yaw`.
function Ground.Place(self: any, position: Vector3, yaw: number, normal: Vector3?)
	local up = normal or Vector3.yAxis
	local forward = V3(-math.sin(yaw), 0, -math.cos(yaw))
	forward = (forward - up * forward:Dot(up)).Unit
	local lift = position + up * 0.22
	if self.Kind == "Strip" then
		lift += forward * self.Part.Size.Y / 2
	end
	self.Part.CFrame = CFrame.lookAlong(lift, up, forward)
end

function Ground.Size(self: any, first: number, second: number?)
	if self.Kind == "Strip" then
		self.Part.Size = V3(second or 4, first, 0.05)
		return
	end
	self.Part.Size = V3(first * 2, first * 2, 0.05)
	if self.Kind == "Sector" then
		local half = math.clamp((second or 360) / 2, 1, 180)
		for side = 0, 1 do
			for _, gradient in self.Cuts[side] do
				gradient.Rotation = if side == 1 then half else 180 - half
			end
			self["Ray" .. side].Rotation = if side == 1 then half else -half
			self["Ray" .. side].Visible = half < 179
		end
	end
end

function Ground.Fill(self: any, alpha: number)
	if self.Kind == "Strip" then
		self.Soft.Size = UDim2.fromScale(1, alpha)
	elseif self.Kind == "Sector" then
		for _, fill in self.Fills do
			fill.Size = UDim2.fromScale(2 * alpha, alpha)
		end
	elseif self.Kind == "Disc" then
		self.Soft.Size = UDim2.fromScale(alpha, alpha)
	end
end

function Ground.Fade(self: any, opacity: number)
	self.Opacity = opacity
	local function clear(value: number): number
		return 1 - (1 - value) * opacity
	end
	if self.Kind == "Sigil" then
		local current = self.Design
		for index, part in current.Parts do
			if part:IsA("UIStroke") then
				part.Transparency = clear(current.Base[index])
			else
				part.BackgroundTransparency = clear(current.Base[index])
			end
		end
		current.Glow.BackgroundTransparency = clear(0.4)
	elseif self.Kind == "Disc" then
		self.Back.BackgroundTransparency = clear(0.86)
		self.Soft.BackgroundTransparency = clear(0.62)
		self.Edge.Transparency = clear(0.1)
		self.Rim.Transparency = clear(0.35)
	elseif self.Kind == "Sector" then
		for index, item in self.Tinted do
			item.BackgroundTransparency = clear(if index % 2 == 1 then 0.82 else 0.58)
		end
		for _, item in self.Strokes do
			item.Transparency = clear(0.1)
		end
		self.Arm0.BackgroundTransparency = clear(0.25)
		self.Arm1.BackgroundTransparency = clear(0.25)
	else
		self.Tinted[1].BackgroundTransparency = clear(0.84)
		self.Tinted[2].BackgroundTransparency = clear(0.6)
		for _, item in self.Lines do
			item.BackgroundTransparency = clear(0.1)
		end
	end
end

-- Sigils turn: the outer band one way, the heart the other.
function Ground.Spin(self: any, angle: number)
	self.Design.Slow.Rotation = angle
	self.Design.Fast.Rotation = -angle * 1.7
end

function Ground.Release(self: any)
	Ground.Live -= 1
	self.Gui.Enabled = false
	self.Part.CFrame = CFrame.new(0, 9000, 0)
	table.insert(free[self.Kind], self)
end

-- The ground under a point: position and slope.
function Ground.below(point: Vector3): (Vector3, Vector3)
	local hit = Client.Movement.cast(point + V3(0, 4, 0), V3(0, -40, 0))
	if hit then
		return hit.Position, hit.Normal
	end
	return point, Vector3.yAxis
end

return Ground
