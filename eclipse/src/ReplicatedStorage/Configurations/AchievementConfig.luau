--!strict
--[[
	AchievementConfig
	Titles and achievements. Achievements watch counters in the player's Stats table (or a
	named unlock) and may grant a title and shards.
]]

local rgb = Color3.fromRGB

local AchievementConfig = {}

AchievementConfig.Titles = {
	Awakened = { Name = "Awakened", Color = rgb(190, 184, 214), Hint = "Everyone begins somewhere." },
	Kingsbane = { Name = "Kingsbane", Color = rgb(255, 150, 90), Hint = "Defeat Aldric, the Hollow King." },
	Starbound = { Name = "Starbound", Color = rgb(130, 246, 230), Hint = "Lay Cernwyn to rest." },
	Deepdelver = { Name = "Deepdelver", Color = rgb(255, 170, 90), Hint = "Shut down Gorrath." },
	Skyward = { Name = "Skyward", Color = rgb(255, 226, 150), Hint = "Defeat Seraphine." },
	TheLastAwakened = { Name = "The Last Awakened", Color = rgb(220, 110, 255), Hint = "Unmake Nhal." },
	Dawnbringer = { Name = "Dawnbringer", Color = rgb(255, 210, 120), Hint = "Finish the main story." },
	Lampwright = { Name = "Lampwright", Color = rgb(140, 184, 255), Hint = "Four lanterns for the drowned king." },
	Namekeeper = { Name = "Namekeeper", Color = rgb(200, 206, 255), Hint = "Read what no one reads." },
	Listener = { Name = "Listener", Color = rgb(186, 170, 255), Hint = "Remember twelve Echo Fragments." },
	Untouchable = { Name = "Untouchable", Color = rgb(150, 236, 200), Hint = "Land 250 perfect dodges." },
	Reaper = { Name = "Reaper", Color = rgb(236, 90, 110), Hint = "Defeat 1,000 enemies." },
	Wayfarer = { Name = "Wayfarer", Color = rgb(150, 206, 255), Hint = "Discover 24 landmarks." },
	Umbral = { Name = "Child of the Umbra", Color = rgb(196, 90, 255), Hint = "Defeat 100 enemies during the Eclipse Hour." },
	Immaculate = { Name = "Immaculate", Color = rgb(255, 246, 214), Hint = "Defeat a boss without being hit." },
	Archon = { Name = "Archon", Color = rgb(255, 196, 96), Hint = "Raise any ability to its final level." },
} :: { [string]: any }

AchievementConfig.TitleOrder = {
	"Awakened", "Kingsbane", "Starbound", "Deepdelver", "Skyward", "TheLastAwakened", "Dawnbringer", "Lampwright",
	"Namekeeper", "Listener", "Untouchable", "Reaper", "Wayfarer", "Umbral", "Immaculate", "Archon",
}

AchievementConfig.Order = {
	"FirstBlood", "Slayer", "Reaper", "CloseCall", "Untouchable", "Critical", "Spellbound", "Finder", "Treasurer",
	"Wayfarer", "Listener", "EveryVoice", "GiantKiller", "Immaculate", "Tempered", "Masterwork", "Archon", "Transcendent",
	"Umbral", "Ally", "Wealthy", "Fifty",
}

AchievementConfig.Achievements = {
	FirstBlood = { Name = "First Blood", Text = "Defeat an enemy.", Stat = "Kills", Goal = 1, Shards = 2 },
	Slayer = { Name = "Slayer", Text = "Defeat 200 enemies.", Stat = "Kills", Goal = 200, Shards = 10 },
	Reaper = { Name = "Reaper", Text = "Defeat 1,000 enemies.", Stat = "Kills", Goal = 1000, Shards = 30, Title = "Reaper" },
	CloseCall = { Name = "Close Call", Text = "Land 25 perfect dodges.", Stat = "PerfectDodges", Goal = 25, Shards = 6 },
	Untouchable = { Name = "Untouchable", Text = "Land 250 perfect dodges.", Stat = "PerfectDodges", Goal = 250, Shards = 25, Title = "Untouchable" },
	Critical = { Name = "Exactly There", Text = "Land 500 critical hits.", Stat = "Crits", Goal = 500, Shards = 10 },
	Spellbound = { Name = "Spellbound", Text = "Cast 500 abilities.", Stat = "Casts", Goal = 500, Shards = 10 },
	Finder = { Name = "Finder", Text = "Open 10 chests.", Stat = "Chests", Goal = 10, Shards = 6 },
	Treasurer = { Name = "Treasurer", Text = "Open 60 chests.", Stat = "Chests", Goal = 60, Shards = 24 },
	Wayfarer = { Name = "Wayfarer", Text = "Discover 24 landmarks.", Stat = "Landmarks", Goal = 24, Shards = 20, Title = "Wayfarer" },
	Listener = { Name = "Good Listener", Text = "Remember 12 Echo Fragments.", Stat = "Echoes", Goal = 12, Shards = 12 },
	EveryVoice = { Name = "Every Voice", Text = "Remember all 30 Echo Fragments.", Stat = "Echoes", Goal = 30, Shards = 40 },
	GiantKiller = { Name = "Giant Killer", Text = "Defeat 10 bosses.", Stat = "Bosses", Goal = 10, Shards = 20 },
	Immaculate = { Name = "Immaculate", Text = "Defeat a boss without being hit.", Stat = "FlawlessBosses", Goal = 1, Shards = 25, Title = "Immaculate" },
	Tempered = { Name = "Tempered", Text = "Temper gear 10 times.", Stat = "Upgrades", Goal = 10, Shards = 6 },
	Masterwork = { Name = "Masterwork", Text = "Temper an item to +10.", Stat = "BestUpgrade", Goal = 10, Shards = 30 },
	Archon = { Name = "Archon", Text = "Raise an ability to level 5.", Stat = "BestAbility", Goal = 5, Shards = 15, Title = "Archon" },
	Transcendent = { Name = "Transcendent", Text = "Transform 25 times.", Stat = "Transforms", Goal = 25, Shards = 15 },
	Umbral = { Name = "Child of the Umbra", Text = "Defeat 100 enemies during the Eclipse Hour.", Stat = "UmbraKills", Goal = 100, Shards = 20, Title = "Umbral" },
	Ally = { Name = "Not Alone", Text = "Defeat a boss in a party.", Stat = "PartyBosses", Goal = 1, Shards = 8 },
	Wealthy = { Name = "Comfortable", Text = "Earn 25,000 gold.", Stat = "GoldEarned", Goal = 25000, Shards = 12 },
	Fifty = { Name = "Half a Hundred", Text = "Reach level 50.", Stat = "Level", Goal = 50, Shards = 50 },
} :: { [string]: any }

return AchievementConfig
