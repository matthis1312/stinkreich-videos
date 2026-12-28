-- Joining, choosing a school, fighting, loot, levelling, quests, death and saving.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3

local world = Harness.boot({ Regions = "FallenKingdom" })
local services = world.services
local ayla = world:join("Ayla")
world:check("profile loads", ayla:data() ~= nil)
world:check("no character before choosing", ayla.player.Character == nil)
local loot, quest, died, hurt = ayla:listen("Loot"), ayla:listen("QuestEvent"), ayla:listen("Died"), ayla:listen("Hurt")
local dialogue, enemyAction, hazard = ayla:listen("Dialogue"), ayla:listen("EnemyAction"), ayla:listen("Hazard")
world:check("spawns after choosing", ayla:spawn("Shadow"))
world:check("starter ability", ayla:data().Abilities.Levels[world:config("AbilityConfig").Starters.Shadow] == 1)
world:check("wears a weapon", ayla.player:GetAttribute("Weapon") == "RustedArmingSword")
local start = ayla:position()
world:check("stands at First Light", (start - world:config("WorldLayout").Start.Position).Magnitude < 8, start)
world:run(3)
world:check("does not fall", math.abs(ayla:position().Y - start.Y) < 1.5, `{start} -> {ayla:position()}`)
world:check("region is known", ayla.player:GetAttribute("Region") == "FallenKingdom")

-- Oriel offers the first quest
local oriel = services.DialogueService.Places.Oriel
world:check("Oriel is placed", oriel ~= nil)
ayla:teleport(oriel + Vector3.new(4, 3.2, 4))
world.emulator:trigger(ayla.client, world.workspace.NPCs.Oriel:FindFirstChildOfClass("ProximityPrompt"))
world:run(0.3)
world:check("dialogue opens", #dialogue == 1 and dialogue[1][1].Npc == "Oriel")
local node = dialogue[#dialogue][1]
world:check("offers the first quest", node.Quest == "TheFirstLight" and node.Choices[1].Kind == "Accept")
ayla:send("DialogueChoice", "Oriel", node.Node, 1)
world:run(0.3)
world:check("first quest runs", ayla:data().Quests.Active.TheFirstLight ~= nil)
world:check("dialogue closed", dialogue[#dialogue].n >= 0 and dialogue[#dialogue][1] == nil)

-- Waystone
local stone = world.workspace.InteractiveObjects.Waystone_FirstLight.Root
ayla:teleport(stone.Position + Vector3.new(6, 1, 0))
world.emulator:trigger(ayla.client, stone:FindFirstChildOfClass("ProximityPrompt"))
world:run(0.3)
world:check("waystone attuned", ayla:data().Unlocks.Waystones.FirstLight == true)
world:check("objective advanced", ayla:data().Quests.Active.TheFirstLight["1"] == 1)

-- First camp
ayla:teleport(Vector3.new(142, 96, 790))
world:run(4)
local enemy = world:enemyNear(ayla:position(), 90)
world:check("camp woke up", enemy ~= nil)
if enemy then
	world:check("enemy stands on the ground", math.abs(services.WorldService and enemy.Position.Y - world:shared("TerrainField").height(enemy.Position.X, enemy.Position.Z)) < 5, enemy.Position)
	local before = ayla:data().Xp + ayla:data().Level * 1000
	local clock = Harness.Emulator.Scheduler.now
	world:check("kills a Hollow Soldier", ayla:fight(enemy, 25))
	world:note(string.format("first kill took %.1fs, health %d/%d", Harness.Emulator.Scheduler.now - clock, ayla:state().Health, ayla:state().MaxHealth))
	world:run(0.5)
	world:check("xp was granted", ayla:data().Xp + ayla:data().Level * 1000 > before)
	world:check("loot was shown", #loot > 0)
	world:check("kill counted", (ayla:data().Quests.Active.TheFirstLight["2"] or 0) >= 1)
	world:check("enemy acted", #enemyAction > 0)
end
world:run(6)
world:check("enemies fight back", #hurt > 0)
world:check("telegraph or blow happened", #hurt + #hazard > 0)

-- Dying and coming back
world:server(function()
	services.CombatService.hurt(ayla.player, { Pure = 2 })
end)
world:run(0.5)
world:check("dies", ayla:living() == nil and #died == 1)
ayla:send("Respawn")
world:run(1)
world:check("not before the delay", ayla:living() == nil)
world:run(2)
ayla:send("Respawn")
world:run(3)
world:check("respawns", ayla:living() ~= nil)
world:check("at the last waystone", (ayla:position() - stone.Position).Magnitude < 20)

-- Saving
local gold = ayla:data().Gold
world.emulator:removePlayer(ayla.player)
world:run(3)
local again = world:join("Ayla")
world:check("progress survives a rejoin", again:data().School == "Shadow" and again:data().Gold == gold, `{again:data().School} {again:data().Gold}/{gold}`)
world:finish()
