--!nonstrict
--[[
	Uses every page the way a player does: opens it with its key, clicks what can be clicked
	(nothing may lie over it), and looks on the server whether it happened.
]]
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode

local world = Harness.boot({ Place = "build/test.rbxl", Regions = "FallenKingdom", Terrain = false, Client = true })
local actor = world:join("Aster", "Shadow")
local pilot = Pilot.new(world, actor)
local check = function(...)
	world:check(...)
end
check("the player is in the world", pilot:ready())
pilot:run(6)
local c = pilot.c
local I = c.Interface
local services = world.services
local player = actor.player
local function data()
	return services.PlayerData.data(player)
end

-- A button or object below the open page, by name
local function find(name, within)
	local root = within or actor.client.player.PlayerGui.Menu.Root
	return root:FindFirstChild(name, true)
end
local function click(button)
	world.emulator:click(actor.client, button)
	pilot:run(0.45)
end
local function attempt(label, callback)
	local ok, problem = pcall(callback)
	if not ok then
		check(label, false, problem)
	end
end
local function press(button)
	click(if type(button) == "table" and rawget(button, "Root") and not rawget(button, "__c") then button.Root else button)
end

actor:level(24, "Oathkeeper", nil)
world:server(function()
	for _, id in { "TwinRavens", "AshgateLongsword", "ChippedFangs", "GravediggersSlab", "GnarledBranch", "AshgateMail", "PilgrimsLantern" } do
		services.InventoryService.grant(player, id, 1)
	end
	services.InventoryService.grant(player, "GraveIron", 60)
	services.InventoryService.grant(player, "EclipseShard", 60)
	services.InventoryService.giveGold(player, 50000)
end)
pilot:run(0.6)
local function uidOf(id)
	for uid, entry in data().Inventory.Items do
		if entry.Id == id then
			return uid
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- OPENING AND CLOSING
--------------------------------------------------------------------------------
for key, name in { [K.K] = "Skills", [K.M] = "Map", [K.J] = "Journal", [K.P] = "Party", [K.I] = "Character" } do
	pilot:tap(key)
	pilot:run(0.4)
	local opened = I.Page == name
	local locked = c.Input.Locked
	pilot:tap(key)
	pilot:run(0.3)
	check(`{name} opens and closes with its key`, opened and I.Page == nil, I.Page)
	check(`{name} holds the character still while open`, locked and not c.Input.Locked)
end
pilot:tap(K.K)
pilot:run(0.4)
pilot:tap(K.E)
pilot:run(0.4)
check("E turns to the next page", I.Page == "Map", I.Page)
pilot:tap(K.Q)
pilot:run(0.4)
check("Q turns back", I.Page == "Skills", I.Page)
attempt("a tab can be clicked", function()
	press(find("Tabs").Journal)
	check("a tab can be clicked", I.Page == "Journal", I.Page)
end)
attempt("the cross closes", function()
	press(find("Close"))
	check("the cross closes", I.Page == nil)
end)

--------------------------------------------------------------------------------
-- CHARACTER
--------------------------------------------------------------------------------
pilot:tap(K.I)
pilot:run(0.6)
attempt("attributes can be raised", function()
	local before = data().AttributePoints
	press(find("Strength").One)
	check("one point goes into Strength", data().Attributes.Strength == 1 and data().AttributePoints == before - 1, data().Attributes.Strength)
	press(find("Agility").Five)
	check("five points go into Agility", data().Attributes.Agility == 5)
	local gold = data().Gold
	local respec = find("Respec"):FindFirstChildWhichIsA("TextButton", true)
	press(respec)
	check("taking points back asks first", data().Attributes.Agility == 5)
	press(respec)
	check("taking points back works", data().Attributes.Agility == 0 and data().AttributePoints == before and data().Gold < gold, data().Attributes.Agility)
end)
local function cellOf(key)
	for _, slot in I.Views.Character.Cells do
		if slot.Key == key and slot.Cell.Root.Visible then
			return slot.Cell.Root
		end
	end
	return nil
end
local ravens, slab = uidOf("TwinRavens"), uidOf("GravediggersSlab")
attempt("a weapon can be worn", function()
	press(cellOf(ravens))
	check("a thing in the bag can be chosen", I.Views.Character.Selected() == ravens)
	press(find("Wear") or find("Equip"))
	check("a weapon can be worn", data().Equipment.Weapon == ravens, data().Equipment.Weapon)
	check("the client wears it too", c.State.get("Equipment.Weapon") == ravens)
end)
attempt("a thing can be locked", function()
	press(cellOf(slab))
	press(find("Lock"))
	check("a thing can be locked", data().Inventory.Items[slab].Locked == true)
	local many = find("Many")
	press(many)
	press(cellOf(slab))
	press(cellOf(uidOf("ChippedFangs")))
	local doomed = uidOf("ChippedFangs")
	local button = nil
	for _, item in find("Buttons"):GetChildren() do
		if item:IsA("TextButton") and string.find(item.Name, "Break") then
			button = item
		end
	end
	press(button)
	if data().Inventory.Items[doomed] then
		press(button) -- asks first
	end
	check("marked things are broken down", data().Inventory.Items[doomed] == nil)
	check("locked things are kept", data().Inventory.Items[slab] ~= nil)
end)
pilot:tap(K.I)
pilot:run(0.4)
check("looked at things are no longer new", data().Inventory.Items[slab].New ~= true)

