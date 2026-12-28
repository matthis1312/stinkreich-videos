--!nonstrict
-- Lightning: the instant. Straight lines, chains and stuns.

local ServerScriptService = game:GetService("ServerScriptService")
local Services = require(ServerScriptService.Services)
local Targets = require(ServerScriptService.CombatService.Targets)

return function(Kit)
	-- Jumps from target to target, each at most `range` studs further on
	local function chain(cast, from, count, range, scale, visited)
		local current = from
		for _ = 1, count do
			local target = Targets.nearest(current.Root.Position, range, visited)
			if not target then
				break
			end
			visited[target] = true
			Kit.effect(cast, "ChainArc", Targets.center(current), Targets.center(target))
			Kit.hit(cast, target, scale)
			current = target
		end
	end

	return {
		ThunderDash = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			local distance = Kit.clear(cast.Origin, cast.Flat, config.Range)
			local destination = cast.Origin + cast.Flat * distance
			local floor = Kit.ground(destination)
			if floor.Y > destination.Y - 3 or destination.Y - floor.Y < 12 then
				destination = floor + Vector3.new(0, 3, 0)
			end
			cast.Message.Destination = destination
			cast.Message.Face = cast.Flat
			combat.invulnerable(cast.Player, 0.35)
			Services.WorldService.allowMove(cast.Player, 1)
			task.delay(config.CastTime + 0.06, function()
				local visited = {}
				local struck = Targets.inLine(cast.Origin, cast.Flat, distance + 3, config.Radius * 2)
				for _, target in struck do
					visited[target] = true
					Kit.hit(cast, target)
				end
				if #struck > 0 then
					chain(cast, struck[#struck], config.Chains + (if cast.Perk3 then 2 else 0), 24, 0.6, visited)
					if cast.Perk5 then
						combat.giveEnergy(cast.Player, config.Energy / 2)
					end
				end
			end)
		end,

		LightningSpear = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			task.delay(config.CastTime, function()
				local origin = cast.State.Root.Position + Vector3.new(0, 1, 0)
				local first = true
				Kit.wave(cast, origin, cast.Direction, config.Speed, config.Range, config.Radius, function(target)
					Kit.hit(cast, target, if first then 1 else 0.7)
					combat.stun(target, config.Stun)
					Kit.effect(cast, "SpearImpact", Targets.center(target), cast.Perk5)
					if first and cast.Perk5 then
						Kit.blast(cast, target.Root.Position, 12, 0.5)
					end
					first = false
					return cast.Perk3
				end)
			end)
		end,

		StormBreaker = function(cast)
			local config = cast.Config
			task.delay(config.CastTime, function()
				Kit.pulses(cast, config.Hits + (if cast.Perk3 then 3 else 0), config.Interval, function(index)
					local root = Services.CombatService.rootOf(cast.Player)
					if not root then
						return
					end
					local around = Targets.inRadius(root.Position, config.Radius)
					if #around == 0 then
						local angle = index * 2.4
						Kit.effect(cast, "Bolt", Kit.ground(root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 12))
						return
					end
					for offset = 0, if cast.Perk5 then 1 else 0 do
						local target = around[(index - 1 + offset) % #around + 1]
						if offset == 0 or #around > 1 then
							Kit.effect(cast, "Bolt", target.Root.Position)
							Kit.hit(cast, target, if offset == 0 then 1 else 0.5)
						end
					end
				end)
			end)
		end,

		ThunderAwakening = function(cast)
			local combat = Services.CombatService
			local config = cast.Config
			combat.invulnerable(cast.Player, config.Lock)
			task.delay(config.CastTime, function()
				Kit.blast(cast, cast.State.Root.Position, config.Radius, 1, { Push = 30 }, function(target)
					combat.stun(target, 0.6)
				end)
				combat.buff(cast.Player, "ThunderCrown", config.Buff + (if cast.Perk3 then 3 else 0), {
					Stats = { AttackSpeed = 0.2, MoveSpeed = 0.2 },
					Clap = cast.Perk5,
				})
			end)
		end,
	}
end
