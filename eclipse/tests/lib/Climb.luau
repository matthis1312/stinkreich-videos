-- Every wall of vines is climbed to the top with the real movement code, and its chest opened.
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")
local Vector3 = roblox.Vector3

return function(region)
	local world = Harness.boot({ Regions = if region == "FallenKingdom" then region else "FallenKingdom," .. region, Terrain = false, Client = true })
	local actor = world:join("Ayla", "Flame")
	local pilot = Pilot.new(world, actor)
	pilot:ready()
	actor:level(50, "FirstLight", "SkybornVestments")
	world:server(function()
		for _, enemy in world.services.EnemyService.All do
			world.services.EnemyService.despawn(enemy)
		end
	end)
	local Field = world:shared("TerrainField")
	for _, rock in world:config("WorldLayout").Lookouts do
		if rock.Region ~= region then
			continue
		end
		local ground = if rock.Cavern then Field.cavern(rock.X, rock.Z) else Field.height(rock.X, rock.Z)
		world:server(function()
			local floor = world.emulator.Instances.new("Part")
			floor.Size = Vector3.new(60, 10, 60)
			floor.CFrame = roblox.CFrame.new(rock.X, ground - 5, rock.Z)
			floor.Anchored = true
			floor.Parent = world.workspace.Regions
		end)
		world:run(0.5) -- until the floor has reached the client
		local yaw = math.rad(rock.Yaw)
		local out = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
		actor:teleport(Vector3.new(rock.X, ground + 3, rock.Z) + out * 13, -out)
		pilot:run(1.5)
		if pilot.c.Cinematics.Playing then
			pilot:tap(roblox.Enum.KeyCode.Return)
			pilot:run(2.5)
		end
		pilot:look(-out)
		local movement = pilot.c.Movement
		local seen = {}
		pilot:stick(0, -1)
		pilot:run(rock.Height / 11 + 8, function()
			seen[movement.Mode] = true
			return actor:position().Y > ground + rock.Height + 2 and movement.Mode == "Ground"
		end)
		pilot:stick(0, 0)
		world:check(`{rock.Id}: the vines can be climbed`, seen.Climb == true, `{movement.Mode} {(actor:position() - Vector3.new(rock.X, ground, rock.Z))} out {out}`)
		world:check(`{rock.Id}: stands on top`, actor:position().Y > ground + rock.Height + 2, `{movement.Mode} {actor:position() - Vector3.new(rock.X, ground, rock.Z)}`)
		world:check(`{rock.Id}: has a chest up there`, (function()
			for _, model in world.workspace:GetDescendants() do
				if model.Name == "Chest_" .. rock.Id then
					return model:GetPivot().Position.Y > ground + rock.Height - 2
				end
			end
			return false
		end)())
	end
	world:finish()
end
