--[[
	Builds (part of) the world inside the emulator and exports it for the preview renderer.
	usage: lune run tests/render/export.luau <place> <out.json> [Region,Region] [step]
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Emulator = require("../emulator/Emulator")

local place, out, regions, stepText = process.args[1], process.args[2], process.args[3], process.args[4]
local step = tonumber(stepText) or 6
local emulator = Emulator.new(place, {})
local Instances = Emulator.Instances
local builder = emulator:serverModule("ServerScriptService/WorldService/WorldBuilder")
local started = os.clock()
local options = { Terrain = false }
if regions and regions ~= "all" then
	options.Regions = string.split(regions, ",")
end
local done = false
Emulator.Scheduler.spawnIn(emulator.server, function()
	builder.build(options)
	done = true
end)
emulator:run(120, function()
	return done or #Emulator.Scheduler.errors > 0
end)
if emulator:reportErrors() > 0 then
	process.exit(1)
end
print(`built in {string.format("%.1f", os.clock() - started)}s`)

local function round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end

local materials, materialIndex = {}, {}
local parts, lights, counts, glows = {}, {}, {}, {}
local function glow(part, color, size, lamp)
	local p = part.Position
	table.insert(glows, { round(p.X), round(p.Y), round(p.Z), round(color.R), round(color.G), round(color.B), round(size), if lamp then 1 else 0 })
end
local workspace = emulator.dm:GetService("Workspace")
for _, instance in workspace:GetDescendants() do
	local class = instance.ClassName
	if class == "Part" or class == "WedgePart" or class == "CornerWedgePart" then
		if instance.Transparency < 0.99 then
			local shape = if class == "WedgePart" then 1 elseif class == "CornerWedgePart" then 4 else 0
			if class == "Part" then
				local name = instance.Shape.Name
				if name == "Cylinder" then
					shape = 2
				elseif name == "Ball" then
					shape = 3
				end
				if instance:FindFirstChildOfClass("SpecialMesh") then
					shape = 3
				end
			end
			local material = instance.Material.Name
			if not materialIndex[material] then
				table.insert(materials, material)
				materialIndex[material] = #materials - 1
			end
			local c = instance.CFrame
			local s, color = instance.Size, instance.Color
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c:GetComponents()
			table.insert(parts, {
				shape, materialIndex[material],
				round(x), round(y), round(z), round(r00), round(r01), round(r02), round(r10), round(r11), round(r12), round(r20), round(r21), round(r22),
				round(s.X), round(s.Y), round(s.Z), round(color.R), round(color.G), round(color.B), round(instance.Transparency),
				if instance.CastShadow then 1 else 0,
				if instance:HasTag("Detail") then 1 else 0,
			})
			local node = instance
			while node.Parent and node.Parent.Name ~= "Regions" and node.Parent.Parent and node.Parent.Parent.Name ~= "Regions" do
				node = node.Parent
			end
			local key = Instances.fullName(node)
			counts[key] = (counts[key] or 0) + 1
		end
		if instance:HasTag("GlowSource") then
			glow(instance, instance.Color, math.clamp(math.max(instance.Size.X, instance.Size.Y, instance.Size.Z) * 2.1, 2.6, 13), false)
		end
		local light = instance:FindFirstChildWhichIsA("PointLight")
		if light and light.Enabled then
			local p, color = instance.Position, light.Color
			table.insert(lights, { round(p.X), round(p.Y), round(p.Z), round(color.R), round(color.G), round(color.B), light.Brightness, light.Range })
			glow(instance, color, math.clamp(light.Range * 0.28, 4, 12), true)
		end
	end
end
local names = {}
for name in counts do
	table.insert(names, name)
end
table.sort(names, function(a, b)
	return counts[a] > counts[b]
end)
for index, name in names do
	if index <= 30 then
		print(string.format("%6d  %s", counts[name], name))
	end
end
print(`{#parts} visible parts, {#lights} lights`)
-- The moonlit profile of every region, so pictures follow the real configuration
local profiles = {}
for name, region in emulator:serverModule("ReplicatedStorage/Configurations/RegionConfig").Regions do
	local profile = {}
	for key, value in region.Night or region.Day do
		profile[key] = if typeof(value) == "Color3" then { round(value.R), round(value.G), round(value.B) } else value
	end
	profiles[name] = profile
end
print(`{#glows} glow sources`)
fs.writeFile(out, serde.encode("json", { materials = materials, parts = parts, lights = lights, glows = glows, profiles = profiles }))

-- Terrain height data
local Field = emulator:serverModule("ReplicatedStorage/Shared/TerrainField")
local Layout = emulator:serverModule("ReplicatedStorage/Configurations/WorldLayout")
local Terrain = emulator:serverModule("ServerScriptService/WorldService/TerrainBuilder")
local x0, x1, z0, z1 = -Layout.HalfExtentX, Layout.HalfExtentX, Layout.MinZ, Layout.MaxZ
local w, h = (x1 - x0) // step + 1, (z1 - z0) // step + 1
local data = buffer.create(w * h * 12)
local offset = 0
local terrainColors = {}
for material, color in Terrain.Colors do
	terrainColors[material.Name] = color
end
for row = 0, h - 1 do
	for column = 0, w - 1 do
		local x, z = x0 + column * step, z0 + row * step
		local height, water, road, roadName, site, crack = Field.sample(x, z)
		local material = Terrain.surfaceMaterial(x, z, height, Field.slope(x, z), water, road, roadName, site, crack)
		local color = terrainColors[material.Name]
		buffer.writef32(data, offset, height)
		buffer.writef32(data, offset + 4, water or -999)
		buffer.writeu8(data, offset + 8, math.floor(color.R * 255))
		buffer.writeu8(data, offset + 9, math.floor(color.G * 255))
		buffer.writeu8(data, offset + 10, math.floor(color.B * 255))
		buffer.writeu8(data, offset + 11, if material.Name == "CrackedLava" then 1 else 0)
		offset += 12
	end
end
fs.writeFile(out .. ".terrain", buffer.tostring(data))
-- Islands and caverns as pairs of height fields
local islands = {}
for _, island in Layout.Islands do
	local n = math.ceil((island.R + 6) * 2 / 4) + 1
	local top, bottom = {}, {}
	for row = 0, n - 1 do
		for column = 0, n - 1 do
			local t, b = Field.island(island, island.Position.X - island.R - 6 + column * 4, island.Position.Z - island.R - 6 + row * 4)
			table.insert(top, t and round(t) or false)
			table.insert(bottom, b and round(b) or false)
		end
	end
	table.insert(islands, { x = island.Position.X - island.R - 6, z = island.Position.Z - island.R - 6, n = n, top = top, bottom = bottom })
end
local D = Layout.Depths
local cw, ch = (D.MaxX - D.MinX) // 5 + 1, (D.MaxZ - D.MinZ) // 5 + 1
local floors, ceilings = {}, {}
for row = 0, ch - 1 do
	for column = 0, cw - 1 do
		local f, c = Field.cavern(D.MinX + column * 5, D.MinZ + row * 5)
		table.insert(floors, f and round(f) or false)
		table.insert(ceilings, c and round(c) or false)
	end
end
fs.writeFile(out .. ".meta", serde.encode("json", {
	x0 = x0, z0 = z0, step = step, w = w, h = h,
	islands = islands,
	cave = { x = D.MinX, z = D.MinZ, w = cw, h = ch, step = 5, floor = floors, ceiling = ceilings, lake = { D.Lake.X, D.Lake.Level, D.Lake.Z, D.Lake.R } },
	descent = { Layout.Descent.X, Layout.Descent.Z, Layout.Descent.InnerRadius, Layout.Descent.TopY, Layout.Descent.BottomY },
}))
