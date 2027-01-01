-- Two painters: duets, blooming and turning the page, Blots, the Great Blot, shop, travel, pages.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Vector3 = roblox.Vector3

local world = Harness.boot()
local Game = world.game
local a, b = world:join("Ayla"), world:join("Ben")
a:fill() b:fill()
local data = a:data()

local function first(test)
	for _, object in Game.Canvas.List do
		if test(object) then
			return object
		end
	end
	return nil
end

-- Two painters, one thing
local duet = first(function(object)
	return object.District == "Village" and object.Hue == "Violet" and object.Kind == "Stall"
end)
a:visit(duet) b:visit(duet)
a:splash(duet, "Red")
b:splash(duet, "Blue")
world:check("duet: both are paid", duet.Done and data.Stats.Duet == 1 and b:data().Stats.Duet == 1, `{duet.Done} {data.Stats.Duet}`)

-- Shop
local notices = a:listen("Notice")
a:send("Buy", "Swift")
world:run(0.3)
world:check("no drops, no brush", not data.Owned.Swift)
world:server(function()
	Game.DataManager.set(a.player, "Drops", 5000)
end)
a:send("Buy", "Swift")
world:run(0.3)
world:check("too low a level", not data.Owned.Swift and data.Level == 1, data.Level)
world:server(function()
	Game.Rewards.give(a.player, 0, 20000, "Test")
end)
world:check("levels up", data.Level > 8, data.Level)
a:send("Buy", "Swift")
world:run(0.4)
world:check("buys and uses a brush", data.Owned.Swift and data.Wearing.Brush == "Swift" and a.player:GetAttribute("Brush") == "Swift")
local drops = data.Drops
a:send("Buy", "Swift")
world:run(0.4)
world:check("is not charged twice", data.Drops == drops)
a:send("Buy", "Party") world:run(0.4)
world:check("wears a hat", data.Wearing.Hat == "Party")
a:send("Wear", "Hat", nil) world:run(0.4)
world:check("takes it off", data.Wearing.Hat == "")
a:send("Wear", "Brush", nil) world:run(0.4)
world:check("a brush stays", data.Wearing.Brush == "Swift")
a:send("Wear", "Brush", "Rainbow") world:run(0.4)
world:check("cannot use what is not owned", data.Wearing.Brush == "Swift")
a:send("BuyPots") world:run(0.4)
world:check("bigger pots", data.Pots == 2)
a:send("Buy", "Roller") world:run(0.4)
world:check("has the roller", data.Wearing.Brush == "Roller")

-- Spill
local pair
for _, one in Game.Canvas.List do
	for _, two in Game.Canvas.List do
		if one ~= two and one.District == "Village" and two.District == "Village" and not one.Done and not two.Done and one.Left.Yellow and two.Left.Yellow and (one.Position - two.Position).Magnitude < 12 then
			pair = { one, two }
		end
	end
end
if pair then
	a:visit(pair[1])
	a:fill(15)
	local before = a:hand().Yellow
	a:splash(pair[1], "Yellow")
	world:check("the roller spills for free", pair[2].Left.Yellow < pair[2].Base and a:hand().Yellow == before - 1, `{pair[2].Left.Yellow} {a:hand().Yellow}`)
else
	world:note("no pair of yellow things near each other")
end

-- Travel and the sea
a:send("Travel", "Isles") world:run(0.6)
world:check("cannot travel to a place never seen", a.player:GetAttribute("District") == "Village")
a:teleport(Game.PlayerManager.Arrivals.Bay.Position + Vector3.new(0, 4, 0)) world:run(1)
world:check("the bay is a new place", data.Places.Bay == true and data.Stats.NewPlace == 1, a.player:GetAttribute("District"))
a:send("Travel", "Village") world:run(1)
world:check("travels back", a.player:GetAttribute("District") == "Village", a.player:GetAttribute("District"))
a:send("Travel", "Bay") world:run(2.2)
world:check("and there again", a.player:GetAttribute("District") == "Bay", a.player:GetAttribute("District"))
a:teleport(Vector3.new(-250, 4, 250)) world:run(3)
world:check("the sea gives painters back", a:position().Y > 2 and a.player:GetAttribute("District") == "Bay", a:position())

