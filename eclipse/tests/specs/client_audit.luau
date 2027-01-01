--!nonstrict
--[[
	Opens every page on one kind of device and looks for what people would stumble on:
	buttons that something lies over, buttons too small for a finger, writing that overlaps.

		lune run tests/specs/client_audit.luau phone
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Hits = require("../emulator/Hits")
local Layout = require("../emulator/Layout")
local Pilot = require("../lib/Pilot")

local Vector2, Vector3 = roblox.Vector2, roblox.Vector3

local DEVICES = {
	pc = { viewport = Vector2.new(1920, 1080) },
	small = { viewport = Vector2.new(1280, 720) },
	pad = { viewport = Vector2.new(1920, 1080), gamepad = true },
	tablet = { viewport = Vector2.new(1180, 820), touch = true },
	phone = { viewport = Vector2.new(844, 390), touch = true, notch = 47 },
}
local names = if process.args[1] then { process.args[1] } else { "pc", "phone", "tablet" }

local world = Harness.boot({ Place = "build/test.rbxl", Regions = "FallenKingdom", Terrain = false, Client = true })
for index, device in names do
	local options = table.clone(DEVICES[device])
	options.userId = 900 + index
	local actor = world:join("Auditor" .. device, nil, options)
	if options.notch then
		Layout.notches[actor.client.dm] = options.notch
	end
	local pilot = Pilot.new(world, actor)
	local I = nil
	world:run(14, function()
		I = pilot.c.Interface
		return I and I.Title and pilot.c.State.Data ~= nil
	end)
	world:run(2.5)
	local function look(label, layer, ignore)
		local complaints = Hits.audit(actor.client, { Layer = layer, Touch = options.touch, Ignore = ignore })
		local unique, count = {}, 0
		for _, text in complaints do
			if not unique[text] then
				unique[text] = true
				count += 1
				if count <= (tonumber(process.env.SHOW) or 8) then
					world:note(`{device} {label}: {text}`)
				end
			end
		end
		world:check(`{device}: {label} can be read and used`, count == 0, `{count} complaints`)
	end
	look("title", "Title")
	pilot:call(I.Views.Title.Show, "Path")
	world:run(0.8)
	look("the choice of path", "Title")
	pilot:call(I.Views.Title.Begin, "Flame")
	world:run(20, function()
		return pilot.c.Movement.Root ~= nil
	end)
	world:run(3)
	pilot:call(pilot.c.Cinematics.skip)
	world:run(9)
	look("the fight screen", "Hud")
	if options.touch then
		look("the touch controls", "Touch")
	end
	actor:level(34, "Oathkeeper", nil)
	world:server(function()
		local services = world.services
		local count = 0
		for id, item in world:config("ItemConfig").Items do
			if item.Kind ~= "Key" and count < 46 then
				count += 1
				services.InventoryService.grant(actor.player, id, if item.Kind == "Material" then 340 else 1, true)
			end
		end
		services.InventoryService.giveGold(actor.player, 1284820)
		for _, id in { "TheFirstLight", "EmbersOfAshgate" } do
			services.QuestService.start(actor.player, id)
			services.QuestService.complete(actor.player, id)
		end
		services.QuestService.start(actor.player, "TheBridgeOfSighs")
		for _, region in world:config("RegionConfig").Order do
			services.PlayerData.set(actor.player, "Unlocks.Regions." .. region, true)
		end
		for _, stone in world:config("WorldLayout").Waystones do
			services.PlayerData.set(actor.player, "Unlocks.Waystones." .. stone.Id, true)
		end
	end)
	world:run(1)
	local bram = world:config("NpcConfig").Npcs.Bram.Position
	actor:teleport(bram + Vector3.new(0, 1, 6), Vector3.new(0, 0, -1))
	world:run(1)
	for _, name in { "Character", "Skills", "Map", "Journal", "Echoes", "Deeds", "Titles", "Party", "Settings", "Shop", "Forge" } do
		if I.Page then
			pilot:call(I.close)
			world:run(0.3)
		end
		local part = name == "Echoes" or name == "Deeds" or name == "Titles"
		pilot:call(I.open, if part then "Journal" else name, if name == "Shop" then { Shop = "Bram", Npc = "Bram" } else { Npc = "Bram" })
		if part then
			pilot:call(I.Views.Journal.Show, name)
		end
		world:run(1.2)
		look(name, "Menu", function(node)
			-- Markers on the map may crowd each other; one can come closer
			return name == "Map" and (node.Name == "Pad" or node:FindFirstAncestor("Marks") ~= nil)
		end)
	end
	pilot:call(I.close)
	world:run(0.4)
	world:server(function()
		world.services.DialogueService.open(actor.player, "Bram")
	end)
	world:run(3)
	for _ = 1, 8 do
		if I.Views.Conversation and not I.Views.Conversation.Choosing() then
			pilot:call(I.Views.Conversation.Advance)
			world:run(0.4)
		end
	end
	world:run(0.5)
	look("a conversation", "Dialogue")
	pilot:call(pilot.c.Dialogue.leave)
	world:run(0.6)
	world:server(function()
		world.services.CombatService.fell(actor.player)
	end)
	world:run(4)
	look("the end", "Overlay")
	pilot:healthy(device)
end
world:finish()
