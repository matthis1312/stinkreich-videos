--!nonstrict
--[[
	Conversation
	What somebody says, line by line, and what can be answered. Lines write themselves;
	pressing on finishes the line first and then moves to the next. Answers can be picked
	with the mouse, a finger, number keys or the gamepad.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local Rewards = require(script.Parent.Rewards)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local K = Enum.KeyCode

local SPEED = 52 -- letters per second

local ICONS = { Accept = "Check", TurnIn = "Check", Offer = "Quest", Active = "Quest", Talk = "Quest", Shop = "Coin", Forge = "Anvil", Topic = "Info", Leave = "Close", Back = "Left", Continue = "Right" }
local COLORS = { Accept = C.Gold, TurnIn = C.Gold, Offer = C.Gold, Talk = C.Gold, Shop = C.Good, Forge = C.Good }

return function(root: Frame, trove: any, Client: any)
	local Dialogue = Client.Dialogue
	local compact = UI.Compact
	local low = UI.frame(root, { Name = "Low", AnchorPoint = Vector2.new(0, 1), Position = scale(0, 1), Size = UDim2.new(1, 0, 0, if compact then 190 else 330) })
	UI.veil(low, { Position = UDim2.new(0, 0, 0, -110), Size = UDim2.new(1, 0, 1, 110) }, 90, { { 0, 1 }, { 0.4, 0.3 }, { 1, 0.04 } })

	local wide = math.min(UI.Canvas.X - 120, 1080)
	local column = UI.frame(low, { Name = "Words", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 4 else 24), Size = UDim2.new(0, wide, 1, 0) })
	local name = UI.text(column, "", "Heading", { TextSize = if compact then 29 else 40 })
	local title = UI.text(column, "", "Small", { AnchorPoint = Vector2.new(0, 0.5), TextColor3 = C.Corona })
	UI.divider(column, { Position = offset(0, if compact then 34 else 52) })
	local line = UI.text(column, "", "Story", { Name = "Line", Position = offset(0, if compact then 42 else 68), Size = offset(wide, if compact then 90 else 130), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = if compact then 25 else 33 })
	local more = UI.diamond(column, 11, C.Corona, { Name = "More", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 1, if compact then -28 else -60), Visible = false })
	local hint = UI.frame(column, { Name = "Hint", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, if compact then -14 else -44), Size = offset(0, 30), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(hint, "H", 8, "Right")
	UI.key(hint, "Jump", 24)
	UI.text(hint, "Continue", "Tiny", { LayoutOrder = 1 })

	local answers = UI.frame(root, { Name = "Answers", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if compact then -40 else -150, 1, if compact then -198 else -350), Size = offset(if compact then 460 else 560, 0), AutomaticSize = Enum.AutomaticSize.Y })
	UI.list(answers, "V", if compact then 6 else 9, "Right", "Bottom")

	local current: any = nil
	local index, shown, total = 1, 0, 0
	local buttons: { any } = {}
	local choosing = false

	local function visibleLength(text: string): number
		return utf8.len(text) or #text
	end

	local function write(number: number)
		index = number
		line.Text = UI.escape(current.Lines[number] or "")
		total = visibleLength(current.Lines[number] or "")
		shown = 0
		line.MaxVisibleGraphemes = 0
		more.Visible = false
		UI.Sound("Voice")
	end

	local function offer()
		choosing = true
		UI.clear(answers)
		table.clear(buttons)
		hint.Visible = false
		local kind = current.Choices[1] and current.Choices[1].Kind
		if current.Quest and (kind == "Accept" or kind == "TurnIn") then
			local quest = QuestConfig.get(current.Quest)
			if quest then
				Rewards.show(answers, quest, { LayoutOrder = -1 }, { TextSize = if compact then 18 else 20, Width = if compact then 430 else 530, Align = "Right", Outline = true })
			end
		end
		for order, choice in current.Choices do
			local color = COLORS[choice.Kind] or C.Soft
			local item = UI.new("TextButton", answers, { Name = "Answer" .. order, Text = "", AutoButtonColor = false, LayoutOrder = order, Size = offset(if compact then 440 else 540, UI.finger(if compact then 46 else 54)), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.2 })
			UI.corner(item)
			local edge = UI.stroke(item, color, 0.7)
			local inner = UI.frame(item, { Size = scale(1, 1) })
			UI.pad(inner, 16, 0)
			UI.list(inner, "H", 12)
			if Client.Input.Device == "Keyboard" then
				UI.text(inner, tostring(order), "Strong", { TextColor3 = C.Faint, TextSize = 18 })
			end
			UI.icon(inner, ICONS[choice.Kind] or "Right", 20, color, { LayoutOrder = 1 })
			UI.text(inner, UI.escape(choice.Text), "Strong", { LayoutOrder = 2, TextSize = if compact then 20 else 23, TextColor3 = if COLORS[choice.Kind] then C.Text else C.Soft })
			UI.press(item, function(hot, down)
				UI.tween(item, C.Fast, { BackgroundTransparency = if down then 0 elseif hot then 0.05 else 0.2, BackgroundColor3 = if hot then C.Raised else C.Ink })
				edge.Transparency = if hot then 0.1 else 0.7
			end, function()
				UI.Sound("Click")
				Dialogue.choose(order)
			end)
			table.insert(buttons, item)
		end
		Client.Interface.select(buttons[1])
	end

	local function advance()
		if not current or choosing then
			return
		end
		if shown < total then
			shown = total
			line.MaxVisibleGraphemes = -1
		elseif index < #current.Lines then
			UI.Sound("Page")
			write(index + 1)
		end
	end

	local function show(nextPart: any)
		current = nextPart
		choosing = false
		UI.clear(answers)
		table.clear(buttons)
		hint.Visible = not UI.Touch
		local npc = Dialogue.config(nextPart.Npc)
		name.Text = npc.Name
		title.Text = npc.Title
		write(1)
	end

	-- A press anywhere that is not an answer moves the text along
	local sheet = UI.new("TextButton", root, { Name = "Anywhere", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = scale(1, 1), ZIndex = 0, Selectable = false })
	sheet.Activated:Connect(advance)
	trove:Connect(UserInputService.InputBegan, function(input: InputObject)
		local key = input.KeyCode
		if key == K.Space or key == K.E or key == K.Return or (key == K.ButtonA and not choosing) or key == K.ButtonX then
			if choosing and (key == K.Return or key == K.E) and #buttons == 1 then
				Dialogue.choose(1)
			else
				advance()
			end
		elseif key == K.ButtonB or key == K.Backspace then
			Dialogue.leave()
		elseif choosing and key.Value >= K.One.Value and key.Value <= K.Eight.Value then
			Dialogue.choose(key.Value - K.One.Value + 1)
		end
	end)

	local clock = 0
	return {
		Show = show,
		Advance = advance,
		Choosing = function(): boolean
			return choosing
		end,
		Buttons = buttons,
		Rebuild = function()
			-- The view keeps its size until the talk is over
		end,
		Update = function(dt: number)
			clock += dt
			title.Position = offset(name.TextBounds.X / UI.Scale + 16, if compact then 20 else 27)
			if not current then
				return
			end
			Dialogue.Speaking = shown < total
			if shown < total then
				shown = math.min(shown + dt * SPEED, total)
				line.MaxVisibleGraphemes = if shown >= total then -1 else math.floor(shown)
			elseif not choosing then
				if index >= #current.Lines then
					offer()
				end
			end
			more.Visible = not choosing and shown >= total and index < #current.Lines
			more.Rotation = 45 + math.sin(clock * 3) * 18
		end,
	}
end
