--!nonstrict
--[[
	Friends
	Helpers for tests with several real clients on one server.

		local party = Friends.open()
		local ayla = party:join("Ayla")            { actor, pilot }
		party:differences(ayla, ben)               things and parts that look different
]]
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Friends = {}
Friends.__index = Friends

function Friends.open()
	local world = Harness.boot({ Client = true })
	world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
	return setmetatable({ world = world, game = world.game }, Friends)
end

function Friends:join(name, options)
	local actor = self.world:join(name, options)
	local pilot = Pilot.new(self.world, actor)
	self.world:check(`{name} gets into the game`, pilot:play())
	return { actor = actor, pilot = pilot, c = pilot.c, client = actor.client }
end

function Friends:pick(test)
	for _, object in self.game.Canvas.List do
		if test(object) then
			return object
		end
	end
	return nil
end

-- How many things and parts look different on two screens
function Friends:differences(one, two)
	local state, looks, example = 0, 0, nil
	for id, object in one.c.Canvas.Objects do
		local twin = two.c.Canvas.Objects[id]
		if not twin or twin.Done ~= object.Done or twin.Hue ~= object.Hue or twin.Left.Red ~= object.Left.Red or twin.Left.Yellow ~= object.Left.Yellow or twin.Left.Blue ~= object.Left.Blue then
			state += 1
			example = example or id
			continue
		end
		if object.Live and twin.Live then
			for index, piece in object.Pieces do
				local a, b = piece.Part, twin.Pieces[index] and twin.Pieces[index].Part
				if not b or a.Color ~= b.Color or math.abs(a.Transparency - b.Transparency) > 0.01 or (a.Size - b.Size).Magnitude > 0.01 then
					looks += 1
					example = example or `{id} {a.Name}`
				end
			end
		end
	end
	return state, looks, example
end

-- How many things somebody sees differently than the server
function Friends:wrong(one)
	local count = 0
	for _, object in self.game.Canvas.List do
		local seen = one.c.Canvas.Objects[object.Id]
		if not seen or seen.Done ~= object.Done or seen.Hue ~= object.Hue then
			count += 1
		end
	end
	return count
end

function Friends:same(label, one, two)
	local state, looks, example = self:differences(one, two)
	self.world:check(label, state == 0 and looks == 0, `{state} things, {looks} parts differ: {example}`)
end

-- The player with this name as somebody else's client knows them
function Friends:seen(one, name)
	return one.client.dm:GetService("Players"):FindFirstChild(name)
end

return Friends
