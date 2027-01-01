--!nonstrict
--[[
	Foliage
	Grass, flowers, mushrooms and crystals around the camera. Plants exist only within a
	small radius and are taken from a pool, but every spot grows the same plant each time
	you come back to it. They lean with the wind and bend away from feet.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Critters = require(script.Critters)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)

local Foliage = {}

local V3 = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local CELL = 14
local BUDGET = 10 -- spots examined per frame

local GREEN = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }
local SOFT = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true }
local STONE = { [Enum.Material.Rock] = true, [Enum.Material.Slate] = true, [Enum.Material.Limestone] = true, [Enum.Material.Basalt] = true, [Enum.Material.CrackedLava] = true, [Enum.Material.Glacier] = true }

type Piece = { Shape: string, Size: Vector3, Offset: CFrame, Color: Color3, Material: Enum.Material? }
type Kind = { Weight: number, Ground: { [Enum.Material]: boolean }, Sway: number, Build: (Random) -> { Piece } }

local function blades(random: Random, count: number, low: number, high: number, width: number, spread: number, palette: { Color3 }): { Piece }
	local list = {}
	for index = 1, count do
		local height = random:NextNumber(low, high)
		local angle = index / count * math.pi * 2 + random:NextNumber(-0.5, 0.5)
		table.insert(list, {
			Shape = "Wedge",
			Size = V3(0.06, height, width),
			Offset = A(0, angle, 0) * CF(0, 0, spread * random:NextNumber(0.3, 1)) * A(math.rad(random:NextNumber(6, 24)), 0, 0) * CF(0, height / 2 - 0.1, 0),
			Color = palette[random:NextInteger(1, #palette)],
		})
	end
	return list
end

local function flower(random: Random, height: number, stem: Color3, head: Color3, size: number, glow: boolean): { Piece }
	local lean = A(math.rad(random:NextNumber(-10, 10)), random:NextNumber(0, 6), math.rad(random:NextNumber(-10, 10)))
	local list = { { Shape = "Block", Size = V3(0.07, height, 0.07), Offset = lean * CF(0, height / 2, 0), Color = stem } }
	for index = 0, 3 do
		table.insert(list, {
			Shape = "Block",
			Size = V3(size * 0.42, 0.05, size),
			Offset = lean * CF(0, height, 0) * A(0, index * math.pi / 4, 0) * A(math.rad(14), 0, 0),
			Color = head,
			Material = if glow then Enum.Material.Neon else nil,
		})
	end
	return list
end

local function cap(random: Random, height: number, stem: Color3, top: Color3, glow: boolean): { Piece }
	local lean = A(math.rad(random:NextNumber(-12, 12)), 0, math.rad(random:NextNumber(-12, 12)))
	return {
		{ Shape = "Block", Size = V3(height * 0.16, height, height * 0.16), Offset = lean * CF(0, height / 2, 0), Color = stem },
		{ Shape = "Ball", Size = V3(height * 0.8, height * 0.8, height * 0.8), Offset = lean * CF(0, height * 0.9, 0), Color = top, Material = if glow then Enum.Material.Neon else nil },
	}
end

local function crystal(random: Random, color: Color3, low: number, high: number): { Piece }
	local list = {}
	for _ = 1, random:NextInteger(2, 4) do
		local height = random:NextNumber(low, high)
		table.insert(list, {
			Shape = "Block",
			Size = V3(height * 0.22, height, height * 0.22),
			Offset = A(0, random:NextNumber(0, 6), 0) * A(math.rad(random:NextNumber(8, 42)), 0, 0) * CF(0, height * 0.4, 0) * A(0, math.rad(45), 0),
			Color = color:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.3)),
			Material = Enum.Material.Neon,
		})
	end
	return list
end

