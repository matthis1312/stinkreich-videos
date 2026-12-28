-- Shops, tempering, salvage, attributes, skills, parties, travel, and saving when things go wrong.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local EmulatorServices = require("../emulator/Services")
local Vector3 = roblox.Vector3

local world = Harness.boot({ Regions = "FallenKingdom" })
local services = world.services
local PlayerData = services.PlayerData
local ayla = world:join("Ayla", "Shadow")
local bob = world:join("Bob", "Flame")
local notes = ayla:listen("Notify")
local function give(path, amount)
	world:server(function()
		PlayerData.add(ayla.player, path, amount)
	end)
end
local function gold()
	return ayla:data().Gold
end
local ItemConfig = world:config("ItemConfig")

-- Shop
give("Gold", 5000)
ayla:teleport(services.DialogueService.Places.Bram + Vector3.new(4, 3.2, 4))
local before = gold()
ayla:send("ShopBuy", "Bram", "TwinRavens")
world:run(0.2)
world:check("buying costs the listed price", before - gold() == ItemConfig.get("TwinRavens").Price, before - gold())
local uid
for id, entry in ayla:data().Inventory.Items do
	if entry.Id == "TwinRavens" then
		uid = id
	end
end
world:check("the item arrives", uid ~= nil)
ayla:send("ShopBuy", "Bram", "MoonDew")
world:run(0.2)
world:check("only listed items are sold", (ayla:data().Inventory.Materials.MoonDew or 0) == 0)

-- Equipment
ayla:send("Equip", uid)
world:run(0.2)
world:check("equips", ayla.player:GetAttribute("Weapon") == "TwinRavens")
world:check("weapon type follows", services.ProgressionService.stats(ayla.player).WeaponType == "DualBlades", services.ProgressionService.stats(ayla.player).WeaponType)
ayla:send("Unequip", "Weapon")
world:run(0.2)
world:check("never without a weapon", ayla:data().Equipment.Weapon == uid)
local attack = services.ProgressionService.stats(ayla.player).Attack
for material in ItemConfig.Items do
	if ItemConfig.get(material).Kind == "Material" then
		give("Inventory.Materials." .. material, 200)
	end
end
give("Gold", 100000)
for _ = 1, 3 do
	ayla:send("UpgradeItem", uid)
	world:run(0.3)
end
world:check("tempering works at the smith", ayla:data().Inventory.Items[uid].Upgrade == 3, ayla:data().Inventory.Items[uid].Upgrade)
world:check("tempering makes it stronger", services.ProgressionService.stats(ayla.player).Attack > attack)
-- Salvage: locked and worn items survive
local junk = {}
world:server(function()
	for _ = 1, 3 do
		table.insert(junk, services.InventoryService.grant(ayla.player, "ChippedFangs", 1))
	end
end)
ayla:send("LockItem", junk[1])
world:run(0.1)
ayla:send("Salvage", { junk[1], junk[2], junk[3], uid, "nope" })
world:run(0.2)
local items = ayla:data().Inventory.Items
world:check("salvage spares locked and worn gear", items[junk[1]] and items[uid] and not items[junk[2]] and not items[junk[3]])
world:server(function()
	for _ = 1, 200 do
		services.InventoryService.grant(ayla.player, "ChippedFangs", 1, true)
	end
end)
local count = 0
for _ in items do
	count += 1
end
local limit = world.emulator:serverModule("ServerScriptService/PlayerData/Template").InventoryLimit
world:check("the bag has a limit", count <= limit, count)

-- Growth
world:server(function()
	services.ProgressionService.giveXp(ayla.player, 50000)
end)
world:run(0.2)
local data = ayla:data()
world:check("levels up", data.Level > 5, data.Level)
local points = data.AttributePoints
ayla:send("SpendAttribute", "Strength", points + 5)
world:run(0.2)
world:check("cannot overspend", ayla:data().Attributes.Strength <= points, ayla:data().Attributes.Strength)
ayla:send("SpendAttribute", "Agility", 3)
world:run(0.2)
ayla:send("Respec")
world:run(0.2)
world:check("respec returns every point", ayla:data().AttributePoints == points and ayla:data().Attributes.Agility == 0, ayla:data().AttributePoints)
ayla:send("UpgradeAbility", "VoidSlash")
world:run(0.3)
world:check("learns an ability", ayla:data().Abilities.Levels.VoidSlash == 1)
ayla:send("UpgradeAbility", "VoidSlash")
world:run(0.3)
world:check("improves an ability", ayla:data().Abilities.Levels.VoidSlash == 2)
ayla:send("SetHotbar", 3, "VoidSlash")
world:run(0.2)
world:check("hotbar takes it", ayla:data().Abilities.Hotbar["3"] == "VoidSlash")
ayla:send("SetHotbar", 4, "VoidSlash")
world:run(0.2)
world:check("ultimates only in the last slot", ayla:data().Abilities.Hotbar["4"] ~= "VoidSlash")

