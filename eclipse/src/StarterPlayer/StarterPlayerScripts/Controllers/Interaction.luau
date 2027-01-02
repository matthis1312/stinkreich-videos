--!nonstrict
--[[
	Interaction
	Everything the player can touch goes through engine prompts, so reach and triggering are
	checked by Roblox and the server. This controller decides which prompts make sense right
	now, lets the character reach for things, and answers with light and sound. The interface
	draws the prompt itself (see StarterGui/HUD).
]]

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Interaction = {}

local V3 = Vector3.new

Interaction.Shown = Signal.new() -- (prompt)
Interaction.Hidden = Signal.new() -- (prompt)
Interaction.Current = nil :: ProximityPrompt?

local visible: { ProximityPrompt } = {}

-- On a gamepad attack and interact share a button; the prompt wins while it is on screen.
function Interaction.claimsButton(): boolean
	return Interaction.Current ~= nil and ProximityPromptService.Enabled
end

local function shown(prompt: ProximityPrompt)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	table.insert(visible, prompt)
	Interaction.Current = prompt
	Interaction.Shown:Fire(prompt)
end

local function hidden(prompt: ProximityPrompt)
	local index = table.find(visible, prompt)
	if index then
		table.remove(visible, index)
		Interaction.Current = visible[#visible]
		Interaction.Hidden:Fire(prompt)
	end
end

--------------------------------------------------------------------------------
-- QUEST OBJECTS
--------------------------------------------------------------------------------
-- Things that only matter to a quest stay quiet until that quest asks for them.
local inspectables: { [BasePart]: boolean } = {}

local function wanted(part: BasePart): boolean
	local data = Client.State.Data
	local quest = QuestConfig.Quests[part:GetAttribute("Quest") or ""]
	local id = part:GetAttribute("Id")
	local active = data and quest and data.Quests.Active[quest.Id]
	if not active then
		return false
	end
	for _, index in QuestLogic.live(quest, active) do
		local objective = quest.Objectives[index]
		if objective.Id == id or (objective.Ids and table.find(objective.Ids, id)) then
			return not (active.Marks and active.Marks[id])
		end
	end
	return false
end

-- What somebody already took is gone for them; the next pilgrim still finds it.
local relics: { [Instance]: boolean } = {}

local function present(model: Instance): boolean
	local data = Client.State.Data
	local quest, id = model:GetAttribute("Quest") or "", model:GetAttribute("Id")
	if not data then
		return model:GetAttribute("Early") == true
	end
	local active = data.Quests.Active[quest]
	if active then
		return not (active.Marks and active.Marks[id])
	elseif data.Quests.Completed[quest] then
		return model:GetAttribute("Lasting") == true
	end
	return model:GetAttribute("Early") == true
end

local function show(model: Instance)
	local on = present(model)
	if relics[model] == on then
		return
	end
	relics[model] = on
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = if on then 0 else 1
		elseif item:IsA("Light") then
			item.Enabled = on
		elseif item:IsA("ParticleEmitter") then
			Client.Scenery.switch(item, on)
		end
	end
end

local function refresh()
	for model in relics do
		show(model)
	end
	for part in inspectables do
		local on = wanted(part)
		local prompt = part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = on
		end
		Client.Scenery.switch(part:FindFirstChildOfClass("ParticleEmitter"), on)
	end
end

--------------------------------------------------------------------------------
-- HANDS
--------------------------------------------------------------------------------
local REACH = { Rest = "Kneel", Attune = "Kneel", Open = "Kneel", Gather = "Kneel", Search = "Kneel" }

local function reach(prompt: ProximityPrompt)
	local part = prompt.Parent
	local root, mine = Client.Movement.Root, Client.Characters.Mine
	if not root or not mine or not part or not part:IsA("BasePart") or part:HasTag("Npc") or Client.Movement.Mode ~= "Ground" then
		return
	end
	local flat = MathUtil.flatUnit(part.Position - root.Position, Client.Movement.facing())
	Client.Movement.turnTo(MathUtil.yawOf(flat), 0.25)
	Client.Movement.root(0.45)
	mine:Draw(false)
	mine:Play(REACH[prompt.ActionText] or "Reach", { Speed = 1.25 })
end

--------------------------------------------------------------------------------
-- ANSWERS FROM THE WORLD
--------------------------------------------------------------------------------
local events: { [string]: (...any) -> () } = {}

local function spotOf(name: string): Vector3?
	local object = workspace.InteractiveObjects:FindFirstChild(name, true)
	local root = object and (object:FindFirstChild("Root") or object)
	return if root and root:IsA("BasePart") then root.Position else nil
end

function events.Rest(id: string, fresh: boolean)
	local vfx = Client.Vfx
	local spot = spotOf("Waystone_" .. id)
	if not spot then
		return
	end
	local base = spot - V3(0, 2.6, 0)
	local color = Color3.fromRGB(170, 184, 255)
	Client.Audio.at(if fresh then "Attune" else "Rest", spot)
	vfx.Shapes.sigil(base, if fresh then 13 else 9, if fresh then 2.6 else 1.6, color, "Arcane", { Spin = 30 })
	vfx.Shapes.gather(function()
		return spot + V3(0, 3, 0)
	end, if fresh then 16 else 9, 0.9, color, if fresh then 26 else 12)
	if fresh then
		vfx.Shapes.after(0.75, function()
			vfx.Shapes.pillar(base, 3, 46, 1.1, color)
			vfx.Shapes.ring(base + V3(0, 1, 0), 2, 26, 0.8, color, { Width = 1 })
			vfx.Shapes.flash(spot, color, 26, 5, 0.6)
			Client.Camera.shake(0.25, spot)
		end)
	end
end

function events.Chest(id: string)
	local chest = Client.Scenery.chest(id)
	local spot = spotOf("Chest_" .. id)
	if not chest or not spot then
		return
	end
	local color = ({ Iron = Color3.fromRGB(150, 196, 255), Royal = Color3.fromRGB(255, 208, 120), Eclipse = Color3.fromRGB(198, 120, 255) })[chest.Model:GetAttribute("Tier")] or Color3.fromRGB(255, 232, 190)
	Client.Audio.at("Chest", spot)
	Client.Vfx.Shapes.after(0.18, function()
		Client.Vfx.Pool.burst(CFrame.lookAlong(spot, Vector3.yAxis), "Star", 26, { Color = ColorSequence.new(Color3.new(1, 1, 1), color) })
		Client.Vfx.Shapes.flash(spot + V3(0, 1, 0), color, 14, 4, 0.7)
		Client.Vfx.Shapes.pillar(spot - V3(0, 1, 0), 1.2, 16, 0.7, color)
	end)
end

function events.Inspect(id: string)
	local spot = spotOf("Inspect_" .. id)
	if not spot then
		return
	end
	if string.sub(id, 1, 4) == "Bell" then
		local bell = nil
		for _, item in CollectionService:GetTagged("Bell") do
			if item:GetAttribute("BellId") == string.sub(id, 5) .. "Bell" then
				bell = item
			end
		end
		Client.Audio.at("Bell", if bell then bell:GetPivot().Position else spot)
		Client.Vfx.Shapes.ring(spot + V3(0, 4, 0), 1, 40, 1.4, RegionConfig.get("SkyKingdom").Color, { Width = 0.6 })
	elseif string.sub(id, 1, 4) == "Rift" then
		Client.Audio.at("VoidBurst", spot)
		Client.Vfx.Shapes.dome(spot, 11, 0.5, 0.7, RegionConfig.get("VoidLands").Color, { Transparency = 0.35 })
		Client.Vfx.Shapes.after(0.6, function()
			Client.Vfx.Shapes.ring(spot, 1, 26, 0.7, RegionConfig.get("VoidLands").Color, { Width = 1.1 })
			Client.Camera.shake(0.45, spot)
		end)
	else
		Client.Audio.at("Inspect", spot)
		Client.Vfx.Pool.burst(spot, "Star", 14, { Color = ColorSequence.new(Color3.fromRGB(255, 236, 190)) })
	end
end

function events.Travel(id: string)
	local root = Client.Movement.Root
	if root then
		Client.Audio.play("Travel")
		Client.Movement.root(0.8)
		Client.Vfx.Shapes.pillar(root.Position - V3(0, 3, 0), 3.4, 40, 0.6, Color3.fromRGB(170, 184, 255))
		Client.Vfx.Shapes.ring(root.Position, 1, 14, 0.5, Color3.fromRGB(170, 184, 255), { Width = 0.7 })
	end
	Client.Vfx.Screen.fade(1, 0.4)
	for _, stone in WorldLayout.Waystones do
		if stone.Id == id then
			Interaction.Destination = stone
		end
	end
end

--------------------------------------------------------------------------------
function Interaction.Init()
	ProximityPromptService.MaxPromptsVisible = 1
	ProximityPromptService.PromptShown:Connect(shown)
	ProximityPromptService.PromptHidden:Connect(hidden)
	ProximityPromptService.PromptTriggered:Connect(reach)
	Client.Input.LockChanged:Connect(function(locked: boolean)
		ProximityPromptService.Enabled = not locked
	end)
	Net.on("WorldEvent", function(kind: string, ...: any)
		local handler = events[kind]
		if handler then
			handler(...)
		end
	end)
end

function Interaction.Start()
	CollectionService:GetInstanceAddedSignal("Inspectable"):Connect(function(part)
		inspectables[part :: BasePart] = true
		task.defer(refresh)
	end)
	CollectionService:GetInstanceRemovedSignal("Inspectable"):Connect(function(part)
		inspectables[part :: BasePart] = nil
	end)
	for _, part in CollectionService:GetTagged("Inspectable") do
		inspectables[part :: BasePart] = true
	end
	CollectionService:GetInstanceAddedSignal("Relic"):Connect(function(model)
		task.defer(show, model)
	end)
	CollectionService:GetInstanceRemovedSignal("Relic"):Connect(function(model)
		relics[model] = nil
	end)
	for _, model in CollectionService:GetTagged("Relic") do
		show(model)
	end
	Client.State.watch("Quests", refresh)
	refresh()
end

return Interaction
