--!nonstrict
--[[
	Shapes
	The vocabulary every effect is written in: rings, crescents, shards, pillars, domes,
	lightning, comets, cracks, rubble, afterimages. Each call is fire and forget; pieces come
	from the pool and go back when they are done.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arc = require(script.Parent.Arc)
local Client = require(script.Parent.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local Ground = require(script.Parent.Ground)
local Particles = require(ReplicatedStorage.Modules.Particles)
local Pool = require(script.Parent.Pool)

local Shapes = {}

local V3 = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local TAU = math.pi * 2
local rng = Random.new()

--------------------------------------------------------------------------------
-- CLOCK
--------------------------------------------------------------------------------
type Job = { Time: number, Duration: number, Step: (number, number, number) -> (), Finish: (() -> ())? }
local jobs: { Job } = {}

-- Calls step(alpha, dt, time) every frame for `duration` seconds.
function Shapes.animate(duration: number, step: (number, number, number) -> (), finish: (() -> ())?)
	table.insert(jobs, { Time = 0, Duration = math.max(duration, 0.001), Step = step, Finish = finish })
end

function Shapes.after(seconds: number, callback: () -> ())
	Shapes.animate(seconds, function() end, callback)
end

function Shapes.update(dt: number)
	local index = 1
	while index <= #jobs do
		local job = jobs[index]
		job.Time += dt
		local alpha = math.min(job.Time / job.Duration, 1)
		local ok, problem = pcall(job.Step, alpha, dt, job.Time)
		if not ok then
			warn("[Vfx]", problem)
			alpha = 1
		end
		if alpha >= 1 then
			table.remove(jobs, index)
			if job.Finish then
				local done, why = pcall(job.Finish)
				if not done then
					warn("[Vfx]", why)
				end
			end
		else
			index += 1
		end
	end
end

function Shapes.count(): number
	return #jobs
end

function Shapes.near(position: Vector3, factor: number?): boolean
	return (position - Client.Camera.CFrame.Position).Magnitude < Client.Settings.Quality.EffectDistance * (factor or 1)
end

local function bright(color: Color3, amount: number?): Color3
	return color:Lerp(WHITE, amount or 0.6)
end
Shapes.bright = bright

--------------------------------------------------------------------------------
-- LINES OF LIGHT
--------------------------------------------------------------------------------
-- A closed ring that grows from one radius to another. `frame` up axis is its normal.
function Shapes.ring(where: any, from: number, to: number, duration: number, color: Color3, options: any?)
	local settings = options or {}
	local arc = Arc.take(color, settings.Core, { Glow = settings.Glow, Void = settings.Void })
	if not arc then
		return
	end
	local frame = if typeof(where) == "CFrame" then where else CF(where)
	local width = settings.Width or 0.5
	local opacity = settings.Opacity or 0.9
	local ease = settings.Ease or Easing.OutCubic
	Shapes.animate(duration, function(alpha)
		local radius = from + (to - from) * ease(alpha)
		arc:Set(frame, math.max(radius, 0.05), 0, TAU, width * (1 - alpha * 0.8), opacity * (1 - alpha * alpha))
	end, function()
		arc:Release()
	end)
end

--[[
	A crescent that sweeps from one angle to another and lingers. `attach` keeps it with a
	moving part while it is being drawn.
]]
function Shapes.crescent(frame: CFrame, radius: number, sweep: number, cutTime: number, linger: number, color: Color3, options: any?)
	local settings = options or {}
	local arc = Arc.take(color, settings.Core, { Profile = "Crescent", Glow = settings.Glow or 3, Void = settings.Void })
	if not arc then
		return
	end
	local width = settings.Width or 0.7
	local attach = settings.Attach
	local fixed = if attach then attach.CFrame * frame else frame
	local total = cutTime + linger
	Shapes.animate(total, function(_, _, time)
		local cut = math.min(time / cutTime, 1)
		if attach and cut < 1 and attach.Parent then
			fixed = attach.CFrame * frame
		end
		local fade = math.clamp((time - cutTime) / linger, 0, 1)
		local lead = sweep * cut
		local tail = sweep * math.max(cut - 0.62, 0) * 0.55 + sweep * fade * 0.5
		if lead - tail > 0.05 then
			arc:Set(fixed, radius * (1 + fade * 0.07), tail, lead, width * (1 - fade * 0.7), (settings.Opacity or 0.95) * (1 - fade * fade))
		end
	end, function()
		arc:Release()
	end)
end

--[[
	A crescent that flies: `path(alpha)` gives its frame, whose look direction is where it
	heads and whose up axis is the plane it lies in.
]]
function Shapes.flying(path: (number) -> CFrame, seconds: number, radius: number, span: number, color: Color3, options: any?)
	local settings = options or {}
	local arc = Arc.take(color, settings.Core, { Profile = nil, Glow = settings.Glow or 3.4, Void = settings.Void })
	if not arc then
		return
	end
	Shapes.animate(seconds, function(alpha)
		local opacity = math.min(alpha * 8, 1) * math.clamp((1 - alpha) * 5, 0, 1)
		arc:Set(path(alpha) * CF(0, 0, radius * 0.8), radius, -span / 2, span / 2, settings.Width or 1.2, opacity)
		if settings.Step then
			settings.Step(path(alpha), alpha)
		end
	end, function()
		arc:Release()
		if settings.Finish then
			settings.Finish(path(1))
		end
	end)
end

-- Jagged line of thin glowing blocks. Returns a function that removes it early.
function Shapes.lightning(from: Vector3, to: Vector3, color: Color3, options: any?): () -> ()
	local settings = options or {}
	local duration = settings.Duration or 0.22
	local width = settings.Width or 0.34
	local length = (to - from).Magnitude
	if length < 0.5 or not Shapes.near((from + to) / 2) then
		return function() end
	end
	local count = math.clamp(math.floor(length / (settings.Step or 4.5)), 3, settings.Segments or 14)
	local pieces = {}
	for index = 1, count do
		pieces[index] = Pool.part("Block", bright(color, 0.72), V3(width, width, 1), CF(from), 0)
	end
	local axis = (to - from).Unit
	local hint = if math.abs(axis.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	local right = axis:Cross(hint).Unit
	local up = right:Cross(axis)
	local spread = (settings.Jitter or 0.09) * length
	spread = math.clamp(spread, 0.4, 6)
	local points = table.create(count + 1)
	local stopped = false
	local nextShape = 0
	Shapes.animate(duration, function(alpha, _, time)
		if stopped then
			return
		end
		if time >= nextShape then
			nextShape = time + 0.045
			points[1], points[count + 1] = from, to
			for index = 2, count do
				local part = (index - 1) / count
				local bulge = math.sin(part * math.pi)
				points[index] = from + axis * length * part + right * rng:NextNumber(-1, 1) * spread * bulge + up * rng:NextNumber(-1, 1) * spread * bulge
			end
			for index = 1, count do
				local piece = pieces[index]
				if piece then
					local a, b = points[index], points[index + 1]
					piece.Size = V3(width, width, (b - a).Magnitude + width * 0.5)
					piece.CFrame = CFrame.lookAt((a + b) / 2, b)
				end
			end
		end
		local clear = math.clamp((alpha - 0.45) / 0.55, 0, 1)
		for _, piece in pieces do
			piece.Transparency = clear
		end
	end, function()
		if not stopped then
			for _, piece in pieces do
				Pool.release(piece)
			end
		end
	end)
	-- Side branches
	for _ = 1, settings.Branches or 0 do
		local part = rng:NextNumber(0.25, 0.8)
		local start = from + axis * length * part
		local away = (right * rng:NextNumber(-1, 1) + up * rng:NextNumber(-1, 1) + axis * 0.5).Unit
		Shapes.lightning(start, start + away * length * rng:NextNumber(0.12, 0.26), color, { Duration = duration * 0.7, Width = width * 0.5, Step = 2.5, Jitter = 0.14 })
	end
	return function()
		if not stopped then
			stopped = true
			for _, piece in pieces do
				Pool.release(piece)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- SOLIDS OF LIGHT
--------------------------------------------------------------------------------
function Shapes.dome(position: Vector3, from: number, to: number, duration: number, color: Color3, options: any?)
	local settings = options or {}
	local part = Pool.part("Ball", color, V3(from, from, from) * 2, CF(position), settings.Transparency or 0.35, settings.Material)
	if not part then
		return
	end
	local start = settings.Transparency or 0.35
	local ease = settings.Ease or Easing.OutCubic
	Shapes.animate(duration, function(alpha)
		local size = (from + (to - from) * ease(alpha)) * 2
		part.Size = V3(size, size, size)
		part.Transparency = start + (1 - start) * alpha
	end, function()
		Pool.release(part)
	end)
end

-- A column of light that flares up and thins out.
function Shapes.pillar(position: Vector3, radius: number, height: number, duration: number, color: Color3, options: any?)
	local settings = options or {}
	local outer = Pool.part("Cylinder", color, V3(height, 0.1, 0.1), CF(position), 0.45)
	local inner = Pool.part("Cylinder", bright(color, 0.8), V3(height, 0.1, 0.1), CF(position), 0.05)
	local base = CF(position + V3(0, height / 2, 0)) * A(0, 0, math.pi / 2)
	Shapes.animate(duration, function(alpha)
		local grow = if alpha < 0.18 then Easing.OutCubic(alpha / 0.18) else 1 - Easing.InCubic((alpha - 0.18) / 0.82)
		local tall = height * (if settings.Rise then math.min(alpha / 0.2, 1) else 1)
		if outer then
			outer.Size = V3(tall, radius * 2 * grow, radius * 2 * grow)
			outer.CFrame = base + V3(0, (tall - height) / 2, 0)
			outer.Transparency = 0.45 + 0.55 * alpha
		end
		if inner then
			inner.Size = V3(tall, radius * 1.05 * grow, radius * 1.05 * grow)
			inner.CFrame = base + V3(0, (tall - height) / 2, 0)
			inner.Transparency = alpha * alpha
		end
	end, function()
		Pool.release(outer)
		Pool.release(inner)
	end)
end

-- Splinters thrown outward. Options: Cone (degrees around `direction`), Speed, Size, Gravity, Material
function Shapes.shards(position: Vector3, direction: Vector3?, count: number, color: Color3, options: any?)
	local settings = options or {}
	if not Shapes.near(position, 0.7) then
		return
	end
	local amount = math.max(math.floor(count * math.min(Client.Settings.Quality.Particles, 1)), 2)
	local life = settings.Life or 0.7
	local gravity = settings.Gravity or 70
	local size = settings.Size or 0.5
	local list = {}
	local axis = direction or Vector3.yAxis
	local cone = math.rad(settings.Cone or 70)
	for index = 1, amount do
		local spin = CFrame.lookAlong(Vector3.zero, axis, if math.abs(axis.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis)
		local way = (spin * A(0, 0, rng:NextNumber(0, TAU)) * A(rng:NextNumber(0, cone), 0, 0)).LookVector
		local scale = size * rng:NextNumber(0.5, 1.4)
		local part = Pool.part(
			settings.Shape or "Wedge",
			if settings.Vary then color:Lerp(Color3.new(), rng:NextNumber(0, 0.35)) else color,
			if settings.Shape == "Block" then V3(scale, scale * 0.8, scale * 0.9) else V3(scale * 0.3, scale * 1.6, scale * 0.6),
			CF(position),
			0,
			settings.Material
		)
		if part then
			list[index] = {
				Part = part,
				Position = position,
				Velocity = way * (settings.Speed or 30) * rng:NextNumber(0.5, 1.3),
				Turn = A(rng:NextNumber(0, TAU), rng:NextNumber(0, TAU), 0),
				Spin = V3(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
				Floor = settings.Floor,
			}
		end
	end
	Shapes.animate(life, function(alpha, dt)
		for _, item in list do
			item.Velocity += V3(0, -gravity * dt, 0)
			item.Position += item.Velocity * dt
			if item.Floor and item.Position.Y < item.Floor then
				item.Position = V3(item.Position.X, item.Floor, item.Position.Z)
				item.Velocity = V3(item.Velocity.X * 0.5, math.abs(item.Velocity.Y) * 0.32, item.Velocity.Z * 0.5)
				item.Spin *= 0.6
			end
			item.Turn *= A(item.Spin.X * dt, item.Spin.Y * dt, item.Spin.Z * dt)
			item.Part.CFrame = item.Turn + item.Position
			item.Part.Transparency = math.clamp((alpha - 0.6) / 0.4, 0, 1)
		end
	end, function()
		for _, item in list do
			Pool.release(item.Part)
		end
	end)
end

-- Broken ground: chunks of whatever the floor is made of.
function Shapes.rubble(position: Vector3, radius: number, count: number, options: any?)
	local hit = Client.Movement.cast(position + V3(0, 3, 0), V3(0, -12, 0))
	local color, material = Color3.fromRGB(92, 88, 98), Enum.Material.Slate
	if hit then
		material = hit.Material
		if hit.Instance:IsA("BasePart") and not hit.Instance:IsA("Terrain") then
			color = hit.Instance.Color
		else
			color = Client.Sky.groundColor(material)
		end
	end
	local settings = options or {}
	for _ = 1, math.max(math.floor(count / 4), 1) do
		local angle, distance = rng:NextNumber(0, TAU), radius * math.sqrt(rng:NextNumber()) * 0.8
		Shapes.shards(position + V3(math.cos(angle) * distance, 0.4, math.sin(angle) * distance), Vector3.yAxis, 4, color, {
			Shape = "Block",
			Material = material,
			Speed = settings.Speed or 34,
			Size = settings.Size or 0.8,
			Cone = 48,
			Life = settings.Life or 1.1,
			Gravity = 110,
			Floor = position.Y + 0.2,
			Vary = true,
		})
	end
end

-- Glowing cracks that run outward over the floor and cool down.
function Shapes.cracks(position: Vector3, radius: number, count: number, color: Color3, duration: number)
	if not Shapes.near(position, 0.7) then
		return
	end
	local pieces = {}
	local steps = 3
	for index = 1, count do
		local angle = index / count * TAU + rng:NextNumber(-0.3, 0.3)
		local at = position + V3(0, 0.12, 0)
		for step = 1, steps do
			local length = radius / steps * rng:NextNumber(0.75, 1.15)
			angle += rng:NextNumber(-0.5, 0.5)
			local way = V3(math.cos(angle), 0, math.sin(angle))
			local to = at + way * length
			local part = Pool.part("Block", color, V3(0.1, 0.05, 0.1), CF(at), 0)
			if part then
				table.insert(pieces, { Part = part, From = at, To = to, Width = 0.55 * (1 - (step - 1) / steps) * rng:NextNumber(0.7, 1.3), Start = (step - 1) / steps })
			end
			at = to
		end
	end
	Shapes.animate(duration, function(alpha, _, time)
		for _, piece in pieces do
			local grown = math.clamp(time / 0.16 * steps - piece.Start * steps, 0, 1)
			if grown > 0 then
				local tip = piece.From:Lerp(piece.To, grown)
				piece.Part.Size = V3(piece.Width, 0.08, math.max((tip - piece.From).Magnitude, 0.05))
				piece.Part.CFrame = CFrame.lookAt((piece.From + tip) / 2, tip + V3(0, 0.0001, 0))
				piece.Part.Color = color:Lerp(Color3.fromRGB(24, 16, 24), alpha)
			end
			piece.Part.Transparency = math.clamp((alpha - 0.55) / 0.45, 0, 1)
		end
	end, function()
		for _, piece in pieces do
			Pool.release(piece.Part)
		end
	end)
end

--------------------------------------------------------------------------------
-- COMETS
--------------------------------------------------------------------------------
local comets: { any } = {}

-- A glowing head with a ribbon behind it. Move it with :Move(position, direction).
function Shapes.comet(color: Color3, size: number, options: any?): any
	local settings = options or {}
	local item = table.remove(comets)
	if not item then
		local part: any = Instance.new("Part")
		part.Name = "Comet"
		part.Shape = Enum.PartType.Ball
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
		top.Parent, bottom.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = part
		local glow: any = Instance.new("ParticleEmitter")
		glow.Texture = Particles.Textures.Glow
		glow.Lifetime = NumberRange.new(0.12)
		glow.Rate = 28
		glow.Speed = NumberRange.new(0)
		glow.LockedToPart = true
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Transparency = NumberSequence.new(0.45)
		glow.Parent = part
		part.Parent = Pool.Folder
		item = { Part = part, Top = top, Bottom = bottom, Trail = trail, Glow = glow }
	end
	local core = settings.Core or bright(color, 0.7)
	item.Part.Color = core
	item.Part.Size = V3(size, size, size)
	item.Part.Transparency = settings.Transparency or 0
	item.Top.Position = V3(0, size * 0.5, 0)
	item.Bottom.Position = V3(0, -size * 0.5, 0)
	item.Trail.Color = ColorSequence.new(core, color)
	item.Trail.Lifetime = settings.Trail or 0.28
	item.Trail.Brightness = 2
	item.Glow.Color = ColorSequence.new(color)
	item.Glow.Size = NumberSequence.new(size * 3.4)
	item.Lamp = if settings.Light ~= false then Pool.light(V3(0, 9000, 0), color, 2, size * 7) else nil
	item.Live = false

	function item:Move(position: Vector3, direction: Vector3?)
		self.Part.CFrame = if direction and direction.Magnitude > 1e-3 then CFrame.lookAlong(position, direction) else CF(position)
		if not self.Live then
			-- The ribbon starts here, not where the comet was last used
			self.Live = true
			self.Trail:Clear()
			self.Trail.Enabled = true
			self.Glow.Enabled = true
		end
		if self.Lamp then
			self.Lamp.Attachment.WorldPosition = position
		end
	end
	function item:Release()
		if self.Gone then
			return
		end
		self.Gone = true
		self.Trail.Enabled = false
		self.Glow.Enabled = false
		self.Part.Transparency = 1
		Pool.dark(self.Lamp)
		self.Lamp = nil
		Shapes.after(0.5, function()
			self.Part.CFrame = CF(0, 9000, 0)
			table.insert(comets, self)
		end)
	end
	item.Gone = false
	item.Trail.Enabled = false
	item.Glow.Enabled = false
	return item
end

--------------------------------------------------------------------------------
-- LIGHT, CIRCLES, AFTERIMAGES
--------------------------------------------------------------------------------
-- A flash of real light plus a flare.
function Shapes.flash(position: Vector3, color: Color3, size: number, brightness: number?, duration: number?)
	local lamp = Pool.light(position, color, brightness or 4, size * 3.2)
	if lamp then
		local start = brightness or 4
		Shapes.animate(duration or 0.28, function(alpha)
			lamp.Light.Brightness = start * (1 - alpha) ^ 1.5
		end, function()
			Pool.dark(lamp)
		end)
	end
	Pool.burst(position, "Flash", 1, {
		Color = ColorSequence.new(bright(color, 0.5)),
		Size = Particles.curve({ { 0, size * 0.5 }, { 0.25, size * 1.2 }, { 1, size * 1.5 } }),
	})
end

-- A spell circle that draws itself in, turns, and goes out.
function Shapes.sigil(position: Vector3, radius: number, duration: number, color: Color3, school: string, options: any?): any
	local settings = options or {}
	local spot, normal = position, Vector3.yAxis
	if not settings.Air then
		spot, normal = Ground.below(position)
	end
	local mark = Ground.take("Sigil", color, school)
	if not mark then
		return nil
	end
	local yaw = rng:NextNumber(0, TAU)
	mark:Place(spot, yaw, settings.Normal or normal)
	local handle = { Stopped = false }
	local spin = settings.Spin or 46
	local open = settings.Open or 0.3
	local close = settings.Close or 0.4
	local started = 0
	Shapes.animate(duration, function(_, _, time)
		started = time
		local grow = math.min(time / open, 1)
		mark:Size(radius * (0.35 + 0.65 * Easing.OutBack(grow)))
		mark:Spin(time * spin)
		local left = duration - time
		mark:Fade((if handle.Stopped then 0 else 1) * math.min(grow * 1.4, 1) * math.clamp(left / close, 0, 1))
		if settings.Follow and settings.Follow.Parent then
			local below, slope = Ground.below(settings.Follow.Position)
			mark:Place(below, yaw, slope)
		end
	end, function()
		mark:Release()
	end)
	function handle.Stop()
		handle.Stopped = true
	end
	handle.Mark = mark
	handle.Time = function(): number
		return started
	end
	return handle
end

local BODY = {
	"Head", "UpperTorso", "LowerTorso", "RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm",
	"RightUpperLeg", "RightLowerLeg", "LeftUpperLeg", "LeftLowerLeg",
}

-- A silhouette left standing where somebody just was.
function Shapes.afterimage(avatar: any, color: Color3, duration: number, options: any?)
	local settings = options or {}
	if not Shapes.near(avatar.Root.Position, 0.6) then
		return
	end
	local offset = settings.Offset or CFrame.identity
	local origin = avatar.Root.CFrame
	local pieces = {}
	local function add(shape: string, size: Vector3, frame: CFrame)
		local placed = if settings.Offset then origin * offset * origin:ToObjectSpace(frame) else frame
		local part = Pool.part(shape, color, size, placed, settings.Transparency or 0.45)
		if part then
			table.insert(pieces, part)
		end
	end
	for _, name in BODY do
		local part = avatar.Character:FindFirstChild(name)
		if part then
			add(if name == "Head" then "Ball" else "Block", if name == "Head" then V3(1.2, 1.2, 1.2) else part.Size * 0.94, part.CFrame)
		end
	end
	for _, weapon in avatar.Weapons do
		if avatar.Drawn then
			add("Block", V3(0.1, weapon.Length * 0.8, 0.36), weapon.Handle.CFrame * CF(0, weapon.Length * 0.58, 0))
		end
	end
	local start = settings.Transparency or 0.45
	local drift = settings.Drift
	Shapes.animate(duration, function(alpha, dt)
		for _, part in pieces do
			part.Transparency = start + (1 - start) * alpha
			if drift then
				part.CFrame += drift * dt
			end
		end
	end, function()
		for _, part in pieces do
			Pool.release(part)
		end
	end)
end

-- Streaks of light drawn in toward a point (charging), or thrown out from it.
function Shapes.gather(position: () -> Vector3, radius: number, duration: number, color: Color3, count: number)
	local amount = math.max(math.floor(count * math.min(Client.Settings.Quality.Particles, 1)), 3)
	local list = {}
	for index = 1, amount do
		local way = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)).Unit
		local part = Pool.part("Block", bright(color, 0.4), V3(0.12, 0.12, 1.6), CF(0, 9000, 0), 0.1)
		if part then
			list[index] = { Part = part, Way = way, Start = rng:NextNumber(0, 0.55), Far = radius * rng:NextNumber(0.7, 1.2) }
		end
	end
	Shapes.animate(duration, function(alpha)
		local center = position()
		for _, item in list do
			local part = math.clamp((alpha - item.Start) / (1 - item.Start), 0, 1)
			local distance = item.Far * (1 - Easing.InQuad(part))
			local at = center + item.Way * distance
			item.Part.CFrame = if distance > 0.2 then CFrame.lookAt(at, center) else CF(center)
			item.Part.Transparency = if part <= 0 or part >= 1 then 1 else 0.75 - 0.7 * part
		end
	end, function()
		for _, item in list do
			Pool.release(item.Part)
		end
	end)
end

Shapes.Ground = Ground
Shapes.burst = Pool.burst

return Shapes
