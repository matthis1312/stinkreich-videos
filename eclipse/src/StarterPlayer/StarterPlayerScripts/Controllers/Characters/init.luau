--!nonstrict
--[[
	Characters
	Every player's body on this screen. Keeps an Avatar per character, feeds it movement,
	and plays what the server reports about other players.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Avatar = require(script.Avatar)
local Client = require(script.Parent)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Trove = require(ReplicatedStorage.Modules.Trove)

local Characters = {}

local localPlayer = Players.LocalPlayer

Characters.Mine = nil :: any
Characters.All = {} :: { [Player]: any }
Characters.Added = Signal.new() -- (player, avatar)
Characters.Removed = Signal.new() -- (player)

type Record = { Player: Player, Avatar: any, Trove: any, Skip: number, Grounded: boolean, GroundTimer: number, Air: number, Material: Enum.Material }
local records: { [Player]: Record } = {}

function Characters.of(player: Player?): any
	local record = if player then records[player] else nil
	return record and record.Avatar
end

function Characters.rootOf(player: Player?): BasePart?
	local avatar = Characters.of(player)
	return avatar and avatar.Root
end

--------------------------------------------------------------------------------
-- LIFE CYCLE
--------------------------------------------------------------------------------
local function drop(player: Player)
	local record = records[player]
	if record then
		records[player] = nil
		Characters.All[player] = nil
		if player == localPlayer then
			Characters.Mine = nil
		end
		record.Trove:Destroy()
		Characters.Removed:Fire(player)
	end
end

local function attach(player: Player, character: Model)
	drop(player)
	local avatar = Avatar.new(player, character)
	if not avatar or player.Character ~= character then
		return
	end
	local trove = Trove.new()
	trove:Add(function()
		avatar:Destroy()
	end)
	records[player] = { Player = player, Avatar = avatar, Trove = trove, Skip = 0, Grounded = true, GroundTimer = 0, Air = 0, Material = Enum.Material.Grass }
	Characters.All[player] = avatar
	if player == localPlayer then
		Characters.Mine = avatar
	end

	local function follow(name: string, apply: (any) -> ())
		trove:Connect(player:GetAttributeChangedSignal(name), function()
			apply(player:GetAttribute(name))
		end)
		apply(player:GetAttribute(name))
	end
	follow("Weapon", function(id)
		avatar:Equip(id)
	end)
	follow("Armor", function(id)
		avatar:Wear(id)
	end)
	local form = player:GetAttribute("Form")
	if form then
		avatar:SetForm(form)
	end
	trove:Connect(player:GetAttributeChangedSignal("Form"), function()
		-- Gaining a form is staged by the transformation itself
		if not player:GetAttribute("Form") then
			avatar:SetForm(nil)
			Client.Vfx.formEnd(avatar)
		end
	end)
	trove:Connect(player:GetAttributeChangedSignal("InCombat"), function()
		if player:GetAttribute("InCombat") then
			avatar:Ready(4)
		end
	end)
	trove:Connect(player:GetAttributeChangedSignal("Dead"), function()
		if player:GetAttribute("Dead") then
			avatar:Play("Death", { Hold = true })
		else
			avatar:Stop(0.2)
			avatar:Play("Wake")
		end
	end)
	if player:GetAttribute("Dead") then
		avatar:Play("Death", { Hold = true })
	end
	if player ~= localPlayer then
		trove:Connect(player:GetAttributeChangedSignal("Blocking"), function()
			if player:GetAttribute("Blocking") then
				avatar:Ready(6)
				avatar:Play("BlockIdle", { Hold = true })
			elseif avatar.Upper:IsPlaying("BlockIdle") or avatar.Action:IsPlaying("BlockIdle") then
				avatar:Stop(0.15)
			end
		end)
	end
	Characters.Added:Fire(player, avatar)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		attach(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		drop(player)
	end)
	if player.Character then
		task.spawn(attach, player, player.Character)
	end
end

--------------------------------------------------------------------------------
-- WHAT OTHER PLAYERS DO
--------------------------------------------------------------------------------
-- Turns a remote body toward its swing at once; its own rotation arrives a moment later.
local function dodgeClip(avatar: any, direction: Vector3): string
	local body = avatar.Root.CFrame:VectorToObjectSpace(direction)
	if math.abs(body.Z) >= math.abs(body.X) then
		return if body.Z <= 0 then "DodgeF" else "DodgeB"
	end
	return if body.X > 0 then "DodgeR" else "DodgeL"
end

local actions: { [string]: (any, Player, ...any) -> () } = {}

actions.Attack = function(avatar, _, weaponType, kind, index, yaw, speed)
	Client.Combat.present(avatar, weaponType, kind, index, yaw, speed)
end
actions.Dodge = function(avatar, _, direction)
	avatar:Play(dodgeClip(avatar, direction))
	Client.Vfx.dodge(avatar, direction, false)
end
actions.Dash = function(avatar, _, direction)
	avatar:Play("Dash")
	Client.Vfx.dodge(avatar, direction, true)
end
actions.Death = function(avatar)
	avatar:Play("Death", { Hold = true })
	Client.Audio.at("PlayerDeath", avatar.Root.Position)
end
actions.Perfect = function(avatar)
	Client.Vfx.perfect(avatar, false)
end
actions.Hit = function(avatar, _, from)
	local away = MathUtil.flatUnit(avatar.Root.Position - (from or avatar.Root.Position + Vector3.zAxis), Vector3.zAxis)
	avatar:Impulse(away, 9)
	Client.Vfx.hurt(avatar, away)
end
actions.Blocked = function(avatar, _, from)
	avatar:Play("BlockHit")
	Client.Vfx.guard(avatar, from, false)
end
actions.Parried = function(avatar, _, from)
	avatar:Play("Parry")
	Client.Vfx.guard(avatar, from, true)
end
actions.GuardBreak = function(avatar)
	avatar:Play("GuardBreak")
	Client.Vfx.guardBreak(avatar)
end
actions.Flask = function(avatar, player)
	avatar:Play("Drink")
	Client.Vfx.drink(avatar)
	if player == localPlayer then
		Client.Audio.play("Flask")
	end
end
actions.Rebirth = function(avatar)
	Client.Vfx.rebirth(avatar)
end
actions.Transform = function(avatar, player, id)
	avatar:Ready(FormConfig.Duration)
	avatar:Play("Transform")
	Client.Vfx.transform(avatar, id, player == localPlayer)
end
actions.Buff = function(avatar, _, name, seconds)
	Client.Combat.buffed(avatar, name, seconds)
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.IgnoreWater = false
ground.RespectCanCollide = true

-- Remote bodies do not say whether they stand, glide or swim; the world around them does.
local function observe(record: Record, dt: number): string
	local root = record.Avatar.Root
	record.GroundTimer -= dt
	if record.GroundTimer <= 0 then
		record.GroundTimer = 0.12
		ground.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions, Workspace.InteractiveObjects }
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -5.2, 0), ground)
		record.Grounded = hit ~= nil
		if hit then
			record.Material = hit.Material
		end
	end
	if record.Grounded then
		record.Air = 0
		return if record.Material == Enum.Material.Water then "Swim" else "Ground"
	end
	record.Air += dt
	local fall = root.AssemblyLinearVelocity.Y
	return if record.Air > 0.7 and fall > -16 and fall < 50 then "Glide" else "Air"
