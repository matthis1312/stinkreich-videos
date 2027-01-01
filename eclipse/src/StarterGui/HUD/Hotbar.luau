--!nonstrict
--[[
	Hotbar
	The four abilities, the flask and their keys, bottom right. Touch screens have their own
	buttons (see Touch).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slots = require(script.Parent.Slots)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	if UI.Touch then
		return {}
	end
	local State, Abilities = Client.State, Client.Abilities
	local small, large = if UI.Compact then 54 else 66, if UI.Compact then 70 else 88

	local row = UI.frame(root, { Name = "Row", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -40, 1, -30), Size = offset(small * 4 + large + 88, large + 36) })
	UI.list(row, "H", 14, "Right", "Bottom")

	local function cell(size: number, order: number, action: string): Frame
		local item = UI.frame(row, { Name = action, Size = offset(size, size + 32), LayoutOrder = order })
		local key = UI.key(item, action, 24)
		key.AnchorPoint, key.Position = Vector2.new(0.5, 1), scale(0.5, 1)
		return item
	end

	-- Flask
	local flaskCell = cell(small, 1, "Flask")
	local flask = UI.new("Frame", flaskCell, { Name = "Flask", Size = offset(small, small), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.18 })
	UI.corner(flask, 0.5)
	local flaskEdge = UI.stroke(flask, C.HealthBright, 0.45, 1.5)
	local flaskIcon = UI.icon(flask, "Flask", small * 0.52, C.HealthBright, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.48) })
	local flaskCount = UI.text(flask, "3", "Strong", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 2, 1, 2), TextStrokeTransparency = 0.4, TextStrokeColor3 = C.Ink })
	local function refreshFlasks()
		local left = State.attribute("Flasks") or 0
		flaskCount.Text = tostring(left)
		local color = if left > 0 then C.HealthBright else C.Faint
		flaskIcon:SetColor(color)
		flaskEdge.Color = color
		flaskCount.TextColor3 = if left > 0 then C.Text else C.Faint
	end
	trove:Add(State.onAttribute("Flasks", refreshFlasks))
	refreshFlasks()

	local slots = {}
	for index = 1, 4 do
		local size = if index == 4 then large else small
		local holder = cell(size, index + 1, "Ability" .. index)
		slots[index] = Slots.new(holder, size)
	end
	local function refresh()
		for index, slot in slots do
			slot:Set(Abilities.inSlot(index))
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
