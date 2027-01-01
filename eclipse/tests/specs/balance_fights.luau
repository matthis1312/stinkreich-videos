-- How long fights last with fitting gear, light attacks only: the slowest way to play.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3
local Scheduler = Harness.Emulator.Scheduler

local world = Harness.boot({ Regions = "FallenKingdom", Terrain = false })
local actor = world:join("Ayla", "Flame")
local FLOOR = Vector3.new(60, 200, 640)
world:server(function()
	local part = world.emulator.Instances.new("Part")
	part.Size = Vector3.new(200, 4, 200)
	part.CFrame = roblox.CFrame.new(FLOOR)
	part.Anchored = true
	part.Parent = world.workspace.Regions
end)
-- level, weapon, armor, enemies met there
local STAGES = {
	{ 1, "RustedArmingSword", "PilgrimWraps", { "HollowSoldier", "CorruptedWolf" } },
	{ 6, "RustedArmingSword", "PilgrimWraps", { "HollowSoldier", "FallenKnight" } },
	{ 10, "AshgateLongsword", "AshgateMail", { "HollowSoldier", "FallenKnight" } },
	{ 18, "Crownfall", "WardensPlate", { "ForgottenMage", "MossGuardian" } },
	{ 28, "GlasswroughtSaber", "StagheartRegalia", { "CrystalCrawler", "DeepSentinel" } },
	{ 38, "DeepforgedColossus", "DeepforgedBulwark", { "SkySentinel", "ArchiveEcho" } },
	{ 50, "FirstLight", "SkybornVestments", { "Nightshade", "VoidBeast" } },
}
for _, stage in STAGES do
	local level = stage[1]
	actor:level(level, stage[2], stage[3])
	world:server(function()
		-- Points spread the way most people do
		for _, name in { "Strength", "Defense", "Agility", "Energy", "CritPower" } do
			world.services.PlayerData.set(actor.player, "Attributes." .. name, math.floor((level - 1) * 3 / 5))
		end
		world.services.ProgressionService.refresh(actor.player)
	end)
	for _, id in stage[4] do
		local total, hurt, tries = 0, 0, 4
		local elite = world:config("EnemyConfig").get(id).Elite
		for _ = 1, tries do
			actor:teleport(FLOOR + Vector3.new(0, 5, 8), Vector3.new(0, 0, -1))
			local enemy = world:server(function()
				world.services.CombatService.restore(actor.player)
				return world.services.EnemyService.spawn(id, level, FLOOR + Vector3.new(0, 2, -3), {})
			end)
			local started = Scheduler.now
			local state = actor:state()
			local health = state.Health
			local lost = 0
			while enemy.Alive and Scheduler.now - started < 60 do
				actor:fight(enemy, 0.5)
				lost += math.max(health - state.Health, 0)
				state.Health = state.MaxHealth
				health = state.MaxHealth
			end
			total += Scheduler.now - started
			hurt += lost / state.MaxHealth
			world:run(0.5)
		end
		local seconds = total / tries
		world:note(string.format("level %2d %-15s %5.1f s, costs %3.0f%% of the health when nothing is dodged", level, id, seconds, hurt / tries * 100))
		local low, high = if elite then 8 else 2, if elite then 26 else 9
		world:check(`level {level} {id} lasts {low}-{high} s`, seconds >= low and seconds <= high, seconds)
	end
end
world:finish()
