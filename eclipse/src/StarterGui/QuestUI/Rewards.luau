--!nonstrict
--[[
	Rewards
	A row of icons and names for what a quest gives. Used in conversations and the journal.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local KIND_ICONS = { Armor = "Armor" }

local Rewards = {}

-- { { Icon, Color, Text } ... }
function Rewards.list(quest: any): { any }
	local parts = {}
	local rewards = quest.Rewards
	if (rewards.Xp or 0) > 0 then
		table.insert(parts, { "Spark", C.Corona, `{UI.count(rewards.Xp)} XP` })
	end
	if (rewards.Gold or 0) > 0 then
		table.insert(parts, { "Coin", C.Gold, UI.count(rewards.Gold) })
	end
	for id, count in rewards.Materials or {} :: { [string]: number } do
		local item = ItemConfig.get(id)
		if item then
			table.insert(parts, { item.Visual.Icon, item.Visual.Color, `{count} {item.Name}` })
		end
	end
	local function add(id: string)
		local item = ItemConfig.get(id)
		if item then
			local icon = if item.Kind == "Weapon" then item.WeaponType else KIND_ICONS[item.Kind] or item.Visual.Icon
			table.insert(parts, { icon, RarityConfig.get(item.Rarity).Color, item.Name })
		end
	end
	for _, id in rewards.Items or {} :: { string } do
		add(id)
	end
	if rewards.Key then
		add(rewards.Key)
	end
	local title = rewards.Title and AchievementConfig.Titles[rewards.Title]
	if title then
		table.insert(parts, { "Crown", title.Color, `Title: {title.Name}` })
	end
	return parts
end

-- props.Width breaks the row into lines; without it the row is as wide as it needs to be.
function Rewards.show(parent: Instance, quest: any, props: { [string]: any }, options: any): Frame?
	local parts = Rewards.list(quest)
	if #parts == 0 then
		return nil
	end
	local size = options.TextSize or 20
	local holder = UI.frame(parent, { Name = "Rewards", AutomaticSize = Enum.AutomaticSize.XY })
	for key, value in props do
		(holder :: any)[key] = value
	end
	UI.list(holder, "V", 6, options.Align or "Left")
	local line: Frame
	local used = math.huge
	local lines = 0
	for order, part in parts do
		-- Rough width; enough to know when to start another line
		local wide = #part[3] * size * 0.47 + size + 30
		if used + wide > (options.Width or 560) then
			lines += 1
			line = UI.frame(holder, { Name = "Line", LayoutOrder = lines, Size = UDim2.fromOffset(0, size + 10), AutomaticSize = Enum.AutomaticSize.X })
			UI.list(line, "H", 20)
			used = 0
		end
		used += wide
		local item = UI.frame(line, { Size = UDim2.fromOffset(0, size + 8), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order })
		UI.list(item, "H", 7)
		UI.icon(item, part[1], size, part[2])
		UI.text(item, part[3], "Strong", { LayoutOrder = 1, TextSize = size, TextStrokeTransparency = if options.Outline then 0.6 else 1 })
	end
	return holder
end

return Rewards
