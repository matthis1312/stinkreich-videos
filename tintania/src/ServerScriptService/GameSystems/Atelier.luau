--!nonstrict
-- Madame Palette's counter: buying, wearing, bigger pots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Configurations.Atelier)
local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)

local Atelier = {}

local function wear(player: Player, kind: string, id: string)
	Game.DataManager.set(player, "Wearing." .. kind, id)
	Game.PlayerManager.refresh(player)
	if kind == "Brush" then
		Game.Painting.refresh(player)
	end
end

local function buy(player: Player, id: string)
	local data = Game.DataManager.data(player)
	local item = Config.List[id]
	if not data or not item or data.Owned[id] or data.Level < (item.Level or 1) then
		return
	end
	if not Game.Rewards.pay(player, item.Price) then
		return
	end
	Game.DataManager.set(player, "Owned." .. id, true)
	wear(player, item.Kind, id)
	Net.fire(player, "Notice", "Bought", { Id = id })
	Game.Deeds.note(player, "Buy", { Kind = item.Kind, Id = id })
end

local function buyPots(player: Player)
	local data = Game.DataManager.data(player)
	local larger = data and Config.Pots[data.Pots + 1]
	if not larger or not Game.Rewards.pay(player, larger.Price) then
		return
	end
	Game.DataManager.add(player, "Pots", 1)
	Game.Painting.refresh(player)
	Net.fire(player, "Notice", "Pots", { Size = larger.Size })
	Game.Deeds.note(player, "Buy", { Kind = "Pots" })
end

function Atelier.Start()
	Net.on("Buy", buy)
	Net.on("BuyPots", buyPots)
	Net.on("Wear", function(player: Player, kind: string, id: string?)
		local data = Game.DataManager.data(player)
		if not data then
			return
		end
		if not id then
			-- Hats and footprints can be taken off, a brush cannot
			if Config.Start[kind] == "" then
				wear(player, kind, "")
			end
		elseif data.Owned[id] and Config.List[id] and Config.List[id].Kind == kind then
			wear(player, kind, id)
		end
	end)
end

return Atelier
