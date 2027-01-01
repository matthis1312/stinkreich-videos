--!nonstrict
--[[
	Title
	The name of the game above the valley, and the way in. New characters choose their path
	here before they wake.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local UI = require(ReplicatedStorage.Modules.UI)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	local Interface = Client.Interface
	-- Somebody is already out there (Studio, or a rebuilt interface): no title needed
	if Client.Movement.Character then
		Players.LocalPlayer:SetAttribute("InterfaceReady", true)
		task.defer(Interface.setTitle, false)
		return {}
	end

	Interface.Title = true
	Client.Input.lock("Title")
	Client.Audio.Music.Scene = "Menu"
	local shot = WorldLayout.Overture
	Client.Camera.direct(function(_, time)
		-- A very slow drift, so the picture never stands still
		local sway = Vector3.new(math.sin(time * 0.11) * 7, math.sin(time * 0.17) * 1.6, 0)
		return CFrame.lookAt(shot.Eye + sway, shot.Target + sway * 1.6), shot.Fov
	end, 0.001)

	local pages = trove:Extend()
	local leaving = false
	local show: (string) -> ()

	--------------------------------------------------------------------------------
	-- LEAVING
	--------------------------------------------------------------------------------
	local function begin(school: string?)
		if leaving then
			return
		end
		leaving = true
		UI.Sound("Travel")
		Client.Vfx.Screen.fade(1, 0.7)
		task.spawn(function()
			task.wait(0.75)
			-- Asked again until the server has put us into the world
			while root.Parent and not Client.Movement.Character do
				Net.send("RequestSpawn", school)
				local deadline = os.clock() + 9
				while os.clock() < deadline and not Client.Movement.Character and root.Parent do
					task.wait(0.1)
				end
			end
		end)
	end

	local function arrived()
		Client.Audio.Music.Scene = "World"
		Client.Input.unlock("Title")
		if not Client.Cinematics.Playing then
			Client.Camera.release(0.001)
			Client.Vfx.Screen.fade(0, 1.1)
		end
		Interface.setTitle(false)
	end
	trove:Add(Client.Movement.Spawned:Connect(function()
		-- The first awakening starts a moment later and takes the camera itself
		task.delay(0.35, function()
			if Interface.Title then
				arrived()
			end
		end)
	end))

	--------------------------------------------------------------------------------
	-- THE NAME
	--------------------------------------------------------------------------------
	local function logo(parent: Instance, size: number): Frame
		local holder = UI.frame(parent, { Name = "Logo", Size = offset(size * 5.1, size * 1.5) })
		local sun = UI.new("Frame", holder, { Name = "Sun", AnchorPoint = Vector2.new(0.5, 0.5), Position = offset(size * 1.07, size * 0.53), Size = offset(size * 1.16, size * 1.16), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.45 })
		UI.corner(sun, 0.5)
		local rim = UI.stroke(sun, C.Corona:Lerp(Color3.new(1, 1, 1), 0.4), 0, math.max(size * 0.014, 1.5))
		local light = UI.fade(rim, -60, { { 0, 0 }, { 0.5, 0.55 }, { 1, 1 } })
		-- Letters are set one by one to give them room
		local x = 0
		for index, letter in { "E", "C", "L", "I", "P", "S", "E" } do
			local width = ({ E = 0.66, C = 0.76, L = 0.64, I = 0.44, P = 0.66, S = 0.62 })[letter] * size
			UI.text(holder, letter, "Display", { Name = letter .. index, Position = offset(x, 0), Size = offset(width, size), TextSize = size, TextXAlignment = Enum.TextXAlignment.Center })
			x += width + size * 0.03
		end
		UI.text(holder, "The Last Awakening", "Title", { Position = offset(size * 0.07, size * 1.16), TextSize = math.floor(size * 0.27), TextColor3 = C.Soft })
		pages:Add(task.spawn(function()
			while sun.Parent do
				light.Rotation = -60 + math.sin(os.clock() * 0.35) * 28
				task.wait(1 / 30)
			end
		end))
		return holder
	end

	local views: { [string]: () -> () } = {}

	--------------------------------------------------------------------------------
	-- THE FIRST PAGE
	--------------------------------------------------------------------------------
	function views.Home()
		local compact = UI.Compact
		UI.veil(root, { Size = scale(0.62, 1) }, 0, { { 0, 0.18 }, { 0.5, 0.45 }, { 1, 1 } })
		local left = if compact then 60 else 130
		local column = UI.frame(root, { Name = "Home", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, left, 0.5, 0), Size = offset(760, if compact then 440 else 640) })
		local size = if compact then 100 else 150
		logo(column, size)

		local data = Client.State.Data
		local new = not data or data.School == ""
		local menu = UI.frame(column, { Name = "Menu", Position = offset(6, size * 1.5 + (if compact then 30 else 74)), Size = offset(420, 300) })
		UI.list(menu, "V", if compact then 8 else 12)
		if not new then
			local school = AbilityConfig.Schools[data.School]
			local stone = nil
			for _, entry in WorldLayout.Waystones do
				if entry.Id == data.LastWaystone then
					stone = entry
				end
			end
			local place = if stone then `{stone.Name}, {RegionConfig.get(stone.Region).Name}` else "Shrine of First Light"
			local line = UI.frame(menu, { Name = "Story", Size = offset(420, if compact then 50 else 60), LayoutOrder = 0 })
			UI.text(line, `Level {data.Level}  <font color="#{school.Color:ToHex()}">{school.Name}</font>`, "Name", {})
			UI.text(line, place, "Small", { Position = offset(0, if compact then 26 else 31) })
		end
		local first
		local function entry(order: number, text: string, style: string, action: () -> ())
			local button = UI.button(menu, { Text = text, Style = style, Width = 300, Height = if compact then 50 else 54, TextSize = 23 }, action, { LayoutOrder = order })
			first = first or button.Root
		end
		entry(1, if new then "Begin" else "Continue", "Primary", function()
			if new then
				show("Path")
			else
				begin(nil)
			end
		end)
		entry(2, "Settings", "Quiet", function()
			show("Settings")
		end)
		if Client.State.Volatile then
			UI.text(menu, "Saving is not available right now. Progress of this session will be lost.", "Small", { LayoutOrder = 5, Size = offset(420, 0), Wrap = true, TextColor3 = C.Danger })
		end
		UI.text(root, "Best with sound", "Tiny", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -22), TextColor3 = C.Faint })
		Interface.select(first)
		column.Position = UDim2.new(0, left - 30, 0.5, 0)
		UI.tween(column, C.Slow, { Position = UDim2.new(0, left, 0.5, 0) })
	end

	function views.Settings()
		UI.veil(root, {}, 0, { { 0, 0.25 }, { 1, 0.4 } })
		local folder = game:GetService("StarterGui"):FindFirstChild("SettingsUI")
		local module = folder and folder:FindFirstChild("Settings")
		if module then
			(require(module) :: any)(UI.frame(root, { Name = "Settings", Size = scale(1, 1) }), pages, Client, { Back = function()
				show("Home")
			end })
		end
	end

	--------------------------------------------------------------------------------
	-- CHOOSING A PATH
	--------------------------------------------------------------------------------
	function views.Path()
		local compact = UI.Compact
		UI.veil(root, {}, 90, { { 0, 0.12 }, { 0.5, 0.3 }, { 1, 0.1 } })
		local head = UI.frame(root, { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 18 else 76), Size = offset(1000, 110) })
		UI.list(head, "V", 2, "Center")
		UI.text(head, "What did the dark leave you?", "Title", { TextSize = if compact then 36 else 54 })
		UI.text(head, "Your first abilities come from here. Later, every path is open.", if compact then "Small" else "Body", { LayoutOrder = 1, TextColor3 = C.Soft })

		local gap = if compact then 12 else 22
		local wide = if compact then math.min(270, math.floor((UI.Canvas.X - 60 - gap * 3) / 4)) else 350
		local tall = if compact then 372 else 560
		local row = UI.frame(root, { Name = "Paths", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 92 else 226), Size = offset(wide * 4 + gap * 3, tall) })
		UI.list(row, "H", gap, "Center", "Top")

		local chosen: string? = nil
		local cards = {}
		local foot = UI.frame(root, { Name = "Foot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -16 else -66), Size = offset(700, 60) })
		UI.list(foot, "H", 14, "Center")
		UI.button(foot, { Text = "Back", Width = 150, Height = 52 }, function()
			show("Home")
		end)
		local go = UI.button(foot, { Text = "Wake up", Style = "Primary", Width = 290, Height = 52, TextSize = 23 }, function()
			if chosen then
				begin(chosen)
			end
		end, { LayoutOrder = 1 })
		go:SetEnabled(false)

		for index, id in AbilityConfig.SchoolOrder do
			local school = AbilityConfig.Schools[id]
			local card = UI.new("TextButton", row, { Name = id, Text = "", AutoButtonColor = false, LayoutOrder = index, Size = offset(wide, tall), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, ClipsDescendants = true })
			UI.corner(card, 6)
			UI.new("UIGradient", card, { Rotation = 90, Color = ColorSequence.new(school.Dark:Lerp(C.Ink, 0.25), C.Ink) })
			local edge = UI.stroke(card, school.Color, 0.65, 1)
			local glow = UI.new("Frame", card, { Name = "Glow", Size = scale(1, 0.55), BackgroundColor3 = school.Color, BackgroundTransparency = 0.25 })
			UI.fade(glow, 90, { { 0, 0.72 }, { 1, 1 } })

			local column = UI.frame(card, { Size = scale(1, 1), ZIndex = 2 })
			UI.pad(column, if compact then 16 else 26, if compact then 14 else 34)
			UI.list(column, "V", if compact then 5 else 12, "Center")
			local disc = UI.new("Frame", column, { Size = offset(if compact then 62 else 120, if compact then 62 else 120), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.3 })
			UI.corner(disc, 0.5)
			UI.stroke(disc, school.Color, 0.1, 2)
			local ultimate = nil
			local starters = {}
			for _, abilityId in AbilityConfig.Order do
				local config = AbilityConfig.get(abilityId) :: any
				if config.School == id then
					if config.Slot == "Ultimate" then
						ultimate = config
					end
					table.insert(starters, config)
				end
			end
			UI.icon(disc, if ultimate then ultimate.Icon else "Eclipse", if compact then 38 else 70, school.Color:Lerp(Color3.new(1, 1, 1), 0.35), { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Thickness = 1.4 })
			UI.text(column, school.Name, "Title", { LayoutOrder = 1, TextSize = if compact then 30 else 44 })
			UI.text(column, school.Epithet, "Story", { LayoutOrder = 2, TextColor3 = school.Color:Lerp(Color3.new(1, 1, 1), 0.25), TextSize = if compact then 18 else 23 })
			UI.divider(column, { LayoutOrder = 3, Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = school.Color }, true)
			UI.text(column, school.Description, if compact then "Small" else "Body", { LayoutOrder = 4, TextSize = if compact then 18 else 22, Size = UDim2.new(1, 0, 0, 0), Wrap = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Soft })
			if not compact then
				UI.text(column, school.Style, "Strong", { LayoutOrder = 5, TextColor3 = school.Color:Lerp(Color3.new(1, 1, 1), 0.3) })
				local list = UI.frame(column, { LayoutOrder = 6, Size = offset(wide - 52, 60) })
				UI.list(list, "H", 14, "Center")
				for order, config in starters do
					local cell = UI.new("Frame", list, { LayoutOrder = order, Size = offset(58, 58), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.4 })
					UI.corner(cell, 0.5)
					UI.stroke(cell, school.Color, 0.55, 1)
					UI.icon(cell, config.Icon, 33, C.Text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) })
				end
			end

			cards[id] = { Edge = edge, Glow = glow }
			local function paint(hot: boolean)
				local on = chosen == id
				UI.tween(edge, C.Fast, { Transparency = if on then 0 elseif hot then 0.25 else 0.65, Thickness = if on then 3 else 1 })
				UI.tween(glow, C.Fast, { BackgroundTransparency = if on then 0 elseif hot then 0.15 else 0.35 })
			end
			cards[id].Paint = paint
			UI.press(card, paint, function()
				chosen = id
				UI.Sound("Learn")
				for _, other in cards do
					other.Paint(false)
				end
				go:SetText(`Wake as {school.Name}`)
				go:SetEnabled(true)
				Interface.select(go.Root)
			end)
			paint(false)
			if index == 1 then
				Interface.select(card)
			end
		end
	end

	local page = "Home"
	show = function(name: string)
		page = name
		pages:Clean()
		pages = trove:Extend()
		for _, child in root:GetChildren() do
			child:Destroy()
		end
		views[name]()
	end

	trove:Add(function()
		Client.Input.unlock("Title")
	end)
	show("Home")
	Players.LocalPlayer:SetAttribute("InterfaceReady", true)

	return {
		Show = show,
		Begin = begin,
		Rebuild = function()
			if not leaving then
				show(page)
			end
		end,
	}
end
