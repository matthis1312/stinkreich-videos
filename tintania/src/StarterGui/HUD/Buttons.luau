--!nonstrict
-- The windows, as round stickers in the upper right corner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Configurations.Atelier)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme

local ENTRIES = {
	{ "Atelier", "Shop", "Red" },
	{ "Sketchbook", "Book", "Green" },
	{ "Tasks", "Tasks", "Orange" },
	{ "Map", "Map", "Blue" },
	{ "Settings", "Gear", "Violet" },
}

return function(root: Frame, trove: any, Client: any): any
	local size = UI.finger(if UI.Compact then 50 else 60)
	local holder = UI.frame(root, { Name = "Buttons", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 14), Size = UDim2.fromOffset(#ENTRIES * (size + 10), size + 14) })
	UI.list(holder, "H", 10, "Right", "Top")
	local badges = {}
	for index, entry in ENTRIES do
		local hue = Hues.List[entry[3]]
		local button = UI.new("TextButton", holder, { Name = entry[1], Text = "", AutoButtonColor = false, LayoutOrder = index, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 })
		local face = UI.new("Frame", button, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Paper })
		UI.corner(face, 0.5)
		UI.edge(face, 3.5)
		local icon = UI.icon(face, entry[2], math.floor(size * 0.58), C.Ink, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		local scale = UI.new("UIScale", face)
		face.AnchorPoint = Vector2.new(0.5, 0.5)
		face.Position = UDim2.fromScale(0.5, 0.5)
		if Client.Device.Kind ~= "Touch" then
			local key = UI.key(button, entry[1], 22)
			key.AnchorPoint = Vector2.new(0.5, 0.5)
			key.Position = UDim2.new(0.5, 0, 1, 2)
			key.ZIndex = 4
		end
		UI.press(button, function(hot, down)
			UI.tween(scale, C.Fast, { Scale = if down then 0.9 elseif hot then 1.1 else 1 })
			face.BackgroundColor3 = if hot then hue.Main else C.Paper
			icon:SetColor(if hot then C.White else C.Ink)
		end, function()
			Client.Interface.toggle(entry[1])
		end)
		badges[entry[1]] = UI.badge(button)
	end

	-- How many things in the Atelier could be bought right now
	local function shop()
		local data = Client.State.Data
		if not data then
			return
		end
		local count = 0
		for id, item in Atelier.List do
			if not data.Owned[id] and item.Price <= data.Drops and data.Level >= (item.Level or 1) then
				count += 1
			end
		end
		local larger = Atelier.Pots[data.Pots + 1]
		if larger and larger.Price <= data.Drops then
			count += 1
		end
		badges.Atelier:Set(count)
	end
	trove:Add(Client.State.watch("Drops", shop))
	trove:Add(Client.State.watch("Level", shop))
	trove:Add(Client.State.watch("Owned", shop))
	return {}
end
