--!nonstrict
--[[
	Paper
	The drawing tools of the map. Everything in Tintania is cut out of paper: flat discs,
	strips and folded wedges with a pen line around them.

		local pen = Paper.pen("Flower", folder, CFrame.new(x, y, z), { Hue = "Red", Need = 1 })
		pen:rod("Fix", Vector3.zero, Vector3.new(0, 4, 0), 0.2, GREEN)
		pen:wheel("Main", CFrame.new(0, 4.5, 0), 1.4, 0.3)

	The first argument of every drawing call is the role of the part (see Hues). It becomes
	the name of the part, because the game repaints parts by their name. A second word after
	an underscore tells what the part does:
	  _Leaf    stands for something that grows: a ghost before, solid afterwards
	  _Sketch  only there while the object is not painted
	  _Bloom   only there once it is painted
]]
local roblox = require("@lune/roblox")
local Load = require("./Load")

local Hues = Load.module("ReplicatedStorage/Configurations/Hues")

local Instance = roblox.Instance
local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local Paper = {}
Paper.Count = 0
Paper.Hues = Hues

local SMOOTH = Enum.SurfaceType.Smooth
local PAPER = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder that lies like a coin
local FRONT = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder that faces the viewer like a wheel

local Pen = {}
Pen.__index = Pen

local function frameOf(at)
	return if typeof(at) == "CFrame" then at else CFrame.new(at)
end
Paper.frameOf = frameOf

function Paper.folder(name, parent)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function rawPart(class, name, parent, cframe, size, color)
	local part = Instance.new(class)
	part.Name = name
	part.Anchored = true
	part.CanTouch = false
	part.TopSurface = SMOOTH
	part.BottomSurface = SMOOTH
	part.Material = PAPER
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Parent = parent
	Paper.Count += 1
	return part
end
Paper.rawPart = rawPart

--[[
	Starts a model. `at` is where it stands. Options:
	  Hue, Need     what it takes to paint it (splashes of every colour it is mixed from)
	  Choices       hues it may have in later rounds, "Red,Orange"
	  Kind          what the sketchbook calls it
	  Fn            its power: Bounce, Grow, Stream, Lift, Rush, Float, Glow, Creature...
	  Keep          never fades again
	  Scale         1 = as drawn
	  Attributes    anything else
	Without a hue the model is plain decoration.
]]
function Paper.pen(name, parent, at, options)
	options = options or {}
	local model = Instance.new("Model")
	model.Name = name
	local self = setmetatable({
		Model = model,
		At = frameOf(at),
		Hue = options.Hue or "Red",
		Solid = false,
		Shadow = true,
		S = options.Scale or 1,
	}, Pen)
	local root = rawPart("Part", "Root", model, self.At, Vector3.new(1, 1, 1), Hues.Paper)
	root.Transparency = 1
	root.CanCollide = false
	root.CanQuery = false
	root.CastShadow = false
	model.PrimaryPart = root
	self.Root = root
	if options.Hue then
		model:AddTag("Paintable")
		model:SetAttribute("Hue", options.Hue)
		model:SetAttribute("Need", options.Need or 1)
		model:SetAttribute("Kind", options.Kind or name)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	for _, key in { "Choices", "Fn", "Keep" } do
		if options[key] ~= nil then
			model:SetAttribute(key, options[key])
		end
	end
	for key, value in options.Attributes or {} do
		model:SetAttribute(key, value)
	end
	model.Parent = parent
	return self
end

-- A part of the model that moves on its own (a mill wheel, a head). It turns around `at`.
function Pen:group(name, at, attributes)
	local model = Instance.new("Model")
	model.Name = name
	local hub = rawPart("Part", "Hub", model, self.At * self:_scaled(frameOf(at)), Vector3.new(0.4, 0.4, 0.4), Hues.Paper)
	hub.Transparency = 1
	hub.CanCollide = false
	hub.CanQuery = false
	hub.CastShadow = false
	model.PrimaryPart = hub
	for key, value in attributes or {} do
		model:SetAttribute(key, value)
	end
	model.Parent = self.Model
	return setmetatable({ Model = model, Root = hub, At = hub.CFrame, Hue = self.Hue, Solid = false, Shadow = self.Shadow, S = self.S }, Pen)
end

function Pen:_scaled(cframe)
	if self.S == 1 then
		return cframe
	end
	return (cframe - cframe.Position) + cframe.Position * self.S
end

function Pen:_part(class, role, cframe, size, color)
	local base, kind = table.unpack(string.split(role, "_"))
	local shown = Hues.color(base, self.Hue, color or Hues.Paper)
	local part = rawPart(class, role, self.Model, self.At * self:_scaled(cframe), size * self.S, shown)
	local solid = self.Solid and kind ~= "Sketch" and kind ~= "Bloom"
	part.CanCollide = solid
	part.CanQuery = solid
	-- The shadow of a small part is never seen, but it costs as much as any other
	part.CastShadow = self.Shadow and base ~= "Ink" and kind ~= "Sketch" and math.max(part.Size.X, part.Size.Y, part.Size.Z) >= 1.6
	if base == "Glow" or base == "Shine" then
		part.Material = NEON
		part.CastShadow = false
	end
	return part
