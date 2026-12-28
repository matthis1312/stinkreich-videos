-- Every boss: entering the arena, intro, all phases and moves, defeat, rewards, reset.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3
local Scheduler = Harness.Emulator.Scheduler

local GEAR = {
	Aldric = { 10, "AshgateLongsword", "AshgateMail" },
	Cernwyn = { 20, "Crownfall", "WardensPlate" },
	Gorrath = { 30, "GlasswroughtSaber", "StagheartRegalia" },
	Seraphine = { 40, "DeepforgedColossus", "DeepforgedBulwark" },
	Nhal = { 50, "FirstLight", "SkybornVestments" },
}

local world = Harness.boot({})
local services = world.services
local BossConfig = world:config("BossConfig")
local WorldLayout = world:config("WorldLayout")
local actor = world:join("Ayla", "Flame")
local events, hazards = actor:listen("BossEvent"), actor:listen("Hazard")

for _, id in BossConfig.Order do
	local boss, arena = BossConfig.Bosses[id], WorldLayout.Arenas[id]
	local fight = services.BossService.Fights[id]
	actor:level(table.unpack(GEAR[id]))
	table.clear(events)
	table.clear(hazards)
	local gate = world.workspace.InteractiveObjects:FindFirstChild("BossGate_" .. id)
	world:check(id .. ": has a gate", gate ~= nil)
	actor:teleport(arena.Gate + arena.ExitFacing * 8 + Vector3.new(0, 4, 0))
	world.emulator:trigger(actor.client, gate.Root:FindFirstChildOfClass("ProximityPrompt"))
	world:run(0.6)
	world:check(id .. ": intro begins", fight.State == "Intro" and events[1] and events[1][2] == "Intro")
	world:check(id .. ": player is inside", (actor:position() - arena.Center).Magnitude < arena.Radius + 4, actor:position())
	world:run(8, function()
		return fight.State == "Fighting"
	end)
	world:check(id .. ": fight starts", fight.State == "Fighting")
	local started = Scheduler.now
	local damageTaken, lowest = 0, 1
	local seen = {}
	-- Keep fighting on level; health is refilled so the whole script of the fight plays out
	local target = fight.Boss
	local before = actor:state().Hits
	actor:state().Taken = 0.02 -- the bot never dodges
	local won = false
	for index = 1, 60 do
		if not actor:living() then
			break
		end
		local health = actor:state().Health
		won = actor:fight(target, 5, { Immortal = true })
		if actor:living() then
			lowest = math.min(lowest, actor:state().Health / actor:state().MaxHealth)
			damageTaken += math.max(health - actor:state().Health, 0)
			actor:state().Health = actor:state().MaxHealth
		end
		if won then
			break
		end
		-- Backing off now and then lets it use its long-range moves
		if index % 3 == 0 and actor:living() then
			actor:teleport(arena.Center + Vector3.new(math.cos(index) * arena.Radius * 0.7, 4, math.sin(index) * arena.Radius * 0.7))
			world:run(2.2)
		end
		if actor:living() then
			actor:state().Health = actor:state().MaxHealth
		end
	end
	local kinds = {}
	for _, event in events do
		if event[2] == "Move" then
			seen[event[3]] = true
		end
		kinds[event[2]] = (kinds[event[2]] or 0) + 1
	end
	local missing = {}
	for _, phase in boss.Phases do
		for move in phase.Moves do
			if not seen[move] then
				table.insert(missing, move)
			end
		end
	end
	world:check(id .. ": defeated", won, `health {target.Health}/{target.MaxHealth}, player alive {actor:living() ~= nil}`)
	world:check(id .. ": went through every phase", (kinds.Phase or 0) == #boss.Phases - 1, kinds.Phase)
	world:note(string.format("%s took %.0fs, staggered %d times, player hit %d times, unused moves: %s", id, Scheduler.now - started, kinds.Stagger or 0, actor:state().Hits - before, table.concat(missing, " ")))
	world:check(id .. ": warned about attacks", #hazards > 10)
	world:run(4)
	local data = actor:data()
	world:check(id .. ": victory is recorded", (data.Unlocks.Bosses[id] or 0) == 1)
	world:check(id .. ": title", data.Unlocks.Titles[boss.TitleUnlock] == true)
	world:check(id .. ": form unlocked", next(data.Unlocks.Forms) ~= nil)
	world:run(5)
	world:check(id .. ": gate opens", gate:GetAttribute("State") == "Open" and gate.CanCollide == false)
	-- Leaving lets it come back
	actor:teleport(arena.Gate + arena.ExitFacing * 40 + Vector3.new(0, 6, 0))
	world:server(function()
		services.CombatService.restore(actor.player)
	end)
	world:run(46, function()
		return fight.State == "Idle"
	end)
	world:check(id .. ": can be fought again", fight.State == "Idle" and gate:GetAttribute("State") == "Closed", fight.State)
end

-- Dying in the arena resets the fight
local arena = WorldLayout.Arenas.Aldric
local fight = services.BossService.Fights.Aldric
actor:teleport(arena.Center + Vector3.new(0, 4, 30))
world:run(1)
world:check("walking in starts the fight as well", fight.State == "Intro", fight.State)
world:run(4)
world:server(function()
	services.CombatService.hurt(actor.player, { Pure = 5 })
end)
world:run(6)
world:check("the arena resets when everybody is dead", fight.State == "Idle" and #world.workspace.Bosses:GetChildren() == 0, fight.State)
world:check("no enemies are left behind", world:enemyNear(arena.Center, 40, "HollowSoldier") == nil)
world:finish()
