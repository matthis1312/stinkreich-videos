--!strict
--!native
--!optimize 2
--[[
	TerrainField
	Deterministic ground height for the whole surface world. The server uses it to write
	terrain voxels, enemies use it as a cheap ground reference, and the client uses it to
	draw the map and scatter foliage - all without replicating a single extra byte.

	height(x, z)  -> ground height in studs
	sample(x, z)  -> height, water level (or nil), road weight 0..1, road material name,
	                 building-site weight 0..1, crack depth 0..1
]]

local WorldLayout = require(script.Parent.Parent.Configurations.WorldLayout)

local noise = math.noise
local sqrt = math.sqrt
local abs = math.abs
local floor = math.floor
local min = math.min
local max = math.max

local TerrainField = {}

local CELL = 96

local function smooth(a: number, b: number, v: number): number
	local t = (v - a) / (b - a)
	if t <= 0 then
		return 0
	elseif t >= 1 then
		return 1
	end
	return t * t * (3 - 2 * t)
end

local function ridged(x: number, z: number, seed: number): number
	local a = 1 - abs(noise(x, z, seed)) * 2
	local b = 1 - abs(noise(x * 2.1, z * 2.1, seed + 9)) * 2
	return a * a * 0.68 + b * b * 0.32
end

--------------------------------------------------------------------------------
-- Spatial buckets: each cell lists only the features that can influence it.
--------------------------------------------------------------------------------
type Segment = {
	ax: number,
	ay: number,
	az: number,
	dx: number,
	dy: number,
	dz: number,
	inverseLengthSq: number,
	reach: number,
	half: number,
	falloff: number,
	material: string,
	depth: number,
	height: number,
	gaps: { any },
}
type Bucket = { stamps: { any }, paths: { Segment }, rivers: { Segment }, ridges: { Segment }, lakes: { any } }

local buckets: { [number]: Bucket } = {}
local EMPTY: Bucket = { stamps = {}, paths = {}, rivers = {}, ridges = {}, lakes = {} }

local function bucketKey(cx: number, cz: number): number
	return (cx + 512) * 1024 + (cz + 512)
end

local function insert(kind: string, feature: any, minX: number, minZ: number, maxX: number, maxZ: number)
	for cx = floor(minX / CELL), floor(maxX / CELL) do
		for cz = floor(minZ / CELL), floor(maxZ / CELL) do
			local key = bucketKey(cx, cz)
			local bucket = buckets[key]
			if not bucket then
				bucket = { stamps = {}, paths = {}, rivers = {}, ridges = {}, lakes = {} }
				buckets[key] = bucket
			end
			table.insert((bucket :: any)[kind], feature)
		end
	end
end

local function addPolyline(kind: string, points: { Vector3 }, half: number, falloff: number, extra: any)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
		local segment: Segment = {
			ax = a.X,
			ay = a.Y,
			az = a.Z,
			dx = dx,
			dy = dy,
			dz = dz,
			inverseLengthSq = 1 / max(dx * dx + dz * dz, 1e-6),
			reach = half + falloff,
			half = half,
			falloff = falloff,
			material = extra.material or "Ground",
			depth = extra.depth or 0,
			height = extra.height or 0,
			gaps = extra.gaps or {},
		}
		local reach = segment.reach + 4
		insert(
			kind,
			segment,
			min(a.X, b.X) - reach,
			min(a.Z, b.Z) - reach,
			max(a.X, b.X) + reach,
			max(a.Z, b.Z) + reach
		)
	end
end

for _, stamp in WorldLayout.Stamps do
	local reach = stamp.R + stamp.F + 4
	insert("stamps", stamp, stamp.X - reach, stamp.Z - reach, stamp.X + reach, stamp.Z + reach)
end
for _, path in WorldLayout.Paths do
	addPolyline("paths", path.Points, path.Width / 2, 16, { material = path.Material })
