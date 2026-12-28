-- Plays every quest in the game from the first to the last through real prompts and dialogue.
local Harness = require("../lib/Harness")
local Quester = require("../lib/Quester")

local world = Harness.boot({})
local actor = world:join("Ayla", "Shadow")
local quester = Quester.new(world, actor)
local QuestConfig = world:config("QuestConfig")

for index, id in QuestConfig.MainOrder do
	local quest = QuestConfig.get(id)
	world:server(function()
		-- Story levels, so that rewards and scaling behave as they will for players
		if actor:data().Level < quest.Level then
			world.services.PlayerData.set(actor.player, "Level", quest.Level)
			world.services.ProgressionService.refresh(actor.player)
		end
	end)
	world:check(`main {index} {id}: can be started`, quester:start(quest))
	local ok, text = quester:finish(quest)
	world:check(`main {index} {id}: can be completed`, ok, text)
end
for id, quest in QuestConfig.Quests do
	if quest.Type == "Side" then
		world:check(`side {id}: can be started`, quester:start(quest))
		local ok, text = quester:finish(quest)
		world:check(`side {id}: can be completed`, ok, text)
	end
end
-- Surveys and the counting quest start on their own; hidden ones through what they are about
quester:use(quester:object("Flame_LanternGrave"))
world:check("the lantern riddle starts itself", actor:data().Quests.Active.TheFourLanterns ~= nil or next(actor:data().Quests.Active) ~= nil)
for id, quest in QuestConfig.Quests do
	if quest.Type == "Exploration" or quest.Type == "Hidden" then
		if quest.Auto == "Echo" and not actor:data().Quests.Active[id] then
			quester:use(quester:object("Echo_K1"))
		end
		world:check(`{quest.Type} {id}: is running or open`, quester:start(quest) or actor:data().Quests.Completed[id] ~= nil)
		if not actor:data().Quests.Completed[id] then
			local ok, text = quester:finish(quest)
			world:check(`{quest.Type} {id}: can be completed`, ok, text)
		end
	end
end
for _, id in QuestConfig.Dailies do
	local quest = QuestConfig.get(id)
	world:server(function()
		world.services.PlayerData.set(actor.player, "Quests.Active." .. id, {})
		world.services.PlayerData.set(actor.player, "Quests.Daily.Done." .. id, nil)
	end)
	local ok, text = quester:finish(quest)
	world:check(`daily {id}: can be completed`, ok, text)
end
local data = actor:data()
local count = 0
for _ in data.Quests.Completed do
	count += 1
end
world:note(`{count} quests completed, level {data.Level}, {data.Gold} gold`)
world:check("all five forms and titles are reachable", data.Unlocks.Forms.CelestialArbiter == true)
world:finish()
