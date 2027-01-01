--!nonstrict
--[[
	Arc
	Smooth curves of light made from a few bent beams: sword crescents, shockwave rings,
	halos, the outlines of danger zones. One pooled object draws any arc of a circle in the
	plane of a CFrame (its up axis is the normal).

		local arc = Arc.take(color, core)
		arc:Set(frame, radius, from, to, width, opacity)     angles in radians, 0 = forward
		arc:Release()
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Particles = require(ReplicatedStorage.Modules.Particles)
local Pool = require(script.Parent.Pool)

local Arc = {}
Arc.__index = Arc

local SEGMENTS = 4
local V3 = Vector3.new
local sin, tan, abs = math.sin, math.tan, math.abs
local free: { any } = {}
local live = 0

local function beam(host: BasePart, from: Attachment, to: Attachment): Beam
	local item = Instance.new("Beam")
	item.Attachment0 = from
	item.Attachment1 = to
	item.FaceCamera = true
	item.Segments = 10
	item.LightEmission = 1
	item.LightInfluence = 0
	item.Enabled = false
	item.Parent = host
	return item
end

local function create(): any
	local host = Instance.new("Part")
	host.Name = "Arc"
	host.Size = V3(0.1, 0.1, 0.1)
	host.Transparency = 1
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.CastShadow = false
	host.Parent = Pool.Folder
	local nodes, core, glow = {}, {}, {}
	for index = 1, SEGMENTS + 1 do
		local node = Instance.new("Attachment")
		node.Parent = host
		nodes[index] = node
	end
	for index = 1, SEGMENTS do
		core[index] = beam(host, nodes[index], nodes[index + 1])
		local soft = beam(host, nodes[index], nodes[index + 1])
		soft.Texture = Particles.Textures.Glow
		soft.TextureMode = Enum.TextureMode.Stretch
		soft.TextureLength = 1
		glow[index] = soft
	end
	return setmetatable({ Host = host, Nodes = nodes, Core = core, Glow = glow, Shown = 0 }, Arc)
end

-- `core` is the bright line in the middle, `color` the glow around it.
function Arc.take(color: Color3, core: Color3?, options: any?): any
	if live > 46 then
		return nil
	end
	live += 1
	local self = table.remove(free) or create()
	local settings = options or {}
	self.Profile = settings.Profile -- "Crescent" narrows both ends, nil keeps the width
	self.GlowWidth = settings.Glow or 2.6
	local bright = core or color:Lerp(Color3.new(1, 1, 1), 0.7)
	-- A void line is an absence of light: a black core inside a coloured glow
	local emission = if settings.Void then 0 else 1
	for index = 1, SEGMENTS do
		self.Core[index].LightEmission = emission
		self.Core[index].Color = ColorSequence.new(bright)
		self.Core[index].Brightness = settings.Brightness or 2
		self.Glow[index].Color = ColorSequence.new(color)
		self.Glow[index].Brightness = (settings.Brightness or 2) * 0.8
	end
	return self
end

local function profile(kind: string?, u: number): number
	if kind == "Crescent" then
		-- Thin where the blade entered, full near the leading edge, sharp at the tip
		return sin(math.pi * u ^ 1.5) ^ 0.8
	end
	return 1
end

function Arc.Set(self: any, frame: CFrame, radius: number, from: number, to: number, width: number, opacity: number)
	local span = to - from
	local count = math.clamp(math.ceil(abs(span) / 1.6), 2, SEGMENTS)
	local part = span / count
	local bend = 4 / 3 * tan(part / 4) * radius
	self.Host.CFrame = frame
	local nodes = self.Nodes
	for index = 0, count do
		local angle = from + part * index
		-- X of each node runs along the curve, which is what bends the beams
		nodes[index + 1].CFrame = CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(0, math.pi, 0)
	end
	local clear = 1 - math.clamp(opacity, 0, 1)
	local solid = NumberSequence.new(clear)
	local faint = NumberSequence.new(1 - (1 - clear) * 0.55)
	for index = 1, SEGMENTS do
		local core, glow = self.Core[index], self.Glow[index]
		local shown = index <= count and opacity > 0.01
		if core.Enabled ~= shown then
			core.Enabled = shown
			glow.Enabled = shown
		end
		if shown then
			local first = width * profile(self.Profile, (index - 1) / count)
			local last = width * profile(self.Profile, index / count)
			core.CurveSize0, core.CurveSize1 = bend, bend
			glow.CurveSize0, glow.CurveSize1 = bend, bend
			core.Width0, core.Width1 = first, last
			glow.Width0, glow.Width1 = (first + 0.1) * self.GlowWidth, (last + 0.1) * self.GlowWidth
			core.Transparency = solid
			glow.Transparency = faint
		end
	end
end

function Arc.Release(self: any)
	live -= 1
	for index = 1, SEGMENTS do
		self.Core[index].Enabled = false
		self.Glow[index].Enabled = false
	end
	table.insert(free, self)
end

function Arc.count(): number
	return live
end

return Arc
