--!strict
--[[
	Stamps
	What the sketchbook remembers. Each stamp watches one number of the profile's Stats.
]]
export type Stamp = { Name: { string }, Text: { string }, Stat: string, Goal: number, Drops: number, Icon: string }

local Stamps = {}

Stamps.Order = {
	"First", "Painter", "Master", "Legend", "Duet", "Duets", "Friend", "Friends",
	"Bloom", "Blooms", "Pages", "AllPages", "Great", "Greats", "Crew", "AllCrew",
}

Stamps.List = {
	First = { Name = { "First Colour", "Erste Farbe" }, Text = { "Give one thing its colour back", "Gib einem Ding seine Farbe zurück" }, Stat = "Thing", Goal = 1, Drops = 20, Icon = "Brush" },
	Painter = { Name = { "Painter", "Maler" }, Text = { "Finish 100 things", "Male 100 Dinge fertig" }, Stat = "Thing", Goal = 100, Drops = 120, Icon = "Brush" },
	Master = { Name = { "Old Master", "Alter Meister" }, Text = { "Finish 500 things", "Male 500 Dinge fertig" }, Stat = "Thing", Goal = 500, Drops = 400, Icon = "Brush" },
	Legend = { Name = { "Walking Rainbow", "Wandelnder Regenbogen" }, Text = { "Finish 2000 things", "Male 2000 Dinge fertig" }, Stat = "Thing", Goal = 2000, Drops = 1000, Icon = "Rainbow" },
	Duet = { Name = { "Duet", "Duett" }, Text = { "Finish something together", "Male etwas zu zweit fertig" }, Stat = "Duet", Goal = 1, Drops = 40, Icon = "Friends" },
	Duets = { Name = { "Orchestra", "Orchester" }, Text = { "Finish 50 things together", "Male 50 Dinge gemeinsam fertig" }, Stat = "Duet", Goal = 50, Drops = 300, Icon = "Friends" },
	Friend = { Name = { "Cheered Up", "Aufgeheitert" }, Text = { "Turn a Blot into a friend", "Mach aus einem Klecks einen Freund" }, Stat = "Blot", Goal = 1, Drops = 30, Icon = "Blot" },
	Friends = { Name = { "Ink Whisperer", "Tintenflüsterer" }, Text = { "Befriend 100 Blots", "Freunde dich mit 100 Klecksen an" }, Stat = "Blot", Goal = 100, Drops = 400, Icon = "Blot" },
	Bloom = { Name = { "In Full Bloom", "In voller Blüte" }, Text = { "See a district bloom", "Erlebe, wie ein Ort aufblüht" }, Stat = "Bloom", Goal = 1, Drops = 50, Icon = "Flower" },
	Blooms = { Name = { "Gardener", "Gärtner" }, Text = { "Help 25 districts bloom", "Hilf 25-mal beim Aufblühen" }, Stat = "Bloom", Goal = 25, Drops = 500, Icon = "Flower" },
	Pages = { Name = { "Loose Pages", "Lose Blätter" }, Text = { "Find 5 torn pages", "Finde 5 verlorene Seiten" }, Stat = "Sketch", Goal = 5, Drops = 80, Icon = "Page" },
	AllPages = { Name = { "Bound Again", "Neu gebunden" }, Text = { "Find all 20 torn pages", "Finde alle 20 verlorenen Seiten" }, Stat = "Sketch", Goal = 20, Drops = 600, Icon = "Book" },
	Great = { Name = { "Big Hug", "Dicke Umarmung" }, Text = { "Cheer up the Great Blot", "Heitere den Großen Klecks auf" }, Stat = "Great", Goal = 1, Drops = 200, Icon = "Crown" },
	Greats = { Name = { "Old Friends", "Alte Freunde" }, Text = { "Cheer up the Great Blot 10 times", "Heitere den Großen Klecks 10-mal auf" }, Stat = "Great", Goal = 10, Drops = 800, Icon = "Crown" },
	Crew = { Name = { "Not Alone", "Nicht allein" }, Text = { "Find 4 Tintlings", "Finde 4 Tintlinge" }, Stat = "Tintling", Goal = 4, Drops = 100, Icon = "Tintling" },
	AllCrew = { Name = { "Full Palette", "Volle Palette" }, Text = { "Find all 12 Tintlings", "Finde alle 12 Tintlinge" }, Stat = "Tintling", Goal = 12, Drops = 800, Icon = "Tintling" },
} :: { [string]: Stamp }

return Stamps
