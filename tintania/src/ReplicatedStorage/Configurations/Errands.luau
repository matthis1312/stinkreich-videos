--!strict
--[[
	Errands
	Story: what Quill asks for, one after the other. Each step also teaches one thing.
	Daily: three small wishes a day, the same for everybody, so friends can do them together.

	Deed is what has to happen (see GameSystems/Deeds); Only narrows it down: every key has
	to match the details of the deed. Guide tells the client what to point at.
]]
export type Errand = {
	Id: string,
	Text: { string },
	Deed: string,
	Goal: number,
	Only: { [string]: any }?,
	Guide: string?,
	Drops: number,
	Xp: number,
}

local Errands = {}

Errands.Story = {
	{ Id = "Fill", Text = { "Fill your brush at a spring", "Fülle deinen Pinsel an einer Quelle" }, Deed = "Fill", Goal = 1, Guide = "Spring", Drops = 10, Xp = 20 },
	{ Id = "First", Text = { "Paint something grey", "Male etwas Graues an" }, Deed = "Thing", Goal = 1, Guide = "Thing", Drops = 20, Xp = 30 },
	{ Id = "Quill", Text = { "Mix red and blue for Quill", "Mische Rot und Blau für Federkiel" }, Deed = "Thing", Goal = 1, Only = { Villager = "Quill" }, Guide = "Quill", Drops = 30, Xp = 40 },
	{ Id = "Talk", Text = { "Talk to Quill", "Sprich mit Federkiel" }, Deed = "Talk", Goal = 1, Only = { Villager = "Quill" }, Guide = "Quill", Drops = 20, Xp = 30 },
	{ Id = "Ten", Text = { "Give 8 things their colour back", "Gib 8 Dingen ihre Farbe zurück" }, Deed = "Thing", Goal = 8, Guide = "Thing", Drops = 50, Xp = 60 },
	{ Id = "Way", Text = { "Paint a way out of the village", "Male einen Weg aus dem Dorf frei" }, Deed = "Thing", Goal = 1, Only = { Gateway = true }, Guide = "Gateway", Drops = 50, Xp = 60 },
	{ Id = "Visit", Text = { "Visit another place", "Besuche einen anderen Ort" }, Deed = "Visit", Goal = 1, Only = { Away = true }, Guide = "Gateway", Drops = 40, Xp = 60 },
	{ Id = "Blot", Text = { "Cheer up a Blot with colour", "Heitere einen Klecks mit Farbe auf" }, Deed = "Blot", Goal = 1, Guide = "Blot", Drops = 60, Xp = 80 },
	{ Id = "Page", Text = { "Find a torn page", "Finde eine verlorene Seite" }, Deed = "Sketch", Goal = 1, Guide = "Page", Drops = 60, Xp = 80 },
	{ Id = "Bloom", Text = { "Make a whole place bloom", "Lass einen ganzen Ort aufblühen" }, Deed = "Bloom", Goal = 1, Guide = "Thing", Drops = 120, Xp = 150 },
	{ Id = "Buy", Text = { "Buy something from Madame Palette", "Kaufe etwas bei Madame Palette" }, Deed = "Buy", Goal = 1, Guide = "Palette", Drops = 60, Xp = 80 },
	{ Id = "Places", Text = { "See all five places", "Sieh dir alle fünf Orte an" }, Deed = "NewPlace", Goal = 4, Guide = "Gateway", Drops = 150, Xp = 200 },
	{ Id = "Great", Text = { "Cheer up the Great Blot", "Heitere den Großen Klecks auf" }, Deed = "Great", Goal = 1, Guide = "Thing", Drops = 400, Xp = 500 },
} :: { Errand }

Errands.Daily = {
	{ Id = "Things", Text = { "Finish %d things", "Male %d Dinge fertig" }, Deed = "Thing", Goal = 20, Drops = 80, Xp = 90 },
	{ Id = "Warm", Text = { "Paint %d red or orange things", "Male %d rote oder orange Dinge an" }, Deed = "Thing", Goal = 8, Only = { Warm = true }, Drops = 80, Xp = 90 },
	{ Id = "Cold", Text = { "Paint %d blue or violet things", "Male %d blaue oder violette Dinge an" }, Deed = "Thing", Goal = 8, Only = { Cold = true }, Drops = 80, Xp = 90 },
	{ Id = "Green", Text = { "Paint %d green things", "Male %d grüne Dinge an" }, Deed = "Thing", Goal = 6, Only = { Hue = "Green" }, Drops = 80, Xp = 90 },
	{ Id = "Mix", Text = { "Finish %d mixed colours", "Male %d Mischfarben fertig" }, Deed = "Thing", Goal = 10, Only = { Mixed = true }, Drops = 90, Xp = 100 },
	{ Id = "Blots", Text = { "Befriend %d Blots", "Freunde dich mit %d Klecksen an" }, Deed = "Blot", Goal = 4, Drops = 90, Xp = 100 },
	{ Id = "Bloom", Text = { "Help %d place bloom", "Hilf %d Ort beim Aufblühen" }, Deed = "Bloom", Goal = 1, Drops = 100, Xp = 120 },
	{ Id = "Animals", Text = { "Wake %d animals with colour", "Wecke %d Tiere mit Farbe" }, Deed = "Thing", Goal = 4, Only = { Animal = true }, Drops = 80, Xp = 90 },
	{ Id = "Houses", Text = { "Paint %d houses", "Male %d Häuser an" }, Deed = "Thing", Goal = 4, Only = { House = true }, Drops = 80, Xp = 90 },
	{ Id = "Away", Text = { "Visit %d other places", "Besuche %d andere Orte" }, Deed = "Visit", Goal = 2, Only = { Away = true }, Drops = 70, Xp = 80 },
	{ Id = "Talk", Text = { "Chat with %d villagers", "Plaudere mit %d Bewohnern" }, Deed = "Talk", Goal = 3, Only = { First = true }, Drops = 60, Xp = 70 },
	{ Id = "Splashes", Text = { "Use %d splashes of paint", "Verbrauche %d Kleckse Farbe" }, Deed = "Splash", Goal = 50, Drops = 80, Xp = 90 },
} :: { Errand }

Errands.PerDay = 3
Errands.AllDone = { Drops = 120, Xp = 150 }

-- Which wishes belong to a day (days since 1970, UTC)
function Errands.ofDay(day: number): { Errand }
	local dice = Random.new(day * 7919)
	local pool = table.clone(Errands.Daily)
	local result = {}
	for _ = 1, Errands.PerDay do
		local index = dice:NextInteger(1, #pool)
		table.insert(result, table.remove(pool, index) :: Errand)
	end
	return result
end

function Errands.fits(errand: Errand, details: { [string]: any }): boolean
	for key, wanted in errand.Only or {} :: any do
		if details[key] ~= wanted then
			return false
		end
	end
	return true
end

return Errands
