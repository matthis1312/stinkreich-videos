--!strict
--[[
	Rules
	The numbers the game is balanced with, in one place.
]]
return {
	-- Springs: what flows into the pot, and how near one has to stand
	Spring = { Reach = 11, Amount = 2, Every = 0.12 },

	Splash = {
		Slack = 12, -- studs of range the server forgives for lag
		Early = 0.7, -- share of the cooldown after which the next splash is accepted
		SpillShare = 1, -- a spill costs nothing
	},

	-- A thing that turns grey again needs more splashes when the server is full
	Need = { PlayersPerStep = 3, Most = 4 },

	District = {
		BloomAt = 0.9, -- share of painted things at which the rest paints itself
		BloomSeconds = 240,
		WaveSpeed = 90, -- studs per second the colour runs across the land
		Rainbow = 6, -- bands of the rainbow
	},

	Blot = {
		First = 14, -- seconds until the first one in a district
		-- By players in the district. A single painter who takes no notice of them still gets
		-- ahead; the more people there are, the more there is to do.
		Every = { 40, 24, 15, 10 }, -- seconds between two
		Most = { 1, 3, 4, 6 },
		Drinks = { 1, 2, 2, 2 }, -- things one drinks empty until it is full
		Hop = 7.5, -- studs
		HopSeconds = 0.62,
		Rest = { 0.25, 0.7 },
		Drink = 6, -- seconds to drink a thing empty
		Hits = { 2, 3 }, -- splashes until it is a friend
		Spit = { Range = 16, Every = { 5, 9 }, Warn = 0.85, Radius = 4.5 },
		Life = 90,
		Stroll = 14, -- seconds a full one stays: time enough to make a friend of it
	},

	Inked = { Seconds = 3, Lose = 3, Slow = 0.6 },

	GreatBlot = {
		Blooms = 3, -- districts that must have bloomed since the last time
		Warning = 15, -- seconds between the bubbling and the fight
		Seconds = 240, -- then it goes back to sleep
		Rounds = { 3, 4, 5, 5 }, -- by players
		Need = { 2, 3, 4, 5, 6, 7 }, -- splashes of every colour in a round, by players
		Rain = { Every = 4.2, Warn = 1.3, Radius = 6, Count = { 2, 3, 4, 5 } },
		Ring = { Every = 9, Speed = 24, Warn = 1, Height = 3.4, Reach = 76 },
		Reach = 90, -- who stands this near takes part
	},

	Reward = {
		Splash = { Drops = 1, Xp = 2 },
		Thing = { Drops = 2, PerSplash = 2, Xp = 5, XpPerSplash = 4 },
		Duet = 1.5, -- two painters on one thing
		Blot = { Drops = 8, Xp = 15 },
		Bloom = { Drops = 100, Xp = 120, Least = 5, Guest = 0.4 },
		Sketch = { Drops = 50, Xp = 60 },
		Tintling = { Drops = 20, Xp = 30 },
		GreatBlot = { Drops = 300, Xp = 400 },
		Rainbow = 2, -- everything counts twice while the whole rainbow shines
		RainbowSeconds = 180,
		Friend = 1.1, -- with a friend on the server
	},

	Levels = 30,

	-- Falling into the sea only washes the brush
	Water = -2.5,
	Floor = { Village = 11, Meadow = 11, Bay = 5.5, Hills = 10, Isles = 60 },
}
