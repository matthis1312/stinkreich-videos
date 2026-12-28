--!strict
--[[
	Locomotion
	Procedural movement for humanoid bodies. Feet follow a stance/swing path and legs are
	solved with inverse kinematics, so stride length always matches ground speed and
	nobody skates.

	`sample` fills a pose from a small state table:
	  Speed      studs per second over the ground
	  Direction  Vector3 in body space (unit), where the body is moving
	  Phase      0..1 position in the stride; `advance` moves it
	  Sprint     0..1, Armed 0..1 (weapon drawn), Lean radians (banking into turns)
]]

local Keys = require(script.Parent.Keys)

local Locomotion = {}

local sin, cos, rad, pi, max, min, abs = math.sin, math.cos, math.rad, math.pi, math.max, math.min, math.abs
local TAU = pi * 2

export type State = {
	Speed: number,
	Direction: Vector3,
	Phase: number,
	Sprint: number,
	Armed: number,
	Lean: number,
	Time: number,
	Style: string?,
	[string]: any,
}

local function strideLength(speed: number, sprint: number): number
	-- Short steps when walking, long bounding ones at a run
	return 3.4 + min(speed, 30) * 0.4 + sprint * 1.2
end

function Locomotion.advance(state: State, dt: number)
	state.Time += dt
	if state.Speed > 0.4 then
		state.Phase = (state.Phase + dt * state.Speed / strideLength(state.Speed, state.Sprint)) % 1
	end
end

-- Foot offset along the movement direction and height above ground for one leg.
local function footPath(phase: number, stance: number, reach: number, lift: number): (number, number, number)
	phase %= 1
	if phase < stance then
		local t = phase / stance
		return reach * (1 - 2 * t), 0, if t > 0.72 then (t - 0.72) / 0.28 * -34 else 0
	end
	local t = (phase - stance) / (1 - stance)
	local eased = t - sin(t * TAU) / TAU * 0.55
	-- The heel comes up behind first, then the knee drives through
	local height = sin(t * pi) ^ 0.85 * lift * (1.15 - 0.45 * t)
	local pitch = if t < 0.4 then -52 * (1 - t / 0.4) - 12 else 14 * sin((t - 0.4) / 0.6 * pi)
	return reach * (2 * eased - 1), height, pitch
end

--[[
	Full-body pose for walking, running and sprinting. `out` receives joint rotations.
	Arms are written too; callers replace them when a weapon is held ready.
]]
function Locomotion.sample(state: State, out: { [string]: CFrame })
	local speed, sprint = state.Speed, state.Sprint
	local moving = min(speed / 6, 1)
	local running = math.clamp((speed - 7) / 9, 0, 1)
	local direction = state.Direction
	local time = state.Time
	local phase = state.Phase
	local breathe = sin(time * 1.7)
	local armed = state.Armed

	local stance = 0.6 - 0.3 * running
	local stride = strideLength(speed, sprint)
	local reach = min(stride * stance * 0.5, 1.02 + 0.28 * sprint) * moving
	local lift = (0.22 + 0.62 * running + 0.25 * sprint) * moving

	local forward, side = -direction.Z, direction.X
	-- Turn the hips into the movement when strafing or backing up
	local twist = 0
	if moving > 0 then
		twist = -math.atan2(side, max(abs(forward), 0.25)) * (if forward < -0.3 then -1 else 1)
		twist = math.clamp(math.deg(twist), -48, 48) * moving
	end
	local bounce = -cos(phase * TAU * 2 + 0.6)
	local sway = sin(phase * TAU)
	local bob = bounce * (0.05 + 0.1 * running) * moving
	local crouch = -0.06 - 0.1 * running * moving - 0.16 * sprint - 0.12 * armed * (1 - 0.4 * running)
	local lean = (-3 - 9 * running - 17 * sprint) * moving * forward

	local hips = Keys.euler({
		lean * 0.45,
		twist + sway * 7 * moving,
		math.deg(state.Lean) * 0.6 - sway * 2.2 * moving + side * -5 * running,
		0,
		crouch + bob + breathe * 0.015 * (1 - moving),
		0.04 * sprint,
	})
	out.Hips = hips
	local torso = Keys.euler({
		lean * 0.55 + breathe * 1.1 * (1 - moving),
		-twist * 0.85 - sway * 13 * moving * (1 - 0.35 * sprint),
		math.deg(state.Lean) * 0.4,
	})
	out.Torso = torso
	local body = hips.Rotation * torso.Rotation
	out.Head = body:Inverse() * CFrame.Angles(rad(-3 * sprint), 0, 0)

	-- Legs
	local frame = CFrame.new(0, -1, 0) * hips
	local stand = (1 - moving)
	local foot = { 0, 0, 0, 0, 0 }
	for index = 1, 2 do
		local right = index == 1
		local along, height, pitch = footPath(phase + (if right then 0 else 0.5), stance, reach, lift)
		foot[1] = side * along + (if right then 0.06 else -0.06) * stand - (if right then 0.16 else -0.16) * running * moving
		foot[2] = height
		foot[3] = forward * along + (if right then -0.12 else 0.12) * stand
		foot[4] = twist * 0.8 + (if right then -12 else 8) * stand
		foot[5] = pitch * moving * (if forward < -0.3 then -0.4 else 1)
		local hip, knee, ankle = Keys.solveLeg(frame, foot, right)
		if right then
			out.UpperLegR, out.LowerLegR, out.FootR = hip, knee, ankle
		else
			out.UpperLegL, out.LowerLegL, out.FootL = hip, knee, ankle
		end
	end

	-- Arms: relaxed at rest, pumping at a run, streaming behind the body in a sprint
	for index = 1, 2 do
		local right = index == 1
		local mirror = if right then 1 else -1
		local swing = -sway * mirror
		local free = 1 - sprint
		local handX = (0.2 + 0.05 * running + 0.18 * sprint) * mirror
		local handY = -0.93 + 0.36 * running * free + 0.36 * sprint + breathe * 0.01
		local handZ = (0.06 + 0.12 * running) * free + swing * (0.34 + 0.36 * running) * moving * free - 0.62 * sprint
		if not right and running > 0 then
			handX += 0.1 * running * free * max(swing, 0)
		end
		local arm: { { number } } = { { handX, handY, handZ } }
		if right then
			-- Carried weapon trails low and behind
			arm[2] = { 0.25 + 0.1 * sprint, -0.35 - 0.12 * sprint + swing * 0.08, 0.9 - 1.75 * max(running * 0.85, sprint) }
		end
		local shoulder, elbow, wrist = Keys.solveArm(body, arm, right)
		if right then
			out.UpperArmR, out.LowerArmR, out.HandR = shoulder, elbow, wrist
		else
			out.UpperArmL, out.LowerArmL, out.HandL = shoulder, elbow, wrist
		end
	end
