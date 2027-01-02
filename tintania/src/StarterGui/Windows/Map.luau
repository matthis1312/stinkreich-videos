--!nonstrict
--[[
	A map drawn on paper. Every place is as colourful as it really is; the rainbow above shows
	which stripes are back. Places one has been to can be reached from here at once.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Districts = require(ReplicatedStorage.Configurations.Districts)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local UI = require(ReplicatedStorage.Modules.UI)
local Window = require(ReplicatedStorage.Modules.UI.Window)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local own = Players.LocalPlayer
local WORLD = 1000 -- studs the map is wide
local ICONS = { Village = "Crown", Meadow = "Flower", Bay = "Drop", Hills = "Plane", Isles = "Star" }
-- Rounds that make the outline of a place, in shares of its radius
local SHAPES: { [string]: { any } } = {
	Village = { { 0, 0, 0.72 }, { -0.42, 0.2, 0.42 }, { 0.44, -0.16, 0.42 }, { 0.1, 0.44, 0.38 } },
	Meadow = { { 0, 0, 0.66 }, { -0.5, -0.12, 0.42 }, { 0.46, 0.18, 0.4 }, { -0.1, 0.42, 0.44 }, { 0.14, -0.42, 0.36 } },
	Bay = { { 0, -0.24, 0.52 }, { -0.5, -0.3, 0.34 }, { 0.52, -0.24, 0.36 }, { 0.34, 0.5, 0.24 }, { -0.36, 0.62, 0.2 } },
	Hills = { { 0, 0, 0.66 }, { 0.5, 0.1, 0.44 }, { -0.46, 0.08, 0.36 }, { 0.1, -0.4, 0.4 }, { 0.2, 0.44, 0.36 } },
	Isles = { { 0, 0, 0.42 }, { -0.56, 0.3, 0.3 }, { 0.54, 0.28, 0.3 }, { 0, 0.64, 0.26 }, { 0.06, -0.62, 0.32 }, { -0.6, -0.34, 0.22 }, { 0.66, -0.26, 0.24 } },
}

return function(root: Frame, trove: any, Client: any): any
	local window = Window.new(root, trove, Client, "Map", "Blue")
	local compact = UI.Compact
	local size = math.min(window.High, window.Wide * 0.62)
	local wide = window.Wide - size - 20
	local sea = UI.new("Frame", window.Body, { Name = "Sea", Size = UDim2.fromOffset(size, size), BackgroundColor3 = Hues.List.Blue.Pale, ClipsDescendants = true })
	UI.corner(sea, 20)
	UI.edge(sea)
	local panel = UI.new("Frame", window.Body, { Name = "Panel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, wide, 0, size), BackgroundColor3 = C.Page })
	UI.corner(panel, 18)
	UI.edge(panel)
	local world = Client.State.World
	local picked: any = own:GetAttribute("District") or "Village"

	local function spot(x: number, z: number): UDim2
		return UDim2.fromScale(0.5 + x / WORLD, 0.53 + z / WORLD)
	end

	-- The rainbow in the north, one line for every stripe
	for index, name in Hues.Order do
		local id = ({ "Village", "Hills", "Great", "Meadow", "Bay", "Isles" })[index]
		local lit = world:GetAttribute("Band_" .. id) == true
		pcall(function()
			local path = Instance.new("Path2D")
			path.Color3 = if lit then Hues.List[name].Main else C.White
			path.Thickness = size * 0.011
			path.ZIndex = 1
			local points = {}
			local radius = 0.44 - index * 0.0135
			for step = 0, 20 do
				local angle = math.pi * (1 + step / 20)
				table.insert(points, Path2DControlPoint.new(UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.46 + math.sin(angle) * radius * 0.96)))
			end
			path:SetControlPoints(points)
			path.Parent = sea
		end)
	end

	-- Dotted ways from the village to the other places
	for _, id in Districts.Order do
		local goal = Districts.List[id].Center
		if id ~= "Village" then
			for index = 1, 3 do
				local share = 0.36 + index * 0.075
				local dot = UI.new("Frame", sea, { Name = "Way", AnchorPoint = Vector2.new(0.5, 0.5), Position = spot(goal.X * share, goal.Z * share), Size = UDim2.fromOffset(size * 0.014, size * 0.014), BackgroundColor3 = C.Ink, ZIndex = 2 })
				UI.corner(dot, 0.5)
			end
		end
	end

	local islands = {}
	local fillPanel: () -> ()
	for _, id in Districts.Order do
		local district = Districts.List[id]
		local hue = Hues.List[district.Band]
		local radius = district.Radius / WORLD * size * 0.94
		local button = UI.new("TextButton", sea, { Name = id, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = spot(district.Center.X, district.Center.Z), Size = UDim2.fromOffset(radius * 2, radius * 2), BackgroundTransparency = 1, ZIndex = 3 })
		local fills = {}
		for index, round in SHAPES[id] do
			local across = round[3] * radius * 2
			for layer = 1, 2 do
				local grow = if layer == 1 then 7 else 0
				local item = UI.new("Frame", button, { Name = if layer == 1 then "Line" else "Fill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + round[1] / 2, 0.5 + round[2] / 2), Size = UDim2.fromOffset(across + grow, across + grow), BackgroundColor3 = C.Ink, ZIndex = layer + (if id == "Isles" or id == "Bay" then 0 else 0) })
				UI.corner(item, 0.5)
				if layer == 2 then
					fills[index] = item
				end
			end
		end
		local icon = UI.icon(button, (ICONS :: any)[id], radius * 0.62, C.Ink, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), ZIndex = 4 })
		local label = UI.label(button, "", math.max(16, math.floor(size * 0.034)), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.86), ZIndex = 5 })
		local scale = UI.new("UIScale", button)
		UI.press(button, function(hot)
			UI.tween(scale, C.Fast, { Scale = if hot then 1.06 else 1 })
		end, function()
			UI.Sound("Click")
			picked = id
			fillPanel()
		end)
		local state = world:FindFirstChild(id)
		local function paint()
			local bloom = state:GetAttribute("Mode") == "Bloom"
			local share = if bloom then 1 else state:GetAttribute("Progress") or 0
			local color = Hues.sketch(hue.Light):Lerp(hue.Light, math.min(1, share * 1.1))
			for _, fill in fills do
				fill.BackgroundColor3 = color
			end
			icon:SetColor(if share > 0.5 then hue.Deep else C.Ink)
			label.Text = if bloom then Words.get("Shine") else `{math.floor(share * 100)}%`
			if picked == id then
				fillPanel()
			end
		end
		islands[id] = { Button = button, Paint = paint }
		trove:Connect(state.AttributeChanged, paint)
	end

	fillPanel = function()
		UI.clear(panel)
		local id = picked
		local district = Districts.List[id]
		local hue = Hues.List[district.Band]
		local state = world:FindFirstChild(id)
		local bloom = state:GetAttribute("Mode") == "Bloom"
		local words = UI.frame(panel, { Name = "Words", Position = UDim2.fromOffset(18, if compact then 12 else 20), Size = UDim2.new(1, -36, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.list(words, "V", if compact then 5 else 10)
		UI.text(words, Words.pick(district.Name), "Heading", { LayoutOrder = 1, Size = UDim2.fromScale(1, 0), Wrap = true, TextSize = if compact then 24 else 31 })
		UI.text(words, Words.pick(district.Text), "Body", { LayoutOrder = 2, Size = UDim2.fromScale(1, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 17 else 20 })
		local mark = UI.frame(words, { LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 28) })
		UI.icon(mark, (ICONS :: any)[id], 26, hue.Deep)
		UI.text(mark, Words.pick(district.Landmark), "Strong", { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -36, 1, 0), TextSize = if compact then 17 else 19 })
		local share = state:GetAttribute("Progress") or 0
		local bar = UI.bar(words, { LayoutOrder = 4, Size = UDim2.new(1, -4, 0, 20) }, { Color = hue.Main, Back = C.Paper })
		bar:Set(if bloom then 1 else share, true)
		UI.text(words, if bloom then Words.get("Shine") else Words.get("Painted", math.floor(share * 100)), "Small", { LayoutOrder = 5 })
		local here = own:GetAttribute("District") == id
		local known = (Client.State.get("Places") or {})[id] == true
		local button = UI.button(panel, { Text = Words.get(if here then "Here" elseif known then "GoThere" else "NotYet"), Icon = if here then nil elseif known then "Plane" else "Lock", Style = if known and not here then "Go" else "Plain", Width = wide - 32, Height = if compact then 46 else 56, TextSize = if known then nil else 18 }, function()
			Net.send("Travel", id)
			Client.Interface.close()
		end, { Name = "Go", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14) })
		button:SetEnabled(known and not here)
	end
	for _, island in islands do
		island.Paint()
	end
	trove:Connect(own:GetAttributeChangedSignal("District"), fillPanel)
	trove:Add(Client.State.watch("Places", function()
		fillPanel()
	end))

	-- Everybody on the map: friends as dots, oneself as a pin that hops
	local function pin(): Frame
		local item = UI.frame(sea, { Name = "Pin", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(28, 36), ZIndex = 12 })
		local tip = UI.new("Frame", item, { Name = "Tip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.fromOffset(13, 13), Rotation = 45, BackgroundColor3 = C.Bad })
		UI.edge(tip, 3)
		local head = UI.new("Frame", item, { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Bad, ZIndex = 2 })
		UI.corner(head, 0.5)
		UI.edge(head, 3)
		local eye = UI.new("Frame", head, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = C.White, ZIndex = 3 })
		UI.corner(eye, 0.5)
		return item
	end
	local function friend(): Frame
		local item = UI.new("Frame", sea, { Name = "Friend", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = C.White, ZIndex = 11 })
		UI.corner(item, 0.5)
		UI.edge(item, 3)
		return item
	end

	local dots = {}
	return {
		Sheet = window.Sheet,
		Update = function()
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local body = character and character:FindFirstChild("HumanoidRootPart")
				local dot = dots[player]
				if not dot then
					dot = if player == own then pin() else friend()
					dots[player] = dot
				end
				dot.Visible = body ~= nil
				if body then
					local hop = if player == own then math.abs(math.sin(os.clock() * 3)) * 5 else 0
					dot.Position = spot(body.Position.X, body.Position.Z) - UDim2.fromOffset(0, hop)
				end
			end
			for player, dot in dots do
				if player.Parent == nil then
					dot:Destroy()
					dots[player] = nil
				end
			end
		end,
	}
end
