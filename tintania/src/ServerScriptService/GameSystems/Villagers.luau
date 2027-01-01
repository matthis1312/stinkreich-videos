--!nonstrict
-- Talking to somebody. What they say is up to the client; that they did is noted here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)

local Villagers = {}

local REACH = 18
local met: { [Player]: { [string]: boolean } } = {}

function Villagers.Start()
	Net.on("Talk", function(player: Player, name: string)
		local object = Game.Canvas.villager(name)
		local root = Game.PlayerManager.root(player)
		if not object or not object.Done or not root or (root.Position - object.Position).Magnitude > REACH then
			return
		end
		met[player] = met[player] or {}
		local first = not met[player][name]
		met[player][name] = true
		Game.Deeds.note(player, "Talk", { Villager = name, First = first })
	end)
	Players.PlayerRemoving:Connect(function(player)
		met[player] = nil
	end)
end

return Villagers
