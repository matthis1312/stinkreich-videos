--!nonstrict
--[[
	Guide
	Shows the way to what the story asks for: a few dashes on the ground, as if drawn with a
	marker, and an arrow above the goal. It thinks one step ahead: who has no blue left is
	led to the blue spring before the blue thing.

		Guide.Goal   { Kind, Position, Top, Base } or nil
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Errands = require(ReplicatedStorage.Configurations.Errands)
local Extents = require(ReplicatedStorage.Modules.Extents)
local Hues = require(ReplicatedStorage.Configurations.Hues)

local Guide = {}

Guide.Goal = nil :: any

local A, V = CFrame.Angles, Vector3.new
local DASHES, GAP, FIRST = 11, 3.4, 5
local PARK = CFrame.new(0, 4000, 0)
local GOLD = Hues.List.Yellow.Main

local own = Players.LocalPlayer
local folder: Folder
local dashes: { any } = {}
local arrow: { any } = {}
local clock, nextThought, nextDraw = 0, 0, 0
local shown = 0 -- 0 to 1, everything fades in and out by its size
local last: Vector3? = nil
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include

--------------------------------------------------------------------------------
-- WHERE TO
--------------------------------------------------------------------------------
local function springFor(position: Vector3, base: string?): any
	local best, closest = nil, math.huge
	for _, spring in Client.Fx.Springs or {} do
		local gap = (spring.Position - position).Magnitude
		if (not base or spring.Base == base) and gap < closest then
			best, closest = spring, gap
		end
	end
	return if best then { Kind = "Spring", Position = best.Position, Top = best.Position.Y + 9, Base = best.Base } else nil
end

-- A colour a thing wants and the pots do not have
local function missing(object: any): string?
	for _, base in Hues.Base do
		if (object.Left[base] or 0) > 0 and Client.State.Pots[base] < 1 then
			return base
		end
	end
	return nil
end

local function towards(object: any, kind: string, position: Vector3): any
	if not object then
		return nil
	end
	if not object.Done then
		local base = missing(object)
		local spring = base and springFor(position, base)
		if spring then
			return spring
		end
	end
	local near = Extents.nearest(object.Box, position)
	local wide = math.max(object.Box.Half.X, object.Box.Half.Z) > 7
	local middle = object.Box.Frame.Position
	local top = middle.Y + object.Box.Half.Y
	return {
		Kind = kind,
		Object = object,
		Position = if wide then near else middle,
		Top = math.min(top, position.Y + 9) + 3.5,
	}
end

local function villager(name: string): any
	for _, object in Client.Canvas.List do
		if object.Villager == name and object.Live then
			return object
		end
	end
	return nil
end

-- A way to a place the player has not seen yet; one that is already painted comes first
local function gateway(position: Vector3, visiting: boolean): any
	local places = Client.State.get("Places") or {}
	local best, closest = nil, math.huge
	for _, object in Client.Canvas.List do
		if object.Gateway and object.Live and not (visiting and places[object.Gateway]) and (visiting or not object.Done) then
			local cost = (object.Position - position).Magnitude + (if visiting and not object.Done then 400 else 0)
			if cost < closest then
				best, closest = object, cost
			end
		end
	end
	return best
end

local function think(): any
	local progress = Client.State.get("Story")
	local step = progress and Errands.Story[progress.Step]
	local position = Client.Movement.position()
	if not step or Client.GreatBlot.Mode == "Fight" then
		return nil
	end
	local kind = step.Guide
	if kind == "Spring" then
		return springFor(position, nil)
	elseif kind == "Thing" then
		local place = own:GetAttribute("District")
		local function grey(object: any): boolean
			return not object.Done and not object.Gateway and object.District == place
		end
		local object = Client.Canvas.nearest(position, function(object)
			return grey(object) and missing(object) == nil
		end) or Client.Canvas.nearest(position, grey)
		return towards(object, kind, position)
	elseif kind == "Quill" or kind == "Palette" then
		return towards(villager(kind), kind, position)
	elseif kind == "Gateway" then
		return towards(gateway(position, step.Id ~= "Way"), kind, position)
	elseif kind == "Blot" then
		local blot = Client.Blots.nearest(position, nil)
		if not blot then
			return nil
		end
		local pots = Client.State.Pots
		if pots.Red + pots.Yellow + pots.Blue < 1 then
			return springFor(position, nil)
		end
		return { Kind = kind, Position = blot.Position, Top = blot.Position.Y + 7 }
	elseif kind == "Page" then
		local found = Client.State.get("Sketches") or {}
		local best, closest = nil, math.huge
		for _, page in CollectionService:GetTagged("LostSketch") do
			if not found[page:GetAttribute("Id")] and page:IsDescendantOf(Workspace) then
				local at = page:GetPivot().Position
				local gap = (at - position).Magnitude
				if gap < closest then
					best, closest = at, gap
				end
			end
		end
		return if best then { Kind = kind, Position = best, Top = best.Y + 5 } else nil
	end
	return nil
end

--------------------------------------------------------------------------------
-- DRAWING
--------------------------------------------------------------------------------
local function part(name: string, size: Vector3, color: Color3, class: string?): BasePart
	local item: any = Instance.new(class or "Part")
	item.Name = name
	item.Anchored = true
	item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
	item.CastShadow = false
	-- The marker is drawn on top of the land: its yellow is as bright in the shade
	item.Material = if color == GOLD then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if item:IsA("Part") then
		item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	end
	item.Size = size
	item.Color = color
	item.CFrame = PARK
	item.Parent = folder
	return item
end

local function build()
	folder = Instance.new("Folder")
	folder.Name = "Guide"
	folder.Parent = Workspace
	for index = 1, DASHES do
		dashes[index] = {
			Line = part("Line", V(0.96, 0.06, 2.3), Hues.Ink),
			Fill = part("Fill", V(0.58, 0.06, 1.92), GOLD),
		}
	end
	-- A fat arrow that points down: a stem and two wedges that meet in the tip
	local function piece(size: Vector3, offset: CFrame, color: Color3, class: string?)
		table.insert(arrow, { Part = part("Arrow", size, color, class), Offset = offset })
	end
	for _, look in { { 0.34, 0.5, Hues.Ink }, { 0, 0.72, GOLD } } do
		local more, deep, color = look[1], look[2], look[3]
		piece(V(1.1 + more, 1.5 + more, deep), CFrame.new(0, 1.35 + more / 4, 0), color)
		for side = -1, 1, 2 do
			-- The tall face of a wedge is its back. Turned inwards, the two meet in the middle and
			-- the slopes run down to one tip
			piece(V(deep, 1.5 + more * 1.3, 1.3 + more * 1.2), CFrame.new(side * (1.3 + more * 1.2) / 2, -0.15 - more * 0.25, 0) * A(0, -side * math.pi / 2, math.pi), color, "WedgePart")
		end
	end
end

local moved: { BasePart } = {}
local frames: { CFrame } = {}
local function put(item: BasePart, frame: CFrame)
	moved[#moved + 1] = item
	frames[#frames + 1] = frame
end

local function drawDashes(goal: any)
	local from = Client.Movement.position()
	local offset = if goal then (goal.Position - from) * V(1, 0, 1) else Vector3.zero
	local far = offset.Magnitude
	local walking = Client.Movement.Mode == "Walk" or Client.Movement.Mode == "Air"
	local length = if goal and far > FIRST + 4 and walking then math.min(far - 4, FIRST + (DASHES - 1) * GAP) else 0
	local direction = if far > 0.1 then offset / far else Vector3.zAxis
	local shift = clock * 2.6 % GAP
	local last = from.Y - 3
	for index, dash in dashes do
		local s = FIRST + (index - 1) * GAP + shift
		local share = shown * math.clamp(math.min(s - FIRST, length - s) / 4, 0, 1)
		local hit = nil
		if share > 0.06 then
			local above = from + direction * s
			hit = Workspace:Raycast(V(above.X, math.max(last, from.Y) + 7, above.Z), V(0, -34, 0), ground)
			-- Not onto roofs and not down a cliff
			if hit and math.abs(hit.Position.Y - last) > 6.5 then
				hit = nil
			end
		end
		if hit then
			last = hit.Position.Y
			local flat = direction - hit.Normal * direction:Dot(hit.Normal)
			local frame = CFrame.lookAlong(hit.Position, if flat.Magnitude > 0.01 then flat else direction, hit.Normal)
			dash.Line.Size = V(0.96 * share, 0.06, 2.3 * share)
			dash.Fill.Size = V(0.58 * share, 0.06, math.max(0.05, 2.3 * share - 0.38))
			put(dash.Line, frame * CFrame.new(0, 0.13, 0))
			put(dash.Fill, frame * CFrame.new(0, 0.18, 0))
			dash.Out = true
		elseif dash.Out then
			dash.Out = false
			put(dash.Line, PARK)
			put(dash.Fill, PARK)
		end
	end
end

local arrowOut = false
local function drawArrow(goal: any)
	if goal and shown > 0.05 then
		local at = V(goal.Position.X, goal.Top, goal.Position.Z)
		local eye = Workspace.CurrentCamera.CFrame.Position
		-- Larger when it is far away, so it can be found
		local size = math.clamp((at - eye).Magnitude / 46, 1, 3.4) * shown
		local base = CFrame.new(at + V(0, math.abs(math.sin(clock * 3.2)) * 1.1 * size + size, 0)) * A(0, math.atan2(eye.X - at.X, eye.Z - at.Z) + math.sin(clock * 1.6) * 0.35, 0)
		for _, piece in arrow do
			if piece.Scale ~= size then
				piece.Scale = size
				piece.Size = piece.Size or piece.Part.Size
				piece.Part.Size = piece.Size * size
			end
			put(piece.Part, base * (piece.Offset.Rotation + piece.Offset.Position * size))
		end
		arrowOut = true
	elseif arrowOut then
		arrowOut = false
		for _, piece in arrow do
			put(piece.Part, PARK)
		end
	end
end

function Guide.Init()
	ground.FilterDescendantsInstances = { Workspace.Map, Workspace.Buildings, Workspace.InteractiveObjects }
	build()
end

function Guide.Update(dt: number)
	clock += dt
	nextThought -= dt
	if nextThought <= 0 then
		nextThought = 0.35
		Guide.Goal = if Client.Settings.get("Guide") and Client.Movement.Root then think() else nil
	end
	local goal = Guide.Goal
	local visible = goal ~= nil and not Client.Interface.Title and not Client.Talk.Current
	if visible and goal.Kind == "Quill" and (goal.Position - Client.Movement.position()).Magnitude < 9 and goal.Object and goal.Object.Done then
		visible = false -- the speech bubble takes over
	end
	shown = math.clamp(shown + (if visible then dt * 3 else -dt * 5), 0, 1)
	if goal and goal.Position ~= last then
		last = goal.Position
		shown = math.min(shown, 0.3)
	end
	nextDraw -= dt
	if nextDraw <= 0 then
		nextDraw = if Client.Settings.Quality > 1 then 0.033 else 0.066
		drawDashes(goal)
	end
	drawArrow(goal)
	if #moved > 0 then
		Workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

return Guide