end
for _, river in WorldLayout.Rivers do
	addPolyline("rivers", river.Points, river.Width / 2, river.Bank, { depth = river.Depth })
end
for _, ridge in WorldLayout.Ridges do
	addPolyline("ridges", ridge.Points, 0, ridge.Width, { height = ridge.Height, gaps = ridge.Gaps })
end
for _, lake in WorldLayout.Lakes do
	local reach = lake.R + lake.Bank + 4
	insert("lakes", lake, lake.X - reach, lake.Z - reach, lake.X + reach, lake.Z + reach)
end

--------------------------------------------------------------------------------
-- Height
--------------------------------------------------------------------------------
local MID_Z = (WorldLayout.MinZ + WorldLayout.MaxZ) / 2
local HALF_Z = (WorldLayout.MaxZ - WorldLayout.MinZ) / 2
local HALF_X = WorldLayout.HalfExtentX

function TerrainField.sample(x: number, z: number): (number, number?, number, string, number, number)
	local bucket = buckets[bucketKey(floor(x / CELL), floor(z / CELL))] or EMPTY

	-- Rolling base
	local h = 34 + noise(x / 470, z / 470, 3.7) * 34 + noise(x / 170, z / 170, 11.3) * 13 + noise(x / 52, z / 52, 5.9) * 3.2

	-- Region character
	local forest = smooth(560, 700, -x)
	local void = smooth(560, 700, x)
	if forest > 0 then
		h += forest * (9 + noise(x / 88, z / 88, 21.5) * 13)
	end
	if void > 0 then
		local raised = h + 14 + noise(x / 130, z / 130, 33.1) * 40
		local step = raised / 13
		local whole = floor(step)
		local terrace = (whole + smooth(0.62, 0.98, step - whole)) * 13
		h += (terrace - h) * void
	end

	-- Mountains: the rim of the world, the northern massif and the dividing ridges
	local ex, ez = x / HALF_X, (z - MID_Z) / HALF_Z
	local edge = sqrt(ex * ex + ez * ez) + noise(x / 210, z / 210, 60.2) * 0.07
	local rim = smooth(0.8, 1.0, edge)
	if rim > 0 then
		h += rim * (150 + 190 * ridged(x / 250, z / 250, 71.4))
	end
	local north = smooth(-470, -700, z)
	if north > 0 then
		h += north * (70 + 150 * ridged(x / 210, z / 210, 15.8)) * (1 - rim * 0.6)
	end
	local ridge = 0
	for _, segment in bucket.ridges do
		local t = ((x - segment.ax) * segment.dx + (z - segment.az) * segment.dz) * segment.inverseLengthSq
		t = if t < 0 then 0 elseif t > 1 then 1 else t
		local px, pz = segment.ax + segment.dx * t - x, segment.az + segment.dz * t - z
		local distance = sqrt(px * px + pz * pz) + noise(x / 60, z / 60, 44.4) * 26
		if distance < segment.falloff then
			local profile = 1 - smooth(0, segment.falloff, distance)
			for _, gap in segment.gaps do
				local gx, gz = x - gap.X, z - gap.Z
				profile *= smooth(gap.R * 0.55, gap.R + 62, sqrt(gx * gx + gz * gz))
			end
			local value = segment.height * profile * (0.62 + 0.62 * ridged(x / 120, z / 120, 27.7))
			if value > ridge then
				ridge = value
			end
		end
	end
	h += ridge

	-- Building sites
	local site = 0
	for _, stamp in bucket.stamps do
		local dx, dz = x - stamp.X, z - stamp.Z
		local distance = sqrt(dx * dx + dz * dz)
		if distance < stamp.R + stamp.F then
			local weight = 1 - smooth(stamp.R, stamp.R + stamp.F, distance)
			h += (stamp.H - h) * weight
			if weight > site then
				site = weight
			end
		end
	end

	-- Roads: blend toward the interpolated road height of the closest segment
	local road, roadHeight, roadMaterial = 0, 0, "Ground"
	for _, segment in bucket.paths do
		local t = ((x - segment.ax) * segment.dx + (z - segment.az) * segment.dz) * segment.inverseLengthSq
		t = if t < 0 then 0 elseif t > 1 then 1 else t
		local px, pz = segment.ax + segment.dx * t - x, segment.az + segment.dz * t - z
		local distance = sqrt(px * px + pz * pz)
		if distance < segment.reach then
			local weight = 1 - smooth(segment.half, segment.reach, distance)
			if weight > road then
				road = weight
				roadHeight = segment.ay + segment.dy * t
				roadMaterial = segment.material
			end
		end
	end
	if road > 0 then
		h += (roadHeight - h) * road
	end

	-- Void cracks open only away from roads and structures
	local crack = 0
	if void > 0.4 then
		local vein = abs(noise(x / 118, z / 118, 90.6))
		crack = (1 - smooth(0.012, 0.05, vein)) * void * (1 - max(site, road)) * (1 - rim)
		if crack > 0 then
			h -= crack * 44
		end
	end

	-- Water carves last so banks are always clean
	local water: number? = nil
	for _, segment in bucket.rivers do
		local t = ((x - segment.ax) * segment.dx + (z - segment.az) * segment.dz) * segment.inverseLengthSq
		t = if t < 0 then 0 elseif t > 1 then 1 else t
		local px, pz = segment.ax + segment.dx * t - x, segment.az + segment.dz * t - z
		local distance = sqrt(px * px + pz * pz) + noise(x / 31, z / 31, 8.8) * 5
		if distance < segment.reach then
			local level = segment.ay + segment.dy * t
			if distance < segment.half then
				local across = distance / segment.half
				h = min(h, level - segment.depth * (1 - across * across) - 0.6)
			else
				local bank = smooth(segment.half, segment.reach, distance)
				h = level - 0.6 + (h - level + 0.6) * bank
			end
			if h < level then
				water = level
			end
		end
	end
	for _, lake in bucket.lakes do
		local dx, dz = x - lake.X, z - lake.Z
		local distance = sqrt(dx * dx + dz * dz) + noise(x / 38, z / 38, 2.2) * 9
		if distance < lake.R then
			local across = distance / lake.R
			h = min(h, lake.Level - lake.Depth * (1 - across * across) - 0.4)
			water = lake.Level
		elseif distance < lake.R + lake.Bank then
			local bank = smooth(lake.R, lake.R + lake.Bank, distance)
			local shore = lake.Level + 0.8
			-- Rivers feeding the lake keep their own bed.
			if water == nil then
				h = shore + (h - shore) * bank
			end
		end
	end

	return h, water, road, roadMaterial, site, crack
