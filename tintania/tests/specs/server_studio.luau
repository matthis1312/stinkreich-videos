-- The place as a freshly downloaded file in Studio: nothing is published, nothing can be saved.
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Services = require("../../../eclipse/tests/emulator/Services")

local world = Harness.boot({
	Studio = true,
	Client = true,
	Before = function()
		Services.dataStoreDisabled = true
		Services.dataStoreThrowsOnGet = true
	end,
})
local actor = world:join("Player1")
local pilot = Pilot.new(world, actor)
world:check("the game opens without a store", actor:data() ~= nil and actor.player.__kicked == nil)
world:run(20, function()
	return actor.client.player:GetAttribute("Curtain") == true
end)
world:run(3)
world:check("and says that nothing is kept", pilot.c.State.Volatile == true and pilot:find("Title/Play") ~= nil)
local told = false
for _, node in actor.client.player.PlayerGui.Title:GetDescendants() do
	told = told or (node:IsA("TextLabel") and string.find(node.Text, "Saving is switched off") ~= nil)
end
world:check("in plain words on the title", told)
world:check("Play leads into the game", pilot:play())
actor:fill()
world:server(world.game.Rewards.give, actor.player, 50, 50, "Test")
world:run(3)
world:check("drops arrive as usual", pilot.c.State.Data.Drops == actor:data().Drops and actor:data().Drops >= 50)
local calls = #Services.dataStoreCalls
world:run(20)
world.emulator:removePlayer(actor.player)
world:run(2)
world:check("the store is left alone", #Services.dataStoreCalls == calls)

-- Studio with a published place, but without access to its store
Services.dataStoreThrowsOnGet = false
world:finish()
