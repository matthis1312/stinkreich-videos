--[[
	A PC and a phone on one server, then a latecomer: they paint together, see each other's
	clothes, and everybody sees the same land.
]]
local roblox = require("@lune/roblox")
local Friends = require("../lib/Friends")
local Vector2, Vector3 = roblox.Vector2, roblox.Vector3

local party = Friends.open()
local world, Game = party.world, party.game
local ayla = party:join("Ayla")
local ben = party:join("Ben", { viewport = Vector2.new(844, 390), touch = true })

-- One thing, two brushes: the mouse throws red, the finger throws blue
local stall = party:pick(function(object)
	return object.District == "Village" and object.Hue == "Violet" and object.Kind == "Stall" and not object.Done
end)
for _, one in { ayla, ben } do
	one.actor:visit(stall)
	one.actor:fill()
end
world:check("the mouse paints its half", ayla.pilot:paint(ayla.c.Canvas.Objects[stall.Id], "Red"))
world:check("the friend sees half a mixture", not ben.c.Canvas.Objects[stall.Id].Done and ben.c.Canvas.Objects[stall.Id].Left.Red == 0)
world:check("the finger paints the other half", ben.pilot:paint(ben.c.Canvas.Objects[stall.Id], "Blue"))
world:run(0.6)
local a, b = ayla.actor:data(), ben.actor:data()
world:check("both are paid for a duet", stall.Done and a.Stats.Duet == 1 and b.Stats.Duet == 1, `{stall.Done} {a.Stats.Duet} {b.Stats.Duet}`)
world:check("and both read it", ayla.c.State.Data.Stats.Duet == 1 and ben.c.State.Data.Stats.Duet == 1)

-- What one puts on, the other one sees
world:server(function()
	for path, value in { ["Owned.Swift"] = true, ["Owned.Party"] = true, ["Owned.Daisy"] = true, ["Tintlings.Berry"] = true } do
		Game.DataManager.set(ben.actor.player, path, value)
	end
end)
ben.actor:send("Wear", "Brush", "Swift")
ben.actor:send("Wear", "Hat", "Party")
ben.actor:send("Wear", "Parasol", "Daisy")
ben.actor:send("Companion", "Berry")
world:run(0.8)
local there = party:seen(ayla, "Ben")
local outfit, pet = ayla.c.Pose.Outfits[there], ayla.c.Tintlings.All[there]
world:check("brush, hat and parasol of a friend", outfit and outfit.Brush and outfit.Brush.Id == "Swift" and outfit.Hat and outfit.Hat.Id == "Party" and outfit.Parasol and outfit.Parasol.Id == "Daisy")
world:check("and the companion", pet ~= nil and pet.Id == "Berry", pet and pet.Id)

-- A Blot that both cheer up
local at = ayla.actor:position()
local blot = world:server(Game.Blots.spawn, "Village", Vector3.new(at.X + 9, 10, at.Z + 4))
blot.Left = 2
world:run(0.4)
world:check("both see a Blot", ayla.c.Blots.All[blot.Id] ~= nil and ben.c.Blots.All[blot.Id] ~= nil)
ayla.actor:splash({ Id = blot.Id, Position = blot.Position }, "Red")
ben.actor:splash({ Id = blot.Id, Position = blot.Position }, "Yellow")
world:check("a Blot with two friends", a.Stats.Blot == 1 and b.Stats.Blot == 1, `{a.Stats.Blot} {b.Stats.Blot}`)
world:run(4)
world:check("gone from both screens", ayla.c.Blots.All[blot.Id] == nil and ben.c.Blots.All[blot.Id] == nil)

-- The land changes a lot, then somebody arrives
world:server(function()
	for index, object in Game.Canvas.List do
		if object.Done then
			continue
		elseif index % 3 == 0 then
			Game.Canvas.finish(object, nil)
		elseif index % 7 == 0 then
			for base, left in object.Left do
				if left > 0 then
					Game.Canvas.splash(object, base, ayla.actor.player)
					break
				end
			end
		end
	end
	Game.Districts.bloom("Meadow")
end)
world:run(4)
local cara = party:join("Cara")
world:run(3)
for name, one in { Ayla = ayla, Ben = ben, Cara = cara } do
	world:check(`{name} sees what the server knows`, party:wrong(one) == 0, party:wrong(one))
end
party:same("the latecomer sees the same land", ayla, cara)
party:same("and so does the phone", ayla, ben)
there = party:seen(cara, "Ben")
outfit = cara.c.Pose.Outfits[there]
world:check("the latecomer sees what Ben wears", outfit and outfit.Hat and outfit.Hat.Id == "Party")
world:check("Ayla sees the latecomer", ayla.c.Pose.Outfits[party:seen(ayla, "Cara")] ~= nil)
world:check("and that the meadow blooms", cara.client.dm:GetService("ReplicatedStorage").State.Meadow:GetAttribute("Mode") == "Bloom")
ayla.pilot:healthy("Ayla")
ben.pilot:healthy("Ben")
cara.pilot:healthy("Cara")
world:finish()
