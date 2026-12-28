--!nonstrict
-- Shadow: absence. Being somewhere else, and what that leaves behind.

local ServerScriptService = game:GetService("ServerScriptService")
local Services = require(ServerScriptService.Services)
local Targets = require(ServerScriptService.CombatService.Targets)

return function(Kit)
	return {
		ShadowStep = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			local target = cast.Target
				or Targets.nearest(cast.Aim, 16)
				or Targets.nearest(cast.Origin + cast.Flat * config.Range * 0.5, config.Range * 0.5)
			local destination
			if target then
				local to = target.Root.Position - cast.Origin
				local through = Vector3.new(to.X, 0, to.Z)
				through = if through.Magnitude > 0.5 then through.Unit else cast.Flat
				destination = Kit.beside(target, through, 3.6)
				local back = target.Root.Position - destination
				cast.Target = target
				cast.Message.Face = Vector3.new(back.X, 0, back.Z).Unit
			else
				destination = Kit.path(cast.Origin, cast.Flat, 26)
				cast.Message.Face = cast.Flat
			end
			cast.Message.Destination = destination
			combat.invulnerable(cast.Player, config.CastTime + 0.2)
			Services.WorldService.allowDash(cast.Player, config.Range + 10)
			task.delay(config.CastTime + 0.06, function()
				Kit.blast(cast, destination, config.Radius)
				if cast.Perk3 then
					cast.State.DashReady = 0
					Services.CombatService.buff(cast.Player, "DashReset", 0.1)
				end
				if cast.Perk5 then
					combat.buff(cast.Player, "Ambush", 3)
				end
			end)
		end,

		VoidSlash = function(cast)
			local config = cast.Config
			local width = config.Radius * (if cast.Perk3 then 1.34 else 1)
			task.delay(config.CastTime, function()
				local origin = cast.State.Root.Position
				local function strike(scale)
					return function(target)
						Kit.hit(cast, target, scale)
					end
				end
				Kit.wave(cast, origin, cast.Flat, config.Speed, config.Range, width, strike(1), function(finish)
					if cast.Perk5 then
						Kit.wave(cast, finish, -cast.Flat, config.Speed, config.Range, width, strike(0.6))
					end
				end)
			end)
		end,

		PhantomStrike = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			local hits = config.Hits + (if cast.Perk3 then 2 else 0)
			local center = if cast.Target then cast.Target.Root.Position else Kit.ground(cast.Aim)
			cast.Aim = center
			combat.invulnerable(cast.Player, config.CastTime + hits * config.Interval + 0.15)
			task.delay(config.CastTime, function()
				Kit.pulses(cast, hits, config.Interval, function(index)
					if cast.Target and cast.Target.Alive then
						center = cast.Target.Root.Position
					end
					local around = Targets.inRadius(center, config.Radius)
					local target = around[(index - 1) % math.max(#around, 1) + 1]
					local angle = index * 2.4
					local point = if target then target.Root.Position else center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 7
					Kit.effect(cast, "Phantom", point, angle)
					if target then
						Kit.blast(cast, point, 6)
						if cast.Perk5 then
							combat.heal(cast.Player, cast.State.MaxHealth * 0.02)
						end
					end
				end)
			end)
		end,

		EclipseBurst = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			combat.invulnerable(cast.Player, config.Lock)
			Kit.pull(cast.Origin, config.Radius * (if cast.Perk3 then 1.25 else 1), config.CastTime, 34)
			task.delay(config.CastTime, function()
				local origin = cast.State.Root.Position
				Kit.blast(cast, origin, config.Radius, 1, { Push = 46 }, function(target)
					if cast.Perk5 and target.Kind == "Enemy" and target.Health < target.MaxHealth * 0.12 then
						combat.damage(cast.Player, target, { Multiplier = 60, Source = "Ability", NoCrit = true })
					end
				end)
			end)
		end,
	}
end
