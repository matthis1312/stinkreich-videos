-- Somebody has to go in the middle of it, the others go on: painting, and the Great Blot.
local roblox = require("@lune/roblox")
local Friends = require("../lib/Friends")
local Vector3 = roblox.Vector3

local party = Friends.open()
local world, Game = party.world, party.game
local ayla, cara = party:join("Ayla"), party:join("Cara")
local ben = world:join("Ben", { headless = true })
local a, c = ayla.actor:data(), cara.actor:data()

-- Ben begins something and leaves
local house = party:pick(function(object)
	return object.District == "Village" and not object.Done and (object.Left.Red or 0) > 0 and (object.Left.Blue or 0) > 0 and object.Kind ~= "Villager"
end)
for _, actor in { ayla.actor, ben } do
	actor:visit(house)
	actor:fill()
end
local function traces()
	local count = 0
	for _, list in { ayla.c.Pose.Outfits, ayla.c.Tintlings.All } do
		for player in list do
			count += if player.Name == "Ben" then 1 else 0
		end
	end
	return count
end
world:check("Ben is there with brush and companion", traces() == 2, traces())
ben:splash(house, "Blue")
world.emulator:removePlayer(ben.player)
world:run(0.5)
world:check("nothing of his stays behind", traces() == 0, traces())
ayla.actor:finishThing(house)
world:run(0.5)
world:check("the others finish what he has begun", house.Done and a.Stats.Thing == 1 and a.Stats.Duet == 0, `{house.Done} {a.Stats.Thing} {a.Stats.Duet}`)

-- The Great Blot with the two who stay
ayla.actor:teleport(Vector3.new(4, 14, 36))
cara.actor:teleport(Vector3.new(-4, 14, 36))
world:config("Rules").GreatBlot.Warning = 3
world:server(Game.GreatBlot.wake)
world:run(1)
world:check("both hear the inkwell bubble", ayla.c.GreatBlot.Mode == "Warning" and cara.c.GreatBlot.Mode == "Warning")
world:run(6, function()
	return Game.GreatBlot.state() ~= nil
end)
world:run(0.6)
world:check("both stand before the same giant", ayla.c.GreatBlot.Mode == "Fight" and cara.c.GreatBlot.Mode == "Fight" and ayla.c.GreatBlot.Hue == cara.c.GreatBlot.Hue, `{ayla.c.GreatBlot.Mode} {cara.c.GreatBlot.Mode}`)
for _ = 1, 90 do
	local fight = Game.GreatBlot.state()
	if not fight then
		break
	end
	for _, painter in { ayla.actor, cara.actor } do
		painter:fill()
		for base, missing in table.clone(fight.Left) do
			if missing > 0 then
				painter:splash({ Id = "GreatBlot", Position = Vector3.new(0, 26, 0) }, base, 0.2)
				break
			end
		end
	end
end
world:run(1)
world:check("two together make it laugh", a.Stats.Great == 1 and c.Stats.Great == 1, `{a.Stats.Great} {c.Stats.Great}`)
world:check("both see it laugh", ayla.c.GreatBlot.Mode == "Won" and cara.c.GreatBlot.Mode == "Won", `{ayla.c.GreatBlot.Mode} {cara.c.GreatBlot.Mode}`)
world:run(10)
world:check("the village blooms on both screens", party:wrong(ayla) == 0 and party:wrong(cara) == 0, `{party:wrong(ayla)} {party:wrong(cara)}`)
party:same("in the same colours", ayla, cara)
ayla.pilot:healthy("Ayla")
cara.pilot:healthy("Cara")
world:finish()
