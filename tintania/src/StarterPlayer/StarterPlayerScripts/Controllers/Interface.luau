--!nonstrict
--[[
	Interface
	The stage for everything drawn on the screen. It owns the layers, keeps sizes right on
	every device, decides what is visible when, and opens and closes windows. The views
	themselves live in StarterGui, one module each:

		return function(root, trove, Client, argument)
			...build into root, register in the trove whatever has to end with the view...
			return { Update = function(dt) end }
		end

	A view is built when it is needed and destroyed afterwards, so it can rely on UI.Canvas,
	UI.Compact, UI.Touch and the language being what they were when it was built.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Log = require(ReplicatedStorage.Modules.Log).scope("Interface")
local Signal = require(ReplicatedStorage.Modules.Signal)
local Trove = require(ReplicatedStorage.Modules.Trove)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local Interface = {}

Interface.Window = nil :: string? -- the window that is open
Interface.Changed = Signal.new() -- (window?)
Interface.Title = true -- the title screen is up
Interface.Layers = {} :: { [string]: any }
Interface.Views = {} :: { [string]: any } -- by name, while they exist

local WINDOWS: { [string]: { string } } = {
	Atelier = { "Windows", "Atelier" },
	Sketchbook = { "Windows", "Sketchbook" },
	Tasks = { "Windows", "Tasks" },
	Map = { "Windows", "Map" },
	Settings = { "Settings", "Settings" },
}

-- name, display order, keep clear of notches, views that are always there
local LAYERS = {
	{ "Signs", 4, false, { { "HUD", "Signs" }, { "HUD", "Numbers" } } },
	{ "Hud", 10, true, { { "HUD", "Status" }, { "HUD", "Tracker" }, { "HUD", "Place" }, { "HUD", "Pots" }, { "HUD", "Hints" }, { "HUD", "Buttons" }, { "HUD", "GreatBlot" } } },
	{ "Touch", 12, true, { { "HUD", "Touch" } } },
	{ "Dialogue", 14, true, { { "HUD", "Dialogue" } } },
	{ "Notices", 18, true, { { "Notifications", "Toasts" }, { "Notifications", "Banner" } } },
	{ "Window", 20, true, {} },
	{ "Title", 50, false, {} },
}

local own = Players.LocalPlayer

--------------------------------------------------------------------------------
-- LAYERS AND SCALE
--------------------------------------------------------------------------------
local function createLayers(parent: Instance)
	for _, info in LAYERS do
		local gui = Instance.new("ScreenGui")
		gui.Name = info[1]
		gui.DisplayOrder = info[2]
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ScreenInsets = if info[3] then Enum.ScreenInsets.DeviceSafeInsets else Enum.ScreenInsets.None
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local root = UI.frame(gui, { Name = "Root", Size = UDim2.fromScale(1, 1) })
		local scale = UI.new("UIScale", root)
		gui.Parent = parent
		Interface.Layers[info[1]] = { Gui = gui, Root = root, Scale = scale }
	end
end

--[[
	The interface is laid out for a screen of at least 1320 x 968 and scaled to the real one.
	Small screens stop shrinking at a size that can still be read and touched, and get a
	compact layout instead.
]]
function Interface.scaleFor(size: Vector2): number
	local fit = math.min(size.X / 1320, size.Y / 968)
	local scale = math.clamp(fit, 0.74, 2.6)
	-- A whole window must always fit
	return math.max(math.min(scale, size.X / 900, size.Y / 500), 0.4)
end

local applied = Vector2.zero
local rebuild: () -> ()

local function resize()
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1720, 968)
	if size.X < 2 or size.Y < 2 then
		return
	end
	local scale = Interface.scaleFor(size)
	for _, layer in Interface.Layers do
		layer.Scale.Scale = scale
		layer.Root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
	-- What is left between notches and rounded corners
	local safe = Interface.Layers.Hud.Gui.AbsoluteSize
	local canvas = (if safe.X > 2 and safe.Y > 2 then safe else size) / scale
	local compact = canvas.Y < 720
	local touch = Client.Device.Kind == "Touch"
	local changed = compact ~= UI.Compact or touch ~= UI.Touch or math.abs(canvas.X - applied.X) > 24 or math.abs(canvas.Y - applied.Y) > 24
	UI.Canvas = canvas
	UI.Scale = scale
	UI.Compact = compact
	UI.Touch = touch
	-- The engine's own buttons stand in the upper left corner
	UI.Top = GuiService:GetGuiInset().Y / scale
	if changed then
		applied = canvas
		rebuild()
	end
end

--------------------------------------------------------------------------------
-- VIEWS
--------------------------------------------------------------------------------
local mounted: { any } = {}
local started = false
local announced = false

local function unmount(view: any)
	local index = table.find(mounted, view)
	if index then
		table.remove(mounted, index)
		if Interface.Views[view.Name] == view.Api then
			Interface.Views[view.Name] = nil
		end
		view.Trove:Clean()
	end
end

-- Builds a view into a layer. One that fails to build is removed again and reported.
local function mount(layer: string, folder: string, name: string, argument: any): any
	local group = StarterGui:FindFirstChild(folder)
	local module = group and group:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then
		Log.warn(`there is no view {folder}/{name}`)
		return nil
	end
	local trove = Trove.new()
	local root = trove:Add(UI.frame(nil, { Name = name, Size = UDim2.fromScale(1, 1) }))
	local view: any = { Name = name, Trove = trove, Root = root, Layer = layer }
	local ok, result = xpcall(function()
		return (require(module) :: any)(root, trove, Client, argument)
	end, debug.traceback)
	if not ok then
		Log.warn(`{name} could not be built: {result}`)
		Client.Strikes["View" .. name] = (Client.Strikes["View" .. name] or 0) + 1
		trove:Clean()
		return nil
	end
	view.Api = result or {}
	view.Api.Root = root
	root.Parent = Interface.Layers[layer].Root
	table.insert(mounted, view)
	Interface.Views[name] = view.Api
	return view
end

-- What may be seen right now
local function refresh()
	local playing = started and not Interface.Title
	local free = playing and Interface.Window == nil
	local layers = Interface.Layers
	layers.Signs.Gui.Enabled = free
	layers.Hud.Gui.Enabled = free and Client.Talk.Current == nil
	layers.Touch.Gui.Enabled = free and UI.Touch and Client.Talk.Current == nil
	layers.Dialogue.Gui.Enabled = free
	-- News waits while a window is open: behind it nobody could read it
	layers.Notices.Gui.Enabled = free
	layers.Window.Gui.Enabled = Interface.Window ~= nil
	layers.Title.Gui.Enabled = Interface.Title
	Client.Device.setBusy(Interface.Window ~= nil or Interface.Title)
end
Interface.refresh = refresh

local function buildStanding()
	for _, view in table.clone(mounted) do
		if view.Standing then
			unmount(view)
		end
	end
	for _, info in LAYERS do
		for _, place in info[4] :: any do
			local view = mount(info[1] :: string, place[1], place[2], nil)
			if view then
				view.Standing = true
			end
		end
	end
end

--------------------------------------------------------------------------------
-- WINDOWS
--------------------------------------------------------------------------------
local window: any = nil
local windowArgument: any = nil
local title: any = nil

-- Can a gamepad stand on this button?
local function steady(item: any, root: Instance): boolean
	if not item or not item:IsA("GuiButton") or not item.Active or not item.Selectable or not item:IsDescendantOf(root) then
		return false
	end
	while item ~= root do
		if item:IsA("GuiObject") and not item.Visible then
			return false
		end
		item = item.Parent
	end
	return true
end

-- The best button by a rank; the lowest one wins
local function bestButton(root: Instance, rank: (any) -> number): GuiObject?
	local best: GuiObject?, lowest = nil, math.huge
	for _, item in root:GetDescendants() do
		if item:IsA("GuiButton") and steady(item, root) then
			local value = rank(item)
			if value < lowest then
				best, lowest = item, value
			end
		end
	end
	return best
end

--[[
	A gamepad always stands on a button while a window or the title is open. Pressing one
	often builds its surroundings anew; then the same button, or the closest one, is taken.
]]
local held = { Window = "", Name = "", At = Vector2.zero }

local function keepFocus()
	local view = if Interface.Window then window elseif Interface.Title then title else nil
	if not view or Client.Device.Kind ~= "Pad" or not view.Root.Visible then
		held.Window = ""
		return
	end
	local root = view.Root
	local current = GuiService.SelectedObject :: any
	if not steady(current, root) then
		if held.Window == view.Name then
			current = bestButton(root, function(item)
				return (item.AbsolutePosition + item.AbsoluteSize / 2 - held.At).Magnitude + (if item.Name == held.Name then 0 else 300)
			end)
		elseif steady(view.Api.Focus, root) then
			current = view.Api.Focus
		elseif not view.Api.Focus then
			current = bestButton(root, function(item)
				return item.SelectionOrder * 100000 + item.AbsolutePosition.Y * 10 + item.AbsolutePosition.X * 0.1
			end)
		else
			return
		end
		GuiService.SelectedObject = current
	end
	if current then
		held.Window, held.Name, held.At = view.Name, current.Name, current.AbsolutePosition + current.AbsoluteSize / 2
	end
end

local function show(name: string, argument: any, fresh: boolean)
	if window then
		unmount(window)
	end
	Interface.Window = name
	windowArgument = argument
	local place = WINDOWS[name]
	window = mount("Window", place[1], place[2], argument)
	if window and window.Api.Sheet and fresh then
		UI.popIn(window.Api.Sheet, 0.86)
	end
	refresh()
	Interface.Changed:Fire(name)
end

function Interface.open(name: string, argument: any)
	if not WINDOWS[name] or not started or (Interface.Title and name ~= "Settings") then
		return
	end
	local fresh = Interface.Window == nil
	if fresh then
		UI.Sound("Open")
	end
	Client.Talk.stop()
	show(name, argument, fresh)
end

function Interface.close()
	if not Interface.Window then
		return
	end
	if window then
		unmount(window)
		window = nil
	end
	Interface.Window = nil
	GuiService.SelectedObject = nil
	UI.Sound("Close")
	refresh()
	Interface.Changed:Fire(nil)
end

function Interface.toggle(name: string)
	if Interface.Window == name then
		Interface.close()
	else
		Interface.open(name)
	end
end

--------------------------------------------------------------------------------
-- TITLE
--------------------------------------------------------------------------------
-- The title screen calls this when somebody has pressed Play
function Interface.play()
	if not Interface.Title then
		return
	end
	Interface.Title = false
	Client.Movement.Locked = false
	if title then
		unmount(title)
		title = nil
	end
	-- A gamepad would still stand on Play otherwise, and its buttons would mean nothing else
	GuiService.SelectedObject = nil
	refresh()
	local views = Interface.Views
	if views.Banner and views.Banner.Arrive then
		views.Banner.Arrive(own:GetAttribute("District") or "Village")
	end
end

--------------------------------------------------------------------------------
-- LIFE CYCLE
--------------------------------------------------------------------------------
rebuild = function()
	if not started then
		return
	end
	buildStanding()
	if Interface.Window then
		show(Interface.Window, windowArgument, false)
	end
	if Interface.Title and title then
		unmount(title)
		title = mount("Title", "MainMenu", "Title", nil)
	end
	refresh()
end

function Interface.Init()
	UI.Sound = function(name: string)
		Client.Sounds.play(name)
	end
	UI.KeyName = Client.Device.name
	createLayers(own:WaitForChild("PlayerGui"))
	Client.Movement.Locked = true
	-- The engine's own health bar, backpack and list would only be in the way
	task.spawn(function()
		for _, kind in { Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
		end
	end)
end

function Interface.Start()
	resize()
	started = true
	buildStanding()
	title = mount("Title", "MainMenu", "Title", nil)
	if not title then
		Interface.Title = false
		Client.Movement.Locked = false
	end
	UI.selection()
	Client.Device.Pressed:Connect(function(action: string)
		if WINDOWS[action] then
			Interface.toggle(action)
		elseif action == "Back" and Interface.Window then
			Interface.close()
		end
	end)
	Client.Device.Changed:Connect(function()
		UI.refreshKeys()
		resize()
		refresh()
	end)
	Client.Talk.Changed:Connect(refresh)
	Client.GreatBlot.Changed:Connect(function(mode: string)
		if mode == "Fight" and own:GetAttribute("District") == "Village" then
			Interface.close()
		end
	end)
	Words.Changed:Connect(function()
		rebuild()
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	end
	Interface.Layers.Hud.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	refresh()
end

function Interface.Update(dt: number)
	for _, view in table.clone(mounted) do
		local update = view.Api.Update
		if update and Interface.Layers[view.Layer].Gui.Enabled then
			local ok, message = xpcall(update, debug.traceback, dt)
			if not ok then
				local key = "View" .. view.Name
				Client.Strikes[key] = (Client.Strikes[key] or 0) + 1
				if Client.Strikes[key] <= 2 then
					Log.warn(`{view.Name} failed: {message}`)
				end
			end
		end
	end
	keepFocus()
	-- The loading screen waits for this
	if not announced and Client.Canvas.Ready and Client.Land.Ready then
		announced = true
		own:SetAttribute("Ready", true)
	end
end

return Interface
