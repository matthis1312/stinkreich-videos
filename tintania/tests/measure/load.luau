--[[
	What the client asks of the engine in typical moments, per frame, on each effects level.
		PLACE=build/test.rbxl lune run tests/measure/load.luau 3 [detail]
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Meter = require("../lib/Meter")
local Pilot = require("../lib/Pilot")
local Vector3 = roblox.Vector3

local quality, detail = tonumber(process.args[1]) or 3, process.args[2] == "detail"
local world = Harness.boot({ Client = true })
world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
local actor = world:join("Ayla")
local meter = Meter.new(world, actor.client)
local pilot = Pilot.new(world, actor)
pilot:play()
pilot:call(pilot.c.Settings.set, "Quality", quality)
world:run(3)
local function measure(label, seconds, before)
	if before then
		before()
	end
	meter:start(detail)
	world:run(seconds)
	local use = meter:stop()
	print(string.format("Q%d %-28s parts %6.1f  gui %5.1f  other %5.1f  rays %4.1f  made %5.1f/s  net %5.1f events %7.0f B/s", quality, label, use.Parts, use.Gui, use.Other, use.Rays, use.Made, use.Events, use.Bytes))
	if detail then
		print(meter:top(14))
		print(meter:top(8, "NEW"))
	end
	return use
end
measure("grey village, standing", 2)
measure("grey village, running", 2, function() pilot:stick(0, -1) end)
pilot:stick(0, 0)
world:server(function()
	for _, name in { "Village", "Meadow", "Bay", "Hills", "Isles" } do
		world.game.Districts.bloom(name)
	end
end)
measure("the wave of a bloom", 3)
world:run(9)
measure("painted village, standing", 2)
measure("painted village, running", 2, function() pilot:stick(0, -1) end)
pilot:stick(0, 0)
for _, place in { "Meadow", "Bay", "Hills", "Isles" } do
	measure("painted " .. place, 2, function()
		actor:teleport(world.game.PlayerManager.Arrivals[place].Position + Vector3.new(0, 4, 0))
		world:run(2.5)
	end)
end
world:config("Rules").GreatBlot.Warning = 1
world:config("Rules").Blot.Most = { 4, 4, 4, 4 }
measure("the Great Blot", 4, function()
	actor:teleport(Vector3.new(4, 14, 36))
	world:server(function()
		world.game.Districts.turn("Village")
		world.game.GreatBlot.wake()
	end)
	world:run(8)
end)
