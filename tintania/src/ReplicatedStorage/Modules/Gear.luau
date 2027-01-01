--!strict
--[[
	Gear
	What a player's brush, pots and companion are good for. Read by the server, which
	decides, and by the client, which shows and predicts.
]]
local Configurations = script.Parent.Parent.Configurations
local Atelier = require(Configurations.Atelier)
local Tintlings = require(Configurations.Tintlings)

local Gear = {}

function Gear.perk(data: any): string?
	local tintling = Tintlings.List[data.Companion]
	return if tintling then tintling.Perk else nil
end

export type Brush = { Range: number, Cooldown: number, Spill: number }

function Gear.brush(data: any): Brush
	local item = Atelier.List[data.Wearing.Brush] or Atelier.List.Doodler
	local stats: any = item.Stats
	local perk = Gear.perk(data)
	return {
		Range = stats.Range + (if perk == "Reach" then 10 else 0),
		Cooldown = stats.Cooldown * (if perk == "Swift" then 0.88 else 1),
		Spill = stats.Spill or 0,
	}
end

-- How many splashes the pot of a colour holds
function Gear.pot(data: any, base: string): number
	local item = Atelier.List[data.Wearing.Brush] or Atelier.List.Doodler
	local stats: any = item.Stats
	return Atelier.Pots[data.Pots].Size + (stats.Pot or 0) + (if base == "Red" and Gear.perk(data) == "Deep" then 3 else 0)
end

return Gear
