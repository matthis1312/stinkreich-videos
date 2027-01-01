--!nonstrict
-- Behaviour for DataModel services.
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Scheduler = require("./Scheduler")
local Instances = require("./Instances")
local Spatial = require("./Spatial")
local Layout = require("./Layout")
local Types = require("./Types")

local Enum = roblox.Enum :: any
local CFrame, Vector3, Vector2 = roblox.CFrame, roblox.Vector3, roblox.Vector2

local M = Instances.methods
local V = Instances.virtual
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
local function contextOf(instance)
	local dm = rawget(instance, "__dm") or Instances.dataModelOf(instance)
	return dm and dm.__context or Scheduler.context
end

local Services = {}

--------------------------------------------------------------------------------
-- DataModel
--------------------------------------------------------------------------------
define("ServiceProvider", {
	GetService = function(self, name)
		for _, child in self.__children do
			if child.__c.name == name then
				return child
			end
		end
		if not Instances.api.classes[name] then
			error(`'{name}' is not a valid Service name`, 2)
		end
		local service = Instances.construct(name)
		service.__dm = self
		service.Parent = self
		return service
	end,
	FindService = function(self, name)
		for _, child in self.__children do
			if child.__c.name == name then
				return child
			end
		end
		return nil
	end,
})
define("DataModel", {
	BindToClose = function(self, callback)
		if contextOf(self).isClient then
			error("BindToClose can only be called on the server", 2)
		end
		table.insert(self.__closers, callback)
	end,
	IsLoaded = function(self)
		return self.__loaded == true
	end,
})
virtual("DataModel", {
	Workspace = {
		get = function(self)
			return self:GetService("Workspace")
		end,
	},
	JobId = {
		get = function()
			return "00000000-0000-0000-0000-00000000beef"
		end,
	},
	PlaceId = {
		get = function()
			return 0
		end,
	},
	GameId = {
		get = function()
			return 0
		end,
	},
	PlaceVersion = {
		get = function()
			return 1
		end,
	},
	PrivateServerId = {
		get = function()
			return ""
		end,
	},
})

--------------------------------------------------------------------------------
-- RunService
--------------------------------------------------------------------------------
define("RunService", {
	IsServer = function(self)
		return not contextOf(self).isClient
	end,
	IsClient = function(self)
		return contextOf(self).isClient == true
	end,
	IsStudio = function()
		return Services.studio
	end,
	IsRunning = function()
		return true
	end,
	IsRunMode = function()
		return false
	end,
	IsEdit = function()
		return false
	end,
	BindToRenderStep = function(self, name, priority, callback)
		local context = contextOf(self)
		if not context.isClient then
			error("RunService:BindToRenderStep can only be called from the client", 2)
		end
		table.insert(context.renderSteps, { name = name, priority = priority, callback = callback })
		table.sort(context.renderSteps, function(a, b)
			return a.priority < b.priority
		end)
	end,
	UnbindFromRenderStep = function(self, name)
		local context = contextOf(self)
		for index = #context.renderSteps, 1, -1 do
			if context.renderSteps[index].name == name then
				table.remove(context.renderSteps, index)
				return
			end
		end
	end,
})
Services.studio = false

--------------------------------------------------------------------------------
-- TweenService
--------------------------------------------------------------------------------
local function ease(info, alpha)
	return Types.ease(info.EasingStyle.Name, info.EasingDirection.Name, alpha)
end
Services.ease = ease

local function lerpValue(a, b, alpha)
	local kind = typeof(a)
	if kind == "number" then
		return a + (b - a) * alpha
	elseif kind == "UDim2" then
		return a:Lerp(b, alpha)
	elseif kind == "Color3" or kind == "Vector2" or kind == "Vector3" or kind == "CFrame" then
		return a:Lerp(b, alpha)
	elseif kind == "UDim" then
		return roblox.UDim.new(a.Scale + (b.Scale - a.Scale) * alpha, a.Offset + (b.Offset - a.Offset) * alpha)
	elseif kind == "Rect" then
		return roblox.Rect.new(a.Min:Lerp(b.Min, alpha), a.Max:Lerp(b.Max, alpha))
	elseif kind == "NumberRange" then
		return roblox.NumberRange.new(a.Min + (b.Min - a.Min) * alpha, a.Max + (b.Max - a.Max) * alpha)
	elseif kind == "boolean" then
		return if alpha >= 1 then b else a
	end
	error(`TweenService cannot tween values of type {kind}`)
end

