--!nonstrict
--[[
	Interface
	The stage for everything drawn on the screen. It owns the layers, keeps the size of
	things right on every device, decides what is visible when, and opens and closes pages.
	The views themselves live in StarterGui, one module each:

		return function(root, trove, Client, argument)
			...build into root, register everything that has to end with the view...
			return { Update = function(dt) end }
		end

	A view is built when it is needed and destroyed afterwards, so it can always rely on
	UI.Canvas, UI.Compact and UI.Touch being what they were when it was built.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Client = require(script.Parent)
local Log = require(ReplicatedStorage.Modules.Log).scope("Interface")
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Trove = require(ReplicatedStorage.Modules.Trove)
local UI = require(ReplicatedStorage.Modules.UI)

local Interface = {}

Interface.Page = nil :: string? -- the page that is open
Interface.Changed = Signal.new() -- (page?)
Interface.Toast = Signal.new() -- (toast) see HUD/Toasts
Interface.Layers = {} :: { [string]: any }
Interface.Views = {} :: { [string]: any } -- by name, while they exist
Interface.Party = nil :: any -- { Id, Leader, Members = { { UserId, Name } } }
Interface.PartyChanged = Signal.new()
Interface.Invites = {} :: { any } -- { UserId, Name, Until }
Interface.Title = false -- the title screen is up
Interface.Dialogue = false

-- Pages reached with the tabs at the top, in order
Interface.Tabs = {
	{ Id = "Character", Text = "Character", Icon = "Person" },
	{ Id = "Skills", Text = "Abilities", Icon = "Skills" },
	{ Id = "Map", Text = "Map", Icon = "Map" },
	{ Id = "Journal", Text = "Journal", Icon = "Journal" },
	{ Id = "Party", Text = "Party", Icon = "Party" },
	{ Id = "Settings", Text = "Settings", Icon = "Gear" },
}

local PAGES: { [string]: { string } } = {
	Character = { "Inventory", "Character" },
	Skills = { "Inventory", "Skills" },
	Map = { "QuestUI", "Map" },
	Journal = { "QuestUI", "Journal" },
	Party = { "MainMenu", "Party" },
	Settings = { "SettingsUI", "Settings" },
	Shop = { "Inventory", "Shop" },
	Forge = { "Inventory", "Forge" },
}

-- Views that are always there while playing
local HUD = { "Vitals", "Hotbar", "Compass", "Tracker", "BossBar", "Reticle", "Party", "Prompt", "Guide" }

-- name, display order, keep clear of notches
local LAYERS = {
	{ "Touch", 5, true },
	{ "Hud", 10, true },
	{ "Menu", 20, false },
	{ "Dialogue", 25, false },
	{ "Overlay", 30, false },
	{ "Title", 50, false },
}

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
	The interface is laid out for a screen of 1920 x 1080 and scaled to the real one. Small
	screens stop shrinking at a size that can still be read and touched, and get a compact
	layout instead.
]]
function Interface.scaleFor(size: Vector2, wish: number): number
	local fit = math.min(size.X / 1920, size.Y / 1080)
	local scale = math.clamp(fit, 0.7, 2.4) * wish
	-- However large the player wants it, a whole page must still fit
	return math.max(math.min(scale, size.X / 930, size.Y / 520), 0.45)
end

local applied = Vector2.zero
local resizeAt: number? = nil
local rebuild: () -> ()

local function resize()
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	if size.X < 2 or size.Y < 2 then
		return
	end
	local scale = Interface.scaleFor(size, 0.8 + 0.4 * (Client.Settings.get("UiScale") or 0.5))
	for _, layer in Interface.Layers do
		layer.Scale.Scale = scale
		layer.Root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
	local canvas = size / scale
	local compact = canvas.Y < 760
	local touch = Client.Input.Device == "Touch"
	local changed = compact ~= UI.Compact or touch ~= UI.Touch or math.abs(canvas.X - applied.X) > 24 or math.abs(canvas.Y - applied.Y) > 24
	UI.Canvas = canvas
	UI.Scale = scale
	UI.Compact = compact
	UI.Touch = touch
	if changed then
		applied = canvas
		rebuild()
	end
