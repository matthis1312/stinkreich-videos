--!nonstrict
--[[
	Tracker
	The current quest and what it asks for next, top right. Finished objectives get a check
	for a moment and make room for the next one.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Navigator = require(script.Parent.Navigator)
local Net = require(ReplicatedStorage.Modules.Net)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset = UDim2.fromOffset

local KINDS: { [string]: { any } } = {
	Main = { "The Last Awakening", C.Gold },
	Side = { "Side Quest", C.Corona },
	Exploration = { "Exploration", C.Good },
	Boss = { "Boss Hunt", C.Danger },
	Daily = { "Daily Task", C.EnergyBright },
	Hidden = { "Hidden", C.Awakening },
}

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local wide = if UI.Compact then 270 else 370
	local box = UI.frame(root, { Name = "Box", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if UI.Compact then -16 else -36, 0, if UI.Compact then 52 else 64), Size = offset(wide, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local mist = UI.mist(box, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 130, 0, -34), Size = UDim2.new(1, 240, 1, 68) }, 0.62, "Right")
	local veil = mist:FindFirstChild("Sheet") :: Frame
	local list = UI.frame(box, { Name = "List", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	UI.list(list, "V", 5, "Right")

	local function row(order: number, text: string, color: Color3, icon: string?, iconColor: Color3?)
		local item = UI.frame(list, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order })
		UI.text(item, text, "Body", { Size = UDim2.new(1, -30, 0, 0), Wrap = true, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color, TextStrokeTransparency = 0.7, TextSize = if UI.Compact then 18 else 20 })
		if icon then
			UI.icon(item, icon, 16, iconColor, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 5) })
		else
			UI.diamond(item, 8, iconColor or C.Line, { Position = UDim2.new(1, -8, 0, 13) })
		end
	end

	local function build()
		UI.clear(list)
		local data = State.Data
		local body = Client.Movement.Root
		if not data then
			return
		end
		local quest, active, _, detour = Navigator.goal(data, if body then body.Position else Vector3.zero)
		box.Visible = quest ~= nil
		if not quest then
			return
		end
		local kind = KINDS[quest.Type] or KINDS.Side
		UI.text(list, kind[1], "Label", { TextColor3 = kind[2], LayoutOrder = 1, TextStrokeTransparency = 0.7 })
		UI.text(list, quest.Name, "Name", { LayoutOrder = 2, TextSize = if UI.Compact then 24 else 29, TextStrokeTransparency = 0.7 })
		if not active then
			row(3, `Speak with {QuestLogic.npcName(quest.Giver)}`, C.Text, nil, kind[2])
		elseif QuestLogic.isReady(quest, active) then
			row(3, if quest.TurnIn then `Return to {QuestLogic.npcName(quest.TurnIn)}` else "Done", C.Text, "Check", kind[2])
		else
			for _, index in QuestLogic.live(quest, active) do
				local objective = quest.Objectives[index]
				local count = objective.Count
				local suffix = if count > 1 then `  <font color="#{kind[2]:ToHex()}">{QuestLogic.progress(active, index)}/{count}</font>` else ""
				row(2 + index, objective.Text .. suffix, C.Text, nil, kind[2])
			end
		end
		if detour then
			row(90, `The way leads to {detour}`, C.Soft, "Right", C.Soft)
		end
	end

	trove:Add(State.watch("Quests", build))
	trove:Add(State.watch("Unlocks", build))
	trove:Add(Client.Sky.RegionChanged:Connect(build))
	trove:Add(Client.Movement.Spawned:Connect(build))
	build()

	-- A short pulse when something moved forward
	trove:Add(Net.on("QuestEvent", function(kind: string)
		if kind == "Progress" or kind == "Started" then
			veil.BackgroundColor3 = C.Corona:Lerp(C.Ink, 0.5)
			UI.tween(veil, C.Slow, { BackgroundColor3 = C.Ink })
		end
	end))
	return {}
end
