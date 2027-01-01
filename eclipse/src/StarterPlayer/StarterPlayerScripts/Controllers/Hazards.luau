--!nonstrict
--[[
	Hazards
	Draws everything that is about to hurt. Warnings share one colour language: the zone is
	drawn in hot crimson, fills up, and lands when it is full. A white-hot rim means that no
	guard stops it, green is the place to stand. What happens then depends on
	the attacker's style (fire, void, rock, feathers, starlight...).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local Net = require(ReplicatedStorage.Modules.Net)

local Hazards = {}

local V3 = Vector3.new
local CF = CFrame.new
local rgb = Color3.fromRGB
local WARNING, SAFE = ColorConfig.Danger, ColorConfig.Safe
-- Plain warnings have a crimson rim, blows that go through a guard a white-hot one
local RIM, HOT = WARNING:Lerp(Color3.new(1, 1, 1), 0.14), ColorConfig.Hot
local player = Players.LocalPlayer

Hazards.Live = {} :: { [string]: any }

local STYLES: { [string]: any } = {
	Steel = { Color = rgb(255, 120, 130), Burst = "Sparks", Cue = "HeavyLand", Rock = true },
	Arrow = { Color = rgb(255, 196, 150), Burst = "Sparks", Cue = "ArrowHit", Size = 0.5 },
	Arcane = { Color = rgb(150, 140, 255), Burst = "Arcane", Cue = "ArcaneBurst" },
	Void = { Color = rgb(190, 70, 255), Burst = "Shade", Cue = "VoidBurst" },
	Ember = { Color = rgb(255, 130, 56), Burst = "Blaze", Cue = "FireBurst" },
	Magma = { Color = rgb(255, 96, 36), Burst = "Blaze", Cue = "FireBurst", Rock = true },
	Rock = { Color = rgb(206, 186, 170), Burst = "Puff", Cue = "HeavyLand", Rock = true },
	Feather = { Color = rgb(255, 232, 176), Burst = "Sparks", Cue = "Feather", Shard = true },
	Star = { Color = rgb(150, 224, 255), Burst = "Arcane", Cue = "StarImpact" },
	Crystal = { Color = rgb(110, 226, 255), Burst = "Sparks", Cue = "CrystalShatter", Shard = true },
	Light = { Color = rgb(255, 226, 150), Burst = "Arcane", Cue = "ArcaneBurst" },
}

local function styleOf(name: string?): any
	return STYLES[name or "Steel"] or STYLES.Steel
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function direction(yaw: number): Vector3
	return V3(-math.sin(yaw), 0, -math.cos(yaw))
end

-- What is left when a zone lands.
local function land(position: Vector3, radius: number, style: any, strength: number)
	local vfx = Client.Vfx
	if not vfx.Shapes.near(position) then
		return
	end
	vfx.Shapes.ring(position + V3(0, 0.5, 0), radius * 0.25, radius * 1.05, 0.32, style.Color, { Width = math.clamp(radius * 0.1, 0.5, 1.8) })
	vfx.Shapes.flash(position + V3(0, 1.5, 0), style.Color, math.clamp(radius, 5, 18), 4, 0.25)
	vfx.Pool.burst(CF(position + V3(0, 0.8, 0)), style.Burst, math.floor(math.clamp(radius * 1.6, 8, 34)), { Speed = NumberRange.new(radius * 0.9, radius * 2.4) })
	if style.Rock then
		vfx.Shapes.rubble(position, radius * 0.6, math.floor(math.clamp(radius * 1.2, 8, 26)), { Speed = 22 + strength * 30 })
		vfx.Shapes.cracks(position, radius * 0.85, 8, style.Color, 1.1)
	elseif style.Shard then
		vfx.Shapes.shards(position, nil, 10, style.Color, { Speed = 34, Size = 0.9, Cone = 75, Gravity = 40 })
	end
	Client.Audio.at(style.Cue, position)
	Client.Camera.shake(0.15 + strength * 0.55, position)
end

--------------------------------------------------------------------------------
-- ZONES THAT FILL UP
--------------------------------------------------------------------------------
local creators: { [string]: (any) -> any } = {}

local function zone(kind: string, size: (any, any) -> ()): (any) -> any
	return function(message: any): any
		local Ground = Client.Vfx.Shapes.Ground
		local mark = Ground.take(kind, WARNING, nil, if message.Heavy then HOT else RIM)
		if not mark then
			return nil
		end
		local spot, normal = Ground.below(message.Position + V3(0, 1, 0))
		-- Boss arenas are flat; tilting only matters out in the field
		if math.abs(spot.Y - message.Position.Y) > 6 then
			spot, normal = message.Position, Vector3.yAxis
		end
		mark:Place(spot, message.Yaw or 0, normal)
		size(mark, message)
		mark:Fill(0)
		mark:Fade(0)
		local style = styleOf(message.Style)
		local falling = if message.Fall then Client.Vfx.Shapes.comet(style.Color, math.max(message.Radius * 0.4, 1.4), { Trail = 0.4, Light = false }) else nil
		local top = V3(math.random(-16, 16), 72, math.random(-16, 16))
		return {
			Ends = message.Land,
			Step = function(time: number)
				local left = message.Land - time
				if falling then
					local drop = math.clamp(left / 0.55, 0, 1)
					if drop < 1 then
						falling:Move(message.Position + top * drop, -top)
					end
				end
				local alpha = 1 - math.clamp(left / math.max(message.Lead, 0.05), 0, 1)
				mark:Fill(alpha)
				-- A last flicker right before it lands
				local flicker = if left < 0.16 then 0.65 + 0.35 * math.sin(time * 90) else 1
				mark:Fade(math.min(alpha * 7, 1) * flicker)
			end,
			Finish = function(cancelled: boolean)
				mark:Release()
				if falling then
					falling:Release()
				end
				if not cancelled then
					local center, radius = message.Position, message.Radius or 8
					if message.Shape == "Line" then
						radius = (message.Width or 6) * 0.8
						local way = direction(message.Yaw)
						for step = 1, math.max(math.floor(message.Length / 11), 1) do
							land(message.Position + way * (step * 11 - 4), radius, style, (message.Shake or 0.3) * 0.5)
						end
						return
					elseif message.Shape == "Arc" then
						center = message.Position + direction(message.Yaw) * radius * 0.55
						radius *= 0.6
					end
					land(center, radius, style, message.Shake or 0.25)
				end
			end,
		}
	end
end

creators.Circle = zone("Disc", function(mark, message)
	mark:Size(message.Radius)
end)
creators.Leap = creators.Circle
creators.Arc = zone("Sector", function(mark, message)
	mark:Size(message.Radius, message.Arc)
end)
creators.Line = zone("Strip", function(mark, message)
	mark:Size(message.Length, message.Width)
end)

--------------------------------------------------------------------------------
-- WAVES ALONG THE GROUND
--------------------------------------------------------------------------------
function creators.Ring(message: any): any
	local style = styleOf(message.Style)
	local Arc = require(script.Parent.Vfx.Arc)
	-- Two stacked lines show how high one has to jump
	local low = Arc.take(WARNING, nil, { Glow = 3.4 })
	local high = Arc.take(style.Color, nil, { Glow = 2.4 })
	local base = CF(message.Position)
	local puff = 0
	local ends = message.Land + (message.Radius + message.Width) / message.Speed
	return {
		Ends = ends,
		Step = function(time: number)
			local radius = math.max((time - message.Land) * message.Speed, 0.5)
			local opacity = math.clamp((ends - time) * 4, 0, 1)
			if low then
				low:Set(base + V3(0, 0.45, 0), radius, 0, math.pi * 2, 1.5, opacity)
			end
			if high then
				high:Set(base + V3(0, 1.9, 0), math.max(radius - 0.4, 0.3), 0, math.pi * 2, 0.5, opacity * 0.9)
			end
			if time >= puff then
				puff = time + 0.06
				for _ = 1, 3 do
					local angle = math.random() * math.pi * 2
					Client.Vfx.Pool.burst(CF(message.Position + V3(math.cos(angle) * radius, 0.4, math.sin(angle) * radius)), style.Burst, 2, { Speed = NumberRange.new(5, 13), SpreadAngle = Vector2.new(24, 24) })
				end
			end
		end,
		Finish = function()
			if low then
				low:Release()
			end
			if high then
				high:Release()
			end
		end,
	}
end

--------------------------------------------------------------------------------
-- THINGS THAT FLY
--------------------------------------------------------------------------------
function creators.Projectile(message: any): any
	local style = styleOf(message.Style)
	local shapes = Client.Vfx.Shapes
	local size = (style.Size or 1) * message.Radius * 1.3
	local comet = shapes.comet(style.Color, math.max(size, 0.6), { Trail = 0.3, Core = if message.Style == "Void" then rgb(24, 8, 40) else nil })
	local origin, heading = message.Position, message.Direction
	local position = origin
	local last = message.Land
	local flight = message.Life
	local arc = if message.To then math.clamp((message.To - origin).Magnitude * 0.28, 6, 26) else 0
	local mark = nil
	if message.To then
		mark = shapes.Ground.take("Disc", WARNING, nil, RIM)
		if mark then
			mark:Place(shapes.Ground.below(message.To + V3(0, 1, 0)), 0)
			mark:Size(message.Radius * 2.2)
		end
	end
	local function target(): BasePart?
		local other = if message.Target then Players:GetPlayerByUserId(message.Target) else nil
		return Client.Characters.rootOf(other)
	end
	local item = {
		Ends = message.Land + flight + 0.3,
		Step = function(time: number)
			local dt = math.clamp(time - last, 0, 0.1)
			last = time
			local previous = position
			if message.To then
				local alpha = math.clamp((time - message.Land) / flight, 0, 1)
				position = origin:Lerp(message.To, alpha) + V3(0, 4 * arc * alpha * (1 - alpha), 0)
				if mark then
					mark:Fill(alpha)
					mark:Fade(math.min(alpha * 6, 1))
				end
			else
				local root = if message.Homing then target() else nil
				if root then
					local wanted = root.Position - position
					if wanted.Magnitude > 1 then
						heading = heading:Lerp(wanted.Unit, math.min(message.Homing * dt, 1)).Unit
					end
				end
				position += heading * message.Speed * dt
			end
			comet:Move(position, position - previous)
		end,
		Finish = function(_, spot: Vector3?, hit: boolean?)
			comet:Release()
			if mark then
				mark:Release()
			end
			local finish = spot or position
			if hit then
				if message.To then
					land(message.To, message.Radius * 2.2, style, 0.4)
				else
					Client.Vfx.Pool.burst(finish, style.Burst, 10, { Speed = NumberRange.new(8, 24) })
					Client.Vfx.Pool.burst(finish, "Shock", 1, { Color = ColorSequence.new(style.Color) })
					Client.Audio.at(style.Cue, finish, { Volume = 0.6 })
				end
			end
		end,
	}
	return item
end

--------------------------------------------------------------------------------
-- BEAMS
--------------------------------------------------------------------------------
function creators.Beam(message: any): any
	local style = styleOf(message.Style)
	local vfx = Client.Vfx
	local Ground = vfx.Shapes.Ground
	local strips, cores, shells = {}, {}, {}
	for index = 1, message.Count do
		local strip = Ground.take("Strip", WARNING, nil, RIM)
		if strip then
			strip:Size(message.Length, message.Width)
			strips[index] = strip
		end
	end
	local lit = false
	local spark = 0
	return {
		Ends = message.Land + message.Life,
		Step = function(time: number)
			local age = time - message.Land
			local yaw = message.Yaw + math.rad(message.Sweep) * math.clamp(age / message.Life, 0, 1)
			if age >= 0 and not lit then
				lit = true
				for index = 1, message.Count do
					cores[index] = vfx.Pool.part("Cylinder", vfx.Shapes.bright(style.Color, 0.8), V3(1, 1, 1), CF(0, 9000, 0), 0)
					shells[index] = vfx.Pool.part("Cylinder", style.Color, V3(1, 1, 1), CF(0, 9000, 0), 0.5)
				end
				Client.Audio.at("Beam", message.Position)
				Client.Camera.shake(0.5, message.Position)
			end
			for index = 1, message.Count do
				local turned = yaw + (index - 1) / message.Count * math.pi * 2
				local strip = strips[index]
				if strip then
					strip:Place(message.Position + V3(0, 0.1, 0), turned)
					strip:Fill(if lit then 1 else 1 - math.clamp(-age / math.max(message.Lead, 0.05), 0, 1))
					strip:Fade(if lit then 0.7 else math.min((message.Lead + age) * 6, 1))
				end
				if lit then
					local way = direction(turned)
					local middle = message.Position + V3(0, 2.6, 0) + way * message.Length / 2
					local frame = CFrame.lookAlong(middle, way) * CFrame.Angles(0, math.pi / 2, 0)
					local swell = 1 + math.sin(time * 38 + index) * 0.1
					local fade = math.clamp((message.Life - age) * 4, 0, 1)
					if cores[index] then
						cores[index].Size = V3(message.Length, message.Width * 0.42 * swell * fade + 0.05, message.Width * 0.42 * swell * fade + 0.05)
						cores[index].CFrame = frame
					end
					if shells[index] then
						shells[index].Size = V3(message.Length, message.Width * 0.95 * swell * fade + 0.05, message.Width * 0.95 * swell * fade + 0.05)
						shells[index].CFrame = frame
					end
					if time >= spark then
						vfx.Pool.burst(CF(message.Position + way * message.Length * math.random() + V3(0, 0.6, 0)), style.Burst, 4, { Speed = NumberRange.new(8, 22) })
					end
				end
			end
			if lit and time >= spark then
				spark = time + 0.05
				Client.Camera.shake(0.05, message.Position)
			end
		end,
		Finish = function()
			for _, strip in strips do
				strip:Release()
			end
			for _, part in cores do
				vfx.Pool.release(part)
			end
			for _, part in shells do
				vfx.Pool.release(part)
			end
		end,
	}
end

--------------------------------------------------------------------------------
-- THE WHOLE ARENA
--------------------------------------------------------------------------------
function creators.Wipe(message: any): any
	local vfx = Client.Vfx
	local Ground = vfx.Shapes.Ground
	local style = styleOf(message.Style)
	local floor = Ground.take("Disc", WARNING, nil, RIM)
	if floor then
		floor:Place(message.Position, 0)
		floor:Size(message.Radius)
	end
	local shelters = {}
	for index, spot in message.Safe do
		local mark = Ground.take("Sigil", SAFE, "Arcane")
		local column = vfx.Pool.part("Cylinder", SAFE, V3(26, message.SafeRadius * 2, message.SafeRadius * 2), CF(spot + V3(0, 13, 0)) * CFrame.Angles(0, 0, math.pi / 2), 0.86)
		if mark then
			mark:Place(spot + V3(0, 0.15, 0), index)
			mark:Size(message.SafeRadius)
		end
		shelters[index] = { Mark = mark, Column = column, Spot = spot }
	end
	Client.Audio.play("WipeWarning")
	local near = Client.Characters.Mine and (Client.Characters.Mine.Root.Position - message.Position).Magnitude < message.Radius + 30
	if near then
		vfx.Screen.tint(WARNING, 0.35)
	end
	return {
		Ends = message.Land,
		Step = function(time: number)
			local alpha = 1 - math.clamp((message.Land - time) / math.max(message.Lead, 0.05), 0, 1)
			if floor then
				floor:Fill(alpha)
				floor:Fade(math.min(alpha * 6, 1))
			end
			for _, shelter in shelters do
				if shelter.Mark then
					shelter.Mark:Spin(time * 50)
					shelter.Mark:Fade(math.min(alpha * 8, 1))
				end
				if shelter.Column then
					shelter.Column.Transparency = 0.8 + 0.08 * math.sin(time * 6)
				end
			end
		end,
		Finish = function(cancelled: boolean)
			if floor then
				floor:Release()
			end
			for _, shelter in shelters do
				if shelter.Mark then
					shelter.Mark:Release()
				end
				vfx.Pool.release(shelter.Column)
				if not cancelled then
					vfx.Shapes.dome(shelter.Spot + V3(0, 2, 0), message.SafeRadius, message.SafeRadius * 1.15, 0.6, SAFE, { Transparency = 0.4, Material = Enum.Material.ForceField })
				end
			end
			if near then
				vfx.Screen.tint(nil, 0)
			end
			if not cancelled then
				vfx.Shapes.ring(message.Position + V3(0, 1, 0), 4, message.Radius, 0.7, style.Color, { Width = 3 })
				vfx.Shapes.ring(message.Position + V3(0, 6, 0), 2, message.Radius * 0.8, 0.6, WARNING, { Width = 1.6 })
				for index = 0, 15 do
					local angle = index / 16 * math.pi * 2
					vfx.Pool.burst(CF(message.Position + V3(math.cos(angle), 0, math.sin(angle)) * message.Radius * 0.6 + V3(0, 1, 0)), style.Burst, 8, { Speed = NumberRange.new(20, 46) })
				end
				Client.Audio.at("WipeBlast", message.Position)
				Client.Camera.shake(1)
				if near then
					vfx.Screen.flash(style.Color, 0.7, 0.5)
				end
			end
		end,
	}
end

--------------------------------------------------------------------------------
local function begin(message: any)
	local create = creators[message.Shape]
	if not create or not player then
		return
	end
	local item = create(message)
	if item then
		Hazards.Live[message.Id] = item
		item.Step(now())
	end
end

local function finish(id: string, position: Vector3?, hit: boolean?)
	local item = Hazards.Live[id]
	if item then
		Hazards.Live[id] = nil
		-- An early end is either a cancelled warning or something in flight arriving
		item.Finish(true, position, hit)
	end
end

function Hazards.Update()
	local time = now()
	for id, item in Hazards.Live do
		if time >= item.Ends then
			Hazards.Live[id] = nil
			item.Finish(false)
		else
			item.Step(time)
		end
	end
end

function Hazards.Init()
	Net.on("Hazard", begin)
	Net.on("HazardEnd", finish)
end

Hazards.Styles = STYLES

return Hazards
