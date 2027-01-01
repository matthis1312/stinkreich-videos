--!nonstrict
-- Writes parts to JSON for the preview renderer (tests/render).
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Paper = require("./Paper")

local Export = {}
local Hues = Paper.Hues

local function round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end

-- state: "painted" or "sketch"; returns nil when the part cannot be seen
local function look(part, state, painted)
	local base, kind = table.unpack(string.split(part.Name, "_"))
	local color, clear = part.Color, part.Transparency
	if painted then
		if kind == "Sketch" then
			return nil
		end
	elseif state == "sketch" then
		if kind == "Patch" or kind == "Bloom" then
			return nil
		elseif kind == "Leaf" then
			clear = 0.72
		end
		if base ~= "Ink" and base ~= "Always" then
			color = Hues.sketch(color)
		end
	end
	return color, clear
end

-- Every visible part below `roots`, as [shape, x y z, r00..r22, sx sy sz, r g b, clear, shadow, neon]
function Export.parts(roots, state)
	local list = {}
	local function visit(instance, painted)
		if instance:IsA("BasePart") then
			if instance.Transparency < 0.98 then
				local color, clear = look(instance, state, painted)
				if color then
					local shape = 0
					if instance.ClassName == "WedgePart" then
						shape = 1
					elseif instance.ClassName == "CornerWedgePart" then
						shape = 4
					elseif instance:FindFirstChildOfClass("SpecialMesh") then
						shape = 3
					elseif instance.Shape.Name == "Cylinder" then
						shape = 2
					elseif instance.Shape.Name == "Ball" then
						shape = 3
					end
					local x, y, z, a, b, c, d, e, f, g, h, i = instance.CFrame:GetComponents()
					local s = instance.Size
					local neon = instance.Material.Name == "Neon" and (painted or state ~= "sketch")
					table.insert(list, {
						shape, round(x), round(y), round(z), round(a), round(b), round(c), round(d), round(e), round(f), round(g), round(h), round(i),
						round(s.X), round(s.Y), round(s.Z), round(color.R), round(color.G), round(color.B), round(clear),
						if instance.CastShadow then 1 else 0, if neon then 1 else 0,
					})
				end
			end
		end
		for _, child in instance:GetChildren() do
			visit(child, painted)
		end
	end
	for _, root in roots do
		visit(root, state ~= "sketch")
	end
	return list
end

function Export.write(path, data)
	fs.writeFile(path, serde.encode("json", data))
end

return Export
