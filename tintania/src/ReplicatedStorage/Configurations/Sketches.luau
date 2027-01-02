--!strict
--[[
	Sketches
	The twenty torn pages of Quill's sketchbook, by district. Id is what world/districts
	gives them; the hint is what the sketchbook shows until a page is found.
]]
export type Sketch = { Id: string, Icon: string, Name: { string }, Hint: { string } }

local Sketches: { [string]: { Sketch } } = {
	Village = {
		{ Id = "Village_1", Icon = "Drop", Name = { "The Ring of Ink", "Der Tintenring" }, Hint = { "Up on the great inkwell", "Oben auf dem großen Tintenfass" } },
		{ Id = "Village_2", Icon = "Sun", Name = { "Above the Roofs", "Über den Dächern" }, Hint = { "On a roof beside the drum", "Auf einem Dach neben der Trommel" } },
		{ Id = "Village_3", Icon = "Parasol", Name = { "Warm Wind", "Warmer Wind" }, Hint = { "Where the warm air ends", "Wo die warme Luft aufhört" } },
		{ Id = "Village_4", Icon = "Crown", Name = { "The Back Door", "Die Hintertür" }, Hint = { "Behind the castle", "Hinter dem Schloss" } },
	},
	Meadow = {
		{ Id = "Meadow_1", Icon = "Flower", Name = { "Poppy's Mill", "Mohnblütes Mühle" }, Hint = { "Behind the mill, up the leaves", "Hinter der Mühle, die Blätter hinauf" } },
		{ Id = "Meadow_2", Icon = "Heart", Name = { "The Nest", "Das Nest" }, Hint = { "The birds have it", "Die Vögel haben sie" } },
		{ Id = "Meadow_3", Icon = "Step", Name = { "One High Hop", "Ein hoher Hüpfer" }, Hint = { "Above a mushroom on its own", "Über einem Pilz, der allein steht" } },
		{ Id = "Meadow_4", Icon = "Sun", Name = { "The Last Flower", "Die letzte Blume" }, Hint = { "Where the meadow ends", "Wo die Wiese aufhört" } },
	},
	Bay = {
		{ Id = "Bay_1", Icon = "Star", Name = { "The Lamp Room", "Beim Leuchtfeuer" }, Hint = { "Up at the lighthouse", "Oben am Leuchtturm" } },
		{ Id = "Bay_2", Icon = "Hat", Name = { "The Beach Hut", "Die Strandhütte" }, Hint = { "Over a hut on the beach", "Über einer Hütte am Strand" } },
		{ Id = "Bay_3", Icon = "Map", Name = { "The Far Palm", "Die ferne Palme" }, Hint = { "On the last little island", "Auf der letzten kleinen Insel" } },
		{ Id = "Bay_4", Icon = "Drop", Name = { "Bless You", "Gesundheit" }, Hint = { "Somebody sneezed it away", "Jemand hat sie weggeniest" } },
	},
	Hills = {
		{ Id = "Hills_1", Icon = "Plane", Name = { "The Kite", "Der Drachen" }, Hint = { "Where the kite flies", "Wo der Drachen fliegt" } },
		{ Id = "Hills_2", Icon = "Spark", Name = { "Passing Balloon", "Ballon im Vorbeiflug" }, Hint = { "Beside a small balloon", "Neben einem kleinen Ballon" } },
		{ Id = "Hills_3", Icon = "Target", Name = { "The Last Tent", "Das letzte Zelt" }, Hint = { "Where the blanket ends", "Wo die Decke aufhört" } },
		{ Id = "Hills_4", Icon = "Crown", Name = { "Top of the World", "Ganz oben" }, Hint = { "On top of the grand balloon", "Oben auf dem großen Ballon" } },
	},
	Isles = {
		{ Id = "Isles_1", Icon = "Stars", Name = { "The Cloud Snail", "Die Wolkenschnecke" }, Hint = { "On the isle of the spiral cloud", "Auf der Insel mit der Wolkenspirale" } },
		{ Id = "Isles_2", Icon = "Target", Name = { "A Small Planet", "Ein kleiner Planet" }, Hint = { "A planet keeps watch over it", "Ein Planet passt darauf auf" } },
		{ Id = "Isles_3", Icon = "Star", Name = { "Orbit's Dome", "Orbits Kuppel" }, Hint = { "On the roof of the observatory", "Auf dem Dach der Sternwarte" } },
		{ Id = "Isles_4", Icon = "Spark", Name = { "Nearly the Moon", "Fast am Mond" }, Hint = { "High above the first isle", "Hoch über der ersten Insel" } },
	},
}

return Sketches