define("TweenService", {
	Create = function(_, instance, info, goals)
		if not isInstance(instance) then
			error("TweenService:Create: argument #1 must be an Instance", 2)
		end
		if Instances.typeOf(info) ~= "TweenInfo" then
			error("TweenService:Create: argument #2 must be a TweenInfo", 2)
		end
		for prop, goal in goals do
			if not instance.__c.props[prop] then
				error(`TweenService:Create no property named '{prop}' for object '{instance.Name}'`, 2)
			end
			local current = instance[prop]
			if typeof(current) ~= typeof(goal) then
				error(`TweenService:Create property named '{prop}' cannot be tweened due to type mismatch (property is a '{typeof(current)}', but given type is '{typeof(goal)}')`, 2)
			end
			lerpValue(current, goal, 0)
		end
		local tween = Instances.construct("Tween")
		tween.__p.Instance = instance
		tween.__p.TweenInfo = info
		tween.__goals = table.clone(goals)
		return tween
	end,
	GetValue = function(_, alpha, style, direction)
		return Types.ease(style.Name, direction.Name, alpha)
	end,
	SmoothDamp = function(_, current, target, velocity, smoothTime, _, dt)
		local omega = 2 / math.max(0.0001, smoothTime)
		local decay = math.exp(-omega * (dt or 1 / 60))
		return target + (current - target) * decay, velocity * decay
	end,
})

function Services.stepTweens(context, dt)
	for tween in context.tweens do
		if not rawget(tween, "__playing") then
			context.tweens[tween] = nil
			continue
		end
		local instance = tween.__p.Instance
		local info = tween.__p.TweenInfo
		if rawget(instance, "__destroyed") and not instance.Parent then
			context.tweens[tween] = nil
			tween.__playing = false
			continue
		end
		tween.__elapsed += dt
		local elapsed = tween.__elapsed - info.DelayTime
		if elapsed < 0 then
			continue
		end
		if not tween.__from then
			tween.__from = {}
			for prop in tween.__goals do
				tween.__from[prop] = instance[prop]
			end
		end
		local cycle = math.max(info.Time, 1e-6) * (if info.Reverses then 2 else 1)
		local index = math.floor(elapsed / cycle)
		local finished = info.RepeatCount >= 0 and index > info.RepeatCount
		local alpha
		if finished then
			alpha = if info.Reverses then 0 else 1
		else
			local phase = (elapsed - index * cycle) / math.max(info.Time, 1e-6)
			alpha = if phase > 1 then 2 - phase else phase
			alpha = ease(info, alpha)
		end
		for prop, goal in tween.__goals do
			instance[prop] = lerpValue(tween.__from[prop], goal, alpha)
		end
		if finished then
			tween.__playing = false
			tween.__p.PlaybackState = Enum.PlaybackState.Completed
			context.tweens[tween] = nil
			Instances.fire(tween, "Completed", Enum.PlaybackState.Completed)
		end
	end
end

--------------------------------------------------------------------------------
-- CollectionService, Debris, HttpService, TextService
--------------------------------------------------------------------------------
define("CollectionService", {
	GetTagged = function(self, tag)
		local dm = rawget(self, "__dm")
		local result = {}
		for instance in dm.__tagIndex[tag] or {} do
			table.insert(result, instance)
		end
		table.sort(result, function(a, b)
			return a.__id < b.__id
		end)
		return result
	end,
	GetInstanceAddedSignal = function(self, tag)
		local dm = rawget(self, "__dm")
		local signal = dm.__tagAdded[tag]
		if not signal then
			signal = Instances.newSignal("InstanceAdded:" .. tag)
			dm.__tagAdded[tag] = signal
		end
		return signal
	end,
	GetInstanceRemovedSignal = function(self, tag)
		local dm = rawget(self, "__dm")
		local signal = dm.__tagRemoved[tag]
		if not signal then
			signal = Instances.newSignal("InstanceRemoved:" .. tag)
			dm.__tagRemoved[tag] = signal
		end
		return signal
	end,
	AddTag = function(_, instance, tag)
		instance:AddTag(tag)
	end,
	RemoveTag = function(_, instance, tag)
		instance:RemoveTag(tag)
	end,
	HasTag = function(_, instance, tag)
		return instance:HasTag(tag)
	end,
	GetTags = function(_, instance)
		return instance:GetTags()
	end,
})
define("Debris", {
	AddItem = function(_, instance, lifetime)
		if not isInstance(instance) then
			error("Debris:AddItem expects an Instance", 2)
		end
		Scheduler.delay(lifetime or 10, function()
			instance:Destroy()
		end)
	end,
})

