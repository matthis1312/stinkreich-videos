--!nonstrict
--[[
	Hunter
	Collects torn pages the way players do: with the toys of the place and the real movement
	code. The recipe says where it starts and which toy comes first, the rest is running,
	jumping and gliding.
]]
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3

local Hunter = {}

-- Start: a place on the ground to begin from. Toy: kind and place of what carries first.
-- Rise: how high (feet) the warm air is used. Via: places to pass on the way.
Hunter.Recipes = {
	Village_1 = { Start = { -20, 14, 14 } },
	Village_2 = { Toy = "Bounce", At = { 20, 72 } },
	Village_3 = { Toy = "Lift", At = { -74, 58 }, Rise = 50 },
	Village_4 = { Start = { 44, 14, -70 }, Via = { { 40, -112 } } },
	Meadow_1 = { Leaves = { -318, 18 } },
	Meadow_2 = { Toy = "Bounce", At = { -359, -46 } },
	Meadow_3 = { Toy = "Bounce", At = { -213, 83 } },
	Meadow_4 = { Start = { -270, 14, 100 } },
	Bay_1 = { Toy = "Stream", At = { 56, 414 }, From = 1 },
	Bay_2 = { Toy = "Bounce", At = { 84, 262 } },
	Bay_3 = { Start = { -70, 8, 414 } },
	Bay_4 = { Toy = "Lift", At = { -14, 382 }, Rise = 36 },
	Hills_1 = { Toy = "Lift", At = { 322, -36 }, Rise = 50 },
	Hills_2 = { Toy = "Lift", At = { 238, 64 }, Rise = 44 },
	Hills_3 = { Start = { 360, 16, 20 } },
	Hills_4 = { Toy = "Lift", At = { 318, -8 }, Rise = 80 },
	Isles_1 = { Toy = "Bounce", At = { -104, -338 } },
	Isles_2 = { Start = { 96, 90, -340 } },
	Isles_3 = { Toy = "Bounce", At = { 36, -414 } },
	Isles_4 = { Start = { -56, 72, -240 } },
}

function Hunter.collect(set, names)
	local world, actor, pilot, bot = set.world, set.actor, set.pilot, set.bot
	local data = actor:data()
	local pages = {}
	for _, page in world.game.Secrets.Pages do
		pages[page.Id] = page.Position
	end
	for _, name in names do
		local recipe, goal = Hunter.Recipes[name], pages[name]
		local function done()
			return data.Sketches[name] == true
		end
		local first = world:now()
		if recipe.Start then
			actor:teleport(Vector3.new(recipe.Start[1], recipe.Start[2], recipe.Start[3]))
			world:run(0.5)
		elseif recipe.Leaves then
			local leaves = {}
			local stairs = bot:toy("Grow", recipe.Leaves[1], recipe.Leaves[2])
			for _, part in stairs.Model:GetDescendants() do
				if part:IsA("BasePart") and part.CanCollide and string.find(part.Name, "_Leaf") then
					table.insert(leaves, part)
				end
			end
			table.sort(leaves, function(a, b)
				return a.Position.Y < b.Position.Y
			end)
			actor:teleport(leaves[1].Position + Vector3.new(0, 4, 0))
			world:run(0.4)
			for _, leaf in leaves do
				pilot:walkTo(leaf.Position, 2, 0.8)
			end
		else
			local toy = bot:toy(recipe.Toy, recipe.At[1], recipe.At[2])
			if recipe.Toy == "Bounce" then
				actor:teleport(bot:top(toy) + Vector3.new(0, 6, 0))
				pilot:run(2, function()
					return pilot:root().AssemblyLinearVelocity.Y > 20 or pilot.c.Movement.Mode == "Fly"
				end)
			elseif recipe.Toy == "Lift" then
				bot:rise(toy, recipe.Rise)
			elseif recipe.Toy == "Stream" then
				actor:teleport(toy.Model:FindFirstChild("P" .. recipe.From, true).WorldPosition + Vector3.new(0, 3.4, 0))
				pilot:run(2, function()
					return pilot.c.Movement.Mode == "Ride"
				end)
				pilot:run(9, function()
					return pilot.c.Movement.Mode == "Walk"
				end)
			end
		end
		for _, point in recipe.Via or {} do
			bot:walk(Vector3.new(point[1], 0, point[2]), 4, 12)
		end
		local found = bot:reach(goal, 9, done)
		world:check(`{name} can be collected`, found, `{pilot:position()} {goal}, {(pilot:position() - goal).Magnitude} away, {pilot.c.Movement.Mode}`)
		if found then
			world:note(string.format("%s after %.1f s", name, world:now() - first))
		end
		world:run(0.3)
	end
end

return Hunter
