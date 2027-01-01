--!nonstrict
--[[
	Input
	Turns keys, buttons and fingers into named actions, so the rest of the game never asks
	which device is in use.

		Input.Pressed:Connect(function(action) ... end)
		Input.isHeld("Block")
		Input.takeLook()          camera movement since the last frame, in radians
		Input.lock("Menu")        gameplay input off, cursor free, until unlock("Menu")

	On-screen buttons call press / release with the same action names. Gamepads get a second
	layer of abilities while the left bumper is held.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = require(script.Parent)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Input = {}

local player = Players.LocalPlayer
local K = Enum.KeyCode
local M = Enum.UserInputType

Input.Pressed = Signal.new() -- (action) while playing
Input.Released = Signal.new() -- (action)
Input.Command = Signal.new() -- (action) menus and other things that also work while locked
Input.DeviceChanged = Signal.new() -- ("Keyboard" | "Gamepad" | "Touch")
Input.LockChanged = Signal.new() -- (locked)
Input.Device = "Keyboard"
Input.Locked = false
Input.Stick = Vector2.zero -- virtual thumbstick, set by the touch interface

-- Actions that open something; they fire Command instead of Pressed
local COMMANDS = { Character = true, Skills = true, Map = true, Journal = true, Party = true, Skip = true }

local BINDINGS: { [any]: string } = {
	[M.MouseButton1] = "Light",
	[M.MouseButton2] = "Heavy",
	[M.MouseButton3] = "LockOn",
	[K.Q] = "Dodge",
	[K.LeftShift] = "Sprint",
	[K.F] = "Block",
	[K.Space] = "Jump",
	[K.T] = "LockOn",
	[K.One] = "Ability1",
	[K.Two] = "Ability2",
	[K.Three] = "Ability3",
	[K.Four] = "Ability4",
	[K.Z] = "Ability1",
	[K.X] = "Ability2",
	[K.C] = "Ability3",
	[K.V] = "Ability4",
	[K.R] = "Flask",
	[K.G] = "Transform",
	[K.Tab] = "Character",
	[K.I] = "Character",
	[K.K] = "Skills",
	[K.M] = "Map",
	[K.J] = "Journal",
	[K.P] = "Party",
	[K.Return] = "Skip",

	[K.ButtonA] = "Jump",
	[K.ButtonX] = "Light",
	[K.ButtonY] = "Heavy",
	[K.ButtonB] = "Dodge",
	[K.ButtonR2] = "Sprint",
	[K.ButtonL2] = "Block",
	[K.ButtonR1] = "LockOn",
	[K.ButtonR3] = "LockOn",
	[K.DPadUp] = "Transform",
	[K.DPadDown] = "Flask",
	[K.DPadLeft] = "Map",
	[K.DPadRight] = "Journal",
	[K.ButtonSelect] = "Character",
}

-- While the left bumper is held
local CHORDS: { [any]: string } = {
	[K.ButtonX] = "Ability1",
	[K.ButtonY] = "Ability2",
	[K.ButtonB] = "Ability3",
	[K.ButtonR1] = "Ability4",
}

local GLYPHS: { [string]: { [string]: string } } = {
	Keyboard = {
		Move = "W A S D",
		Light = "LMB",
		Heavy = "RMB",
		Dodge = "Q",
		Sprint = "Shift",
		Block = "F",
		Jump = "Space",
		LockOn = "T",
		Ability1 = "1",
		Ability2 = "2",
		Ability3 = "3",
		Ability4 = "4",
		Flask = "R",
		Transform = "G",
		Interact = "E",
		Character = "Tab",
		Skills = "K",
		Map = "M",
		Journal = "J",
		Party = "P",
		Skip = "Enter",
	},
	Gamepad = {
		Move = "L",
		Light = "X",
		Heavy = "Y",
		Dodge = "B",
		Sprint = "RT",
		Block = "LT",
		Jump = "A",
		LockOn = "RB",
		Ability1 = "LB+X",
		Ability2 = "LB+Y",
		Ability3 = "LB+B",
		Ability4 = "LB+RB",
		Flask = "D\u{2193}",
		Transform = "D\u{2191}",
		Interact = "X",
		Character = "View",
		Skills = "View",
		Map = "D\u{2190}",
		Journal = "D\u{2192}",
		Party = "View",
		Skip = "B",
	},
	Touch = {},
}

-- What to print on a button or prompt for the current device. Empty on touch screens.
function Input.glyph(action: string): string
	return GLYPHS[Input.Device][action] or ""
end

--------------------------------------------------------------------------------
-- STATE
--------------------------------------------------------------------------------
local held: { [string]: boolean } = {}
local sources: { [any]: string } = {} -- physical button -> the action it started
local locks: { [string]: boolean } = {}
local chord = false
local look = Vector2.zero
local rightStick = Vector2.zero
local freeCursor = false
local controls: any = nil

function Input.isHeld(action: string): boolean
	return held[action] == true
end

function Input.press(action: string)
	if COMMANDS[action] then
		Input.Command:Fire(action)
		return
	end
	if Input.Locked or held[action] then
		return
	end
	held[action] = true
	Input.Pressed:Fire(action)
end

function Input.release(action: string)
	if held[action] then
		held[action] = nil
		Input.Released:Fire(action)
	end
end

local function refreshLock()
	local locked = next(locks) ~= nil
	if locked == Input.Locked then
		return
	end
	Input.Locked = locked
	if locked then
		for action in table.clone(held) do
			Input.release(action)
		end
		Input.Stick = Vector2.zero
		look = Vector2.zero
	end
	if controls then
		if locked then
			controls:Disable()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:Move(Vector3.zero)
			end
		else
			controls:Enable()
		end
	end
	Input.LockChanged:Fire(locked)
end

function Input.lock(reason: string)
	locks[reason] = true
	refreshLock()
end

function Input.unlock(reason: string)
	locks[reason] = nil
	refreshLock()
end

function Input.isLockedBy(reason: string): boolean
	return locks[reason] == true
end

-- Radians the camera should turn: x to the right, y upward.
function Input.takeLook(dt: number): Vector2
	local result = look
	look = Vector2.zero
	if rightStick.Magnitude > 0.12 and not Input.Locked then
		local strength = (rightStick.Magnitude - 0.12) / 0.88
		result += rightStick.Unit * strength * strength * dt * Vector2.new(3.6, 2.3)
	end
	return result
end

function Input.turn(delta: Vector2)
	look += delta
end

-- The direction the player is pushing, relative to the camera (-Y is forward).
function Input.move(): Vector2
	if Input.Locked then
		return Vector2.zero
	end
	if Input.Device == "Touch" then
		return Input.Stick
	end
	if controls then
		local vector = controls:GetMoveVector()
		return Vector2.new(vector.X, vector.Z)
	end
	return Vector2.zero
end

--------------------------------------------------------------------------------
-- DEVICES
--------------------------------------------------------------------------------
local function classify(kind: Enum.UserInputType): string?
	if kind == M.Touch then
		return "Touch"
	elseif string.sub(kind.Name, 1, 7) == "Gamepad" then
		return "Gamepad"
	elseif kind == M.Keyboard or string.sub(kind.Name, 1, 5) == "Mouse" then
		return "Keyboard"
	end
	return nil
end

local function setDevice(device: string?)
	if device and device ~= Input.Device then
		Input.Device = device
		Input.DeviceChanged:Fire(device)
	end
end

local function began(input: InputObject, processed: boolean)
	setDevice(classify(input.UserInputType))
	local key: any = if input.KeyCode.Value ~= 0 then input.KeyCode else input.UserInputType
	if key == K.ButtonL1 then
		chord = true
		return
	end
	if key == K.LeftAlt then
		freeCursor = true
		return
	end
	local action = if chord then CHORDS[key] or BINDINGS[key] else BINDINGS[key]
	if not action or UserInputService:GetFocusedTextBox() then
		return
	end
	-- Jumping is bound by the engine as well, which marks it as processed
	if processed and action ~= "Jump" and not COMMANDS[action] then
		return
	end
	if key == K.ButtonX and action == "Light" and Client.Interaction and Client.Interaction.claimsButton() then
		return
	end
	sources[key] = action
	Input.press(action)
end

local function ended(input: InputObject)
	local key: any = if input.KeyCode.Value ~= 0 then input.KeyCode else input.UserInputType
	if key == K.ButtonL1 then
		chord = false
	elseif key == K.LeftAlt then
		freeCursor = false
	end
	local action = sources[key]
	if action then
		sources[key] = nil
		Input.release(action)
	end
end

local MOUSE_SPEED = 0.0052

local function changed(input: InputObject, processed: boolean)
	local kind = input.UserInputType
	if kind == M.MouseMovement then
		if not Input.Locked and not freeCursor then
			look += Vector2.new(input.Delta.X, -input.Delta.Y) * MOUSE_SPEED
		end
	elseif kind == M.MouseWheel then
		if not Input.Locked and not processed then
			Client.Camera.zoom(-input.Position.Z * 1.6)
		end
	elseif input.KeyCode == K.Thumbstick2 then
		rightStick = Vector2.new(input.Position.X, input.Position.Y)
		if rightStick.Magnitude > 0.2 then
			setDevice("Gamepad")
		end
	end
end

-- Fingers that are not on a button or the thumbstick turn the camera; two of them zoom.
local fingers: { [InputObject]: Vector3 } = {}
local TOUCH_SPEED = 0.0068

local function touchStarted(input: InputObject, processed: boolean)
	setDevice("Touch")
	if not processed then
		fingers[input] = input.Position
	end
end

local function touchMoved(input: InputObject)
	local previous = fingers[input]
	if not previous then
		return
	end
	local delta = input.Position - previous
	local count, other = 0, nil
	for finger in fingers do
		count += 1
		if finger ~= input then
			other = finger
		end
	end
	if count >= 2 and other then
		local before = (previous - other.Position).Magnitude
		local after = (input.Position - other.Position).Magnitude
		Client.Camera.zoom((before - after) * 0.04)
	elseif not Input.Locked then
		look += Vector2.new(delta.X, -delta.Y) * TOUCH_SPEED
	end
	fingers[input] = input.Position
end

local function touchEnded(input: InputObject)
	fingers[input] = nil
end

local function findControls()
	local scripts = player:WaitForChild("PlayerScripts")
	local module = scripts:WaitForChild("PlayerModule", 20)
	if module then
		local ok, result = pcall(function()
			return (require(module) :: any):GetControls()
		end)
		if ok then
			controls = result
			if Input.Locked then
				controls:Disable()
			end
		end
	end
end

function Input.Init()
	task.spawn(findControls)
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		Input.Device = "Touch"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		Input.Device = "Gamepad"
	end
	UserInputService.InputBegan:Connect(began)
	UserInputService.InputEnded:Connect(ended)
	UserInputService.InputChanged:Connect(changed)
	UserInputService.TouchStarted:Connect(touchStarted)
	UserInputService.TouchMoved:Connect(touchMoved)
	UserInputService.TouchEnded:Connect(touchEnded)
	UserInputService.LastInputTypeChanged:Connect(function(kind)
		if kind ~= M.MouseMovement then
			setDevice(classify(kind))
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		-- Keys released while the window is in the background never report it
		chord, freeCursor = false, false
		table.clear(sources)
		for action in table.clone(held) do
			Input.release(action)
		end
	end)
end

function Input.Update()
	local free = Input.Locked or freeCursor
	local behavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	if Input.Device == "Keyboard" then
		if UserInputService.MouseBehavior ~= behavior then
			UserInputService.MouseBehavior = behavior
		end
		if UserInputService.MouseIconEnabled ~= free then
			UserInputService.MouseIconEnabled = free
		end
	end
end

return Input