local guid = 0
define("HttpService", {
	GenerateGUID = function(_, braces)
		guid += 1
		local body = string.format("%08X-0000-4000-8000-%012X", 0x1A2B3C4D + guid * 7919, guid)
		return if braces == false then body else "{" .. body .. "}"
	end,
	JSONEncode = function(_, value)
		return serde.encode("json", value)
	end,
	JSONDecode = function(_, text)
		return serde.decode("json", text)
	end,
})
define("TextService", {
	GetTextBoundsAsync = function(_, params)
		local width, height = Layout.measure(params.Text, params.Size, "SourceSansPro", params.Width, 1)
		return Vector2.new(width, height)
	end,
	GetTextSize = function(_, text, size, _, frame)
		local width, height = Layout.measure(text, size, "SourceSansPro", frame.X, 1)
		return Vector2.new(width, height)
	end,
	FilterStringAsync = function(_, text)
		return {
			GetNonChatStringForBroadcastAsync = function()
				return text
			end,
		}
	end,
})

-- Only the sounds shipped with every client are guaranteed; the rest report Failure so the
-- fallback chains in AudioController get exercised.
Services.availableAssets = {
	["rbxasset://sounds/action_footsteps_plastic.mp3"] = true,
	["rbxasset://sounds/action_jump.mp3"] = true,
	["rbxasset://sounds/action_jump_land.mp3"] = true,
	["rbxasset://sounds/action_falling.ogg"] = true,
	["rbxasset://sounds/action_get_up.mp3"] = true,
	["rbxasset://sounds/action_swim.mp3"] = true,
	["rbxasset://sounds/impact_water.mp3"] = true,
	["rbxasset://sounds/uuhhh.mp3"] = true,
	["rbxasset://sounds/electronicpingshort.wav"] = true,
	["rbxasset://sounds/swordslash.wav"] = true,
}
define("ContentProvider", {
	PreloadAsync = function(_, list, callback)
		Scheduler.wait(0.05)
		for _, item in list do
			local id = if type(item) == "string" then item else (item:IsA("Sound") and item.SoundId or "")
			local ok = Services.availableAssets[id] or not string.find(id, "sounds/")
			if callback then
				callback(id, if ok then Enum.AssetFetchStatus.Success else Enum.AssetFetchStatus.Failure)
			end
		end
	end,
	GetAssetFetchStatus = function(_, id)
		return if Services.availableAssets[id] then Enum.AssetFetchStatus.Success else Enum.AssetFetchStatus.Failure
	end,
})
virtual("ContentProvider", {
	RequestQueueSize = {
		get = function()
			return 0
		end,
	},
})
define("SoundService", {
	PlayLocalSound = function(_, sound)
		sound:Play()
	end,
	SetListener = function() end,
	GetListener = function()
		return Enum.ListenerType.Camera
	end,
})

--------------------------------------------------------------------------------
-- Input
--------------------------------------------------------------------------------
define("UserInputService", {
	IsKeyDown = function(self, key)
		return contextOf(self).input.keys[key] == true
	end,
	IsMouseButtonPressed = function(self, button)
		return contextOf(self).input.keys[button] == true
	end,
	IsGamepadButtonDown = function(self, _, key)
		return contextOf(self).input.keys[key] == true
	end,
	GetMouseLocation = function(self)
		return contextOf(self).input.mouse
	end,
	GetMouseDelta = function(self)
		return contextOf(self).input.delta
	end,
	GetLastInputType = function(self)
		return contextOf(self).input.lastType
	end,
	GetFocusedTextBox = function(self)
		return contextOf(self).focusedTextBox
	end,
	GetConnectedGamepads = function(self)
		return if self.GamepadEnabled then { Enum.UserInputType.Gamepad1 } else {}
	end,
	GetNavigationGamepads = function()
		return { Enum.UserInputType.Gamepad1 }
	end,
	GetGamepadConnected = function(self)
		return self.GamepadEnabled
	end,
	GetGamepadState = function()
		return {}
	end,
	GetStringForKeyCode = function(_, key)
		return if #key.Name == 1 then key.Name else ""
	end,
	GetImageForKeyCode = function()
		return ""
	end,
	GetKeysPressed = function()
		return {}
	end,
	GetMouseButtonsPressed = function()
		return {}
	end,
	RecenterUserHeadCFrame = function() end,
})
local inputFlags = { TouchEnabled = "touch", KeyboardEnabled = "keyboard", GamepadEnabled = "gamepad", MouseEnabled = "mouseEnabled" }
local inputAccessors = {}
for prop, field in inputFlags do
	inputAccessors[prop] = {
		get = function(self)
			local input = contextOf(self).input
			return input ~= nil and input[field] == true
		end,
	}
