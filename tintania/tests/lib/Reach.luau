--!nonstrict
--!native
--[[
	Reach
	Works out where a player can get to: the map is cut into columns, every column into the
	free spaces between the solid parts, and a flood runs through them that jumps, glides and
	uses the painted toys like the movement of the game does.

		local reach = Reach.new(parts)              -- the solid parts
		local flood = reach:flood(start, toys)
		flood:touches(point, radius)                -- can a player come this close?

	It is a little pessimistic: a real jump carries further than the one in here.
]]
local Vector3 = require("@lune/roblox").Vector3

local Reach = {}
Reach.__index = Reach

local CELL = 2
local BODY = 5 -- free height a player needs
local WIDE = 0.8 -- half the width of a player's feet
local JUMP = 9.2
local LOSS = 12 / 27 -- height lost for every stud of gliding
local WATER = -2.5
local MIDDLE = 3 -- from the feet to the middle of the body
local STEEP = 2.4 -- how much the ground may rise under two feet

local floor, sqrt, min, max, huge, abs = math.floor, math.sqrt, math.min, math.max, math.huge, math.abs

--------------------------------------------------------------------------------
-- COLUMNS
--------------------------------------------------------------------------------
-- Where a vertical line enters and leaves a part; everything relative to its middle
local function shapeOf(part)
	local class = part.ClassName
	if class == "WedgePart" then
		return 1
	elseif class == "CornerWedgePart" then
		return 4
	elseif class == "Part" then
		local name = part.Shape.Name
		return if name == "Cylinder" then 2 elseif name == "Ball" then 3 else 0
	end
	return 0
end

local function prepare(part)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = part.CFrame:GetComponents()
	local s = part.Size
	local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
	local entry = { Shape = shapeOf(part), x = x, y = y, z = z, r00 = r00, r01 = r01, r02 = r02, r10 = r10, r11 = r11, r12 = r12, r20 = r20, r21 = r21, r22 = r22, hx = hx, hy = hy, hz = hz, Part = part }
	entry.wx = abs(r00) * hx + abs(r01) * hy + abs(r02) * hz
	entry.wy = abs(r10) * hx + abs(r11) * hy + abs(r12) * hz
	entry.wz = abs(r20) * hx + abs(r21) * hy + abs(r22) * hz
	return entry
end

local function span(e, px, pz)
	local dx, dz = px - e.x, pz - e.z
	-- Start of the line and its direction in the space of the part
	local ox, oy, oz = e.r00 * dx + e.r20 * dz, e.r01 * dx + e.r21 * dz, e.r02 * dx + e.r22 * dz
	local vx, vy, vz = e.r10, e.r11, e.r12
	local a, b = -huge, huge
	local function clip(o, v, limit) -- o + v t <= limit
		if abs(v) < 1e-7 then
			if o > limit then
				a = huge
			end
		elseif v > 0 then
			b = min(b, (limit - o) / v)
		else
			a = max(a, (limit - o) / v)
		end
	end
	local shape = e.Shape
	if shape == 3 then
		local r = min(e.hx, e.hy, e.hz)
		local p = ox * vx + oy * vy + oz * vz
		local q = p * p - (ox * ox + oy * oy + oz * oz - r * r)
		if q <= 0 then
			return nil
		end
		q = sqrt(q)
		return e.y - p - q, e.y - p + q
	end
	clip(ox, vx, e.hx)
	clip(-ox, -vx, e.hx)
	if shape == 2 then
		local r = min(e.hy, e.hz)
		local A = vy * vy + vz * vz
		local C = oy * oy + oz * oz - r * r
		if A < 1e-9 then
			if C > 0 then
				return nil
			end
		else
			local B = oy * vy + oz * vz
			local q = B * B - A * C
			if q <= 0 then
				return nil
			end
			q = sqrt(q)
			a, b = max(a, (-B - q) / A), min(b, (-B + q) / A)
		end
	else
		clip(oy, vy, e.hy)
		clip(-oy, -vy, e.hy)
		clip(oz, vz, e.hz)
		clip(-oz, -vz, e.hz)
		if shape == 1 then
			clip(oy * e.hz - oz * e.hy, vy * e.hz - vz * e.hy, 0)
		elseif shape == 4 then
			clip(oy * e.hx - ox * e.hy, vy * e.hx - vx * e.hy, 0)
			clip(oy * e.hz + oz * e.hy, vy * e.hz + vz * e.hy, 0)
		end
	end
	if a >= b then
		return nil
	end
	return e.y + a, e.y + b
