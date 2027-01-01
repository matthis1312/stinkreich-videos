--!strict
--[[
	Gaits
	Movement for bodies that are not people. A blueprint names its gait and proportions in
	its info table:
	  Gait    "Biped" | "Heavy" | "Quad" | "Hex" | "Hover"
	  Stride  distance covered per cycle at a run, in rig units
	  Reach   furthest a foot swings forward or back
	  Lift    how high feet are raised
	Leg channels are the names given to B.leg: FR FL BR BL for four legs, R1..R3 L1..L3 for six.
]]

local Keys = require(script.Parent.Keys)
local Locomotion = require(script.Parent.Locomotion)

local Gaits = {}

local sin, cos, rad, pi, min, max = math.sin, math.cos, math.rad, math.pi, math.min, math.max
local TAU = pi * 2

type Pose = { [string]: CFrame }

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function swing(phase: number, stance: number, reach: number, lift: number): (number, number)
	phase %= 1
	if phase < stance then
		return reach * (1 - 2 * phase / stance), 0
	end
	local t = (phase - stance) / (1 - stance)
	return reach * (2 * (t - sin(t * TAU) / TAU * 0.5) - 1), sin(t * pi) * lift
end

function Gaits.advance(state: any, dt: number, info: any, scale: number)
	state.Time += dt
	if state.Speed <= 0.3 then
		return
	end
	if info.Gait == "Biped" or info.Gait == "Heavy" then
		-- Strides grow with the body
		state.Phase = (state.Phase + dt * state.Speed / scale / (3.4 + min(state.Speed / scale, 30) * 0.4)) % 1
		return
	end
	if not info.Stride then
		return -- floating bodies and rooted ones have no steps to count
	end
	local speed = state.Speed / scale
	local stride = lerp(info.Stride * 0.5, info.Stride, math.clamp(speed / (info.Stride * 2), 0, 1))
	state.Phase = (state.Phase + dt * speed / stride) % 1
end

-- Phase offsets per foot: walking is one foot at a time, trotting diagonal pairs, then a bound
local WALK: { [string]: number } = { FR = 0, BL = 0.25, FL = 0.5, BR = 0.75 }
local TROT: { [string]: number } = { FR = 0, BL = 0.02, FL = 0.5, BR = 0.52 }
local GALLOP: { [string]: number } = { FR = 0.08, BL = 0.62, FL = 0, BR = 0.54 }

local function quad(state: any, out: Pose, info: any)
	local time, phase = state.Time, state.Phase
	local speed = state.Speed / (state.Scale or 1)
	local moving = min(speed / 3, 1)
	local trot = math.clamp((speed - info.Stride * 0.8) / (info.Stride * 0.5), 0, 1)
	local gallop = math.clamp((speed - info.Stride * 1.8) / (info.Stride * 0.8), 0, 1)
	local stance = lerp(lerp(0.68, 0.5, trot), 0.36, gallop)
	local reach = info.Reach * lerp(0.55, 1, max(trot, gallop)) * moving
	local lift = info.Lift * lerp(0.6, 1.15, gallop) * moving
	local direction = state.Direction
	local breathe = sin(time * 1.9) * (1 - moving)
	for name, walk in WALK do
		local offset = lerp(lerp(walk, TROT[name], trot), GALLOP[name], gallop)
		local along, height = swing(phase + offset, stance, reach, lift)
		out[name] = CFrame.new(direction.X * along, height, direction.Z * along)
	end
	local pump = sin(phase * TAU)
	local bob = cos(phase * TAU * (2 - gallop)) * 0.09 * moving
	local rock = pump * lerp(1.5, 9, gallop) * moving
	out.Body = CFrame.new(0, bob - 0.12 * gallop + breathe * 0.03, 0) * CFrame.Angles(rad(rock), 0, state.Lean * 0.5)
	out.Chest = CFrame.Angles(rad(-rock * 0.6 + breathe * 1.2), rad(sin(phase * TAU) * 4 * (1 - gallop) * moving), 0)
	out.Hips = CFrame.Angles(rad(-rock * 0.5 - 6 * gallop), rad(-sin(phase * TAU) * 5 * (1 - gallop) * moving), 0)
	out.Neck = CFrame.Angles(rad(-14 * gallop - rock * 0.7 + breathe * 2), rad(sin(time * 0.7) * 9 * (1 - moving)), 0)
	out.Head = CFrame.Angles(rad(12 * gallop - breathe * 1.5), 0, 0)
	out.Tail1 = CFrame.Angles(rad(26 * gallop + 5 * sin(phase * TAU + 1)), rad(sin(time * 2.1) * 15), 0)
	out.Tail2 = CFrame.Angles(rad(-10 * gallop), rad(sin(time * 2.1 - 0.8) * 18), 0)
