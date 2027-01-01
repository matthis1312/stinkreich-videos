--!nonstrict
--[[
	Runs the real game with a real client and saves what its interface looks like:

		lune run tests/render/screens.luau <place> <out folder> <device> [screen,screen,...]

	device: pc, wide, tablet, phone, pad. The JSON files are drawn by ui.mjs.
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Emulator = require("../emulator/Emulator")
local Harness = require("../lib/Harness")
local Layout = require("../emulator/Layout")
local Pilot = require("../lib/Pilot")
local Ui = require("./ui")

local Enum, Vector2, Vector3 = roblox.Enum, roblox.Vector2, roblox.Vector3
local place, out, device, wanted = process.args[1], process.args[2], process.args[3] or "pc", process.args[4]

local DEVICES = {
	pc = { viewport = Vector2.new(1920, 1080) },
	wide = { viewport = Vector2.new(1366, 768) },
	pad = { viewport = Vector2.new(1920, 1080), gamepad = true },
	tablet = { viewport = Vector2.new(1180, 820), touch = true },
	phone = { viewport = Vector2.new(844, 390), touch = true, notch = 47 },
}
local only = nil
if wanted then
	only = {}
	for name in string.gmatch(wanted, "[^,]+") do
		only[name] = true
	end
end

local world = Harness.boot({ Place = place, Regions = "FallenKingdom", Terrain = false, Client = true })
local options = DEVICES[device]
local actor = world:join("Aster", nil, options)
if options.notch then
	Layout.notches[actor.client.dm] = options.notch
end
local pilot = Pilot.new(world, actor)
world:run(12, function()
	return pilot.c.Interface and pilot.c.Interface.Title and pilot.c.State.Data ~= nil
end)
world:run(2.5)

local function shot(name)
	if only and not only[name] then
		return
	end
	Ui.write(actor.client, `{out}/{device}_{name}.json`)
	print("saved", `{device}_{name}`)
end
local function call(callback, ...)
	return pilot:call(callback, ...)
end
local function need(...)
	if not only then
		return true
	end
	for _, name in { ... } do
		if only[name] then
			return true
		end
	end
	return false
end

local I = pilot.c.Interface
shot("title")
if need("path") then
	call(I.Views.Title.Show, "Path")
	world:run(0.8)
	shot("path")
end
if need("titleSettings") then
	call(I.Views.Title.Show, "Settings")
	world:run(0.5)
	shot("titleSettings")
end
call(I.Views.Title.Begin, "Shadow")
world:run(20, function()
	return pilot.c.Movement.Root ~= nil
end)
world:run(3.4)
shot("caption")
call(pilot.c.Cinematics.skip)
world:run(2.6)
shot("region")
world:run(5)
shot("hud")

-- A character with a few adventures behind it
actor:level(14, "Oathkeeper", nil)
world:server(function()
	local services = world.services
	local player = actor.player
	local config = world:config("ItemConfig")
	local count = 0
	for id, item in config.Items do
		if item.Level and item.Level <= 22 and item.Kind ~= "Key" then
			count += 1
			if count <= 34 then
				services.InventoryService.grant(player, id, if item.Kind == "Material" then 12 else 1)
			end
		end
	end
	services.InventoryService.giveGold(player, 4820)
end)
world:run(1)

if need("toasts") then
	world:run(6)
	call(function()
		local toasts = I.Views.Toasts
		toasts.Loot({ { Kind = "Gold", Count = 240 }, { Kind = "Xp", Count = 1250 } })
		local names = { "EclipseShard" }
		for id, item in world:config("ItemConfig").Items do
			if (item.Rarity == "Legendary" or item.Rarity == "Rare" or item.Rarity == "Epic") and #names < 4 and not names[item.Rarity] then
				names[item.Rarity] = true
				table.insert(names, id)
			end
		end
		for index, id in names do
			toasts.Loot({ { Kind = "Item", Id = id, Count = if index == 1 then 3 else 1 } })
		end
	end)
	world:run(1.5)
	shot("toasts")
end
if need("echo") then
	world:run(20, function()
		return I.Views.Toasts.Waiting() == 0
	end)
	world:run(6)
	call(I.Views.Toasts.Tell, { Kind = "Echo", Id = "K3" })
	world:run(1.6)
	shot("echo")
end
if need("fight", "bossCard", "bossPhase") then
	actor:teleport(Vector3.new(0, 76, 27), Vector3.new(0, 0, -1))
	world:run(1.5)
	local gate = world.emulator.dm:GetService("Workspace").InteractiveObjects:FindFirstChild("BossGate_Aldric")
	world.emulator:trigger(actor.client, gate.Root:FindFirstChildWhichIsA("ProximityPrompt"))
	world:run(4)
	shot("bossCard")
	world:run(12, function()
		return pilot.c.Cinematics.Playing == nil and I.Views.BossBar ~= nil
	end)
	world:run(3)
	shot("fight")
end
if need("Journal", "Echoes", "Deeds", "Titles", "Party") then
	world:server(function()
		local services = world.services
		local player = actor.player
		local data = services.PlayerData.data(player)
		for _, id in { "TheFirstLight", "EmbersOfAshgate" } do
			services.QuestService.start(player, id)
			services.QuestService.complete(player, id)
		end
		services.QuestService.start(player, "TheBridgeOfSighs")
		services.QuestService.start(player, "WhatTheFireKept")
		for _, id in { "K1", "K3", "K4", "F2" } do
			services.PlayerData.set(player, "Unlocks.Echoes." .. id, true)
		end
		for _, id in { "Kingsbane", "Lampwright" } do
			services.PlayerData.set(player, "Unlocks.Titles." .. id, true)
		end
		data.Stats.Kills = 163
		data.Stats.PerfectDodges = 31
	end)
	for index, name in { "Mirael", "Joro" } do
		local friend = world:join(name, index == 1 and "Flame" or "Arcane", { headless = true, userId = 700 + index })
		friend:level(9 + index)
		if index == 1 then
			friend:send("PartyInvite", actor.player.UserId)
			world:run(0.6)
			call(I.answer, tostring(friend.player.UserId), true)
		end
	end
	world:run(8)
end
for _, name in { "Character", "Skills", "Map", "Journal", "Party", "Settings", "Shop", "Forge", "Echoes", "Deeds", "Titles" } do
	if need(name) then
		if I.Page then
			call(I.close)
		end
		world:run(0.2)
		local sub = name == "Echoes" or name == "Deeds" or name == "Titles"
		call(I.open, if sub then "Journal" else name, if name == "Shop" then { Shop = "Bram", Npc = "Bram" } else { Npc = "Bram" })
		if sub then
			call(I.Views.Journal.Show, name)
		end
		world:run(1.6)
		shot(name)
	end
end
if need("MapWorld", "MapSky", "MapDepths", "MapStone") then
	world:server(function()
		local services = world.services
		local player = actor.player
		local layout = world:config("WorldLayout")
		for _, region in world:config("RegionConfig").Order do
			services.PlayerData.set(player, "Unlocks.Regions." .. region, true)
		end
		for _, stone in layout.Waystones do
			services.PlayerData.set(player, "Unlocks.Waystones." .. stone.Id, true)
		end
		for _, entry in layout.Landmarks do
			services.PlayerData.set(player, "Unlocks.Landmarks." .. entry.Id, true)
		end
		for boss in layout.Arenas do
			services.PlayerData.set(player, "Unlocks.Bosses." .. boss, 1)
		end
	end)
	world:run(1)
	if I.Page then
		call(I.close)
	end
	world:run(0.4)
	call(I.open, "Map")
	world:run(2.5)
	local map = I.Views.Map
	if need("MapStone") then
		call(map.Choose, "Waystone", "Ashgate")
		call(map.Zoom, 3.4)
		world:run(1.5)
		shot("MapStone")
	end
	call(map.Zoom, 1)
	world:run(1.5)
	shot("MapWorld")
	for _, layer in { "Sky", "Depths" } do
		call(map.Layer, layer)
		world:run(1.5)
		shot("Map" .. layer)
	end
end
if need("dialogue", "choices") then
	if I.Page then
		call(I.close)
	end
	local npc = world:config("NpcConfig").Npcs.Bram
	actor:teleport(npc.Position + Vector3.new(0, 1, 6), Vector3.new(0, 0, -1))
	world:run(1)
	world:server(function()
		world.services.DialogueService.open(actor.player, "Bram")
	end)
	world:run(1.4)
	shot("dialogue")
	for _ = 1, 8 do
		if not I.Views.Conversation.Choosing() then
			call(I.Views.Conversation.Advance)
			world:run(0.3)
		end
	end
	world:run(0.6)
	shot("choices")
	call(pilot.c.Dialogue.leave)
	world:run(0.5)
end
if need("death") then
	if I.Page then
		call(I.close)
	end
	world:server(function()
		world.services.CombatService.fell(actor.player)
	end)
	world:run(3.2)
	shot("death")
end
pilot:healthy("client is healthy")
world:finish()
