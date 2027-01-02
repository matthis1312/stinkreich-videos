--!nonstrict
--[[
	Toybox
	Tries every toy of some districts with the real movement code: drums, streams, warm air,
	run-ups, moon lamps, leaves. Split over several specs so that they can run side by side.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")
local Bot = require("./Bot")
local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local FLAT = Vector3.new(1, 0, 1)

local Toybox = {}

-- A player in a world where everything with a power is painted and no Blot disturbs
function Toybox.open()
	local world = Harness.boot({ Client = true })
	local actor = world:join("Ayla")
	local pilot = Pilot.new(world, actor)
	pilot:play()
	world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
	for _, object in world.game.Canvas.List do
		if object.Fn and object.Fn ~= "Creature" and object.Fn ~= "Glow" and object.Fn ~= "Villager" then
			world:server(world.game.Canvas.finish, object, nil)
		end
	end
	world:run(1.5)
	return { world = world, actor = actor, pilot = pilot, bot = Bot.new(pilot) }
end

function Toybox.try(set, districts)
	local world, actor, pilot, bot = set.world, set.actor, set.pilot, set.bot
	local C = pilot.c
	local wanted = {}
	for _, name in districts do
		wanted[name] = true
	end

	local function stands(seconds)
		return pilot:run(seconds or 4, function()
			return C.Movement.Mode == "Walk" and pilot:root().AssemblyLinearVelocity.Magnitude < 40
		end)
	end

	-- How high does somebody jump on plain ground?
	actor:teleport(Vector3.new(0, 14, 90))
	world:run(0.6)
	local ground = pilot:position().Y
	local function leap()
		local low, high = pilot:position().Y, 0
		pilot:press(Enum.KeyCode.Space)
		pilot:run(0.12)
		pilot:release(Enum.KeyCode.Space)
		pilot:run(2.5, function()
			high = math.max(high, pilot:position().Y - low)
			return high > 2 and C.Movement.Mode == "Walk"
		end)
		return high
	end
	local plain = leap()
	world:check("a jump is as high as planned", plain > 8.5 and plain < 11, plain)

	for _, object in C.Canvas.List do
		if not wanted[object.District] then
			continue
		end
		local model = object.Model
		local goal = model:GetAttribute("Goal")
		local name = `{object.District} {model.Name} {object.Id}`
		if object.Fn == "Bounce" then
			local top = bot:top(object)
			if goal then
				actor:teleport(top + Vector3.new(0, 6, 0))
				pilot:run(1.5, function()
					return C.Movement.Mode == "Fly"
				end)
				world:check(`{name} throws far`, C.Movement.Mode == "Fly", C.Movement.Mode)
				pilot:run(6, function()
					return C.Movement.Mode ~= "Fly"
				end)
				stands()
				local gap = ((pilot:position() - goal) * FLAT).Magnitude
				world:check(`{name} lands at its goal`, gap < 9 and math.abs(pilot:position().Y - 3 - goal.Y) < 4, `{pilot:position()} {goal}`)
			else
				local high = bot:bounce(object)
				local wanted = top.Y + model:GetAttribute("Height")
				world:check(`{name} throws high`, high > wanted - 2.5 and high < wanted + 3, `{high} {wanted}`)
			end
		elseif object.Fn == "Lift" then
			local from = bot:top(object)
			local wanted = from.Y + model:GetAttribute("Height") - 4
			local ok, high = bot:rise(object, wanted)
			pilot:jump(false)
			world:check(`{name} lifts to the top`, ok, `{high} {wanted}`)
		elseif object.Fn == "Stream" then
			local first = model:FindFirstChild("P1", true).WorldPosition
			local count = 1
			while model:FindFirstChild("P" .. count + 1, true) do
				count += 1
			end
			local last = model:FindFirstChild("P" .. count, true).WorldPosition
			for way, ends in { there = { first, last }, back = { last, first } } do
				actor:teleport(ends[1] + Vector3.new(0, 3.4, 0))
				pilot:run(2, function()
					return C.Movement.Mode == "Ride"
				end)
				world:check(`{name} takes somebody along ({way})`, C.Movement.Mode == "Ride", C.Movement.Mode)
				local start = world:now()
				pilot:run(8, function()
					return C.Movement.Mode ~= "Ride"
				end)
				local seconds = world:now() - start
				local gap = ((pilot:position() - ends[2]) * FLAT).Magnitude
				world:check(`{name} ends where it should ({way})`, gap < 8 and seconds < 7, `{pilot:position()} {ends[2]} {seconds} s`)
				stands()
				local out = ((pilot:position() - ends[2]) * FLAT).Magnitude
				world:check(`{name} puts its guest on dry land ({way})`, out < 26 and pilot:position().Y > 2, `{pilot:position()} {C.Movement.Mode}`)
				-- Nobody is carried back against their will
				pilot:run(2)
				world:check(`{name} lets go ({way})`, C.Movement.Mode == "Walk", C.Movement.Mode)
			end
		elseif object.Fn == "Rush" then
			local pivot, long = object.Pivot, model:GetAttribute("Length")
			actor:teleport((pivot * CFrame.new(0, 3.5, long / 2 - 1)).Position)
			world:run(0.3)
			pilot:look(pivot.LookVector)
			pilot:stick(0, -1)
			local fast, flew = 0, false
			pilot:run(3, function()
				local velocity = pilot:root().AssemblyLinearVelocity * FLAT
				fast = math.max(fast, velocity.Magnitude)
				flew = flew or C.Movement.Mode == "Fly"
				return flew or ((pilot:position() - pivot.Position) * FLAT).Magnitude > long
			end)
			pilot:stick(0, 0)
			world:check(`{name} is fast`, fast > 45, fast)
			if goal then
				world:check(`{name} ends in a leap`, flew)
				pilot:run(6, function()
					return C.Movement.Mode ~= "Fly"
				end)
				stands()
				local gap = ((pilot:position() - goal) * FLAT).Magnitude
				world:check(`{name} lands at its goal`, gap < 10 and math.abs(pilot:position().Y - 3 - goal.Y) < 4, `{pilot:position()} {goal}`)
			end
		elseif object.Fn == "Float" then
			actor:teleport(object.Position + Vector3.new(5, 4, 0))
			world:run(0.8)
			local high = leap()
			world:check(`{name} takes the weight away`, high > plain * 2, `{high} {plain}`)
		end
	end

	-- Leaves grow into steps
	for _, object in C.Canvas.List do
		if wanted[object.District] and object.Fn == "Grow" and object.Model.Name == "LeafStairs" then
			local leaves = {}
			for _, part in object.Model:GetDescendants() do
				if part:IsA("BasePart") and part.CanCollide and string.find(part.Name, "_Leaf") then
					table.insert(leaves, part)
				end
			end
			table.sort(leaves, function(a, b)
				return a.Position.Y < b.Position.Y
			end)
			actor:teleport(leaves[1].Position + Vector3.new(0, 4, 0))
			world:run(0.4)
			for _, leaf in leaves do
				pilot:walkTo(leaf.Position, 2, 0.8)
			end
			local last = leaves[#leaves].Position
			world:check("the leaf stairs carry somebody to the top", math.abs(pilot:position().Y - 3 - last.Y) < 2.5, `{pilot:position()} {last}`)
		end
	end
end

return Toybox