end

local SAMPLES = { { 0, 0 }, { WIDE, WIDE }, { -WIDE, WIDE }, { WIDE, -WIDE }, { -WIDE, -WIDE } }

function Reach.new(parts)
	local self = setmetatable({}, Reach)
	local list = {}
	local x0, x1, z0, z1 = huge, -huge, huge, -huge
	for _, part in parts do
		local e = prepare(part)
		table.insert(list, e)
		x0, x1 = min(x0, e.x - e.wx), max(x1, e.x + e.wx)
		z0, z1 = min(z0, e.z - e.wz), max(z1, e.z + e.wz)
	end
	self.x0, self.z0 = floor(x0 / CELL) * CELL - 20, floor(z0 / CELL) * CELL - 20
	self.nx = floor((x1 - self.x0) / CELL) + 12
	self.nz = floor((z1 - self.z0) / CELL) + 12
	local solid = {}
	for _, e in list do
		local i0, i1 = floor((e.x - e.wx - WIDE - self.x0) / CELL), floor((e.x + e.wx + WIDE - self.x0) / CELL) + 1
		local j0, j1 = floor((e.z - e.wz - WIDE - self.z0) / CELL), floor((e.z + e.wz + WIDE - self.z0) / CELL) + 1
		for i = i0, i1 do
			local px = self.x0 + i * CELL
			for j = j0, j1 do
				local pz = self.z0 + j * CELL
				local low, high, least, hits = huge, -huge, huge, 0
				for _, sample in SAMPLES do
					local a, b = span(e, px + sample[1], pz + sample[2])
					if a then
						low, high, least, hits = min(low, a), max(high, b), min(least, b), hits + 1
					end
				end
				if high > low then
					local column = i * self.nz + j
					local stack = solid[column]
					if not stack then
						stack = {}
						solid[column] = stack
					end
					-- Nobody keeps a foothold on a thin pole or a steep slope
					table.insert(stack, { low, high, high - least < STEEP and hits > 1 })
				end
			end
		end
	end
	-- The free spaces of every column, from below
	local first, count, lo, hi, at, firm = {}, {}, {}, {}, {}, {}
	local total = 0
	for column = 0, self.nx * self.nz - 1 do
		first[column] = total + 1
		local stack = solid[column]
		local from, hold = -100, false
		if stack then
			table.sort(stack, function(a, b)
				return a[1] < b[1]
			end)
			for _, entry in stack do
				if entry[1] - from >= BODY then
					total += 1
					lo[total], hi[total], at[total], firm[total] = from, entry[1], column, hold
				end
				if entry[2] > from then
					from, hold = entry[2], entry[3]
				end
			end
		end
		total += 1
		lo[total], hi[total], at[total], firm[total] = from, 1000, column, hold
		count[column] = total - first[column] + 1
	end
	self.first, self.count, self.lo, self.hi, self.at, self.firm, self.total = first, count, lo, hi, at, firm, total
	return self
end

function Reach:column(position)
	local i = floor((position.X - self.x0) / CELL + 0.5)
	local j = floor((position.Z - self.z0) / CELL + 0.5)
	if i < 0 or j < 0 or i >= self.nx or j >= self.nz then
		return nil
	end
	return i * self.nz + j
end

-- The middle of a column
function Reach:spot(column)
	return self.x0 + column // self.nz * CELL, self.z0 + column % self.nz * CELL
end

-- The free space of a column in which feet at height y are
function Reach:space(column, y)
	for k = self.first[column], self.first[column] + self.count[column] - 1 do
		if y >= self.lo[k] - 1.5 and y <= self.hi[k] - BODY + 1.5 then
			return k
		end
	end
	return nil
end

