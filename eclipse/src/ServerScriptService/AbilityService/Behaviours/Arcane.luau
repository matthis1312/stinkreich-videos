--!nonstrict
-- Arcane: remembrance. Control, protection, and a sky that is no longer there.

local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local Services = require(ServerScriptService.Services)
local Targets = require(ServerScriptService.CombatService.Targets)

return function(Kit)
	local random = Random.new()

	return {
		ArcaneExplosion = function(cast)
			local config = cast.Config
			cast.Aim = if cast.Target then cast.Target.Root.Position else Kit.ground(cast.Aim)
			if cast.Perk3 then
				Kit.pull(cast.Aim, config.Radius * 1.3, config.CastTime, 30)
			end
			task.delay(config.CastTime, function()
				Kit.blast(cast, cast.Aim, config.Radius)
				if cast.Perk5 then
					task.wait(0.45)
					Kit.effect(cast, "SecondFold", cast.Aim)
					Kit.blast(cast, cast.Aim, config.Radius * 0.65, 0.5)
				end
			end)
		end,

		MysticBarrier = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			task.delay(config.CastTime, function()
				local seconds = config.Duration
				combat.shield(cast.Player, cast.State.MaxHealth * config.Shield, seconds)
				combat.buff(cast.Player, "Barrier", seconds, {
					Energy = cast.Perk5,
					OnEnd = function()
						local root = combat.rootOf(cast.Player)
						if root then
							Kit.effect(cast, "BarrierShatter", root.Position)
							Kit.blast(cast, root.Position, config.Radius, 1, { Push = 34 })
						end
					end,
				})
				if cast.Perk3 then
					for _, ally in combat.alliesNear(cast.Player, cast.State.Root.Position, 40) do
						if ally ~= cast.Player then
							combat.shield(ally, cast.State.MaxHealth * config.Shield * 0.5, seconds)
							combat.buff(ally, "Barrier", seconds)
						end
					end
				end
			end)
		end,

		AstralPulse = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			task.delay(config.CastTime, function()
				Kit.pulses(cast, config.Hits, config.Interval, function(index)
					local root = combat.rootOf(cast.Player)
					if not root then
						return
					end
					Kit.effect(cast, "Pulse", root.Position, index)
					local landed = Kit.blast(cast, root.Position, config.Radius, 1, nil, function(target)
						combat.slow(target, config.Slow, 2.5)
						if index == config.Hits and cast.Perk5 then
							combat.stun(target, 1, "Freeze")
						end
					end)
					if landed > 0 then
						local allies = if cast.Perk3 then combat.alliesNear(cast.Player, root.Position, config.Radius) else { cast.Player }
						for _, ally in allies do
							combat.heal(ally, combat.state(ally).MaxHealth * config.Heal)
						end
					end
				end)
			end)
		end,

		CelestialAwakening = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			cast.Aim = Kit.ground(cast.Aim)
			combat.invulnerable(cast.Player, config.Lock)
			local stars = config.Hits + (if cast.Perk3 then 4 else 0)
			local fall = 0.5
			task.delay(config.CastTime - fall * 0.5, function()
				Kit.pulses(cast, stars, config.Interval, function(index)
					local comet = cast.Perk5 and index == stars
					local around = Targets.inRadius(cast.Aim, config.Radius)
					local point
					if comet then
						point = cast.Aim
					elseif #around > 0 and random:NextNumber() < 0.72 then
						point = around[random:NextInteger(1, #around)].Root.Position
					else
						local angle, distance = random:NextNumber() * math.pi * 2, config.Radius * math.sqrt(random:NextNumber())
						point = Kit.ground(cast.Aim + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance)
					end
					Kit.effect(cast, if comet then "Comet" else "Star", point, Workspace:GetServerTimeNow() + fall)
					task.delay(fall, function()
						if comet then
							Kit.blast(cast, point, 22, 4, { Stagger = 60 })
						else
							Kit.blast(cast, point, 8.5)
						end
					end)
				end)
			end)
		end,
	}
end
