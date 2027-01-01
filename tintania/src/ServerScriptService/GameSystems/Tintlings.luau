--!nonstrict
--[[
	Tintlings
	Sometimes one slips out of a thing that got its colour back. The longer a player has
	been without luck, the surer the next one is.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Configurations.Tintlings)
local Game = require(script.Parent)
local Gear = require(ReplicatedStorage.Modules.Gear)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Tintlings = {}

local dice = Random.new()

-- One that this player has not met and that likes the hue; nil if there is none left
function Tintlings.pick(data: any, hue: string): string?
	local pool, sum = {}, 0
	for _, id in Config.Order do
		local tintling = Config.List[id]
		if not data.Tintlings[id] and (tintling.Hue == hue or tintling.Hue == "Any") then
			local weight = Config.Weights[tintling.Rarity]
			sum += weight
			table.insert(pool, { Id = id, Weight = weight })
		end
	end
	local roll = dice:NextNumber() * sum
	for _, entry in pool do
		roll -= entry.Weight
		if roll <= 0 then
			return entry.Id
		end
	end
	return nil
end

function Tintlings.give(player: Player, id: string, at: Vector3?)
	local data = Game.DataManager.data(player)
	if data.Tintlings[id] then
		return
	end
	Game.DataManager.set(player, "Tintlings." .. id, true)
	Net.fire(player, "Notice", "Tintling", { Id = id, At = at })
	Game.Rewards.give(player, Rules.Reward.Tintling.Drops, Rules.Reward.Tintling.Xp, "Tintling", at)
	Game.Deeds.note(player, "Tintling", { Id = id })
end

function Tintlings.Init()
	Game.Canvas.Finished:Connect(function(object, helpers, last)
		if not last then
			return
		end
		for player in helpers do
			local data = player.Parent and Game.DataManager.data(player)
			if data then
				local chance = Config.Chance * (if Gear.perk(data) == "Magnet" then 1.6 else 1)
				local found = (data.Misses + 1 >= Config.Patience or dice:NextNumber() < chance) and Tintlings.pick(data, object.Hue)
				if found then
					Game.DataManager.set(player, "Misses", 0)
					Tintlings.give(player, found, object.Position)
				else
					Game.DataManager.set(player, "Misses", data.Misses + 1)
				end
			end
		end
	end)
end

function Tintlings.Start()
	Net.on("Companion", function(player: Player, id: string)
		local data = Game.DataManager.data(player)
		if data and data.Tintlings[id] then
			Game.DataManager.set(player, "Companion", id)
			Game.PlayerManager.refresh(player)
			Game.Painting.refresh(player)
		end
	end)
end

return Tintlings
