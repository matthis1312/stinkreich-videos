--!nonstrict
--[[
	Combat
	The player's side of a fight. Inputs become swings at once: the animation, the lunge and
	the impact all happen locally, while the server is told when a swing starts and whom it
	touched, and decides what that did.

	Input is buffered for a moment, so pressing slightly early never loses a hit.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Clips = require(ReplicatedStorage.Shared.Rig.Clips)
local CombatConfig = require(ReplicatedStorage.Configurations.CombatConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Combat = {}

local player = Players.LocalPlayer
local PLUNGE_SPEED = 125

Combat.Blocking = false
Combat.Hit = Signal.new() -- (count, step) a swing connected
Combat.Hurt = Signal.new() -- (info) something hit the player
Combat.Died = Signal.new() -- (info)
Combat.Revived = Signal.new() -- () the same body may stand up again, or a new one
Combat.Buffs = {} :: { [string]: number } -- name -> time it ends
Combat.BuffChanged = Signal.new()

type Swing = {
	Kind: string,
	Index: number,
	Step: any,
	Speed: number,
	Yaw: number,
	Start: number,
	Strike: number,
	Chain: number,
	Finish: number,
	Struck: boolean,
}

local swing: Swing? = nil
local lastLight, comboUntil = 0, 0
local buffered: { Kind: string, Until: number }? = nil
local busyUntil = 0 -- casting
local plunging: any = nil
local wantsBlock = false
local flaskReady = 0

function Combat.weaponType(): string
	return Client.State.Stats.WeaponType or "Sword"
end

function Combat.isSwinging(): boolean
	return swing ~= nil or plunging ~= nil
end

function Combat.isBusy(): boolean
	return os.clock() < busyUntil
end

-- Casts and transformations hold everything else back for a while.
function Combat.occupy(seconds: number)
	busyUntil = os.clock() + seconds
	swing = nil
	buffered = nil
end

local function able(): boolean
	return Client.Movement.Root ~= nil
		and not player:GetAttribute("Dead")
		and not Client.Input.Locked
		and not Client.Movement.isStunned()
		and not Client.Movement.isFollowing()
		and not Combat.isBusy()
end
Combat.able = able

--------------------------------------------------------------------------------
-- PRESENTATION (shared by the local player and everyone else)
--------------------------------------------------------------------------------
-- Animation, whoosh and the arc of light a swing leaves behind.
function Combat.present(avatar: any, weaponType: string, kind: string, index: number, _yaw: number, speed: number)
	local step = CombatConfig.getStep(weaponType, kind, index)
	if not step then
		return
	end
	avatar:Swing(step.Clip, speed)
	Client.Vfx.swing(avatar, step, speed, kind)
	Client.Audio.swing(avatar, step, kind, speed)
end

--------------------------------------------------------------------------------
-- STRIKING
--------------------------------------------------------------------------------
local function impact(step: any, targets: { any }, heavy: boolean)
	local avatar = Client.Characters.Mine
	local stop = if heavy then CombatConfig.HitStop.Heavy else CombatConfig.HitStop.Light
	if avatar then
		avatar:Freeze(stop)
	end
	local root = Client.Movement.Root
	for index, target in targets do
		if index > 6 then
			break
		end
		local direction = MathUtil.flatUnit(target.Position - root.Position, Client.Movement.facing())
		Client.Enemies.struck(target, direction, stop, heavy)
		Client.Vfx.impact(Client.Targets.center(target), direction, step, heavy, avatar)
	end
	Client.Audio.impact(Combat.weaponType(), heavy, Client.Targets.center(targets[1]))
	Client.Camera.shake(step.Shake * 0.75)
	if heavy then
		Client.Camera.kick(-1.4, 0)
	end
	Combat.Hit:Fire(#targets, step)
end

local function idsOf(targets: { any }): { string }
	local ids = {}
	for index, target in targets do
		if index > CombatConfig.MaxTargetsPerHit then
			break
		end
		ids[index] = target.Id
	end
	return ids
end

-- Staff bolts fly on this screen; what they reach is claimed when they get there.
local function launch(step: any, yaw: number)
	local root = Client.Movement.Root
	local avatar = Client.Characters.Mine
	local config = CombatConfig.Projectiles[step.Projectile]
	local direction = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local target = Client.Targets.best(root.Position, direction, step.Range - 4, step.Arc / 2 + 12, true)
	local from = if avatar then avatar:Tip() else root.Position
	local aim = if target then Client.Targets.center(target) else root.Position + direction * (step.Range - 6)
	Client.Vfx.missile(step.Projectile, from, aim, config.Speed, target, function(position: Vector3, arrived: boolean)
		local hits = {}
		if target and arrived and target.Alive then
			hits = { target }
			if step.Projectile == "Orb" then
				-- The orb bursts and catches whoever stands close
				for _, other in Client.Targets.All do
					if other ~= target and other.Alive and (Client.Targets.center(other) - position).Magnitude < 7 + other.Radius then
						table.insert(hits, other)
					end
				end
			end
		end
		if #hits > 0 then
			Net.send("AttackHit", idsOf(hits), yaw)
			impact(step, hits, step.Projectile == "Orb")
		end
	end)
	Client.Audio.at("StaffShot", from)
end

local function strike(current: Swing)
	current.Struck = true
	local root = Client.Movement.Root
	if not root then
		return
	end
	local step = current.Step
	if step.Projectile then
		launch(step, current.Yaw)
		return
	end
	local direction = Vector3.new(-math.sin(current.Yaw), 0, -math.cos(current.Yaw))
	local targets = Client.Targets.inArc(root.Position, direction, step.Range, step.Arc)
	if #targets > 0 then
		Net.send("AttackHit", idsOf(targets), current.Yaw)
		local heavy = current.Kind == "Heavy" or current.Kind == "Plunge" or step.Stagger >= 24
		impact(step, targets, heavy)
		for hit = 2, step.Hits or 1 do
			task.delay((hit - 1) * CombatConfig.MultiHitInterval, function()
				for index, target in targets do
					if index <= 4 and target.Alive then
						Client.Vfx.impact(Client.Targets.center(target), direction, step, false, Client.Characters.Mine)
						Client.Enemies.struck(target, direction, 0.02, false)
					end
				end
				Client.Audio.impact(Combat.weaponType(), false, Client.Targets.center(targets[1]))
			end)
		end
	end
	if step.Swing == "Slam" then
		Client.Vfx.slam(root.Position - Vector3.new(0, 3, 0) + direction * (if current.Kind == "Plunge" then 0 else step.Range * 0.45), step.Range * 0.6, step.Shake)
		Client.Camera.shake(step.Shake * 0.5)
	end
end

--------------------------------------------------------------------------------
-- STARTING A SWING
--------------------------------------------------------------------------------
-- Where a swing should go: the locked target, a likely enemy, the stick, or straight ahead.
local function aimFor(step: any): (number, any)
	local movement, targets = Client.Movement, Client.Targets
	local root = movement.Root
	if targets.Lock then
		return MathUtil.yawOf(targets.Lock.Position - root.Position), targets.Lock
	end
	local steer = movement.steering()
	local direction = if steer.Magnitude > 0.2 then steer.Unit else movement.facing()
	if step.Projectile and steer.Magnitude <= 0.2 then
		direction = Client.Camera.forward()
	end
	if Client.Settings.get("AutoLock") then
		local range = if step.Projectile then step.Range - 6 else step.Range + step.Lunge + 4
		local target = targets.best(root.Position, direction, range, if step.Projectile then 50 else 100, step.Projectile ~= nil)
			or targets.best(root.Position, direction, step.Range * 0.7, 180)
		if target then
			return MathUtil.yawOf(target.Position - root.Position), target
		end
	end
	return MathUtil.yawOf(direction), nil
end

local function begin(kind: string, index: number): boolean
	local weaponType = Combat.weaponType()
	local step = CombatConfig.getStep(weaponType, kind, index)
	local avatar = Client.Characters.Mine
	local movement = Client.Movement
	if not step or not avatar then
		return false
	end
	local now = os.clock()
	local speed = Client.State.Stats.AttackSpeed or 1
	local yaw, target = aimFor(step)
	local strikeAt = step.Hit / speed
	swing = {
		Kind = kind,
		Index = index,
		Step = step,
		Speed = speed,
		Yaw = yaw,
		Start = now,
		Strike = now + strikeAt,
		Chain = now + step.Chain / speed,
		Finish = now + step.Duration / speed,
		Struck = false,
	}
	if kind == "Light" then
		lastLight, comboUntil = index, now + step.Duration / speed + CombatConfig.ComboResetTime
	else
		lastLight = 0
	end
	Combat.setBlock(false)
	Net.send("Attack", kind, index, yaw)
	movement.turnTo(yaw, step.Chain / speed)
	movement.root(step.Chain / speed)

	-- Step into the swing, but never through the target
	local lunge = step.Lunge
	if target then
		local gap = MathUtil.flatDistance(target.Position, movement.Root.Position) - target.Radius - 3
		lunge = math.clamp(gap, if kind == "Heavy" then 0 else -0.5, step.Lunge + 3)
	end
	local airborne = movement.Mode == "Air" or movement.Mode == "Glide"
	if airborne and kind ~= "Plunge" then
		movement.setMode("Air")
		movement.hover(step.Duration / speed * 0.85)
	end
	if math.abs(lunge) > 0.3 then
		movement.drive({ Direction = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)), Distance = lunge, Duration = math.max(strikeAt * 1.1, 0.1), Ease = 0.4 })
	else
		movement.stopDrive()
	end
	Combat.present(avatar, weaponType, kind, index, yaw, speed)
	return true
end

-- Falls like a stone and lands with the blow.
local function plunge()
	local avatar = Client.Characters.Mine
	Combat.setBlock(false)
	avatar:Ready(6)
	avatar:Play("PlungeFall", { Hold = true })
	Client.Movement.plunge(PLUNGE_SPEED)
	Client.Movement.turnTo(Client.Movement.Yaw, 3)
	plunging = { Since = os.clock() }
	swing = nil
end

local function nextKind(kind: string): (string, number)
	local movement = Client.Movement
	local airborne = movement.Mode == "Air" or movement.Mode == "Glide"
	if airborne then
		if kind == "Heavy" then
			return "Plunge", 1
		end
		return "Air", 1
	end
	if kind == "Light" then
		if movement.sinceDodge() < 0.32 and movement.sinceDodge() > -0.2 and not swing then
			return "Dash", 1
		end
		local lights = CombatConfig.Movesets[Combat.weaponType()].Light
		if lastLight > 0 and lastLight < #lights and os.clock() < comboUntil then
			return "Light", lastLight + 1
		end
		return "Light", 1
	end
	return "Heavy", 1
end

local function attempt(kind: string): boolean
	if not able() or plunging or Client.Movement.Mode == "Climb" or Client.Movement.Mode == "Swim" then
		return false
	end
	local now = os.clock()
	local current = swing
	if current and now < current.Chain then
		return false
	end
	if Client.Movement.sinceDodge() < -0.2 then
		return false -- still in the middle of a dodge
	end
	local actual, index = nextKind(kind)
	if actual == "Plunge" then
		if Client.Movement.height(4) < 3.5 then
			actual = "Air"
		else
			plunge()
			return true
		end
	end
	return begin(actual, index)
end

local function request(kind: string)
	if not attempt(kind) then
		buffered = { Kind = kind, Until = os.clock() + CombatConfig.InputBuffer }
	end
end

--------------------------------------------------------------------------------
-- BLOCKING
--------------------------------------------------------------------------------
function Combat.setBlock(active: boolean)
	if Combat.Blocking == active then
		return
	end
	local avatar = Client.Characters.Mine
	if active and (not able() or not avatar or Client.Movement.Mode ~= "Ground") then
		return
	end
	Combat.Blocking = active
	Net.send("Block", active)
	if not avatar then
		return
	end
	if active then
		avatar:Ready(6)
		avatar:Play("BlockIdle", { Hold = true })
		Client.Audio.play("Guard")
	elseif avatar.Action:IsPlaying("BlockIdle") or avatar.Upper:IsPlaying("BlockIdle") or avatar.Action:IsPlaying("BlockHit") then
		avatar:Stop(0.14)
	end
end

--------------------------------------------------------------------------------
-- BUFFS
--------------------------------------------------------------------------------
local BUFF_TINTS: { [string]: Color3 } = {
	Perfect = Color3.fromRGB(190, 225, 255),
	Ambush = Color3.fromRGB(170, 90, 255),
	Infernal = Color3.fromRGB(255, 120, 40),
	Phoenix = Color3.fromRGB(255, 190, 90),
	ThunderCrown = Color3.fromRGB(120, 210, 255),
}

function Combat.buffed(avatar: any, name: string, seconds: number)
	Combat.Buffs[name] = os.clock() + seconds
	if BUFF_TINTS[name] and not avatar.Form then
		avatar:Tint(BUFF_TINTS[name])
	end
	Combat.BuffChanged:Fire(name, seconds)
end

local function expireBuffs(now: number)
	for name, ends in Combat.Buffs do
		if now >= ends then
			Combat.Buffs[name] = nil
			Combat.BuffChanged:Fire(name, 0)
			local avatar = Client.Characters.Mine
			if avatar and not avatar.Form then
				local other = next(Combat.Buffs)
				avatar:Tint(other and BUFF_TINTS[other])
			end
		end
	end
end

--------------------------------------------------------------------------------
-- BEING HIT
--------------------------------------------------------------------------------
local function interrupt()
	swing, buffered = nil, nil
	Client.Movement.letGo()
	Client.Movement.stopDrive()
end

local reactions: { [string]: (any, any, Vector3) -> () } = {}

reactions.Hit = function(info, avatar, away)
	local heavy = (info.Stun or 0) > 0
	if heavy then
		interrupt()
		Combat.setBlock(false)
		avatar:Play(if (info.Push and info.Push.Magnitude > 26) or (info.Shake or 0) > 0.5 then "HitHeavy" else "HitLight")
		Client.Movement.stun(info.Stun)
	else
		avatar:Impulse(away, 11)
	end
	Client.Vfx.hurt(avatar, away)
	Client.Camera.shake(math.clamp(0.22 + (info.Shake or 0) * 0.5 + (if heavy then 0.15 else 0), 0, 0.9))
	Client.Audio.play(if heavy then "HurtHeavy" else "Hurt")
end
reactions.Blocked = function(info, avatar)
	avatar:Play("BlockHit")
	Client.Vfx.guard(avatar, info.From, false)
	Client.Camera.shake(0.22)
	Client.Audio.at("Block", avatar.Root.Position)
	task.delay(0.3, function()
		if Combat.Blocking and not avatar.Action:IsPlaying() then
			avatar:Play("BlockIdle", { Hold = true })
		end
	end)
end
reactions.Parried = function(info, avatar)
	avatar:Play("Parry")
	avatar:Freeze(0.07)
	Client.Vfx.guard(avatar, info.From, true)
	Client.Camera.shake(0.3)
	Client.Camera.punch(-3)
	Client.Audio.at("Parry", avatar.Root.Position)
	task.delay(0.4, function()
		if Combat.Blocking and not avatar.Action:IsPlaying() then
			avatar:Play("BlockIdle", { Hold = true })
		end
	end)
end
reactions.GuardBreak = function(info, avatar)
	interrupt()
	Combat.Blocking = false
	wantsBlock = false
	avatar:Play("GuardBreak")
	Client.Movement.stun(info.Stun or CombatConfig.Block.GuardBreakStun)
	Client.Vfx.guardBreak(avatar)
	Client.Camera.shake(0.55)
	Client.Audio.at("GuardBreak", avatar.Root.Position)
end
reactions.Perfect = function(_, avatar)
	Client.Vfx.perfect(avatar, true)
	Client.Camera.punch(5)
	Client.Audio.play("PerfectDodge")
end
reactions.Heal = function(info, avatar)
	Client.Vfx.heal(avatar, info.Amount)
end

local function hurt(info: any)
	local avatar = Client.Characters.Mine
	if not avatar then
		return
	end
	local root = avatar.Root
	local away = if info.From then MathUtil.flatUnit(root.Position - info.From, Client.Movement.facing() * -1) else -Client.Movement.facing()
	local reaction = reactions[info.Kind]
	if reaction then
		reaction(info, avatar, away)
	end
	if info.Push then
		Client.Movement.shove(info.Push)
	end
	if info.Kind ~= "Heal" then
		avatar:Ready(6)
	end
	Combat.Hurt:Fire(info)
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
function Combat.Update(_dt: number)
	local now = os.clock()
	expireBuffs(now)
	local current = swing
	if current then
		if not current.Struck and now >= current.Strike then
			strike(current)
		end
		if now >= current.Finish and current.Struck then
			swing = nil
		elseif now >= current.Chain and Client.Movement.steering().Magnitude > 0.3 and current.Struck then
			-- Walking out of the recovery
			swing = nil
			local avatar = Client.Characters.Mine
			if avatar then
				avatar:Stop(0.16)
			end
		end
	end
	if plunging then
		if Client.Movement.isGrounded() or Client.Movement.Mode == "Swim" then
			plunging = nil
			if Client.Movement.isGrounded() and able() then
				begin("Plunge", 1)
			end
		elseif now - plunging.Since > 4 or player:GetAttribute("Dead") then
			plunging = nil
		end
	end
	local waiting = buffered
	if waiting then
		if now > waiting.Until then
			buffered = nil
		elseif attempt(waiting.Kind) then
			buffered = nil
		end
	end
	if wantsBlock and not Combat.Blocking and not swing and able() and Client.Movement.sinceDodge() > 0 then
		Combat.setBlock(true)
	end
	if Combat.Blocking and Client.Movement.Mode ~= "Ground" then
		Combat.setBlock(false)
	end
end

--------------------------------------------------------------------------------
local function flask()
	local now = os.clock()
	if not able() or swing or now < flaskReady then
		return
	end
	local health, most = player:GetAttribute("Health") or 0, player:GetAttribute("MaxHealth") or 1
	if (player:GetAttribute("Flasks") or 0) <= 0 then
		Client.Audio.play("Denied")
		return
	end
	if health >= most then
		return
	end
	flaskReady = now + 1.42
	Net.send("UseFlask")
end

local function transform()
	if able() and (player:GetAttribute("Awakening") or 0) >= CombatConfig.Awakening.Max and not player:GetAttribute("Form") and (Client.State.Data.Form or "") ~= "" then
		Combat.setBlock(false)
		Net.send("Transform")
	elseif not player:GetAttribute("Form") then
		Client.Audio.play("Denied")
	end
end

function Combat.Init()
	local input = Client.Input
	input.Pressed:Connect(function(action: string)
		if action == "Light" or action == "Heavy" then
			request(action)
		elseif action == "Block" then
			wantsBlock = true
			Combat.setBlock(true)
		elseif action == "Flask" then
			flask()
		elseif action == "Transform" then
			transform()
		end
	end)
	input.Released:Connect(function(action: string)
		if action == "Block" then
			wantsBlock = false
			Combat.setBlock(false)
		end
	end)
	Client.Movement.Dodged:Connect(function(kind: string, direction: Vector3, clip: string)
		-- Dodging cancels whatever the arms were doing
		swing, buffered, plunging = nil, nil, nil
		busyUntil = 0
		if Combat.Blocking then
			Combat.Blocking = false
			Net.send("Block", false)
		end
		local avatar = Client.Characters.Mine
		if avatar then
			avatar:Play(clip)
			Client.Vfx.dodge(avatar, direction, kind == "Dash")
			Client.Audio.play(if kind == "Dash" then "Dash" else "Dodge")
		end
	end)
	Client.Movement.Landed:Connect(function(speed: number)
		local avatar = Client.Characters.Mine
		if not avatar or plunging then
			return
		end
		Client.Vfx.dust(avatar.Root.Position - Vector3.new(0, 3, 0), math.clamp(speed / 60, 0.2, 1.4))
		Client.Audio.land(speed)
		if speed > 85 and not swing then
			avatar:Play("Land")
			Client.Movement.slow(0.35, 0.3)
			Client.Camera.shake(0.28)
		end
	end)
	local function reset()
		swing, buffered, plunging = nil, nil, nil
		busyUntil = 0
		Combat.Blocking = false
		wantsBlock = false
	end
	Client.Movement.Spawned:Connect(reset)
	player:GetAttributeChangedSignal("Dead"):Connect(function()
		if not player:GetAttribute("Dead") then
			reset()
			Combat.Revived:Fire()
		end
	end)
	Net.on("Hurt", hurt)
	Net.on("Died", function(info: any)
		interrupt()
		plunging = nil
		Combat.Blocking = false
		Client.Targets.release()
		Combat.Died:Fire(info)
	end)
	Net.on("CombatFeedback", function(attacker: number, hits: { any })
		Client.Vfx.feedback(attacker, hits)
	end)
end

-- The time a clip's blow lands at, for effects that have to match an animation.
function Combat.impactTime(id: string): number
	local clip = Clips.get(id)
	return if clip and clip.Impact then clip.Impact else 0.2
end

Combat.Workspace = Workspace

return Combat
