--!nonstrict
--[[
	Slots
	One ability slot, shared by the hotbar and the touch controls. While an ability cools
	down its slot is an eclipse: a black disc covers it and slides away until it is ready.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local scale = UDim2.fromScale

local Slots = {}

function Slots.new(parent: Instance, size: number, class: string?): any
	local root = UI.new(class or "Frame", parent, { Name = "Slot", Size = UDim2.fromOffset(size, size), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.18 })
	if root:IsA("GuiButton") then
		root.Text = ""
		root.AutoButtonColor = false
	end
	UI.corner(root, 0.5)
	local edge = UI.stroke(root, C.Line, 0.5, if size > 70 then 2 else 1.5)
	-- Everything that the shadow may cover sits in a round, clipped group
	local lens = UI.new("CanvasGroup", root, { Name = "Lens", BackgroundTransparency = 1, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2) })
	UI.corner(lens, 0.5)
	local glow = UI.new("Frame", lens, { Size = scale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
	local tint = UI.new("UIGradient", glow, { Rotation = 60 })
	local holder = UI.frame(lens, { Name = "Symbol", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.56, size * 0.56), ZIndex = 2 })
	local shadow = UI.new("Frame", lens, { Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = scale(1.04, 1.04), BackgroundColor3 = Color3.fromRGB(5, 3, 10), BackgroundTransparency = 0.12, Visible = false, ZIndex = 3 })
	UI.corner(shadow, 0.5)
	UI.stroke(shadow, C.Corona, 0.35, 1)
	local count = UI.text(root, "", "Number", { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), TextSize = math.floor(size * 0.36), ZIndex = 5, TextStrokeTransparency = 0.6, TextStrokeColor3 = C.Ink, TextXAlignment = Enum.TextXAlignment.Center })

	local slot: any = { Root = root, Edge = edge, Icon = nil, Id = nil, Color = C.Line, Cost = 0, Covered = false }

	function slot:Set(id: string?)
		if slot.Id == id and slot.Icon then
			return
		end
		slot.Id = id
		if slot.Icon then
			slot.Icon.Frame:Destroy()
			slot.Icon = nil
		end
		local config = id and AbilityConfig.get(id)
		if config then
			local school = AbilityConfig.Schools[config.School]
			slot.Color = school.Color
			slot.Cost = config.Energy
			slot.Icon = UI.icon(holder, config.Icon, size * 0.56, Color3.new(1, 1, 1))
			tint.Color = ColorSequence.new(school.Color:Lerp(C.Ink, 0.35), school.Dark:Lerp(C.Ink, 0.4))
			edge.Color = school.Color
			edge.Transparency = 0.25
			root.BackgroundTransparency = 0.18
			glow.Visible = true
		else
			slot.Color = C.Line
			edge.Color = C.Line
			edge.Transparency = 0.72
			root.BackgroundTransparency = 0.5
			glow.Visible = false
		end
		slot:Cool(0, 1)
	end

	-- seconds left of a cooldown that is `length` long
	function slot:Cool(left: number, length: number)
		local covered = left > 0.02
		if covered then
			local gone = 1 - math.clamp(left / math.max(length, 0.1), 0, 1)
			shadow.Position = scale(0.5 + gone * 1.02, 0.5 - gone * 0.22)
			count.Text = if left >= 9.95 then tostring(math.ceil(left)) else string.format("%.1f", left)
		elseif slot.Covered then
			count.Text = ""
			slot:Ready()
		end
		if covered ~= slot.Covered then
			slot.Covered = covered
			shadow.Visible = covered
		end
	end

	-- The moment the light returns
	function slot:Ready()
		edge.Thickness = 4
		edge.Transparency = 0
		UI.tween(edge, C.Smooth, { Thickness = if size > 70 then 2 else 1.5, Transparency = 0.25 })
	end

	-- Not enough energy: the symbol fades to blue-gray
	function slot:Afford(can: boolean)
		if slot.Poor == not can then
			return
		end
		slot.Poor = not can
		if slot.Icon then
			slot.Icon:SetColor(if can then Color3.new(1, 1, 1) else Color3.fromRGB(104, 118, 168))
		end
		glow.BackgroundTransparency = if can then 0 else 0.6
	end

	function slot:Refuse()
		edge.Color = C.Danger
		UI.tween(edge, C.Smooth, { Color = slot.Color })
	end

	slot:Set(nil)
	return slot
end

return Slots
