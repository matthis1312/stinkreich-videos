--!nonstrict
--[[
	CombatService
	Server truth for everything that happens in a fight: the health, energy and state of
	each player, whether a swing or dodge was legal, how much damage a blow does, and what
	happens to a player when something hits them.

	Clients predict and animate; they never send numbers. A swing is announced when it
	starts and names the targets it touched when the blade connects. Cadence, combo order,
	timing window, reach, arc and line of sight are all checked against CombatConfig.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage.Configurations.CombatConfig)
local DamageMath = require(ReplicatedStorage.Shared.DamageMath)
local EnemyConfig = require(ReplicatedStorage.Configurations.EnemyConfig)
local EventBus = require(ServerScriptService.EventBus)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Hazards = require(script.Hazards)
local Net = require(ReplicatedStorage.Modules.Net)
local Passives = require(script.Passives)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local Services = require(ServerScriptService.Services)
local Shapes = require(script.Shapes)
local Targets = require(script.Targets)

local CombatService = {}
CombatService.Hazards = Hazards
CombatService.Targets = Targets
CombatService.Shapes = Shapes

local GRACE = 0.1 -- lag allowance when judging dodges and parries
local SIGHT = 240

local random = Random.new()

export type State = { [string]: any }
local states: { [Player]: State } = {}

local FLAG = { Crit = 1, Heavy = 2, Kill = 4, Tick = 8, Ability = 16, Immune = 32 }

local function clock(): number
	return os.clock()
end

--------------------------------------------------------------------------------
-- STATE
--------------------------------------------------------------------------------
local function newState(player: Player): State
	return {
		Player = player,
		Alive = false,
		Health = 1,
		MaxHealth = 1,
		Energy = 0,
		MaxEnergy = 100,
		Shield = 0,
		ShieldUntil = 0,
		Awakening = 0,
		Flasks = ProgressionConfig.FlaskBaseCharges,
		FlaskReady = 0,
		Swing = nil,
		Combo = 0,
		ComboExpires = 0,
		NextAttack = 0,
		DodgeStart = -10,
		DodgeKind = "Dodge",
		DodgeReady = 0,
		DashReady = 0,
		PerfectUsed = false,
		InvulnerableUntil = 0,
		Blocking = false,
		BlockStart = -10,
		StunUntil = 0,
		LockUntil = 0,
		CombatUntil = 0,
		Cooldowns = {},
		Buffs = {},
		Form = nil,
		DiedAt = 0,
		Hits = 0,
	}
end

function CombatService.state(player: Player): State?
	return states[player]
end

local function living(player: Player): State?
	local state = states[player]
	return if state and state.Alive and state.Root and state.Root.Parent then state else nil
end
CombatService.living = living

-- The player's root part, if they can be targeted right now.
function CombatService.rootOf(player: Player): BasePart?
	local state = living(player)
	return if state and not state.Hidden then state.Root else nil
end

function CombatService.isBusy(player: Player): boolean
	local state = states[player]
	if not state or not state.Alive then
		return true
	end
	local now = clock()
	return now < state.LockUntil or now < state.StunUntil or (state.Swing ~= nil and now < state.NextAttack)
end

function CombatService.inCombat(player: Player): boolean
	local state = states[player]
	return state ~= nil and clock() < state.CombatUntil
end

local function publish(state: State, full: boolean?)
	local player = state.Player
	local function put(name: string, value: any)
		if state["_" .. name] ~= value or full then
			state["_" .. name] = value
			player:SetAttribute(name, value)
		end
	end
	put("Health", math.ceil(state.Health))
	put("MaxHealth", state.MaxHealth)
	put("Energy", math.floor(state.Energy))
	put("MaxEnergy", state.MaxEnergy)
	put("Shield", math.ceil(state.Shield))
	put("Awakening", math.floor(state.Awakening))
	put("Flasks", state.Flasks)
	put("MaxFlasks", state.MaxFlasks)
	put("InCombat", clock() < state.CombatUntil)
end

local function maxFlasks(player: Player): number
	local data = Services.PlayerData.data(player)
	return ProgressionConfig.FlaskBaseCharges + (if data then data.FlaskBonus else 0)
end

-- Called by ProgressionService whenever stats change. Keeps the health fraction.
function CombatService.applyStats(player: Player, stats: any)
	local state = states[player]
	if not state then
		return
	end
	local fraction = state.Health / state.MaxHealth
	state.MaxHealth = stats.MaxHealth
	state.MaxEnergy = stats.MaxEnergy
	if state.Alive then
		state.Health = math.clamp(state.MaxHealth * fraction, 1, state.MaxHealth)
	end
	state.Energy = math.min(state.Energy, state.MaxEnergy)
	publish(state)
end

-- Stat tables of every active buff and form, for StatMath.
function CombatService.bonuses(player: Player): { any }
	local list = {}
	local state = states[player]
	if state then
		for _, buff in state.Buffs do
			if buff.Stats then
				table.insert(list, buff.Stats)
			end
		end
		if state.Form then
			table.insert(list, FormConfig.Forms[state.Form.Id].Stats)
			table.insert(list, { DamageBonus = FormConfig.DamageBonus, MoveSpeed = FormConfig.SpeedBonus })
		end
	end
	return list
end

function CombatService.restore(player: Player)
	local state = states[player]
	if state and state.Alive then
		state.Health = state.MaxHealth
		state.Energy = state.MaxEnergy
		publish(state)
	end
end

function CombatService.refillFlasks(player: Player)
	local state = states[player]
	if state then
		state.MaxFlasks = maxFlasks(player)
		state.Flasks = state.MaxFlasks
		publish(state)
	end
end

--------------------------------------------------------------------------------
-- BUFFS, HEALING, SHIELDS
--------------------------------------------------------------------------------
-- buff = { Stats?, Data?, OnEnd? }. Re-applying replaces the running one.
function CombatService.buff(player: Player, name: string, seconds: number, buff: any?)
	local state = living(player)
	if not state then
		return
	end
	local entry = buff or {}
	entry.Until = clock() + seconds
	state.Buffs[name] = entry
	Net.fire(player, "PlayerAction", player, "Buff", name, seconds)
	if entry.Stats then
		Services.ProgressionService.refresh(player)
	end
end

function CombatService.hasBuff(player: Player, name: string): any
	local state = states[player]
	local buff = state and state.Buffs[name]
	return if buff and clock() < buff.Until then buff else nil
end

local function endBuff(state: State, name: string)
	local buff = state.Buffs[name]
	if not buff then
		return
	end
	state.Buffs[name] = nil
	if buff.Stats then
		Services.ProgressionService.refresh(state.Player)
	end
	if buff.OnEnd then
		task.spawn(buff.OnEnd)
	end
end
function CombatService.endBuff(player: Player, name: string)
	local state = states[player]
	if state then
		endBuff(state, name)
	end
end

function CombatService.heal(player: Player, amount: number, quiet: boolean?): number
	local state = living(player)
	if not state then
		return 0
	end
	local healed = math.min(amount, state.MaxHealth - state.Health)
	if healed > 0 then
		state.Health += healed
		if not quiet then
			Net.fire(player, "Hurt", { Kind = "Heal", Amount = math.floor(healed + 0.5) })
		end
		publish(state)
	end
	return healed
end

function CombatService.shield(player: Player, amount: number, seconds: number)
	local state = living(player)
	if state then
		state.Shield = math.max(state.Shield, amount)
		state.ShieldUntil = clock() + seconds
		publish(state)
	end
end

function CombatService.giveEnergy(player: Player, amount: number)
	local state = living(player)
	if state then
		state.Energy = math.clamp(state.Energy + amount, 0, state.MaxEnergy)
	end
end

function CombatService.giveAwakening(state: State, amount: number)
	if not state.Form then
		state.Awakening = math.clamp(state.Awakening + amount, 0, CombatConfig.Awakening.Max)
	end
end

function CombatService.lock(player: Player, seconds: number)
	local state = states[player]
	if state then
		state.LockUntil = math.max(state.LockUntil, clock() + seconds)
	end
end

function CombatService.invulnerable(player: Player, seconds: number)
	local state = states[player]
	if state then
		state.InvulnerableUntil = math.max(state.InvulnerableUntil, clock() + seconds)
	end
end

local function engage(state: State)
	state.CombatUntil = clock() + CombatConfig.InCombatDuration
end

--------------------------------------------------------------------------------
-- FEEDBACK: hits are collected and sent once per frame
--------------------------------------------------------------------------------
local feedback: { [Player]: { any } } = {}

local function report(player: Player, target: any, amount: number, flags: number)
	local list = feedback[player]
	if not list then
		list = {}
		feedback[player] = list
	end
	table.insert(list, { target.Id, amount, flags })
end

local function flushFeedback()
	if next(feedback) == nil then
		return
	end
	for player, list in feedback do
		local state = states[player]
		if state and state.Root then
			for first = 1, #list, 14 do
				local slice = table.move(list, first, math.min(first + 13, #list), 1, {})
				Net.fireNear(state.Root.Position, SIGHT, "CombatFeedback", nil, player.UserId, slice)
			end
		end
	end
	table.clear(feedback)
end

--------------------------------------------------------------------------------
-- DAMAGE TO ENEMIES
--------------------------------------------------------------------------------
--[[
	spec: Multiplier, Source ("Attack" | "Ability" | "Passive" | "Status"), Stagger, Bonus,
	      ForceCrit, NoCrit, Heavy, Knockback (direction * strength), Proc = false to stop
	      passives from triggering passives
	Returns the damage dealt and whether it was critical.
]]
function CombatService.damage(player: Player, target: any, spec: any): (number, boolean)
	local state = states[player]
	if not state or not target or not target.Alive then
		return 0, false
	end
	if target.Invulnerable then
		report(player, target, 0, FLAG.Immune)
		return 0, false
	end
	local stats = Services.ProgressionService.stats(player)
	if not stats then
		return 0, false
	end
	local attack = spec.Source == "Attack"
	local bonus = (stats.DamageBonus or 0) + (spec.Bonus or 0) + Passives.bonus(state, stats, target)
	if attack and CombatService.hasBuff(player, "Perfect") then
		bonus += CombatConfig.Dodge.PerfectBuffDamage
	end
	if target.Kind == "Boss" then
		bonus += stats.BossDamage or 0
	end
	local multiplier = spec.Multiplier
	if spec.Source == "Ability" then
		multiplier *= stats.AbilityPower
	end
	local guaranteed = spec.ForceCrit
	if attack and not guaranteed and CombatService.hasBuff(player, "Ambush") then
		guaranteed = true
		endBuff(state, "Ambush")
	end
	local amount, critical = DamageMath.roll({
		Attack = stats.Attack,
		Multiplier = multiplier,
		AttackerLevel = stats.Level,
		Defense = target.Defense,
		DefenderLevel = target.Level,
		Bonus = bonus,
		CritChance = if spec.NoCrit then 0 else stats.CritChance,
		CritDamage = stats.CritDamage,
		ForceCrit = guaranteed,
		Taken = target.Taken * (if target.Staggering then CombatConfig.StaggerDamage else 1),
	}, random)

	local dealt = math.min(amount, target.Health)
	target.Health -= dealt
	target.Contributors[player] = (target.Contributors[player] or 0) + dealt
	local killed = target.Health <= 0

	local flags = (if critical then FLAG.Crit else 0)
		+ (if spec.Heavy then FLAG.Heavy else 0)
		+ (if killed then FLAG.Kill else 0)
		+ (if spec.Source == "Status" then FLAG.Tick else 0)
		+ (if spec.Source == "Ability" then FLAG.Ability else 0)
	report(player, target, amount, flags)
	engage(state)

	-- What the attacker gets out of it
	if spec.Source ~= "Status" then
		local foe = EnemyConfig.healthAt(168, target.Level)
		CombatService.giveAwakening(state, CombatConfig.Awakening.PerFoe * dealt / foe * (if target.Kind == "Boss" then CombatConfig.Awakening.BossFactor else 1))
	end
	if stats.Lifesteal > 0 and spec.Source ~= "Status" then
		-- Capped per blow so that wide abilities do not refill everything at once
		CombatService.heal(player, math.min(dealt * stats.Lifesteal, state.MaxHealth * 0.05), true)
	end
	if critical then
		EventBus.CriticalHit:Fire(player)
	end

	if killed then
		target.Alive = false
		target.Killed(target, player)
	else
		if spec.Stagger and not target.Staggering then
			target.Poise -= spec.Stagger
			if target.Poise <= 0 then
				target.Poise = target.MaxPoise
				target.Staggered(target)
			end
		end
		target.Damaged(target, player, dealt, spec)
	end
	if spec.Proc ~= false and spec.Source ~= "Status" then
		Passives.afterHit(state, stats, target, { Critical = critical, Killed = killed, Heavy = spec.Heavy, Attack = attack, Amount = dealt })
	end
	return dealt, critical
end

-- Damages every target in a radius; returns the targets struck.
function CombatService.blast(player: Player, position: Vector3, radius: number, spec: any, exclude: any?): { any }
	local struck = {}
	for _, target in Targets.inRadius(position, radius) do
		if target ~= exclude then
			table.insert(struck, target)
			CombatService.damage(player, target, spec)
		end
	end
	return struck
end

--------------------------------------------------------------------------------
-- STATUS EFFECTS ON ENEMIES
--------------------------------------------------------------------------------
function CombatService.burn(player: Player, target: any, multiplier: number, seconds: number)
	if target.Alive then
		target.Statuses.Burn = { Until = clock() + seconds, Next = clock() + 0.5, Multiplier = multiplier, Player = player }
		target.Root:SetAttribute("Burn", true)
	end
end

function CombatService.slow(target: any, amount: number, seconds: number)
	if target.Alive then
		target.Statuses.Slow = { Until = clock() + seconds, Amount = if target.Kind == "Boss" then amount * 0.35 else amount }
		target.Root:SetAttribute("Slow", true)
	end
end

-- Bosses cannot be stunned; it costs them their footing instead.
function CombatService.stun(target: any, seconds: number, kind: string?)
	if not target.Alive then
		return
	end
	if target.Kind == "Boss" then
		target.Poise -= 30 * seconds
	else
		target.Statuses.Stun = { Until = clock() + seconds }
		target.Root:SetAttribute("Stun", kind or "Stun")
		if target.Interrupt then
			target.Interrupt(target)
		end
	end
end

function CombatService.isStunned(target: any): boolean
	local stun = target.Statuses.Stun
	return stun ~= nil and clock() < stun.Until
end

function CombatService.speedFactor(target: any): number
	local slow = target.Statuses.Slow
	return if slow and clock() < slow.Until then 1 - slow.Amount else 1
end

local function stepStatuses(now: number)
	for _, target in Targets.All do
		local statuses = target.Statuses
		if next(statuses) then
			local burn = statuses.Burn
			if burn and target.Alive and now >= burn.Next then
				burn.Next += 0.5
				CombatService.damage(burn.Player, target, { Multiplier = burn.Multiplier, Source = "Status", NoCrit = true })
			end
			for name, status in statuses do
				if now >= status.Until or not target.Alive then
					statuses[name] = nil
					if target.Root.Parent then
						target.Root:SetAttribute(name, nil)
					end
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- DAMAGE TO PLAYERS
--------------------------------------------------------------------------------
local function die(state: State, source: any)
	local player = state.Player
	state.Alive = false
	state.Health = 0
	state.Swing = nil
	state.Blocking = false
	state.DiedAt = clock()
	state.Shield = 0
	for name in state.Buffs do
		state.Buffs[name] = nil
	end
	state.Form = nil
	player:SetAttribute("Form", nil)
	player:SetAttribute("Dead", true)
	publish(state)
	local name = source and source.Name
	Net.fire(player, "Died", { Killer = name, Wait = 2.2 })
	Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", player, player, "Death")
	EventBus.Died:Fire(player)
end

-- The body itself is gone (fell out of the world, reset): counts as a death.
function CombatService.fell(player: Player)
	local state = states[player]
	if state and state.Alive then
		die(state, nil)
	end
end

--[[
	blow: Attack, Multiplier, Level, Source, From, Knockback, Unblockable, Tick, Parryable,
	      Shake, Pure (fraction of maximum health, ignores defense)
	Returns "Hit", "Blocked", "Parried", "Dodged", "Killed" or nil when nothing happened.
]]
function CombatService.hurt(player: Player, blow: any): string?
	local state = living(player)
	if not state or state.Hidden then
		return nil
	end
	local now = clock()
	local source = blow.Source

	-- Dodged? The last quarter second before impact makes it perfect.
	local sinceDodge = now - state.DodgeStart
	local window = if state.DodgeKind == "Dodge" then CombatConfig.Dodge.Invulnerable else CombatConfig.Dash.Invulnerable
	if not blow.Pure and sinceDodge <= window + GRACE then
		if state.DodgeKind == "Dodge" and not state.PerfectUsed and not blow.Tick and sinceDodge <= CombatConfig.Dodge.PerfectWindow + GRACE then
			state.PerfectUsed = true
			state.Energy = math.min(state.Energy + CombatConfig.Dodge.PerfectEnergy, state.MaxEnergy)
			CombatService.giveAwakening(state, CombatConfig.Dodge.PerfectAwakening)
			CombatService.buff(player, "Perfect", CombatConfig.Dodge.PerfectBuff)
			if source and source.Statuses and source.Kind == "Enemy" then
				CombatService.slow(source, 0.6, 1.4)
			end
			engage(state)
			publish(state)
			Net.fire(player, "Hurt", { Kind = "Perfect", From = blow.From })
			Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", player, player, "Perfect")
			EventBus.PerfectDodge:Fire(player)
			Passives.perfectDodge(state)
		end
		return "Dodged"
	end
	if now < state.InvulnerableUntil then
		return "Dodged"
	end

	local stats = Services.ProgressionService.stats(player)
	local amount
	if blow.Pure then
		amount = state.MaxHealth * blow.Pure
	else
		amount = DamageMath.roll({
			Attack = blow.Attack,
			Multiplier = blow.Multiplier,
			AttackerLevel = blow.Level,
			Defense = stats.Defense,
			DefenderLevel = stats.Level,
			Taken = (if state.Buffs.Airborne then 0.6 else 1) * (state.Taken or 1),
		}, random)
	end
	engage(state)

	-- Guarding only helps against what is in front
	local result = "Hit"
	if state.Blocking and not blow.Unblockable and not blow.Pure and blow.From then
		local facing = state.Root.CFrame.LookVector
		if Shapes.angleTo(state.Root.Position, facing, blow.From) <= CombatConfig.Block.Arc / 2 + 20 then
			if now - state.BlockStart <= CombatConfig.Block.PerfectWindow + GRACE and not blow.Tick then
				result = "Parried"
				amount = 0
				state.Energy = math.min(state.Energy + CombatConfig.Block.EnergyPerHit, state.MaxEnergy)
				CombatService.giveAwakening(state, CombatConfig.Dodge.PerfectAwakening)
				if blow.Parryable and source and source.Alive and source.Poise and not source.Staggering then
					source.Poise -= CombatConfig.Block.PerfectStagger
					if source.Poise <= 0 then
						source.Poise = source.MaxPoise
						source.Staggered(source)
					end
				end
			else
				result = "Blocked"
				amount *= 1 - CombatConfig.Block.Reduction
				state.Energy -= CombatConfig.Block.EnergyPerHit
				if state.Energy <= 0 then
					state.Energy = 0
					state.Blocking = false
					state.StunUntil = now + CombatConfig.Block.GuardBreakStun
					result = "GuardBreak"
				end
			end
		end
	end

	amount = math.floor(amount + 0.5)
	local absorbed = 0
	if state.Shield > 0 and amount > 0 then
		absorbed = math.min(state.Shield, amount)
		state.Shield -= absorbed
		amount -= absorbed
		if state.Shield <= 0 then
			endBuff(state, "Barrier")
		end
	end
	state.Health -= amount
	if amount > 0 then
		state.Hits += 1
		CombatService.giveAwakening(state, CombatConfig.Awakening.PerHitTaken)
	end

	local lethal = state.Health <= 0
	if lethal and CombatService.hasBuff(player, "Phoenix") then
		endBuff(state, "Phoenix")
		state.Health = 1
		state.InvulnerableUntil = now + 1.5
		lethal = false
		Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", nil, player, "Rebirth")
	end
	local push = nil
	if blow.Knockback and blow.From and result ~= "Parried" and not state.Form then
		local away = Vector3.new(state.Root.Position.X - blow.From.X, 0, state.Root.Position.Z - blow.From.Z)
		push = (if away.Magnitude > 0.1 then away.Unit else state.Root.CFrame.LookVector * -1) * blow.Knockback * (if result == "Blocked" then 0.45 else 1)
	end
	-- A solid hit interrupts; light ones only hurt
	local stun = 0
	if result == "Hit" and not blow.Tick and not state.Form and amount > state.MaxHealth * math.clamp(0.1 + (stats.Poise or 0) / 900, 0.1, 0.24) then
		stun = 0.38
		state.StunUntil = now + stun
		state.Swing = nil
	end
	Net.fire(player, "Hurt", {
		Kind = result,
		Amount = amount,
		Absorbed = if absorbed > 0 then absorbed else nil,
		From = blow.From,
		Push = push,
		Stun = if result == "GuardBreak" then CombatConfig.Block.GuardBreakStun else stun,
		Shake = blow.Shake,
		Source = source and source.Id,
	})
	Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", player, player, result, blow.From)
	if lethal then
		die(state, source)
		return "Killed"
	end
	publish(state)
	return result
end

--------------------------------------------------------------------------------
-- ATTACKING
--------------------------------------------------------------------------------
local function handleAttack(player: Player, kind: string, index: number, yaw: number)
	local state = living(player)
	if not state then
		return
	end
	local now = clock()
	if now < state.StunUntil - GRACE or now < state.LockUntil - CombatConfig.TimingTolerance or state.Hidden then
		return
	end
	local stats = Services.ProgressionService.stats(player)
	local step = CombatConfig.getStep(stats.WeaponType, kind, index)
	if not step or now < state.NextAttack - CombatConfig.TimingTolerance then
		return
	end
	if kind == "Light" and index > 1 and (state.Combo ~= index - 1 or now > state.ComboExpires) then
		return
	elseif kind == "Dash" and now - state.DodgeStart > 1.4 then
		return
	end
	local speed = stats.AttackSpeed
	-- Counting from the ideal moment, not from arrival, means early packets gain nothing
	state.NextAttack = math.max(now, state.NextAttack) + step.Chain / speed
	state.Swing = { Kind = kind, Index = index, Step = step, Start = now, Speed = speed, Claimed = false }
	state.Combo = if kind == "Light" then index else 0
	state.ComboExpires = now + step.Duration / speed + CombatConfig.ComboResetTime + CombatConfig.TimingTolerance
	state.Blocking = false
	Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", player, player, "Attack", stats.WeaponType, kind, index, yaw, speed)
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include
sight.IgnoreWater = true

-- Nothing solid between the attacker and the target.
local function visible(from: Vector3, to: Vector3): boolean
	sight.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	return Workspace:Raycast(from, to - from, sight) == nil
end
CombatService.visible = visible

local function handleAttackHit(player: Player, ids: { string }, yaw: number)
	local state = living(player)
	local swing = state and state.Swing
	if not state or not swing or swing.Claimed then
		return
	end
	local step = swing.Step
	local elapsed = clock() - swing.Start
	local expected = step.Hit / swing.Speed
	local window = if step.Projectile then step.Range / CombatConfig.Projectiles[step.Projectile].Speed + 0.6 else 0.6
	if elapsed < expected - CombatConfig.TimingTolerance or elapsed > expected + window then
		return
	end
	swing.Claimed = true
	local origin = state.Root.Position
	local direction = Shapes.fromYaw(yaw)
	local accepted, seen = {}, {}
	for _, id in ids do
		local target = Targets.get(id)
		if target and target.Alive and not target.Hidden and not seen[id] and #accepted < CombatConfig.MaxTargetsPerHit then
			seen[id] = true
			local position = target.Root.Position
			local reach = step.Range + CombatConfig.RangeTolerance
			local vertical = position.Y - (origin.Y - 3)
			if
				Shapes.arc(origin, direction, reach, math.min(step.Arc + 50, 360), position, target.Radius)
				and vertical < step.Range + 6
				and vertical + target.Height > -step.Range
				and (not step.Projectile or visible(origin, Targets.center(target)))
			then
				table.insert(accepted, target)
			end
		end
	end
	accepted = Targets.unique(accepted)
	if #accepted == 0 then
		return
	end
	CombatService.giveEnergy(player, CombatConfig.EnergyPerHit)
	local heavy = swing.Kind == "Heavy" or swing.Kind == "Plunge" or step.Stagger >= 24
	local function apply()
		if not state.Alive then
			return
		end
		for _, target in accepted do
			local push = nil
			if step.Launch or heavy then
				local away = target.Root.Position - origin
				push = Vector3.new(away.X, 0, away.Z)
				push = (if push.Magnitude > 0.1 then push.Unit else direction) * (step.Launch or 14)
			end
			CombatService.damage(player, target, { Multiplier = step.Damage, Source = "Attack", Stagger = step.Stagger, Heavy = heavy, Knockback = push })
		end
	end
	apply()
	for hit = 2, step.Hits or 1 do
		task.delay((hit - 1) * CombatConfig.MultiHitInterval, apply)
	end
end

--------------------------------------------------------------------------------
-- DEFENDING
--------------------------------------------------------------------------------
local function handleDodge(player: Player, direction: Vector3, kind: string)
	local state = living(player)
	if not state then
		return
	end
	local now = clock()
	if now < state.StunUntil - GRACE then
		return
	end
	local config = if kind == "Dodge" then CombatConfig.Dodge else CombatConfig.Dash
	local ready = if kind == "Dodge" then "DodgeReady" else "DashReady"
	if now < state[ready] - CombatConfig.TimingTolerance then
		return
	end
	local stats = Services.ProgressionService.stats(player)
	state[ready] = math.max(now, state[ready]) + config.Cooldown / stats.DodgeRecovery
	state.Energy = math.max(state.Energy - config.Energy, 0)
	state.DodgeStart = now
	state.DodgeKind = kind
	state.PerfectUsed = false
	state.Swing = nil
	state.NextAttack = math.min(state.NextAttack, now + 0.1)
	state.Blocking = false
	Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", player, player, kind, direction)
	Passives.dodge(state, stats, direction)
end

local function handleBlock(player: Player, active: boolean)
	local state = living(player)
	if not state then
		return
	end
	if active then
		if clock() < state.StunUntil or clock() < state.LockUntil then
			return
		end
		if not state.Blocking then
			-- Tapping block over and over must not keep the parry window open
			state.BlockStart = if clock() - (state.LastBlock or -1) < 0.45 then -10 else clock()
			state.LastBlock = clock()
		end
	end
	if state.Blocking ~= active then
		state.Blocking = active
		player:SetAttribute("Blocking", active or nil)
	end
end

local function handleFlask(player: Player)
	local state = living(player)
	local now = clock()
	if not state or state.Flasks <= 0 or now < state.FlaskReady or now < state.StunUntil or state.Health >= state.MaxHealth then
		return
	end
	state.Flasks -= 1
	state.FlaskReady = now + 1.4
	publish(state)
	Net.fireNear(state.Root.Position, SIGHT, "PlayerAction", nil, player, "Flask")
	task.delay(0.35, function()
		if state.Alive then
			CombatService.heal(player, state.MaxHealth * ProgressionConfig.FlaskHealFraction)
		end
	end)
end

local function handleTransform(player: Player)
	local state = living(player)
	local data = Services.PlayerData.data(player)
	if not state or not data or state.Form or state.Awakening < CombatConfig.Awakening.Max or clock() < state.StunUntil then
		return
	end
	local form = FormConfig.Forms[data.Form]
	if not form or not data.Unlocks.Forms[data.Form] then
		return
	end
	state.Awakening = 0
	state.InvulnerableUntil = clock() + FormConfig.CastTime + 0.3
	state.LockUntil = clock() + FormConfig.CastTime
	state.Form = { Id = data.Form, Until = clock() + FormConfig.CastTime + FormConfig.Duration, Next = clock() + FormConfig.CastTime, Blows = 0 }
	player:SetAttribute("Form", data.Form)
	Services.ProgressionService.refresh(player)
	CombatService.heal(player, state.MaxHealth * 0.2)
	Net.fireNear(state.Root.Position, 400, "PlayerAction", nil, player, "Transform", data.Form)
	EventBus.Transformed:Fire(player, data.Form)
end

local function stepForm(state: State, now: number)
	local form = state.Form
	if now >= form.Until then
		state.Form = nil
		state.Player:SetAttribute("Form", nil)
		Services.ProgressionService.refresh(state.Player)
		return
	end
	state.Awakening = math.clamp((form.Until - now) / FormConfig.Duration, 0, 1) * CombatConfig.Awakening.Max
	local aura = FormConfig.Forms[form.Id].Aura
	if aura and now >= form.Next then
		form.Next = now + aura.Interval
		for _, target in Targets.inRadius(state.Root.Position, aura.Radius) do
			CombatService.damage(state.Player, target, { Multiplier = aura.Damage, Source = "Passive", NoCrit = true, Proc = false })
		end
	end
end

--------------------------------------------------------------------------------
-- LIFE CYCLE
--------------------------------------------------------------------------------
-- Binds a freshly spawned or revived character.
function CombatService.attach(player: Player, character: Model)
	local state = states[player]
	if not state then
		return
	end
	state.Character = character
	state.Root = character.PrimaryPart
	state.Humanoid = character:FindFirstChildOfClass("Humanoid")
	state.Alive = true
	state.Hidden = false
	state.StunUntil = 0
	state.LockUntil = 0
	state.Swing = nil
	state.Hits = 0
	state.InvulnerableUntil = clock() + 3
	state.MaxFlasks = maxFlasks(player)
	state.Flasks = state.MaxFlasks
	Services.ProgressionService.refresh(player)
	state.Health = state.MaxHealth
	state.Energy = state.MaxEnergy
	player:SetAttribute("Dead", nil)
	publish(state, true)
end

function CombatService.statsOf(player: Player): any
	return Services.ProgressionService.stats(player)
end

-- The caster and living party members within range.
function CombatService.alliesNear(player: Player, position: Vector3, radius: number): { Player }
	local allies = {}
	for _, member in Services.PartyService.members(player) do
		local root = CombatService.rootOf(member)
		if root and (root.Position - position).Magnitude <= radius then
			table.insert(allies, member)
		end
	end
	return allies
end

-- While hidden (cinematics, menus) nothing can target or hurt the player.
function CombatService.hide(player: Player, hidden: boolean)
	local state = states[player]
	if state then
		state.Hidden = hidden
	end
end

local function regenerate(state: State, dt: number, now: number)
	local player = state.Player
	local stats = Services.ProgressionService.stats(player)
	if not stats then
		return
	end
	local fighting = now < state.CombatUntil
	local safe = Services.WorldService.isSafe(state.Root.Position)
	local energy = stats.EnergyRegen * (if fighting then 1 else 2)
	if state.Buffs.Barrier and state.Buffs.Barrier.Energy then
		energy *= 2
	end
	state.Energy = math.min(state.Energy + energy * dt, state.MaxEnergy)
	if state.Health < state.MaxHealth then
		local rate = stats.HealthRegen * (if fighting then 1 else CombatConfig.RegenOutOfCombat)
		if not fighting then
			rate += state.MaxHealth * (if safe then 0.12 else 0.02)
		end
		state.Health = math.min(state.Health + rate * dt, state.MaxHealth)
	end
	if not fighting and not state.Form then
		state.Awakening = math.max(state.Awakening - CombatConfig.Awakening.DecayOutOfCombat * dt, 0)
	end
	if state.Shield > 0 and now >= state.ShieldUntil then
		state.Shield = 0
	end
	for name, buff in state.Buffs do
		if now >= buff.Until then
			endBuff(state, name)
		end
	end
end

local accumulator = 0
local function step(dt: number)
	flushFeedback()
	Hazards.step(dt)
	accumulator += dt
	if accumulator < 0.1 then
		return
	end
	local elapsed = math.min(accumulator, 0.5)
	accumulator = 0
	local now = clock()
	stepStatuses(now)
	for _, state in states do
		if state.Alive and state.Root and state.Root.Parent then
			if state.Form then
				stepForm(state, now)
			end
			regenerate(state, elapsed, now)
			publish(state)
		end
	end
end

function CombatService.Init()
	Passives.Init(CombatService)
	EventBus.ProfileLoaded:Connect(function(player)
		states[player] = newState(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		feedback[player] = nil
	end)
end

function CombatService.Start()
	Net.on("Attack", handleAttack)
	Net.on("AttackHit", handleAttackHit)
	Net.on("Dodge", handleDodge)
	Net.on("Block", handleBlock)
	Net.on("UseFlask", handleFlask)
	Net.on("Transform", handleTransform)
	RunService.Heartbeat:Connect(step)
end

return CombatService
