-- One person plays the beginning with real input: from the title to another place.
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Bot = require("../lib/Bot")

local world = Harness.boot({ Client = true })
local actor = world:join("Ayla")
local pilot = Pilot.new(world, actor)
world:check("Play leads into the game", pilot:play())
local bot = Bot.new(pilot)
local data = actor:data()
local start = world:now()
for _, id in { "Fill", "First", "Quill", "Talk", "Ten", "Way", "Visit" } do
	world:check(`the arrow leads through "{id}"`, bot:story(id, 120), `{world:now() - start} s, step {data.Story.Step}`)
end
world:note(string.format("seven steps in %.0f s", world:now() - start))
world:check("is somewhere else now", actor.player:GetAttribute("District") ~= "Village", actor.player:GetAttribute("District"))
world:check("was paid on the way", data.Drops > 150 and data.Level > 1, `{data.Drops} drops, level {data.Level}`)
world:check("client and server agree on the drops", pilot.c.State.get("Drops") == data.Drops, `{pilot.c.State.get("Drops")} {data.Drops}`)
local same = true
for base, count in { Red = actor:hand().Red, Yellow = actor:hand().Yellow, Blue = actor:hand().Blue } do
	same = same and pilot.c.State.Pots[base] == count
end
world:check("and on the pots", same)
pilot:healthy()
world:finish()