end

--------------------------------------------------------------------------------
-- VIEWS
--------------------------------------------------------------------------------
local mounted: { any } = {}

local function find(folder: string, name: string): ModuleScript?
	local group = StarterGui:FindFirstChild(folder)
	local module = group and group:FindFirstChild(name)
	return if module and module:IsA("ModuleScript") then module else nil
end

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

-- Builds a view into a layer. A view that fails to build is removed again and reported.
local function mount(layer: string, folder: string, name: string, argument: any): any
	local module = find(folder, name)
	if not module then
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
		Client.Strikes["Interface" .. name] = (Client.Strikes["Interface" .. name] or 0) + 1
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

--------------------------------------------------------------------------------
-- WHAT IS VISIBLE
--------------------------------------------------------------------------------
local hud: { any } = {}
local touchView: any = nil
local page: any = nil
local frameView: any = nil -- the tabs around a page
local pageArgument: any = nil
local started = false

function Interface.isQuiet(): boolean
	return Interface.Title or Interface.Page ~= nil or Interface.Dialogue or Client.Cinematics.Playing ~= nil
end

local function refresh()
	local dead = Client.State.attribute("Dead") == true
	local playing = started and not Interface.isQuiet() and not dead and Client.Movement.Character ~= nil
	Interface.Layers.Hud.Gui.Enabled = playing
	Interface.Layers.Touch.Gui.Enabled = playing and UI.Touch
	Interface.Layers.Menu.Gui.Enabled = Interface.Page ~= nil
end
Interface.refresh = refresh

local function buildHud()
	for _, view in hud do
		unmount(view)
	end
	table.clear(hud)
	if touchView then
		unmount(touchView)
		touchView = nil
	end
	for _, name in HUD do
		local view = mount("Hud", "HUD", name)
		if view then
			table.insert(hud, view)
		end
	end
	if UI.Touch then
		touchView = mount("Touch", "HUD", "Touch")
	end
end

-- Puts the gamepad focus on something sensible.
function Interface.select(item: GuiObject?)
	if Client.Input.Device ~= "Gamepad" then
		GuiService.SelectedObject = nil
		return
	end
	GuiService.SelectedObject = item
end

local function firstButton(root: Instance): GuiObject?
	local best: GuiObject?, order = nil, math.huge
	for _, item in root:GetDescendants() do
		if item:IsA("GuiButton") and item.Visible and item.Active and item.Selectable then
			local rank = item.SelectionOrder * 100000 + item.AbsolutePosition.Y * 10 + item.AbsolutePosition.X * 0.1
			if rank < order then
				best, order = item, rank
			end
		end
	end
	return best
end

--------------------------------------------------------------------------------
-- PAGES
--------------------------------------------------------------------------------
local function dropPage()
	if page then
		unmount(page)
		page = nil
	end
	if frameView then
		unmount(frameView)
		frameView = nil
	end
end

local function showPage(name: string, argument: any, sliding: boolean)
	dropPage()
	Interface.Page = name
	pageArgument = argument
	frameView = mount("Menu", "MainMenu", "Frame", { Page = name, Sliding = sliding, Argument = argument })
	local place = PAGES[name]
	page = mount("Menu", place[1], place[2], argument)
	if page then
		local root = page.Root
		root.Position = UDim2.fromOffset(0, if sliding then 26 else 12)
		UI.tween(root, UI.Theme.Smooth, { Position = UDim2.new() })
	end
	refresh()
	Interface.Changed:Fire(name)
	if Client.Input.Device == "Gamepad" then
		task.delay(0.05, function()
			if page and Interface.Page == name then
				Interface.select(page.Api.Focus or firstButton(page.Root))
			end
		end)
	end
