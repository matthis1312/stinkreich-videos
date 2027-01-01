--!nonstrict
--[[
	MainServer
	The only Script of the server. Creates the remotes, loads every system, then runs Init
	on all of them (connect to each other) and Start on all of them (begin work).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Log = require(ReplicatedStorage.Modules.Log).scope("Main")
local Net = require(ReplicatedStorage.Modules.Net)
local GameSystems = require(ServerScriptService.GameSystems)

Net.start()
GameSystems.load()
GameSystems.start()
Log.info(`Tintania is open: {#GameSystems.Canvas.List} things to paint`)
