--!nonstrict
-- Shadow spells on screen: light that is missing, silhouettes, black crescents.

local Client = require(script.Parent.Parent.Parent)
local Easing = require(game:GetService("ReplicatedStorage").Modules.Easing)

return function(_, Shapes, Pool, Screen)
	local V3 = Vector3.new
	local CF, A = CFrame.new, CFrame.Angles
	local rad = math.rad
	local rng = Random.new()
	local INK = Color3.fromRGB(12, 5, 20)

	local function smoke(position: Vector3, count: number, speed: number?)
		Pool.burst(position, "Shade", count, if speed then { Speed = NumberRange.new(speed * 0.3, speed) } else nil)
	end

	-- Hides a body for a moment without touching anything the server sees
	local function vanish(avatar: any, seconds: number)
		avatar:Show(false)
		Shapes.after(seconds, function()
			avatar:Show(true)
		end)
	end

	local spells, effects = {}, {}

	function spells.ShadowStep(c)
		local avatar = c.Avatar
		local from = avatar.Root.Position
		local to = c.Destination or from
		Client.Audio.at("ShadowStep", from)
		Shapes.afterimage(avatar, INK, 0.5, { Transparency = 0.05 })
		Shapes.afterimage(avatar, c.Color, 0.7, { Transparency = 0.5 })
		smoke(from, 16)
		c.release(function()
			vanish(avatar, 0.07)
			-- A row of dissolving selves between here and there
			local gap = to - from
			for index = 1, 4 do
				local offset = CF(avatar.Root.CFrame:VectorToObjectSpace(gap * index / 5))
				Shapes.afterimage(avatar, c.Color:Lerp(INK, 0.3), 0.18 + index * 0.06, { Transparency = 0.72, Offset = offset })
			end
			if c.Own then
				Client.Abilities.carry(function(alpha)
					return from:Lerp(to, Easing.InOutQuad(alpha))
				end, 0.07, c.Face)
				Client.Camera.punch(7)
				Screen.tint(c.Color, 0.5)
				Shapes.after(0.25, function()
					Screen.tint(nil, 0)
				end)
			end
			Shapes.after(0.08, function()
				smoke(to, 14, 22)
				Pool.burst(to, "Implode", 1)
				local frame = CFrame.lookAlong(to, c.Face or c.Direction)
				-- Two cuts crossing where the target's back is
				Shapes.crescent(frame * A(0, 0, rad(42)) * A(0, rad(-75), 0), 7.5, rad(160), 0.1, 0.24, c.Accent, { Width = 1 })
				Shapes.crescent(frame * A(0, 0, rad(-42)) * A(0, rad(-75), 0), 7.5, rad(160), 0.1, 0.26, c.Color, { Width = 1, Void = true, Core = INK })
				Shapes.flash(to, c.Color, 8, 5)
				Client.Audio.at("ShadowCut", to)
			end)
		end)
	end

	-- The crescent that flies is black with a violet rim, and eats the light beneath it
	local function voidWave(c, from: Vector3, direction: Vector3, width: number, ending: (() -> ())?)
		local distance = c.Config.Range
		local seconds = distance / c.Config.Speed
		local basis = CFrame.lookAlong(from, direction)
		local options = { Width = 2.2, Void = true, Core = INK, Glow = 2.8 }
		local scar = 0
		options.Step = function(frame, alpha)
			if alpha >= scar then
				scar += 0.11
				smoke(frame.Position, 3, 8)
				local spot = Shapes.Ground.below(frame.Position)
				Shapes.cracks(spot, width * 0.5, 3, c.Color, 0.8)
			end
		end
		options.Finish = ending
		local function path(tilt: number): (number) -> CFrame
			return function(alpha)
				return (basis * CF(0, 0, -distance * alpha)) * A(0, 0, tilt)
			end
		end
		Shapes.flying(path(rad(18)), seconds, width, rad(150), c.Color, options)
		Shapes.flying(path(rad(18)), seconds, width * 1.16, rad(130), c.Accent, { Width = 0.45 })
		local lamp = Pool.light(from, c.Color, 4, 24)
		if lamp then
			Shapes.animate(seconds, function(alpha)
				lamp.Attachment.WorldPosition = from + direction * distance * alpha
			end, function()
				Pool.dark(lamp)
			end)
		end
	end

	function spells.VoidSlash(c)
		local width = c.Config.Radius * (if c.Perk3 then 1.34 else 1)
		smoke(c.Avatar:Point("RightHand"), 6, 10)
		c.release(function()
			local direction = V3(c.Direction.X, 0, c.Direction.Z).Unit
			local from = c.Avatar.Root.Position + direction * 2
			Client.Audio.at("VoidSlash", from)
			voidWave(c, from, direction, width, function(finish)
				smoke(finish.Position, 12, 24)
				if c.Perk5 then
					voidWave(c, finish.Position, -direction, width)
				end
			end)
			if c.Own then
				Client.Camera.kick(-1.6, 0.8)
				Client.Camera.shake(0.28)
			end
		end)
	end

	function spells.PhantomStrike(c)
		local avatar = c.Avatar
		local seconds = (c.Config.Hits + (if c.Perk3 then 2 else 0)) * c.Config.Interval
		smoke(avatar.Root.Position, 20, 20)
		Client.Audio.at("PhantomCall", avatar.Root.Position)
		Shapes.sigil(c.Aim, c.Config.Radius, seconds + 0.7, c.Color, "Shadow", { Spin = 150 })
		c.release(function()
			vanish(avatar, seconds)
			if c.Own then
				Screen.tint(c.Color, 0.35)
				Shapes.after(seconds, function()
					Screen.tint(nil, 0)
				end)
			end
		end)
		c.at(c.Config.CastTime + seconds, function()
			smoke(avatar.Root.Position, 18, 26)
			Shapes.ring(avatar.Root.Position, 1, 9, 0.3, c.Color, { Width = 0.6 })
		end)
	end
	function effects.Phantom(position, angle, avatar, own)
		local color = Color3.fromRGB(138, 72, 255)
		local way = V3(math.cos(angle), 0, math.sin(angle))
		local stand = position + V3(0, 3, 0) + way * 4
		-- A shade lunges through the point from a new side every time
		local placed = CFrame.lookAlong(stand, -way)
		Shapes.afterimage(avatar, if math.floor(angle * 10) % 2 == 0 then INK else color, 0.34, { Transparency = 0.25, Offset = avatar.Root.CFrame:ToObjectSpace(placed), Drift = -way * 26 })
		local cut = CFrame.lookAlong(position + V3(0, 3, 0), -way) * A(0, 0, rad(rng:NextNumber(-55, 55)))
		Shapes.crescent(cut * A(0, rad(-80), 0), 6.5, rad(165), 0.07, 0.18, color, { Width = 0.9 })
		smoke(position + V3(0, 2, 0), 5, 14)
		Client.Audio.at("ShadowCut", position)
		if own then
			Client.Camera.shake(0.2)
		end
	end

	function spells.EclipseBurst(c)
		local avatar, config = c.Avatar, c.Config
		local radius = config.Radius * (if c.Perk3 then 1.25 else 1)
		local base = avatar.Root.Position - V3(0, 3, 0)
		local core = avatar.Root.Position + V3(0, 9, 0)
		Client.Audio.at("EclipseGather", core)
		Shapes.sigil(base, radius * 0.75, config.CastTime + 1, c.Color, "Shadow", { Spin = -110, Open = 0.7 })
		Shapes.gather(function()
			return core
		end, radius, config.CastTime, c.Color, 40)
		-- A small black sun swells above the caster
		local sun = Pool.part("Ball", INK, V3(0.2, 0.2, 0.2), CF(core), 0, Enum.Material.SmoothPlastic)
		local rim = Pool.part("Ball", c.Accent, V3(0.2, 0.2, 0.2), CF(core), 0.55)
		Shapes.animate(config.CastTime, function(alpha, _, time)
			local size = 10 * Easing.InOutSine(alpha) + math.sin(time * 40) * 0.2
			if alpha > 0.9 then
				size *= 1 - (alpha - 0.9) * 9.5
			end
			size = math.max(size, 0.1)
			if sun then
				sun.Size = V3(size, size, size)
			end
			if rim then
				rim.Size = V3(size, size, size) * 1.14
				rim.Transparency = 0.45 + 0.2 * math.sin(time * 23)
			end
		end, function()
			Pool.release(sun)
			Pool.release(rim)
		end)
		for index = 1, 4 do
			Shapes.after(index * config.CastTime / 5, function()
				Shapes.ring(CF(core) * A(rad(rng:NextNumber(-70, 70)), 0, rad(rng:NextNumber(-70, 70))), 15, 1, 0.4, c.Accent, { Width = 0.5, Ease = Easing.InCubic })
			end)
		end
		if c.Own then
			Client.Sky.grade("Eclipse", { Saturation = -0.7, Contrast = 0.35, Brightness = -0.2, Tint = Color3.fromRGB(196, 170, 255) }, 0.5)
			Screen.tint(INK, 0.7)
		end
		c.release(function()
			Client.Audio.at("EclipseBurst", core)
			Shapes.dome(core, 2, radius, 0.5, INK, { Transparency = 0.05, Material = Enum.Material.SmoothPlastic })
			Shapes.dome(core, 1, radius * 0.9, 0.7, c.Color, { Transparency = 0.5 })
			for index = 0, 3 do
				Shapes.ring(CF(core) * A(rad(index * 34), 0, rad(index * 51)), 3, radius * (1 + index * 0.1), 0.6 + index * 0.1, if index % 2 == 0 then c.Color else c.Accent, { Width = 1.5, Void = index == 1, Core = if index == 1 then INK else nil })
			end
			Shapes.ring(base + V3(0, 0.6, 0), 4, radius * 1.1, 0.55, c.Accent, { Width = 1.8 })
			Shapes.cracks(base, radius * 0.7, 14, c.Color, 2.6)
			Shapes.rubble(base, radius * 0.6, 26, { Speed = 52 })
			for index = 0, 7 do
				local angle = index / 8 * math.pi * 2
				smoke(base + V3(math.cos(angle) * radius * 0.5, 2, math.sin(angle) * radius * 0.5), 6, 30)
			end
			Client.Camera.shake(1, core)
			if c.Own then
				Screen.flash(c.Accent, 0.8, 0.4)
				Screen.tint(nil, 0)
				Client.Sky.grade("Eclipse", nil, 0.9)
				Client.Camera.punch(12)
			end
		end)
	end

	-- Umbral weapon: dodging at the last moment lets the dark go
	function effects.TotalityBurst(position)
		Shapes.dome(position, 1, 16, 0.35, INK, { Transparency = 0.15, Material = Enum.Material.SmoothPlastic })
		Shapes.ring(position, 1, 17, 0.4, Color3.fromRGB(214, 70, 255), { Width = 1.2 })
		smoke(position, 22, 36)
		Client.Audio.at("EclipseBurst", position)
	end

	return spells, effects
end
