--!strict
--[[
	Options
	What a player can set. `sanitize` is used by the server, so a changed client cannot
	store anything else in its profile.
]]
export type Option = { Id: string, Name: { string }, Text: { string }?, Kind: string, Default: any, Choices: { { string } }? }

local Options = {}

Options.List = {
	{ Id = "Language", Name = { "Language", "Sprache" }, Kind = "Choice", Default = 0, Choices = { { "Automatic", "Automatisch" }, { "English", "English" }, { "Deutsch", "Deutsch" } } },
	{ Id = "Music", Name = { "Music", "Musik" }, Kind = "Slider", Default = 0.7 },
	{ Id = "Sounds", Name = { "Sounds", "Geräusche" }, Kind = "Slider", Default = 0.8 },
	{ Id = "Quality", Name = { "Effects", "Effekte" }, Text = { "Fewer effects run more smoothly on older devices.", "Weniger Effekte laufen auf älteren Geräten flüssiger." }, Kind = "Choice", Default = 0, Choices = { { "Automatic", "Automatisch" }, { "Few", "Wenig" }, { "Normal", "Normal" }, { "Many", "Viel" } } },
	{ Id = "Shake", Name = { "Camera shake", "Kamerawackeln" }, Kind = "Switch", Default = true },
	{ Id = "Symbols", Name = { "Colour symbols", "Farbsymbole" }, Text = { "Shows the sign of a colour as well: heart, sun and drop.", "Zeigt zu jeder Farbe auch ihr Zeichen: Herz, Sonne und Tropfen." }, Kind = "Switch", Default = true },
	{ Id = "Guide", Name = { "Show the way", "Weg zeigen" }, Kind = "Switch", Default = true },
} :: { Option }

function Options.defaults(): { [string]: any }
	local result = {}
	for _, option in Options.List do
		result[option.Id] = option.Default
	end
	return result
end

function Options.sanitize(input: any, current: any): { [string]: any }
	local result = Options.defaults()
	for _, option in Options.List do
		for _, source in { input, current } do
			local value = if type(source) == "table" then source[option.Id] else nil
			local fits = false
			if option.Kind == "Switch" then
				fits = type(value) == "boolean"
			elseif option.Kind == "Slider" then
				fits = type(value) == "number" and value >= 0 and value <= 1
			elseif option.Choices then
				fits = type(value) == "number" and value % 1 == 0 and value >= 0 and value < #option.Choices
			end
			if fits then
				result[option.Id] = value
				break
			end
		end
	end
	return result
end

return Options
