--!nonstrict
--[[
	Stage
	Puts the models of the kits into the map. One stage per district: it knows the ground,
	gives every paintable thing its id, and keeps a list of what stands where, so that
	nothing ends up inside something else.

		stage:put("House", x, z, { In = "Buildings", Hue = "Blue", Need = 2, Foot = 8 }, draw)
]]
local roblox = require("@lune/roblox")
local Dice = require("./Dice")
local Land = require("./Land")
local Paper = require("./Paper")

local Instance = roblox.Instance
local CFrame, Vector3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local FLAT = CFrame.Angles(0, 0, math.pi / 2)

local Stage = {}
Stage.__index = Stage

Stage.Roots = {}
Stage.All = {}
Stage.Problems = {}

for _, name in { "Map", "Buildings", "Environment", "InteractiveObjects", "SpawnLocations" } do
	Stage.Roots[name] = Paper.folder(name)
end

function Stage.new(id, seed, patch)
	local self = setmetatable({
		Id = id,
		Dice = Dice.new(seed),
		Land = Land.new(id, Stage.Roots.Map),
		Patch = patch, -- colour that spreads around painted things
		Folders = {},
		Items = {},
		Number = 0,
	}, Stage)
	self.Land.Folder:SetAttribute("District", id)
	table.insert(Stage.All, self)
	return self
end

function Stage:folder(root)
	if not self.Folders[root] then
		self.Folders[root] = Paper.folder(self.Id, Stage.Roots[root])
	end
	return self.Folders[root]
end

local function problem(text, ...)
	table.insert(Stage.Problems, string.format(text, ...))
end

--[[
	kind: what it is, also its name. Options besides those of Paper.pen:
	  In      Buildings, Environment (default) or InteractiveObjects
	  Y       height; left out, it stands on the ground (Below = not on anything higher)
	  Yaw     degrees; 0 looks north (−Z). Face = { x, z } looks at a place instead
	  Foot    radius it needs for itself, 0 = may overlap with others
	  Patch   radius of the colour around it, false = none
	  Tone    the hue of something that is only decoration
	draw(pen, dice) draws it.
]]
function Stage:put(kind, x, z, options, draw)
	local y = options.Y or self.Land:height(x, z, options.Below)
	if not y then
		problem("%s: %s at %d, %d has no ground", self.Id, kind, x, z)
		y = 0
	end
	local yaw = math.rad(options.Yaw or 0)
	if options.Face then
		yaw = math.atan2(x - options.Face[1], z - options.Face[2])
	end
	local foot = options.Foot or 2
	if foot > 0 then
		for _, other in self.Items do
			local gap = math.sqrt((x - other.X) ^ 2 + (z - other.Z) ^ 2) - foot - other.Foot
			if gap < 0 and math.abs(y - other.Y) < 12 then
				problem("%s: %s at %d, %d is %.1f studs inside %s at %d, %d", self.Id, kind, x, z, -gap, other.Kind, other.X, other.Z)
			end
		end
		table.insert(self.Items, { Kind = kind, X = x, Y = y, Z = z, Foot = foot })
	end

	options.Kind = kind
	options.Attributes = options.Attributes or {}
	options.Attributes.District = self.Id
	if options.Hue then
		self.Number += 1
		options.Attributes.Id = string.format("%s%02d", self.Id, self.Number)
	end
	local pen = Paper.pen(kind, self:folder(options.In or "Environment"), CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0), options)
	pen.Hue = options.Hue or options.Tone or pen.Hue
	draw(pen, self.Dice)

	if options.Hue and options.Patch ~= false and not options.Y then
		-- As large as the level ground around it allows
		local reach = options.Patch or (foot + 3)
		while reach > 2 and not self.Land:level(x, z, reach) do
			reach -= 1
		end
		if reach > 2 then
			pen.S = 1
			-- A different height for each patch, so that two of them never flicker
			pen:patch(reach, self.Patch, Vector3.new(0, (self.Number % 9) * 0.012, 0))
		end
	end
	if not options.Hue and options.In ~= "InteractiveObjects" then
		Stage.plain(pen)
	end
	return pen.Model, pen
end

-- Decoration needs no handle: one invisible part less for each
function Stage.plain(pen)
	pen.Model.PrimaryPart = nil
	pen.Root:Destroy()
	Paper.Count -= 1
end

