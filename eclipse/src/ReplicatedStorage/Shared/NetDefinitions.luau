--!strict
--[[
	NetDefinitions
	The complete network surface of the game. If a remote is not listed here it does not
	exist. `Rate`/`Burst` feed a per-player token bucket; `Args` are checked before a
	handler runs, so service code can assume well-formed input (but must still check
	permission, cooldowns, range and ownership).
]]

local V = require(script.Parent.Parent.Modules.Validate)

export type ClientRemote = { Rate: number, Burst: number, Args: { V.Validator } }

local ClientToServer: { [string]: ClientRemote } = {
	-- Session
	ClientReady = { Rate = 0.5, Burst = 2, Args = {} },
	RequestSpawn = { Rate = 1, Burst = 3, Args = { V.optional(V.id) } },
	Respawn = { Rate = 1, Burst = 3, Args = {} },
	SaveSettings = { Rate = 1, Burst = 6, Args = {
		function(value)
			return type(value) == "table"
		end,
	} },
	SkipCinematic = { Rate = 2, Burst = 4, Args = {} },

	-- Combat
	-- A swing is announced when it starts and claims its hits when the blade connects. The
	-- server checks that the claim matches the swing's timing, reach and arc.
	Attack = {
		Rate = 9,
		Burst = 12,
		Args = { V.oneOf({ "Light", "Heavy", "Air", "Plunge", "Dash" }), V.integer(1, 8), V.number(-10, 10) },
	},
	AttackHit = { Rate = 9, Burst = 14, Args = { V.array(V.id, 14), V.number(-10, 10) } },
	Dodge = { Rate = 3, Burst = 4, Args = { V.direction, V.oneOf({ "Dodge", "Dash" }) } },
	Block = { Rate = 8, Burst = 10, Args = { V.boolean } },
	CastAbility = { Rate = 5, Burst = 8, Args = { V.id, V.position, V.direction, V.optional(V.id) } },
	Transform = { Rate = 1, Burst = 2, Args = {} },
	UseFlask = { Rate = 2, Burst = 3, Args = {} },

	-- Character
	Equip = { Rate = 5, Burst = 10, Args = { V.id } },
	Unequip = { Rate = 5, Burst = 10, Args = { V.oneOf({ "Weapon", "Armor", "Relic" }) } },
	UpgradeItem = { Rate = 4, Burst = 8, Args = { V.id } },
	Salvage = { Rate = 2, Burst = 5, Args = { V.array(V.id, 60) } },
	LockItem = { Rate = 5, Burst = 10, Args = { V.id } },
	SpendAttribute = {
		Rate = 8,
		Burst = 20,
		Args = {
			V.oneOf({ "Strength", "Defense", "Agility", "Energy", "CritPower" }),
			V.integer(1, 50),
		},
	},
	Respec = { Rate = 0.5, Burst = 2, Args = {} },
	SeenItems = { Rate = 1, Burst = 4, Args = {} },
	UpgradeAbility = { Rate = 4, Burst = 8, Args = { V.id } },
	SetHotbar = { Rate = 6, Burst = 12, Args = { V.integer(1, 4), V.optional(V.id) } },
	SelectForm = { Rate = 2, Burst = 4, Args = { V.id } },
	SetTitle = { Rate = 2, Burst = 4, Args = { V.optional(V.id) } },

	-- World and quests
	QuestAction = { Rate = 4, Burst = 8, Args = { V.oneOf({ "Track", "Abandon" }), V.id } },
	DialogueChoice = { Rate = 5, Burst = 10, Args = { V.id, V.id, V.integer(1, 8) } },
	DialogueClose = { Rate = 4, Burst = 8, Args = {} },
	FastTravel = { Rate = 0.5, Burst = 2, Args = { V.id } },
	ShopBuy = { Rate = 5, Burst = 10, Args = { V.id, V.id } },

	-- Party
	PartyInvite = { Rate = 1, Burst = 5, Args = { V.integer(-100, 2 ^ 53) } },
	PartyRespond = { Rate = 2, Burst = 5, Args = { V.id, V.boolean } },
	PartyLeave = { Rate = 1, Burst = 3, Args = {} },
	PartyKick = { Rate = 1, Burst = 3, Args = { V.integer(-100, 2 ^ 53) } },
}

-- Reliable, ordered server -> client events.
local ServerToClient = {
	"Profile", -- full saved profile, once per session
	"Patch", -- { { path, value }, ... } incremental profile updates
	"Stats", -- derived stats
	"PlayerAction", -- another player's attack / dodge / block
	"Hurt", -- this player was hit, blocked, parried or dodged perfectly
	"Hazard", -- a telegraphed area, projectile, ring or beam
	"HazardEnd", -- a projectile hit something or a hazard was cancelled
	"AbilityCast", -- confirmed ability cast to visualise
	"AbilityRejected", -- the caster predicted something the server refused
	"EnemyAction", -- enemy attack, stagger, death
	"BossEvent", -- boss intro, phase, pattern telegraphs, defeat
	"Notify", -- toasts, banners, achievements
	"LevelUp",
	"Loot",
	"Died",
	"Dialogue",
	"Shop",
	"Cinematic",
	"PartyState",
	"PartyInvited",
	"WorldEvent",
	"Teleported",
	"QuestEvent",
}

-- Fire-and-forget events; losing one is harmless.
local Unreliable = {
	"CombatFeedback", -- batched hits for damage numbers and impact effects
}

return {
	ClientToServer = ClientToServer,
	ServerToClient = ServerToClient,
	Unreliable = Unreliable,
}