local STYLES: { [string]: { Density: number, Kinds: { Kind } } } = {
	Moor = {
		Density = 3.4,
		Kinds = {
			{
				Weight = 7,
				Ground = GREEN,
				Sway = 1,
				Build = function(random)
					return blades(random, 4, 1.5, 3, 0.26, 0.5, { rgb(116, 112, 130), rgb(134, 124, 132), rgb(92, 96, 120) })
				end,
			},
			{
				Weight = 2,
				Ground = SOFT,
				Sway = 0.7,
				Build = function(random)
					return flower(random, random:NextNumber(0.9, 1.5), rgb(74, 82, 86), rgb(150, 104, 206), 0.5, false)
				end,
			},
			{
				-- Grave lilies: the only red thing on the moor
				Weight = 0.7,
				Ground = SOFT,
				Sway = 0.6,
				Build = function(random)
					return flower(random, random:NextNumber(1.3, 1.9), rgb(62, 66, 72), rgb(226, 52, 92), 0.8, true)
				end,
			},
			{
				Weight = 1,
				Ground = STONE,
				Sway = 0,
				Build = function(random)
					local size = random:NextNumber(0.5, 1.2)
					return { { Shape = "Block", Size = V3(size * 1.3, size, size), Offset = A(random:NextNumber(0, 3), random:NextNumber(0, 3), 0), Color = rgb(92, 90, 108), Material = Enum.Material.Slate } }
				end,
			},
		},
	},
	Glade = {
		Density = 4,
		Kinds = {
			{
				Weight = 6,
				Ground = GREEN,
				Sway = 1,
				Build = function(random)
					return blades(random, 5, 1.2, 2.5, 0.3, 0.6, { rgb(52, 118, 112), rgb(66, 138, 118), rgb(44, 96, 108) })
				end,
			},
			{
				Weight = 2,
				Ground = SOFT,
				Sway = 0.8,
				Build = function(random)
					return flower(random, random:NextNumber(1, 1.9), rgb(46, 92, 88), rgb(130, 236, 255), 0.55, true)
				end,
			},
			{
				Weight = 1.4,
				Ground = SOFT,
				Sway = 0.2,
				Build = function(random)
					return cap(random, random:NextNumber(0.6, 1.3), rgb(206, 214, 222), rgb(126, 255, 214), true)
				end,
			},
			{
				-- Ferns
				Weight = 2.4,
				Ground = GREEN,
				Sway = 0.7,
				Build = function(random)
					local list = {}
					for index = 1, 6 do
						local length = random:NextNumber(1.6, 2.6)
						table.insert(list, { Shape = "Block", Size = V3(0.5, 0.05, length), Offset = A(0, index / 6 * math.pi * 2, 0) * A(math.rad(34), 0, 0) * CF(0, 0, -length / 2), Color = rgb(40, 92 + random:NextInteger(0, 26), 86) })
					end
					return list
				end,
			},
		},
	},
	Cavern = {
		Density = 2.2,
		Kinds = {
			{
				Weight = 3,
				Ground = STONE,
				Sway = 0,
				Build = function(random)
					return crystal(random, rgb(84, 206, 255), 0.7, 2)
				end,
			},
			{
				Weight = 3,
				Ground = STONE,
				Sway = 0.1,
				Build = function(random)
					return cap(random, random:NextNumber(0.5, 1.5), rgb(150, 166, 190), rgb(96, 255, 226), true)
				end,
			},
			{
				Weight = 2,
				Ground = STONE,
				Sway = 0,
				Build = function(random)
					local size = random:NextNumber(0.5, 1.4)
					return { { Shape = "Block", Size = V3(size * 1.4, size, size), Offset = A(random:NextNumber(0, 3), random:NextNumber(0, 3), 0), Color = rgb(58, 66, 88), Material = Enum.Material.Slate } }
				end,
			},
		},
	},
	Garden = {
		Density = 3.6,
		Kinds = {
			{
				Weight = 5,
				Ground = GREEN,
				Sway = 1.3,
				Build = function(random)
					return blades(random, 4, 1, 2.1, 0.24, 0.45, { rgb(150, 176, 132), rgb(186, 190, 128), rgb(126, 162, 142) })
				end,
			},
			{
				Weight = 3,
				Ground = SOFT,
				Sway = 1,
				Build = function(random)
					return flower(random, random:NextNumber(0.9, 1.6), rgb(112, 142, 108), rgb(255, 250, 236), 0.6, false)
				end,
			},
			{
				Weight = 1.2,
				Ground = SOFT,
				Sway = 1,
				Build = function(random)
					return flower(random, random:NextNumber(1.2, 2), rgb(112, 142, 108), rgb(255, 216, 120), 0.5, true)
				end,
			},
		},
	},
	Void = {
		Density = 2,
		Kinds = {
			{
				-- Thorns that grow toward the black sun
				Weight = 4,
				Ground = { [Enum.Material.Basalt] = true, [Enum.Material.Slate] = true, [Enum.Material.Rock] = true, [Enum.Material.CrackedLava] = true, [Enum.Material.Ground] = true },
				Sway = 0.2,
				Build = function(random)
					local list = blades(random, 4, 1.4, 3.4, 0.34, 0.4, { rgb(30, 22, 44), rgb(42, 28, 60) })
					table.insert(list, { Shape = "Ball", Size = V3(0.24, 0.24, 0.24), Offset = CF(0, random:NextNumber(1.6, 2.8), 0), Color = rgb(236, 96, 255), Material = Enum.Material.Neon })
					return list
				end,
			},
			{
				Weight = 1.4,
				Ground = STONE,
				Sway = 0,
				Build = function(random)
					return crystal(random, rgb(196, 80, 255), 0.8, 2.4)
				end,
			},
		},
	},
}