function Reach:around(position, radius, each)
	local i0, i1 = floor((position.X - radius - self.x0) / CELL), floor((position.X + radius - self.x0) / CELL) + 1
	local j0, j1 = floor((position.Z - radius - self.z0) / CELL), floor((position.Z + radius - self.z0) / CELL) + 1
	for i = max(i0, 0), min(i1, self.nx - 1) do
		for j = max(j0, 0), min(j1, self.nz - 1) do
			local column = i * self.nz + j
			local x, z = self:spot(column)
			local gap = sqrt((x - position.X) ^ 2 + (z - position.Z) ^ 2)
			if gap <= radius then
				each(column, gap)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- FLOOD
--------------------------------------------------------------------------------
local Flood = {}
Flood.__index = Flood

--[[
	start: positions of feet
	toys: { Kind = "Bounce"|"Fly"|"Lift"|"Float"|"Stream", At, Radius, Height, Goal, Points }
	stop(k): ends the flood early
]]
function Reach:flood(start, toys, stop)
	local lo, hi, first, count, at = self.lo, self.hi, self.first, self.count, self.at
	local nz = self.nz
	local best = {}
	local stands = {}
	local parent, by = {}, {} -- where somebody came from, and with what
	local heapH, heapK, size = {}, {}, 0
	local function push(k, h, from, with)
		h = min(h, hi[k] - BODY)
		if h < lo[k] - 0.3 or h <= (best[k] or -huge) + 0.05 then
			return
		end
		best[k] = h
		if from ~= k then
			parent[k] = from
		end
		by[k] = with
		size += 1
		local i = size
		while i > 1 do
			local p = i // 2
			if heapH[p] >= h then
				break
			end
			heapH[i], heapK[i] = heapH[p], heapK[p]
			i = p
		end
		heapH[i], heapK[i] = h, k
	end
	local function pop()
		local h, k = heapH[1], heapK[1]
		local lh, lk = heapH[size], heapK[size]
		heapH[size], heapK[size] = nil, nil
		size -= 1
		if size > 0 then
			local i = 1
			while true do
				local c = i * 2
				if c > size then
					break
				end
				if c < size and heapH[c + 1] > heapH[c] then
					c += 1
				end
				if heapH[c] <= lh then
					break
				end
				heapH[i], heapK[i] = heapH[c], heapK[c]
				i = c
			end
			heapH[i], heapK[i] = lh, lk
		end
		return h, k
	end
	-- What the toys do in the columns they stand in
	local effects, light = {}, {}
	local function effect(column, entry)
		effects[column] = effects[column] or {}
		table.insert(effects[column], entry)
	end
	for _, toy in toys or {} do
		if toy.Kind == "Stream" then
			for index, point in toy.Points do
				local column = self:column(point)
				if column then
					effect(column, { Toy = toy, From = point.Y - 3, To = point.Y + 4, Lift = point.Y + 7, Link = toy.Points[index + 1], Back = toy.Points[index - 1] })
				end
			end
		else
			self:around(toy.At, toy.Radius, function(column)
				if toy.Kind == "Bounce" then
					effect(column, { Toy = toy, From = toy.At.Y - 1.4, To = toy.At.Y + 1.1, Stand = true, Lift = toy.At.Y + toy.Height * 0.95 })
				elseif toy.Kind == "Fly" then
					effect(column, { Toy = toy, From = toy.At.Y - 1.4, To = toy.At.Y + 1.6, Stand = true, Goal = toy.Goal })
				elseif toy.Kind == "Lift" then
					effect(column, { Toy = toy, From = toy.At.Y - 2, To = toy.At.Y + toy.Height, Lift = toy.At.Y + toy.Height - 3 })
				elseif toy.Kind == "Float" then
					light[column] = toy
				end
			end)
		end
	end
	local function send(point, h, from, with)
		local column = self:column(point)
		local k = column and self:space(column, point.Y)
		if k then
			push(k, max(h, lo[k]), from, with)
		end
	end
	for _, position in start do
		local column = self:column(position)
		local k = column and self:space(column, position.Y)
		if k then
			push(k, max(position.Y, lo[k]))
		end
	end
	local steps = { { -1, 0, 1 }, { 1, 0, 1 }, { 0, -1, 1 }, { 0, 1, 1 }, { -1, -1, 1.415 }, { 1, 1, 1.415 }, { -1, 1, 1.415 }, { 1, -1, 1.415 } }
	local ended = nil
	while size > 0 do
		local h, k = pop()
		if h < best[k] - 0.01 then
			continue
		end
		if stop and stop(k) then
			ended = k
			break
		end
		local column = at[k]
		local low = lo[k]
		if low > WATER and self.firm[k] then
			stands[k] = true
			local toy = light[column]
			local height = if toy and abs(low - toy.At.Y) < toy.Radius * 0.6 then min(JUMP / 0.28, toy.Radius * 0.8) else JUMP
			push(k, low + height, k, by[k])
			h = best[k]
		end
		local list = effects[column]
		if list then
			for _, entry in list do
				if (if entry.Stand then low >= entry.From and low <= entry.To else h >= entry.From and low <= entry.To) then
					if entry.Goal then
						send(entry.Goal, entry.Goal.Y + 1, k, entry.Toy)
					else
						push(k, entry.Lift, k, entry.Toy)
						if entry.Link then
							send(entry.Link, entry.Link.Y + 1, k, entry.Toy)
						end
						if entry.Back then
							send(entry.Back, entry.Back.Y + 1, k, entry.Toy)
						end
					end
				end
			end
			h = best[k]
		end
		local i, j = column // nz, column % nz
		for _, step in steps do
			local ni, nj = i + step[1], j + step[2]
			if ni < 0 or nj < 0 or ni >= self.nx or nj >= nz then
				continue
			end
			local other = ni * nz + nj
			local lower = h - step[3] * CELL * LOSS
			for m = first[other], first[other] + count[other] - 1 do
				local t = min(lower, hi[m] - BODY)
				if t >= lo[m] - 0.3 and t >= low - 0.3 then
					push(m, t, k, nil)
				end
			end
		end
	end
	return setmetatable({ Reach = self, Best = best, Stands = stands, Ended = ended, Parent = parent, By = by }, Flood)
