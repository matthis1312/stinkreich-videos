--!nonstrict
--[[
	Journal
	Everything the player has taken on, heard and achieved: quests, Echo Fragments,
	achievements and titles.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local EchoConfig = require(ReplicatedStorage.Configurations.EchoConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Rewards = require(script.Parent.Rewards)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset = UDim2.fromOffset
local V2 = Vector2.new

local SECTIONS = {
	{ Id = "Quests", Text = "Quests", Icon = "Quest" },
	{ Id = "Echoes", Text = "Echoes", Icon = "Echo" },
	{ Id = "Deeds", Text = "Achievements", Icon = "Crown" },
	{ Id = "Titles", Text = "Titles", Icon = "Person" },
}
local KINDS = {
	{ "Main", "The Last Awakening", C.Gold },
	{ "Boss", "Boss Hunts", C.Danger },
	{ "Side", "Side Quests", C.Corona },
	{ "Hidden", "Hidden", C.Awakening },
	{ "Exploration", "Exploration", C.Good },
	{ "Daily", "Daily Tasks", C.EnergyBright },
}
-- The first letter of an Echo says where it was lost
local ECHO_REGIONS = { { "K", "FallenKingdom" }, { "F", "CelestialForest" }, { "D", "ForgottenDepths" }, { "S", "SkyKingdom" }, { "V", "VoidLands" } }

local section = "Quests"
local chosenQuest: string? = nil
local chosenRegion = "K"

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local edge, top = if compact then 20 else 56, if compact then 64 else 106
	local tall = canvas.Y - top - (if compact then 12 else 44)
	local wide = math.min(canvas.X - edge * 2, 1440)
	local left = math.floor((canvas.X - wide) / 2)
	local tabHigh = UI.finger(if compact then 44 else 52)
	local bodyTop = top + tabHigh + (if compact then 4 else 12)
	local bodyHigh = tall - tabHigh - (if compact then 4 else 12)
	local gap = if compact then 12 else 22
	local listWide = math.floor(wide * (if compact then 0.4 else 0.36))
	local sheetWide = wide - listWide - gap
	local api: any = {}
	local dirty = true

	local body = UI.frame(root, { Name = "Body", Position = offset(left, bodyTop), Size = offset(wide, bodyHigh) })
	local tabs
	local function pick(id: string)
		section = id
		dirty = true
	end
	tabs = UI.tabs(root, { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, top) }, SECTIONS, pick, { Height = tabHigh, Pad = if compact then 14 else 20, TextSize = if compact then 19 else 22 })

	local function panel(x: number, width: number): (Frame, ScrollingFrame, number)
		local item = UI.panel(body, { Position = offset(x, 0), Size = offset(width, bodyHigh) })
		local pad = if compact then 14 else 26
		local list = UI.scroll(item, { Name = "List", Position = offset(pad - 2, if compact then 10 else 20), Size = UDim2.new(1, -pad - 2, 1, if compact then -20 else -40) }, if compact then 5 else 8)
		return item, list, width - pad * 2 - 14
	end

	local function head(list: Instance, order: number, text: string, color: Color3, width: number, aside: string?)
		local item = UI.frame(list, { Name = "Head", LayoutOrder = order, Size = offset(width, if compact then 30 else 42) })
		UI.text(item, text, "Strong", { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 2, 1, -4), TextColor3 = color, TextSize = if compact then 17 else 19 })
		if aside then
			UI.text(item, aside, "Small", { AnchorPoint = V2(1, 1), Position = UDim2.new(1, -2, 1, -4), TextXAlignment = Enum.TextXAlignment.Right })
		end
	end

	----------------------------------------------------------------------------
	-- QUESTS
	----------------------------------------------------------------------------
	local function quests()
		local data = State.Data
		local _, list, width = panel(0, listWide)
		local sheet, page, pageWide = panel(listWide + gap, sheetWide)
		local order = 0
		local first: string? = nil
		local rows = {}
		local function row(quest: any, state: string, color: Color3)
			order += 1
			first = first or quest.Id
			local item = UI.new("TextButton", list, { Name = quest.Id, Text = "", AutoButtonColor = false, LayoutOrder = order, Size = offset(width, UI.finger(if compact then 44 else 52)), BackgroundColor3 = C.Raised, BackgroundTransparency = 0.7 })
			UI.corner(item)
			local line = UI.stroke(item, color, 1)
			local icon = if state == "Done" then "Check" elseif state == "Ready" then "Check" elseif data.Quests.Tracked == quest.Id then "Target" else nil
			if icon then
				UI.icon(item, icon, 18, if state == "Done" then C.Faint else C.Gold, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0) })
			end
			UI.text(item, quest.Name, "Strong", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), TextColor3 = if state == "Done" or state == "Offer" then C.Soft else C.Text, TextSize = if compact then 19 else 22 })
			rows[quest.Id] = line
			UI.press(item, function(hot)
				item.BackgroundTransparency = if hot then 0.35 else 0.7
			end, function()
				UI.Sound("Click")
				chosenQuest = quest.Id
				dirty = true
			end)
		end
		for _, kind in KINDS do
			local found = {}
			for id in data.Quests.Active do
				local quest = QuestConfig.get(id)
				if quest and quest.Type == kind[1] then
					table.insert(found, quest)
				end
			end
			table.sort(found, function(a, b)
				return a.Level < b.Level or (a.Level == b.Level and a.Id < b.Id)
			end)
			if #found > 0 then
				order += 1
				head(list, order, kind[2], kind[3], width)
				for _, quest in found do
					row(quest, if QuestLogic.isReady(quest, data.Quests.Active[quest.Id]) then "Ready" else "Active", kind[3])
				end
			end
		end
		local offers, done = {}, {}
		for _, quest in QuestConfig.Quests do
			if quest.Giver and QuestLogic.isAvailable(data, quest) then
				table.insert(offers, quest)
			elseif data.Quests.Completed[quest.Id] and quest.Type ~= "Daily" then
				table.insert(done, quest)
			end
		end
		local function byLevel(a: any, b: any): boolean
			return a.Level < b.Level or (a.Level == b.Level and a.Id < b.Id)
		end
		table.sort(offers, byLevel)
		table.sort(done, byLevel)
		if #offers > 0 then
			order += 1
			head(list, order, "People who need you", C.Soft, width)
			for _, quest in offers do
				row(quest, "Offer", C.Soft)
			end
		end
		if #done > 0 then
			order += 1
			head(list, order, "Finished", C.Faint, width, tostring(#done))
			for _, quest in done do
				row(quest, "Done", C.Faint)
			end
		end
		local function known(id: string?): boolean
			return id ~= nil and rows[id] ~= nil
		end
		if not known(chosenQuest) then
			local data_ = data.Quests.Tracked
			chosenQuest = if known(data_) then data_ else first
		end
		local quest = chosenQuest and QuestConfig.get(chosenQuest)
		if not quest then
			UI.text(page, "Nothing is asked of you. Enjoy it while it lasts.", "Quote", { TextColor3 = C.Faint })
			return
		end
		rows[quest.Id].Transparency = 0.1

		-- The chosen quest
		local active = data.Quests.Active[quest.Id]
		local finished = not active and data.Quests.Completed[quest.Id] ~= nil
		local kind = KINDS[1]
		for _, entry in KINDS do
			if entry[1] == quest.Type then
				kind = entry
			end
		end
		page.Size = UDim2.new(1, page.Size.X.Offset, 1, if compact then -76 else -112)
		UI.text(page, if quest.Region then `{kind[2]}   {UI.tint(RegionConfig.get(quest.Region).Name, C.Faint)}` else kind[2], "Strong", { LayoutOrder = 1, TextColor3 = kind[3], TextSize = if compact then 17 else 19 })
		UI.text(page, quest.Name, "Title", { LayoutOrder = 2, TextSize = if compact then 30 else 46 })
		UI.text(page, quest.Summary, "Story", { LayoutOrder = 3, Size = offset(pageWide, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 20 else 26 })
		UI.frame(page, { LayoutOrder = 4, Size = offset(10, if compact then 2 else 8) })
		if not active and not finished then
			UI.text(page, `Speak with {QuestLogic.npcName(quest.Giver)}.`, "Large", { LayoutOrder = 5, TextColor3 = C.Gold })
		else
			local live = {}
			if active then
				for _, index in QuestLogic.live(quest, active) do
					live[index] = true
				end
			end
			for index, objective in quest.Objectives do
				local ok = finished or QuestLogic.objectiveDone(quest, active, index)
				if ok or live[index] then
					local item = UI.frame(page, { Name = "Objective", LayoutOrder = 10 + index, Size = offset(pageWide, 0), AutomaticSize = Enum.AutomaticSize.Y })
					if ok then
						UI.icon(item, "Check", 19, C.Good, { Position = offset(2, 5) })
					else
						UI.diamond(item, 10, kind[3], { Position = offset(12, if compact then 14 else 16) })
					end
					local count = if objective.Count > 1 and active then `  {UI.tint(`{math.min(QuestLogic.progress(active, index), objective.Count)} / {objective.Count}`, C.Gold)}` else ""
					UI.text(item, objective.Text .. count, "Body", { Position = offset(34, 0), Size = offset(pageWide - 40, 0), Wrap = true, TextColor3 = if ok then C.Faint else C.Text, TextSize = if compact then 20 else 24 })
				end
			end
			if active and QuestLogic.isReady(quest, active) and quest.TurnIn then
				UI.text(page, `Return to {QuestLogic.npcName(quest.TurnIn)}.`, "Large", { LayoutOrder = 60, TextColor3 = C.Gold })
			end
		end
		if not finished then
			UI.frame(page, { LayoutOrder = 70, Size = offset(10, if compact then 2 else 10) })
			UI.text(page, "Rewards", "Strong", { LayoutOrder = 71, TextColor3 = C.Faint, TextSize = if compact then 17 else 19 })
			Rewards.show(page, quest, { LayoutOrder = 72 }, { Width = pageWide, TextSize = if compact then 19 else 22 })
		end

		local buttons = UI.frame(sheet, { Name = "Buttons", AnchorPoint = V2(0, 1), Position = UDim2.new(0, if compact then 14 else 26, 1, if compact then -12 else -26), Size = offset(pageWide, if compact then 50 else 54) })
		UI.list(buttons, "H", 12)
		if active then
			local tracked = data.Quests.Tracked == quest.Id
			local follow = UI.button(buttons, { Text = if tracked then "Following" else "Follow", Icon = "Target", Style = "Primary", Height = if compact then 48 else 52 }, function()
				Net.send("QuestAction", "Track", quest.Id)
			end, { LayoutOrder = 1 })
			follow:SetEnabled(not tracked)
			api.Follow = follow
		end
		if active or not finished then
			UI.button(buttons, { Text = "Show on map", Icon = "Map", Height = if compact then 48 else 52 }, function()
				Client.Interface.open("Map", { Quest = quest.Id })
			end, { LayoutOrder = 2 })
		end
		if active and quest.Type == "Side" then
			UI.button(buttons, { Text = "Give up", Style = "Ghost", Color = C.Danger, Height = if compact then 48 else 52 }, function()
				Net.send("QuestAction", "Abandon", quest.Id)
			end, { LayoutOrder = 3 })
		end
	end

	----------------------------------------------------------------------------
	-- ECHOES
	----------------------------------------------------------------------------
	local function echoes()
		local data = State.Data
		local _, list, width = panel(0, listWide)
		local _, page, pageWide = panel(listWide + gap, sheetWide)
		local total = 0
		for _ in data.Unlocks.Echoes do
			total += 1
		end
		UI.text(list, "Echo Fragments", "Heading", { LayoutOrder = 1, TextSize = if compact then 26 else 36 })
		UI.text(list, `{total} of {EchoConfig.Total} remembered. Voices that were not finished yet; listen for a hum when one is near.`, "Body", { LayoutOrder = 2, Size = offset(width, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 18 else 21 })
		UI.frame(list, { LayoutOrder = 3, Size = offset(10, 4) })
		for index, pair in ECHO_REGIONS do
			local region = RegionConfig.get(pair[2])
			local have, all = 0, 0
			for id in EchoConfig.Echoes do
				if string.sub(id, 1, 1) == pair[1] then
					all += 1
					if data.Unlocks.Echoes[id] then
						have += 1
					end
				end
			end
			local on = chosenRegion == pair[1]
			local item = UI.new("TextButton", list, { Name = pair[2], Text = "", AutoButtonColor = false, LayoutOrder = 3 + index, Size = offset(width, UI.finger(if compact then 46 else 62)), BackgroundColor3 = C.Raised, BackgroundTransparency = if on then 0.3 else 0.7 })
			UI.corner(item)
			UI.stroke(item, region.Color, if on then 0.1 else 1)
			UI.text(item, region.Name, "Strong", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), TextSize = if compact then 19 else 22 })
			UI.text(item, `{have} / {all}`, "Strong", { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if have == all then C.Gold else C.Soft })
			UI.press(item, function() end, function()
				chosenRegion = pair[1]
				UI.Sound("Click")
				dirty = true
			end)
		end
		for index = 1, 6 do
			local id = chosenRegion .. index
			local echo = EchoConfig.Echoes[id]
			if echo then
				local have = data.Unlocks.Echoes[id] == true
				local item = UI.frame(page, { Name = id, LayoutOrder = index, Size = offset(pageWide, 0), AutomaticSize = Enum.AutomaticSize.Y })
				UI.list(item, "V", 2)
				UI.text(item, if have then echo.Title else "A voice, somewhere", "Name", { LayoutOrder = 1, TextColor3 = if have then C.Text else C.Faint, TextSize = if compact then 23 else 29 })
				if have then
					UI.text(item, echo.Text, "Quote", { LayoutOrder = 2, Size = offset(pageWide, 0), Wrap = true, TextSize = if compact then 20 else 25 })
				end
				UI.frame(item, { LayoutOrder = 3, Size = offset(10, if compact then 3 else 8) })
				UI.divider(item, { LayoutOrder = 4, Size = offset(pageWide, 1) })
			end
		end
	end

	----------------------------------------------------------------------------
	-- ACHIEVEMENTS AND TITLES
	----------------------------------------------------------------------------
	local function grid(columns: number, high: number): (ScrollingFrame, number)
		local _, list, width = panel(0, wide)
		local layout = list:FindFirstChildOfClass("UIListLayout")
		if layout then
			layout:Destroy()
		end
		local space = if compact then 8 else 14
		local cell = math.floor((width - (columns - 1) * space) / columns)
		UI.new("UIGridLayout", list, { CellSize = offset(cell, high), CellPadding = offset(space, space), SortOrder = Enum.SortOrder.LayoutOrder })
		return list, cell
	end

	local function deeds()
		local data = State.Data
		local list, cell = grid(if compact then 2 else 3, if compact then 84 else 112)
		for index, id in AchievementConfig.Order do
			local deed = AchievementConfig.Achievements[id]
			local done = data.Achievements[id] ~= nil and data.Achievements[id] ~= false
			local item = UI.new("Frame", list, { Name = id, LayoutOrder = if done then index + 100 else index, BackgroundColor3 = C.Raised, BackgroundTransparency = if done then 0.35 else 0.7 })
			UI.corner(item)
			UI.stroke(item, if done then C.Gold else C.Line, if done then 0.45 else 0.8)
			UI.text(item, deed.Name, "Strong", { Position = offset(16, if compact then 7 else 13), TextColor3 = if done then C.Gold else C.Text, TextSize = if compact then 19 else 23 })
			UI.text(item, deed.Text, "Small", { Position = offset(16, if compact then 30 else 42), Size = offset(cell - 32, 24), TextTruncate = Enum.TextTruncate.AtEnd, TextSize = if compact then 16 else 19 })
			local shards = UI.frame(item, { AnchorPoint = V2(1, 0), Position = UDim2.new(1, -14, 0, if compact then 7 else 13), Size = offset(0, 26), AutomaticSize = Enum.AutomaticSize.X })
			UI.list(shards, "H", 5, "Right")
			if done then
				UI.icon(shards, "Check", 20, C.Gold)
			else
				UI.text(shards, tostring(deed.Shards), "Strong", { TextColor3 = C.Soft, TextSize = 18 })
				UI.icon(shards, "Shard", 17, C.Corona, { LayoutOrder = 1 })
			end
			local value = if deed.Stat == "Level" then data.Level else data.Stats[deed.Stat] or 0
			local bar = UI.bar(item, { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 16, 1, if compact then -12 else -18), Size = offset(cell - (if compact then 120 else 150), 5) }, { Color = if done then C.Gold else C.Corona, Trail = false })
			bar:Set(if done then 1 else value / deed.Goal, true)
			UI.text(item, if done then "" else `{UI.count(math.min(value, deed.Goal))} / {UI.count(deed.Goal)}`, "Tiny", { AnchorPoint = V2(1, 1), Position = UDim2.new(1, -16, 1, if compact then -5 else -11), TextXAlignment = Enum.TextXAlignment.Right })
		end
	end

	local function titles()
		local data = State.Data
		local list, cell = grid(if compact then 3 else 4, if compact then 70 else 94)
		for index, id in AchievementConfig.TitleOrder do
			local title = AchievementConfig.Titles[id]
			local have = data.Unlocks.Titles[id] == true
			local used = data.Title == id
			local item = UI.new("TextButton", list, { Name = id, Text = "", AutoButtonColor = false, Active = have, LayoutOrder = if have then index else index + 100, BackgroundColor3 = C.Raised, BackgroundTransparency = if used then 0.1 elseif have then 0.5 else 0.8 })
			UI.corner(item)
			local line = UI.stroke(item, if have then title.Color else C.Line, if used then 0 else 0.75, if used then 2 else 1)
			UI.text(item, title.Name, "Name", { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 9 else 15), TextColor3 = if have then title.Color else C.Faint, TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 21 else 27 })
			UI.text(item, if used then "Worn" else title.Hint, "Tiny", { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -8 else -14), Size = offset(cell - 16, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if used then C.Gold else C.Soft })
			if have then
				UI.press(item, function(hot)
					line.Transparency = if used then 0 elseif hot then 0.15 else 0.75
				end, function()
					UI.Sound("Equip")
					Net.send("SetTitle", id)
				end)
			end
		end
	end

	local BUILD: { [string]: () -> () } = { Quests = quests, Echoes = echoes, Deeds = deeds, Titles = titles }
	local function show()
		dirty = false
		UI.clear(body)
		tabs:Select(section)
		if State.Data then
			BUILD[section]()
		end
	end
	for _, path in { "Quests", "Unlocks", "Achievements", "Title" } do
		trove:Add(State.watch(path, function()
			dirty = true
		end))
	end
	show()
	api.Show = pick
	api.Body = body
	api.Choose = function(id: string)
		chosenQuest = id
		dirty = true
	end
	function api.Update()
		if dirty then
			show()
		end
	end
	return api
end
