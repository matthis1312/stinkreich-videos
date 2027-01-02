--!nonstrict
--[[
	Canvas
	Draws the things that can be painted. The server only says how much colour a thing still
	wants (attributes of the model); the colour itself runs over its parts here, starting
	where the paint hit.

		Canvas.Objects[id]     { Id, Model, Hue, Left, Done, Lit, Box, Position ... }
		Canvas.landing(...)    a splash is on its way: wait for it before colouring
		Canvas.dream(...)      a place shows its colours although nobody has painted it
		Canvas.Finished        (object, at)        it has just got its colour
		Canvas.Touched         (object, base, at)  one more splash, not finished yet
		Canvas.Faded           (object)            it is a pencil drawing again

	How a part looks depends on its name, see Configurations/Hues and world/lib/Paper.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local Extents = require(ReplicatedStorage.Modules.Extents)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Ribbon = require(ReplicatedStorage.Modules.Ribbon)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Canvas = {}

Canvas.Objects = {} :: { [string]: any }
Canvas.List = {} :: { any }
Canvas.Finished = Signal.new()
Canvas.Touched = Signal.new()
Canvas.Faded = Signal.new()
Canvas.Ready = false -- everything has been drawn once
Canvas.Dreaming = nil :: string? -- the place that is dreamed of, see Canvas.dream

local SPEED = 45 -- studs per second the paint runs over a thing
local SECONDS = 0.3 -- for one part
local FAR = 300 -- further away nobody sees it run
local GHOST = 0.74 -- how clear a leaf is that has not grown yet
local NEON, PAPER = Enum.Material.Neon, Enum.Material.SmoothPlastic
local WET = { Main = true, Light = true, Deep = true, Pale = true, Glow = true }

local dirty: { [any]: boolean } = {}
local running: { any } = {} -- pieces that are changing right now
local waiting: { any } = {} -- pieces to change at once, a few every frame
local events: { any } = {} -- what other controllers hear when the paint lands

--------------------------------------------------------------------------------
-- HOW A PART SHOULD LOOK
--------------------------------------------------------------------------------
-- Splashes of one or two colours that do not make the whole yet
local function mixture(object: any): (Color3?, number)
	local parts = Hues.parts(object.Hue)
	local each = object.Total / #parts
	local sum, count, share = Vector3.zero, 0, 0
	for _, base in parts do
		local got = each - (object.Left[base] or 0)
		if got > 0 then
			local color = Hues.List[base].Light
			sum += Vector3.new(color.R, color.G, color.B)
			count += 1
			share += got / object.Total
		end
	end
	if count == 0 then
		return nil, 0
	end
	return Color3.new(sum.X / count, sum.Y / count, sum.Z / count), 0.3 + 0.35 * share
end

local function aim(object: any, piece: any)
	local lit, role, kind = object.Lit, piece.Role, piece.Kind
	if role == "Ink" or role == "Always" then
		piece.Color = piece.Own
	else
		local full = Hues.color(role, object.Hue, piece.Own)
		if lit then
			piece.Color = full
		elseif kind == "Leaf" then
			piece.Color = Hues.List[object.Hue].Pale
		else
			local color = Hues.sketch(full)
			if object.Mixture and WET[role] then
				color = color:Lerp(object.Mixture, object.Share)
			end
			piece.Color = color
		end
	end
	if kind == "Leaf" then
		piece.Clear = if lit then piece.OwnClear else GHOST
	elseif kind == "Bloom" or kind == "Patch" then
		piece.Clear = if lit then piece.OwnClear else 1
	elseif kind == "Sketch" then
		piece.Clear = if lit then 1 else piece.OwnClear
	else
		piece.Clear = piece.OwnClear
	end
	-- What grows pops up, everything else only changes its colour
	piece.Grow = lit and kind ~= "" and kind ~= "Sketch" and not piece.Shown
end

local function finish(object: any, piece: any)
	local part, lit = piece.Part, object.Lit
	part.Color = piece.Color
	part.Transparency = piece.Clear
	if piece.Glows then
		part.Material = if lit then NEON else PAPER
	end
	if piece.Kind == "Leaf" then
		part.CanCollide = object.Done and piece.Solid
		part.CanQuery = part.CanCollide
		part.CastShadow = lit and piece.Shadow
	end
	if piece.Kind ~= "" then
		part.Size = piece.Size
		piece.Shown = lit
	end
end

local function grown(piece: any, alpha: number): Vector3
	local size = piece.Size
	if piece.Kind == "Patch" then
		return Vector3.new(size.X, size.Y * alpha, size.Z * alpha)
	end
	return size * alpha
end

--------------------------------------------------------------------------------
-- THE PAINT RUNS
--------------------------------------------------------------------------------
local function queue(object: any, piece: any)
	aim(object, piece)
	if not piece.Waiting then
		piece.Waiting = true
		table.insert(waiting, piece)
	end
end

local function flow(object: any, piece: any, at: Vector3, start: number, speed: number)
	local before = piece.Color
	aim(object, piece)
	if piece.Color == before and piece.Clear == piece.Part.Transparency and not piece.Glows then
		return
	end
	piece.From = piece.Part.Color
	piece.FromClear = piece.Part.Transparency
	piece.Start = start + (piece.Part.Position - at).Magnitude / speed
	if piece.Grow then
		piece.Part.Size = grown(piece, 0.05)
	end
	if not piece.Running then
		piece.Running = true
		table.insert(running, piece)
	end
end

-- Where the change begins: a splash, the wave of a place in bloom, or the thing itself
local function origin(object: any, now: number): (Vector3, number, number)
	local landing = object.Landing
	if landing and now < landing.Time + 2.5 then
		return landing.At, math.max(now, landing.Time), SPEED
	end
	local district = Client.State.World:FindFirstChild(object.District)
	local waveAt = district and district:GetAttribute("WaveAt")
	if waveAt and now - waveAt < 14 then
		return district:GetAttribute("WaveFrom"), waveAt, Rules.District.WaveSpeed
	end
	return object.Box.Frame.Position, now, SPEED
end

local function read(object: any)
	local model = object.Model
	object.Hue = model:GetAttribute("Hue") or object.Hue
	object.Done = model:GetAttribute("Done") == true
	object.Lit = object.Done or Canvas.Dreaming == object.District
	for _, base in Hues.Base do
		object.Left[base] = model:GetAttribute(base)
	end
	object.Total = math.max(1, model:GetAttribute("Total") or 1)
	object.Mixture, object.Share = mixture(object)
end

local function update(object: any)
	local was, before = object.Done, object.Left
	object.Left = {}
	read(object)
	if not object.Live then
		return
	end
	local camera = Workspace.CurrentCamera
	local now = Client.State.clock()
	local near = camera ~= nil and (camera.CFrame.Position - object.Box.Frame.Position).Magnitude < FAR
	local at, start, speed = origin(object, now)
	for _, piece in object.Pieces do
		if near then
			flow(object, piece, at, start, speed)
		else
			queue(object, piece)
		end
	end
	if object.Light then
		object.Light.Enabled = object.Lit
		object.Light.Color = Hues.List[object.Hue].Light
	end
	local reach = (object.Box.Frame.Position - at).Magnitude / speed
	if object.Done and not was then
		table.insert(events, { Time = start + (if speed == SPEED then 0 else reach), Signal = Canvas.Finished, Object = object, At = at, Near = near })
	elseif was and not object.Done then
		table.insert(events, { Time = start + reach, Signal = Canvas.Faded, Object = object, At = at, Near = near })
	elseif not object.Done then
		for base, left in object.Left do
			if left < (before[base] or left) then
				table.insert(events, { Time = start, Signal = Canvas.Touched, Object = object, Base = base, At = at, Near = near })
			end
		end
	end
end

--[[
	The title screen dreams of a painted land: a wave of colour runs over a place, and when
	the dream ends it runs back to where it came from. Only what is seen changes; what is
	done and what one can use stays as the server says.
]]
function Canvas.dream(district: string, on: boolean, from: Vector3, reach: number, speed: number)
	Canvas.Dreaming = if on then district else nil
	local now = Client.State.clock()
	for _, object in Canvas.List do
		if object.Live and object.District == district and object.Lit ~= (object.Done or on) then
			object.Lit = object.Done or on
			for _, piece in object.Pieces do
				if on then
					flow(object, piece, from, now, speed)
				else
					-- From the edge towards the middle
					flow(object, piece, from, now + reach / speed, -speed)
				end
			end
			if object.Light then
				object.Light.Enabled = object.Lit
			end
		end
	end
end

-- Somebody's paint is in the air and reaches the thing at `time`
function Canvas.landing(id: string, at: Vector3, time: number)
	local object = Canvas.Objects[id]
	if object then
		object.Landing = { At = at, Time = time }
	end
end

function Canvas.nearest(position: Vector3, test: (any) -> boolean): (any, number)
	local best, closest = nil, math.huge
	for _, object in Canvas.List do
		if object.Live and test(object) then
			local gap = (object.Position - position).Magnitude
			if gap < closest then
				best, closest = object, gap
			end
		end
	end
	return best, closest
end

--------------------------------------------------------------------------------
-- THINGS COME AND GO WITH STREAMING
--------------------------------------------------------------------------------
local function collect(object: any)
	local pieces = {}
	for _, part in object.Model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" and part.Name ~= "Hub" and part.Name ~= "Body" then
			local words = string.split(part.Name, "_")
			local role, kind = words[1], words[2] or ""
			if (role == "Ink" or role == "Always") and kind == "" then
				continue
			end
			table.insert(pieces, {
				Part = part,
				Object = object,
				Role = role,
				Kind = kind,
				Own = part.Color,
				OwnClear = part.Transparency,
				Size = part.Size,
				Solid = part.CanCollide,
				Shadow = part.CastShadow,
				Glows = role == "Glow" or role == "Shine",
				Shown = true,
			})
		end
	end
	object.Pieces = pieces
end

local function add(model: Model)
	local id = model:GetAttribute("Id")
	if type(id) ~= "string" or not model:IsDescendantOf(Workspace) then
		return
	end
	local object = Canvas.Objects[id]
	if object and object.Live and object.Model == model then
		return
	end
	if not object then
		object = { Id = id, Left = {} }
		Canvas.Objects[id] = object
		table.insert(Canvas.List, object)
	end
	object.Model = model
	object.District = model:GetAttribute("District")
	object.Kind = model:GetAttribute("Kind")
	object.Fn = model:GetAttribute("Fn")
	object.Keep = model:GetAttribute("Keep") == true
	object.Gateway = model:GetAttribute("Gateway")
	object.Villager = model:GetAttribute("Villager")
	object.Pivot = model:GetPivot()
	object.Position = object.Pivot.Position
	object.Box = Extents.of(model)
	-- What bends through the air is aimed at where it really is
	local ribbon = if object.Fn == "Stream" then Ribbon.of(model) else nil
	object.Boxes = if ribbon then Ribbon.boxes(ribbon) else { object.Box }
	object.Live = true
	object.Hue = "Red"
	read(object)
	collect(object)
	for _, piece in object.Pieces do
		queue(object, piece)
	end
	local point = model:FindFirstChild("Light", true)
	if point and point:IsA("Attachment") and Client.Settings.Quality > 1 then
		local light = Instance.new("PointLight")
		light.Range = 20
		light.Brightness = 1.1
		light.Color = Hues.List[object.Hue].Light
		light.Enabled = object.Lit
		light.Parent = point
		object.Light = light
	end
	object.Changed = model.AttributeChanged:Connect(function(name)
		if name == "Hue" or name == "Done" or name == "Total" or Hues.List[name] then
			dirty[object] = true
		end
	end)
	-- Parts that arrive later than their model
	object.Arrived = model.DescendantAdded:Connect(function(part)
		if part:IsA("BasePart") then
			object.Late = true
		end
	end)
	Client.Alive.add(model, object)
end

local function remove(model: Model)
	local object = Canvas.Objects[model:GetAttribute("Id")]
	if object and object.Model == model and object.Live then
		object.Live = false
		object.Changed:Disconnect()
		object.Arrived:Disconnect()
		object.Light = nil
		Client.Alive.remove(model)
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local function runPieces(now: number)
	for index = #running, 1, -1 do
		local piece = running[index]
		local alpha = (now - piece.Start) / SECONDS
		if alpha < 0 then
			continue
		end
		if alpha >= 1 or not piece.Object.Live then
			piece.Running = false
			running[index] = running[#running]
			table.remove(running)
			finish(piece.Object, piece)
			continue
		end
		local part = piece.Part
		part.Color = piece.From:Lerp(piece.Color, alpha)
		if piece.FromClear ~= piece.Clear then
			part.Transparency = piece.FromClear + (piece.Clear - piece.FromClear) * math.min(1, alpha * 2)
		end
		if piece.Grow then
			part.Size = grown(piece, math.max(0.05, Easing.OutBack(alpha)))
		end
	end
end

local function runWaiting(budget: number)
	for _ = 1, math.min(budget, #waiting) do
		local piece = table.remove(waiting)
		piece.Waiting = false
		if piece.Object.Live then
			finish(piece.Object, piece)
		end
	end
	if #waiting == 0 then
		Canvas.Ready = #Canvas.List > 0
	end
end

function Canvas.Init()
	CollectionService:GetInstanceAddedSignal("Paintable"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Paintable"):Connect(remove)
end

function Canvas.Start()
	local camera = Workspace.CurrentCamera
	local from = if camera then camera.CFrame.Position else Vector3.zero
	local models = CollectionService:GetTagged("Paintable")
	-- The list is emptied from its end: what is near comes last
	table.sort(models, function(a, b)
		return (a:GetPivot().Position - from).Magnitude > (b:GetPivot().Position - from).Magnitude
	end)
	for _, model in models do
		add(model)
	end
end

function Canvas.Update()
	local now = Client.State.clock()
	for object in dirty do
		dirty[object] = nil
		update(object)
	end
	runPieces(now)
	runWaiting(if Canvas.Ready then 220 else 2600)
	for index = #events, 1, -1 do
		local event = events[index]
		if now >= event.Time then
			table.remove(events, index)
			if event.Near then
				if event.Signal == Canvas.Touched then
					event.Signal:Fire(event.Object, event.Base, event.At)
				else
					event.Signal:Fire(event.Object, event.At)
				end
			end
		end
	end
	for _, object in Canvas.List do
		if object.Late and object.Live then
			object.Late = false
			local known = {}
			for _, piece in object.Pieces do
				known[piece.Part] = piece
			end
			local old = object.Pieces
			collect(object)
			for index, piece in object.Pieces do
				if known[piece.Part] then
					object.Pieces[index] = known[piece.Part]
				else
					queue(object, piece)
				end
			end
			if #old ~= #object.Pieces then
				Client.Alive.remove(object.Model)
				Client.Alive.add(object.Model, object)
			end
		end
	end
end

return Canvas
