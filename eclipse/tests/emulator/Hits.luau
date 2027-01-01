--!nonstrict
--[[
	Hits
	Answers what a finger or pointer would really meet on the screen, and looks over a
	screen for things people would stumble on: buttons under other things, buttons too small
	to touch, writing that runs over its neighbour or off the screen.
]]
local roblox = require("@lune/roblox")
local Instances = require("./Instances")
local Layout = require("./Layout")

local Vector2 = roblox.Vector2

local Hits = {}

local function clipped(clip, rect)
	local x1, y1 = math.max(clip.x, rect.x), math.max(clip.y, rect.y)
	local x2, y2 = math.min(clip.x + clip.w, rect.x + rect.w), math.min(clip.y + clip.h, rect.y + rect.h)
	return { x = x1, y = y1, w = x2 - x1, h = y2 - y1 }
end

local function contains(rect, x, y)
	return x >= rect.x and y >= rect.y and x <= rect.x + rect.w and y <= rect.y + rect.h
end

-- Every visible object in the order it is painted: { Node, Rect, Clip, Layer, Fade }
function Hits.painted(client)
	local viewport = Layout.viewports[client.dm]
	local screen = { x = 0, y = 0, w = viewport.X, h = viewport.Y }
	local list = {}
	local function visit(node, clip, layer, fade)
		local children = {}
		for index, child in node.__children do
			if child.__c.ancestors.GuiObject then
				if child.Visible then
					table.insert(children, { Node = child, Z = child.ZIndex, Index = index })
				end
			elseif child.__c.name == "Folder" then
				visit(child, clip, layer, fade)
			end
		end
		table.sort(children, function(a, b)
			if a.Z ~= b.Z then
				return a.Z < b.Z
			end
			return a.Index < b.Index
		end)
		for _, child in children do
			local object = child.Node
			local rect = Layout.rectOf(object)
			if rect then
				local faint = fade * (if object.__c.name == "CanvasGroup" then 1 - object.GroupTransparency else 1)
				table.insert(list, { Node = object, Rect = rect, Clip = clip, Layer = layer, Fade = faint })
				local cuts = object.ClipsDescendants or object.__c.name == "CanvasGroup"
				visit(object, if cuts then clipped(clip, rect) else clip, layer, faint)
			end
		end
	end
	local layers = {}
	for _, layer in client.player.PlayerGui.__children do
		if layer.__c.name == "ScreenGui" and layer.Enabled then
			table.insert(layers, layer)
		end
	end
	table.sort(layers, function(a, b)
		return a.DisplayOrder < b.DisplayOrder
	end)
	for _, layer in layers do
		visit(layer, screen, layer, 1)
	end
	return list
end

-- What takes the press at a point of the screen (pixels from the very top left).
function Hits.topmost(client, x, y, painted)
	local found = nil
	for _, item in painted or Hits.painted(client) do
		if item.Node.Active and contains(item.Rect, x, y) and contains(item.Clip, x, y) then
			found = item.Node
		end
	end
	return found
end

-- Scrolls every list a button sits in until the button shows.
function Hits.reveal(button)
	local node = rawget(button, "__parent")
	while node do
		if node.__c.name == "ScrollingFrame" then
			local rect, frame = Layout.rectOf(button), Layout.rectOf(node)
			local now = node.CanvasPosition
			local x, y = now.X, now.Y
			if rect.y < frame.y then
				y -= frame.y - rect.y + 4
			elseif rect.y + rect.h > frame.y + frame.h then
				y += rect.y + rect.h - frame.y - frame.h + 4
			end
			if rect.x < frame.x then
				x -= frame.x - rect.x + 4
			elseif rect.x + rect.w > frame.x + frame.w then
				x += rect.x + rect.w - frame.x - frame.w + 4
			end
			local span = Layout.canvasOf(node)
			y = math.clamp(y, 0, math.max(span.Y - frame.h, 0))
			x = math.clamp(x, 0, math.max(span.X - frame.w, 0))
			if math.abs(x - now.X) > 0.5 or math.abs(y - now.Y) > 0.5 then
				node.CanvasPosition = Vector2.new(x, y)
				Layout.forget(node)
			end
		end
		node = rawget(node, "__parent")
	end
end