end
inputAccessors.PreferredInput = {
	get = function(self)
		local input = contextOf(self).input
		return if input.gamepad then Enum.PreferredInput.Gamepad elseif input.touch then Enum.PreferredInput.Touch else Enum.PreferredInput.KeyboardAndMouse
	end,
}
virtual("UserInputService", inputAccessors)

define("ContextActionService", {
	BindAction = function(self, name, callback, _, ...)
		self:BindActionAtPriority(name, callback, false, 2000, ...)
	end,
	BindActionAtPriority = function(self, name, callback, _, priority, ...)
		local context = contextOf(self)
		context.actions[name] = { callback = callback, priority = priority, inputs = { ... }, order = Scheduler.now }
	end,
	UnbindAction = function(self, name)
		contextOf(self).actions[name] = nil
	end,
	SetTitle = function() end,
	SetPosition = function() end,
	SetImage = function() end,
	GetButton = function()
		return nil
	end,
})
define("GuiService", {
	GetGuiInset = function()
		return Vector2.new(0, Layout.TopInset), Vector2.zero
	end,
	IsTenFootInterface = function()
		return false
	end,
	GetInspectMenuEnabled = function()
		return false
	end,
	SetInspectMenuEnabled = function() end,
	CloseInspectMenu = function() end,
	Select = function() end,
	DismissNotification = function() end,
})
virtual("GuiService", {
	TopbarInset = {
		get = function(self)
			local viewport = Layout.viewports[rawget(self, "__dm")]
			return roblox.Rect.new(200, 0, (viewport and viewport.X or 1920) - 60, Layout.TopInset)
		end,
	},
	SelectedObject = {
		get = function(self)
			return contextOf(self).selected
		end,
		set = function(self, value)
			contextOf(self).selected = value
			Instances.changed(self, "SelectedObject", value)
		end,
	},
})
define("StarterGui", {
	SetCore = function(_, name)
		Services.coreCalls = Services.coreCalls or {}
		table.insert(Services.coreCalls, name)
	end,
	SetCoreGuiEnabled = function() end,
	GetCoreGuiEnabled = function()
		return true
	end,
	GetCore = function()
		return nil
	end,
})
define("ReplicatedFirst", {
	RemoveDefaultLoadingScreen = function(self)
		contextOf(self).loadingScreen = false
	end,
})
define("HapticService", {
	IsVibrationSupported = function()
		return false
	end,
	IsMotorSupported = function()
		return false
	end,
	SetMotor = function() end,
})
define("PathfindingService", {})

--------------------------------------------------------------------------------
-- Players
--------------------------------------------------------------------------------
define("Players", {
	GetPlayers = function(self)
		local result = {}
		for _, child in self.__children do
			if child.__c.name == "Player" then
				table.insert(result, child)
			end
		end
		return result
	end,
	GetPlayerByUserId = function(self, id)
		for _, player in self:GetPlayers() do
			if player.UserId == id then
				return player
			end
		end
		return nil
	end,
	GetPlayerFromCharacter = function(self, character)
		for _, player in self:GetPlayers() do
			if character and player.Character == character then
				return player
			end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function()
		Scheduler.wait(0.1)
		return "Someone"
	end,
	GetHumanoidDescriptionFromUserIdAsync = function()
		Scheduler.wait(0.1)
		return Instances.construct("HumanoidDescription")
	end,
	GetUserThumbnailAsync = function()
		Scheduler.wait(0.1)
		return "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150", true
	end,
	GetFriendsAsync = function()
		error("not available")
	end,
})
virtual("Players", {
	LocalPlayer = {
		get = function(self)
			return contextOf(self).localPlayer
		end,
	},
})
define("Player", {
	LoadCharacterAsync = function(self)
		contextOf(self).emulator:loadCharacter(self)
	end,
	Kick = function(self, reason)
		self.__kicked = reason or true
		local emulator = contextOf(self).emulator
		Scheduler.defer(function()
			emulator:removePlayer(self)
		end)
	end,
	DistanceFromCharacter = function(self, point)
		local character = self.Character
		local head = character and character:FindFirstChild("Head")
		return if head then (head.Position - point).Magnitude else 0
	end,
	GetNetworkPing = function()
		return 0.045
	end,
	RequestStreamAroundAsync = function(self, position)
		if Instances.typeOf(position) ~= "Vector3" then
			error("RequestStreamAroundAsync expects a Vector3", 2)
		end
		contextOf(self).emulator:requestStream(self, position)
		Scheduler.wait(0.1)
	end,
	HasAppearanceLoaded = function(self)
		return self.Character ~= nil
	end,
	IsFriendsWithAsync = function()
		return false
	end,
	IsInGroupAsync = function()
		return false
	end,
	GetMouse = function()
		error("[emulator] use UserInputService instead of GetMouse")
	end,
	Move = function(self, direction)
		local character = self.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:Move(direction)
		end
	end,
	ClearCharacterAppearance = function() end,
	SetAccountAge = function() end,
})