-- Party
local invited = bob:listen("PartyInvited")
local partyA, partyB = ayla:listen("PartyState"), bob:listen("PartyState")
ayla:send("PartyInvite", bob.player.UserId)
world:run(0.2)
world:check("invitation arrives", #invited == 1)
bob:send("PartyRespond", invited[1][1], true)
world:run(0.2)
world:check("party forms", #services.PartyService.members(ayla.player) == 2 and #partyA > 0 and #partyB > 0)
bob:teleport(ayla:position() + Vector3.new(3, 0, 0))
local field = Vector3.new(60, 0, 700)
local TerrainField = world:shared("TerrainField")
local stand = Vector3.new(60, TerrainField.height(60, 700) + 3.2, 700)
ayla:teleport(stand)
bob:teleport(stand + Vector3.new(6, 0, 0))
local xp = bob:data().Xp
world:server(function()
	local enemy = services.EnemyService.spawn("HollowSoldier", 1, Vector3.new(field.X, stand.Y - 3, field.Z - 6), { Region = "FallenKingdom" })
	services.CombatService.damage(ayla.player, enemy, { Multiplier = 1e4, Source = "Attack" })
end)
world:run(0.2)
world:check("party members share the experience", bob:data().Xp > xp or bob:data().Level > 1, `{xp} -> {bob:data().Xp}`)
ayla:send("PartyLeave")
world:run(0.2)
world:check("party dissolves", services.PartyService.of(bob.player) == nil)

-- Fast travel
ayla:teleport(world.workspace.InteractiveObjects.Waystone_FirstLight.Root.Position + Vector3.new(5, 2, 0))
world.emulator:trigger(ayla.client, world.workspace.InteractiveObjects.Waystone_FirstLight.Root:FindFirstChildOfClass("ProximityPrompt"))
world:run(0.3)
ayla:teleport(world.workspace.InteractiveObjects.Waystone_Ashgate.Root.Position + Vector3.new(5, 2, 0))
world.emulator:trigger(ayla.client, world.workspace.InteractiveObjects.Waystone_Ashgate.Root:FindFirstChildOfClass("ProximityPrompt"))
world:run(7)
ayla:send("FastTravel", "FirstLight")
world:run(3)
world:check("fast travel between known waystones", (ayla:position() - world.workspace.InteractiveObjects.Waystone_FirstLight.Root.Position).Magnitude < 25, ayla:position())
world:check("messages were shown", #notes > 3)

-- Saving
local level = ayla:data().Level
EmulatorServices.dataStoreFailures = 3
world.emulator:removePlayer(ayla.player)
world:run(25)
EmulatorServices.dataStoreFailures = 0
local again = world:join("Ayla")
world:check("survives three failed writes", again:data() and again:data().Level == level, again:data() and again:data().Level)
world:check("inventory is intact", again:data().Inventory.Items[uid] and again:data().Inventory.Items[uid].Upgrade == 3)
world:run(1)
local calls = #EmulatorServices.dataStoreCalls
world:run(120)
world:note(`{#EmulatorServices.dataStoreCalls - calls} data store calls in two minutes for two players`)
world:server(function()
	PlayerData.set(again.player, "Gold", 777)
end)
world.emulator:shutdown()
local key
for name, store in EmulatorServices.stores do
	for entry, value in store do
		if type(value) == "table" and string.find(tostring(entry), tostring(again.player.UserId), 1, true) then
			key = value
		end
	end
	local _ = name
end
world:check("a server shutdown saves everybody", key ~= nil)
world:finish()
