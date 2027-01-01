--!nonstrict
--!native
--!optimize 2
--[[
	Spatial queries for the emulator: ray casts and overlap tests against parts (uniform
	grid) and voxel terrain (ordered operation log evaluated on demand, so WriteVoxels,
	FillBlock, FillBall, FillCylinder and carving with Air all compose like in Roblox).
]]
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local Enum = roblox.Enum :: any

local Spatial = {}
local CELL = 24
local LARGE = 600

local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt

local function key(x, y, z)
	return (x + 2048) * 16777216 + (y + 2048) * 4096 + (z + 2048)
end

local function stateOf(workspace)
	local state = rawget(workspace, "__spatial")
	if not state then
		state = { cells = {}, large = {}, entries = {}, dirty = {}, terrain = { ops = {}, index = {}, version = 0 } }
		rawset(workspace, "__spatial", state)
	end
	return state
end
Spatial.stateOf = stateOf

local function shapeOf(part)
	local class = part.__c.name
	if class == "WedgePart" then
		return "wedge"
	elseif class == "CornerWedgePart" then
		return "corner"
	elseif class == "Part" then
		local shape = part.__p.Shape
		if shape then
			local name = shape.Name
			if name == "Ball" then
				return "ball"
			elseif name == "Cylinder" then
				return "cylinder"
			elseif name == "Wedge" then
				return "wedge"
			end
		end
	end
	return "block"
end

local function removeEntry(state, part)
	local entry = state.entries[part]
	if not entry then
		return
	end
	state.entries[part] = nil
	if entry.large then
		state.large[entry] = nil
		return
	end
	for _, cellKey in entry.keys do
		local cell = state.cells[cellKey]
		if cell then
			cell[entry] = nil
		end
	end
end

local function insertEntry(state, part)
	if part.__c.name == "Terrain" then
		return
	end
	local cframe = part.CFrame
	local size = part.Size
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
	local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
	local ex = abs(r00) * hx + abs(r01) * hy + abs(r02) * hz
	local ey = abs(r10) * hx + abs(r11) * hy + abs(r12) * hz
	local ez = abs(r20) * hx + abs(r21) * hy + abs(r22) * hz
	local entry = {
		part = part,
		shape = shapeOf(part),
		x = x, y = y, z = z,
		r00 = r00, r01 = r01, r02 = r02,
		r10 = r10, r11 = r11, r12 = r12,
		r20 = r20, r21 = r21, r22 = r22,
		hx = hx, hy = hy, hz = hz,
		ex = ex, ey = ey, ez = ez,
		keys = {},
	}
	state.entries[part] = entry
	local x0, x1 = floor((x - ex) / CELL), floor((x + ex) / CELL)
	local y0, y1 = floor((y - ey) / CELL), floor((y + ey) / CELL)
	local z0, z1 = floor((z - ez) / CELL), floor((z + ez) / CELL)
	if (x1 - x0 + 1) * (y1 - y0 + 1) * (z1 - z0 + 1) > LARGE then
		entry.large = true
		state.large[entry] = true
		return
	end
	for cx = x0, x1 do
		for cy = y0, y1 do
			for cz = z0, z1 do
				local cellKey = key(cx, cy, cz)
				local cell = state.cells[cellKey]
				if not cell then
					cell = {}
					state.cells[cellKey] = cell
				end
				cell[entry] = true
				table.insert(entry.keys, cellKey)
			end
		end
	end
end

function Spatial.add(workspace, part)
	stateOf(workspace).dirty[part] = true
end

function Spatial.remove(workspace, part)
	local state = stateOf(workspace)
	state.dirty[part] = nil
	removeEntry(state, part)
end

function Spatial.touch(workspace, part)
	local state = rawget(workspace, "__spatial")
	if state then
		state.dirty[part] = true
	end
end

local function refresh(state)
	if next(state.dirty) == nil then
		return
	end
	local dirty = state.dirty
	state.dirty = {}
	for part in dirty do
		removeEntry(state, part)
		insertEntry(state, part)
	end
