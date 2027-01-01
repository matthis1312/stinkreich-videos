--!strict
--[[
	Net
	Thin wrapper that owns every RemoteEvent described in Configurations/Remotes.

	Server:  Net.start()                       create the remotes
	         Net.on("Splash", function(player, ...) end)
	         Net.fire(player, "Notice", ...)   Net.fireAll / fireExcept / fireNear
	Client:  Net.on("Notice", function(...) end)
	         Net.send("Splash", ...)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Definitions = require(ReplicatedStorage.Configurations.Remotes)
local Log = require(ReplicatedStorage.Modules.Log).scope("Net")
local RateLimiter = require(ReplicatedStorage.Modules.RateLimiter)

local isServer = RunService:IsServer()
local folder = ReplicatedStorage:WaitForChild("RemoteEvents")

local Net = {}

local limiters: { [string]: RateLimiter.RateLimiter } = {}
local rejected: { [Player]: number } = {}

local function remoteFor(name: string): any
	local remote = if isServer then folder:FindFirstChild(name) else folder:WaitForChild(name, 60)
	assert(remote, `Unknown or missing remote "{name}"`)
	return remote
end

-- Server only: creates every remote. Must run before clients can finish loading.
function Net.start()
	assert(isServer, "Net.start() is server-only")
	local function create(className: string, name: string)
		if folder:FindFirstChild(name) then
			return
		end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
	end
	for name in Definitions.ClientToServer do
		create("RemoteEvent", name)
	end
	for _, name in Definitions.ServerToClient do
		create("RemoteEvent", name)
	end
	for _, name in Definitions.Unreliable do
		create("UnreliableRemoteEvent", name)
	end
	Players.PlayerRemoving:Connect(function(player)
		rejected[player] = nil
		for _, limiter in limiters do
			limiter:Forget(player)
		end
	end)
end

local function bindServer(name: string, handler: (...any) -> ())
	local definition = Definitions.ClientToServer[name]
	assert(definition, `"{name}" is not a client-to-server remote`)
	local limiter = RateLimiter.new(definition.Rate, definition.Burst)
	limiters[name] = limiter
	local validators = definition.Args
	remoteFor(name).OnServerEvent:Connect(function(player: Player, ...: any)
		if not limiter:Allow(player) then
			return
		end
		local count = select("#", ...)
		if count > #validators then
			count = #validators
		end
		local args = { ... }
		for index, validator in validators do
			if not validator(args[index]) then
				local strikes = (rejected[player] or 0) + 1
				rejected[player] = strikes
				if strikes <= 3 then
					Log.warn(`{player.Name} sent invalid argument #{index} to {name}`)
				end
				return
			end
		end
		-- Extra arguments are dropped; missing optional ones arrive as nil.
		handler(player, table.unpack(args, 1, #validators))
	end)
end

-- On the client the connection is returned, so a view can end it together with itself.
function Net.on(name: string, handler: (...any) -> ()): any
	if isServer then
		bindServer(name, handler)
		return nil
	end
	return remoteFor(name).OnClientEvent:Connect(handler)
end

-- Client -> server
function Net.send(name: string, ...: any)
	assert(not isServer, "Net.send() is client-only")
	remoteFor(name):FireServer(...)
end

-- Server -> client
function Net.fire(player: Player, name: string, ...: any)
	remoteFor(name):FireClient(player, ...)
end

function Net.fireAll(name: string, ...: any)
	remoteFor(name):FireAllClients(...)
end

function Net.fireExcept(excluded: Player, name: string, ...: any)
	local remote = remoteFor(name)
	for _, player in Players:GetPlayers() do
		if player ~= excluded then
			remote:FireClient(player, ...)
		end
	end
end

-- Only players close enough to notice receive cosmetic events.
function Net.fireNear(position: Vector3, radius: number, name: string, excluded: Player?, ...: any)
	local remote = remoteFor(name)
	for _, player in Players:GetPlayers() do
		if player == excluded then
			continue
		end
		local character = player.Character
		local root = character and character.PrimaryPart
		if root and (root.Position - position).Magnitude <= radius then
			remote:FireClient(player, ...)
		end
	end
end

return Net