end

--------------------------------------------------------------------------------
-- SHAPES. Positions and frames are relative to the model.
--------------------------------------------------------------------------------
function Pen:block(role, at, size, color)
	return self:_part("Part", role, frameOf(at), size, color)
end

-- A coin lying flat. `at` is the middle of its height.
function Pen:disc(role, at, radius, height, color)
	local part = self:_part("Part", role, frameOf(at) * FLAT, Vector3.new(height, radius * 2, radius * 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A wheel that faces the front (−Z) of `at`.
function Pen:wheel(role, at, radius, depth, color)
	local part = self:_part("Part", role, frameOf(at) * FRONT, Vector3.new(depth, radius * 2, radius * 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A round stick from a to b.
function Pen:rod(role, a, b, radius, color)
	local offset = b - a
	local part = self:_part("Part", role, CFrame.lookAt((a + b) / 2, b, if math.abs(offset.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis) * FRONT, Vector3.new(offset.Magnitude, radius * 2, radius * 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A flat strip from a to b, `up` is the direction its broad side faces.
function Pen:strip(role, a, b, width, thickness, color, up)
	local offset = b - a
	local side = up or (if math.abs(offset.Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis)
	return self:_part("Part", role, CFrame.lookAt((a + b) / 2, b, side), Vector3.new(width, thickness, offset.Magnitude), color)
end

function Pen:ball(role, at, radius, color)
	local part = self:_part("Part", role, frameOf(at), Vector3.one * radius * 2, color)
	part.Shape = Enum.PartType.Ball
	return part
end

-- A ball squeezed to `size`.
function Pen:egg(role, at, size, color)
	local part = self:_part("Part", role, frameOf(at), size, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- A folded wedge: the tall side is at +Z, the slope falls towards −Z.
function Pen:wedge(role, at, size, color)
	return self:_part("WedgePart", role, frameOf(at), size, color)
end

-- An upright triangle facing the front: two wedges back to back. `at` is the middle of its base.
function Pen:triangle(role, at, width, height, depth, color)
	local frame = frameOf(at)
	for side = -1, 1, 2 do
		self:wedge(role, frame * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, side * -math.pi / 2, 0), Vector3.new(depth, height, width / 2), color)
	end
end

-- A gabled roof over a box; its ridge runs along Z.
function Pen:roof(role, at, width, height, length, color)
	local frame = frameOf(at)
	for side = -1, 1, 2 do
		self:wedge(role, frame * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, side * -math.pi / 2, 0), Vector3.new(length, height, width / 2), color)
	end
end

-- A ring of `count` strips around `at` (flat by default).
function Pen:hoop(role, at, radius, width, height, count, color, from, to)
	local frame = frameOf(at)
	local first, last = from or 0, to or math.pi * 2
	local step = (last - first) / count
	local long = 2 * (radius + width / 2) * math.tan(math.abs(step) / 2) + 0.02
	for index = 1, count do
		local angle = first + (index - 0.5) * step
		self:block(role, frame * CFrame.Angles(0, -angle, 0) * CFrame.new(radius, 0, 0), Vector3.new(width, height, long), color)
	end
end

-- A standing ring or arc facing the front; angles count from the right, counter-clockwise.
function Pen:arc(role, at, radius, width, depth, count, color, from, to)
	local frame = frameOf(at)
	local first, last = from or 0, to or math.pi * 2
	local step = (last - first) / count
	local long = 2 * (radius + width / 2) * math.tan(math.abs(step) / 2) + 0.02
	for index = 1, count do
		local angle = first + (index - 0.5) * step
		self:block(role, frame * CFrame.Angles(0, 0, angle) * CFrame.new(radius, 0, 0), Vector3.new(width, long, depth), color)
	end
end

-- The patch of colour that spreads on the ground when the object is painted.
function Pen:patch(radius, color, offset)
	local at = offset or Vector3.zero
	local lift = 0.05 + (self.Lift or 0)
	local solid, shadow = self.Solid, self.Shadow
	self.Solid, self.Shadow = false, false
	local part = self:disc("Fix_Patch", Vector3.new(at.X, at.Y + lift, at.Z), radius, 0.1, color)
	self.Solid, self.Shadow = solid, shadow
	return part
end

-- Runs `draw` with other settings: pen:with({ Solid = true }, function() ... end)
function Pen:with(settings, draw)
	local before = {}
	for key, value in settings do
		before[key] = self[key]
		self[key] = value
	end
	draw()
	for key in settings do
		self[key] = before[key]
	end
end

-- An invisible body to stand on or bump into.
function Pen:body(at, size, cylinder)
	local part = self:_part("Part", "Body", if cylinder then frameOf(at) * FLAT else frameOf(at), size, Hues.Paper)
	if cylinder then
		part.Shape = Enum.PartType.Cylinder
	end
	part.Transparency = 1
	part.CanCollide = true
	part.CanQuery = true
	part.CastShadow = false
	return part
end

-- A named point of the model, moves along when the model is moved in Studio.
function Pen:point(name, at)
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = self:_scaled(frameOf(at))
	attachment.Parent = self.Root
	return attachment
end

return Paper
