--!nonstrict
--[[
	Settings
	Every option from SettingsConfig, grouped. Changes apply at once and are saved with the
	character. Also used by the title screen, which passes a way back.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsConfig = require(ReplicatedStorage.Configurations.SettingsConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

local GROUPS = {
	{ Id = "Graphics", Text = "Graphics", Icon = "Screen" },
	{ Id = "Audio", Text = "Sound", Icon = "Sound" },
	{ Id = "Controls", Text = "Controls", Icon = "Controls" },
	{ Id = "Comfort", Text = "Comfort", Icon = "Eye" },
}

-- What the keys do, shown under Controls
local KEYS = {
	{ "Move", "Move" },
	{ "Light", "Light attack" },
	{ "Heavy", "Heavy attack" },
	{ "Dodge", "Dodge" },
	{ "Sprint", "Dash, hold to sprint" },
	{ "Jump", "Jump, again to glide" },
	{ "Block", "Block, parry" },
	{ "LockOn", "Lock on" },
	{ "Flask", "Flask" },
	{ "Transform", "Awaken" },
	{ "Ability1", "Abilities" },
	{ "Character", "Character" },
	{ "Map", "Map" },
	{ "Journal", "Journal" },
}

local opened = "Graphics"

return function(root: Frame, trove: any, Client: any, options: any)
	options = options or {}
	local compact = UI.Compact
	local Settings = Client.Settings
	local wide, tall = math.min(UI.Canvas.X - 40, 980), if compact then UI.Canvas.Y - (if options.Back then 90 else 84) else 720
	local panel = UI.panel(root, { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if options.Back then (if compact then 10 else 120) elseif compact then 66 else 130), Size = offset(wide, tall) })
	local tabs
	local body = UI.scroll(panel, { Name = "Body", Position = offset(if compact then 16 else 40, if compact then 62 else 84), Size = UDim2.new(1, if compact then -24 else -64, 1, if compact then -74 else -110) }, if compact then 2 else 6)
	local links = trove:Extend()

	local function control(setting: any, row: Frame): any
		local value = Settings.get(setting.Id)
		local function change(nextValue: any)
			Settings.set(setting.Id, nextValue)
		end
		if setting.Kind == "Toggle" then
			return UI.toggle(row, value == true, change)
		elseif setting.Kind == "Slider" then
			return UI.slider(row, setting.Min, setting.Max, setting.Step, value, change)
		end
		return UI.choice(row, setting.Options, value, change)
	end

	local function show(group: string)
		opened = group
		tabs:Select(group)
		links:Clean()
		UI.clear(body)
		body.CanvasPosition = Vector2.zero
		local order = 0
		local function row(height: number): Frame
			order += 1
			return UI.frame(body, { Name = "Row", LayoutOrder = order, Size = UDim2.new(1, 0, 0, height) })
		end
		for _, setting in SettingsConfig.List do
			if setting.Group == group then
				local item = row(if compact then 60 else 68)
				item.Name = setting.Id
				UI.text(item, setting.Name, "Large", { Position = offset(4, if compact then 6 else 8), TextSize = if compact then 21 else 24 })
				if setting.Hint then
					UI.text(item, setting.Hint, "Tiny", { Position = offset(4, if compact then 32 else 37) })
				end
				local made = control(setting, item)
				made.Root.AnchorPoint = Vector2.new(1, 0.5)
				made.Root.Position = UDim2.new(1, -6, 0.5, 0)
				UI.divider(item, { AnchorPoint = Vector2.new(0, 1), Position = scale(0, 1) })
				links:Add(Settings.Changed:Connect(function(id: string, value: any)
					if id == setting.Id and made.Value ~= value then
						made:Set(value)
					end
				end))
			end
		end
		if group == "Graphics" then
			local item = row(40)
			local label = UI.text(item, "", "Small", { Position = offset(4, 12) })
			local function level()
				label.Text = `Running with the {Settings.Level} preset`
			end
			links:Add(Settings.QualityChanged:Connect(level))
			level()
		elseif group == "Controls" and not UI.Touch then
			local title = row(44)
			UI.text(title, "Keys", "Name", { Position = offset(4, 12), TextColor3 = C.Soft })
			local columns = if compact then 2 else 3
			for start = 1, #KEYS, columns do
				local line = row(38)
				for index = 0, columns - 1 do
					local entry = KEYS[start + index]
					if entry then
						local cell = UI.frame(line, { Position = scale(index / columns, 0), Size = scale(1 / columns, 1) })
						UI.list(cell, "H", 10)
						UI.key(cell, entry[1], 26)
						UI.text(cell, entry[2], "Small", { LayoutOrder = 1 })
					end
				end
			end
		end
	end

	tabs = UI.tabs(panel, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 6 else 20) }, GROUPS, show)
	show(opened)
	if options.Back then
		UI.button(root, { Text = "Back", Width = 200, Height = if compact then 50 else 54 }, options.Back, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if compact then -14 else -60) })
	end
	return { Show = show }
end
