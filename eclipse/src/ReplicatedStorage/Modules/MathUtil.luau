--!strict
-- Shared numeric helpers. Pure functions only; safe on server, client and in tests.

local MathUtil = {}

function MathUtil.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function MathUtil.clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

function MathUtil.inverseLerp(a: number, b: number, value: number): number
	if a == b then
		return 0
	end
	return math.clamp((value - a) / (b - a), 0, 1)
end

function MathUtil.remap(value: number, inA: number, inB: number, outA: number, outB: number): number
	return outA + (outB - outA) * MathUtil.inverseLerp(inA, inB, value)
end

function MathUtil.smoothstep(a: number, b: number, value: number): number
	local t = MathUtil.inverseLerp(a, b, value)
	return t * t * (3 - 2 * t)
end

-- Exponential smoothing factor that behaves identically at any frame rate.
function MathUtil.damp(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

-- Moves a value toward its goal at a rate that does not depend on the frame rate.
function MathUtil.approach(value: any, goal: any, rate: number, dt: number): any
	return value + (goal - value) * (1 - math.exp(-rate * dt))
end

-- Smallest signed difference between two angles in radians.
function MathUtil.angleDelta(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

function MathUtil.lerpAngle(from: number, to: number, t: number): number
	return from + MathUtil.angleDelta(from, to) * t
end

function MathUtil.flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function MathUtil.flatDistance(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Unit vector on the ground plane, or `fallback` when the input has no horizontal part.
function MathUtil.flatUnit(vector: Vector3, fallback: Vector3?): Vector3
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude < 1e-4 then
		return fallback or Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

function MathUtil.yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

function MathUtil.isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function MathUtil.quadBezier(a: any, b: any, c: any, t: number): any
	local u = 1 - t
	return a * (u * u) + b * (2 * u * t) + c * (t * t)
end

function MathUtil.catmullRom(p0: any, p1: any, p2: any, p3: any, t: number): any
	local t2 = t * t
	local t3 = t2 * t
	return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
end

-- Distance from (px, pz) to segment AB, plus the 0..1 position along it.
function MathUtil.segmentDistance2D(
	px: number,
	pz: number,
	ax: number,
	az: number,
	bx: number,
	bz: number
): (number, number)
	local dx, dz = bx - ax, bz - az
	local lengthSq = dx * dx + dz * dz
	local t = 0
	if lengthSq > 0 then
		t = math.clamp(((px - ax) * dx + (pz - az) * dz) / lengthSq, 0, 1)
	end
	local cx, cz = ax + dx * t - px, az + dz * t - pz
	return math.sqrt(cx * cx + cz * cz), t
end

function MathUtil.round(value: number, step: number?): number
	local s = step or 1
	return math.floor(value / s + 0.5) * s
end

-- 12345 -> "12.3K"; used by damage numbers and currency.
function MathUtil.abbreviate(value: number): string
	local n = math.abs(value)
	local sign = if value < 0 then "-" else ""
	if n < 10_000 then
		return sign .. tostring(math.floor(n + 0.5))
	elseif n < 1_000_000 then
		return sign .. string.format("%.1fK", n / 1_000)
	elseif n < 1_000_000_000 then
		return sign .. string.format("%.2fM", n / 1_000_000)
	end
	return sign .. string.format("%.2fB", n / 1_000_000_000)
end

return MathUtil
