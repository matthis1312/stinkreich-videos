--!strict
--[[
	Hues
	The six colours of Tintania. Three come out of the springs; the other three only exist
	where two of them meet on the same object.

	Every hue has one power. An object that works shows its power by its colour, so a player
	who has learned "yellow bounces" can read the whole map.

	Roles are the names of the parts of a paintable model:
	  Main Light Deep Pale   take their colour from the hue of the object
	  Glow                   like Light, and shines once it is painted
	  Fix                    keeps its own colour (a brown trunk), grey before it is painted
	  Shine                  like Fix, and shines once it is painted (a window)
	  Ink, Always            never change: the pen line, the paint in a spring
]]

local rgb = Color3.fromRGB

export type Hue = {
	Name: { string }, -- English, German
	Power: { string },
	Mix: { [string]: number },
	Main: Color3,
	Light: Color3,
	Deep: Color3,
	Pale: Color3,
	Note: number, -- step of the scale it plays
}

local Hues = {}

Hues.Ink = rgb(46, 42, 66)
Hues.Paper = rgb(250, 246, 237)

-- What the springs give, in the order of the pots
Hues.Base = { "Red", "Yellow", "Blue" }
Hues.Order = { "Red", "Orange", "Yellow", "Green", "Blue", "Violet" }

Hues.List = {
	Red = {
		Name = { "Red", "Rot" },
		Power = { "warm air lifts you", "warme Luft hebt dich hoch" },
		Mix = { Red = 1 },
		Main = rgb(238, 76, 86),
		Light = rgb(255, 142, 134),
		Deep = rgb(182, 42, 72),
		Pale = rgb(255, 212, 204),
		Note = 1,
	},
	Orange = {
		Name = { "Orange", "Orange" },
		Power = { "makes you run like the wind", "lässt dich rennen wie der Wind" },
		Mix = { Red = 1, Yellow = 1 },
		Main = rgb(255, 140, 48),
		Light = rgb(255, 188, 108),
		Deep = rgb(214, 92, 26),
		Pale = rgb(255, 228, 198),
		Note = 2,
	},
	Yellow = {
		Name = { "Yellow", "Gelb" },
		Power = { "bounces you up", "federt dich hoch" },
		Mix = { Yellow = 1 },
		Main = rgb(255, 204, 52),
		Light = rgb(255, 232, 128),
		Deep = rgb(232, 158, 28),
		Pale = rgb(255, 246, 206),
		Note = 3,
	},
	Green = {
		Name = { "Green", "Grün" },
		Power = { "grows bridges and stairs", "lässt Brücken und Treppen wachsen" },
		Mix = { Yellow = 1, Blue = 1 },
		Main = rgb(74, 188, 98),
		Light = rgb(156, 226, 122),
		Deep = rgb(28, 130, 90),
		Pale = rgb(216, 246, 204),
		Note = 4,
	},
	Blue = {
		Name = { "Blue", "Blau" },
		Power = { "carries you like a river", "trägt dich wie ein Fluss" },
		Mix = { Blue = 1 },
		Main = rgb(52, 146, 240),
		Light = rgb(128, 204, 255),
		Deep = rgb(32, 90, 188),
		Pale = rgb(208, 236, 255),
		Note = 5,
	},
	Violet = {
		Name = { "Violet", "Violett" },
		Power = { "makes you light as a feather", "macht dich leicht wie eine Feder" },
		Mix = { Red = 1, Blue = 1 },
		Main = rgb(148, 98, 232),
		Light = rgb(194, 162, 255),
		Deep = rgb(98, 58, 178),
		Pale = rgb(234, 222, 255),
		Note = 6,
	},
} :: { [string]: Hue }

-- Everything a hue is mixed from, in the order of the pots
function Hues.parts(name: string): { string }
	local result = {}
	for _, base in Hues.Base do
		if Hues.List[name].Mix[base] then
			table.insert(result, base)
		end
	end
	return result
end

-- The colour of a part by its role. `own` is the colour a "Fix" part keeps.
function Hues.color(role: string, hue: string, own: Color3): Color3
	local list: any = Hues.List[hue]
	if role == "Main" or role == "Light" or role == "Deep" or role == "Pale" then
		return list[role]
	elseif role == "Glow" then
		return list.Light
	elseif role == "Ink" then
		return Hues.Ink
	end
	return own
end

--[[
	The same colour on paper that nobody has painted yet: a warm grey as light as the
	colour was. Dark things stay darker, so every shape remains readable.
]]
function Hues.sketch(color: Color3): Color3
	local light = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	local value = 0.56 + 0.41 * light ^ 0.9
	return Color3.new(value, value * 0.988, value * 0.958)
end

return Hues