end

-- Can the middle of a player's body come this near to a point?
function Flood:touches(point, radius)
	local reach = self.Reach
	local found = false
	reach:around(point, radius, function(column, gap)
		if found then
			return
		end
		local tall = sqrt(radius * radius - gap * gap)
		for k = reach.first[column], reach.first[column] + reach.count[column] - 1 do
			local h = self.Best[k]
			if h and h + MIDDLE >= point.Y - tall and max(reach.lo[k], WATER) + MIDDLE <= point.Y + tall then
				found = true
			end
		end
	end)
	return found
end

-- The way somebody took to a point: a list of { At, Stands, Toy }, the start first
function Flood:way(point, radius)
	local reach = self.Reach
	local goal, closest = nil, huge
	reach:around(point, radius, function(column, gap)
		for k = reach.first[column], reach.first[column] + reach.count[column] - 1 do
			local h = self.Best[k]
			if h and h + MIDDLE >= point.Y - radius and reach.lo[k] + MIDDLE <= point.Y + radius and gap < closest then
				goal, closest = k, gap
			end
		end
	end)
	local way, seen = {}, {}
	while goal and not seen[goal] do
		seen[goal] = true
		local x, z = reach:spot(reach.at[goal])
		table.insert(way, 1, { At = Vector3.new(x, self.Best[goal], z), Low = reach.lo[goal], Stands = self.Stands[goal] == true, Toy = self.By[goal] })
		goal = self.Parent[goal]
	end
	return way
end

-- Can a player stand somewhere with their body no further than `range` from a box?
function Flood:reaches(box, range)
	local reach = self.Reach
	local middle = box.Frame.Position
	local wide = max(box.Half.X, box.Half.Z) * 1.45 + range
	local found = false
	reach:around(middle, wide, function(column)
		if found then
			return
		end
		for k = reach.first[column], reach.first[column] + reach.count[column] - 1 do
			if self.Stands[k] then
				local x, z = reach:spot(column)
				local point = box.Frame:PointToObjectSpace(middle * 0 + Vector3.new(x, reach.lo[k] + MIDDLE, z))
				local dx, dy, dz = max(abs(point.X) - box.Half.X, 0), max(abs(point.Y) - box.Half.Y, 0), max(abs(point.Z) - box.Half.Z, 0)
				if dx * dx + dy * dy + dz * dz <= range * range then
					found = true
				end
			end
		end
	end)
	return found
end

function Flood:count()
	local sum = 0
	for _ in self.Stands do
		sum += 1
	end
	return sum
end

return Reach