-- A torn page
local page = Game.Secrets.Pages[1]
a:teleport(page.Position) world:run(0.5)
world:check("finds a page", data.Sketches[page.Id] == true and data.Stats.Sketch == 1)
a:teleport(Vector3.new(0, 14, 60)) a:teleport(page.Position) world:run(0.5)
world:check("only once", data.Stats.Sketch == 1)

-- Painting the village until it blooms
a:teleport(Vector3.new(0, 14, 60))
local events = a:listen("Event")
local state = Game.Districts.State.Village
local splashes = 0
for _, object in Game.Canvas.List do
	if object.District == "Village" and state.Mode == "Paint" and not object.Done then
		a:visit(object)
		a:finishThing(object)
		splashes += object.Total
		if not object.Done then
			world:check(`{object.Id} {object.Kind} can be painted`, false, `{a:position()} {object.Position}`)
		end
	end
end
world:run(1)
world:check("the village blooms", state.Mode == "Bloom" and state.Done == state.Total, `{state.Mode} {state.Done}/{state.Total}`)
world:note(`{splashes} splashes for the village alone`)
world:check("everybody hears of it", events[1] ~= nil and events[1][1] == "Bloom" or #events > 0)
world:check("bloom is counted", data.Stats.Bloom == 1, data.Stats.Bloom)
world:check("its stripe is back", world.storage.State:GetAttribute("Band_Village") == true)
world:check("found a Tintling on the way", data.Stats.Tintling > 1, data.Stats.Tintling)
world:check("progress is one", world.storage.State.Village:GetAttribute("Progress") == 1)
local keep, hue = Game.Canvas.villager("Quill"), nil
world:run(241)
world:check("the page turns", state.Mode == "Paint" and state.Page == 2, `{state.Mode} {state.Page}`)
world:check("ways and villagers keep their colour", keep.Done and Game.Canvas.openWay())
local changed, grey = 0, 0
for _, object in Game.Canvas.List do
	if object.District == "Village" and not object.Keep then
		grey += if object.Done then 0 else 1
		changed += if object.Hue ~= object.Model:GetAttribute("Hue") then 1 else 0
	end
end
world:check("everything else is grey again", grey > 30 and state.Done == state.Total - grey, `{grey} {state.Done}/{state.Total}`)
world:check("attributes agree", changed == 0)

-- A Blot drinks, gets friendly
a:teleport(Vector3.new(0, 14, 60)) a:fill()
local flower = first(function(object)
	return object.Kind == "Flower" and object.District == "Village"
end)
world:server(function() Game.Canvas.finish(flower) end)
local blot = world:server(function()
	return Game.Blots.spawn("Village", flower.Position + Vector3.new(12, 0, 0))
end)
b:teleport(Vector3.new(300, 14, 10))
a:teleport(Vector3.new(0, 14, -130))
blot.Goal = flower
world:run(22, function() return not flower.Done end)
world:check("a Blot drinks the colour", not flower.Done, `{blot.Mood} {blot.Position} {flower.Position}`)
a:teleport(blot.Position + Vector3.new(10, 4, 0))
a:fill()
local friends = data.Stats.Blot
for _ = 1, 4 do
	if Game.Blots.find(blot.Id) then
		a:splash({ Id = blot.Id, Position = blot.Position }, "Blue", 0.6)
	end
end
world:check("splashes make a friend", data.Stats.Blot == friends + 1, blot.Left)
world:run(4)
world:check("and off it goes", Game.Blots.All[blot.Id] == nil)
-- Ink
a:fill(12)
blot = world:server(function() return Game.Blots.spawn("Village", a:position() - Vector3.new(8, 3, 0)) end)
blot.NextSpit = 0
world:run(6, function() return a:hand().Red + a:hand().Yellow + a:hand().Blue < 36 end)
world:check("ink costs paint", a:hand().Red + a:hand().Yellow + a:hand().Blue == 33, a:hand().Red)
world:server(function() Game.Blots.clear() end)

-- Blots come by themselves where somebody paints
for _, object in Game.Canvas.List do
	if object.District == "Village" and not object.Done and object.Kind ~= "Villager" then
		world:server(function() Game.Canvas.finish(object) end)
		if state.Done >= state.Total * 0.6 then break end
	end
end
world:run(70, function() return next(Game.Blots.All) ~= nil end)
world:check("Blots crawl out of the puddles", next(Game.Blots.All) ~= nil)
world:run(60)

-- The Great Blot
world:server(function()
	Game.Districts.bloom("Bay") Game.Districts.bloom("Meadow")
end)
local great = world.storage.State.GreatBlot
world:run(10, function() return great:GetAttribute("Mode") == "Warning" end)
world:check("the inkwell bubbles", great:GetAttribute("Mode") == "Warning", Game.Districts.Blooms)
a:teleport(Vector3.new(0, 14, 34)) b:teleport(Vector3.new(6, 14, 34))
world:run(18, function() return great:GetAttribute("Mode") == "Fight" end)
world:check("the Great Blot is awake", great:GetAttribute("Mode") == "Fight")
world:check("it wants a colour", great:GetAttribute("Hue") ~= nil and great:GetAttribute("Total") > 0)
local before = a:hand().Red + a:hand().Yellow + a:hand().Blue
a:fill(12)
world:run(12)
world:check("its rain spoils paint", a:hand().Red + a:hand().Yellow + a:hand().Blue < 36, before)
for _ = 1, 120 do
	if great:GetAttribute("Mode") ~= "Fight" then break end
	a:fill()
	for _, base in { "Red", "Yellow", "Blue" } do
		if (great:GetAttribute(base) or 0) > 0 then
			a:splash({ Id = "GreatBlot", Position = Vector3.new(0, 26, 0) }, base)
			break
		end
	end
	world:run(0.1)
end
world:check("it laughs", great:GetAttribute("Mode") == "Won" and data.Stats.Great == 1, great:GetAttribute("Mode"))
world:run(3)
world:check("the last stripe is back", world.storage.State:GetAttribute("Band_Great") == true)
world:run(10)
world:check("and sleeps again", great:GetAttribute("Mode") == "Sleep")
for _, name in { "Hills", "Isles" } do
	world:server(function() Game.Districts.bloom(name) end)
end
world:run(1)
world:check("the whole rainbow shines", world.storage.State:GetAttribute("RainbowUntil") > 0)
local factor = world:server(function() return Game.Rewards.factor(a.player) end)
world:check("everything counts twice", factor >= 2, factor)
world:note(`level {data.Level}, {data.Drops} drops, story step {data.Story.Step}, stamps {(function() local n = 0 for _ in data.Stamps do n += 1 end return n end)()}`)

-- Nonsense from a changed client
for _, args in { { "Splash", "x", nil, "Red", Vector3.zero }, { "Splash", 1, "Village01", "Purple", Vector3.zero }, { "Splash", 1, "Village01", "Red", Vector3.new(0 / 0, 0, 0) }, { "Buy", 5 }, { "Buy", "Nothing" }, { "Wear", "Nose", "Doodler" }, { "Companion", "Nobody" }, { "Travel", "Moon" }, { "Talk", "Nobody" }, { "SaveSettings", { Music = 9, Evil = true } } } do
	a:send(table.unpack(args, 1, 5))
end
world:run(0.5)
world:check("settings stay clean", data.Settings.Music == 0.7 and data.Settings.Evil == nil)
world:finish()
