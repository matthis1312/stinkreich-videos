--!strict
--[[
	Texts
	Every word of the interface: English, German. %s and %d are filled in by Words.get.
]]
local Texts: { [string]: { string } } = {
	-- Title
	Tagline = { "Bring back the colours", "Bring die Farben zurück" },
	Play = { "Play", "Spielen" },
	Loading = { "Sharpening pencils …", "Bleistifte werden gespitzt …" },
	NotSaved = { "Saving is switched off here. Nothing you do will be kept.", "Hier kann nicht gespeichert werden. Dein Fortschritt geht verloren." },

	-- Why somebody cannot stay
	AwayTaken = { "Your sketchbook was opened on another server. Please come in again.", "Dein Skizzenbuch wurde auf einem anderen Server geöffnet. Bitte komm noch einmal herein." },
	AwayLocked = { "Your sketchbook is still being put away on another server. Please try again in a few minutes.", "Dein Skizzenbuch wird auf einem anderen Server noch weggeräumt. Bitte versuche es in ein paar Minuten noch einmal." },
	AwayError = { "Your sketchbook could not be opened. Nothing is lost! Please try again in a moment.", "Dein Skizzenbuch ließ sich nicht öffnen. Es ist nichts verloren! Bitte versuche es gleich noch einmal." },
	AwayClosed = { "Nothing can be saved on this server right now. Please try again later.", "Auf diesem Server kann gerade nichts gespeichert werden. Bitte versuche es später noch einmal." },
	AwayOld = { "This server still has an old version of Tintania. Please join a new one.", "Dieser Server hat noch eine alte Version von Tintania. Bitte geh auf einen neuen." },

	-- Windows
	Atelier = { "Atelier", "Atelier" },
	Sketchbook = { "Sketchbook", "Skizzenbuch" },
	Tasks = { "Tasks", "Aufgaben" },
	Map = { "Map", "Karte" },
	Settings = { "Settings", "Einstellungen" },
	Close = { "Close", "Schließen" },
	Back = { "Back", "Zurück" },

	-- HUD
	Level = { "Level %d", "Stufe %d" },
	Story = { "Story", "Geschichte" },
	StoryDone = { "Every page is written. For now!", "Alle Seiten sind geschrieben. Fürs Erste!" },
	Paint = { "Paint", "Malen" },
	Talk = { "Talk", "Reden" },
	Next = { "Next", "Weiter" },
	Shop = { "Open the Atelier", "Atelier öffnen" },
	Book = { "Open the sketchbook", "Skizzenbuch öffnen" },
	Shine = { "In full bloom", "In voller Blüte" },
	NewPage = { "Page %d", "Seite %d" },
	NextPage = { "New page in %s", "Neue Seite in %s" },

	-- Hints
	NeedColor = { "You need %s", "Du brauchst %s" },
	EmptyPot = { "%s is empty. Fill up at the spring!", "%s ist leer. Hol dir Nachschub an der Quelle!" },
	TooFar = { "Too far away", "Zu weit weg" },
	HintFill = { "Go to a paint spring, it fills your pots", "Geh zu einer Farbquelle, sie füllt deine Töpfe" },
	HintPaint = { "Click to paint", "Klicke zum Malen" },
	HintPaintTouch = { "Tap the brush to paint", "Tippe auf den Pinsel zum Malen" },
	HintPaintPad = { "Press RT to paint", "Drücke RT zum Malen" },
	HintGlide = { "Hold jump in the air to glide", "Halte in der Luft die Sprungtaste zum Schweben" },
	HintMix = { "Two signs: this needs both colours", "Zwei Zeichen: Hier braucht es beide Farben" },

	-- Notices
	LevelUp = { "Level %d!", "Stufe %d!" },
	LevelText = { "New things are waiting in the Atelier", "Im Atelier warten neue Sachen" },
	Duet = { "Duet!", "Duett!" },
	BloomTitle = { "%s is in full bloom!", "%s steht in voller Blüte!" },
	BloomText = { "You helped: %d things", "Du hast geholfen: %d Dinge" },
	BloomGuest = { "Thank you for watching!", "Danke fürs Zuschauen!" },
	PageTitle = { "A new page", "Eine neue Seite" },
	PageText = { "%s wants new colours", "%s wünscht sich neue Farben" },
	Rainbow = { "The rainbow", "Der Regenbogen" },
	RainbowHow = {
		"Every place in full bloom brings back a stripe, a happy Great Blot the yellow one. While all six shine, every drop counts twice for %d minutes.",
		"Jeder Ort in voller Blüte bringt einen Streifen zurück, ein fröhlicher Großer Klecks den gelben. Leuchten alle sechs, zählt %d Minuten lang jeder Tropfen doppelt.",
	},
	RainbowTitle = { "The whole rainbow!", "Der ganze Regenbogen!" },
	RainbowText = { "For a while every drop counts twice", "Eine Zeit lang zählt jeder Tropfen doppelt" },
	TintlingTitle = { "%s slipped out!", "%s ist herausgeschlüpft!" },
	TintlingText = { "Choose your companion in the sketchbook", "Wähle deinen Begleiter im Skizzenbuch" },
	SketchTitle = { "Torn page %d of %d", "Verlorene Seite %d von %d" },
	SketchText = { "It goes back into the sketchbook", "Sie kommt zurück ins Skizzenbuch" },
	StampTitle = { "New stamp: %s", "Neuer Stempel: %s" },
	StepTitle = { "Done: %s", "Geschafft: %s" },
	DailyDone = { "All of today's tasks are done!", "Alle Aufgaben für heute geschafft!" },
	Bought = { "%s is yours", "%s gehört jetzt dir" },
	PotsBigger = { "Your pots now hold %d splashes", "In deine Töpfe passen jetzt %d Kleckse" },
	NotEnough = { "You are missing %d drops", "Dir fehlen noch %d Tropfen" },
	NeedLevel = { "From level %d", "Ab Stufe %d" },
	Washed = { "Splash! Your brush is clean now", "Platsch! Jetzt ist dein Pinsel sauber" },
	Inked = { "Inked!", "Voller Tinte!" },
	BlotFriend = { "It smiles!", "Es lächelt!" },
	Arrived = { "%s", "%s" },
	FriendBonus = { "A friend is here: more drops for both of you", "Ein Freund ist da: mehr Tropfen für euch beide" },

	-- Great Blot
	GreatWarning = { "The inkwell is bubbling …", "Das Tintenfass blubbert …" },
	GreatComes = { "Come to the village! The Great Blot wakes up in %d", "Kommt ins Dorf! Der Große Klecks erwacht in %d" },
	GreatName = { "The Great Blot", "Der Große Klecks" },
	GreatHow = { "Splash the colour on its belly!", "Triff die Farbe auf seinem Bauch!" },
	GreatWon = { "The Great Blot is laughing!", "Der Große Klecks lacht!" },
	GreatLost = { "The Great Blot has gone back to sleep", "Der Große Klecks ist wieder eingeschlafen" },

	-- Atelier
	Brush = { "Brushes", "Pinsel" },
	Parasol = { "Parasols", "Schirme" },
	Hat = { "Hats", "Hüte" },
	Trail = { "Footprints", "Fußspuren" },
	Pots = { "Pots", "Töpfe" },
	Buy = { "Buy", "Kaufen" },
	Wear = { "Use", "Benutzen" },
	Worn = { "In use", "In Gebrauch" },
	TakeOff = { "Take off", "Ablegen" },
	PotSize = { "%d splashes each", "je %d Kleckse" },
	PotNext = { "Next size: %d", "Nächste Größe: %d" },
	PotText = { "Bigger pots, fewer walks to the spring.", "Größere Töpfe, weniger Wege zur Quelle." },
	PotMost = { "These are the biggest pots there are", "Größere Töpfe gibt es nicht" },
	StatRange = { "Reach", "Reichweite" },
	StatSpeed = { "Speed", "Tempo" },
	StatSpill = { "Spills over", "Färbt mit ab" },
	StatPot = { "+%d in every pot", "+%d in jedem Topf" },

	-- Sketchbook
	Tintlings = { "Tintlings", "Tintlinge" },
	Pages = { "Torn pages", "Seiten" },
	Stamps = { "Stamps", "Stempel" },
	Unknown = { "Not met yet", "Noch nicht getroffen" },
	LikesHue = { "Hides in %s things", "Versteckt sich in Dingen in %s" },
	LikesAny = { "Hides anywhere", "Versteckt sich überall" },
	Walks = { "Walks with you", "Begleitet dich" },
	Take = { "Take along", "Mitnehmen" },
	PagesIn = { "%d of %d", "%d von %d" },

	-- Tasks
	Today = { "Today", "Heute" },
	TodayText = { "The same for everybody. New ones at midnight (UTC).", "Für alle gleich. Neue gibt es um Mitternacht (UTC)." },
	TodayBonus = { "All three", "Alle drei" },

	-- Map
	Here = { "You are here", "Du bist hier" },
	GoThere = { "Go there", "Hinreisen" },
	NotYet = { "Paint the way there first", "Male zuerst den Weg dorthin" },
	Painted = { "%d%% painted", "%d%% bemalt" },

	-- Colours with an article, for "You need ..."
	Red = { "red", "Rot" },
	Orange = { "orange", "Orange" },
	Yellow = { "yellow", "Gelb" },
	Green = { "green", "Grün" },
	Blue = { "blue", "Blau" },
	Violet = { "violet", "Violett" },
	RedPot = { "The red pot", "Der rote Topf" },
	YellowPot = { "The yellow pot", "Der gelbe Topf" },
	BluePot = { "The blue pot", "Der blaue Topf" },
}

return Texts
