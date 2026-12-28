--!strict
--[[
	Keys
	Compiles hand-written key poses into joint rotations.

	Poses are authored the way a fight choreographer thinks: where the hand is, where the
	blade points, where the feet stand. Inverse kinematics turns that into joints, so feet
	stay planted when the hips drop and swords go where they were told to.

	Pose fields (all optional; a key inherits whatever it does not mention from the
	previous key). Vectors are { right, up, forward } relative to where the body faces.
	  Hips   { pitch, yaw, roll, x, y, z }   degrees and studs, z is forward
	  Torso  { pitch, yaw, roll }            pitch < 0 leans forward, yaw > 0 turns left
	  Look   { pitch, yaw }                  where the head faces; follows nothing else
	  R, L   { hand, blade, edge, pole }     hand is relative to the shoulder in arm lengths
	                                         L = "grip" puts the left hand on the weapon's handle
	  FR, FL { x, y, z, yaw, pitch }         ankle offset from a neutral stance
	  Bones  { [name] = { pitch, yaw, roll, x, y, z } }   any extra bones (wings, tails, jaw)
	  Turn   degrees                         rotates the whole authored pose: spins

	Key: { time, pose, easing } where easing shapes the motion INTO this key.
]]

local Easing = require(script.Parent.Parent.Parent.Modules.Easing)
local Skeleton = require(script.Parent.Skeleton)

export type Vec = { number }
export type KeyPose = {
	Hips: Vec?,
	Torso: Vec?,
	Look: Vec?,
	R: { Vec }?,
	L: any,
	FR: Vec?,
	FL: Vec?,
	Bones: { [string]: Vec }?,
	Turn: number?,
}
export type Clip = {
	Id: string,
	Duration: number,
	Loop: boolean,
	Fade: number,
	Out: number,
	Mask: string,
	Times: { number },
	Easings: { (number) -> number },
	Frames: { { [string]: CFrame } },
	Trail: { number }?,
	Swing: number?,
	Impact: number?,
	Hand: string?,
	[string]: any,
}

local Keys = {}

local V3 = Vector3.new
local rad = math.rad

local bones = Skeleton.restOf(Skeleton.Humanoid)
local UPPER_ARM_R = bones.LowerArmR.Position
local LOWER_ARM = bones.HandR.Position
local UPPER_ARM_L = bones.LowerArmL.Position
local UPPER_LEG = bones.LowerLegR.Position
local LOWER_LEG = bones.FootR.Position
local ARM_LENGTH = UPPER_ARM_R.Magnitude + LOWER_ARM.Magnitude
local ANKLE_Y = bones.Hips.Position.Y + UPPER_LEG.Y + LOWER_LEG.Y

local EASE: { [string]: (number) -> number } = {
	linear = Easing.Linear,
	out = Easing.OutCubic,
	["in"] = Easing.InQuad,
	inout = Easing.InOutSine,
	snap = Easing.OutExpo,
	back = Easing.OutBack,
	hold = function(t: number)
		return if t < 1 then 0 else 1
	end,
}

local function vector(v: Vec): Vector3
	return V3(v[1], v[2], -(v[3] or 0))
end

local function euler(v: Vec): CFrame
	local rotation = CFrame.Angles(0, rad(v[2] or 0), 0) * CFrame.Angles(rad(v[1] or 0), 0, 0) * CFrame.Angles(0, 0, rad(v[3] or 0))
	if v[4] or v[5] or v[6] then
		return CFrame.new(v[4] or 0, v[5] or 0, -(v[6] or 0)) * rotation
	end
	return rotation
end
Keys.euler = euler

local ARM_POLE_R = V3(0.55, -1, 0.75)
local ARM_POLE_L = V3(-0.55, -1, 0.75)

