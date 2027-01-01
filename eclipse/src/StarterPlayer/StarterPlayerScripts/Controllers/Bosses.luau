--!nonstrict
--[[
	Bosses
	The great ones: their bodies, their blows, their last moments. The server decides what
	they do and when it lands; this module makes sure it looks that way at that time.

	Current is the fight the player is in (nil outside of one). The interface and the music
	follow the signals.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local Client = require(script.Parent)
local Clips = require(ReplicatedStorage.Shared.Rig.Clips)
local Creature = require(script.Parent.Creature)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Bosses = {}

local V3 = Vector3.new
local CF = CFrame.new
local WHITE = Color3.new(1, 1, 1)
local player = Players.LocalPlayer

Bosses.All = {} :: { [string]: any } -- by root name
Bosses.ById = {} :: { [string]: any } -- by boss id
Bosses.Current = nil :: any
Bosses.Changed = Signal.new() -- (boss?)
Bosses.PhaseChanged = Signal.new() -- (boss, index, name, line)
Bosses.Staggered = Signal.new() -- (boss, seconds)
Bosses.Defeated = Signal.new() -- (boss)

-- What drifts off each of them
local AURAS: { [string]: { Preset: string, Rate: number } } = {
	Ember = { Preset = "Cinders", Rate = 9 },
	Magma = { Preset = "Cinders", Rate = 12 },
	Star = { Preset = "Arcane", Rate = 7 },
	Light = { Preset = "Arcane", Rate = 8 },
	Void = { Preset = "Shade", Rate = 10 },
}

local function now(): number
	return Workspace:GetServerTimeNow()
end

--------------------------------------------------------------------------------
-- BODIES
--------------------------------------------------------------------------------
local function embody(boss: any)
	local config = boss.Config
	local body = Creature.new("Boss" .. config.Id, config.Rig, { Scale = config.Scale, Seed = 3 }, config.Idle, Client.Vfx.Pool.Folder)
	boss.Body = body
	body.Actor.LookYaw = 0
	local aura = AURAS[config.Style] or AURAS.Void
	local stream = Client.Vfx.Pool.stream(body.Rig.Root, aura.Preset, aura.Rate, {
		Size = NumberSequence.new(0.5 * math.sqrt(config.Scale) + 0.3, 0),
		Color = ColorSequence.new(config.Color),
		SpreadAngle = Vector2.new(70, 70),
		Speed = NumberRange.new(3, 9),
	})
	boss.Aura = stream
	body:Attach(stream)
	local heart = Instance.new("Attachment")
	local light = Instance.new("PointLight")
	light.Color = config.Color
	light.Range = math.clamp(config.Height * 1.6, 18, 46)
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = heart
	boss.Light = light
	boss.Heart = heart
	body:Attach(heart)
	body:Fade(if boss.Hidden then 0 else 1)
end

local function disembody(boss: any)
	if boss.Body then
		for name in boss.Body.Rig.Targets do
			boss.Body.Rig.Targets[name] = nil
		end
		boss.Body:Release()
		boss.Body = nil
	end
end

local function add(root: Instance)
	if not root:IsA("BasePart") or Bosses.All[root.Name] then
		return
	end
	local limb = root:GetAttribute("Limb")
	if limb then
		-- A hand that came down: it can be hit until it is pulled back
		local owner = Bosses.All[string.sub(root.Name, 1, -2)]
		Client.Targets.add({
			Id = root.Name,
			Kind = "Limb",
			Root = root,
			Position = root.Position,
			Radius = root:GetAttribute("Radius") or 6,
			Height = root:GetAttribute("Height") or 7,
			Alive = true,
			Owner = owner,
		})
		return
	end
	local config = BossConfig.Bosses[root:GetAttribute("Boss") or ""]
	if not config then
		return
	end
	local boss = {
		Id = root.Name,
		BossId = config.Id,
		Kind = "Boss",
		Root = root,
		Config = config,
		Level = root:GetAttribute("Level") or config.Level,
		Position = root.Position,
		Shown = root.Position,
		Yaw = MathUtil.yawOf(root.CFrame.LookVector),
		Radius = config.Radius,
		Height = config.Height,
		Hover = config.Hover or 0,
		Alive = not root:GetAttribute("Dead"),
		Phase = root:GetAttribute("Phase") or 1,
		Hidden = false,
		Step = 0,
	}
	Bosses.All[boss.Id] = boss
	Bosses.ById[boss.BossId] = boss
	if boss.Alive then
		Client.Targets.add(boss)
	end
end

local function remove(root: Instance)
	local boss = Bosses.All[root.Name]
	Client.Targets.remove(root.Name)
	if boss and boss.Root == root then
		Bosses.All[root.Name] = nil
		if Bosses.ById[boss.BossId] == boss then
			Bosses.ById[boss.BossId] = nil
		end
		boss.Alive = false
		disembody(boss)
		if Bosses.Current == boss then
			Bosses.Current = nil
			Bosses.Changed:Fire(nil)
		end
	end
end

local function enter(boss: any)
	if boss and Bosses.Current ~= boss then
		Bosses.Current = boss
		Bosses.Changed:Fire(boss)
	end
end

--------------------------------------------------------------------------------
-- BLOWS
--------------------------------------------------------------------------------
local function chest(boss: any): Vector3
	return if boss.Body then boss.Body:Heart() else boss.Shown + V3(0, boss.Height * 0.5, 0)
end

-- A cut through the air as wide as the blow reaches.
local function sweep(boss: any, event: any, side: number)
	local vfx = Client.Vfx
	local height = math.clamp(boss.Height * 0.2, 2.2, 5.5)
	local frame = CF(boss.Shown + V3(0, height, 0)) * CFrame.Angles(0, boss.Yaw, 0) * CFrame.Angles(0, 0, math.rad(9 * side))
	local reach = (event.Reach or 16) * 0.86
	local arc = math.rad(math.min(event.Arc or 120, 330))
	vfx.Shapes.crescent(frame, reach, arc * side, 0.13, 0.32, boss.Config.Color, { Width = math.clamp(reach * 0.1, 1, 2.6), Glow = 3 })
	vfx.Shapes.crescent(frame * CF(0, 0.5, 0), reach * 0.74, arc * 0.9 * side, 0.12, 0.24, WHITE, { Width = math.clamp(reach * 0.04, 0.4, 1) })
	vfx.Pool.burst(CF(boss.Shown + V3(0, 0.6, 0)), "Puff", 10, { Speed = NumberRange.new(reach * 0.8, reach * 1.8) })
	Client.Audio.at("BossSwing", boss.Shown + V3(0, 4, 0))
	Client.Camera.shake(0.22, boss.Shown)
end

local function blow(boss: any, event: any, index: number)
	local vfx = Client.Vfx
	local shape = event.Shape
	local color = boss.Config.Color
	if shape == "Arc" then
		sweep(boss, event, if index % 2 == 1 then 1 else -1)
	elseif shape == "Projectile" then
		local from = chest(boss)
		vfx.Shapes.flash(from, color, boss.Height * 0.5, 4, 0.25)
		vfx.Pool.burst(from, "Star", 1, { Color = ColorSequence.new(vfx.Shapes.bright(color)), Size = NumberSequence.new(boss.Height * 0.55, 0) })
		Client.Audio.at("BossShot", from)
	elseif shape == "Ring" then
		Client.Audio.at("BossWave", boss.Shown)
		Client.Camera.shake(0.4, boss.Shown)
	elseif shape == "Summon" then
		vfx.Shapes.sigil(Client.Vfx.Shapes.Ground.below(boss.Shown + V3(0, 1, 0)), boss.Radius * 2.6, 1.3, color, "Shadow")
		Client.Audio.at("BossSummon", boss.Shown)
	elseif shape == "Rain" then
		vfx.Shapes.pillar(boss.Shown, boss.Radius * 0.6, 60, 0.9, color, { Rise = 0.3 })
		Client.Audio.at("BossCall", boss.Shown)
	elseif shape == "Leap" or shape == "Circle" then
		if not boss.Config.Fixed then
			Client.Audio.at("BossSlam", boss.Shown)
		end
	end
end

local events: { [string]: (any, ...any) -> () } = {}

function events.Move(boss, moveId: string, started: number, pace: number)
	local body = boss.Body
	local move = boss.Config.Moves[moveId]
	if not move then
		return
	end
	local elapsed = math.clamp(now() - started, 0, 0.5)
	local first = move.Events[1]
	local clip = Clips.get(move.Clip)
	boss.Move = moveId
	boss.Started = started
	if body and clip then
		local speed = if first and clip.Impact and clip.Impact > 0 then clip.Impact / (first.At / pace) else pace
		body:Play(move.Clip, { Speed = speed, At = elapsed * speed })
		if clip.Trail then
			local from, to = clip.Trail[1] / speed - elapsed, clip.Trail[2] / speed - elapsed
			Client.Vfx.Shapes.after(math.max(from, 0), function()
				if boss.Body == body and boss.Move == moveId then
					body:Slash(to - from, boss.Config.Color)
				end
			end)
		end
	end
	for index, event in move.Events do
		Client.Vfx.Shapes.after(math.max(event.At / pace - elapsed - 0.02, 0), function()
			if boss.Body and boss.Alive and boss.Move == moveId and boss.Started == started then
				blow(boss, event, index)
			end
		end)
	end
	Client.Audio.at("BossWindup", boss.Shown + V3(0, boss.Height * 0.6, 0))
end

function events.Leap(boss, from: Vector3, to: Vector3, started: number, time: number)
	boss.Path = { From = from, To = to, Start = started, Time = math.max(time, 0.05), Height = math.clamp((to - from).Magnitude * 0.3, 8, 26) }
	Client.Vfx.Shapes.after(math.max(started - now(), 0), function()
		if boss.Body then
			Client.Vfx.dust(boss.Shown, 2)
			Client.Audio.at("BossLeap", boss.Shown)
		end
	end)
end

function events.Dash(boss, from: Vector3, to: Vector3, started: number, time: number)
	boss.Path = { From = from, To = to, Start = started, Time = math.max(time, 0.05), Height = 0 }
	local way = MathUtil.flatUnit(to - from, V3(0, 0, -1))
	local length = (to - from).Magnitude
	local color = boss.Config.Color
	Client.Audio.at("BossDash", boss.Shown)
	Client.Camera.shake(0.35, boss.Shown)
	local stretches = math.clamp(math.floor(length / 9), 2, 9)
	for index = 1, stretches do
		Client.Vfx.Shapes.after(time * index / stretches, function()
			local spot = from + way * length * index / stretches
			Client.Vfx.Shapes.ring(CFrame.lookAlong(spot + V3(0, boss.Height * 0.35, 0), Vector3.yAxis, way), 1, boss.Radius * 1.9, 0.35, color, { Width = 0.8, Opacity = 0.7 })
			Client.Vfx.Pool.burst(CF(spot + V3(0, 0.5, 0)), "Puff", 6, { Speed = NumberRange.new(10, 26) })
		end)
	end
end

function events.Reach(boss, side: string, spot: Vector3, _land: number)
	if boss.Body then
		local targets = boss.Body.Rig.Targets
		if side == "Right" or side == "Both" then
			targets.HandR = spot + V3(0, 1.5, 0)
		end
		if side == "Left" or side == "Both" then
			targets.HandL = spot + V3(0, 1.5, 0)
		end
	end
end

function events.Beam(boss, yaw: number, turn: number, land: number, seconds: number)
	-- The ground markings show where it goes; this is the light itself leaving the boss
	local vfx = Client.Vfx
	local core = vfx.Pool.part("Cylinder", vfx.Shapes.bright(boss.Config.Color, 0.7), V3(1, 1, 1), CF(0, 9000, 0), 0.05)
	local wait = math.max(land - now(), 0)
	if not core then
		return
	end
	vfx.Shapes.animate(wait + seconds, function(alpha)
		local time = alpha * (wait + seconds)
		local heart = chest(boss)
		if time < wait then
			vfx.Pool.burst(heart, "Implode", 1, { Color = ColorSequence.new(boss.Config.Color), Size = NumberSequence.new(boss.Height * 0.3, 0) })
			return
		end
		local progress = (time - wait) / seconds
		local way = yaw + math.rad(turn) * progress
		local floor = boss.Shown + V3(-math.sin(way), 0, -math.cos(way)) * (boss.Radius + 14)
		local offset = floor - heart
		local thickness = (1.5 + math.sin(time * 40) * 0.25) * math.clamp((1 - progress) * 6, 0, 1)
		core.Size = V3(offset.Magnitude, thickness, thickness)
		core.CFrame = CFrame.lookAlong(heart + offset / 2, offset) * CFrame.Angles(0, math.pi / 2, 0)
	end, function()
		vfx.Pool.release(core)
	end)
end

function events.Stagger(boss, seconds: number)
	local body = boss.Body
	boss.Move = nil
	boss.Path = nil
	if body then
		local clip = Clips.get(body.Rig.Info.Stagger)
		body:Play(body.Rig.Info.Stagger, { Speed = if clip then clip.Duration / seconds else 1 })
		body:Flash(Color3.fromRGB(255, 236, 190), 0.4)
		local heart = chest(boss)
		Client.Vfx.Shapes.ring(heart, 2, boss.Height * 1.1, 0.5, Color3.fromRGB(255, 226, 160), { Width = 1.2 })
		Client.Vfx.Shapes.shards(heart, nil, 20, Color3.fromRGB(255, 226, 160), { Speed = 46, Size = 0.9, Cone = 180 })
		Client.Vfx.Shapes.flash(heart, Color3.fromRGB(255, 226, 160), boss.Height, 6, 0.4)
	end
	Client.Audio.at("BossStagger", boss.Shown)
	Client.Camera.shake(0.6, boss.Shown)
	Client.Enemies.slowTime(0.25, 0.35)
	Bosses.Staggered:Fire(boss, seconds)
end

function events.Phase(boss, index: number, name: string, line: string?)
	boss.Phase = index
	boss.Move = nil
	boss.Path = nil
	local color = boss.Config.Color
	local vfx = Client.Vfx
	local heart = chest(boss)
	vfx.Shapes.ring(heart, 2, boss.Height * 2.4, 0.9, color, { Width = 2 })
	vfx.Shapes.dome(heart, 2, boss.Height * 1.2, 0.8, color, { Transparency = 0.45 })
	vfx.Shapes.gather(function()
		return chest(boss)
	end, boss.Height * 1.4, 1.2, color, 26)
	if boss.Aura then
		boss.Aura.Rate = (AURAS[boss.Config.Style] or AURAS.Void).Rate * (1 + index * 0.9)
	end
	if boss.Light then
		boss.Light.Brightness = 1.6 + index
	end
	Client.Audio.at("BossPhase", boss.Shown)
	Client.Camera.shake(0.9, boss.Shown)
	if Bosses.Current == boss then
		vfx.Screen.flash(color, 0.45, 0.6)
		Client.Sky.grade("Phase", { Contrast = 0.1, Saturation = 0.12, Tint = WHITE:Lerp(color, 0.16) }, 1)
		Bosses.PhaseChanged:Fire(boss, index, name, line)
	end
end

function events.Intro(boss, _rootName, remaining: number, length: number)
	enter(boss)
	Client.Cinematics.bossIntro(boss, remaining, length)
end
function events.Join(boss)
	enter(boss)
end
function events.IntroEnd()
	Client.Cinematics.endIntro()
end
function events.Start(boss)
	if Bosses.Current == boss then
		Client.Cinematics.endIntro()
		Client.Audio.at("BossRoar", boss.Shown + V3(0, boss.Height * 0.7, 0))
	end
end

function events.Defeat(boss, _position: Vector3)
	boss.Alive = false
	boss.DeadSince = os.clock()
	boss.Move = nil
	boss.Path = nil
	Client.Targets.remove(boss.Id)
	Client.Sky.grade("Phase", nil, 2)
	local body = boss.Body
	if body then
		local clip = body:Play(body.Rig.Info.Death, { Hold = true })
		boss.FallTime = if clip then math.min(clip.Duration, 5) else 3
	end
	Client.Audio.at("BossDeath", boss.Shown)
	if Bosses.Current == boss then
		Client.Cinematics.bossFalls(boss)
	end
	Bosses.Defeated:Fire(boss)
end

function events.Reset(boss)
	Client.Sky.grade("Phase", nil, 1)
	if Bosses.Current == boss then
		Bosses.Current = nil
		Bosses.Changed:Fire(nil)
	end
end

-- The player's own blade meeting a giant: no knock-back, but the body answers.
function Bosses.struck(target: any, direction: Vector3, stop: number, heavy: boolean)
	local boss = target.Owner or Bosses.All[target.Id]
	local body = boss and boss.Body
	if not body then
		return
	end
	body.Actor:Freeze(stop * 0.6, 0.05)
	body.Actor:Impulse(CFrame.Angles(0, body.Yaw, 0):VectorToObjectSpace(direction), if heavy then 5 else 2.4)
	if heavy then
		body:Flash(WHITE, 0.1)
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local function locate(boss: any, dt: number)
	local path = boss.Path
	if path then
		local alpha = (now() - path.Start) / path.Time
		if alpha >= 1 then
			boss.Path = nil
			boss.Shown = path.To
			if path.Height > 0 then
				Client.Vfx.dust(path.To, 2.4)
			end
		elseif alpha >= 0 then
			boss.Shown = path.From:Lerp(path.To, alpha) + V3(0, 4 * path.Height * alpha * (1 - alpha), 0)
		end
	elseif boss.Alive then
		local gap = boss.Root.Position - boss.Shown
		if gap.Magnitude > 40 then
			boss.Shown = boss.Root.Position
		else
			boss.Shown += gap * (1 - math.exp(-9 * dt))
		end
	end
	boss.Yaw = MathUtil.lerpAngle(boss.Yaw, MathUtil.yawOf(boss.Root.CFrame.LookVector), 1 - math.exp(-9 * dt))
end

local function dissolve(boss: any, dt: number)
	local gone = os.clock() - boss.DeadSince - (boss.FallTime or 3)
	if gone <= 0 then
		-- Light leaks out of it while it falls
		boss.Leak = (boss.Leak or 0) - dt
		if boss.Leak <= 0 then
			boss.Leak = 0.28
			local heart = chest(boss)
			Client.Vfx.Pool.burst(heart, "Streaks", 9, { Color = ColorSequence.new(WHITE, boss.Config.Color), SpreadAngle = Vector2.new(180, 180) })
		end
		return
	end
	local body = boss.Body
	body:Fade(math.clamp(1 - gone / 1.3, 0, 1))
	if gone < 1.3 then
		for _ = 1, 2 do
			local offset = V3(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5) * boss.Height * 0.8
			Client.Vfx.Pool.burst(CF(boss.Shown + offset), "Arcane", 1, { Color = ColorSequence.new(boss.Config.Color), Speed = NumberRange.new(6, 16), SpreadAngle = Vector2.new(20, 20) })
		end
	elseif not boss.Gone then
		boss.Gone = true
		Client.Vfx.Shapes.pillar(boss.Shown, 3, 90, 1.6, boss.Config.Color)
		disembody(boss)
	end
end

function Bosses.Update(dt: number)
	local camera = Client.Camera.CFrame.Position
	local range = math.max(Client.Settings.Quality.RigDistance * 1.8, 260)
	local me = Client.Movement.Root
	local scale = Client.Enemies.timeScale()
	for _, boss in Bosses.All do
		boss.Position = boss.Root.Position
		local distance = (boss.Root.Position - camera).Magnitude
		if not boss.Body then
			if distance < range and not boss.DeadSince then
				embody(boss)
			else
				boss.Shown = boss.Root.Position
				continue
			end
		elseif distance > range * 1.25 then
			disembody(boss)
			continue
		end
		local step = dt * scale
		locate(boss, step)
		local body = boss.Body
		local feet = boss.Shown
		if boss.Hover > 0 and not boss.DeadSince then
			feet += V3(0, boss.Hover + math.sin(os.clock() * 1.7) * 0.35, 0)
		end
		if me and boss.Alive then
			local to = me.Position - feet
			local look = math.clamp(MathUtil.angleDelta(boss.Yaw, MathUtil.yawOf(to)), -0.9, 0.9)
			body.Actor.LookYaw = MathUtil.approach(body.Actor.LookYaw, look * 0.7, 4, step)
		end
		local before = body.Actor.State.Phase
		body:Step(step, feet, boss.Yaw)
		boss.Heart.WorldPosition = chest(boss)
		-- Heavy footsteps
		if body.Actor.State.Speed > 3 and boss.Hover == 0 and not boss.Path then
			local phase = body.Actor.State.Phase
			if math.floor(phase * 2) ~= math.floor(before * 2) then
				Client.Audio.at("GiantStep", boss.Shown)
				Client.Camera.shake(0.1, boss.Shown)
				Client.Vfx.dust(boss.Shown, 0.8)
			end
		end
		if boss.DeadSince then
			dissolve(boss, dt)
		end
	end
end

function Bosses.Init()
	local folder = Workspace:WaitForChild("Bosses")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(remove)
	for _, child in folder:GetChildren() do
		add(child)
	end
	Net.on("BossEvent", function(bossId: string, kind: string, ...: any)
		local boss = Bosses.ById[bossId]
		if not boss and (kind == "Intro" or kind == "Join") then
			-- The message may overtake the body
			local root = folder:WaitForChild((...), 4)
			if root then
				add(root)
				boss = Bosses.ById[bossId]
			end
		end
		local handler = events[kind]
		if boss and handler then
			handler(boss, ...)
		end
	end)
	Client.State.onAttribute("BossFight", function(id)
		if not id and Bosses.Current and not Bosses.Current.DeadSince then
			Client.Sky.grade("Phase", nil, 1)
			Bosses.Current = nil
			Bosses.Changed:Fire(nil)
		end
	end)
	-- Coming back into a running fight after streaming in
	if player:GetAttribute("BossFight") then
		enter(Bosses.ById[player:GetAttribute("BossFight")])
	end
end

return Bosses
