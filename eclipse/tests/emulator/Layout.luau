--!nonstrict
--[[
	2D layout solver covering the part of Roblox's GUI engine this project uses:
	UDim2 sizing, anchor points, UIPadding, UIListLayout, UIGridLayout, UIScale,
	aspect/size constraints, AutomaticSize and ScrollingFrames.

	Results are cached for one frame, which is also how often the engine lays out.
]]
local roblox = require("@lune/roblox")
local Scheduler = require("./Scheduler")

local Vector2 = roblox.Vector2
local Layout = {}

-- Average advance widths relative to the text size for the font families we use.
local FAMILY_WIDTH = {
	Bodoni = 0.46, Garamond = 0.42, AccanthisADFStd = 0.45, JosefinSans = 0.49, TitilliumWeb = 0.46, Jura = 0.52,
	Montserrat = 0.57, GothamSSm = 0.57, BuilderSans = 0.48, SourceSansPro = 0.45, Nunito = 0.44, FredokaOne = 0.49, Merriweather = 0.54,
	GrenzeGotisch = 0.42, Guru = 0.42, Fondamento = 0.45, RomanAntique = 0.42,
}
local NARROW = "[ilIj%.,:;'|!%(%)%[%]f t1r]"
local WIDE = "[MWmw@%%&]"

local function plain(node)
	local text = node.Text
	if node.RichText then
		text = string.gsub(text, "<br%s*/>", "\n")
		text = string.gsub(text, "<[^<>]->", "")
	end
	return text
end

local function familyOf(node)
	local ok, family = pcall(function()
		return string.match(node.FontFace.Family, "([%w]+)%.json$")
	end)
	return ok and family or "SourceSansPro"
end

local function lineWidth(line, size, factor)
	local units = 0
	for _, code in utf8.codes(line) do
		local character = utf8.char(code)
		if code > 0x2000 then
			units += 1.9
		elseif string.find(character, NARROW) then
			units += 0.58
		elseif string.find(character, WIDE) then
			units += 1.5
		elseif string.find(character, "%u") then
			units += 1.22
		else
			units += 1
		end
	end
	return units * size * factor
end

function Layout.measure(text, size, family, wrapWidth, lineHeight)
	local factor = FAMILY_WIDTH[family] or 0.5
	local width, lines = 0, 0
	for _, paragraph in string.split(text, "\n") do
		local full = lineWidth(paragraph, size, factor)
		if wrapWidth and full > wrapWidth then
			local current = ""
			for _, word in string.split(paragraph, " ") do
				local candidate = if current == "" then word else current .. " " .. word
				if current ~= "" and lineWidth(candidate, size, factor) > wrapWidth then
					width = math.max(width, lineWidth(current, size, factor))
					lines += 1
					current = word
				else
					current = candidate
				end
			end
			width = math.max(width, math.min(wrapWidth, lineWidth(current, size, factor)))
			lines += 1
		else
			width = math.max(width, full)
			lines += 1
		end
	end
	return width, lines * size * (lineHeight or 1) * 1.12
end

local function childOf(node, className)
	for _, child in node.__children do
		if child.__c.name == className then
			return child
		end
	end
	return nil
end

local function guiChildren(node)
	local list = {}
	for index, child in node.__children do
		if child.__c.ancestors.GuiObject then
			table.insert(list, { node = child, index = index })
		end
	end
	return list
end

local function sorted(node, layout)
	local list = {}
	for _, entry in guiChildren(node) do
		if entry.node.Visible then
			table.insert(list, entry)
		end
	end
	local byName = layout.SortOrder.Name == "Name"
	table.sort(list, function(a, b)
		if byName then
			if a.node.Name ~= b.node.Name then
				return a.node.Name < b.node.Name
			end
		elseif a.node.LayoutOrder ~= b.node.LayoutOrder then
			return a.node.LayoutOrder < b.node.LayoutOrder
		end
		return a.index < b.index
	end)
	return list
end

