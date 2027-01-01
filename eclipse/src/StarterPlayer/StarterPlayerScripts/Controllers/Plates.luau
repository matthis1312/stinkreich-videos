--!nonstrict
--[[
	Plates
	Small name and health plates floating over enemies. They appear when a fight starts and
	leave a pale ghost of the health that was just lost.
]]

local Players = game:GetService("Players")

local MathUtil = require(game:GetService("ReplicatedStorage").Modules.MathUtil)

local Plates = {}

local rgb = Color3.fromRGB
local LIMIT = 14
local free: { any } = {}
local count = 0
local holder: ScreenGui? = nil

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local item: any = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function create(): any
	if not holder then
		local gui = Instance.new("ScreenGui")
		gui.Name = "Plates"
		gui.ResetOnSpawn = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		holder = gui
	end
	local gui = make("BillboardGui", holder :: ScreenGui, {
		Size = UDim2.fromOffset(150, 34),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 130,
		ResetOnSpawn = false,
	})
	local name = make("TextLabel", gui, {
		Size = UDim2.new(1, 0, 0, 17),
		BackgroundTransparency = 1,
		FontFace = Font.fromEnum(Enum.Font.TitilliumWeb),
		TextSize = 14,
		TextColor3 = rgb(236, 232, 244),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	make("UIStroke", name, { Thickness = 1.4, Color = rgb(14, 8, 22), Transparency = 0.25 })
	local track = make("Frame", gui, {
		Position = UDim2.fromOffset(15, 20),
		Size = UDim2.new(1, -30, 0, 6),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(16, 10, 24),
		BackgroundTransparency = 0.25,
	})
	local edge = make("UIStroke", track, { Thickness = 1, Color = rgb(190, 170, 220), Transparency = 0.55 })
	local ghost = make("Frame", track, { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(255, 232, 214) })
	local fill = make("Frame", track, { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(224, 48, 84) })
	make("UIGradient", fill, { Color = ColorSequence.new(rgb(255, 255, 255), rgb(196, 176, 190)), Rotation = 90 })
	return { Gui = gui, Name = name, Track = track, Edge = edge, Ghost = ghost, Fill = fill, Shown = 1, Trailing = 1, Delay = 0, Until = 0 }
end

function Plates.take(info: any): any
	if count >= LIMIT then
		return nil
	end
	count += 1
	local plate = table.remove(free) or create()
	plate.Gui.Adornee = info.Root
	plate.Gui.StudsOffsetWorldSpace = Vector3.new(0, info.Height, 0)
	plate.Gui.Enabled = true
	plate.Name.Text = `{info.Name}   {info.Level}`
	plate.Name.TextColor3 = if info.Elite then rgb(255, 208, 120) elseif info.Umbra then rgb(214, 150, 255) else rgb(236, 232, 244)
	plate.Edge.Color = if info.Elite then rgb(255, 208, 120) else rgb(190, 170, 220)
	plate.Fill.BackgroundColor3 = if info.Umbra then rgb(170, 64, 236) else rgb(224, 48, 84)
	plate.Gui.Size = if info.Elite then UDim2.fromOffset(190, 34) else UDim2.fromOffset(150, 34)
	return plate
end

function Plates.health(plate: any, health: number, most: number, instant: boolean?)
	local ratio = math.clamp(health / math.max(most, 1), 0, 1)
	if instant then
		plate.Trailing = ratio
	elseif ratio < plate.Shown then
		plate.Delay = 0.35
	end
	plate.Shown = ratio
	plate.Fill.Size = UDim2.fromScale(ratio, 1)
	if instant then
		plate.Ghost.Size = UDim2.fromScale(ratio, 1)
	end
end

function Plates.update(plate: any, dt: number, locked: boolean)
	if plate.Delay > 0 then
		plate.Delay -= dt
	elseif math.abs(plate.Trailing - plate.Shown) > 0.002 then
		plate.Trailing = MathUtil.approach(plate.Trailing, plate.Shown, 9, dt)
		plate.Ghost.Size = UDim2.fromScale(plate.Trailing, 1)
	end
	local clear = if locked then 0 else 0.55
	if plate.Edge.Transparency ~= clear then
		plate.Edge.Transparency = clear
	end
end

function Plates.release(plate: any)
	count -= 1
	plate.Gui.Enabled = false
	plate.Gui.Adornee = nil
	table.insert(free, plate)
end

return Plates
