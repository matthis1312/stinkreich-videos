--!nonstrict
--[[
	Fx
	Paint that flies, snippets of paper, blobs on the ground, footprints. All of it is made
	of a fixed number of parts that are used again and again and moved with a single call
	per frame; how many there are depends on the quality setting.

		Fx.droplet(from, to, color, seconds, landed)   a splash on its way
		Fx.burst(at, colors, count, speed)             snippets fly in all directions
		Fx.blob(at, normal, color, radius, seconds)    a spot of paint
		Fx.ring(at, radius, color, seconds)            a circle that runs outwards
		Fx.warn(at, radius, seconds)                   ink is about to land here
		Fx.lob(from, to, color, seconds, size)         ink in a high arc
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)

local Fx = {}

local A, V = CFrame.Angles, Vector3.new
local sin, cos, pi, random = math.sin, math.cos, math.pi, math.random
local PARK = CFrame.new(0, 4000, 0)
local WHITE = Color3.new(1, 1, 1)
local INK = Hues.Ink

-- How many of each there may be, by quality
local MOST = {
	Snip = { 50, 130, 260 },
	Ball = { 34, 70, 120 },
	Disc = { 34, 70, 120 },
}
local SHARE = { 0.45, 0.8, 1.2 } -- of the number somebody asked for

local own = Players.LocalPlayer
local folder: Folder
local free: { [string]: { BasePart } } = { Snip = {}, Ball = {}, Disc = {} }
local made: { [string]: number } = { Snip = 0, Ball = 0, Disc = 0 }
local live: { any } = {} -- everything that is flying, growing or fading
local moved: { BasePart } = {}
local frames: { CFrame } = {}
local eye = Vector3.zero
local clock = 0
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include

Fx.Live = live

local function take(kind: string): BasePart?
	local part = table.remove(free[kind])
	if part then
		return part
	end
	if made[kind] >= MOST[kind][Client.Settings.Quality] then
		return nil
	end
	made[kind] += 1
	local new = Instance.new("Part")
	new.Name = kind
	new.Anchored = true
	new.CanCollide, new.CanQuery, new.CanTouch = false, false, false
	new.CastShadow = false
	new.Material = Enum.Material.SmoothPlastic
	new.TopSurface, new.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if kind == "Ball" then
		new.Shape = Enum.PartType.Ball
	elseif kind == "Disc" then
		new.Shape = Enum.PartType.Cylinder
	end
	new.CFrame = PARK
	new.Parent = folder
	return new
end

local function give(piece: any)
	moved[#moved + 1] = piece.Part
	frames[#frames + 1] = PARK
	table.insert(free[piece.Kind], piece.Part)
end

local function start(kind: string, color: Color3, size: Vector3, clear: number?, step: (any, number) -> boolean, piece: any): any
	local part = take(kind)
	if not part then
		return nil
	end
	part.Color = color
	part.Size = size
	part.Transparency = clear or 0
	piece.Part, piece.Kind, piece.Size, piece.Step, piece.Age = part, kind, size, step, 0
	table.insert(live, piece)
	return piece
end

local function put(piece: any, frame: CFrame)
	local index = #moved + 1
	moved[index] = piece.Part
	frames[index] = frame
end

local function near(at: Vector3, reach: number): boolean
	return (at - eye).Magnitude < reach
end

local function toss(): Vector3
	local angle, lift = random() * pi * 2, random()
	local flat = math.sqrt(1 - lift * lift * 0.8)
	return V(cos(angle) * flat, lift, sin(angle) * flat)
end

--------------------------------------------------------------------------------
-- SNIPPETS
--------------------------------------------------------------------------------
local function flutter(piece: any, dt: number): boolean
	if piece.Age > piece.Life then
		return false
	end
	piece.Velocity = (piece.Velocity + V(0, -piece.Weight * dt, 0)) * (1 - math.min(1, piece.Drag * dt))
	piece.Position += piece.Velocity * dt
	local rest = (piece.Life - piece.Age) / piece.Life
	if rest < 0.3 then
		piece.Part.Size = piece.Size * math.max(rest / 0.3, 0.05)
	end
	local turn = piece.Turn * piece.Age
	put(piece, CFrame.new(piece.Position) * A(turn.X, turn.Y, turn.Z))
	return true
end

local function snip(at: Vector3, color: Color3, velocity: Vector3, life: number, weight: number, drag: number, large: number?)
	local size = large or 1
	start("Snip", color, V(0.3 + random() * 0.45, 0.24 + random() * 0.3, 0.06) * size, 0, flutter, {
		Position = at,
		Velocity = velocity,
		Life = life,
		Weight = weight,
		Drag = drag,
		Turn = V(random() - 0.5, random() - 0.5, random() - 0.5) * 16,
	})
end
Fx.snip = snip

function Fx.burst(at: Vector3, colors: { Color3 }, count: number, speed: number)
	if not near(at, 190) then
		return
	end
	for index = 1, math.ceil(count * SHARE[Client.Settings.Quality]) do
		snip(at, colors[index % #colors + 1], toss() * speed * (0.45 + random() * 0.6) + V(0, speed * 0.25, 0), 0.9 + random() * 0.8, 30, 1.5)
	end
end

--------------------------------------------------------------------------------
-- SPOTS
--------------------------------------------------------------------------------
-- A cylinder lying on a surface: its axis is X
local function lying(at: Vector3, normal: Vector3): CFrame
	local up = if math.abs(normal.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt(at, at + normal, up) * A(0, pi / 2, 0)
end

local function spot(piece: any, _dt: number): boolean
	if piece.Age > piece.Life then
		return false
	end
	local grow = math.min(1, piece.Age / 0.16)
	local rest = piece.Life - piece.Age
	local share = (1 - (1 - grow) ^ 3) * math.min(1, rest / 0.6)
	if share ~= piece.Share then
		piece.Share = share
		piece.Part.Size = V(piece.Size.X, piece.Size.Y * share + 0.05, piece.Size.Z * share + 0.05)
	end
	if not piece.Placed then
		piece.Placed = true
		put(piece, piece.Frame)
	end
	return true
end

function Fx.blob(at: Vector3, normal: Vector3, color: Color3, radius: number, seconds: number)
	if not near(at, 170) then
		return
	end
	local frame = lying(at, normal)
	start("Disc", color, V(0.1, radius * 2, radius * 2), 0, spot, { Life = seconds, Frame = frame })
	for index = 1, if Client.Settings.Quality > 1 then 3 else 1 do
		local angle = random() * pi * 2
		local small = radius * (0.24 + random() * 0.22)
		start("Disc", color, V(0.08, small * 2, small * 2), 0, spot, { Life = seconds * (0.7 + random() * 0.2), Frame = frame * CFrame.new(0, cos(angle + index * 2) * radius * 1.24, sin(angle + index * 2) * radius * 1.24) })
	end
end

local function spread(piece: any, _dt: number): boolean
	local share = piece.Age / piece.Life
	if share >= 1 then
		return false
	end
	local reach = piece.Reach * (1 - (1 - share) ^ 2)
	piece.Part.Size = V(0.08, reach * 2, reach * 2)
	piece.Part.Transparency = 0.35 + share * 0.65
	put(piece, piece.Frame)
	return true
end

function Fx.ring(at: Vector3, radius: number, color: Color3, seconds: number)
	if near(at, 170) then
		start("Disc", color, V(0.08, 0.1, 0.1), 0.35, spread, { Life = seconds, Reach = radius, Frame = lying(at, Vector3.yAxis) })
	end
end

local function fill(piece: any, _dt: number): boolean
	local share = piece.Age / piece.Life
	if share >= 1 then
		return false
	end
	if piece.Grows then
		piece.Part.Size = V(0.08, piece.Reach * 2 * share + 0.05, piece.Reach * 2 * share + 0.05)
	end
	put(piece, piece.Frame)
	return true
end

-- Dark ink with a white rim: seen on grey and on coloured ground alike
function Fx.warn(at: Vector3, radius: number, seconds: number)
	if seconds <= 0 or not near(at, 240) then
		return
	end
	start("Disc", WHITE, V(0.06, radius * 2 + 0.7, radius * 2 + 0.7), 0.1, fill, { Life = seconds, Reach = radius, Frame = lying(at + V(0, 0.1, 0), Vector3.yAxis) })
	start("Disc", INK:Lerp(WHITE, 0.45), V(0.06, radius * 2, radius * 2), 0.1, fill, { Life = seconds, Reach = radius, Frame = lying(at + V(0, 0.14, 0), Vector3.yAxis) })
	start("Disc", INK, V(0.06, 0.1, 0.1), 0, fill, { Life = seconds, Reach = radius, Grows = true, Frame = lying(at + V(0, 0.18, 0), Vector3.yAxis) })
end

--------------------------------------------------------------------------------
-- DROPS
--------------------------------------------------------------------------------
local function arc(piece: any, _dt: number): boolean
	local share = (piece.Age - piece.Wait) / piece.Life
	if share < 0 then
		put(piece, PARK)
		return true
	elseif share >= 1 then
		if piece.Landed then
			piece.Landed()
		end
		return false
	end
	local to = if piece.Target then piece.Target() else piece.To
	local at = piece.From:Lerp(to, share) + V(0, sin(share * pi) * piece.High, 0)
	local ahead = (to - piece.From) + V(0, cos(share * pi) * piece.High * pi, 0)
	put(piece, if ahead.Magnitude > 0.1 then CFrame.lookAlong(at, ahead) else CFrame.new(at))
	return true
end

-- A splash in the air, with a tail of smaller drops
function Fx.droplet(from: Vector3, to: Vector3, color: Color3, seconds: number, landed: (() -> ())?)
	local high = math.min((to - from).Magnitude * 0.1, 5)
	local first = start("Ball", color, Vector3.one * 1, 0, arc, { From = from, To = to, High = high, Life = seconds, Wait = 0, Landed = landed })
	if not first and landed then
		task.delay(seconds, landed)
	end
	if near(from, 150) then
		for index = 1, Client.Settings.Quality do
			start("Ball", color, Vector3.one * (0.8 - index * 0.17), 0, arc, { From = from, To = to, High = high, Life = seconds, Wait = index * 0.022 })
		end
	end
end

-- Paint hits something: a spot, a few drops, a few snippets
function Fx.splat(at: Vector3, normal: Vector3, color: Color3, strength: number?)
	local size = strength or 1
	if not near(at, 170) then
		return
	end
	for index = 1, 2 + Client.Settings.Quality * 2 do
		local direction = (normal + toss() * V(1.6, 0.9, 1.6) - V(0, 0.2, 0)).Unit
		snip(at, if index % 3 == 0 then color:Lerp(WHITE, 0.4) else color, direction * (9 + random() * 9) * size, 0.45 + random() * 0.35, 46, 1, size)
	end
end

function Fx.lob(from: Vector3, to: Vector3, color: Color3, seconds: number, size: number, high: number?)
	local ball = start("Ball", color, Vector3.one * size * 1.5, 0, arc, {
		From = from,
		To = to,
		High = high or math.max(4, (to - from).Magnitude * 0.34),
		Life = seconds,
		Wait = 0,
		Landed = function()
			Fx.blob(to + V(0, 0.08, 0), Vector3.yAxis, color, size * 1.9, 2.6)
			Fx.splat(to + V(0, 0.5, 0), Vector3.yAxis, color, 0.8 + size * 0.3)
			if near(to, 90) then
				Client.Sounds.play("Blotch", to)
			end
		end,
	})
	if ball then
		start("Ball", color, Vector3.one * size * 0.9, 0, arc, { From = from, To = to, High = high or math.max(4, (to - from).Magnitude * 0.34), Life = seconds, Wait = 0.05 })
	end
end

-- Colour that a Blot sucks out of a thing
function Fx.sip(from: Vector3, puppet: any, color: Color3)
	if near(from, 120) then
		start("Ball", color, Vector3.one * (0.5 + random() * 0.3), 0, arc, {
			From = from + V(random() - 0.5, random(), random() - 0.5) * 2,
			High = 1.5,
			Life = 0.55,
			Wait = 0,
			Target = function()
				return if puppet.Base then puppet.Base.Position + V(0, 1.2, 0) else from
			end,
		})
	end
end

-- Something earned flies to the player
function Fx.collect(from: Vector3, color: Color3, count: number, arrived: ((number) -> ())?)
	local amount = math.min(count, 3 + Client.Settings.Quality * 3)
	for index = 1, amount do
		local side = from + toss() * 3
		start("Ball", if index % 2 == 0 then color else color:Lerp(WHITE, 0.45), Vector3.one * 0.55, 0, arc, {
			From = side,
			High = 3 + random() * 4,
			Life = 0.55 + random() * 0.25,
			Wait = index * 0.045,
			Target = Client.Movement.position,
			Landed = arrived and function()
				arrived(index)
			end,
		})
	end
end

--------------------------------------------------------------------------------
-- SMALL THINGS THAT HAPPEN ALL THE TIME
--------------------------------------------------------------------------------
local function puff(piece: any, dt: number): boolean
	local share = piece.Age / piece.Life
	if share >= 1 then
		return false
	end
	piece.Position += piece.Velocity * dt
	local size = piece.Size * (sin(math.min(1, share * 1.2) * pi * 0.84) + 0.1)
	piece.Part.Size = size
	put(piece, CFrame.new(piece.Position + V(sin(piece.Age * 2 + piece.Seed) * 0.5, 0, 0)))
	return true
end

function Fx.puff(at: Vector3, color: Color3, size: number, velocity: Vector3, life: number)
	start("Ball", color, Vector3.one * size, 0, puff, { Position = at, Velocity = velocity, Life = life, Seed = random() * 6 })
end

local chimneys: { [any]: { Attachment } } = {}
local springs: { any } = {}
local nextPuff, nextBubble = 0, 0

local function smoke(dt: number)
	nextPuff -= dt
	if nextPuff <= 0 then
		nextPuff = 0.5
		for object, points in chimneys do
			if object.Done and object.Live and near(object.Position, 150) then
				for _, point in points do
					Fx.puff(point.WorldPosition, Color3.fromRGB(255, 250, 244), 1.7 + random() * 0.8, V(1.1, 2.7, -0.4), 2.6)
				end
			end
		end
	end
	nextBubble -= dt
	if nextBubble <= 0 then
		nextBubble = 0.2
		for _, spring in springs do
			if spring.Point and near(spring.Point.WorldPosition, 110) and random() < 0.6 then
				local from = spring.Point.WorldPosition + V((random() - 0.5) * 5, 0, (random() - 0.5) * 5)
				Fx.puff(from, if random() < 0.5 then Hues.List[spring.Base].Light else Hues.List[spring.Base].Main, 0.7 + random() * 0.6, V(0, 1.6 + random() * 2, 0), 0.9)
			end
		end
	end
end

-- Each place has something of its own in the air, once it has colour
local DRIFT: { [string]: any } = {
	Village = { Fall = -1.1, Colors = { "Red", "Yellow", "Blue" }, Size = 0.8 },
	Meadow = { Fall = -1.4, Colors = { "Red", "Violet", "Yellow" }, Size = 1.1 },
	Bay = { Fall = 1.2, Colors = { "Blue", "Blue" }, Size = 0.8, Ball = true },
	Hills = { Fall = 1.6, Colors = { "Orange", "Yellow", "Red" }, Size = 0.7 },
	Isles = { Fall = -0.7, Colors = { "Yellow", "Violet", "Blue" }, Size = 0.8 },
}
local nextDrift = 0

local function floating(piece: any, dt: number): boolean
	local share = piece.Age / piece.Life
	if share >= 1 or not near(piece.Position, 90) then
		return false
	end
	piece.Position += V(1.6 + sin(piece.Age + piece.Seed) * 1.4, piece.Fall + sin(piece.Age * 1.7 + piece.Seed) * 0.6, cos(piece.Age * 0.8 + piece.Seed) * 1.4) * dt
	local size = math.min(1, math.min(share, 1 - share) * 6)
	if size < 1 or not piece.Full then
		piece.Full = size >= 1
		piece.Part.Size = piece.Size * math.max(size, 0.05)
	end
	local turn = piece.Age * 1.4 + piece.Seed
	put(piece, CFrame.new(piece.Position) * A(turn, turn * 0.7, sin(turn)))
	return true
end

local function drift(dt: number)
	nextDrift -= dt
	if nextDrift > 0 then
		return
	end
	local name: any = own:GetAttribute("District") or "Village"
	local level = Client.Land.levelAt(name)
	nextDrift = (0.7 - 0.5 * level) / SHARE[Client.Settings.Quality]
	local look = DRIFT[name]
	local camera = Workspace.CurrentCamera.CFrame
	local at = camera.Position + camera.LookVector * (20 + random() * 30) + V((random() - 0.5) * 60, (random() - 0.3) * 20, (random() - 0.5) * 60)
	local hue = Hues.List[look.Colors[random(1, #look.Colors)]]
	local color = Hues.sketch(hue.Light):Lerp(hue.Light, math.clamp(level * 1.3, 0, 1))
	local size = if look.Ball then Vector3.one * 0.6 * look.Size else V(0.6, 0.4, 0.06) * look.Size
	start(if look.Ball then "Ball" else "Snip", color, size, if look.Ball then 0.35 else 0, floating, { Position = at, Life = 7, Fall = look.Fall, Seed = random() * 6 })
end

-- Footprints for everybody who wears some
local strides: { [Player]: any } = {}
local PRINTS: { [string]: { any } } = {
	Dots = { { Hues.List.Blue.Main }, 1 },
	Hearts = { { Hues.List.Red.Light, Hues.List.Red.Main }, 2 },
	Stars = { { Hues.List.Yellow.Main, Hues.List.Yellow.Light }, 3 },
	Petals = { { Color3.fromRGB(255, 176, 204), Color3.fromRGB(255, 226, 236) }, 5 },
	Spectrum = { {}, 1 },
}
for _, name in Hues.Order do
	table.insert(PRINTS.Spectrum[1], Hues.List[name].Main)
end

local function print(player: Player, at: Vector3, direction: Vector3, stride: any)
	local look = PRINTS[tostring(player:GetAttribute("Trail"))]
	if not look then
		return
	end
	stride.Count += 1
	local color = look[1][stride.Count % #look[1] + 1]
	local side = if stride.Count % 2 == 0 then 1 else -1
	local frame = CFrame.lookAlong(at, direction) * CFrame.new(side * 0.6, 0.07, 0)
	local kind = look[2]
	if kind == 1 then
		start("Disc", color, V(0.08, 1, 1), 0, spot, { Life = 3.4, Frame = frame * A(0, 0, pi / 2) })
	elseif kind == 2 then
		-- Two rounds and a tip make a heart
		for lobe = -1, 1, 2 do
			start("Disc", color, V(0.08, 0.66, 0.66), 0, spot, { Life = 3.4, Frame = frame * CFrame.new(lobe * 0.26, 0, -0.16) * A(0, 0, pi / 2) })
		end
		start("Snip", color, V(0.62, 0.08, 0.62), 0, fill, { Life = 3.2, Reach = 1, Frame = frame * CFrame.new(0, 0, 0.1) * A(0, pi / 4, 0) })
	elseif kind == 3 then
		for turn = 0, 2 do
			start("Snip", color, V(0.28, 0.08, 1.2), 0, fill, { Life = 3.2, Reach = 1, Frame = frame * A(0, turn * pi / 3, 0) })
		end
	else
		for petal = 1, 3 do
			snip(at + V(random() - 0.5, 0.5, random() - 0.5), color, V(random() - 0.5, 1 + random() * 1.5, random() - 0.5) * 3, 1.3, 9, 2, if petal == 1 then 1.2 else 0.8)
		end
	end
end

local function footprints(dt: number)
	for _, player in Players:GetPlayers() do
		local trail = player:GetAttribute("Trail")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not trail or trail == "" or not root or not near(root.Position, 110) then
			strides[player] = nil
			continue
		end
		local velocity = root.AssemblyLinearVelocity
		local flat = V(velocity.X, 0, velocity.Z)
		if flat.Magnitude < 4 or math.abs(velocity.Y) > 5 then
			continue
		end
		local stride = strides[player] or { Way = 0, Count = 0 }
		strides[player] = stride
		stride.Way += flat.Magnitude * dt
		if stride.Way > 3.6 then
			stride.Way = 0
			local hit = Workspace:Raycast(root.Position, V(0, -6, 0), ground)
			if hit then
				print(player, hit.Position, flat.Unit, stride)
			end
		end
	end
end

-- What a colour does to a player can be seen
local nextTrail = 0
local function carried(dt: number)
	nextTrail -= dt
	local root = Client.Movement.Root
	if nextTrail > 0 or not root then
		return
	end
	local mode, at = Client.Movement.Mode, root.Position
	if mode == "Ride" then
		nextTrail = 0.05
		snip(at + V((random() - 0.5) * 3, -2, (random() - 0.5) * 3), if random() < 0.4 then WHITE else Hues.List.Blue.Light, V(random() - 0.5, 1.3, random() - 0.5) * 8, 0.6, 30, 1, 1.2)
	elseif mode == "Fly" then
		nextTrail = 0.045
		local hue = Hues.List[Hues.Order[random(1, 6)]]
		snip(at - V(0, 1, 0), hue.Main, V(random() - 0.5, random() - 0.5, random() - 0.5) * 4, 1.2, 6, 1.4, 1.3)
	elseif Client.Movement.Fast > 0.4 then
		nextTrail = 0.05
		snip(at + V((random() - 0.5) * 2, -2.4 + random() * 2, (random() - 0.5) * 2), Hues.List.Orange.Light, -root.AssemblyLinearVelocity * 0.1 + V(0, 2, 0), 0.5, 8, 2, 1.1)
	elseif Client.Movement.Lifted then
		nextTrail = 0.07
		snip(at + V((random() - 0.5) * 7, -4, (random() - 0.5) * 7), Hues.List.Red.Light, V(0, 24, 0), 0.8, -4, 0.6)
	elseif Client.Movement.Light and mode ~= "Walk" then
		nextTrail = 0.1
		Fx.puff(at + V((random() - 0.5) * 4, -2.5, (random() - 0.5) * 4), Hues.List.Violet.Light, 0.5, V(0, 2, 0), 1)
	else
		nextTrail = 0.1
	end
end

-- Confetti from the sky for a few seconds
local party = nil
function Fx.party(seconds: number, hues: { string })
	party = { Left = seconds, Hues = hues }
end

local function celebrate(dt: number)
	if not party then
		return
	end
	party.Left -= dt
	local camera = Workspace.CurrentCamera.CFrame
	for _ = 1, Client.Settings.Quality do
		local at = camera.Position + camera.LookVector * (14 + random() * 26) + V((random() - 0.5) * 50, 14 + random() * 8, (random() - 0.5) * 50)
		local hue = Hues.List[party.Hues[random(1, #party.Hues)]]
		snip(at, if random() < 0.5 then hue.Main else hue.Light, V(random() - 0.5, -0.5, random() - 0.5) * 8, 2.6, 9, 1.2, 1.5)
	end
	if party.Left <= 0 then
		party = nil
	end
end

--------------------------------------------------------------------------------
-- START AND FRAME
--------------------------------------------------------------------------------
function Fx.groundBelow(at: Vector3, reach: number?): Vector3?
	local hit = Workspace:Raycast(at, V(0, -(reach or 30), 0), ground)
	return if hit then hit.Position else nil
end

function Fx.Init()
	folder = Instance.new("Folder")
	folder.Name = "Fx"
	folder.Parent = Workspace
	ground.FilterDescendantsInstances = { Workspace.Map, Workspace.Buildings, Workspace.InteractiveObjects }
	Net.on("Event", function(kind: string, details: any)
		if kind == "Bloom" and own:GetAttribute("District") == details.District then
			Fx.party(7, Hues.Order)
		elseif kind == "Rainbow" or kind == "GreatWon" then
			Fx.party(10, Hues.Order)
		end
	end)
	Net.on("Splat", function(player: Player, id: string?, base: string, at: Vector3)
		Client.Brush.others(player, id, base, at)
	end)
end

function Fx.Start()
	Client.Canvas.Finished:Connect(function(object, at)
		local hue = Hues.List[object.Hue]
		local half = object.Box.Half
		Fx.burst(object.Box.Frame.Position + V(0, half.Y * 0.5, 0), { hue.Main, hue.Light, hue.Pale }, math.clamp(8 + half.Magnitude * 2, 10, 34), 14 + math.min(half.Magnitude, 12))
		local low = object.Box.Frame.Position - V(0, half.Y - 0.2, 0)
		Fx.ring(low, math.max(half.X, half.Z) + 5, hue.Light, 0.6)
		Fx.splat(at, V(0, 1, 0), hue.Main)
	end)
	Client.Canvas.Faded:Connect(function(object)
		Fx.burst(object.Box.Frame.Position, { Color3.fromRGB(200, 196, 190), INK }, 5, 9)
	end)
	local function chimney(object: any)
		local points = {}
		for _, point in object.Model:GetDescendants() do
			if point:IsA("Attachment") and point.Name == "Smoke" then
				table.insert(points, point)
			end
		end
		chimneys[object] = (if #points > 0 then points else nil) :: any
	end
	for _, object in Client.Canvas.List do
		chimney(object)
	end
	Client.Canvas.Finished:Connect(chimney)
	local function spring(model: Model)
		table.insert(springs, { Base = model:GetAttribute("Spring"), Point = model:FindFirstChild("Paint", true), Model = model, Position = model:GetPivot().Position })
	end
	for _, model in CollectionService:GetTagged("Spring") do
		spring(model)
	end
	CollectionService:GetInstanceAddedSignal("Spring"):Connect(spring)
	Fx.Springs = springs
	Client.Movement.Landed:Connect(function(speed)
		if speed > 42 then
			local root = Client.Movement.Root
			local at = root and Fx.groundBelow(root.Position, 6)
			if at then
				Fx.ring(at + V(0, 0.1, 0), 3.4, WHITE, 0.35)
				Client.Sounds.play("Land", at)
			end
		end
	end)
	Client.Movement.Bounced:Connect(function(object, far)
		local hue = Hues.List[object.Hue]
		local at = object.Top or object.Position
		Fx.ring(at + V(0, 0.15, 0), if far then 11 else 7, hue.Light, 0.45)
		Fx.burst(at, { hue.Main, hue.Light, WHITE }, if far then 26 else 12, if far then 26 else 15)
		Client.Alive.hop(object.Model, 0.6)
		Client.Sounds.play(if far then "Launch" else "Bounce", at)
	end)
end

function Fx.Update(dt: number)
	clock += dt
	eye = Workspace.CurrentCamera.CFrame.Position
	smoke(dt)
	drift(dt)
	footprints(dt)
	carried(dt)
	celebrate(dt)
	for index = #live, 1, -1 do
		local piece = live[index]
		piece.Age += dt
		if not piece.Step(piece, dt) then
			live[index] = live[#live]
			table.remove(live)
			give(piece)
		end
	end
	if #moved > 0 then
		Workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

return Fx
