--!nonstrict
--[[
	Client
	The only LocalScript of the game besides the loading screen. Loads every controller,
	waits for the saved profile, then starts them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers = require(script.Parent:WaitForChild("Controllers"))

-- Everything the controllers require lives here; wait for the folders to arrive
for _, name in { "Modules", "Shared", "Configurations", "Remotes" } do
	ReplicatedStorage:WaitForChild(name)
end

Controllers.load()
Controllers.State.request()
Controllers.start()
