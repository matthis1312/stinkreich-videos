--!nonstrict
-- Flame: hunger. Wide areas and fires that keep eating.

local ServerScriptService = game:GetService("ServerScriptService")
local Services = require(ServerScriptService.Services)

return function(Kit)
	local function ignite(cast, target, seconds)
		Services.CombatService.burn(cast.Player, target, cast.Config.Burn * (1 + 0.12 * (cast.Level - 1)), seconds)
	end

	return {
		FlameWave = function(cast)
			local config = cast.Config
			local seconds = if cast.Perk3 then 8 else 4
			task.delay(config.CastTime, function()
				local origin = cast.State.Root.Position
				Kit.wave(cast, origin, cast.Flat, config.Speed, config.Range, config.Radius, function(target)
					Kit.hit(cast, target, 1, { Knockback = cast.Flat * 18 })
					ignite(cast, target, seconds)
				end)
				if cast.Perk5 then
					Kit.effect(cast, "BurningGround", origin, cast.Flat)
					Kit.pulses(cast, 6, 0.5, function()
						for step = 1, 3 do
							Kit.blast(cast, origin + cast.Flat * step * 14, 9, 0.12, { Stagger = 0 })
						end
					end)
				end
			end)
		end,

		BurningImpact = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			cast.Aim = Kit.landing(cast.Origin, cast.Aim)
			cast.Message.Destination = cast.Aim + Vector3.new(0, 3, 0)
			Services.WorldService.allowDash(cast.Player, config.Range)
			combat.buff(cast.Player, "Leap", config.CastTime)
			if cast.Perk3 then
				combat.buff(cast.Player, "Airborne", config.CastTime + 0.1)
			end
			task.delay(config.CastTime, function()
				Kit.blast(cast, cast.Aim, config.Radius, 1, { Push = 42 }, function(target)
					ignite(cast, target, 4)
				end)
				if cast.Perk5 then
					task.wait(0.4)
					Kit.effect(cast, "ImpactEcho", cast.Aim)
					Kit.blast(cast, cast.Aim, config.Radius * 1.25, 0.6)
				end
			end)
		end,

		InfernalCircle = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			cast.Aim = Kit.ground(cast.Aim)
			task.delay(config.CastTime, function()
				Kit.pulses(cast, config.Hits, config.Interval, function(index)
					Kit.blast(cast, cast.Aim, config.Radius, 1, nil, function(target)
						ignite(cast, target, 2)
					end)
					if cast.Perk3 then
						for _, ally in combat.alliesNear(cast.Player, cast.Aim, config.Radius) do
							local running = combat.hasBuff(ally, "Infernal")
							if running then
								running.Until = os.clock() + 0.8
							else
								combat.buff(ally, "Infernal", 0.8, { Stats = { DamageBonus = 0.1 } })
							end
						end
					end
					if index == config.Hits and cast.Perk5 then
						Kit.effect(cast, "CircleErupt", cast.Aim)
						Kit.blast(cast, cast.Aim, config.Radius, 3, { Stagger = 40 })
					end
				end)
			end)
		end,

		PhoenixAwakening = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			combat.invulnerable(cast.Player, config.Lock)
			task.delay(config.CastTime, function()
				local origin = cast.State.Root.Position
				local allies = if cast.Perk3 then combat.alliesNear(cast.Player, origin, config.Radius) else { cast.Player }
				for _, ally in allies do
					local state = combat.state(ally)
					combat.heal(ally, state.MaxHealth * config.Heal)
				end
				Kit.blast(cast, origin, config.Radius, 1, { Push = 40 }, function(target)
					ignite(cast, target, 6)
				end)
				if cast.Perk5 then
					combat.buff(cast.Player, "Phoenix", 12)
				end
			end)
		end,
	}
end
