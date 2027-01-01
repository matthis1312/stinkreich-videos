--!nonstrict
--[[
	Walk
	Looks for a way on foot from a region's waystone to everything in it, over the real terrain
	and the real parts: A* on a 3-stud grid. A step may rise as far as a jump with a pull-up
	reaches and drop as far as anyone would jump. Vines, updrafts and gliding are not used, so
	a place that is only reached that way is listed by its spec.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Spatial = require("../emulator/Spatial")
local Types = require("../emulator/Types")

local Vector3 = roblox.Vector3
local ONLY = require("@lune/process").env.ONLY
local GRID, RISE, DROP = 3, 7, 26

return function(region, options)
	local world = Harness.boot({ Regions = if region == "FallenKingdom" then region else "FallenKingdom," .. region })
	local layout, content, npcs = world:config("WorldLayout"), world:config("WorldContent"), world:config("NpcConfig")
	local workspace = world.workspace
	local params = Types.RaycastParams.new()
	params.FilterType = roblox.Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain, workspace.Regions }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local down = Vector3.new(0, -(RISE + DROP), 0)

	-- Ground under (x, z) for someone whose feet are at `y`, with room to stand
	local function ground(x, y, z)
		local top = y + RISE
		for _ = 1, 3 do
			local hit = Spatial.raycast(workspace, Vector3.new(x, top, z), down, params)
			if not hit then
				return nil
			end
			if hit.Normal.Y > 0.55 and not Spatial.raycast(workspace, hit.Position + Vector3.new(0, 0.4, 0), Vector3.new(0, 4.4, 0), params) then
				return hit.Position.Y
			end
			top = hit.Position.Y - 5
			if y - top > DROP then
				return nil
			end
		end
		return nil
	end
	local function key(ix, iy, iz)
		return (ix + 4000) * 1e9 + (iz + 4000) * 1e4 + iy + 1000
	end

	-- Every way out of `start`, once; destinations are then looked up in what was reached
	local goals = {}
	local function goal(label, position, near)
		if layout.regionAt(position) == region and not (options.Skip or {})[label] and not (ONLY and not string.find(label, ONLY)) then
			table.insert(goals, { Label = label, Position = position, Near = near })
		end
	end
	-- Where it came to stand, which may be lower than where it was asked for
	local function placed(name, hint)
		local found = workspace.InteractiveObjects:FindFirstChild(name, true)
		local root = found and (found:FindFirstChild("Root") or (found:IsA("BasePart") and found))
		return if root then root.Position else hint
	end
	for _, stone in layout.Waystones do
		goal("waystone " .. stone.Id, stone.Position, 9)
	end
	for id, npc in npcs.Npcs or npcs.All or {} do
		if type(npc) == "table" and npc.Position then
			goal("person " .. tostring(npc.Name or id), npc.Position, 9)
		end
	end
	for _, chest in content.Chests do
		goal("chest " .. chest[1], placed("Chest_" .. chest[1], chest[3]), 9)
	end
	for _, echo in content.Echoes do
		goal("echo " .. echo[1], placed("Echo_" .. echo[1], echo[2]), 9)
	end
	for _, camp in content.Camps do
		goal("camp " .. camp.Id, camp.Position, 12)
	end
	for id, arena in layout.Arenas do
		goal("arena " .. id, arena.Gate, 14)
	end

	local function search(from, to)
		local open, size = {}, 0
		local function push(node)
			size += 1
			local index = size
			while index > 1 do
				local parent = index // 2
				if open[parent].f <= node.f then
					break
				end
				open[index] = open[parent]
				index = parent
			end
			open[index] = node
		end
		local function pop()
			local best, last = open[1], open[size]
			open[size] = nil
			size -= 1
			if size > 0 then
				local index = 1
				while true do
					local child = index * 2
					if child > size then
						break
					end
					if child < size and open[child + 1].f < open[child].f then
						child += 1
					end
					if open[child].f >= last.f then
						break
					end
					open[index] = open[child]
					index = child
				end
				open[index] = last
			end
			return best
		end
		local target = to.Position
		local closest, closed = math.huge, {}
		local startY = ground(from.X, from.Y + 2, from.Z) or from.Y
		push({ x = math.round(from.X / GRID), z = math.round(from.Z / GRID), y = startY, g = 0, f = 0 })
		local steps = 0
		while size > 0 and steps < 30000 do
			local node = pop()
			local id = key(node.x, math.round(node.y / 5), node.z)
			if closed[id] then
				continue
			end
			closed[id] = true
			steps += 1
			local here = Vector3.new(node.x * GRID, node.y, node.z * GRID)
			local left = (here - target).Magnitude
			closest = math.min(closest, left)
			if left < to.Near then
				return true, node.g, steps
			end
			for index = 0, 7 do
				local angle = index * math.pi / 4
				local nx, nz = node.x + math.round(math.cos(angle)), node.z + math.round(math.sin(angle))
				local y = ground(nx * GRID, node.y, nz * GRID)
				if y and not closed[key(nx, math.round(y / 5), nz)] then
					-- Nothing between at chest height above the higher of the two
					local high = math.max(node.y, y) + 2.6
					local a = Vector3.new(here.X, high, here.Z)
					local b = Vector3.new(nx * GRID, high, nz * GRID)
					if not Spatial.raycast(workspace, a, b - a, params) then
						local g = node.g + (b - a).Magnitude + math.abs(y - node.y) * 0.6
						push({ x = nx, z = nz, y = y, g = g, f = g + (Vector3.new(b.X, y, b.Z) - target).Magnitude * 1.5 })
					end
				end
			end
		end
		return false, closest, steps
	end

	for _, item in goals do
		-- From the nearest waystone
		local from, best = nil, math.huge
		for _, stone in layout.Waystones do
			local distance = (stone.Position - item.Position).Magnitude
			if distance < best and item.Label ~= "waystone " .. stone.Id and math.abs(stone.Position.Y - item.Position.Y) < 200 then
				from, best = stone, distance
			end
		end
		if from then
			local found, length, steps = search(from.Position + Vector3.new(0, 1, 4), item)
			world:check(`{item.Label} can be walked to from {from.Id}`, found, `closest {math.floor(length)} studs, {steps} steps, at {item.Position}`)
		end
	end
	world:finish()
end
