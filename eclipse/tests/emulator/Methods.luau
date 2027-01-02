--!nonstrict
-- Behaviour for Instance, BasePart, Model, Humanoid, GUI and effect classes.
local roblox = require("@lune/roblox")
local Scheduler = require("./Scheduler")
local Signals = require("./Signals")
local Instances = require("./Instances")
local Spatial = require("./Spatial")
local Layout = require("./Layout")

local Enum = roblox.Enum :: any
local CFrame, Vector3, Vector2 = roblox.CFrame, roblox.Vector3, roblox.Vector2

local M = Instances.methods
local V = Instances.virtual
local typeOf = Instances.typeOf
local isInstance = Instances.isInstance

local function define(class, methods)
	M[class] = M[class] or {}
	for name, implementation in methods do
		M[class][name] = implementation
	end
end
local function virtual(class, props)
	V[class] = V[class] or {}
	for name, accessor in props do
		V[class][name] = accessor
	end
end

local function argCheck(index, value, expected, name)
	if typeOf(value) ~= expected then
		error(`{name}: argument #{index} expects {expected}, got {typeOf(value)}`, 3)
	end
end

--------------------------------------------------------------------------------
-- Object / Instance
--------------------------------------------------------------------------------
define("Object", {
	IsA = function(self, className)
		return self.__c.ancestors[className] == true
	end,
	GetPropertyChangedSignal = function(self, prop)
		if not self.__c.props[prop] then
			error(`{prop} is not a valid property name.`, 2)
		end
		return Instances.signal(self, "Prop:" .. prop)
	end,
})

local attributeTypes = {
	string = true, boolean = true, number = true, UDim = true, UDim2 = true, BrickColor = true, Color3 = true,
	Vector2 = true, Vector3 = true, CFrame = true, NumberSequence = true, ColorSequence = true, NumberRange = true,
	Rect = true, Font = true, EnumItem = true,
}

local function findChild(self, name, recursive)
	for _, child in self.__children do
		if child.__p.Name == name then
			return child
		end
	end
	if recursive then
		for _, child in self.__children do
			local found = findChild(child, name, true)
			if found then
				return found
			end
		end
	end
	return nil
end

local function destroy(self)
	if rawget(self, "__destroyed") then
		return
	end
	Instances.fire(self, "Destroying")
	Instances.setParent(self, nil)
	rawset(self, "__destroyed", true)
	for _, child in table.clone(self.__children) do
		destroy(child)
	end
	-- Destroying handlers run deferred, everything else is disconnected right away.
	for name, signal in self.__signals do
		if name ~= "Destroying" then
			signal:destroy()
		end
	end
end

local function cloneTree(source, map)
	local copy = Instances.construct(source.__c.name)
	copy.__dm = source.__dm
	map[source] = copy
	for prop, value in source.__p do
		copy.__p[prop] = value
	end
	for name, value in source.__attrs do
		copy.__attrs[name] = value
	end
	for tag in source.__tags do
		copy.__tags[tag] = true
	end
	if rawget(source, "__source") then
		copy.__source = source.__source
	end
	for _, child in source.__children do
		if child.__p.Archivable ~= false then
			local childCopy = cloneTree(child, map)
			rawset(childCopy, "__parent", copy)
			table.insert(copy.__children, childCopy)
		end
	end
	return copy
end

