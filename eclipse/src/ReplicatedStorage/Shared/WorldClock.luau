--!strict
--[[
	WorldClock
	Time of day derived from the shared server clock: every machine computes the same
	moment without any replication.

	A cycle lasts 24 minutes: ten of pale half-light under the Eclipse, ten of moonlit
	night, and two short twilights. At midnight the moon passes behind the black sun:
	the Eclipse Hour, two minutes of stronger enemies and better spoils.
]]

local Workspace = game:GetService("Workspace")

local WorldClock = {}

WorldClock.CycleSeconds = 1440
WorldClock.UmbraFrom = 23.2
WorldClock.UmbraTo = 24.8

-- Fraction of the cycle, and the hour reached at that point (hours run past 24)
local STAGES = {
	{ 0, 10.5 },
	{ 0.42, 13.5 },
	{ 0.5, 20 },
	{ 0.92, 28 },
	{ 1, 34.5 },
}

export type Moment = {
	Clock: number, -- 0..24, for Lighting.ClockTime
	Hour: number, -- 10.5..34.5, never wraps inside a cycle
	Day: number, -- 1 = full day, 0 = full night
	Umbra: number, -- 0..1 strength of the Eclipse Hour
	Cycle: number, -- cycle index, changes at dawn
}

local function smooth(alpha: number): number
	local a = math.clamp(alpha, 0, 1)
	return a * a * (3 - 2 * a)
end

function WorldClock.at(seconds: number): Moment
	local cycle = math.floor(seconds / WorldClock.CycleSeconds)
	local fraction = seconds / WorldClock.CycleSeconds - cycle
	local hour = 34.5
	for index = 1, #STAGES - 1 do
		local from, to = STAGES[index], STAGES[index + 1]
		if fraction < to[1] then
			hour = from[2] + (to[2] - from[2]) * (fraction - from[1]) / (to[1] - from[1])
			break
		end
	end
	local day = if hour < 20 then 1 - smooth((hour - 14) / 5) else smooth((hour - 29) / 4.5)
	local umbra = math.min(smooth((hour - WorldClock.UmbraFrom) / 0.25), smooth((WorldClock.UmbraTo - hour) / 0.25))
	return { Clock = hour % 24, Hour = hour, Day = day, Umbra = math.max(umbra, 0), Cycle = cycle }
end

function WorldClock.now(): Moment
	return WorldClock.at(Workspace:GetServerTimeNow() + (Workspace:GetAttribute("ClockOffset") or 0))
end

function WorldClock.isUmbra(): boolean
	return WorldClock.now().Umbra > 0.5
end

-- Seconds until the clock next reaches `hour` (10.5..34.5).
function WorldClock.secondsUntil(hour: number): number
	local fraction = 0
	for index = 1, #STAGES - 1 do
		local from, to = STAGES[index], STAGES[index + 1]
		if hour >= from[2] and hour <= to[2] then
			fraction = from[1] + (to[1] - from[1]) * (hour - from[2]) / (to[2] - from[2])
			break
		end
	end
	local now = Workspace:GetServerTimeNow() + (Workspace:GetAttribute("ClockOffset") or 0)
	local position = (now / WorldClock.CycleSeconds) % 1
	local remaining = fraction - position
	if remaining < 0 then
		remaining += 1
	end
	return remaining * WorldClock.CycleSeconds
end

return WorldClock
