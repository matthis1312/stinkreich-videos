-- The client starts, draws the world, shows the title and lets the player in.
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")

local world = Harness.boot({ Client = true })
local actor = world:join("Ayla")
local pilot = Pilot.new(world, actor)
world:check("every controller was loaded", pilot.c.Interface ~= nil and pilot.c.Fx ~= nil)
world:run(25, function()
	return actor.client.player:GetAttribute("Ready") == true
end)
world:check("the world has been drawn", actor.client.player:GetAttribute("Ready") == true)
world:note(`ready after {string.format("%.1f", world:now() - 100)} s`)
world:check("the title screen is up", pilot.c.Interface.Title and pilot:find("Title/Play") ~= nil)
world:check("Play leads into the game", pilot:play())
world:run(2)
for _, name in { "Status", "Tracker", "Place", "Pots", "Hints", "Buttons", "GreatBlot", "Signs", "Numbers", "Touch", "Dialogue", "Toasts", "Banner" } do
	world:check(`{name} is there`, pilot.c.Interface.Views[name] ~= nil)
end
pilot:healthy()
world:finish()
