--!nonstrict
--[[
	Enemies
	Gives a body to every enemy the server moves around. The server only knows a point with
	a health value; here that point becomes a knight, a wolf or a shade that walks, winds up,
	flinches and falls apart.

	Bodies exist only near the camera and are built a few at a time.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Clips = require(ReplicatedStorage.Shared.Rig.Clips)
local Creature = require(script.Parent.Creature)
local EnemyConfig = require(ReplicatedStorage.Configurations.EnemyConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Plates = require(script.Parent.Plates)

local Enemies = {}

local V3 = Vector3.new
local CF = CFrame.new
local DANGER = Color3.fromRGB(255, 60, 96)
local VIOLET = Color3.fromRGB(190, 90, 255)

Enemies.All = {} :: { [string]: any }

local slowFactor, slowUntil = 1, 0
local buildBudget = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

--------------------------------------------------------------------------------
-- BODIES
--------------------------------------------------------------------------------
local FAMILY_GLOW: { [string]: Color3 } = {
	Hollow = Color3.fromRGB(255, 110, 120),
	Beast = Color3.fromRGB(190, 80, 255),
	Void = Color3.fromRGB(190, 80, 255),
	Wild = Color3.fromRGB(120, 255, 170),
	Construct = Color3.fromRGB(96, 226, 255),
}

local function embody(enemy: any)
	local config = enemy.Config
	local options = { Scale = config.Scale, Palette = EnemyConfig.Palettes[config.Palette or "Default"], Seed = 7 }
	local creature = Creature.new(config.Id, config.Rig, options, config.Idle, Client.Vfx.Pool.Folder)
	enemy.Body = creature
	creature.Actor.State.Time = math.random() * 10
	creature:Fade(0)
	enemy.Appear = 0
	if enemy.Umbra then
		creature:Attach(Client.Vfx.Pool.stream(creature.Rig.Root, "Void", 8, { Size = NumberSequence.new(1.6 * (config.Scale or 1), 0) }))
	end
end

local function disembody(enemy: any)
	if enemy.Body then
		enemy.Body:Release()
		enemy.Body = nil
		enemy.Flames = nil
		enemy.Stars = nil
	end
	if enemy.Plate then
		Plates.release(enemy.Plate)
		enemy.Plate = nil
	end
end

local function add(root: Instance)
	if not root:IsA("BasePart") then
		return
	end
	local id = root:GetAttribute("Enemy")
	if not id then
		root:GetAttributeChangedSignal("Enemy"):Once(function()
			add(root)
		end)
		return
	end
	if Enemies.All[root.Name] then
		return
	end
	local config = EnemyConfig.get(id)
	if not config then
		return
	end
	local enemy: any = {
		Id = root.Name,
		Kind = "Enemy",
		Root = root,
		Config = config,
		Level = root:GetAttribute("Level") or 1,
		Umbra = root:GetAttribute("Umbra") == true,
		Position = root.Position,
		Shown = root.Position,
		Yaw = MathUtil.yawOf(root.CFrame.LookVector),
		Radius = config.Radius,
		Height = config.Height,
		Hover = config.Hover or 0,
		Alive = not root:GetAttribute("Dead"),
		Body = nil,
		Skip = 0,
		Path = nil,
		DeadSince = nil,
	}
	Enemies.All[root.Name] = enemy
	if enemy.Alive then
		Client.Targets.add(enemy)
	end
	enemy.Links = {
		root:GetAttributeChangedSignal("Dead"):Connect(function()
			if root:GetAttribute("Dead") and enemy.Alive then
				Enemies.fall(enemy, nil)
			end
		end),
		root:GetAttributeChangedSignal("Health"):Connect(function()
			if enemy.Plate then
				Plates.health(enemy.Plate, (root:GetAttribute("Health") :: any) or 0, (root:GetAttribute("MaxHealth") :: any) or 1)
			end
		end),
	}
end

local function remove(root: Instance)
	local enemy = Enemies.All[root.Name]
	if enemy and enemy.Root == root then
		Enemies.All[root.Name] = nil
		enemy.Alive = false
		Client.Targets.remove(enemy.Id)
		for _, link in enemy.Links do
			link:Disconnect()
		end
		disembody(enemy)
	end
end

--------------------------------------------------------------------------------
-- WHAT THE SERVER SAYS
--------------------------------------------------------------------------------
-- Speeds a clip up or down so that its blow falls exactly `windup` seconds in.
local function timed(clip: any, windup: number): number
	return if clip and clip.Impact and clip.Impact > 0 then math.clamp(clip.Impact / math.max(windup, 0.05), 0.35, 3) else 1
end

local events: { [string]: (any, ...any) -> () } = {}

function events.Alert(enemy)
	local body = enemy.Body
	if body then
		local head = body:Point("Head", V3(0, 1.6, 0))
		Client.Vfx.Pool.burst(head, "Star", 1, { Color = ColorSequence.new(DANGER), Size = NumberSequence.new(4, 0) })
		Client.Audio.at("Alert" .. enemy.Config.Family, enemy.Shown)
	end
	Enemies.plate(enemy)
end

function events.Attack(enemy, attackId: string, started: number, yaw: number)
	local body = enemy.Body
	local attack
	for _, item in enemy.Config.Attacks do
		if item.Id == attackId then
			attack = item
		end
	end
	if not body or not attack then
		return
	end
	local elapsed = math.clamp(now() - started, 0, 0.3)
	local clip = Clips.get(attack.Clip)
	local speed = timed(clip, attack.Windup)
	body:Play(attack.Clip, { Speed = speed, At = elapsed * speed })
	enemy.Yaw = yaw
	enemy.Busy = os.clock() + attack.Windup + attack.Recover * 0.6
	local color = FAMILY_GLOW[enemy.Config.Family] or DANGER
	-- A glint on the weapon is the cue to dodge: always the same lead time
	local cue = math.max(attack.Windup - elapsed - 0.34, 0)
	Client.Vfx.Shapes.after(cue, function()
		if enemy.Body == body and enemy.Alive and body.Actor.Action:IsPlaying(attack.Clip) then
			local trail = body.Rig.Trails[1]
			local spot = if trail then body:Point(trail.Bone, trail.Tip) else body:Point("Head", V3(0, 0.6, -0.6))
			Client.Vfx.Pool.burst(spot, "Star", 1, { Color = ColorSequence.new(DANGER), Size = NumberSequence.new(5.5, 0), Lifetime = NumberRange.new(0.26) })
			if attack.Shape == "Arc" or attack.Shape == "Line" or attack.Shape == "Circle" then
				body:Slash(0.55, color)
			end
			Client.Audio.at("EnemyWindup", enemy.Shown, { Volume = 0.5 })
		end
	end)
	Client.Vfx.Shapes.after(math.max(attack.Windup - elapsed, 0), function()
		if enemy.Body == body and enemy.Alive then
			Client.Audio.at(if attack.Shape == "Projectile" then "EnemyShot" elseif (enemy.Config.Scale or 1) > 1.2 then "EnemyHeavy" else "EnemySwing", enemy.Shown)
			if attack.Shape == "Circle" and not attack.Telegraph then
				Client.Vfx.slam(enemy.Shown, attack.Radius, 0.4, color)
			end
		end
	end)
end

local function travel(enemy: any, from: Vector3, to: Vector3, started: number, time: number, height: number)
	enemy.Path = { From = from, To = to, Start = started, Time = math.max(time, 0.05), Height = height }
end
function events.Leap(enemy, from: Vector3, to: Vector3, started: number, time: number)
	travel(enemy, from, to, started, time, math.clamp((to - from).Magnitude * 0.22, 3, 12))
end
function events.Dash(enemy, from: Vector3, to: Vector3, started: number, time: number)
	travel(enemy, from, to, started, time, 0)
	if enemy.Body then
		enemy.Body:Slash(time + 0.2, FAMILY_GLOW[enemy.Config.Family] or DANGER)
	end
end

function events.Blink(enemy, from: Vector3, to: Vector3)
	local middle = V3(0, enemy.Height * 0.5, 0)
	Client.Vfx.Pool.burst(from + middle, "Shade", 12)
	Client.Vfx.Pool.burst(to + middle, "Shade", 12)
	Client.Vfx.Pool.burst(to + middle, "Implode", 1)
	Client.Audio.at("EnemyBlink", to)
	enemy.Path = nil
	enemy.Shown = to
	enemy.Position = to
	enemy.Appear = 0
	if enemy.Body then
		enemy.Body.Last = nil
		enemy.Body:Fade(0)
	end
end

function events.Stagger(enemy, seconds: number)
	local body = enemy.Body
	enemy.Dazed = os.clock() + seconds
	enemy.Path = nil
	if body then
		local clip = Clips.get(body.Rig.Info.Stagger)
		body:Play(body.Rig.Info.Stagger, { Speed = if clip then math.clamp(clip.Duration / seconds, 0.4, 1.6) else 1 })
		body:Flash(Color3.fromRGB(255, 240, 200), 0.22)
		local heart = body:Heart()
		Client.Vfx.Shapes.ring(heart, 1, 7 * (enemy.Config.Scale or 1), 0.3, Color3.fromRGB(255, 226, 160), { Width = 0.5 })
		Client.Vfx.Pool.burst(heart, "Sparks", 14)
		Client.Audio.at("Stagger", enemy.Shown)
	end
end

function events.Flinch(enemy)
	local body = enemy.Body
	if body and not body.Actor.Action:IsPlaying() then
		body:Play(body.Rig.Info.Hit)
	end
end

function events.Death(enemy, direction: Vector3?)
	Enemies.fall(enemy, direction)
end

function Enemies.fall(enemy: any, direction: Vector3?)
	if enemy.DeadSince then
		return
	end
	enemy.Alive = false
	enemy.DeadSince = os.clock()
	enemy.Path = nil
	Client.Targets.remove(enemy.Id)
	if enemy.Plate then
		Plates.release(enemy.Plate)
		enemy.Plate = nil
	end
	local body = enemy.Body
	if body then
		local clip = body:Play(body.Rig.Info.Death, { Hold = true })
		enemy.FallTime = if clip then clip.Duration else 1
		if direction and direction.Magnitude > 0.1 then
			-- Thrown a little way by the last blow
			local away = V3(direction.X, 0, direction.Z)
			enemy.Push = if away.Magnitude > 0.1 then away.Unit * 9 else nil
		end
		local color = FAMILY_GLOW[enemy.Config.Family] or DANGER
		Client.Vfx.Pool.burst(body:Heart(), "Streaks", 14, { Color = ColorSequence.new(Color3.new(1, 1, 1), color) })
		Client.Audio.at("Death" .. enemy.Config.Family, enemy.Shown)
	end
end

--------------------------------------------------------------------------------
-- FEEDBACK FROM THE PLAYER'S OWN BLOWS
--------------------------------------------------------------------------------
-- Called the moment a swing connects on this screen, before the server has answered.
function Enemies.struck(target: any, direction: Vector3, stop: number, heavy: boolean)
	local enemy = Enemies.All[target.Id]
	local body = enemy and enemy.Body
	if not body then
		if target.Kind ~= "Enemy" then
			Client.Bosses.struck(target, direction, stop, heavy)
		end
		return
	end
	local push = CFrame.Angles(0, body.Yaw, 0):VectorToObjectSpace(direction)
	body.Actor:Freeze(stop, if heavy then 0.2 else 0.11)
	body.Actor:Impulse(push, if heavy then 15 else 9)
	body:Flash(Color3.new(1, 1, 1), 0.12)
end

function Enemies.damaged(target: any, amount: number, _killed: boolean)
	local enemy = Enemies.All[target.Id]
	if enemy and amount > 0 then
		Enemies.plate(enemy)
		if enemy.Plate then
			enemy.Plate.Until = os.clock() + 7
		end
	end
end

-- Everything hostile moves slower for a moment (perfect dodge).
function Enemies.slowTime(factor: number, seconds: number)
	slowFactor = factor
	slowUntil = os.clock() + seconds
end

function Enemies.timeScale(): number
	return if os.clock() < slowUntil then slowFactor else 1
end

function Enemies.plate(enemy: any)
	if not enemy.Plate and enemy.Alive and enemy.Body then
		enemy.Plate = Plates.take({
			Name = enemy.Config.Name,
			Level = enemy.Level,
			Elite = enemy.Config.Elite == true,
			Umbra = enemy.Umbra,
			Root = enemy.Body.Rig.Root,
			Height = enemy.Height + enemy.Hover + 1.1,
		})
		if enemy.Plate then
			enemy.Plate.Until = os.clock() + 7
			Plates.health(enemy.Plate, enemy.Root:GetAttribute("Health") or 1, enemy.Root:GetAttribute("MaxHealth") or 1, true)
		end
	end
end

--------------------------------------------------------------------------------
-- STATUS
--------------------------------------------------------------------------------
local function updateStatus(enemy: any)
	local root, body = enemy.Root, enemy.Body
	local burning = root:GetAttribute("Burn") ~= nil
	if burning and not enemy.Flames then
		enemy.Flames = Client.Vfx.Pool.stream(body.Rig.Root, "Blaze", 14, { Speed = NumberRange.new(3, 8), Size = NumberSequence.new(1.8 * (enemy.Config.Scale or 1), 0) })
		body:Attach(enemy.Flames)
	elseif not burning and enemy.Flames then
		enemy.Flames.Enabled = false
		enemy.Flames = nil
	end
	local dazed = root:GetAttribute("Stun")
	if dazed and not enemy.Stars then
		local cold = dazed == "Freeze"
		enemy.Stars = Client.Vfx.Pool.stream(body.Rig.Root, if cold then "Arcane" else "Sparks", 18, {
			Color = ColorSequence.new(if cold then Color3.fromRGB(190, 224, 255) else Color3.fromRGB(150, 216, 255)),
			Speed = NumberRange.new(2, 7),
			SpreadAngle = Vector2.new(180, 180),
		})
		body:Attach(enemy.Stars)
	elseif not dazed and enemy.Stars then
		enemy.Stars.Enabled = false
		enemy.Stars = nil
	end
	return if dazed then 0 elseif root:GetAttribute("Slow") then 0.55 else 1
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local function locate(enemy: any, dt: number): (Vector3, number)
	local root = enemy.Root
	local path = enemy.Path
	if path then
		local alpha = (now() - path.Start) / path.Time
		if alpha >= 1 then
			enemy.Path = nil
			enemy.Shown = path.To
		else
			alpha = math.max(alpha, 0)
			enemy.Shown = path.From:Lerp(path.To, alpha) + V3(0, 4 * path.Height * alpha * (1 - alpha), 0)
		end
	elseif enemy.DeadSince then
		if enemy.Push then
			enemy.Shown += enemy.Push * dt
			enemy.Push *= math.exp(-5 * dt)
		end
	else
		-- The server's steps arrive a few times a second; glide between them
		local target = root.Position
		local gap = target - enemy.Shown
		if gap.Magnitude > 26 then
			enemy.Shown = target
		else
			enemy.Shown += gap * (1 - math.exp(-11 * dt))
		end
	end
	enemy.Yaw = MathUtil.lerpAngle(enemy.Yaw, MathUtil.yawOf(root.CFrame.LookVector), 1 - math.exp(-13 * dt))
	return enemy.Shown, enemy.Yaw
end

function Enemies.Update(dt: number)
	local camera = Client.Camera.CFrame.Position
	local quality = Client.Settings.Quality
	local range = quality.RigDistance
	local me = Client.Movement.Root
	local scale = Enemies.timeScale()
	buildBudget = 2
	for _, enemy in Enemies.All do
		local root = enemy.Root
		enemy.Position = root.Position
		local distance = (root.Position - camera).Magnitude
		if not enemy.Body then
			enemy.Shown = root.Position
			if distance < range and buildBudget > 0 and not enemy.DeadSince then
				buildBudget -= 1
				embody(enemy)
			else
				continue
			end
		elseif distance > range * 1.2 and not enemy.DeadSince then
			disembody(enemy)
			continue
		end

		-- Distant bodies are animated less often
		enemy.Skip += dt
		if distance > range * 0.5 and enemy.Skip < (if distance > range * 0.8 then 1 / 15 else 1 / 30) then
			continue
		end
		local step = math.min(enemy.Skip, 0.12)
		enemy.Skip = 0
		local body = enemy.Body
		local pace = updateStatus(enemy) * scale
		local feet, yaw = locate(enemy, step)
		if enemy.Hover > 0 then
			feet += V3(0, enemy.Hover + math.sin(os.clock() * 2 + enemy.Radius) * 0.18, 0)
		end

		-- Watch whoever is being hunted
		if me and enemy.Alive and distance < 60 then
			local to = me.Position - feet
			local look = math.clamp(MathUtil.angleDelta(yaw, MathUtil.yawOf(to)), -1, 1)
			body.Actor.LookYaw = MathUtil.approach(body.Actor.LookYaw, if math.abs(look) < 1 then look * 0.7 else 0, 6, step)
		end

		if enemy.DeadSince then
			local gone = os.clock() - enemy.DeadSince - (enemy.FallTime or 1)
			if gone > 0 then
				-- Dissolves from solid into drifting light
				body:Fade(math.clamp(1 - gone / 0.9, 0, 1))
				if gone < 0.9 and math.random() < 0.5 then
					Client.Vfx.Pool.burst(CF(body:Heart() + V3(math.random() * 3 - 1.5, math.random() * 2 - 1, math.random() * 3 - 1.5)), "Shade", 1, {
						Color = ColorSequence.new(FAMILY_GLOW[enemy.Config.Family] or VIOLET),
						Speed = NumberRange.new(3, 9),
						SpreadAngle = Vector2.new(30, 30),
					})
				end
				if gone > 1 then
					disembody(enemy)
					enemy.DeadSince = math.huge
					enemy.Skip = -1e9
					continue
				end
			end
		elseif enemy.Appear < 1 then
			enemy.Appear = math.min(enemy.Appear + step * 3, 1)
			body:Fade(enemy.Appear)
		end
		body:Step(step * pace, feet, yaw)

		if enemy.Plate then
			if os.clock() > enemy.Plate.Until and Client.Targets.Lock ~= enemy then
				Plates.release(enemy.Plate)
				enemy.Plate = nil
			else
				Plates.update(enemy.Plate, dt, Client.Targets.Lock == enemy)
			end
		elseif Client.Targets.Lock == enemy then
			Enemies.plate(enemy)
		end
	end
end

function Enemies.Init()
	local folder = Workspace:WaitForChild("Enemies")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(remove)
	for _, child in folder:GetChildren() do
		add(child)
	end
	Net.on("EnemyAction", function(id: string, action: string, ...: any)
		local enemy = Enemies.All[id]
		local handler = events[action]
		if enemy and handler and (enemy.Alive or action == "Death") then
			handler(enemy, ...)
		end
	end)
end

return Enemies
