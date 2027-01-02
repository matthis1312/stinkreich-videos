-- The map: everything that can be painted or found can be reached by somebody who starts at
-- the spawn with empty hands, and nothing stands where it should not.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Reach = require("../lib/Reach")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local world = Harness.boot()
local Game = world.game

-- Two maps: leaves only carry somebody after they have been painted
local plain, all = {}, {}
for _, name in { "Map", "Buildings", "Environment", "InteractiveObjects" } do
	for _, part in world.workspace[name]:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			table.insert(all, part)
			if not string.find(part.Name, "_Leaf") then
				table.insert(plain, part)
			end
		end
	end
end
world:check("solid parts are few", #all < 1600, #all)
local before, after = Reach.new(plain), Reach.new(all)

local function toyOf(object)
	local model = object.Model
	local function point(name)
		local item = model:FindFirstChild(name, true)
		return item and item.WorldPosition
	end
	local radius, height, goal = model:GetAttribute("Radius"), model:GetAttribute("Height"), model:GetAttribute("Goal")
	if object.Fn == "Bounce" then
		local top = point("Top") or object.Position
		return if goal then { Kind = "Fly", At = top, Radius = radius, Goal = goal } else { Kind = "Bounce", At = top, Radius = radius, Height = height }
	elseif object.Fn == "Lift" then
		return { Kind = "Lift", At = point("Lift") or object.Position, Radius = (radius or 4.5) + 1, Height = height or 40 }
	elseif object.Fn == "Float" then
		return { Kind = "Float", At = object.Position, Radius = radius }
	elseif object.Fn == "Stream" then
		local points = {}
		while point("P" .. #points + 1) do
			table.insert(points, point("P" .. #points + 1))
		end
		local fine = {}
		for index = 1, #points - 1 do
			for step = 0, 7 do
				table.insert(fine, points[index]:Lerp(points[index + 1], step / 8))
			end
		end
		table.insert(fine, points[#points])
		return { Kind = "Stream", Points = fine }
	elseif object.Fn == "Rush" and goal then
		return { Kind = "Fly", At = object.Model:GetPivot() * Vector3.new(0, 1.5, 3 - model:GetAttribute("Length") / 2), Radius = 3.5, Goal = goal }
	end
	return nil
end

local range = world:config("Atelier").List.Doodler.Stats.Range
local spawnAt = Game.PlayerManager.Arrivals.Village.Position
local painted, toys = {}, {}
local flood, rounds, leaves = nil, 0, false
repeat
	rounds += 1
	flood = (if leaves then after else before):flood({ spawnAt }, toys)
	local news = 0
	for _, object in Game.Canvas.List do
		if not painted[object] and flood:reaches(object.Box, range - 2) then
			painted[object] = true
			news += 1
			leaves = leaves or object.Fn == "Grow"
			local toy = toyOf(object)
			if toy then
				table.insert(toys, toy)
			end
		end
	end
	if rounds == 1 then
		local own = 0
		for object in painted do
			own += if object.District == "Village" then 1 else 0
		end
		world:check("the village needs nothing but feet", own == Game.Districts.State.Village.Total, `{own}/{Game.Districts.State.Village.Total}`)
	end
until news == 0
for _, object in Game.Canvas.List do
	if not painted[object] then
		world:check(`{object.Id} {object.Kind} can be reached`, false, object.Position)
	end
end
world:check("everything can be painted", true)
world:note(`{#Game.Canvas.List} things, {#toys} toys, {rounds} rounds`)
for _, page in Game.Secrets.Pages do
	world:check(`page {page.Id} can be reached`, flood:touches(page.Position, 5.5), page.Position)
end
for _, spring in Game.Painting.Springs do
	world:check(`{spring.Base} spring of {spring.Model:GetAttribute("District")} can be reached`, flood:touches(spring.Position, 9))
end
for name, frame in Game.PlayerManager.Arrivals do
	world:check(`{name}: there is ground where travellers arrive`, flood:touches(frame.Position + Vector3.new(0, 3, 0), 3), frame.Position)
end

-- Flights end on solid ground with room to stand
for _, toy in toys do
	if toy.Kind == "Fly" then
		local hit = world:server(function()
			return world.workspace:Raycast(toy.Goal + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0))
		end)
		world:check(`the flight to {toy.Goal} ends on the ground`, hit ~= nil and math.abs(hit.Position.Y - toy.Goal.Y) < 3, hit and hit.Position)
	end
end

-- Ids, attributes, places
local ids, problems = {}, {}
for _, object in Game.Canvas.List do
	if ids[object.Id] then
		table.insert(problems, object.Id .. " twice")
	end
	ids[object.Id] = true
	local need = object.Model:GetAttribute("Need")
	if not need or need < 1 or not object.Model:GetAttribute("Hue") then
		table.insert(problems, object.Id .. " without hue or need")
	end
	if world:config("Districts").at(object.Position) ~= object.District then
		table.insert(problems, `{object.Id} {object.Kind} stands in {world:config("Districts").at(object.Position)}`)
	end
end
world:check("things are complete and where they belong", #problems == 0, table.concat(problems, ", "))

-- Springs, villagers and puddles do not stand inside anything
local function inside(position, radius, skip)
	for _, object in Game.Canvas.List do
		if object ~= skip and object.Fn ~= "Creature" and object.Kind ~= "Bunting" then
			local box = object.Box
			local point = box.Frame:PointToObjectSpace(position)
			if math.abs(point.X) < box.Half.X + radius and math.abs(point.Z) < box.Half.Z + radius and math.abs(point.Y) < box.Half.Y then
				return object.Id .. " " .. object.Kind
			end
		end
	end
	return nil
end
for _, spring in Game.Painting.Springs do
	local other = inside(spring.Position, 2)
	world:check(`{spring.Base} spring of {spring.Model:GetAttribute("District")} stands free`, other == nil, other)
end
for name, list in Game.Blots.Puddles do
	world:check(`{name} has three puddles`, #list == 3, #list)
	for index, position in list do
		local other = inside(position + Vector3.new(0, 1, 0), 1)
		world:check(`puddle {index} of {name} stands free`, other == nil, other)
	end
end

-- Nothing that only decorates is in the way, nothing solid is invisible without a reason
local odd = {}
for _, part in all do
	if part.Transparency >= 1 and part.Name ~= "Body" then
		table.insert(odd, part:GetFullName())
	end
end
world:check("no invisible walls", #odd == 0, table.concat(odd, ", "))
local total = 0
for _, part in world.workspace:GetDescendants() do
	total += if part:IsA("BasePart") then 1 else 0
end
world:check("the map stays small enough for phones", total < 14000, total)
world:note(`{total} parts, {#all} of them solid`)
world:finish()
