--!nonstrict
--!native
--[[
	TerrainBuilder
	Turns Shared/TerrainField into voxels. Work is split into 240-stud chunks and yields
	between them, so the server stays responsive while the world is being written.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Air = Enum.Material.Air
local Water = Enum.Material.Water
local Grass = Enum.Material.Grass
local LeafyGrass = Enum.Material.LeafyGrass
local Ground = Enum.Material.Ground
local Mud = Enum.Material.Mud
local Rock = Enum.Material.Rock
local Limestone = Enum.Material.Limestone
local Basalt = Enum.Material.Basalt
local Asphalt = Enum.Material.Asphalt
local CrackedLava = Enum.Material.CrackedLava
local Cobblestone = Enum.Material.Cobblestone
local Slate = Enum.Material.Slate
local Snow = Enum.Material.Snow
local Glacier = Enum.Material.Glacier

local ROADS = { Cobblestone = Cobblestone, Ground = Ground, Slate = Slate }
local CHUNK = 60 -- voxels per side
local RES = 4

local noise = math.noise
local floor, ceil, min, max, abs = math.floor, math.ceil, math.min, math.max, math.abs

local TerrainBuilder = {}

TerrainBuilder.Colors = {
	[Grass] = Color3.fromRGB(82, 96, 84),
	[LeafyGrass] = Color3.fromRGB(58, 122, 112),
	[Ground] = Color3.fromRGB(96, 84, 78),
	[Mud] = Color3.fromRGB(66, 66, 72),
	[Rock] = Color3.fromRGB(92, 92, 112),
	[Limestone] = Color3.fromRGB(126, 138, 166),
	[Basalt] = Color3.fromRGB(58, 48, 78),
	[Asphalt] = Color3.fromRGB(54, 46, 74),
	[CrackedLava] = Color3.fromRGB(176, 72, 255),
	[Cobblestone] = Color3.fromRGB(112, 108, 126),
	[Slate] = Color3.fromRGB(78, 84, 112),
	[Snow] = Color3.fromRGB(196, 206, 236),
	[Glacier] = Color3.fromRGB(120, 180, 236),
}

local function surfaceMaterial(x, z, h, slope, water, road, roadMaterial, site, crack)
	local forest, void = x < -586, x > 590
	if crack > 0.3 then
		return CrackedLava
	end
	if water and h < water - 0.2 then
		return if forest then Mud else Rock
	end
	if road > 0.52 then
		return ROADS[roadMaterial] or Ground
	end
	if void then
		if slope > 0.75 then
			return Basalt
		end
		return if noise(x / 40, z / 40, 3.3) > 0.02 then Asphalt else Basalt
	end
	if slope > 1.02 then
		return if forest then Limestone else Rock
	end
	if h > 205 + noise(x / 60, z / 60, 9.1) * 34 and slope < 0.9 then
		return Snow
	end
	if forest then
		return if noise(x / 34, z / 34, 12.7) > 0.36 then Mud else LeafyGrass
	end
	local patch = noise(x / 36, z / 36, 7.7) + site * 0.24
	if patch > 0.34 then
		return Ground
	end
	return if slope > 0.72 then Rock else Grass
end

TerrainBuilder.surfaceMaterial = surfaceMaterial

local function newVolume(nx, ny, nz)
	local materials, occupancy = table.create(nx), table.create(nx)
	for i = 1, nx do
		local mi, oi = table.create(ny), table.create(ny)
		for j = 1, ny do
			mi[j] = table.create(nz, Air)
			oi[j] = table.create(nz, 0)
		end
		materials[i] = mi
		occupancy[i] = oi
	end
	return materials, occupancy
end

local function write(terrain, vx, vy, vz, nx, ny, nz, materials, occupancy)
	local low = Vector3.new(vx * RES, vy * RES, vz * RES)
	local high = Vector3.new((vx + nx) * RES, (vy + ny) * RES, (vz + nz) * RES)
	terrain:WriteVoxels(Region3.new(low, high), RES, materials, occupancy)
end

local function surfaceChunk(terrain, vx, vz, nx, nz)
	-- One extra column on each side gives slopes without extra sampling.
	local heights, waters, roads, roadNames, sites, cracks = {}, {}, {}, {}, {}, {}
	local stride = nz + 2
	local low, high = math.huge, -math.huge
	for i = 0, nx + 1 do
		local x = (vx + i - 1) * RES + 2
		for k = 0, nz + 1 do
			local h, water, road, roadName, site, crack = TerrainField.sample(x, (vz + k - 1) * RES + 2)
			local index = i * stride + k + 1
			heights[index], waters[index], roads[index] = h, water or false, road
			roadNames[index], sites[index], cracks[index] = roadName, site, crack
			if h < low then
				low = h
			end
			local top = if water and water > h then water else h
			if top > high then
				high = top
			end
		end
	end
	local vy = floor((low - 14) / RES)
	local ny = ceil((high + 3) / RES) - vy
	local materials, occupancy = newVolume(nx, ny, nz)
	for i = 1, nx do
		local mi, oi = materials[i], occupancy[i]
		local x = (vx + i - 1) * RES + 2
		for k = 1, nz do
			local index = i * stride + k + 1
			local h = heights[index]
			local dx = heights[index + stride] - heights[index - stride]
			local dz = heights[index + 1] - heights[index - 1]
			local slope = math.sqrt(dx * dx + dz * dz) / 8
			local water = waters[index]
			local z = (vz + k - 1) * RES + 2
			local surface = surfaceMaterial(x, z, h, slope, water, roads[index], roadNames[index], sites[index], cracks[index])
			local core = if x > 590 then Basalt elseif x < -586 then Limestone else Rock
			local top = h / RES - vy -- in voxels
			local whole = floor(top)
			for j = 1, min(whole, ny) do
				mi[j][k] = if j >= whole - 1 then surface else core
				oi[j][k] = 1
			end
			local partial = top - whole
			if whole + 1 <= ny and partial > 0.02 then
				mi[whole + 1][k] = surface
				oi[whole + 1][k] = partial
			end
			if water and water > h then
				local level = water / RES - vy
				local wholeLevel = floor(level)
				local start = whole + (if partial > 0.02 then 2 else 1)
				for j = start, min(wholeLevel, ny) do
					mi[j][k] = Water
					oi[j][k] = 1
				end
				if wholeLevel + 1 >= start and wholeLevel + 1 <= ny and level - wholeLevel > 0.02 then
					mi[wholeLevel + 1][k] = Water
					oi[wholeLevel + 1][k] = level - wholeLevel
				end
			end
		end
	end
	write(terrain, vx, vy, vz, nx, ny, nz, materials, occupancy)
end

local function islandChunk(terrain, island)
	local position, radius = island.Position, island.R + 6
	local vx, vz = floor((position.X - radius) / RES), floor((position.Z - radius) / RES)
	local n = ceil(radius * 2 / RES) + 1
	local vy = floor((position.Y - island.Depth * 1.45 - 8) / RES)
	local ny = ceil((position.Y + 6) / RES) - vy
	local materials, occupancy = newVolume(n, ny, n)
	for i = 1, n do
		local x = (vx + i - 1) * RES + 2
		for k = 1, n do
			local z = (vz + k - 1) * RES + 2
			local top, bottom = TerrainField.island(island, x, z)
			if top then
				local dx, dz = x - position.X, z - position.Z
				local rim = math.sqrt(dx * dx + dz * dz) / island.R
				local surface = if rim > 0.82 and noise(x / 9, z / 9, 5) > -0.1 then Limestone else LeafyGrass
				local a, b = bottom / RES - vy, top / RES - vy
				for j = max(1, floor(a) + 1), min(ny, floor(b) + 1) do
					local filled = min(b, j) - max(a, j - 1)
					if filled > 0.02 then
						materials[i][j][k] = if j >= b - 1 then surface elseif noise(x / 14, j / 3, z / 14) > 0.3 then Rock else Limestone
						occupancy[i][j][k] = min(1, filled)
					end
				end
			end
		end
	end
	write(terrain, vx, vy, vz, n, ny, n, materials, occupancy)
end

local function depthsChunk(terrain, vx, vz, nx, nz)
	local depths = WorldLayout.Depths
	local vy = floor(depths.Bottom / RES)
	local ny = ceil(depths.Top / RES) - vy
	local materials, occupancy = newVolume(nx, ny, nz)
	local crystal
	for _, cavern in depths.Caverns do
		if cavern.Id == "CrystalHall" then
			crystal = cavern
		end
	end
	for i = 1, nx do
		local mi, oi = materials[i], occupancy[i]
		local x = (vx + i - 1) * RES + 2
		for k = 1, nz do
			local z = (vz + k - 1) * RES + 2
			local ground, ceiling, water = TerrainField.cavern(x, z)
			local icy = (x - crystal.X) ^ 2 + (z - crystal.Z) ^ 2 < (crystal.R * 1.1) ^ 2
			local floorMaterial = if water then Rock elseif icy and noise(x / 18, z / 18, 2) > 0 then Glacier elseif noise(x / 26, z / 26, 8) > 0.2 then Rock else Slate
			for j = 1, ny do
				local solid = 1
				local material = Slate
				if ground then
					local bottom, top = (vy + j - 1) * RES, (vy + j) * RES
					if top <= ground then
						solid = 1
					elseif bottom < ground then
						solid = (ground - bottom) / RES
					elseif bottom >= ceiling then
						solid = 1
					elseif top > ceiling then
						solid = (top - ceiling) / RES
					else
						solid = 0
					end
					if abs(bottom - ground) < 8 then
						material = floorMaterial
					end
					if water and solid < 0.05 and bottom < water then
						material = Water
						solid = min(1, (water - bottom) / RES)
					end
				end
				if solid > 0.02 then
					mi[j][k] = material
					oi[j][k] = solid
				end
			end
		end
	end
	write(terrain, vx, vy, vz, nx, ny, nz, materials, occupancy)
end

-- Runs `callback` for every chunk of a voxel rectangle.
local function chunks(x0, z0, x1, z1, callback)
	for vx = x0, x1 - 1, CHUNK do
		for vz = z0, z1 - 1, CHUNK do
			callback(vx, vz, min(CHUNK, x1 - vx), min(CHUNK, z1 - vz))
		end
	end
end

-- `progress(fraction)` is called after every chunk.
function TerrainBuilder.build(terrain, progress)
	for material, color in TerrainBuilder.Colors do
		terrain:SetMaterialColor(material, color)
	end
	local jobs = {}
	chunks(
		-WorldLayout.HalfExtentX // RES,
		WorldLayout.MinZ // RES,
		WorldLayout.HalfExtentX // RES,
		WorldLayout.MaxZ // RES,
		function(vx, vz, nx, nz)
			table.insert(jobs, function()
				surfaceChunk(terrain, vx, vz, nx, nz)
			end)
		end
	)
	for _, island in WorldLayout.Islands do
		table.insert(jobs, function()
			islandChunk(terrain, island)
		end)
	end
	local depths = WorldLayout.Depths
	chunks(depths.MinX // RES, depths.MinZ // RES, depths.MaxX // RES, depths.MaxZ // RES, function(vx, vz, nx, nz)
		table.insert(jobs, function()
			depthsChunk(terrain, vx, vz, nx, nz)
		end)
	end)
	table.insert(jobs, function()
		-- The Descent: a lined shaft linking the surface with the Arrival cavern
		local shaft = WorldLayout.Descent
		local bottom = depths.Top - 12
		local middle = (shaft.TopY - 6 + bottom) / 2
		terrain:FillCylinder(CFrame.new(shaft.X, middle, shaft.Z), shaft.TopY - 6 - bottom, shaft.OuterRadius, Slate)
		local airTop, airBottom = shaft.TopY + 16, shaft.BottomY + 60
		terrain:FillCylinder(CFrame.new(shaft.X, (airTop + airBottom) / 2, shaft.Z), airTop - airBottom, shaft.InnerRadius, Air)
	end)

	local slice = os.clock()
	for index, job in jobs do
		job()
		progress(index / #jobs)
		if os.clock() - slice > 0.05 then
			task.wait()
			slice = os.clock()
		end
	end
end

return TerrainBuilder
