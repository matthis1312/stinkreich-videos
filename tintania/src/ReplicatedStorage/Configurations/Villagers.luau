--!strict
--[[
	Villagers
	Who lives in Tintania and what they say. A villager is a pencil drawing until somebody
	gives them their colour back. Story holds lines for a step of the story (by Errands.Id).
]]
type Line = { string }
export type Villager = { Name: Line, Job: Line, Hello: Line, Lines: { Line }, Story: { [string]: Line }?, Window: string? }

local Villagers: { [string]: Villager } = {
	Quill = {
		Name = { "Quill", "Federkiel" },
		Job = { "Teacher of painting", "Lehrer für Malerei" },
		Hello = { "Oh! Violet! I had almost forgotten that I am violet.", "Oh! Violett! Ich hatte fast vergessen, dass ich violett bin." },
		Lines = {
			{ "Somebody knocked over the great inkwell. The ink drank every colour we had.", "Jemand hat das große Tintenfass umgestoßen. Die Tinte hat all unsere Farben getrunken." },
			{ "Two friends, two colours, one thing: that is a duet. It is worth more than twice as much work.", "Zwei Freunde, zwei Farben, ein Ding: Das ist ein Duett. Es bringt mehr, als wenn jeder für sich malt." },
			{ "Yellow bounces, blue flows, red rises. The mixed ones have tricks of their own.", "Gelb federt, Blau fließt, Rot steigt. Und die Mischfarben haben ihre eigenen Tricks." },
			{ "When a place blooms, its stripe of the rainbow comes back. Look north!", "Wenn ein Ort aufblüht, kommt sein Streifen im Regenbogen zurück. Schau nach Norden!" },
		},
		Story = {
			Talk = { "Every thing needs its own colour. The little signs above it tell you which. Try it on the village!", "Jedes Ding braucht seine eigene Farbe. Die kleinen Zeichen darüber verraten dir, welche. Probier es am Dorf aus!" },
			Ten = { "Lovely strokes! A few more, and the houses will remember who lives in them.", "Schöne Striche! Noch ein paar, dann wissen die Häuser wieder, wer in ihnen wohnt." },
			Way = { "Four ways lead out of the village: a bridge of leaves, a stream, a run-up and a very large drum.", "Vier Wege führen aus dem Dorf: eine Blätterbrücke, ein Bach, eine Anlaufbahn und eine sehr große Trommel." },
			Blot = { "The Blots are not wicked. They are only empty. Give them colour and they laugh.", "Die Kleckse sind nicht böse. Sie sind nur leer. Gib ihnen Farbe, dann lachen sie." },
			Page = { "Pages of my sketchbook blew away. They like high places.", "Seiten aus meinem Skizzenbuch sind weggeflogen. Sie mögen hohe Orte." },
			Bloom = { "Paint nearly everything in one place, and the rest will do it by itself.", "Male an einem Ort fast alles an, dann macht der Rest es von selbst." },
			Great = { "Three places in bloom, and the inkwell begins to bubble. Be ready, and do not come alone.", "Wenn drei Orte blühen, fängt das Tintenfass an zu blubbern. Sei bereit, und komm nicht allein." },
		},
	},
	Palette = {
		Name = { "Madame Palette", "Madame Palette" },
		Job = { "Keeper of the Atelier", "Inhaberin des Ateliers" },
		Hello = { "Darling! This red! I am myself again. Come in, come in.", "Schätzchen! Dieses Rot! Ich bin wieder ich. Komm rein, komm rein." },
		Lines = {
			{ "Drops of colour for brushes, parasols and hats. I never take anything else.", "Farbtropfen gegen Pinsel, Schirme und Hüte. Etwas anderes nehme ich nie." },
			{ "A bigger pot means fewer walks. Your feet will thank you.", "Ein größerer Topf heißt weniger laufen. Deine Füße werden es dir danken." },
			{ "That hat was made for you. I say that to everyone, and it is always true.", "Der Hut ist wie für dich gemacht. Das sage ich jedem, und es stimmt immer." },
		},
		Window = "Atelier",
	},
	Crumb = {
		Name = { "Crumb", "Krümel" },
		Job = { "Baker", "Bäcker" },
		Hello = { "Orange again! Now I can tell the carrots from the radishes.", "Wieder orange! Jetzt kann ich Möhren und Radieschen wieder unterscheiden." },
		Lines = {
			{ "Grey bread tastes of pencil. Believe me, I tried all of it.", "Graues Brot schmeckt nach Bleistift. Glaub mir, ich habe alles probiert." },
			{ "I own nineteen hats. This is the one for Tuesdays.", "Ich habe neunzehn Mützen. Das hier ist die für dienstags." },
			{ "A Blot ate my blueberry cake. It said thank you. Can you imagine?", "Ein Klecks hat meinen Blaubeerkuchen gegessen. Er hat Danke gesagt. Stell dir vor!" },
		},
	},
	Pip = {
		Name = { "Pip", "Pip" },
		Job = { "Flies kites", "Lässt Drachen steigen" },
		Hello = { "I am YELLOW! Like a banana! Look at me!", "Ich bin GELB! Wie eine Banane! Guck mal!" },
		Lines = {
			{ "Hold jump in the air and your parasol opens. Then you fly. Well, nearly.", "Halte in der Luft die Sprungtaste, dann geht dein Schirm auf. Dann fliegst du. Na ja, fast." },
			{ "I jumped off the castle once. With a parasol! Mama was not pleased.", "Ich bin mal vom Schloss gesprungen. Mit Schirm! Mama fand es nicht lustig." },
			{ "The big drum behind the castle throws you to the stars. Really!", "Die große Trommel beim Schloss wirft dich bis zu den Sternen. Echt!" },
		},
	},
	Smudge = {
		Name = { "Smudge", "Tapser" },
		Job = { "Looks after Tintlings", "Kümmert sich um Tintlinge" },
		Hello = { "Green! Shh. You will wake them.", "Grün! Pst. Du weckst sie noch auf." },
		Lines = {
			{ "Tintlings hide in things without colour. Paint enough of them and one slips out.", "Tintlinge verstecken sich in grauen Dingen. Male genug davon an, dann schlüpft einer heraus." },
			{ "Each kind likes its own colour. Except four, and nobody knows what those like.", "Jede Art mag ihre eigene Farbe. Bis auf vier, und keiner weiß, was die mögen." },
			{ "Open your sketchbook to choose who walks with you.", "Im Skizzenbuch kannst du aussuchen, wer mit dir geht." },
		},
		Window = "Sketchbook",
	},
	Poppy = {
		Name = { "Poppy", "Mohnblüte" },
		Job = { "Miller of the meadows", "Müllerin der Wiesen" },
		Hello = { "There you are, green! And there I am, too.", "Da bist du ja, Grün! Und da bin ich auch." },
		Lines = {
			{ "My mill grinds wind in the morning and grain in the afternoon.", "Meine Mühle mahlt morgens Wind und nachmittags Korn." },
			{ "The leaf stairs grow when they are green. Yellow and blue, and up you go.", "Die Blättertreppe wächst, wenn sie grün ist. Gelb und Blau, und schon geht es hinauf." },
			{ "Hop from stool to stool. The birds left something up in the nest.", "Hüpf von Pilz zu Pilz. Die Vögel haben oben im Nest etwas liegen lassen." },
		},
	},
	Fold = {
		Name = { "Captain Fold", "Kapitän Falte" },
		Job = { "Knows the bay", "Kennt die Bucht" },
		Hello = { "Blue as the sea! Ahoy, painter!", "Blau wie das Meer! Ahoi, Maler!" },
		Lines = {
			{ "Falling in does not hurt. The sea only washes your brush.", "Hineinfallen tut nicht weh. Das Meer wäscht dir nur den Pinsel aus." },
			{ "The whale has a cold. Paint him blue and stand on his nose when he sneezes.", "Der Wal hat Schnupfen. Mal ihn blau an und stell dich auf ihn, wenn er niest." },
			{ "From the lighthouse you see every place at once. That is why I never go up. Too much choice.", "Vom Leuchtturm siehst du alle Orte auf einmal. Darum gehe ich nie hoch. Zu viel Auswahl." },
		},
	},
	Stitch = {
		Name = { "Stitch", "Stich" },
		Job = { "Sews the hills together", "Näht die Hügel zusammen" },
		Hello = { "Orange thread! At last. I was sewing everything in grey.", "Oranger Faden! Endlich. Ich habe schon alles in Grau genäht." },
		Lines = {
			{ "The stoves blow warm air when they are red. Open your parasol above them.", "Die Öfen pusten warme Luft, wenn sie rot sind. Spann deinen Schirm darüber auf." },
			{ "These hills are one large blanket. Do not pull the loose thread.", "Diese Hügel sind eine einzige große Decke. Zieh nicht am losen Faden." },
			{ "Run over an orange track and do not stop. That is the whole secret.", "Lauf über eine orange Bahn und bleib nicht stehen. Das ist das ganze Geheimnis." },
		},
	},
	Orbit = {
		Name = { "Orbit", "Orbit" },
		Job = { "Counts the stars", "Zählt die Sterne" },
		Hello = { "Violet! The colour between day and night. Thank you.", "Violett! Die Farbe zwischen Tag und Nacht. Danke." },
		Lines = {
			{ "Near a violet moon lamp everything weighs less. Me too. I checked.", "Neben einer violetten Mondlampe wiegt alles weniger. Ich auch. Ich habe nachgewogen." },
			{ "I have counted four thousand and eleven stars. Then I sneezed.", "Ich hatte viertausendundelf Sterne gezählt. Dann musste ich niesen." },
			{ "From here the land looks like a picture somebody forgot to finish. Shall we?", "Von hier oben sieht das Land aus wie ein Bild, das jemand nicht fertig gemalt hat. Wollen wir?" },
		},
	},
}

return Villagers
