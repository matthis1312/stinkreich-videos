--!nonstrict
--[[
	UI
	The building blocks of the interface. Views are written with these and hold no styling
	of their own:

		local panel = UI.panel(parent, { Size = UDim2.fromOffset(420, 300) })
		UI.text(panel, "Equipment", "Heading")
		local button = UI.button(panel, { Text = "Equip", Style = "Primary" }, function() ... end)

	Every component works with mouse, finger and gamepad.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Icons)
local Theme = require(script.Theme)

local UI = {}

UI.Theme = Theme
UI.Icons = Icons

-- Set by the Interface controller
UI.Sound = function(_name: string) end
UI.Glyph = function(_action: string): string
	return ""
end
UI.Canvas = Vector2.new(1920, 1080) -- size of the screen in interface units
UI.Scale = 1 -- pixels per interface unit
UI.Compact = false -- a phone: little height, fingers instead of a mouse
UI.Touch = false

local C = Theme
local NONE: { [string]: any } = {}
local fromOffset, fromScale = UDim2.fromOffset, UDim2.fromScale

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

function UI.corner(parent: Instance, radius: number?): UICorner
	return UI.new("UICorner", parent, { CornerRadius = if radius == 0.5 then UDim.new(0.5, 0) else UDim.new(0, radius or C.Radius) })
end

function UI.stroke(parent: Instance, color: Color3?, transparency: number?, thickness: number?): UIStroke
	return UI.new("UIStroke", parent, {
		Color = color or C.Line,
		Transparency = transparency or 0.6,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- stops: { { time, transparency } ... }
function UI.sequence(stops: { { number } }): NumberSequence
	local keys = {}
	for _, stop in stops do
		table.insert(keys, NumberSequenceKeypoint.new(stop[1], stop[2]))
	end
	return NumberSequence.new(keys)
end

function UI.fade(parent: Instance, rotation: number, stops: { { number } }): UIGradient
	return UI.new("UIGradient", parent, { Rotation = rotation, Transparency = UI.sequence(stops) })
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

--[[
	Remembers how visible everything below `root` is and returns a function that scales it:
	fade(0) hides all of it, fade(1) brings it back. Sharper and cheaper than a CanvasGroup.
]]
function UI.fader(root: Instance): (number) -> ()
	local items: { { any } } = {}
	local function note(item: any, property: string)
		if item[property] < 1 then
			table.insert(items, { item, property, item[property] })
		end
	end
	local lines = {}
	local function collect(item: any)
		if item:IsA("CanvasGroup") then
			-- Fades as a whole; what is inside keeps its own look
			note(item, "GroupTransparency")
			return
		end
		if item:IsA("GuiObject") then
			note(item, "BackgroundTransparency")
			if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
				note(item, "TextTransparency")
				note(item, "TextStrokeTransparency")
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
			line.Visible = alpha > 0.45
		end
	end
end

function UI.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A point of the viewport (Camera:WorldToViewportPoint) in the units of a full-size `root`.
function UI.toCanvas(root: GuiObject, point: Vector3): Vector2
	local corner = root.AbsolutePosition + GuiService:GetGuiInset()
	return Vector2.new((point.X - corner.X) / UI.Scale, (point.Y - corner.Y) / UI.Scale)
end

function UI.sizeOf(root: GuiObject): Vector2
	return root.AbsoluteSize / UI.Scale
end

--------------------------------------------------------------------------------
-- TYPE
--------------------------------------------------------------------------------
-- style: font, size, color
local STYLES: { [string]: { any } } = {
	Tiny = { "Body", C.Size.Tiny, C.Soft },
	Small = { "Body", C.Size.Small, C.Soft },
	Body = { "Body", C.Size.Body, C.Text },
	Strong = { "Strong", C.Size.Body, C.Text },
	Large = { "Strong", C.Size.Large, C.Text },
	Label = { "Strong", C.Size.Tiny, C.Faint },
	Number = { "Bold", C.Size.Large, C.Text },
	Name = { "Title", C.Size.Large + 2, C.Text },
	Heading = { "Title", C.Size.Heading, C.Text },
	Title = { "Title", C.Size.Title, C.Text },
	Display = { "Title", C.Size.Display, C.Text },
	Story = { "Title", C.Size.Large, C.Text },
	Quote = { "Title", C.Size.Large, C.Soft },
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
		item.TextYAlignment = Enum.TextYAlignment.Top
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

-- Text that comes from players or saved data must not be read as markup.
function UI.escape(text: string): string
	local result = string.gsub(text, "[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" })
	return result
end

function UI.tint(text: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{text}</font>`
end

-- 12345 -> 12,345
function UI.count(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	local result = string.gsub(string.reverse(grouped), "^(%-?),", "%1")
	return result
end

--------------------------------------------------------------------------------
-- SURFACES
--------------------------------------------------------------------------------
--[[
	A sheet of dark glass. options:
	  Accent   color of the two lit corners; false for none
	  Solid    0..1, how opaque (default 0.86)
]]
function UI.panel(parent: Instance?, props: { [string]: any }?, options: any?): Frame
	options = options or {}
	local item = Instance.new("Frame")
	item.BorderSizePixel = 0
	item.BackgroundColor3 = Color3.new(1, 1, 1)
	item.BackgroundTransparency = 1 - (options.Solid or 0.88)
	for key, value in props or NONE do
		(item :: any)[key] = value
	end
	UI.corner(item, options.Radius)
	UI.new("UIGradient", item, { Rotation = 90, Color = ColorSequence.new(C.Panel, C.Ink) })
	local edge = UI.stroke(item, Color3.new(1, 1, 1), 0, 1)
	UI.new("UIGradient", edge, {
		Rotation = 90,
		Color = ColorSequence.new(C.Line),
		Transparency = UI.sequence({ { 0, 0.52 }, { 0.5, 0.82 }, { 1, 0.72 } }),
	})
	if options.Accent ~= false then
		UI.corners(item, options.Accent or C.Corona)
	end
	item.Parent = parent
	return item
end

-- Two lit corners, the mark of every important surface.
function UI.corners(parent: GuiObject, color: Color3, length: number?)
	local long = length or 22
	for index = 0, 1 do
		local holder = UI.frame(parent, {
			Name = "Corner",
			AnchorPoint = Vector2.new(index, index),
			Position = UDim2.new(index, index * 2 - 1, index, index * 2 - 1),
			Size = fromOffset(long, long),
			ZIndex = 3,
		})
		UI.new("Frame", holder, { AnchorPoint = Vector2.new(0, index), Position = fromScale(0, index), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = color })
		UI.new("Frame", holder, { AnchorPoint = Vector2.new(index, 0), Position = fromScale(index, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = color })
		for _, line in holder:GetChildren() do
			local wide = (line :: Frame).Size.X.Scale == 1
			UI.fade(line, (if wide then 0 else 90) + index * 180, { { 0, 0 }, { 1, 1 } })
		end
	end
end

-- A hairline that fades out at both ends, with a small diamond in the middle if wanted.
function UI.divider(parent: Instance, props: { [string]: any }?, diamond: boolean?): Frame
	local item = UI.new("Frame", parent, { Name = "Divider", Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.Line })
	for key, value in props or NONE do
		item[key] = value
	end
	UI.fade(item, 0, if diamond then { { 0, 1 }, { 0.12, 0.55 }, { 0.47, 0.55 }, { 0.48, 1 }, { 0.52, 1 }, { 0.53, 0.55 }, { 0.88, 0.55 }, { 1, 1 } } else { { 0, 0.5 }, { 0.7, 0.74 }, { 1, 1 } })
	if diamond then
		UI.diamond(item, 7, C.Corona, { Position = fromScale(0.5, 0.5) })
	end
	return item
end

-- A straight line between two points, given in pixels of the parent.
function UI.line(parent: Instance, from: Vector2, to: Vector2, color: Color3, thickness: number): any
	local ok, path = pcall(function()
		local path: any = Instance.new("Path2D")
		path.Thickness = thickness
		path.Color3 = color
		path:SetControlPoints({ Path2DControlPoint.new(fromOffset(from.X, from.Y)), Path2DControlPoint.new(fromOffset(to.X, to.Y)) })
		path.Parent = parent
		return path
	end)
	return if ok then path else nil
end

function UI.diamond(parent: Instance, size: number, color: Color3, props: { [string]: any }?): Frame
	local item = UI.new("Frame", parent, { Name = "Diamond", AnchorPoint = Vector2.new(0.5, 0.5), Size = fromOffset(size, size), Rotation = 45, BackgroundColor3 = color })
	for key, value in props or NONE do
		item[key] = value
	end
	return item
end

function UI.icon(parent: Instance, name: string, size: number, color: Color3?, props: { [string]: any }?): any
	local icon = Icons.new(parent, name, size, color or C.Text, props and props.Thickness)
	for key, value in props or NONE do
		if key ~= "Thickness" then
			(icon.Frame :: any)[key] = value
		end
	end
	return icon
end

-- Darkening that lies over the world behind a menu.
function UI.veil(parent: Instance, props: { [string]: any }, rotation: number, stops: { { number } }): Frame
	local item = UI.new("Frame", parent, { Name = "Veil", BackgroundColor3 = C.Ink, Size = fromScale(1, 1), ZIndex = 0 })
	for key, value in props do
		item[key] = value
	end
	UI.fade(item, rotation, stops)
	return item
end

--[[
	A soft dark cloud behind words that stand directly on the world: the group fades to the
	sides, the sheet inside it up and down. `side` "Right" keeps the right edge solid.
]]
function UI.mist(parent: Instance, props: { [string]: any }, strength: number?, side: string?, color: Color3?): CanvasGroup
	local clear = 1 - (strength or 0.6)
	local group = UI.new("CanvasGroup", parent, { Name = "Mist", BackgroundTransparency = 1, Size = fromScale(1, 1), ZIndex = 0 })
	for key, value in props do
		group[key] = value
	end
	UI.fade(group, 0, if side == "Right" then { { 0, 1 }, { 0.55, 0.15 }, { 1, 0 } } else { { 0, 1 }, { 0.3, 0.1 }, { 0.5, 0 }, { 0.7, 0.1 }, { 1, 1 } })
	local sheet = UI.new("Frame", group, { Name = "Sheet", Size = fromScale(1, 1), BackgroundColor3 = color or C.Ink })
	UI.fade(sheet, 90, { { 0, 1 }, { 0.28, clear + 0.08 }, { 0.5, clear }, { 0.72, clear + 0.08 }, { 1, 1 } })
	return group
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
	return if UI.Touch then math.max(size, math.ceil(37 / UI.Scale)) else size
end

--[[
	options:
	  Text, Icon     what it says
	  Style          Primary | Quiet | Ghost | Danger
	  Action         input action whose key is shown in front of the text
	  Height, Width  Width nil: as wide as the text
	  Color          accent for Quiet and Ghost
	  Sound          cue when used (default Click)
]]
function UI.button(parent: Instance?, options: any, click: (() -> ())?, props: { [string]: any }?): any
	local height = UI.finger(options.Height or 46)
	local width = options.Width and UI.finger(options.Width)
	local style = options.Style or "Quiet"
	local accent = options.Color or (if style == "Danger" then C.Danger else C.Corona)
	local item = UI.new("TextButton", nil, {
		Name = options.Name or options.Text or "Button",
		Text = "",
		AutoButtonColor = false,
		Size = fromOffset(width or 0, height),
		AutomaticSize = if options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		BackgroundColor3 = if style == "Primary" then C.Corona:Lerp(Color3.new(1, 1, 1), 0.35) else C.Raised,
	})
	for key, value in props or NONE do
		item[key] = value
	end
	UI.corner(item)
	local edge = UI.stroke(item, accent, 0.6, 1)
	local holder = UI.frame(item, { Size = UDim2.fromScale(if options.Width then 1 else 0, 1), AutomaticSize = if options.Width then Enum.AutomaticSize.None else Enum.AutomaticSize.X })
	UI.pad(holder, if options.Text then 20 else 0, 0)
	UI.list(holder, "H", 9, options.Align or "Center")
	local ink = if style == "Primary" then C.Ink else C.Text
	local key = if options.Action then UI.key(holder, options.Action) else nil
	local icon = if options.Icon then UI.icon(holder, options.Icon, options.IconSize or 22, if style == "Primary" then C.Ink else accent, { LayoutOrder = 1 }) else nil
	local label = if options.Text
		then UI.text(holder, options.Text, "Strong", { TextColor3 = ink, TextSize = options.TextSize or C.Size.Body, LayoutOrder = 2 })
		else nil

	local button: any = { Root = item, Label = label, Icon = icon, Key = key, Enabled = true, Selected = false }
	local hot, down = false, false
	local function paint()
		local on = button.Enabled
		local fill
		if style == "Primary" then
			fill = if not on then 0.75 elseif down then 0.2 elseif hot then 0 else 0.1
		elseif style == "Ghost" then
			fill = if button.Selected then 0.35 elseif hot and on then 0.55 else 1
		else
			fill = if button.Selected then 0 elseif down then 0.15 elseif hot and on then 0.1 else 0.45
		end
		UI.tween(item, C.Fast, { BackgroundTransparency = fill })
		UI.tween(edge, C.Fast, { Transparency = if not on then 0.9 elseif style == "Ghost" and not hot and not button.Selected then 1 elseif hot or button.Selected then 0.1 else 0.62 })
		if label then
			label.TextTransparency = if on then 0 else 0.55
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

function UI.key(parent: Instance, action: string, size: number?): Frame
	local height = size or 26
	local item = UI.new("Frame", parent, {
		Name = "Key",
		Size = fromOffset(height, height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.25,
	})
	UI.corner(item, 5)
	UI.stroke(item, C.Text, 0.45, 1)
	UI.pad(item, 7, 0)
	local label = UI.text(item, UI.Glyph(action), "Strong", { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextSize = math.floor(height * 0.56), TextXAlignment = Enum.TextXAlignment.Center })
	UI.new("UISizeConstraint", item, { MinSize = Vector2.new(height, height) })
	item.Visible = label.Text ~= ""
	table.insert(caps, { Frame = item, Label = label, Action = action })
	return item
end

-- After the player picked up another device.
function UI.refreshKeys()
	for index = #caps, 1, -1 do
		local cap = caps[index]
		if not cap.Frame.Parent then
			table.remove(caps, index)
		else
			cap.Label.Text = UI.Glyph(cap.Action)
			cap.Frame.Visible = cap.Label.Text ~= ""
		end
	end
end

--------------------------------------------------------------------------------
-- BARS AND RINGS
--------------------------------------------------------------------------------
--[[
	A filling bar with a pale trail that shows what was just lost.
	options: Color, Bright, Slant (studs of the angled end), Trail = false
]]
function UI.bar(parent: Instance, props: { [string]: any }, options: any): any
	local item = UI.new("Frame", parent, { Name = "Bar", BackgroundColor3 = C.Ink, BackgroundTransparency = 0.3, ClipsDescendants = true })
	for key, value in props do
		item[key] = value
	end
	UI.corner(item, options.Radius or 2)
	UI.stroke(item, options.Edge or C.Line, 0.62, 1)
	local trail = UI.new("Frame", item, { Name = "Trail", Size = fromScale(1, 1), BackgroundColor3 = C.Text, BackgroundTransparency = 0.25, Visible = options.Trail ~= false })
	UI.corner(trail, options.Radius or 2)
	local fill = UI.new("Frame", item, { Name = "Fill", Size = fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	UI.corner(fill, options.Radius or 2)
	local color = UI.new("UIGradient", fill, { Color = ColorSequence.new(options.Color, options.Bright or options.Color) })
	-- A line of light along the upper edge
	local shine = UI.new("Frame", fill, { Name = "Shine", Size = UDim2.new(1, 0, 0.42, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82 })
	UI.corner(shine, options.Radius or 2)

	local bar = { Root = item, Fill = fill, Value = 1, Trailing = 1, Hold = 0 }
	function bar:Set(value: number, instant: boolean?)
		value = math.clamp(value, 0, 1)
		if value == bar.Value and not instant then
			return
		end
		if value < bar.Value then
			bar.Hold = 0.35
		end
		bar.Value = value
		fill.Size = fromScale(value, 1)
		fill.Visible = value > 0.002
		if instant or value > bar.Trailing then
			bar.Trailing = value
			trail.Size = fromScale(value, 1)
		end
	end
	function bar:SetColor(from: Color3, to: Color3)
		color.Color = ColorSequence.new(from, to)
	end
	-- Lets the trail catch up; call it every frame while the bar is visible
	function bar:Step(dt: number)
		if bar.Trailing <= bar.Value then
			return
		end
		bar.Hold -= dt
		if bar.Hold <= 0 then
			bar.Trailing = math.max(bar.Value, bar.Trailing - dt * math.max(0.5, (bar.Trailing - bar.Value) * 4))
			trail.Size = fromScale(bar.Trailing, 1)
		end
	end
	return bar
end

-- A ring that fills clockwise from the top, made of two half rings that are turned.
function UI.ring(parent: Instance, size: number, thickness: number, color: Color3, back: Color3?): any
	local item = UI.frame(parent, { Name = "Ring", Size = fromOffset(size, size) })
	local base = UI.frame(item, { Name = "Track", AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(0.5, 0.5), Size = UDim2.new(1, -thickness * 2, 1, -thickness * 2) })
	UI.corner(base, 0.5)
	local track = UI.stroke(base, back or C.Line, 0.78, thickness)
	local halves = {}
	for index = 1, 2 do
		local right = index == 1
		local half = UI.frame(item, { Name = if right then "Right" else "Left", Position = fromScale(if right then 0.5 else 0, 0), Size = fromScale(0.5, 1), ClipsDescendants = true })
		local circle = UI.frame(half, { AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(if right then 0 else 1, 0.5), Size = UDim2.new(2, -thickness * 2, 1, -thickness * 2) })
		UI.corner(circle, 0.5)
		local stroke = UI.stroke(circle, color, 0, thickness)
		local gradient = UI.new("UIGradient", stroke, { Transparency = UI.sequence({ { 0, 0 }, { 0.499, 0 }, { 0.5, 1 }, { 1, 1 } }) })
		halves[index] = { Gradient = gradient, Stroke = stroke, Frame = half }
	end
	local ring = { Root = item, Track = track, Value = -1 }
	function ring:Set(value: number)
		value = math.clamp(value, 0, 1)
		if math.abs(value - ring.Value) < 0.001 then
			return
		end
		ring.Value = value
		halves[1].Gradient.Rotation = math.min(value * 2, 1) * 180
		halves[2].Gradient.Rotation = 180 + math.clamp(value * 2 - 1, 0, 1) * 180
		halves[1].Frame.Visible = value > 0.002
		halves[2].Frame.Visible = value > 0.5
	end
	function ring:SetColor(value: Color3)
		for _, half in halves do
			half.Stroke.Color = value
		end
	end
	ring:Set(0)
	return ring
end

--------------------------------------------------------------------------------
-- LISTS
--------------------------------------------------------------------------------
-- A vertical list that scrolls; its children are laid out with `gap` between them.
function UI.scroll(parent: Instance, props: { [string]: any }, gap: number?): ScrollingFrame
	local item = UI.new("ScrollingFrame", parent, {
		BackgroundTransparency = 1,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Line,
		ScrollBarImageTransparency = 0.35,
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
		UI.pad(item, 2, 2, 12, 8)
	end
	return item
end

-- A small lit number. badge:Set(0) hides it.
function UI.badge(parent: Instance, props: { [string]: any }): any
	local root = UI.new("Frame", parent, { Name = "Badge", Size = fromOffset(18, 18), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Corona, ZIndex = 4 })
	for key, value in props do
		(root :: any)[key] = value
	end
	UI.corner(root, 9)
	UI.pad(root, 5, 0)
	local label = UI.text(root, "", "Strong", { Size = fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, TextColor3 = C.Ink, TextXAlignment = Enum.TextXAlignment.Center })
	local badge = { Root = root }
	function badge:Set(count: number)
		root.Visible = count > 0
		label.Text = if count > 99 then "99" else tostring(count)
	end
	return badge
end

--[[
	A row of tabs. entries: { { Id, Text, Icon } }. Calls `pick(id)`; select(id) changes it
	from outside without calling back.
]]
function UI.tabs(parent: Instance, props: { [string]: any }, entries: { any }, pick: (string) -> (), options: any?): any
	options = options or {}
	local holder = UI.frame(parent, { Name = "Tabs", AutomaticSize = Enum.AutomaticSize.X, Size = fromOffset(0, UI.finger(options.Height or 44)) })
	for key, value in props do
		(holder :: any)[key] = value
	end
	UI.list(holder, "H", options.Gap or 6)
	local tabs = { Root = holder, Current = "", Buttons = {} }
	function tabs:Select(id: string)
		tabs.Current = id
		for key, tab in tabs.Buttons do
			local on = key == id
			tab.Line.Visible = on
			if tab.Label then
				tab.Label.TextColor3 = if on then C.Text else C.Faint
			end
			if tab.Icon then
				tab.Icon:SetColor(if on then C.Corona else C.Faint)
			end
		end
	end
	-- A small lit number at the corner of a tab: something waits there. 0 takes it away.
	function tabs:Badge(id: string, count: number)
		local tab = tabs.Buttons[id]
		if not tab then
			return
		end
		if not tab.Badge then
			if count <= 0 then
				return
			end
			tab.Badge = UI.badge(tab.Root, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -1, 0, 3) })
		end
		tab.Badge:Set(count)
	end
	for index, entry in entries do
		local button = UI.new("TextButton", holder, { Name = entry.Id, Text = "", AutoButtonColor = false, LayoutOrder = index, BackgroundColor3 = C.Raised, BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X })
		UI.corner(button)
		local inner = UI.frame(button, { Size = fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
		-- A lone icon still has to be wide enough to hit
		UI.pad(inner, math.max(options.Pad or 14, (UI.finger(0) - (options.IconSize or 20)) / 2), 0)
		UI.list(inner, "H", 8)
		local icon = if entry.Icon then UI.icon(inner, entry.Icon, options.IconSize or 20, C.Faint) else nil
		local label = if entry.Text then UI.text(inner, entry.Text, "Strong", { TextColor3 = C.Faint, TextSize = options.TextSize or C.Size.Body, LayoutOrder = 1 }) else nil
		local line = UI.new("Frame", button, { Name = "Line", AnchorPoint = Vector2.new(0.5, 1), Position = fromScale(0.5, 1), Size = UDim2.new(1, -18, 0, 2), BackgroundColor3 = C.Corona, Visible = false })
		UI.fade(line, 0, { { 0, 1 }, { 0.5, 0 }, { 1, 1 } })
		tabs.Buttons[entry.Id] = { Root = button, Icon = icon, Label = label, Line = line }
		UI.press(button, function(hot)
			UI.tween(button, C.Fast, { BackgroundTransparency = if hot then 0.6 else 1 })
		end, function()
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
-- A value from a fixed list, changed with arrows.
function UI.choice(parent: Instance, options: { string }, value: string, change: (string) -> ()): any
	local size = UI.finger(40)
	local holder = UI.frame(parent, { Name = "Choice", Size = fromOffset(280, size) })
	local label = UI.text(holder, value, "Strong", { AnchorPoint = Vector2.new(0.5, 0.5), Position = fromScale(0.5, 0.5) })
	local control = { Root = holder, Value = value }
	local function step(by: number)
		local index = table.find(options, control.Value) or 1
		index = (index - 1 + by) % #options + 1
		control:Set(options[index])
		change(options[index])
	end
	function control:Set(nextValue: string)
		control.Value = nextValue
		label.Text = nextValue
	end
	UI.button(holder, { Icon = "Left", Width = size, Height = size, Style = "Ghost", Name = "Back" }, function()
		step(-1)
	end)
	UI.button(holder, { Icon = "Right", Width = size, Height = size, Style = "Ghost", Name = "Next" }, function()
		step(1)
	end, { AnchorPoint = Vector2.new(1, 0), Position = fromScale(1, 0) })
	return control
end

function UI.toggle(parent: Instance, value: boolean, change: (boolean) -> ()): any
	local button = UI.new("TextButton", parent, { Name = "Toggle", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = fromOffset(UI.finger(64) + 16, UI.finger(40)) })
	local item = UI.new("Frame", button, { Name = "Pill", AnchorPoint = Vector2.new(1, 0.5), Position = fromScale(1, 0.5), Size = fromOffset(64, 32), BackgroundColor3 = C.Raised })
	UI.corner(item, 0.5)
	local edge = UI.stroke(item, C.Line, 0.5)
	local knob = UI.new("Frame", item, { AnchorPoint = Vector2.new(0, 0.5), Size = fromOffset(22, 22), BackgroundColor3 = C.Faint, Position = UDim2.new(0, 5, 0.5, 0) })
	UI.corner(knob, 0.5)
	local control = { Root = button, Value = value }
	local function paint(instant: boolean?)
		local on = control.Value
		local info = if instant then TweenInfo.new(0) else C.Fast
		UI.tween(knob, info, { Position = UDim2.new(0, if on then 37 else 5, 0.5, 0), BackgroundColor3 = if on then C.Corona else C.Faint })
		UI.tween(item, info, { BackgroundTransparency = if on then 0 else 0.55 })
	end
	function control:Set(on: boolean)
		control.Value = on
		paint()
	end
	UI.press(button, function(hot)
		edge.Transparency = if hot then 0.1 else 0.5
	end, function()
		control:Set(not control.Value)
		UI.Sound("Click")
		change(control.Value)
	end)
	paint(true)
	return control
end

-- Drag, tap, or push left and right on a gamepad.
function UI.slider(parent: Instance, low: number, high: number, step: number, value: number, change: (number) -> ()): any
	local item = UI.new("TextButton", parent, { Name = "Slider", Text = "", AutoButtonColor = false, Size = fromOffset(280, UI.finger(36)), BackgroundTransparency = 1 })
	local track = UI.new("Frame", item, { AnchorPoint = Vector2.new(0, 0.5), Position = fromScale(0, 0.5), Size = UDim2.new(1, -66, 0, 4), BackgroundColor3 = C.Raised })
	UI.corner(track, 0.5)
	local fill = UI.new("Frame", track, { Size = fromScale(0, 1), BackgroundColor3 = C.Corona })
	UI.corner(fill, 0.5)
	local knob = UI.diamond(track, 15, C.Text, { ZIndex = 2 })
	local label = UI.text(item, "", "Strong", { AnchorPoint = Vector2.new(1, 0.5), Position = fromScale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right })
	local control = { Root = item, Value = value }
	local function show()
		local alpha = (control.Value - low) / (high - low)
		fill.Size = fromScale(alpha, 1)
		knob.Position = fromScale(alpha, 0.5)
		label.Text = `{math.floor(control.Value * 100 + 0.5)}%`
	end
	function control:Set(nextValue: number)
		control.Value = math.clamp(math.round(nextValue / step) * step, low, high)
		show()
	end
	local dragging: InputObject? = nil
	local function follow(x: number)
		local alpha = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		local before = control.Value
		control:Set(low + math.clamp(alpha, 0, 1) * (high - low))
		if control.Value ~= before then
			change(control.Value)
		end
	end
	local T = Enum.UserInputType
	item.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == T.MouseButton1 or input.UserInputType == T.Touch then
			dragging = input
			follow(input.Position.X)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.DPadRight then
			control:Set(control.Value + (if input.KeyCode == Enum.KeyCode.DPadRight then step else -step))
			change(control.Value)
		end
	end)
	local service = game:GetService("UserInputService")
	local links = {
		service.InputChanged:Connect(function(input: InputObject)
			if dragging and (input == dragging or (dragging.UserInputType == T.MouseButton1 and input.UserInputType == T.MouseMovement)) then
				follow(input.Position.X)
			end
		end),
		service.InputEnded:Connect(function(input: InputObject)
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
	show()
	return control
end

--------------------------------------------------------------------------------
-- THREE DIMENSIONS
--------------------------------------------------------------------------------
--[[
	Shows a model in a small window of its own. options:
	  Turn    CFrame the model is turned by
	  Margin  space around it, 1 = tight
]]
function UI.model(parent: Instance, model: Model, props: { [string]: any }?, options: any?): ViewportFrame
	options = options or {}
	local view = UI.new("ViewportFrame", parent, {
		BackgroundTransparency = 1,
		Size = fromScale(1, 1),
		Ambient = Color3.fromRGB(150, 144, 176),
		LightColor = Color3.fromRGB(255, 246, 236),
		LightDirection = Vector3.new(-0.6, -1, -0.7),
	})
	for key, value in props or NONE do
		view[key] = value
	end
	model:PivotTo(options.Turn or CFrame.new())
	model.Parent = view
	local frame, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	local reach = math.max(size.X, size.Y) * 0.5 * (options.Margin or 1.15) / math.tan(math.rad(12)) + size.Z * 0.5
	camera.CFrame = CFrame.lookAt(frame.Position + Vector3.new(0, 0, reach), frame.Position)
	camera.Parent = view
	view.CurrentCamera = camera
	return view
end

-- The frame around whatever a gamepad has selected.
function UI.selection()
	local item = UI.frame(nil, { Name = "Selection", Size = UDim2.new(1, 8, 1, 8), Position = fromOffset(-4, -4) })
	UI.corner(item, 6)
	UI.stroke(item, C.Corona, 0, 2)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if gui then
		gui.SelectionImageObject = item
	end
end

return UI
