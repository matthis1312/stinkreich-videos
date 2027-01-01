--!strict
--[[
	Extents
	How far a painted thing really reaches. Rings of warm air and patches of colour on the
	ground belong to the model, but nobody would call them the thing itself, so Roblox' own
	bounding box is too large. Server and client measure with this, so they always agree.

		local box = Extents.of(model)
		Extents.distance(box, position)   0 inside
		Extents.nearest(box, position)    the point of the thing that is closest
]]
export type Box = { Frame: CFrame, Half: Vector3 }

local Extents = {}

function Extents.of(model: Model): Box
	local pivot = model:GetPivot()
	local low, high: any = nil, nil
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local kind = string.match(item.Name, "_(%a+)$")
			if kind == "Bloom" or kind == "Patch" or item.Name == "Root" or item.Name == "Hub" then
				continue
			end
			local frame = pivot:ToObjectSpace(item.CFrame)
			local half = item.Size / 2
			local right, up, look = frame.RightVector * half.X, frame.UpVector * half.Y, frame.LookVector * half.Z
			local reach = Vector3.new(
				math.abs(right.X) + math.abs(up.X) + math.abs(look.X),
				math.abs(right.Y) + math.abs(up.Y) + math.abs(look.Y),
				math.abs(right.Z) + math.abs(up.Z) + math.abs(look.Z)
			)
			low = if low then (low :: any):Min(frame.Position - reach) else frame.Position - reach
			high = if high then (high :: any):Max(frame.Position + reach) else frame.Position + reach
		end
	end
	if not low then
		return { Frame = pivot, Half = Vector3.one }
	end
	return { Frame = pivot * CFrame.new((low + high) / 2), Half = (high - low) / 2 }
end

function Extents.nearest(box: Box, position: Vector3): Vector3
	local point = box.Frame:PointToObjectSpace(position)
	local half = box.Half
	return box.Frame:PointToWorldSpace(Vector3.new(
		math.clamp(point.X, -half.X, half.X),
		math.clamp(point.Y, -half.Y, half.Y),
		math.clamp(point.Z, -half.Z, half.Z)
	))
end

function Extents.distance(box: Box, position: Vector3): number
	return (Extents.nearest(box, position) - position).Magnitude
end

return Extents
