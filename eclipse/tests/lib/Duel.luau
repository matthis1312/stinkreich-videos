--!nonstrict
--[[
	Duel
	A whole boss fight through the real client: the gate is opened with its key, the intro
	plays, every phase is fought with real clicks, and everything the player should see and
	hear about it is looked at.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode

local GEAR = {
	Aldric = { 12, "AshgateLongsword", "AshgateMail" },
	Cernwyn = { 22, "Crownfall", "WardensPlate" },
	Gorrath = { 32, "GlasswroughtSaber", "StagheartRegalia" },
	Seraphine = { 42, "DeepforgedColossus", "DeepforgedBulwark" },
	Nhal = { 52, "FirstLight", "SkybornVestments" },
}

-- Characters begin at First Light, so the kingdom is always built
local REGION = {
	Aldric = "FallenKingdom",
	Cernwyn = "FallenKingdom,CelestialForest",
	Gorrath = "FallenKingdom,ForgottenDepths",
	Seraphine = "FallenKingdom,SkyKingdom",
	Nhal = "FallenKingdom,VoidLands",
}

return function(id)
	local world = Harness.boot({ Place = "build/test.rbxl", Regions = REGION[id], Terrain = false, Client = true })
	local actor = world:join("Ayla", "Flame")
	local pilot = Pilot.new(world, actor)
	local check = function(label, ...)
		world:check(`{id}: {label}`, ...)
	end
	check("the client is ready", pilot:ready())
	local c, services = pilot.c, world.services
	actor:level(table.unpack(GEAR[id]))
	local config = world:config("BossConfig").Bosses[id]
	local arena = world:config("WorldLayout").Arenas[id]
	local fight = services.BossService.Fights[id]
	local I = c.Interface

	-- What the client tells the rest of the game
	local seen = { Cards = {}, Phases = {}, Moves = {}, Scenes = {}, Hazards = 0, Most = 0 }
	c.Cinematics.Card:Connect(function(card)
		if card then
			seen.Cards[card.Kind] = card.Title
		end
	end)
	c.Cinematics.Changed:Connect(function()
		if c.Cinematics.Playing then
			seen.Scenes[c.Cinematics.Playing] = true
		end
	end)
	c.Bosses.PhaseChanged:Connect(function(_, index)
		seen.Phases[index] = true
	end)

	-- There is no terrain in this test: something to stand on, outside and inside
	local function floor(center, x, z)
		world:server(function()
			local part = world.emulator.Instances.new("Part")
			part.Name = "TestFloor"
			part.Size = Vector3.new(x, 2, z)
			part.CFrame = roblox.CFrame.new(center - Vector3.new(0, 1.3, 0))
			part.Anchored = true
			part.Parent = world.workspace.Regions -- where creatures look for ground
		end)
	end
	floor(arena.Gate + arena.ExitFacing * 21, 40, 44)
	if id ~= "Aldric" then
		floor(arena.Center, arena.Radius * 2, arena.Radius * 2)
	end
	actor:teleport(arena.Gate + arena.ExitFacing * 14 + Vector3.new(0, 4, 0), -arena.ExitFacing)
	pilot:run(3)
	if c.Cinematics.Playing then -- a new region introduces itself first
		pilot:tap(K.Return)
		pilot:run(1.5)
	end
	actor:teleport(arena.Gate + arena.ExitFacing * 7 + Vector3.new(0, 3, 0), -arena.ExitFacing)
	pilot:run(0.5)
	local used, other = pilot:use()
	check("the gate has a prompt", used, other)
	world:run(1.5, function()
		return c.Bosses.Current ~= nil
	end)
	check("the fight begins for the player", c.Bosses.Current ~= nil and fight.State == "Intro", fight.State)
	pilot:run(1)
	check("the intro plays", seen.Scenes.Boss == true or c.Cinematics.Playing ~= nil, c.Cinematics.Playing)
	check("the giant stands there", c.Bosses.Current.Body ~= nil)
	pilot:run(3)
	check("its name is announced", seen.Cards.Boss == config.Name, seen.Cards.Boss)
	pilot:tap(K.Return)
	world:run(6, function()
		return fight.State == "Fighting"
	end)
	check("skipping starts the fight", fight.State == "Fighting", fight.State)
	pilot:run(1.5)
	check("the controls come back", not c.Input.Locked and not c.Cinematics.Playing, c.Cinematics.Playing)
	local bar = actor.client.player.PlayerGui.Hud.Root:FindFirstChild("BossBar", true)
	bar = bar and bar:FindFirstChild("Box", true)
	check("its health is on screen", bar ~= nil and bar.Visible)
	check("the music changes", c.Audio.Music.Intensity > 0.3 or c.Audio.Music.Scene ~= "World", c.Audio.Music.Intensity)

	local boss = fight.Boss
	local shown = c.Bosses.Current
	local original = c.Vfx.Pool.part
	local drawn = 0
	pilot:call(function()
		c.Vfx.Pool.part = function(...)
			drawn += 1
			return original(...)
		end
	end)
	-- Long enough for every phase; the player is kept alive and the boss is worn down in steps
	for _ = 1, 70 do
		if not boss.Alive then
			break
		end
		pilot:fight(boss, 1.2, { Immortal = true })
		if shown.Move then
			seen.Moves[shown.Move] = true
		end
		for _ in c.Hazards.Live do
			seen.Hazards += 1
		end
		seen.Most = math.max(seen.Most, c.Vfx.Pool.Live.Parts)
		if boss.Alive and fight.State == "Fighting" and not boss.Invulnerable then
			world:server(function()
				boss.Health = math.max(boss.Health - boss.MaxHealth * 0.035, 1)
			end)
		end
	end
	check("it falls", not boss.Alive, `{boss.Health}/{boss.MaxHealth}`)
	local phases = 0
	for _ in seen.Phases do
		phases += 1
	end
	check("every phase is announced", phases == #config.Phases - 1, phases)
	local moves = 0
	for _ in seen.Moves do
		moves += 1
	end
	check("it uses its moves on screen", moves >= 4, moves)
	check("dangers are drawn on the floor", seen.Hazards > 3, seen.Hazards)
	check("the fight is full of light", drawn > 60, drawn)
	world:note(`{id}: {moves} moves seen, {seen.Hazards} warnings, {drawn} effect parts, at most {seen.Most} at once`)
	pilot:run(3)
	check("victory is announced", seen.Cards.Victory ~= nil)
	pilot:run(8)
	check("the body is gone", shown.Body == nil)
	check("the bar leaves", not bar.Visible)
	check("the reward arrives on the client", c.State.get("Unlocks.Bosses." .. id) == 1)
	check("the controls are free", not c.Input.Locked, c.Cinematics.Playing)
	local left = 0
	for _ in c.Hazards.Live do
		left += 1
	end
	check("no danger is left on the floor", left == 0, left)
	check("no effect is left behind", c.Vfx.Pool.Live.Parts <= 40, c.Vfx.Pool.Live.Parts)
	check("the HUD is back", actor.client.player.PlayerGui.Hud.Enabled and I.Page == nil)
	pilot:healthy(id)
	world:finish()
end
