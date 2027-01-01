--!nonstrict
-- Arcane spells on screen: astrolabes, folded space, and stars that remember falling.

local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent.Parent)
local Easing = require(game:GetService("ReplicatedStorage").Modules.Easing)

return function(_, Shapes, Pool, Screen)
	local V3 = Vector3.new
	local CF, A = CFrame.new, CFrame.Angles
	local rad = math.rad
	local rng = Random.new()
	local BLUE, GOLD = Color3.fromRGB(120, 140, 255), Color3.fromRGB(255, 214, 120)
	local DUST = ColorSequence.new(GOLD, BLUE)

	local function dust(position: Vector3, count: number, speed: number?)
		Pool.burst(CF(position), "Arcane", count, { Color = DUST, Speed = NumberRange.new((speed or 16) * 0.3, speed or 16) })
	end

	local spells, effects = {}, {}

	-- Three great circles around a point that tighten or open, like an armillary sphere
	local function armillary(center: Vector3, from: number, to: number, seconds: number, ease: any, width: number)
		for index = 0, 2 do
			Shapes.ring(CF(center) * A(rad(index * 60 + 20), 0, rad(index * 47)), from, to, seconds, if index == 1 then GOLD else BLUE, { Width = width, Ease = ease })
		end
	end

	function spells.ArcaneExplosion(c)
		local radius = c.Config.Radius
		local center = c.Aim + V3(0, 4, 0)
		Client.Audio.at("ArcaneFold", center)
		Shapes.sigil(c.Aim, radius, c.Config.CastTime + 0.55, BLUE, "Arcane", { Spin = 120, Open = 0.2 })
		armillary(center, radius * 0.9, 0.6, c.Config.CastTime, Easing.InCubic, 0.4)
		Shapes.gather(function()
			return center
		end, radius * 1.3, c.Config.CastTime, GOLD, 24)
		c.release(function()
			Client.Audio.at("ArcaneBurst", center)
			armillary(center, 1, radius * 1.1, 0.5, Easing.OutCubic, 1.1)
			Shapes.dome(center, 1, radius * 0.85, 0.35, BLUE, { Transparency = 0.45 })
			Shapes.flash(center, BLUE, 16, 7, 0.4)
			dust(center, 46, 46)
			Shapes.shards(center, nil, 14, GOLD, { Cone = 180, Speed = 44, Gravity = 12, Size = 0.6, Life = 0.7 })
			Client.Camera.shake(0.5, center)
		end)
	end
	function effects.SecondFold(position)
		local center = position + V3(0, 4, 0)
		armillary(center, 1, 11, 0.4, Easing.OutCubic, 0.8)
		Shapes.flash(center, GOLD, 10, 5)
		dust(center, 24, 30)
		Client.Audio.at("ArcaneBurst", center)
		Client.Camera.shake(0.3, center)
	end

	-- Shells in use, by caster, so the shatter can end the right one
	local shells: { [any]: any } = {}

	function spells.MysticBarrier(c)
		local avatar = c.Avatar
		c.release(function()
			Client.Audio.at("BarrierRaise", avatar.Root.Position)
			if shells[avatar] then
				shells[avatar].Ended = true
			end
			local shell = { Ended = false }
			shells[avatar] = shell
			local dome = Pool.part("Ball", BLUE, V3(1, 1, 1), CF(0, 9000, 0), 0.2, Enum.Material.ForceField)
			local plates = {}
			-- Hexagonal plates turning in two rows
			for index = 1, 10 do
				plates[index] = Pool.part("Block", if index % 2 == 0 then GOLD else BLUE, V3(1.5, 1.7, 0.08), CF(0, 9000, 0), 0.5)
			end
			dust(avatar.Root.Position, 20, 18)
			Shapes.sigil(avatar.Root.Position, 7, 1.1, BLUE, "Arcane", { Spin = 90 })
			Shapes.animate(c.Config.Duration, function(_, _, time)
				local center = avatar.Root.Position
				local gone = shell.Ended or not avatar.Root.Parent
				local open = Easing.OutBack(math.min(time / 0.3, 1))
				if dome then
					local size = 9.4 * open + math.sin(time * 3) * 0.15
					dome.Size = V3(size, size, size)
					dome.CFrame = CF(center) * A(0, time * 0.5, 0)
					dome.Transparency = if gone then 1 else 0.2
				end
				for index, plate in plates do
					local row = if index <= 5 then 1 else -1
					local angle = index / 5 * math.pi * 2 + time * 0.9 * row
					plate.CFrame = CF(center) * A(0, angle, 0) * CF(0, row * 1.5, -4.9 * open) * A(rad(row * 16), 0, 0)
					plate.Transparency = if gone then 1 else 0.5 + 0.25 * math.sin(time * 2.4 + index)
				end
			end, function()
				Pool.release(dome)
				for _, plate in plates do
					Pool.release(plate)
				end
				if shells[avatar] == shell then
					shells[avatar] = nil
				end
			end)
		end)
	end
	function effects.BarrierShatter(position, _, avatar)
		if shells[avatar] then
			shells[avatar].Ended = true
		end
		Shapes.shards(position, nil, 26, BLUE, { Material = Enum.Material.Glass, Cone = 180, Speed = 52, Size = 1.1, Gravity = 30, Life = 0.9 })
		Shapes.ring(position, 4, 15, 0.4, BLUE, { Width = 1.1 })
		Shapes.ring(CF(position) * A(rad(70), 0, 0), 4, 12, 0.4, GOLD, { Width = 0.6 })
		dust(position, 26, 40)
		Client.Audio.at("BarrierShatter", position)
		Client.Camera.shake(0.4, position)
	end

	function spells.AstralPulse(c)
		local avatar = c.Avatar
		local seconds = c.Config.Hits * c.Config.Interval
		Client.Audio.at("AstralRise", avatar.Root.Position)
		Shapes.sigil(avatar.Root.Position, 9, c.Config.CastTime + seconds + 0.4, BLUE, "Arcane", { Spin = 60, Follow = avatar.Root })
		-- Small stars circle the caster while the waves go out
		local stars = {}
		for index = 1, 6 do
			stars[index] = Shapes.comet(if index % 2 == 0 then GOLD else BLUE, 0.5, { Trail = 0.3, Light = false })
		end
		Shapes.animate(c.Config.CastTime + seconds, function(_, _, time)
			for index, star in stars do
				local angle = index / 6 * math.pi * 2 + time * 3.6
				star:Move(avatar.Root.Position + V3(math.cos(angle) * 4.4, math.sin(time * 3 + index) * 1.4 + 0.5, math.sin(angle) * 4.4))
			end
		end, function()
			for _, star in stars do
				star:Release()
			end
		end)
	end
	function effects.Pulse(position, index)
		local low = position - V3(0, 2.4, 0)
		Shapes.ring(low, 2, 22, 0.55, BLUE, { Width = 1.3 })
		Shapes.ring(low + V3(0, 2.2, 0), 1, 19, 0.6, GOLD, { Width = 0.5 })
		dust(position, 26, 44)
		if index == 3 then
			-- The last wave leaves frost
			for spike = 0, 11 do
				local angle = spike / 12 * math.pi * 2
				local spot = Shapes.Ground.below(position + V3(math.cos(angle), 0, math.sin(angle)) * 15)
				local part = Pool.part("Wedge", Color3.fromRGB(190, 214, 255), V3(0.8, 0.1, 0.8), CF(spot), 0.2, Enum.Material.Glass)
				if part then
					Shapes.animate(0.9, function(alpha)
						local tall = 3.4 * Easing.OutBack(math.min(alpha * 4, 1))
						part.Size = V3(0.8, tall, 0.8)
						part.CFrame = CF(spot + V3(0, tall / 2, 0)) * A(0, angle, 0)
						part.Transparency = 0.2 + 0.8 * math.clamp((alpha - 0.6) / 0.4, 0, 1)
					end, function()
						Pool.release(part)
					end)
				end
			end
		end
		Client.Audio.at("AstralPulse", position)
		Client.Camera.shake(0.18, position)
	end

	function spells.CelestialAwakening(c)
		local config = c.Config
		local stars = config.Hits + (if c.Perk3 then 4 else 0)
		local seconds = config.CastTime + stars * config.Interval + 0.8
		Client.Audio.at("SkyOpens", c.Aim)
		Shapes.sigil(c.Aim, config.Radius, seconds, BLUE, "Arcane", { Spin = 24, Open = 0.8, Close = 0.9 })
		-- The old sky: two enormous astrolabes high above
		Shapes.sigil(c.Aim + V3(0, 74, 0), config.Radius * 1.25, seconds, GOLD, "Arcane", { Air = true, Spin = -18, Open = 0.9, Close = 0.9 })
		Shapes.sigil(c.Aim + V3(0, 86, 0), config.Radius * 0.7, seconds, BLUE, "Arcane", { Air = true, Spin = 40, Open = 1.1, Close = 0.9 })
		Shapes.pillar(c.Avatar.Root.Position - V3(0, 3, 0), 2.6, 84, config.CastTime + 0.4, BLUE, { Rise = true })
		if c.Own then
			Client.Sky.grade("Celestial", { Saturation = -0.1, Contrast = 0.2, Brightness = -0.06, Tint = Color3.fromRGB(198, 206, 255) }, 0.6)
			Shapes.after(seconds, function()
				Client.Sky.grade("Celestial", nil, 1)
			end)
		end
	end
	local function fall(position: Vector3, landing: number, size: number, color: Color3)
		local seconds = math.max(landing - Workspace:GetServerTimeNow(), 0.12)
		local from = position + V3(rng:NextNumber(-14, 14), 74, rng:NextNumber(-14, 14))
		local comet = Shapes.comet(color, size, { Trail = 0.34, Light = size > 2 })
		local last = from
		Shapes.animate(seconds, function(alpha)
			local now = from:Lerp(position, alpha * alpha)
			comet:Move(now, now - last)
			last = now
		end, function()
			comet:Release()
			local big = size > 3
			Shapes.ring(position + V3(0, 0.5, 0), 0.5, if big then 24 else 8.5, if big then 0.6 else 0.32, color, { Width = if big then 2.2 else 0.9 })
			Shapes.flash(position + V3(0, 2, 0), color, if big then 26 else 8, if big then 10 else 5, if big then 0.6 else 0.28)
			Pool.burst(position + V3(0, 1, 0), "Star", 1, { Color = ColorSequence.new(Shapes.bright(color, 0.5)), Size = NumberSequence.new(if big then 30 else 11, 0) })
			dust(position + V3(0, 1, 0), if big then 70 else 14, if big then 64 else 30)
			if big then
				Shapes.pillar(position, 7, 74, 0.7, color)
				Shapes.rubble(position, 14, 30, { Speed = 60, Size = 1.3 })
				Shapes.cracks(position, 22, 14, color, 2.6)
				Client.Audio.at("CometImpact", position)
				Client.Camera.shake(1, position)
			else
				Shapes.cracks(position, 6, 4, color, 0.9)
				Client.Audio.at("StarImpact", position)
				Client.Camera.shake(0.2, position)
			end
		end)
	end
	function effects.Star(position, landing)
		fall(position, landing, 1.5, if rng:NextNumber() < 0.5 then GOLD else Color3.fromRGB(180, 190, 255))
	end
	function effects.Comet(position, landing, _, own)
		fall(position, landing, 7, GOLD)
		if own then
			Shapes.after(math.max(landing - Workspace:GetServerTimeNow(), 0), function()
				Screen.flash(GOLD, 0.5, 0.5)
			end)
		end
	end

	-- Moonpetal daggers: a critical hit opens like a flower
	function effects.Bloom(position)
		local pink = Color3.fromRGB(255, 130, 200)
		for index = 0, 7 do
			local angle = index / 8 * math.pi * 2
			local petal = Pool.part("Egg", pink, V3(0.3, 1, 0.3), CF(position), 0.15)
			if petal then
				Shapes.animate(0.45, function(alpha)
					local open = Easing.OutCubic(alpha)
					petal.Size = V3(0.25, 4.6 * open + 0.2, 1.7 * open + 0.2)
					petal.CFrame = CF(position) * A(0, angle, 0) * A(rad(-30 - 58 * open), 0, 0) * CF(0, 2.6 * open, 0)
					petal.Transparency = 0.15 + 0.85 * alpha * alpha
				end, function()
					Pool.release(petal)
				end)
			end
		end
		dust(position, 12, 20)
		Client.Audio.at("Bloom", position)
	end
	-- Staff of the old sky: casting mends
	function effects.Starlight(position)
		Shapes.ring(position - V3(0, 2, 0), 2, 20, 0.8, Color3.fromRGB(190, 240, 220), { Width = 0.4, Opacity = 0.7 })
		Pool.burst(CF(position - V3(0, 2.5, 0)), "Heal", 14, { SpreadAngle = Vector2.new(70, 70), Speed = NumberRange.new(8, 16) })
	end

	return spells, effects
end