--[[
	Solves one arm. `torso` is the torso's rotation in body space, `turn` the frame the
	arm was authored in. Returns shoulder, elbow and wrist rotations.
]]
local function solveArm(torso: CFrame, arm: { Vec }, right: boolean, turn: CFrame?): (CFrame, CFrame, CFrame)
	local inverse = torso:Inverse()
	if turn then
		inverse *= turn
	end
	local target = inverse * (vector(arm[1]) * ARM_LENGTH)
	local pole = inverse * (if arm[4] then vector(arm[4]) elseif right then ARM_POLE_R else ARM_POLE_L)
	local shoulder, elbow = Skeleton.solveLimb(if right then UPPER_ARM_R else UPPER_ARM_L, LOWER_ARM, target, pole, 1)
	local blade = arm[2]
	if not blade then
		return shoulder, elbow, CFrame.identity
	end
	local forearm = shoulder * elbow
	local direction = (inverse * vector(blade)).Unit
	local up: Vector3
	if arm[3] then
		-- The edge faces away from the hand's up axis
		up = -(inverse * vector(arm[3]))
	else
		up = forearm.UpVector
		if math.abs(up:Dot(direction)) > 0.93 then
			up = -forearm.LookVector
		end
	end
	local hand = CFrame.lookAlong(Vector3.zero, direction, up)
	return shoulder, elbow, forearm:Inverse() * hand
end
Keys.solveArm = solveArm

--[[
	Solves one leg so the foot ends at `foot` whatever the hips are doing. `hips` is the
	full hips frame in body space.
]]
local function solveLeg(hips: CFrame, foot: Vec, right: boolean, turn: CFrame?): (CFrame, CFrame, CFrame)
	local side = if right then 0.5 else -0.5
	local ankle = V3(side + (foot[1] or 0), ANKLE_Y + (foot[2] or 0), -(foot[3] or 0))
	local heading = CFrame.Angles(0, rad(foot[4] or 0), 0)
	if turn then
		ankle = turn * ankle
		heading = turn * heading
	end
	local origin = hips * CFrame.new(side, 0, 0)
	local rotation = origin.Rotation
	local target = rotation:Inverse() * (ankle - origin.Position)
	local pole = rotation:Inverse() * (heading * V3(if right then 0.18 else -0.18, 0.12, -1))
	local hip, knee = Skeleton.solveLimb(UPPER_LEG, LOWER_LEG, target, pole, -1)
	local shin = rotation * hip * knee
	local sole = heading * CFrame.Angles(rad(foot[5] or 0), 0, 0)
	return hip, knee, shin:Inverse() * sole
end
Keys.solveLeg = solveLeg

