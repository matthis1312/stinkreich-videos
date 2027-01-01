--!nonstrict
--[[
	Words
	Chooses the language. Texts are pairs { English, German }; players from German-speaking
	countries see German, everybody else English, and both can change it in the settings.

		Words.get("Level", 4)      a text of the interface
		Words.pick(item.Name)      a pair out of a configuration
]]
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Modules.Signal)
local Texts = require(ReplicatedStorage.Configurations.Texts)

local Words = {}

Words.Language = 1
Words.Changed = Signal.new()

-- choice: 0 = as the device is set, 1 = English, 2 = German
function Words.choose(choice: number)
	local language = choice
	if choice == 0 then
		local ok, locale = pcall(function()
			return LocalizationService.RobloxLocaleId
		end)
		language = if ok and string.sub(string.lower(locale or ""), 1, 2) == "de" then 2 else 1
	end
	if language ~= Words.Language then
		Words.Language = language
		Words.Changed:Fire()
	end
end

function Words.pick(pair: { string }): string
	return pair[Words.Language] or pair[1]
end

function Words.get(key: string, ...: any): string
	local pair = Texts[key]
	if not pair then
		return key
	end
	local text = Words.pick(pair)
	return if select("#", ...) > 0 then string.format(text, ...) else text
end

-- 95 -> "1:35"
function Words.clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- 12345 -> 12 345
function Words.count(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1 ")
	return (string.gsub(string.reverse(grouped), "^ ", ""))
end

return Words
