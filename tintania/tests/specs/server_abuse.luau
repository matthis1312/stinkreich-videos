-- Everything a changed client could send: nothing may be gained by it, nothing may break.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3

local world = Harness.boot()
local Game = world.game
world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
local cheat, friend = world:join("Mallory"), world:join("Bob")
local data = cheat:data()
local stand = Vector3.new(0, 14, 66)
cheat:teleport(stand)

local function count(list)
	local n = 0
	for _ in list do
		n += 1
	end
	return n
end
local function errors()
	return #world.emulator:errors()
end
local function first(test)
	for _, object in Game.Canvas.List do
		if test(object) then
			return object
		end
	end
	return nil
end

-- Nonsense on every remote, in every position
local nan, huge = 0 / 0, math.huge
local long = string.rep("a", 5000)
local junk = {
	{}, { nan }, { huge }, { -huge }, { -1 }, { 0 }, { 1.5 }, { 2 ^ 53 }, { "" }, { "x" }, { long }, { "\0\1\2" }, { "\255\254" }, { {} }, { { 1, 2, 3 } }, { true }, { Vector3.zero },
	{ "__index" }, { "Village" }, { "Doodler" }, { workspace }, { 1, nil, "Red", Vector3.new(nan, 0, 0) }, { 1, nil, "Red", Vector3.new(1e9, 0, 0) }, { 1, nil, "Red", "here" },
	{ 1, {}, "Red", Vector3.zero }, { 1, "Village01", "Green", Vector3.zero }, { 1, "Village01", {}, Vector3.zero }, { 1, "GreatBlot", "Red", Vector3.zero }, { 1, "Blot1", "Red", Vector3.zero }, { 1, "Objects", "Red", Vector3.zero },
	{ "Brush", "Hearts" }, { "Hat", "" }, { "Hat", long }, { "Brush", 7 }, { "Trail", "Doodler" }, { "Companion", "Fleck" }, { nil, nil, nil, nil },
}
local before = errors()
for name in world:config("Remotes").ClientToServer do
	for index, arguments in junk do
		cheat:send(name, table.unpack(arguments, 1, 4))
		if index % 3 == 0 then
			world:run(0.35) -- or the limit per second would keep most of it out
		end
	end
end
world:run(1)
world:check("nonsense breaks nothing", errors() == before, errors() - before)
world:check("and brings nothing", data.Drops == 0 and data.Level == 1 and count(data.Owned) == 2 and count(data.Tintlings) == 1, `{data.Drops} {data.Level}`)
world:check("the brush is still there", data.Wearing.Brush == "Doodler" and data.Wearing.Parasol == "Paper" and data.Companion == "Fleck", data.Wearing.Brush)

-- Painting without paint, without reach, without patience
local painted = cheat:listen("Painted")
local near = first(function(object)
	return object.District == "Village" and not object.Done and object.Total == 2 and object.Left.Red == 2
end) or first(function(object)
	return object.District == "Village" and not object.Done and (object.Left.Red or 0) > 0
end)
local far = first(function(object)
	return object.District == "Isles" and not object.Done and (object.Left.Red or 0) > 0
end)
local drops = data.Drops
cheat:visit(near)
cheat:fill(0)
for _ = 1, 10 do
	cheat:splash(near, "Red", 0.3)
end
world:check("empty pots paint nothing", data.Stats.Splash == 0 and near.Left.Red == near.Model:GetAttribute("Red"), data.Stats.Splash)
cheat:fill(12)
for _ = 1, 10 do
	cheat:splash(far, "Red", 0.3)
end
world:check("the other end of the world is out of reach", not far.Done and cheat:hand().Red == 12 and data.Drops == drops)
-- The client says where the paint lands: that must not help either
cheat.number += 1
cheat:send("Splash", cheat.number, far.Id, "Red", cheat:position())
world:run(0.5)
world:check("lying about the place does not help", cheat:hand().Red == 12)

-- A hundred splashes a second against a brush that needs its time
local brush = world:module("Gear").brush(data)
local seconds = 6
local hits = #painted
local begun = world:now()
local targets = {}
for _, object in Game.Canvas.List do
	if object.District == "Village" and not object.Done and world:module("Extents").distance(object.Box, cheat:position()) < brush.Range then
		for base, left in object.Left do
			if left > 0 then
				table.insert(targets, { object, base })
			end
		end
	end
