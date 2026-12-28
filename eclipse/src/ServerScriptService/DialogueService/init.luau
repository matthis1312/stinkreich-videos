--!nonstrict
--[[
	DialogueService
	Places the townsfolk and runs conversations. The server decides which lines and choices
	exist; the client shows them and answers with the index of a choice.

	A node is { Lines, Choices = { { Text, Kind, Run } } }. `Run` returns the next node or
	nil to end the conversation.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local EventBus = require(ServerScriptService.EventBus)
local Motion = require(ServerScriptService.EnemyService.Motion)
local Net = require(ReplicatedStorage.Modules.Net)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local Services = require(ServerScriptService.Services)

local DialogueService = {}

local TALK_DISTANCE = 22

local talks: { [Player]: any } = {}
local places: { [string]: Vector3 } = {}
local nextNode = 0

DialogueService.Places = places

local function near(player: Player, npcId: string): boolean
	local root = Services.CombatService.rootOf(player)
	local place = places[npcId]
	return root ~= nil and place ~= nil and (root.Position - place).Magnitude <= TALK_DISTANCE
end
DialogueService.near = near

-- Is a smith (or any other service) within reach?
function DialogueService.nearService(player: Player, service: string): boolean
	for id, npc in NpcConfig.Npcs do
		if npc.Service == service and near(player, id) then
			return true
		end
	end
	return false
end

function DialogueService.nearShop(player: Player, shop: string): boolean
	for id, npc in NpcConfig.Npcs do
		if npc.Shop == shop and near(player, id) then
			return true
		end
	end
	return false
end

--------------------------------------------------------------------------------
-- NODES
--------------------------------------------------------------------------------
local function show(player: Player, npcId: string, node: any)
	nextNode += 1
	local id = "n" .. nextNode
	talks[player] = { Npc = npcId, Node = id, Choices = node.Choices }
	local choices = {}
	for index, choice in node.Choices do
		choices[index] = { Text = choice.Text, Kind = choice.Kind, Quest = choice.Quest }
	end
	Net.fire(player, "Dialogue", { Npc = npcId, Node = id, Lines = node.Lines, Choices = choices, Quest = node.Quest })
end

local function close(player: Player)
	if talks[player] then
		talks[player] = nil
		Net.fire(player, "Dialogue", nil)
	end
end

local rootNode

local function offerNode(player: Player, npc: any, quest: any): any
	return {
		Lines = quest.Offer,
		Quest = quest.Id,
		Choices = {
			{
				Text = "I will do it.",
				Kind = "Accept",
				Run = function()
					Services.QuestService.start(player, quest.Id)
					return nil
				end,
			},
			{
				Text = "Not now.",
				Kind = "Leave",
				Run = function()
					return nil
				end,
			},
		},
	}
end

-- Handing in may lead straight into the next chapter.
local function turnInNode(player: Player, npc: any, quest: any): any
	return {
		Lines = quest.Complete,
		Quest = quest.Id,
		Choices = {
			{
				Text = "Continue",
				Kind = "TurnIn",
				Run = function()
					Services.QuestService.complete(player, quest.Id)
					local data = Services.PlayerData.data(player)
					local following = QuestLogic.forNpc(data, npc.Id)[1]
					if following and following.Quest.Type == "Main" and following.State == "Offer" then
						return offerNode(player, npc, following.Quest)
					end
					return nil
				end,
			},
		},
	}
end

local function talkNode(player: Player, npc: any, entry: any): any
	return {
		Lines = entry.Quest.Objectives[entry.Index].Lines,
		Quest = entry.Quest.Id,
		Choices = {
			{
				Text = "Continue",
				Kind = "Continue",
				Run = function()
					Services.QuestService.talked(player, npc.Id)
					return nil
				end,
			},
		},
	}
end

local function simpleNode(player: Player, npc: any, lines: { string }): any
	return {
		Lines = lines,
		Choices = {
			{
				Text = "Something else.",
				Kind = "Back",
				Run = function()
					return rootNode(player, npc, true)
				end,
			},
			{
				Text = "Farewell.",
				Kind = "Leave",
				Run = function()
					return nil
				end,
			},
		},
	}
end

function rootNode(player: Player, npc: any, returning: boolean?): any
	local data = Services.PlayerData.data(player)
	local quests = QuestLogic.forNpc(data, npc.Id)
	local first = quests[1]
	-- Story comes first: no menu between the player and the next beat
	if not returning and first then
		if first.State == "TurnIn" then
			return turnInNode(player, npc, first.Quest)
		elseif first.State == "Talk" then
			return talkNode(player, npc, first)
		elseif first.State == "Offer" and first.Quest.Type == "Main" then
			return offerNode(player, npc, first.Quest)
		end
	end
	local choices = {}
	for _, entry in quests do
		local quest = entry.Quest
		if #choices >= 3 then
			break
		end
		table.insert(choices, {
			Text = quest.Name,
			Kind = entry.State,
			Quest = quest.Id,
			Run = function()
				if entry.State == "TurnIn" then
					return turnInNode(player, npc, quest)
				elseif entry.State == "Offer" then
					return offerNode(player, npc, quest)
				elseif entry.State == "Talk" then
					return talkNode(player, npc, entry)
				end
				return simpleNode(player, npc, quest.Active)
			end,
		})
	end
	if npc.Shop then
		table.insert(choices, {
			Text = "Show me what you have.",
			Kind = "Shop",
			Run = function()
				Net.fire(player, "Shop", npc.Shop, npc.Id)
				return nil
			end,
		})
	end
	if npc.Service == "Forge" then
		table.insert(choices, {
			Text = "I need my gear tempered.",
			Kind = "Forge",
			Run = function()
				Net.fire(player, "Shop", "Forge", npc.Id)
				return nil
			end,
		})
	end
	for _, topic in npc.Topics do
		if #choices >= 7 then
			break
		end
		table.insert(choices, {
			Text = topic.Ask,
			Kind = "Topic",
			Run = function()
				return simpleNode(player, npc, topic.Tell)
			end,
		})
	end
	table.insert(choices, {
		Text = "Farewell.",
		Kind = "Leave",
		Run = function()
			return nil
		end,
	})
	return { Lines = if returning then { "What else?" } else QuestLogic.greeting(data, npc), Choices = choices }
end

function DialogueService.open(player: Player, npcId: string)
	local npc = NpcConfig.get(npcId)
	if npc and Services.PlayerData.data(player) and near(player, npcId) then
		EventBus.Talked:Fire(player, npcId)
		show(player, npcId, rootNode(player, npc))
	end
end

--------------------------------------------------------------------------------
-- PLACEMENT
--------------------------------------------------------------------------------
-- One invisible part per person; clients build the body and play the idle animation.
function DialogueService.build(regions: { [string]: boolean })
	local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
	local Props = require(ServerScriptService.WorldService.Kits.Props)
	local folder = Workspace:WaitForChild("NPCs")
	for id, npc in NpcConfig.Npcs do
		if regions[WorldLayout.regionAt(npc.Position)] and not folder:FindFirstChild(id) then
			local ground = Motion.floor(npc.Position, 5, 30) or npc.Position
			local face = Vector3.new(npc.Face.X - ground.X, 0, npc.Face.Z - ground.Z)
			local root = Instance.new("Part")
			root.Name = id
			root.Size = Vector3.new(2.4, 5.6, 2)
			root.CFrame = CFrame.lookAt(ground + Vector3.new(0, 2.8, 0), ground + Vector3.new(0, 2.8, 0) + face)
			root.Transparency = 1
			root.Anchored = true
			root.CastShadow = false
			root:SetAttribute("Npc", id)
			root:AddTag("Npc")
			local prompt = Props.prompt(root, "Talk", npc.Name, { Distance = 11 })
			prompt.Triggered:Connect(function(player: Player)
				DialogueService.open(player, id)
			end)
			root.Parent = folder
			places[id] = ground
		end
	end
end

function DialogueService.Init()
	Players.PlayerRemoving:Connect(function(player)
		talks[player] = nil
	end)
	EventBus.Died:Connect(close)
end

function DialogueService.Start()
	Net.on("DialogueChoice", function(player: Player, npcId: string, nodeId: string, index: number)
		local talk = talks[player]
		if not talk or talk.Npc ~= npcId or talk.Node ~= nodeId then
			return
		end
		local choice = talk.Choices[index]
		if not choice then
			return
		end
		if not near(player, npcId) then
			close(player)
			return
		end
		-- Answered once; a repeated packet finds nothing
		talk.Choices = {}
		local node = choice.Run()
		if node then
			show(player, npcId, node)
		else
			close(player)
		end
	end)
	Net.on("DialogueClose", function(player: Player)
		talks[player] = nil
	end)
end

return DialogueService
