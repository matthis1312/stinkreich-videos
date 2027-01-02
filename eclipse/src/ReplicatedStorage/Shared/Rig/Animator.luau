--!strict
--[[
	Animator
	Plays clips on top of a base pose. Used by both part rigs (enemies, bosses, townsfolk)
	and player characters; the only difference is who receives the finished pose.

	  local layer = Animator.layer()
	  layer:Play("Sword1", { Speed = 1.1 })
	  layer:Update(dt)
	  layer:Blend(pose)        mixes the running clip into `pose`

	Transitions blend from a snapshot of whatever was on screen, so any clip can interrupt
	any other without popping.
]]

local Clips = require(script.Parent.Clips)
local Gaits = require(script.Parent.Gaits)
local Keys = require(script.Parent.Keys)

local Animator = {}

type Pose = { [string]: CFrame }

-- Lids and mouths wait this far inside the head (see People/Face)
local FACE_OUT = 0.15

local UPPER = { Torso = true, Head = true, UpperArmR = true, LowerArmR = true, HandR = true, UpperArmL = true, LowerArmL = true, HandL = true }

export type PlayOptions = { Speed: number?, Fade: number?, At: number?, Hold: boolean? }

local Layer = {}
Layer.__index = Layer

export type Layer = {
	Clip: any,
	Time: number,
	Speed: number,
	Weight: number,
	Hold: boolean,
	Ending: boolean,
	Fade: number,
	Elapsed: number,
	From: Pose,
	Buffer: Pose,
	Last: Pose,
	Play: (self: Layer, id: string, options: PlayOptions?) -> any,
	Stop: (self: Layer, fade: number?) -> (),
	Update: (self: Layer, dt: number) -> (),
	Blend: (self: Layer, pose: Pose) -> (),
	IsPlaying: (self: Layer, id: string?) -> boolean,
}

function Animator.layer(): Layer
	return setmetatable({
		Clip = nil,
		Time = 0,
		Speed = 1,
		Weight = 0,
		Hold = false,
		Ending = false,
		Fade = 0.1,
		Elapsed = 0,
		From = {},
		Buffer = {},
		Last = {},
	}, Layer) :: any
end

function Layer.Play(self: any, id: string, options: PlayOptions?): any
	local clip = Clips.get(id)
	if not clip then
		return nil
	end
	local settings: PlayOptions = options or {}
	self.Clip = clip
	self.Speed = settings.Speed or 1
	self.Time = settings.At or 0
	self.Hold = settings.Hold or false
	self.Fade = settings.Fade or clip.Fade
	self.Elapsed = 0
	self.Ending = false
	self.EndWeight = 1
	-- Remember what was visible
	table.clear(self.From)
	for name, value in self.Last do
		self.From[name] = value
	end
	return clip
end

function Layer.Stop(self: any, fade: number?)
	if self.Clip and not self.Ending then
		self.Ending = true
		self.OutTime = fade or self.Clip.Out
		self.OutElapsed = 0
	end
end

function Layer.IsPlaying(self: any, id: string?): boolean
	return self.Clip ~= nil and not self.Ending and (id == nil or self.Clip.Id == id)
end

function Layer.Update(self: any, dt: number)
	local clip = self.Clip
	if not clip then
		return
	end
	self.Time += dt * self.Speed
	self.Elapsed += dt
	if self.Ending then
		self.OutElapsed += dt
		if self.OutElapsed >= self.OutTime then
			self.Clip = nil
		end
	elseif not clip.Loop and self.Time >= clip.Duration then
		if self.Hold then
			self.Time = clip.Duration
		else
			self:Stop()
		end
	end
end

function Layer.Blend(self: any, pose: Pose)
	local clip = self.Clip
	if clip then
		local buffer = self.Buffer
		table.clear(buffer)
		Keys.sample(clip, math.min(self.Time, if clip.Loop then math.huge else clip.Duration), buffer)
		if clip.Two then
			Keys.gripLeft(buffer)
		end
		local fadeIn = if self.Fade > 0 then math.min(self.Elapsed / self.Fade, 1) else 1
		fadeIn = fadeIn * fadeIn * (3 - 2 * fadeIn)
		local weight = 1
		if self.Ending then
			local out = math.clamp(self.OutElapsed / math.max(self.OutTime, 1e-3), 0, 1)
			weight = 1 - out * out * (3 - 2 * out)
		end
		local upper = clip.Mask == "Upper"
		local from = self.From
		for name, value in buffer do
			if upper and not UPPER[name] then
				continue
			end
			local base = pose[name] or CFrame.identity
			if fadeIn < 1 then
				value = (from[name] or base):Lerp(value, fadeIn)
			end
			pose[name] = if weight < 1 then base:Lerp(value, weight) else value
		end
	end
	local last = self.Last
	table.clear(last)
	for name, value in pose do
		last[name] = value
	end