--------------------------------------------------------------------------------
-- Workspace
--------------------------------------------------------------------------------
local function requireParams(params, kind, name)
	if params ~= nil and Instances.typeOf(params) ~= kind then
		error(`{name}: expected {kind}, got {Instances.typeOf(params)}`, 3)
	end
end
local function result(hit)
	if not hit then
		return nil
	end
	return setmetatable(hit, Types.RaycastResult)
end

define("WorldRoot", {
	Raycast = function(self, origin, direction, params)
		requireParams(params, "RaycastParams", "Raycast")
		if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
			error("Raycast expects Vector3 origin and direction", 2)
		end
		if direction.Magnitude > 15000 then
			error("Raycast direction exceeds 15000 studs", 2)
		end
		Instances.stats.raycasts = (Instances.stats.raycasts or 0) + 1
		return result(Spatial.raycast(self, origin, direction, params))
	end,
	Spherecast = function(self, origin, radius, direction, params)
		requireParams(params, "RaycastParams", "Spherecast")
		if radius <= 0 or radius > 256 then
			error("Spherecast radius out of range", 2)
		end
		Instances.stats.raycasts = (Instances.stats.raycasts or 0) + 1
		local unit = direction.Unit
		local hit = Spatial.raycast(self, origin, direction + unit * radius, params)
		if not hit then
			return nil
		end
		hit.Distance = math.max(0, hit.Distance - radius)
		return result(hit)
	end,
	Blockcast = function(self, cframe, _, direction, params)
		requireParams(params, "RaycastParams", "Blockcast")
		return result(Spatial.raycast(self, cframe.Position, direction, params))
	end,
	GetPartBoundsInRadius = function(self, position, radius, params)
		requireParams(params, "OverlapParams", "GetPartBoundsInRadius")
		return Spatial.inRadius(self, position, radius, params)
	end,
	GetPartBoundsInBox = function(self, cframe, size, params)
		requireParams(params, "OverlapParams", "GetPartBoundsInBox")
		return Spatial.inBox(self, cframe, size, params)
	end,
	GetPartsInPart = function(self, part, params)
		requireParams(params, "OverlapParams", "GetPartsInPart")
		return Spatial.inBox(self, part.CFrame, part.Size, params)
	end,
	BulkMoveTo = function(_, parts, cframes, mode)
		if #parts ~= #cframes then
			error("BulkMoveTo: parts and cframes must be the same length", 2)
		end
		if mode ~= nil and mode ~= Enum.BulkMoveMode.FireCFrameChanged and mode ~= Enum.BulkMoveMode.FireAllEvents then
			error("BulkMoveTo: invalid mode", 2)
		end
		for index, part in parts do
			Instances.setCFrame(part, cframes[index])
		end
	end,
})
define("Workspace", {
	GetServerTimeNow = function()
		return Scheduler.now + 1_790_000_000
	end,
	GetRealPhysicsFPS = function()
		return 60
	end,
	GetNumAwakeParts = function()
		return 0
	end,
	PGSIsEnabled = function()
		return true
	end,
	ExperimentalSolverIsEnabled = function()
		return true
	end,
})
virtual("Workspace", {
	Terrain = {
		get = function(self)
			return self:FindFirstChildOfClass("Terrain")
		end,
	},
	DistributedGameTime = {
		get = function()
			return Scheduler.now - 100
		end,
	},
})
virtual("Camera", {
	ViewportSize = {
		get = function(self)
			return Layout.viewports[rawget(self, "__dm")] or Vector2.new(1920, 1080)
		end,
	},
})

--------------------------------------------------------------------------------
-- Terrain
--------------------------------------------------------------------------------
local function terrainWorkspace(terrain)
	return Instances.workspaceOf(terrain)
end

