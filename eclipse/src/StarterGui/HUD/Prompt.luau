--!nonstrict
--[[
	Prompt
	What E does right now: the key, the action and the name of the thing, floating beside
	it. On touch screens the whole prompt is a button.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	local item = UI.new("TextButton", root, {
		Name = "Prompt",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = offset(0, if UI.Touch then 62 else 52),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.25,
		Visible = false,
		Selectable = false,
	})
	UI.corner(item, 0.5)
	UI.stroke(item, C.Line, 0.55, 1)
	local inner = UI.frame(item, { Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	UI.pad(inner, 8, 0, 22, 0)
	UI.list(inner, "H", 12)
	local size = if UI.Touch then 46 else 38
	local cap = UI.new("Frame", inner, { Name = "Cap", Size = offset(size, size), BackgroundColor3 = C.Raised })
	UI.corner(cap, 0.5)
	local ring = UI.ring(cap, size, 3, C.Corona, C.Line)
	local label = UI.text(cap, "E", "Bold", { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center })
	label.FontFace = C.Fonts.Bold
	local hand = UI.icon(cap, "Target", 24, C.Corona, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Visible = false })
	local words = UI.frame(inner, { Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1 })
	UI.list(words, "V", -3, "Left", "Center")
	local action = UI.text(words, "", "Strong", { TextSize = 21 })
	local object = UI.text(words, "", "Small", { LayoutOrder = 1, TextColor3 = C.Soft })

	local current: ProximityPrompt? = nil
	local links: any = nil
	local held: number? = nil

	local function show(prompt: ProximityPrompt?)
		if links then
			trove:Remove(links)
			links = nil
		end
		current = prompt
		held = nil
		ring:Set(0)
		item.Visible = prompt ~= nil
		if not prompt then
			return
		end
		action.Text = prompt.ActionText
		object.Text = prompt.ObjectText
		object.Visible = prompt.ObjectText ~= ""
		label.Text = UI.Glyph("Interact")
		label.Visible = label.Text ~= ""
		hand.Frame.Visible = not label.Visible
		links = trove:Extend()
		links:Connect(prompt.PromptButtonHoldBegan, function()
			held = os.clock()
		end)
		links:Connect(prompt.PromptButtonHoldEnded, function()
			held = nil
			ring:Set(0)
		end)
		links:Connect(prompt.Triggered, function()
			held = nil
			ring:Set(0)
			UI.Sound("Click")
		end)
	end

	trove:Add(Client.Interaction.Shown:Connect(show))
	trove:Add(Client.Interaction.Hidden:Connect(function()
		show(Client.Interaction.Current)
	end))
	item.InputBegan:Connect(function(input: InputObject)
		if current and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			current:InputHoldBegin()
		end
	end)
	item.InputEnded:Connect(function(input: InputObject)
		if current and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			current:InputHoldEnd()
		end
	end)
	show(Client.Interaction.Current)

	return {
		Update = function()
			local prompt = current
			if not prompt then
				return
			end
			if held and prompt.HoldDuration > 0 then
				ring:Set((os.clock() - held) / prompt.HoldDuration)
			end
			local camera = workspace.CurrentCamera
			local parent = prompt.Parent
			local spot = if parent and parent:IsA("Attachment") then parent.WorldPosition elseif parent and parent:IsA("BasePart") then parent.Position else nil
			if not camera or not spot then
				return
			end
			local point, visible = camera:WorldToViewportPoint(spot + Vector3.new(0, 1, 0))
			local canvas = UI.sizeOf(root)
			local at = UI.toCanvas(root, point)
			local x, y = at.X + 46, at.Y
			if not visible or point.Z <= 0 then
				x, y = canvas.X * 0.5 + 60, canvas.Y * 0.62
			end
			-- Never under the edge of the screen or the bars at the bottom
			item.Position = offset(math.clamp(x, 40, canvas.X - 420), math.clamp(y, 110, canvas.Y - 170))
		end,
	}
end
