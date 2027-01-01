-- Casts every Flame ability with the real keys while somebody watches. See lib/Spells.
local Spells = require("../lib/Spells")

local test = Spells.boot()
Spells.school(test, "Flame")
Spells.transform(test, "PhoenixAscendant")
Spells.compare(test)
test.Other:healthy("the watcher")
test.World:finish()