define("Instance", {
	AddTag = function(self, tag)
		argCheck(1, tag, "string", "AddTag")
		if self.__tags[tag] then
			return
		end
		self.__tags[tag] = true
		local dm = Instances.dataModelOf(self)
		if dm then
			Instances.tagChanged(dm, self, tag, true)
		end
		if Instances.replicator then
			Instances.replicator.tagChanged(self, tag, true)
		end
	end,
	RemoveTag = function(self, tag)
		if not self.__tags[tag] then
			return
		end
		self.__tags[tag] = nil
		local dm = Instances.dataModelOf(self)
		if dm then
			Instances.tagChanged(dm, self, tag, false)
		end
		if Instances.replicator then
			Instances.replicator.tagChanged(self, tag, false)
		end
	end,
	HasTag = function(self, tag)
		return self.__tags[tag] == true
	end,
	GetTags = function(self)
		local result = {}
		for tag in self.__tags do
			table.insert(result, tag)
		end
		return result
	end,
	ClearAllChildren = function(self)
		for _, child in table.clone(self.__children) do
			destroy(child)
		end
	end,
	Clone = function(self)
		if self.__p.Archivable == false then
			return nil
		end
		local map = {}
		local copy = cloneTree(self, map)
		for _, instance in map do
			for prop, value in instance.__p do
				if isInstance(value) and map[value] then
					instance.__p[prop] = map[value]
				end
			end
		end
		return copy
	end,
	Destroy = destroy,
	FindFirstChild = function(self, name, recursive)
		argCheck(1, name, "string", "FindFirstChild")
		return findChild(self, name, recursive)
	end,
	FindFirstChildOfClass = function(self, className)
		for _, child in self.__children do
			if child.__c.name == className then
				return child
			end
		end
		return nil
	end,
	FindFirstChildWhichIsA = function(self, className, recursive)
		for _, child in self.__children do
			if child.__c.ancestors[className] then
				return child
			end
		end
		if recursive then
			for _, child in self.__children do
				local found = child:FindFirstChildWhichIsA(className, true)
				if found then
					return found
				end
			end
		end
		return nil
	end,
	FindFirstAncestor = function(self, name)
		local node = self.Parent
		while node do
			if node.__p.Name == name then
				return node
			end
			node = node.Parent
		end
		return nil
	end,
	FindFirstAncestorOfClass = function(self, className)
		local node = self.Parent
		while node do
			if node.__c.name == className then
				return node
			end
			node = node.Parent
		end
		return nil
	end,
	FindFirstAncestorWhichIsA = function(self, className)
		local node = self.Parent
		while node do
			if node.__c.ancestors[className] then
				return node
			end
			node = node.Parent
		end
		return nil
	end,
	GetAttribute = function(self, name)
		argCheck(1, name, "string", "GetAttribute")
		return self.__attrs[name]
	end,
	GetAttributes = function(self)
		return table.clone(self.__attrs)
	end,
	SetAttribute = function(self, name, value)
		argCheck(1, name, "string", "SetAttribute")
		if not string.match(name, "^[%w_%-%.]+$") or #name > 100 then
			error(`"{name}" is not a valid attribute name`, 2)
		end
		if value ~= nil and not attributeTypes[typeOf(value)] then
			error(`{typeOf(value)} is not a supported attribute type`, 2)
		end
		if self.__attrs[name] == value then
			return
		end
		self.__attrs[name] = value
		Instances.fire(self, "AttributeChanged", name)
		Instances.fire(self, "Attr:" .. name)
		if Instances.replicator then
			Instances.replicator.attributeChanged(self, name, value)
		end
	end,
	GetAttributeChangedSignal = function(self, name)
		return Instances.signal(self, "Attr:" .. name)
	end,
	GetChildren = function(self)
		return table.clone(self.__children)
	end,
	GetDescendants = function(self)
		local result = {}
		local function walk(node)
			for _, child in node.__children do
				table.insert(result, child)
				walk(child)
			end
		end
		walk(self)
		return result
	end,
	GetFullName = function(self)
		return Instances.fullName(self)
	end,
	IsAncestorOf = function(self, other)
		local node = other.Parent
		while node do
			if node == self then
				return true
			end
			node = node.Parent
		end
		return false
	end,
	IsDescendantOf = function(self, other)
		if other == nil then
			return true
		end
		local node = self.Parent
		while node do
			if node == other then
				return true
			end
			node = node.Parent
		end
		return false
	end,
	WaitForChild = function(self, name, timeout)
		argCheck(1, name, "string", "WaitForChild")
		local found = findChild(self, name, false)
		if found then
			return found
		end
		local started = Scheduler.now
		local warned = false
		while true do
			Scheduler.wait(1 / 60)
			found = findChild(self, name, false)
			if found then
				return found
			end
			if timeout and Scheduler.now - started >= timeout then
				return nil
			end
			if not timeout and not warned and Scheduler.now - started > 5 then
				warned = true
				table.insert(Scheduler.warnings, `Infinite yield possible on '{Instances.fullName(self)}:WaitForChild("{name}")'\n{debug.traceback()}`)
			end
			if Scheduler.now - started > 300 then
				error(`[emulator] WaitForChild("{name}") on {Instances.fullName(self)} never resolved`)
			end
		end
	end,
})

