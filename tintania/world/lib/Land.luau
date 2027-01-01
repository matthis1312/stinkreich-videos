--!nonstrict
--[[
	Land
	The ground of one district: sheets of paper lying on top of each other, like a relief
	map. Every sheet is a handful of overlapping discs with a pen line around it. A step from
	one sheet to the next is low enough to walk up.

	Land remembers every sheet, so that things can be placed exactly on the ground:
	land:height(x, z).
]]
local roblox = require("@lune/roblox")
local Paper = require("./Paper")

local CFrame, Vector3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local FLAT = CFrame.Angles(0, 0, math.pi / 2)

local Land = {}
Land.__index = Land

Land.Step = 1.5
Land.All = {}

function Land.new(name, parent)
	local folder = Paper.folder(name, parent)
	local self = setmetatable({ Name = name, Folder = folder, Sheets = {} }, Land)
	table.insert(Land.All, self)
	return self
end

local function disc(folder, name, x, top, z, radius, thickness, color)
	local part = Paper.rawPart("Part", name, folder, CFrame.new(x, top - thickness / 2, z) * FLAT, Vector3.new(thickness, radius * 2, radius * 2), color)
	part.Shape = Enum.PartType.Cylinder
	return part
end

--[[
	discs: { { x, z, radius } ... }, top: height of its surface.
	options: Thickness (Step), Line = false leaves out the pen line, Name,
	  Solid = false for water: nobody can stand on it, and nothing is placed on it
]]
function Land:sheet(top, discs, color, options)
	options = options or {}
	local thickness = options.Thickness or Land.Step
	for index, entry in discs do
		local x, z, radius = entry[1], entry[2], entry[3]
		local part = disc(self.Folder, options.Name or "Ground", x, top, z, radius, thickness, color)
		if options.Solid == false then
			part.CanCollide = false
			part.CanQuery = false
			part.CastShadow = false
		else
			table.insert(self.Sheets, { X = x, Z = z, R = radius, Top = top })
		end
		if options.Line ~= false then
			local line = disc(self.Folder, "Ink", x, top - thickness + 0.14, z, radius + 0.42, 0.14, Paper.Hues.Ink)
			line.CanCollide = false
			line.CanQuery = false
			line.CastShadow = false
		end
		if index > 40 then
			error("too many discs in a sheet")
		end
	end
end

-- A flat slab, for quays and terraces.
function Land:slab(cframe, size, color, name)
	local part = Paper.rawPart("Part", name or "Ground", self.Folder, cframe, size, color)
	table.insert(self.Sheets, { Frame = cframe:Inverse(), Size = size, Top = cframe.Position.Y + size.Y / 2 })
	return part
end

-- A hill of `count` sheets that shrink from `discs` by `shrink` studs each. Returns its top.
function Land:hill(base, discs, count, shrink, from, to, drift)
	local top = base
	for level = 1, count do
		local sheet = {}
		for _, entry in discs do
			local radius = entry[3] - shrink * (level - 1)
			if radius > 1.5 then
				table.insert(sheet, {
					entry[1] + (if drift then drift.X * (level - 1) else 0),
					entry[2] + (if drift then drift.Z * (level - 1) else 0),
					radius,
				})
			end
		end
		if #sheet == 0 then
			break
		end
		top = base + level * Land.Step
		self:sheet(top, sheet, from:Lerp(to, (level - 1) / math.max(count - 1, 1)))
	end
	return top
end

-- The underside of an island that floats: sheets that get smaller and smaller.
function Land:root(top, discs, colors, height)
	local count = #colors
	for level = 1, count do
		local sheet = {}
		for _, entry in discs do
			local shrink = 1 - ((level - 1) / count) ^ 1.25 * 0.94 - 0.05
			table.insert(sheet, { entry[1], entry[2], entry[3] * shrink })
		end
		self:sheet(top - (level - 1) * height / count, sheet, colors[level], { Thickness = height / count, Name = "Strata", Line = level > 1 })
	end
end

-- The layers below an island, seen at its cliffs.
function Land:strata(top, bottom, discs, colors, inset)
	local count = #colors
	local thickness = (top - bottom) / count
	for level = 1, count do
		local sheet = {}
		for _, entry in discs do
			table.insert(sheet, { entry[1], entry[2], math.max(entry[3] - (if level % 2 == 0 then inset else 0) - level * 0.35, 1) })
		end
		self:sheet(top - (level - 1) * thickness, sheet, colors[level], { Thickness = thickness, Name = "Strata", Line = level > 1 })
	end
end

-- Height of the ground at a place, or nil beside the land. `below` ignores everything higher.
function Land:height(x, z, below)
	local best
	for _, sheet in self.Sheets do
		local top = sheet.Top
		if (not best or top > best) and (not below or top <= below) then
			local inside
			if sheet.Size then
				local p = sheet.Frame * Vector3.new(x, top, z)
				inside = math.abs(p.X) <= sheet.Size.X / 2 and math.abs(p.Z) <= sheet.Size.Z / 2
			else
				inside = (x - sheet.X) ^ 2 + (z - sheet.Z) ^ 2 <= sheet.R ^ 2
			end
			if inside then
				best = top
			end
		end
	end
	return best
end

-- True when the ground is level everywhere within `radius`.
function Land:level(x, z, radius)
	local height = self:height(x, z)
	if not height then
		return false
	end
	for index = 1, 8 do
		local angle = index * math.pi / 4
		if self:height(x + math.cos(angle) * radius, z + math.sin(angle) * radius) ~= height then
			return false
		end
	end
	return true, height
end

return Land
