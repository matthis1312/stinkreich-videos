--!nonstrict
--[[
	PlayerData
	Owns every loaded profile. Other services read `session.Data` freely but change it only
	through `set`, `add` and `remove`, which keep the client copy in sync: changes are
	collected and sent once per frame as a single "Patch".

		local session = PlayerData.get(player)
		PlayerData.set(player, "Equipment.Weapon", uid)
		PlayerData.add(player, "Gold", 50)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local EventBus = require(ServerScriptService.EventBus)
local Log = require(ReplicatedStorage.Modules.Log).scope("PlayerData")
local Net = require(ReplicatedStorage.Modules.Net)
local ProfileStore = require(script.ProfileStore)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)
local Template = require(script.Template)

local PlayerData = {}

local STORE_NAME = "Eclipse_Profiles_v1"
local AUTOSAVE_SECONDS = 120
local LOCK_RETRIES = 8
local LOCK_RETRY_SECONDS = 6

export type Session = {
	Player: Player,
	Data: any,
	Loaded: boolean,
	Volatile: boolean, -- never written: storage is unavailable
	Ready: boolean, -- the client has asked for its profile
	Patches: { any },
	NextSave: number,
	JoinedAt: number,
}

local store = nil
local sessions: { [Player]: Session } = {}
local saving: { [Player]: boolean } = {}
local closing = false

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

--------------------------------------------------------------------------------
-- ACCESS
--------------------------------------------------------------------------------
function PlayerData.get(player: Player): Session?
	local session = sessions[player]
	return if session and session.Loaded then session else nil
end

function PlayerData.data(player: Player): any
	local session = sessions[player]
	return if session and session.Loaded then session.Data else nil
end

local function resolve(data: any, path: string): (any, string)
	local keys = string.split(path, ".")
	local node = data
	for index = 1, #keys - 1 do
		local child = node[keys[index]]
		if type(child) ~= "table" then
			child = {}
			node[keys[index]] = child
		end
		node = child
	end
	return node, keys[#keys]
end

-- Changes one value. Tables are sent whole, so pass small ones.
function PlayerData.set(player: Player, path: string, value: any)
	local session = sessions[player]
	if not session or not session.Loaded then
		return
	end
	local node, key = resolve(session.Data, path)
	if node[key] == value and type(value) ~= "table" then
		return
	end
	node[key] = value
	table.insert(session.Patches, { path, value })
end

function PlayerData.add(player: Player, path: string, amount: number): number
	local session = sessions[player]
	if not session or not session.Loaded then
		return 0
	end
	local node, key = resolve(session.Data, path)
	local value = (node[key] or 0) + amount
	node[key] = value
	table.insert(session.Patches, { path, value })
	return value
end

-- Re-sends a table that was modified in place.
function PlayerData.touch(player: Player, path: string)
	local session = sessions[player]
	if session and session.Loaded then
		local node, key = resolve(session.Data, path)
		table.insert(session.Patches, { path, node[key] })
	end
end

local function flush()
	for player, session in sessions do
		if #session.Patches > 0 then
			local patches = session.Patches
			session.Patches = {}
			if session.Ready then
				Net.fire(player, "Patch", patches)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- SAVING
--------------------------------------------------------------------------------
local function save(player: Player, session: Session, release: boolean): string
	if session.Volatile or not session.Loaded then
		return "ok"
	end
	while saving[player] do
		task.wait(0.1)
	end
	saving[player] = true
	-- A deep copy: the profile may change while the request is in flight
	local snapshot = Template.validate(TableUtil.deepCopy(session.Data))
	local result = store:Save(keyFor(player), snapshot, release, player.UserId)
	saving[player] = nil
	return result
end

local function autosave()
	local now = os.clock()
	for player, session in sessions do
		if session.Loaded and not session.Volatile and now >= session.NextSave and not saving[player] then
			session.NextSave = now + AUTOSAVE_SECONDS
			task.spawn(function()
				if save(player, session, false) == "lost" then
					Log.warn(`{player.Name}'s profile was taken over by another server`)
					session.Volatile = true
					player:Kick("Your progress was opened on another server. Please rejoin.")
				end
			end)
		end
	end
end

--------------------------------------------------------------------------------
-- JOINING AND LEAVING
--------------------------------------------------------------------------------
local function load(player: Player)
	local session: Session = {
		Player = player,
		Data = nil,
		Loaded = false,
		Volatile = false,
		Ready = false,
		Patches = {},
		NextSave = os.clock() + AUTOSAVE_SECONDS * (0.75 + math.random() * 0.5),
		JoinedAt = os.time(),
	}
	sessions[player] = session
	local status, data
	for try = 1, LOCK_RETRIES do
		status, data = store:Load(keyFor(player))
		if status ~= "locked" or player.Parent == nil then
			break
		end
		-- The previous server is still saving: normal when hopping between servers
		if try == 1 then
			player:SetAttribute("LoadStage", "Waiting for your last session to save")
		end
		task.wait(LOCK_RETRY_SECONDS)
	end
	if player.Parent == nil then
		sessions[player] = nil
		if status == "ok" and data then
			-- Left during loading: give the lock straight back
			store:Save(keyFor(player), Template.validate(data), true, player.UserId)
		end
		return
	end
	if status == "locked" then
		player:Kick("Your progress is still being saved on another server. Please rejoin in a minute.")
		return
	elseif status == "error" then
		player:Kick("Your progress could not be loaded, so nothing was changed. Please rejoin in a moment.")
		return
	elseif status == "unavailable" then
		if not RunService:IsStudio() then
			player:Kick("Saving is not available on this server right now. Please try again later.")
			return
		end
		session.Volatile = true
	end
	if data then
		local result
		data, result = Template.upgrade(data)
		if result == "newer" then
			player:Kick("This server runs an older version of the game. Please join a new server.")
			return
		end
	end
	session.Data = Template.validate(data or Template.create())
	session.Loaded = true
	Log.info(`Loaded {player.Name} (level {session.Data.Level}{if session.Volatile then ", not saved" else ""})`)
	EventBus.ProfileLoaded:Fire(player, session)
	player:SetAttribute("ProfileLoaded", true)
end

local function sendProfile(player: Player)
	local session = sessions[player]
	if session and session.Loaded and not session.Ready then
		session.Ready = true
		session.Patches = {}
		Net.fire(player, "Profile", session.Data, { Volatile = session.Volatile })
	end
end

local function release(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	if session.Loaded then
		session.Data.PlayTime += os.time() - session.JoinedAt
		EventBus.ProfileReleasing:Fire(player, session)
		save(player, session, true)
	end
	sessions[player] = nil
end

function PlayerData.Init()
	store = ProfileStore.new(STORE_NAME)
	PlayerData.Store = store
end

function PlayerData.Start()
	Net.on("ClientReady", function(player: Player)
		local deadline = os.clock() + 90
		while player.Parent and not PlayerData.get(player) and os.clock() < deadline do
			task.wait(0.1)
		end
		sendProfile(player)
	end)
	Net.on("SaveSettings", function(player: Player, input: any)
		local data = PlayerData.data(player)
		if data then
			data.Settings = SettingsConfig.sanitize(input, data.Settings)
		end
	end)
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		if not sessions[player] then
			task.spawn(load, player)
		end
	end
	RunService.Heartbeat:Connect(flush)
	task.spawn(function()
		while not closing do
			task.wait(5)
			autosave()
		end
	end)
	game:BindToClose(function()
		closing = true
		local pending = 0
		for _, player in Players:GetPlayers() do
			pending += 1
			task.spawn(function()
				release(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerData
