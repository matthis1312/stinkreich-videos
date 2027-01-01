--!nonstrict
--[[
	Loading
	The first thing a player sees: a black sun whose corona fills while the world is being
	built. Stands on its own because nothing else of the game has arrived yet. It leaves as
	soon as the interface reports that the title screen is up.
]]

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB

local INK, TEXT, FAINT, CORONA = rgb(8, 6, 14), rgb(240, 236, 250), rgb(150, 140, 180), rgb(206, 172, 255)
local TIPS = {
	"Dodge at the last moment and time itself hesitates.",
	"A staggered enemy takes far more damage. Heavy attacks break them faster.",
	"Waystones refill your flasks. Rest before a gate that hums.",
	"Echo Fragments remember what people forgot. Thirty of them are still speaking.",
	"Jump once more in the air and spread your mantle.",
	"The Eclipse Hour makes everything stronger, including what it leaves behind.",
	"Every smith can turn what you no longer need into something you do.",
	"Chests fill again after a day. The world is patient.",
	"Friends near you share every boss. No one shares the loot; everyone gets their own.",
	"If a light hangs in the air for no reason, ask it what it remembers.",
}

local function make(class: string, parent: Instance?, props: { [string]: any }): any
	local item: any = Instance.new(class)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local gui = make("ScreenGui", nil, {
	Name = "Loading",
	DisplayOrder = 100,
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local back = make("Frame", gui, { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK })
local middle = make("Frame", back, { Name = "Middle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(560, 420), BackgroundTransparency = 1 })
local scale = make("UIScale", middle, {})

-- The corona: soft rings behind a black disc
for index = 1, 9 do
	local size = 168 + index * index * 3.4
	local halo = make("Frame", middle, { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.fromOffset(size, size), BackgroundColor3 = CORONA, BackgroundTransparency = 0.9 + index * 0.0095 })
	make("UICorner", halo, { CornerRadius = UDim.new(0.5, 0) })
end
local sun = make("Frame", middle, { Name = "Sun", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.fromOffset(164, 164), BackgroundColor3 = rgb(4, 3, 8) })
make("UICorner", sun, { CornerRadius = UDim.new(0.5, 0) })
local rim = make("UIStroke", sun, { Color = Color3.new(1, 1, 1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
local sweep = make("UIGradient", rim, {
	Color = ColorSequence.new(TEXT, CORONA),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(1, 0.92) }),
})

local serif = Font.fromEnum(Enum.Font.Garamond)
local sans = Font.fromEnum(Enum.Font.SourceSans)
make("TextLabel", middle, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 250), Size = UDim2.fromOffset(560, 64), BackgroundTransparency = 1, FontFace = serif, Text = "E C L I P S E", TextSize = 62, TextColor3 = TEXT })
make("TextLabel", middle, { Name = "Subtitle", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 316), Size = UDim2.fromOffset(560, 26), BackgroundTransparency = 1, FontFace = serif, Text = "The Last Awakening", TextSize = 25, TextColor3 = FAINT })
local track = make("Frame", middle, { Name = "Track", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 368), Size = UDim2.fromOffset(300, 2), BackgroundColor3 = FAINT, BackgroundTransparency = 0.75 })
local fill = make("Frame", track, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = CORONA })
local stage = make("TextLabel", middle, { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 380), Size = UDim2.fromOffset(560, 24), BackgroundTransparency = 1, FontFace = sans, Text = "", TextSize = 18, TextColor3 = FAINT })
local tip = make("TextLabel", back, { Name = "Tip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.93), Size = UDim2.new(0.86, 0, 0, 52), BackgroundTransparency = 1, FontFace = serif, Text = "", TextSize = 23, TextColor3 = rgb(190, 182, 214), TextWrapped = true })
gui.Parent = playerGui

pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local function fit()
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	scale.Scale = math.clamp(math.min(size.X / 1200, size.Y / 760), 0.55, 1.8)
	tip.TextSize = math.floor(23 * math.clamp(scale.Scale, 0.72, 1.5))
end
fit()

local order = Random.new():NextInteger(1, #TIPS)
local shown, clock, nextTip = 0, 0, 0

local function progress(): (number, string)
	local world = workspace:GetAttribute("WorldProgress") or 0
	if not workspace:GetAttribute("WorldReady") then
		return 0.05 + world * 0.75, workspace:GetAttribute("WorldStage") or "Waiting for the world"
	elseif not player:GetAttribute("ProfileLoaded") then
		return 0.85, player:GetAttribute("LoadStage") or "Looking for your name"
	end
	return 0.96, "Opening your eyes"
end

local link: RBXScriptConnection
local leaving = false
link = RunService.RenderStepped:Connect(function(dt: number)
	clock += dt
	sweep.Rotation = (clock * 40) % 360
	fit()
	local goal, label = progress()
	if leaving then
		goal, label = 1, ""
	end
	shown += (goal - shown) * math.min(dt * 4, 1)
	fill.Size = UDim2.fromScale(shown, 1)
	stage.Text = label
	if clock >= nextTip then
		nextTip = clock + 7
		order = order % #TIPS + 1
		tip.Text = TIPS[order]
	end
	local age = clock - (nextTip - 7)
	tip.TextTransparency = 1 - math.min(age / 0.8, (7 - age) / 0.8, 1)
end)

local function leave()
	if leaving then
		return
	end
	leaving = true
	task.wait(0.35)
	-- Everything fades together: the black sheet last, so the title appears behind it
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, item in middle:GetDescendants() do
		if item:IsA("TextLabel") then
			TweenService:Create(item, info, { TextTransparency = 1 }):Play()
		elseif item:IsA("Frame") then
			TweenService:Create(item, info, { BackgroundTransparency = 1 }):Play()
		elseif item:IsA("UIStroke") then
			TweenService:Create(item, info, { Transparency = 1 }):Play()
		end
	end
	tip.Visible = false
	TweenService:Create(back, info, { BackgroundTransparency = 1 }):Play()
	task.wait(1)
	link:Disconnect()
	gui:Destroy()
end

if player:GetAttribute("InterfaceReady") then
	leave()
else
	player:GetAttributeChangedSignal("InterfaceReady"):Once(leave)
end
