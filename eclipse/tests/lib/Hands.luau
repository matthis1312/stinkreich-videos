--!nonstrict
--[[
	Hands
	Uses everything a region offers with the real key: waystones, chests, echoes, braziers
	and every person who can be talked to. Terrain is left out, so the test brings its own
	floor to wherever the player has to stand.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode

return function(region)
	local world = Harness.boot({
		Place = "build/test.rbxl",
		Regions = if region == "FallenKingdom" then region else "FallenKingdom," .. region,
		Terrain = false,
		Client = true,
	})
	local actor = world:join("Ayla", "Flame")
	local pilot = Pilot.new(world, actor)
	world:check("the client is ready", pilot:ready())
	local c, services = pilot.c, world.services
	local layout = world:config("WorldLayout")
	local content = world:config("WorldContent")
	actor:level(50, "FirstLight", "SkybornVestments")
	local floor = world:server(function()
		for _, enemy in services.EnemyService.All do
			services.EnemyService.despawn(enemy)
		end
		local part = world.emulator.Instances.new("Part")
		part.Name = "TestFloor"
		part.Size = Vector3.new(14, 1, 14)
		part.Anchored = true
		part.Parent = world.workspace.Regions
		return part
	end)
	local heard = {}
	local function here(position)
		return layout.regionAt(position) == region
	end

	-- Stands next to something with the floor under the feet, uses it and looks at what follows
	local function use(label, root, done)
		if not root then
			world:check(`{label}: exists`, false)
			return
		end
		local position = root.Position
		local reach = math.max(root.Size.X, root.Size.Z) / 2 + 2.5
		local stand = position + Vector3.new(0, 0, reach)
		world:server(function()
			floor.CFrame = roblox.CFrame.new(stand - Vector3.new(0, 2.5, 0))
		end)
		actor:teleport(stand + Vector3.new(0, 1.5, 0), Vector3.new(0, 0, -1))
		pilot:run(0.5)
		for _ = 1, 3 do
			if c.Cinematics.Playing then
				pilot:tap(K.Return)
				pilot:run(1)
			end
		end
		local prompt = root:FindFirstChildOfClass("ProximityPrompt")
		local used, other = pilot:use(prompt and prompt.ActionText)
		world:check(`{label}: the prompt is offered`, used, other or "none")
		pilot:run(0.5)
		world:check(`{label}: works`, done())
	end
	local function object(name)
		local found = world.workspace.InteractiveObjects:FindFirstChild(name, true)
		return found and (found:FindFirstChild("Root") or (found:IsA("BasePart") and found))
	end

	local total = 0
	for _, stone in layout.Waystones do
		if here(stone.Position) then
			total += 1
			use("waystone " .. stone.Id, object("Waystone_" .. stone.Id), function()
				return actor:data().Unlocks.Waystones[stone.Id] == true and actor:data().LastWaystone == stone.Id
			end)
		end
	end
	for _, chest in content.Chests do
		if here(chest[3]) then
			total += 1
			local before = actor:data().Gold
			use("chest " .. chest[1], object("Chest_" .. chest[1]), function()
				return actor:data().Chests[chest[1]] ~= nil and actor:data().Gold > before
			end)
		end
	end
	for _, echo in content.Echoes do
		if here(echo[2]) then
			total += 1
			use("echo " .. echo[1], object("Echo_" .. echo[1]), function()
				return actor:data().Unlocks.Echoes[echo[1]] == true
			end)
		end
	end
	for _, flame in content.Flames do
		if here(flame.Position) then
			total += 1
			use("flame " .. flame.Id, object("Flame_" .. flame.Id), function()
				return actor:data().Unlocks.Flames[flame.Id] == true
			end)
		end
	end
	for _, npc in world.workspace.NPCs:GetDescendants() do
		if npc:IsA("ProximityPrompt") and here(npc.Parent.Position) then
			total += 1
			local label = "talking to " .. npc.ObjectText
			use(label, npc.Parent, function()
				return c.Dialogue.Current ~= nil
			end)
			heard[npc.ObjectText] = true
			pilot:call(function()
				c.Dialogue.leave()
			end)
			pilot:run(0.6)
			world:check(`{label}: can be left again`, c.Dialogue.Current == nil and not c.Input.Locked)
		end
	end
	world:check("there is plenty to find", total >= 8, total)
	world:note(`{region}: {total} things used`)
	pilot:healthy(region)
	world:finish()
end
