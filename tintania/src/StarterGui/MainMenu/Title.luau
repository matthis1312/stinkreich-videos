--!nonstrict
--[[
	The title: the name of the game in six colours over the real village. It is a pencil
	drawing at first; then the village dreams of its colours: a wave of paint runs over it and
	everything wakes up. When Play is pressed the camera flies down to the player and the
	colours run back into the inkwell. Bringing them back is what the game is about.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Version = require(ReplicatedStorage.Configurations.Version)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local NAME = { "T", "I", "N", "T", "A", "N", "I", "A" }
local GREY = Color3.fromRGB(226, 222, 214)
local MIDDLE = Vector3.new(0, 24, 0)
local DOWN = 1.7 -- seconds the camera takes to fly to the player
local DREAM = 2.5 -- seconds until the colours come
local WELL, WIDE = Vector3.new(0, 10, 0), 175 -- where they come from and how far they get

return function(root: Frame, trove: any, Client: any): any
	local compact = UI.Compact
	local size = math.min(if compact then 118 else 196, UI.Canvas.X / 8.4)
	local holder = UI.frame(root, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if compact then 0.3 else 0.33), Size = UDim2.fromOffset(0, size * 1.1), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(holder, "H", math.floor(size * -0.02), "Center")
	local letters = {}
	for index, letter in NAME do
		local hue = Hues.List[Hues.Order[(index - 1) % #Hues.Order + 1]]
		local box = UI.frame(holder, { LayoutOrder = index, Size = UDim2.fromOffset(size * (if letter == "I" then 0.34 else 0.66), size) })
		local label = UI.label(box, letter, size, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = GREY })
		label.Visible = false
		letters[index] = { Label = label, Color = hue.Main, Rest = (index % 2 * 2 - 1) * 3 }
	end
	local tagline = UI.label(root, Words.get("Tagline"), if compact then 26 else 36, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, if compact then 0.3 else 0.33, size * 0.72) })
	tagline.Visible = false

	local function dream(on: boolean)
		if (Client.Canvas.Dreaming ~= nil) ~= on then
			local speed = if on then 62 else WIDE / (DOWN - 0.1)
			Client.Canvas.dream("Village", on, WELL, WIDE, speed)
			Client.Land.dream("Village", on, WELL, WIDE, speed)
		end
	end

	local leaving: number? = nil
	local started = 0
	local play = UI.button(root, { Text = Words.get("Play"), Icon = "Brush", Style = "Go", Width = if compact then 250 else 310, Height = if compact then 72 else 90, TextSize = if compact then 38 else 48, Lip = 10 }, function()
		if not leaving and Client.Movement.Root then
			leaving = 0
			started = os.clock()
			if Client.Canvas.Dreaming then
				Client.Sounds.play("Drain")
			end
			dream(false)
		end
	end, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if compact then 0.72 else 0.7) })
	play.Root.Visible = false
	local gear = UI.button(root, { Icon = "Gear", Width = 60, Height = 60, Name = "Settings" }, function()
		Client.Interface.open("Settings")
	end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24) })
	UI.label(root, Version.Name, 18, { Name = "Version", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -20) })
	if Client.State.Volatile then
		local note = UI.sheet(root, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(if compact then 560 else 700, 46) })
		UI.text(note, Words.get("NotSaved"), "Strong", { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 18 })
	end

	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	trove:Add(function()
		-- When only the size of the screen or the language has changed, the dream goes on
		if Client.Interface.Title then
			return
		end
		dream(false)
		camera.CameraType = Enum.CameraType.Custom
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end)
	local own = Players.LocalPlayer
	-- Built anew in the middle of the dream: there is no second opening
	local clock, turn = if Client.Canvas.Dreaming then DREAM else 0, 0.5
	local from = camera.CFrame

	return {
		Focus = play.Root,
		Update = function(dt: number)
			-- Nothing may be missed behind the loading screen
			clock += if own:GetAttribute("Curtain") then dt else 0
			for index, entry in letters do
				local t = clock - 0.3 - index * 0.09
				local label = entry.Label
				if t > 0 then
					if not label.Visible then
						label.Visible = true
						UI.popIn(label, 0.2)
					end
					-- Pencil first, then the paint comes
					label.TextColor3 = GREY:Lerp(entry.Color, math.clamp((clock - 1.4 - index * 0.11) * 3, 0, 1))
					label.Rotation = entry.Rest + math.sin(clock * 1.4 + index) * 1.6
					label.Position = UDim2.new(0.5, 0, 0.5, math.sin(clock * 1.7 + index * 0.8) * 4)
				end
			end
			if clock > 1.5 and not tagline.Visible then
				tagline.Visible = true
				UI.popIn(tagline, 0.7)
			end
			if clock > 1.9 and not play.Root.Visible then
				play.Root.Visible = true
				UI.popIn(play.Root, 0.5)
				Client.Interface.select(play.Root)
			end
			if clock > DREAM and not Client.Canvas.Dreaming and not leaving then
				dream(true)
				Client.Sounds.play("Dream")
			end
			-- The settings can be opened here as well; they want the screen for themselves
			root.Visible = Client.Interface.Window == nil
			turn += dt * 0.055
			local round = CFrame.lookAt(MIDDLE + Vector3.new(math.sin(turn) * 118, 34, math.cos(turn) * 118), MIDDLE)
			if not leaving then
				from = round
				camera.CFrame = round
				return
			end
			leaving += dt
			local share = math.min(1, leaving / DOWN)
			local eased = share * share * (3 - 2 * share)
			for _, item in { holder, tagline, play.Root, gear.Root } do
				item.Position = item.Position + UDim2.fromScale(0, (if item == play.Root or item == gear.Root then 1 else -1) * dt * share * 2.4)
			end
			local body = Client.Movement.Root
			if body then
				local look = body.CFrame.LookVector
				local goal = CFrame.lookAt(body.Position - look * 13 + Vector3.new(0, 6.5, 0), body.Position + Vector3.new(0, 1.5, 0))
				camera.CFrame = from:Lerp(goal, eased)
			end
			if share >= 1 or os.clock() - started > 6 then
				Client.Interface.play()
			end
		end,
	}
end