-- How the weapon sits in the right hand: blade along +Y of the weapon.
Keys.Grip = CFrame.new(0, -0.15, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
Keys.GripSpacing = 0.95

local canonical = {
	ShoulderR = bones.UpperArmR,
	ShoulderL = bones.UpperArmL,
	ElbowR = bones.LowerArmR,
	Wrist = bones.HandR,
}

--[[
	Places the left hand on the handle the right hand is holding. Runs once per authored
	key and again every frame on the blended pose, so two-handed swings never lose their grip.
]]
function Keys.gripLeft(pose: { [string]: CFrame }, spacing: number?, weight: number?)
	local shoulder, elbow, wrist = pose.UpperArmR, pose.LowerArmR, pose.HandR
	if not (shoulder and elbow and wrist) then
		return
	end
	local hand = canonical.ShoulderR * shoulder * canonical.ElbowR * elbow * canonical.Wrist * wrist
	local weapon = hand * Keys.Grip
	local origin = canonical.ShoulderL.Position
	local grip = weapon * V3(0, -(spacing or Keys.GripSpacing), 0)
	local up = (origin - grip).Unit
	local target = grip + up * 0.15 - origin
	local upper, lower = Skeleton.solveLimb(UPPER_ARM_L, LOWER_ARM, target, ARM_POLE_L, 1)
	local forearm = (upper * lower).Rotation
	local palm = CFrame.lookAlong(Vector3.zero, weapon.UpVector, forearm.UpVector)
	local twist = forearm:Inverse() * palm
	local w = weight or 1
	if w >= 1 then
		pose.UpperArmL, pose.LowerArmL, pose.HandL = upper, lower, twist
	else
		local identity = CFrame.identity
		pose.UpperArmL = (pose.UpperArmL or identity):Lerp(upper, w)
		pose.LowerArmL = (pose.LowerArmL or identity):Lerp(lower, w)
		pose.HandL = (pose.HandL or identity):Lerp(twist, w)
	end
end

local NEUTRAL: Vec = { 0, 0, 0 }
local REST_R = { { 0.22, -0.95, 0.08 } }
local REST_L = { { -0.22, -0.95, 0.08 } }

-- Joint rotations for one fully specified pose.
function Keys.solve(pose: KeyPose): { [string]: CFrame }
	local result: { [string]: CFrame } = {}
	local turn = CFrame.Angles(0, rad(pose.Turn or 0), 0)
	local hips = turn * euler(pose.Hips or NEUTRAL)
	result.Hips = hips
	local torso = euler(pose.Torso or NEUTRAL)
	result.Torso = torso
	local body = hips.Rotation * torso.Rotation
	local look = pose.Look or NEUTRAL
	result.Head = body:Inverse() * turn * CFrame.Angles(0, rad(look[2] or 0), 0) * CFrame.Angles(rad(look[1] or 0), 0, 0)
	result.UpperArmR, result.LowerArmR, result.HandR = solveArm(body, pose.R or REST_R, true, turn)
	if pose.L == "grip" then
		Keys.gripLeft(result)
	else
		result.UpperArmL, result.LowerArmL, result.HandL = solveArm(body, pose.L or REST_L, false, turn)
	end
	local frame = bones.Hips * hips
	result.UpperLegR, result.LowerLegR, result.FootR = solveLeg(frame, pose.FR or NEUTRAL, true, turn)
	result.UpperLegL, result.LowerLegL, result.FootL = solveLeg(frame, pose.FL or NEUTRAL, false, turn)
	if pose.Bones then
		for name, value in pose.Bones do
			result[name] = euler(value)
		end
	end
	return result
end

local function merge(base: any, changes: any): any
	local result = table.clone(base)
	for key, value in changes do
		if key == "Bones" and result.Bones then
			local combined = table.clone(result.Bones)
			for name, angles in value do
				combined[name] = angles
			end
			result.Bones = combined
		else
			result[key] = value
		end
	end
	return result
end
Keys.merge = merge

-- Compiles { { time, pose, easing }, ... } into a clip.
function Keys.compile(id: string, options: any, keys: { any }): Clip
	local times: { number }, easings: { any }, frames: { any } = {}, {}, {}
	local current: any = {}
	for index, key in keys do
		current = merge(current, key[2])
		times[index] = key[1]
		easings[index] = EASE[key[3] or (if index == 1 then "linear" else "inout")]
		assert(easings[index], `{id}: unknown easing {key[3]}`)
		frames[index] = if options.Raw
			then (function()
				local pose = {}
				for name, value in current.Bones or {} do
					pose[name] = euler(value)
				end
				return pose
			end)()
			else Keys.solve(current)
	end
	-- Every frame lists the same bones, so sampling never has to look for a missing one.
	local names: { [string]: boolean } = {}
	for _, frame in frames do
		for name in frame do
			names[name] = true
		end
	end
	for _, frame in frames do
		for name in names do
			if not frame[name] then
				frame[name] = CFrame.identity
			end
		end
	end
	local clip = table.clone(options)
	clip.Id = id
	clip.Duration = options.T or times[#times]
	clip.Loop = options.Loop or false
	clip.Fade = options.Fade or 0.07
	clip.Out = options.Out or 0.16
	clip.Mask = options.Mask or "Full"
	clip.Times = times
	clip.Easings = easings
	clip.Frames = frames
	return clip
end

-- Writes the pose at `time` into `out`.
function Keys.sample(clip: Clip, time: number, out: { [string]: CFrame })
	local times, frames = clip.Times, clip.Frames
	local count = #times
	if clip.Loop then
		time %= clip.Duration
	end
	if time <= times[1] then
		for name, value in frames[1] do
			out[name] = value
		end
		return
	end
	for index = 2, count do
		if time <= times[index] then
			local from, to = frames[index - 1], frames[index]
			local span = times[index] - times[index - 1]
			local alpha = clip.Easings[index](if span > 0 then (time - times[index - 1]) / span else 1)
			for name, value in to do
				out[name] = from[name]:Lerp(value, alpha)
			end
			return
		end
	end
	for name, value in frames[count] do
		out[name] = value
	end
end

return Keys
