--!nonstrict
-- Lightning spells on screen: jagged lines, white heat, and very little time.

local Client = require(script.Parent.Parent.Parent)

return function(_, Shapes, Pool, Screen)
	local V3 = Vector3.new
	local CF = CFrame.new
	local rng = Random.new()
	local BLUE, WHITE = Color3.fromRGB(110, 200, 255), Color3.fromRGB(236, 250, 255)
	local TINT = ColorSequence.new(WHITE, BLUE)

	local function sparks(position: Vector3, count: number, speed: number?)
		Pool.burst(CF(position), "Sparks", count, { Color = TINT, Speed = NumberRange.new((speed or 26) * 0.4, speed or 26) })
	end

	-- A bolt out of the sky
	local function strike(position: Vector3, height: number, width: number, branches: number)
		local top = position + V3(rng:NextNumber(-7, 7), height, rng:NextNumber(-7, 7))
		Shapes.lightning(top, position, BLUE, { Width = width, Branches = branches, Duration = 0.26, Jitter = 0.07 })
		Shapes.flash(position + V3(0, 1.5, 0), BLUE, 8 + width * 6, 7, 0.24)
		Shapes.cracks(position, 4 + width * 4, 5, BLUE, 0.9)
		Shapes.ring(position + V3(0, 0.4, 0), 0.5, 5 + width * 5, 0.24, BLUE, { Width = 0.5 })
		sparks(position + V3(0, 0.6, 0), 12, 44)
	end

	-- Small arcs crawling over a body
	local function crackle(avatar: any, seconds: number, rate: number)
		local nextArc = 0
		Shapes.animate(seconds, function(_, _, time)
			if time >= nextArc and avatar.Root.Parent then
				nextArc = time + rate * rng:NextNumber(0.6, 1.4)
				local from = avatar.Root.Position + V3(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-2.6, 2.4), rng:NextNumber(-1.5, 1.5))
				Shapes.lightning(from, from + V3(rng:NextNumber(-2.4, 2.4), rng:NextNumber(-2, 2), rng:NextNumber(-2.4, 2.4)), BLUE, { Width = 0.1, Step = 0.8, Duration = 0.12, Jitter = 0.2 })
			end
		end)
	end

	local spells, effects = {}, {}

	function spells.ThunderDash(c)
		local avatar = c.Avatar
		local from = avatar.Root.Position
		local to = c.Destination or from
		Client.Audio.at("ThunderDash", from)
		sparks(from, 14, 34)
		Shapes.afterimage(avatar, WHITE, 0.45, { Transparency = 0.35 })
		c.release(function()
			if c.Own then
				Client.Abilities.carry(function(alpha)
					return from:Lerp(to, alpha)
				end, 0.1, c.Face)
				Client.Camera.punch(11)
				Screen.focus(1)
				Shapes.after(0.18, function()
					Screen.focus(0)
				end)
			end
			-- Three strands along the way, at hip, chest and shoulder height
			for index = -1, 1 do
				Shapes.lightning(from + V3(0, index * 1.4, 0), to + V3(0, index * 1.4, 0), BLUE, { Width = if index == 0 then 0.6 else 0.22, Duration = 0.3 + index * 0.05, Branches = if index == 0 then 3 else 0, Step = 3.2, Jitter = 0.05 })
			end
			Shapes.after(0.1, function()
				Shapes.ring(CFrame.lookAlong(to, Vector3.yAxis, c.Direction), 1, 8, 0.25, BLUE, { Width = 0.7 })
				sparks(to, 18, 40)
				Shapes.flash(to, BLUE, 9, 6)
				Client.Audio.at("ThunderClap", to)
				crackle(avatar, 0.7, 0.06)
			end)
		end)
	end
	function effects.ChainArc(position, other)
		if typeof(other) == "Vector3" then
			Shapes.lightning(position, other, BLUE, { Width = 0.36, Duration = 0.24, Branches = 1 })
			sparks(other, 8, 24)
			Shapes.flash(other, BLUE, 5, 4, 0.18)
			Client.Audio.at("Arc", other)
		end
	end

	function spells.LightningSpear(c)
		local avatar = c.Avatar
		local direction = c.Direction
		Client.Audio.at("SpearCharge", avatar.Root.Position)
		-- The lance grows in the raised hand
		local shaft = Pool.part("Block", WHITE, V3(0.3, 0.3, 1), CF(0, 9000, 0), 0)
		local sheath = Pool.part("Block", BLUE, V3(0.7, 0.7, 1), CF(0, 9000, 0), 0.5)
		local function pose(position: Vector3, way: Vector3, length: number)
			local frame = CFrame.lookAlong(position, way)
			if shaft then
				shaft.Size = V3(0.32, 0.32, length)
				shaft.CFrame = frame
			end
			if sheath then
				sheath.Size = V3(0.75, 0.75, length * 0.8)
				sheath.CFrame = frame * CFrame.Angles(0, 0, os.clock() * 20)
			end
		end
		crackle(avatar, c.Config.CastTime, 0.04)
		Shapes.animate(math.max(c.Config.CastTime - c.Elapsed, 0.03), function(alpha)
			pose(avatar:Point("RightHand"), direction, 1 + alpha * 8)
		end)
		c.release(function()
			local from = avatar.Root.Position + V3(0, 1, 0)
			local range = c.Config.Range
			local wall = Client.Movement.cast(from, direction * range)
			if wall then
				range = wall.Distance
			end
			Client.Audio.at("SpearThrow", from)
			Shapes.ring(CFrame.lookAlong(from + direction * 2, Vector3.yAxis, direction), 0.6, 6, 0.26, BLUE, { Width = 0.5 })
			local lamp = Pool.light(from, BLUE, 5, 26)
			local trail = 0
			local last = from
			Shapes.animate(range / c.Config.Speed, function(alpha, _, time)
				local now = from + direction * range * alpha
				pose(now, direction, 10)
				if lamp then
					lamp.Attachment.WorldPosition = now
				end
				if time >= trail then
					trail = time + 0.05
					Shapes.lightning(last, now, BLUE, { Width = 0.2, Duration = 0.22, Step = 2.6, Jitter = 0.12 })
					last = now
				end
			end, function()
				Pool.release(shaft)
				Pool.release(sheath)
				Pool.dark(lamp)
				local finish = from + direction * range
				sparks(finish, 12, 30)
				if wall then
					Shapes.cracks(finish, 5, 6, BLUE, 1)
				end
			end)
			if c.Own then
				Client.Camera.kick(-2, 1)
				Client.Camera.shake(0.3)
			end
		end)
	end
	function effects.SpearImpact(position, burst)
		Pool.burst(position, "Star", 1, { Color = ColorSequence.new(WHITE), Size = NumberSequence.new(8, 0) })
		sparks(position, 20, 56)
		Shapes.flash(position, BLUE, 10, 7)
		for _ = 1, 3 do
			local away = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1)).Unit
			Shapes.lightning(position, position + away * 7, BLUE, { Width = 0.24, Duration = 0.2 })
		end
		if burst then
			Shapes.ring(position, 1, 12, 0.35, BLUE, { Width = 1 })
			Shapes.dome(position, 1, 11, 0.3, BLUE, { Transparency = 0.6 })
		end
		Client.Audio.at("SpearImpact", position)
		Client.Camera.shake(0.35, position)
	end

	function spells.StormBreaker(c)
		local avatar = c.Avatar
		local seconds = (c.Config.Hits + (if c.Perk3 then 3 else 0)) * c.Config.Interval
		Client.Audio.at("StormCall", avatar.Root.Position)
		-- A turning crown of cloud and light far above, following the caster
		local sky = Shapes.Ground.take("Sigil", BLUE, "Lightning")
		local puff = 0
		Shapes.animate(c.Config.CastTime + seconds + 0.5, function(alpha, _, time)
			if not avatar.Root.Parent then
				return
			end
			local center = avatar.Root.Position + V3(0, 30, 0)
			if sky then
				sky:Place(center, time, Vector3.yAxis)
				sky:Size(c.Config.Radius * math.min(time / 0.3, 1))
				sky:Spin(time * 120)
				sky:Fade(math.min(1, (1 - alpha) * 5))
			end
			if time >= puff then
				puff = time + 0.12
				local angle = rng:NextNumber(0, math.pi * 2)
				Pool.burst(CF(center + V3(math.cos(angle), 0.1, math.sin(angle)) * rng:NextNumber(4, 20)), "Puff", 2, {
					Color = ColorSequence.new(Color3.fromRGB(60, 74, 108), Color3.fromRGB(26, 30, 48)),
					Size = NumberSequence.new(7, 13),
					Speed = NumberRange.new(2, 6),
				})
			end
		end, function()
			if sky then
				sky:Release()
			end
		end)
		crackle(avatar, c.Config.CastTime + seconds, 0.14)
	end
	function effects.Bolt(position)
		strike(position, 32, 0.7, 2)
		Client.Audio.at("ThunderStrike", position)
		Client.Camera.shake(0.28, position)
	end

	function spells.ThunderAwakening(c)
		local avatar, config = c.Avatar, c.Config
		local base = avatar.Root.Position - V3(0, 3, 0)
		Client.Audio.at("StormCall", base)
		Shapes.sigil(base, 16, config.CastTime + 0.8, BLUE, "Lightning", { Spin = 170, Open = 0.3 })
		crackle(avatar, config.CastTime, 0.03)
		-- The storm walks inward: each bolt lands closer than the last
		for index = 0, 9 do
			c.at(index * config.CastTime / 11, function()
				local angle = index * 2.4
				local distance = config.Radius * (1 - index / 11)
				local spot = Shapes.Ground.below(base + V3(math.cos(angle), 0, math.sin(angle)) * distance)
				strike(spot, 60, 0.5, 1)
				Client.Audio.at("ThunderStrike", spot)
			end)
		end
		if c.Own then
			Client.Sky.grade("Thunder", { Saturation = -0.4, Contrast = 0.3, Brightness = -0.14, Tint = Color3.fromRGB(190, 220, 255) }, 0.3)
		end
		c.release(function()
			Client.Audio.at("ThunderAwaken", base)
			Shapes.lightning(base + V3(0, 130, 0), base, BLUE, { Width = 2.4, Branches = 7, Duration = 0.5, Jitter = 0.04, Segments = 18 })
			Shapes.pillar(base, 6, 130, 0.5, BLUE)
			Shapes.ring(base + V3(0, 0.6, 0), 3, config.Radius, 0.4, BLUE, { Width = 1.8 })
			Shapes.ring(base + V3(0, 4, 0), 2, config.Radius * 0.7, 0.32, WHITE, { Width = 0.9 })
			for index = 0, 9 do
				local angle = index / 10 * math.pi * 2
				Shapes.lightning(base + V3(0, 2, 0), base + V3(math.cos(angle), 0.02, math.sin(angle)) * config.Radius * 0.9, BLUE, { Width = 0.5, Duration = 0.38 })
			end
			Shapes.cracks(base, config.Radius * 0.6, 14, BLUE, 2)
			Shapes.rubble(base, 12, 20, { Speed = 50 })
			Shapes.flash(base + V3(0, 4, 0), WHITE, 32, 12, 0.5)
			Client.Camera.shake(1, base)
			crackle(avatar, config.Buff + (if c.Perk3 then 3 else 0), 0.22)
			if c.Own then
				Screen.flash(WHITE, 0.95, 0.35)
				Client.Camera.punch(12)
				Client.Sky.grade("Thunder", nil, 0.7)
			end
		end)
	end

	function effects.ThunderClap(position)
		Shapes.ring(position, 1, 14, 0.28, BLUE, { Width = 1.2 })
		Shapes.dome(position, 1, 12, 0.24, BLUE, { Transparency = 0.6 })
		sparks(position, 24, 60)
		Client.Audio.at("ThunderClap", position)
		Client.Camera.shake(0.35, position)
	end
	-- Stormcaller's blades: a critical hit calls a bolt
	function effects.Stormcall(position)
		strike(position, 40, 0.55, 2)
		Client.Audio.at("ThunderStrike", position)
	end
	-- Featherfall: dodging leaves a circle of falling blades
	function effects.Featherfall(position)
		local gold = Color3.fromRGB(255, 232, 170)
		for index = 0, 6 do
			local angle = index / 7 * math.pi * 2
			local out = position + V3(math.cos(angle) * 6, 0, math.sin(angle) * 6)
			Shapes.after(index * 0.02, function()
				local part = Pool.part("Wedge", gold, V3(0.1, 2.4, 0.5), CF(out + V3(0, 11, 0)), 0.1)
				if part then
					Shapes.animate(0.3, function(alpha)
						part.CFrame = CF(out + V3(0, 11 - 12.5 * alpha * alpha, 0)) * CFrame.Angles(math.pi, angle, 0)
					end, function()
						Pool.release(part)
						sparks(out - V3(0, 2, 0), 4, 18)
					end)
				end
			end)
		end
		Shapes.after(0.3, function()
			Shapes.ring(position - V3(0, 2.4, 0), 2, 9, 0.3, gold, { Width = 0.6 })
			Client.Audio.at("Feather", position)
		end)
	end

	return spells, effects
end
