--!nonstrict
--[[
	Brush
	What is aimed at, and throwing paint at it. The splash is shown at once; whether it
	counts is decided by the server, whose answer corrects the pots a moment later.

		Brush.Base       the pot the brush is dipped in
		Brush.Target     { Id, Object or Blot or Great, At, Far }   nil: nothing to paint
		Brush.Denied     ("Empty" | "Far" | "Wrong", base, target)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Extents = require(ReplicatedStorage.Modules.Extents)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Brush = {}

Brush.Base = "Red"
Brush.Changed = Signal.new() -- (base)
Brush.Target = nil :: any
Brush.Denied = Signal.new()
Brush.Thrown = Signal.new() -- (base, target)

local WIDE = 0.055 -- how far beside a thing one may point, as an angle
local FRONT = 1.05 -- without a pointer: everything in front within this angle

local own = Players.LocalPlayer
local number = 0
local ready = 0 -- time of the next splash
local nextLook = 0
local pending: { [number]: any } = {}
local onTheWay: { [string]: { [string]: number } } = {}
local told = 0
local glow: Highlight
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude

function Brush.choose(base: string)
	if Brush.Base ~= base then
		Brush.Base = base
		Client.Pose.dip(own, base)
		Client.Sounds.note(base, 0.45)
		Brush.Changed:Fire(base)
	end
end

local function turn(by: number)
	local index = table.find(Hues.Base, Brush.Base) or 1
	Brush.choose(Hues.Base[(index - 1 + by) % #Hues.Base + 1])
end

-- How many splashes of a colour a target still takes, without those that are in the air
function Brush.wants(target: any, base: string): number
	local flying = onTheWay[target.Id]
	local on = if flying then flying[base] or 0 else 0
	if target.Object then
		return (target.Object.Left[base] or 0) - on
	elseif target.Great then
		return (Client.GreatBlot.Left[base] or 0) - on
	end
	return 1 -- a Blot likes everything
end

--------------------------------------------------------------------------------
-- AIMING
--------------------------------------------------------------------------------
-- How far a ray misses a box, as an angle, and how deep it is
local function miss(ray: Ray, box: any): (number, number, Vector3)
	local origin = box.Frame:PointToObjectSpace(ray.Origin)
	local direction = box.Frame:VectorToObjectSpace(ray.Direction.Unit)
	local near, far = -math.huge, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local o, d, h = (origin :: any)[axis], (direction :: any)[axis], box.Half[axis] + 0.3
		if math.abs(d) < 1e-5 then
			if math.abs(o) > h then
				near = math.huge
			end
		else
			local a, b = (-h - o) / d, (h - o) / d
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		end
	end
	if near <= far and far > 0 then
		local depth = math.max(near, 0)
		return 0, depth, ray.Origin + ray.Direction.Unit * depth
	end
	local depth = math.max((box.Frame.Position - ray.Origin):Dot(ray.Direction.Unit), 0.5)
	local point = ray.Origin + ray.Direction.Unit * depth
	local nearest = Extents.nearest(box, point)
	return (nearest - point).Magnitude / depth, depth, nearest
end

local function hidden(at: Vector3, model: Model?): boolean
	local character = own.Character
	sight.FilterDescendantsInstances = { character, model }
	local root = Client.Movement.Root
	for _, from in { Workspace.CurrentCamera.CFrame.Position, if root then root.Position + Vector3.new(0, 1.5, 0) else nil } do
		local offset = at - from
		local hit = Workspace:Raycast(from, offset, sight)
		if not hit or hit.Distance > offset.Magnitude - 2 then
			return false
		end
	end
	return true
end

-- The thing that a ray really meets, if it is one to paint, and the place it meets
local function meet(ray: Ray, reach: number): (any, Vector3?)
	sight.FilterDescendantsInstances = { own.Character }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction.Unit * reach, sight)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model do
		local id = model:GetAttribute("Id")
		local object = id and Client.Canvas.Objects[id]
		if object and object.Model == model then
			return object, hit.Position
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil, if hit then hit.Position else nil
end

local function consider(list: { any }, entry: any, score: number)
	entry.Score = score
	table.insert(list, entry)
end

--[[
	Looks for the best target. `ray` is where the player points; without one the thing that
	lies best in front is meant.
]]
local function aim(ray: Ray?): any
	local root = Client.Movement.Root
	if not root then
		return nil
	end
	local position = root.Position
	local range = Client.State.brush().Range
	local look = Workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
	local list = {}
	local met, spot: any = nil, nil
	if ray then
		met, spot = meet(ray, range + 90)
	end
	local function weigh(box: any, entry: any, bonus: number)
		local distance = Extents.distance(box, position)
		entry.Far = distance > range
		if ray then
			if distance > range + 70 then
				return
			end
			local gap, depth, at = miss(ray, box)
			local score = gap * 12 + depth * 0.004 + bonus + (if entry.Far then 1 else 0)
			if met and entry.Object == met then
				entry.At = spot
				consider(list, entry, depth * 0.004 - 0.4 + (if entry.Far then 1 else 0))
			elseif depth < 0.01 then
				-- The camera stands within the outline of something large, beside a castle for
				-- example. That is only meant when nothing else is.
				entry.At = Extents.nearest(box, spot or position)
				consider(list, entry, score + 0.6)
			elseif gap < WIDE then
				-- Small things far away deserve a little help
				entry.At = at
				consider(list, entry, score)
			end
		elseif not entry.Far then
			local offset = box.Frame.Position - position
			local level = Vector3.new(offset.X, 0, offset.Z)
			local angle = math.acos(math.clamp((if level.Magnitude > 0.05 then level.Unit else flat):Dot(flat), -1, 1))
			if distance < 3 then
				-- Close to something large its middle can be anywhere
				angle = 0.1 + math.min(angle, 1.6) * 0.3
			end
			if angle < FRONT then
				entry.At = Extents.nearest(box, position)
				consider(list, entry, angle + distance / range * 0.9 + bonus)
			end
		end
	end
	for _, object in Client.Canvas.List do
		if object.Live and not object.Done then
			for _, box in object.Boxes do
				local entry = { Id = object.Id, Object = object, Model = object.Model }
				-- In front, a thing that takes the colour on the brush comes first
				weigh(box, entry, if ray or Brush.wants(entry, Brush.Base) > 0 then 0 else 0.5)
			end
		end
	end
	for _, entry in Client.Blots.targets() do
		weigh({ Frame = CFrame.new(entry.Position), Half = Vector3.one * entry.Radius }, entry, -0.35)
	end
	local great = Client.GreatBlot.target()
	if great then
		weigh({ Frame = CFrame.new(great.Position), Half = Vector3.one * great.Radius }, great, if ray then 0 else -0.5)
	end
	table.sort(list, function(a, b)
		return a.Score < b.Score
	end)
	for index = 1, math.min(#list, 5) do
		local entry = list[index]
		if entry.Great or entry.Blot or not hidden(entry.At, entry.Model) then
			return entry
		end
	end
	return nil
end

-- Where the player points right now; nil with a gamepad or on a touch screen
local function pointer(): Ray?
	local point = Client.Device.Point
	if Client.Device.Kind == "Keys" and point then
		return Workspace.CurrentCamera:ScreenPointToRay(point.X, point.Y)
	end
	return nil
end

--------------------------------------------------------------------------------
-- PAINTING
--------------------------------------------------------------------------------
local function flight(from: Vector3, to: Vector3): number
	return math.clamp((to - from).Magnitude / 130, 0.12, 0.3)
end

local function deny(kind: string, base: string, target: any)
	local now = os.clock()
	if now - told > 0.7 then
		told = now
		Brush.Denied:Fire(kind, base, target)
	end
end

-- Paint for its own sake: it lands on whatever is there and dries up after a while
local function play(ray: Ray)
	local root = Client.Movement.Root
	local range = Client.State.brush().Range
	sight.FilterDescendantsInstances = { own.Character }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction.Unit * (range + 30), sight)
	if not hit or (hit.Position - root.Position).Magnitude > range then
		return
	end
	local base, at, normal = Brush.Base, hit.Position, hit.Normal
	local from = Client.Pose.tip(own)
	Client.Movement.face(at)
	Client.Pose.strike(own, base)
	Client.Sounds.play("Throw", from)
	Client.Fx.droplet(from, at, Hues.List[base].Main, flight(from, at), function()
		Client.Fx.blob(at + normal * 0.05, normal, Hues.List[base].Main, 1, 7)
		Client.Fx.splat(at, normal, Hues.List[base].Main, 0.8)
		Client.Sounds.play("Splash", at)
	end)
	number += 1
	Net.send("Splash", number, nil, base, at)
	Brush.Thrown:Fire(base, nil)
end

local function throw(target: any)
	local base = Brush.Base
	local from = Client.Pose.tip(own)
	local at = target.At
	local time = flight(from, at)
	local color = Hues.List[base].Main
	Client.Movement.face(at)
	Client.Pose.strike(own, base)
	Client.Sounds.play("Throw", from)
	if Brush.wants(target, base) < 1 then
		-- The wrong colour runs off again
		Client.Fx.droplet(from, at, color, time, function()
			Client.Fx.splat(at, Vector3.yAxis, color, 0.7)
			Client.Sounds.play("Wrong", at)
			if target.Object then
				Client.Alive.refuse(target.Object.Model)
			end
		end)
		deny("Wrong", base, target)
		return
	end
	number += 1
	pending[number] = { Id = target.Id, Base = base }
	onTheWay[target.Id] = onTheWay[target.Id] or {}
	onTheWay[target.Id][base] = (onTheWay[target.Id][base] or 0) + 1
	Client.State.setPot(base, math.max(0, Client.State.Pots[base] - 1))
	if target.Object then
		Client.Canvas.landing(target.Id, at, Client.State.clock() + time)
	end
	Client.Fx.droplet(from, at, color, time, function()
		Client.Fx.splat(at, Vector3.yAxis, color)
		Client.Sounds.play("Splash", at)
		if target.Blot or target.Great then
			Client.Sounds.note(base, 0.8, at)
		end
	end)
	Net.send("Splash", number, target.Id, base, at)
	Brush.Thrown:Fire(base, target)
end

local function splash(ray: Ray?)
	local now = os.clock()
	if now < ready or Client.Device.Busy or not Client.Movement.Root or not Client.State.Data or Client.Movement.Locked then
		return
	end
	local target = aim(ray)
	Brush.Target = target
	ready = now + Client.State.brush().Cooldown
	if not target then
		return play(ray or Workspace.CurrentCamera:ViewportPointToRay(Workspace.CurrentCamera.ViewportSize.X / 2, Workspace.CurrentCamera.ViewportSize.Y * 0.6))
	elseif target.Far then
		ready = now + 0.25
		return deny("Far", Brush.Base, target)
	elseif Brush.wants(target, Brush.Base) > 0 and Client.State.Pots[Brush.Base] < 1 then
		ready = now + 0.25
		Client.Sounds.play("Empty", Client.Pose.tip(own))
		return deny("Empty", Brush.Base, target)
	end
	throw(target)
end

-- Somebody else's splash
function Brush.others(player: Player, id: string?, base: string, at: Vector3)
	local from = Client.Pose.tip(player)
	local time = flight(from, at)
	local color = Hues.List[base].Main
	Client.Pose.strike(player, base)
	local object = id and Client.Canvas.Objects[id]
	local to = if object and object.Live then Extents.nearest(object.Box, from) else at
	if object then
		Client.Canvas.landing(id :: string, to, Client.State.clock() + time)
	end
	Client.Fx.droplet(from, to, color, time, function()
		Client.Fx.splat(to, Vector3.yAxis, color, 0.9)
		if not id then
			Client.Fx.blob(to + Vector3.new(0, 0.05, 0), Vector3.yAxis, color, 1, 7)
		end
		Client.Sounds.play("Splash", to, { Volume = 0.5 })
	end)
end

local function onPainted(count: number, result: string, base: string, left: number)
	local entry = pending[count]
	pending[count] = nil
	local flying = 0
	for _, other in pending do
		flying += if other.Base == base then 1 else 0
	end
	Client.State.setPot(base, math.max(0, left - flying))
	if entry then
		local list = onTheWay[entry.Id]
		if list then
			list[base] = math.max(0, (list[base] or 1) - 1)
		end
		if result == "Empty" then
			deny("Empty", base, nil)
		end
	end
end

function Brush.Init()
	glow = Instance.new("Highlight")
	glow.Name = "Aim"
	glow.FillTransparency = 1
	glow.OutlineColor = Hues.Paper
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = false
	glow.Parent = Workspace
	Net.on("Painted", onPainted)
	Client.Device.Pressed:Connect(function(action: string)
		if Hues.List[action] then
			Brush.choose(action)
		elseif action == "Next" then
			turn(1)
		elseif action == "Previous" then
			turn(-1)
		elseif action == "Paint" then
			splash(pointer())
		end
	end)
	Client.Device.Tapped:Connect(function(point: Vector2)
		splash(Workspace.CurrentCamera:ScreenPointToRay(point.X, point.Y))
	end)
end

function Brush.Start()
	Client.Canvas.Touched:Connect(function(object, base, at)
		Client.Sounds.note(base, 0.8, at)
		Client.Alive.hop(object.Model, 0.3)
	end)
	Client.Canvas.Finished:Connect(function(object, at)
		Client.Sounds.chord(object.Hue, at)
	end)
end

function Brush.Update(dt: number)
	if Client.Device.Painting then
		splash(pointer())
	end
	nextLook -= dt
	if nextLook <= 0 then
		nextLook = 0.06
		Brush.Target = if Client.Device.Busy or not Client.State.Data then nil else aim(pointer())
	end
	local target = Brush.Target
	local model = if target and target.Object and target.Object.Live and not target.Object.Done then target.Object.Model else nil
	if glow.Adornee ~= model then
		glow.Adornee = model
		glow.Enabled = model ~= nil
	end
	if model and target then
		glow.OutlineTransparency = if target.Far then 0.6 else 0
		glow.OutlineColor = if Brush.wants(target, Brush.Base) > 0 then Hues.List[Brush.Base].Main else Hues.Ink
	end
end

return Brush
