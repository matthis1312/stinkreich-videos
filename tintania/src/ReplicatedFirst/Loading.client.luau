--!nonstrict
--[[
	Loading
	Shown from the first moment on, before anything else of the game has arrived, so it may
	not use any module. The name of the game is written in pencil; the letters get their
	colours while the place loads. It tears in two when the village has been drawn.
]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local RunService = game:GetService("RunService")

local rgb = Color3.fromRGB
local PAPER, INK, GREY = rgb(250, 246, 237), rgb(46, 42, 66), rgb(222, 217, 207)
local COLORS = { rgb(238, 76, 86), rgb(255, 140, 48), rgb(255, 204, 52), rgb(74, 188, 98), rgb(52, 146, 240), rgb(148, 98, 232), rgb(238, 76, 86), rgb(255, 140, 48) }
local LETTERS = { "T", "I", "N", "T", "A", "N", "I", "A" }
local LONGEST = 40 -- seconds; then the game is shown whatever is missing
local LETTER = 90 -- text size of a letter; the engine draws none above 100, so they are scaled

local player = Players.LocalPlayer
local font = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function new(class: string, parent: Instance?, props: { [string]: any }): any
	local item: any = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local gui = new("ScreenGui", nil, {
	Name = "Loading",
	DisplayOrder = 100,
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- Two halves of a sheet, so that it can be torn
local halves = {}
for side = 0, 1 do
	halves[side + 1] = new("Frame", gui, {
		Name = if side == 0 then "Left" else "Right",
		BorderSizePixel = 0,
		BackgroundColor3 = PAPER,
		Position = UDim2.fromScale(side * 0.5, -0.1),
		Size = UDim2.new(0.5, 1, 1.2, 0),
	})
end

local middle = new("Frame", gui, {
	Name = "Middle",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.46),
	Size = UDim2.fromScale(0.8, 0.22),
})
new("UIAspectRatioConstraint", middle, { AspectRatio = 4.6 })

local labels = {}
local at = 0
for index, letter in LETTERS do
	local wide = if letter == "I" then 0.085 else 0.1385
	local label = new("TextLabel", middle, {
		Name = letter .. index,
		BackgroundTransparency = 1,
		FontFace = font,
		Text = letter,
		TextSize = LETTER,
		TextColor3 = GREY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(at + wide / 2, 0.5),
		Size = UDim2.fromOffset(LETTER, LETTER),
		Rotation = (index % 2 * 2 - 1) * 3,
	})
	new("UIStroke", label, { Color = INK, Thickness = 6, LineJoinMode = Enum.LineJoinMode.Round })
	labels[index] = { Label = label, X = at + wide / 2, Scale = new("UIScale", label, {}) }
	at += wide
end

local german = false
pcall(function()
	german = string.sub(LocalizationService.RobloxLocaleId, 1, 2) == "de"
end)
local words = new("TextLabel", gui, {
	Name = "Words",
	BackgroundTransparency = 1,
	FontFace = font,
	Text = if german then "Bleistifte werden gespitzt …" else "Sharpening pencils …",
	TextColor3 = INK,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.64),
	Size = UDim2.fromScale(0.9, 0.06),
})

local function fit()
	local high = gui.AbsoluteSize.Y
	words.TextSize = math.clamp(math.floor(high * 0.038), 17, 44)
	for _, entry in labels do
		entry.Scale.Scale = math.max(middle.AbsoluteSize.Y * 0.98 / LETTER, 0.2)
	end
end

gui.Parent = player:WaitForChild("PlayerGui")
fit()
middle:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- Four things have to happen; each is worth two letters
local started = os.clock()
local function progress(): number
	local share = 0.1
	share += if game:IsLoaded() then 0.3 else 0
	share += if ReplicatedStorage:FindFirstChild("State") then 0.15 else 0
	share += if player.Character then 0.15 else 0
	share += if player:GetAttribute("Ready") then 0.3 else 0
	return share
end

local shown = 0
while true do
	local dt = RunService.RenderStepped:Wait()
	local goal = progress()
	-- Creeps on while nothing happens, so nobody thinks it has stopped
	shown = math.min(math.max(shown + dt * 0.02, shown + (goal - shown) * math.min(1, dt * 3)), goal + 0.08)
	for index, entry in labels do
		local share = math.clamp(shown * #labels - (index - 1), 0, 1)
		entry.Label.TextColor3 = GREY:Lerp(COLORS[index], share)
		entry.Label.Position = UDim2.new(entry.X, 0, 0.5, math.sin(os.clock() * 2.4 + index * 0.7) * 4)
	end
	if (goal >= 0.999 and shown > 0.97 and os.clock() - started > 1.2) or os.clock() - started > LONGEST then
		break
	end
end

-- The sheet tears in two and falls away to the sides. The title screen begins with this.
player:SetAttribute("Curtain", true)
words.Visible = false
local age = 0
while age < 0.75 do
	age += RunService.RenderStepped:Wait()
	local share = math.min(1, age / 0.75)
	local pull = share * share
	halves[1].Position = UDim2.fromScale(-0.56 * pull, -0.1)
	halves[2].Position = UDim2.fromScale(0.5 + 0.56 * pull, -0.1)
	halves[1].Rotation, halves[2].Rotation = -7 * pull, 7 * pull
	for index, entry in labels do
		entry.Label.Position = UDim2.new(entry.X, (index - 4.5) * 90 * pull, 0.5 - 2.4 * pull, 0)
	end
end
gui:Destroy()