--------------------------------------------------------------------------------
-- Parts and models
--------------------------------------------------------------------------------
local function setCFrame(part, cframe)
	local old = part.__p.CFrame
	if old == cframe then
		return
	end
	local x, y, z = cframe.X, cframe.Y, cframe.Z
	if x ~= x or y ~= y or z ~= z then
		error(`[emulator] NaN CFrame assigned to {Instances.fullName(part)}`, 3)
	end
	part.__p.CFrame = cframe
	local workspace = Instances.workspaceOf(part)
	if workspace then
		Spatial.touch(workspace, part)
	end
	Instances.changed(part, "CFrame", cframe)
end
Instances.setCFrame = setCFrame

local function dynamicBase(part)
	return part.__p.CFrame or CFrame.identity
end

virtual("BasePart", {
	CFrame = { get = dynamicBase, set = setCFrame },
	Position = {
		get = function(self)
			return dynamicBase(self).Position
		end,
		set = function(self, value)
			local current = dynamicBase(self)
			setCFrame(self, current - current.Position + value)
		end,
	},
	Orientation = {
		get = function(self)
			local x, y, z = dynamicBase(self):ToOrientation()
			return Vector3.new(math.deg(x), math.deg(y), math.deg(z))
		end,
		set = function(self, value)
			local current = dynamicBase(self)
			setCFrame(
				self,
				CFrame.new(current.Position) * CFrame.fromOrientation(math.rad(value.X), math.rad(value.Y), math.rad(value.Z))
			)
		end,
	},
	Rotation = {
		get = function(self)
			local x, y, z = dynamicBase(self):ToEulerAnglesXYZ()
			return Vector3.new(math.deg(x), math.deg(y), math.deg(z))
		end,
	},
	Size = {
		get = function(self)
			return self.__p.__Size or Vector3.new(4, 1.2, 2)
		end,
		set = function(self, value)
			if value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z then
				error(`[emulator] NaN Size assigned to {Instances.fullName(self)}`, 3)
			end
			if value.X < 0 or value.Y < 0 or value.Z < 0 then
				error(`[emulator] negative Size {value} assigned to {Instances.fullName(self)}`, 3)
			end
			if value.X > 2048 or value.Y > 2048 or value.Z > 2048 then
				error(`[emulator] Size {value} exceeds the 2048 stud part limit on {Instances.fullName(self)}`, 3)
			end
			-- Roblox clamps every axis to at least 0.001 studs.
			local clamped = Vector3.new(math.max(value.X, 0.001), math.max(value.Y, 0.001), math.max(value.Z, 0.001))
			self.__p.__Size = clamped
			local workspace = Instances.workspaceOf(self)
			if workspace then
				Spatial.touch(workspace, self)
			end
			Instances.changed(self, "Size", clamped)
		end,
	},
	AssemblyLinearVelocity = {
		get = function(self)
			return self.__p.__Velocity or Vector3.zero
		end,
		set = function(self, value)
			self.__p.__Velocity = value
			Instances.changed(self, "AssemblyLinearVelocity", value)
		end,
	},
	AssemblyRootPart = {
		get = function(self)
			local model = self:FindFirstAncestorOfClass("Model")
			local root = model and model:FindFirstChild("HumanoidRootPart")
			return root or self
		end,
	},
	AssemblyMass = {
		get = function(self)
			local size = self.Size
			return size.X * size.Y * size.Z * 0.7
		end,
	},
	Mass = {
		get = function(self)
			local size = self.Size
			return size.X * size.Y * size.Z * 0.7
		end,
	},
})

