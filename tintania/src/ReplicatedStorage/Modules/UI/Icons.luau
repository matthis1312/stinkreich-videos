--!nonstrict
--[[
	Icons
	Icons drawn with a pen (Path2D), so the game needs no image assets and every icon is
	sharp at any size. Each icon is a short string in a 24 x 24 grid:

		M x y    start a new line        L x y    line to
		C x1 y1 x2 y2 x y   curve to     Q x1 y1 x y   simple curve to
		H x / V y  horizontal, vertical  Z        close the line
		O cx cy r  circle                D cx cy r  filled dot

	Curves are flattened here; the result is cached per icon.
]]

local Icons = {}

local PATHS: { [string]: string } = {
	Close = "M6 6L18 18M18 6L6 18",
	Check = "M5 12.5L10 17.5L19 7",
	Right = "M9 5L16 12L9 19",
	Left = "M15 5L8 12L15 19",
	Up = "M5 15L12 8L19 15",
	Down = "M5 9L12 16L19 9",
	Plus = "M12 5V19M5 12H19",
	Minus = "M5 12H19",
	Lock = "M6 11H18V20H6ZM8.5 11V8C8.5 3.4 15.5 3.4 15.5 8V11",
	Spark = "M12 3Q12.6 11.4 21 12Q12.6 12.6 12 21Q11.4 12.6 3 12Q11.4 11.4 12 3Z",
	Gear = "O12 12 3.4M12 2.5V5.6M12 18.4V21.5M2.5 12H5.6M18.4 12H21.5M5.3 5.3L7.5 7.5M16.5 16.5L18.7 18.7M18.7 5.3L16.5 7.5M7.5 16.5L5.3 18.7O12 12 7",
	Map = "M3 6L9 4L15 6L21 4V18L15 20L9 18L3 20ZM9 4V18M15 6V20",
	Sound = "M4 9.5H7.5L12 5.5V18.5L7.5 14.5H4ZM15 9C16.6 10.6 16.6 13.4 15 15M17.5 6.5C20.6 9.4 20.6 14.6 17.5 17.5",
	Info = "O12 12 9M12 11V17D12 7.6 1",
	Target = "O12 12 7.5M12 2V6M12 18V22M2 12H6M18 12H22D12 12 1.4",
	Drop = "M12 3C15 8 18 11.2 18 15C18 18.6 15.3 21 12 21C8.7 21 6 18.6 6 15C6 11.2 9 8 12 3ZM9.3 15.5C9.5 17 10.5 18 12 18.2",
	Heart = "M12 20.5C5 15.5 3 11.8 3 8.6C3 3.6 9.6 2.6 12 7.2C14.4 2.6 21 3.6 21 8.6C21 11.8 19 15.5 12 20.5Z",
	Crown = "M4 18.5L2.8 7.5L8.4 12L12 4.5L15.6 12L21.2 7.5L20 18.5ZM4.5 21.2H19.5",
	Step = "M5 19C9 16.5 10 11 8.5 5M10.5 20C15 17 16.5 11 14.5 4M16.5 18.5C20 15.5 20.8 11 19.5 6.5",
	Stars = "M17 2.5Q17.4 6.6 21.5 7Q17.4 7.4 17 11.5Q16.6 7.4 12.5 7Q16.6 6.6 17 2.5ZM7.5 9.5Q7.8 13.2 11.5 13.5Q7.8 13.8 7.5 17.5Q7.2 13.8 3.5 13.5Q7.2 13.2 7.5 9.5ZM16 15Q16.2 17.8 19 18Q16.2 18.2 16 21Q15.8 18.2 13 18Q15.8 17.8 16 15Z",
	Shop = "M4 9L5.5 4H18.5L20 9C20 12 16 12 16 9C16 12 12 12 12 9C12 12 8 12 8 9C8 12 4 12 4 9ZM5.5 12V20.5H18.5V12M10 20.5V15.5H14V20.5",
	Key = "O8 8 4.2M11 11L20 20M16 16L18.5 13.5M18.5 18.5L21 16",
	Bell = "M12 2.8V5M5.5 17.5C7.4 15.6 7.3 13 7.3 11C7.3 7.4 9.4 5 12 5C14.6 5 16.7 7.4 16.7 11C16.7 13 16.6 15.6 18.5 17.5ZM10 20.3H14",
	Friends = "O8.5 8 3.2M2.5 19.5C2.8 14.8 5.5 13.4 8.5 13.4C11.5 13.4 14.2 14.8 14.5 19.5M14.5 5.2C18.6 4.4 19.2 10.4 15.4 11M17 13.8C19.6 14.4 21.3 16.4 21.5 19.5",
	Brush = "M20.5 3.5C16 5.5 11.5 9.5 9 13L11.5 15.3C15 12.8 18.8 8.2 20.5 3.5ZM8.2 13.9C5.4 13.7 5.6 17.6 3 18.6C5.6 21 11.6 20.4 10.8 16.2",
	Sun = "D12 12 4.6M12 2.2V4.6M12 19.4V21.8M2.2 12H4.6M19.4 12H21.8M5.1 5.1L6.8 6.8M17.2 17.2L18.9 18.9M18.9 5.1L17.2 6.8M6.8 17.2L5.1 18.9",
	Rays = "M12 1.8L14.6 7.2L20.2 3.8L16.8 9.4L22.2 12L16.8 14.6L20.2 20.2L14.6 16.8L12 22.2L9.4 16.8L3.8 20.2L7.2 14.6L1.8 12L7.2 9.4L3.8 3.8L9.4 7.2Z",
	Book = "M12 6.5C10 4.6 7 4 4 5V18.5C7 17.6 10 18.2 12 20C14 18.2 17 17.6 20 18.5V5C17 4 14 4.6 12 6.5ZM12 6.5V20",
	Tasks = "M5 4H19V21H5ZM9 2.6H15V5.6H9ZM8 10L9.5 11.5L12 9M14 10.5H16.5M8 16L9.5 17.5L12 15M14 16.5H16.5",
	Blot = "M12 3C13.4 7 18.5 9 18.5 14.4C18.5 18.4 15.6 21 12 21C8.4 21 5.5 18.4 5.5 14.4C5.5 9 10.6 7 12 3ZD9.6 14 1.3D14.4 14 1.3M10 17.4C11 18.3 13 18.3 14 17.4",
	Flower = "D12 12 2.2O12 6.4 3O17.3 10.3 3O15.3 16.5 3O8.7 16.5 3O6.7 10.3 3",
	Page = "M6 3H15L19 7V21H6ZM15 3V7H19M9 12H16M9 15.5H16M9 8.5H12",
	Rainbow = "M2.5 18C2.5 5.5 21.5 5.5 21.5 18M6 18C6 10 18 10 18 18M9.5 18C9.5 14.5 14.5 14.5 14.5 18",
	Tintling = "M5 14C5 9 8 6.5 12 6.5C16 6.5 19 9 19 14C19 18.5 16 20.5 12 20.5C8 20.5 5 18.5 5 14ZM7.5 8L6.4 4L10 6.8M16.5 8L17.6 4L14 6.8D9.6 13 1.2D14.4 13 1.2M10.6 16C11.4 16.7 12.6 16.7 13.4 16",
	Parasol = "M3 12C3 7 7 3.6 12 3.6C17 3.6 21 7 21 12C19.4 10.4 17.4 10.4 16 12C14.6 10.4 13.4 10.4 12 12C10.6 10.4 9.4 10.4 8 12C6.6 10.4 4.6 10.4 3 12ZM12 12V18.5C12 21.4 8.4 21.4 8.4 18.8",
	Hat = "M2.5 17.5C7 20 17 20 21.5 17.5M6.5 18V10C6.5 5 17.5 5 17.5 10V18M6.6 13.8C10 15.4 14 15.4 17.4 13.8",
	Pot = "M6 7.5H18L17 20H7ZM5 4.5H19V7.5H5ZM8 12C10 10.6 11 13.4 12.6 12C14 10.8 15 12.8 16 12",
	Talk = "M4 5H20V16H12.5L8 20.5V16H4ZM8 9H16M8 12.2H13",
	Clock = "O12 12 8.6M12 7V12L15.4 14",
	Plane = "M21.5 3L2.5 11L9 13.6L11.6 20.5ZM21.5 3L9 13.6",
	Star = "M12 3L14.7 8.9L21 9.6L16.3 14L17.6 20.4L12 17.2L6.4 20.4L7.7 14L3 9.6L9.3 8.9Z",
}
Icons.Paths = PATHS

