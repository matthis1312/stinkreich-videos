--!nonstrict
--[[
	Small news at the side of the screen. They come in one after the other and leave alone.
	While a window is open they wait: behind it nobody could read them.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Atelier = require(ReplicatedStorage.Configurations.Atelier)
local Errands = require(ReplicatedStorage.Configurations.Errands)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Stamps = require(ReplicatedStorage.Configurations.Stamps)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local MOST, SECONDS = 3, 4.2

local function find(list: { any }, id: string): any
	for _, entry in list do
		if entry.Id == id then
			return entry
		end
	end
	return nil
end

return function(root: Frame, trove: any, Client: any): any
	local wide = if UI.Compact then 290 else 350
	local holder = UI.frame(root, { Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, if UI.Compact then 84 else 104), Size = UDim2.fromOffset(wide, 400) })
	UI.list(holder, "V", 10, "Right")
	local shown: { any } = {}
	local queue: { any } = {}
	local count = 0

	local function put(entry: any)
		count += 1
		local slot = UI.frame(holder, { Name = entry.Kind, LayoutOrder = count, Size = UDim2.fromOffset(wide, 0), AutomaticSize = Enum.AutomaticSize.Y })
		local paper = UI.new("Frame", slot, { Name = "Paper", Position = UDim2.fromOffset(wide + 60, 0), Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Paper })
		UI.corner(paper, 14)
		UI.edge(paper)
		UI.pad(paper, 62, 10, 14, 10)
		UI.new("UISizeConstraint", paper, { MinSize = Vector2.new(wide, 56) })
		local round = UI.new("Frame", paper, { Name = "Round", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -50, 0.5, 0), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Hues.List[entry.Hue or "Yellow"].Main })
		UI.corner(round, 0.5)
		UI.edge(round, 2.5)
		UI.icon(round, entry.Icon, 26, C.White, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Thickness = 3 })
		UI.text(paper, entry.Text, "Strong", { Name = "Text", Position = UDim2.fromScale(0, 0.5), AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromScale(1, 0), Wrap = true, TextSize = 19 })
		UI.tween(paper, C.Pop, { Position = UDim2.new() })
		UI.Sound(entry.Sound or "Toast")
		table.insert(shown, { Slot = slot, Paper = paper, Rest = SECONDS })
	end

	local function add(kind: string, icon: string, hue: string, text: string, sound: string?)
		table.insert(queue, { Kind = kind, Icon = icon, Hue = hue, Text = text, Sound = sound })
	end

	trove:Add(Net.on("Notice", function(kind: string, details: any)
		if kind == "Stamp" then
			local stamp = Stamps.List[details.Id]
			if stamp then
				add(kind, stamp.Icon, "Violet", Words.get("StampTitle", Words.pick(stamp.Name)), "Stamped")
			end
		elseif kind == "Step" then
			local step = find(Errands.Story, details.Id)
			if step then
				add(kind, "Check", "Green", Words.get("StepTitle", Words.pick(step.Text)))
			end
		elseif kind == "Daily" then
			local errand = find(Errands.Daily, details.Id)
			if errand then
				add(kind, "Check", "Orange", Words.get("StepTitle", string.format(Words.pick(errand.Text), details.Goal or errand.Goal)))
			end
		elseif kind == "AllDaily" then
			add(kind, "Crown", "Orange", Words.get("DailyDone"), "Level")
		elseif (kind == "Bought" or kind == "Pots") and Client.Interface.Window == "Atelier" then
			UI.Sound("Buy") -- the shop itself shows what has changed
		elseif kind == "Bought" then
			local item = Atelier.List[details.Id]
			if item then
				add(kind, if item.Kind == "Trail" then "Step" else item.Kind, "Yellow", Words.get("Bought", Words.pick(item.Name)), "Buy")
			end
		elseif kind == "Pots" then
			add(kind, "Pot", "Yellow", Words.get("PotsBigger", details.Size), "Buy")
		elseif kind == "Washed" then
			add(kind, "Drop", "Blue", Words.get("Washed"), "Washed")
		elseif kind == "Inked" then
			add(kind, "Blot", "Violet", Words.get("Inked"), "Inked")
		elseif kind == "Friend" then
			add(kind, "Friends", "Green", Words.get("FriendBonus"))
		end
	end))
	trove:Add(Net.on("Event", function(kind: string, details: any)
		if kind == "Page" and details.District ~= game:GetService("Players").LocalPlayer:GetAttribute("District") then
			local district = require(ReplicatedStorage.Configurations.Districts).List[details.District]
			add(kind, "Page", district.Band, Words.get("NextPage", Words.pick(district.Name)))
		end
	end))

	return {
		Update = function(dt: number)
			if #queue > 0 and #shown < MOST and not Client.Interface.Window then
				put(table.remove(queue, 1))
			end
			for index = #shown, 1, -1 do
				local entry = shown[index]
				entry.Rest -= dt * (if #queue > 2 then 2 else 1)
				if entry.Rest <= 0 and not entry.Leaving then
					entry.Leaving = true
					UI.tween(entry.Paper, C.Smooth, { Position = UDim2.fromOffset(wide + 60, 0) })
				elseif entry.Rest < -0.32 then
					entry.Slot:Destroy()
					table.remove(shown, index)
				end
			end
		end,
	}
end
