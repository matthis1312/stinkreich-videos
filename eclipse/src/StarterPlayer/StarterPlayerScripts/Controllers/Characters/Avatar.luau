--!nonstrict
--[[
	Avatar
	One player's body on this screen. Works out a full pose every frame (gait, guard, air,
	glide, climb, swim, then whatever action is playing), writes it into the joints of the
	R15 character, and carries the weapon, the armour, their capes and the awakened form.

	The same class animates the local player and everyone else; only the movement it reads
	comes from different places.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rig = ReplicatedStorage.Shared.Rig
local Animator = require(Rig.Animator)
local ArmorBuilder = require(Rig.ArmorBuilder)
local CombatConfig = require(ReplicatedStorage.Configurations.CombatConfig)
local Clips = require(Rig.Clips)
local Form = require(script.Parent.Form)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Keys = require(Rig.Keys)
local Locomotion = require(Rig.Locomotion)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local Skeleton = require(Rig.Skeleton)
local WeaponBuilder = require(Rig.WeaponBuilder)

local Avatar = {}
Avatar.__index = Avatar

local V3 = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local rad, clamp, sin = math.rad, math.clamp, math.sin
local approach = MathUtil.approach

type Pose = { [string]: CFrame }

local LEGS = { UpperLegR = true, LowerLegR = true, FootR = true, UpperLegL = true, LowerLegL = true, FootL = true }
local ARMS = { "UpperArmR", "LowerArmR", "HandR", "UpperArmL", "LowerArmL", "HandL" }

-- Where a weapon rests while it is not needed: { body part, frame }
local SHEATHS: { [string]: { any } } = {
	Sword = { { "LowerTorso", CF(-1.02, 0.1, -0.3) * A(rad(-112), 0, rad(6)) } },
	Greatsword = { { "UpperTorso", CF(0.7, 0.95, 0.68) * A(0, 0, rad(146)) * A(0, rad(90), 0) } },
	Staff = { { "UpperTorso", CF(-0.15, -0.1, 0.72) * A(0, 0, rad(-28)) * A(0, rad(90), 0) } },
	Daggers = {
		{ "LowerTorso", CF(0.95, 0.15, 0.2) * A(rad(-128), 0, rad(-8)) },
		{ "LowerTorso", CF(-0.95, 0.15, 0.2) * A(rad(-128), 0, rad(8)) },
	},
	DualBlades = {
		{ "UpperTorso", CF(0.62, 0.9, 0.62) * A(0, 0, rad(148)) * A(0, rad(90), 0) },
		{ "UpperTorso", CF(-0.62, 0.9, 0.74) * A(0, 0, rad(-148)) * A(0, rad(90), 0) },
	},
}

function Avatar.new(player: Player, character: Model): any
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not root or not humanoid then
		return nil
	end
	local self = setmetatable({
		Player = player,
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Scale = 1,
		Joints = {},
		Action = Animator.layer(),
		Upper = Animator.layer(),
		State = { Speed = 0, Direction = V3(0, 0, -1), Phase = 0, Sprint = 0, Armed = 0, Lean = 0, Time = math.random() * 10 } :: any,
		Pose = {} :: Pose,
		Scratch = {} :: Pose,
		Weights = { Air = 0, Glide = 0, Climb = 0, Swim = 0 },
		Mode = "Ground",
		Flinch = Vector3.zero,
		FlinchVelocity = Vector3.zero,
		Frozen = 0,
		LookYaw = 0,
		LookPitch = 0,
		Weapons = {},
		WeaponId = nil,
		WeaponType = "Sword",
		GuardClip = nil,
		Drawn = false,
		DrawUntil = 0,
		Armed = 0,
		Outfit = nil,
		ArmorId = nil,
		Cape = {},
		Form = nil,
		TrailWindow = nil,
		TrailTint = nil,
		Hidden = false,
		LastPosition = root.Position,
		LastYaw = nil,
		Velocity = Vector3.zero,
		NextCheck = 0,
	}, Avatar)
	self:FindJoints()
	return self
end

--------------------------------------------------------------------------------
-- BODY
--------------------------------------------------------------------------------
-- Classic characters use Motor6D joints, newer ones AnimationConstraints. Both expose
-- Transform and mean the same by it.
function Avatar.FindJoints(self: any)
	local joints = {}
	for bone, entry in Skeleton.R15 do
		local part = self.Character:FindFirstChild(entry[1])
		local joint = part and part:FindFirstChild(entry[2])
		if not joint or not (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			joint = nil
			for _, item in self.Character:GetDescendants() do
				if item.Name == entry[2] and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
					joint = item
					break
				end
			end
		end
		if joint then
			joints[bone] = joint
		end
	end
	self.Joints = joints
	local hip = self.Humanoid.HipHeight
	self.Scale = if hip > 0.4 then clamp(hip / 2, 0.5, 2) else 1
end

-- World position of a body part, for effects.
function Avatar.Point(self: any, name: string, offset: Vector3?): Vector3
	local part = self.Character:FindFirstChild(name) or self.Root
	return if offset then part.CFrame * offset else part.Position
end

function Avatar.Tip(self: any): Vector3
	local weapon = self.Weapons[1]
	return if weapon and self.Drawn then weapon.Tip.WorldPosition else self:Point("RightHand")
end

--------------------------------------------------------------------------------
-- WEAPON
--------------------------------------------------------------------------------
local function trailFor(weapon: any, color: Color3, accent: Color3): Trail
	local trail = Instance.new("Trail")
	trail.Name = "Swing"
	trail.Attachment0 = weapon.Base
	trail.Attachment1 = weapon.Tip
	trail.Texture = Particles.Textures.Smoke
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Color = ColorSequence.new(accent, color)
	trail.Transparency = Particles.curve({ { 0, 0.15 }, { 0.35, 0.45 }, { 1, 1 } })
	trail.Lifetime = 0.17
	trail.MinLength = 0.05
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Brightness = 2
	trail.FaceCamera = false
	trail.Enabled = false
	trail.Parent = weapon.Handle
	return trail
end

local function auraFor(weapon: any, color: Color3)
	-- Spread along the blade, drifting upward
	local middle = Instance.new("Attachment")
	middle.Position = V3(0, weapon.Length * 0.62, 0)
	middle.Parent = weapon.Handle
	Particles.create(middle, "Motes", {
		Color = Particles.colors(color),
		Rate = 9,
		Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(0.6, 2.2),
		Size = Particles.curve({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }),
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 0.8
	light.Range = 9
	light.Shadows = false
	light.Parent = middle
end

function Avatar.Equip(self: any, id: string?)
	if id == self.WeaponId then
		return
	end
	for _, weapon in self.Weapons do
		weapon.Model:Destroy()
	end
	self.Weapons = {}
	self.WeaponId = id
	local item = if id and id ~= "" then ItemConfig.get(id) else nil
	if not item or item.Kind ~= "Weapon" then
		self.GuardClip = nil
		return
	end
	self.WeaponType = item.WeaponType
	self.GuardClip = Clips.get(CombatConfig.Movesets[item.WeaponType].Idle)
	local rarity = RarityConfig.get(item.Rarity)
	local glow = item.Visual.Edge or item.Visual.Gem or rarity.Glow
	local hands = if item.Visual.Dual then 2 else 1
	for index = 1, hands do
		local weapon = WeaponBuilder.build(id :: string, self.Character, index == 2, true)
		if weapon then
			local weld = Instance.new("Weld")
			weld.Name = "Grip"
			weld.Part1 = weapon.Handle
			weld.Parent = weapon.Handle
			weapon.Weld = weld
			weapon.Trail = trailFor(weapon, glow, glow:Lerp(Color3.new(1, 1, 1), 0.65))
			if weapon.Aura then
				auraFor(weapon, weapon.Aura)
			end
			self.Weapons[index] = weapon
		end
	end
	self.Drawn = nil
	self:Draw(false)
end

-- Moves the weapon between its sheath and the hands.
function Avatar.Draw(self: any, drawn: boolean)
	if self.Drawn == drawn then
		return
	end
	self.Drawn = drawn
	for index, weapon in self.Weapons do
		local weld = weapon.Weld
		if drawn then
			local hand = self.Character:FindFirstChild(if index == 2 then "LeftHand" else "RightHand")
			if hand then
				local grip = hand:FindFirstChild(if index == 2 then "LeftGripAttachment" else "RightGripAttachment")
				weld.C0 = Keys.Grip.Rotation + (if grip then grip.Position else Keys.Grip.Position)
				weld.Part0 = hand
			end
		else
			local rest = (SHEATHS[self.WeaponType] or SHEATHS.Sword)[index]
			local part = rest and self.Character:FindFirstChild(rest[1])
			if part then
				weld.C0 = rest[2]
				weld.Part0 = part
			end
		end
		weapon.Trail.Enabled = false
	end
end

-- Keeps the weapon in hand for a while.
function Avatar.Ready(self: any, seconds: number?)
	self.DrawUntil = math.max(self.DrawUntil, os.clock() + (seconds or 5))
	self:Draw(true)
end

-- Colours the swing trails while a buff or form is active; nil restores the weapon's own.
function Avatar.Tint(self: any, color: Color3?)
	self.TrailTint = color
	for _, weapon in self.Weapons do
		local own = weapon.Glow or Color3.fromRGB(220, 224, 240)
		local main = color or own
		weapon.Trail.Color = ColorSequence.new(main:Lerp(Color3.new(1, 1, 1), 0.65), main)
	end
end

--------------------------------------------------------------------------------
-- ARMOUR
--------------------------------------------------------------------------------
function Avatar.Wear(self: any, id: string?)
	if id == self.ArmorId then
		return
	end
	self.ArmorId = id
	if self.Outfit then
		self.Outfit.Model:Destroy()
		self.Outfit = nil
	end
	self.Cape = {}
	if not id or id == "" then
		return
	end
	local outfit = ArmorBuilder.build(self.Character, id)
	self.Outfit = outfit
	if outfit then
		for index, joints in outfit.Capes do
			-- Front panels are pushed by the knees, back panels by the wind
			table.insert(self.Cape, { Joints = joints, Front = joints[1].C0.Z < 0, Angle = 0, Speed = 0, Sway = index * 1.7 })
		end
	end
end

local function swingCapes(self: any, dt: number)
	local state = self.State
	local forward = -state.Direction.Z * state.Speed
	local vertical = self.Velocity.Y
	for _, cape in self.Cape do
		local wind = if cape.Front then clamp(state.Speed * 1.6, 0, 26) else -clamp(forward * 2.5 + math.max(-vertical, 0) * 1.1, -8, 82)
		local acceleration = (rad(wind) - cape.Angle) * 60 - cape.Speed * 9
		cape.Speed += acceleration * dt
		cape.Angle += cape.Speed * dt
		local wave = math.min(state.Speed, 30) * 0.18 + 1.6
		for index, joint in cape.Joints do
			local share = if index == 1 then 0.5 else 0.25
			local flutter = rad(sin(state.Time * (3 + state.Speed * 0.22) - index * 1.1 + cape.Sway) * wave * index * 0.5)
			joint.Transform = A(cape.Angle * share + flutter, 0, rad(sin(state.Time * 1.9 + index) * wave * 0.5) + state.Lean * 0.25)
		end
	end
end

--------------------------------------------------------------------------------
-- ACTIONS
--------------------------------------------------------------------------------
function Avatar.Play(self: any, id: string, options: any?): any
	local clip = Clips.get(id)
	if not clip then
		return nil
	end
	local layer = if clip.Mask == "Upper" then self.Upper else self.Action
	if layer == self.Action then
		self.Upper:Stop(0.08)
	end
	self.TrailWindow = nil
	for _, weapon in self.Weapons do
		weapon.Trail.Enabled = false
	end
	return layer:Play(id, options)
end

-- A swing: readies the weapon and lights the trail while the blade moves.
function Avatar.Swing(self: any, id: string, speed: number): any
	self:Ready(6)
	local clip = self:Play(id, { Speed = speed })
	if clip and clip.Trail then
		self.TrailWindow = clip.Trail
	end
	return clip
end

function Avatar.Stop(self: any, fade: number?)
	self.Action:Stop(fade)
	self.Upper:Stop(fade)
	self.TrailWindow = nil
	for _, weapon in self.Weapons do
		weapon.Trail.Enabled = false
	end
end

function Avatar.Freeze(self: any, seconds: number)
	self.Frozen = math.max(self.Frozen, seconds)
end

-- Knocks the upper body away from a blow coming from `direction` (world space, toward the body).
function Avatar.Impulse(self: any, direction: Vector3, strength: number)
	local push = self.Root.CFrame:VectorToObjectSpace(direction)
	self.FlinchVelocity += V3(push.Z, 0, -push.X) * strength
end

--------------------------------------------------------------------------------
-- FORM
--------------------------------------------------------------------------------
function Avatar.SetForm(self: any, id: string?)
	if self.Form then
		self.Form:Destroy()
		self.Form = nil
	end
	if id then
		self.Form = Form.new(self.Character, id)
		self:Tint(self.Form and self.Form.Color)
	else
		self:Tint(nil)
	end
end

--------------------------------------------------------------------------------
-- POSE
--------------------------------------------------------------------------------
local function blendMode(pose: Pose, other: Pose, weight: number)
	for name, value in other do
		pose[name] = if weight >= 1 then value else (pose[name] or CFrame.identity):Lerp(value, weight)
	end
end

local guardPose: Pose = {}

-- Stance with the weapon ready: everything at rest, mostly the arms while walking.
local function applyGuard(self: any, pose: Pose)
	local clip = self.GuardClip
	if not clip or self.Armed < 0.01 then
		return
	end
	local state = self.State
	table.clear(guardPose)
	Keys.sample(clip, state.Time, guardPose)
	local still = 1 - clamp(state.Speed / 5, 0, 1)
	local running = clamp((state.Speed - 9) / 12, 0, 1)
	local arms = self.Armed * (1 - running * (if clip.Two then 0.25 else 0.8)) * (1 - state.Sprint * 0.85)
	for name, value in guardPose do
		if LEGS[name] or name == "Hips" or name == "Torso" or name == "Head" then
			if still > 0 then
				pose[name] = pose[name]:Lerp(value, self.Armed * still)
			end
		end
	end
	for _, name in ARMS do
		pose[name] = pose[name]:Lerp(guardPose[name] or CFrame.identity, arms)
	end
	if clip.Two and arms > 0.3 then
		Keys.gripLeft(pose, nil, clamp((arms - 0.3) / 0.4, 0, 1))
	end
end

-- Body space movement from the velocity of the root.
local function readMotion(self: any, dt: number, velocity: Vector3)
	local state = self.State
	self.Velocity = velocity
	local flat = V3(velocity.X, 0, velocity.Z)
	local speed = flat.Magnitude
	state.Speed = approach(state.Speed, speed, 14, dt)
	if speed > 0.6 then
		local body = self.Root.CFrame:VectorToObjectSpace(flat.Unit)
		state.Direction = (state.Direction + (V3(body.X, 0, body.Z) - state.Direction) * (1 - math.exp(-16 * dt)))
		if state.Direction.Magnitude > 0.05 then
			state.Direction = state.Direction.Unit
		end
	end
	local yaw = MathUtil.yawOf(self.Root.CFrame.LookVector)
	local turn = if self.LastYaw then MathUtil.angleDelta(self.LastYaw, yaw) / math.max(dt, 1e-3) else 0
	self.LastYaw = yaw
	state.Lean = approach(state.Lean, clamp(turn * state.Speed * 0.0022, -0.32, 0.32), 8, dt)
	state.Sprint = approach(state.Sprint, clamp((state.Speed - 20) / 7, 0, 1), 7, dt)
end

--[[
	motion: { Velocity, Mode, ClimbPhase, LookYaw, LookPitch }
	Returns true when a foot touched the ground this frame.
]]
function Avatar.Update(self: any, dt: number, motion: any): boolean
	local root = self.Root
	if not root.Parent or self.Hidden then
		return false
	end
	local now = os.clock()
	if now >= self.NextCheck then
		self.NextCheck = now + 1.5
		local hips = self.Joints.Hips
		if not hips or not hips:IsDescendantOf(self.Character) then
			self:FindJoints()
		end
	end
	local step = dt
	if self.Frozen > 0 then
		self.Frozen -= dt
		step = dt * 0.05
	end
	readMotion(self, dt, motion.Velocity)
	local state, pose = self.State, self.Pose
	local mode = motion.Mode
	self.Mode = mode

	-- Weapon: drawn while there is trouble
	if self.Drawn and now > self.DrawUntil and not self.Action:IsPlaying() then
		self:Draw(false)
	end
	self.Armed = approach(self.Armed, if self.Drawn then 1 else 0, 9, dt)
	state.Armed = self.Armed

	-- Ground movement underneath, other ways of moving blended over it
	local phase = state.Phase
	if mode == "Ground" then
		Locomotion.advance(state, step)
	else
		state.Time += step
	end
	Locomotion.sample(state, pose)
	applyGuard(self, pose)
	local weights, scratch = self.Weights, self.Scratch
	for name in weights do
		local weight = approach(weights[name], if name == mode then 1 else 0, if name == "Air" then 16 else 10, dt)
		weights[name] = weight
		if weight > 0.01 then
			table.clear(scratch)
			if name == "Air" then
				Locomotion.air(self.Velocity.Y, state.Time, scratch)
			elseif name == "Glide" then
				Locomotion.glide(state.Time, state.Lean * 1.5, scratch)
			elseif name == "Climb" then
				Locomotion.climb(motion.ClimbPhase or state.Time * 0.9 % 1, scratch)
			else
				state.SwimPhase = ((state.SwimPhase or 0) + step * (0.45 + math.min(state.Speed, 24) * 0.035)) % 1
				Locomotion.swim(state.SwimPhase, clamp(state.Speed / 9, 0, 1), scratch)
			end
			blendMode(pose, scratch, math.min(weight * 1.02, 1))
		end
	end

	-- Head and chest follow what the player looks at, unless an action needs them
	local busy = self.Action:IsPlaying()
	self.LookYaw = approach(self.LookYaw, if busy or mode ~= "Ground" then 0 else clamp(motion.LookYaw or 0, -1.1, 1.1), 8, dt)
	self.LookPitch = approach(self.LookPitch, if busy or mode ~= "Ground" then 0 else clamp(motion.LookPitch or 0, -0.5, 0.5), 8, dt)
	pose.Torso *= A(0, self.LookYaw * 0.22, 0)
	pose.Head *= A(0, self.LookYaw * 0.62, 0) * A(self.LookPitch * 0.7, 0, 0)

	self.Action:Update(step)
	self.Action:Blend(pose)
	self.Upper:Update(step)
	self.Upper:Blend(pose)

	-- Flinch: a stiff spring on the spine
	local tick = math.min(dt, 1 / 30)
	local velocity = self.FlinchVelocity + (-self.Flinch * 170 - self.FlinchVelocity * 17) * tick
	self.FlinchVelocity = velocity
	self.Flinch += velocity * tick
	if self.Flinch.Magnitude > 1e-3 then
		pose.Torso = A(self.Flinch.X, 0, self.Flinch.Z) * pose.Torso
	end

	-- Trails glow only while the blade is moving through its cut
	local window = self.TrailWindow
	if window then
		local time = self.Action.Time
		local lit = self.Action.Clip ~= nil and time >= window[1] and time <= window[2]
		for _, weapon in self.Weapons do
			if weapon.Trail.Enabled ~= lit then
				weapon.Trail.Enabled = lit
			end
		end
		if time > window[2] + 0.05 then
			self.TrailWindow = nil
		end
	end

	local scale = self.Scale
	for bone, joint in self.Joints do
		local value = pose[bone]
		if value then
			joint.Transform = if bone == "Hips" and scale ~= 1 then value.Rotation + value.Position * scale else value
		end
	end
	swingCapes(self, math.min(step, 1 / 30))
	if self.Form then
		self.Form:Update(step, state.Speed)
	end
	return mode == "Ground" and state.Speed > 2 and Locomotion.footfall(phase, state.Phase)
end

-- Hides the whole body (loading, first-person moments in cinematics).
function Avatar.Show(self: any, visible: boolean)
	self.Hidden = not visible
	for _, part in self.Character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if visible then 0 else 1
		elseif part:IsA("ParticleEmitter") or part:IsA("Trail") then
			part.Enabled = visible and part.Name ~= "Swing"
		end
	end
end

function Avatar.Destroy(self: any)
	if self.Form then
		self.Form:Destroy()
	end
	for _, weapon in self.Weapons do
		weapon.Model:Destroy()
	end
	if self.Outfit then
		self.Outfit.Model:Destroy()
	end
	self.Weapons = {}
end

return Avatar
