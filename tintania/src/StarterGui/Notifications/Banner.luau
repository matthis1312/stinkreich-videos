--!nonstrict
--[[
	The large moments: a place in bloom, a new level, a Tintling that slipped out, a new
	place. Letters fall in one after the other and turn from pencil to colour. Only one at a
	time, and none of them stops anybody from playing on.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Districts = require(ReplicatedStorage.Configurations.Districts)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Tintlings = require(ReplicatedStorage.Configurations.Tintlings)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local own = Players.LocalPlayer
local GREY = Color3.fromRGB(214, 210, 204)

return function(root: Frame, trove: any, Client: any): any
	-- On a phone the task stands right below it
	local high = if UI.Compact then 0.28 else 0.3
	local holder = UI.frame(root, { Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, high), Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false })
	UI.list(holder, "V", 6, "Center")
	local queue: { any } = {}
	local current: any = nil
	local clock = 0

	-- hues: the letters take them in turn
	local function add(entry: any)
		entry.Seconds = entry.Seconds or 3.2
		if entry.First then
			table.insert(queue, 1, entry)
		else
			table.insert(queue, entry)
		end
	end

	local function begin(entry: any)
		current = entry
		clock = 0
		UI.clear(holder)
		if entry.Small then
			local tape = UI.tape(holder, entry.Small, entry.Hue, { LayoutOrder = 0 }, 24)
			UI.popIn(tape, 0.5)
		end
		local letters = {}
		local count = utf8.len(entry.Text) or #entry.Text
		local size = math.min(if UI.Compact then 54 else 76, (UI.Canvas.X - (if UI.Compact then 130 else 60)) / math.max(count, 1) * 1.75)
		local row = UI.frame(holder, { Name = "Row", LayoutOrder = 1, Size = UDim2.fromOffset(0, size * 1.2), AutomaticSize = Enum.AutomaticSize.X })
		UI.list(row, "H", 0, "Center")
		local index = 0
		for _, code in utf8.codes(entry.Text) do
			index += 1
			local letter = utf8.char(code)
			local box = UI.frame(row, { LayoutOrder = index, Size = if letter == " " then UDim2.fromOffset(size * 0.3, size) else UDim2.fromOffset(0, size), AutomaticSize = if letter == " " then Enum.AutomaticSize.None else Enum.AutomaticSize.X })
			if letter ~= " " then
				local label = UI.label(box, letter, size, { TextColor3 = GREY, TextTransparency = 0 })
				label.Visible = false
				table.insert(letters, { Label = label, Goal = Hues.List[entry.Hues[(index - 1) % #entry.Hues + 1]].Main })
			end
		end
		if entry.Under then
			local under = UI.label(holder, entry.Under, if UI.Compact then 22 else 27, { LayoutOrder = 2 })
			under.Visible = false
			entry.UnderLabel = under
		end
		entry.Letters = letters
		holder.Visible = true
		if entry.Sound then
			UI.Sound(entry.Sound)
		end
	end

	local function colours(name: string): { string }
		return { Districts.List[name].Band }
	end

	trove:Add(Net.on("Notice", function(kind: string, details: any)
		if kind == "Level" then
			add({ Text = Words.get("LevelUp", details.Level), Under = Words.get("LevelText"), Hue = "Violet", Hues = { "Yellow", "Orange" }, Sound = "Level", Seconds = 2.6 })
		elseif kind == "Tintling" then
			local tintling = Tintlings.List[details.Id]
			if tintling then
				add({ Text = Words.get("TintlingTitle", Words.pick(tintling.Name)), Under = Words.get("TintlingText"), Hue = "Green", Hues = Hues.Order, Sound = "Tintling", Seconds = 3.8 })
			end
		elseif kind == "Sketch" then
			add({ Text = Words.get("SketchTitle", details.Count, details.Of), Under = Words.get("SketchText"), Hue = "Blue", Hues = { "Yellow", "Green", "Blue" }, Sound = "Sketch" })
		end
	end))
	trove:Add(Net.on("Event", function(kind: string, details: any)
		if kind == "Bloom" then
			if details.Helped > 0 or own:GetAttribute("District") == details.District then
				add({ First = true, Text = Words.get("BloomTitle", Words.pick(Districts.List[details.District].Name)), Under = if details.Helped > 0 then Words.get("BloomText", details.Helped) else Words.get("BloomGuest"), Hue = "Green", Hues = Hues.Order, Sound = "Bloom", Seconds = 4.5 })
			end
		elseif kind == "Page" and own:GetAttribute("District") == details.District then
			local name = Words.pick(Districts.List[details.District].Name)
			add({ Small = Words.get("NewPage", details.Page), Text = Words.get("PageTitle"), Under = Words.get("PageText", name), Hue = Districts.List[details.District].Band, Hues = colours(details.District), Sound = "PageTurn" })
		elseif kind == "Rainbow" then
			add({ Text = Words.get("RainbowTitle"), Under = Words.get("RainbowText"), Hue = "Violet", Hues = Hues.Order, Sound = "Rainbow", Seconds = 5 })
		elseif kind == "GreatWarning" then
			add({ First = true, Text = Words.get("GreatWarning"), Hue = "Violet", Hues = { "Violet" }, Sound = "Warning" })
		elseif kind == "GreatWon" then
			add({ First = true, Text = Words.get("GreatWon"), Hue = "Yellow", Hues = Hues.Order, Sound = "Rainbow", Seconds = 4.5 })
		elseif kind == "GreatLost" then
			add({ Text = Words.get("GreatLost"), Hue = "Violet", Hues = { "Blue", "Violet" }, Sound = "Warning" })
		end
	end))
	trove:Connect(Client.GreatBlot.Changed, function(mode: string)
		if mode == "Fight" and own:GetAttribute("District") == "Village" then
			add({ First = true, Text = Words.get("GreatName"), Under = Words.get("GreatHow"), Hue = "Violet", Hues = { "Violet", "Blue" }, Seconds = 3 })
		end
	end)

	local greeted = {}
	local function arrive(id: string)
		if Client.Interface.Title or (greeted[id] and os.clock() - greeted[id] < 120) then
			return
		end
		greeted[id] = os.clock()
		local district = Districts.List[id]
		-- What was waiting behind it is old by now
		for index = #queue, 1, -1 do
			if queue[index].Arrival then
				table.remove(queue, index)
			end
		end
		add({ Arrival = true, Text = Words.pick(district.Name), Under = Words.pick(district.Text), Hue = district.Band, Hues = { district.Band }, Seconds = 3.4 })
	end
	trove:Connect(own:GetAttributeChangedSignal("District"), function()
		arrive(own:GetAttribute("District"))
	end)

	return {
		Arrive = arrive,
		Busy = function(): boolean
			return current ~= nil
		end,
		Update = function(dt: number)
			if not current then
				if #queue > 0 and not Client.Talk.Current then
					begin(table.remove(queue, 1))
				end
				return
			end
			clock += dt
			local letters = current.Letters
			local leaving = clock - current.Seconds
			for index, entry in letters do
				local t = (clock - index * 0.035) / 0.4
				local label = entry.Label
				if t > 0 and not label.Visible then
					label.Visible = true
				end
				local fall = math.clamp(t, 0, 1)
				local back = 1 - (1 - fall) ^ 3
				label.Position = UDim2.fromOffset(0, (1 - back) * -46 + math.sin(math.clamp(t * 1.6 - 1, 0, 1) * math.pi) * -5)
				label.Rotation = (1 - back) * (if index % 2 == 0 then 14 else -14)
				label.TextColor3 = GREY:Lerp(entry.Goal, math.clamp((clock - 0.45 - index * 0.035) * 4, 0, 1))
			end
			if current.UnderLabel and clock > 0.6 and not current.UnderLabel.Visible then
				current.UnderLabel.Visible = true
				UI.popIn(current.UnderLabel, 0.8)
			end
			if leaving > 0 then
				local share = math.min(1, leaving / 0.3)
				holder.Position = UDim2.new(0.5, 0, high, -share * share * 300)
				if share >= 1 then
					holder.Visible = false
					holder.Position = UDim2.fromScale(0.5, high)
					UI.clear(holder)
					current = nil
				end
			end
		end,
	}
end
