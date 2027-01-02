--[[
	How much the client asks of the engine in every frame, on the lowest and the highest
	effects level, and whether anything piles up the longer somebody plays.
]]
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Meter = require("../lib/Meter")
local Pilot = require("../lib/Pilot")
local Enum, Vector3 = roblox.Enum, roblox.Vector3

local world = Harness.boot({ Client = true })
local Game = world.game
world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
local actor = world:join("Ayla")
local meter = Meter.new(world, actor.client)
local pilot = Pilot.new(world, actor)
pilot:play()

-- Moved or changed parts and interface properties per frame, new things per second
local LIMITS = { { Parts = 470, Wave = 1250 }, [3] = { Parts = 1250, Wave = 2500 } }
local function measure(label, limit, seconds)
	meter:start()
	world:run(seconds or 1.5)
	local use = meter:stop()
	world:check(`{label}: parts`, use.Parts <= limit, `{math.floor(use.Parts)} of {limit}`)
	world:check(`{label}: interface`, use.Gui <= 24, math.floor(use.Gui))
	world:check(`{label}: rays`, use.Rays <= 14, math.floor(use.Rays))
	world:note(string.format("%-34s %5.0f parts, %4.1f interface, %4.1f rays per frame, %3.0f new things and %5.0f bytes a second", label, use.Parts, use.Gui, use.Rays, use.Made, use.Bytes))
	return use
end
for _, quality in { 1, 3 } do
	local limit = LIMITS[quality]
	local name = if quality == 1 then "few effects" else "many effects"
	pilot:call(pilot.c.Settings.set, "Quality", quality)
	actor:teleport(Vector3.new(0, 14, 66))
	world:server(function()
		if Game.Districts.State.Village.Mode == "Bloom" then
			Game.Districts.turn("Village")
		end
		for _, object in Game.Canvas.List do
			if object.District == "Village" then
				Game.Canvas.clear(object, false)
			end
		end
	end)
	world:run(9)
	local use = measure(`{name}, grey village`, limit.Parts)
	world:check(`{name}: nothing is created while standing`, use.Made <= 4, use.Made)
	world:check(`{name}: nothing is sent while nothing happens`, use.Bytes < 500, use.Bytes)
	world:server(Game.Districts.bloom, "Village")
	measure(`{name}, a place blooms`, limit.Wave, 2.5)
	world:run(6)
	pilot:stick(0, -1)
	measure(`{name}, running through it`, limit.Parts)
	pilot:stick(0, 0)
	world:run(3)
	use = measure(`{name}, standing in it`, limit.Parts)
	world:check(`{name}: still nothing is created`, use.Made <= 4, use.Made)
end
pilot:call(pilot.c.Settings.set, "Quality", 2)

-- Half a minute of everything, twice: the second time must not leave more behind than the first
local function busy()
	for _, name in { "Atelier", "Sketchbook", "Tasks", "Map", "Settings" } do
		pilot:call(pilot.c.Interface.open, name)
		world:run(0.25)
		pilot:call(pilot.c.Interface.close)
		world:run(0.25)
	end
	local count = 0
	for _, object in Game.Canvas.List do
		if object.District == "Village" and count < 24 then
			count += 1
			world:server(Game.Canvas.clear, object, false)
			world:run(0.05)
			world:server(Game.Canvas.finish, object, nil)
			actor.client.dm:GetService("RunService")
			world:run(0.1)
		end
	end
	for _ = 1, 3 do
		local blot = world:server(Game.Blots.spawn, "Village", actor:position() + Vector3.new(10, -3, 0))
		world:run(0.5)
		world:server(Game.Blots.clear)
		local _ = blot
	end
	world:server(function()
		world:module("Net").fire(actor.player, "Notice", "Stamp", { Id = "First" })
		world:module("Net").fire(actor.player, "Notice", "Level", { Level = 3 })
	end)
	actor:fill()
	for _ = 1, 6 do
		pilot:tap(Enum.KeyCode.Q)
		pilot:tap(Enum.KeyCode.F, 0.1)
		pilot:tap(Enum.KeyCode.Space)
		world:run(0.4)
	end
	world:run(9)
end
busy()
local things, links = meter:holds()
busy()
local later, tied = meter:holds()
world:check("nothing piles up", later <= things + 20, `{things} -> {later} things`)
world:check("no connection is forgotten", tied <= links + 10, `{links} -> {tied} connections`)
world:note(`{later} things and {tied} connections on the client`)
pilot:healthy()
world:finish()