end
while world:now() - begun < seconds do
	for index = 1, 4 do
		local target = targets[(#painted + index) % #targets + 1]
		cheat.number += 1
		cheat:send("Splash", cheat.number, target[1].Id, target[2], cheat:position())
	end
	cheat:fill(12)
	world:run(1 / 30)
end
world:run(0.5)
local landed = 0
for index = hits + 1, #painted do
	landed += if painted[index][2] == "Hit" then 1 else 0
end
local honest = math.ceil(seconds / brush.Cooldown) + 1
world:check("spamming does not paint faster than playing", landed <= honest * 1.12 and landed > 0, `{landed} splashes, an honest brush does {honest}`)
world:note(`{#painted - hits} answers to {cheat.number} claims, {landed} landed`)

-- The shop
world:server(Game.DataManager.set, cheat.player, "Drops", 0)
world:server(Game.DataManager.set, cheat.player, "Level", 20)
for _, id in { "Rainbow", "Prism", "Crown", "Swift", "Hearts" } do
	cheat:send("Buy", id)
	cheat:send("Wear", "Brush", id)
	world:run(0.4)
end
cheat:send("BuyPots")
world:run(0.5)
world:check("no drops, no goods", count(data.Owned) == 2 and data.Pots == 1 and data.Wearing.Brush == "Doodler", count(data.Owned))
local price = world:config("Atelier").List.Swift.Price
world:server(Game.DataManager.set, cheat.player, "Drops", price + 10)
for _ = 1, 6 do
	cheat:send("Buy", "Swift")
end
cheat:send("Buy", "Party")
world:run(1)
world:check("six orders at once are charged once", data.Drops == 10 and data.Owned.Swift == true and data.Owned.Party == nil, data.Drops)
local pots = world:config("Atelier").Pots[2].Price
world:server(Game.DataManager.set, cheat.player, "Drops", pots + 5)
for _ = 1, 4 do
	cheat:send("BuyPots")
end
world:run(1)
world:check("the same for pots", data.Pots == 2 and data.Drops == 5, `{data.Pots} {data.Drops}`)
cheat:send("Companion", "Prisma")
cheat:send("Wear", "Parasol", "Prism")
cheat:send("Wear", "Brush", "Paper")
cheat:send("Wear", "Brush", nil)
world:run(0.5)
world:check("nobody wears what is not theirs", data.Companion == "Fleck" and data.Wearing.Parasol == "Paper" and data.Wearing.Brush == "Swift")

-- Travelling and talking
cheat:teleport(stand)
for _, place in { "Isles", "Hills", "Arrivals", "Village " } do
	cheat:send("Travel", place)
	world:run(1)
end
world:check("no travel to places never seen", (cheat:position() - stand).Magnitude < 12, cheat:position())
local quill = Game.Canvas.villager("Quill")
if not quill.Done then
	cheat:visit(quill)
	cheat:send("Talk", "Quill")
	world:run(0.5)
	world:check("drawings do not talk", data.Stats.Talk == 0, data.Stats.Talk)
	world:server(Game.Canvas.finish, quill, nil)
end
cheat:teleport(Vector3.new(0, 14, -120))
cheat:send("Talk", "Quill")
world:run(0.5)
world:check("nobody hears shouting across the village", data.Stats.Talk == 0, data.Stats.Talk)
cheat:visit(quill)
drops = data.Drops
local talks = {}
friend:visit(quill)
for _ = 1, 60 do
	cheat:send("Talk", "Quill")
	world:run(0.1)
end
world:check("chattering without end earns nothing extra", data.Drops - drops <= 120, data.Drops - drops)
local _ = talks

-- Settings
for _, wish in { { Music = nan }, { Music = -1, Sounds = 2 }, { Language = "x" }, { Quality = 99 }, { Evil = string.rep("x", 1000) }, { [1] = 5 } } do
	cheat:send("SaveSettings", wish)
	world:run(0.3)
end
world:check("settings keep their shape", data.Settings.Music == 0.7 and data.Settings.Sounds == 0.8 and data.Settings.Quality == 0 and data.Settings.Evil == nil and count(data.Settings) == #world:config("Options").List, count(data.Settings))

-- Bob next door has not suffered
world:check("others keep their progress", friend:data().Level == 1 and friend:data().Wearing.Brush == "Doodler")
local ben = friend:listen("Painted")
friend:visit(near)
friend:fill(12)
local other = first(function(object)
	return object.District == "Village" and not object.Done and (object.Left.Blue or 0) > 0
end)
friend:visit(other)
friend:splash(other, "Blue")
world:check("and can paint as before", ben[#ben] and ben[#ben][2] == "Hit", ben[#ben] and ben[#ben][2])
world.emulator:removePlayer(cheat.player)
world:run(3)
world:check("the profile of a cheater can still be saved", errors() == before, errors() - before)
world:finish()
