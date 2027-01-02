--!nonstrict
--[[
	Window
	The frame every window shares: a large sheet of paper on a dimmed world, its title on a
	strip of tape, drops of colour and the cross at the top.

		local window = Window.new(root, trove, Client, "Map", "Blue")
		window.Body   put the content here; window.Wide and window.High are its size
]]
local UI = require(script.Parent)
local Hues = require(script.Parent.Parent.Parent.Configurations.Hues)
local Words = require(script.Parent.Parent.Words)

local C = UI.Theme
local Window = {}

function Window.new(root: Frame, trove: any, Client: any, name: string, hue: string, drops: boolean?): any
	local canvas = UI.Canvas
	local compact = UI.Compact
	local wide = math.min(canvas.X - (if compact then 56 else 120), 1120)
	local high = math.min(canvas.Y - (if compact then 48 else 130), 720)
	local dim = UI.new("TextButton", root, { Name = "Dim", Text = "", AutoButtonColor = false, Position = UDim2.fromScale(-0.5, -0.5), Size = UDim2.fromScale(2, 2), BackgroundColor3 = C.Ink, BackgroundTransparency = 1, Selectable = false })
	UI.tween(dim, C.Smooth, { BackgroundTransparency = 0.5 })
	trove:Connect(dim.Activated, function()
		Client.Interface.close()
	end)
	local sheet = UI.frame(root, { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if compact then 8 else 12), Size = UDim2.fromOffset(wide, high) })
	-- Takes the clicks, so they do not fall through to the dimmed world
	UI.new("TextButton", sheet, { Name = "Catch", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Selectable = false, ZIndex = 0 })
	local paper = UI.sheet(sheet, { Size = UDim2.fromScale(1, 1) }, { Radius = 26, Lift = 9 })
	UI.tape(sheet, Words.get(name), hue, { Position = UDim2.fromOffset(26, if compact then -16 else -24) }, if compact then 28 else 38)
	local close = UI.button(sheet, { Icon = "Close", Style = "Red", Width = 50, Height = 50, Name = "Close", Sound = "Close" }, function()
		Client.Interface.close()
	end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if compact then 10 else 16, 0, if compact then -10 else -18), ZIndex = 5, SelectionOrder = 9 })
	if drops then
		local purse = UI.new("Frame", sheet, { Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if compact then -58 else -60, 0, if compact then -12 else -20), Size = UDim2.fromOffset(0, 42), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.White, ZIndex = 4 })
		UI.corner(purse, 0.5)
		UI.edge(purse)
		UI.pad(purse, 14, 0)
		UI.list(purse, "H", 6)
		UI.icon(purse, "Drop", 26, Hues.List.Blue.Main, { Thickness = 3 })
		local count = UI.text(purse, "", "Large", { LayoutOrder = 1 })
		trove:Add(Client.State.watch("Drops", function(value: number?)
			count.Text = Words.count(value or 0)
		end))
	end
	local edge = if compact then 20 else 30
	local top = if compact then 28 else 42
	local body = UI.frame(paper, { Name = "Body", Position = UDim2.fromOffset(edge, top), Size = UDim2.new(1, -edge * 2, 1, -top - (if compact then 16 else 26)) })
	return { Sheet = sheet, Paper = paper, Body = body, Close = close, Wide = wide - edge * 2, High = high - top - (if compact then 16 else 26) }
end

return Window
