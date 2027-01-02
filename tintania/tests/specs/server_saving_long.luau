-- What takes the store long: failures without end, locks that stay, another server taking over.
local Visitors = require("../lib/Visitors")

local house = Visitors.open()
local world, Services = house.world, Visitors.Store
local enter, opened, sentAway, stored, record, text, time = house.enter, house.opened, house.sentAway, house.stored, house.record, house.text, house.time

-- The store fails for good: nobody may play on with an empty profile that would replace the real one
local content = record({ Drops = 999 })
local before = text(content)
Services.dataStoreFailures = 50
local player, id = enter("Unlucky", content)
local reason = sentAway(player, 40)
Services.dataStoreFailures = 0
world:run(3)
world:check("a broken store sends players away, in both languages", reason and string.find(reason, "Nothing is lost") and string.find(reason, "nichts verloren"), reason)
world:check("and their profile is untouched", text(stored(id)) == before)

-- Three at the same time: one is locked out, one is taken over by another server, two just play
local locked = record({ Drops = 6 }, { Job = "other", Time = time() + 400 })
local lockedBefore = text(locked)
local outsider, outsiderId = enter("Locked", locked)
local twin, twinId = enter("Twin", record({ Drops = 20 }))
local others = { enter("One", record({ Drops = 1 })), (enter("Two", record({ Drops = 2 }))) }
opened(twin)
world:run(1)
stored(twinId).Session = { Job = "other", Time = time() }
stored(twinId).Data.Drops = 4711
local calls = #Services.dataStoreCalls
local started = world:now()
reason = sentAway(outsider, 60)
world:check("who stays locked out is told", reason and string.find(reason, "minutes") ~= nil, reason)
world:check("nothing was written meanwhile", text(stored(outsiderId)) == lockedBefore)
reason = sentAway(twin, 130)
world:check("who is playing elsewhere is asked to come in again", reason and string.find(reason, "another server") ~= nil, reason)
world:run(4)
world:check("the other server's progress stays", stored(twinId).Data.Drops == 4711 and stored(twinId).Session.Job == "other", text(stored(twinId).Session))
world:run(math.max(0, started + 155 - world:now()))
local count = #Services.dataStoreCalls - calls
world:note(`{count} store calls in {math.floor(world:now() - started)} seconds`)
-- One save for each of the three, one try every six seconds for the one at the door
world:check("saving keeps within the limits of the store", count <= 14, count)
local _ = others
world:finish()
