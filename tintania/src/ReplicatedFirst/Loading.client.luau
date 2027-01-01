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

local player = Players.LocalPlayer
local font = Font.new("rbxasset://fonts/families/FredokaOne.json")

local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.DisplayOrder = 100
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None

-- Two halves of a sheet, so that it can be torn
local halves = {}
for side = 0, 1 do
	local half = Instance.new("Frame")
	half.Name = if side == 0 then "Left" else "Right"
	half.BorderSizePixel = 0
	half.BackgroundColor3 = PAPER
	half.Position = UDim2.fromScale(side * 0.5, -0.1)
	half.Size = UDim2.new(0.5, 1, 1.2, 0)
	half.Parent = gui
	halves[side + 1] = half
end

local middle = Instance.new("Frame")
middle.Name = "Middle"
middle.BackgroundTransparency = 1
middle.AnchorPoint = Vector2.new(0.5, 0.5)
middle.Position = UDim2.fromScale(0.5, 0.46)
middle.Size = UDim2.fromScale(0.8, 0.2)
middle.Parent = gui
local ratio = Instance.new("UIAspectRatioConstraint")
ratio.AspectRatio = 5.4
ratio.Parent = middle

local labels = {}
local at = 0
for index, letter in LETTERS do
	local wide = if letter == "I" then 0.085 else 0.1385
	local label = Instance.new("TextLabel")
	label.Name = letter .. index
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.Text = letter
	label.TextScaled = true
	label.TextColor3 = GREY
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(at + wide / 2, 0.5)
	label.Size = UDim2.fromScale(0.2, 1)
	label.Rotation = (index % 2 * 2 - 1) * 3
	label.Parent = middle
	local line = Instance.new("UIStroke")
	line.Color = INK
	line.Thickness = 5
	line.LineJoinMode = Enum.LineJoinMode.Round
	line.Parent = label
	labels[index] = label
	at += wide
end

local german = false
pcall(function()
	german = string.sub(LocalizationService.RobloxLocaleId, 1, 2) == "de"
end)
local words = Instance.new("TextLabel")
words.Name = "Words"
words.BackgroundTransparency = 1
words.FontFace = font
words.Text = if german then "Bleistifte werden gespitzt …" else "Sharpening pencils …"
words.TextScaled = true
words.TextColor3 = INK
words.AnchorPoint = Vector2.new(0.5, 0)
words.Position = UDim2.fromScale(0.5, 0.64)
words.Size = UDim2.fromScale(0.7, 0.045)
words.Parent = gui

gui.Parent = player:WaitForChild("PlayerGui")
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
	for index, label in labels do
		local share = math.clamp(shown * #labels - (index - 1), 0, 1)
		label.TextColor3 = GREY:Lerp(COLORS[index], share)
		label.Position = UDim2.new(label.Position.X.Scale, 0, 0.5, math.sin(os.clock() * 2.4 + index * 0.7) * 4)
	end
	if (goal >= 0.999 and shown > 0.97 and os.clock() - started > 1.2) or os.clock() - started > LONGEST then
		break
	end
end

-- The sheet tears in two and falls away to the sides
words.Visible = false
local age = 0
while age < 0.75 do
	age += RunService.RenderStepped:Wait()
	local share = math.min(1, age / 0.75)
	local pull = share * share
	halves[1].Position = UDim2.fromScale(-0.56 * pull, -0.1)
	halves[2].Position = UDim2.fromScale(0.5 + 0.56 * pull, -0.1)
	halves[1].Rotation, halves[2].Rotation = -7 * pull, 7 * pull
	for index, label in labels do
		label.Position = UDim2.new(label.Position.X.Scale, (index - 4.5) * 90 * pull, 0.5 - 2.4 * pull, 0)
	end
end
gui:Destroy()
