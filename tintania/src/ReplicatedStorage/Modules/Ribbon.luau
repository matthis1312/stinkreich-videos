--!nonstrict
--[[
	Ribbon
	The path of a stream: a smooth curve through the points P1, P2 ... of its model, the same
	one the map was drawn with.

		local ribbon = Ribbon.of(model)          nil if the points have not arrived yet
		Ribbon.at(ribbon, 12)                    the point 12 studs along it, and the direction
		Ribbon.nearest(ribbon, position)         { At, S } of the closest point
		Ribbon.boxes(ribbon)                     boxes that follow the curve, for aiming
]]
local Ribbon = {}

export type Spot = { At: Vector3, S: number }
export type Path = { Points: { Spot }, Length: number, Width: number }

local FINE = 14 -- pieces between two points

local function curve(points: { Vector3 }, t: number): Vector3
	local count = #points - 1
	local index = math.clamp(math.floor(t * count) + 1, 1, count)
	local u = t * count - (index - 1)
	local p1, p2 = points[index], points[index + 1]
	local p0, p3 = points[index - 1] or (p1 * 2 - p2), points[index + 2] or (p2 * 2 - p1)
	return (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u ^ 2 + (p1 * 3 - p0 - p2 * 3 + p3) * u ^ 3) * 0.5
end

function Ribbon.of(model: Model): Path?
	local points: { Vector3 } = {}
	while true do
		local point = model:FindFirstChild("P" .. (#points + 1), true)
		if not point then
			break
		end
		table.insert(points, (point :: Attachment).WorldPosition)
	end
	if #points < 2 then
		return nil
	end
	local path: Path = { Points = {}, Length = 0, Width = model:GetAttribute("Width") or 5 }
	local count = (#points - 1) * FINE
	local last = curve(points, 0)
	for index = 0, count do
		local point = curve(points, index / count)
		path.Length += (point - last).Magnitude
		table.insert(path.Points, { At = point, S = path.Length })
		last = point
	end
	return path
end

function Ribbon.at(path: Path, s: number): (Vector3, Vector3)
	local points = path.Points
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		if s <= b.S or index == #points - 1 then
			local share = math.clamp((s - a.S) / math.max(b.S - a.S, 0.001), 0, 1)
			return a.At:Lerp(b.At, share), (b.At - a.At).Unit
		end
	end
	return points[1].At, Vector3.zAxis
end

function Ribbon.nearest(path: Path, position: Vector3): (Spot, number)
	local best, closest = path.Points[1], math.huge
	for _, point in path.Points do
		local gap = (position - point.At).Magnitude
		if gap < closest then
			best, closest = point, gap
		end
	end
	return best, closest
end

function Ribbon.boxes(path: Path): { { Frame: CFrame, Half: Vector3 } }
	local list = {}
	local count = math.max(1, math.round(path.Length / 7))
	local last = Ribbon.at(path, 0)
	for index = 1, count do
		local point = Ribbon.at(path, path.Length * index / count)
		table.insert(list, {
			Frame = CFrame.lookAt((last + point) / 2, point),
			Half = Vector3.new(path.Width / 2 + 0.6, 0.8, (point - last).Magnitude / 2 + 0.4),
		})
		last = point
	end
	return list
end

return Ribbon
