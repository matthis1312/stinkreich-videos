--!nonstrict
--[[
	Touch
	Controls for fingers: a floating stick for the left thumb, an arc of buttons for the
	right one, and small buttons for pages at the top. Every button sends the same named
	actions as keys do, so nothing else has to know about touch screens.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Slots = require(script.Parent.Slots)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

local REACH = 62 -- how far the stick moves

return function(root: Frame, trove: any, Client: any)
	local Input, State, Abilities = Client.Input, Client.State, Client.Abilities

	--------------------------------------------------------------------------------
	-- THE STICK: appears wherever the thumb comes down
	--------------------------------------------------------------------------------
	local zone = UI.new("TextButton", root, { Name = "Stick", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = scale(0, 1), Size = scale(0.42, 0.66), Selectable = false })
	local rest = UDim2.new(0, 150, 1, -140)
	local base = UI.new("Frame", zone, { Name = "Base", AnchorPoint = Vector2.new(0.5, 0.5), Position = rest, Size = offset(150, 150), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.7 })
	UI.corner(base, 0.5)
	local edge = UI.stroke(base, C.Text, 0.7, 2)
	local knob = UI.new("Frame", base, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(64, 64), BackgroundColor3 = C.Text, BackgroundTransparency = 0.5 })
	UI.corner(knob, 0.5)

	local finger: InputObject? = nil
	local origin = Vector2.zero
	local function steer(input: InputObject)
		local delta = (Vector2.new(input.Position.X, input.Position.Y) - origin) / UI.Scale
		local length = delta.Magnitude
		if length > REACH then
			-- The base follows a thumb that wanders off
			if length > REACH * 1.7 then
				origin += delta.Unit * (length - REACH * 1.7) * UI.Scale
			end
			delta = delta.Unit * REACH
		end
		knob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
		local push = delta / REACH
		Input.Stick = if push.Magnitude < 0.14 then Vector2.zero else push
		edge.Color = if push.Magnitude > 0.92 then C.Corona else C.Text
	end
	local function letGo()
		finger = nil
		Input.Stick = Vector2.zero
		base.Position = rest
		knob.Position = scale(0.5, 0.5)
		edge.Color = C.Text
	end
	zone.InputBegan:Connect(function(input: InputObject)
		if not finger and input.UserInputType == Enum.UserInputType.Touch then
			finger = input
			origin = Vector2.new(input.Position.X, input.Position.Y)
			local at = (origin - zone.AbsolutePosition) / UI.Scale
			base.Position = offset(at.X, at.Y)
			steer(input)
		end
	end)
	trove:Connect(UserInputService.InputChanged, function(input: InputObject)
		if input == finger then
			steer(input)
		end
	end)
	trove:Connect(UserInputService.InputEnded, function(input: InputObject)
		if input == finger then
			letGo()
		end
	end)
	trove:Connect(Input.LockChanged, function()
		letGo()
	end)
	trove:Add(letGo)

	--------------------------------------------------------------------------------
	-- THE ARC
	--------------------------------------------------------------------------------
	local function bind(button: GuiButton, action: string)
		local active: InputObject? = nil
		button.InputBegan:Connect(function(input: InputObject)
			if not active and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
				active = input
				button.BackgroundTransparency = 0
				Input.press(action)
			end
		end)
		local function release(input: InputObject)
			if input == active then
				active = nil
				button.BackgroundTransparency = 0.3
				Input.release(action)
			end
		end
		button.InputEnded:Connect(release)
		trove:Connect(UserInputService.InputEnded, release)
		trove:Add(function()
			if active then
				Input.release(action)
			end
		end)
	end

	local function round(action: string, icon: string, size: number, right: number, bottom: number, color: Color3?): (TextButton, any)
		local button = UI.new("TextButton", root, { Name = action, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -right, 1, -bottom), Size = offset(size, size), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.3, Selectable = false })
		UI.corner(button, 0.5)
		UI.stroke(button, color or C.Text, 0.5, 2)
		local drawn = UI.icon(button, icon, size * 0.5, color or C.Text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) })
		bind(button, action)
		return button, drawn
	end

	local _, weapon = round("Light", "Sword", 124, 104, 104)
	round("Heavy", "Greatsword", 78, 92, 222)
	round("Dodge", "Dodge", 84, 216, 70)
	round("Jump", "Up", 78, 214, 166)
	round("Block", "Shield", 66, 312, 54)
	round("LockOn", "Target", 56, 40, 300)

	-- Abilities on a wider arc around the thumb
	local slots = {}
	local ARC = { { 310, 136, 66 }, { 292, 218, 66 }, { 222, 274, 66 }, { 132, 320, 78 } }
	for index, place in ARC do
		local slot = Slots.new(root, place[3], "TextButton")
		slot.Root.Name = "Ability" .. index
		slot.Root.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Root.Position = UDim2.new(1, -place[1], 1, -place[2])
		slot.Root.Selectable = false
		slot.Root.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				Input.press("Ability" .. index)
				Input.release("Ability" .. index)
			end
		end)
		slots[index] = slot
	end
	local function refresh()
		for index, slot in slots do
			slot:Set(Abilities.inSlot(index))
			slot.Root.Visible = slot.Id ~= nil
		end
	end
	trove:Add(State.watch("Abilities", refresh))
	trove:Add(Abilities.Denied:Connect(function(index: any)
		local slot = slots[tonumber(index) or 0]
		if slot then
			slot:Refuse()
		end
	end))
	refresh()

	local flask, flaskIcon = round("Flask", "Flask", 60, 404, 48, C.HealthBright)
	local count = UI.text(flask, "", "Strong", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 2), TextStrokeTransparency = 0.4, TextStrokeColor3 = C.Ink })
	trove:Add(State.onAttribute("Flasks", function(left: any)
		count.Text = tostring(left or 0)
		flaskIcon:SetColor(if (left or 0) > 0 then C.HealthBright else C.Faint)
	end, true))

	local awaken = round("Transform", "Eclipse", 72, 392, 130, C.Awakening)
	local function refreshAwaken()
		local form = State.get("Form")
		awaken.Visible = (State.attribute("Awakening") or 0) >= 100 and form ~= nil and form ~= ""
	end
	trove:Add(State.onAttribute("Awakening", refreshAwaken, true))

	local ICONS = { Sword = "Sword", Greatsword = "Greatsword", Daggers = "Daggers", Staff = "Staff", DualBlades = "DualBlades" }
	local function refreshWeapon()
		weapon:Set(ICONS[Client.Combat.weaponType()] or "Sword")
	end
	trove:Add(State.onAttribute("Weapon", refreshWeapon, true))

	--------------------------------------------------------------------------------
	-- PAGES
	--------------------------------------------------------------------------------
	local top = UI.frame(root, { Name = "Pages", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4), Size = offset(0, UI.finger(44)), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(top, "H", 4, "Right")
	local finger = UI.finger(44)
	for index, entry in { { "Person", "Character" }, { "Skills", "Skills" }, { "Map", "Map" }, { "Journal", "Journal" }, { "Gear", "Settings" } } do
		local button = UI.new("TextButton", top, { Name = entry[2], Text = "", AutoButtonColor = false, LayoutOrder = index, Size = offset(finger, finger), BackgroundTransparency = 1, Selectable = false })
		local plate = UI.new("Frame", button, { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(46, 46), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.35 })
		UI.corner(plate, 0.5)
		UI.icon(plate, entry[1], 24, C.Text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) })
		UI.press(button, function(_, down)
			plate.BackgroundTransparency = if down then 0 else 0.35
		end, function()
			Client.Interface.open(entry[2])
		end)
	end

	return {
		Slots = slots,
		Update = function()
			local energy = State.attribute("Energy") or 0
			for _, slot in slots do
				if slot.Id then
					slot:Cool(Abilities.cooldown(slot.Id))
					slot:Afford(energy >= slot.Cost)
				end
			end
		end,
	}
end
