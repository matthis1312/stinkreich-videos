--!nonstrict
--[[
	The paint button for fingers, next to Roblox' own jump button. Tapping a thing paints it
	as well; the button is for painting while running, and it can be held.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme

return function(root: Frame, trove: any, Client: any): any
	-- The engine puts its jump button here (in pixels), depending on the size of the screen
	local screen = Workspace.CurrentCamera.ViewportSize
	local small = math.min(screen.X, screen.Y) <= 500
	local jump = if small then 70 else 120
	local right = (if small then 95 else 170) / UI.Scale
	local low = (if small then 90 else 210) / UI.Scale
	local size = math.floor((if small then 84 else 120) / UI.Scale)
	local paint = UI.new("TextButton", root, {
		Name = "Paint",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -right - 16 / UI.Scale, 1, -low + jump / UI.Scale * 0.5 - size * 0.62),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
	})
	local face = UI.new("Frame", paint, { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	UI.corner(face, 0.5)
	UI.edge(face, 4)
	local scale = UI.new("UIScale", face)
	UI.icon(face, "Brush", math.floor(size * 0.56), C.White, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Thickness = 2.8 })

	local function colour()
		face.BackgroundColor3 = Hues.List[Client.Brush.Base].Main
	end
	colour()
	trove:Connect(Client.Brush.Changed, colour)

	local held = false
	local function down()
		if not held then
			held = true
			UI.tween(scale, C.Fast, { Scale = 0.88 })
			Client.Device.press("Paint")
		end
	end
	local function up()
		if held then
			held = false
			UI.tween(scale, C.Pop, { Scale = 1 })
			Client.Device.release("Paint")
		end
	end
	trove:Connect(paint.MouseButton1Down, down)
	trove:Connect(paint.MouseButton1Up, up)
	trove:Connect(paint.MouseLeave, up)
	trove:Add(up)
	return {}
end
