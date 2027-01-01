--!nonstrict
--[[
	Bestiary
	Every kind of enemy on a real client: its body, each of its attacks, its warnings, how
	it takes a hit, how it falls apart. One bad body used to stop all of them from moving,
	so none may be left out.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Vector3 = roblox.Vector3
local FLOOR = Vector3.new(60, 200, 640)

return function(part, parts)
	local world = Harness.boot({ Place = "build/test.rbxl", Regions = "FallenKingdom", Terrain = false, Client = true })
	local actor = world:join("Ayla", "Flame")
	local pilot = Pilot.new(world, actor)
	world:check("the client is ready", pilot:ready())
	actor:level(30, "GlasswroughtSaber", "StagheartRegalia")
	local services, c = world.services, pilot.c
	local EnemyConfig = world:config("EnemyConfig")
	local brain = world.emulator:serverModule("ServerScriptService/EnemyService/Brain")
	world:server(function()
		local floor = world.emulator.Instances.new("Part")
		floor.Name = "TestFloor"
		floor.Size = Vector3.new(200, 4, 200)
		floor.CFrame = roblox.CFrame.new(FLOOR)
		floor.Anchored = true
		floor.Parent = world.workspace.Regions -- where creatures look for ground
	end)
	world:run(0.5)
	local ids = {}
	for _, group in { EnemyConfig.Enemies, EnemyConfig.Variants } do
		for id in group do
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local ground = FLOOR + Vector3.new(0, 2, 0)
	for index, id in ids do
		if index % parts ~= part then
			continue
		end
		local config = EnemyConfig.get(id)
		local check = function(label, ...)
			world:check(`{id}: {label}`, ...)
		end
		actor:teleport(ground + Vector3.new(0, 3, 12), Vector3.new(0, 0, -1))
		local enemy = world:server(function()
			local spawned = services.EnemyService.spawn(id, 30, ground + Vector3.new(0, 0, -12), {})
			spawned.MaxHealth, spawned.Health, spawned.Attack = 1e6, 1e6, 0.01
			return spawned
		end)
		pilot:run(1)
		local seen = c.Enemies.All[enemy.Id]
		check("has a body", seen ~= nil and seen.Body ~= nil)
		if not seen or not seen.Body then
			continue
		end
		-- Walks up to the player
		local before = seen.Shown
		actor:teleport(ground + Vector3.new(0, 3, 26), Vector3.new(0, 0, -1))
		world:server(function()
			brain.alert(enemy, actor.player)
		end)
		-- Some begin with an attack from where they stand
		pilot:run(1.6)
		pilot:run(7, function()
			return (seen.Shown - before).Magnitude > 2
		end)
		check("moves", seen.Shown and (seen.Shown - before).Magnitude > (if config.Keep then 0.3 else 2), seen.Shown and (seen.Shown - before).Magnitude)
		-- Every attack, one after the other
		for _, attack in config.Attacks do
			local only = table.clone(config)
			only.Attacks = { attack }
			enemy.Config = only
			world:server(function()
				table.clear(enemy.Cooldowns or {})
			end)
			local played, drawn, heard = false, 0, 0
			for _ = 1, 60 do
				-- Far enough away to see what flies
				local low = if attack.Shape == "Projectile" then math.max(attack.Min or 0, 16) else attack.Min or 0
				local gap = math.clamp(((attack.Min or 0) + (attack.Max or 10)) / 2, 4, 24)
				if not actor:living() then
					break
				end
				actor:state().Health = actor:state().MaxHealth
				local away = ((actor:position() - enemy.Position) * Vector3.new(1, 0, 1)).Magnitude - enemy.Radius
				if away < low or away > (attack.Max or 10) then
					local way = Vector3.new(0, 0, if enemy.Position.Z > FLOOR.Z then -1 else 1) -- never off the edge
					actor:teleport(Vector3.new(enemy.Position.X, ground.Y + 3, enemy.Position.Z) + way * (gap + enemy.Radius), -way)
				end
				pilot:run(0.1)
				played = played or seen.Body.Actor.Action:IsPlaying(attack.Clip)
				for _ in c.Hazards.Live do
					drawn += 1
				end
				if played and heard > 16 and (drawn > 0 or attack.Shape ~= "Projectile") then
					break
				end
				heard += if played then 1 else 0
			end
			check(`{attack.Id} plays`, played, `{attack.Clip}, {enemy.State}, {(actor:position() - enemy.Position).Magnitude} away`)
			if attack.Telegraph or attack.Shape == "Projectile" then
				check(`{attack.Id} can be read`, drawn > 0, drawn)
			end
		end
		enemy.Config = config
		-- Burning, slowed and stunned bodies show it
		world:server(function()
			enemy.Root:SetAttribute("Burn", 1)
			enemy.Root:SetAttribute("Slow", true)
		end)
		pilot:run(0.4)
		check("burns", seen.Flames ~= nil)
		world:server(function()
			enemy.Root:SetAttribute("Burn", nil)
			enemy.Root:SetAttribute("Slow", nil)
			enemy.Root:SetAttribute("Stun", "Shock")
		end)
		pilot:run(0.4)
		check("is dazed", seen.Stars ~= nil and seen.Flames == nil)
		world:server(function()
			enemy.Root:SetAttribute("Stun", nil)
			enemy.Health = 1
			services.CombatService.damage(actor.player, enemy, { Multiplier = 5, Source = "Attack" })
		end)
		pilot:run(0.5)
		check("falls", not enemy.Alive and seen.DeadSince ~= nil)
		pilot:run(5)
		check("dissolves", c.Enemies.All[enemy.Id] == nil)
		if not pilot:healthy(id) then
			break
		end
	end
	world:finish()
end
