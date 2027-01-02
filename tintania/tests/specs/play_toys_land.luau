-- Every toy of the village, the meadow and the hills, used with the real movement code.
local roblox = require("@lune/roblox")
local Toybox = require("../lib/Toybox")
local Vector3 = roblox.Vector3

local set = Toybox.open()
local world, actor, pilot = set.world, set.actor, set.pilot
local C = pilot.c
Toybox.try(set, { "Village", "Meadow", "Hills" })

-- The sea only washes the brush
actor:teleport(Vector3.new(0, 14, 90))
world:run(0.5)
actor:teleport(Vector3.new(-160, 6, 160))
world:run(3)
world:check("falling into the sea brings nobody to harm", pilot:position().Y > 2 and C.Movement.Humanoid.Health > 0, pilot:position())
pilot:healthy()
world:finish()
