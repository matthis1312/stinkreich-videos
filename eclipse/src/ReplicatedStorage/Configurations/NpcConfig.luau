--!nonstrict
--[[
	NpcConfig
	The people who are left. Positions are dropped to the ground like WorldContent.
	`Topics` are optional questions; `Greetings` are chosen by the furthest main quest the
	player has completed, so characters react to the story.
]]

local V3 = Vector3.new
local rgb = Color3.fromRGB

local NpcConfig = {}

NpcConfig.Npcs = {
	Oriel = {
		Id = "Oriel",
		Name = "Oriel",
		Title = "Keeper of the First Light",
		Position = V3(8, 119, 866),
		Face = V3(0, 0, 898),
		Look = { Build = "Elder", Robe = rgb(74, 60, 104), Trim = rgb(226, 190, 120), Skin = rgb(214, 178, 156), Hair = rgb(226, 226, 236), Style = "Bun", Prop = "Lantern", Glow = rgb(255, 206, 130), Mood = "Kind", Extra = "Oriel" },
		Voice = 0.82,
		Greetings = {
			{ After = "", Lines = { "You are staring at the Eclipse. Everyone does. It does not mind." } },
			{ After = "TheHollowKing", Lines = { "Four seals still sleeping. How are your dreams? Loud?" } },
			{ After = "TheStarlitStag", Lines = { "I saw a new star last night. I had to sit down." } },
			{ After = "TheLastAwakening", Lines = { "Good morning. I am going to keep saying it until I am tired of it." } },
		},
		Topics = {
			{ Ask = "What is the Eclipse?", Tell = { "A door, a lid, a scar. I have heard all three from people I trusted.", "What I know is this: before it, we had shadows. After it, the shadows had us." } },
			{ Ask = "Who were the others who woke?", Tell = { "Ten before you, that I have met. They were all brave. They all asked me that question.", "You have the same handwriting, you know. All of you. I never know how to bring that up." } },
			{ Ask = "Any advice for a fight?", Tell = { "Move at the last moment, not the first. The world slows down for people who cut it fine.", "And hit them until their footing goes. Everything has a moment when it forgets how to stand." } },
		},
	},
	Rourke = {
		Id = "Rourke",
		Name = "Captain Rourke",
		Title = "Ashgate Watch",
		Position = V3(9, 35, 412),
		Face = V3(0, 0, 440),
		Look = { Build = "Guard", Robe = rgb(96, 98, 116), Trim = rgb(128, 44, 56), Skin = rgb(186, 142, 118), Hair = rgb(64, 52, 48), Style = "Short", Prop = "Sword", Cape = rgb(118, 38, 52), Mood = "Stern", Eyes = rgb(96, 128, 150), Extra = "Rourke" },
		Voice = 0.7,
		Greetings = {
			{ After = "", Lines = { "Keep to the lit streets. The rest of town is technically still ours." } },
			{ After = "EmbersOfAshgate", Lines = { "Three fires burning. I keep checking. I cannot help it." } },
			{ After = "TheHollowKing", Lines = { "The road has been quiet since you climbed those stairs. I slept. Four whole hours." } },
		},
		Topics = {
			{ Ask = "How does Ashgate survive?", Tell = { "Badly, and out of spite.", "Mira keeps us breathing, Bram keeps us armed, and Tobin keeps telling us how good the harvests were." } },
			{ Ask = "Tell me about the king.", Tell = { "He was a decent man. That is what frightens me.", "He told us to hold until morning. We are still holding. So is he." } },
		},
	},
	Bram = {
		Id = "Bram",
		Name = "Bram",
		Title = "Smith of Ashgate",
		Position = V3(41, 36, 490),
		Face = V3(0, 0, 486),
		Look = { Build = "Smith", Robe = rgb(98, 66, 52), Trim = rgb(60, 46, 42), Skin = rgb(166, 116, 92), Hair = rgb(120, 62, 40), Style = "Beard", Prop = "Hammer", Mood = "Cocky", Eyes = rgb(122, 84, 52), Extra = "Bram" },
		Voice = 0.62,
		Service = "Forge",
		Shop = "Bram",
		Greetings = {
			{ After = "", Lines = { "If it is bent, I can straighten it. If it is broken, I can swear at it." } },
			{ After = "TheHollowKing", Lines = { "You brought down Aldric with something that came off my anvil. I am going to be unbearable about this." } },
		},
		Topics = {
			{ Ask = "How does tempering work?", Tell = { "Eclipse Shards go in, regrets come out, and the blade gets meaner. Simple.", "Better pieces take more tempering. Do not waste shards on something that you will outgrow by supper." } },
		},
	},
	Mira = {
		Id = "Mira",
		Name = "Mira",
		Title = "Apothecary",
		Position = V3(30, 35, 455),
		Face = V3(0, 0, 462),
		Look = { Build = "Villager", Robe = rgb(66, 104, 92), Trim = rgb(196, 214, 190), Skin = rgb(232, 196, 172), Hair = rgb(52, 40, 52), Style = "Braid", Prop = "Satchel", Mood = "Kind", Eyes = rgb(74, 142, 108), Extra = "Mira" },
		Voice = 1.12,
		Shop = "Mira",
		Greetings = {
			{ After = "", Lines = { "Show me your tongue. No? Then show me your coin. One of the two will tell me what is wrong with you." } },
			{ After = "TheHollowKing", Lines = { "Fewer patients this week. I may have to take up knitting." } },
		},
		Topics = {
			{ Ask = "What is in the flask?", Tell = { "Gravecap, moon dew, and something I will not discuss while you are holding it.", "Rest at any waystone and it will refill. I do not know why. I have decided to find it charming." } },
		},
	},
	Tobin = {
		Id = "Tobin",
		Name = "Old Tobin",
		Title = "Farmer, retired against his will",
		Position = V3(-27, 35, 487),
		Face = V3(0, 0, 478),
		Look = { Build = "Elder", Robe = rgb(104, 88, 70), Trim = rgb(76, 62, 54), Skin = rgb(222, 180, 152), Hair = rgb(206, 200, 196), Style = "Hat", Prop = "Cane", Mood = "Wise", Eyes = rgb(104, 120, 96), Extra = "Tobin" },
		Voice = 0.76,
		Greetings = {
			{ After = "", Lines = { "Best turnips in the valley, before. Ask anybody. Well. Ask me." } },
			{ After = "TheHollowKing", Lines = { "They are saying you did for the king. I sold him turnips once. He said please." } },
		},
		Topics = {
			{ Ask = "Heard any old stories?", Tell = { "My gran had a rhyme. Four lanterns for the drowned king: where the dead sleep, where the watch kept watch, where the grain was ground, where the world falls in.", "She would never say what happens when you light them. She would only say, bring a bag." } },
		},
	},
	Kaede = {
		Id = "Kaede",
		Name = "Kaede",
		Title = "The Seventh's Sister",
		Position = V3(17, 65, 134),
		Face = V3(0, 0, 146),
		Look = { Build = "Ronin", Robe = rgb(44, 46, 72), Trim = rgb(196, 62, 78), Skin = rgb(238, 206, 184), Hair = rgb(34, 30, 46), Style = "Ponytail", Prop = "Katana", Cape = rgb(158, 44, 62), Mood = "Stern", Eyes = rgb(150, 52, 74), Extra = "Kaede" },
		Voice = 1.02,
		Greetings = {
			{ After = "", Lines = { "Stand where I can see your feet. Feet are honest." } },
			{ After = "TheHollowKing", Lines = { "You did not kneel. I had a bet with myself. I lost, and I am delighted." } },
		},
		Topics = {
			{ Ask = "How do I fight better?", Tell = { "Dodge into it, not away from it. If you feel the wind of the blade, you did it right.", "When they stagger, use everything. Mercy is for people who get tired." } },
		},
	},
	Veiled = {
		Id = "Veiled",
		Name = "The Veiled One",
		Title = "",
		Position = V3(-98, 65, 88),
		Face = V3(-60, 0, 82),
		Look = { Build = "Spirit", Robe = rgb(196, 198, 226), Trim = rgb(140, 150, 220), Skin = rgb(226, 228, 246), Hair = rgb(226, 228, 246), Style = "Veil", Glow = rgb(170, 180, 255), Mood = "Calm", Extra = "Veiled" },
		Voice = 1.3,
		Greetings = { { After = "", Lines = { "..." } }, { After = "TheHollowKing", Lines = { "He let go of the crown first. Then of the rest. Thank you for waiting." } } },
		Topics = {},
	},
	Nihla = {
		Id = "Nihla",
		Name = "Nihla",
		Title = "Warden of Three Shrines",
		Position = V3(-692, 57, 158),
		Face = V3(-680, 0, 146),
		Look = { Build = "Ranger", Robe = rgb(48, 86, 92), Trim = rgb(140, 246, 226), Skin = rgb(176, 130, 104), Hair = rgb(196, 226, 232), Style = "Long", Prop = "Bow", Cape = rgb(34, 66, 84), Mood = "Calm", Eyes = rgb(64, 168, 160), Extra = "Nihla" },
		Voice = 1.08,
		Shop = "Nihla",
		Greetings = {
			{ After = "", Lines = { "Do not eat anything that glows. Do not follow anything that sings." } },
			{ After = "TheStarlitStag", Lines = { "One hundred and eleven, Fen says. One hundred and eleven stars. Good morning." } },
		},
		Topics = {
			{ Ask = "What is Elderlight?", Tell = { "A wish that somebody planted. It took.", "On quiet nights you can hear it counting." } },
			{ Ask = "What lies behind the falls?", Tell = { "Water. Rock. More water.", "And if I say it like that, you will go and look, and then it will not be my fault." } },
		},
	},
	Fen = {
		Id = "Fen",
		Name = "Fen",
		Title = "Counts stars",
		Position = V3(-934, 47, -106),
		Face = V3(-910, 0, -92),
		Look = { Build = "Child", Robe = rgb(120, 96, 176), Trim = rgb(255, 224, 150), Skin = rgb(240, 208, 186), Hair = rgb(150, 236, 224), Style = "Tuft", Mood = "Bright", Eyes = rgb(92, 122, 214), Extra = "Fen" },
		Voice = 1.5,
		Greetings = {
			{ After = "", Lines = { "Shh. Ninety-one. Ninety-two. Oh, now I have to start again." } },
			{ After = "TheStarlitStag", Lines = { "There is a new one! I called it Turnip." } },
		},
		Topics = { { Ask = "Do you live here alone?", Tell = { "No. There is me, and the tree, and one hundred and six stars.", "Nihla brings soup." } } },
	},
	Durn = {
		Id = "Durn",
		Name = "Durn",
		Title = "Last Foreman of Undermere",
		Position = V3(190, -319, -52),
		Face = V3(210, 0, -20),
		Look = { Build = "Smith", Robe = rgb(62, 66, 88), Trim = rgb(96, 214, 255), Skin = rgb(150, 156, 178), Hair = rgb(208, 212, 226), Style = "Beard", Prop = "Hammer", Glow = rgb(96, 214, 255), Mood = "Stern", Apron = rgb(46, 48, 62), Extra = "Durn" },
		Voice = 0.56,
		Service = "Forge",
		Shop = "Durn",
		Greetings = {
			{ After = "", Lines = { "Wipe your feet. Four thousand years we kept these floors clean." } },
			{ After = "TheDeepforged", Lines = { "I still wake up for the noon whistle. There has not been a noon whistle. Old habits." } },
		},
		Topics = { { Ask = "What was the great work?", Tell = { "If I knew that, I would have told him.", "My father said a door. His father said a lid. Going by that, my son would have said a mistake." } } },
	},
	Thessaly = {
		Id = "Thessaly",
		Name = "Thessaly",
		Title = "Archivist of Aetherion",
		Position = V3(12, 522, -664),
		Face = V3(0, 0, -640),
		Look = { Build = "Scholar", Robe = rgb(226, 224, 240), Trim = rgb(232, 190, 104), Skin = rgb(204, 160, 134), Hair = rgb(94, 74, 122), Style = "Bun", Prop = "Book", Glow = rgb(255, 224, 150), Mood = "Bright", Extra = "Thessaly" },
		Voice = 1.16,
		Shop = "Thessaly",
		Greetings = {
			{ After = "", Lines = { "Please keep your voice down. The books are asleep, and some of them bite." } },
			{ After = "TheBrokenWing", Lines = { "The bells rang by themselves this morning. I did not log it. I simply listened." } },
		},
		Topics = { { Ask = "What happened to your people?", Tell = { "We flew up to ask why the sun was dimming. One of us came back.", "The others are filed under Pending." } } },
	},
	Vesper = {
		Id = "Vesper",
		Name = "Vesper",
		Title = "She Who Waits",
		Position = V3(716, 63, 122),
		Face = V3(690, 0, 136),
		Look = { Build = "Ranger", Robe = rgb(44, 34, 62), Trim = rgb(206, 96, 255), Skin = rgb(222, 196, 204), Hair = rgb(206, 190, 226), Style = "Hood", Prop = "Daggers", Cape = rgb(30, 20, 44), Glow = rgb(196, 90, 255), Mood = "Cocky", Extra = "Vesper" },
		Voice = 0.94,
		Shop = "Vesper",
		Greetings = {
			{ After = "", Lines = { "Mind the edge. It moves." } },
			{ After = "TheLastAwakening", Lines = { "You stayed. You remembered. I do not have a line prepared for this." } },
		},
		Topics = { { Ask = "How many times have we met?", Tell = { "Ten. Or eleven. Once you would not tell me your name, so I did not count it.", "You were kinder the first time. You are better now." } } },
	},
} :: { [string]: any }

-- Shop stock. Prices come from ItemConfig; Stock restocks each in-game day.
NpcConfig.Shops = {
	Bram = { Name = "Bram's Forge", Items = { "ChippedFangs", "GnarledBranch", "ScavengersPair", "GravediggersSlab", "AshgateLongsword", "TwinRavens", "AshgateMail", "EclipseShard", "GraveIron" } },
	Mira = { Name = "Mira's Remedies", Items = { "PilgrimsLantern", "EclipseShard" } },
	Nihla = { Name = "Forest Camp", Items = { "TwinRavens", "PilgrimsLantern", "EclipseShard", "MoonDew" } },
	Durn = { Name = "Undermere Works", Items = { "EclipseShard", "GraveIron", "DeepCrystal" } },
	Thessaly = { Name = "Archive Exchange", Items = { "EclipseShard", "MoonDew", "SkyFeather" } },
	Vesper = { Name = "What Vesper Kept", Items = { "EclipseShard", "DeepCrystal", "SkyFeather", "VoidEssence" } },
} :: { [string]: any }

function NpcConfig.get(id: string): any
	return NpcConfig.Npcs[id]
end

return NpcConfig
