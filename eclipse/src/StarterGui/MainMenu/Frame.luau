--!nonstrict
--[[
	Frame
	What surrounds every page: a dark veil over the world, the tabs, and what the player
	owns. Shops and the forge are pages of their own and show their name instead of tabs.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

-- Pages without tabs and what stands in their place
local function nameOf(info: any): string?
	local argument = info.Argument
	if info.Page == "Shop" then
		local shop = argument and NpcConfig.Shops[argument.Shop]
		return if shop then shop.Name else "Trade"
	elseif info.Page == "Forge" then
		local npc = argument and NpcConfig.get(argument.Npc)
		return if npc then `{npc.Name} tempers your gear` else "The Forge"
	end
	return nil
end

return function(root: Frame, trove: any, Client: any, info: any)
	local Interface, State = Client.Interface, Client.State
	local compact = UI.Compact
	local bar = if compact then 58 else 84

	-- The character page shows the character, so its middle stays clear
	if info.Page == "Character" then
		UI.veil(root, { Name = "Left", Size = scale(0.5, 1) }, 0, { { 0, 0.12 }, { 0.55, 0.4 }, { 1, 1 } })
		UI.veil(root, { Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = scale(1, 0), Size = scale(0.62, 1) }, 0, { { 0, 1 }, { 0.3, 0.4 }, { 1, 0.08 } })
		UI.veil(root, { Name = "Top", Size = scale(1, 0.2) }, 90, { { 0, 0.2 }, { 1, 1 } })
	else
		local veil = UI.veil(root, {}, 90, { { 0, 0.06 }, { 0.5, 0.16 }, { 1, 0.08 } })
		if info.Sliding then
			veil.BackgroundTransparency = 1
			UI.tween(veil, C.Smooth, { BackgroundTransparency = 0 })
		end
	end

	local top = UI.frame(root, { Name = "Top", Size = UDim2.new(1, 0, 0, bar), ZIndex = 5 })
	UI.divider(top, { AnchorPoint = Vector2.new(0.5, 1), Position = scale(0.5, 1), Size = UDim2.new(1, -40, 0, 1) }, true)
	local edge = if compact then 20 else 56

	local own = nameOf(info)
	if own then
		UI.text(top, own, "Title", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, edge, 0.5, 0), TextSize = if compact then 32 else 44 })
	else
		local tabs = UI.tabs(top, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) }, Interface.Tabs, function(id: string)
			Interface.open(id)
		end, { Height = bar - 10, Pad = if compact then 11 else 20, Gap = if compact then 2 else 6, TextSize = if compact then 18 else 22 })
		tabs:Select(info.Page)
		for id, path in { Character = "AttributePoints", Skills = "SkillPoints" } do
			trove:Add(State.watch(path, function(points: any)
				tabs:Badge(id, points or 0)
			end))
		end
		-- Little room: only the open tab is written out
		if UI.Canvas.X < 1500 then
			for id, tab in tabs.Buttons do
				if tab.Label and id ~= info.Page then
					tab.Label.Visible = false
				end
			end
		end
		if Client.Input.Device ~= "Touch" then
			local pad = Client.Input.Device == "Gamepad"
			for index, glyph in { if pad then "LB" else "Q", if pad then "RB" else "E" } do
				local cap = UI.new("Frame", tabs.Root, { Name = "Turn", Size = offset(30, 26), BackgroundColor3 = C.Ink, LayoutOrder = if index == 1 then -1 else 99 })
				UI.corner(cap, 5)
				UI.stroke(cap, C.Faint, 0.4, 1)
				UI.text(cap, glyph, "Strong", { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), TextSize = 15, TextColor3 = C.Soft })
			end
		end
	end

	-- What the player owns
	local purse = UI.frame(top, { Name = "Purse", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(edge + UI.finger(44) + (if compact then 2 else 20)), 0.5, 0), Size = offset(0, 40), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(purse, "H", if compact then 12 else 20, "Right")
	local function coin(order: number, icon: string, color: Color3, path: string)
		local item = UI.frame(purse, { Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order })
		UI.list(item, "H", 7)
		UI.icon(item, icon, 21, color)
		local label = UI.text(item, "", "Strong", { LayoutOrder = 1 })
		trove:Add(State.watch(path, function(value: any)
			label.Text = UI.count(value or 0)
		end))
	end
	coin(1, "Coin", C.Gold, "Gold")
	coin(2, "Shard", C.Corona, "Inventory.Materials.EclipseShard")

	UI.button(top, { Icon = "Close", Style = "Ghost", Name = "Close", Width = 44, Height = 44, Color = C.Text, Sound = "Hover" }, Interface.close, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -edge + 8, 0.5, 0) })
	return {}
end
