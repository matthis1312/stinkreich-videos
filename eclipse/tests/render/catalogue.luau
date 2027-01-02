--[[
	Takes the whole game apart and exports every kind of model on its own, with the
	measurements a reviewer needs: size next to a player, parts, plain boxes, materials,
	loose pieces and faces that would flicker because they lie in the same plane.

	usage: lune run tests/render/catalogue.luau <place> <out.json> [world,props,foes,bosses,people,weapons,armor] [name,name] [wishes.json]

	World objects are found by wrapping every function of the building kits while the real
	world is built, so nothing can be forgotten: one picture per object and region, taken
	from the instance of medium size. Pieces placed by hand are grouped by touch.
	With a list of wishes ({ name, group, at }, see tools/model_review.py) it takes exactly the
	instance that stands there instead, so a reworked model is compared with itself.
	Draw the result with tests/render/grid.js.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Emulator = require("../emulator/Emulator")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local place, out, sectionText, nameText = process.args[1], process.args[2], process.args[3], process.args[4]
local wishes = process.args[5] and serde.decode("json", fs.readFile(process.args[5]))
local sections, wanted = {}, nil
for _, name in string.split(sectionText or "world,props,foes,bosses,people,weapons,armor", ",") do
	sections[name] = true
end
if nameText and nameText ~= "" then
	wanted = {}
	for _, name in string.split(nameText, ",") do
		wanted[name] = true
	end
end

local emulator = Emulator.new(place, {})
local function shared(path)
	return emulator:serverModule("ReplicatedStorage/" .. path)
end

local function round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end

--------------------------------------------------------------------------------
-- RECORDS
--------------------------------------------------------------------------------
local materials, materialIndex = {}, {}

local function visible(instance)
	local class = instance.ClassName
	return (class == "Part" or class == "WedgePart" or class == "CornerWedgePart" or class == "MeshPart") and instance.Transparency < 0.99
end

-- One part as plain numbers: reading an instance is slow, so it happens once.
local function read(instance)
	local shape = 0
	if instance.ClassName == "WedgePart" then
		shape = 1
	elseif instance.ClassName == "CornerWedgePart" then
		shape = 4
	elseif instance.ClassName == "Part" then
		local name = instance.Shape.Name
		shape = if name == "Cylinder" then 2 elseif name == "Ball" then 3 else 0
		if instance:FindFirstChildOfClass("SpecialMesh") then
			shape = 3
		end
	end
	local material = instance.Material.Name
	if not materialIndex[material] then
		table.insert(materials, material)
		materialIndex[material] = #materials - 1
	end
	local s, color, c = instance.Size, instance.Color, instance.CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c:GetComponents()
	local record = {
		Shape = shape, Material = material, Color = color, Transparency = instance.Transparency, Shadow = instance.CastShadow,
		X = x, Y = y, Z = z, R = { r00, r01, r02, r10, r11, r12, r20, r21, r22 }, S = { s.X, s.Y, s.Z },
	}
	-- Box of a turned part: half extents projected on the world axes
	local R, S = record.R, record.S
	record.EX = (math.abs(R[1]) * S[1] + math.abs(R[2]) * S[2] + math.abs(R[3]) * S[3]) / 2
	record.EY = (math.abs(R[4]) * S[1] + math.abs(R[5]) * S[2] + math.abs(R[6]) * S[3]) / 2
	record.EZ = (math.abs(R[7]) * S[1] + math.abs(R[8]) * S[2] + math.abs(R[9]) * S[3]) / 2
	local light = instance:FindFirstChildWhichIsA("PointLight")
	if light and light.Enabled then
		record.Light = { light.Color, light.Brightness, light.Range }
	end
	return record
end

local function bounds(records)
	local low, high = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, r in records do
		low[1], high[1] = math.min(low[1], r.X - r.EX), math.max(high[1], r.X + r.EX)
		low[2], high[2] = math.min(low[2], r.Y - r.EY), math.max(high[2], r.Y + r.EY)
		low[3], high[3] = math.min(low[3], r.Z - r.EZ), math.max(high[3], r.Z + r.EZ)
	end
	return low, high
end

local function touching(a, b, slack)
	return math.abs(a.X - b.X) < a.EX + b.EX + slack and math.abs(a.Y - b.Y) < a.EY + b.EY + slack and math.abs(a.Z - b.Z) < a.EZ + b.EZ + slack
end

-- Groups of parts that touch each other.
local function clusters(records, slack)
	local parent = table.create(#records)
	for index = 1, #records do
		parent[index] = index
	end
	local function find(index)
		while parent[index] ~= index do
			parent[index] = parent[parent[index]]
			index = parent[index]
		end
		return index
	end
	-- Sweep along X so the world stays affordable
	local order = table.create(#records)
	for index = 1, #records do
		order[index] = index
	end
	table.sort(order, function(a, b)
		return records[a].X - records[a].EX < records[b].X - records[b].EX
	end)
	local active = {}
	for _, index in order do
		local record = records[index]
		local left = record.X - record.EX - slack
		local keep = {}
		for _, other in active do
			local candidate = records[other]
			if candidate.X + candidate.EX >= left then
				table.insert(keep, other)
				if touching(record, candidate, slack) then
					parent[find(index)] = find(other)
				end
			end
		end
		table.insert(keep, index)
		active = keep
	end
	local groups = {}
	for index, record in records do
		local top = find(index)
		groups[top] = groups[top] or {}
		table.insert(groups[top], record)
	end
	local list = {}
	for _, group in groups do
		table.insert(list, group)
	end
	table.sort(list, function(a, b)
		return #a > #b
	end)
	return list
end

-- Pairs of block faces that lie in one plane, face the same way and overlap: these
-- flicker on screen. Returns the number of pairs and the largest area.
local function flicker(records)
	local count, largest = 0, 0
	for i, a in records do
		if a.Shape ~= 0 or a.Material == "Neon" then
			continue
		end
		for j = i + 1, #records do
			local b = records[j]
			if b.Shape ~= 0 or not touching(a, b, 0.01) or (a.Color == b.Color and a.Material == b.Material) then
				continue
			end
			local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
			local A, B = a.R, b.R
			for axis = 1, 3 do
				local nx, ny, nz = A[axis], A[3 + axis], A[6 + axis]
				for other = 1, 3 do
					local dot = nx * B[other] + ny * B[3 + other] + nz * B[6 + other]
					if math.abs(dot) > 0.9999 then
						local along = dx * nx + dy * ny + dz * nz
						for _, side in { 1, -1 } do
							if math.abs(along + side * b.S[other] / 2 - side * a.S[axis] / 2) < 0.006 then
								-- Overlap of the two rectangles, measured along the edges of `a`
								local area = 1
								for step = 1, 2 do
									local edge = (axis - 1 + step) % 3 + 1
									local ex, ey, ez = A[edge], A[3 + edge], A[6 + edge]
									local center = dx * ex + dy * ey + dz * ez
									local half = 0
									for k = 1, 3 do
										if k ~= other then
											half += math.abs(ex * B[k] + ey * B[3 + k] + ez * B[6 + k]) * b.S[k] / 2
										end
									end
									local overlap = math.min(a.S[edge] / 2, center + half) - math.max(-a.S[edge] / 2, center - half)
									area *= math.max(overlap, 0)
								end
								if area > 0.15 then
									count += 1
									largest = math.max(largest, area)
								end
							end
						end
					end
				end
			end
		end
	end
	return count, largest
end

local cells = {}
local PLAYER = 5.2

local function addCell(info, records, ground)
	if #records == 0 or (wanted and not wanted[info.Name]) then
		return
	end
	local low, high = bounds(records)
	local cx, cz = (low[1] + high[1]) / 2, (low[3] + high[3]) / 2
	local floor = ground or low[2]
	local parts, lights, blocks, colors, used = {}, {}, 0, {}, {}
	for _, r in records do
		local R, S = r.R, r.S
		table.insert(parts, {
			r.Shape, materialIndex[r.Material], round(r.X - cx), round(r.Y - floor), round(r.Z - cz),
			round(R[1]), round(R[2]), round(R[3]), round(R[4]), round(R[5]), round(R[6]), round(R[7]), round(R[8]), round(R[9]),
			round(S[1]), round(S[2]), round(S[3]), round(r.Color.R), round(r.Color.G), round(r.Color.B), round(r.Transparency), if r.Shadow then 1 else 0,
		})
		if r.Shape == 0 then
			blocks += 1
		end
		colors[string.format("%d,%d,%d", r.Color.R * 16, r.Color.G * 16, r.Color.B * 16)] = true
		used[r.Material] = (used[r.Material] or 0) + 1
		if r.Light then
			table.insert(lights, { round(r.X - cx), round(r.Y - floor), round(r.Z - cz), round(r.Light[1].R), round(r.Light[1].G), round(r.Light[1].B), r.Light[2], r.Light[3] })
		end
	end
	local colorCount, materialList = 0, {}
	for _ in colors do
		colorCount += 1
	end
	for name in used do
		table.insert(materialList, name)
	end
	table.sort(materialList)
	local loose = clusters(records, 0.06)
	local pairsCount, largest = flicker(records)
	table.insert(cells, {
		name = info.Name, group = info.Group, uses = info.Uses or 1,
		size = { round(high[1] - low[1]), round(high[2] - math.max(low[2], floor)), round(high[3] - low[3]) },
		players = round((high[2] - math.max(low[2], floor)) / PLAYER),
		box = { { round(low[1] - cx), round(math.max(low[2] - floor, -1)), round(low[3] - cz) }, { round(high[1] - cx), round(high[2] - floor), round(high[3] - cz) } },
		count = #records, blocks = round(blocks / #records), colors = colorCount, materials = materialList,
		loose = #loose, flicker = pairsCount, flickerArea = round(largest),
		at = { round(cx), round(floor), round(cz) },
		yaw = info.Yaw, parts = parts, lights = lights,
	})
end

--------------------------------------------------------------------------------
-- WORLD
--------------------------------------------------------------------------------
local function world()
	local feet = {} -- list of records -> height its foot stands on
	local KITS = { "Nature", "Village", "Gothic", "Shrine", "Statues", "Exotic", "Props" }
	for _, name in KITS do
		local kit = emulator:serverModule("ServerScriptService/WorldService/Kits/" .. name)
		local names = {}
		for key, value in kit do
			if type(value) == "function" and key ~= "prompt" then
				table.insert(names, key)
			end
		end
		for _, key in names do
			local original = kit[key]
			kit[key] = function(parent, ...)
				if not Emulator.Instances.isInstance(parent) then
					return original(parent, ...)
				end
				local model = Emulator.Instances.new("Model")
				model.Name = `kit:{name}.{key}`
				-- What grows stands exactly on the ground below its foot, whatever the slope
				local foot = ...
				if name == "Nature" and typeof(foot) == "Vector3" and key ~= "waterfall" and key ~= "root" then
					model:SetAttribute("Foot", foot.Y)
				elseif key == "pylon" or key == "deepHouse" then
					model:SetAttribute("Foot", foot.Y)
				end
				model.Parent = parent
				return original(model, ...)
			end
		end
	end
	local builder = emulator:serverModule("ServerScriptService/WorldService/WorldBuilder")
	local done = false
	Emulator.Scheduler.spawnIn(emulator.server, function()
		builder.build({ Terrain = false })
		done = true
	end)
	emulator:run(120, function()
		return done or #Emulator.Scheduler.errors > 0
	end)

	local Field, Layout = shared("Shared/TerrainField"), shared("Configurations/WorldLayout")
	local function groundNear(x, z, y)
		local best, gap = nil, 14
		local function consider(height)
			if height and math.abs(height - y) < gap then
				best, gap = height, math.abs(height - y)
			end
		end
		if y > -60 then
			consider(Field.height(x, z))
		else
			consider((Field.cavern(x, z)))
		end
		if y > 250 then
			for _, island in Layout.Islands do
				if (Vector3.new(x, 0, z) - Vector3.new(island.Position.X, 0, island.Position.Z)).Magnitude < island.R + 6 then
					consider((Field.island(island, x, z)))
				end
			end
		end
		return best
	end

	-- How far a group of parts is from the place where a wish expects it
	local function gap(records, at)
		local low, high = bounds(records)
		return math.abs((low[1] + high[1]) / 2 - at[1]) + math.abs((low[3] + high[3]) / 2 - at[3]) + math.abs(low[2] - at[2]) * 0.5
	end

	for _, region in emulator.dm:GetService("Workspace").Regions:GetChildren() do
		local groups, inline, whole = {}, {}, {}
		local function collect(node, records)
			for _, child in node:GetChildren() do
				if visible(child) then
					table.insert(records, read(child))
				end
				collect(child, records)
			end
		end
		local function walk(node, site)
			for _, child in node:GetChildren() do
				if string.sub(child.Name, 1, 4) == "kit:" then
					local records = {}
					collect(child, records)
					feet[records] = child:GetAttribute("Foot")
					if #records > 0 then
						local key = string.sub(child.Name, 5)
						groups[key] = groups[key] or {}
						table.insert(groups[key], records)
					end
				elseif visible(child) then
					inline[site] = inline[site] or {}
					table.insert(inline[site], read(child))
				else
					walk(child, if child.ClassName == "Model" and node == region then child.Name else site)
				end
			end
		end
		walk(region, region.Name)
		-- A landmark is shown whole, with all that grows on it
		local landmark = region:FindFirstChild("Elderlight")
		if landmark then
			whole.Elderlight = {}
			collect(landmark, whole.Elderlight)
		end
		if wishes then
			for _, wish in wishes do
				if wish.group == region.Name then
					local list = groups[string.gsub(wish.name, "%+$", "")]
					local landmarks = whole[string.match(wish.name, "^(.-)#") or ""]
					if landmarks then
						list = { landmarks }
					end
					if not list and inline[string.match(wish.name, "^(.-)#") or ""] then
						local pieces = {}
						for _, r in inline[string.match(wish.name, "^(.-)#")] do
							if not (r.EY < 1.6 and r.EX > 6 and r.EZ > 6) and math.max(r.EX, r.EY, r.EZ) < 40 then
								table.insert(pieces, r)
							end
						end
						list = clusters(pieces, 0.08)
					end
					local best, distance = nil, math.huge
					for _, records in list or {} do
						local away = gap(records, wish.at)
						if away < distance then
							best, distance = records, away
						end
					end
					if best then
						addCell({ Name = wish.name, Group = region.Name, Uses = #list }, best, feet[best] or wish.at[2])
					end
				end
			end
			continue
		end
		for key, list in groups do
			table.sort(list, function(a, b)
				return #a < #b
			end)
			local function picture(records, suffix)
				local low, high = bounds(records)
				addCell({ Name = `{key}{suffix}`, Group = region.Name, Uses = #list }, records, feet[records] or groundNear((low[1] + high[1]) / 2, (low[3] + high[3]) / 2, low[2]))
			end
			local middle = list[(#list + 1) // 2]
			picture(middle, "")
			if #list[#list] > #middle * 1.45 then
				picture(list[#list], "+")
			end
		end
		-- Everything placed by hand, without floors and walls that would join it all up
		for site, records in inline do
			local pieces = {}
			for _, r in records do
				local flat = r.EY < 1.6 and r.EX > 6 and r.EZ > 6
				if not flat and math.max(r.EX, r.EY, r.EZ) < 40 then
					table.insert(pieces, r)
				end
			end
			local seen = {}
			for _, group in clusters(pieces, 0.08) do
				local low, high = bounds(group)
				local signature = string.format("%d %d", #group, math.floor((high[2] - low[2]) / 2))
				if seen[signature] then
					seen[signature].Uses += 1
				elseif #group >= 2 then
					seen[signature] = { Uses = 1, Records = group, Low = low, High = high }
				end
			end
			local index = 0
			local order = {}
			for _, entry in seen do
				table.insert(order, entry)
			end
			table.sort(order, function(a, b)
				return #a.Records > #b.Records
			end)
			for _, entry in order do
				index += 1
				local low, high = entry.Low, entry.High
				addCell({ Name = `{site}#{index}`, Group = region.Name, Uses = entry.Uses }, entry.Records, groundNear((low[1] + high[1]) / 2, (low[3] + high[3]) / 2, low[2]))
			end
		end
	end
end

--------------------------------------------------------------------------------
-- BODIES AND GEAR
--------------------------------------------------------------------------------
local function bodies()
	local RigBuilder, Keys, Clips = shared("Shared/Rig/RigBuilder"), shared("Shared/Rig/Keys"), shared("Shared/Rig/Clips")
	local function pose(group, name, blueprint, options, clip, yaw)
		if wanted and not wanted[name] then
			return
		end
		local rig = RigBuilder.build(blueprint, options)
		local frames = {}
		local idle = clip and Clips.get(clip)
		if idle then
			Keys.sample(idle, 0, frames)
			if idle.Two then
				Keys.gripLeft(frames)
			end
		end
		for _ = 1, 40 do
			rig:Apply(CFrame.new(), frames, 1 / 30)
		end
		local records = {}
		for _, part in rig.Model:GetDescendants() do
			if visible(part) then
				table.insert(records, read(part))
			end
		end
		rig:Destroy()
		addCell({ Name = name, Group = group, Yaw = yaw }, records, if group == "Weapons" then nil else 0)
	end
	local function sorted(list)
		local names = {}
		for name in list do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end
	if sections.foes then
		local config = shared("Configurations/EnemyConfig")
		for _, id in sorted(config.Enemies) do
			local enemy = config.get(id)
			pose("Foes", id, enemy.Rig, { Palette = config.Palettes[enemy.Palette or "Default"], Scale = enemy.Scale }, enemy.Idle)
		end
	end
	if sections.bosses then
		local config = shared("Configurations/BossConfig")
		for _, id in sorted(config.Bosses) do
			local boss = config.Bosses[id]
			pose("Bosses", id, boss.Rig, { Scale = boss.Scale, Seed = 3 }, boss.Idle)
		end
	end
	if sections.people then
		local config = shared("Configurations/NpcConfig")
		local idles = { Elder = "ElderIdle", Guard = "GuardIdle", Smith = "SmithIdle", Villager = "VillagerIdle", Ronin = "RoninIdle", Spirit = "SpiritIdle", Ranger = "RangerIdle", Child = "ChildIdle", Scholar = "ScholarIdle" }
		for _, id in sorted(config.Npcs) do
			local npc = config.get(id)
			pose("People", id, "Person", { Look = npc.Look, Scale = npc.Scale, Seed = #id }, idles[npc.Look.Build])
		end
	end
	if sections.weapons then
		local config = shared("Configurations/ItemConfig")
		for _, id in sorted(config.Items) do
			if config.get(id).Kind == "Weapon" then
				pose("Weapons", id, "WeaponStand", { Weapon = id }, nil, 74)
			end
		end
	end
	if sections.props then
		-- Everything a player can touch; the server places these after the world is built
		local Props = emulator:serverModule("ServerScriptService/WorldService/Kits/Props")
		local origin, upright = Vector3.new(0, 0, 0), CFrame.new()
		local function prop(name, build)
			local holder = Emulator.Instances.new("Model")
			build(holder)
			local records = {}
			for _, part in holder:GetDescendants() do
				if visible(part) then
					table.insert(records, read(part))
				end
			end
			addCell({ Name = name, Group = "Props" }, records, 0)
		end
		prop("Waystone", function(parent)
			Props.waystone(parent, { Id = "Sample", Name = "Sample", Position = origin })
		end)
		for _, tier in { "Wooden", "Iron", "Royal", "Eclipse" } do
			prop("Chest" .. tier, function(parent)
				Props.chest(parent, upright, tier, "Sample")
			end)
		end
		prop("Echo", function(parent)
			Props.echo(parent, origin, "Sample")
		end)
		prop("Updraft", function(parent)
			Props.updraft(parent, { Id = "Sample", Position = origin, Radius = 13, Top = 60 })
		end)
		prop("FlamePedestal", function(parent)
			Props.flamePedestal(parent, origin, "Sample", roblox.Color3.fromRGB(255, 170, 90), "Sample")
		end)
		local Relics = emulator:serverModule("ServerScriptService/WorldService/Kits/Relics")
		for _, id in { "Gravecap1", "Star1", "Book1", "TobinLocket", "RiftSouth" } do
			prop("Relic" .. id, function(parent)
				Relics.place(parent, origin, id, "Sample")
			end)
		end
	end
	if sections.armor then
		local config, ArmorBuilder = shared("Configurations/ItemConfig"), shared("Shared/Rig/ArmorBuilder")
		for _, id in sorted(config.Items) do
			if config.get(id).Kind == "Armor" then
				local character = emulator:buildCharacter("Armor")
				ArmorBuilder.build(character, id)
				Emulator.solveMotors(character)
				for _, joint in character:GetDescendants() do
					if joint.ClassName == "Weld" or (joint.ClassName == "Motor6D" and string.find(joint.Name, "Cape")) then
						joint.Part1.CFrame = joint.Part0.CFrame * joint.C0 * joint.C1:Inverse()
					end
				end
				local records = {}
				for _, part in character:GetDescendants() do
					if visible(part) then
						table.insert(records, read(part))
					end
				end
				addCell({ Name = id, Group = "Armor" }, records, nil)
			end
		end
	end
end

local finished = false
Emulator.Scheduler.spawnIn(emulator.server, function()
	bodies()
	finished = true
end)
emulator:run(30, function()
	return finished or #Emulator.Scheduler.errors > 0
end)
if sections.world then
	world()
end
if emulator:reportErrors() > 0 then
	process.exit(1)
end
table.sort(cells, function(a, b)
	return if a.group == b.group then a.name < b.name else a.group < b.group
end)
fs.writeFile(out, serde.encode("json", { materials = materials, cells = cells }))
for _, cell in cells do
	print(string.format(
		"%-16s %-30s x%-4d %5.1f x%5.1f x%5.1f  %4d parts  %3d%% boxes  %2d colours  loose %-2d flicker %-3d %5.1f  %s",
		cell.group, cell.name, cell.uses, cell.size[1], cell.size[2], cell.size[3], cell.count, cell.blocks * 100, cell.colors, cell.loose, cell.flicker, cell.flickerArea, table.concat(cell.materials, " ")
	))
end
print(`{#cells} models`)
