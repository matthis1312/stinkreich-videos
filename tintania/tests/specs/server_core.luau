-- Joining, springs, splashes, rewards, the first steps of the story, saving.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3

local world = Harness.boot()
local Game = world.game
world:check("all things are registered", #Game.Canvas.List > 200, #Game.Canvas.List)
local actor = world:join("Ayla")
local data = actor:data()
world:check("profile is there", data ~= nil and data.Level == 1)
world:check("stands in the village", actor:position().Y > 9 and actor.player:GetAttribute("District") == "Village", `{actor:position()} {actor.player:GetAttribute("District")}`)
world:check("starts with empty pots", actor:hand().Red == 0 and actor:hand().Blue == 0)

-- Springs
local painted = actor:listen("Painted")
local target
for _, object in Game.Canvas.List do
	if object.Kind == "Villager" and object.Villager == "Quill" then
		target = object
	end
end
actor:visit(target)
actor:splash(target, "Red")
world:check("an empty pot paints nothing", painted[1] and painted[1][2] == "Empty", painted[1] and painted[1][2])
for _, spring in Game.Painting.Springs do
	if spring.Model:GetAttribute("District") == "Village" then
		actor:teleport(spring.Position + Vector3.new(0, 4, 8))
		world:run(2)
		world:check(`{spring.Base} spring fills the pot`, actor:hand()[spring.Base] == 12, actor:hand()[spring.Base])
	end
end
world:check("story went on", data.Story.Step == 2, data.Story.Step)

-- A splash from far away, a wrong colour, the right ones
actor:teleport(Vector3.new(0, 14, 110))
actor:splash(target, "Red")
world:check("too far", painted[#painted][2] == "Far", painted[#painted][2])
actor:visit(target)
actor:splash(target, "Yellow")
world:check("wrong colour is refused", painted[#painted][2] == "No" and actor:hand().Yellow == 12, painted[#painted][2])
actor:splash(target, "Red")
world:check("red lands", painted[#painted][2] == "Hit" and actor:hand().Red == 11 and target.Left.Red == 0, painted[#painted][2])
world:check("not finished with one colour", not target.Done and target.Model:GetAttribute("Done") == false)
actor:splash(target, "Red")
world:check("red twice is refused", painted[#painted][2] == "No")
actor:splash(target, "Blue")
world:check("violet is finished", target.Done and target.Model:GetAttribute("Done") == true)
world:check("was paid", data.Drops > 0 and data.Xp > 0, `{data.Drops} {data.Xp}`)
world:check("counted", data.Stats.Thing == 1 and data.Stats.Splash == 2)
world:check("stamp for the first thing", data.Stamps.First == true)
world:check("story reached the talk", data.Story.Step == 4 or data.Story.Step == 3, data.Story.Step)
world:run(4)
world:check("Quill step is skipped when he is painted", data.Story.Step == 4, data.Story.Step)
actor:send("Talk", "Quill")
world:run(0.5)
world:check("talked", data.Story.Step == 5, data.Story.Step)
world:check("progress of the village", world.storage.State.Village:GetAttribute("Progress") > 0)

-- Too fast
local before = #painted
for _ = 1, 4 do
	actor.number += 1
	actor:send("Splash", actor.number, nil, "Red", actor:position())
end
world:run(0.5)
local slow = 0
for index = before + 1, #painted do
	slow += if painted[index][2] == "Slow" then 1 else 0
end
world:check("the cooldown counts", slow >= 2, slow)

-- Saving
local drops = data.Drops
world.emulator:removePlayer(actor.player)
world:run(3)
local again = world:join("Ayla")
world:check("profile was saved", again:data().Drops == drops and again:data().Story.Step == 5, `{again:data().Drops} {drops}`)
world:check("comes back with full pots", again:hand().Red == 12)
world:finish()
