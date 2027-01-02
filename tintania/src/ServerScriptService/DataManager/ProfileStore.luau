--!nonstrict
--[[
	ProfileStore
	Session-locked storage on top of DataStoreService.

	A record is { Data, Session = { Job, Time }, Meta }. Only the server whose job id is in
	`Session` may write. The lock is refreshed by every autosave and expires on its own when
	a server crashes, so a profile can neither be loaded twice nor stay locked forever.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Log = require(ReplicatedStorage.Modules.Log).scope("Store")
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)

local ProfileStore = {}
ProfileStore.__index = ProfileStore

ProfileStore.LockTimeout = 300 -- seconds without a refresh until a lock is considered dead
ProfileStore.Attempts = 5

export type LoadStatus = "ok" | "locked" | "error" | "unavailable"

local jobId = if game.JobId ~= "" then game.JobId else "studio"

function ProfileStore.new(name: string)
	local self = setmetatable({ Name = name, Available = true, Store = nil }, ProfileStore)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if ok then
		self.Store = result
	else
		self.Available = false
		Log.warn(`DataStores are not available: {result}`)
	end
	return self
end

-- Runs a DataStore call with exponential backoff.
local function attempt(tries: number, label: string, callback: () -> any): (boolean, any)
	local delay = 1
	local lastError: any
	for try = 1, tries do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		lastError = result
		if try < tries then
			Log.warn(`{label} failed (try {try}/{tries}): {result}`)
			task.wait(delay)
			delay = math.min(delay * 2, 8)
		end
	end
	Log.warn(`{label} gave up: {lastError}`)
	return false, lastError
end

-- Studio without API access and unpublished places cannot reach DataStores at all.
local function isUnavailable(message: any): boolean
	local text = string.lower(tostring(message))
	return string.find(text, "studio access to api", 1, true) ~= nil
		or string.find(text, "must publish", 1, true) ~= nil
		or string.find(text, "403", 1, true) ~= nil
		or string.find(text, "access forbidden", 1, true) ~= nil
end

-- Loads a profile and takes its lock. Returns nil data for a first-time player.
function ProfileStore.Load(self: any, key: string, force: boolean?): (LoadStatus, any)
	if not self.Available then
		return "unavailable", nil
	end
	local locked = false
	local record
	local function transform(current: any)
		locked = false
		record = nil
		local now = os.time()
		if type(current) ~= "table" then
			current = { Data = nil }
		end
		local session = current.Session
		if type(session) == "table" and session.Job ~= jobId and not force and now - (session.Time or 0) < ProfileStore.LockTimeout then
			locked = true
			return nil -- cancels the write
		end
		current.Session = { Job = jobId, Time = now }
		record = current
		return current
	end
	local tries = if RunService:IsStudio() then 1 else ProfileStore.Attempts
	local ok, message = attempt(tries, `Loading {key}`, function()
		return self.Store:UpdateAsync(key, transform)
	end)
	if not ok then
		if isUnavailable(message) then
			self.Available = false
			return "unavailable", nil
		end
		return "error", nil
	end
	if locked then
		return "locked", nil
	end
	return "ok", if record then TableUtil.deepCopy(record.Data) else nil
end

-- Gives the lock back without touching the profile itself
function ProfileStore.Release(self: any, key: string)
	if not self.Available then
		return
	end
	attempt(ProfileStore.Attempts, `Releasing {key}`, function()
		return self.Store:UpdateAsync(key, function(current: any)
			if type(current) ~= "table" or type(current.Session) ~= "table" or current.Session.Job ~= jobId then
				return nil
			end
			current.Session = nil
			return current
		end)
	end)
end

--[[
	Writes a profile. `release` also gives the lock back. Returns "ok", "lost" when another
	server owns the profile now, or "error".
]]
function ProfileStore.Save(self: any, key: string, data: any, release: boolean, userId: number): string
	if not self.Available then
		return "error"
	end
	local lost = false
	local ok = attempt(ProfileStore.Attempts, `Saving {key}`, function()
		return self.Store:UpdateAsync(key, function(current: any)
			lost = false
			current = if type(current) == "table" then current else {}
			local session = current.Session
			if type(session) == "table" and session.Job ~= jobId then
				lost = true
				return nil
			end
			current.Data = data
			current.Session = if release then nil else { Job = jobId, Time = os.time() }
			current.Meta = { Saved = os.time(), Version = data.Version }
			return current, { userId }
		end)
	end)
	if lost then
		return "lost"
	end
	return if ok then "ok" else "error"
end

return ProfileStore