--------------------------------------------------------------------------------
-- POOL
--------------------------------------------------------------------------------
local folder: Folder
local shelves: { [string]: { BasePart } } = { Block = {}, Wedge = {}, Ball = {} }
local cells: { [string]: any } = {}
local queue: { any } = {}
Foliage.Plants = 0

local function take(piece: Piece): BasePart
	local part = table.remove(shelves[piece.Shape])
	if not part then
		local created: any = Instance.new(if piece.Shape == "Wedge" then "WedgePart" else "Part")
		if piece.Shape == "Ball" then
			created.Shape = Enum.PartType.Ball
		end
		created.Anchored = true
		created.CanCollide = false
		created.CanQuery = false
		created.CanTouch = false
		created.CastShadow = false
		created.TopSurface = Enum.SurfaceType.Smooth
		created.BottomSurface = Enum.SurfaceType.Smooth
		part = created
	end
	local item = part :: BasePart
	item.Size = piece.Size
	item.Color = piece.Color
	item.Material = piece.Material or Enum.Material.Grass
	item.Parent = folder
	return item
end

local function uproot(cell: any)
	for _, plant in cell.Plants do
		for index, part in plant.Parts do
			part.Parent = nil
			table.insert(shelves[plant.Pieces[index].Shape], part)
		end
		Foliage.Plants -= 1
	end
	cell.Plants = {}
	cell.Dead = true
end

--------------------------------------------------------------------------------
-- PLANTING
--------------------------------------------------------------------------------
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = false

local function choose(kinds: { Kind }, material: Enum.Material, random: Random): Kind?
	local total = 0
	for _, kind in kinds do
		if kind.Ground[material] then
			total += kind.Weight
		end
	end
	local pick = random:NextNumber() * total
	for _, kind in kinds do
		if kind.Ground[material] then
			pick -= kind.Weight
			if pick <= 0 then
				return kind
			end
		end
	end
	return nil
end

-- Looks at one spot and plants something if anything would grow there.
local function plant(cell: any, spot: any)
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(V3(spot.X, spot.From, spot.Z), V3(0, -130, 0), params)
	if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.72 then
		return
	end
	local kind = choose(STYLES[cell.Style].Kinds, hit.Material, spot.Random)
	if not kind then
		return
	end
	if not cell.Underground then
		local _, _, road = TerrainField.sample(spot.X, spot.Z)
		if road > 0.25 and hit.Position.Y < 300 then
			return
		end
	end
	local pieces = kind.Build(spot.Random)
	local parts = {}
	local size = spot.Random:NextNumber(0.8, 1.25)
	local base = CF(hit.Position) * A(0, spot.Random:NextNumber(0, 6), 0)
	for index, piece in pieces do
		local part = take(piece)
		part.Size = piece.Size * size
		parts[index] = part
		part.CFrame = base * (piece.Offset.Rotation + piece.Offset.Position * size)
	end
	table.insert(cell.Plants, { Base = base, Pieces = pieces, Parts = parts, Size = size, Sway = kind.Sway, Phase = spot.Random:NextNumber(0, 6), Lean = Vector3.zero })
	Foliage.Plants += 1
end

local function plan(cx: number, cz: number, style: string, from: number, underground: boolean): any
	local cell = { X = cx, Z = cz, Style = style, Plants = {}, Underground = underground, Dead = false }
	local random = Random.new(cx * 73856093 % 1e6 + cz * 19349663 % 1e6)
	local count = math.floor(STYLES[style].Density + random:NextNumber())
	for _ = 1, count do
		local x, z = (cx + random:NextNumber()) * CELL, (cz + random:NextNumber()) * CELL
		table.insert(queue, { Cell = cell, X = x, Z = z, From = from, Random = Random.new(math.floor(x * 31 + z * 17) % 1e6) })
	end
	return cell
end

