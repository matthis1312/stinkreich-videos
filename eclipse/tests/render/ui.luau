--!nonstrict
--[[
	Writes the interface of an emulated client to JSON, as a tree of boxes with everything a
	browser needs to draw it. See ui.mjs.
]]
local fs = require("@lune/fs")
local net = require("@lune/serde")
local roblox = require("@lune/roblox")
local Layout = require("../emulator/Layout")

local Ui = {}

local function color(value)
	return { math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5) }
end

local function gradientOf(node)
	local item = Layout.childOf(node, "UIGradient")
	if not item or not item.Enabled then
		return nil
	end
	local colors, clears = {}, {}
	for _, key in item.Color.Keypoints do
		table.insert(colors, { key.Time, color(key.Value) })
	end
	for _, key in item.Transparency.Keypoints do
		table.insert(clears, { key.Time, key.Value })
	end
	local kind = "Linear"
	pcall(function()
		kind = item.Type.Name
	end)
	return { rotation = item.Rotation, colors = colors, clears = clears, kind = kind, offset = { item.Offset.X, item.Offset.Y } }
end

local function weightOf(font)
	local map = { Thin = 100, ExtraLight = 200, Light = 300, Regular = 400, Medium = 500, SemiBold = 600, Bold = 700, ExtraBold = 800, Heavy = 900 }
	return map[font.Weight.Name] or 400
end

local visit
local function children(node, map, origin)
	local list = {}
	for index, child in node.__children do
		local class = child.__c
		if class.ancestors.GuiObject or class.name == "Path2D" then
			local data = visit(child, map, origin)
			if data then
				table.insert(list, { z = child.ZIndex, index = index, data = data })
			end
		elseif class.name == "Folder" then
			for _, data in children(child, map, origin) do
				table.insert(list, { z = 1, index = index, data = data })
			end
		end
	end
	table.sort(list, function(a, b)
		if a.z ~= b.z then
			return a.z < b.z
		end
		return a.index < b.index
	end)
	local result = {}
	for _, entry in list do
		table.insert(result, entry.data)
	end
	return result
end

function visit(node, map, origin)
	if not node.Visible then
		return nil
	end
	local class = node.__c
	if class.name == "Path2D" then
		local points = {}
		for _, point in node:GetControlPoints() do
			local entry = {}
			for _, value in { point.Position, point.LeftTangent, point.RightTangent } do
				table.insert(entry, value.X.Scale)
				table.insert(entry, value.X.Offset)
				table.insert(entry, value.Y.Scale)
				table.insert(entry, value.Y.Offset)
			end
			table.insert(points, entry)
		end
		return { path = points, color = color(node.Color3), thickness = node.Thickness, closed = node.Closed, scale = origin.scale }
	end
	local rect = map[node]
	if not rect then
		return nil
	end
	local data = {
		name = node.Name,
		class = class.name,
		x = rect.x - origin.x,
		y = rect.y - origin.y,
		w = rect.w,
		h = rect.h,
		scale = rect.scale,
		rotation = node.Rotation,
		clip = node.ClipsDescendants or class.name == "CanvasGroup" or class.name == "ScrollingFrame",
		background = color(node.BackgroundColor3),
		clear = node.BackgroundTransparency,
		gradient = gradientOf(node),
	}
	local corner = Layout.childOf(node, "UICorner")
	if corner then
		data.radius = math.min(corner.CornerRadius.Scale * math.min(rect.w, rect.h) + corner.CornerRadius.Offset * rect.scale, math.min(rect.w, rect.h) / 2)
	end
	for _, child in node.__children do
		if child.__c.name == "UIStroke" and child.Enabled then
			local stroke = { color = color(child.Color), clear = child.Transparency, thickness = child.Thickness * rect.scale, gradient = gradientOf(child), text = child.ApplyStrokeMode.Name == "Contextual" and class.ancestors.TextLabel ~= nil }
			data.strokes = data.strokes or {}
			table.insert(data.strokes, stroke)
		end
	end
	if class.name == "CanvasGroup" then
		data.opacity = 1 - node.GroupTransparency
	end
	if class.ancestors.TextLabel or class.ancestors.TextButton or class.ancestors.TextBox then
		local font = node.FontFace
		local padding = Layout.childOf(node, "UIPadding")
		data.text = {
			value = if node.MaxVisibleGraphemes >= 0 then string.sub(node.Text, 1, node.MaxVisibleGraphemes) else node.Text,
			rich = node.RichText,
			family = Layout.familyOf(node),
			weight = weightOf(font),
			italic = font.Style.Name == "Italic",
			size = node.TextSize * rect.scale,
			color = color(node.TextColor3),
			clear = node.TextTransparency,
			ax = node.TextXAlignment.Name,
			ay = node.TextYAlignment.Name,
			wrap = node.TextWrapped,
			cut = node.TextTruncate.Name ~= "None",
			line = node.LineHeight,
			left = if padding then padding.PaddingLeft.Offset * rect.scale else 0,
			right = if padding then padding.PaddingRight.Offset * rect.scale else 0,
		}
		if node.Text == "" then
			data.text = nil
		end
	end
	if class.ancestors.ImageLabel or class.ancestors.ImageButton then
		data.image = { id = node.Image, color = color(node.ImageColor3), clear = node.ImageTransparency }
	end
	if class.name == "ViewportFrame" and node.CurrentCamera then
		local parts = {}
		for _, part in node:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 0.98 then
				local shape = if part:FindFirstChildOfClass("SpecialMesh") then "Ball" elseif part:IsA("Part") then part.Shape.Name elseif part:IsA("WedgePart") then "Wedge" elseif part:IsA("CornerWedgePart") then "CornerWedge" else "Block"
				table.insert(parts, { shape = shape, cframe = { part.CFrame:GetComponents() }, size = { part.Size.X, part.Size.Y, part.Size.Z }, color = color(part.Color), clear = part.Transparency, neon = part.Material.Name == "Neon" })
			end
		end
		data.viewport = { parts = parts, camera = { node.CurrentCamera.CFrame:GetComponents() }, fov = node.CurrentCamera.FieldOfView, ambient = color(node.Ambient), light = color(node.LightColor) }
	end
	local inner = { x = rect.x, y = rect.y, scale = rect.scale }
	data.children = children(node, map, inner)
	return data
end

-- Everything visible on a client's screen, back to front.
function Ui.snapshot(client)
	local guis = {}
	for _, gui in client.player:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if gui.__c.name == "ScreenGui" and gui.Enabled then
			table.insert(guis, gui)
		end
	end
	table.sort(guis, function(a, b)
		return a.DisplayOrder < b.DisplayOrder
	end)
	local viewport = Layout.viewports[client.dm] or roblox.Vector2.new(1920, 1080)
	local result = { width = viewport.X, height = viewport.Y, guis = {} }
	for _, gui in guis do
		local map = Layout.solve(gui)
		local scale = Layout.childOf(gui, "UIScale")
		table.insert(result.guis, { name = gui.Name, children = children(gui, map, { x = 0, y = 0, scale = if scale then scale.Scale else 1 }) })
	end
	return result
end

function Ui.write(client, path)
	fs.writeFile(path, net.encode("json", Ui.snapshot(client)))
end

return Ui