define("PVInstance", {
	GetPivot = function(self)
		if self:IsA("Model") then
			local primary = self.PrimaryPart
			if primary then
				return primary.CFrame * primary.PivotOffset
			end
			local stored = self.__p.__Pivot
			if stored then
				return stored
			end
			local cframe = self:GetBoundingBox()
			return CFrame.new(cframe.Position)
		end
		return self.CFrame * (self.__p.PivotOffset or CFrame.identity)
	end,
	PivotTo = function(self, target)
		argCheck(1, target, "CFrame", "PivotTo")
		if self:IsA("Model") then
			local current = self:GetPivot()
			local offset = target * current:Inverse()
			for _, descendant in self:GetDescendants() do
				if descendant:IsA("BasePart") then
					setCFrame(descendant, offset * descendant.CFrame)
				end
			end
			self.__p.__Pivot = target
		else
			setCFrame(self, target * (self.__p.PivotOffset or CFrame.identity):Inverse())
		end
	end,
})

define("BasePart", {
	GetMass = function(self)
		return self.Mass
	end,
	ApplyImpulse = function(self, impulse)
		argCheck(1, impulse, "Vector3", "ApplyImpulse")
		self.AssemblyLinearVelocity += impulse / math.max(self.AssemblyMass, 0.1)
	end,
	SetNetworkOwner = function(self, player)
		if self.__p.Anchored then
			error("Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.", 2)
		end
		if not Instances.workspaceOf(self) then
			error("Can only call Network Ownership API on a part that is descendent of Workspace", 2)
		end
		self.__owner = player
	end,
	GetNetworkOwner = function(self)
		return rawget(self, "__owner")
	end,
	CanSetNetworkOwnership = function(self)
		return not self.__p.Anchored
	end,
	GetConnectedParts = function(self)
		return { self }
	end,
	GetTouchingParts = function()
		return {}
	end,
	GetClosestPointOnSurface = function(self)
		return self.Position
	end,
	GetVelocityAtPosition = function(self)
		return self.AssemblyLinearVelocity
	end,
})

define("Model", {
	GetBoundingBox = function(self)
		local minX, minY, minZ = math.huge, math.huge, math.huge
		local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
		for _, part in self:GetDescendants() do
			if part:IsA("BasePart") then
				local _, _, _, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
				local size = part.Size / 2
				local position = part.Position
				local ex = math.abs(a) * size.X + math.abs(b) * size.Y + math.abs(c) * size.Z
				local ey = math.abs(d) * size.X + math.abs(e) * size.Y + math.abs(f) * size.Z
				local ez = math.abs(g) * size.X + math.abs(h) * size.Y + math.abs(i) * size.Z
				minX, maxX = math.min(minX, position.X - ex), math.max(maxX, position.X + ex)
				minY, maxY = math.min(minY, position.Y - ey), math.max(maxY, position.Y + ey)
				minZ, maxZ = math.min(minZ, position.Z - ez), math.max(maxZ, position.Z + ez)
			end
		end
		if minX == math.huge then
			return CFrame.identity, Vector3.zero
		end
		return CFrame.new((minX + maxX) / 2, (minY + maxY) / 2, (minZ + maxZ) / 2),
			Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
	end,
	GetExtentsSize = function(self)
		local _, size = self:GetBoundingBox()
		return size
	end,
	MoveTo = function(self, position)
		local pivot = self:GetPivot()
		self:PivotTo(pivot - pivot.Position + position)
	end,
	TranslateBy = function(self, delta)
		self:PivotTo(self:GetPivot() + delta)
	end,
	GetScale = function(self)
		return self.__p.__Scale or 1
	end,
	ScaleTo = function(self, scale)
		local ratio = scale / self:GetScale()
		self.__p.__Scale = scale
		local pivot = self:GetPivot()
		for _, part in self:GetDescendants() do
			if part:IsA("BasePart") then
				part.Size = part.Size * ratio
				local offset = pivot:ToObjectSpace(part.CFrame)
				part.CFrame = pivot * (offset - offset.Position + offset.Position * ratio)
			end
		end
	end,
})
virtual("Model", {
	WorldPivot = {
		get = function(self)
			return self:GetPivot()
		end,
		set = function(self, value)
			self.__p.__Pivot = value
		end,
	},
})

