--!nonstrict
--[[
	Icons
	Line icons drawn with Path2D, so the game needs no image assets and every icon is sharp
	at any size. Each icon is a short string in a 24 x 24 grid:

		M x y    start a new line        L x y    line to
		C x1 y1 x2 y2 x y   curve to     Q x1 y1 x y   simple curve to
		H x / V y  horizontal, vertical  Z        close the line
		O cx cy r  circle                D cx cy r  filled dot

	Curves are flattened here; the result is cached per icon.
]]

local Icons = {}

local PATHS: { [string]: string } = {
	-- Interface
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
	Journal = "M12 6.5C10 4.6 7 4 4 5V18.5C7 17.6 10 18.2 12 20C14 18.2 17 17.6 20 18.5V5C17 4 14 4.6 12 6.5ZM12 6.5V20",
	Skills = "M4.5 18.5L9.5 9L15 14L19.5 5D4.5 18.5 1.7D9.5 9 1.7D15 14 1.7D19.5 5 1.7",
	Person = "O12 7.5 3.8M4.5 20.5C4.8 15 8 13.6 12 13.6C16 13.6 19.2 15 19.5 20.5",
	Party = "O8.5 8 3.2M2.5 19.5C2.8 14.8 5.5 13.4 8.5 13.4C11.5 13.4 14.2 14.8 14.5 19.5M14.5 5.2C18.6 4.4 19.2 10.4 15.4 11M17 13.8C19.6 14.4 21.3 16.4 21.5 19.5",
	Bag = "M5 8H19L20 21H4ZM8.5 8C8.5 2.5 15.5 2.5 15.5 8",
	Sound = "M4 9.5H7.5L12 5.5V18.5L7.5 14.5H4ZM15 9C16.6 10.6 16.6 13.4 15 15M17.5 6.5C20.6 9.4 20.6 14.6 17.5 17.5",
	Screen = "M3 5H21V16.5H3ZM9 20H15M12 16.5V20",
	Controls = "M7 8H17C21 8 22.5 18.5 19.5 18.5C17.5 18.5 16.8 15.5 15 15.5H9C7.2 15.5 6.5 18.5 4.5 18.5C1.5 18.5 3 8 7 8ZM8.5 10.2V13M7.1 11.6H9.9D15.5 11 0.9D17.3 12.6 0.9",
	Eye = "M2.5 12C6.5 5.5 17.5 5.5 21.5 12C17.5 18.5 6.5 18.5 2.5 12ZO12 12 3",
	Info = "O12 12 9M12 11V17D12 7.6 1",
	Target = "O12 12 7.5M12 2V6M12 18V22M2 12H6M18 12H22D12 12 1.4",
	Dodge = "M4.5 5L11.5 12L4.5 19M12.5 5L19.5 12L12.5 19",
	Pointer = "M12 2.5L19.5 20.5L12 16.2L4.5 20.5Z",
	Hourglass = "M6 3H18M6 21H18M7 3C7 9 11 10 12 12C13 10 17 9 17 3M7 21C7 15 11 14 12 12C13 14 17 15 17 21",
	-- Goods
	Flask = "M9.5 3H14.5M10.5 3V8.5L6 16.5C4.8 19 6 21 8 21H16C18 21 19.2 19 18 16.5L13.5 8.5V3M7.6 14.5H16.4",
	Coin = "O12 12 8.5M12 7.5L15.5 12L12 16.5L8.5 12Z",
	Shard = "M12 2.5L17 9L12 21.5L7 9ZM7 9H17M12 2.5L10.4 9L12 21.5",
	Ingot = "M8 9H16L20 17H4ZM8 9L9.5 13H14.5L16 9M9.5 13L7.5 17M14.5 13L16.5 17",
	Feather = "M4.5 20.5C6 11.5 11 4.5 20 3.5C19.5 12.5 13.5 17 7.3 16.4M4.5 20.5L13.5 10.5",
	Drop = "M12 3C15 8 18 11.2 18 15C18 18.6 15.3 21 12 21C8.7 21 6 18.6 6 15C6 11.2 9 8 12 3ZM9.3 15.5C9.5 17 10.5 18 12 18.2",
	Crystal = "M9 21L5 12L9 4L13 12ZM9 4V21M13 21H9M14 9.5L16.5 7L20 13L16.5 21H13M13 13.5L16.5 21",
	Essence = "M12 12C12 9 16 9 16 12.5C16 17 8 17 8 11.5C8 5 19.5 5 19.5 12.5C19.5 21 4.5 21 4.5 11C4.5 6 8 3 12 3",
	Key = "O8 8 4.2M11 11L20 20M16 16L18.5 13.5M18.5 18.5L21 16",
	Bell = "M12 2.8V5M5.5 17.5C7.4 15.6 7.3 13 7.3 11C7.3 7.4 9.4 5 12 5C14.6 5 16.7 7.4 16.7 11C16.7 13 16.6 15.6 18.5 17.5ZM10 20.3H14",
	Heart = "M12 20.5C5 15.5 3 11.8 3 8.6C3 3.6 9.6 2.6 12 7.2C14.4 2.6 21 3.6 21 8.6C21 11.8 19 15.5 12 20.5Z",
	Fang = "M6 4C10 6 14 6 18 4C18.6 11 15.5 17.5 10.5 21C11 16.5 10.5 13 8.5 10.5C7 8.6 6 6.6 6 4Z",
	Locket = "M4 3C6 8 9 9.5 12 9.5C15 9.5 18 8 20 3O12 15.5 6M12 12.5L14.5 15.5L12 18.5L9.5 15.5Z",
	Lantern = "M9 3.5H15M12 3.5V6M8 6H16L18 9V17L16 20H8L6 17V9ZM12 10C14.4 12.6 14 15.8 12 16.2C10 15.8 9.6 12.6 12 10Z",
	Crown = "M4 18.5L2.8 7.5L8.4 12L12 4.5L15.6 12L21.2 7.5L20 18.5ZM4.5 21.2H19.5",
	Armor = "M7.5 3.5L10 6C11 7 13 7 14 6L16.5 3.5L21.5 7.5L18.5 11.5V20.5H5.5V11.5L2.5 7.5ZM12 7V20.5M5.5 14.5H18.5",
	Relic = "O12 14.5 6.2M9 9.3L12 3L15 9.3M12 11.5L14.2 14.5L12 17.5L9.8 14.5Z",
	-- Weapons
	Sword = "M20.5 3.5L19.5 7.5L10.5 16.5L7.5 13.5L16.5 4.5ZM5.5 11.5L12.5 18.5M9 15L4 20M4.8 17.4L6.6 19.2",
	Greatsword = "M21.5 2.5L20.5 8L11 17.5L6.5 13L16 3.5ZM13.5 10.5L18.5 5.5M4.5 11.5L12.5 19.5M8.5 15.5L3.5 20.5",
	Daggers = "M4 4L5 7.5L10.5 13L13 10.5L7.5 5ZM8.5 14.5L14.5 8.5M12 12L16.5 16.5M20 4L19 7.5L15.5 11M12 14.5L7.5 19M15 9L18 12",
	Staff = "M5 21L14.5 9.5O17 6 3.6M12 9L10.5 5M15 12.5L19.5 12.5D17 6 1.2",
	DualBlades = "M3.5 3.5L5 8.5L14.5 18M20.5 3.5L19 8.5L9.5 18M11.5 20.5L17.5 14.5M12.5 20.5L6.5 14.5M15 18.5L18 21.5M9 18.5L6 21.5",
	-- Places
	Waystone = "M10 3L12 2L14 3V19H10ZM12 6V15M5 11C5 17 19 17 19 11M7 21.5H17",
	Chest = "M4 10.5C4 5 20 5 20 10.5V19H4ZM4 11.5H20M10.5 10V14H13.5V10",
	Echo = "D12 12 1.8M8.5 8.5C6.6 10.4 6.6 13.6 8.5 15.5M15.5 8.5C17.4 10.4 17.4 13.6 15.5 15.5M5.5 5.5C2 9 2 15 5.5 18.5M18.5 5.5C22 9 22 15 18.5 18.5",
	Flame = "M12 3C13 7.5 18 9.5 18 14.8C18 18.5 15.4 21 12 21C8.6 21 6 18.5 6 14.8C6 12 7.6 10.6 8.4 8.6C9.4 10 9.8 10.6 10.4 12.4C12 10 12.6 6.5 12 3Z",
	Landmark = "M6 21V9L12 3.5L18 9V21ZM10 21V15.5C10 13 14 13 14 15.5V21M4 21.5H20",
	Quest = "M12 2.5L21.5 12L12 21.5L2.5 12ZM12 7.5V13D12 16.3 1",
	Boss = "M12 3C7 3 4.5 6.5 4.5 10.5C4.5 13.5 6 14.8 7.5 15.8V19.5H16.5V15.8C18 14.8 19.5 13.5 19.5 10.5C19.5 6.5 17 3 12 3ZM10.5 19.5V17M13.5 19.5V17D9 10.8 1.7D15 10.8 1.7M12 13L11 15H13Z",
	Camp = "M3 20L12 5L21 20ZM12 5V20M12 12L8 20M12 12L16 20M10.5 3L12 5L13.5 3",
	Shop = "M4 9L5.5 4H18.5L20 9C20 12 16 12 16 9C16 12 12 12 12 9C12 12 8 12 8 9C8 12 4 12 4 9ZM5.5 12V20.5H18.5V12M10 20.5V15.5H14V20.5",
	Anvil = "M3 8H8V6H20.5C20 9.5 17.5 11 14.5 11.5V15L17.5 19.5H7L10 15V12C6 12 3.5 11 3 8Z",
	Cave = "M2.5 20C3 10 7.5 4.5 12 4.5C16.5 4.5 21 10 21.5 20ZM8 20C8 15 9.5 12 12 12C14.5 12 16 15 16 20",
	-- Shadow
	Step = "M5 19C9 16.5 10 11 8.5 5M10.5 20C15 17 16.5 11 14.5 4M16.5 18.5C20 15.5 20.8 11 19.5 6.5",
	Crescent = "M5 3.5C15.5 4 21 10.5 18.5 21C17 13.5 12.5 8 5 3.5ZM3.5 9.5C9 11 12 14.5 13 20",
	Phantoms = "M12 2.5L13.5 6V17H10.5V6ZM8.5 17H15.5M12 17V21M5 6L6.2 9L5.5 18.5M19 6L17.8 9L18.5 18.5M3.5 18L7.5 18.6M16.5 18.6L20.5 18",
	Eclipse = "D12 12 5.2O12 12 6.8M12 1.8V3.6M12 20.4V22.2M1.8 12H3.6M20.4 12H22.2M4.8 4.8L6 6M18 18L19.2 19.2M19.2 4.8L18 6M6 18L4.8 19.2",
	-- Flame
	Wave = "M2.5 14C5 6.5 8 7 8.8 11.5C10 5 13.5 4 14.6 9.5C16 6 19.5 7 21.5 14M2.5 19.5C5.5 14 8.5 20 12 16.5C15.5 13 18.5 18.5 21.5 15.5",
	Meteor = "O8.5 15.5 5M12.5 11L20.5 3M14.5 14L21.5 8.5M10 9L15.5 2.5M6.5 15.5L8.5 13.5L10.5 15.5L8.5 17.5Z",
	Ring = "O12 12 4.6M12 2.5C13.5 4 13.5 5.5 12 7C10.5 5.5 10.5 4 12 2.5ZM12 21.5C13.5 20 13.5 18.5 12 17C10.5 18.5 10.5 20 12 21.5ZM2.5 12C4 10.5 5.5 10.5 7 12C5.5 13.5 4 13.5 2.5 12ZM21.5 12C20 10.5 18.5 10.5 17 12C18.5 13.5 20 13.5 21.5 12Z",
	Phoenix = "M12 9C10.5 4.5 6 3 1.8 4C2.6 10.5 7 13.5 12 13.5C17 13.5 21.4 10.5 22.2 4C18 3 13.5 4.5 12 9ZM12 13.5V21.5M12 15.5L8 20.5M12 15.5L16 20.5M12 9V6.5",
	-- Lightning
	Dash = "M15.5 2.5L8.5 12.5H13L10.5 21.5L19.5 10H14.5L17.5 2.5ZM2 7.5H7.5M1.5 12H5.5M2.5 16.5H7",
	Spear = "M3 21L16 8M14.5 4.5L21.5 2.5L19.5 9.5L16.8 7.2ZM6.5 10.5L9.5 11.5L9 15L12.5 15.5L13.5 18.5",
	Storm = "M6.5 12C2.5 12 2.5 7 6.5 7C7.5 2.5 15 2.5 16 6.5C21 6 21.5 12 17.5 12ZM9.5 12L7 17H10L8 21.5M15.5 12L13 17H16L14 21.5",
	Corona = "M3.5 18.5V11L7.5 14L9 5.5L12 11.5L15 5.5L16.5 14L20.5 11V18.5ZM5.5 21.5H18.5D12 15.5 1.3",
	-- Arcane
	Burst = "M12 8.5L15.5 12L12 15.5L8.5 12ZM12 2V5.5M12 18.5V22M2 12H5.5M18.5 12H22M5 5L7.5 7.5M16.5 16.5L19 19M19 5L16.5 7.5M7.5 16.5L5 19",
	Shield = "M12 2.5L20 5.5V11.5C20 17 16.5 20 12 21.8C7.5 20 4 17 4 11.5V5.5ZM12 7.5L15.2 11.5L12 16.5L8.8 11.5Z",
	Pulse = "D12 17 2M7.5 14.5C9.5 11.5 14.5 11.5 16.5 14.5M4.8 11C8 6.2 16 6.2 19.2 11M2.2 7.5C7 1.4 17 1.4 21.8 7.5",
	Stars = "M17 2.5Q17.4 6.6 21.5 7Q17.4 7.4 17 11.5Q16.6 7.4 12.5 7Q16.6 6.6 17 2.5ZM7.5 9.5Q7.8 13.2 11.5 13.5Q7.8 13.8 7.5 17.5Q7.2 13.8 3.5 13.5Q7.2 13.2 7.5 9.5ZM16 15Q16.2 17.8 19 18Q16.2 18.2 16 21Q15.8 18.2 13 18Q15.8 17.8 16 15Z",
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
