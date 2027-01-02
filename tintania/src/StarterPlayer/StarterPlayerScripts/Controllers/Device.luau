--!nonstrict
--[[
	Device
	Turns mouse, keyboard, fingers and gamepad into a few wishes:

		Device.Pressed    (action)   Paint, Talk, Back, Red, Yellow, Blue, Next, Previous,
		                             Atelier, Sketchbook, Tasks, Map, Settings
		Device.Tapped     (point)    a finger touched the world: paint what is there
		Device.Painting   true while the paint button is held
		Device.Kind       "Keys", "Touch" or "Pad"; Device.Changed fires with it
		Device.Point      where the mouse is, nil when something in front is meant
]]
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Signal = require(game:GetService("ReplicatedStorage").Modules.Signal)

local Device = {}

Device.Kind = "Keys"
Device.Changed = Signal.new()
Device.Pressed = Signal.new()
Device.Released = Signal.new()
Device.Tapped = Signal.new()
Device.Painting = false
Device.Busy = false -- a window is open: only Back and the keys of the windows count
Device.Point = nil :: Vector2?

local K, B = Enum.KeyCode, Enum.UserInputType

local KEYS: { [any]: string } = {
	[K.One] = "Red",
	[K.Two] = "Yellow",
	[K.Three] = "Blue",
	[K.Q] = "Next",
	[K.F] = "Paint",
	[K.E] = "Talk",
	[K.B] = "Atelier",
	[K.K] = "Sketchbook",
	[K.J] = "Tasks",
	[K.M] = "Map",
	[K.P] = "Settings",
	[K.ButtonR2] = "Paint",
	[K.ButtonR1] = "Next",
	[K.ButtonL1] = "Previous",
	[K.ButtonX] = "Talk",
	[K.ButtonB] = "Back",
	[K.ButtonY] = "Settings",
	[K.DPadUp] = "Map",
	[K.DPadLeft] = "Atelier",
	[K.DPadRight] = "Sketchbook",
	[K.DPadDown] = "Tasks",
}

-- What is written on the buttons of the interface. "@Left" is not a word but an icon.
local NAMES: { [string]: { [string]: string } } = {
	Keys = { Red = "1", Yellow = "2", Blue = "3", Next = "Q", Talk = "E", Atelier = "B", Sketchbook = "K", Tasks = "J", Map = "M", Settings = "P", Jump = "Space" },
	Pad = { Next = "RB", Previous = "LB", Paint = "RT", Talk = "X", Back = "B", Jump = "A", Atelier = "@Left", Sketchbook = "@Right", Tasks = "@Down", Map = "@Up", Settings = "Y" },
	Touch = {},
}

-- These also work while a window is open
local ALWAYS = { Back = true, Atelier = true, Sketchbook = true, Tasks = true, Map = true, Settings = true }

function Device.name(action: string): string
	return NAMES[Device.Kind][action] or ""
end

local function use(kind: string)
	if Device.Kind ~= kind then
		Device.Kind = kind
		if kind ~= "Keys" then
			Device.Point = nil
		end
		Device.Changed:Fire(kind)
	end
end

local function kindOf(input: InputObject): string?
	local kind = input.UserInputType
	if kind == B.Touch then
		return "Touch"
	elseif kind == B.Keyboard or kind == B.MouseButton1 or kind == B.MouseButton2 or kind == B.MouseMovement or kind == B.MouseWheel then
		return "Keys"
	elseif string.sub(kind.Name, 1, 7) == "Gamepad" then
		-- A stick that rests is never quite still
		return if input.Position.Magnitude > 0.25 or input.KeyCode.Name:sub(1, 6) == "Button" then "Pad" else nil
	end
	return nil
end

-- Begins an action, also for the buttons on a touch screen
function Device.press(action: string)
	if Device.Busy and not ALWAYS[action] then
		return
	end
	if action == "Paint" then
		Device.Painting = true
	end
	Device.Pressed:Fire(action)
end

function Device.release(action: string)
	if action == "Paint" then
		Device.Painting = false
	end
	Device.Released:Fire(action)
end

function Device.setBusy(busy: boolean)
	Device.Busy = busy
	if busy then
		Device.Painting = false
	end
end

-- A short touch that did not move is a tap on the world
local touches: { [InputObject]: any } = {}

local function began(input: InputObject, taken: boolean)
	local kind = kindOf(input)
	if kind then
		use(kind)
	end
	if input.UserInputType == B.Touch then
		if not taken then
			touches[input] = { At = input.Position, Time = os.clock() }
		end
		return
	end
	if input.UserInputType == B.MouseButton1 then
		if not taken then
			Device.press("Paint")
		end
		return
	end
	local action = KEYS[input.KeyCode]
	if not action or UserInputService:GetFocusedTextBox() then
		return
	end
	-- The gamepad uses the same buttons to walk through a window
	if taken and not (ALWAYS[action] and kind == "Pad") then
		return
	end
	if kind == "Pad" and GuiService.SelectedObject and action ~= "Back" then
		return
	end
	Device.press(action)
end

local function ended(input: InputObject)
	if input.UserInputType == B.Touch then
		local touch = touches[input]
		touches[input] = nil
		if touch and os.clock() - touch.Time < 0.28 and (input.Position - touch.At).Magnitude < 14 and not Device.Busy then
			Device.Tapped:Fire(Vector2.new(input.Position.X, input.Position.Y))
		end
	elseif input.UserInputType == B.MouseButton1 or KEYS[input.KeyCode] == "Paint" then
		Device.release("Paint")
	end
end

function Device.Init()
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		Device.Kind = "Touch"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		Device.Kind = "Pad"
	end
	UserInputService.InputBegan:Connect(began)
	UserInputService.InputEnded:Connect(ended)
	UserInputService.InputChanged:Connect(function(input)
		local kind = kindOf(input)
		if kind then
			use(kind)
		end
		if input.UserInputType == B.MouseMovement then
			Device.Point = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		Device.Painting = false
	end)
end

return Device
