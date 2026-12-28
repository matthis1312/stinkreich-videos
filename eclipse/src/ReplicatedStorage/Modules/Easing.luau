--!strict
-- Easing curves for procedural animation, VFX and camera work (t in 0..1).

local Easing = {}

function Easing.Linear(t: number): number
	return t
end
function Easing.InQuad(t: number): number
	return t * t
end
function Easing.OutQuad(t: number): number
	return 1 - (1 - t) * (1 - t)
end
function Easing.InOutQuad(t: number): number
	return if t < 0.5 then 2 * t * t else 1 - (-2 * t + 2) ^ 2 / 2
end
function Easing.InCubic(t: number): number
	return t * t * t
end
function Easing.OutCubic(t: number): number
	return 1 - (1 - t) ^ 3
end
function Easing.InOutCubic(t: number): number
	return if t < 0.5 then 4 * t * t * t else 1 - (-2 * t + 2) ^ 3 / 2
end
function Easing.OutQuart(t: number): number
	return 1 - (1 - t) ^ 4
end
function Easing.InQuart(t: number): number
	return t * t * t * t
end
function Easing.OutExpo(t: number): number
	return if t >= 1 then 1 else 1 - 2 ^ (-10 * t)
end
function Easing.InExpo(t: number): number
	return if t <= 0 then 0 else 2 ^ (10 * t - 10)
end
function Easing.InOutSine(t: number): number
	return -(math.cos(math.pi * t) - 1) / 2
end
function Easing.OutBack(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end
function Easing.InBack(t: number): number
	local c1 = 1.70158
	return (c1 + 1) * t * t * t - c1 * t * t
end
function Easing.OutElastic(t: number): number
	if t <= 0 then
		return 0
	elseif t >= 1 then
		return 1
	end
	return 2 ^ (-10 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi / 3)) + 1
end
-- Holds the start value, then snaps: ideal for wind-ups that release suddenly.
function Easing.Snap(t: number): number
	return if t < 0.65 then 0.12 * (t / 0.65) else 0.12 + 0.88 * Easing.OutCubic((t - 0.65) / 0.35)
end

return Easing