end

-- Airborne: rising with a tucked knee, then arms and legs opening for the fall.
function Locomotion.air(vertical: number, time: number, out: { [string]: CFrame })
	local rise = math.clamp(vertical / 40, -1, 1)
	local up, down = max(rise, 0), max(-rise, 0)
	local flutter = sin(time * 13) * down
	local pose = Keys.solve({
		Hips = { -8 * up + 5 * down, -10, 0, 0, 0.05, 0 },
		Torso = { -8 * up + 12 * down, 8, 0 },
		Look = { 4 * up - 16 * down, 0 },
		R = { { 0.55 + 0.25 * down, -0.35 * up - 0.1 + 0.55 * down, -0.3 * up + 0.1 + flutter * 0.05 }, { 0.5, -0.1, -0.85 } },
		L = { { -0.6 - 0.2 * down, -0.1 * up + 0.5 * down, 0.35 * up + 0.05 - flutter * 0.05 } },
		FR = { 0.05, 0.12 + 0.05 * down, -0.35 + 0.15 * down, 0, -40 },
		FL = { -0.08, 0.75 * up + 0.4 * down + 0.1, 0.45 - 0.35 * down, 0, -24 },
	})
	for name, value in pose do
		out[name] = value
	end
end

-- Gliding on the wind: chest forward, arms spread, legs trailing.
function Locomotion.glide(time: number, bank: number, out: { [string]: CFrame })
	local wave = sin(time * 2.3)
	local pose = Keys.solve({
		Hips = { -46 + wave * 3, 0, math.deg(bank) * 1.2, 0, 0.1, 0 },
		Torso = { 6, 0, 0 },
		Look = { 14, 0 },
		R = { { 0.92, 0.28 + wave * 0.04, -0.12 }, { 0.5, 0, -0.86 } },
		L = { { -0.92, 0.28 + wave * 0.04, -0.12 } },
		FR = { 0, 0.62 + wave * 0.05, -1.05, 0, -60 },
		FL = { 0, 0.5 - wave * 0.05, -1.2, 0, -60 },
	})
	for name, value in pose do
		out[name] = value
	end
end

-- Climbing: opposite hand and foot reach together. `phase` advances with vertical speed.
function Locomotion.climb(phase: number, out: { [string]: CFrame })
	local a, b = sin(phase * TAU), sin(phase * TAU + pi)
	local pose = Keys.solve({
		Hips = { -6, a * 6, a * 5, 0, 0.05, 0.28 },
		Torso = { -8, -a * 9, -a * 4 },
		Look = { 18, 0 },
		R = { { 0.18, 0.5 + a * 0.32, 0.62 } },
		L = { { -0.18, 0.5 + b * 0.32, 0.62 } },
		FR = { 0.08, 0.62 + b * 0.45, 0.72, 0, 24 },
		FL = { -0.08, 0.62 + a * 0.45, 0.72, 0, 24 },
	})
	for name, value in pose do
		out[name] = value
	end
end

-- Front crawl; `moving` blends toward treading water.
function Locomotion.swim(phase: number, moving: number, out: { [string]: CFrame })
	local cycle = phase * TAU
	local kick = sin(cycle * 2) * 0.35
	local rest = 1 - moving
	local function hand(angle: number, mirror: number): { { number } }
		return {
			{
				mirror * (0.35 + 0.45 * rest),
				sin(angle) * 0.7 * moving + (0.1 + 0.12 * sin(cycle * 2 + mirror)) * rest,
				cos(angle) * 0.85 * moving + 0.35 * rest,
			},
		}
	end
	local pose = Keys.solve({
		Hips = { -72 * moving - 6, 0, sin(cycle) * 10 * moving, 0, 0.35 * moving, 0 },
		Torso = { 4, 0, sin(cycle) * 8 * moving },
		Look = { 8, 0 },
		R = hand(cycle, 1),
		L = hand(cycle + pi, -1),
		FR = { 0.05, 1 * moving + 0.2 + kick * rest * 0.6, (-1.35 + 0.2) * moving + kick * rest, 0, -60 },
		FL = { -0.05, 1 * moving + 0.2 - kick * rest * 0.6, (-1.35 - 0.2) * moving - kick * rest, 0, -60 },
	})
	for name, value in pose do
		out[name] = value
	end
end

-- 0..1 twice per stride, spiking when a foot lands: drives footstep sounds.
function Locomotion.footfall(previous: number, current: number): boolean
	local function crossed(mark: number): boolean
		if previous <= current then
			return previous < mark and current >= mark
		end
		return previous < mark or current >= mark
	end
	return crossed(0.02) or crossed(0.52)
end

return Locomotion
