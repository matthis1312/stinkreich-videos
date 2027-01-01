--!nonstrict
--[[
	Rewards
	Drops of colour (the currency) and experience. Everything a player earns goes through
	`give`, so bonuses apply everywhere and nothing is ever counted on the client.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Game = require(script.Parent)
local Levels = require(ReplicatedStorage.Modules.Levels)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Rewards = {}

local withFriend: { [Player]: boolean } = {}

-- Twice as much while the whole rainbow shines, a little more with a friend around
function Rewards.factor(player: Player): number
	local factor = 1
	if Workspace:GetServerTimeNow() < (ReplicatedStorage.State:GetAttribute("RainbowUntil") or 0) then
		factor *= Rules.Reward.Rainbow
	end
	if withFriend[player] then
		factor *= Rules.Reward.Friend
	end
	return factor
end

-- `at` is where the drops fly out of, nil = just counted
function Rewards.give(player: Player, drops: number, xp: number, reason: string, at: Vector3?)
	local DataManager = Game.DataManager
	local data = DataManager.data(player)
	if not data then
		return
	end
	local factor = Rewards.factor(player)
	drops, xp = math.floor(drops * factor + 0.5), math.floor(xp * factor + 0.5)
	if drops > 0 then
		DataManager.add(player, "Drops", drops)
	end
	local level, rest, gained = Levels.add(data.Level, data.Xp, xp)
	DataManager.set(player, "Xp", rest)
	if gained > 0 then
		DataManager.set(player, "Level", level)
		Game.PlayerManager.refresh(player)
		Net.fire(player, "Notice", "Level", { Level = level })
	end
	Net.fire(player, "Reward", drops, xp, reason, at)
end

-- Takes drops if there are enough
function Rewards.pay(player: Player, price: number): boolean
	local data = Game.DataManager.data(player)
	if not data or data.Drops < price then
		return false
	end
	Game.DataManager.add(player, "Drops", -price)
	return true
end

local function checkFriends(player: Player)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local ok, friends = pcall(function()
				return player:IsFriendsWithAsync(other.UserId)
			end)
			if ok and friends and player.Parent and other.Parent then
				for _, one in { player, other } do
					if not withFriend[one] then
						withFriend[one] = true
						Net.fire(one, "Notice", "Friend", {})
					end
				end
			end
		end
	end
end

function Rewards.Start()
	Game.DataManager.Loaded:Connect(checkFriends)
	Players.PlayerRemoving:Connect(function(player)
		withFriend[player] = nil
	end)
end

return Rewards
