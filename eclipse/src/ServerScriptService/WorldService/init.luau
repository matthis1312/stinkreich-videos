--!nonstrict
--[[
	WorldService
	Builds the world, puts players into it and notices where they go: spawning, resting,
	respawning, fast travel, regions, landmarks and safe ground.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Content = require(script.Content)
local EventBus = require(ServerScriptService.EventBus)
local Guard = require(script.Guard)
local Log = require(ReplicatedStorage.Modules.Log).scope("World")
local Motion = require(ServerScriptService.EnemyService.Motion)
local Net = require(ReplicatedStorage.Modules.Net)
local Services = require(ServerScriptService.Services)
local WorldBuilder = require(script.WorldBuilder)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local WorldService = {}

local RESPAWN_DELAY = 2.2
local RESPAWN_AUTOMATIC = 14
local TRAVEL_FADE = 0.45
local STAND = Vector3.new(0, 3.2, 0)

local ready = false
local busy: { [Player]: boolean } = {} -- spawning, respawning or travelling
local waystones: { [string]: any } = {}
for _, waystone in WorldLayout.Waystones do
	waystones[waystone.Id] = waystone
end

function WorldService.isReady(): boolean
	return ready
end

--------------------------------------------------------------------------------
-- WHO IS WHERE
--------------------------------------------------------------------------------
function WorldService.playersNear(position: Vector3, radius: number): { Player }
	local result = {}
	for _, player in Players:GetPlayers() do
		local root = Services.CombatService.rootOf(player)
		if root and (root.Position - position).Magnitude <= radius then
			table.insert(result, player)
		end
	end
	return result
end

function WorldService.isSafe(position: Vector3): boolean
	for _, zone in WorldContent.SafeZones do
		local dx, dz = position.X - zone.Position.X, position.Z - zone.Position.Z
		if dx * dx + dz * dz < zone.Radius * zone.Radius and math.abs(position.Y - zone.Position.Y) < 40 then
			return true
		end
	end
	return false
end

function WorldService.nearService(player: Player, service: string): boolean
	return Services.DialogueService.nearService(player, service)
end

function WorldService.allowMove(player: Player, seconds: number)
	Guard.allow(player, seconds)
end

function WorldService.allowDash(player: Player, distance: number)
	Guard.extend(player, distance)
end

--------------------------------------------------------------------------------
-- MOVING PLAYERS
--------------------------------------------------------------------------------
-- Puts a character somewhere else and tells its client, which owns the physics.
function WorldService.moveCharacter(player: Player, frame: CFrame, reason: string?)
	local character = player.Character
	local root = character and character.PrimaryPart
	if not character or not root then
		return
	end
	Guard.allow(player, 1.5)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(frame)
	Net.fire(player, "Teleported", frame, reason or "Move")
end

-- A free spot next to a waystone, facing away from it.
local function standingFrame(id: string): CFrame
	if id == "Start" then
		local start = WorldLayout.Start
		local ground = Content.drop(start.Position)
		return CFrame.lookAt(ground + STAND, ground + STAND + start.Facing)
	end
	local definition = waystones[id]
	local center = Content.Waystones[id] or definition.Position
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { Workspace.Regions, Workspace.InteractiveObjects }
	overlap.RespectCanCollide = true
	for _, distance in { 9, 12, 7 } do
		for step = 0, 11 do
			local angle = step / 12 * math.pi * 2 + math.pi / 2
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local ground = Motion.floor(center + offset * distance, 5, 10)
			if ground and math.abs(ground.Y - center.Y) < 3 then
				local body = CFrame.new(ground + Vector3.new(0, 3.6, 0))
				if #Workspace:GetPartBoundsInBox(body, Vector3.new(3, 5, 3), overlap) == 0 then
					return CFrame.lookAt(ground + STAND, ground + STAND + offset)
				end
			end
		end
	end
	return CFrame.new(center + STAND + Vector3.new(0, 0, 9))
end
WorldService.standingFrame = standingFrame

local function stream(player: Player, position: Vector3)
	pcall(function()
		player:RequestStreamAroundAsync(position, 6)
	end)
end

--------------------------------------------------------------------------------
-- SPAWNING
--------------------------------------------------------------------------------
local function usable(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") ~= nil and character:IsDescendantOf(Workspace)
end

local function onHumanoidDied(player: Player, character: Model)
	-- Only happens when something outside the combat system kills the character
	if player.Character == character then
		Services.CombatService.fell(player)
	end
end

-- All animation is written for bodies with fifteen parts. Whatever the game's avatar
-- settings say, a six-part body is rebuilt from the same outfit.
local function ensureR15(player: Player, character: Model): Model
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType == Enum.HumanoidRigType.R15 then
		return character
	end
	local ok, body = pcall(function()
		local description = humanoid:GetAppliedDescription()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not body then
		Log.warn(`Could not rebuild {player.Name} as R15: {body}`)
		return character
	end
	body.Name = player.Name
	body:PivotTo(character:GetPivot())
	player.Character = body
	body.Parent = Workspace
	character:Destroy()
	return body
end

local function loadCharacter(player: Player): Model?
	local ok, message = pcall(function()
		player:LoadCharacterAsync()
	end)
	local character = player.Character
	if ok and character then
		character = ensureR15(player, character)
	end
	if not ok or not character then
		Log.warn(`Could not load {player.Name}'s character: {message}`)
		return nil
	end
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return nil
	end
	character.PrimaryPart = root
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Died:Connect(function()
		onHumanoidDied(player, character)
	end)
	return character
end

-- Places the player at a waystone, with a new body if the old one is unusable.
local function place(player: Player, id: string): boolean
	local frame = standingFrame(id)
	stream(player, frame.Position)
	local character = if usable(player) then player.Character else loadCharacter(player)
	if not character or player.Parent == nil then
		return false
	end
	Guard.begin(player, frame.Position)
	local root = character.PrimaryPart :: BasePart
	root.Anchored = true
	WorldService.moveCharacter(player, frame, "Spawn")
	task.wait(0.15)
	root.Anchored = false
	Services.CombatService.attach(player, character)
	return true
end

local function lastWaystone(data: any): string
	return if waystones[data.LastWaystone] and data.Unlocks.Waystones[data.LastWaystone] then data.LastWaystone else "Start"
end

-- Until there is a character, the world is streamed around what the title screen shows.
local overture: Part? = nil
local function prepareTitle(player: Player)
	if not overture then
		local part = Instance.new("Part")
		part.Name = "Overture"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Position = WorldLayout.Overture.Eye
		part.Parent = Workspace.World
		overture = part
	end
	if not player.Character then
		player.ReplicationFocus = overture
	end
end

local function spawnPlayer(player: Player, school: string?)
	local data = Services.PlayerData.data(player)
	if not data or busy[player] or Services.CombatService.living(player) then
		return
	end
	busy[player] = true
	local fresh = data.School == ""
	if fresh and not (school and Services.ProgressionService.chooseSchool(player, school)) then
		busy[player] = nil
		return
	end
	while not ready and player.Parent do
		task.wait(0.1)
	end
	local placed = player.Parent ~= nil and place(player, lastWaystone(data))
	busy[player] = nil
	if placed then
		player.ReplicationFocus = nil
		if fresh then
			Net.fire(player, "Cinematic", "Awakening")
		end
		EventBus.Spawned:Fire(player, player.Character)
	end
end

local function respawn(player: Player)
	local state = Services.CombatService.state(player)
	local data = Services.PlayerData.data(player)
	if not state or not data or state.Alive or state.DiedAt == 0 or busy[player] or os.clock() - state.DiedAt < RESPAWN_DELAY then
		return
	end
	busy[player] = true
	if place(player, lastWaystone(data)) then
		EventBus.Spawned:Fire(player, player.Character)
	end
	busy[player] = nil
end

local function fastTravel(player: Player, id: string)
	local data = Services.PlayerData.data(player)
	local state = Services.CombatService.living(player)
	if not data or not state or busy[player] or not waystones[id] or not data.Unlocks.Waystones[id] then
		return
	end
	if Services.CombatService.inCombat(player) or Services.BossService.inFight(player) then
		Net.fire(player, "Notify", { Kind = "Info", Text = "You cannot travel while fighting." })
		return
	end
	busy[player] = true
	Net.fire(player, "WorldEvent", "Travel", id)
	task.wait(TRAVEL_FADE)
	local frame = standingFrame(id)
	stream(player, frame.Position)
	if player.Parent and Services.CombatService.living(player) then
		Services.PlayerData.set(player, "LastWaystone", id)
		WorldService.moveCharacter(player, frame, "Travel")
		Guard.begin(player, frame.Position)
		Services.CombatService.invulnerable(player, 3)
	end
	busy[player] = nil
end

--------------------------------------------------------------------------------
-- DISCOVERY
--------------------------------------------------------------------------------
local function discover(player: Player, data: any, landmark: any)
	Services.PlayerData.set(player, "Unlocks.Landmarks." .. landmark.Id, true)
	Net.fire(player, "Notify", { Kind = if landmark.Secret then "Secret" else "Landmark", Id = landmark.Id })
	local xp = (30 + 22 * (data.Level - 1)) * (if landmark.Secret then 4 else 1)
	Services.LootService.give(player, { { Kind = "Xp", Count = xp } }, nil, "Discovery")
	EventBus.LandmarkFound:Fire(player, landmark.Id)
end

local function look(player: Player, root: BasePart)
	local data = Services.PlayerData.data(player)
	if not data then
		return
	end
	local position = root.Position
	local region = WorldLayout.regionAt(position)
	if player:GetAttribute("Region") ~= region then
		player:SetAttribute("Region", region)
		if not data.Unlocks.Regions[region] then
			Services.PlayerData.set(player, "Unlocks.Regions." .. region, true)
			Net.fire(player, "Cinematic", "Region", region)
		end
		EventBus.RegionEntered:Fire(player, region)
	end
	for _, landmark in WorldLayout.Landmarks do
		if not data.Unlocks.Landmarks[landmark.Id] then
			local offset = position - landmark.Position
			if offset.X * offset.X + offset.Z * offset.Z < landmark.Radius * landmark.Radius and math.abs(offset.Y) < math.max(landmark.Radius, 40) then
				discover(player, data, landmark)
			end
		end
	end
	local safe = WorldService.isSafe(position)
	if player:GetAttribute("Safe") ~= safe then
		player:SetAttribute("Safe", safe)
	end
end

local lookTimer = 0
local function step(dt: number)
	lookTimer += dt
	local looking = lookTimer >= 0.3
	if looking then
		lookTimer = 0
	end
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local state = Services.CombatService.state(player)
		if state and state.Alive and state.Root and state.Root.Parent and not busy[player] then
			Guard.step(player, state.Root, now)
			if looking then
				look(player, state.Root)
			end
		elseif state and not state.Alive and state.DiedAt > 0 and now - state.DiedAt > RESPAWN_AUTOMATIC and not busy[player] then
			task.spawn(respawn, player)
		end
	end
end

--------------------------------------------------------------------------------
-- BUILDING
--------------------------------------------------------------------------------
--[[
	Development switches, read from Workspace attributes:
	  BuildRegions  comma-separated region ids (default: all)
	  BuildTerrain  false skips the voxel terrain
]]
local function build()
	local names = Workspace:GetAttribute("BuildRegions")
	local list = if type(names) == "string" then string.split(names, ",") else nil
	local regions = {}
	for _, id in list or { "FallenKingdom", "CelestialForest", "VoidLands", "SkyKingdom", "ForgottenDepths" } do
		regions[id] = true
	end
	WorldBuilder.build({ Regions = list, Terrain = Workspace:GetAttribute("BuildTerrain") })
	Content.build(regions)
	Services.DialogueService.build(regions)
	Services.BossService.build(regions)
	ready = true
	Workspace:SetAttribute("WorldReady", true)
end

function WorldService.Init()
	Players.PlayerRemoving:Connect(function(player)
		Guard.forget(player)
		busy[player] = nil
	end)
end

function WorldService.Start()
	Net.on("RequestSpawn", spawnPlayer)
	Players.PlayerAdded:Connect(prepareTitle)
	for _, player in Players:GetPlayers() do
		prepareTitle(player)
	end
	Net.on("Respawn", respawn)
	Net.on("FastTravel", fastTravel)
	RunService.Heartbeat:Connect(step)
	task.spawn(build)
end

return WorldService
