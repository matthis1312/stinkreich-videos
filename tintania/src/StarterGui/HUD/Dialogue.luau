--!nonstrict
-- What a villager says, letter by letter.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local SPEED = 46 -- letters a second
local LETTER = 0.53 -- average width of one, as a share of its height

return function(root: Frame, trove: any, Client: any): any
	local wide = math.min(UI.Canvas.X - 60, 780)
	local size = if UI.Compact then 21 else 24
	-- As high as the words need, but never so low that it jumps about between two sentences
	local function height(count: number): number
		local lines = math.ceil(count * LETTER * size / (wide - 56) + 0.1)
		return 50 + math.max(lines, 2) * size * 1.25 + 40
	end
	local high = height(0)
	local button = UI.new("TextButton", root, { Name = "Dialogue", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if UI.Compact then -14 else -34), Size = UDim2.fromOffset(wide, high), Visible = false })
	local paper = UI.sheet(button, { Size = UDim2.fromScale(1, 1) })
	local tape: any = nil
	local job = UI.text(paper, "", "Small", { Name = "Job", Position = UDim2.fromOffset(28, 26) })
	local text = UI.text(paper, "", "Strong", { Name = "Text", Position = UDim2.fromOffset(28, 50), Size = UDim2.new(1, -56, 0, 0), Wrap = true, TextSize = size })
	local row = UI.frame(paper, { Name = "Row", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, 20), Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(row, "H", 12, "Right")
	local current = nil
	local letters, total = 0, 0
	local window = nil
	local nextButton = UI.button(row, { Name = "Next", Text = Words.get("Next"), Style = "Go", Action = "Talk", Height = 48 }, function()
		if letters < total then
			letters = total
		else
			Client.Talk.next()
		end
	end, { LayoutOrder = 2 })
	UI.press(button, function() end, function()
		if letters < total then
			letters = total
		else
			Client.Talk.next()
		end
	end)

	local function show(entry: any)
		if window then
			window.Root:Destroy()
			window = nil
		end
		if not entry then
			current = nil
			button.Visible = false
			return
		end
		local words = Words.pick(entry.Text)
		if not current or current.Villager ~= entry.Villager then
			if tape then
				tape:Destroy()
			end
			tape = UI.tape(button, Words.pick(entry.Name), entry.Object.Hue, { Position = UDim2.fromOffset(22, -24) }, if UI.Compact then 26 else 32)
			job.Text = Words.pick(entry.Job)
			button.Visible = true
			UI.popIn(button, 0.8)
		end
		current = entry
		text.Text = words
		letters, total = 0, utf8.len(words) or #words
		button.Size = UDim2.fromOffset(wide, height(total))
		text.MaxVisibleGraphemes = 0
		if entry.Window then
			local name = entry.Window
			window = UI.button(row, { Name = "Open", Text = Words.get(if name == "Atelier" then "Shop" else "Book"), Icon = if name == "Atelier" then "Shop" else "Book", Style = entry.Object.Hue, Action = name, Height = 48 }, function()
				Client.Interface.open(name)
			end, { LayoutOrder = 1 })
		end
		nextButton:SetText(Words.get(if entry.Last then "Close" else "Next"))
	end
	trove:Connect(Client.Talk.Changed, show)
	show(Client.Talk.Current)

	return {
		Update = function(dt: number)
			if current and letters < total then
				local before = math.floor(letters)
				letters = math.min(total, letters + SPEED * dt)
				text.MaxVisibleGraphemes = math.floor(letters)
				if math.floor(letters) // 3 ~= before // 3 then
					-- Everybody has a voice of their own
					Client.Sounds.play("Talk", nil, { Pitch = 0.8 + Hues.List[current.Object.Hue].Note * 0.08 })
				end
			elseif current then
				text.MaxVisibleGraphemes = -1
			end
		end,
	}
end
