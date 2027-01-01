--!strict
--[[
	Tintlings
	Little creatures made of left-over paint. They slip out of things that get their colour
	back, and the one a player has chosen follows them around.

	Perk names are explained in Perks; GameSystems/Tintlings and the systems that read
	a player's perk give them their meaning.
]]
local rgb = Color3.fromRGB

export type Tintling = {
	Name: { string },
	Text: { string },
	Hue: string, -- slips out of things of this colour; "Any" = out of everything
	Rarity: number, -- 1 common, 2 rare, 3 special
	Perk: string?,
	Look: { [string]: any },
}

local Tintlings = {}

Tintlings.Order = { "Fleck", "Berry", "Karo", "Sunny", "Moss", "Drip", "Plum", "Dotty", "Stripe", "Cloudy", "Nocturne", "Prisma" }

Tintlings.Perks = {
	Guide = { "knows where colour is missing", "weiß, wo noch Farbe fehlt" },
	Deep = { "red pot holds 3 more splashes", "der rote Topf fasst 3 Kleckse mehr" },
	Coins = { "one more drop for every finished thing", "ein Tropfen mehr für alles Fertige" },
	Bounce = { "bounces you a little higher", "federt dich etwas höher" },
	Mend = { "every tenth splash is free", "jeder zehnte Klecks ist umsonst" },
	Wash = { "ink runs off you twice as fast", "Tinte läuft doppelt so schnell ab" },
	Glide = { "your parasol sinks more slowly", "dein Schirm sinkt langsamer" },
	Reach = { "your brush reaches further", "dein Pinsel reicht weiter" },
	Swift = { "you paint a little faster", "du malst etwas schneller" },
	Magnet = { "finds other Tintlings more often", "findet öfter andere Tintlinge" },
}

Tintlings.List = {
	Fleck = {
		Name = { "Fleck", "Fleck" },
		Text = { "The first drop of the morning. Never leaves your side.", "Der erste Tropfen am Morgen. Weicht dir nie von der Seite." },
		Hue = "Start",
		Rarity = 1,
		Perk = "Guide",
		Look = { Shape = "drop", Body = rgb(255, 138, 92), Belly = rgb(255, 222, 168) },
	},
	Berry = {
		Name = { "Berry", "Beere" },
		Text = { "Smells of jam and always knows where there is more of it.", "Riecht nach Marmelade und weiß immer, wo es mehr davon gibt." },
		Hue = "Red",
		Rarity = 1,
		Perk = "Deep",
		Look = { Shape = "round", Body = rgb(238, 76, 86), Belly = rgb(255, 176, 168), Extra = "leaf" },
	},
	Karo = {
		Name = { "Karo", "Karo" },
		Text = { "Sewn together from six patches. One of them was a tea towel.", "Aus sechs Flicken genäht. Einer davon war ein Geschirrtuch." },
		Hue = "Orange",
		Rarity = 1,
		Perk = "Coins",
		Look = { Shape = "round", Body = rgb(255, 140, 48), Belly = rgb(255, 222, 184), Accent = rgb(214, 92, 26), Ears = "bear", Extra = "quilt" },
	},
	Sunny = {
		Name = { "Sunny", "Sonni" },
		Text = { "Gets up first and wakes everybody. Loudly.", "Steht zuerst auf und weckt alle. Und zwar laut." },
		Hue = "Yellow",
		Rarity = 1,
		Perk = "Bounce",
		Look = { Shape = "round", Body = rgb(255, 212, 72), Belly = rgb(255, 244, 196), Accent = rgb(255, 170, 40), Extra = "sun" },
	},
	Moss = {
		Name = { "Moss", "Moos" },
		Text = { "Falls asleep anywhere. Things grow on it.", "Schläft überall ein. Auf ihm wächst immer irgendetwas." },
		Hue = "Green",
		Rarity = 1,
		Perk = "Mend",
		Look = { Shape = "wide", Body = rgb(92, 190, 104), Belly = rgb(206, 240, 186), Accent = rgb(255, 142, 160), Extra = "flower" },
	},
	Drip = {
		Name = { "Drip", "Tropf" },
		Text = { "Is never quite dry behind the ears.", "Ist hinter den Ohren nie ganz trocken." },
		Hue = "Blue",
		Rarity = 1,
		Perk = "Wash",
		Look = { Shape = "drop", Body = rgb(70, 160, 244), Belly = rgb(206, 236, 255) },
	},
	Plum = {
		Name = { "Plum", "Pflaume" },
		Text = { "Dreams of flying and hums while it does.", "Träumt vom Fliegen und summt dabei." },
		Hue = "Violet",
		Rarity = 1,
		Perk = "Glide",
		Look = { Shape = "tall", Body = rgb(150, 104, 232), Belly = rgb(230, 216, 255), Accent = rgb(255, 176, 214), Ears = "bunny" },
	},
	Dotty = {
		Name = { "Dotty", "Tupfi" },
		Text = { "Counts its dots every evening. There is always one too many.", "Zählt jeden Abend seine Tupfen. Es ist immer einer zu viel." },
		Hue = "Any",
		Rarity = 2,
		Perk = "Swift",
		Look = { Shape = "round", Body = rgb(255, 150, 188), Belly = rgb(255, 236, 240), Accent = rgb(238, 76, 110), Ears = "bear", Extra = "dots" },
	},
	Stripe = {
		Name = { "Stripe", "Streif" },
		Text = { "Walks only on straight lines. Draws them itself if it has to.", "Läuft nur auf geraden Linien. Notfalls zieht er sie selbst." },
		Hue = "Any",
		Rarity = 2,
		Perk = "Reach",
		Look = { Shape = "tall", Body = rgb(255, 250, 238), Belly = rgb(255, 250, 238), Accent = rgb(46, 42, 66), Ears = "cat", Extra = "stripes" },
	},
	Cloudy = {
		Name = { "Cloudy", "Wölkchen" },
		Text = { "Rains a little when it laughs.", "Regnet ein bisschen, wenn es lacht." },
		Hue = "Any",
		Rarity = 2,
		Perk = "Glide",
		Look = { Shape = "wide", Body = rgb(236, 244, 255), Accent = rgb(168, 206, 255), Extra = "cloud" },
	},
	Nocturne = {
		Name = { "Nocturne", "Nachtlied" },
		Text = { "Carries a moon around, in case the other one breaks.", "Trägt einen Mond herum, falls der andere kaputtgeht." },
		Hue = "Any",
		Rarity = 3,
		Perk = "Reach",
		Look = { Shape = "round", Body = rgb(64, 62, 128), Belly = rgb(150, 146, 222), Accent = rgb(255, 224, 128), Ears = "cat", Extra = "moon" },
	},
	Prisma = {
		Name = { "Prisma", "Prisma" },
		Text = { "Nobody has ever found out what colour it really is.", "Niemand hat je herausgefunden, welche Farbe es wirklich hat." },
		Hue = "Any",
		Rarity = 3,
		Perk = "Magnet",
		Look = { Shape = "round", Body = rgb(255, 252, 246), Belly = rgb(255, 240, 250), Accent = rgb(255, 196, 92), Ears = "horn", Extra = "rainbow" },
	},
} :: { [string]: Tintling }

-- Chance to find one when a thing gets its colour back, and after how many misses it is sure
Tintlings.Chance = 0.1
Tintlings.Patience = 14
Tintlings.Weights = { 60, 30, 10 } -- by rarity, out of those not yet found

return Tintlings
