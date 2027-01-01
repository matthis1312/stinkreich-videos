--!nonstrict
--[[
	Map
	The known world: the land, the islands above it and the caverns below. Drag to move,
	wheel or pinch to come closer. Attuned waystones can be travelled to from here.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local EchoConfig = require(ReplicatedStorage.Configurations.EchoConfig)
local Navigator = require(StarterGui:WaitForChild("HUD"):WaitForChild("Navigator"))
local Net = require(ReplicatedStorage.Modules.Net)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local QuestLogic = require(ReplicatedStorage.Shared.QuestLogic)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Relief = require(script.Parent.Relief)
local UI = require(ReplicatedStorage.Modules.UI)
local WorldContent = require(ReplicatedStorage.Configurations.WorldContent)
local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new
local K, T = Enum.KeyCode, Enum.UserInputType

local LAYERS = {
	{ Id = "Land", Text = "Land" },
	{ Id = "Sky", Text = "Sky" },
	{ Id = "Depths", Text = "Depths" },
}
local LAYER_OF: { [string]: string } = { FallenKingdom = "Land", CelestialForest = "Land", VoidLands = "Land", SkyKingdom = "Sky", ForgottenDepths = "Depths" }
-- Where a region's name is written
local NAMES: { [string]: Vector3 } = {
	FallenKingdom = Vector3.new(-150, 0, 240),
	CelestialForest = Vector3.new(-960, 0, -60),
	VoidLands = Vector3.new(960, 0, -30),
	SkyKingdom = Vector3.new(0, 0, -980),
	ForgottenDepths = Vector3.new(230, 0, -130),
}
local ECHO_LETTER: { [string]: string } = { FallenKingdom = "K", CelestialForest = "F", ForgottenDepths = "D", SkyKingdom = "S", VoidLands = "V" }

return function(root: Frame, trove: any, Client: any, argument: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local edge, top = if compact then 20 else 56, if compact then 66 else 112
	local tall = canvas.Y - top - (if compact then 14 else 44)
	local sideWide = if compact then 300 else 400
	local gap = if compact then 12 else 22
	local window = V2(canvas.X - edge * 2 - sideWide - gap, tall)
	local api: any = {}

	local data = State.Data
	local body = Client.Movement.Root
	local here = if body then body.Position else WorldLayout.Start.Position
	local seen = data.Unlocks.Regions

	----------------------------------------------------------------------------
	-- THE SHEET
	----------------------------------------------------------------------------
	local frame = UI.new("Frame", root, { Name = "Window", Position = offset(edge, top), Size = offset(window.X, window.Y), BackgroundColor3 = Relief.Dark, ClipsDescendants = true })
	UI.corner(frame)
	local border = UI.frame(root, { Name = "Border", Position = offset(edge, top), Size = offset(window.X, window.Y), ZIndex = 4 })
	UI.corner(border)
	UI.stroke(border, C.Line, 0.5)
	UI.corners(border, C.Corona)
	local touchpad = UI.new("TextButton", frame, { Name = "Pad", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = scale(1, 1), Selectable = false })
	local sheet = UI.frame(frame, { Name = "Sheet" })
	local relief = Relief.get(seen, compact)
	relief.Parent = sheet
	trove:Add(function()
		-- The picture outlives the page
		relief.Parent = nil
	end)
	local dim = UI.new("Frame", sheet, { Name = "Dim", Size = scale(1, 1), BackgroundColor3 = C.Ink, BackgroundTransparency = 1, ZIndex = 2 })
	local shapes = UI.frame(sheet, { Name = "Shapes", Size = scale(1, 1), ZIndex = 3 })
	local marks = UI.frame(sheet, { Name = "Marks", Size = scale(1, 1), ZIndex = 5 })

	-- At 1 the whole world fits into the window
	local base = math.min(window.X / Relief.Width, window.Y / Relief.Height)
	local zoom, goalZoom = 2.1, 2.1
	local focus, goalFocus = Relief.project(here), Relief.project(here) -- middle of the view, 0..1
	local layer = LAYER_OF[WorldLayout.regionAt(here)] or "Land"
	local selected: any = nil
	local markers: { any } = {}
	local tubes: { any } = {}

	local function size(at: number?): Vector2
		return V2(Relief.Width, Relief.Height) * base * (at or zoom)
	end
	local function keepInside(point: Vector2, at: number?): Vector2
		local whole = size(at)
		local function axis(value: number, wide: number, view: number): number
			local half = view / 2 / wide
			return if half >= 0.5 then 0.5 else math.clamp(value, half, 1 - half)
		end
		return V2(axis(point.X, whole.X, window.X), axis(point.Y, whole.Y, window.Y))
	end
	local function place()
		local whole = size()
		focus = keepInside(focus)
		sheet.Size = offset(whole.X, whole.Y)
		sheet.Position = offset(window.X / 2 - focus.X * whole.X, window.Y / 2 - focus.Y * whole.Y)
		Relief.resize(base * zoom)
		for _, tube in tubes do
			if tube.Line then
				tube.Line.Thickness = math.max(tube.Radius * 2 * base * zoom, 1)
			end
		end
		for _, marker in markers do
			if marker.Label then
				marker.Label.Visible = zoom >= marker.From or marker == selected
			end
		end
	end
	local function zoomTo(value: number, anchor: Vector2?)
		local before = size()
		goalZoom = math.clamp(value, 1, 6)
		if anchor then
			-- What is under the pointer stays under it
			local aim = focus + (anchor - window / 2) / before
			local after = size(goalZoom)
			goalFocus = aim - (anchor - window / 2) / after
		end
	end

	----------------------------------------------------------------------------
	-- ISLANDS AND CAVERNS
	----------------------------------------------------------------------------
	local function disc(x: number, z: number, radius: number, color: Color3, line: Color3, order: number)
		local spot = Relief.project(Vector3.new(x, 0, z))
		local item = UI.new("Frame", shapes, { Name = "Disc", AnchorPoint = V2(0.5, 0.5), Position = scale(spot.X, spot.Y), Size = scale(radius * 2 / Relief.Width, radius * 2 / Relief.Height), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = order })
		UI.corner(item, 0.5)
		UI.new("UIGradient", item, { Rotation = 60, Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.16), color:Lerp(C.Ink, 0.45)) })
		UI.stroke(item, line, 0.35, 1.5)
	end

	local function drawShapes()
		UI.clear(shapes)
		for _, tube in tubes do
			if tube.Line then
				tube.Line:Destroy()
			end
		end
		table.clear(tubes)
		dim.BackgroundTransparency = if layer == "Land" then 1 else 0.3
		if layer == "Sky" then
			local color = RegionConfig.get("SkyKingdom").Color
			for _, island in WorldLayout.Islands do
				disc(island.Position.X, island.Position.Z, island.R, Color3.fromRGB(112, 106, 148), color, 2)
			end
		elseif layer == "Depths" then
			local color = RegionConfig.get("ForgottenDepths").Color
			local stone = Color3.fromRGB(58, 62, 92)
			local known = {}
			for _, cavern in WorldLayout.Depths.Caverns do
				known[cavern.Id] = cavern
			end
			local vault = data.Unlocks.Landmarks.HiddenVault == true
			for _, tunnel in WorldLayout.Depths.Tunnels do
				if tunnel.B ~= "HiddenVault" or vault then
					local a, b = known[tunnel.A], known[tunnel.B]
					local from, to = Relief.project(Vector3.new(a.X, 0, a.Z)), Relief.project(Vector3.new(b.X, 0, b.Z))
					local ok, line = pcall(function()
						local path: any = Instance.new("Path2D")
						path.Color3 = stone:Lerp(C.Ink, 0.3)
						path.Thickness = 1
						path:SetControlPoints({ Path2DControlPoint.new(scale(from.X, from.Y)), Path2DControlPoint.new(scale(to.X, to.Y)) })
						path.Parent = shapes
						return path
					end)
					table.insert(tubes, { Line = if ok then line else nil, Radius = tunnel.R * 0.62 })
				end
			end
			for _, cavern in WorldLayout.Depths.Caverns do
				if cavern.Id ~= "HiddenVault" or vault then
					disc(cavern.X, cavern.Z, cavern.R, stone, color, 3)
				end
			end
			local lake = WorldLayout.Depths.Lake
			disc(lake.X, lake.Z, lake.R, Color3.fromRGB(28, 52, 92), Color3.fromRGB(96, 150, 220), 4)
		end
	end

	----------------------------------------------------------------------------
	-- MARKERS
	----------------------------------------------------------------------------
	local side: any
	local function choose(marker: any)
		if selected and selected.Ring then
			selected.Ring.Transparency = 1
		end
		selected = marker
		if marker and marker.Ring then
			marker.Ring.Transparency = 0
		end
		side()
		place()
	end

	-- info: Id, Kind, Name, Position, Icon, Color, Size, From (zoom at which the name shows)
	local function mark(info: any): any
		local spot = Relief.project(info.Position)
		local wide = info.Size or (if compact then 30 else 32)
		local hit = UI.finger(wide)
		local button = UI.new("TextButton", marks, { Name = info.Kind .. info.Id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = scale(spot.X, spot.Y), Size = offset(hit, hit), ZIndex = info.Order or 2 })
		local plate = UI.new("Frame", button, { Name = "Plate", AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(wide, wide), BackgroundColor3 = C.Ink, BackgroundTransparency = if info.Bare then 1 else 0.25 })
		UI.corner(plate, 0.5)
		if not info.Bare then
			UI.stroke(plate, info.Color, 0.3, 1.5)
		end
		local halo = UI.frame(button, { Name = "Halo", AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(wide + 12, wide + 12) })
		UI.corner(halo, 0.5)
		info.Ring = UI.stroke(halo, C.Text, 1, 2)
		if info.Icon then
			info.Picture = UI.icon(plate, info.Icon, wide * 0.62, info.Color, { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5) })
		end
		if info.Name then
			info.Label = UI.text(button, info.Name, "Strong", { AnchorPoint = V2(0.5, if info.Above then 1 else 0), Position = UDim2.new(0.5, 0, 0.5, (wide / 2 + 3) * (if info.Above then -1 else 1)), TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 16 else 18, TextStrokeTransparency = 0.35, TextStrokeColor3 = C.Ink, TextColor3 = info.Text or C.Text })
		end
		info.From = info.From or 1.8
		info.Button = button
		UI.press(button, function(hot)
			if info ~= selected then
				info.Ring.Transparency = if hot then 0.5 else 1
			end
			if hot and Client.Input.Device == "Gamepad" then
				goalFocus = Relief.project(info.Position)
				choose(info)
			end
		end, function()
			UI.Sound("Click")
			choose(info)
		end)
		table.insert(markers, info)
		return info
	end

	local me: any
	local friends: { [Player]: any } = {}
	local questMark: any

	-- The quest to show: the one asked for, else the one being followed
	local function questGoal(): (any, Vector3?)
		local wanted = argument and argument.Quest and QuestConfig.get(argument.Quest)
		if wanted then
			local active = data.Quests.Active[wanted.Id]
			local goal = if active then QuestLogic.destination(data, wanted, active) else { Npc = wanted.Giver }
			return wanted, Navigator.locate(goal, here)
		end
		local quest, active = Navigator.tracked(data)
		if not quest then
			return nil, nil
		end
		return quest, Navigator.locate(if active then QuestLogic.destination(data, quest, active) else { Npc = quest.Giver }, here)
	end

	local function onLayer(position: Vector3): boolean
		return LAYER_OF[WorldLayout.regionAt(position)] == layer
	end

	local function drawMarks()
		UI.clear(marks)
		table.clear(markers)
		table.clear(friends)
		me, questMark = nil, nil
		for _, id in RegionConfig.Order do
			if seen[id] and LAYER_OF[id] == layer then
				local spot = Relief.project(NAMES[id])
				UI.text(marks, string.upper(RegionConfig.get(id).Name), "Title", { AnchorPoint = V2(0.5, 0.5), Position = scale(spot.X, spot.Y), TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 20 else 27, TextTransparency = 0.45, TextColor3 = RegionConfig.get(id).Color:Lerp(Color3.new(1, 1, 1), 0.5), ZIndex = 1 })
			end
		end
		-- People who sell or make things, once their place is known
		for id, npc in NpcConfig.Npcs do
			if (npc.Shop or npc.Service) and onLayer(npc.Position) and seen[WorldLayout.regionAt(npc.Position)] then
				mark({ Id = id, Kind = "Npc", Name = npc.Name, Position = npc.Position, Icon = if npc.Service == "Forge" then "Anvil" else "Coin", Color = C.Good, Size = if compact then 22 else 24, From = 4.2, Order = 2 })
			end
		end
		for _, place_ in WorldLayout.Landmarks do
			if data.Unlocks.Landmarks[place_.Id] and onLayer(place_.Position) then
				local stone = Navigator.byId(WorldLayout.Waystones, place_.Id)
				if not (stone and data.Unlocks.Waystones[stone.Id]) then
					mark({ Id = place_.Id, Kind = "Landmark", Name = place_.Name, Position = place_.Position, Icon = if place_.Secret then "Eye" else "Landmark", Color = if place_.Secret then C.Gold else C.Soft, Size = if compact then 24 else 27, From = 2.4, Order = 3, Place = place_ })
				end
			end
		end
		for boss, arena in WorldLayout.Arenas do
			if (data.Unlocks.Bosses[boss] or 0) > 0 and onLayer(arena.Gate) then
				local config = BossConfig.Bosses[boss]
				mark({ Id = boss, Kind = "Boss", Name = if config then config.Name else boss, Position = arena.Center, Icon = "Boss", Color = C.Soft, Size = if compact then 26 else 30, From = 2.4, Order = 4 })
			end
		end
		for _, stone in WorldLayout.Waystones do
			if data.Unlocks.Waystones[stone.Id] and onLayer(stone.Position) then
				mark({ Id = stone.Id, Kind = "Waystone", Name = stone.Name, Position = stone.Position, Icon = "Waystone", Color = C.EnergyBright, Size = if compact then 32 else 36, From = 1.5, Order = 6, Stone = stone })
			end
		end
		local quest, spot = questGoal()
		if quest and spot and onLayer(spot) then
			-- Light falls on where to go next; everything else on the map stays in the dark
			local at = Relief.project(spot)
			for index, size_ in { 230, 196, 162, 128, 94, 60 } do
				local glow = UI.new("Frame", marks, { Name = "Light" .. index, AnchorPoint = V2(0.5, 0.5), Position = scale(at.X, at.Y), Size = offset(size_, size_), BackgroundColor3 = C.Gold, BackgroundTransparency = 0.968, ZIndex = 1 })
				UI.corner(glow, 0.5)
			end
			questMark = mark({ Id = quest.Id, Kind = "Quest", Name = quest.Name, Position = spot, Icon = "Quest", Color = C.Gold, Text = C.Gold, Size = if compact then 34 else 42, From = 1, Order = 7, Quest = quest, Above = true })
		end
		for _, player in Players:GetPlayers() do
			if player ~= Players.LocalPlayer and player.Character and Client.Interface.Party then
				for _, member in Client.Interface.Party.Members do
					if member.UserId == player.UserId then
						friends[player] = mark({ Id = tostring(player.UserId), Kind = "Friend", Name = player.DisplayName, Position = here, Icon = "Person", Color = C.Good, Size = 26, From = 1, Order = 8 })
					end
				end
			end
		end
		if onLayer(here) then
			me = mark({ Id = "Me", Kind = "Me", Position = here, Icon = "Pointer", Color = C.Text, Size = if compact then 30 else 34, Bare = true, Order = 9 })
			me.Button.Active = false
			me.Button.Selectable = false
			me.Button.Interactable = false
		end
	end

	----------------------------------------------------------------------------
	-- THE SIDE
	----------------------------------------------------------------------------
	local panel = UI.panel(root, { Name = "Side", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -edge, 0, top), Size = offset(sideWide, tall) })
	local pad = if compact then 16 else 28
	local wide = sideWide - pad * 2
	local tabs
	local function setLayer(id: string)
		layer = id
		tabs:Select(id)
		selected = nil
		drawShapes()
		drawMarks()
		if id ~= "Land" then
			goalFocus = Relief.project(NAMES[if id == "Sky" then "SkyKingdom" else "ForgottenDepths"])
			goalZoom = math.max(goalZoom, 2.6)
		end
		place()
		side()
	end
	tabs = UI.tabs(panel, { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 6 else 14) }, LAYERS, setLayer, { Pad = if compact then 14 else 20, TextSize = if compact then 18 else 21 })
	local content = UI.frame(panel, { Name = "Content", Position = offset(pad, if compact then 62 else 84), Size = offset(wide, tall - (if compact then 74 else 108)) })

	local function count(list: { any }, region: string, known: (any) -> boolean): (number, number)
		local have, all = 0, 0
		for _, entry in list do
			if WorldLayout.regionAt(entry.Position or entry[3]) == region and not entry.Secret then
				all += 1
				if known(entry) then
					have += 1
				end
			end
		end
		return have, all
	end

	-- What there is to find in a region, and how much of it has been found
	local function regionInfo(list: Instance, id: string)
		local region = RegionConfig.get(id)
		UI.text(list, region.Name, "Heading", { LayoutOrder = 1, TextSize = if compact then 25 else 34, TextColor3 = region.Color:Lerp(Color3.new(1, 1, 1), 0.4) })
		UI.text(list, `{region.Subtitle}`, "Quote", { LayoutOrder = 2, Size = offset(wide - 10, 0), Wrap = true, TextSize = if compact then 18 else 23 })
		UI.text(list, `Levels {region.Levels[1]} to {region.Levels[2]}`, "Small", { LayoutOrder = 3, TextSize = if compact then 16 else 19 })
		UI.frame(list, { LayoutOrder = 4, Size = offset(10, 4) })
		local places, allPlaces = count(WorldLayout.Landmarks, id, function(entry)
			return data.Unlocks.Landmarks[entry.Id] == true
		end)
		local stones, allStones = count(WorldLayout.Waystones, id, function(entry)
			return data.Unlocks.Waystones[entry.Id] == true
		end)
		local echoes, allEchoes = 0, 0
		for echo in EchoConfig.Echoes do
			if string.sub(echo, 1, 1) == ECHO_LETTER[id] then
				allEchoes += 1
				if data.Unlocks.Echoes[echo] then
					echoes += 1
				end
			end
		end
		local chests, allChests = count(WorldContent.Chests, id, function(entry)
			return data.Chests[entry[1]] ~= nil
		end)
		for index, row in {
			{ "Landmark", "Landmarks", places, allPlaces },
			{ "Waystone", "Waystones", stones, allStones },
			{ "Echo", "Echo Fragments", echoes, allEchoes },
			{ "Chest", "Chests", chests, allChests },
		} do
			local line = UI.frame(list, { Name = row[2], LayoutOrder = 4 + index, Size = offset(wide - 10, if compact then 26 else 36) })
			local full = row[3] >= row[4]
			UI.icon(line, row[1], if compact then 18 else 22, if full then C.Gold else C.Faint, { AnchorPoint = V2(0, 0.5), Position = scale(0, 0.5) })
			UI.text(line, row[2], "Body", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0), TextColor3 = C.Soft, TextSize = if compact then 18 else 21 })
			UI.text(line, `{row[3]} / {row[4]}`, "Strong", { AnchorPoint = V2(1, 0.5), Position = scale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if full then C.Gold else C.Text, TextSize = if compact then 18 else 21 })
		end
	end

	side = function()
		UI.clear(content)
		api.Travel = nil
		local foot = if selected and selected.Stone then 76 else 0
		local list = UI.scroll(content, { Name = "List", Size = UDim2.new(1, 8, 1, -foot) }, if compact then 3 else 6)
		if selected and selected.Kind ~= "Me" then
			local words = {
				Waystone = "Rest here to heal and fill your flasks.",
				Npc = selected.Kind == "Npc" and NpcConfig.Npcs[selected.Id] and NpcConfig.Npcs[selected.Id].Title,
				Landmark = if selected.Place and selected.Place.Secret then "Not many have stood here." else "A place you have been to.",
				Boss = "What waited here has been faced. It can be faced again.",
				Friend = "Walks with you.",
				Quest = selected.Quest and selected.Quest.Summary,
			}
			UI.text(list, selected.Name, "Heading", { LayoutOrder = 1, Size = offset(wide - 10, 0), Wrap = true, TextSize = if compact then 25 else 34, TextColor3 = if selected.Kind == "Quest" then C.Gold else C.Text })
			UI.text(list, words[selected.Kind] or "", "Body", { LayoutOrder = 2, Size = offset(wide - 10, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 18 else 21 })
			if Client.Movement.Root then
				UI.text(list, `{UI.count((selected.Position - Client.Movement.Root.Position).Magnitude * 0.28)} m away`, "Small", { LayoutOrder = 3 })
			end
			UI.frame(list, { LayoutOrder = 4, Size = offset(10, if compact then 4 else 14) })
		end
		if not (selected and compact) then
			local region = WorldLayout.regionAt(if selected then selected.Position else here)
			if LAYER_OF[region] ~= layer then
				region = if layer == "Sky" then "SkyKingdom" elseif layer == "Depths" then "ForgottenDepths" else "FallenKingdom"
			end
			if seen[region] then
				local holder = UI.frame(list, { Name = "Region", LayoutOrder = 5, Size = offset(wide - 6, 0), AutomaticSize = Enum.AutomaticSize.Y })
				UI.list(holder, "V", if compact then 3 else 6)
				regionInfo(holder, region)
			else
				UI.text(list, "Uncharted", "Heading", { LayoutOrder = 6, TextSize = if compact then 25 else 34, TextColor3 = C.Faint })
				UI.text(list, "No one who went there has drawn a map.", "Quote", { LayoutOrder = 7, Size = offset(wide - 10, 0), Wrap = true, TextColor3 = C.Faint, TextSize = if compact then 18 else 23 })
			end
		end
		if selected and selected.Stone then
			local stone = selected.Stone
			local fighting = State.attribute("InCombat") == true
			local button = UI.button(content, { Text = if fighting then "Not while fighting" else "Travel here", Icon = "Waystone", Style = "Primary", Width = wide, Height = if compact then 52 else 58, Sound = "Travel" }, function()
				Net.send("FastTravel", stone.Id)
				Client.Interface.close()
			end, { AnchorPoint = V2(0, 1), Position = scale(0, 1) })
			button:SetEnabled(not fighting)
			api.Travel = button
			Client.Interface.select(button.Root)
		end
	end

	----------------------------------------------------------------------------
	-- MOVING ABOUT
	----------------------------------------------------------------------------
	local fingers: any = {} -- touch or "Mouse" -> where it was
	local dragging = false
	local push = Vector2.zero
	local pull = 0
	local function spotOf(input: InputObject): Vector2
		local corner = frame.AbsolutePosition
		return V2((input.Position.X - corner.X) / UI.Scale, (input.Position.Y - corner.Y) / UI.Scale)
	end
	local function spread(): number?
		local list = {}
		for _, spot in fingers do
			table.insert(list, spot)
		end
		return if #list >= 2 then (list[1] - list[2]).Magnitude else nil
	end
	trove:Connect(touchpad.InputBegan, function(input: InputObject)
		if input.UserInputType == T.MouseButton1 or input.UserInputType == T.Touch then
			fingers[if input.UserInputType == T.Touch then input else "Mouse"] = spotOf(input)
			dragging = true
		end
	end)
	trove:Connect(UserInputService.InputChanged, function(input: InputObject)
		local kind = input.UserInputType
		if kind == T.MouseWheel then
			local spot = spotOf(input)
			if spot.X > 0 and spot.Y > 0 and spot.X < window.X and spot.Y < window.Y then
				zoomTo(goalZoom * (if input.Position.Z > 0 then 1.22 else 1 / 1.22), spot)
			end
		elseif kind == T.MouseMovement or kind == T.Touch then
			local key = if kind == T.Touch then input else "Mouse"
			local before = fingers[key]
			if before then
				local wideBefore = spread()
				local spot = spotOf(input)
				fingers[key] = spot
				local wideNow = spread()
				if wideBefore and wideNow then
					zoomTo(goalZoom * wideNow / math.max(wideBefore, 1), spot)
					zoom = goalZoom
					focus = goalFocus
				else
					focus -= (spot - before) / size()
					goalFocus = focus
				end
			end
		elseif input.KeyCode == K.Thumbstick2 then
			push = if input.Position.Magnitude > 0.18 then V2(input.Position.X, -input.Position.Y) else Vector2.zero
		elseif input.KeyCode == K.ButtonR2 or input.KeyCode == K.ButtonL2 then
			pull = if input.Position.Z > 0.15 then (if input.KeyCode == K.ButtonR2 then 1 else -1) else 0
		end
	end)
	trove:Connect(UserInputService.InputEnded, function(input: InputObject)
		if input.UserInputType == T.Touch then
			fingers[input] = nil
		elseif input.UserInputType == T.MouseButton1 then
			fingers.Mouse = nil
		end
		dragging = next(fingers) ~= nil
	end)

	-- Buttons for everyone without a wheel
	local tools = UI.frame(root, { Name = "Tools", AnchorPoint = V2(1, 1), Position = offset(edge + window.X - 12, top + window.Y - 12), Size = offset(0, UI.finger(48)), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5 })
	UI.list(tools, "H", 8, "Right")
	local square = UI.finger(48)
	UI.button(tools, { Icon = "Target", Name = "Here", Width = square, Height = square }, function()
		local home = LAYER_OF[WorldLayout.regionAt(here)]
		if home and home ~= layer then
			setLayer(home)
		end
		goalFocus = Relief.project(here)
	end, { LayoutOrder = 1 })
	UI.button(tools, { Icon = "Minus", Name = "Out", Width = square, Height = square }, function()
		zoomTo(goalZoom / 1.45)
	end, { LayoutOrder = 2 })
	UI.button(tools, { Icon = "Plus", Name = "In", Width = square, Height = square }, function()
		zoomTo(goalZoom * 1.45)
	end, { LayoutOrder = 3 })

	----------------------------------------------------------------------------
	local wanted, aim = questGoal()
	if argument and argument.Quest and wanted and aim then
		layer = LAYER_OF[WorldLayout.regionAt(aim)] or layer
		focus = Relief.project(aim)
		goalFocus = focus
	end
	tabs:Select(layer)
	drawShapes()
	drawMarks()
	if argument and argument.Quest and questMark then
		choose(questMark)
	else
		side()
	end
	place()
	trove:Add(State.watch("Quests", function()
		drawMarks()
		place()
	end))

	api.Markers = markers
	api.Choose = function(kind: string, id: string): boolean
		for _, marker in markers do
			if marker.Kind == kind and marker.Id == id then
				choose(marker)
				goalFocus = Relief.project(marker.Position)
				return true
			end
		end
		return false
	end
	api.Layer = setLayer
	api.Zoom = function(value: number?): number
		if value then
			zoomTo(value)
		end
		return zoom
	end
	api.Focus = tools:FindFirstChild("Here")
	local clock = 0
	local drawing = not Relief.isDone()
	function api.Update(dt: number)
		clock += dt
		if drawing then
			-- New lines appear while the land is still being drawn
			drawing = not Relief.isDone()
			Relief.resize(base * zoom)
		end
		if push.Magnitude > 0 then
			goalFocus += push * dt * 760 / size()
		end
		if pull ~= 0 then
			zoomTo(goalZoom * (1 + pull * dt * 1.6))
		end
		if not dragging then
			goalFocus = keepInside(goalFocus, goalZoom)
		end
		local ease = 1 - math.exp(-14 * dt)
		if math.abs(goalZoom - zoom) > 0.002 or (goalFocus - focus).Magnitude > 0.0002 then
			zoom += (goalZoom - zoom) * ease
			focus = focus:Lerp(goalFocus, ease)
			place()
		end
		local root_ = Client.Movement.Root
		if me and root_ then
			local spot = Relief.project(root_.Position)
			me.Button.Position = scale(spot.X, spot.Y)
			local facing = root_.CFrame.LookVector
			me.Picture.Frame.Rotation = math.deg(math.atan2(facing.X, -facing.Z))
		end
		for player, marker in friends do
			local character = player.Character
			local pivot = character and character:GetPivot().Position
			if pivot then
				local spot = Relief.project(pivot)
				marker.Button.Position = scale(spot.X, spot.Y)
				marker.Position = pivot
				marker.Button.Visible = onLayer(pivot)
			end
		end
		if questMark then
			local plate = questMark.Button:FindFirstChild("Plate") :: Frame
			local beat = 1 + 0.08 * math.sin(clock * 4)
			plate.Size = offset((if compact then 30 else 34) * beat, (if compact then 30 else 34) * beat)
		end
	end
	return api
end
