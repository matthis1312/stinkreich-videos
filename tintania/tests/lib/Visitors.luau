--!nonstrict
--[[
	Visitors
	For the tests about saving: lets people with a given record in the store come in, whether
	their profile opens or not.
]]
local serde = require("@lune/serde")
local Harness = require("./Harness")
local Services = require("../../../eclipse/tests/emulator/Services")

local STORE = "global/Tintania_Profiles_v1"
local Visitors = {}

Visitors.Store = Services

function Visitors.open()
	local world = Harness.boot()
	local Game = world.game
	local Template = world.emulator:serverModule("ServerScriptService/DataManager/Template")
	local number = 0
	local self = { world = world, game = Game }

	function self.stored(userId)
		return Services.stores[STORE]["player_" .. userId]
	end
	function self.text(value)
		return serde.encode("json", value)
	end
	function self.time()
		return math.floor(1_790_000_000 + world:now())
	end
	-- A record the way it lies in the store
	function self.record(more, session)
		local data = world:server(Template.create)
		for key, value in more or {} do
			data[key] = value
		end
		return { Data = data, Session = session, Meta = { Version = 1, Saved = 0 } }
	end
	function self.enter(name, content, userId)
		if not userId then
			number += 1
			userId = 5000 + number
		end
		if content then
			Services.stores[STORE]["player_" .. userId] = content
		end
		return world.emulator:addClient({ name = name, userId = userId, headless = true }).serverPlayer, userId
	end
	function self.data(player)
		return Game.DataManager.data(player)
	end
	function self.opened(player, seconds)
		world:run(seconds or 8, function()
			return Game.DataManager.data(player) ~= nil or player.__kicked ~= nil
		end)
		return Game.DataManager.data(player)
	end
	-- What somebody who is not let in gets to read
	function self.sentAway(player, seconds)
		world:run(seconds, function()
			return player.__kicked ~= nil
		end)
		return player.__kicked
	end
	function self.leave(player, seconds)
		world.emulator:removePlayer(player)
		world:run(seconds or 2)
	end
	return self
end

return Visitors