-- nil when a press on the middle of the button reaches it, otherwise what is in the way
function Hits.blocked(client, button, painted)
	local rect = Layout.rectOf(button)
	if not rect or rect.w < 1 or rect.h < 1 then
		return "it has no size"
	end
	local viewport = Layout.viewports[client.dm]
	local x, y = rect.x + rect.w / 2, rect.y + rect.h / 2
	if x < 0 or y < 0 or x > viewport.X or y > viewport.Y then
		return "it is off the screen"
	end
	local found = Hits.topmost(client, x, y, painted)
	if found == button then
		return nil
	elseif not found then
		return "it is cut off"
	end
	return `{Instances.fullName(found)} lies over it`
end

local function textRect(item)
	local node, rect = item.Node, item.Rect
	local bounds = Layout.textBounds(node)
	local horizontal, vertical = node.TextXAlignment.Name, node.TextYAlignment.Name
	local x = if horizontal == "Left" then rect.x elseif horizontal == "Right" then rect.x + rect.w - bounds.X else rect.x + (rect.w - bounds.X) / 2
	local y = if vertical == "Top" then rect.y elseif vertical == "Bottom" then rect.y + rect.h - bounds.Y else rect.y + (rect.h - bounds.Y) / 2
	local size = node.TextSize * (rect.scale or 1)
	-- The line is taller than the letters
	return { x = x, y = y + size * 0.16, w = bounds.X, h = math.max(bounds.Y - size * 0.32, 1) }
end

--[[
	Looks over one layer. Returns a list of complaints.
	options: Layer (name), Touch (true: buttons need 40 points), Points (pixels per point),
	Ignore(node) -> true to leave something out
]]
function Hits.audit(client, options)
	local complaints = {}
	local painted = Hits.painted(client)
	local viewport = Layout.viewports[client.dm]
	local texts = {}
	local function skip(node)
		return options.Ignore and options.Ignore(node)
	end
	for _, item in painted do
		local node = item.Node
		if item.Layer.Name == options.Layer and item.Fade > 0.3 and not skip(node) then
			local class = node.__c.ancestors
			local inList = false
			local walk = rawget(node, "__parent")
			while walk do
				if walk.__c.name == "ScrollingFrame" then
					inList = true
				end
				walk = rawget(walk, "__parent")
			end
			if class.GuiButton and node.Active then
				local rect = item.Rect
				if not inList or contains(item.Clip, rect.x + rect.w / 2, rect.y + rect.h / 2) then
					local why = Hits.blocked(client, node, painted)
					if why then
						table.insert(complaints, `{Instances.fullName(node)} cannot be pressed: {why}`)
					end
				end
				if options.Touch and math.min(rect.w, rect.h) < 34 then
					table.insert(complaints, `{Instances.fullName(node)} is only {math.floor(rect.w)} x {math.floor(rect.h)}`)
				end
			end
			if (class.TextLabel or class.TextButton or node.__c.name == "TextLabel" or node.__c.name == "TextButton") and node.Text ~= "" and node.TextTransparency < 0.7 then
				local rect = textRect(item)
				local shown = clipped(item.Clip, rect)
				if shown.w > 2 and shown.h > 2 then
					if rect.x < -1 or rect.y < -1 or rect.x + rect.w > viewport.X + 1 or rect.y + rect.h > viewport.Y + 1 then
						if not inList then
							table.insert(complaints, `"{node.Text}" runs off the screen`)
						end
					end
					if node.TextTruncate.Name == "None" and not node.TextWrapped and node.AutomaticSize.Name == "None" and rect.w > item.Rect.w + 2 and item.Rect.w > 2 then
						table.insert(complaints, `"{node.Text}" is {math.floor(rect.w - item.Rect.w)} px wider than its place`)
					end
					table.insert(texts, { Node = node, Rect = shown })
				end
			end
		end
	end
	for index, a in texts do
		for other = index + 1, #texts do
			local b = texts[other]
			local w = math.min(a.Rect.x + a.Rect.w, b.Rect.x + b.Rect.w) - math.max(a.Rect.x, b.Rect.x)
			local h = math.min(a.Rect.y + a.Rect.h, b.Rect.y + b.Rect.h) - math.max(a.Rect.y, b.Rect.y)
			if w > 3 and h > 3 then
				table.insert(complaints, `"{a.Node.Text}" and "{b.Node.Text}" overlap`)
			end
		end
	end
	return complaints
end

return Hits
