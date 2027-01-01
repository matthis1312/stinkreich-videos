--!nonstrict
--[[
	Relief
	Draws the lay of the land for the map. There is no picture of the world to show, so it is
	drawn from the same field the terrain is built from: a soft shaded ground made of rows of
	gradients, and on top of it contour lines, rivers and roads as curves, which stay sharp
	however close one looks. Takes a moment the first time, spread over many frames, and is
	kept afterwards.

	Places the player has not been to yet stay dark.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Relief = {}

local rgb = Color3.fromRGB
local clamp = math.clamp

Relief.Width = WorldLayout.HalfExtentX * 2
Relief.Height = WorldLayout.MaxZ - WorldLayout.MinZ

local STEPS = 19 -- color stops per strip; the engine allows twenty
local BUDGET = 0.003 -- seconds of work per frame
local CONTOURS = { 26, 48, 74, 104, 140, 182, 232, 290 }
local MAX_POINTS = 120 -- control points per curve

local TINTS = {
	FallenKingdom = { Low = rgb(26, 24, 44), High = rgb(78, 72, 108), Line = rgb(118, 108, 164) },
	CelestialForest = { Low = rgb(14, 38, 44), High = rgb(44, 80, 86), Line = rgb(84, 156, 158) },
	VoidLands = { Low = rgb(36, 15, 48), High = rgb(74, 40, 92), Line = rgb(156, 92, 190) },
}
local WATER = rgb(62, 104, 178)
local STONE = rgb(168, 160, 204)
local CRACK = rgb(170, 70, 235)
local ROAD = rgb(196, 172, 150)
local DARK = rgb(9, 7, 15)
Relief.Dark = DARK

local cache: any = nil
local grid: any = nil

-- World position -> 0..1 on the map
function Relief.project(position: Vector3): Vector2
	return Vector2.new((position.X + WorldLayout.HalfExtentX) / Relief.Width, (position.Z - WorldLayout.MinZ) / Relief.Height)
end

local function smooth(from: number, to: number, x: number): number
	local t = clamp((x - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- How much of each region there is at x: the mountains between them are the border
local function shares(x: number): (number, number)
	return smooth(-530, -690, x), smooth(530, 690, x)
end

-- The land sinks into darkness towards the rim of the map
local function rim(x: number, z: number): number
	local sideways = smooth(WorldLayout.HalfExtentX, WorldLayout.HalfExtentX - 260, math.abs(x))
	local across = math.min(smooth(WorldLayout.MinZ, WorldLayout.MinZ + 240, z), smooth(WorldLayout.MaxZ, WorldLayout.MaxZ - 170, z))
	return sideways * across
end

local function colorAt(column: number, row: number, light: { [string]: number }): Color3
	local heights, columns, rows = grid.Heights, grid.Columns, grid.Rows
	local h = heights[row][column]
	local x = -WorldLayout.HalfExtentX + (column - 1) * grid.StepX
	local z = WorldLayout.MinZ + (row - 1) * grid.StepZ
	local west, east = shares(x)
	local kingdom, forest, void = TINTS.FallenKingdom, TINTS.CelestialForest, TINTS.VoidLands
	local lift = clamp((h - 10) / 250, 0, 1)
	local base = kingdom.Low:Lerp(forest.Low, west):Lerp(void.Low, east):Lerp(kingdom.High:Lerp(forest.High, west):Lerp(void.High, east), lift ^ 1.15)
	-- Light from the north-west
	local left, right = heights[row][math.max(column - 1, 1)], heights[row][math.min(column + 1, columns)]
	local above, below = heights[math.max(row - 1, 1)][column], heights[math.min(row + 1, rows)][column]
	local shade = clamp(1 + (left - right) / grid.StepX * -0.16 + (above - below) / grid.StepZ * -0.12, 0.66, 1.34)
	base = Color3.new(clamp(base.R * shade, 0, 1), clamp(base.G * shade, 0, 1), clamp(base.B * shade, 0, 1))
	local torn = grid.Cracks[row][column]
	if torn > 0 then
		base = base:Lerp(CRACK, torn * 0.4)
	end
	local glow = light.FallenKingdom * (1 - west - east) + light.CelestialForest * west + light.VoidLands * east
	return DARK:Lerp(base, clamp(glow * rim(x, z), 0, 1))
end

-- A smooth curve through a list of 0..1 spots
local function curve(parent: Instance, spots: { Vector2 }, closed: boolean, color: Color3, thickness: number, order: number): any
	local ok, result = pcall(function()
		local path: any = Instance.new("Path2D")
		local points = {}
		for index, spot in spots do
			local before = spots[index - 1] or (if closed then spots[#spots] else spot)
			local after = spots[index + 1] or (if closed then spots[1] else spot)
			local lean = (after - before) / 6
			table.insert(points, Path2DControlPoint.new(UDim2.fromScale(spot.X, spot.Y), UDim2.fromScale(-lean.X, -lean.Y), UDim2.fromScale(lean.X, lean.Y)))
		end
		path.Color3 = color
		path.Thickness = thickness
		path.Closed = closed
		path.ZIndex = order
		path:SetControlPoints(points)
		path.Parent = parent
		return path
	end)
	return if ok then result else nil
end
Relief.curve = curve

local function splitCurve(parent: Instance, spots: { Vector2 }, color: (Vector2) -> Color3, thickness: number, order: number): { any }
	local made = {}
	for first = 1, #spots - 1, MAX_POINTS - 1 do
		local part = table.move(spots, first, math.min(first + MAX_POINTS - 1, #spots), 1, {})
		if #part >= 2 then
			table.insert(made, curve(parent, part, false, color(part[math.ceil(#part / 2)]), thickness, order))
		end
	end
	return made
end

-- Marching squares: every line along which the ground has the given height
local function contour(level: number, pause: () -> ()): { { Vector2 } }
	local heights, columns, rows = grid.Smooth, grid.Columns, grid.Rows
	local spots: { [number]: Vector2 } = {}
	local links: { [number]: { number } } = {}
	local wide = columns * 2
	-- Crossings are named after the edge they lie on, so neighbouring squares agree
	local function across(row: number, column: number): number?
		local a, b = heights[row][column], heights[row][column + 1]
		if (a < level) == (b < level) then
			return nil
		end
		local key = row * wide + column * 2
		spots[key] = spots[key] or Vector2.new((column - 1 + (level - a) / (b - a)) / (columns - 1), (row - 1) / (rows - 1))
		return key
	end
	local function down(row: number, column: number): number?
		local a, b = heights[row][column], heights[row + 1][column]
		if (a < level) == (b < level) then
			return nil
		end
		local key = row * wide + column * 2 + 1
		spots[key] = spots[key] or Vector2.new((column - 1) / (columns - 1), (row - 1 + (level - a) / (b - a)) / (rows - 1))
		return key
	end
	local function link(a: number?, b: number?)
		if a and b then
			links[a] = links[a] or {}
			links[b] = links[b] or {}
			table.insert(links[a], b)
			table.insert(links[b], a)
		end
	end
	for row = 1, rows - 1 do
		for column = 1, columns - 1 do
			local north, west = across(row, column), down(row, column)
			local south, east = across(row + 1, column), down(row, column + 1)
			if north and south and east and west then
				link(north, west)
				link(south, east)
			else
				local first, second
				for _, key in { north or false, east or false, south or false, west or false } do
					if key then
						if first then
							second = key
						else
							first = key
						end
					end
				end
				link(first, second)
			end
		end
		pause()
	end
	local lines = {}
	local used: { [number]: boolean } = {}
	local function trace(start: number)
		local line = {}
		local at: number? = start
		while at and not used[at] do
			used[at] = true
			table.insert(line, spots[at])
			local onward = nil
			for _, key in links[at] do
				if not used[key] then
					onward = key
					break
				end
			end
			at = onward
		end
		return line
	end
	for pass = 1, 2 do
		for key, list in links do
			-- Open lines first, starting at their ends; rings afterwards
			if not used[key] and (pass == 2 or #list == 1) then
				local line = trace(key)
				if pass == 2 and #line > 3 then
					table.insert(line, line[1])
				end
				if #line >= 9 then
					table.insert(lines, line)
				end
			end
		end
	end
	return lines
end

local function survey(segments: number, rows: number, pause: () -> ())
	local columns = segments * STEPS + 1
	if grid and grid.Columns == columns and grid.Rows == rows then
		return
	end
	local made: any = { Columns = columns, Rows = rows, StepX = Relief.Width / (columns - 1), StepZ = Relief.Height / (rows - 1), Heights = {}, Smooth = {}, Cracks = {} }
	for row = 1, rows do
		local z = WorldLayout.MinZ + (row - 1) * made.StepZ
		local line, torn = {}, {}
		for column = 1, columns do
			local x = -WorldLayout.HalfExtentX + (column - 1) * made.StepX
			local h, _, _, _, _, crack = TerrainField.sample(x, z)
			line[column] = h
			torn[column] = crack or 0
		end
		made.Heights[row], made.Cracks[row] = line, torn
		pause()
	end
	-- Rocks and bumps would turn the contours into scribbles
	local from = made.Heights
	for _ = 1, 2 do
		local to = {}
		for row = 1, rows do
			local line = {}
			local above, middle, below = from[math.max(row - 1, 1)], from[row], from[math.min(row + 1, rows)]
			for column = 1, columns do
				local left, right = math.max(column - 1, 1), math.min(column + 1, columns)
				line[column] = (above[left] + above[column] * 2 + above[right] + middle[left] * 2 + middle[column] * 4 + middle[right] * 2 + below[left] + below[column] * 2 + below[right]) / 16
			end
			to[row] = line
			pause()
		end
		from = to
	end
	made.Smooth = from
	grid = made
end

-- The finished (or still growing) picture; `seen` maps region ids to true.
function Relief.get(seen: { [string]: boolean }, coarse: boolean): Frame
	local key = `{seen.FallenKingdom}{seen.CelestialForest}{seen.VoidLands}{coarse}`
	if cache and cache.Key == key then
		return cache.Frame
	end
	if cache then
		cache.Frame:Destroy()
	end
	local holder = Instance.new("Frame")
	holder.Name = "Relief"
	holder.BackgroundColor3 = DARK
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromScale(1, 1)
	local ground = Instance.new("Frame")
	ground.Name = "Ground"
	ground.BackgroundTransparency = 1
	ground.Size = UDim2.fromScale(1, 1)
	ground.Parent = holder
	local lines = ground:Clone()
	lines.Name = "Lines"
	lines.ZIndex = 2
	lines.Parent = holder
	local entry = { Frame = holder, Key = key, Done = false, Wide = {} }
	cache = entry

	local segments, rows = if coarse then 5 else 8, if coarse then 84 else 140
	local light: { [string]: number } = {
		FallenKingdom = if seen.FallenKingdom then 1 else 0.3,
		CelestialForest = if seen.CelestialForest then 1 else 0.3,
		VoidLands = if seen.VoidLands then 1 else 0.3,
	}
	local function lineColor(spot: Vector2, strength: number): Color3
		local x, z = -WorldLayout.HalfExtentX + spot.X * Relief.Width, WorldLayout.MinZ + spot.Y * Relief.Height
		local west, east = shares(x)
		local base = TINTS.FallenKingdom.Line:Lerp(TINTS.CelestialForest.Line, west):Lerp(TINTS.VoidLands.Line, east)
		local glow = light.FallenKingdom * (1 - west - east) + light.CelestialForest * west + light.VoidLands * east
		return DARK:Lerp(base, clamp(glow * rim(x, z) * strength, 0, 1))
	end
	task.spawn(function()
		local started = os.clock()
		local function pause()
			if os.clock() - started > BUDGET then
				task.wait()
				started = os.clock()
			end
		end
		survey(segments, rows, pause)
		for row = 1, rows - 1 do
			if cache ~= entry then
				return
			end
			for segment = 1, segments do
				local keys = {}
				for step = 0, STEPS do
					table.insert(keys, ColorSequenceKeypoint.new(step / STEPS, colorAt((segment - 1) * STEPS + step + 1, row, light)))
				end
				local strip = Instance.new("Frame")
				strip.BorderSizePixel = 0
				strip.BackgroundColor3 = Color3.new(1, 1, 1)
				strip.Position = UDim2.fromScale((segment - 1) / segments, (row - 1.5) / (rows - 1))
				-- A hair's breadth of overlap hides the seams
				strip.Size = UDim2.new(1 / segments, 1, 1 / (rows - 1), 1)
				local gradient = Instance.new("UIGradient")
				gradient.Color = ColorSequence.new(keys)
				gradient.Parent = strip
				strip.Parent = ground
			end
			pause()
		end
		local function glowAt(x: number): number
			local west, east = shares(x)
			return light.FallenKingdom * (1 - west - east) + light.CelestialForest * west + light.VoidLands * east
		end
		-- Water and roads, as wide as they are
		local function course(points: { Vector3 }, width: number, color: Color3, order: number, strength: number)
			local spots = {}
			for _, point in points do
				table.insert(spots, Relief.project(point))
			end
			local middle = points[math.ceil(#points / 2)]
			local line = curve(lines, spots, false, TINTS.FallenKingdom.Low:Lerp(color, strength * glowAt(middle.X)), 1, order)
			if line then
				table.insert(entry.Wide, { Line = line, Width = width })
			end
		end
		for _, road in WorldLayout.Paths do
			course(road.Points, road.Width * 0.62, ROAD, 3, 0.5)
		end
		for _, river in WorldLayout.Rivers do
			course(river.Points, river.Width * 1.05, WATER, 2, 0.26)
			course(river.Points, river.Width * 0.62, WATER, 2, 0.5)
		end
		for _, lake in WorldLayout.Lakes do
			local spot = Relief.project(Vector3.new(lake.X, 0, lake.Z))
			local known = glowAt(lake.X)
			local pool = Instance.new("Frame")
			pool.Name = lake.Id
			pool.AnchorPoint = Vector2.new(0.5, 0.5)
			pool.Position = UDim2.fromScale(spot.X, spot.Y)
			pool.Size = UDim2.fromScale(lake.R * 2 / Relief.Width, lake.R * 2 / Relief.Height)
			pool.BackgroundColor3 = TINTS.CelestialForest.Low:Lerp(WATER, 0.6 * known)
			pool.BorderSizePixel = 0
			pool.ZIndex = 2
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = pool
			pool.Parent = lines
		end
		pause()
		-- What people built
		for _, plan in WorldLayout.Plans do
			local points = plan.Points
			local tone = DARK:Lerp(STONE, 0.62 * light[plan.Region])
			if plan.Kind == "Wall" or plan.Kind == "Bridge" then
				-- Straight edges: no curve through the corners
				local corners = {}
				for index = 1, #points, 2 do
					local spot = Relief.project(Vector3.new(points[index], 0, points[index + 1]))
					table.insert(corners, Path2DControlPoint.new(UDim2.fromScale(spot.X, spot.Y)))
				end
				pcall(function()
					local line: any = Instance.new("Path2D")
					line.Color3 = tone
					line.ZIndex = 4
					line:SetControlPoints(corners)
					line.Parent = lines
					table.insert(entry.Wide, { Line = line, Width = plan.Width })
				end)
			else
				local round = plan.Kind == "Ring"
				local spot = Relief.project(Vector3.new(points[1], 0, points[2]))
				local wide, deep = if round then points[3] * 2 else points[3], if round then points[3] * 2 else points[4]
				local shape = Instance.new("Frame")
				shape.Name = plan.Kind
				shape.AnchorPoint = Vector2.new(0.5, 0.5)
				shape.Position = UDim2.fromScale(spot.X, spot.Y)
				shape.Size = UDim2.fromScale(wide / Relief.Width, deep / Relief.Height)
				shape.BackgroundColor3 = tone
				shape.BackgroundTransparency = if round then 1 else 0.35
				shape.BorderSizePixel = 0
				shape.Rotation = points[5] or 0
				shape.ZIndex = 4
				if round then
					local corner = Instance.new("UICorner")
					corner.CornerRadius = UDim.new(0.5, 0)
					corner.Parent = shape
					local stroke = Instance.new("UIStroke")
					stroke.Color = tone
					stroke.Thickness = 1.5
					stroke.Parent = shape
				end
				shape.Parent = lines
			end
		end
		pause()
		for index, level in CONTOURS do
			if not coarse or index % 2 == 1 then
				for _, line in contour(level, pause) do
					if cache ~= entry then
						return
					end
					splitCurve(lines, line, function(spot)
						return lineColor(spot, if index % 2 == 1 then 0.78 else 0.42)
					end, 1, 1)
					pause()
				end
			end
		end
		entry.Done = true
	end)
	return holder
end

-- Rivers and roads grow with the map; `factor` is pixels per stud
function Relief.resize(factor: number)
	if cache then
		for _, item in cache.Wide do
			item.Line.Thickness = math.max(item.Width * factor, 1.2)
		end
	end
end

function Relief.isDone(): boolean
	return cache ~= nil and cache.Done
end

return Relief
