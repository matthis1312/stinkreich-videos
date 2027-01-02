--!strict
--[[
	RigBuilder
	Turns a blueprint into an animated body made of anchored parts. Each part belongs to a
	bone; `Rig:Apply` solves the skeleton and moves every part in one BulkMoveTo call.

	Blueprints are functions that receive a drawing context `B`:
	  B.humanoid()                      use the shared humanoid skeleton
	  B.bone(name, parent, x, y, z)     add a bone (offset from its parent joint)
	  B.dangle(name, parent, x, y, z, length, stiffness)   a bone that swings: cloth, tails, hair
	  B.leg(name, parent, hip, upper, lower, foot, sign)   an IK leg: bones name1, name2, name3.
	                                    Clips and gaits only move the foot, through the pose
	                                    channel `name`; the joints are solved every frame.
	  B.reach(name, x, y, z)            a free hand. The pose channel `<name>Aim` (x = 0..1)
	                                    moves its origin from here to rig.Targets[name]
	  B.on(name)                        following shapes belong to this bone
	  B.block / wedge / cyl / ball / egg / cone / crystal / tri / rod   shapes in bone space
	  B.taper / tube / strap / eclipse  locks and folds, smooth limbs, flat bands, the sign of the black sun
	  B.weapon(bone, itemId)            a weapon from ItemConfig in that hand
	  B.pair(function(side, suffix))    runs twice: 1,"R" and -1,"L"
	  B.P                               palette
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Keys = require(script.Parent.Keys)
local Skeleton = require(script.Parent.Skeleton)
local WeaponBuilder = require(script.Parent.WeaponBuilder)

local RigBuilder = {}

local V3 = Vector3.new
local A = CFrame.Angles
local rad = math.rad

type Dangle = { Name: string, Parent: string, Length: number, Stiffness: number, Tip: Vector3, Velocity: Vector3, Fresh: boolean }

type Leg = { Name: string, Upper: Vector3, Lower: Vector3, Foot: Vector3, Sign: number, Pole: Vector3 }

export type Rig = {
	Name: string,
	Model: Model,
	Scale: number,
	Bones: { Skeleton.Bone },
	Parts: { BasePart },
	Owners: { string },
	Offsets: { CFrame },
	Frames: { CFrame },
	World: { [string]: CFrame },
	Dangles: { [string]: Dangle },
	Legs: { [string]: Leg },
	Targets: { [string]: Vector3 },
	Root: BasePart,
	Trails: { { Bone: string, Base: Vector3, Tip: Vector3 } },
	Info: any,
	Apply: (self: Rig, root: CFrame, pose: Skeleton.Pose, dt: number?) -> (),
	Point: (self: Rig, bone: string, offset: Vector3?) -> Vector3,
	Destroy: (self: Rig) -> (),
}

local blueprints: { [string]: (any) -> any } = {}
local function loadBlueprints()
	for _, module in script.Parent.Blueprints:GetChildren() do
		if module:IsA("ModuleScript") then
			for name, blueprint in (require(module) :: any) do
				blueprints[name] = blueprint
			end
		end
	end
end

local Rig = {}
Rig.__index = Rig

local GRAVITY = V3(0, -60, 0)

--[[
	Solves the skeleton for a root frame and a pose, then moves the parts. The root is the
	point between the feet; +Y up, -Z forward. Pass dt to let cloth and tails swing.
]]
function Rig.Apply(self: any, root: CFrame, pose: Skeleton.Pose, dt: number?)
	local world, scale = self.World, self.Scale
	local base = root * CFrame.new(0, Skeleton.RootHeight * scale, 0)
	if self.Info.Grounded then
		base = root
	end
	local dangles, legs = self.Dangles, self.Legs
	for _, bone in self.Bones do
		local parent = if bone.Parent then world[bone.Parent] else base
		local frame = parent * bone.Rest
		if bone.Reach then
			local aim, goal = pose[bone.Reach], self.Targets[bone.Name]
			if aim and goal then
				frame = frame.Rotation + frame.Position:Lerp(goal, math.clamp(aim.X, 0, 1))
			end
		end
		local leg = legs[bone.Name]
		if leg then
			-- Solve the whole leg at its first joint; the other two follow below
			local offset = pose[leg.Name]
			local foot = base * (leg.Foot + (if offset then offset.Position * scale else Vector3.zero))
			local inverse = frame.Rotation:Inverse()
			local hip, knee = Skeleton.solveLimb(leg.Upper, leg.Lower, inverse * (foot - frame.Position), inverse * (base.Rotation * leg.Pole), leg.Sign)
			frame *= hip
			local shin = frame * CFrame.new(leg.Upper) * knee
			local paw = base.Rotation * (if offset then offset.Rotation else CFrame.identity) + shin * leg.Lower
			world[bone.Name] = frame
			world[leg.Name .. "2"] = shin
			world[leg.Name .. "3"] = paw
			continue
		elseif bone.Solved then
			continue
		end
		local rotation = pose[bone.Name]
		if rotation then
			if scale ~= 1 then
				rotation = rotation.Rotation + rotation.Position * scale
			end
			frame *= rotation
		end
		local dangle = dangles[bone.Name]
		if dangle and dt then
			-- A weighted point chases the spot below the joint; the bone points at it
			local anchor = frame.Position
			local ideal = frame * V3(0, -dangle.Length, 0)
			if dangle.Fresh then
				dangle.Tip = ideal
				dangle.Velocity = Vector3.zero
				dangle.Fresh = false
			end
			local step = math.min(dt, 1 / 30)
			local velocity = dangle.Velocity + ((ideal - dangle.Tip) * dangle.Stiffness + GRAVITY) * step
			velocity *= math.exp(-6.5 * step)
			local reach = dangle.Tip + velocity * step - anchor
			if reach.Magnitude > 1e-3 then
				local tip = anchor + reach.Unit * dangle.Length
				if (tip - ideal).Magnitude > dangle.Length * 1.5 then
					tip = ideal:Lerp(tip, 0.6)
				end
				dangle.Velocity = velocity
				dangle.Tip = tip
				frame = Skeleton.basis(anchor - tip, -frame.LookVector) + anchor
			end
		end
		world[bone.Name] = frame
	end
	local frames, owners, offsets = self.Frames, self.Owners, self.Offsets
	for index, owner in owners do
		frames[index] = world[owner] * offsets[index]
	end
	Workspace:BulkMoveTo(self.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	self.Root.CFrame = base
end

-- World position of a point attached to a bone.
function Rig.Point(self: any, bone: string, offset: Vector3?): Vector3
	local frame = self.World[bone]
	if not frame then
		return self.Root.Position
	end
	return if offset then frame * (offset * self.Scale) else frame.Position
end

-- Forgets swinging momentum, for teleports.
function Rig.Settle(self: any)
	for _, dangle in self.Dangles do
		dangle.Fresh = true
	end
end

function Rig.Destroy(self: any)
	self.Model:Destroy()
end

function RigBuilder.build(name: string, options: any?): Rig
	if not next(blueprints) then
		loadBlueprints()
	end
	local blueprint = blueprints[name]
	assert(blueprint, `Unknown rig blueprint "{name}"`)
	local settings = options or {}
	local scale: number = settings.Scale or 1

	local model = Instance.new("Model")
	model.Name = settings.Name or name
	local root = Instance.new("Part")
	root.Name = "RigRoot"
	root.Size = V3(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root

	local bones: { any } = {}
	local legs: { [string]: Leg } = {}
	local dangles: { [string]: Dangle } = {}
	local parts: { BasePart }, owners: { string }, offsets: { CFrame } = {}, {}, {}
	local trails = {}
	local current = "Hips"
	local mirrored = 1

	local B: any = { P = settings.Palette or {}, Options = settings, Scale = scale, Model = model }
	B.Rng = Random.new(settings.Seed or 7)

	local function claim(from: number)
		-- Everything PartKit just created below `from` belongs to the current bone
		local children = model:GetChildren()
		for index = from + 1, #children do
			local part = children[index]
			if part:IsA("BasePart") then
				table.insert(parts, part)
				table.insert(owners, current)
				table.insert(offsets, part.CFrame)
			end
		end
	end

	local function surface(style: any): any
		if style.Collide == nil or style.Collide then
			style = PartKit.with(style, { Collide = false })
		end
		return style
	end

	local function frameOf(position: any, angles: any?): CFrame
		local frame = CFrame.new(position[1] * mirrored * scale, position[2] * scale, position[3] * scale)
		if angles then
			frame *= A(rad(angles[1] or 0), rad((angles[2] or 0) * mirrored), rad((angles[3] or 0) * mirrored))
		end
		return frame
	end

	local function sized(size: any): Vector3
		return V3(size[1], size[2], size[3]) * scale
	end

	local function draw(callback: () -> ())
		local before = #model:GetChildren()
		callback()
		claim(before)
	end

	function B.humanoid(changes: any?)
		for _, bone in Skeleton.Humanoid do
			local rest = bone.Rest
			local change = changes and changes[bone.Name]
			if change then
				rest = CFrame.new(change[1], change[2], change[3])
			end
			table.insert(bones, { Name = bone.Name, Parent = bone.Parent, Rest = rest.Rotation + rest.Position * scale })
		end
	end
	function B.bone(boneName: string, parent: string?, x: number, y: number, z: number, angles: any?)
		local rest = CFrame.new(x * scale, y * scale, z * scale)
		if angles then
			rest *= A(rad(angles[1] or 0), rad(angles[2] or 0), rad(angles[3] or 0))
		end
		table.insert(bones, { Name = boneName, Parent = parent, Rest = rest })
	end
	function B.dangle(boneName: string, parent: string, x: number, y: number, z: number, length: number, stiffness: number?, angles: any?)
		B.bone(boneName, parent, x, y, z, angles)
		dangles[boneName] = {
			Name = boneName,
			Parent = parent,
			Length = length * scale,
			Stiffness = stiffness or 90,
			Tip = Vector3.zero,
			Velocity = Vector3.zero,
			Fresh = true,
		}
	end
	function B.leg(legName: string, parent: string, hip: any, upper: number, lower: number, foot: any, sign: number, pole: any?)
		B.bone(legName .. "1", parent, hip[1], hip[2], hip[3])
		table.insert(bones, { Name = legName .. "2", Parent = legName .. "1", Rest = CFrame.new(0, -upper * scale, 0), Solved = true })
		table.insert(bones, { Name = legName .. "3", Parent = legName .. "2", Rest = CFrame.new(0, -lower * scale, 0), Solved = true })
		legs[legName .. "1"] = {
			Name = legName,
			Upper = V3(0, -upper * scale, 0),
			Lower = V3(0, -lower * scale, 0),
			Foot = V3(foot[1], foot[2], foot[3]) * scale,
			Sign = sign,
			Pole = if pole then V3(pole[1], pole[2], pole[3]) else V3(0, 0, sign),
		}
	end
	function B.reach(boneName: string, x: number, y: number, z: number)
		table.insert(bones, { Name = boneName, Parent = nil, Rest = CFrame.new(x * scale, y * scale, z * scale), Reach = boneName .. "Aim" })
	end
	function B.on(boneName: string)
		current = boneName
	end
	function B.pair(callback: (number, string) -> ())
		mirrored = 1
		callback(1, "R")
		mirrored = -1
		callback(-1, "L")
		mirrored = 1
	end
	function B.block(position: any, size: any, style: any, angles: any?)
		draw(function()
			PartKit.block(model, frameOf(position, angles), sized(size), surface(style))
		end)
	end
	function B.wedge(position: any, size: any, style: any, angles: any?)
		draw(function()
			PartKit.wedge(model, frameOf(position, angles), sized(size), surface(style))
		end)
	end
	function B.cyl(position: any, radius: number, height: number, style: any, angles: any?)
		draw(function()
			PartKit.cylinder(model, frameOf(position, angles), radius * scale, height * scale, surface(style))
		end)
	end
	function B.ball(position: any, radius: number, style: any)
		draw(function()
			PartKit.ball(model, frameOf(position).Position, radius * scale, surface(style))
		end)
	end
	function B.egg(position: any, size: any, style: any, angles: any?)
		draw(function()
			PartKit.ellipsoid(model, frameOf(position, angles), sized(size), surface(style))
		end)
	end
	-- Teeth and claws are two wedges back to back; larger spikes get a second pair across
	-- the first so they come to a point from every side.
	local function spike(frame: CFrame, radius: number, height: number, style: any)
		local large = radius >= 0.17 * scale
		local size = V3(radius * (if large then 0.62 else 1.05), height, radius * 0.95)
		for turn = 0, if large then 1 else 0 do
			local base = frame * A(0, turn * math.pi / 2, 0)
			PartKit.wedge(model, base * CFrame.new(0, height / 2, radius * 0.475) * A(0, math.pi, 0), size, style)
			PartKit.wedge(model, base * CFrame.new(0, height / 2, -radius * 0.475), size, style)
		end
	end
	function B.cone(position: any, radius: number, height: number, sides: number, style: any, angles: any?)
		draw(function()
			if radius <= 0.27 then
				spike(frameOf(position, angles), radius * scale, height * scale, surface(style))
			else
				PartKit.cone(model, frameOf(position, angles), radius * scale, height * scale, sides, surface(style))
			end
		end)
	end
	function B.crystal(position: any, radius: number, height: number, style: any, angles: any?)
		draw(function()
			local frame, r, h, look = frameOf(position, angles), radius * scale, height * scale, surface(style)
			local shaft = h * 0.62
			PartKit.block(model, frame * CFrame.new(0, shaft / 2, 0), V3(r * 1.5, shaft, r * 1.9), look)
			spike(frame * CFrame.new(0, shaft, 0), r, h - shaft, look)
		end)
	end
	local function spot(p: any): Vector3
		return V3(p[1] * mirrored, p[2], p[3]) * scale
	end
	function B.tri(a: any, b: any, c: any, thickness: number, style: any)
		draw(function()
			PartKit.triangle(model, spot(a), spot(b), spot(c), thickness * scale, surface(style))
		end)
	end
	function B.rod(a: any, b: any, radius: number, style: any)
		draw(function()
			PartKit.rod(model, spot(a), spot(b), radius * scale, surface(style))
		end)
	end
	-- Soft pointed lock or fold; `sink` is the share that reaches back behind `a`
	function B.taper(a: any, b: any, radius: number, style: any, sink: number?)
		draw(function()
			PartKit.taper(model, spot(a), spot(b), radius * scale, surface(style), sink)
		end)
	end
	-- Pointed tuft, tooth or thorn from `a` to `b` with flat faces; one part
	function B.spike(a: any, b: any, width: number, style: any, roll: number?)
		draw(function()
			PartKit.spike(model, spot(a), spot(b), width * scale, surface(style), roll)
		end)
	end
	-- Smooth limb between two joints: a rod with round ends. `open` leaves out the first
	-- ball where another limb already ends in one.
	function B.tube(a: any, b: any, first: number, last: number, style: any, open: boolean?)
		if not open then
			B.ball(a, first, style)
		end
		B.rod(a, b, (first + last) / 2, style)
		B.ball(b, last, style)
	end
	-- Flat band from `a` to `b` whose broad side faces `normal` (the front by default)
	function B.strap(a: any, b: any, width: number, thickness: number, style: any, normal: any?)
		draw(function()
			local from, to = spot(a), spot(b)
			local face = if normal then V3(normal[1] * mirrored, normal[2], normal[3]) else -Vector3.zAxis
			local frame = CFrame.lookAt((from + to) / 2, to, face)
			PartKit.block(model, frame, V3(width * scale, thickness * scale, (to - from).Magnitude + thickness * scale), surface(style))
		end)
	end
	-- The black sun in its ring, facing the front
	function B.eclipse(position: any, radius: number, ring: any, disc: any, rays: number?, angles: any?)
		draw(function()
			PartKit.eclipse(model, frameOf(position, angles), radius * scale, surface(ring), surface(disc), rays)
		end)
	end
	-- Tapered limb segment hanging down from the bone
	function B.limb(length: number, top: number, bottom: number, style: any, x: number?, z: number?)
		local offset = x or 0
		B.egg({ offset, -length * 0.06, z or 0 }, { top * 2.1, top * 2.1, top * 2.1 }, style)
		B.cyl({ offset, -length * 0.32, z or 0 }, top, length * 0.62, style)
		B.cyl({ offset, -length * 0.74, z or 0 }, (top + bottom) / 2, length * 0.5, style)
		B.egg({ offset, -length, z or 0 }, { bottom * 2.05, bottom * 2.05, bottom * 2.05 }, style)
	end
	-- `source` is an item id or a Visual table for weapons players can never own
	function B.weapon(boneName: string, source: any, factor: number?)
		local size = factor or 1
		local weapon = if type(source) == "string"
			then WeaponBuilder.build(source, nil, boneName == "HandL", false)
			else WeaponBuilder.fromVisual(source)
		if not weapon then
			return
		end
		local grip = Keys.Grip
		for _, part in weapon.Model:GetChildren() do
			if part:IsA("BasePart") and part ~= weapon.Handle then
				local offset = part.CFrame
				part.Size *= size * scale
				offset = offset.Rotation + offset.Position * size * scale
				local gripFrame = grip.Rotation + grip.Position * scale
				part.Anchored = true
				part.Parent = model
				table.insert(parts, part)
				table.insert(owners, boneName)
				table.insert(offsets, gripFrame * offset)
			end
		end
		weapon.Model:Destroy()
		table.insert(trails, {
			Bone = boneName,
			Base = grip * V3(0, weapon.Length * 0.25 * size, 0),
			Tip = grip * V3(0, weapon.Length * size, 0),
		})
	end
	function B.trail(boneName: string, base: any, tip: any)
		table.insert(trails, { Bone = boneName, Base = V3(base[1], base[2], base[3]), Tip = V3(tip[1], tip[2], tip[3]) })
	end
	function B.light(color: Color3, brightness: number, range: number)
		local last = parts[#parts]
		if last then
			PartKit.light(last, color, brightness, range * scale)
		end
	end

	local info = blueprint(B) or {}
	model.Parent = settings.Parent

	return setmetatable({
		Name = name,
		Model = model,
		Scale = scale,
		Bones = bones,
		Parts = parts,
		Owners = owners,
		Offsets = offsets,
		Frames = table.create(#parts, CFrame.identity),
		World = {},
		Dangles = dangles,
		Legs = legs,
		Targets = {},
		Root = root,
		Trails = trails,
		Info = info,
	}, Rig) :: any
end

function RigBuilder.exists(name: string): boolean
	if not next(blueprints) then
		loadBlueprints()
	end
	return blueprints[name] ~= nil
end

function RigBuilder.names(): { string }
	if not next(blueprints) then
		loadBlueprints()
	end
	local names = {}
	for name in blueprints do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

return RigBuilder
