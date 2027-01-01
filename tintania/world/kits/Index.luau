--!nonstrict
-- Everything that can be drawn, for the catalogue.
local roblox = require("@lune/roblox")
local Load = require("../lib/Load")
local Folk = require("./Folk")
local Hills = require("./Hills")
local Houses = require("./Houses")
local Isles = require("./Isles")
local Plants = require("./Plants")
local Shore = require("./Shore")
local Toys = require("./Toys")
local Wardrobe = require("./Wardrobe")

local list = {}
local function add(group, name, options, draw, extra)
	local entry = { Group = group, Name = name, Options = options, Draw = draw }
	for key, value in extra or {} do
		entry[key] = value
	end
	table.insert(list, entry)
end

local function flower(name, hue, height)
	add("plants", name, { Hue = hue }, function(pen, rng)
		Plants[name](pen, rng, height)
		pen:patch(4, Plants.Meadow)
		Plants.sprouts(pen, rng, 4, 3)
	end)
end
flower("daisy", "Red", 7)
flower("tulip", "Violet", 6)
flower("poppy", "Orange", 6)
flower("bell", "Blue", 8)
flower("ringflower", "Yellow", 7)
for name, hue in { circletree = "Green", stacktree = "Blue", foldtree = "Orange", bush = "Green" } do
	add("plants", name, { Hue = hue }, function(pen, rng)
		Plants[name](pen, rng, 1)
		pen:patch(5, Plants.Meadow)
		Plants.sprouts(pen, rng, 5, 3)
	end)
end

local function house(name, hue, ...)
	local rest = { ... }
	add("houses", name, { Hue = hue }, function(pen, rng)
		Houses[name](pen, rng, table.unpack(rest))
	end)
end
house("tallhouse", "Blue")
house("shop", "Orange", "palette")
house("roundhouse", "Violet")
house("pencilTower", "Red", 46, 5)
house("inkwell", "Blue")
house("quill", "Violet")
house("lamp", "Yellow")
house("stall", "Green")
house("planter", "Red")
house("fence", "Blue", 12)
house("well", "Red")
house("bench", "Blue")
add("houses", "bunting", { Hue = "Orange" }, function(pen)
	Houses.bunting(pen, roblox.Vector3.new(-8, 9, 0), roblox.Vector3.new(8, 9, 0), 2)
end)

local V = roblox.Vector3.new
local function toy(name, hue, draw, extra)
	add("toys", name, { Hue = hue }, draw, extra)
end
toy("drum", "Yellow", function(pen, rng) Toys.drum(pen, rng, 4) end)
toy("mushroom", "Yellow", function(pen, rng) Toys.mushroom(pen, rng) end)
toy("leafbridge", "Green", function(pen, rng) Toys.leafbridge(pen, rng, { V(-20, 0, 0), V(-8, 3, 2), V(8, 3, -2), V(20, 0, 0) }, 4) end, { Figure = false })
toy("leafstairs", "Green", function(pen, rng) Toys.leafstairs(pen, rng, 7, 1, 20) end, { Figure = false })
toy("stream", "Blue", function(pen, rng) Toys.stream(pen, rng, { V(-24, 1, 0), V(-8, 12, 6), V(10, 9, -4), V(24, 1, 0) }) end, { Figure = false })
toy("stove", "Red", function(pen, rng) Toys.stove(pen, rng, 16) end)
toy("rush", "Orange", function(pen, rng) Toys.rush(pen, rng) end)
toy("moonlamp", "Violet", function(pen, rng) Toys.moonlamp(pen, rng) end)
for _, hue in { "Red", "Yellow", "Blue" } do
	add("toys", "spring" .. hue, {}, function(pen, rng) Toys.spring(pen, rng, hue) end)
end
toy("easel", "Yellow", function(pen, rng) Toys.easel(pen, rng) end)

local function shore(name, hue, ...)
	local rest = { ... }
	add("shore", name, { Hue = hue }, function(pen, rng)
		Shore[name](pen, rng, table.unpack(rest))
	end)
end
shore("boat", "Red", 14)
shore("umbrella", "Orange")
shore("wave", "Blue", 1.6)
shore("hut", "Blue")
shore("palm", "Green", 12)
shore("shell", "Violet", 1)
shore("starfish", "Orange", 1)
shore("coral", "Red", 1)
shore("chair", "Yellow")
shore("lighthouse", "Red")
shore("buoy", "Red")
shore("whale", "Blue")

local function hill(name, hue, ...)
	local rest = { ... }
	add("hills", name, { Hue = hue }, function(pen, rng)
		Hills[name](pen, rng, table.unpack(rest))
	end)
end
hill("clayhouse", "Orange")
hill("balloon", "Red", 1, 8)
hill("kite", "Yellow", 12)
hill("quilt", "Orange", 4)
hill("pumpkin", "Orange", 1.2)
hill("sheaf", "Yellow", 1)
hill("tent", "Red")
hill("cactus", "Green", 1)
hill("grandballoon", "Red")
local function isle(name, hue, ...)
	local rest = { ... }
	add("isles", name, { Hue = hue }, function(pen, rng)
		Isles[name](pen, rng, table.unpack(rest))
	end)
end
isle("starlamp", "Yellow", 8)
isle("swirl", "Blue", 1)
isle("planet", "Orange", 1)
isle("spiraltree", "Violet", 1)
isle("telescope", "Violet")
isle("books", "Red", 5)
isle("chimes", "Blue")
isle("cloudpad", "Violet", 6)
isle("observatory", "Violet")

local hues = { Quill = "Violet", Palette = "Red", Crumb = "Orange", Pip = "Yellow", Fold = "Blue", Stitch = "Orange", Orbit = "Violet", Poppy = "Green", Smudge = "Green" }
for _, name in Folk.VillagerNames do
	add("folk", name, { Hue = hues[name] }, function(pen)
		Folk.Villagers[name](pen)
	end)
end
for name, hue in { snail = "Green", bee = "Yellow", crab = "Red", butterfly = "Violet", crane = "Orange" } do
	add("animals", name, { Hue = hue }, function(pen, rng)
		Folk[name](pen, rng, 1)
	end)
end
add("blots", "blot", {}, function(pen)
	Folk.blot(pen)
end)
add("blots", "greatblot", {}, function(pen)
	Folk.greatblot(pen)
end)
local Tintlings = Load.module("ReplicatedStorage/Configurations/Tintlings")
for _, name in Tintlings.Order do
	add("tintlings", name, {}, function(pen)
		Folk.tintling(pen, Tintlings.List[name].Look)
	end, { Figure = false, Yaw = 20, Pitch = 10 })
end

local Atelier = Load.module("ReplicatedStorage/Configurations/Atelier")
for _, name in Atelier.Order do
	local kind = Atelier.List[name].Kind
	if Wardrobe[kind] then
		add("wardrobe", kind .. name, {}, function(pen)
			Wardrobe[kind][name](pen)
		end, { Figure = false, Yaw = 20, Pitch = if kind == "Parasol" then 24 else 12, Floor = false })
	end
end

return list