end

function Interface.canOpen(): boolean
	return started and not Interface.Title and Client.Cinematics.Playing == nil and not Client.Vfx.Screen.isDark() and Client.State.isAlive()
end

function Interface.open(name: string, argument: any)
	if not PAGES[name] or not Interface.canOpen() then
		return
	end
	local fresh = Interface.Page == nil
	if fresh then
		Client.Input.lock("Menu")
		UI.Sound("Open")
	end
	showPage(name, argument, fresh)
end

function Interface.close()
	if not Interface.Page then
		return
	end
	dropPage()
	Interface.Page = nil
	pageArgument = nil
	GuiService.SelectedObject = nil
	Client.Input.unlock("Menu")
	UI.Sound("Close")
	refresh()
	Interface.Changed:Fire(nil)
end

function Interface.toggle(name: string)
	if Interface.Page == name then
		Interface.close()
	else
		Interface.open(name)
	end
end

-- Next or previous tab.
function Interface.turn(by: number)
	for index, tab in Interface.Tabs do
		if tab.Id == Interface.Page then
			local goal = Interface.Tabs[(index - 1 + by) % #Interface.Tabs + 1]
			UI.Sound("Page")
			Interface.open(goal.Id)
			return
		end
	end
end

rebuild = function()
	if not started then
		return
	end
	buildHud()
	if Interface.Page then
		showPage(Interface.Page, pageArgument, false)
	end
	for _, name in { "Title", "Conversation", "Toasts", "Cards", "Death" } do
		local view = Interface.Views[name]
		if view and view.Rebuild then
			view.Rebuild()
		end
	end
	refresh()
end

--------------------------------------------------------------------------------
-- DEVICES
--------------------------------------------------------------------------------
local K = Enum.KeyCode

local function menuKeys(input: InputObject)
	if not Interface.Page then
		return
	end
	local key = input.KeyCode
	if key == K.ButtonB then
		if page and page.Api.Back and page.Api.Back() then
			return
		end
		Interface.close()
	elseif key == K.ButtonL1 or (key == K.Q and not UserInputService:GetFocusedTextBox()) then
		Interface.turn(-1)
	elseif key == K.ButtonR1 or (key == K.E and not UserInputService:GetFocusedTextBox()) then
		Interface.turn(1)
	elseif key == K.Backspace and not UserInputService:GetFocusedTextBox() then
		Interface.close()
	end
end

local function command(action: string)
	if action == "Skip" then
		return
	end
	if Interface.Dialogue then
		return
	end
	Interface.toggle(action)
end

--------------------------------------------------------------------------------
-- CONVERSATIONS AND SHOPS
--------------------------------------------------------------------------------
local conversation: any = nil

local function dialogue(current: any)
	local open = current ~= nil
	if open ~= Interface.Dialogue then
		Interface.Dialogue = open
		if open then
			Interface.close()
			conversation = mount("Dialogue", "QuestUI", "Conversation")
		elseif conversation then
			unmount(conversation)
			conversation = nil
		end
		refresh()
	end
	if conversation and conversation.Api.Show and current then
		conversation.Api.Show(current)
	end
end

local function trade(shop: string, npc: string)
	task.defer(function()
		if shop == "Forge" then
			Interface.open("Forge", { Npc = npc })
		else
			Interface.open("Shop", { Shop = shop, Npc = npc })
		end
	end)
end

--------------------------------------------------------------------------------
-- LIFE CYCLE
--------------------------------------------------------------------------------
local deathView: any = nil

local function died(info: any)
	Interface.close()
	if not deathView then
		deathView = mount("Overlay", "HUD", "Death", info)
	end
	refresh()
end

local function revived()
	if deathView then
		unmount(deathView)
		deathView = nil
	end
	refresh()
end

local function parties()
	Net.on("PartyState", function(party: any)
		Interface.Party = party
		if party then
			table.clear(Interface.Invites)
		end
		Interface.PartyChanged:Fire()
	end)
	Net.on("PartyInvited", function(userId: string, name: string, seconds: number)
		for index = #Interface.Invites, 1, -1 do
			if Interface.Invites[index].UserId == userId or os.clock() > Interface.Invites[index].Until then
				table.remove(Interface.Invites, index)
			end
		end
		table.insert(Interface.Invites, { UserId = userId, Name = name, Until = os.clock() + seconds })
		Interface.PartyChanged:Fire()
		Interface.Toast:Fire({ Kind = "Invite", Name = name, UserId = userId, Seconds = seconds })
	end)
end

-- Answers an invitation.
function Interface.answer(userId: string, accept: boolean)
	for index = #Interface.Invites, 1, -1 do
		if Interface.Invites[index].UserId == userId then
			table.remove(Interface.Invites, index)
		end
	end
	Net.send("PartyRespond", userId, accept)
	Interface.PartyChanged:Fire()
end

function Interface.Init()
	parties()
	UI.Sound = function(name: string)
		Client.Audio.play(name)
	end
	UI.Glyph = Client.Input.glyph
	createLayers(Players.LocalPlayer:WaitForChild("PlayerGui"))
	for _, layer in Interface.Layers do
		layer.Gui.Enabled = layer.Gui.Name == "Overlay" or layer.Gui.Name == "Title" or layer.Gui.Name == "Dialogue"
	end
	-- The engine's own health bar, list and backpack would only be in the way
	task.spawn(function()
		for _, kind in { Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
		end
	end)
end

function Interface.Start()
	resize()
	started = true
	buildHud()
	mount("Overlay", "HUD", "Cards")
	mount("Overlay", "HUD", "Toasts")
	UI.selection()

	Client.Input.Command:Connect(command)
	Client.Input.DeviceChanged:Connect(function()
		UI.refreshKeys()
		resize()
	end)
	Client.Settings.Changed:Connect(function(id: string)
		if id == "UiScale" then
			-- Applied when the slider rests, or it would jump away under the finger
			resizeAt = os.clock() + 0.45
		end
	end)
	Client.Cinematics.Changed:Connect(function(name: string?)
		if name then
			Interface.close()
		end
		refresh()
	end)
	Client.Dialogue.Changed:Connect(dialogue)
	Client.Dialogue.Trade:Connect(trade)
	Client.Combat.Died:Connect(died)
	Client.Movement.Spawned:Connect(revived)
	Client.Combat.Revived:Connect(revived)
	Client.State.onAttribute("Dead", refresh)
	UserInputService.InputBegan:Connect(menuKeys)
	Client.Combat.Hurt:Connect(function(info: any)
		if info.Kind ~= "Heal" and Interface.Page and not UserInputService:GetFocusedTextBox() then
			Interface.close()
		end
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	end
	refresh()
	mount("Title", "MainMenu", "Title")
end

-- The title screen tells when the journey starts.
function Interface.setTitle(shown: boolean)
	Interface.Title = shown
	if not shown then
		for _, view in mounted do
			if view.Name == "Title" then
				unmount(view)
				break
			end
		end
	end
	refresh()
end

function Interface.Update(dt: number)
	if resizeAt and os.clock() >= resizeAt then
		resizeAt = nil
		resize()
	end
	for _, view in table.clone(mounted) do
		local update = view.Api.Update
		if update and (view.Layer ~= "Hud" or Interface.Layers.Hud.Gui.Enabled) and (view.Layer ~= "Touch" or Interface.Layers.Touch.Gui.Enabled) then
			local ok, message = xpcall(update, debug.traceback, dt)
			if not ok then
				local key = "Interface" .. view.Name
				Client.Strikes[key] = (Client.Strikes[key] or 0) + 1
				if Client.Strikes[key] <= 2 then
					Log.warn(`{view.Name} failed: {message}`)
				end
			end
		end
	end
end

return Interface