end

--------------------------------------------------------------------------------
-- PART RIGS
--------------------------------------------------------------------------------
local Actor = {}
Actor.__index = Actor

--[[
	Drives one RigBuilder rig: idle, gait, one action at a time, flinches and hit-stop.
	  actor.Speed, actor.Direction (body space), actor.LookYaw, actor.LookPitch (radians)
	  actor.Lids, actor.Mouth (0..1) for rigs with a face: closed eyes, open mouth
]]
function Animator.actor(rig: any, idle: string): any
	return setmetatable({
		Rig = rig,
		Info = rig.Info,
		Idle = Clips.get(idle),
		Action = Animator.layer(),
		State = { Speed = 0, Direction = Vector3.new(0, 0, -1), Phase = math.random(), Sprint = 0, Armed = 1, Lean = 0, Time = math.random() * 10, Scale = rig.Scale } :: any,
		Speed = 0,
		Direction = Vector3.new(0, 0, -1),
		Turn = 0,
		Pose = {},
		IdlePose = {},
		Flinch = Vector3.zero,
		FlinchVelocity = Vector3.zero,
		Frozen = 0,
		Shudder = 0,
		LookYaw = 0,
		LookPitch = 0,
		Lids = 0,
		Mouth = 0,
	}, Actor)
end

function Actor.Play(self: any, id: string, options: PlayOptions?): any
	return self.Action:Play(id, options)
end

-- Holds the pose for a moment; the body trembles while it lasts.
function Actor.Freeze(self: any, seconds: number, shudder: number?)
	self.Frozen = math.max(self.Frozen, seconds)
	self.Shudder = shudder or 0.12
end

-- Knocks the upper body away from a blow without interrupting what it is doing.
function Actor.Impulse(self: any, direction: Vector3, strength: number)
	self.FlinchVelocity += Vector3.new(direction.Z, 0, -direction.X) * strength
end

function Actor.Update(self: any, dt: number, root: CFrame)
	local rig, state, pose = self.Rig, self.State, self.Pose
	local step = dt
	if self.Frozen > 0 then
		self.Frozen -= dt
		step = dt * 0.04
	end
	local blend = 1 - math.exp(-9 * dt)
	state.Speed += (self.Speed - state.Speed) * blend
	state.Direction = state.Direction:Lerp(self.Direction, blend)
	state.Lean += (math.clamp(self.Turn * 0.1, -0.3, 0.3) - state.Lean) * blend

	table.clear(pose)
	local idle = self.IdlePose
	if self.Idle then
		table.clear(idle)
		Keys.sample(self.Idle, state.Time, idle)
		for name, value in idle do
			pose[name] = value
		end
	end
	state.Idle = idle
	Gaits.advance(state, step, self.Info, rig.Scale)
	if self.Info.Gait ~= "None" then
		Gaits.sample(self.Info.Gait, state, pose, self.Info)
		if self.Info.Gait == "Quad" or self.Info.Gait == "Hex" then
			-- Creature idles are small additions to the gait's own breathing
			for name, value in idle do
				if pose[name] then
					pose[name] *= value
				end
			end
		end
	end
	if self.Info.TwoHanded and self.Idle and self.Idle.Two then
		Keys.gripLeft(pose)
	end
	if self.Info.Orbit then
		for index = 1, self.Info.Orbit do
			pose["Orbit" .. index] = CFrame.Angles(math.sin(state.Time * 1.3 + index) * 0.2, state.Time * 1.6, 0)
		end
	end

	self.Action:Update(step)
	self.Action:Blend(pose)

	-- Look at the target and flinch on top of everything
	local spine = if self.Info.Kind == "Humanoid" then "Torso" else "Body"
	local velocity = self.FlinchVelocity + (-self.Flinch * 170 - self.FlinchVelocity * 17) * math.min(dt, 1 / 30)
	self.FlinchVelocity = velocity
	self.Flinch += velocity * math.min(dt, 1 / 30)
	if self.Flinch.Magnitude > 1e-3 and pose[spine] then
		pose[spine] = CFrame.Angles(self.Flinch.X, 0, self.Flinch.Z) * pose[spine]
	end
	if (self.LookYaw ~= 0 or self.LookPitch ~= 0) and pose.Head then
		pose.Head *= CFrame.Angles(self.LookPitch, self.LookYaw, 0)
	end
	if self.Info.Face then
		pose.Lids = CFrame.new(0, 0, -FACE_OUT * self.Lids)
		pose.Mouth = CFrame.new(0, 0, -FACE_OUT * self.Mouth)
	end
	if self.Frozen > 0 and self.Shudder > 0 then
		local shake = math.sin(os.clock() * 95) * self.Shudder * rig.Scale
		root *= CFrame.new(shake, 0, 0)
	end
	rig:Apply(root, pose, step)
end

return Animator