virtual("Attachment", {
	WorldCFrame = {
		get = function(self)
			local parent = self.Parent
			local base = if parent and (parent:IsA("BasePart")) then parent.CFrame else CFrame.identity
			return base * (self.__p.CFrame or CFrame.identity)
		end,
		set = function(self, value)
			self.CFrame = self.Parent.CFrame:ToObjectSpace(value)
		end,
	},
	WorldPosition = {
		get = function(self)
			return self.WorldCFrame.Position
		end,
		set = function(self, value)
			local current = self.WorldCFrame
			self.WorldCFrame = current - current.Position + value
		end,
	},
	Position = {
		get = function(self)
			return (self.__p.CFrame or CFrame.identity).Position
		end,
		set = function(self, value)
			local current = self.__p.CFrame or CFrame.identity
			self.CFrame = current - current.Position + value
		end,
	},
	Orientation = {
		get = function(self)
			local x, y, z = (self.__p.CFrame or CFrame.identity):ToOrientation()
			return Vector3.new(math.deg(x), math.deg(y), math.deg(z))
		end,
		set = function(self, value)
			local current = self.__p.CFrame or CFrame.identity
			self.CFrame = CFrame.new(current.Position)
				* CFrame.fromOrientation(math.rad(value.X), math.rad(value.Y), math.rad(value.Z))
		end,
	},
})

--------------------------------------------------------------------------------
-- Humanoid
--------------------------------------------------------------------------------
virtual("Humanoid", {
	Health = {
		get = function(self)
			return self.__p.__Health or 100
		end,
		set = function(self, value)
			local old = self.__p.__Health or 100
			value = math.clamp(value, 0, self.MaxHealth)
			if old == value then
				return
			end
			self.__p.__Health = value
			Instances.changed(self, "Health", value)
			Instances.fire(self, "HealthChanged", value)
			if value <= 0 and old > 0 then
				self.__state = Enum.HumanoidStateType.Dead
				Instances.fire(self, "Died")
			end
		end,
	},
	RootPart = {
		get = function(self)
			return self.Parent and self.Parent:FindFirstChild("HumanoidRootPart")
		end,
	},
	MoveDirection = {
		get = function(self)
			return rawget(self, "__move") or Vector3.zero
		end,
	},
	FloorMaterial = {
		get = function(self)
			return if rawget(self, "__airborne") then Enum.Material.Air elseif rawget(self, "__swimming") then Enum.Material.Water else rawget(self, "__floor") or Enum.Material.Grass
		end,
	},
	Jump = {
		get = function(self)
			return rawget(self, "__jump") == true
		end,
		set = function(self, value)
			self.__jump = value
		end,
	},
})
define("Humanoid", {
	Move = function(self, direction)
		argCheck(1, direction, "Vector3", "Humanoid:Move")
		self.__move = if direction.Magnitude > 1 then direction.Unit else direction
	end,
	MoveTo = function(self, position)
		self.__target = position
	end,
	ChangeState = function(self, state)
		argCheck(1, state, "EnumItem", "ChangeState")
		local old = self:GetState()
		self.__state = state
		if state == Enum.HumanoidStateType.Jumping then
			self.__jump = true
		elseif state == Enum.HumanoidStateType.Freefall then
			-- The ground lets go, so that a velocity set afterwards is not held back by it
			self.__airborne = true
		end
		Instances.fire(self, "StateChanged", old, state)
	end,
	GetState = function(self)
		return rawget(self, "__state") or Enum.HumanoidStateType.Running
	end,
	SetStateEnabled = function() end,
	GetStateEnabled = function()
		return true
	end,
	TakeDamage = function(self, amount)
		self.Health -= amount
	end,
	UnequipTools = function() end,
	GetAppliedDescription = function()
		return Instances.construct("HumanoidDescription")
	end,
	ApplyDescriptionAsync = function() end,
	GetMoveVelocity = function(self)
		return (rawget(self, "__move") or Vector3.zero) * self.WalkSpeed
	end,
	AddAccessory = function(self, accessory)
		accessory.Parent = self.Parent
	end,
	GetAccessories = function()
		return {}
	end,
})
define("Animator", {
	LoadAnimation = function(self, animation)
		local track = Instances.construct("AnimationTrack")
		track.__p.Animation = animation
		return track
	end,
	GetPlayingAnimationTracks = function()
		return {}
	end,
})
define("AnimationTrack", {
	Play = function() end,
	Stop = function() end,
	AdjustSpeed = function() end,
	AdjustWeight = function() end,
})