local function paddingOf(node, w, h, scale)
	local padding = childOf(node, "UIPadding")
	if not padding then
		return 0, 0, 0, 0
	end
	return padding.PaddingLeft.Scale * w + padding.PaddingLeft.Offset * scale,
		padding.PaddingTop.Scale * h + padding.PaddingTop.Offset * scale,
		padding.PaddingRight.Scale * w + padding.PaddingRight.Offset * scale,
		padding.PaddingBottom.Scale * h + padding.PaddingBottom.Offset * scale
end

local measureNode, placeChildren

-- Size of a node given the content box of its parent.
function measureNode(node, parentW, parentH, scale)
	local ownScale = childOf(node, "UIScale")
	if ownScale then
		scale *= ownScale.Scale
	end
	local size = node.Size
	local w = size.X.Scale * parentW * (ownScale and ownScale.Scale or 1) + size.X.Offset * scale
	local h = size.Y.Scale * parentH * (ownScale and ownScale.Scale or 1) + size.Y.Offset * scale
	if node.SizeConstraint.Name == "RelativeYY" then
		w = size.X.Scale * parentH + size.X.Offset * scale
	elseif node.SizeConstraint.Name == "RelativeXX" then
		h = size.Y.Scale * parentW + size.Y.Offset * scale
	end

	local automatic = node.AutomaticSize.Name
	if automatic ~= "None" then
		local contentW, contentH = 0, 0
		local autoX = automatic == "X" or automatic == "XY"
		local autoY = automatic == "Y" or automatic == "XY"
		local limits = childOf(node, "UISizeConstraint")
		local maxW = if limits then limits.MaxSize.X * scale else math.huge
		if node.__c.ancestors.TextLabel or node.__c.ancestors.TextButton or node.__c.ancestors.TextBox then
			local wrap = if node.TextWrapped then (if autoX then maxW else w) else nil
			if wrap == math.huge then
				wrap = nil
			end
			local l, t, r, b = paddingOf(node, w, h, scale)
			contentW, contentH =
				Layout.measure(plain(node), node.TextSize * scale, familyOf(node), wrap and wrap - l - r, node.LineHeight)
			contentW += l + r
			contentH += t + b
		end
		local l, t, r, b = paddingOf(node, w, h, scale)
		local layout = childOf(node, "UIListLayout") or childOf(node, "UIGridLayout")
		if layout then
			local cw, ch = Layout.flow(node, layout, math.max(w - l - r, 0), math.max(h - t - b, 0), scale, nil)
			contentW, contentH = math.max(contentW, cw + l + r), math.max(contentH, ch + t + b)
		else
			for _, entry in guiChildren(node) do
				if entry.node.Visible then
					local cw, ch = measureNode(entry.node, w - l - r, h - t - b, scale)
					local position = entry.node.Position
					local anchor = entry.node.AnchorPoint
					contentW = math.max(contentW, l + r + position.X.Offset * scale + cw * (1 - anchor.X))
					contentH = math.max(contentH, t + b + position.Y.Offset * scale + ch * (1 - anchor.Y))
				end
			end
		end
		if autoX then
			w = math.max(w, contentW)
		end
		if autoY then
			h = math.max(h, contentH)
		end
	end

	local limits = childOf(node, "UISizeConstraint")
	if limits then
		w = math.clamp(w, limits.MinSize.X * scale, math.max(limits.MinSize.X, limits.MaxSize.X) * scale)
		h = math.clamp(h, limits.MinSize.Y * scale, math.max(limits.MinSize.Y, limits.MaxSize.Y) * scale)
	end
	local aspect = childOf(node, "UIAspectRatioConstraint")
	if aspect then
		local ratio = aspect.AspectRatio
		if aspect.AspectType.Name == "ScaleWithParentSize" then
			w = parentW
			h = parentH
		end
		if aspect.DominantAxis.Name == "Width" and aspect.AspectType.Name ~= "FitWithinMaxSize" then
			h = w / ratio
		elseif aspect.DominantAxis.Name == "Height" and aspect.AspectType.Name ~= "FitWithinMaxSize" then
			w = h * ratio
		elseif w / math.max(h, 1e-6) > ratio then
			w = h * ratio
		else
			h = w / ratio
		end
	end
	return w, h, scale
end