end

function TerrainField.height(x: number, z: number): number
	local h = TerrainField.sample(x, z)
	return h
end

-- Steepness (rise over run) estimated from neighbours.
function TerrainField.slope(x: number, z: number): number
	local dx = TerrainField.height(x + 3, z) - TerrainField.height(x - 3, z)
	local dz = TerrainField.height(x, z + 3) - TerrainField.height(x, z - 3)
	return sqrt(dx * dx + dz * dz) / 6
end

--------------------------------------------------------------------------------
-- Underground floor and ceiling. Returns nil where rock is solid.
--------------------------------------------------------------------------------
local depths = WorldLayout.Depths
local cavernById: { [string]: any } = {}
for _, cavern in depths.Caverns do
	cavernById[cavern.Id] = cavern
end
local tunnels: { any } = {}
for _, tunnel in depths.Tunnels do
	local a, b = cavernById[tunnel.A], cavernById[tunnel.B]
	table.insert(tunnels, {
		ax = a.X,
		az = a.Z,
		ay = a.Floor,
		dx = b.X - a.X,
		dz = b.Z - a.Z,
		dy = b.Floor - a.Floor,
		inverseLengthSq = 1 / ((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2),
		r = tunnel.R,
		height = tunnel.Height,
		-- Walls of each cavern along this line; the slope happens between them.
		startT = math.min(0.45, a.R * 0.62 / sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)),
		endT = 1 - math.min(0.45, b.R * 0.62 / sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)),
	})
