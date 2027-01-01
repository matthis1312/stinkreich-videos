--!nonstrict
--[[
	Cards
	The big words: a new region, the name of a boss, victory, an awakened form, and the
	captions of cinematics.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	local current: any = nil

	local function remove()
		if current then
			current.Root:Destroy()
			current = nil
		end
	end

	-- Every kind is laid out a little differently, but built from the same parts
	local function build(card: any): any
		local compact = UI.Compact
		local color = card.Color or C.Corona
		local kind = card.Kind
		local low = kind == "Boss"
		local holder = UI.frame(root, {
			Name = "Card",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = if low then scale(0.5, if compact then 0.76 else 0.78) elseif kind == "Region" then scale(0.5, 0.36) else scale(0.5, if kind == "Form" then 0.8 else 0.42),
			Size = offset(1100, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		UI.mist(holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, 260, 1, 190) }, 0.66)
		local column = UI.frame(holder, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.list(column, "V", if compact then 2 else 6, "Center")

		local big = if kind == "Ending" then 120 elseif kind == "Region" or kind == "Victory" then 82 else 74
		big = if compact then math.floor(big * 0.7) else big
		if kind == "Boss" and card.Subtitle then
			UI.text(column, card.Subtitle, "Story", { LayoutOrder = 1, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35), TextSize = if compact then 22 else 28 })
		elseif kind == "Victory" then
			UI.icon(column, "Eclipse", if compact then 34 else 46, color, { LayoutOrder = 1 })
		end
		-- The title itself: one label per letter would be costly; the spacing opens instead
		local title = UI.text(column, card.Title, "Display", { LayoutOrder = 2, Size = offset(1100, big), TextXAlignment = Enum.TextXAlignment.Center, TextSize = big, TextStrokeTransparency = 0.85 })
		local line = UI.frame(column, { LayoutOrder = 3, Size = offset(if compact then 420 else 620, 14) })
		UI.divider(line, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), BackgroundColor3 = color }, true)
		if kind ~= "Boss" and card.Subtitle then
			UI.text(column, card.Subtitle, "Story", { LayoutOrder = 4, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Soft, TextSize = if compact then 22 else 30 })
		end
		if card.Quote then
			UI.text(column, card.Quote, "Quote", { LayoutOrder = 5, TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 20 else 25 })
		end
		local view = { Root = holder, Title = title, Line = line, Big = big, Age = 0, Seconds = card.Seconds or 4, Fade = UI.fader(holder) }
		view.Fade(0)
		return view
	end

	trove:Add(Client.Cinematics.Card:Connect(function(card: any)
		if card then
			remove()
			current = build(card)
		elseif current then
			current.Seconds = math.min(current.Seconds, current.Age + 0.1)
		end
	end))

	-- Captions: a single line of story at the bottom
	local caption = UI.text(root, "", "Story", { Name = "Caption", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6, TextTransparency = 1 })
	local captionAge, captionSeconds = 0, 0
	trove:Add(Client.Cinematics.Caption:Connect(function(text: string?, seconds: number?)
		if text then
			caption.Text = text
			caption.TextSize = if UI.Compact then 27 else 36
			captionAge, captionSeconds = 0, seconds or 3
		else
			captionSeconds = math.min(captionSeconds, captionAge + 0.1)
		end
	end))

	-- How to skip, shown quietly once a scene has run for a moment
	local skip = UI.frame(root, { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -40, 1, -30), Size = offset(0, UI.finger(34)), AutomaticSize = Enum.AutomaticSize.X, Visible = false })
	UI.list(skip, "H", 10)
	UI.key(skip, "Skip")
	local skipText = UI.new("TextButton", skip, { Name = "Button", Text = "Skip", LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, FontFace = C.Fonts.Strong, TextSize = 20, TextColor3 = C.Soft })
	UI.pad(skipText, if UI.finger(34) > 34 then 18 else 6, 0)
	skipText.Activated:Connect(function()
		Client.Cinematics.skip()
	end)
	local playing = 0

	return {
		Current = function(): any
			return current
		end,
		Caption = caption,
		Update = function(dt: number)
			if current then
				current.Age += dt
				local age, long = current.Age, current.Seconds
				if age >= long then
					remove()
				else
					local enter = 1 - (1 - math.min(age / 0.9, 1)) ^ 3
					local leave = math.clamp((long - age) / 0.7, 0, 1)
					current.Fade(math.min(enter, leave))
					-- Letters breathe in while the line opens
					current.Title.TextSize = math.floor(current.Big * (0.94 + 0.06 * enter) + 0.5)
					local line = current.Line:FindFirstChild("Divider") :: Frame?
					if line then
						line.Size = UDim2.new(enter, 0, 0, 1)
					end
				end
			end
			if captionSeconds > 0 then
				captionAge += dt
				local seen = math.min(captionAge / 0.6, 1, math.max(captionSeconds - captionAge, 0) / 0.6)
				caption.TextTransparency = 1 - seen
				caption.TextStrokeTransparency = 1 - seen * 0.4
				if captionAge >= captionSeconds then
					captionSeconds = 0
					caption.TextTransparency, caption.TextStrokeTransparency = 1, 1
				end
			end
			playing = if Client.Cinematics.Playing and Client.Cinematics.Skippable then playing + dt else 0
			skip.Visible = playing > 1.2
		end,
	}
end
