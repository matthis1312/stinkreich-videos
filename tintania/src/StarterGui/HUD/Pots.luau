--!nonstrict
--[[
	The three pots. The one the brush is dipped in stands in front. An empty one shows the
	sign of its colour, which also stands at the spring where it can be filled.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local KEY = 24

return function(root: Frame, trove: any, Client: any): any
	local compact = UI.Compact
	local wide = UI.finger(if compact then 64 else 84)
	local high = math.floor(wide * 1.12)
	local low = 0 -- room for the key under each pot
	local holder = UI.frame(root, { Name = "Pots", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -10 else -14), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(holder, "H", if compact then 22 else 24, "Center", "Bottom")
	-- The two buttons of a gamepad that lead from pot to pot
	local sides = {}
	for order, action in { [0] = "Previous", [9] = "Next" } do
		local side = UI.frame(holder, { Name = action, LayoutOrder = order, Size = UDim2.fromOffset(32, 32), AutomaticSize = Enum.AutomaticSize.X })
		UI.key(side, action, 32)
		table.insert(sides, side)
	end
	local pots = {}
	for index, base in Hues.Base do
		local hue = Hues.List[base]
		-- The button keeps its size, only what is drawn in it grows and shrinks
		local button = UI.new("TextButton", holder, { Name = base, Text = "", AutoButtonColor = false, LayoutOrder = index, BackgroundTransparency = 1 })
		local body = UI.frame(button, { Name = "Body", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(wide, high) })
		local scale = UI.new("UIScale", body)
		local plate = UI.new("Frame", body, { Name = "Plate", Position = UDim2.fromOffset(-10, -9), Size = UDim2.new(1, 20, 1, 19), BackgroundColor3 = C.White, Visible = false, ZIndex = 0 })
		UI.corner(plate, 24)
		UI.edge(plate, 3)
		local glass = UI.new("Frame", body, { Name = "Glass", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 1, -8), BackgroundColor3 = C.Page })
		UI.corner(glass, 16)
		UI.edge(glass, 4)
		local inside = UI.frame(glass, { Name = "Inside", Position = UDim2.fromOffset(4, 10), Size = UDim2.new(1, -8, 1, -14) })
		local paint = UI.new("Frame", inside, { Name = "Paint", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = hue.Main })
		UI.corner(paint, 11)
		local shine = UI.new("Frame", paint, { Name = "Shine", Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 4), BackgroundColor3 = hue.Light })
		UI.corner(shine, 0.5)
		local lip = UI.new("Frame", body, { Name = "Lip", Position = UDim2.fromOffset(-5, 0), Size = UDim2.new(1, 10, 0, 15), BackgroundColor3 = hue.Deep, ZIndex = 3 })
		UI.corner(lip, 7)
		UI.edge(lip, 3.5)
		local count = UI.label(glass, "0", math.floor(wide * 0.46), { Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), ZIndex = 4 })
		local sign = UI.icon(glass, UI.Signs[base], math.floor(wide * 0.26), hue.Deep, { Name = "Sign", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), ZIndex = 4, Thickness = 3.4 })
		local empty = UI.icon(glass, UI.Signs[base], math.floor(wide * 0.54), hue.Main, { Name = "Empty", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), ZIndex = 4, Thickness = 2.8 })
		local key = UI.key(button, base, KEY)
		key.AnchorPoint = Vector2.new(0.5, 1)
		key.Position = UDim2.fromScale(0.5, 1)
		pots[base] = { Button = button, Body = body, Scale = scale, Plate = plate, Paint = paint, Count = count, Sign = sign.Frame, Empty = empty.Frame, Shown = -1 }
		UI.press(button, function() end, function()
			Client.Brush.choose(base)
		end)
	end

	local function level(base: string, instant: boolean?)
		local pot = pots[base]
		local now, most = Client.State.Pots[base], Client.State.size(base)
		if now == pot.Shown and most == pot.Most then
			return
		end
		pot.Count.Text = tostring(now)
		pot.Count.Visible, pot.Sign.Visible, pot.Empty.Visible = now > 0, now > 0, now < 1
		local share = if now > 0 then 0.14 + 0.86 * math.min(1, now / most) else 0
		pot.Paint.Visible = share > 0
		if instant then
			pot.Paint.Size = UDim2.fromScale(1, share)
		else
			UI.tween(pot.Paint, C.Fast, { Size = UDim2.fromScale(1, share) })
		end
		pot.Shown, pot.Most = now, most
	end
	local function choose()
		for base, pot in pots do
			local on = base == Client.Brush.Base
			pot.Plate.Visible = on
			UI.tween(pot.Scale, C.Pop, { Scale = if on then 1.08 else 0.86 })
			UI.tween(pot.Body, C.Pop, { Position = UDim2.new(0.5, 0, 1, -low - (if on then 9 else 0)) })
		end
	end
	-- Keys stand under the pots, the buttons of a gamepad beside them
	local function arrange()
		local kind = Client.Device.Kind
		low = if kind == "Keys" then KEY + 8 else 0
		holder.Size = UDim2.fromOffset(0, high + low + 30)
		for _, side in sides do
			side.Visible = kind == "Pad"
		end
		for _, pot in pots do
			pot.Button.Size = UDim2.fromOffset(wide, high + low)
		end
		choose()
	end
	for _, base in Hues.Base do
		level(base, true)
	end
	arrange()
	trove:Connect(Client.Device.Changed, arrange)
	trove:Connect(Client.State.PotsChanged, level)
	trove:Connect(Client.Brush.Changed, choose)
	local function all()
		for _, base in Hues.Base do
			level(base)
		end
	end
	trove:Add(Client.State.watch("Pots", all))
	trove:Add(Client.State.watch("Wearing.Brush", all))

	-- A pot that is asked for but empty wobbles
	local wobble = {}
	trove:Connect(Client.Brush.Denied, function(kind: string, base: string)
		if kind == "Empty" then
			wobble[base] = 0.5
		end
	end)
	return {
		Update = function(dt: number)
			for base, rest in wobble do
				rest -= dt
				pots[base].Body.Rotation = if rest > 0 then math.sin(rest * 40) * 9 * rest * 2 else 0
				wobble[base] = if rest > 0 then rest else nil
			end
		end,
	}
end