type Shape = { Points: { Vector2 }, Closed: boolean }
type Parsed = { Lines: { Shape }, Dots: { { X: number, Y: number, R: number } } }

local cache: { [string]: Parsed } = {}

local STEPS = 7
local function cubic(list: { Vector2 }, a: Vector2, b: Vector2, c: Vector2, d: Vector2)
	for index = 1, STEPS do
		local t = index / STEPS
		local u = 1 - t
		table.insert(list, a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t))
	end
end

function Icons.parse(name: string): Parsed
	local found = cache[name]
	if found then
		return found
	end
	local source = PATHS[name] or PATHS.Info
	local result: Parsed = { Lines = {}, Dots = {} }
	local line: Shape? = nil
	local at = Vector2.zero
	for command, rest in string.gmatch(source, "(%a)([^%a]*)") do
		local n: { number } = {}
		for value in string.gmatch(rest, "%-?[%d%.]+") do
			table.insert(n, tonumber(value) or 0)
		end
		if command == "M" then
			at = Vector2.new(n[1], n[2])
			line = { Points = { at }, Closed = false }
			table.insert(result.Lines, line :: Shape)
		elseif command == "O" then
			local points = {}
			for index = 0, 23 do
				local angle = index / 24 * math.pi * 2
				table.insert(points, Vector2.new(n[1] + math.cos(angle) * n[3], n[2] + math.sin(angle) * n[3]))
			end
			table.insert(result.Lines, { Points = points, Closed = true })
		elseif command == "D" then
			table.insert(result.Dots, { X = n[1], Y = n[2], R = n[3] })
		elseif line then
			local points = line.Points
			if command == "Z" then
				line.Closed = true
				at = points[1]
			elseif command == "C" then
				local goal = Vector2.new(n[5], n[6])
				cubic(points, at, Vector2.new(n[1], n[2]), Vector2.new(n[3], n[4]), goal)
				at = goal
			elseif command == "Q" then
				local control, goal = Vector2.new(n[1], n[2]), Vector2.new(n[3], n[4])
				cubic(points, at, at:Lerp(control, 2 / 3), goal:Lerp(control, 2 / 3), goal)
				at = goal
			else
				at = if command == "H" then Vector2.new(n[1], at.Y) elseif command == "V" then Vector2.new(at.X, n[1]) else Vector2.new(n[1], n[2])
				table.insert(points, at)
			end
		end
	end
	cache[name] = result
	return result
