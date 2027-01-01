--!nonstrict
--[[
	Slash
	Works out the circle a blade describes during a clip, so the crescent of light drawn
	over a swing lies exactly where the steel went. Computed once per clip and weapon length.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Rig.Keys)
local Skeleton = require(ReplicatedStorage.Shared.Rig.Skeleton)

local Slash = {}

local SAMPLES = 11
local V3 = Vector3.new
local cache: { [string]: any } = {}

local function tips(clip: any, length: number): { Vector3 }
	local points = {}
	local pose, world = {}, {}
	local hand = if clip.Hand == "L" then "HandL" else "HandR"
	for index = 0, SAMPLES - 1 do
		local time = clip.Trail[1] + (clip.Trail[2] - clip.Trail[1]) * index / (SAMPLES - 1)
		table.clear(pose)
		Keys.sample(clip, time, pose)
		Skeleton.forward(Skeleton.Humanoid, CFrame.identity, pose, world)
		points[index + 1] = (world[hand] * Keys.Grip) * V3(0, length, 0)
	end
	return points
end

--[[
	Returns { Frame, Radius, Sweep, Straight, From, To } in the space of the root part.
	`Straight` is true for thrusts, where a crescent would be wrong.
]]
function Slash.path(clip: any, length: number): any
	local key = clip.Id .. math.floor(length * 2 + 0.5)
	local found = cache[key]
	if found then
		return found
	end
	local points = tips(clip, length)
	local travel, normal = 0, Vector3.zero
	for index = 2, #points do
		travel += (points[index] - points[index - 1]).Magnitude
		if index > 2 then
			normal += (points[index - 1] - points[index - 2]):Cross(points[index] - points[index - 1])
		end
	end
	local first, last = points[1], points[#points]
	local direct = (last - first).Magnitude
	local result = { From = first, To = last, Straight = true, Radius = 0, Sweep = 0, Frame = CFrame.identity }
	if normal.Magnitude > 0.4 and travel > 3 and (direct / travel < 0.965 or travel > 9) then
		local up = normal.Unit
		-- Least squares circle in the plane of the cut
		local middle = Vector3.zero
		for _, point in points do
			middle += point / #points
		end
		local axis = (first - middle)
		axis = (axis - up * axis:Dot(up)).Unit
		local side = up:Cross(axis)
		local sxx, sxy, syy, sxz, syz = 0, 0, 0, 0, 0
		for _, point in points do
			local d = point - middle
			local x, y = d:Dot(axis), d:Dot(side)
			local z = x * x + y * y
			sxx += x * x
			sxy += x * y
			syy += y * y
			sxz += x * z
			syz += y * z
		end
		local determinant = sxx * syy - sxy * sxy
		if math.abs(determinant) > 1e-4 then
			local cx = (sxz * syy - syz * sxy) / (2 * determinant)
			local cy = (syz * sxx - sxz * sxy) / (2 * determinant)
			local center = middle + axis * cx + side * cy
			local radius = 0
			for _, point in points do
				local d = point - center
				radius += (d - up * d:Dot(up)).Magnitude / #points
			end
			if radius < 16 then
				-- Angles grow with the cut; the frame looks at its start
				local look = first - center
				look = (look - up * look:Dot(up)).Unit
				local frame = CFrame.lookAlong(center, look, up)
				local sweep, before = 0, 0
				for index = 2, #points do
					local d = frame:VectorToObjectSpace(points[index] - center)
					local angle = math.atan2(-d.X, -d.Z)
					local change = (angle - before + math.pi) % (2 * math.pi) - math.pi
					sweep += change
					before = angle
				end
				if sweep > 0.5 then
					result.Straight = false
					result.Frame = frame
					result.Radius = radius
					result.Sweep = math.min(sweep, 6.1)
				end
			end
		end
	end
	cache[key] = result
	return result
end

return Slash
