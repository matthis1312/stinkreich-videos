--!nonstrict
--[[
	Passives
	Effects of legendary gear (ItemConfig.Passives) and of the awakened forms. Anything a
	passive does goes through CombatService.damage with Proc = false, so passives never
	trigger one another.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local Targets = require(script.Parent.Targets)

local Passives = {}

local Combat: any = nil
local random = Random.new()

local function show(state: any, effect: string, position: Vector3, extra: any?)
	Net.fireNear(position, 240, "AbilityCast", nil, { Effect = effect, Caster = state.Player, Position = position, Extra = extra })
end

local function ready(state: any, name: string, seconds: number): boolean
	state.PassiveReady = state.PassiveReady or {}
	local now = os.clock()
	if now < (state.PassiveReady[name] or 0) then
		return false
	end
	state.PassiveReady[name] = now + seconds
	return true
end

-- Additive damage bonus from passives that change with the situation.
function Passives.bonus(state: any, stats: any, target: any): number
	local bonus = 0
	local passives = stats.Passives
	if passives.Execution and target.Health < target.MaxHealth / 3 then
		bonus += 0.35
	end
	if passives.Devour then
		bonus += 0.4 * (1 - state.Health / state.MaxHealth)
	end
	return bonus
end

function Passives.afterHit(state: any, stats: any, target: any, hit: any)
	local passives = stats.Passives
	local player = state.Player
	local position = Targets.center(target)

	if passives.SolarEdge and hit.Attack then
		state.SolarCount = (state.SolarCount or 0) + 1
		if state.SolarCount >= 5 then
			state.SolarCount = 0
			show(state, "SolarEdge", position)
			Combat.blast(player, target.Root.Position, 13, { Multiplier = 0.9, Source = "Passive", Stagger = 10, Proc = false })
		end
	end
	if passives.Eclipse and hit.Killed then
		Combat.heal(player, state.MaxHealth * 0.06)
	end
	if passives.Quake and hit.Heavy and hit.Attack and ready(state, "Quake", 1.2) then
		show(state, "Quake", target.Root.Position)
		Combat.blast(player, target.Root.Position, 15, { Multiplier = 1.1, Source = "Passive", Stagger = 22, Proc = false }, target)
	end
	if hit.Critical and passives.Bloom and random:NextNumber() < 0.35 and ready(state, "Bloom", 0.6) then
		show(state, "Bloom", position)
		Combat.blast(player, target.Root.Position, 11, { Multiplier = 0.7, Source = "Passive", NoCrit = true, Proc = false }, target)
	end
	if hit.Critical and passives.Stormcall and ready(state, "Stormcall", 0.8) then
		show(state, "Stormcall", target.Root.Position)
		task.delay(0.12, function()
			Combat.damage(player, target, { Multiplier = 0.9, Source = "Passive", NoCrit = true, Stagger = 12, Proc = false })
		end)
	end

	-- Storm Incarnate: every third blow jumps to someone else
	local form = state.Form
	local chain = form and FormConfig.Forms[form.Id].Chain
	if chain and hit.Attack then
		form.Blows += 1
		if form.Blows >= chain.Every then
			form.Blows = 0
			local other = Targets.nearest(target.Root.Position, chain.Range, { [target] = true })
			if other then
				show(state, "ChainArc", position, Targets.center(other))
				Combat.damage(player, other, { Multiplier = chain.Damage, Source = "Passive", Stagger = 8, Proc = false })
			end
		end
	end
	-- Thunder Awakening puts lightning into every strike
	if hit.Attack and Combat.hasBuff(player, "ThunderCrown") and ready(state, "Crown", 0.25) then
		show(state, "ChainArc", position + Vector3.new(0, 24, 0), position)
		Combat.damage(player, target, { Multiplier = 0.35, Source = "Passive", NoCrit = true, Proc = false })
	end
end

function Passives.perfectDodge(state: any)
	local stats = state.Player and Combat.statsOf(state.Player)
	if stats and stats.Passives.Eclipse then
		show(state, "TotalityBurst", state.Root.Position)
		Combat.blast(state.Player, state.Root.Position, 16, { Multiplier = 1.6, Source = "Passive", Stagger = 30, Proc = false })
	end
	local crown = Combat.hasBuff(state.Player, "ThunderCrown")
	if crown and crown.Clap then
		show(state, "ThunderClap", state.Root.Position)
		Combat.blast(state.Player, state.Root.Position, 14, { Multiplier = 1.2, Source = "Passive", Stagger = 24, Proc = false })
	end
end

function Passives.dodge(state: any, stats: any, direction: Vector3)
	if stats.Passives.Featherfall and ready(state, "Featherfall", 1.5) then
		local position = state.Root.Position
		show(state, "Featherfall", position, direction)
		task.delay(0.3, function()
			Combat.blast(state.Player, position, 9, { Multiplier = 0.8, Source = "Passive", Proc = false })
		end)
	end
end

-- Called by AbilityService after every successful cast.
function Passives.cast(state: any, stats: any)
	if stats.Passives.Starlight and ready(state, "Starlight", 1) then
		show(state, "Starlight", state.Root.Position)
		for _, ally in Combat.alliesNear(state.Player, state.Root.Position, 40) do
			local allyState = Combat.state(ally)
			Combat.heal(ally, allyState.MaxHealth * 0.04)
		end
	end
end

function Passives.Init(combat: any)
	Combat = combat
end

return Passives
