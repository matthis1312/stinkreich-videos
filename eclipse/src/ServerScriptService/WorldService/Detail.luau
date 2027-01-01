--!nonstrict
--[[
	Detail
	Marks the ornaments of a region: pebbles, rivets, mouldings, twigs, petals. Nobody can
	stand on them, they cast no shadow and give no light, so Controllers/Detail may leave
	them out as soon as they are too far away, for their size, to be made out.
]]
local Detail = {}

local LARGEST = 40 -- studs; anything longer is part of the landscape

local function ornament(part: BasePart): boolean
	if part.CanCollide or part.CastShadow or part.Transparency > 0.98 or part.Material == Enum.Material.Neon then
		return false
	end
	local size = part.Size
	if math.max(size.X, size.Y, size.Z) > LARGEST then
		return false
	end
	-- Parts that carry something (a light, smoke, a script's tag) stay
	for _, child in part:GetChildren() do
		if not child:IsA("SpecialMesh") then
			return false
		end
	end
	return #part:GetTags() == 0
end

function Detail.apply(folder: Instance): number
	local count = 0
	for _, item in folder:GetDescendants() do
		if item:IsA("BasePart") and ornament(item) then
			item:AddTag("Detail")
			count += 1
		end
	end
	return count
end

return Detail
