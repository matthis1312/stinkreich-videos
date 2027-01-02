-- Every toy of the bay and the isles, used with the real movement code.
local Toybox = require("../lib/Toybox")

local set = Toybox.open()
Toybox.try(set, { "Bay", "Isles" })
local world, pilot = set.world, set.pilot
pilot:healthy()
world:finish()
