--!nonstrict
--[[
	Settings
	What the player has chosen (see Configurations/Options). Changes count at once and are
	sent to be saved a moment later.

		Settings.get("Music")
		Settings.Quality      1 few, 2 normal, 3 many effects
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local Options = require(ReplicatedStorage.Configurations.Options)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Words = require(ReplicatedStorage.Modules.Words)

local Settings = {}

Settings.Values = Options.defaults()
Settings.Changed = Signal.new() -- (id, value)
Settings.Quality = 2

local dirty = false
local slowFor, fastFor, settled = 0, 0, 0
local automatic = 2

function Settings.get(id: string): any
	return Settings.Values[id]
end

local function apply(id: string)
	if id == "Language" then
		Words.choose(Settings.Values.Language)
	elseif id == "Quality" then
		local choice = Settings.Values.Quality
		Settings.Quality = if choice == 0 then automatic else choice
	end
	Settings.Changed:Fire(id, Settings.Values[id])
end

function Settings.set(id: string, value: any)
	if Settings.Values[id] == value then
		return
	end
	Settings.Values[id] = value
	apply(id)
	if not dirty then
		dirty = true
		task.delay(1.5, function()
			dirty = false
			Net.send("SaveSettings", Settings.Values)
		end)
	end
end

function Settings.Init()
	-- Phones begin careful; the watch below corrects it in both directions
	automatic = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 1 else 2
	Words.choose(0)
	Settings.Quality = automatic
	Client.State.Loaded:Connect(function(data)
		local clean = Options.sanitize(data.Settings, nil)
		for _, option in Options.List do
			Settings.Values[option.Id] = clean[option.Id]
			apply(option.Id)
		end
	end)
end

-- With "Automatic" the number of effects follows the frame rate
function Settings.Update(dt: number)
	if Settings.Values.Quality ~= 0 then
		return
	end
	settled += dt
	if settled < 12 then
		return -- the first seconds are always slow
	end
	slowFor = if dt > 1 / 42 then slowFor + dt else math.max(0, slowFor - dt * 2)
	fastFor = if dt < 1 / 56 then fastFor + dt else math.max(0, fastFor - dt * 6)
	if slowFor > 4 and automatic > 1 then
		automatic -= 1
	elseif fastFor > 30 and automatic < 3 then
		automatic += 1
	else
		return
	end
	slowFor, fastFor, settled = 0, 0, 0
	apply("Quality")
end

return Settings