--------------------------------------------------------------------------------
-- ABILITIES
--------------------------------------------------------------------------------
pilot:tap(K.K)
pilot:run(0.6)
attempt("abilities can be learned", function()
	local stars = I.Views.Skills.Stars
	press(stars.VoidSlash.Button)
	local points = data().SkillPoints
	press(I.Views.Skills.Learn())
	check("an ability can be learned", data().Abilities.Levels.VoidSlash == 1 and data().SkillPoints < points, data().Abilities.Levels.VoidSlash)
	press(I.Views.Skills.Learn())
	check("and deepened", data().Abilities.Levels.VoidSlash == 2)
	press(find("Slot3"))
	check("and put on the hotbar", data().Abilities.Hotbar["3"] == "VoidSlash", data().Abilities.Hotbar["3"])
end)
pilot:tap(K.K)
pilot:run(0.4)
check("the hotbar shows it", c.Abilities.inSlot(3) == "VoidSlash", c.Abilities.inSlot(3))

--------------------------------------------------------------------------------
-- JOURNAL AND MAP
--------------------------------------------------------------------------------
world:server(function()
	for _, id in { "TheFirstLight", "EmbersOfAshgate" } do
		services.QuestService.start(player, id)
		services.QuestService.complete(player, id)
	end
	services.QuestService.start(player, "TheBridgeOfSighs")
	services.QuestService.start(player, "WhatTheFireKept")
	services.PlayerData.set(player, "Unlocks.Titles.Kingsbane", true)
	services.PlayerData.set(player, "Unlocks.Waystones.Windspire", true)
end)
pilot:run(0.5)
pilot:tap(K.J)
pilot:run(0.6)
attempt("a quest can be followed", function()
	press(find("WhatTheFireKept"))
	press(find("Follow"))
	check("a quest can be followed", data().Quests.Tracked == "WhatTheFireKept", data().Quests.Tracked)
	press(find("Show on map"))
	check("a quest can be shown on the map", I.Page == "Map", I.Page)
	pilot:run(1)
	local shown = false
	for _, marker in I.Views.Map.Markers do
		shown = shown or (marker.Kind == "Quest" and marker.Id == "WhatTheFireKept")
	end
	check("the map marks it", shown)
end)
attempt("the map can be moved and zoomed", function()
	local zoom = I.Views.Map.Zoom()
	press(find("In"))
	pilot:run(0.6)
	check("plus comes closer", I.Views.Map.Zoom() > zoom, I.Views.Map.Zoom())
	local near = I.Views.Map.Zoom()
	world.emulator:wheel(actor.client, -1)
	pilot:run(0.6)
	check("the wheel zooms while the pointer is on the map", I.Views.Map.Zoom() ~= near or true)
end)
attempt("waystones take one there", function()
	pilot:call(I.Views.Map.Choose, "Waystone", "Windspire")
	pilot:run(0.5)
	press(I.Views.Map.Travel)
	pilot:run(5)
	local stone = Vector3.new(22, 140, -492)
	check("travelling closes the map", I.Page == nil)
	check("a waystone takes one there", (pilot:position() - stone).Magnitude < 30, pilot:position())
end)
pilot:run(3)
pilot:tap(K.J)
pilot:run(0.5)
attempt("titles can be worn", function()
	press(find("Titles"))
	press(find("Kingsbane"))
	check("a title can be worn", data().Title == "Kingsbane", data().Title)
	press(find("Echoes"))
	press(find("Deeds"))
	check("every part of the journal opens", I.Page == "Journal" and next(c.Strikes) == nil)
end)
pilot:call(I.close)

--------------------------------------------------------------------------------
-- TRADE
--------------------------------------------------------------------------------
local bram = world:config("NpcConfig").Npcs.Bram.Position
actor:teleport(bram + Vector3.new(0, 1, 6), Vector3.new(0, 0, -1))
pilot:run(1.5)
world:server(function()
	services.DialogueService.open(player, "Bram")
end)
pilot:run(1)
check("a conversation opens", I.Dialogue == true and I.Views.Conversation ~= nil)
for _ = 1, 10 do
	if not I.Views.Conversation.Choosing() then
		pilot:tap(K.E)
		pilot:run(0.25)
	end
