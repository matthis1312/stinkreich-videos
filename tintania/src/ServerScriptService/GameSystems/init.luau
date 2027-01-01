--!nonstrict
--[[
	GameSystems
	Registry of everything that runs on the server. Systems reach each other through this
	table, so they never have to require one another:

		local Game = require(script.Parent)
		Game.Rewards.give(player, 5, 10, "Thing")

	A system is a module with any of
	  Init()   connect to other systems
	  Start()  begin work
]]
local ServerScriptService = game:GetService("ServerScriptService")

local GameSystems: any = {}

-- DataManager starts last: profiles only load once everyone is listening
local ORDER = { "Rewards", "Deeds", "Canvas", "Districts", "Painting", "Tintlings", "Secrets", "Blots", "GreatBlot", "Atelier", "Villagers", "PlayerManager", "DataManager" }

function GameSystems.load()
	for _, name in ORDER do
		GameSystems[name] = require(script:FindFirstChild(name) or ServerScriptService:FindFirstChild(name))
	end
end

function GameSystems.start()
	for _, phase in { "Init", "Start" } do
		for _, name in ORDER do
			local call = GameSystems[name][phase]
			if call then
				call()
			end
		end
	end
end

return GameSystems
