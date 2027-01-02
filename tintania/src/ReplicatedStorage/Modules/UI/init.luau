--!nonstrict
--[[
	UI
	The building blocks of the interface. Views are put together from these and hold no
	styling of their own:

		local sheet = UI.sheet(parent, { Size = UDim2.fromOffset(420, 300) })
		UI.text(sheet, "Map", "Heading")
		UI.button(sheet, { Text = "Go there", Style = "Go" }, function() ... end)

	Every component works with mouse, finger and gamepad.
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Icons = require(script.Icons)
local Theme = require(script.Theme)

local UI = {}

UI.Theme = Theme
UI.Icons = Icons

-- Set by the Interface controller
UI.Sound = function(_name: string) end
UI.KeyName = function(_action: string): string
	return ""
end
UI.Canvas = Vector2.new(1280, 720) -- size of the screen in interface units
UI.Scale = 1 -- pixels per interface unit
UI.Compact = false -- a phone: little height
UI.Touch = false
UI.Top = 0 -- height of the engine's own bar at the top

local C = Theme
local NONE: { [string]: any } = {}
local fromOffset, fromScale = UDim2.fromOffset, UDim2.fromScale

-- The sign of each colour that comes out of a spring
UI.Signs = { Red = "Heart", Yellow = "Rays", Blue = "Drop" }

--------------------------------------------------------------------------------
-- PRIMITIVES
--------------------------------------------------------------------------------
function UI.new(class: string, parent: Instance?, props: { [string]: any }?): any
	local item: any = Instance.new(class)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	for key, value in props or NONE do
		item[key] = value
	end
	item.Parent = parent
	return item
end

-- An invisible box that holds other things.
function UI.frame(parent: Instance?, props: { [string]: any }?): Frame
	local item = Instance.new("Frame")
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	for key, value in props or NONE do
		(item :: any)[key] = value
	end
	item.Parent = parent
	return item
end

-- radius 0.5 = a circle or a pill
function UI.corner(parent: Instance, radius: number?): UICorner
	return UI.new("UICorner", parent, { CornerRadius = if radius == 0.5 then UDim.new(0.5, 0) else UDim.new(0, radius or C.Radius) })
end

-- The pen line around a thing.
function UI.edge(parent: Instance, thickness: number?, color: Color3?): UIStroke
	return UI.new("UIStroke", parent, {
		Color = color or C.Ink,
		Thickness = thickness or C.Edge,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

function UI.pad(parent: Instance, left: number, top: number?, right: number?, bottom: number?): UIPadding
	return UI.new("UIPadding", parent, {
		PaddingLeft = UDim.new(0, left),
		PaddingTop = UDim.new(0, top or left),
		PaddingRight = UDim.new(0, right or left),
		PaddingBottom = UDim.new(0, bottom or top or left),
	})
end

-- direction: "V" or "H"; alignX/alignY: "Left|Center|Right", "Top|Center|Bottom"
function UI.list(parent: Instance, direction: string, gap: number?, alignX: string?, alignY: string?): UIListLayout
	return UI.new("UIListLayout", parent, {
		FillDirection = if direction == "H" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = (Enum.HorizontalAlignment :: any)[alignX or "Left"],
		VerticalAlignment = (Enum.VerticalAlignment :: any)[alignY or (if direction == "H" then "Center" else "Top")],
	})
end

function UI.tween(item: Instance, info: TweenInfo?, goal: { [string]: any }): Tween
	local tween = TweenService:Create(item, info or C.Smooth, goal)
	tween:Play()
	return tween
end

-- A box of paper that jumps to its full size, like a page of a pop-up book.
function UI.popIn(item: GuiObject, from: number?)
	local scale = item:FindFirstChildOfClass("UIScale") or UI.new("UIScale", item)
	local full = scale:GetAttribute("Full") or 1
	scale.Scale = (from or 0.7) * full
	UI.tween(scale, C.Pop, { Scale = full })
end

function UI.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

--[[
	Remembers how visible everything below `root` is and returns a function that scales it:
	fade(0) hides all of it, fade(1) brings it back.
]]
function UI.fader(root: Instance): (number) -> ()
	local items: { { any } } = {}
	local lines = {}
	local function note(item: any, property: string)
		if item[property] < 1 then
			table.insert(items, { item, property, item[property] })
		end
	end
	local function collect(item: any)
		if item:IsA("GuiObject") then
			note(item, "BackgroundTransparency")
			if item:IsA("TextLabel") or item:IsA("TextButton") then
				note(item, "TextTransparency")
			elseif item:IsA("ImageLabel") or item:IsA("ViewportFrame") then
				note(item, "ImageTransparency")
			end
		elseif item:IsA("UIStroke") then
			note(item, "Transparency")
		elseif item:IsA("Path2D") then
			table.insert(lines, item)
		end
		for _, child in item:GetChildren() do
			collect(child)
		end
	end
	collect(root)
	return function(alpha: number)
		for _, entry in items do
			entry[1][entry[2]] = 1 - (1 - entry[3]) * alpha
		end
		-- Paths cannot be transparent; they appear halfway through
		for _, line in lines do
			line.Visible = alpha > 0.5
		end
	end
end

-- A point of the viewport (Camera:WorldToViewportPoint) in the units of a full-size `root`.
function UI.toCanvas(root: GuiObject, point: Vector3): Vector2
	local corner = root.AbsolutePosition + GuiService:GetGuiInset()
	return Vector2.new((point.X - corner.X) / UI.Scale, (point.Y - corner.Y) / UI.Scale)
end

--------------------------------------------------------------------------------
-- TYPE
--------------------------------------------------------------------------------
-- style: font, size, color
local STYLES: { [string]: { any } } = {
	Tiny = { "Strong", C.Size.Tiny, C.Soft },
	Small = { "Body", C.Size.Small, C.Soft },
	Body = { "Body", C.Size.Body, C.Ink },
	Strong = { "Strong", C.Size.Body, C.Ink },
	Large = { "Title", C.Size.Large, C.Ink },
	Heading = { "Title", C.Size.Heading, C.Ink },
	Title = { "Title", C.Size.Title, C.Ink },
	Display = { "Title", C.Size.Display, C.Ink },
}

--[[
	A label that is as large as its text. Give it a Size with a fixed width and Wrap = true
	to break lines; the height then follows. Extra props go straight to the TextLabel.
]]
function UI.text(parent: Instance?, text: string, style: string?, props: { [string]: any }?): TextLabel
	local look = STYLES[style or "Body"] or STYLES.Body
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	item.FontFace = C.Fonts[look[1]]
	item.TextSize = look[2]
	item.TextColor3 = look[3]
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.Text = text
	item.RichText = true
	local wraps, sized = false, false
	for key, value in props or NONE do
		if key == "Wrap" then
			wraps = value
		else
			sized = sized or key == "Size"
			(item :: any)[key] = value
		end
	end
	if wraps then
		item.TextWrapped = true
		if not (props and props.TextYAlignment) then
			item.TextYAlignment = Enum.TextYAlignment.Top
		end
		if not (props and props.AutomaticSize) then
			item.AutomaticSize = Enum.AutomaticSize.Y
		end
	elseif not sized then
		item.Size = UDim2.new()
		item.AutomaticSize = Enum.AutomaticSize.XY
	end
	item.Parent = parent
	return item
end

local LARGEST = 90 -- the engine draws no letters above 100; larger ones are scaled up

-- Text on the world itself: white letters with a pen line around them.
function UI.label(parent: Instance?, text: string, size: number, props: { [string]: any }?): TextLabel
	local full = math.max(1, size / LARGEST)
	local item = UI.text(parent, text, "Title", { TextSize = size / full, TextColor3 = C.White, TextXAlignment = Enum.TextXAlignment.Center })
	for key, value in props or NONE do
		(item :: any)[key] = value
	end
	UI.new("UIStroke", item, { Color = C.Ink, Thickness = math.max(2, size / full * 0.085), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round })
	if full > 1 then
		UI.new("UIScale", item, { Scale = full }):SetAttribute("Full", full)
	end
	return item
end

function UI.tint(text: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{text}</font>`
end

--------------------------------------------------------------------------------
-- PAPER
--------------------------------------------------------------------------------
--[[
	A sheet of paper with a pen line and a shadow. options:
	  Color    Radius    Edge (0 = no line)    Lift (height of the shadow, 0 = none)
	Children go into the returned frame; its Outer is what has to be moved or destroyed.
]]
function UI.sheet(parent: Instance?, props: { [string]: any }?, options: any?): Frame
	options = options or {}
	local radius = options.Radius or C.Radius
	local lift = options.Lift or 6
	local outer = UI.frame(nil, props)
	outer.Name = props and props.Name or "Sheet"
	if lift > 0 then
		local shade = UI.new("Frame", outer, { Name = "Shade", Position = fromOffset(0, lift), Size = fromScale(1, 1), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.7, ZIndex = 0 })
		UI.corner(shade, radius)
	end
	local inner = UI.new("Frame", outer, { Name = "Paper", Size = fromScale(1, 1), BackgroundColor3 = options.Color or C.Paper })
	UI.corner(inner, radius)
	if options.Edge ~= 0 then
		UI.edge(inner, options.Edge)
	end
	outer.Parent = parent
	return inner
end

-- A strip of coloured tape with a title, a little crooked.
function UI.tape(parent: Instance, text: string, hue: string, props: { [string]: any }?, size: number?): Frame
	local item = UI.new("Frame", parent, { Name = "Tape", BackgroundColor3 = Hues.List[hue].Main, AutomaticSize = Enum.AutomaticSize.X, Size = fromOffset(0, (size or C.Size.Heading) * 1.34), Rotation = -2, ZIndex = 3 })
	for key, value in props or NONE do
		item[key] = value
	end
	UI.corner(item, 7)
	UI.edge(item, C.Edge)
	UI.pad(item, 20, 0)
	UI.text(item, text, "Heading", { Name = "Title", TextSize = size or C.Size.Heading, TextColor3 = C.White, Size = fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	return item
end

function UI.icon(parent: Instance, name: string, size: number, color: Color3?, props: { [string]: any }?): any
	local icon = Icons.new(parent, name, size, color or C.Ink, props and props.Thickness or 2.3)
	for key, value in props or NONE do
		if key ~= "Thickness" then
			(icon.Frame :: any)[key] = value
		end
	end
	return icon
end

-- A round sticker in a colour with its sign on it: what a thing wishes for.
function UI.chip(parent: Instance, base: string, size: number, props: { [string]: any }?): any
	local item = UI.new("Frame", parent, { Name = base, Size = fromOffset(size, size), BackgroundColor3 = Hues.List[base].Main })
	for key, value in props or NONE do
		item[key] = value
	end
	UI.corner(item, 0.5)
	local edge = UI.edge(item, math.max(2, size * 0.08))
	local icon = UI.icon(item, UI.Signs[base], size * 0.62, C.White, { AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(0.5, 0.5), Thickness = 3 })
	return { Root = item, Icon = icon, Edge = edge }
end

--------------------------------------------------------------------------------
-- BUTTONS
--------------------------------------------------------------------------------
-- Calls `change(hot, down)` whenever the pointer, a finger or the gamepad focus moves on
-- or off the button, and `click` when it is used.
function UI.press(button: GuiButton, change: (boolean, boolean) -> (), click: (() -> ())?)
	local hot, down = false, false
	local function update()
		change(hot, down)
	end
	local function enter()
		if not hot then
			hot = true
			if button.Active then
				UI.Sound("Hover")
			end
			update()
		end
	end
	local function leave()
		hot, down = false, false
		update()
	end
	button.MouseEnter:Connect(enter)
	button.MouseLeave:Connect(leave)
	button.SelectionGained:Connect(enter)
	button.SelectionLost:Connect(leave)
	button.MouseButton1Down:Connect(function()
		down = true
		update()
	end)
	button.MouseButton1Up:Connect(function()
		down = false
		update()
	end)
	if click then
		button.Activated:Connect(function()
			down = false
			update()
			if button.Active then
				click()
			end
		end)
	end
end

-- What a finger can hit without aiming, in interface units. Other devices keep `size`.
function UI.finger(size: number): number
	return if UI.Touch then math.max(size, math.ceil(40 / UI.Scale)) else size
end

--[[
	A thick piece of cardboard that sinks in when it is pressed. options:
	  Text, Icon     what it says
	  Style          Go | Plain | a hue
	  Action         input action whose key is shown in front of the text
	  Height, Width  Width nil: as wide as the text
	  Sound          cue when used (default Click)
]]
function UI.button(parent: Instance?, options: any, click: (() -> ())?, props: { [string]: any }?): any
	local height = UI.finger(options.Height or 48)
	local width = options.Width and UI.finger(options.Width)
	local style = options.Style or "Plain"
	local hue: any = Hues.List[style]
	local fill = if style == "Go" then C.Go elseif hue then hue.Main else C.Paper
	local under = if style == "Go" then C.GoDeep elseif hue then hue.Deep else C.Line
	local ink = if hue and style ~= "Yellow" then C.White else C.Ink
	local lip = options.Lip or math.max(4, math.floor(height * 0.1))
	local radius = options.Radius or math.min(C.Radius, height * 0.38)

	local item = UI.new("TextButton", nil, {
		Name = options.Name or options.Text or options.Icon or "Button",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = fromOffset(width or 0, height),
		AutomaticSize = if options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
	})
	for key, value in props or NONE do
		item[key] = value
	end
	local auto = if options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X
	local wide = if options.Width then 1 else 0
	-- The dark underside, as tall as the button and its lip
	local base = UI.new("Frame", item, { Name = "Under", Size = fromScale(1, 1), BackgroundColor3 = under, ZIndex = 0 })
	UI.corner(base, radius)
	local edge = UI.edge(base)
	local face = UI.new("Frame", item, { Name = "Face", Size = UDim2.new(wide, 0, 1, -lip), AutomaticSize = auto, BackgroundColor3 = fill })
	UI.corner(face, radius)
	UI.pad(face, if options.Text then math.floor(height * 0.4) else 0, 0)
	UI.list(face, "H", 8, options.Align or "Center")
	local key = if options.Action then UI.key(face, options.Action, math.floor(height * 0.5)) else nil
	local icon = if options.Icon then UI.icon(face, options.Icon, options.IconSize or math.floor(height * 0.52), ink, { LayoutOrder = 1 }) else nil
	local label = if options.Text then UI.text(face, options.Text, "Large", { Name = "Label", TextColor3 = ink, TextSize = options.TextSize or math.floor(height * 0.5), LayoutOrder = 2 }) else nil

	local button: any = { Root = item, Face = face, Label = label, Icon = icon, Key = key, Enabled = true, Selected = false }
	local hot, down = false, false
	local function paint()
		local on = button.Enabled
		local sunk = down or button.Selected
		UI.tween(face, C.Fast, {
			Position = fromOffset(0, if sunk then lip else 0),
			BackgroundColor3 = if not on then C.Page elseif hot and not sunk then fill:Lerp(C.White, if fill == C.Paper then 1 else 0.3) else fill,
		})
		base.BackgroundColor3 = if on then under else C.Line
		edge.Color = if on then C.Ink else C.Faint
		if label then
			label.TextColor3 = if on then ink else C.Faint
		end
		if icon then
			icon:SetColor(if on then ink else C.Faint)
		end
	end
	UI.press(item, function(isHot, isDown)
		hot, down = isHot, isDown
		paint()
	end, function()
		UI.Sound(options.Sound or "Click")
		if click then
			click()
		end
	end)
	function button:SetEnabled(on: boolean)
		if button.Enabled ~= on then
			button.Enabled = on
			item.Active = on
			item.Interactable = on
			paint()
		end
	end
	function button:SetSelected(on: boolean)
		if button.Selected ~= on then
			button.Selected = on
			paint()
		end
	end
	function button:SetText(text: string)
		if label then
			label.Text = text
		end
	end
	paint()
	item.Parent = parent
	return button
end

-- A key cap showing what to press for an action on the current device.
local caps: { any } = {}

local function printKey(cap: any)
	local name = UI.KeyName(cap.Action)
	local icon = string.match(name, "^@(.+)")
	cap.Label.Text = if icon then "" else name
	cap.Label.Visible = icon == nil
	cap.Icon.Frame.Visible = icon ~= nil
	if icon then
		cap.Icon:Set(icon)
	end
	cap.Frame.Visible = name ~= ""
end

function UI.key(parent: Instance, action: string, size: number?): Frame
	local height = size or 26
	local item = UI.new("Frame", parent, { Name = "Key", Size = fromOffset(height, height), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Ink })
	UI.corner(item, height * 0.3)
	UI.pad(item, 6, 0)
	local label = UI.text(item, "", "Large", { Size = fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextSize = math.floor(height * 0.66), TextColor3 = C.Paper, TextXAlignment = Enum.TextXAlignment.Center })
	UI.new("UISizeConstraint", item, { MinSize = Vector2.new(height, height) })
	local icon = UI.icon(item, "Left", math.floor(height * 0.72), C.Paper, { AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(0.5, 0.5), Thickness = 4 })
	local cap = { Frame = item, Label = label, Icon = icon, Action = action }
	table.insert(caps, cap)
	printKey(cap)
	return item
end

-- After the player picked up another device.
function UI.refreshKeys()
	for index = #caps, 1, -1 do
		local cap = caps[index]
		if not cap.Frame.Parent then
			table.remove(caps, index)
		else
			printKey(cap)
		end
	end
end

--------------------------------------------------------------------------------
-- BARS
--------------------------------------------------------------------------------
-- A bar that fills with paint. options: Color, Back, Edge
-- Whoever moves it every frame passes `instant`: each other call starts an animation.
function UI.bar(parent: Instance, props: { [string]: any }, options: any): any
	local item = UI.new("Frame", parent, { Name = "Bar", BackgroundColor3 = options.Back or C.Page, ClipsDescendants = false })
	for key, value in props do
		item[key] = value
	end
	UI.corner(item, 0.5)
	local fill = UI.new("Frame", item, { Name = "Fill", Size = fromScale(0, 1), BackgroundColor3 = options.Color, Visible = false })
	UI.corner(fill, 0.5)
	UI.edge(item, options.Edge)
	local bar = { Root = item, Fill = fill, Value = 0 }
	function bar:Set(value: number, instant: boolean?)
		value = math.clamp(value, 0, 1)
		if value == bar.Value and not instant then
			return
		end
		bar.Value = value
		fill.Visible = value > 0.004
		local goal = { Size = fromScale(value, 1) }
		if instant then
			fill.Size = goal.Size
		else
			UI.tween(fill, C.Smooth, goal)
		end
	end
	function bar:SetColor(color: Color3)
		fill.BackgroundColor3 = color
	end
	return bar
end

--------------------------------------------------------------------------------
-- LISTS
--------------------------------------------------------------------------------
-- A vertical list that scrolls; its children are laid out with `gap` between them.
function UI.scroll(parent: Instance, props: { [string]: any }, gap: number?): ScrollingFrame
	local item = UI.new("ScrollingFrame", parent, {
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Soft,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		Selectable = false,
	})
	for key, value in props do
		item[key] = value
	end
	if gap then
		UI.list(item, "V", gap)
		UI.pad(item, 4, 6, 16, 12)
	end
	return item
end

local GAP = 12

-- Cards that scroll, `across` next to each other. `width` is the space for all of them.
function UI.cards(parent: Instance, props: { [string]: any }, width: number, across: number, high: number): ScrollingFrame
	local item = UI.scroll(parent, props)
	local wide = math.floor((width - 24 - GAP * (across - 1)) / across)
	UI.new("UIGridLayout", item, { Name = "Grid", CellSize = fromOffset(wide, high), CellPadding = fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder })
	UI.pad(item, 4, 6, 14, 12)
	return item
end

-- How high a card may be so that `rows` of them are seen in full
function UI.rowHeight(visible: number, rows: number, most: number): number
	return math.floor(math.min(most, (visible - 20 - GAP * (rows - 1)) / rows))
end

-- A small number on a corner: something waits there. badge:Set(0) hides it.
function UI.badge(parent: Instance, props: { [string]: any }?): any
	local root = UI.new("Frame", parent, { Name = "Badge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 7, 0, -7), Size = fromOffset(24, 24), BackgroundColor3 = C.Bad, ZIndex = 6, Visible = false })
	for key, value in props or NONE do
		(root :: any)[key] = value
	end
	UI.corner(root, 0.5)
	UI.edge(root, 2.5)
	local label = UI.text(root, "", "Large", { Size = fromScale(1, 1), TextSize = 16, TextColor3 = C.White, TextXAlignment = Enum.TextXAlignment.Center })
	local badge = { Root = root }
	function badge:Set(count: number)
		if count > 0 and not root.Visible then
			UI.popIn(root, 0.2)
		end
		root.Visible = count > 0
		label.Text = if count > 9 then "9+" else tostring(count)
	end
	return badge
end

--[[
	A row of tabs cut out of paper. entries: { { Id, Text, Icon, Hue } }. Calls `pick(id)`;
	Select(id) changes it from outside without calling back.
]]
function UI.tabs(parent: Instance, props: { [string]: any }, entries: { any }, pick: (string) -> ()): any
	-- The open one is a little taller; the others, too, are large enough for a finger
	local low = UI.finger(38)
	local height = low + 8
	local holder = UI.frame(parent, { Name = "Tabs", AutomaticSize = Enum.AutomaticSize.X, Size = fromOffset(0, height) })
	for key, value in props do
		(holder :: any)[key] = value
	end
	UI.list(holder, "H", 8, nil, "Bottom")
	local tabs = { Root = holder, Current = "", Buttons = {} }
	function tabs:Select(id: string)
		tabs.Current = id
		for key, tab in tabs.Buttons do
			local on = key == id
			local hue: any = Hues.List[tab.Hue]
			tab.Root.BackgroundColor3 = if on then hue.Main else C.Page
			UI.tween(tab.Root, C.Fast, { Size = fromOffset(0, if on then height else low) })
			tab.Label.TextColor3 = if on then C.White else C.Soft
			if tab.Icon then
				tab.Icon:SetColor(if on then C.White else C.Soft)
			end
		end
	end
	for index, entry in entries do
		local button = UI.new("TextButton", holder, { Name = entry.Id, Text = "", AutoButtonColor = false, LayoutOrder = index, Size = fromOffset(0, height), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Page })
		UI.corner(button, 12)
		UI.edge(button, 2.5)
		UI.pad(button, 14, 0)
		UI.list(button, "H", 7)
		local icon = if entry.Icon then UI.icon(button, entry.Icon, 24, C.Soft) else nil
		local label = UI.text(button, entry.Text, "Large", { TextSize = 21, LayoutOrder = 1 })
		tabs.Buttons[entry.Id] = { Root = button, Icon = icon, Label = label, Hue = entry.Hue or "Blue" }
		UI.press(button, function() end, function()
			if tabs.Current ~= entry.Id then
				UI.Sound("Page")
				tabs:Select(entry.Id)
				pick(entry.Id)
			end
		end)
	end
	return tabs
end

--------------------------------------------------------------------------------
-- CONTROLS FOR SETTINGS
--------------------------------------------------------------------------------
-- A value from a fixed list, changed with arrows. Values count from 0.
function UI.choice(parent: Instance, names: { string }, value: number, change: (number) -> ()): any
	local size = UI.finger(44)
	local holder = UI.frame(parent, { Name = "Choice", Size = fromOffset(290, size) })
	local label = UI.text(holder, "", "Large", { Name = "Value", TextSize = 21, AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(0.5, 0.46) })
	local control = { Root = holder, Value = value }
	function control:Set(nextValue: number)
		control.Value = nextValue
		label.Text = names[nextValue + 1] or "?"
	end
	local function step(by: number)
		control:Set((control.Value + by) % #names)
		change(control.Value)
	end
	UI.button(holder, { Icon = "Left", Width = size, Height = size, Name = "Less" }, function()
		step(-1)
	end)
	UI.button(holder, { Icon = "Right", Width = size, Height = size, Name = "More" }, function()
		step(1)
	end, { AnchorPoint = Vector2.new(1, 0), Position = fromScale(1, 0) })
	control:Set(value)
	return control
end

function UI.toggle(parent: Instance, value: boolean, change: (boolean) -> ()): any
	local size = UI.finger(40)
	local button = UI.new("TextButton", parent, { Name = "Toggle", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = fromOffset(86, size) })
	local pill = UI.new("Frame", button, { Name = "Pill", AnchorPoint = Vector2.new(1, 0.5), Position = fromScale(1, 0.5), Size = fromOffset(72, 36) })
	UI.corner(pill, 0.5)
	UI.edge(pill)
	local knob = UI.new("Frame", pill, { AnchorPoint = Vector2.new(0, 0.5), Size = fromOffset(28, 28), BackgroundColor3 = C.Paper })
	UI.corner(knob, 0.5)
	UI.edge(knob, 2.5)
	local control = { Root = button, Value = value }
	local function paint(info: TweenInfo)
		local on = control.Value
		UI.tween(knob, info, { Position = UDim2.new(0, if on then 40 else 4, 0.5, 0) })
		UI.tween(pill, info, { BackgroundColor3 = if on then C.Good else C.Line })
	end
	function control:Set(on: boolean)
		control.Value = on
		paint(C.Fast)
	end
	UI.press(button, function(hot)
		knob.BackgroundColor3 = if hot then C.White else C.Paper
	end, function()
		control:Set(not control.Value)
		UI.Sound("Click")
		change(control.Value)
	end)
	paint(TweenInfo.new(0))
	return control
end

-- Drag, tap, or push left and right on a gamepad. Values from 0 to 1.
function UI.slider(parent: Instance, value: number, change: (number) -> ()): any
	local item = UI.new("TextButton", parent, { Name = "Slider", Text = "", AutoButtonColor = false, Size = fromOffset(290, UI.finger(40)), BackgroundTransparency = 1 })
	local track = UI.new("Frame", item, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.new(1, -92, 0, 16), BackgroundColor3 = C.Page })
	UI.corner(track, 0.5)
	local fill = UI.new("Frame", track, { Size = fromScale(0, 1), BackgroundColor3 = Hues.List.Blue.Main })
	UI.corner(fill, 0.5)
	UI.edge(track, 2.5)
	local knob = UI.new("Frame", track, { AnchorPoint = Vector2.new(0.5, 0.5), Size = fromOffset(32, 32), BackgroundColor3 = C.Go, ZIndex = 2 })
	UI.corner(knob, 0.5)
	UI.edge(knob)
	local label = UI.text(item, "", "Large", { Name = "Value", TextSize = 20, AnchorPoint = Vector2.new(1, 0.5), Position = fromScale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right })
	local control = { Root = item, Value = value }
	function control:Set(nextValue: number)
		control.Value = math.clamp(math.round(nextValue * 20) / 20, 0, 1)
		fill.Size = fromScale(control.Value, 1)
		knob.Position = fromScale(control.Value, 0.5)
		label.Text = `{math.floor(control.Value * 100 + 0.5)}%`
	end
	local dragging: InputObject? = nil
	local function move(goal: number)
		local before = control.Value
		control:Set(goal)
		if control.Value ~= before then
			change(control.Value)
		end
	end
	local function follow(x: number)
		move((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1))
	end
	local T = Enum.UserInputType
	item.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == T.MouseButton1 or input.UserInputType == T.Touch then
			dragging = input
			follow(input.Position.X)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight then
			move(control.Value + (if input.KeyCode == Enum.KeyCode.DPadRight then 0.1 else -0.1))
		end
	end)
	local links = {
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and (input == dragging or (dragging.UserInputType == T.MouseButton1 and input.UserInputType == T.MouseMovement)) then
				follow(input.Position.X)
			end
		end),
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if dragging and (input == dragging or input.UserInputType == dragging.UserInputType) then
				dragging = nil
				UI.Sound("Click")
			end
		end),
	}
	item.Destroying:Connect(function()
		for _, link in links do
			link:Disconnect()
		end
	end)
	control:Set(value)
	return control
end

--------------------------------------------------------------------------------
-- THREE DIMENSIONS
--------------------------------------------------------------------------------
--[[
	Shows a model in a small window of its own. options:
	  Turn    CFrame the model is turned by
	  Margin  space around it, 1 = tight
	  Dark    only its silhouette
]]
function UI.model(parent: Instance, model: Model, props: { [string]: any }?, options: any?): ViewportFrame
	options = options or {}
	local view = UI.new("ViewportFrame", parent, {
		BackgroundTransparency = 1,
		Size = fromScale(1, 1),
		Ambient = Color3.fromRGB(190, 186, 204),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(0.5, -1, 0.7),
	})
	for key, value in props or NONE do
		view[key] = value
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and options.Dark then
			part.Color = C.Line
			part.Material = Enum.Material.SmoothPlastic
		end
	end
	model:PivotTo(options.Turn or CFrame.new())
	model.Parent = view
	local frame, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	-- From the front: models look towards −Z
	local reach = math.max(size.X, size.Y) * 0.5 * (options.Margin or 1.15) / math.tan(math.rad(12)) + size.Z * 0.5
	local from = frame.Position + Vector3.new(0, reach * 0.12, -reach)
	camera.CFrame = CFrame.lookAt(from, frame.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

-- The frame around whatever a gamepad has selected.
function UI.selection()
	local item = UI.frame(nil, { Name = "Selection", Size = UDim2.new(1, 14, 1, 14), Position = fromOffset(-7, -7) })
	UI.corner(item, 20)
	UI.edge(item, 4, Hues.List.Blue.Main)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui then
		gui.SelectionImageObject = item
	end
end

return UI
