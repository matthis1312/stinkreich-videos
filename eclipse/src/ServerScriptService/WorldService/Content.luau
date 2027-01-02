--!nonstrict
--[[
	Content
	Puts the interactive world in place: waystones, chests, Echo Fragments, braziers, things
	to examine and updrafts. Objects are shared; what a player has already taken is part of
	their profile, and each client hides it for itself.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local EventBus = require(ServerScriptService.EventBus)
local Motion = require(ServerScriptService.EnemyService.Motion)
local Net = require(ReplicatedStorage.Modules.Net)
local Props = require(script.Parent.Kits.Props)
local Relics = require(script.Parent.Kits.Relics)
local Radiance = require(script.Parent.Radiance)
local Services = require(ServerScriptService.Services)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Content = {}

local CHEST_RESPAWN = WorldContent.ChestRespawn
local REACH = 24

-- Drops a position hint onto the surface below it.
function Content.drop(position: Vector3): Vector3
	return Motion.floor(position, 6, 60) or position
end

local function near(player: Player, position: Vector3): boolean
	local root = Services.CombatService.rootOf(player)
	return root ~= nil and (root.Position - position).Magnitude <= REACH
end

-- Connects a prompt; handlers only run for living players who really stand there.
local function onUse(root: BasePart, handler: (Player, any) -> ())
	local prompt = root:FindFirstChildOfClass("ProximityPrompt")
	prompt.Triggered:Connect(function(player: Player)
		local data = Services.PlayerData.data(player)
		if data and near(player, root.Position) then
			handler(player, data)
		end
	end)
end

--------------------------------------------------------------------------------
-- BEHAVIOUR
--------------------------------------------------------------------------------
local function useWaystone(id: string)
	return function(player: Player, data: any)
		local PlayerData = Services.PlayerData
		local fresh = not data.Unlocks.Waystones[id]
		if fresh then
			PlayerData.set(player, "Unlocks.Waystones." .. id, true)
			Net.fire(player, "Notify", { Kind = "Waystone", Id = id })
		end
		PlayerData.set(player, "LastWaystone", id)
		Services.CombatService.restore(player)
		Services.CombatService.refillFlasks(player)
		Net.fire(player, "WorldEvent", "Rest", id, fresh)
		if fresh then
			EventBus.WaystoneAttuned:Fire(player, id)
		end
	end
end

local function openChest(id: string, tier: string, region: string, root: BasePart)
	return function(player: Player, data: any)
		local now = os.time()
		if now - (data.Chests[id] or 0) < CHEST_RESPAWN then
			return
		end
		Services.PlayerData.set(player, "Chests." .. id, now)
		Net.fire(player, "WorldEvent", "Chest", id)
		Services.LootService.chest(player, tier, region, root.Position)
		EventBus.ChestOpened:Fire(player, id, tier)
	end
end

local function takeEcho(id: string)
	return function(player: Player, data: any)
		if data.Unlocks.Echoes[id] then
			return
		end
		Services.PlayerData.set(player, "Unlocks.Echoes." .. id, true)
		Net.fire(player, "Notify", { Kind = "Echo", Id = id })
		Services.LootService.give(player, {
			{ Kind = "Xp", Count = 60 + 45 * (data.Level - 1) },
			{ Kind = "Item", Id = "EclipseShard", Count = 2 },
		}, nil, "Discovery")
		EventBus.EchoFound:Fire(player, id)
	end
end

local function kindle(id: string)
	return function(player: Player, data: any)
		if data.Unlocks.Flames[id] then
			return
		end
		Services.PlayerData.set(player, "Unlocks.Flames." .. id, true)
		Net.fire(player, "WorldEvent", "Flame", id)
		EventBus.FlameKindled:Fire(player, id)
	end
end

local function inspect(entry: any)
	return function(player: Player, data: any)
		if entry.Quest and not data.Quests.Active[entry.Quest] then
			return
		end
		Net.fire(player, "WorldEvent", "Inspect", entry.Id)
		EventBus.Inspected:Fire(player, entry.Id)
	end
end

--------------------------------------------------------------------------------
-- PLACEMENT
--------------------------------------------------------------------------------
Content.Waystones = {} :: { [string]: Vector3 }

function Content.build(regions: { [string]: boolean })
	local parent = Workspace:WaitForChild("InteractiveObjects")
	local function included(position: Vector3): boolean
		return regions[WorldLayout.regionAt(position)] == true
	end

	for _, definition in WorldLayout.Waystones do
		if included(definition.Position) then
			local position = Content.drop(definition.Position)
			local placed = table.clone(definition)
			placed.Position = position
			local _, root = Props.waystone(parent, placed)
			Content.Waystones[definition.Id] = position
			onUse(root, useWaystone(definition.Id))
		end
	end
	for _, entry in WorldContent.Chests do
		local id, tier, hint, yaw = entry[1], entry[2], entry[3], entry[4]
		if included(hint) then
			local position = Content.drop(hint)
			local _, root = Props.chest(parent, CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0), tier, id)
			onUse(root, openChest(id, tier, WorldLayout.regionAt(hint), root))
		end
	end
	for _, entry in WorldContent.Echoes do
		if included(entry[2]) then
			local _, root = Props.echo(parent, Content.drop(entry[2]), entry[1])
			onUse(root, takeEcho(entry[1]))
		end
	end
	for _, flame in WorldContent.Flames do
		if included(flame.Position) then
			local _, root = Props.flamePedestal(parent, Content.drop(flame.Position), flame.Id, flame.Color, flame.Label)
			onUse(root, kindle(flame.Id))
		end
	end
	for _, entry in WorldContent.Inspectables do
		if included(entry.Position) then
			local position = Content.drop(entry.Position)
			local root = Props.inspectable(parent, position, entry.Id, entry.Action, entry.Label, entry.Color)
			Relics.place(parent, position, entry.Id, entry.Quest)
			root:SetAttribute("Quest", entry.Quest)
			onUse(root, inspect(entry))
		end
	end
	for _, updraft in WorldLayout.Updrafts do
		if included(updraft.Position) then
			Props.updraft(parent, updraft)
		end
	end
	Radiance.interest(parent)
end

return Content
