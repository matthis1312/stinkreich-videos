--!nonstrict
--[[
	Models that are not placed in the map but copied while the game runs. Written to
	ReplicatedStorage.SharedAssets: Brush, Parasol, Hat, Tintling, Creature.
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Folk = require("./kits/Folk")
local Load = require("./lib/Load")
local Paper = require("./lib/Paper")
local Wardrobe = require("./kits/Wardrobe")

return function()
	local before = Paper.Count
	local root = Paper.folder("SharedAssets")
	local Atelier = Load.module("ReplicatedStorage/Configurations/Atelier")
	local Tintlings = Load.module("ReplicatedStorage/Configurations/Tintlings")
	local folders = {}
	local function start(kind, name)
		folders[kind] = folders[kind] or Paper.folder(kind, root)
		local pen = Paper.pen(name, folders[kind], roblox.CFrame.new(), {})
		return pen
	end
	for _, name in Atelier.Order do
		local kind = Atelier.List[name].Kind
		if Wardrobe[kind] then
			Wardrobe[kind][name](start(kind, name))
		end
	end
	for _, name in Tintlings.Order do
		Folk.tintling(start("Tintling", name), Tintlings.List[name].Look)
	end
	Folk.blot(start("Creature", "Blot"))
	Folk.greatblot(start("Creature", "GreatBlot"))
	-- Nothing a player wears or that follows somebody may push or carry anybody
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.Massless = true
		end
	end
	fs.writeFile("build/SharedAssets.rbxm", roblox.serializeModel({ root }))
	print(string.format("%-8s %5d parts", "Assets", Paper.Count - before))
end