-- A way across the ground: points { x, z }, drawn as flat strips with round corners.
function Stage:road(points, width, color, y)
	local folder = self.Land.Folder
	local function flat(part)
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		return part
	end
	for index, point in points do
		local top = (y or self.Land:height(point[1], point[2]) or 0) + 0.1
		local cap = flat(Paper.rawPart("Part", "Ground", folder, CFrame.new(point[1], top - 0.1, point[2]) * FLAT, Vector3.new(0.2, width, width), color))
		cap.Shape = Enum.PartType.Cylinder
		local nextPoint = points[index + 1]
		if nextPoint then
			local a, b = Vector3.new(point[1], top - 0.1, point[2]), Vector3.new(nextPoint[1], top - 0.1, nextPoint[2])
			flat(Paper.rawPart("Part", "Ground", folder, CFrame.lookAt((a + b) / 2, b), Vector3.new(width, 0.2, (b - a).Magnitude), color))
		end
	end
end

-- Something flat on the ground that never changes: ink lines of a doodle.
function Stage:doodle(x, z, yaw, draw)
	local y = self.Land:height(x, z) or 0
	local pen = Paper.pen("Doodle", self:folder("Environment"), CFrame.new(x, y + 0.02, z) * CFrame.Angles(0, math.rad(yaw), 0), {})
	draw(pen, self.Dice)
	Stage.plain(pen)
end

-- A torn page to find. `y` counts from the ground there, or from 0 with `exact`.
function Stage:sketch(x, y, z, exact)
	self.Sketches = (self.Sketches or 0) + 1
	local base = if exact then 0 else self.Land:height(x, z) or 0
	local pen = Paper.pen("Sketch", self:folder("InteractiveObjects"), CFrame.new(x, base + y, z), {
		Attributes = { District = self.Id, Id = string.format("%s_%d", self.Id, self.Sketches) },
	})
	pen.Model:AddTag("LostSketch")
	local page = pen:group("Page", CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(12), 0, math.rad(8)), {})
	local cream = roblox.Color3.fromRGB(255, 252, 240)
	page:block("Always", Vector3.new(0, 0, 0), Vector3.new(2.2, 2.9, 0.12), cream)
	page:block("Always", CFrame.new(1.16, 0.3, 0.1) * CFrame.Angles(0, 0.5, 0), Vector3.new(0.5, 2.3, 0.1), roblox.Color3.fromRGB(240, 232, 214))
	for index = 1, 3 do
		page:block("Ink", CFrame.new(-0.1, 0.9 - index * 0.5, -0.08) * CFrame.Angles(0, 0, math.rad(index * 7 - 12)), Vector3.new(1.5 - index * 0.2, 0.09, 0.06))
	end
	page:wheel("Ink", CFrame.new(-0.5, 0.94, -0.07), 0.3, 0.06)
	page:wheel("Always", CFrame.new(-0.5, 0.94, -0.09), 0.21, 0.06, roblox.Color3.fromRGB(255, 204, 52))
	page:block("Ink", CFrame.new(0.4, -1, -0.08) * CFrame.Angles(0, 0, 0.5), Vector3.new(0.8, 0.09, 0.06))
	pen:point("Light", Vector3.zero)
end

-- A puddle of ink. The Blots crawl out of it.
function Stage:puddle(x, z, size)
	local y = self.Land:height(x, z) or 0
	local pen = Paper.pen("Puddle", self:folder("InteractiveObjects"), CFrame.new(x, y, z), { Attributes = { District = self.Id } })
	pen.Model:AddTag("Puddle")
	pen:disc("Ink", Vector3.new(0, 0.05, 0), size, 0.14)
	for index = 1, 6 do
		local angle = index * 1.05 + x
		pen:disc("Ink", Vector3.new(math.cos(angle) * size * 0.94, 0.05, math.sin(angle) * size * 0.94), size * (0.2 + (index % 3) * 0.1), 0.13)
	end
	pen:egg("Fix", CFrame.new(-size * 0.3, 0.12, -size * 0.3) * CFrame.Angles(0, 0.6, 0), Vector3.new(size * 0.6, 0.06, size * 0.22), roblox.Color3.fromRGB(128, 118, 168))
	table.insert(self.Items, { Kind = "Puddle", X = x, Y = y, Z = z, Foot = size })
end

-- Where a traveller arrives. The first one of the map is where players join.
function Stage:arrival(x, z, face, y)
	local height = y or self.Land:height(x, z)
	local first = self.Id == "Village"
	local part = Instance.new(if first then "SpawnLocation" else "Part")
	part.Name = if first then "SpawnLocation" else "Arrival_" .. self.Id
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.new(14, 1, 10)
	part.CFrame = CFrame.lookAt(Vector3.new(x, height + 0.5, z), Vector3.new(face[1], height + 0.5, face[2]))
	part:SetAttribute("District", self.Id)
	if first then
		part.Neutral = true
		part.Duration = 0
	end
	part.Parent = Stage.Roots.SpawnLocations
end

return Stage
