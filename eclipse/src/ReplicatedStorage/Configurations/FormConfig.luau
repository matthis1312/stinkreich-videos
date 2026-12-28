--!strict
--[[
	FormConfig
	Awakened forms. Fighting fills the Awakening meter; at 100 the player may transform.
	The form of the player's own school wakes after the first boss, the others follow.
]]

local rgb = Color3.fromRGB

local FormConfig = {}

FormConfig.Duration = 20
FormConfig.CastTime = 1.5
FormConfig.DamageBonus = 0.25
FormConfig.SpeedBonus = 0.15

FormConfig.Order = { "UmbralSovereign", "PhoenixAscendant", "StormIncarnate", "CelestialArbiter" }

FormConfig.Forms = {
	UmbralSovereign = {
		Id = "UmbralSovereign",
		Name = "Umbral Sovereign",
		School = "Shadow",
		Description = "The dark kneels. Attacks restore 4% of the damage dealt as Health.",
		Unlock = "Defeat Aldric as a Shadow adept, or Gorrath.",
		Source = "Gorrath",
		Stats = { Lifesteal = 0.04 },
		Primary = rgb(150, 70, 255),
		Secondary = rgb(24, 10, 40),
		Crown = "Horns",
		Wings = "Tatters",
	},
	PhoenixAscendant = {
		Id = "PhoenixAscendant",
		Name = "Phoenix Ascendant",
		School = "Flame",
		Description = "Everything near you burns, except what you love.",
		Unlock = "Defeat Aldric as a Flame adept, or Cernwyn.",
		Source = "Cernwyn",
		Aura = { Radius = 14, Damage = 0.22, Interval = 0.8 },
		Stats = {},
		Primary = rgb(255, 128, 44),
		Secondary = rgb(255, 224, 150),
		Crown = "Flame",
		Wings = "Fire",
	},
	StormIncarnate = {
		Id = "StormIncarnate",
		Name = "Storm Incarnate",
		School = "Lightning",
		Description = "Every third blow arcs to another enemy.",
		Unlock = "Defeat Aldric as a Lightning adept, or Seraphine.",
		Source = "Seraphine",
		Chain = { Every = 3, Damage = 0.6, Range = 22 },
		Stats = { AttackSpeed = 0.12 },
		Primary = rgb(120, 206, 255),
		Secondary = rgb(240, 252, 255),
		Crown = "Bolts",
		Wings = "Arcs",
	},
	CelestialArbiter = {
		Id = "CelestialArbiter",
		Name = "Celestial Arbiter",
		School = "Arcane",
		Description = "Energy returns three times as fast, and abilities strike 15% harder.",
		Unlock = "Defeat Aldric as an Arcane adept, or Nhal.",
		Source = "Nhal",
		Stats = { AbilityPower = 0.15, EnergyRegenMul = 3 },
		Primary = rgb(130, 150, 255),
		Secondary = rgb(255, 220, 130),
		Crown = "Halo",
		Wings = "Stars",
	},
} :: { [string]: any }

function FormConfig.forSchool(school: string): string?
	for id, form in FormConfig.Forms do
		if form.School == school then
			return id
		end
	end
	return nil
end

return FormConfig
