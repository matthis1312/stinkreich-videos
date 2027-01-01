--!nonstrict
--[[
	Abilities
	Casting from the player's side: checks what the server will check, starts the animation
	at once, and sends where the spell should go. The server's answer starts the visuals on
	every screen, the caster's included.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Abilities = {}

Abilities.Cooling = {} :: { [string]: { Ready: number, Length: number } }
Abilities.Cast = Signal.new() -- (id) the player's own cast was accepted
Abilities.Denied = Signal.new() -- (slot, reason)

local player = Players.LocalPlayer
local buffered: { Slot: string, Until: number }? = nil
local pending: { Id: string, Since: number }? = nil

function Abilities.inSlot(slot: number | string): string?
	return Client.State.get("Abilities.Hotbar." .. tostring(slot))
end

function Abilities.level(id: string): number
	return Client.State.get("Abilities.Levels." .. id) or 0
end

-- 0 when ready, otherwise the seconds left and the full length.
function Abilities.cooldown(id: string): (number, number)
	local entry = Abilities.Cooling[id]
	if not entry then
		return 0, 1
	end
	return math.max(entry.Ready - os.clock(), 0), entry.Length
end

-- Moves the caster along a path (blinks, leaps). Used by the visuals of the spell.
function Abilities.carry(path: (number) -> Vector3, seconds: number, face: Vector3?)
	local movement = Client.Movement
	if face and face.Magnitude > 0.1 then
		movement.Yaw = MathUtil.yawOf(face)
		movement.turnTo(movement.Yaw, seconds + 0.2)
	end
	movement.follow(path, seconds)
end

-- Where a spell goes, depending on how it is aimed.
local function aimOf(config: any): (Vector3, Vector3, any)
	local root = Client.Movement.Root
	local lock = Client.Targets.Lock
	local origin = root.Position
	local facing = Client.Movement.facing()
	if config.Aim == "Self" then
		return origin, facing, nil
	end
	local target = lock
	if not target and Client.Settings.get("AutoLock") then
		local steer = Client.Movement.steering()
		local ahead = if steer.Magnitude > 0.3 then steer.Unit else Client.Camera.forward()
		target = Client.Targets.best(origin, ahead, math.min(config.Range + 6, 90), 45, true)
	end
	if target then
		local center = Client.Targets.center(target)
		local direction = (center - origin).Unit
		return if config.Aim == "Ground" then target.Position else center, direction, target
	end
	if config.Aim == "Ground" then
		local point = Client.Camera.aim(config.Range)
		return point, MathUtil.flatUnit(point - origin, Client.Camera.forward()), nil
	end
	local forward = if Client.Movement.steering().Magnitude > 0.3 and config.Id == "ThunderDash" then Client.Movement.steering().Unit else Client.Camera.forward()
	return origin + forward * config.Range, forward, nil
end

-- Returns nil when the spell can be cast now, otherwise the reason it cannot.
function Abilities.blocked(id: string): string?
	local config = AbilityConfig.get(id)
	if not config or Abilities.level(id) < 1 then
		return "Unknown"
	end
	if Abilities.cooldown(id) > 0 then
		return "Cooldown"
	end
	if (player:GetAttribute("Energy") or 0) < config.Energy then
		return "Energy"
	end
	return nil
end

function Abilities.cast(slot: number | string): boolean
	local id = Abilities.inSlot(slot)
	local avatar = Client.Characters.Mine
	if not id or not avatar then
		return false
	end
	local reason = Abilities.blocked(id)
	if reason then
		Abilities.Denied:Fire(tostring(slot), reason)
		Client.Audio.play("Denied")
		return true -- answered; do not keep trying
	end
	if not Client.Combat.able() or Client.Movement.Mode == "Swim" or Client.Movement.Mode == "Climb" or Client.Movement.sinceDodge() < -0.12 then
		return false
	end
	local config = AbilityConfig.get(id)
	local aim, direction, target = aimOf(config)
	local level = Abilities.level(id)
	local length = AbilityConfig.cooldown(id, level)
	Abilities.Cooling[id] = { Ready = os.clock() + length, Length = length }
	pending = { Id = id, Since = os.clock() }

	Client.Combat.setBlock(false)
	Client.Combat.occupy(config.Lock)
	Client.Movement.stopDrive()
	local flat = MathUtil.flatUnit(direction, Client.Movement.facing())
	if config.Aim ~= "Self" then
		Client.Movement.turnTo(MathUtil.yawOf(flat), config.Lock)
	end
	Client.Movement.root(config.Lock)
	if Client.Movement.Mode ~= "Ground" then
		Client.Movement.setMode("Air")
		Client.Movement.hover(config.Lock)
	end
	avatar:Ready(6)
	avatar:Play(config.Clip, { Speed = Client.Vfx.clipSpeed(config) })
	Net.send("CastAbility", id, aim, direction, if target then target.Id else nil)
	if config.Slot == "Ultimate" then
		Client.Cinematics.ultimate(config)
	end
	return true
end

function Abilities.Update()
	local waiting = buffered
	if waiting then
		if os.clock() > waiting.Until or Abilities.cast(waiting.Slot) then
			buffered = nil
		end
	end
end

function Abilities.Init()
	Client.Input.Pressed:Connect(function(action: string)
		local slot = string.match(action, "^Ability(%d)$")
		if slot and not Abilities.cast(slot) then
			buffered = { Slot = slot, Until = os.clock() + 0.35 }
		end
	end)
	Net.on("AbilityCast", function(message: any)
		if message.Ability and message.Caster == player then
			-- The server's own cooldown is the one that counts
			local since = math.max(workspace:GetServerTimeNow() - message.Start, 0)
			Abilities.Cooling[message.Ability] = { Ready = os.clock() + message.Cooldown - since, Length = message.Cooldown }
			if pending and pending.Id == message.Ability then
				pending = nil
			end
			Abilities.Cast:Fire(message.Ability)
		end
		Client.Vfx.present(message)
	end)
	Net.on("AbilityRejected", function(id: string, reason: string)
		if pending and pending.Id == id then
			pending = nil
			Abilities.Cooling[id] = if reason == "Cooldown" then Abilities.Cooling[id] else nil
			Client.Combat.occupy(0)
			Client.Movement.letGo()
			local avatar = Client.Characters.Mine
			if avatar then
				avatar:Stop(0.12)
			end
		end
	end)
end

return Abilities
