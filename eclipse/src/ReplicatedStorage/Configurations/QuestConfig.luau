--!nonstrict
--[[
	QuestConfig
	Objective types
	  Kill      Family | Enemy | Elite, Count, optional Region
	  Boss      Boss
	  Reach     Landmark
	  Attune    Waystone
	  Talk      Npc, Lines shown when the player arrives
	  Interact  Ids (inspectables), or a single Id
	  Kindle    Ids (flames)
	  Counter   Stat, Count: anything the server counts (Chests, PerfectDodges, Casts...)
	  Upgrade   Count = upgrade level an item must reach

	Quests with Ordered = true reveal objectives one at a time.
	TurnIn names the NPC who closes the quest; without it the quest completes by itself.
]]

export type Objective = { Type: string, Text: string, Count: number, [string]: any }
export type Quest = {
	Id: string,
	Type: "Main" | "Side" | "Exploration" | "Boss" | "Daily" | "Hidden",
	Name: string,
	Summary: string,
	Level: number,
	Region: string?,
	Giver: string?,
	TurnIn: string?,
	Requires: { string },
	Ordered: boolean?,
	Objectives: { Objective },
	Rewards: any,
	Offer: { string }?,
	Active: { string }?,
	Complete: { string }?,
	Auto: string?,
	Next: string?,
}

local QuestConfig = {}
local quests: { [string]: Quest } = {}
QuestConfig.Quests = quests
QuestConfig.MainOrder = {} :: { string }
QuestConfig.Dailies = {} :: { string }

