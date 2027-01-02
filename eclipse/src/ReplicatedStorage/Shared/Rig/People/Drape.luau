--!strict
--[[
	Drape
	A body is a handful of ellipsoids. Whatever is worn on it - collars, belts, buttons, the
	features of a face - asks here where the surface is, so that it lies on the cloth and
	neither floats nor sinks in.

	  local at = Drape.over({ { { 0, 1, 0 }, { 1.3, 1.2, 0.9 } } })
	  local position, angles = at(0.2, 1.1, 0.02)     x, y seen from the front, lift off the skin
]]

export type Spot = { number }
export type Shape = { Spot }

local Drape = {}

local deg, sqrt, max = math.deg, math.sqrt, math.max

-- Returns a function (x, y, lift, roll) -> position, angles for the front of the shapes.
-- `roll` turns a piece around the direction it faces.
function Drape.over(shapes: { Shape }): (x: number, y: number, lift: number?, roll: number?) -> (Spot, Spot)
	return function(x: number, y: number, lift: number?, roll: number?): (Spot, Spot)
		local deep, nx, ny, nz = 0, 0, 0, 1
		for _, shape in shapes do
			local at, size = shape[1], shape[2]
			local a, b, c = size[1] / 2, size[2] / 2, size[3] / 2
			local u, v = (x - at[1]) / a, (y - at[2]) / b
			local rest = 1 - u * u - v * v
			if rest > 0 then
				local reach = c * sqrt(rest) - at[3]
				if reach > deep then
					deep = reach
					nx, ny, nz = u / a, v / b, sqrt(rest) / c
				end
			end
		end
		local length = max(sqrt(nx * nx + ny * ny + nz * nz), 1e-4)
		nx, ny, nz = nx / length, ny / length, nz / length
		local off = lift or 0
		local pitch, yaw = math.atan2(ny, nz), -math.asin(math.clamp(nx, -1, 1))
		-- Turned both ways a piece would lean; this keeps its lower edge level
		local level = -math.atan(math.tan(pitch) * math.sin(yaw))
		return { x + nx * off, y + ny * off, -(deep + nz * off) }, { deg(pitch), deg(yaw), deg(level) + (roll or 0) }
	end
end

return Drape