local function key(cx: number, cz: number): string
	return cx .. ":" .. cz
end

function Foliage.clear()
	for name, cell in cells do
		uproot(cell)
		cells[name] = nil
	end
	queue = {}
end

local settle = 0
local lastStyle = ""
local lastHeight = 0

local function survey(camera: Vector3)
	local quality = Client.Settings.Quality
	local radius = quality.FoliageRadius
	local region = RegionConfig.get(Client.Sky.Region or "FallenKingdom")
	local style = region.Foliage
	if quality.Foliage <= 0 or not STYLES[style] then
		if next(cells) then
			Foliage.clear()
		end
		return
	end
	-- Falling off an island or riding an updraft: what was planted is far below
	if style ~= lastStyle or math.abs(camera.Y - lastHeight) > 70 then
		Foliage.clear()
		lastStyle, lastHeight = style, camera.Y
	end
	local from = camera.Y + (if region.Underground then 5 else 46)
	local cx, cz = math.floor(camera.X / CELL), math.floor(camera.Z / CELL)
	local reach = math.ceil(radius / CELL)
	for name, cell in cells do
		if math.max(math.abs(cell.X - cx), math.abs(cell.Z - cz)) > reach + 1 then
			uproot(cell)
			cells[name] = nil
		end
	end
	for dx = -reach, reach do
		for dz = -reach, reach do
			if dx * dx + dz * dz <= reach * reach then
				local name = key(cx + dx, cz + dz)
				if not cells[name] and Foliage.Plants + #queue < quality.Foliage then
					cells[name] = plan(cx + dx, cz + dz, style, from, region.Underground == true)
				end
			end
		end
	end
end

-- Wind, footsteps: only what is close enough to notice moves.
local bend = 0
local function sway(dt: number, camera: Vector3)
	bend += dt
	if bend < 1 / 24 then
		return
	end
	local step = bend
	bend = 0
	local wind = Workspace.GlobalWind
	local strength = math.clamp(wind.Magnitude / 26, 0.1, 1.3)
	local way = if wind.Magnitude > 0.1 then wind.Unit else Vector3.xAxis
	local root = Client.Movement.Root
	local feet = if root then root.Position - V3(0, 3, 0) else camera
	local clock = os.clock()
	local parts, frames = {}, {}
	for _, cell in cells do
		if math.abs((cell.X + 0.5) * CELL - camera.X) < 52 and math.abs((cell.Z + 0.5) * CELL - camera.Z) < 52 then
			for _, item in cell.Plants do
				if item.Sway > 0 then
					local spot = item.Base.Position
					local gust = math.noise(clock * 0.55 + spot.X * 0.02, spot.Z * 0.02) + 0.55
					local lean = way * (gust * 0.34 + math.sin(clock * 2.6 + item.Phase) * 0.07) * strength * item.Sway
					local away = spot - feet
					local gap = V3(away.X, 0, away.Z)
					if gap.Magnitude < 3.6 and math.abs(away.Y) < 4 then
						lean += (if gap.Magnitude > 0.05 then gap.Unit else Vector3.xAxis) * (1 - gap.Magnitude / 3.6) * 1.1
					end
					item.Lean = item.Lean:Lerp(lean, 1 - math.exp(-9 * step))
					local amount = math.min(item.Lean.Magnitude, 1.2)
					local frame = item.Base
					if amount > 0.01 then
						frame = CFrame.fromAxisAngle(V3(item.Lean.Z, 0, -item.Lean.X).Unit, amount) * frame.Rotation + spot
					end
					for index, part in item.Parts do
						local offset = item.Pieces[index].Offset
						table.insert(parts, part)
						table.insert(frames, frame * (offset.Rotation + offset.Position * item.Size))
					end
				end
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Foliage.Update(dt: number)
	local camera = Client.Camera.CFrame.Position
	settle -= dt
	if settle <= 0 then
		settle = 0.3
		survey(camera)
	end
	for _ = 1, BUDGET do
		local spot = table.remove(queue)
		if not spot then
			break
		end
		if not spot.Cell.Dead then
			plant(spot.Cell, spot)
		end
	end
	sway(dt, camera)
	Critters.update(dt, camera)
end

function Foliage.Init()
	folder = Instance.new("Folder")
	folder.Name = "Foliage"
	folder.Parent = Workspace
	Critters.build(folder)
	Client.Settings.QualityChanged:Connect(Foliage.clear)
end

Foliage.Styles = STYLES

return Foliage
