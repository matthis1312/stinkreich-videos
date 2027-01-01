--!nonstrict
--[[
	Movement
	The player's own body: walking, sprinting, dodging, dashing, lunging, gliding, climbing
	and being knocked about. The Humanoid does the walking; short bursts use a planar
	velocity constraint, so gravity and slopes keep working during them.

		Movement.drive({ Direction = v, Distance = 12, Duration = 0.2 })   a burst along the ground
		Movement.follow(path, seconds)     path(alpha) -> position; for leaps and blinks
		Movement.turnTo(yaw, seconds)      face somewhere, whatever the feet are doing
		Movement.root(seconds)             stand still (attacks, casts)
		Movement.stun(seconds)
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local CombatConfig = require(ReplicatedStorage.Configurations.CombatConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Movement = {}

local player = Players.LocalPlayer
local V3 = Vector3.new
local approach = MathUtil.approach

Movement.WalkSpeed = 17
Movement.SprintSpeed = 28
Movement.JumpHeight = 8.5
local GLIDE_SPEED = 34
local GLIDE_FALL = -8.5
local CLIMB_SPEED = 11

Movement.Character = nil :: Model?
Movement.Root = nil :: BasePart?
Movement.Humanoid = nil :: Humanoid?
Movement.Mode = "Ground" -- Ground | Air | Glide | Climb | Swim
Movement.Spawned = Signal.new() -- (character)
Movement.Dodged = Signal.new() -- (kind, direction, clip)
Movement.Landed = Signal.new() -- (speed)
Movement.ModeChanged = Signal.new() -- (mode, previous)
Movement.Yaw = 0
Movement.ClimbPhase = 0
Movement.ClimbMove = Vector2.zero
Movement.AirTime = 0
Movement.Sprinting = false

local align: AlignOrientation
local planar: LinearVelocity
local lift: LinearVelocity
local driving: any = nil
local following: any = nil
local push = Vector3.zero -- fading shove from blows
local faceYaw, faceUntil = 0, 0
local rootUntil, stunUntil = 0, 0
local slow, slowUntil = 1, 0
local dodgeReady, dashReady = 0, 0
local dodgeEnds = -10
local speed = 0
local moveDirection = Vector3.zero
local jumped = false
local fallSpeed = 0
local climbing: any = nil
local climbReady = 0
local sprintLatch = false
local hoverUntil = 0
local updraft: any = nil

--------------------------------------------------------------------------------
-- SETUP
--------------------------------------------------------------------------------
local function constraint(class: string, root: BasePart, attachment: Attachment): any
	local item: any = Instance.new(class)
	item.Name = "Eclipse" .. class
	item.Attachment0 = attachment
	item.Enabled = false
	item.Parent = root
	return item
end

local function bind(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 15) :: BasePart
	local humanoid = character:WaitForChild("Humanoid", 15) :: Humanoid
	if not root or not humanoid or player.Character ~= character then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "MovementAttachment"
	attachment.Parent = root

	align = constraint("AlignOrientation", root, attachment)
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.MaxTorque = 1e7
	align.Responsiveness = 200
	align.Enabled = true

	planar = constraint("LinearVelocity", root, attachment)
	planar.Name = "Drive"
	planar.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	planar.PrimaryTangentAxis = Vector3.xAxis
	planar.SecondaryTangentAxis = Vector3.zAxis
	planar.RelativeTo = Enum.ActuatorRelativeTo.World
	planar.MaxForce = 1e7

	lift = constraint("LinearVelocity", root, attachment)
	lift.Name = "Lift"
	lift.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lift.LineDirection = Vector3.yAxis
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.MaxForce = 1e7

	humanoid.AutoRotate = false
	-- Surfaces never turn into ladders by accident; climbing is handled below
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	driving, following, climbing, updraft = nil, nil, nil, nil
	push = Vector3.zero
	rootUntil, stunUntil, faceUntil = 0, 0, 0
	sprintLatch = false
	Movement.Mode = "Ground"
	Movement.Character = character
	Movement.Humanoid = humanoid
	Movement.Root = root
	Movement.Yaw = MathUtil.yawOf(root.CFrame.LookVector)
	align.CFrame = CFrame.Angles(0, Movement.Yaw, 0)
	humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Jumping then
			jumped = true
		end
	end)
	Movement.Spawned:Fire(character)
end

--------------------------------------------------------------------------------
-- COMMANDS
--------------------------------------------------------------------------------
--[[
	burst: Direction (flat unit), Distance, Duration, and optionally
	  Ease    0..1 how much faster the start is than the end
	  Float   hold height while it lasts
	  Done    called at the end
]]
function Movement.drive(burst: any)
	burst.Time = 0
	burst.Ease = burst.Ease or 0.6
	driving = burst
	push = Vector3.zero
end

function Movement.stopDrive()
	driving = nil
end

-- Moves the body along path(alpha) -> Vector3, ignoring physics.
function Movement.follow(path: (number) -> Vector3, seconds: number, done: (() -> ())?)
	following = { Path = path, Duration = math.max(seconds, 0.01), Time = 0, Done = done }
	driving = nil
	climbing = nil
end

function Movement.isFollowing(): boolean
	return following ~= nil
end

function Movement.turnTo(yaw: number, seconds: number)
	faceYaw, faceUntil = yaw, os.clock() + seconds
end

-- Frees the facing again (the swing that held it is over).
function Movement.letGo()
	faceUntil = 0
	rootUntil = 0
end

function Movement.root(seconds: number)
	rootUntil = os.clock() + seconds
end

function Movement.slow(factor: number, seconds: number)
	slow, slowUntil = factor, os.clock() + seconds
end

function Movement.stun(seconds: number)
	stunUntil = math.max(stunUntil, os.clock() + seconds)
	if climbing then
		climbing = nil
	end
end

function Movement.isStunned(): boolean
	return os.clock() < stunUntil
end

function Movement.shove(velocity: Vector3)
	push = V3(velocity.X, 0, velocity.Z)
	driving = nil
end

-- Keeps the body from falling for a moment (air combos).
function Movement.hover(seconds: number)
	hoverUntil = os.clock() + seconds
end

-- Straight down, for plunging attacks.
function Movement.plunge(down: number)
	local root = Movement.Root
	if root then
		driving = nil
		hoverUntil = 0
		Movement.setMode("Air")
		root.AssemblyLinearVelocity = V3(0, -down, 0)
	end
end

function Movement.isGrounded(): boolean
	return Movement.Mode == "Ground"
end

-- 0 standing, 1 at a full sprint, more when dashing; drives the camera's field of view.
function Movement.speedFactor(): number
	local root = Movement.Root
	if not root then
		return 0
	end
	local velocity = root.AssemblyLinearVelocity
	local flat = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	return math.clamp((flat - Movement.WalkSpeed) / (Movement.SprintSpeed - Movement.WalkSpeed), 0, 1.6)
end

-- Where the player is steering at this very moment, as a flat world direction (zero when
-- they are not). At most one unit long.
function Movement.steering(): Vector3
	local input = Client.Input.move()
	local direction = if input.Magnitude > 0.08 then Client.Camera.toWorld(input) else Vector3.zero
	return if direction.Magnitude > 1 then direction.Unit else direction
end

function Movement.facing(): Vector3
	return V3(-math.sin(Movement.Yaw), 0, -math.cos(Movement.Yaw))
end

function Movement.sinceDodge(): number
	return os.clock() - dodgeEnds
end

--------------------------------------------------------------------------------
-- DODGE AND DASH
--------------------------------------------------------------------------------
local function free(): boolean
	return Movement.Root ~= nil and not player:GetAttribute("Dead") and not Movement.isStunned() and not following and Movement.Mode ~= "Swim"
end

-- Picks the clip that matches where the body goes compared to where it looks.
local function dodgeClip(direction: Vector3): string
	local facing = Movement.facing()
	local ahead = facing:Dot(direction)
	local side = V3(-facing.Z, 0, facing.X):Dot(direction)
	if math.abs(ahead) >= math.abs(side) then
		return if ahead >= 0 then "DodgeF" else "DodgeB"
	end
	return if side > 0 then "DodgeR" else "DodgeL"
end

function Movement.dodge(): boolean
	local now = os.clock()
	if not free() or now < dodgeReady then
		return false
	end
	local config = CombatConfig.Dodge
	local steer = Movement.steering()
	local direction = if steer.Magnitude > 0.1 then steer.Unit else Vector3.zero
	if steer.Magnitude <= 0.1 then
		direction = -Movement.facing()
	elseif not Client.Targets.Lock then
		-- Without a target the body turns into the roll
		Movement.Yaw = MathUtil.yawOf(steer)
	end
	local clip = dodgeClip(direction)
	dodgeReady = now + config.Cooldown / (Client.State.Stats.DodgeRecovery or 1) + 0.02
	dodgeEnds = now + config.Duration
	climbing = nil
	Movement.letGo()
	if Movement.Mode == "Glide" then
		Movement.setMode("Air")
	end
	Movement.turnTo(Movement.Yaw, config.Duration * 0.8)
	Movement.drive({ Direction = direction, Distance = config.Distance, Duration = config.Duration, Ease = 0.75, Float = Movement.Mode == "Air" })
	Net.send("Dodge", direction, "Dodge")
	Movement.Dodged:Fire("Dodge", direction, clip)
	return true
end

function Movement.dash(): boolean
	local now = os.clock()
	if not free() or now < dashReady then
		return false
	end
	local config = CombatConfig.Dash
	local steer = Movement.steering()
	local direction = if steer.Magnitude > 0.1 then steer.Unit else Movement.facing()
	dashReady = now + config.Cooldown / (Client.State.Stats.DodgeRecovery or 1) + 0.02
	dodgeEnds = now + config.Duration
	climbing = nil
	Movement.letGo()
	Movement.Yaw = MathUtil.yawOf(direction)
	Movement.turnTo(Movement.Yaw, config.Duration)
	Movement.drive({ Direction = direction, Distance = config.Distance, Duration = config.Duration, Ease = 0.35, Float = Movement.Mode ~= "Ground" })
	Net.send("Dodge", direction, "Dash")
	Movement.Dodged:Fire("Dash", direction, "Dash")
	return true
end

--------------------------------------------------------------------------------
-- SURROUNDINGS
--------------------------------------------------------------------------------
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true
params.RespectCanCollide = true

local function cast(origin: Vector3, direction: Vector3): RaycastResult?
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions, Workspace.InteractiveObjects }
	return Workspace:Raycast(origin, direction, params)
end
Movement.cast = cast

-- Distance from the feet to solid ground.
function Movement.height(limit: number): number
	local root = Movement.Root
	if not root then
		return 0
	end
	local hit = cast(root.Position, V3(0, -(limit + 3), 0))
	return if hit then math.max(hit.Distance - 3, 0) else math.huge
end

local function inUpdraft(position: Vector3): any
	for _, model in CollectionService:GetTagged("Updraft") do
		local center, radius = model:GetAttribute("Center"), model:GetAttribute("Radius")
		if center and radius then
			local dx, dz = position.X - center.X, position.Z - center.Z
			if dx * dx + dz * dz < (radius + 3) * (radius + 3) then
				local top = model:GetAttribute("Top")
				if position.Y > model:GetAttribute("Bottom") - 4 and position.Y < top + 12 then
					return { Center = center, Radius = radius, Top = top }
				end
			end
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- MODES
--------------------------------------------------------------------------------
function Movement.setMode(mode: string)
	local previous = Movement.Mode
	if mode ~= previous then
		Movement.Mode = mode
		if mode ~= "Climb" then
			climbing = nil
		end
		Movement.ModeChanged:Fire(mode, previous)
	end
end

local function jumpPressed()
	local humanoid, root = Movement.Humanoid, Movement.Root
	if not humanoid or not root or player:GetAttribute("Dead") or Movement.isStunned() then
		return
	end
	if Movement.Mode == "Climb" and climbing then
		-- Push off the wall
		local away = climbing.Normal
		climbReady = os.clock() + 0.5
		Movement.setMode("Air")
		root.AssemblyLinearVelocity = away * 24 + V3(0, 46, 0)
		Movement.Yaw = MathUtil.yawOf(away)
		return
	end
	if Movement.Mode == "Glide" then
		Movement.setMode("Air")
		return
	end
	if Movement.Mode ~= "Air" then
		return
	end
	if not jumped and Movement.AirTime < 0.14 then
		-- Stepped off an edge a moment ago: still counts as standing
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		jumped = true
	elseif Movement.AirTime > 0.16 and Movement.height(7) > 6 and not Client.Combat.isSwinging() then
		Movement.setMode("Glide")
	end
end

-- Pulls the body onto the edge above `point`, if there is one within reach with room to stand.
local function mantle(root: BasePart, inward: Vector3, point: Vector3, now: number): boolean
	local above = point + inward * 0.9
	-- From knee height to arm's reach
	local probe = V3(above.X, root.Position.Y + 4.6, above.Z)
	local top = cast(probe, V3(0, -6.4, 0))
	if not top or top.Normal.Y < 0.7 or cast(top.Position + V3(0, 0.3, 0), V3(0, 4.8, 0)) then
		return false
	end
	local feet = root.Position.Y - 3
	local rise = top.Position.Y - feet
	if rise < 1.2 or cast(root.Position, V3(0, math.min(rise + 1, 6), 0)) then
		return false
	end
	local from = root.Position
	local edge = V3(from.X, top.Position.Y + 2.4, from.Z)
	local stand = top.Position + inward * 0.6 + V3(0, 3, 0)
	Movement.Yaw = MathUtil.yawOf(inward)
	climbReady = now + 0.7
	Movement.ModeChanged:Fire("Mantle", Movement.Mode)
	Movement.follow(function(alpha)
		return if alpha < 0.55 then from:Lerp(edge, math.sin(alpha / 0.55 * math.pi / 2)) else edge:Lerp(stand, (alpha - 0.55) / 0.45)
	end, 0.24 + rise * 0.03)
	return true
end

--[[
	Ledges: jumping at a wall whose top is within reach pulls the body up onto it. Vines and
	other parts tagged "Climbable" can be climbed all the way.
]]
local function tryGrab(root: BasePart, now: number): boolean
	if now < climbReady or moveDirection.Magnitude < 0.3 or driving or root.AssemblyLinearVelocity.Y > 34 then
		return false
	end
	local ahead = moveDirection.Unit
	local wall = cast(root.Position + V3(0, 0.6, 0), ahead * 2.6)
	if not wall or math.abs(wall.Normal.Y) > 0.35 or wall.Normal:Dot(ahead) > -0.5 then
		return false
	end
	if wall.Instance:HasTag("Climbable") then
		climbing = { Part = wall.Instance, Normal = V3(wall.Normal.X, 0, wall.Normal.Z).Unit }
		Movement.setMode("Climb")
		return true
	end
	if Movement.Mode ~= "Air" then
		return false
	end
	return mantle(root, -V3(wall.Normal.X, 0, wall.Normal.Z).Unit, wall.Position, now)
end

local function climb(root: BasePart, dt: number)
	local input = Client.Input.move()
	local normal = climbing.Normal
	local wall = cast(root.Position - normal * 0.2, -normal * 3.4)
	if not wall or not wall.Instance:HasTag("Climbable") then
		-- Over the top: a last pull onto whatever is there
		climbReady = os.clock() + 0.35
		Movement.setMode("Air")
		if input.Y < 0 and mantle(root, -normal, root.Position - normal * 1.5, os.clock()) then
			return
		end
		root.AssemblyLinearVelocity = -normal * 16 + V3(0, if input.Y < 0 then 44 else 0, 0)
		return
	end
	normal = V3(wall.Normal.X, 0, wall.Normal.Z).Unit
	climbing.Normal = normal
	local side = V3(normal.Z, 0, -normal.X)
	local velocity = V3(0, -input.Y * CLIMB_SPEED, 0) + side * input.X * CLIMB_SPEED * 0.8
	if input.Y > 0 and Movement.height(3) < 0.4 then
		climbReady = os.clock() + 0.4
		Movement.setMode("Ground")
		return
	end
	-- Hold the body at arm's length from the surface
	local gap = (root.Position - wall.Position):Dot(normal) - 1.5
	velocity -= normal * math.clamp(gap * 9, -12, 12)
	Movement.ClimbMove = input
	Movement.ClimbPhase = (Movement.ClimbPhase + dt * math.max(math.abs(input.Y), math.abs(input.X)) * 1.5) % 1
	planar.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	planar.Enabled = true
	lift.LineVelocity = velocity.Y
	lift.Enabled = true
	Movement.Yaw = MathUtil.lerpAngle(Movement.Yaw, MathUtil.yawOf(-normal), 1 - math.exp(-16 * dt))
end

local function updateMode(root: BasePart, humanoid: Humanoid, dt: number)
	local state = humanoid:GetState()
	local swimming = state == Enum.HumanoidStateType.Swimming
	local airborne = humanoid.FloorMaterial == Enum.Material.Air and not swimming
	-- A blow, a dodge or a journey can tear the body off the wall
	if Movement.Mode == "Climb" and climbing then
		return
	end
	if swimming then
		Movement.setMode("Swim")
		jumped = false
		Movement.AirTime = 0
	elseif airborne then
		Movement.AirTime += dt
		fallSpeed = math.min(root.AssemblyLinearVelocity.Y, 0)
		if Movement.Mode ~= "Glide" then
			Movement.setMode("Air")
		end
	else
		if Movement.Mode == "Air" or Movement.Mode == "Glide" then
			Movement.Landed:Fire(-fallSpeed)
		end
		jumped = false
		Movement.AirTime = 0
		fallSpeed = 0
		Movement.setMode("Ground")
	end
	-- On the ground only vines are taken hold of, by simply walking into them
	if Movement.Mode == "Air" or Movement.Mode == "Ground" then
		tryGrab(root, os.clock())
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local function wantedSpeed(now: number): number
	if now < stunUntil or now < rootUntil then
		return 0
	end
	local stats = Client.State.Stats
	local factor = (stats.MoveSpeed or 1) * (if now < slowUntil then slow else 1)
	if Movement.Mode == "Glide" then
		return GLIDE_SPEED
	elseif Client.Combat.Blocking then
		return Movement.WalkSpeed * CombatConfig.Block.MoveMultiplier * factor
	elseif Movement.Mode == "Swim" then
		return (if Movement.Sprinting then 24 else 15) * factor
	end
	return (if Movement.Sprinting then Movement.SprintSpeed else Movement.WalkSpeed) * factor
end

local function updateFacing(dt: number, now: number)
	local target = Client.Targets.Lock
	local goal, rate = nil, 12
	if now < faceUntil then
		goal, rate = faceYaw, 30
	elseif Movement.Mode == "Climb" then
		goal = nil
	elseif target and not Movement.Sprinting and Movement.Mode ~= "Glide" and Movement.Root then
		goal, rate = MathUtil.yawOf(target.Position - (Movement.Root :: BasePart).Position), 15
	elseif moveDirection.Magnitude > 0.1 and now >= stunUntil and now >= rootUntil then
		goal = MathUtil.yawOf(moveDirection)
		rate = if Movement.Mode == "Ground" then 13 elseif Movement.Mode == "Glide" then 4 else 7
	end
	if goal then
		Movement.Yaw = MathUtil.lerpAngle(Movement.Yaw, goal, 1 - math.exp(-rate * dt))
	end
end

function Movement.Update(dt: number)
	local root, humanoid = Movement.Root, Movement.Humanoid
	if not root or not humanoid or not root.Parent then
		return
	end
	local now = os.clock()
	local input = Client.Input.move()
	moveDirection = Movement.steering()
	if Client.Input.Device == "Touch" then
		humanoid:Move(moveDirection, false)
	end

	-- Sprint: held, toggled, or the thumbstick pushed to its edge
	local held = Client.Input.isHeld("Sprint")
	if Client.Input.Device == "Touch" then
		held = input.Magnitude > 0.92
	elseif Client.Settings.get("SprintToggle") then
		if moveDirection.Magnitude < 0.1 then
			sprintLatch = false
		end
		held = sprintLatch
	end
	Movement.Sprinting = held and moveDirection.Magnitude > 0.3 and not Client.Combat.Blocking and not Client.Combat.isSwinging()

	updateMode(root, humanoid, dt)
	local goal = if player:GetAttribute("Dead") then 0 else wantedSpeed(now)
	speed = if goal < speed * 0.3 then goal else approach(speed, goal, 11, dt)
	humanoid.WalkSpeed = speed
	local canJump = now >= stunUntil and now >= rootUntil and not player:GetAttribute("Dead") and not Client.Input.Locked
	humanoid.JumpHeight = if canJump then Movement.JumpHeight else 0
	updateFacing(dt, now)
end

function Movement.Simulate(dt: number)
	local root = Movement.Root
	if not root or not root.Parent then
		return
	end
	align.CFrame = CFrame.Angles(0, Movement.Yaw, 0)

	if following then
		local move = following
		move.Time += dt
		local alpha = math.min(move.Time / move.Duration, 1)
		planar.Enabled = false
		lift.Enabled = false
		root.CFrame = CFrame.Angles(0, Movement.Yaw, 0) + move.Path(alpha)
		root.AssemblyLinearVelocity = Vector3.zero
		if alpha >= 1 then
			following = nil
			if move.Done then
				move.Done()
			end
		end
		return
	end
	if Movement.Mode == "Climb" and climbing then
		climb(root, dt)
		return
	end

	local now = os.clock()
	local flat: Vector3? = nil
	local hold = now < hoverUntil
	if driving then
		local burst = driving
		burst.Time += dt
		local alpha = math.min(burst.Time / burst.Duration, 1)
		-- Starts fast and ends slow while covering exactly the requested distance
		local pace = 1 + burst.Ease * (1 - 2 * alpha)
		flat = burst.Direction * (burst.Distance / burst.Duration * pace)
		hold = hold or burst.Float == true
		if alpha >= 1 then
			driving = nil
			if burst.Done then
				burst.Done()
			end
		end
	elseif push.Magnitude > 3 then
		flat = push
		push *= math.exp(-7 * dt)
	elseif now < stunUntil and Movement.Mode == "Ground" then
		flat = Vector3.zero
	end
	if flat then
		planar.PlaneVelocity = Vector2.new(flat.X, flat.Z)
	end
	planar.Enabled = flat ~= nil

	-- Vertical: hovering, gliding and rising air
	local velocity = root.AssemblyLinearVelocity
	updraft = if Movement.Mode ~= "Ground" and Movement.Mode ~= "Swim" then inUpdraft(root.Position) else nil
	if updraft and not hold and (Movement.Mode == "Glide" or velocity.Y > -20) then
		local room = updraft.Top - root.Position.Y
		lift.LineVelocity = approach(velocity.Y, math.clamp(room * 2.2, -4, 62), 4, dt)
		lift.Enabled = true
	elseif hold then
		lift.LineVelocity = approach(velocity.Y, 0, 20, dt)
		lift.Enabled = true
	elseif Movement.Mode == "Glide" then
		lift.LineVelocity = approach(velocity.Y, GLIDE_FALL, 5, dt)
		lift.Enabled = true
	else
		lift.Enabled = false
	end
end

function Movement.inUpdraft(): boolean
	return updraft ~= nil
end

--------------------------------------------------------------------------------
function Movement.Init()
	Client.Input.Pressed:Connect(function(action: string)
		if action == "Dodge" then
			Movement.dodge()
		elseif action == "Sprint" then
			sprintLatch = not sprintLatch
			if Movement.steering().Magnitude > 0.1 then
				Movement.dash()
			end
		elseif action == "Jump" then
			if Client.Input.Device == "Touch" and Movement.Mode == "Ground" and Movement.Humanoid then
				-- Keys and gamepads jump through the engine; our own button has to ask for it
				Movement.Humanoid.Jump = true
			end
			jumpPressed()
		end
	end)
	Net.on("Teleported", function(frame: CFrame, reason: string)
		local root = Movement.Root
		driving, following, climbing = nil, nil, nil
		push = Vector3.zero
		if not root then
			return
		end
		if (root.Position - frame.Position).Magnitude > 4 then
			root.CFrame = frame
		end
		root.AssemblyLinearVelocity = Vector3.zero
		Movement.Yaw = MathUtil.yawOf(frame.LookVector)
		if reason == "Spawn" or reason == "Travel" or reason == "Move" then
			Client.Camera.face(frame.LookVector)
		end
	end)
end

function Movement.Start()
	player.CharacterAdded:Connect(bind)
	if player.Character then
		task.spawn(bind, player.Character)
	end
	player.CharacterRemoving:Connect(function()
		Movement.Root = nil
		Movement.Humanoid = nil
		Movement.Character = nil
	end)
end

return Movement
