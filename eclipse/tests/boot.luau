-- Boots the real place: builds the world, joins one player, spawns and walks.
--   lune run tests/boot.luau <place.rbxl> [regions] [noterrain]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Emulator = require("./emulator/Emulator")

local place, regions, flag = process.args[1], process.args[2], process.args[3]
local real = os.clock
local started = real()
local emulator = Emulator.new(place, { verbose = true, studio = true })
local workspace = emulator.dm:GetService("Workspace")
if regions and regions ~= "all" then
	workspace:SetAttribute("BuildRegions", regions)
end
if flag == "noterrain" then
	workspace:SetAttribute("BuildTerrain", false)
end
print(string.format("place loaded in %.1fs", real() - started))
started = real()
emulator:startServer()
emulator:run(240, function()
	return workspace:GetAttribute("WorldReady")
end)
print(string.format("world ready in %.1fs", real() - started))
emulator:reportErrors(10)
local client = emulator:addClient({ name = "Tester" })
emulator:run(2)
print("errors:", #emulator:errors())
emulator:reportErrors(10)