end

function TerrainField.cavern(x: number, z: number): (number?, number?, number?)
	local wobble = noise(x / 34, z / 34, 17.2) * 9 + noise(x / 13, z / 13, 4.4) * 3
	local floorSum, weightSum = 0, 0
	local ceiling = -math.huge
	for _, cavern in depths.Caverns do
		local dx, dz = x - cavern.X, z - cavern.Z
		local distance = sqrt(dx * dx + dz * dz) + wobble
		if distance < cavern.R then
			local inside = 1 - distance / cavern.R
			local weight = inside * inside + 0.02
			floorSum += cavern.Floor * weight
			weightSum += weight
			-- Domed roof: vertical walls near the rim, tall in the middle
			local dome = cavern.Floor + cavern.Height * sqrt(min(1, inside * 2.1))
			if dome > ceiling then
				ceiling = dome
			end
		end
	end
	for _, tunnel in tunnels do
		local t = ((x - tunnel.ax) * tunnel.dx + (z - tunnel.az) * tunnel.dz) * tunnel.inverseLengthSq
		if t > 0 and t < 1 then
			local px, pz = tunnel.ax + tunnel.dx * t - x, tunnel.az + tunnel.dz * t - z
			local distance = sqrt(px * px + pz * pz) + wobble * 0.45
			if distance < tunnel.r then
				local inside = 1 - distance / tunnel.r
				local floorHeight = tunnel.ay + tunnel.dy * smooth(tunnel.startT, tunnel.endT, t)
				local weight = inside * inside * 0.6 + 0.01
				floorSum += floorHeight * weight
				weightSum += weight
				local dome = floorHeight + tunnel.height * sqrt(min(1, inside * 2.2))
				if dome > ceiling then
					ceiling = dome
				end
			end
		end
	end
	if weightSum <= 0 then
		return nil, nil, nil
	end
	local floorHeight = floorSum / weightSum + noise(x / 22, z / 22, 51.3) * 1.6
	ceiling += noise(x / 17, z / 17, 29.9) * 10
	-- The lake basin
	local lake = depths.Lake
	local lx, lz = x - lake.X, z - lake.Z
	local lakeDistance = sqrt(lx * lx + lz * lz) + noise(x / 26, z / 26, 6.6) * 8
	local water: number? = nil
	if lakeDistance < lake.R then
		local across = lakeDistance / lake.R
		floorHeight = min(floorHeight, lake.Level - lake.Depth * (1 - across * across) - 0.5)
		water = lake.Level
	end
	if ceiling - floorHeight < 9 then
		return nil, nil, nil
	end
	return floorHeight, ceiling, water
end

--------------------------------------------------------------------------------
-- Floating islands: top and underside of the island covering (x, z), if any.
--------------------------------------------------------------------------------
function TerrainField.island(island: any, x: number, z: number): (number?, number?)
	local position = island.Position
	local dx, dz = x - position.X, z - position.Z
	local angle = math.atan2(dz, dx)
	local seed = position.X * 0.013 + position.Z * 0.007
	local radius = island.R * (0.9 + 0.16 * noise(math.cos(angle) * 1.4 + seed, math.sin(angle) * 1.4, seed * 3))
	local distance = sqrt(dx * dx + dz * dz)
	if distance > radius then
		return nil, nil
	end
	local inside = 1 - distance / radius
	local top = position.Y - (1 - min(1, inside * 5)) * 2.4 + noise(x / 24, z / 24, seed) * 1.1 * min(1, inside * 3)
	local hang = island.Depth * inside ^ 0.72 * (0.78 + 0.5 * noise(x / 15, z / 15, seed + 40))
	return top, top - 5 - max(0, hang)
end

return TerrainField
