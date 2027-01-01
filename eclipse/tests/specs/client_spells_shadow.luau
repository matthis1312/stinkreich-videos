-- Casts every Shadow ability with the real keys while somebody watches. See lib/Spells.
local Spells = require("../lib/Spells")

local test = Spells.boot()
Spells.school(test, "Shadow")
Spells.transform(test, "UmbralSovereign")
Spells.compare(test)
test.Other:healthy("the watcher")
test.World:finish()
