--!strict
--[[
	Districts
	The five places of Tintania. Center and Radius decide where a player is; Band is the
	stripe of the rainbow that lights up when the district blooms.
]]
export type District = {
	Name: { string },
	Text: { string },
	Center: Vector3,
	Radius: number,
	Band: string, -- a hue
	Landmark: { string },
	Icon: string,
}

local V = Vector3.new

local Districts = {}

Districts.Order = { "Village", "Meadow", "Bay", "Hills", "Isles" }

-- Who brings back which stripe of the rainbow, from red to violet. "Great" is the Great Blot.
Districts.Bands = { "Village", "Hills", "Great", "Meadow", "Bay", "Isles" }

Districts.List = {
	Village = {
		Name = { "Inkwell Village", "Tintenfass-Dorf" },
		Text = { "Where every picture begins.", "Hier fängt jedes Bild an." },
		Center = V(0, 10, 0),
		Radius = 140,
		Band = "Red",
		Landmark = { "Pencil Castle", "Stiftschloss" },
		Icon = "Crown",
	},
	Meadow = {
		Name = { "Petal Meadows", "Blütenwiesen" },
		Text = { "The flowers are taller than the houses.", "Hier sind die Blumen höher als die Häuser." },
		Center = V(-300, 10, 24),
		Radius = 150,
		Band = "Green",
		Landmark = { "Sunflower Mill", "Sonnenblumenmühle" },
		Icon = "Flower",
	},
	Bay = {
		Name = { "Ripple Bay", "Wellenbucht" },
		Text = { "Folded boats and a whale with a cold.", "Gefaltete Boote und ein Wal mit Schnupfen." },
		Center = V(4, 5, 322),
		Radius = 165,
		Band = "Blue",
		Landmark = { "Striped Lighthouse", "Ringel-Leuchtturm" },
		Icon = "Drop",
	},
	Hills = {
		Name = { "Ember Hills", "Glut-Hügel" },
		Text = { "Warm wind and things that fly.", "Warmer Wind und Dinge, die fliegen." },
		Center = V(294, 10, 8),
		Radius = 140,
		Band = "Orange",
		Landmark = { "Grand Balloon", "Großer Ballon" },
		Icon = "Plane",
	},
	Isles = {
		Name = { "Starlight Isles", "Sternenlicht-Inseln" },
		Text = { "So high up that the sky needs watering.", "So weit oben, dass man den Himmel gießen muss." },
		Center = V(4, 80, -322),
		Radius = 160,
		Band = "Violet",
		Landmark = { "Observatory", "Sternwarte" },
		Icon = "Star",
	},
} :: { [string]: District }

-- The district a position belongs to: the one whose middle is nearest for its size
function Districts.at(position: Vector3): string
	local best, closest = "Village", math.huge
	for name, district in Districts.List do
		local dx, dz = position.X - district.Center.X, position.Z - district.Center.Z
		local share = math.sqrt(dx * dx + dz * dz) / district.Radius
		if share < closest then
			best, closest = name, share
		end
	end
	return best
end

return Districts
