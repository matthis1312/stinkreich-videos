--!nonstrict
-- Every icon and component on one sheet: lune run tests/render/gallery.luau <place> <out.json>
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Emulator = require("../emulator/Emulator")
local Ui = require("./ui")

local UDim2, Color3, Vector2 = roblox.UDim2, roblox.Color3, roblox.Vector2
local place, out = process.args[1], process.args[2]
local emulator = Emulator.new(place, {})
local client = emulator:addClient({ name = "Gallery", headless = true, viewport = Vector2.new(1600, 1000) })
local UI = emulator:clientModule(client, "ReplicatedStorage/Modules/UI")

emulator:call(client.context, function()
	UI.Glyph = function(action)
		return ({ Block = "F", Flask = "R", Character = "Tab" })[action] or "E"
	end
	local gui = UI.new("ScreenGui", client.player:FindFirstChildOfClass("PlayerGui"), { Name = "Gallery", IgnoreGuiInset = true })
	local names = {}
	for name in UI.Icons.Paths do
		table.insert(names, name)
	end
	table.sort(names)
	local left = UI.panel(gui, { Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(960, 960) })
	for index, name in names do
		local column, row = (index - 1) % 10, (index - 1) // 10
		local cell = UI.frame(left, { Position = UDim2.fromOffset(12 + column * 94, 12 + row * 118), Size = UDim2.fromOffset(90, 110) })
		UI.icon(cell, name, 60, UI.Theme.Text, { Position = UDim2.fromOffset(15, 6) })
		UI.text(cell, name, "Tiny", { Position = UDim2.new(0.5, 0, 0, 78), AnchorPoint = Vector2.new(0.5, 0) })
	end
	local right = UI.panel(gui, { Position = UDim2.fromOffset(1000, 20), Size = UDim2.fromOffset(580, 960) })
	local column = UI.frame(right, { Size = UDim2.fromScale(1, 1) })
	UI.pad(column, 24)
	UI.list(column, "V", 14)
	for _, style in { "Tiny", "Small", "Body", "Strong", "Large", "Label", "Number", "Name", "Heading", "Title", "Story", "Quote" } do
		UI.text(column, style .. ": The sun did not set 1,234", style)
	end
	UI.divider(column, nil, true)
	local row = UI.frame(column, { Size = UDim2.new(1, 0, 0, 50) })
	UI.list(row, "H", 10)
	UI.button(row, { Text = "Primary", Style = "Primary" })
	UI.button(row, { Text = "Quiet", Icon = "Sword" })
	UI.button(row, { Text = "Danger", Style = "Danger", Action = "Block" })
	UI.button(row, { Text = "Ghost", Style = "Ghost" })
	local row2 = UI.frame(column, { Size = UDim2.new(1, 0, 0, 100) })
	UI.list(row2, "H", 20)
	for index, value in { 0.1, 0.35, 0.62, 0.9 } do
		local ring = UI.ring(row2, 90, 5, UI.Theme.Gold)
		ring:Set(value)
		UI.text(ring.Root, tostring(value), "Number", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		ring.Root.LayoutOrder = index
	end
	local bar = UI.bar(column, { Size = UDim2.fromOffset(420, 18) }, { Color = UI.Theme.Health, Bright = UI.Theme.HealthBright })
	bar:Set(0.8, true)
	bar:Set(0.55)
	UI.tabs(column, {}, { { Id = "A", Text = "Character", Icon = "Person" }, { Id = "B", Text = "Skills", Icon = "Skills" }, { Id = "C", Text = "Map", Icon = "Map" } }, function() end):Select("A")
	UI.toggle(column, true, function() end)
	UI.slider(column, 0, 1, 0.05, 0.6, function() end)
	UI.choice(column, { "Low", "High" }, "High", function() end)
end)
emulator:run(0.8)
emulator:reportErrors(5)
Ui.write(client, out)
