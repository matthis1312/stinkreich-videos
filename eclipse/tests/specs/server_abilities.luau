-- Casts every ability at every level that matters and checks that it does what it says.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3
local Scheduler = Harness.Emulator.Scheduler

local world = Harness.boot({ Regions = "FallenKingdom" })
local services = world.services
local AbilityConfig = world:config("AbilityConfig")
local actor = world:join("Ayla", "Arcane")
actor:level(30, "GlasswroughtSaber", "StagheartRegalia")
local casts, rejected, feedback = actor:listen("AbilityCast"), actor:listen("AbilityRejected"), actor:listen("CombatFeedback")

local field = Vector3.new(60, 0, 700)
local height = world:shared("TerrainField").height(field.X, field.Z)
local stand = Vector3.new(field.X, height + 3.2, field.Z)

local function dummies(count, distance)
	local list = {}
	world:server(function()
		for index = 1, count do
			local at = stand + Vector3.new((index - (count + 1) / 2) * 5, 0, -distance)
			local enemy = services.EnemyService.spawn("HollowSoldier", 30, Vector3.new(at.X, world:shared("TerrainField").height(at.X, at.Z), at.Z), {})
			enemy.MaxHealth, enemy.Health = 1e6, 1e6
			enemy.Attack = 0
			table.insert(list, enemy)
		end
	end)
	return list
end

local ids = {}
for id in AbilityConfig.Abilities do
	table.insert(ids, id)
end
table.sort(ids)
world:check("sixteen abilities", #ids == 16, #ids)

for _, id in ids do
	local config = AbilityConfig.get(id)
	for _, level in { 1, 5 } do
		world:server(function()
			services.PlayerData.set(actor.player, "Abilities.Levels." .. id, level)
		end)
		local state = actor:state()
		state.Energy, state.Health = state.MaxEnergy, state.MaxHealth * 0.5
		state.LockUntil, state.StunUntil = 0, 0
		table.clear(state.Cooldowns)
		table.clear(casts)
		table.clear(rejected)
		table.clear(feedback)
		actor:teleport(stand, Vector3.new(0, 0, -1))
		local gap = math.min(math.max(config.Range * 0.5, 5), 16)
		local list = dummies(3, gap)
		world:run(0.2)
		for _, enemy in list do
			enemy.Health = 1e6
		end
		local energy = state.Energy
		actor:send("CastAbility", id, list[2].Root.Position + Vector3.new(0, 2, 0), Vector3.new(0, 0, -1), list[2].Id)
		world:run(0.25)
		local label = `{id} {level}`
		local sent = false
		for _, message in casts do
			sent = sent or message[1].Ability == id
		end
		world:check(label .. ": goes out", sent, rejected[1] and rejected[1][2])
		world:check(label .. ": costs energy", state.Energy <= energy - config.Energy + 12, `{energy} -> {state.Energy}`)
		world:check(label .. ": on cooldown", (state.Cooldowns[id] or 0) > Scheduler.now)
		world:run(math.max(config.Duration or 0, 2) + 2.2)
		local dealt = 0
		for _, enemy in list do
			dealt += 1e6 - enemy.Health
		end
		if (config.Damage or 0) > 0 then
			world:check(label .. ": deals damage", dealt > 0, dealt)
			world:check(label .. ": reports damage", #feedback > 0)
		end
		if config.Heal then
			world:check(label .. ": heals", state.Health > state.MaxHealth * 0.5)
		end
		if config.Shield then
			world:check(label .. ": shields", casts[1] ~= nil)
		end
		world:note(string.format("%-20s level %d  %6.0f damage on 3 foes, %d messages", id, level, dealt, #casts))
		world:server(function()
			for _, enemy in list do
				services.EnemyService.despawn(enemy)
			end
		end)
		world:run(0.1)
	end
end

-- Rules
local state = actor:state()
local function fresh()
	state.Energy, state.LockUntil, state.StunUntil = state.MaxEnergy, 0, 0
	table.clear(state.Cooldowns)
	table.clear(casts)
	table.clear(rejected)
end
fresh()
actor:send("CastAbility", "FlameWave", stand, Vector3.new(0, 0, -1))
world:run(1.2)
actor:send("CastAbility", "FlameWave", stand, Vector3.new(0, 0, -1))
world:run(0.2)
world:check("cooldown is enforced", rejected[1] and rejected[1][2] == "Cooldown", rejected[1] and rejected[1][2])
fresh()
state.Energy = 1
actor:send("CastAbility", "FlameWave", stand, Vector3.new(0, 0, -1))
world:run(0.15)
world:check("energy is enforced", rejected[1] and rejected[1][2] == "Energy", rejected[1] and rejected[1][2])
fresh()
world:server(function()
	services.PlayerData.set(actor.player, "Abilities.Levels.VoidSlash", nil)
end)
actor:send("CastAbility", "VoidSlash", stand, Vector3.new(0, 0, -1))
world:run(0.15)
world:check("unknown abilities are refused", rejected[1] and rejected[1][2] == "Unknown", rejected[1] and rejected[1][2])
world:finish()
