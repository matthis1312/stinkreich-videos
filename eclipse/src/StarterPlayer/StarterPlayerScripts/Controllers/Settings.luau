--!nonstrict
--[[
	Settings
	Reads and writes the player's settings and works out which graphics preset is active.
	"Auto" starts from a guess about the device and steps down when frames take too long.

		Settings.get("CameraShake")
		Settings.Quality.Particles
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Settings = {}

Settings.Changed = Signal.new() -- (id, value)
Settings.QualityChanged = Signal.new() -- (preset)
Settings.Level = "Medium"
Settings.Quality = SettingsConfig.Graphics.Medium

local values: { [string]: any } = SettingsConfig.defaults()
local automatic = "Medium"
local saveAt: number? = nil

local function applyQuality()
	local choice = values.Graphics
	local level = if choice == "Auto" then automatic else choice
	if level ~= Settings.Level then
		Settings.Level = level
		Settings.Quality = SettingsConfig.Graphics[level]
		Settings.QualityChanged:Fire(Settings.Quality)
	end
end

function Settings.get(id: string): any
	return values[id]
end

function Settings.all(): { [string]: any }
	return values
end

function Settings.set(id: string, value: any)
	local clean = SettingsConfig.sanitize({ [id] = value }, values)[id]
	if clean == values[id] then
		return
	end
	values[id] = clean
	if id == "Graphics" then
		applyQuality()
	end
	Settings.Changed:Fire(id, clean)
	-- Dragging a slider changes the value dozens of times; the server gets the last one
	saveAt = os.clock() + 1.2
end

-- Scales the reach of anything purely cosmetic.
function Settings.effectDistance(): number
	return Settings.Quality.EffectDistance
end

--------------------------------------------------------------------------------
-- AUTOMATIC QUALITY
--------------------------------------------------------------------------------
local LEVELS = SettingsConfig.GraphicsOrder

local function guess(): string
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local level = if touch then 1 else 3
	-- The quality slider in Roblox's own menu says a lot about the machine
	local ok, saved = pcall(function()
		return (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if ok and type(saved) == "number" and saved > 0 then
		level = if saved <= 3 then 1 elseif saved <= 6 then 2 elseif saved <= 9 then 3 else 4
		if touch then
			level = math.min(level, 2)
		end
	end
	return LEVELS[level]
end

local frames, elapsed, slow, fast, settle = 0, 0, 0, 0, 12

local function measure(dt: number)
	if values.Graphics ~= "Auto" then
		return
	end
	if settle > 0 then
		settle -= dt
		return
	end
	frames += 1
	elapsed += dt
	if elapsed < 2 then
		return
	end
	local rate = frames / elapsed
	frames, elapsed = 0, 0
	slow = if rate < 38 then slow + 1 else 0
	fast = if rate > 57 then fast + 1 else 0
	local index = table.find(LEVELS, automatic) or 2
	if slow >= 3 and index > 1 then
		automatic = LEVELS[index - 1]
		slow, settle = 0, 10
		applyQuality()
	elseif fast >= 45 and index < 3 then
		-- A minute and a half of headroom; Ultra is only ever a deliberate choice
		automatic = LEVELS[index + 1]
		fast, settle = 0, 20
		applyQuality()
	end
end

--------------------------------------------------------------------------------
function Settings.Init()
	automatic = guess()
	applyQuality()
	Client.State.Loaded:Connect(function(data: any)
		for id, value in SettingsConfig.sanitize(data.Settings, values) do
			if values[id] ~= value then
				values[id] = value
				Settings.Changed:Fire(id, value)
			end
		end
		applyQuality()
	end)
end

function Settings.Update(dt: number)
	measure(dt)
	if saveAt and os.clock() >= saveAt then
		saveAt = nil
		Net.send("SaveSettings", values)
	end
end

return Settings
