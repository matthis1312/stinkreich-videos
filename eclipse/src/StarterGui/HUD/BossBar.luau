--!nonstrict
--[[
	BossBar
	Name, health and phases of the boss being fought. The notches show where the next phase
	waits; while the boss is staggered the bar glows gold.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	local wide = if UI.Compact then 480 else 820
	local box = UI.frame(root, { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 8 else 22), Size = offset(wide, 90), Visible = false })
	UI.mist(box, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, 300, 1, 70) }, 0.62)
	local name = UI.text(box, "", "Heading", { AnchorPoint = Vector2.new(0.5, 0), Position = scale(0.5, 0), TextSize = if UI.Compact then 27 else 36, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.7 })
	local bar = UI.bar(box, { Position = offset(0, if UI.Compact then 32 else 44), Size = UDim2.new(1, 0, 0, if UI.Compact then 10 else 13) }, { Color = C.Health, Bright = C.HealthBright })
	local notches = UI.frame(bar.Root, { Name = "Notches", Size = scale(1, 1), ZIndex = 4 })
	local caps = {}
	for index = 0, 1 do
		caps[index] = UI.diamond(box, 11, C.Text, { Position = UDim2.new(index, 0, 0, if UI.Compact then 37 else 50), ZIndex = 5 })
	end
	local caption = UI.text(box, "", "Quote", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 45 else 62), TextSize = if UI.Compact then 18 else 22, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.7 })

	local boss: any = nil
	local links: any = nil
	local staggered = 0

	local function health(instant: boolean?)
		local now, most = boss.Root:GetAttribute("Health") or 0, math.max(boss.Root:GetAttribute("MaxHealth") or 1, 1)
		bar:Set(now / most, instant)
	end

	local function phase()
		local config = boss.Config
		local index = boss.Root:GetAttribute("Phase") or 1
		local entry = config.Phases[index]
		caption.Text = if entry and index > 1 then entry.Name else config.Title
		UI.clear(notches)
		for number, step in config.Phases do
			if number > index and step.Threshold and step.Threshold < 1 then
				UI.new("Frame", notches, { AnchorPoint = Vector2.new(0.5, 0), Position = scale(step.Threshold, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.Ink })
			end
		end
	end

	local function show(nextBoss: any)
		if links then
			trove:Remove(links)
			links = nil
		end
		boss = nextBoss
		if not boss or not boss.Root or not boss.Root.Parent then
			boss = nil
			box.Visible = false
			return
		end
		box.Visible = true
		name.Text = boss.Config.Name
		local color = boss.Config.Color
		bar:SetColor(color:Lerp(C.Ink, 0.35), color:Lerp(Color3.new(1, 1, 1), 0.25))
		for _, cap in caps do
			cap.BackgroundColor3 = color
		end
		links = trove:Extend()
		links:Connect(boss.Root:GetAttributeChangedSignal("Health"), health)
		links:Connect(boss.Root:GetAttributeChangedSignal("Phase"), phase)
		health(true)
		phase()
	end

	trove:Add(Client.Bosses.Changed:Connect(show))
	trove:Add(Client.Bosses.Staggered:Connect(function(which: any, seconds: number)
		if which == boss then
			staggered = os.clock() + seconds
			bar:SetColor(C.Gold, Color3.fromRGB(255, 244, 214))
		end
	end))
	-- The empty bar makes way for the victory
	trove:Add(Client.Bosses.Defeated:Connect(function(which: any)
		task.delay(1.4, function()
			if boss == which then
				show(nil)
			end
		end)
	end))
	show(Client.Bosses.Current)

	return {
		Update = function(dt: number)
			if not boss then
				return
			end
			bar:Step(dt)
			if staggered > 0 and os.clock() > staggered then
				staggered = 0
				local color = boss.Config.Color
				bar:SetColor(color:Lerp(C.Ink, 0.35), color:Lerp(Color3.new(1, 1, 1), 0.25))
			end
		end,
	}
end