local function quest(fields: any)
	fields.Requires = fields.Requires or {}
	for _, objective in fields.Objectives do
		objective.Count = objective.Count or (objective.Ids and #objective.Ids) or 1
	end
	quests[fields.Id] = fields
	if fields.Type == "Main" then
		table.insert(QuestConfig.MainOrder, fields.Id)
	elseif fields.Type == "Daily" then
		table.insert(QuestConfig.Dailies, fields.Id)
	end
end

--------------------------------------------------------------------------------
-- MAIN STORY
--------------------------------------------------------------------------------
quest({
	Id = "TheFirstLight",
	Type = "Main",
	Name = "The First Light",
	Summary = "You woke in a grave with someone else's sword. An old woman seems to have been expecting you.",
	Level = 1,
	Region = "FallenKingdom",
	Giver = "Oriel",
	TurnIn = "Rourke",
	Ordered = true,
	Objectives = {
		{ Type = "Attune", Waystone = "FirstLight", Text = "Touch the waystone beside the shrine" },
		{ Type = "Kill", Family = "Hollow", Count = 3, Text = "Clear the Hollow from the Pilgrim's Descent" },
		{ Type = "Reach", Landmark = "Ashgate", Text = "Follow the lanterns down to Ashgate" },
	},
	Rewards = { Xp = 130, Gold = 60, Materials = { EclipseShard = 2 } },
	Offer = {
		"There you are. Sit up slowly. The first breath is always the worst.",
		"The sun went out, child. Not set. Out. We call that day the Last Noon, and it has been noon ever since.",
		"Every so often someone wakes here who should not. We call them Awakened. You are the only one this winter.",
		"Touch the waystone, so that the dark knows where to return you. Then follow the lanterns down to Ashgate. Ask for Rourke.",
	},
	Active = { "The lanterns still burn all the way to Ashgate. Someone lights them. I have never found out who." },
	Complete = {
		"You came down the Descent? Alone? The Hollow have held that road since spring.",
		"Rourke. Captain, if the word still means anything. I have eleven soldiers, and four of them are children.",
		"If you can swing that sword on purpose, Ashgate has work.",
	},
	Next = "EmbersOfAshgate",
})
quest({
	Id = "EmbersOfAshgate",
	Type = "Main",
	Name = "Embers of Ashgate",
	Summary = "Ashgate is a night away from going dark. Three signal fires must burn again.",
	Level = 2,
	Region = "FallenKingdom",
	Giver = "Rourke",
	TurnIn = "Rourke",
	Requires = { "TheFirstLight" },
	Objectives = {
		{ Type = "Kindle", Ids = { "SignalWest", "SignalEast", "SignalSouth" }, Text = "Rekindle Ashgate's signal fires" },
		{ Type = "Kill", Enemy = "CorruptedWolf", Count = 4, Text = "Hunt the wolves at Barrow Farm" },
		{ Type = "Upgrade", Count = 1, Text = "Have Bram temper any piece of gear" },
	},
	Rewards = { Xp = 260, Gold = 110, Materials = { EclipseShard = 4 }, Items = { "AshgateMail" } },
	Offer = {
		"Three fires around the square tell the farms that we still stand. They went out last night, all at once. No wind.",
		"Light them. Then deal with the wolves at Barrow Farm, east of here. They used to be afraid of us.",
		"And see Bram at the forge. I will not send anyone over that bridge with a blade in that state.",
	},
	Active = { "Fires, wolves, forge. In any order you like. We have nothing but time and no daylight to waste." },
	Complete = {
		"I counted three fires from the wall. Do you know how long it has been since I counted three?",
		"Take this mail. It belonged to a better captain. Then we should talk about the bridge.",
	},
	Next = "TheBridgeOfSighs",
})
quest({
	Id = "TheBridgeOfSighs",
	Type = "Main",
	Name = "The Bridge of Sighs",
	Summary = "North of Ashgate, across the ravine, the dead still man the walls of Hollowmoor Keep.",
	Level = 5,
	Region = "FallenKingdom",
	Giver = "Rourke",
	TurnIn = "Kaede",
	Requires = { "EmbersOfAshgate" },
	Ordered = true,
	Objectives = {
		{ Type = "Reach", Landmark = "BridgeOfSighs", Text = "Cross the Bridge of Sighs" },
		{ Type = "Kill", Family = "Hollow", Count = 6, Text = "Break the garrison on the castle road" },
		{ Type = "Attune", Waystone = "Gatehouse", Text = "Attune the waystone inside the gatehouse" },
	},
	Rewards = { Xp = 620, Gold = 180, Materials = { EclipseShard = 5, GraveIron = 2 } },
	Offer = {
		"The Keep never fell, you know. That is the horror of it. Nobody ever took it. They simply stopped being alive in it.",
		"King Aldric is still up there. As long as he sits, his soldiers stand. They stand on our road, and in our fields, and at our doors.",
		"Cross the bridge. Get inside the gate. A swordswoman went ahead of you three days ago. If she lives, she will be cross about it.",
	},
	Active = { "North, over the ravine. Mind the third lamp on the bridge. It is lit. We did not light it." },
	Complete = {
		"You are late. Or I am early. Hard to tell, without a sun.",
		"Kaede. I have been counting them. Nine knights, forty soldiers and one king who does not blink.",
		"I can hold the gate behind you. I cannot hold it for long.",
	},
	Next = "TheHollowKing",
})
quest({
	Id = "TheHollowKing",
	Type = "Main",
	Name = "The Hollow King",
	Summary = "Aldric still sits beneath the broken crown window, waiting for an order that will never come.",
	Level = 9,
	Region = "FallenKingdom",
	Giver = "Kaede",
	TurnIn = "Oriel",
	Requires = { "TheBridgeOfSighs" },
	Ordered = true,
	Objectives = {
		{ Type = "Boss", Boss = "Aldric", Text = "Defeat Aldric, the Hollow King" },
	},
	Rewards = { Xp = 1200, Gold = 400, Materials = { EclipseShard = 8 }, Key = { DawnSeal = 1 } },
	Offer = {
		"Up the grand stair. You will see him before he sees you. That is the last advantage you will get.",
		"He swings wide and he recovers slowly. When his crown breaks, stop being clever and start being fast.",
		"And if he asks you to kneel, do not. The last three did.",
	},
	Active = { "The stair is behind me. I will be here. Probably." },
	Complete = {
		"Let me see it. Yes. A Dawn Seal. He wore it under the crown, where he thought no one would look.",
		"There are five. Five keepers, five seals, one door in the sky. When the sun died, someone locked it from the outside.",
		"You did not only take a king's crown today. Something in you woke up as well. Do not be afraid of it. Be careful of it.",
	},
	Next = "WhereStarsRest",
})
quest({
	Id = "WhereStarsRest",
	Type = "Main",
	Name = "Where Stars Rest",
	Summary = "West of the Kingdom lies a forest grown from fallen stars. The second seal is somewhere inside it, breathing.",
	Level = 12,
	Region = "CelestialForest",
	Giver = "Oriel",
	TurnIn = "Nihla",
	Requires = { "TheHollowKing" },
	Ordered = true,
	Objectives = {
		{ Type = "Attune", Waystone = "Moongate", Text = "Take the west road through the Moongate" },
		{
			Type = "Talk",
			Npc = "Nihla",
			Text = "Speak with Nihla at the forest camp",
			Lines = {
				"Quietly. The trees are listening, and they gossip.",
				"I am Nihla. I keep three shrines and one secret. You smell of a dead king, so I suppose Oriel sent you.",
				"Kindle the shrines of Dawn, Dusk and Stars. Then he will know that you are coming. It is only polite.",
			},
		},
		{ Type = "Kindle", Ids = { "ShrineDawn", "ShrineDusk", "ShrineStars" }, Text = "Kindle the three star shrines" },
	},
	Rewards = { Xp = 3000, Gold = 520, Materials = { EclipseShard = 8, MoonDew = 3 }, Items = { "MoonweaveMantle" } },
	Offer = {
		"The second keeper is not a king. It is much older than kings, and it has never been cruel.",
		"Take the west road, through the Moongate. Look for a woman named Nihla. She will pretend not to like you.",
	},
	Active = { "West, through the round gate. You will hear the forest before you see it." },
	Complete = {
		"Three lights. The whole canopy turned to look. Did you see?",
		"He is in Starfall Glade now, waiting. He always was better mannered than we are.",
	},
	Next = "TheStarlitStag",
})
quest({
	Id = "TheStarlitStag",
	Type = "Main",
	Name = "The Starlit Stag",
	Summary = "Cernwyn has carried the last constellation for three hundred years. It has become too heavy.",
	Level = 18,
	Region = "CelestialForest",
	Giver = "Nihla",
	TurnIn = "Nihla",
	Requires = { "WhereStarsRest" },
	Ordered = true,
	Objectives = {
		{ Type = "Boss", Boss = "Cernwyn", Text = "Lay Cernwyn to rest in Starfall Glade" },
	},
	Rewards = { Xp = 5200, Gold = 900, Materials = { EclipseShard = 12, MoonDew = 4 }, Key = { DawnSeal = 1 } },
	Offer = {
		"When the sky went dark, someone had to remember where the stars used to be. He offered.",
		"The remembering has eaten everything else. He does not know me any more. I fed him from my hand when I was six.",
		"Please. Be quick, if you can. Be kind, if you cannot.",
	},
	Active = { "North, past Elderlight. I will not come with you. I am sorry." },
	Complete = {
		"I felt it. The trees all breathed out.",
		"Look up. No, there, between the branches. That one star. It was not there yesterday.",
		"The third keeper is underground. There is a man called Durn in Undermere who owes me a favour. Tell him it was a large one.",
	},
	Next = "TheDarkWasHereFirst",
})
quest({
	Id = "TheDarkWasHereFirst",
	Type = "Main",
	Name = "The Dark Was Here First",
	Summary = "Beneath the Kingdom lies a city that never had a sun to lose.",
	Level = 20,
	Region = "ForgottenDepths",
	Giver = "Nihla",
	TurnIn = "Durn",
	Requires = { "TheStarlitStag" },
	Ordered = true,
	Objectives = {
		{ Type = "Attune", Waystone = "DepthsArrival", Text = "Climb down the Descent, east of the bridge" },
		{
			Type = "Talk",
			Npc = "Durn",
			Text = "Find Durn in the city of Undermere",
			Lines = {
				"Surface folk. You always arrive out of breath.",
				"Durn. Last foreman of the Undermere forges. Also last smith, last clerk, and last customer.",
				"Your third keeper is Gorrath. We built him to finish the great work. We forgot to tell him when to stop.",
				"The way to the Anvil only opens when the Foundry burns. It has been cold for sixty years. Go and be rude to it.",
			},
		},
		{ Type = "Kindle", Ids = { "FoundryHeart" }, Text = "Relight the heart of the Cold Foundry" },
	},
	Rewards = { Xp = 9000, Gold = 1200, Materials = { EclipseShard = 12, DeepCrystal = 4 }, Items = { "GlasswroughtSaber" } },
	Offer = {
		"East of the bridge there is a hole in the world with a staircase in it. That is the Descent.",
		"Do not trust echoes down there. Some of them start before you speak.",
	},
	Active = { "Down, and then further down. When you stop being able to tell the difference, you have arrived." },
	Complete = {
		"Hear that? The whole mountain just cleared its throat.",
		"The gate to the Anvil is open. He will have heard it as well.",
	},
	Next = "TheDeepforged",
})
quest({
	Id = "TheDeepforged",
	Type = "Main",
	Name = "The Deepforged",
	Summary = "Gorrath was told to complete the great work. No one wrote down what it was.",
	Level = 28,
	Region = "ForgottenDepths",
	Giver = "Durn",
	TurnIn = "Durn",
	Requires = { "TheDarkWasHereFirst" },
	Ordered = true,
	Objectives = {
		{ Type = "Boss", Boss = "Gorrath", Text = "Shut down Gorrath, the Deepforged" },
	},
	Rewards = { Xp = 14000, Gold = 2000, Materials = { EclipseShard = 16, DeepCrystal = 5 }, Key = { DawnSeal = 1 } },
	Offer = {
		"He slams, and the floor passes it on. Jump. I know how it sounds. Jump anyway.",
		"When his chest opens, that is the furnace. Hit it. That is not advice from a friend. It is advice from the man who built the door.",
	},
	Active = { "South-west out of the city, past the lamps that burn orange. You cannot miss him. That is rather the point of him." },
	Complete = {
		"Quiet. Sixty years I have wanted quiet, and now it is much too loud.",
		"I will write it on his plate. Work complete. He would have liked that.",
		"Two keepers left. One above, one beyond. Climb Windspire, north of the Keep. The wind there still knows the way.",
	},
	Next = "CloserToTheSun",
})
quest({
	Id = "CloserToTheSun",
	Type = "Main",
	Name = "Closer to the Sun",
	Summary = "Aetherion built its towers high enough to ask the sun a question.",
	Level = 30,
	Region = "SkyKingdom",
	Giver = "Durn",
	TurnIn = "Thessaly",
	Requires = { "TheDeepforged" },
	Ordered = true,
	Objectives = {
		{ Type = "Attune", Waystone = "SkyLanding", Text = "Ride the wind above Windspire to Aetherion" },
		{
			Type = "Talk",
			Npc = "Thessaly",
			Text = "Speak with Archivist Thessaly at the Landing",
			Lines = {
				"Name? Purpose? Any fear of falling? No, never mind. The form is older than the building.",
				"I am Thessaly. I keep the Archive. It keeps me. We are both somewhat out of date.",
				"Seraphine holds the temple. She will not hear you unless the three bells speak first. West, East, High.",
			},
		},
		{ Type = "Interact", Ids = { "BellWest", "BellEast", "BellHigh" }, Text = "Ring the three bells of the wind" },
	},
	Rewards = { Xp = 21000, Gold = 2600, Materials = { EclipseShard = 18, SkyFeather = 4 }, Items = { "AstralScepter" } },
	Offer = {
		"North of the Keep there is a tower with no door and no stairs. Stand in the middle and let go of the idea of weight.",
	},
	Active = { "Up. For once the directions are easy." },
	Complete = {
		"One to call the wind, one to thank it, one to tell it that we were wrong. She will have counted.",
		"She was the best of us. Do try to remember that while she is trying to kill you.",
	},
	Next = "TheBrokenWing",
})
quest({
	Id = "TheBrokenWing",
	Type = "Main",
	Name = "The Broken Wing",
	Summary = "Seraphine flew to the sun and came back laughing.",
	Level = 38,
	Region = "SkyKingdom",
	Giver = "Thessaly",
	TurnIn = "Thessaly",
	Requires = { "CloserToTheSun" },
	Ordered = true,
	Objectives = {
		{ Type = "Boss", Boss = "Seraphine", Text = "Face Seraphine in the Temple of the Broken Wing" },
	},
	Rewards = { Xp = 32000, Gold = 3600, Materials = { EclipseShard = 22, SkyFeather = 6 }, Key = { DawnSeal = 1 } },
	Offer = {
		"When she rises to the centre and the light gathers, look for the places it refuses to touch. Stand there.",
		"And if she asks you what you saw on the way up, lie.",
	},
	Active = { "Up the great stair, beyond the Ascent." },
	Complete = {
		"I have amended the index. Under S. It took one line. It should have taken a shelf.",
		"She told me once what she found up there. An empty room, and a door on the far side of it, open to somewhere dark.",
		"That place is east of your Kingdom, past the Torn Road. A woman named Vesper watches it. I believe she is waiting for you in particular.",
	},
	Next = "TheUnmade",
})
quest({
	Id = "TheUnmade",
	Type = "Main",
	Name = "The Unmade",
	Summary = "The Eclipse was never a wound. It was a bandage.",
	Level = 40,
	Region = "VoidLands",
	Giver = "Thessaly",
	TurnIn = "Vesper",
	Requires = { "TheBrokenWing" },
	Ordered = true,
	Objectives = {
		{ Type = "Attune", Waystone = "TornRoad", Text = "Follow the east road to where it tears" },
		{
			Type = "Talk",
			Npc = "Vesper",
			Text = "Speak with Vesper on the Torn Road",
			Lines = {
				"There you are. Eleventh time. You always do your hair differently.",
				"You will not remember me. You asked for that. You said it hurt less to be brave for the first time.",
				"Nhal is what came through the door Seraphine left open. The Eclipse is all that keeps it from walking.",
				"Seal the three weeping rifts and it will have nowhere to feed but the Maw. Then we end it. Or we meet again.",
			},
		},
		{ Type = "Interact", Ids = { "RiftSouth", "RiftField", "RiftCity" }, Text = "Seal the weeping rifts" },
	},
	Rewards = { Xp = 46000, Gold = 5000, Materials = { EclipseShard = 26, VoidEssence = 6 } },
	Offer = {
		"Take the east road out of your Kingdom until it stops being a road.",
		"I have written your name in the ledger of departures. In pencil.",
	},
	Active = { "East, past the ravine. You will know it by the rocks. They have stopped falling." },
	Complete = {
		"Three rifts shut. It is hungry now. Good. Hungry things make mistakes.",
		"This is the part where I usually say goodbye. I am tired of that part.",
	},
	Next = "TheLastAwakening",
})
quest({
	Id = "TheLastAwakening",
	Type = "Main",
	Name = "The Last Awakening",
	Summary = "Four seals open the way. The fifth is wearing the thing that killed the sun.",
	Level = 48,
	Region = "VoidLands",
	Giver = "Vesper",
	TurnIn = "Oriel",
	Requires = { "TheUnmade" },
	Ordered = true,
	Objectives = {
		{ Type = "Boss", Boss = "Nhal", Text = "Unmake Nhal in the Maw" },
	},
	Rewards = { Xp = 80000, Gold = 9000, Materials = { EclipseShard = 40, VoidEssence = 10 }, Key = { DawnSeal = 1 }, Title = "Dawnbringer" },
	Offer = {
		"It will tell you that you are tired. It is right. Go anyway.",
		"When the light dies completely, there are always a few places it forgets to take. There always are. Stand there, and be stubborn.",
	},
	Active = { "South of the Obelisk the ground opens its mouth. Do not let it finish the sentence." },
	Complete = {
		"Five seals. Let me sit down a moment.",
		"No, the sun is not back. Not yet. But look at the edge of it. There. That thin gold line. That was not there this morning.",
		"Morning. Listen to me. I said morning.",
		"The world has not finished healing, child, and neither have you. But for the first time in a very long while, something in it has begun.",
	},
})

--------------------------------------------------------------------------------
-- SIDE STORIES
--------------------------------------------------------------------------------
quest({
	Id = "WhatTheFireKept",
	Type = "Side",
	Name = "What the Fire Kept",
	Summary = "Old Tobin left something in his farmhouse the night it burned.",
	Level = 3,
	Region = "FallenKingdom",
	Giver = "Tobin",
	TurnIn = "Tobin",
	Requires = { "TheFirstLight" },
	Objectives = { { Type = "Interact", Id = "TobinLocket", Text = "Search the burnt farmhouse at Barrow Farm" } },
	Rewards = { Xp = 220, Gold = 70, Items = { "EmberLocket" } },
	Offer = {
		"You have the look of someone who goes places. I used to go places. Mostly from the house to the barn.",
		"My wife's locket is under the floor of the farmhouse, if there is still a floor. I could not go back for it. You will notice I said could not.",
	},
	Active = { "Barrow Farm. East road. The house with no roof. You will find it by the wolves." },
	Complete = {
		"The portrait is gone. Burnt right out of it. But hold it. Go on, hold it. It is still warm.",
		"You keep it. I only needed to know that it was not cold.",
	},
})
quest({
	Id = "BitterRoots",
	Type = "Side",
	Name = "Bitter Roots",
	Summary = "Mira's remedies need gravecaps, which only grow where people have been buried in a hurry.",
	Level = 4,
	Region = "FallenKingdom",
	Giver = "Mira",
	TurnIn = "Mira",
	Requires = { "TheFirstLight" },
	Objectives = { { Type = "Interact", Ids = { "Gravecap1", "Gravecap2", "Gravecap3", "Gravecap4", "Gravecap5" }, Text = "Gather gravecaps in the Weeping Yard" } },
	Rewards = { Xp = 300, Gold = 90, Flask = 1 },
	Offer = {
		"Half the town is coughing, and the other half is pretending not to. I need gravecaps. Five of them.",
		"They grow in the Weeping Yard, west of here. Pick the pale ones. If one hums, leave it alone.",
	},
	Active = { "West gate, up the hill, past the fence. Be respectful. They can tell." },
	Complete = {
		"None of them humming? Good. You have a steady hand.",
		"Give me your flask. There. It holds a little more now, and it will taste considerably worse.",
	},
})
quest({
	Id = "NineSwore",
	Type = "Side",
	Name = "Nine Swore",
	Summary = "Nine knights swore to guard the crown until the sun returned. Kaede's brother was the seventh.",
	Level = 8,
	Region = "FallenKingdom",
	Giver = "Kaede",
	TurnIn = "Kaede",
	Requires = { "TheBridgeOfSighs" },
	Objectives = { { Type = "Kill", Enemy = "FallenKnight", Count = 9, Text = "Release the Fallen Knights from their oath" } },
	Rewards = { Xp = 1400, Gold = 320, Materials = { GraveIron = 5 }, Items = { "Oathkeeper" } },
	Offer = {
		"Nine knights swore an oath in that hall. My brother was the seventh. He was always impressed by round numbers and then annoyed by them.",
		"They are still keeping it. Someone should tell them they are allowed to stop.",
	},
	Active = { "I did not say it had to be quick. I only said it had to be done." },
	Complete = {
		"I found his sword in the courtyard. I thought that I would want it.",
		"It is a good sword. It should be used by somebody who can put it down again.",
	},
})
quest({
	Id = "ASmithsPride",
	Type = "Side",
	Name = "A Smith's Pride",
	Summary = "Bram wants to see one more really good piece of work before his hands give out.",
	Level = 5,
	Region = "FallenKingdom",
	Giver = "Bram",
	TurnIn = "Bram",
	Requires = { "EmbersOfAshgate" },
	Objectives = { { Type = "Upgrade", Count = 4, Text = "Temper one piece of gear to +4" } },
	Rewards = { Xp = 600, Gold = 260, Materials = { EclipseShard = 8, GraveIron = 3 } },
	Offer = {
		"Everything I make these days is nails and hinges. Good nails, mind. But nails.",
		"Bring me something worth ruining a hammer over. Take it to plus four and I will die a happy man. Eventually. No rush.",
	},
	Active = { "Shards come from chests and from anything that used to be alive. Salvage what you do not wear." },
	Complete = { "Look at that edge. Look at it. My wife would have said it was only a sword. She would have been wrong for the second time in her life." },
})
quest({
	Id = "ChildWhoCountedStars",
	Type = "Side",
	Name = "The Child Who Counted Stars",
	Summary = "Fen is certain that there were four more stars yesterday.",
	Level = 14,
	Region = "CelestialForest",
	Giver = "Fen",
	TurnIn = "Fen",
	Requires = { "TheHollowKing" },
	Objectives = { { Type = "Interact", Ids = { "Star1", "Star2", "Star3", "Star4" }, Text = "Find the splinters of the fallen stars" } },
	Rewards = { Xp = 2600, Gold = 380, Materials = { MoonDew = 3 }, Items = { "MoonwellTear" } },
	Offer = {
		"One hundred and six. There were one hundred and ten yesterday. I counted twice.",
		"Four fell down near the big tree. If nobody picks them up they get sad and turn into mushrooms. That is just science.",
	},
	Active = { "They glow a bit. Not like the mushrooms. Better." },
	Complete = {
		"One hundred and ten! They are heavier than I thought. Were you nice to them?",
		"You can have this. It is the Moonwell crying. It said that it was all right.",
	},
})
quest({
	Id = "TheLongShift",
	Type = "Side",
	Name = "The Long Shift",
	Summary = "Durn's old crew are still at their posts, and they do not recognise the foreman.",
	Level = 23,
	Region = "ForgottenDepths",
	Giver = "Durn",
	TurnIn = "Durn",
	Requires = { "TheDarkWasHereFirst" },
	Objectives = { { Type = "Kill", Enemy = "DeepSentinel", Count = 4, Text = "Stand down the Deep Sentinels" }, { Type = "Kill", Enemy = "CrystalCrawler", Count = 8, Text = "Clear the crawlers from the galleries" } },
	Rewards = { Xp = 9000, Gold = 900, Materials = { DeepCrystal = 6, EclipseShard = 8 } },
	Offer = { "The Sentinels were my night shift. Good lads. Granite, but good lads.", "The crawlers have been eating the wiring. Sort out both and I will sign your timesheet." },
	Active = { "Foundry, Threshold, Singing Hall. That is the whole rota." },
	Complete = { "Shift's over, then. I will ring the bell for them. It is only fair." },
})
quest({
	Id = "Overdue",
	Type = "Side",
	Name = "Overdue",
	Summary = "Four books have been missing from the Open Archive for one hundred and twelve years.",
	Level = 32,
	Region = "SkyKingdom",
	Giver = "Thessaly",
	TurnIn = "Thessaly",
	Requires = { "TheDeepforged" },
	Objectives = { { Type = "Interact", Ids = { "Book1", "Book2", "Book3", "Book4" }, Text = "Recover the overdue books" } },
	Rewards = { Xp = 18000, Gold = 1500, Materials = { SkyFeather = 5 }, Items = { "StormBell" } },
	Offer = { "Four volumes are overdue. The fine is currently larger than the kingdom that owes it.", "They will have drifted. Books do, up here. Try the Garden, the Causeway, the Ascent and the East Bell." },
	Active = { "Please do not dog-ear them. I will know." },
	Complete = { "All four. And one of them still has a bookmark in it. Somebody meant to come back.", "The fine is waived. Do take this. It rings before the lightning, which is so much more considerate." },
})
quest({
	Id = "OldDebts",
	Type = "Side",
	Name = "Old Debts",
	Summary = "Vesper keeps a list of the things that killed you.",
	Level = 44,
	Region = "VoidLands",
	Giver = "Vesper",
	TurnIn = "Vesper",
	Requires = { "TheUnmade" },
	Objectives = { { Type = "Kill", Enemy = "VoidBeast", Count = 6, Text = "Settle accounts with the Void Beasts" } },
	Rewards = { Xp = 36000, Gold = 2600, Materials = { VoidEssence = 8, EclipseShard = 14 } },
	Offer = { "I keep a list. Third time, a Void Beast. Fifth time, two of them. Eighth time, a staircase, but we do not talk about that.", "Call it closure." },
	Active = { "The one with the scar is the third time. You will not remember. It will." },
	Complete = { "I have crossed them out. It looks much tidier." },
})

--------------------------------------------------------------------------------
-- EXPLORATION (start by themselves when a region is entered)
--------------------------------------------------------------------------------
local function survey(id: string, name: string, region: string, level: number, summary: string, landmarks: { string }, rewards: any)
	local objectives = {}
	table.insert(objectives, { Type = "Discover", Ids = landmarks, Region = region, Text = "Discover every landmark" })
	quest({ Id = id, Type = "Exploration", Name = name, Summary = summary, Level = level, Region = region, Auto = "Region", Objectives = objectives, Rewards = rewards })
end
survey("SurveyKingdom", "A Map of Ruins", "FallenKingdom", 1, "Hollowmoor was drawn by people who expected it to last.", { "Ashgate", "Graveyard", "Farmstead", "BridgeOfSighs", "Keep", "Watchtower", "OldBarracks", "Descent", "Windspire" }, { Xp = 700, Gold = 250, Materials = { EclipseShard = 6 } })
survey("SurveyForest", "A Map of Lights", "CelestialForest", 12, "No two maps of the forest agree. All of them are right.", { "Elderlight", "Moonwell", "StarfallGlade", "Starfall" }, { Xp = 3200, Gold = 500, Materials = { MoonDew = 4 } })
survey("SurveyDepths", "A Map of Echoes", "ForgottenDepths", 20, "You can draw the Depths with your eyes closed. It is the usual way.", { "Undermere", "BlackMirror", "CrystalHall", "Foundry" }, { Xp = 9000, Gold = 900, Materials = { DeepCrystal = 5 } })
survey("SurveySky", "A Map of Nothing", "SkyKingdom", 30, "Mostly it is a map of where not to step.", { "SkyLanding", "SkyGarden", "SkyArchive", "SkyTemple" }, { Xp = 20000, Gold = 1500, Materials = { SkyFeather = 5 } })
survey("SurveyVoid", "A Map That Argues", "VoidLands", 40, "It keeps redrawing itself. Bring an eraser.", { "Obelisk", "ShatteredCity", "RiftField", "Maw" }, { Xp = 42000, Gold = 2600, Materials = { VoidEssence = 5 } })

--------------------------------------------------------------------------------
-- HIDDEN (never listed until begun)
--------------------------------------------------------------------------------
quest({
	Id = "FourLanterns",
	Type = "Hidden",
	Name = "Four Lanterns",
	Summary = "Where the dead sleep, where the watch kept watch, where the grain was ground, where the world falls in.",
	Level = 6,
	Region = "FallenKingdom",
	Auto = "Kindle:LanternGrave,LanternWatch,LanternFarm,LanternRim",
	Objectives = { { Type = "Kindle", Ids = { "LanternGrave", "LanternWatch", "LanternFarm", "LanternRim" }, Text = "Light the four lanterns" } },
	Rewards = { Xp = 900, Gold = 400, Materials = { EclipseShard = 10 }, Items = { "WolfsongDaggers" }, Title = "Lampwright" },
})
quest({
	Id = "NamesInTheDark",
	Type = "Hidden",
	Name = "Names in the Dark",
	Summary = "Someone in a veil asked you to read three names aloud. It seemed rude to ask why.",
	Level = 7,
	Region = "FallenKingdom",
	Giver = "Veiled",
	TurnIn = "Veiled",
	Requires = { "TheBridgeOfSighs" },
	Objectives = { { Type = "Interact", Ids = { "Mourner1", "Mourner2", "Mourner3" }, Text = "Read the mourners' inscriptions" } },
	Rewards = { Xp = 1100, Gold = 300, Materials = { EclipseShard = 8 }, Title = "Namekeeper" },
	Offer = { "You can see me. That is new.", "Three of the stone mourners carry a name on the base. No one has read them aloud since the Last Noon. Would you?" },
	Active = { "One weeps in the yard. One on the bridge. One in the chapel behind you." },
	Complete = { "Thank you. The third one was mine.", "You will meet something that tells you names do not matter. When it does, say yours. Loudly." },
})
quest({
	Id = "EchoesOfNoon",
	Type = "Hidden",
	Name = "Echoes of the Last Noon",
	Summary = "Pieces of other people's last ordinary day.",
	Level = 1,
	Auto = "Echo",
	Objectives = { { Type = "Counter", Stat = "Echoes", Count = 12, Text = "Remember 12 Echo Fragments", Lifetime = true } },
	Rewards = { Xp = 4000, Gold = 700, Materials = { EclipseShard = 15 }, Title = "Listener" },
})

--------------------------------------------------------------------------------
-- DAILY (three are drawn per day; amounts of reward scale with level)
--------------------------------------------------------------------------------
local function daily(id: string, name: string, summary: string, objective: any, weight: number, minLevel: number?)
	quest({ Id = id, Type = "Daily", Name = name, Summary = summary, Level = minLevel or 1, Objectives = { objective }, Rewards = { Scaled = weight } })
end
daily("DailyHollow", "Quiet the Hollow", "They will be back tomorrow. So will you.", { Type = "Kill", Family = "Hollow", Count = 15, Text = "Defeat Hollow" }, 1)
daily("DailyBeast", "Thin the Packs", "Something out there is still hungry.", { Type = "Kill", Family = "Beast", Count = 10, Text = "Defeat beasts" }, 1, 3)
daily("DailyShade", "Lights Out", "Shadows with nothing casting them.", { Type = "Kill", Family = "Void", Count = 8, Text = "Defeat creatures of the Void" }, 1.1, 4)
daily("DailyElite", "Worthy Foes", "Pick on somebody bigger.", { Type = "Kill", Elite = true, Count = 4, Text = "Defeat elite enemies" }, 1.3, 7)
daily("DailyBoss", "Keeper's Bane", "A seal once broken still draws its keeper back.", { Type = "Counter", Stat = "Bosses", Count = 1, Text = "Defeat any boss" }, 1.6, 9)
daily("DailyDodge", "Between Heartbeats", "Not being there is a skill.", { Type = "Counter", Stat = "PerfectDodges", Count = 8, Text = "Land perfect dodges" }, 1.1, 2)
daily("DailyCast", "Say It Louder", "The old words like to be used.", { Type = "Counter", Stat = "Casts", Count = 25, Text = "Cast abilities" }, 0.9)
daily("DailyChest", "Finders", "Nobody else is coming back for it.", { Type = "Counter", Stat = "Chests", Count = 3, Text = "Open chests" }, 1.1)
daily("DailyCrit", "Exactly There", "Every wall has a crack.", { Type = "Counter", Stat = "Crits", Count = 40, Text = "Land critical hits" }, 1)
daily("DailySalvage", "Waste Not", "Bram can hear you throwing things away.", { Type = "Counter", Stat = "Salvaged", Count = 5, Text = "Salvage equipment" }, 0.8, 3)
daily("DailyUmbra", "The Eclipse Hour", "At midnight the moon goes behind the black sun, and everything gets worse, and richer.", { Type = "Counter", Stat = "UmbraKills", Count = 6, Text = "Defeat enemies during the Eclipse Hour" }, 1.4, 5)

function QuestConfig.get(id: string): Quest?
	return quests[id]
end

function QuestConfig.dailyRewards(weight: number, level: number): { Xp: number, Gold: number, Materials: { [string]: number } }
	return {
		Xp = math.floor((90 + 55 * (level - 1) + 7.5 * (level - 1) ^ 1.9) * 0.22 * weight),
		Gold = math.floor((60 + 14 * level) * weight),
		Materials = { EclipseShard = math.floor(2 + level / 12 + weight) },
	}
end

return QuestConfig
