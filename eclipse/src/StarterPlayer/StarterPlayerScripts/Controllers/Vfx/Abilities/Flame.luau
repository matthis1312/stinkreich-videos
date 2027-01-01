--!nonstrict
-- Flame spells on screen: rolling fire, scorched floors, and a bird made of it.

local Client = require(script.Parent.Parent.Parent)
local Easing = require(game:GetService("ReplicatedStorage").Modules.Easing)

return function(_, Shapes, Pool, Screen)
	local V3 = Vector3.new
	local CF, A = CFrame.new, CFrame.Angles
	local rad = math.rad
	local rng = Random.new()
	local ORANGE, GOLD = Color3.fromRGB(255, 112, 38), Color3.fromRGB(255, 220, 130)

	local function fire(position: Vector3, count: number, speed: number?)
		Pool.burst(CF(position), "Blaze", count, if speed then { Speed = NumberRange.new(speed * 0.4, speed) } else nil)
	end
	local function cinders(position: Vector3, count: number, speed: number?)
		Pool.burst(CF(position), "Cinders", count, if speed then { Speed = NumberRange.new(speed * 0.3, speed) } else nil)
	end

	local spells, effects = {}, {}

	function spells.FlameWave(c)
		fire(c.Avatar:Point("RightHand"), 5, 8)
		c.release(function()
			local direction = V3(c.Direction.X, 0, c.Direction.Z).Unit
			local side = V3(-direction.Z, 0, direction.X)
			local from = c.Avatar.Root.Position + direction * 3
			local range, width = c.Config.Range, c.Config.Radius
			local seconds = range / c.Config.Speed
			Client.Audio.at("FlameWave", from)
			local lamp = Pool.light(from, ORANGE, 5, 34)
			local travelled = -1
			Shapes.animate(seconds, function(alpha)
				local front = from + direction * range * alpha
				if lamp then
					lamp.Attachment.WorldPosition = front + V3(0, 3, 0)
				end
				local stage = math.floor(alpha * 8)
				if stage > travelled then
					travelled = stage
					-- A wall five flames wide, tallest in the middle
					for index = -2, 2 do
						local spot = Shapes.Ground.below(front + side * index * width * 0.4)
						Pool.burst(CF(spot + V3(0, 1, 0)), "Blaze", 4, {
							Speed = NumberRange.new(10, 26 - math.abs(index) * 4),
							SpreadAngle = Vector2.new(16, 16),
						})
					end
					local middle = Shapes.Ground.below(front)
					cinders(middle + V3(0, 1, 0), 6, 24)
					Shapes.cracks(middle, width * 0.8, 4, ORANGE, 1.5)
				end
			end, function()
				Pool.dark(lamp)
			end)
			-- The crest of the wave
			local basis = CFrame.lookAlong(from, direction)
			Shapes.flying(function(alpha)
				return basis * CF(0, math.sin(alpha * 14) * 0.6 - 0.5, -range * alpha) * A(rad(-38), 0, 0)
			end, seconds, width * 1.15, rad(118), ORANGE, { Width = 1.8, Core = GOLD })
			if c.Own then
				Client.Camera.shake(0.34)
				Client.Camera.kick(-1.2, 0)
			end
		end)
	end
	function effects.BurningGround(position, direction)
		for step = 1, 3 do
			local spot = Shapes.Ground.below(position + direction * step * 14)
			for wave = 0, 5 do
				Shapes.after(wave * 0.5, function()
					for _ = 1, 3 do
						local angle = rng:NextNumber(0, math.pi * 2)
						Pool.burst(CF(spot + V3(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(1, 7)), "Blaze", 4, { Speed = NumberRange.new(4, 11), SpreadAngle = Vector2.new(14, 14) })
					end
				end)
			end
			Shapes.cracks(spot, 9, 7, ORANGE, 3)
		end
	end

	function spells.BurningImpact(c)
		local avatar = c.Avatar
		local from = avatar.Root.Position
		local to = c.Destination or c.Aim + V3(0, 3, 0)
		Client.Audio.at("MeteorLeap", from)
		fire(from - V3(0, 2.5, 0), 14, 30)
		Client.Vfx.slam(from - V3(0, 3, 0), 7, 0.4, ORANGE)
		-- Where the meteor will land
		Shapes.sigil(c.Aim, c.Config.Radius * 0.8, c.Config.CastTime + 0.35, ORANGE, "Flame", { Spin = 200, Open = 0.15 })
		local height = math.clamp((to - from).Magnitude * 0.45, 12, 22)
		if c.Own then
			Client.Abilities.carry(function(alpha)
				-- Up slowly, down like a hammer
				local eased = alpha ^ 1.5
				return from:Lerp(to, eased) + V3(0, math.sin(math.min(alpha * 1.15, 1) * math.pi) * height, 0)
			end, c.Config.CastTime, V3(to.X - from.X, 0, to.Z - from.Z))
		end
		local comet = Shapes.comet(ORANGE, 3.4, { Trail = 0.45, Transparency = 0.55 })
		local last = from
		local nextFire = 0
		Shapes.animate(math.max(c.Config.CastTime - c.Elapsed, 0.05), function(_, _, time)
			local now = avatar.Root.Position
			comet:Move(now, now - last)
			last = now
			if time > nextFire then
				nextFire = time + 0.05
				fire(now, 3, 6)
			end
		end, function()
			comet:Release()
		end)
		c.release(function()
			local spot = c.Aim
			local radius = c.Config.Radius
			Client.Audio.at("MeteorImpact", spot)
			Shapes.pillar(spot, 5, 42, 0.5, ORANGE)
			Shapes.ring(spot + V3(0, 0.6, 0), 2, radius * 1.1, 0.45, ORANGE, { Width = 1.8, Core = GOLD })
			Shapes.ring(spot + V3(0, 3, 0), 1, radius * 0.7, 0.35, GOLD, { Width = 0.8 })
			Shapes.cracks(spot, radius, 13, ORANGE, 3)
			Shapes.rubble(spot, radius * 0.6, 26, { Speed = 54, Size = 1.1 })
			fire(spot + V3(0, 1, 0), 30, 44)
			cinders(spot + V3(0, 1, 0), 40, 52)
			Shapes.flash(spot + V3(0, 3, 0), ORANGE, 18, 8, 0.5)
			Client.Camera.shake(0.85, spot)
			if c.Own then
				Client.Camera.kick(3.2, 0)
				Screen.flash(ORANGE, 0.3, 0.3)
			end
		end)
	end
	function effects.ImpactEcho(position)
		Shapes.ring(position + V3(0, 0.8, 0), 3, 24, 0.5, GOLD, { Width = 1.2 })
		Shapes.rubble(position, 14, 18, { Speed = 36 })
		for index = 0, 9 do
			local angle = index / 10 * math.pi * 2
			fire(Shapes.Ground.below(position + V3(math.cos(angle), 0, math.sin(angle)) * 15) + V3(0, 1, 0), 4, 22)
		end
		Client.Audio.at("FireBurst", position)
		Client.Camera.shake(0.45, position)
	end

	function spells.InfernalCircle(c)
		local seconds = c.Config.Hits * c.Config.Interval
		local radius = c.Config.Radius
		local spot, normal = Shapes.Ground.below(c.Aim)
		Client.Audio.at("FlameBrand", spot)
		c.release(function()
			Shapes.sigil(spot, radius, seconds + 0.5, ORANGE, "Flame", { Spin = 30, Open = 0.4, Normal = normal })
			Shapes.ring(spot + V3(0, 0.5, 0), 1, radius, 0.4, ORANGE, { Width = 1.2 })
			-- Flames stand along the rim while the brand burns
			local posts = {}
			for index = 0, 9 do
				local angle = index / 10 * math.pi * 2
				posts[index + 1] = Shapes.Ground.below(spot + V3(math.cos(angle), 0, math.sin(angle)) * radius * 0.94)
			end
			local lamp = Pool.light(spot + V3(0, 4, 0), ORANGE, 3, radius * 2)
			local beat = 0
			Shapes.animate(seconds, function(_, _, time)
				if lamp then
					lamp.Light.Brightness = 2.6 + math.sin(time * 17) * 0.7
				end
				if time >= beat then
					beat += c.Config.Interval / 2
					for index, post in posts do
						if (index + math.floor(beat * 4)) % 2 == 0 then
							Pool.burst(CF(post), "Blaze", 3, { Speed = NumberRange.new(9, 17), SpreadAngle = Vector2.new(8, 8) })
						end
					end
					local angle = rng:NextNumber(0, math.pi * 2)
					Pool.burst(CF(spot + V3(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(0, radius * 0.7)), "Cinders", 4, { Speed = NumberRange.new(4, 12) })
				end
			end, function()
				Pool.dark(lamp)
			end)
		end)
	end
	function effects.CircleErupt(position)
		for index = 0, 6 do
			Shapes.after(index * 0.04, function()
				local angle = index / 6 * math.pi * 2
				local out = if index == 6 then Vector3.zero else V3(math.cos(angle), 0, math.sin(angle)) * 9
				local spot = Shapes.Ground.below(position + out)
				Shapes.pillar(spot, if index == 6 then 4.5 else 2.4, 34, 0.55, ORANGE, { Rise = true })
				fire(spot + V3(0, 1, 0), 10, 34)
			end)
		end
		Shapes.ring(position + V3(0, 0.6, 0), 2, 18, 0.5, GOLD, { Width = 1.6 })
		Client.Audio.at("FireBurst", position)
		Client.Camera.shake(0.6, position)
	end

	--[[
		The bird: two wings of nine feathers and a tail, built from glowing wedges. It folds
		around the caster, opens, beats once and bursts into embers.
	]]
	local function phoenix(avatar: any, gather: number, scale: number)
		local feathers = {}
		local function add(base: CFrame, length: number, width: number, side: number, order: number, hot: boolean)
			local part = Pool.part("Wedge", if hot then GOLD else ORANGE, V3(0.2, length, width), CF(0, 9000, 0), 0.1)
			if part then
				table.insert(feathers, { Part = part, Base = base, Length = length, Side = side, Order = order })
			end
		end
		for _, side in { -1, 1 } do
			for index = 0, 8 do
				add(CF(side * 0.8 * scale, (1.6 - index * 0.12) * scale, 0.5), (9 - math.abs(index - 2) * 0.8) * scale, 1.5 * scale, side, index, index % 3 == 1)
			end
		end
		for index = -2, 2 do
			add(CF(index * 0.35 * scale, -0.6 * scale, 0.9), (6 - math.abs(index)) * scale, 0.9 * scale, 0, index, index == 0)
		end
		local head = Pool.part("Wedge", GOLD, V3(0.9, 1.8, 1.4) * scale, CF(0, 9000, 0), 0)
		local total = gather + 0.75
		local sparkle = 0
		Shapes.animate(total, function(_, _, time)
			local open = Easing.OutBack(math.clamp((time - gather * 0.45) / (gather * 0.5), 0, 1))
			local beat = if time > gather then math.sin((time - gather) * 9) * 0.5 else 0
			local rise = V3(0, 2 + Easing.InOutSine(math.min(time / gather, 1)) * 3.5 + math.max(time - gather, 0) * 9, 0)
			local root = CFrame.lookAlong(avatar.Root.Position + rise, avatar.Root.CFrame.LookVector)
			local clear = math.clamp((time - gather - 0.3) / 0.45, 0, 1)
			for _, feather in feathers do
				local angle
				if feather.Side == 0 then
					angle = A(rad(-24 + feather.Order * 2), 0, rad(180 + feather.Order * 13))
				else
					-- Folded down along the body, opening outward feather by feather
					local spread = rad(200) + (rad(74 + feather.Order * 13) - rad(200)) * open + beat * (0.4 + feather.Order * 0.05)
					angle = A(0, feather.Side * rad(14), feather.Side * -spread)
				end
				feather.Part.CFrame = root * feather.Base * angle * CF(0, feather.Length / 2, 0)
				feather.Part.Transparency = math.max(0.1, clear)
			end
			if head then
				head.CFrame = root * CF(0, 3.4 * scale, -0.6) * A(rad(-20), 0, 0)
				head.Transparency = clear
			end
			if time > sparkle then
				sparkle = time + 0.06
				cinders(root.Position, 5, 20)
			end
		end, function()
			for _, feather in feathers do
				Pool.release(feather.Part)
			end
			Pool.release(head)
		end)
	end

	function spells.PhoenixAwakening(c)
		local avatar, config = c.Avatar, c.Config
		local base = avatar.Root.Position - V3(0, 3, 0)
		Client.Audio.at("PhoenixRise", base)
		Shapes.sigil(base, 17, config.CastTime + 1, ORANGE, "Flame", { Spin = 70, Open = 0.5 })
		phoenix(avatar, config.CastTime, 1.35)
		for index = 0, 9 do
			Shapes.after(index * 0.09, function()
				local angle = index * 1.3
				fire(base + V3(math.cos(angle) * 7, 0.5, math.sin(angle) * 7), 5, 16)
			end)
		end
		if c.Own then
			Client.Sky.grade("Phoenix", { Saturation = 0.15, Contrast = 0.15, Brightness = 0.03, Tint = Color3.fromRGB(255, 214, 176) }, 0.4)
		end
		c.release(function()
			local middle = avatar.Root.Position
			Client.Audio.at("PhoenixCry", middle)
			Shapes.pillar(base, 8, 80, 0.9, ORANGE)
			for index = 0, 2 do
				Shapes.after(index * 0.09, function()
					Shapes.ring(base + V3(0, 0.6 + index * 2, 0), 3, config.Radius * (1 - index * 0.16), 0.6, if index == 1 then GOLD else ORANGE, { Width = 2 - index * 0.4 })
				end)
			end
			for index = 0, 13 do
				local angle = index / 14 * math.pi * 2
				local spot = Shapes.Ground.below(base + V3(math.cos(angle), 0, math.sin(angle)) * config.Radius * 0.6)
				Shapes.after(0.1 + (index % 3) * 0.05, function()
					fire(spot + V3(0, 1, 0), 7, 30)
				end)
			end
			cinders(middle, 80, 64)
			Shapes.cracks(base, config.Radius * 0.6, 14, ORANGE, 3)
			Shapes.flash(middle, ORANGE, 30, 9, 0.7)
			Client.Camera.shake(0.9, middle)
			if c.Own then
				Screen.flash(GOLD, 0.65, 0.5)
				Client.Camera.punch(9)
				Client.Sky.grade("Phoenix", nil, 1)
			end
		end)
	end

	-- Dawnbringer: every fifth blow carries a piece of the sun
	function effects.SolarEdge(position)
		Shapes.flash(position, GOLD, 9, 6)
		Shapes.ring(position, 1, 13, 0.32, GOLD, { Width = 1 })
		for index = 0, 7 do
			local angle = index / 8 * math.pi * 2
			Shapes.shards(position, V3(math.cos(angle), 0.1, math.sin(angle)), 1, GOLD, { Cone = 4, Speed = 52, Size = 0.9, Gravity = 0, Life = 0.28 })
		end
		Client.Audio.at("FireBurst", position)
	end

	-- Worldbreaker: heavy blows split the floor
	function effects.Quake(position)
		local spot = Shapes.Ground.below(position)
		Shapes.cracks(spot, 15, 12, Color3.fromRGB(96, 230, 255), 1.8)
		Shapes.rubble(spot, 11, 22, { Speed = 48, Size = 1.2 })
		Shapes.ring(spot + V3(0, 0.5, 0), 2, 15, 0.4, Color3.fromRGB(96, 230, 255), { Width = 1.1 })
		Client.Audio.at("Quake", spot)
		Client.Camera.shake(0.5, spot)
	end

	return spells, effects
end
