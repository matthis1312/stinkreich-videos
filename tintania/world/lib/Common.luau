--!nonstrict
-- Things every district has: springs, villagers, animals, flowers, trees.
local Folk = require("../kits/Folk")
local Plants = require("../kits/Plants")
local Toys = require("../kits/Toys")

local Common = {}

function Common.spring(stage, hue, x, z, face, options)
	options = options or {}
	stage:put("Spring", x, z, { In = "InteractiveObjects", Foot = 6, Face = face, Y = options.Y, Attributes = { Spring = hue } }, function(pen, rng)
		Toys.spring(pen, rng, hue)
		pen.Model:AddTag("Spring")
	end)
end

function Common.villager(stage, name, hue, x, z, face)
	stage:put("Villager", x, z, { In = "InteractiveObjects", Hue = hue, Need = 1, Keep = true, Fn = "Villager", Foot = 2, Face = face, Attributes = { Villager = name } }, function(pen)
		Folk.Villagers[name](pen)
	end)
end

-- An animal that sleeps until it is painted. `roam` is how far it goes afterwards.
function Common.animal(stage, kind, hue, x, z, size, roam, options)
	options = options or {}
	stage:put("Animal", x, z, { In = "InteractiveObjects", Hue = hue, Choices = options.Choices, Need = 1, Fn = "Creature", Foot = options.Foot or 2.4, Yaw = options.Yaw or x * 13, Y = options.Y, Patch = false, Attributes = { Animal = kind, Roam = roam } }, function(pen, rng)
		Folk[kind](pen, rng, size)
	end)
end

-- list: { x, z, kind, hue, height }
function Common.flowers(stage, list, choices, face)
	for _, flower in list do
		stage:put("Flower", flower[1], flower[2], { Hue = flower[4], Choices = choices, Need = if flower[5] > 8 then 2 else 1, Foot = 1.2 + flower[5] * 0.12, Patch = 2.5 + flower[5] * 0.35, Face = face }, function(pen, rng)
			Plants[flower[3]](pen, rng, flower[5])
		end)
	end
end

-- list: { x, z, kind, hue, size }
function Common.trees(stage, list, choices, face)
	for _, tree in list do
		stage:put("Tree", tree[1], tree[2], { Hue = tree[4], Choices = choices, Need = 2, Foot = 2.2 * tree[5], Face = face, Patch = 4.4 * tree[5] }, function(pen, rng)
			Plants[tree[3]](pen, rng, tree[5])
		end)
	end
end

-- list: { x, z, yaw, size }
function Common.hedges(stage, list, greens)
	for _, hedge in list do
		stage:put("Hedge", hedge[1], hedge[2], { Foot = 2.6 * hedge[4], Yaw = hedge[3] }, function(pen, rng)
			Plants.hedge(pen, rng, hedge[4], greens)
		end)
	end
end

-- Grass and small flowers around a place. draw = "grass" or "stickers"
function Common.fill(world, stage, draw, center, radius, count, colors, size)
	local dice = stage.Dice
	for index = 1, count do
		local angle, reach = index * 2.399 + center[1], radius * math.sqrt((index - 0.5) / count)
		local x, z = center[1] + math.cos(angle) * reach, center[2] + math.sin(angle) * reach
		local height = stage.Land:height(x, z)
		if height and world.free(stage, x, z, 1.6) and stage.Land:level(x, z, 1.5) then
			stage:put(if draw == "grass" then "Grass" else "Stickers", x, z, { Foot = 0, Yaw = dice:NextInteger(-40, 40) }, function(pen, rng)
				Plants[draw](pen, rng, (size or 1) * rng:NextNumber(0.8, 1.3), colors)
			end)
		end
	end
end

-- Stones and ink grass wherever there is room for them
function Common.scatter(world, stage, center, radius, stones, tufts, color, below)
	local land = stage.Land
	for index = 1, stones + tufts do
		local angle, reach = index * 2.399 + 0.7, radius * math.sqrt((index * 7 % (stones + tufts) + 0.5) / (stones + tufts))
		local x, z = center[1] + math.cos(angle) * reach, center[2] + math.sin(angle) * reach
		local level, height = land:level(x, z, 2)
		if not level or (below and height > below) or not world.free(stage, x, z, 2.6) then
			continue
		end
		if index <= stones then
			stage:put("Stone", x, z, { Foot = 1.8, Yaw = index * 40 }, function(pen, rng)
				Plants.stone(pen, rng, 0.8 + (index % 4) * 0.35, color)
			end)
		else
			stage:doodle(x, z, index * 50, function(pen, rng)
				Plants.tuft(pen, rng, 1 + (index % 3) * 0.35)
			end)
		end
	end
end

return Common