end

function Characters.Simulate(dt: number)
	local camera = Client.Camera.CFrame.Position
	local range = Client.Settings.Quality.RigDistance
	for player, record in records do
		local avatar = record.Avatar
		local root = avatar.Root
		if not root.Parent then
			continue
		end
		local stepped, motion
		if player == localPlayer then
			local movement = Client.Movement
			local mode = movement.Mode
			motion = {
				Velocity = if movement.isFollowing() then Vector3.zero else root.AssemblyLinearVelocity,
				Mode = mode,
				ClimbPhase = movement.ClimbPhase,
				LookYaw = MathUtil.angleDelta(movement.Yaw, Client.Camera.yaw()),
				LookPitch = math.asin(math.clamp(Client.Camera.CFrame.LookVector.Y, -1, 1)) * 0.6,
			}
			stepped = avatar:Update(dt, motion)
			if stepped then
				local humanoid = movement.Humanoid
				Client.Audio.footstep(root.Position - Vector3.new(0, 3, 0), if humanoid then humanoid.FloorMaterial else Enum.Material.Grass, avatar.State.Speed, true)
			end
		else
			-- Far bodies animate less often; beyond the limit the engine's own animation shows
			local distance = (root.Position - camera).Magnitude
			record.Skip += dt
			local interval = if distance < range * 0.6 then 0 elseif distance < range * 1.3 then 1 / 20 else 1 / 8
			if record.Skip < interval or distance > range * 2.5 then
				continue
			end
			local elapsed = math.min(record.Skip, 0.25)
			record.Skip = 0
			motion = { Velocity = root.AssemblyLinearVelocity, Mode = observe(record, elapsed) }
			stepped = avatar:Update(elapsed, motion)
			if stepped and distance < 60 then
				Client.Audio.footstep(root.Position - Vector3.new(0, 3, 0), record.Material, avatar.State.Speed, false)
			end
		end
	end
end

function Characters.Start()
	Net.on("PlayerAction", function(player: Player, kind: string, ...: any)
		local avatar = Characters.of(player)
		local action = actions[kind]
		if avatar and action then
			action(avatar, player, ...)
		end
	end)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(drop)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return Characters
