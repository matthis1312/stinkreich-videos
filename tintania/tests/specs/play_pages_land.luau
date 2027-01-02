-- The torn pages of the village, the meadow and the hills, collected with running, jumping, gliding and the toys.
local Hunter = require("../lib/Hunter")
local Toybox = require("../lib/Toybox")

local set = Toybox.open()
local names = {}
for _, place in { "Village", "Meadow", "Hills" } do
	for index = 1, 4 do
		table.insert(names, place .. "_" .. index)
	end
end
Hunter.collect(set, names)
set.pilot:healthy()
set.world:finish()