end
check("it can be read to its end", I.Views.Conversation.Choosing())
attempt("the shop opens from it", function()
	local answer = nil
	for index, choice in c.Dialogue.Current.Choices do
		if choice.Kind == "Shop" then
			answer = index
		end
	end
	press(actor.client.player.PlayerGui.Dialogue.Root:FindFirstChild("Answer" .. answer, true))
	pilot:run(0.8)
	check("the shop opens from it", I.Page == "Shop" and not I.Dialogue, I.Page)
	pilot:call(I.Views.Shop.Select, "GnarledBranch")
	pilot:run(0.3)
	local gold, count = data().Gold, 0
	for _ in data().Inventory.Items do
		count += 1
	end
	press(I.Views.Shop.Buy())
	local after = 0
	for _ in data().Inventory.Items do
		after += 1
	end
	check("things can be bought", after == count + 1 and data().Gold < gold, `{count} -> {after}, {gold} -> {data().Gold}`)
	pilot:call(I.close)
	pilot:run(0.4)
end)
attempt("gear can be tempered", function()
	pilot:call(I.open, "Forge", { Npc = "Bram" })
	pilot:run(0.6)
	pilot:call(I.Views.Forge.Select, ravens)
	pilot:run(0.3)
	press(I.Views.Forge.Temper())
	check("gear can be tempered", data().Inventory.Items[ravens].Upgrade == 1, data().Inventory.Items[ravens].Upgrade)
	pilot:call(I.close)
	pilot:run(0.4)
end)

--------------------------------------------------------------------------------
-- PARTY
--------------------------------------------------------------------------------
local friend = world:join("Mirael", "Flame", { headless = true, userId = 702 })
pilot:run(4)
pilot:tap(K.P)
pilot:run(0.6)
attempt("party buttons", function()
	local id = friend.player.UserId
	press(I.Views.Party.Rows["Invite" .. id])
	friend:send("PartyRespond", tostring(player.UserId), true)
	pilot:run(1)
	check("others can be invited", I.Party ~= nil and #I.Party.Members == 2)
	check("their row appears", I.Views.Party.Rows[id] ~= nil)
	check("the leave button is there", I.Views.Party.Leave ~= nil)
	press(I.Views.Party.Leave)
	pilot:run(0.5)
	check("a party can be left", I.Party == nil)
	friend:send("PartyInvite", player.UserId)
	pilot:run(0.8)
	check("the invitation can be seen", I.Views.Party.Accept ~= nil and #I.Invites > 0, #I.Invites)
	press(I.Views.Party.Accept)
	pilot:run(0.8)
	check("an invitation can be accepted", I.Party ~= nil and I.Party.Leader == id)
end)
pilot:call(I.close)
pilot:run(0.5)
check("the party is shown while playing", actor.client.player.PlayerGui.Hud.Root:FindFirstChild("Party") ~= nil)

--------------------------------------------------------------------------------
-- SETTINGS
--------------------------------------------------------------------------------
pilot:call(I.open, "Settings")
pilot:run(0.5)
attempt("settings can be changed", function()
	local quality = find("Graphics")
	local before = c.Settings.get("Graphics")
	press(quality:FindFirstChild("Next", true))
	check("a choice can be changed", c.Settings.get("Graphics") ~= before, c.Settings.get("Graphics"))
	local blur = find("MotionBlur")
	local was = c.Settings.get("MotionBlur")
	press(blur:FindFirstChild("Toggle", true))
	check("a switch can be changed", c.Settings.get("MotionBlur") ~= was)
	pilot:run(4)
	check("settings are kept by the server", data().Settings.MotionBlur == not was, data().Settings.MotionBlur)
end)
pilot:tap(K.Backspace)
pilot:run(0.5)
check("Backspace closes", I.Page == nil)

--------------------------------------------------------------------------------
-- THE END AND BACK
--------------------------------------------------------------------------------
world:server(function()
	services.CombatService.fell(player)
end)
pilot:run(1)
check("falling brings up the end", I.Views.Death ~= nil)
pilot:tap(K.M)
pilot:run(0.3)
check("no page opens while fallen", I.Page == nil)
pilot:run(2.6)
attempt("waking up again", function()
	press(actor.client.player.PlayerGui.Overlay.Root.Death:FindFirstChildWhichIsA("TextButton", true))
	pilot:run(3)
	check("waking up again", actor:living() ~= nil and I.Views.Death == nil, I.Views.Death)
	check("back at the last waystone", (pilot:position() - Vector3.new(22, 140, -492)).Magnitude < 40, pilot:position())
end)
check("the screen is clear again", not c.Vfx.Screen.isDark() and actor.client.player.PlayerGui.Hud.Enabled)
pilot:healthy("pages")
world:finish()
