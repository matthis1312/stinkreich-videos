--!nonstrict
--[[
	Spells
	Casts abilities with the real keys on a real client while a second client watches, and
	looks at everything that should follow: the server's damage, effects on both screens, a
	sound, an animation, and that nothing is left lying around afterwards.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode

local Spells = {}

-- A floor of its own, away from safe ground and from everybody else
local FLOOR = Vector3.new(60, 200, 640)
local STAND = FLOOR + Vector3.new(0, 5, 12)

-- Writes down which shapes and particles are asked for
local SHAPES = { "ring", "sigil", "dome", "pillar", "crescent", "flying", "lightning", "comet", "cracks", "rubble", "shards", "gather", "afterimage", "flash" }
local function spy(pilot)
	local record = { Parts = 0, Bursts = 0, Lights = 0, Seen = {} }
	pilot:call(function()
		local shapes = pilot.c.Vfx.Shapes
		for _, name in SHAPES do
			local original = shapes[name]
			assert(original, name)
			shapes[name] = function(...)
				record.Seen[name] = true
				return original(...)
			end
		end
	end)
	pilot:call(function()
		local pool = pilot.c.Vfx.Pool
		local part, burst, stream, light = pool.part, pool.burst, pool.stream, pool.light
		pool.part = function(shape, color, ...)
			record.Parts += 1
			record.Seen["part " .. shape] = true
			return part(shape, color, ...)
		end
		pool.burst = function(where, preset, ...)
			record.Bursts += 1
			record.Seen["burst " .. preset] = true
			return burst(where, preset, ...)
		end
		pool.stream = function(parent, preset, ...)
			record.Seen["stream " .. preset] = true
			return stream(parent, preset, ...)
		end
		pool.light = function(...)
			record.Lights += 1
			return light(...)
		end
	end)
	function record:Clear()
		record.Parts, record.Bursts, record.Lights = 0, 0, 0
		record.Seen = {}
	end
	function record:Words()
		local list = {}
		for word in record.Seen do
			table.insert(list, word)
		end
		table.sort(list)
		return table.concat(list, ", ")
	end
	return record
end

function Spells.boot()
	local world = Harness.boot({ Place = "build/test.rbxl", Regions = "FallenKingdom", Terrain = false, Client = true })
	local actor = world:join("Ayla", "Arcane")
	local watcher = world:join("Borin", "Shadow")
	local pilot, other = Pilot.new(world, actor), Pilot.new(world, watcher)
	world:check("both players are in the world", pilot:ready() and other:ready())
	world:run(5)
	actor:level(40, "GlasswroughtSaber", "StagheartRegalia")
	local services = world.services
	world:server(function()
		local floor = world.emulator.Instances.new("Part")
		floor.Name = "TestFloor"
		floor.Size = Vector3.new(160, 4, 160)
		floor.CFrame = roblox.CFrame.new(FLOOR)
		floor.Anchored = true
		floor.Parent = world.workspace.Regions -- where creatures look for ground
		-- Visitors would spoil the measurements
		for _, enemy in services.EnemyService.All do
			if (enemy.Position - STAND).Magnitude < 200 then
				services.EnemyService.despawn(enemy)
			end
		end
	end)
	world:run(0.5)
	actor:teleport(STAND, Vector3.new(0, 0, -1))
	watcher:teleport(STAND + Vector3.new(14, 0, 4), Vector3.new(-1, 0, -1))
	world:run(1)
	return { World = world, Actor = actor, Watcher = watcher, Pilot = pilot, Other = other, Mine = spy(pilot), Theirs = spy(other), Words = {} }
end

local function sounds(pilot)
	local total = 0
	for _, count in pilot.c.Audio.Played do
		total += count
	end
	return total
end

local function foes(test, count, distance)
	local list = {}
	local services = test.World.services
	test.World:server(function()
		for index = 1, count do
			local at = STAND + Vector3.new((index - (count + 1) / 2) * 5, -3.4, -distance)
			local enemy = services.EnemyService.spawn("HollowSoldier", 30, at, {})
			enemy.MaxHealth, enemy.Health, enemy.Attack = 1e6, 1e6, 0
			table.insert(list, enemy)
		end
	end)
	return list
end

function Spells.cast(test, id, level)
	local world, actor, pilot = test.World, test.Actor, test.Pilot
	local services = world.services
	local config = world:config("AbilityConfig").get(id)
	local slot = if config.Slot == "Ultimate" then 4 else 1
	world:server(function()
		services.PlayerData.set(actor.player, "Abilities.Levels." .. id, level)
		services.PlayerData.set(actor.player, "Abilities.Hotbar." .. slot, id)
		local state = actor:state()
		state.Energy, state.Health = state.MaxEnergy, state.MaxHealth * 0.6
		state.LockUntil, state.StunUntil = 0, 0
		table.clear(state.Cooldowns)
	end)
	table.clear(pilot.c.Abilities.Cooling)
	actor:teleport(STAND, Vector3.new(0, 0, -1))
	local list = foes(test, 3, math.clamp(config.Range * 0.5, 5, 14))
	world:run(0.7)
	pilot:look(Vector3.new(0, 0, -1))
	for _, enemy in list do
		enemy.Health = 1e6
	end
	local accepted = false
	local connection = pilot.c.Abilities.Cast:Connect(function(cast)
		accepted = accepted or cast == id
	end)
	test.Mine:Clear()
	test.Theirs:Clear()
	local energy, heard = actor:state().Energy, sounds(pilot)
	local label = `{id} {level}`
	pilot:tap(({ K.One, K.Two, K.Three, K.Four })[slot])
	local played, peak = false, 0
	local seconds = math.max(config.Duration or 0, (config.Hits or 0) * (config.Interval or 0) + (config.CastTime or 0), 1.6) + 1.6
	local spent = energy
	local passed = 0
	while passed < seconds do
		world:run(0.1)
		passed += 0.1
		if passed < 0.5 then
			spent = math.min(spent, actor:state().Energy)
		end
		local avatar = pilot.c.Characters.Mine
		played = played or (avatar and avatar.Action.Clip ~= nil and avatar.Action.Clip.Id == config.Clip)
		peak = math.max(peak, pilot.c.Vfx.Pool.Live.Parts)
	end
	connection:Disconnect()
	local dealt = 0
	for _, enemy in list do
		dealt += 1e6 - enemy.Health
	end
	world:check(`{label}: the key casts it`, accepted)
	world:check(`{label}: costs energy`, spent <= energy - config.Energy + 8, `{energy} -> {spent}`)
	world:check(`{label}: the caster moves`, played, config.Clip)
	world:check(`{label}: can be seen`, test.Mine.Parts + test.Mine.Bursts >= 6, `{test.Mine.Parts} parts, {test.Mine.Bursts} bursts`)
	world:check(`{label}: others see it too`, test.Theirs.Parts + test.Theirs.Bursts >= 6, `{test.Theirs.Parts} parts, {test.Theirs.Bursts} bursts`)
	world:check(`{label}: can be heard`, sounds(pilot) > heard)
	if (config.Damage or 0) > 0 then
		world:check(`{label}: hurts`, dealt > 0, dealt)
	end
	test.Words[id] = test.Mine:Words()
	world:note(`{label}: {test.Mine.Parts} parts (at most {peak} at once), {test.Mine.Bursts} bursts: {test.Words[id]}`)
	world:server(function()
		for _, enemy in list do
			services.EnemyService.despawn(enemy)
		end
	end)
	-- Scars in the floor may stay a few seconds, nothing may stay for good
	local waited = 0
	while pilot.c.Vfx.Pool.Live.Parts > 12 and waited < 6 do
		world:run(0.5)
		waited += 0.5
	end
	world:check(`{label}: tidies up`, pilot.c.Vfx.Pool.Live.Parts <= 12, pilot.c.Vfx.Pool.Live.Parts)
	pilot:healthy(label)
end

function Spells.transform(test, id)
	local world, actor, pilot = test.World, test.Actor, test.Pilot
	world:server(function()
		world.services.PlayerData.set(actor.player, "Unlocks.Forms." .. id, true)
		world.services.PlayerData.set(actor.player, "Form", id)
		local state = actor:state()
		state.LockUntil, state.StunUntil = 0, 0
		state.Awakening = 100
		world.services.CombatService.giveAwakening(state, 1)
	end)
	actor:teleport(STAND, Vector3.new(0, 0, -1))
	world:run(0.5)
	test.Mine:Clear()
	test.Theirs:Clear()
	pilot:tap(K.G)
	world:run(1)
	world:check(`{id}: the key awakens it`, actor.player:GetAttribute("Form") == id, actor.player:GetAttribute("Form"))
	world:run(4)
	world:check(`{id}: can be seen by both`, test.Mine.Parts + test.Mine.Bursts >= 8 and test.Theirs.Parts + test.Theirs.Bursts >= 8, `{test.Mine.Parts + test.Mine.Bursts} / {test.Theirs.Parts + test.Theirs.Bursts}`)
	test.Words[id] = test.Mine:Words()
	world:run(17)
	world:check(`{id}: ends again`, actor.player:GetAttribute("Form") == nil, actor.player:GetAttribute("Form"))
	pilot:healthy(id)
	test.Other:healthy(id .. " (watching)")
end

-- No two spells may look alike
function Spells.compare(test)
	local owners = {}
	for id, words in test.Words do
		local twin = owners[words]
		test.World:check(`{id} looks like nothing else`, twin == nil, twin)
		owners[words] = id
	end
end

-- The abilities of a school in their order, each at the lowest and the highest level
function Spells.school(test, school)
	local config = test.World:config("AbilityConfig")
	for _, id in config.Order do
		if config.get(id).School == school then
			Spells.cast(test, id, 1)
			Spells.cast(test, id, 5)
		end
	end
end

return Spells
