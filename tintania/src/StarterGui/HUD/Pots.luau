--!nonstrict
-- The three pots. The one the brush is dipped in stands in front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local SIGNS = UI.Signs

return function(root: Frame, trove: any, Client: any): any
	local wide = UI.finger(if UI.Compact then 64 else 82)
	local high = math.floor(wide * 1.14)
	local holder = UI.frame(root, { Name = "Pots", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if UI.Compact then -12 else -24), Size = UDim2.fromOffset(0, high + 30), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(holder, "H", if UI.Compact then 14 else 20, "Center", "Bottom")
	if Client.Device.Kind == "Pad" then
		UI.key(holder, "Previous", 30).LayoutOrder = 0
		UI.key(holder, "Next", 30).LayoutOrder = 9
	end
	local pots = {}
	for index, base in Hues.Base do
		local hue = Hues.List[base]
		local button = UI.new("TextButton", holder, { Name = base, Text = "", AutoButtonColor = false, LayoutOrder = index, Size = UDim2.fromOffset(wide, high + 30), BackgroundTransparency = 1 })
		local scale = UI.new("UIScale", button)
		local body = UI.frame(button, { Name = "Body", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(wide, high) })
		local plate = UI.new("Frame", body, { Name = "Plate", Position = UDim2.fromOffset(-9, -9), Size = UDim2.new(1, 18, 1, 18), BackgroundColor3 = C.White, Visible = false, ZIndex = 0 })
		UI.corner(plate, 24)
		UI.edge(plate, 3)
		local glass = UI.new("Frame", body, { Name = "Glass", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 1, -8), BackgroundColor3 = C.Page })
		UI.corner(glass, 16)
		UI.edge(glass, 4)
		local inside = UI.frame(glass, { Name = "Inside", Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 1, -12) })
		local paint = UI.new("Frame", inside, { Name = "Paint", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = hue.Main })
		UI.corner(paint, 11)
		local shine = UI.new("Frame", paint, { Name = "Shine", Position = UDim2.fromOffset(5, 3), Size = UDim2.new(1, -10, 0, 4), BackgroundColor3 = hue.Light })
		UI.corner(shine, 0.5)
		local lip = UI.new("Frame", body, { Name = "Lip", Position = UDim2.fromOffset(-5, 0), Size = UDim2.new(1, 10, 0, 15), BackgroundColor3 = hue.Deep, ZIndex = 3 })
		UI.corner(lip, 7)
		UI.edge(lip, 3.5)
		local count = UI.label(glass, "0", math.floor(wide * 0.44), { Name = "Count", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), ZIndex = 4 })
		UI.icon(glass, SIGNS[base], math.floor(wide * 0.27), hue.Deep, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), ZIndex = 4, Thickness = 3.4 })
		if Client.Device.Kind == "Keys" then
			local key = UI.key(body, base, 24)
			key.AnchorPoint = Vector2.new(0.5, 0.5)
			key.Position = UDim2.fromScale(0.5, 1)
			key.ZIndex = 6
		end
		pots[base] = { Button = button, Body = body, Scale = scale, Plate = plate, Paint = paint, Count = count, Shown = -1 }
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
		pot.Count.TextColor3 = if now == 0 then Hues.List[base].Light else C.White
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
			UI.tween(pot.Scale, C.Pop, { Scale = if on then 1.1 else 0.86 })
			UI.tween(pot.Body, C.Pop, { Position = UDim2.new(0, 0, 1, if on then -10 else 0) })
		end
	end
	for _, base in Hues.Base do
		level(base, true)
	end
	choose()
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
			holder.Visible = Client.Talk.Current == nil
		end,
	}
end
