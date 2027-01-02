-- What happens to a profile: first visit, hopping, hiccups, locks, damage, closing servers.
local Harness = require("../lib/Harness")
local Visitors = require("../lib/Visitors")

local house = Visitors.open()
local world, Game, Services = house.world, house.game, Visitors.Store
local enter, opened, sentAway, leave, stored, record, text, time = house.enter, house.opened, house.sentAway, house.leave, house.stored, house.record, house.text, house.time

-- The first visit
local player, id = enter("Ayla")
local data = opened(player)
world:check("a first visit opens an empty profile and locks it", data ~= nil and stored(id).Session ~= nil and stored(id).Data == nil, text(stored(id)))
world:server(Game.Rewards.give, player, 70, 30, "Test")
world:run(10)
leave(player)
world:check("leaving saves and gives the lock back", stored(id).Data.Drops == 70 and stored(id).Session == nil and stored(id).Meta.Version == 1, text(stored(id).Meta))
world:check("time in the game is counted once", stored(id).Data.Stats.PlayTime >= 10 and stored(id).Data.Stats.PlayTime <= 12, stored(id).Data.Stats.PlayTime)

-- In and out again while the store is still writing
for _ = 1, 3 do
	local hopper = enter("Ayla", nil, id)
	world:run(0.2)
	world.emulator:removePlayer(hopper)
end
world:run(3)
player = enter("Ayla", nil, id)
data = opened(player)
world:check("hopping in and out loses nothing", data and data.Drops == 70, data and data.Drops)
leave(player)
world:check("and leaves no lock behind", stored(id).Session == nil)

-- The store fails twice, then works
Services.dataStoreFailures = 2
data = opened(enter("Patient", record({ Drops = 12 })), 12)
world:check("two failures are bridged", data and data.Drops == 12)

-- Another server still holds the profile, then lets go
content = record({ Drops = 5 }, { Job = "other", Time = time() })
player, id = enter("Waiting", content)
world:run(9)
world:check("a locked profile does not open", Game.DataManager.data(player) == nil and player.__kicked == nil)
world:check("the loading screen knows why", player:GetAttribute("LoadStage") ~= nil)
stored(id).Session = nil
data = opened(player, 10)
world:check("it opens as soon as the other server is done", data and data.Drops == 5)

-- ... because it has crashed
content = record({ Drops = 7 }, { Job = "other", Time = time() - 301 })
data = opened(enter("Survivor", content))
world:check("the lock of a crashed server expires", data and data.Drops == 7)

-- A profile from the future
content = record({ Version = 99, Drops = 8, Invention = true })
before = text(content.Data)
player, id = enter("Traveller", content)
reason = sentAway(player, 8)
world:run(3)
world:check("an old server does not touch a newer profile", reason ~= nil and text(stored(id).Data) == before, reason)
world:check("and does not keep it locked", stored(id).Session == nil, stored(id).Session and text(stored(id).Session))

-- Damaged profiles, one oddity each
local junk = {
	{ Level = "nine" }, { Level = -4, Xp = -1, Drops = -500 }, { Drops = 1e300 }, { Owned = { Nothing = true, Party = "yes" } }, { Owned = false },
	{ Wearing = { Brush = "Party", Hat = "Swift", Trail = 5 } }, { Pots = 77 }, { Tintlings = { Nobody = true } }, { Companion = "Prisma" }, { Sketches = { [string.rep("x", 400)] = true } },
	{ Places = "everywhere" }, { Story = { Step = 400, Count = "x" } }, { Story = 3 }, { Daily = { Day = "today", Counts = { "a", -5, 1e9 }, Paid = "maybe" } }, { Stats = { Thing = -3, Splash = "many" } },
	{ Settings = { Music = 7, Language = "de", Quality = 2.5 } }, { Version = 0 }, { Version = "old" },
}
local Template = world.emulator:serverModule("ServerScriptService/DataManager/Template")
local function sound(found)
	return found ~= nil
		and found.Level >= 1 and found.Level % 1 == 0 and found.Xp >= 0 and found.Drops >= 0 and found.Drops <= 1e9
		and found.Owned.Doodler == true and found.Owned.Nothing == nil and found.Owned.Party == nil
		and found.Wearing.Brush == "Doodler" and found.Wearing.Hat == "" and found.Companion == "Fleck" and found.Pots <= 6
		and next(found.Sketches) == nil and found.Places.Village == true and found.Story.Step >= 1 and found.Story.Step <= 14
		and found.Stats.Thing == 0 and found.Settings.Music == 0.7 and found.Settings.Quality == 0 and found.Version == 1
end
for index, oddity in junk do
	local found = world:server(function()
		return Template.validate((Template.upgrade(record(oddity).Data)))
	end)
	world:check(`damaged profile {index} becomes a sound one`, sound(found), found and text(found))
end
-- Three of them through the front door
local players = { (enter("Empty", { Data = "what?" })), (enter("Mixed", record({ Story = 3, Level = "nine" }))), (enter("NotEvenATable", "hello")) }
world:run(3)
for _, odd in players do
	world:check(`{odd.Name} can play`, sound(Game.DataManager.data(odd)) and Game.PlayerManager.root(odd) ~= nil)
	world.emulator:removePlayer(odd)
end
world:run(2)

-- Leaving while the store has hiccups
player, id = enter("Hiccup", record({ Drops = 30 }))
opened(player)
world:server(Game.DataManager.set, player, "Drops", 31)
Services.dataStoreFailures = 3
leave(player, 12)
Services.dataStoreFailures = 0
world:check("three failed tries are survived", stored(id).Data.Drops == 31 and stored(id).Session == nil, stored(id).Data.Drops)

-- The server closes: everybody is saved once, also those who leave in that very moment
local last = {}
for index = 1, 3 do
	local guest, guestId = enter("Guest" .. index, record({ Drops = index }))
	last[guest] = guestId
end
world:run(3)
for guest in last do
	world:server(Game.DataManager.add, guest, "Drops", 100)
end
world:run(20)
for _, callback in world.emulator.dm.__closers do
	Harness.Emulator.Scheduler.spawnIn(world.emulator.server, callback)
end
for guest in last do
	world.emulator:removePlayer(guest)
end
world:run(20)
for guest, guestId in last do
	local written = stored(guestId)
	world:check(`{guest.Name} is saved when the server closes`, written.Data.Drops > 100 and written.Session == nil, text(written.Meta))
	world:check(`{guest.Name}'s time is not counted twice`, written.Data.Stats.PlayTime <= 25, written.Data.Stats.PlayTime)
end
world:finish()