--------------------------------------------------------------------------------
-- Effects
--------------------------------------------------------------------------------
define("ParticleEmitter", {
	Emit = function(self, count)
		if count ~= nil then
			argCheck(1, count, "number", "ParticleEmitter:Emit")
		end
		Instances.stats.emitted = (Instances.stats.emitted or 0) + (count or 16)
	end,
	Clear = function() end,
})
define("Trail", { Clear = function() end })
define("Beam", { SetTextureOffset = function() end })
define("Tween", {
	Play = function(self)
		self.__playing = true
		self.__elapsed = 0
		self.__from = nil
		self.__p.PlaybackState = Enum.PlaybackState.Playing
		local context = Scheduler.context
		context.tweens[self] = true
	end,
	Cancel = function(self)
		if rawget(self, "__playing") then
			self.__playing = false
			self.__p.PlaybackState = Enum.PlaybackState.Cancelled
			Instances.fire(self, "Completed", Enum.PlaybackState.Cancelled)
		end
	end,
	Pause = function(self)
		self.__playing = false
	end,
})

define("Sound", {
	Play = function(self)
		self.__playing = true
		self.__started = Scheduler.now
		Instances.playing = Instances.playing or {}
		Instances.playing[self] = Scheduler.context
		Instances.stats.sounds = (Instances.stats.sounds or 0) + 1
		Instances.fire(self, "Played", self.SoundId)
	end,
	Stop = function(self)
		self.__playing = false
		Instances.fire(self, "Stopped", self.SoundId)
	end,
	Pause = function(self)
		self.__playing = false
	end,
	Resume = function(self)
		self.__playing = true
	end,
})
virtual("Sound", {
	IsPlaying = {
		get = function(self)
			return rawget(self, "__playing") == true
		end,
	},
	Playing = {
		get = function(self)
			return rawget(self, "__playing") == true
		end,
		set = function(self, value)
			if value then
				self:Play()
			else
				self:Stop()
			end
		end,
	},
	IsLoaded = {
		get = function()
			return true
		end,
	},
	TimeLength = {
		get = function()
			return 1
		end,
	},
})

--------------------------------------------------------------------------------
-- Remotes and bindables
--------------------------------------------------------------------------------
define("BindableEvent", {
	Fire = function(self, ...)
		Instances.signal(self, "Event"):fire(...)
	end,
})
define("BindableFunction", {
	Invoke = function(self, ...)
		return self.__p.OnInvoke(...)
	end,
})

local function remoteMethods(reliable)
	return {
		FireClient = function(self, player, ...)
			if not (isInstance(player) and player:IsA("Player")) then
				error("FireClient: player argument must be a Player object", 2)
			end
			Instances.replicator.toClient(self, player, reliable, ...)
		end,
		FireAllClients = function(self, ...)
			Instances.replicator.toAllClients(self, reliable, ...)
		end,
		FireServer = function(self, ...)
			Instances.replicator.toServer(self, reliable, ...)
		end,
	}
end
define("RemoteEvent", remoteMethods(true))
define("UnreliableRemoteEvent", remoteMethods(false))
define("BaseRemoteEvent", remoteMethods(true))

