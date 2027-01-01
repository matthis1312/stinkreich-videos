--!nonstrict
--[[
	Client
	The only LocalScript of the game besides the loading screen. Waits until everything the
	controllers need has arrived, loads them and starts them.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

for _, name in { "Configurations", "Modules", "RemoteEvents", "SharedAssets", "State" } do
	ReplicatedStorage:WaitForChild(name)
end

local Controllers = require(script.Parent:WaitForChild("Controllers"))

Controllers.load()
Controllers.State.request()
Controllers.start()
