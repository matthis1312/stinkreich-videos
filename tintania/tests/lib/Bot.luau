--!nonstrict
--[[
	Bot
	A person who plays: follows the arrow of the Guide, walks around what is in the way, takes
	a moment to aim, fills empty pots. Everything goes through the Pilot, so through real
	input. Used for whole stretches of the game and to measure how long they take.

		local bot = Bot.new(pilot)
		bot:paint(object)
		bot:story("Talk")       plays until this step of the story is done
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode
local FLAT = Vector3.new(1, 0, 1)

local Bot = {}
Bot.__index = Bot

function Bot.new(pilot, options)
	options = options or {}
	local self = setmetatable({
		pilot = pilot,
		world = pilot.world,
		actor = pilot.actor,
		c = pilot.c,
		React = options.React or 0.3, -- seconds to look for the next thing
		Log = options.Log,
		Side = 1,
		Stuck = 0,
	}, Bot)
	self.Extents = self.world.emulator:clientModule(pilot.client, "ReplicatedStorage/Modules/Extents")
	self.Errands = self.world:config("Errands")
	return self
end

function Bot:say(text)
	if self.Log then
		print(string.format("  %6.1f  %s", self.world:now(), text))
	end
end

function Bot:time()
	return self.world:now()
end

-- Runs towards a point the way people do: whoever gets stuck jumps, then walks around it
function Bot:walk(goal, near, seconds)
	local pilot = self.pilot
	local deadline = self:time() + (seconds or 20)
	local best, since = math.huge, self:time()
	local around, turn = 0, 0
	while self:time() < deadline do
		local offset = (goal - pilot:position()) * FLAT
		local distance = offset.Magnitude
		if distance < near then
			pilot:stick(0, 0)
			return true
		end
		if distance < best - 1 then
			best, since = distance, self:time()
		end
		local direction = offset.Unit
		if self:time() < around then
			direction = roblox.CFrame.Angles(0, turn, 0) * direction
		elseif self:time() - since > 1.6 then
			-- Around it, sometimes on the other side
			self.Side = -self.Side
			turn = self.Side * (1.1 + (self.Stuck % 3) * 0.3)
			self.Stuck += 1
			around = self:time() + 1.1 + (self.Stuck % 2) * 0.6
			since, best = around, math.huge
		elseif self:time() - since > 0.5 then
			pilot:jump(true)
			pilot:run(0.1)
			pilot:jump(false)
		end
		pilot:look(direction)
		pilot:stick(0, -1)
		pilot:run(0.1)
	end
	pilot:stick(0, 0)
	return false
end

function Bot:pots()
	return self.c.State.Pots
end

-- To the nearest spring of a colour, and stays until the pot is full
function Bot:fill(base)
	local pilot = self.pilot
	local best, closest = nil, math.huge
	for _, spring in self.c.Fx.Springs do
		local gap = (spring.Position - pilot:position()).Magnitude
		if (not base or spring.Base == base) and gap < closest then
			best, closest = spring, gap
		end
	end
	if not best then
		return false
	end
	self:walk(best.Position, 8, 40)
	pilot:run(4, function()
		return self:pots()[best.Base] >= self.c.State.size(best.Base)
	end)
	self:say(`{best.Base} is full ({self:pots()[best.Base]})`)
	return true
end

-- Paints one thing with everything it wants. Returns true when it is finished.
function Bot:paint(object, seconds)
	local pilot = self.pilot
	local deadline = self:time() + (seconds or 60)
	local range = self.c.State.brush().Range
	local near = range - 14
	local failed = 0
	while not object.Done and self:time() < deadline do
		local base = nil
		for _, name in { "Red", "Yellow", "Blue" } do
			if (object.Left[name] or 0) > 0 and (not base or (self:pots()[base] < 1 and self:pots()[name] > 0)) then
				base = name
			end
		end
		if not base then
			-- The server has not answered yet
			pilot:run(0.2)
			continue
		end
		if self:pots()[base] < 1 then
			self:fill(base)
		end
		local at = self.Extents.nearest(object.Box, pilot:position() + Vector3.new(0, 1.5, 0))
		if (at - pilot:position()).Magnitude > near then
			local edge = (at - pilot:position()) * FLAT
			if not self:walk(at, math.min(near - 4, edge.Magnitude), 20) then
				near = math.max(near - 8, 8)
			end
			continue
		end
		if self.c.Brush.Base ~= base then
			pilot:dip(base)
		end
		pilot:look((at - pilot:position()) * FLAT)
		pilot:run(0.1)
		pilot:aim(at)
		pilot:run(self.React)
		local target = self.c.Brush.Target
		if failed > 2 or (pilot.c.Device.Kind == "Keys" and (not target or target.Id ~= object.Id)) then
			failed = 0
			-- Something else is in front of it
			near = math.max(near - 9, 6)
			local way = (at - pilot:position()) * FLAT
			if way.Magnitude > near then
				self:walk(at, near, 6)
			else
				self:walk(pilot:position() + roblox.CFrame.Angles(0, 1.2 * self.Side, 0) * (way.Unit * 9), 2, 2)
				self.Side = -self.Side
			end
			continue
		end
		local before = object.Left[base] or 0
		for _ = 1, before do
			if self:pots()[base] > 0 and self.c.Brush.wants({ Id = object.Id, Object = object }, base) > 0 then
				pilot:splash(at)
				pilot:run(self.c.State.brush().Cooldown + 0.03)
			end
		end
		pilot:run(0.25)
		failed = if (object.Left[base] or 0) < before then 0 else failed + 1
	end
	return object.Done
end

-- The nearest grey thing of this place
function Bot:grey(test)
	local place = self.pilot.client.player:GetAttribute("District")
	return self.c.Canvas.nearest(self.pilot:position(), function(object)
		return not object.Done and object.District == place and (not test or test(object))
	end)
end

-- Begins a conversation or goes on with it, the way it is done on the device
function Bot:speak()
	local pilot, kind = self.pilot, self.c.Device.Kind
	if kind == "Touch" then
		pilot:click(if self.c.Talk.Current then "Dialogue/Next" else "Signs/Talk")
	else
		pilot:tap(if kind == "Pad" then K.ButtonX else K.E)
	end
end

function Bot:talk(name)
	local pilot = self.pilot
	local object = nil
	for _, entry in self.c.Canvas.List do
		if entry.Villager == name then
			object = entry
		end
	end
	self:walk(object.Position, 7, 30)
	pilot:run(0.4)
	self:speak()
	pilot:run(0.3)
	local spoke = self.c.Talk.Current ~= nil
	for _ = 1, 8 do
		if not self.c.Talk.Current then
			break
		end
		pilot:run(1.5)
		self:speak()
		pilot:run(0.3)
	end
	return spoke
end

function Bot:blot()
	local blot = self.c.Blots.nearest(self.pilot:position(), nil)
	if not blot then
		return false
	end
	local pilot = self.pilot
	local deadline = self:time() + 40
	while blot.Mood ~= "Happy" and self.c.Blots.All[blot.Id] and self:time() < deadline do
		local base = nil
		for _, name in { "Red", "Yellow", "Blue" } do
			base = if self:pots()[name] > 0 then name else base
		end
		if not base then
			self:fill(nil)
			continue
		end
		if (blot.Position - pilot:position()).Magnitude > 28 then
			self:walk(blot.Position, 20, 4)
			continue
		end
		if self.c.Brush.Base ~= base then
			pilot:dip(base)
		end
		pilot:look((blot.Position - pilot:position()) * FLAT)
		pilot:run(0.1)
		pilot:aim(blot.Position + Vector3.new(0, 1, 0))
		pilot:run(0.15)
		pilot:splash(blot.Position + Vector3.new(0, 1, 0))
		pilot:run(0.5)
	end
	return blot.Mood == "Happy" or not self.c.Blots.All[blot.Id]
end

function Bot:step()
	local progress = self.c.State.get("Story")
	return progress and self.Errands.Story[progress.Step]
end

-- Does what the arrow shows until the step with this name is behind it
function Bot:story(id, seconds)
	local pilot = self.pilot
	local goal = table.find(self.Errands.Story, id)
	for index, step in self.Errands.Story do
		goal = if step.Id == id then index else goal
	end
	local deadline = self:time() + (seconds or 240)
	while self:time() < deadline do
		local progress = self.c.State.get("Story")
		if progress.Step > goal then
			return true
		end
		pilot:run(0.4)
		local target = self.c.Guide.Goal
		if not target then
			pilot:run(0.4)
			continue
		end
		if target.Kind == "Spring" then
			self:fill(target.Base)
		elseif target.Kind == "Thing" or target.Object and not target.Object.Done then
			self:say(`paints {target.Object.Id} {target.Object.Kind} ({target.Kind})`)
			self:paint(target.Object)
		elseif target.Kind == "Quill" or target.Kind == "Palette" then
			self:say(`talks to {target.Kind}`)
			self:talk(target.Kind)
		elseif target.Kind == "Gateway" then
			self:say(`takes the {target.Object.Kind} to {target.Object.Gateway}`)
			self:gateway(target.Object)
		elseif target.Kind == "Blot" then
			self:say("cheers up a Blot")
			self:blot()
		else
			return false
		end
	end
	return false
end

--------------------------------------------------------------------------------
-- TOYS
--------------------------------------------------------------------------------
-- The painted thing of a kind that is nearest to a place
function Bot:toy(fn, x, z)
	local best, closest = nil, math.huge
	for _, object in self.c.Canvas.List do
		if object.Fn == fn then
			local gap = (object.Position * FLAT - Vector3.new(x, 0, z)).Magnitude
			if gap < closest then
				best, closest = object, gap
			end
		end
	end
	return best
end

function Bot:top(object)
	local point = object.Model:FindFirstChild("Top", true) or object.Model:FindFirstChild("Lift", true)
	return if point then point.WorldPosition else object.Position
end

-- Steers to a point with the parasol open. Ends when `done` says so, or on the ground.
function Bot:glide(goal, seconds, done)
	local pilot = self.pilot
	local movement = self.c.Movement
	local deadline = self:time() + seconds
	pilot:jump(true)
	while self:time() < deadline do
		if done and done() then
			break
		end
		local offset = (goal - pilot:position()) * FLAT
		if offset.Magnitude > 1.5 then
			pilot:look(offset.Unit)
			pilot:stick(0, -1)
		else
			pilot:stick(0, 0)
		end
		pilot:run(0.05)
		if movement.Mode == "Walk" and self:time() > deadline - seconds + 0.5 then
			break
		end
	end
	pilot:stick(0, 0)
	pilot:jump(false)
	pilot:run(0.1)
	return done ~= nil and done()
end

-- Falls onto a drum or a mushroom. Returns the highest point of the feet.
function Bot:bounce(object, goal, seconds, done)
	local pilot = self.pilot
	self.actor:teleport(self:top(object) + Vector3.new(0, 6, 0))
	local high = -math.huge
	pilot:run(2, function()
		return pilot:root().AssemblyLinearVelocity.Y > 20
	end)
	pilot:run(3, function()
		high = math.max(high, pilot:position().Y - 3)
		return pilot:root().AssemblyLinearVelocity.Y < 6
	end)
	if goal then
		return self:glide(goal, seconds or 4, done), high
	end
	return high, high
end

-- Warm air: stays in it until `height` (of the feet) is reached. Jump is still held then.
function Bot:rise(object, height)
	local pilot = self.pilot
	local from = self:top(object)
	self.actor:teleport(from + Vector3.new(0, 4, 0))
	pilot:jump(true)
	pilot:run(0.1)
	pilot:jump(false)
	pilot:run(0.15)
	pilot:jump(true)
	local high = -math.huge
	pilot:run(9, function()
		local offset = (from - pilot:position()) * FLAT
		if offset.Magnitude > 2 then
			pilot:look(offset.Unit)
			pilot:stick(0, -0.4)
		else
			pilot:stick(0, 0)
		end
		high = math.max(high, pilot:position().Y - 3)
		return high >= height
	end)
	-- The parasol stays open: what follows decides where to
	return high >= height, high
end

-- Gets to a point by all means a player has: running, jumping whenever it is higher or the way
-- is blocked, and the open parasol while falling. Ends when `done` says so.
function Bot:reach(goal, seconds, done)
	local pilot = self.pilot
	local movement = self.c.Movement
	local deadline = self:time() + seconds
	local held, since, closest = movement.holdsJump(), self:time(), math.huge
	while self:time() < deadline and not done() do
		local offset = (goal - pilot:position()) * FLAT
		if offset.Magnitude > 0.8 then
			pilot:look(offset.Unit)
			pilot:stick(0, -1)
		else
			pilot:stick(0, 0)
		end
		if offset.Magnitude < closest - 0.5 then
			closest, since = offset.Magnitude, self:time()
		end
		local stands = movement.Mode == "Walk"
		local wants = if stands then goal.Y > pilot:position().Y + 2.5 or self:time() - since > 0.4 else true
		if stands and held then
			-- It has to be let go before the next jump counts
			pilot:jump(false)
			held = false
		elseif wants and not held then
			pilot:jump(true)
			held = true
		end
		pilot:run(0.05)
	end
	if held then
		pilot:jump(false)
	end
	pilot:stick(0, 0)
	return done()
end

-- Over stepping stones: runs and jumps from one to the next
function Bot:hops(points)
	local pilot = self.pilot
	for _, point in points do
		local deadline = self:time() + 5
		local landed = false
		while self:time() < deadline and not landed do
			local offset = (point - pilot:position()) * FLAT
			pilot:look(offset)
			pilot:stick(0, if offset.Magnitude > 1.5 then -1 else 0)
			if self.c.Movement.Mode == "Walk" then
				landed = offset.Magnitude < 4 and math.abs(pilot:position().Y - 3 - point.Y) < 3
				pilot:jump(false)
				pilot:run(0.05)
				if not landed then
					pilot:jump(true)
				end
			end
			pilot:run(0.05)
		end
		pilot:jump(false)
		pilot:stick(0, 0)
		if not landed then
			return false, point
		end
	end
	return true
end

-- Uses one of the four ways out of the village. Returns true on arrival.
function Bot:gateway(object)
	local pilot, player = self.pilot, self.pilot.client.player
	local start = player:GetAttribute("District")
	local function away()
		return player:GetAttribute("District") == object.Gateway
	end
	local function wait(seconds)
		pilot:run(seconds, function()
			return away() and self.c.Movement.Mode == "Walk"
		end)
		return away()
	end
	local pivot = object.Pivot
	if object.Fn == "Rush" then
		local length = object.Model:GetAttribute("Length")
		self:walk((pivot * roblox.CFrame.new(0, 0, length / 2 + 2)).Position, 2.5, 30)
		self:walk((pivot * roblox.CFrame.new(0, 0, -length / 2 - 3)).Position, 2, 4)
		pilot:stick(0, 0)
	elseif object.Fn == "Bounce" then
		local top = object.Model:FindFirstChild("Top", true).WorldPosition
		self:walk(top, 2, 30)
		pilot:jump(true)
		pilot:run(0.3)
		pilot:jump(false)
	elseif object.Fn == "Stream" then
		self:walk(object.Model:FindFirstChild("P1", true).WorldPosition, 1.5, 30)
	else
		-- A bridge: over its points, one after the other
		local long = object.Box.Half.X
		local first = if (pivot * roblox.CFrame.new(long, 0, 0)).Position.X > pivot.Position.X then 1 else -1
		for index = 4, -4, -1 do
			self:walk((pivot * roblox.CFrame.new(first * long * index / 4, 0, 0)).Position, 4, 8)
		end
		self:walk(pivot.Position + Vector3.new(-long - 20, 0, 0), 3, 8)
	end
	local arrived = wait(8)
	self:say(`{start} -> {player:GetAttribute("District")}`)
	return arrived
end

return Bot
