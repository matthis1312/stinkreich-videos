--!nonstrict
--[[
	PlayerManager
	Where players are and what others see of them: the district they are in, falling into
	the sea, travelling by map, the numbers beside their name, and the attributes that tell
	every client which hat, brush and companion to draw.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Atelier = require(ReplicatedStorage.Configurations.Atelier)
local Districts = require(ReplicatedStorage.Configurations.Districts)
local Game = require(ServerScriptService.GameSystems)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local PlayerManager = {}

local arrivals: { [string]: CFrame } = {}
local places: { [Player]: any } = {}

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include

function PlayerManager.root(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and character.Parent then root :: BasePart else nil
end

-- Writes what everybody may see of a profile
function PlayerManager.refresh(player: Player)
	local data = Game.DataManager.data(player)
	if not data then
		return
	end
	for _, kind in Atelier.Kinds do
		player:SetAttribute(kind, data.Wearing[kind])
	end
	player:SetAttribute("Companion", data.Companion)
	player:SetAttribute("Level", data.Level)
	local board = player:FindFirstChild("leaderstats")
	if not board then
		board = Instance.new("Folder")
		board.Name = "leaderstats"
		for _, name in { "Level", "Painted" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = board
		end
		board.Parent = player
	end
	board.Level.Value = data.Level
	board.Painted.Value = data.Stats.Thing
end

function PlayerManager.move(player: Player, frame: CFrame)
	local character = player.Character
	local root = PlayerManager.root(player)
	if not character or not root then
		return
	end
	-- With streaming the place has to arrive before the player does
	pcall(function()
		player:RequestStreamAroundAsync(frame.Position, 4)
	end)
	if root.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
		character:PivotTo(frame)
	end
end

local function arrival(name: string): CFrame
	return arrivals[name] * CFrame.new(math.random(-50, 50) / 10, 3, math.random(-30, 30) / 10)
end

--------------------------------------------------------------------------------
-- WATCHING
--------------------------------------------------------------------------------
local function visit(player: Player, place: any, name: string)
	player:SetAttribute("District", name)
	local data = Game.DataManager.data(player)
	if not data then
		return
	end
	local now = os.clock()
	if now - (place.Seen[name] or -100) > 45 then
		Game.Deeds.note(player, "Visit", { District = name, Away = name ~= "Village" })
	end
	place.Seen[name] = now
	if not data.Places[name] then
		Game.DataManager.set(player, "Places." .. name, true)
		Game.Deeds.note(player, "NewPlace", { District = name })
	end
end

local function watch()
	for _, player in Players:GetPlayers() do
		local root = PlayerManager.root(player)
		if not root then
			continue
		end
		local place = places[player]
		if not place then
			place = { Seen = {}, Safe = nil, Current = nil }
			places[player] = place
		end
		local position = root.Position
		if position.Y < Rules.Water then
			-- The sea only washes the brush
			local back = place.Safe or arrival(place.Current or "Village")
			Net.fire(player, "Notice", "Washed", { At = position })
			task.spawn(PlayerManager.move, player, back)
			continue
		end
		local hit = Workspace:Raycast(position, Vector3.new(0, -7, 0), ground)
		if hit then
			local name = Districts.at(position)
			if hit.Normal.Y > 0.9 then
				place.Safe = CFrame.new(hit.Position + Vector3.new(0, 3.5, 0)) * root.CFrame.Rotation
			end
			if name ~= place.Current and Game.DataManager.data(player) then
				place.Current = name
				visit(player, place, name)
			end
		end
	end
end

function PlayerManager.Init()
	ground.FilterDescendantsInstances = { Workspace.Map, Workspace.Buildings }
	for _, part in Workspace.SpawnLocations:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute("District") then
			arrivals[part:GetAttribute("District")] = part.CFrame
		end
	end
	PlayerManager.Arrivals = arrivals
	Game.DataManager.Loaded:Connect(PlayerManager.refresh)
	Players.PlayerRemoving:Connect(function(player)
		places[player] = nil
	end)
end

function PlayerManager.Start()
	Net.on("Travel", function(player: Player, name: string)
		local data = Game.DataManager.data(player)
		if data and arrivals[name] and data.Places[name] then
			PlayerManager.move(player, arrival(name))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			watch()
		end
	end)
end

return PlayerManager
