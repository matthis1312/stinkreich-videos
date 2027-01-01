--!nonstrict
--[[
	Radiance
	Last step of building a region: makes its lamps stronger and marks everything that
	glows, so that Controllers/Glow can put light around it. Nothing is moved or added.

	"WorldLight"  a lamp
	"GlowSource"  a glowing part without a lamp beside it
]]
local Radiance = {}

local STRENGTH, REACH, LONGEST = 1.45, 1.3, 60
local CELL = 12 -- one source per cell: a wall of small panes is a single glow
local BESIDE = 9
local CROWD = 24 -- lamps this close together share the extra strength

function Radiance.apply(folder: Instance)
	local lamps: { { Light: any, Spot: Vector3 } } = {}
	local cells: { [Vector3]: { Part: BasePart, Size: number } } = {}
	for _, item in folder:GetDescendants() do
		if item:IsA("Light") then
			if item.Parent:IsA("BasePart") then
				table.insert(lamps, { Light = item, Spot = item.Parent.Position })
			end
		elseif item:IsA("BasePart") and item.Material == Enum.Material.Neon and item.Transparency < 0.6 and math.max(item.Color.R, item.Color.G, item.Color.B) > 0.4 then
			local spot, size = item.Position, item.Size.Magnitude
			local key = Vector3.new(spot.X // CELL, spot.Y // CELL, spot.Z // CELL)
			local best = cells[key]
			if not best or size > best.Size then
				cells[key] = { Part = item, Size = size }
			end
		end
	end
	for _, lamp in lamps do
		local company = 0
		for _, other in lamps do
			if other ~= lamp and (other.Spot - lamp.Spot).Magnitude < CROWD then
				company += 1
			end
		end
		local light = lamp.Light
		light.Brightness *= 1 + (STRENGTH - 1) / (1 + company)
		light.Range = math.max(light.Range, math.min(light.Range * (1 + (REACH - 1) / (1 + company)), LONGEST))
		light:AddTag("WorldLight")
	end
	for _, source in cells do
		local beside = false
		for _, lamp in lamps do
			if (lamp.Spot - source.Part.Position).Magnitude < BESIDE then
				beside = true
				break
			end
		end
		if not beside then
			source.Part:AddTag("GlowSource")
		end
	end
end

-- Things to find and use: their light is marked, so halos go to them before any decoration.
function Radiance.interest(folder: Instance)
	for _, item in folder:GetDescendants() do
		if item:IsA("Light") then
			item:SetAttribute("Interest", true)
			item:AddTag("WorldLight")
		end
	end
end

return Radiance
