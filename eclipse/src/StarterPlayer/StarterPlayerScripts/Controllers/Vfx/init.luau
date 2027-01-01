--!nonstrict
--[[
	Vfx
	Everything that glows. This module stages the events of a fight with the vocabulary in
	Shapes; spells live in Abilities/<School>, transformations in Awakening.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ColorConfig = require(ReplicatedStorage.Configurations.ColorConfig)
local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local Awakening = require(script.Awakening)
local Client = require(script.Parent)
local Clips = require(ReplicatedStorage.Shared.Rig.Clips)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Numbers = require(script.Numbers)
local Particles = require(ReplicatedStorage.Modules.Particles)
local Pool = require(script.Pool)
local Screen = require(script.Screen)
local Shapes = require(script.Shapes)
local Slash = require(script.Slash)

local Vfx = {}

Vfx.Shapes = Shapes
Vfx.Screen = Screen
Vfx.Numbers = Numbers
Vfx.Pool = Pool
Vfx.Abilities = {} :: { [string]: any } -- ability id -> { Cast, Effects }
Vfx.Effects = {} :: { [string]: any } -- effect name -> function

local localPlayer = Players.LocalPlayer
local V3 = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local rad = math.rad
local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

local function feet(avatar: any): Vector3
	return avatar.Root.Position - V3(0, 3, 0)
end

-- The colour a fighter's steel shines in.
local function steel(avatar: any): Color3
	if avatar.TrailTint then
		return avatar.TrailTint
	end
	local weapon = avatar.Weapons[1]
	return weapon and weapon.Glow or Color3.fromRGB(206, 216, 240)
end
Vfx.steel = steel

--------------------------------------------------------------------------------
-- STEEL
--------------------------------------------------------------------------------
-- The crescent a swing leaves in the air.
function Vfx.swing(avatar: any, step: any, speed: number, kind: string)
	local clip = Clips.get(step.Clip)
	local weapon = avatar.Weapons[1]
	if not clip or not clip.Trail or not weapon or step.Swing == "Cast" then
		return
	end
	if not Shapes.near(avatar.Root.Position, 0.6) then
		return
	end
	local color = steel(avatar)
	local root = avatar.Root
	local heavy = kind == "Heavy" or step.Stagger >= 24
	local cutTime = (clip.Trail[2] - clip.Trail[1]) / speed
	local path = Slash.path(clip, weapon.Length)
	Shapes.after(clip.Trail[1] / speed, function()
		if avatar.Action.Clip ~= clip or not root.Parent then
			return -- interrupted before the blade moved
		end
		if path.Straight then
			-- A thrust: one long glint and a ring at the point
			local from, to = root.CFrame * path.From, root.CFrame * path.To
			local ahead = root.CFrame.LookVector
			local tip = to + ahead * 2.5
			local lance = Pool.part("Block", Shapes.bright(color), V3(0.22, 0.22, 1), CF(from), 0.1)
			Shapes.animate(0.2, function(alpha)
				if lance then
					local start = from:Lerp(tip, math.min(alpha * 1.4, 0.9))
					lance.Size = V3(0.26 * (1 - alpha), 0.26 * (1 - alpha), math.max((tip - start).Magnitude, 0.1))
					lance.CFrame = CFrame.lookAt((start + tip) / 2, tip)
					lance.Transparency = alpha
				end
			end, function()
				Pool.release(lance)
			end)
			Shapes.ring(CFrame.lookAlong(tip - ahead * 1.2, Vector3.yAxis, ahead), 0.4, if heavy then 4 else 2.4, 0.22, color, { Width = 0.28 })
			return
		end
		Shapes.crescent(path.Frame, path.Radius, path.Sweep, math.max(cutTime * 0.8, 0.05), if heavy then 0.24 else 0.15, color, {
			Attach = root,
			Width = if heavy then 1.1 else 0.62,
		})
		if heavy then
			-- A second, wider edge makes strong blows look like they cut the air itself
			Shapes.after(0.035, function()
				Shapes.crescent(path.Frame, path.Radius * 1.24, path.Sweep * 0.9, math.max(cutTime * 0.8, 0.05), 0.3, color, { Attach = root, Width = 0.4, Opacity = 0.6 })
			end)
		end
	end)
end

--[[
	Steel meeting something solid. `direction` points from the attacker to the target.
]]
function Vfx.impact(position: Vector3, direction: Vector3, step: any, heavy: boolean, avatar: any)
	if not Shapes.near(position, 0.7) then
		return
	end
	local color = if avatar then steel(avatar) else WHITE
	local side = direction:Cross(Vector3.yAxis)
	local cut = (direction + side * rng:NextNumber(-0.9, 0.9) + V3(0, rng:NextNumber(-0.1, 0.7), 0)).Unit
	local point = position - direction * 0.8 + V3(0, rng:NextNumber(-0.5, 0.8), 0)
	local frame = CFrame.lookAlong(point, cut:Cross(direction + V3(0, 0.01, 0)).Unit, cut)
	local tint = ColorSequence.new(WHITE, color)
	Pool.burst(frame, "Streaks", if heavy then 16 else 8, { Color = tint, Speed = if heavy then NumberRange.new(36, 90) else NumberRange.new(24, 58) })
	Pool.burst(point, "Star", 1, { Color = ColorSequence.new(Shapes.bright(color, 0.8)), Size = Particles.curve({ { 0, 1 }, { 0.3, if heavy then 9 else 5 }, { 1, 0 } }) })
	Pool.burst(frame, "Sparks", if heavy then 10 else 5, { Color = tint })
	if heavy then
		Shapes.flash(point, color, 6, 4)
		Pool.burst(point, "Shock", 1, { Color = ColorSequence.new(Shapes.bright(color, 0.5)) })
		Shapes.ring(CFrame.lookAlong(point, Vector3.yAxis, direction), 0.6, 6.5, 0.28, color, { Width = 0.5 })
		Shapes.shards(point, direction, 7, Shapes.bright(color, 0.4), { Speed = 42, Cone = 62, Size = 0.42, Life = 0.5 })
	else
		local lamp = Pool.light(point, color, 2.4, 12)
		if lamp then
			Shapes.animate(0.14, function(alpha)
				lamp.Light.Brightness = 2.4 * (1 - alpha)
			end, function()
				Pool.dark(lamp)
			end)
		end
	end
	if step and step.Swing == "Slam" then
		Shapes.cracks(position - V3(0, 2, 0), 7, 7, color, 0.9)
	end
end

-- Something heavy hits the floor.
function Vfx.slam(position: Vector3, radius: number, strength: number, color: Color3?)
	if not Shapes.near(position) then
		return
	end
	local spot = Shapes.Ground.below(position)
	local glow = color or Color3.fromRGB(226, 220, 236)
	Shapes.ring(spot + V3(0, 0.4, 0), radius * 0.2, radius * 1.15, 0.38, glow, { Width = 0.9 })
	Shapes.rubble(spot, radius * 0.6, math.floor(8 + strength * 14), { Speed = 24 + strength * 22 })
	Pool.burst(CF(spot + V3(0, 0.6, 0)), "Puff", math.floor(8 + strength * 10), { Speed = NumberRange.new(radius * 0.9, radius * 2.2) })
	if strength > 0.45 then
		Shapes.cracks(spot, radius * 0.85, 8, Shapes.bright(glow, 0.2), 1.3)
		Shapes.flash(spot + V3(0, 1.5, 0), glow, radius * 0.6, 3)
	end
end

function Vfx.dust(position: Vector3, strength: number)
	if Shapes.near(position, 0.5) then
		Pool.burst(CF(position + V3(0, 0.3, 0)), "Dust", math.floor(4 + strength * 9), { Speed = NumberRange.new(4 + strength * 5, 8 + strength * 12) })
	end
end

--[[
	A bolt from a staff. Homes in on `target` a little and calls done(position, arrived).
]]
function Vfx.missile(kind: string, from: Vector3, aim: Vector3, speed: number, target: any, done: (Vector3, boolean) -> ())
	local avatar = Client.Characters.Mine
	local color = if avatar then steel(avatar) else Color3.fromRGB(150, 190, 255)
	local orb = kind == "Orb"
	local comet = Shapes.comet(color, if orb then 2.1 else 0.9, { Trail = if orb then 0.4 else 0.22 })
	local position = from
	local length = math.max((aim - from).Magnitude, 1)
	local bow = V3(0, if orb then length * 0.06 else 0, 0)
	Pool.burst(from, "Star", 1, { Color = ColorSequence.new(Shapes.bright(color)), Size = Particles.curve({ { 0, 1 }, { 0.3, if orb then 6 else 3.4 }, { 1, 0 } }) })
	local seconds = length / speed
	Shapes.animate(seconds, function(alpha)
		if target and target.Alive then
			aim = Client.Targets.center(target)
		end
		local nextPosition = from:Lerp(aim, alpha) + bow * math.sin(alpha * math.pi)
		comet:Move(nextPosition, nextPosition - position)
		position = nextPosition
	end, function()
		comet:Release()
		Pool.burst(position, "Shock", 1, { Color = ColorSequence.new(Shapes.bright(color, 0.4)), Size = Particles.curve({ { 0, 1 }, { 1, if orb then 15 else 6 } }) })
		Pool.burst(position, "Arcane", if orb then 22 else 8, { Color = ColorSequence.new(WHITE, color) })
		if orb then
			Shapes.flash(position, color, 9, 4)
			Shapes.dome(position, 1, 7, 0.3, color, { Transparency = 0.5 })
		end
		done(position, target ~= nil)
	end)
end

--------------------------------------------------------------------------------
-- MOVING
--------------------------------------------------------------------------------
function Vfx.dodge(avatar: any, direction: Vector3, dash: boolean)
	if not Shapes.near(avatar.Root.Position, 0.5) then
		return
	end
	local own = avatar.Player == localPlayer
	local school = avatar.Player:GetAttribute("School")
	local color = if avatar.Form then avatar.Form.Color else (AbilityConfig.Schools[school or "Shadow"] or AbilityConfig.Schools.Shadow).Color
	Vfx.dust(feet(avatar), if dash then 0.9 else 0.5)
	if dash then
		for index = 0, 2 do
			Shapes.after(index * 0.055, function()
				Shapes.afterimage(avatar, color, 0.26, { Transparency = 0.62 })
			end)
		end
		Shapes.ring(CFrame.lookAlong(avatar.Root.Position - direction * 1.5, Vector3.yAxis, direction), 1, 5, 0.26, color, { Width = 0.3, Opacity = 0.7 })
		if own then
			Screen.focus(0.9)
			Shapes.after(0.2, function()
				Screen.focus(0)
			end)
		end
	else
		Shapes.after(0.04, function()
			Shapes.afterimage(avatar, color, 0.22, { Transparency = 0.72 })
		end)
	end
end

-- Dodging at the very last moment: the world holds its breath.
function Vfx.perfect(avatar: any, own: boolean)
	local color = Color3.fromRGB(176, 214, 255)
	Shapes.afterimage(avatar, color, 0.7, { Transparency = 0.3 })
	Shapes.ring(avatar.Root.Position, 1, 16, 0.5, color, { Width = 0.5 })
	Shapes.ring(avatar.Root.CFrame * A(rad(64), 0, rad(20)), 1, 10, 0.6, color, { Width = 0.3 })
	Pool.burst(avatar.Root.Position, "Arcane", 18, { Color = ColorSequence.new(WHITE, color) })
	if own then
		Screen.tint(Color3.fromRGB(110, 160, 255), 0.55)
		Screen.focus(0.8)
		Client.Sky.grade("Perfect", { Saturation = -0.55, Contrast = 0.18, Tint = Color3.fromRGB(206, 224, 255) }, 0.05)
		Client.Enemies.slowTime(0.28, 0.45)
		Shapes.after(0.5, function()
			Screen.tint(nil, 0)
			Screen.focus(0)
			Client.Sky.grade("Perfect", nil, 0.35)
		end)
		Numbers.show(avatar.Root.Position + V3(0, 3.4, 0), 0, { Text = "PERFECT", Color = color, Size = 30, Life = 1 })
	end
end

--------------------------------------------------------------------------------
-- BEING HIT
--------------------------------------------------------------------------------
function Vfx.hurt(avatar: any, away: Vector3)
	local own = avatar.Player == localPlayer
	local position = avatar.Root.Position + V3(0, 0.6, 0) - away
	Pool.burst(CFrame.lookAlong(position, Vector3.yAxis:Cross(away), away), "Streaks", 8, { Color = ColorSequence.new(Color3.fromRGB(255, 214, 220), Color3.fromRGB(214, 30, 70)) })
	Pool.burst(position, "Flash", 1, { Color = ColorSequence.new(Color3.fromRGB(255, 120, 140)) })
	if own then
		Screen.hurt(0.75)
	end
end

function Vfx.guard(avatar: any, from: Vector3?, parried: boolean)
	local root = avatar.Root
	local toward = if from then MathUtil.flatUnit(from - root.Position, root.CFrame.LookVector) else root.CFrame.LookVector
	local point = root.Position + toward * 1.8 + V3(0, 0.5, 0)
	local color = if parried then Color3.fromRGB(255, 226, 150) else Color3.fromRGB(170, 196, 236)
	Pool.burst(CFrame.lookAlong(point, Vector3.yAxis:Cross(toward), toward), "Streaks", if parried then 22 else 9, { Color = ColorSequence.new(WHITE, color), Speed = if parried then NumberRange.new(40, 95) else NumberRange.new(18, 46) })
	Shapes.ring(CFrame.lookAlong(point, Vector3.yAxis, toward), 0.5, if parried then 7 else 3.6, if parried then 0.34 else 0.22, color, { Width = if parried then 0.6 else 0.36 })
	if parried then
		Pool.burst(point, "Star", 1, { Color = ColorSequence.new(color), Size = Particles.curve({ { 0, 2 }, { 0.3, 13 }, { 1, 0 } }) })
		Shapes.flash(point, color, 9, 6)
		if avatar.Player == localPlayer then
			Screen.flash(color, 0.18, 0.16)
			Numbers.show(root.Position + V3(0, 3.4, 0), 0, { Text = "PARRY", Color = color, Size = 30, Life = 0.9 })
		end
	end
end

function Vfx.guardBreak(avatar: any)
	local position = avatar.Root.Position + avatar.Root.CFrame.LookVector
	local color = Color3.fromRGB(150, 190, 255)
	Shapes.shards(position, nil, 18, color, { Material = Enum.Material.Glass, Speed = 36, Size = 0.9, Cone = 180, Life = 0.9 })
	Shapes.ring(position, 1, 9, 0.35, color, { Width = 0.5 })
	if avatar.Player == localPlayer then
		Screen.hurt(0.6, Color3.fromRGB(90, 110, 200))
	end
end

--------------------------------------------------------------------------------
-- RECOVERY
--------------------------------------------------------------------------------
function Vfx.heal(avatar: any, amount: number?)
	local base = feet(avatar)
	Pool.burst(CF(base + V3(0, 0.5, 0)), "Heal", 16)
	Shapes.ring(base + V3(0, 0.5, 0), 0.6, 4.5, 0.6, Color3.fromRGB(130, 240, 170), { Width = 0.3 })
	if amount and amount >= 1 then
		Numbers.show(avatar.Root.Position + V3(0, 2, 0), amount, { Prefix = "+", Color = Color3.fromRGB(140, 240, 176), Size = 27, Key = "Heal" })
	end
end

function Vfx.drink(avatar: any)
	Shapes.after(0.3, function()
		if avatar.Root.Parent then
			Pool.burst(CF(feet(avatar) + V3(0, 0.5, 0)), "Heal", 22)
			Shapes.flash(avatar.Root.Position, Color3.fromRGB(130, 240, 170), 5, 2, 0.5)
		end
	end)
end

function Vfx.rebirth(avatar: any)
	local base = feet(avatar)
	local color = Color3.fromRGB(255, 176, 84)
	Shapes.pillar(base, 4, 44, 0.9, color)
	Shapes.sigil(base, 9, 1.6, color, "Flame")
	Pool.burst(base + V3(0, 2, 0), "Cinders", 46)
	Pool.burst(base + V3(0, 2, 0), "Blaze", 20)
	if avatar.Player == localPlayer then
		Screen.flash(color, 0.5, 0.6)
		Client.Camera.shake(0.5)
	end
end

--------------------------------------------------------------------------------
-- NUMBERS FROM THE SERVER
--------------------------------------------------------------------------------
local CRIT, HEAVY, KILL, TICK, ABILITY, IMMUNE = 1, 2, 4, 8, 16, 32

function Vfx.feedback(attacker: number, hits: { any })
	local own = attacker == localPlayer.UserId
	for _, hit in hits do
		local target = Client.Targets.get(hit[1])
		local amount, flags = hit[2], hit[3]
		if not target then
			continue
		end
		local function has(flag: number): boolean
			return bit32.band(flags, flag) ~= 0
		end
		local position = Client.Targets.center(target) + V3(0, target.Height * 0.3, 0)
		Client.Enemies.damaged(target, amount, has(KILL))
		if not own then
			-- Allies' blows leave a small mark only
			if not has(TICK) then
				Pool.burst(position, "Sparks", 3)
			end
			continue
		end
		if has(IMMUNE) then
			Numbers.show(position, 0, { Text = "IMMUNE", Color = Color3.fromRGB(150, 150, 170), Size = 22, Key = "Immune" .. target.Id })
		elseif has(CRIT) then
			Numbers.show(position, amount, { Color = Color3.fromRGB(255, 206, 96), Size = if has(HEAVY) then 50 else 42, Life = 1.05, Suffix = "!" })
			Pool.burst(Client.Targets.center(target), "Star", 1, { Color = ColorSequence.new(Color3.fromRGB(255, 214, 120)), Size = Particles.curve({ { 0, 2 }, { 0.3, 10 }, { 1, 0 } }) })
			Client.Camera.shake(0.12)
			Client.Audio.at("Critical", position)
		elseif has(TICK) then
			Numbers.show(position, amount, { Color = Color3.fromRGB(206, 188, 184), Size = 20, Life = 0.7, Key = "Tick" .. target.Id })
		elseif has(ABILITY) then
			Numbers.show(position, amount, { Color = Color3.fromRGB(214, 190, 255), Size = if has(HEAVY) then 40 else 32, Key = if has(HEAVY) then nil else "Ability" .. target.Id })
		else
			Numbers.show(position, amount, { Color = Color3.fromRGB(240, 242, 255), Size = if has(HEAVY) then 38 else 28 })
		end
		if has(KILL) then
			Client.Camera.punch(2.2)
		end
	end
end

--------------------------------------------------------------------------------
-- SPELLS
--------------------------------------------------------------------------------
-- What the caster's animation has to run at so that its impact meets the cast time.
function Vfx.clipSpeed(config: any): number
	local clip = Clips.get(config.Clip)
	if clip and clip.Impact and clip.Impact > 0 then
		return math.clamp(clip.Impact / math.max(config.CastTime, 0.05), 0.5, 2.5)
	end
	return 1
end

local function cast(message: any)
	local config = AbilityConfig.get(message.Ability)
	local avatar = Client.Characters.of(message.Caster)
	local spell = Vfx.Abilities[message.Ability]
	if not config or not avatar or not spell then
		return
	end
	local own = message.Caster == localPlayer
	local elapsed = math.max(Workspace:GetServerTimeNow() - message.Start, 0)
	if not own then
		avatar:Ready(5)
		avatar:Play(config.Clip, { Speed = Vfx.clipSpeed(config) })
	end
	local school = AbilityConfig.Schools[config.School]
	local context = {
		Avatar = avatar,
		Own = own,
		Config = config,
		Level = message.Level,
		Perk3 = message.Level >= 3,
		Perk5 = message.Level >= 5,
		Position = message.Position,
		Aim = message.Aim,
		Direction = message.Direction,
		Destination = message.Destination,
		Face = message.Face,
		Target = if message.Target then Client.Targets.get(message.Target) else nil,
		-- The own spell is the brightest thing on the screen; those of others step back
		Color = if own then school.Color else school.Color:Lerp(ColorConfig.Quiet, ColorConfig.Others),
		Accent = if own then school.Accent else school.Accent:Lerp(ColorConfig.Quiet, ColorConfig.Others),
		Dark = school.Dark,
		Near = Shapes.near(message.Position),
		Elapsed = elapsed,
	}
	-- Runs something at a moment of the spell, counted from when the server began it
	function context.at(seconds: number, callback: () -> ())
		local left = seconds - elapsed
		if left <= 0.005 then
			callback()
		else
			Shapes.after(left, callback)
		end
	end
	function context.release(callback: () -> ())
		context.at(config.CastTime, callback)
	end
	spell(context)
end

local function effect(message: any)
	local handler = Vfx.Effects[message.Effect]
	local avatar = Client.Characters.of(message.Caster)
	if handler and avatar and Shapes.near(message.Position, 1.2) then
		handler(message.Position, message.Extra, avatar, message.Caster == localPlayer)
	end
end

function Vfx.present(message: any)
	if message.Effect then
		effect(message)
	else
		cast(message)
	end
end

--------------------------------------------------------------------------------
-- AWAKENED FORMS
--------------------------------------------------------------------------------
function Vfx.transform(avatar: any, id: string, own: boolean)
	local form = FormConfig.Forms[id]
	if form then
		Awakening.begin(avatar, form, own)
	end
end

function Vfx.formEnd(avatar: any)
	local color = Color3.fromRGB(190, 190, 220)
	Shapes.ring(feet(avatar) + V3(0, 1, 0), 1, 8, 0.5, color, { Width = 0.35 })
	Pool.burst(avatar.Root.Position, "Arcane", 14, { Color = ColorSequence.new(WHITE, color) })
	if avatar.Player == localPlayer then
		Screen.tint(nil, 0)
		Client.Audio.play("FormEnd")
	end
end

--------------------------------------------------------------------------------
function Vfx.Init()
	Screen.build()
	for _, module in script.Abilities:GetChildren() do
		if module:IsA("ModuleScript") then
			local spells, effects = require(module)(Vfx, Shapes, Pool, Screen)
			for id, spell in spells do
				Vfx.Abilities[id] = spell
			end
			for name, handler in effects or {} do
				Vfx.Effects[name] = handler
			end
		end
	end
end

local wasGliding = false
local wounded = 0

function Vfx.Update(dt: number)
	Shapes.update(dt)
	Numbers.update(dt)
	Screen.update(dt)
	-- The edges redden while the player is close to falling
	local most = localPlayer:GetAttribute("MaxHealth") or 1
	local ratio = (localPlayer:GetAttribute("Health") or most) / math.max(most, 1)
	local danger = if localPlayer:GetAttribute("Dead") then 0 else math.clamp((0.3 - ratio) / 0.3, 0, 1)
	Screen.danger(danger)
	-- Colour is life: it drains from the world with the last of the player's health
	local step = math.ceil(danger * 4) / 4
	if step ~= wounded then
		wounded = step
		Client.Sky.grade("Wounded", if step > 0 then { Saturation = -0.2 - 0.35 * step, Contrast = 0.1 * step } else nil, 0.6)
	end
	local movement = Client.Movement
	if movement.Mode == "Glide" then
		Screen.focus(0.28)
	elseif wasGliding then
		Screen.focus(0)
	end
	wasGliding = movement.Mode == "Glide"
end

return Vfx
