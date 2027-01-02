--!nonstrict
--[[
	Movement
	Running and jumping are Roblox' own. This adds what the colours do with a player:

	  Yellow  drums throw you up, some of them all the way to another place
	  Blue    streams carry you along
	  Red     warm air lifts an open parasol
	  Orange  strips make you fast, some end in a great leap
	  Violet  moon lamps take away your weight
	  and holding jump in the air opens the parasol

	The player's own device moves its character in Roblox, so all of it happens here.

		Movement.Mode     Walk, Air, Glide, Ride (stream), Fly (to a goal)
		Movement.Changed  (mode, before)
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Extents = require(ReplicatedStorage.Modules.Extents)
local Gear = require(ReplicatedStorage.Modules.Gear)
local Net = require(ReplicatedStorage.Modules.Net)
local Ribbon = require(ReplicatedStorage.Modules.Ribbon)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Movement = {}

Movement.Mode = "Walk"
Movement.Changed = Signal.new()
Movement.Bounced = Signal.new() -- (object, far)
Movement.Landed = Signal.new() -- (speed)
Movement.Stepped = Signal.new() -- (position) one footstep
Movement.Fast = 0 -- 0 to 1, how much of the orange speed is left
Movement.Light = false -- near a moon lamp
Movement.Lifted = false -- warm air under the parasol
Movement.Inked = 0 -- seconds
Movement.Locked = false -- during the title and when talking

local WALK, GLIDE, RUSH, RIDE = 22, 27, 58, 46
local FALL, SOFTFALL = -12, -9 -- with an open parasol, and with a companion that helps
local SOARING = 70 -- gravity of a flight to a goal; slower than falling, so it can be enjoyed
local TORN = 60 -- studs away from where a colour carries the player: the server has moved it

local player = Players.LocalPlayer
local humanoid, root = nil, nil
local jumpHeld, jumpFresh = false, false
local airborne, grounded = 0, true
local fallSpeed = 0
local flight, ride = nil, nil
local rideAgain = 0
local stepped: any = nil -- the stream that was left last, until the player is out of its reach
local bounceAgain = 0
local stride = 0
local streams: { [any]: any } = {}

Movement.Root = nil :: BasePart?
Movement.Humanoid = nil :: Humanoid?

local function setMode(mode: string)
	if Movement.Mode ~= mode then
		local before = Movement.Mode
		Movement.Mode = mode
		Movement.Changed:Fire(mode, before)
	end
end

local function feet(): number
	return humanoid.HipHeight + root.Size.Y / 2
end

-- Is the player standing on this thing right now?
function Movement.standsOn(object: any): boolean
	if not root then
		return false
	end
	local point = object.Box.Frame:PointToObjectSpace(root.Position)
	local half = object.Box.Half
	return math.abs(point.X) < half.X + 1 and math.abs(point.Z) < half.Z + 1 and point.Y > -half.Y
end

function Movement.position(): Vector3
	return if root then root.Position else Workspace.CurrentCamera.CFrame.Position
end

-- Turns somebody who stands still towards a point
function Movement.face(at: Vector3)
	if not root or not humanoid or humanoid.MoveDirection.Magnitude > 0.1 or flight or ride then
		return
	end
	local offset = at - root.Position
	local level = Vector3.new(offset.X, 0, offset.Z)
	if level.Magnitude > 1.5 then
		root.CFrame = CFrame.lookAlong(root.Position, level)
	end
end

--------------------------------------------------------------------------------
-- FLYING TO A GOAL
--------------------------------------------------------------------------------
-- A high arc from here to there, as regular as if it were drawn
local function fly(goal: Vector3, apex: number, object: any)
	local from = root.Position
	local to = goal + Vector3.new(0, feet(), 0)
	local top = math.max(apex, from.Y + 8, to.Y + 6)
	local up, down = math.sqrt(2 * (top - from.Y) / SOARING), math.sqrt(2 * (top - to.Y) / SOARING)
	flight = { From = from, To = to, Rise = SOARING * up, Time = 0, Length = up + down, Object = object }
	ride = nil
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	setMode("Fly")
end

local function flightAt(time: number): Vector3
	local alpha = math.clamp(time / flight.Length, 0, 1)
	local y = flight.From.Y + flight.Rise * time - SOARING * time * time / 2
	return Vector3.new(flight.From.X + (flight.To.X - flight.From.X) * alpha, y, flight.From.Z + (flight.To.Z - flight.From.Z) * alpha)
end

-- Gives the speed that brings the body to `target` within this step
local function follow(target: Vector3, dt: number)
	local speed = (target - root.Position) / dt
	if speed.Magnitude > 260 then
		speed = speed.Unit * 260
	end
	root.AssemblyLinearVelocity = speed
end

-- Travelling by map or falling into the sea ends whatever carries the player. Without this a
-- stream would drag somebody back across the whole world.
local function torn(expected: Vector3): boolean
	if (root.Position - expected).Magnitude < TORN then
		return false
	end
	flight, ride, stepped = nil, nil, nil
	root.AssemblyLinearVelocity = Vector3.zero
	setMode("Air")
	return true
end

local function soar(dt: number)
	if torn(flightAt(flight.Time)) then
		return
	end
	flight.Time += dt
	if flight.Time >= flight.Length then
		local speed = (flight.To - flight.From) / flight.Length
		flight = nil
		root.AssemblyLinearVelocity = Vector3.new(speed.X * 0.25, -20, speed.Z * 0.25)
		setMode("Air")
		return
	end
	follow(flightAt(flight.Time), dt)
end

--------------------------------------------------------------------------------
-- YELLOW
--------------------------------------------------------------------------------
local function bounce(now: number)
	if now < bounceAgain or root.AssemblyLinearVelocity.Y > 3 then
		return
	end
	local low = root.Position.Y - feet()
	for _, object in Client.Canvas.List do
		if object.Fn ~= "Bounce" or not object.Done or not object.Live then
			continue
		end
		local model = object.Model
		local top = object.Top
		if not top then
			local point = model:FindFirstChild("Top", true)
			top = if point then point.WorldPosition else object.Position
			object.Top = top
		end
		local dx, dz = root.Position.X - top.X, root.Position.Z - top.Z
		local radius = (model:GetAttribute("Radius") or 4) + 0.8
		if dx * dx + dz * dz > radius * radius or low < top.Y - 1.4 or low > top.Y + 1.1 then
			continue
		end
		bounceAgain = now + 0.35
		local height = model:GetAttribute("Height") or 20
		if Gear.perk(Client.State.Data) == "Bounce" then
			height *= 1.12
		end
		local goal = model:GetAttribute("Goal")
		if goal then
			fly(goal, top.Y + height, object)
		else
			local velocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.sqrt(2 * Workspace.Gravity * height), velocity.Z)
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		airborne = 0
		Movement.Bounced:Fire(object, goal ~= nil)
		return
	end
end

--------------------------------------------------------------------------------
-- BLUE
--------------------------------------------------------------------------------
local function streamOf(object: any): any
	local stream = streams[object]
	if not stream or stream.Model ~= object.Model then
		stream = Ribbon.of(object.Model)
		if stream then
			stream.Model = object.Model
			streams[object] = stream
		end
	end
	return stream
end

local function stepIn(now: number)
	local position = root.Position
	local low = position.Y - feet()
	local still = false
	for _, object in Client.Canvas.List do
		if object.Fn ~= "Stream" or not object.Done or not object.Live or Extents.distance(object.Box, position) > 6 then
			continue
		end
		local stream = streamOf(object)
		if not stream then
			continue
		end
		local best, closest = Ribbon.nearest(stream, Vector3.new(position.X, low, position.Z))
		-- The pools at the ends are wider than the stream
		local near = best.S < 2 or best.S > stream.Length - 2
		if closest < stream.Width / 2 + (if near then 2.2 else 1.2) and math.abs(low - best.At.Y) < 3 then
			local _, direction = Ribbon.at(stream, best.S)
			if object == stepped then
				-- Whoever has just got out is left in peace, unless they turn around and walk in
				still = true
				local into = if best.S < stream.Length / 2 then direction else -direction
				if now < rideAgain or humanoid.MoveDirection:Dot(into) < 0.4 then
					continue
				end
			end
			local way
			if best.S < stream.Length * 0.12 then
				way = 1
			elseif best.S > stream.Length * 0.88 then
				way = -1
			else
				way = if (root.AssemblyLinearVelocity + humanoid.MoveDirection * 10):Dot(direction) >= 0 then 1 else -1
			end
			ride = { Stream = stream, S = best.S, Way = way, Speed = math.max(16, root.AssemblyLinearVelocity.Magnitude * 0.7), Time = 0, Object = object }
			stepped = nil
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			setMode("Ride")
			return
		end
	end
	if not still and now >= rideAgain then
		stepped = nil
	end
end

local function carry(dt: number, now: number)
	local stream = ride.Stream
	if torn((Ribbon.at(stream, math.clamp(ride.S, 0, stream.Length)))) then
		return
	end
	ride.Time += dt
	ride.Speed += (RIDE - ride.Speed) * math.min(1, dt * 2.4)
	ride.S += ride.Way * ride.Speed * dt
	local at, direction = Ribbon.at(stream, math.clamp(ride.S, 0, stream.Length))
	direction *= ride.Way
	Movement.Heading = direction
	local jumped = jumpFresh and ride.Time > 0.3
	if ride.S <= 0 or ride.S >= stream.Length or jumped then
		-- Whoever was carried up high only steps out: up there is little room
		local first, last = stream.Points[1].At.Y, stream.Points[#stream.Points].At.Y
		local climbed = not jumped and (last - first) * ride.Way > 20
		stepped = ride.Object
		ride = nil
		rideAgain = now + 0.7
		jumpFresh = false
		local flat = Vector3.new(direction.X, 0, direction.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
		-- Clear of the ground first: the pools at the ends lie half in it, and somebody who stands
		-- does not fly
		root.CFrame += Vector3.new(0, 0.8, 0)
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		root.AssemblyLinearVelocity = flat * (if jumped then 30 elseif climbed then 12 else 32) + Vector3.new(0, if jumped then 50 elseif climbed then 24 else 36, 0)
		setMode("Air")
		return
	end
	local sway = math.sin(ride.Time * 3) * 0.12
	follow(at + Vector3.new(0, feet() - 0.7 + sway, 0), dt)
	root.CFrame = CFrame.lookAlong(root.Position, Vector3.new(direction.X, 0, direction.Z))
end

--------------------------------------------------------------------------------
-- RED, ORANGE, VIOLET
--------------------------------------------------------------------------------
-- The warm air at a place: how far it still goes up
local function warmth(position: Vector3): (any, number)
	for _, object in Client.Canvas.List do
		if object.Fn ~= "Lift" or not object.Done or not object.Live then
			continue
		end
		local model = object.Model
		if not object.LiftAt then
			local point = model:FindFirstChild("Lift", true)
			object.LiftAt = if point then point.WorldPosition else object.Position
		end
		local from = object.LiftAt
		local dx, dz = position.X - from.X, position.Z - from.Z
		local radius = (model:GetAttribute("Radius") or 4.5) + 1.6
		local top = from.Y + (model:GetAttribute("Height") or 40)
		if dx * dx + dz * dz < radius * radius and position.Y > from.Y - 2 and position.Y < top + 6 then
			return object, top - position.Y
		end
	end
	return nil, 0
end

local function strip(): any
	local position = root.Position
	for _, object in Client.Canvas.List do
		if object.Fn == "Rush" and object.Done and object.Live then
			local point = object.Pivot:PointToObjectSpace(position)
			local width, length = object.Model:GetAttribute("Width") or 7, object.Model:GetAttribute("Length") or 24
			if math.abs(point.X) < width / 2 + 0.8 and math.abs(point.Z) < length / 2 + 1 and point.Y > 0 and point.Y < feet() + 2.4 then
				return object, point, length
			end
		end
	end
	return nil
end

local function weightless(): boolean
	for _, object in Client.Canvas.List do
		if object.Fn == "Float" and object.Done and object.Live and (object.Position - root.Position).Magnitude < (object.Model:GetAttribute("Radius") or 20) then
			return true
		end
	end
	return false
end

local function rush(dt: number)
	local object, point, length = strip()
	local velocity = root.AssemblyLinearVelocity
	if object then
		if Movement.Fast < 0.2 then
			Client.Sounds.play("Rush", root.Position)
		end
		Movement.Fast = 1
		local goal = object.Model:GetAttribute("Goal")
		local forward = object.Pivot.LookVector
		-- The far end of a run-up is a ramp
		if goal and point.Z < -length / 2 + 3.5 and velocity:Dot(forward) > 20 and not flight then
			fly(goal, math.max(root.Position.Y, goal.Y) + 26, object)
			Movement.Bounced:Fire(object, true)
		end
	else
		Movement.Fast = math.max(0, Movement.Fast - dt / 0.7)
	end
end

--------------------------------------------------------------------------------
-- EVERY STEP
--------------------------------------------------------------------------------
local function walkSpeed(): number
	if Movement.Locked then
		return 0
	end
	local speed = if Movement.Mode == "Glide" then GLIDE else WALK
	speed += (RUSH - speed) * Movement.Fast
	if Movement.Inked > 0 then
		speed *= Rules.Inked.Slow
	end
	return speed
end

local function glide(dt: number, now: number)
	local velocity = root.AssemblyLinearVelocity
	local air, rest = warmth(root.Position)
	local open = jumpHeld and airborne > 0.12 and (velocity.Y < 4 or (air ~= nil and velocity.Y < 30))
	if Movement.Mode == "Glide" and jumpHeld then
		open = true
	end
	if not open or Movement.Locked then
		if Movement.Mode == "Glide" then
			setMode("Air")
		end
		Movement.Lifted = false
		return
	end
	setMode("Glide")
	Movement.Lifted = air ~= nil and rest > 0
	if Movement.Lifted then
		-- Slower near the top, so that it ends in hovering and not in a bump
		local goal = math.clamp(rest * 2.2, -2, 27)
		local y = velocity.Y + math.clamp(goal - velocity.Y, -240 * dt, 130 * dt)
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, y + Workspace.Gravity * dt, velocity.Z)
	else
		local least = if Gear.perk(Client.State.Data) == "Glide" then SOFTFALL else FALL
		if velocity.Y < least then
			-- Does not stop at once: the parasol fills with air
			local y = math.min(least, velocity.Y + 420 * dt)
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, y, velocity.Z)
		end
	end
end

local function footsteps(dt: number)
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if grounded and speed > 4 then
		stride += speed * dt
		if stride > 5.4 then
			stride = 0
			Movement.Stepped:Fire(root.Position - Vector3.new(0, feet(), 0))
		end
	end
end

function Movement.Simulate(dt: number)
	if not root or not root.Parent or not humanoid or humanoid.Health <= 0 or not Client.State.Data then
		return
	end
	local now = os.clock()
	dt = math.min(dt, 0.1)
	Movement.Inked = math.max(0, Movement.Inked - dt)
	humanoid.WalkSpeed = walkSpeed()
	local before = grounded
	grounded = humanoid.FloorMaterial ~= Enum.Material.Air and not flight and not ride
	airborne = if grounded then 0 else airborne + dt
	local velocity = root.AssemblyLinearVelocity
	if grounded and not before then
		Movement.Landed:Fire(-fallSpeed)
	end
	fallSpeed = math.min(0, velocity.Y)
	Movement.Light = weightless()
	if flight then
		soar(dt)
		return
	elseif ride then
		carry(dt, now)
		return
	end
	rush(dt)
	if flight then
		return
	end
	bounce(now)
	if flight then
		return
	end
	stepIn(now)
	if ride then
		return
	end
	if grounded then
		if Movement.Mode ~= "Walk" then
			setMode("Walk")
		end
		Movement.Lifted = false
		footsteps(dt)
		return
	end
	if Movement.Mode == "Walk" then
		setMode("Air")
	end
	if Movement.Light then
		velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = velocity + Vector3.new(0, Workspace.Gravity * 0.72 * dt, 0)
	end
	glide(dt, now)
end

-- The engine makes a character jump as long as the button is held. After a flight with the
-- parasol that would be one jump too many, so it has to be let go first.
local function readJump()
	if not humanoid then
		return
	end
	local held = humanoid.Jump
	if held and not jumpHeld then
		jumpFresh = true
		task.delay(0.15, function()
			jumpFresh = false
		end)
	end
	jumpHeld = held
	if Movement.Mode == "Glide" then
		Movement.NoJump = true
	elseif not held then
		Movement.NoJump = false
	end
	if Movement.NoJump or Movement.Locked then
		humanoid.Jump = false
	end
end

function Movement.holdsJump(): boolean
	return jumpHeld
end

local function adopt(model: Model)
	humanoid = model:WaitForChild("Humanoid", 20)
	root = model:WaitForChild("HumanoidRootPart", 20)
	Movement.Humanoid, Movement.Root = humanoid, root
	flight, ride, stepped = nil, nil, nil
	airborne, grounded = 0, true
	Movement.Mode = "Walk"
	if humanoid then
		-- Nobody can be hurt in Tintania
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
end

function Movement.Init()
	Net.on("Notice", function(kind: string)
		if kind == "Inked" then
			Movement.Inked = Rules.Inked.Seconds * (if Gear.perk(Client.State.Data) == "Wash" then 0.5 else 1)
		elseif kind == "Washed" then
			flight, ride, stepped = nil, nil, nil
			Movement.Inked = 0
		end
	end)
end

function Movement.Start()
	player.CharacterAdded:Connect(adopt)
	if player.Character then
		task.spawn(adopt, player.Character)
	end
	-- Right after Roblox' control script has written what the player wants
	RunService:BindToRenderStep("TintaniaJump", Enum.RenderPriority.Input.Value + 1, readJump)
end

-- What others are doing can only be guessed from where they are
function Movement.isLifted(position: Vector3): boolean
	return warmth(position) ~= nil
end

function Movement.isStream(position: Vector3): boolean
	for _, object in Client.Canvas.List do
		if object.Fn == "Stream" and object.Done and object.Live and Extents.distance(object.Box, position) < 5 then
			for _, box in object.Boxes do
				if Extents.distance(box, position) < 5 then
					return true
				end
			end
		end
	end
	return false
end

-- Is a colour carrying the player right now?
function Movement.carried(): boolean
	return flight ~= nil or ride ~= nil
end

return Movement
