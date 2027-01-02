--[[
	How long does one person alone need to make a place bloom? A bot with the given reaction
	time plays through real input while the Blots do what they always do.

		PLACE=build/test.rbxl lune run tests/measure/solo.luau [reaction seconds] [limit seconds]
]]
local process = require("@lune/process")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Bot = require("../lib/Bot")

local react, limit = tonumber(process.args[1]) or 0.6, tonumber(process.args[2]) or 1200
local world = Harness.boot({ Client = true })
local actor = world:join("Ayla")
local pilot = Pilot.new(world, actor)
pilot:play()
local bot = Bot.new(pilot, { React = react })
local Game = world.game
local state = Game.Districts.State.Village
local start = world:now()
local lost, seen = 0, {}
local nextNote = 60
for _, id in { "Fill", "First", "Quill", "Talk" } do
	bot:story(id, 200)
end
while state.Mode == "Paint" and world:now() - start < limit do
	local blot, far = pilot.c.Blots.nearest(pilot:position(), nil)
	for id in Game.Blots.All do
		seen[id] = true
	end
	-- Somebody who sees a Blot close by plays with it
	if blot and far and far < 45 and bot:pots().Red + bot:pots().Yellow + bot:pots().Blue > 3 then
		bot:blot()
	end
	local object = bot:grey(function(object)
		return not object.Gateway
	end) or bot:grey()
	if object then
		if not bot:paint(object, 40) then
			lost += 1
		end
	else
		pilot:run(1)
	end
	if world:now() - start > nextNote then
		print(string.format("%5.0f s  %d of %d things, %d Blots so far", world:now() - start, state.Done, state.Total, (function() local n = 0 for _ in seen do n += 1 end return n end)()))
		nextNote += 60
	end
end
local data = actor:data()
print(string.format("reaction %.1f s: %s after %.0f s; %d friends, level %d, %d drops, %d tries without success", react, state.Mode, world:now() - start, data.Stats.Blot, data.Level, data.Drops, lost))
process.exit(0)