-- Runs a UIListLayout or UIGridLayout. When `place` is given it is called for each child.
function Layout.flow(node, layout, w, h, scale, place)
	local items = sorted(node, layout)
	if layout.__c.name == "UIGridLayout" then
		local cellW = layout.CellSize.X.Scale * w + layout.CellSize.X.Offset * scale
		local cellH = layout.CellSize.Y.Scale * h + layout.CellSize.Y.Offset * scale
		local gapX = layout.CellPadding.X.Scale * w + layout.CellPadding.X.Offset * scale
		local gapY = layout.CellPadding.Y.Scale * h + layout.CellPadding.Y.Offset * scale
		local aspect = childOf(layout, "UIAspectRatioConstraint")
		if aspect then
			cellH = cellW / aspect.AspectRatio
		end
		local perRow = math.max(1, math.floor((w + gapX + 0.5) / math.max(cellW + gapX, 1)))
		if layout.FillDirectionMaxCells > 0 then
			perRow = math.min(perRow, layout.FillDirectionMaxCells)
		end
		local count = #items
		local columns = math.min(perRow, math.max(count, 1))
		local rows = math.ceil(count / perRow)
		local totalW = columns * cellW + (columns - 1) * gapX
		local totalH = math.max(0, rows * cellH + (rows - 1) * gapY)
		local offsetX = if layout.HorizontalAlignment.Name == "Center" then (w - totalW) / 2 elseif layout.HorizontalAlignment.Name == "Right" then w - totalW else 0
		local offsetY = if layout.VerticalAlignment.Name == "Center" then (h - totalH) / 2 elseif layout.VerticalAlignment.Name == "Bottom" then h - totalH else 0
		if place then
			for index, entry in items do
				local column, row = (index - 1) % perRow, (index - 1) // perRow
				place(entry.node, offsetX + column * (cellW + gapX), offsetY + row * (cellH + gapY), cellW, cellH, scale)
			end
		end
		return totalW, totalH
	end

	local horizontal = layout.FillDirection.Name == "Horizontal"
	local gap = layout.Padding.Scale * (if horizontal then w else h) + layout.Padding.Offset * scale
	local measured = {}
	local lines = { { items = {}, main = 0, cross = 0 } }
	local limit = if horizontal then w else h
	for _, entry in items do
		local cw, ch, childScale = measureNode(entry.node, w, h, scale)
		local main, cross = if horizontal then cw else ch, if horizontal then ch else cw
		local line = lines[#lines]
		if layout.Wraps and #line.items > 0 and line.main + gap + main > limit + 0.5 then
			line = { items = {}, main = 0, cross = 0 }
			table.insert(lines, line)
		end
		line.main += main + (if #line.items > 0 then gap else 0)
		line.cross = math.max(line.cross, cross)
		table.insert(line.items, entry.node)
		measured[entry.node] = { cw, ch, childScale }
	end
	local totalMain, totalCross = 0, 0
	for index, line in lines do
		totalMain = math.max(totalMain, line.main)
		totalCross += line.cross + (if index > 1 then gap else 0)
	end
	if place then
		local mainAlign = if horizontal then layout.HorizontalAlignment.Name else layout.VerticalAlignment.Name
		local crossAlign = if horizontal then layout.VerticalAlignment.Name else layout.HorizontalAlignment.Name
		local crossLimit = if horizontal then h else w
		local crossCursor = if crossAlign == "Center" then (crossLimit - totalCross) / 2 elseif crossAlign == "Bottom" or crossAlign == "Right" then crossLimit - totalCross else 0
		for _, line in lines do
			-- UIFlexItem Fill: share the leftover space.
			local fillers, extra = {}, 0
			for _, child in line.items do
				local flex = childOf(child, "UIFlexItem")
				if flex and (flex.FlexMode.Name == "Fill" or flex.FlexMode.Name == "Grow") then
					table.insert(fillers, child)
				end
			end
			if #fillers > 0 then
				extra = math.max(0, limit - line.main) / #fillers
			end
			local used = if #fillers > 0 then math.max(limit, line.main) else line.main
			local cursor = if mainAlign == "Center" then (limit - used) / 2 elseif mainAlign == "Right" or mainAlign == "Bottom" then limit - used else 0
			for _, child in line.items do
				local cw, ch, childScale = measured[child][1], measured[child][2], measured[child][3]
				if table.find(fillers, child) then
					if horizontal then
						cw += extra
					else
						ch += extra
					end
				end
				local cross = if horizontal then ch else cw
				local crossOffset = if crossAlign == "Center" then (line.cross - cross) / 2 elseif crossAlign == "Bottom" or crossAlign == "Right" then line.cross - cross else 0
				if #lines == 1 then
					crossOffset = if crossAlign == "Center" then (crossLimit - cross) / 2 elseif crossAlign == "Bottom" or crossAlign == "Right" then crossLimit - cross else 0
					if horizontal then
						place(child, cursor, crossOffset, cw, ch, childScale)
					else
						place(child, crossOffset, cursor, cw, ch, childScale)
					end
				elseif horizontal then
					place(child, cursor, crossCursor + crossOffset, cw, ch, childScale)
				else
					place(child, crossCursor + crossOffset, cursor, cw, ch, childScale)
				end
				cursor += (if horizontal then cw else ch) + gap
			end
			crossCursor += line.cross + gap
		end
	end
	if horizontal then
		return totalMain, totalCross
	end
	return totalCross, totalMain
end

function placeChildren(node, x, y, w, h, scale, map)
	local rect = { x = x, y = y, w = w, h = h, scale = scale }
	map[node] = rect
	local originX, originY, boxW, boxH = x, y, w, h
	local l, t, r, b = paddingOf(node, w, h, scale)
	originX += l
	originY += t
	boxW -= l + r
	boxH -= t + b

	if node.__c.name == "ScrollingFrame" then
		local canvas = node.CanvasSize
		local canvasW = math.max(w, canvas.X.Scale * w + canvas.X.Offset * scale)
		local canvasH = math.max(h, canvas.Y.Scale * h + canvas.Y.Offset * scale)
		local automatic = node.AutomaticCanvasSize.Name
		if automatic ~= "None" then
			local layout = childOf(node, "UIListLayout") or childOf(node, "UIGridLayout")
			local contentW, contentH = 0, 0
			if layout then
				contentW, contentH = Layout.flow(node, layout, boxW, boxH, scale, nil)
			else
				for _, entry in guiChildren(node) do
					local cw, ch = measureNode(entry.node, boxW, boxH, scale)
					contentW = math.max(contentW, entry.node.Position.X.Offset * scale + cw)
					contentH = math.max(contentH, entry.node.Position.Y.Offset * scale + ch)
				end
			end
			if automatic ~= "Y" then
				canvasW = math.max(canvasW, contentW + l + r)
			end
			if automatic ~= "X" then
				canvasH = math.max(canvasH, contentH + t + b)
			end
		end
		rect.canvasW, rect.canvasH = canvasW, canvasH
		originX -= node.CanvasPosition.X
		originY -= node.CanvasPosition.Y
		if automatic == "None" then
			boxW = canvasW - l - r
			boxH = canvasH - t - b
		end
	end

	local layout = childOf(node, "UIListLayout") or childOf(node, "UIGridLayout")
	if layout then
		local contentW, contentH = Layout.flow(node, layout, boxW, boxH, scale, function(child, cx, cy, cw, ch, childScale)
			placeChildren(child, originX + cx, originY + cy, cw, ch, childScale, map)
		end)
		map[layout] = { w = contentW, h = contentH }
		-- Invisible children still get a rect so AbsoluteSize never errors.
		for _, entry in guiChildren(node) do
			if not map[entry.node] then
				local cw, ch, childScale = measureNode(entry.node, boxW, boxH, scale)
				placeChildren(entry.node, originX, originY, cw, ch, childScale, map)
			end
		end
		return
	end
	for _, entry in guiChildren(node) do
		local child = entry.node
		local cw, ch, childScale = measureNode(child, boxW, boxH, scale)
		local position, anchor = child.Position, child.AnchorPoint
		local cx = originX + position.X.Scale * boxW + position.X.Offset * scale - anchor.X * cw
		local cy = originY + position.Y.Scale * boxH + position.Y.Offset * scale - anchor.Y * ch
		placeChildren(child, cx, cy, cw, ch, childScale, map)
	end
end

local caches = setmetatable({}, { __mode = "k" })

local function rootOf(node)
	local walk = node
	while walk do
		if walk.__c.ancestors.LayerCollector then
			return walk
		end
		walk = rawget(walk, "__parent")
	end
	return nil
end

function Layout.solve(root)
	local viewport = Layout.viewportFor(root)
	local w, h = viewport.X, viewport.Y
	local x, y = 0, 0
	if root.__c.name == "BillboardGui" then
		w, h = root.Size.X.Offset + root.Size.X.Scale * 60, root.Size.Y.Offset + root.Size.Y.Scale * 60
	elseif root.__c.name == "SurfaceGui" then
		w, h = root.CanvasSize.X, root.CanvasSize.Y
	elseif root.__c.name == "ScreenGui" and not root.IgnoreGuiInset and root.ScreenInsets.Name ~= "None" and root.ScreenInsets.Name ~= "DeviceSafeInsets" then
		y = Layout.TopInset
		h -= Layout.TopInset
	end
	local notch = Layout.notches[rawget(root, "__dm")]
	if notch and root.__c.name == "ScreenGui" and root.ScreenInsets.Name ~= "None" then
		x += notch
		w -= notch * 2
		h -= notch * 0.45
	end
	local scale = childOf(root, "UIScale")
	local map = {}
	placeChildren(root, x, y, w, h, if scale then scale.Scale else 1, map)
	return map
end

Layout.TopInset = 58
Layout.viewports = setmetatable({}, { __mode = "k" })
Layout.notches = setmetatable({}, { __mode = "k" }) -- width of the rounded edge of a phone

function Layout.viewportFor(root)
	local dm = rawget(root, "__dm")
	return dm and Layout.viewports[dm] or Vector2.new(1920, 1080)
end

local function rectOf(node)
	local root = rootOf(node)
	if not root then
		-- Unparented GUI: only offsets can be resolved.
		if node.__c.ancestors.GuiObject then
			return { x = 0, y = 0, w = node.Size.X.Offset, h = node.Size.Y.Offset, scale = 1 }
		end
		return nil
	end
	local cache = caches[root]
	if not cache or cache.frame ~= Scheduler.frame or not cache.map[node] then
		cache = { frame = Scheduler.frame, map = Layout.solve(root) }
		caches[root] = cache
	end
	return cache.map[node]
end
Layout.rectOf = rectOf

-- Something changed within this frame: measure again.
function Layout.forget(node)
	local root = rootOf(node)
	if root then
		caches[root] = nil
	end
end

function Layout.sizeOf(node)
	local rect = rectOf(node)
	return if rect then Vector2.new(rect.w, rect.h) else Vector2.zero
end

-- Like the engine, screen positions are counted from below the top bar.
function Layout.positionOf(node)
	local rect = rectOf(node)
	local root = rootOf(node)
	local inset = if root and root.__c.name == "ScreenGui" then Layout.TopInset else 0
	return if rect then Vector2.new(rect.x, rect.y - inset) else Vector2.zero
end

function Layout.canvasOf(node)
	local rect = rectOf(node)
	return if rect then Vector2.new(rect.canvasW or rect.w, rect.canvasH or rect.h) else Vector2.zero
end

function Layout.contentSizeOf(layoutNode)
	local parent = rawget(layoutNode, "__parent")
	if not parent then
		return Vector2.zero
	end
	rectOf(parent)
	local root = rootOf(parent)
	local cache = root and caches[root]
	local rect = cache and cache.map[layoutNode]
	return if rect then Vector2.new(rect.w, rect.h) else Vector2.zero
end

function Layout.textBounds(node)
	local rect = rectOf(node)
	local scale = rect and rect.scale or 1
	local width, height = Layout.measure(
		plain(node),
		node.TextSize * scale,
		familyOf(node),
		if node.TextWrapped and rect then rect.w else nil,
		node.LineHeight
	)
	return Vector2.new(width, height)
end

Layout.childOf = childOf
Layout.plain = plain
Layout.familyOf = familyOf

return Layout