local function broadcastTerrain(terrain, op)
	local workspace = terrainWorkspace(terrain)
	Spatial.terrainAdd(workspace, op)
	if Instances.replicator then
		Instances.replicator.terrainChanged(terrain, op)
	end
end

define("Terrain", {
	WriteVoxels = function(self, region, resolution, materials, occupancy)
		if resolution ~= 4 then
			error("Resolution has to be 4", 2)
		end
		local minimum = region.CFrame.Position - region.Size / 2
		local size = region.Size / 4
		local nx, ny, nz = math.round(size.X), math.round(size.Y), math.round(size.Z)
		local x0, y0, z0 = minimum.X / 4, minimum.Y / 4, minimum.Z / 4
		if math.abs(x0 - math.round(x0)) > 1e-3 or math.abs(y0 - math.round(y0)) > 1e-3 or math.abs(z0 - math.round(z0)) > 1e-3 then
			error("Region has to be aligned to the grid (use Region3:ExpandToGrid)", 2)
		end
		if nx * ny * nz > 4194304 then
			error("Region is too large", 2)
		end
		if #materials ~= nx or #materials[1] ~= ny or #materials[1][1] ~= nz then
			error(`Materials array has the wrong size: got {#materials}x{#materials[1]}x{#materials[1][1]}, need {nx}x{ny}x{nz}`, 2)
		end
		if #occupancy ~= nx or #occupancy[1] ~= ny or #occupancy[1][1] ~= nz then
			error("Occupancy array has the wrong size", 2)
		end
		local count = nx * ny * nz
		local mat, occ = buffer.create(count), buffer.create(count)
		local palette, lookup, used = {}, {}, 0
		local air = Enum.Material.Air
		local offset = 0
		for i = 1, nx do
			local mi, oi = materials[i], occupancy[i]
			for j = 1, ny do
				local mj, oj = mi[j], oi[j]
				for k = 1, nz do
					local material, filled = mj[k], oj[k]
					if material ~= air and filled > 0 then
						local id = lookup[material]
						if not id then
							used += 1
							id = used
							if used > 250 then
								error("[emulator] too many materials in one WriteVoxels call")
							end
							lookup[material] = id
							palette[id] = material
						end
						buffer.writeu8(mat, offset, id)
						buffer.writeu8(occ, offset, math.clamp(math.ceil(filled * 255), 1, 255))
					end
					offset += 1
				end
			end
		end
		x0, y0, z0 = math.round(x0), math.round(y0), math.round(z0)
		broadcastTerrain(self, {
			kind = "voxels",
			x0 = x0, y0 = y0, z0 = z0,
			x1 = x0 + nx - 1, y1 = y0 + ny - 1, z1 = z0 + nz - 1,
			ny = ny, nz = nz,
			mat = mat, occ = occ, palette = palette,
		})
		Instances.stats.voxels = (Instances.stats.voxels or 0) + count
	end,
	FillBlock = function(self, cframe, size, material)
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
		local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
		local ex = math.abs(r00) * hx + math.abs(r01) * hy + math.abs(r02) * hz + 4
		local ey = math.abs(r10) * hx + math.abs(r11) * hy + math.abs(r12) * hz + 4
		local ez = math.abs(r20) * hx + math.abs(r21) * hy + math.abs(r22) * hz + 4
		broadcastTerrain(self, {
			kind = "block", x = x, y = y, z = z, hx = hx, hy = hy, hz = hz,
			r00 = r00, r01 = r01, r02 = r02, r10 = r10, r11 = r11, r12 = r12, r20 = r20, r21 = r21, r22 = r22,
			x0 = (x - ex) // 4, x1 = (x + ex) // 4, y0 = (y - ey) // 4, y1 = (y + ey) // 4, z0 = (z - ez) // 4, z1 = (z + ez) // 4,
			material = material, carve = material == Enum.Material.Air,
		})
	end,
	FillBall = function(self, center, radius, material)
		local e = radius + 4
		broadcastTerrain(self, {
			kind = "ball", x = center.X, y = center.Y, z = center.Z, radius = radius,
			x0 = (center.X - e) // 4, x1 = (center.X + e) // 4, y0 = (center.Y - e) // 4, y1 = (center.Y + e) // 4,
			z0 = (center.Z - e) // 4, z1 = (center.Z + e) // 4,
			material = material, carve = material == Enum.Material.Air,
		})
	end,
	FillCylinder = function(self, cframe, height, radius, material)
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cframe:GetComponents()
		local ex = math.abs(r00) * radius + math.abs(r01) * height / 2 + math.abs(r02) * radius + 4
		local ey = math.abs(r10) * radius + math.abs(r11) * height / 2 + math.abs(r12) * radius + 4
		local ez = math.abs(r20) * radius + math.abs(r21) * height / 2 + math.abs(r22) * radius + 4
		broadcastTerrain(self, {
			kind = "cylinder", x = x, y = y, z = z, radius = radius, hy = height / 2,
			r00 = r00, r01 = r01, r02 = r02, r10 = r10, r11 = r11, r12 = r12, r20 = r20, r21 = r21, r22 = r22,
			x0 = (x - ex) // 4, x1 = (x + ex) // 4, y0 = (y - ey) // 4, y1 = (y + ey) // 4, z0 = (z - ez) // 4, z1 = (z + ez) // 4,
			material = material, carve = material == Enum.Material.Air,
		})
	end,
	SetMaterialColor = function(self, material, color)
		if typeof(color) ~= "Color3" then
			error("SetMaterialColor expects a Color3", 2)
		end
		self.__colors = rawget(self, "__colors") or {}
		self.__colors[material.Name] = color
		if Instances.replicator then
			Instances.replicator.terrainColor(self, material, color)
		end
	end,
	GetMaterialColor = function(self, material)
		local colors = rawget(self, "__colors")
		return colors and colors[material.Name] or roblox.Color3.new(0.5, 0.5, 0.5)
	end,
	Clear = function(self)
		local state = Spatial.stateOf(terrainWorkspace(self))
		state.terrain = { ops = {}, index = {}, version = state.terrain.version + 1 }
	end,
	WorldToCell = function(_, position)
		return Vector3.new(position.X // 4, position.Y // 4, position.Z // 4)
	end,
	CellCenterToWorld = function(_, x, y, z)
		return Vector3.new(x * 4 + 2, y * 4 + 2, z * 4 + 2)
	end,
	ReadVoxels = function(self, region, resolution)
		if resolution ~= 4 then
			error("Resolution has to be 4", 2)
		end
		local minimum = region.CFrame.Position - region.Size / 2
		local size = region.Size / 4
		local nx, ny, nz = math.round(size.X), math.round(size.Y), math.round(size.Z)
		local materials, occupancies = { Size = size }, { Size = size }
		local workspace = terrainWorkspace(self)
		for i = 1, nx do
			materials[i], occupancies[i] = {}, {}
			for j = 1, ny do
				materials[i][j], occupancies[i][j] = {}, {}
				for k = 1, nz do
					local material, filled = Spatial.voxelAt(
						workspace,
						math.round(minimum.X / 4) + i - 1,
						math.round(minimum.Y / 4) + j - 1,
						math.round(minimum.Z / 4) + k - 1
					)
					materials[i][j][k] = material or Enum.Material.Air
					occupancies[i][j][k] = filled
				end
			end
		end
		return materials, occupancies
	end,
	CountCells = function()
		return Instances.stats.voxels or 0
	end,
})

--------------------------------------------------------------------------------
-- Lighting
--------------------------------------------------------------------------------
-- Same construction the engine documents: the sun circles once per day, tilted by latitude.
local function celestial(self, offset)
	local hour = (self.ClockTime + offset) % 24
	local angle = math.rad(hour / 24 * 360 - 90)
	local latitude = math.rad(self.GeographicLatitude)
	local base = Vector3.new(math.cos(angle), math.sin(angle), 0)
	return (CFrame.Angles(0, 0, 0) * CFrame.fromAxisAngle(Vector3.new(1, 0, 0), latitude - math.rad(23.5))):VectorToWorldSpace(base).Unit
end
define("Lighting", {
	GetSunDirection = function(self)
		return celestial(self, 0)
	end,
	GetMoonDirection = function(self)
		return celestial(self, 12)
	end,
	GetMinutesAfterMidnight = function(self)
		return self.ClockTime * 60
	end,
	SetMinutesAfterMidnight = function(self, minutes)
		self.ClockTime = (minutes / 60) % 24
	end,
	GetMoonPhase = function()
		return 0.75
	end,
})
virtual("Lighting", {
	ClockTime = {
		get = function(self)
			return self.__p.__ClockTime or 14
		end,
		set = function(self, value)
			self.__p.__ClockTime = value % 24
			Instances.changed(self, "ClockTime", value % 24)
		end,
	},
	TimeOfDay = {
		get = function(self)
			local hours = self.ClockTime
			return string.format("%02d:%02d:%02d", hours // 1, (hours % 1 * 60) // 1, (hours * 60 % 1 * 60) // 1)
		end,
		set = function(self, value)
			local h, m = string.match(value, "(%d+):(%d+)")
			self.ClockTime = tonumber(h) + (tonumber(m) or 0) / 60
		end,
	},
})

--------------------------------------------------------------------------------
-- DataStores
--------------------------------------------------------------------------------
local stores = {}
Services.stores = stores
Services.dataStoreFailures = 0 -- number of upcoming calls that should error
Services.dataStoreDisabled = false -- behaves like Studio without API access
Services.dataStoreCalls = {}

local function checkSerializable(value, path)
	local kind = type(value)
	if kind == "table" then
		if getmetatable(value) then
			error(`Cannot store a table with a metatable in a DataStore ({path})`, 0)
		end
		local array, dictionary, count, highest = false, false, 0, 0
		for key, item in value do
			if type(key) == "number" then
				array = true
				count += 1
				highest = math.max(highest, key)
				if key % 1 ~= 0 or key < 1 then
					error(`DataStore arrays need positive integer keys ({path}[{key}])`, 0)
				end
			elseif type(key) == "string" then
				dictionary = true
			else
				error(`DataStore keys must be strings or numbers ({path})`, 0)
			end
			checkSerializable(item, `{path}.{tostring(key)}`)
		end
		if array and dictionary then
			error(`Mixed table cannot be stored in a DataStore ({path})`, 0)
		end
		if array and highest ~= count then
			error(`Sparse array cannot be stored in a DataStore ({path}: {count} items, highest index {highest})`, 0)
		end
	elseif kind == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			error(`NaN/inf cannot be stored in a DataStore ({path})`, 0)
		end
	elseif kind == "string" then
		if not utf8.len(value) then
			error(`Invalid UTF-8 cannot be stored in a DataStore ({path})`, 0)
		end
	elseif kind ~= "boolean" then
		error(`Cannot store {typeof(value)} in a DataStore ({path})`, 0)
	end
end

local function roundTrip(value)
	if value == nil then
		return nil
	end
	checkSerializable(value, "data")
	local encoded = serde.encode("json", { value = value })
	if #encoded > 4_194_304 then
		error("DataStore value exceeds the 4 MB limit", 0)
	end
	return serde.decode("json", encoded).value
end

local function request(kind)
	table.insert(Services.dataStoreCalls, { kind = kind, time = Scheduler.now })
	Scheduler.wait(0.12)
	if Services.dataStoreDisabled then
		error("403: Studio access to APIs is not allowed. Enable it in Game Settings > Security.", 0)
	end
	if Services.dataStoreFailures > 0 then
		Services.dataStoreFailures -= 1
		error("502: API Services rejected request with error. HTTP 500 (Internal Server Error)", 0)
	end
end

define("DataStoreService", {
	GetDataStore = function(self, name, scope)
		if contextOf(self).isClient then
			error("DataStores can only be accessed from the server", 2)
		end
		if Services.dataStoreDisabled and Services.dataStoreThrowsOnGet then
			error("You must publish this place to the web to access DataStore.", 2)
		end
		local key = `{scope or "global"}/{name}`
		stores[key] = stores[key] or {}
		local store = Instances.construct("DataStore")
		store.__store = stores[key]
		return store
	end,
	GetOrderedDataStore = function(_, name)
		local store = Instances.construct("OrderedDataStore")
		stores["ordered/" .. name] = stores["ordered/" .. name] or {}
		store.__store = stores["ordered/" .. name]
		return store
	end,
	GetRequestBudgetForRequestType = function()
		return 60
	end,
})
define("GlobalDataStore", {
	GetAsync = function(self, key)
		request("Get")
		return roundTrip(self.__store[key])
	end,
	SetAsync = function(self, key, value)
		request("Set")
		self.__store[key] = roundTrip(value)
	end,
	RemoveAsync = function(self, key)
		request("Remove")
		local old = self.__store[key]
		self.__store[key] = nil
		return old
	end,
	UpdateAsync = function(self, key, transform)
		request("Update")
		local new = transform(roundTrip(self.__store[key]), nil)
		if new == nil then
			return nil
		end
		self.__store[key] = roundTrip(new)
		return roundTrip(new)
	end,
	IncrementAsync = function(self, key, delta)
		request("Increment")
		self.__store[key] = (self.__store[key] or 0) + (delta or 1)
		return self.__store[key]
	end,
})

local _ = CFrame
return Services