--------------------------------------------------------------------------------
-- Camera
--------------------------------------------------------------------------------
define("Camera", {
	WorldToViewportPoint = function(self, position)
		local localPoint = self.CFrame:PointToObjectSpace(position)
		local size = self.ViewportSize
		local depth = -localPoint.Z
		local tan = math.tan(math.rad(self.FieldOfView) / 2)
		if math.abs(depth) < 1e-3 then
			depth = 1e-3
		end
		local x = (localPoint.X / (depth * tan * (size.X / size.Y)) + 1) / 2 * size.X
		local y = (1 - localPoint.Y / (depth * tan)) / 2 * size.Y
		local visible = depth > 0 and x >= 0 and x <= size.X and y >= 0 and y <= size.Y
		return Vector3.new(x, y, depth), visible
	end,
	ViewportPointToRay = function(self, x, y, depth)
		local size = self.ViewportSize
		local tan = math.tan(math.rad(self.FieldOfView) / 2)
		local direction = self.CFrame:VectorToWorldSpace(
			Vector3.new((x / size.X * 2 - 1) * tan * (size.X / size.Y), (1 - y / size.Y * 2) * tan, -1)
		).Unit
		return roblox.Ray.new(self.CFrame.Position + direction * (depth or 0), direction)
	end,
	GetPartsObscuringTarget = function()
		return {}
	end,
})
M.Camera.WorldToScreenPoint = M.Camera.WorldToViewportPoint
M.Camera.ScreenPointToRay = M.Camera.ViewportPointToRay

--------------------------------------------------------------------------------
-- GUI
--------------------------------------------------------------------------------
local function invalidating(prop)
	return prop
end
invalidating(nil)

virtual("GuiBase2d", {
	AbsoluteSize = {
		get = function(self)
			return Layout.sizeOf(self)
		end,
	},
	AbsolutePosition = {
		get = function(self)
			return Layout.positionOf(self)
		end,
	},
	AbsoluteRotation = {
		get = function(self)
			return if self:IsA("GuiObject") then self.Rotation else 0
		end,
	},
})
virtual("ScrollingFrame", {
	AbsoluteCanvasSize = {
		get = function(self)
			return Layout.canvasOf(self)
		end,
	},
	AbsoluteWindowSize = {
		get = function(self)
			return Layout.sizeOf(self)
		end,
	},
})
for _, class in { "TextLabel", "TextButton", "TextBox" } do
	virtual(class, {
		TextBounds = {
			get = function(self)
				return Layout.textBounds(self)
			end,
		},
		TextFits = {
			get = function(self)
				local bounds = Layout.textBounds(self)
				local size = Layout.sizeOf(self)
				return bounds.X <= size.X + 1 and bounds.Y <= size.Y + 1
			end,
		},
		ContentText = {
			get = function(self)
				return (string.gsub(self.Text, "<[^<>]->", ""))
			end,
		},
	})
end
for _, class in { "UIListLayout", "UIGridLayout" } do
	virtual(class, {
		AbsoluteContentSize = {
			get = function(self)
				return Layout.contentSizeOf(self)
			end,
		},
	})
end
define("GuiObject", {
	TweenPosition = function()
		error("[emulator] use TweenService instead of TweenPosition")
	end,
})
define("ScrollingFrame", { ScrollToTop = function() end })
define("Path2D", {
	SetControlPoints = function(self, points)
		if #points > 250 then
			error("Path2D:SetControlPoints: too many control points", 2)
		end
		for _, point in points do
			if type(point) ~= "table" or point.__robloxType ~= "Path2DControlPoint" then
				error("Path2D:SetControlPoints expects Path2DControlPoint values", 2)
			end
		end
		self.__points = table.clone(points)
	end,
	GetControlPoints = function(self)
		return table.clone(rawget(self, "__points") or {})
	end,
	GetMaxControlPoints = function()
		return 250
	end,
})
define("TextBox", {
	CaptureFocus = function(self)
		Scheduler.context.focusedTextBox = self
	end,
	ReleaseFocus = function()
		Scheduler.context.focusedTextBox = nil
	end,
	IsFocused = function(self)
		return Scheduler.context.focusedTextBox == self
	end,
})
define("LayerCollector", { GetLayoutNodeTree = function() end })
define("ProximityPrompt", {
	InputHoldBegin = function(self)
		Scheduler.context.emulator:promptHold(self, true)
	end,
	InputHoldEnd = function(self)
		Scheduler.context.emulator:promptHold(self, false)
	end,
})

local _ = Signals
local __ = Vector2
return true
