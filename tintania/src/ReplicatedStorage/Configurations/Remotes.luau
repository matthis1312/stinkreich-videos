--!strict
--[[
	Remotes
	Everything client and server may say to each other. What is not listed here does not
	exist. Rate and Burst limit how often a player may send; Args are checked before any
	game code sees them. Range, cost and timing are checked by the systems themselves.
]]
local V = require(script.Parent.Parent.Modules.Validate)

export type ClientRemote = { Rate: number, Burst: number, Args: { V.Validator } }

local BASE = V.oneOf({ "Red", "Yellow", "Blue" })

local ClientToServer: { [string]: ClientRemote } = {
	Ready = { Rate = 0.5, Burst = 3, Args = {} },
	SaveSettings = { Rate = 1, Burst = 6, Args = { function(value)
		return type(value) == "table"
	end } },

	-- Painting: running number, id of the thing (nil = just for fun), colour, where it lands
	Splash = { Rate = 6, Burst = 8, Args = { V.integer(1, 2 ^ 31), V.optional(V.id), BASE, V.position } },

	-- Walking about
	Talk = { Rate = 2, Burst = 4, Args = { V.id } },
	Travel = { Rate = 0.5, Burst = 2, Args = { V.id } },

	-- Atelier and sketchbook
	Buy = { Rate = 3, Burst = 6, Args = { V.id } },
	Wear = { Rate = 4, Burst = 10, Args = { V.oneOf({ "Brush", "Parasol", "Hat", "Trail" }), V.optional(V.id) } },
	BuyPots = { Rate = 2, Burst = 4, Args = {} },
	Companion = { Rate = 3, Burst = 6, Args = { V.id } },
}

-- These arrive for certain and in order
local ServerToClient: { string } = {
	"Profile", -- the whole profile, once
	"Patch", -- { { path, value } ... }
	"Pots", -- red, yellow, blue, how much each holds
	"Painted", -- answer to Splash: number, result, colour, what is left in that pot
	"Reward", -- drops, xp, reason, where
	"Notice", -- something to tell the player: kind, details
	"Event", -- something that happens to everybody: kind, details
}

-- These are only for show; one of them may get lost
local Unreliable: { string } = {
	"Splat", -- somebody else's splash: player, id, colour, where
}

return {
	ClientToServer = ClientToServer,
	ServerToClient = ServerToClient,
	Unreliable = Unreliable,
}
