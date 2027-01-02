--!nonstrict
--[[
	Npcs
	The people of the world: their bodies, their small habits, and the marks over their
	heads when they have something to say to this player.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Creature = require(script.Parent.Creature)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)

local Npcs = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB

Npcs.All = {} :: { [string]: any }
Npcs.Talking = nil :: string?

local IDLES = {
	Elder = "ElderIdle",
	Guard = "GuardIdle",
	Smith = "SmithIdle",
	Villager = "VillagerIdle",
	Ronin = "RoninIdle",
	Spirit = "SpiritIdle",
	Ranger = "RangerIdle",
	Child = "ChildIdle",
	Scholar = "ScholarIdle",
}
local MARKS = {
	Offer = { Text = "!", Color = rgb(255, 210, 110) },
	Main = { Text = "!", Color = rgb(255, 120, 196) },
	TurnIn = { Text = "?", Color = rgb(255, 210, 110) },
	Talk = { Text = "\u{2026}", Color = rgb(150, 220, 255) },
}

local BLINK = 0.15

local holder: ScreenGui? = nil

local function mark(npc: any): any
	if not holder then
		local gui = Instance.new("ScreenGui")
		gui.Name = "QuestMarks"
		gui.ResetOnSpawn = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		holder = gui
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(2.2, 2.6)
	gui.StudsOffsetWorldSpace = V3(0, 4.9, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 190
	gui.ResetOnSpawn = false
	gui.Adornee = npc.Root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.Fondamento)
	label.TextScaled = true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = rgb(24, 12, 34)
	stroke.Transparency = 0.2
	stroke.Parent = label
	gui.Parent = holder
	return { Gui = gui, Label = label }
end

-- Which sign belongs over this head, seen with this player's quests.
function Npcs.refresh()
	local data = Client.State.Data
	if not data then
		return
	end
	for id, npc in Npcs.All do
		local kind = QuestLogic.marker(data, id)
		if kind == "Offer" and QuestLogic.isMainOffer(data, id) then
			kind = "Main"
		end
		npc.Marker = kind
		local style = if kind then MARKS[kind] else nil
		if style then
			npc.Mark = npc.Mark or mark(npc)
			npc.Mark.Label.Text = style.Text
			npc.Mark.Label.TextColor3 = style.Color
		end
		if npc.Mark then
			npc.Mark.Gui.Enabled = style ~= nil
		end
	end
end

local function add(root: Instance)
	if not root:IsA("BasePart") or not root:IsDescendantOf(Workspace) then
		return
	end
	local id = root:GetAttribute("Npc") or root.Name
	local config = NpcConfig.get(id)
	if not config then
		return
	end
	Npcs.All[id] = {
		Id = id,
		Root = root,
		Config = config,
		Home = MathUtil.yawOf(root.CFrame.LookVector),
		Yaw = MathUtil.yawOf(root.CFrame.LookVector),
		Scale = if config.Look.Build == "Child" then 0.72 else 1,
		Skip = 0,
		Blink = 1 + math.random() * 3,
	}
	Npcs.refresh()
end

local function drop(npc: any)
	if npc.Body then
		npc.Body:Release()
		npc.Body = nil
	end
end

local function remove(root: Instance)
	for id, npc in Npcs.All do
		if npc.Root == root then
			drop(npc)
			if npc.Mark then
				npc.Mark.Gui:Destroy()
			end
			Npcs.All[id] = nil
		end
	end
end

-- Somebody is being spoken to (nil ends it). `line` starts a new gesture.
function Npcs.talk(id: string?)
	Npcs.Talking = id
	local npc = if id then Npcs.All[id] else nil
	if npc and npc.Body then
		npc.Body:Play(if math.random() < 0.5 then "Talk1" else "Talk2")
	end
end

-- Where a conversation partner's face is.
function Npcs.face(id: string): Vector3?
	local npc = Npcs.All[id]
	if not npc then
		return nil
	end
	return if npc.Body then npc.Body:Point("Head", V3(0, 0.5 * npc.Scale, 0)) else npc.Root.Position + V3(0, 1.9, 0)
end

-- Eyes close for a moment every few seconds, mouths follow the words
local function face(npc: any, step: number)
	local actor = npc.Body.Actor
	npc.Blink -= step
	if npc.Blink <= -BLINK then
		npc.Blink = if math.random() < 0.16 then 0.1 else 1.8 + math.random() * 3.6
	end
	actor.Lids = if npc.Blink < 0 then 1 - math.abs(npc.Blink / BLINK * 2 + 1) ^ 3 else 0
	local open = 0
	if Npcs.Talking == npc.Id and Client.Dialogue.Speaking then
		local time = os.clock() * 15 * npc.Config.Voice
		open = math.clamp(0.35 + math.sin(time) * 0.6 + math.sin(time * 0.37) * 0.4, 0, 1)
	end
	actor.Mouth = MathUtil.approach(actor.Mouth, open, 24, step)
end

local wait = 0
function Npcs.Update(dt: number)
	local camera = Client.Camera.CFrame.Position
	local quality = Client.Settings.Quality
	local me = Client.Movement.Root
	local build = 1
	for id, npc in Npcs.All do
		local distance = (npc.Root.Position - camera).Magnitude
		if not npc.Body then
			if distance < quality.RigDistance and build > 0 then
				build -= 1
				local look = npc.Config.Look
				npc.Body = Creature.new("Npc" .. id, "Person", { Look = look, Scale = npc.Scale, Seed = #id }, IDLES[look.Build] or "VillagerIdle", Client.Vfx.Pool.Folder)
			else
				continue
			end
		elseif distance > quality.RigDistance * 1.2 then
			drop(npc)
			continue
		end
		npc.Skip += dt
		if distance > 90 and npc.Skip < 1 / 20 then
			continue
		end
		local step = math.min(npc.Skip, 0.12)
		npc.Skip = 0
		local body = npc.Body
		local feet = npc.Root.Position - V3(0, 2.8, 0)
		local wanted, look = npc.Home, 0
		if me then
			local to = me.Position - feet
			local flat = V3(to.X, 0, to.Z)
			if Npcs.Talking == id then
				wanted = MathUtil.yawOf(flat)
			elseif flat.Magnitude < 16 then
				-- Heads follow whoever walks past
				look = MathUtil.angleDelta(npc.Yaw, MathUtil.yawOf(flat))
				look = if math.abs(look) < 1.3 then math.clamp(look, -0.9, 0.9) else 0
			end
		end
		npc.Yaw = MathUtil.lerpAngle(npc.Yaw, wanted, 1 - math.exp(-5 * step))
		body.Actor.LookYaw = MathUtil.approach(body.Actor.LookYaw, look, 4, step)
		face(npc, step)
		body:Step(step, feet, npc.Yaw)
		if npc.Mark and npc.Mark.Gui.Enabled then
			npc.Mark.Gui.StudsOffsetWorldSpace = V3(0, (if npc.Scale < 1 then 2.7 else 4.3) + math.sin(os.clock() * 2.2) * 0.18, 0)
		end
	end
	wait -= dt
	if wait <= 0 then
		-- Levels and days pass without a message of their own
		wait = 5
		Npcs.refresh()
	end
end

function Npcs.Init()
	CollectionService:GetInstanceAddedSignal("Npc"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Npc"):Connect(remove)
	for _, root in CollectionService:GetTagged("Npc") do
		add(root)
	end
	Client.State.watch("Quests", Npcs.refresh)
	Client.State.watch("Level", Npcs.refresh)
end

return Npcs