end

function Icons.exists(name: string): boolean
	return PATHS[name] ~= nil
end

export type Icon = {
	Frame: Frame,
	Name: string,
	SetColor: (Icon, Color3) -> (),
	Set: (Icon, string) -> (),
}

--[[
	Draws an icon into a square frame. `thickness` is measured on the 24-unit grid, so lines
	keep their weight relative to the icon at every size.
]]
function Icons.new(parent: Instance, name: string, size: number, color: Color3, thickness: number?): Icon
	local frame = Instance.new("Frame")
	frame.Name = "Icon"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(size, size)
	local weight = (thickness or 1.7) * size / 24
	local parts: { any } = {}
	local icon: any = { Frame = frame, Name = "", Color = color }

	function icon:Set(nextName: string)
		if icon.Name == nextName then
			return
		end
		icon.Name = nextName
		for _, part in parts do
			part:Destroy()
		end
		table.clear(parts)
		local data = Icons.parse(nextName)
		for _, shape in data.Lines do
			local ok, path = pcall(function()
				local path = Instance.new("Path2D")
				path.Thickness = weight
				path.Color3 = icon.Color
				path.Closed = shape.Closed
				local points = {}
				for _, point in shape.Points do
					table.insert(points, Path2DControlPoint.new(UDim2.fromScale(point.X / 24, point.Y / 24)))
				end
				path:SetControlPoints(points)
				path.Parent = frame
				return path
			end)
			if ok then
				table.insert(parts, path)
			end
		end
		for _, dot in data.Dots do
			local item = Instance.new("Frame")
			item.Name = "Dot"
			item.AnchorPoint = Vector2.new(0.5, 0.5)
			item.Position = UDim2.fromScale(dot.X / 24, dot.Y / 24)
			item.Size = UDim2.fromScale(dot.R / 12, dot.R / 12)
			item.BorderSizePixel = 0
			item.BackgroundColor3 = icon.Color
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = item
			item.Parent = frame
			table.insert(parts, item)
		end
	end

	function icon:SetColor(value: Color3)
		if icon.Color == value then
			return
		end
		icon.Color = value
		for _, part in parts do
			if part:IsA("Frame") then
				part.BackgroundColor3 = value
			else
				part.Color3 = value
			end
		end
	end

	icon:Set(name)
	frame.Parent = parent
	return icon
end

return Icons
