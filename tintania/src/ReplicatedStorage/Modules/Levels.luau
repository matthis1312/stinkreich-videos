--!strict
-- How much experience a level takes. Early levels pass quickly, later ones stay reachable.
local Rules = require(script.Parent.Parent.Configurations.Rules)

local Levels = {}

-- From `level` to the next one
function Levels.need(level: number): number
	local step = level - 1
	return 60 + 40 * step + 6 * step * step
end

-- Adds experience: returns the new level, what is left over, and how many levels were gained
function Levels.add(level: number, xp: number, gain: number): (number, number, number)
	local from = level
	xp += gain
	while level < Rules.Levels and xp >= Levels.need(level) do
		xp -= Levels.need(level)
		level += 1
	end
	if level >= Rules.Levels then
		xp = math.min(xp, Levels.need(Rules.Levels))
	end
	return level, xp, level - from
end

return Levels