end

local function hex(state: any, out: Pose, info: any)
	local time, phase = state.Time, state.Phase
	local speed = state.Speed / (state.Scale or 1)
	local moving = min(speed / 2.5, 1)
	local direction = state.Direction
	for index = 1, 3 do
		for _, side in { "R", "L" } do
			local group = (index + (if side == "R" then 0 else 1)) % 2
			local along, height = swing(phase + group * 0.5 + index * 0.03, 0.54, info.Reach * moving, info.Lift * moving)
			-- Idle legs shift their weight now and then
			local fidget = max(0, sin(time * 1.3 + index * 2.1 + (if side == "R" then 0 else 1.7)) - 0.86) * 1.6 * (1 - moving)
			out[side .. index] = CFrame.new(direction.X * along, height + fidget, direction.Z * along)
		end
	end
	out.Body = CFrame.new(0, sin(phase * TAU * 2) * 0.06 * moving + sin(time * 1.6) * 0.05 * (1 - moving), 0)
		* CFrame.Angles(rad(sin(time * 1.6) * 1.5), rad(sin(phase * TAU) * 3 * moving), rad(cos(phase * TAU) * 2.5 * moving))
	out.Head = CFrame.Angles(rad(sin(time * 2.3) * 4), rad(sin(time * 0.9) * 10 * (1 - moving)), 0)
	out.Tail1 = CFrame.Angles(rad(sin(time * 1.4) * 5), rad(sin(time * 1.1) * 7), 0)
end

-- Hovering bodies keep their idle clip and tilt into the movement.
local function hover(state: any, out: Pose, info: any)
	local time = state.Time
	local moving = min(state.Speed / 14, 1)
	local direction = state.Direction
	local tilt = CFrame.new(0, sin(time * 1.8) * 0.22, 0)
		* CFrame.Angles(rad(direction.Z * 24 * moving), 0, rad(-direction.X * 18 * moving) + state.Lean * 0.6)
	out.Hips = tilt * (out.Hips or CFrame.identity)
	out.Head = (out.Head or CFrame.identity) * CFrame.Angles(rad(-direction.Z * 18 * moving), 0, 0)
	if info.Wings then
		local beat = sin(time * lerp(4.2, 7, moving))
		out.WingR = CFrame.Angles(0, rad(-beat * 14 - 10 * moving), rad(beat * 16))
		out.WingL = CFrame.Angles(0, rad(beat * 14 + 10 * moving), rad(-beat * 16))
	end
end

--[[
	Heavy bipeds: the ordinary walk cycle, slowed, with the weight thrown from side to side.
	`out` keeps the arms of the idle clip so a carried weapon stays where it belongs.
]]
local scratch: Pose = {}
local ARMS = { "UpperArmR", "LowerArmR", "HandR", "UpperArmL", "LowerArmL", "HandL" }
local function biped(state: any, out: Pose, info: any, heavy: boolean)
	local scale = state.Scale or 1
	local proxy = table.clone(state)
	proxy.Speed = state.Speed / scale
	proxy.Armed = 1
	Locomotion.sample(proxy, scratch)
	local moving = min(proxy.Speed / 4, 1)
	for name, value in scratch do
		out[name] = if out[name] then out[name]:Lerp(value, moving) else value
	end
	if info.CarryArms ~= false and state.Idle then
		-- Swing the idle arms a little instead of replacing them
		local sway = sin(state.Phase * TAU) * 11 * moving
		for _, name in ARMS do
			out[name] = state.Idle[name] or out[name]
		end
		out.UpperArmR = CFrame.Angles(rad(sway), 0, 0) * out.UpperArmR
		out.UpperArmL = CFrame.Angles(rad(-sway), 0, 0) * out.UpperArmL
	end
	if heavy then
		local roll = sin(state.Phase * TAU) * 6 * moving
		out.Hips = CFrame.new(roll * 0.03, 0, 0) * out.Hips * CFrame.Angles(0, 0, rad(roll))
		out.Torso = out.Torso * CFrame.Angles(0, 0, rad(-roll * 0.8))
	end
end

--[[
	Writes movement into `out`, which should already hold the idle pose.
]]
function Gaits.sample(name: string, state: any, out: Pose, info: any)
	if name == "Quad" then
		quad(state, out, info)
	elseif name == "Hex" then
		hex(state, out, info)
	elseif name == "Hover" then
		hover(state, out, info)
	else
		biped(state, out, info, name == "Heavy")
	end
end

-- Convenience for authored creature poses
Gaits.euler = Keys.euler

return Gaits