end
Spatial.refresh = refresh

--------------------------------------------------------------------------------
-- Ray vs part (convex slab test in the part's local space)
--------------------------------------------------------------------------------
local function rayEntry(entry, ox, oy, oz, dx, dy, dz)
	local rx, ry, rz = ox - entry.x, oy - entry.y, oz - entry.z
	local lox = entry.r00 * rx + entry.r10 * ry + entry.r20 * rz
	local loy = entry.r01 * rx + entry.r11 * ry + entry.r21 * rz
	local loz = entry.r02 * rx + entry.r12 * ry + entry.r22 * rz
	local ldx = entry.r00 * dx + entry.r10 * dy + entry.r20 * dz
	local ldy = entry.r01 * dx + entry.r11 * dy + entry.r21 * dz
	local ldz = entry.r02 * dx + entry.r12 * dy + entry.r22 * dz
	local hx, hy, hz = entry.hx, entry.hy, entry.hz

	if entry.shape == "ball" then
		local radius = min(hx, hy, hz)
		local a = ldx * ldx + ldy * ldy + ldz * ldz
		local b = 2 * (lox * ldx + loy * ldy + loz * ldz)
		local c = lox * lox + loy * loy + loz * loz - radius * radius
		if c <= 0 then
			return nil
		end
		local disc = b * b - 4 * a * c
		if disc < 0 then
			return nil
		end
		local t = (-b - sqrt(disc)) / (2 * a)
		if t < 0 or t > 1 then
			return nil
		end
		return t, (lox + ldx * t) / radius, (loy + ldy * t) / radius, (loz + ldz * t) / radius
	end

	local tMin, tMax = -math.huge, math.huge
	local nx, ny, nz = 0, 0, 0
	local function plane(px, py, pz, d) -- dot(p, point) <= d
		local denominator = px * ldx + py * ldy + pz * ldz
		local distance = d - (px * lox + py * loy + pz * loz)
		if abs(denominator) < 1e-9 then
			return distance >= 0
		end
		local t = distance / denominator
		if denominator < 0 then
			if t > tMin then
				tMin = t
				nx, ny, nz = px, py, pz
			end
		elseif t < tMax then
			tMax = t
		end
		return true
	end
	if entry.shape == "cylinder" then
		hy = min(hy, hz)
		hz = hy
	end
	if not (plane(1, 0, 0, hx) and plane(-1, 0, 0, hx) and plane(0, 1, 0, hy) and plane(0, -1, 0, hy) and plane(0, 0, 1, hz) and plane(0, 0, -1, hz)) then
		return nil
	end
	if entry.shape == "wedge" then
		local length = sqrt(hy * hy + hz * hz)
		if not plane(0, hz / length, -hy / length, 0) then
			return nil
		end
	elseif entry.shape == "corner" then
		-- Peak above (+X, -Z): one slope falls towards -X, the other towards +Z
		local a, b = sqrt(hx * hx + hy * hy), sqrt(hy * hy + hz * hz)
		if not (plane(-hy / a, hx / a, 0, 0) and plane(0, hz / b, hy / b, 0)) then
			return nil
		end
	elseif entry.shape == "cylinder" then
		-- Octagonal approximation of the round cross-section
		local k = 0.70710678
		if not (plane(0, k, k, hy) and plane(0, k, -k, hy) and plane(0, -k, k, hy) and plane(0, -k, -k, hy)) then
			return nil
		end
	end
	if tMin > tMax or tMin < 0 or tMin > 1 then
		return nil
	end
	return tMin, nx, ny, nz
end

local function passes(part, params)
	local props = part.__p
	if props.CanQuery == false then
		return false
	end
	if params then
		if params.RespectCanCollide and props.CanCollide == false then
			return false
		end
		local set = params.__set
		if set then
			local inside = false
			local node = part
			while node do
				if set[node] then
					inside = true
					break
				end
				node = rawget(node, "__parent")
			end
			if params.FilterType.Name == "Include" then
				return inside
			end
			return not inside
		elseif params.FilterType and params.FilterType.Name == "Include" then
			return false
		end
	end
	return true
end
Spatial.passes = passes

--------------------------------------------------------------------------------
-- Terrain
--------------------------------------------------------------------------------
local TCELL = 32 -- voxels per coarse column cell

local function terrainAdd(workspace, op)
	local terrain = stateOf(workspace).terrain
	table.insert(terrain.ops, op)
	op.order = #terrain.ops
	terrain.version += 1
	for cx = floor(op.x0 / TCELL), floor(op.x1 / TCELL) do
		for cz = floor(op.z0 / TCELL), floor(op.z1 / TCELL) do
			local cellKey = (cx + 4096) * 8192 + (cz + 4096)
			local list = terrain.index[cellKey]
			if not list then
				list = {}
				terrain.index[cellKey] = list
			end
			table.insert(list, op)
		end
	end
end
Spatial.terrainAdd = terrainAdd

local function voxelAt(terrain, vx, vy, vz)
	local list = terrain.index[(floor(vx / TCELL) + 4096) * 8192 + (floor(vz / TCELL) + 4096)]
	if not list then
		return nil, 0
	end
	local material, occupancy = nil, 0
	for _, op in list do
		if vx >= op.x0 and vx <= op.x1 and vy >= op.y0 and vy <= op.y1 and vz >= op.z0 and vz <= op.z1 then
			if op.kind == "voxels" then
				local offset = ((vx - op.x0) * op.ny + (vy - op.y0)) * op.nz + (vz - op.z0)
				local filled = buffer.readu8(op.occ, offset)
				if filled == 0 then
					material, occupancy = nil, 0
				else
					material = op.palette[buffer.readu8(op.mat, offset)]
					occupancy = filled / 255
				end
			else
				local px, py, pz = (vx + 0.5) * 4, (vy + 0.5) * 4, (vz + 0.5) * 4
				local distance
				if op.kind == "ball" then
					local dx, dy, dz = px - op.x, py - op.y, pz - op.z
					distance = sqrt(dx * dx + dy * dy + dz * dz) - op.radius
				else
					local rx, ry, rz = px - op.x, py - op.y, pz - op.z
					local lx = op.r00 * rx + op.r10 * ry + op.r20 * rz
					local ly = op.r01 * rx + op.r11 * ry + op.r21 * rz
					local lz = op.r02 * rx + op.r12 * ry + op.r22 * rz
					if op.kind == "block" then
						distance = max(abs(lx) - op.hx, abs(ly) - op.hy, abs(lz) - op.hz)
					else
						distance = max(sqrt(lx * lx + lz * lz) - op.radius, abs(ly) - op.hy)
					end
				end
				local filled = 0.5 - distance / 4
				filled = if filled < 0 then 0 elseif filled > 1 then 1 else filled
				if filled > 0 then
					if op.carve then
						occupancy = min(occupancy, 1 - filled)
						if occupancy <= 0 then
							material = nil
						end
					else
						if filled >= 0.5 or occupancy <= 0 then
							material = op.material
						end
						occupancy = max(occupancy, filled)
					end
				end
			end
		end
	end
	if occupancy <= 0 then
		return nil, 0
	end
	return material, occupancy
end

function Spatial.voxelAt(workspace, vx, vy, vz)
	return voxelAt(stateOf(workspace).terrain, vx, vy, vz)
end

local WATER = Enum.Material.Water

-- Height of the water surface above a point that is inside water, otherwise nil.
function Spatial.waterAt(workspace, position)
	local terrain = stateOf(workspace).terrain
	local vx, vz = floor(position.X / 4), floor(position.Z / 4)
	local vy = floor((position.Y - 1) / 4)
	local material, occupancy = voxelAt(terrain, vx, vy, vz)
	if material ~= WATER then
		return nil
	end
	for _ = 1, 40 do
		local nextMaterial, nextOccupancy = voxelAt(terrain, vx, vy + 1, vz)
		if nextMaterial ~= WATER then
			break
		end
		vy += 1
		occupancy = nextOccupancy
	end
	return (vy + occupancy) * 4
end

local function terrainRay(terrain, ox, oy, oz, dx, dy, dz, ignoreWater, limit)
	if #terrain.ops == 0 then
		return nil
	end
	local length = sqrt(dx * dx + dy * dy + dz * dz)
	if abs(dx) < 1e-6 and abs(dz) < 1e-6 then
		-- Vertical: exact column walk
		local vx, vz = floor(ox / 4), floor(oz / 4)
		if dy < 0 then
			local bottom = oy + dy * limit
			for vy = floor(oy / 4), floor(bottom / 4), -1 do
				local material, occupancy = voxelAt(terrain, vx, vy, vz)
				if material and not (ignoreWater and material == WATER) then
					local surface = vy * 4 + occupancy * 4
					if surface <= oy and surface >= bottom then
						return (oy - surface) / -dy, 0, 1, 0, material
					end
				end
			end
		else
			for vy = floor(oy / 4), floor((oy + dy * limit) / 4) do
				local material, occupancy = voxelAt(terrain, vx, vy, vz)
				if material and occupancy > 0.4 and not (ignoreWater and material == WATER) then
					local surface = vy * 4
					if surface >= oy then
						return (surface - oy) / dy, 0, -1, 0, material
					end
				end
			end
		end
		return nil
	end
	local steps = max(1, math.ceil(length * limit / 1.5))
	for index = 0, steps do
		local t = limit * index / steps
		local x, y, z = ox + dx * t, oy + dy * t, oz + dz * t
		local vy = floor(y / 4)
		local material, occupancy = voxelAt(terrain, floor(x / 4), vy, floor(z / 4))
		if material and not (ignoreWater and material == WATER) then
			local above = voxelAt(terrain, floor(x / 4), vy + 1, floor(z / 4))
			if above or (y - vy * 4) <= occupancy * 4 then
				if index == 0 then
					return nil
				end
				return t, 0, 1, 0, material
			end
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Public queries
--------------------------------------------------------------------------------
function Spatial.raycast(workspace, origin, direction, params)
	local state = stateOf(workspace)
	refresh(state)
	local ox, oy, oz = origin.X, origin.Y, origin.Z
	local dx, dy, dz = direction.X, direction.Y, direction.Z
	local length = sqrt(dx * dx + dy * dy + dz * dz)
	if length < 1e-6 then
		return nil
	end
	local best, bestEntry, bnx, bny, bnz = 1.0000001, nil, 0, 0, 0
	local seen = {}
	local function test(entry)
		if seen[entry] then
			return
		end
		seen[entry] = true
		if passes(entry.part, params) then
			local t, nx, ny, nz = rayEntry(entry, ox, oy, oz, dx, dy, dz)
			if t and t < best then
				best, bestEntry, bnx, bny, bnz = t, entry, nx, ny, nz
			end
		end
	end
	for entry in state.large do
		test(entry)
	end
	-- Grid traversal
	local cx, cy, cz = floor(ox / CELL), floor(oy / CELL), floor(oz / CELL)
	local sx, sy, sz = if dx > 0 then 1 else -1, if dy > 0 then 1 else -1, if dz > 0 then 1 else -1
	local function boundary(o, c, s, d)
		if abs(d) < 1e-9 then
			return math.huge, math.huge
		end
		local edge = (if s > 0 then c + 1 else c) * CELL
		return (edge - o) / d, CELL / abs(d)
	end
	local tx, stepX = boundary(ox, cx, sx, dx)
	local ty, stepY = boundary(oy, cy, sy, dy)
	local tz, stepZ = boundary(oz, cz, sz, dz)
	local travelled = 0
	while travelled <= 1 and travelled <= best do
		local cell = state.cells[key(cx, cy, cz)]
		if cell then
			for entry in cell do
				test(entry)
			end
		end
		if tx <= ty and tx <= tz then
			travelled = tx
			tx += stepX
			cx += sx
		elseif ty <= tz then
			travelled = ty
			ty += stepY
			cy += sy
		else
			travelled = tz
			tz += stepZ
			cz += sz
		end
	end

	local terrainInstance = workspace:FindFirstChildOfClass("Terrain")
	local material
	local includeTerrain = terrainInstance ~= nil and passes(terrainInstance, params)
	if includeTerrain then
		local t, nx, ny, nz, mat =
			terrainRay(state.terrain, ox, oy, oz, dx, dy, dz, params and params.IgnoreWater, min(best, 1))
		if t and t < best then
			best, bnx, bny, bnz, material = t, nx, ny, nz, mat
			bestEntry = nil
			return {
				Instance = terrainInstance,
				Position = Vector3.new(ox + dx * best, oy + dy * best, oz + dz * best),
				Normal = Vector3.new(bnx, bny, bnz),
				Material = material,
				Distance = best * length,
			}
		end
	end
	if not bestEntry then
		return nil
	end
	local e = bestEntry
	return {
		Instance = e.part,
		Position = Vector3.new(ox + dx * best, oy + dy * best, oz + dz * best),
		Normal = Vector3.new(
			e.r00 * bnx + e.r01 * bny + e.r02 * bnz,
			e.r10 * bnx + e.r11 * bny + e.r12 * bnz,
			e.r20 * bnx + e.r21 * bny + e.r22 * bnz
		),
		Material = e.part.Material,
		Distance = best * length,
	}
end

function Spatial.inRadius(workspace, center, radius, params)
	local state = stateOf(workspace)
	refresh(state)
	local results = {}
	local seen = {}
	local limit = params and params.MaxParts and params.MaxParts > 0 and params.MaxParts or math.huge
	local function test(entry)
		if seen[entry] or #results >= limit then
			return
		end
		seen[entry] = true
		local rx, ry, rz = center.X - entry.x, center.Y - entry.y, center.Z - entry.z
		local lx = entry.r00 * rx + entry.r10 * ry + entry.r20 * rz
		local ly = entry.r01 * rx + entry.r11 * ry + entry.r21 * rz
		local lz = entry.r02 * rx + entry.r12 * ry + entry.r22 * rz
		local qx = max(abs(lx) - entry.hx, 0)
		local qy = max(abs(ly) - entry.hy, 0)
		local qz = max(abs(lz) - entry.hz, 0)
		if qx * qx + qy * qy + qz * qz <= radius * radius and passes(entry.part, params) then
			table.insert(results, entry.part)
		end
	end
	for entry in state.large do
		test(entry)
	end
	for cx = floor((center.X - radius) / CELL), floor((center.X + radius) / CELL) do
		for cy = floor((center.Y - radius) / CELL), floor((center.Y + radius) / CELL) do
			for cz = floor((center.Z - radius) / CELL), floor((center.Z + radius) / CELL) do
				local cell = state.cells[key(cx, cy, cz)]
				if cell then
					for entry in cell do
						test(entry)
					end
				end
			end
		end
	end
	return results
end

function Spatial.inBox(workspace, cframe, size, params)
	local radius = size.Magnitude / 2
	local results = {}
	local state = stateOf(workspace)
	for _, part in Spatial.inRadius(workspace, cframe.Position, radius, params) do
		local entry = state.entries[part]
		local localCenter = cframe:PointToObjectSpace(Vector3.new(entry.x, entry.y, entry.z))
		-- Conservative: treat the part as a sphere-swept point against the query box.
		local reach = max(entry.ex, entry.ey, entry.ez)
		if
			abs(localCenter.X) <= size.X / 2 + min(reach, entry.ex + entry.ez)
			and abs(localCenter.Y) <= size.Y / 2 + entry.ey
			and abs(localCenter.Z) <= size.Z / 2 + min(reach, entry.ex + entry.ez)
		then
			table.insert(results, part)
		end
	end
	return results
end

return Spatial
