--!strict
--[[
	Atelier
	Everything Madame Palette sells for drops of colour. Brushes and pots change how painting
	feels; parasols, hats and footprints are for looks only. Nothing here costs Robux.
]]
export type Item = {
	Kind: string, -- Brush, Parasol, Hat, Trail
	Name: { string },
	Text: { string },
	Price: number,
	Level: number?, -- from which level on it can be bought
	Stats: { [string]: number }?,
}

local Atelier = {}

Atelier.Kinds = { "Brush", "Parasol", "Hat", "Trail" }
Atelier.Order = {
	"Doodler", "Swift", "Longhand", "Roller", "Fountain", "Rainbow",
	"Paper", "Daisy", "Melon", "Circus", "Moon", "Prism",
	"Boat", "Party", "Beret", "Straw", "Chef", "Wreath", "Bottle", "Crown",
	"Dots", "Hearts", "Stars", "Petals", "Spectrum",
}

--[[
	Stats of a brush:
	  Range     studs it reaches
	  Cooldown  seconds between two splashes
	  Spill     a splash also hits the next thing within this many studs
	  Pot       extra splashes in every pot
]]
Atelier.List = {
	Doodler = { Kind = "Brush", Name = { "Doodler", "Kritzler" }, Text = { "The first brush of every painter.", "Mit dem hat jeder einmal angefangen." }, Price = 0, Stats = { Range = 46, Cooldown = 0.4 } },
	Swift = { Kind = "Brush", Name = { "Swift Tail", "Flitzer" }, Text = { "Light as a tail. Paints faster.", "Leicht wie ein Schweif. Malt schneller." }, Price = 180, Level = 2, Stats = { Range = 46, Cooldown = 0.3 } },
	Longhand = { Kind = "Brush", Name = { "Longhand", "Langstiel" }, Text = { "Reaches what you cannot.", "Kommt dahin, wo du nicht hinkommst." }, Price = 380, Level = 4, Stats = { Range = 66, Cooldown = 0.38 } },
	Roller = { Kind = "Brush", Name = { "Big Roller", "Große Rolle" }, Text = { "Spills over to the next thing that needs the same colour.", "Färbt gleich das Nächste mit, wenn es dieselbe Farbe braucht." }, Price = 760, Level = 7, Stats = { Range = 44, Cooldown = 0.44, Spill = 16 } },
	Fountain = { Kind = "Brush", Name = { "Fountain", "Füllfeder" }, Text = { "Carries its own ink: 4 more splashes in every pot.", "Hat selbst einen Tank: 4 Kleckse mehr in jedem Topf." }, Price = 1300, Level = 10, Stats = { Range = 52, Cooldown = 0.34, Pot = 4 } },
	Rainbow = { Kind = "Brush", Name = { "Rainbow Wand", "Regenbogenstab" }, Text = { "Fast, far and generous. The whole sky in one hand.", "Schnell, weit und großzügig. Der ganze Himmel in einer Hand." }, Price = 2600, Level = 15, Stats = { Range = 64, Cooldown = 0.27, Spill = 14, Pot = 3 } },

	Paper = { Kind = "Parasol", Name = { "Paper Parasol", "Papierschirm" }, Text = { "Hold jump in the air to glide.", "Halte in der Luft die Sprungtaste, um zu schweben." }, Price = 0 },
	Daisy = { Kind = "Parasol", Name = { "Daisy", "Gänseblümchen" }, Text = { "It loves me, it loves me a lot.", "Er liebt mich, er liebt mich sehr." }, Price = 120 },
	Melon = { Kind = "Parasol", Name = { "Melon", "Melone" }, Text = { "Please do not bite it in the air.", "Bitte nicht in der Luft hineinbeißen." }, Price = 220 },
	Circus = { Kind = "Parasol", Name = { "Circus", "Zirkus" }, Text = { "Ladies and gentlemen!", "Meine Damen und Herren!" }, Price = 360 },
	Moon = { Kind = "Parasol", Name = { "Moonlight", "Mondschein" }, Text = { "For quiet landings.", "Für leise Landungen." }, Price = 620, Level = 8 },
	Prism = { Kind = "Parasol", Name = { "Prism", "Prisma" }, Text = { "All six colours, all at once.", "Alle sechs Farben auf einmal." }, Price = 1200, Level = 12 },

	Boat = { Kind = "Hat", Name = { "Paper Boat", "Papierboot" }, Text = { "Also floats.", "Schwimmt auch." }, Price = 80 },
	Party = { Kind = "Hat", Name = { "Party Cone", "Partyhut" }, Text = { "Somebody always has a birthday.", "Irgendwer hat immer Geburtstag." }, Price = 120 },
	Beret = { Kind = "Hat", Name = { "Beret", "Baskenmütze" }, Text = { "Makes every doodle look serious.", "Damit wirkt jedes Gekritzel ernst." }, Price = 180 },
	Straw = { Kind = "Hat", Name = { "Straw Hat", "Strohhut" }, Text = { "Smells of summer.", "Riecht nach Sommer." }, Price = 240 },
	Chef = { Kind = "Hat", Name = { "Baker's Hat", "Bäckermütze" }, Text = { "Crumb has nineteen of them.", "Krümel hat neunzehn davon." }, Price = 320 },
	Wreath = { Kind = "Hat", Name = { "Flower Wreath", "Blumenkranz" }, Text = { "Picked in six colours.", "In sechs Farben gepflückt." }, Price = 420 },
	Bottle = { Kind = "Hat", Name = { "Ink Bottle", "Tintenfass" }, Text = { "Empty. Probably.", "Leer. Wahrscheinlich." }, Price = 700, Level = 9 },
	Crown = { Kind = "Hat", Name = { "Pencil Crown", "Stiftekrone" }, Text = { "For the one who gave the king his castle back.", "Für alle, die dem Schloss die Farben zurückgaben." }, Price = 1500, Level = 14 },

	Dots = { Kind = "Trail", Name = { "Paint Steps", "Farbtapser" }, Text = { "You have been here.", "Hier warst du." }, Price = 60 },
	Hearts = { Kind = "Trail", Name = { "Hearts", "Herzen" }, Text = { "Every step with love.", "Jeder Schritt mit Liebe." }, Price = 260 },
	Stars = { Kind = "Trail", Name = { "Stars", "Sterne" }, Text = { "Like walking across the sky.", "Als liefe man über den Himmel." }, Price = 340 },
	Petals = { Kind = "Trail", Name = { "Petals", "Blütenblätter" }, Text = { "Something grows wherever you go.", "Wo du gehst, wächst etwas." }, Price = 460 },
	Spectrum = { Kind = "Trail", Name = { "Spectrum", "Spektrum" }, Text = { "Red, orange, yellow, green, blue, violet, and again.", "Rot, Orange, Gelb, Grün, Blau, Violett und wieder von vorn." }, Price = 900, Level = 10 },
} :: { [string]: Item }

-- What everybody owns and wears in the beginning
Atelier.Start = { Brush = "Doodler", Parasol = "Paper", Hat = "", Trail = "" }

-- Bigger pots: how many splashes each holds, and the price of the next size
Atelier.Pots = {
	{ Size = 12, Price = 0 },
	{ Size = 15, Price = 140 },
	{ Size = 18, Price = 320 },
	{ Size = 22, Price = 640 },
	{ Size = 26, Price = 1100 },
	{ Size = 30, Price = 1800 },
}

return Atelier
