--!nonstrict
--[[
	Screen
	Effects on the glass rather than in the world: hurt vignette, flashes, speed lines,
	cinematic bars, fades. All drawn from gradients, none of them blocks input.
]]

local Players = game:GetService("Players")

local Client = require(script.Parent.Parent)
local MathUtil = require(game:GetService("ReplicatedStorage").Modules.MathUtil)

local Screen = {}

local gui: ScreenGui
local vignette: { Frame } = {}
local flash: Frame
local fade: Frame
local bars: { Frame } = {}
local lines: { any } = {}

local hurt, hurtColor = 0, Color3.fromRGB(150, 12, 40)
local pulse = 0
local flashAmount, flashDecay = 0, 4
local fadeNow, fadeGoal, fadeRate = 0, 0, 3
local barNow, barGoal = 0, 0
local focus, focusGoal = 0, 0
local tint, tintGoal = 0, 0
local tintColor = Color3.fromRGB(140, 80, 255)

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local item: any = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local EDGES = {
	{ Size = UDim2.fromScale(1, 0.34), Position = UDim2.fromScale(0, 0), Rotation = 90 },
	{ Size = UDim2.fromScale(1, 0.34), Position = UDim2.fromScale(0, 0.66), Rotation = -90 },
	{ Size = UDim2.fromScale(0.24, 1), Position = UDim2.fromScale(0, 0), Rotation = 0 },
	{ Size = UDim2.fromScale(0.24, 1), Position = UDim2.fromScale(0.76, 0), Rotation = 180 },
}

function Screen.build()
	gui = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "ScreenEffects",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 40,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	for index, edge in EDGES do
		local item = make("Frame", gui, { Name = "Edge" .. index, Size = edge.Size, Position = edge.Position, BorderSizePixel = 0, BackgroundColor3 = hurtColor, BackgroundTransparency = 1, Interactable = false })
		make("UIGradient", item, { Rotation = edge.Rotation, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.72), NumberSequenceKeypoint.new(1, 1) }) })
		vignette[index] = item
	end
	flash = make("Frame", gui, { Name = "Flash", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Interactable = false, ZIndex = 3 })

	-- Speed lines: thin wedges of light pointing at the middle, only ever at the edges
	local holder = make("Frame", gui, { Name = "SpeedLines", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Interactable = false })
	local rng = Random.new(4)
	for index = 1, 22 do
		local angle = (index + rng:NextNumber(-0.35, 0.35)) / 22 * 360
		local item = make("Frame", holder, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.cos(math.rad(angle)) * 0.52, 0.5 + math.sin(math.rad(angle)) * 0.56),
			Size = UDim2.new(rng:NextNumber(0.14, 0.26), 0, 0, rng:NextInteger(2, 4)),
			Rotation = angle,
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromRGB(226, 232, 255),
			BackgroundTransparency = 1,
		})
		make("UIGradient", item, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.7) }) })
		table.insert(lines, { Frame = item, Phase = rng:NextNumber() * 6, Shown = false })
	end

	for index = 1, 2 do
		bars[index] = make("Frame", gui, {
			Name = "Bar" .. index,
			AnchorPoint = Vector2.new(0, index - 1),
			Position = UDim2.fromScale(0, index - 1),
			Size = UDim2.fromScale(1, 0),
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromRGB(4, 2, 8),
			Visible = false,
			ZIndex = 5,
		})
	end
	fade = make("Frame", gui, { Name = "Fade", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(4, 2, 8), BackgroundTransparency = 1, Visible = false, ZIndex = 10 })
end

-- Red edges; `amount` 0..1.
function Screen.hurt(amount: number, color: Color3?)
	hurt = math.max(hurt, amount)
	hurtColor = color or Color3.fromRGB(150, 12, 40)
end

-- Beats while health is low.
function Screen.danger(amount: number)
	pulse = amount
end

function Screen.flash(color: Color3, amount: number, seconds: number?)
	if Client.Settings.get("Flashes") == false then
		amount *= 0.25
	end
	flash.BackgroundColor3 = color
	flashAmount = math.max(flashAmount, amount)
	flashDecay = amount / math.max(seconds or 0.3, 0.05)
end

-- Darkens the picture completely (1) or clears it (0).
function Screen.fade(goal: number, seconds: number?, color: Color3?)
	fadeGoal = goal
	fadeRate = 1 / math.max(seconds or 0.3, 0.01)
	if color then
		fade.BackgroundColor3 = color
	end
end

function Screen.cut(value: number)
	fadeNow, fadeGoal = value, value
end

function Screen.isDark(): boolean
	return fadeNow > 0.97
end

function Screen.bars(shown: boolean)
	barGoal = if shown then 1 else 0
end

-- Coloured edges while an awakened form or a moment of slowed time lasts.
function Screen.tint(color: Color3?, amount: number?)
	if color then
		tintColor = color
	end
	tintGoal = amount or 0
end

function Screen.focus(amount: number)
	focusGoal = amount
end

local clock = 0
function Screen.update(dt: number)
	clock += dt
	hurt = math.max(hurt - dt * 1.7, 0)
	tint = MathUtil.approach(tint, tintGoal, 5, dt)
	local danger = pulse * (0.35 + 0.25 * math.sin(clock * 5.2) ^ 2)
	local red = math.clamp(math.max(hurt, danger), 0, 1)
	local strength = math.max(red, tint)
	local color = if red >= tint then hurtColor else tintColor
	for _, edge in vignette do
		local clear = 1 - strength
		if edge.BackgroundTransparency ~= clear then
			edge.BackgroundTransparency = clear
			edge.BackgroundColor3 = color
			edge.Visible = strength > 0.01
		end
	end

	if flashAmount > 0 then
		flashAmount = math.max(flashAmount - flashDecay * dt, 0)
		flash.BackgroundTransparency = 1 - math.clamp(flashAmount, 0, 1)
		flash.Visible = flashAmount > 0
	end

	-- Lines at a dash or a fast glide
	local wanted = focusGoal
	if Client.Settings.get("MotionBlur") == false then
		wanted = 0
	end
	focus = MathUtil.approach(focus, wanted, if wanted > focus then 16 else 6, dt)
	for _, line in lines do
		local shown = focus > 0.03
		if shown or line.Shown then
			local glint = 0.5 + 0.5 * math.sin(clock * 31 + line.Phase * 7)
			line.Frame.BackgroundTransparency = if shown then 1 - focus * 0.55 * glint else 1
			line.Shown = shown
		end
	end

	if fadeNow ~= fadeGoal then
		local move = fadeRate * dt
		fadeNow = if fadeNow < fadeGoal then math.min(fadeNow + move, fadeGoal) else math.max(fadeNow - move, fadeGoal)
	end
	fade.Visible = fadeNow > 0.001
	fade.BackgroundTransparency = 1 - fadeNow

	barNow = MathUtil.approach(barNow, barGoal, 7, dt)
	for _, bar in bars do
		bar.Visible = barNow > 0.01
		bar.Size = UDim2.fromScale(1, barNow * 0.115)
	end
end

return Screen
