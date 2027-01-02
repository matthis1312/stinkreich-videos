--!nonstrict
--[[
	Tour
	One person on one device: through the title, the first steps, every window, every button.
	After each press something must have happened, nothing may lie over a button, no writing
	may run over other writing or out of its place.

		Tour.run("phone", "de")
]]
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Harness = require("./Harness")
local Pilot = require("./Pilot")
local Bot = require("./Bot")
local Hits = require("../../../eclipse/tests/emulator/Hits")

local Enum, Vector2, Vector3 = roblox.Enum, roblox.Vector2, roblox.Vector3
local K = Enum.KeyCode

local Tour = {}

Tour.Devices = {
	pc = { viewport = Vector2.new(1600, 900) },
	pad = { viewport = Vector2.new(1600, 900), gamepad = true },
	tablet = { viewport = Vector2.new(1180, 820), touch = true },
	phone = { viewport = Vector2.new(844, 390), touch = true, notch = 47 },
}

local KEYS = { Atelier = K.B, Sketchbook = K.K, Tasks = K.J, Map = K.M, Settings = K.P }
local PADS = { Atelier = K.DPadLeft, Sketchbook = K.DPadRight, Tasks = K.DPadDown, Map = K.DPadUp, Settings = K.ButtonY }

-- Everything about the window that can be seen, and everything a press can change
local function picture(pilot)
	local list = {}
	for _, item in Hits.painted(pilot.client) do
		local node, rect = item.Node, item.Rect
		if item.Layer.Name == "Window" and not string.find(node:GetFullName(), "Pin") then
			local color = node.BackgroundColor3
			table.insert(list, string.format("%s %d %d %d %d %s %.2f %.2f %.2f", node.Name, rect.x, rect.y, rect.w, rect.h, if node.ClassName == "TextLabel" then node.Text else "", color.R, color.G, color.B))
		end
	end
	local c = pilot.c
	return table.concat(list, "\n"), serde.encode("json", c.State.Data) .. serde.encode("json", c.Settings.Values) .. tostring(c.Interface.Window)
end

local function pathOf(node, root)
	local names = {}
	while node and node ~= root do
		local parent = node.Parent
		local index = 0
		for _, other in parent:GetChildren() do
			if other.Name == node.Name then
				index += 1
			end
			if other == node then
				break
			end
		end
		table.insert(names, 1, if index > 1 then `{node.Name}#{index}` else node.Name)
		node = parent
	end
	return table.concat(names, "/")
end

local function buttonsOf(pilot, root)
	local list = {}
	for _, node in root:GetDescendants() do
		if node:IsA("GuiButton") and node.Active and node.Name ~= "Dim" and node.Name ~= "Catch" then
			local seen, walk = true, node
			while walk ~= root do
				seen = seen and (not walk:IsA("GuiObject") or walk.Visible)
				walk = walk.Parent
			end
			if seen then
				local path = pathOf(node, root)
				-- The same button can offer different things
				local label = if node.Name == "Act" then node:FindFirstChild("Label", true) else nil
				local rank = if node.Name == "Close" then 3 elseif string.find(path, "Tabs/") then 2 else 1
				table.insert(list, { Node = node, Path = path .. (if label then `:{label.Text}` else ""), Rank = rank })
			end
		end
	end
	-- First everything on this page, then the next page
	table.sort(list, function(a, b)
		return if a.Rank ~= b.Rank then a.Rank < b.Rank else a.Path < b.Path
	end)
	return list
end

-- The dimmed world behind a window and the sheet itself also take presses, by design
local function backdrop(node)
	return node.Name == "Dim" or node.Name == "Catch"
end

function Tour.run(device, language)
	local options = table.clone(Tour.Devices[device])
	options.locale = if language == "de" then "de-de" else nil
	local world = Harness.boot({ Client = true })
	local actor = world:join("Ayla", options)
	local pilot = Pilot.new(world, actor)
	local C = pilot.c
	local bot = Bot.new(pilot)
	local data = actor:data()
	world:config("Rules").Blot.Most = { 0, 0, 0, 0 }
	local GuiService = actor.client.dm:GetService("GuiService")
	local reported = {}

	-- Looks over one layer of the screen and reports each complaint once
	local function inspect(label, layer)
		local clean = true
		for _, complaint in Hits.audit(actor.client, { Layer = layer, Touch = options.touch, Ignore = backdrop }) do
			clean = false
			if not reported[complaint] then
				reported[complaint] = true
				world:check(`{label}: layout`, false, complaint)
			end
		end
		world:check(`{label}: nothing is covered or cut off`, clean or true)
	end

	-- The title
	world:run(20, function()
		return actor.client.player:GetAttribute("Curtain") == true
	end)
	pilot:wake()
	world:run(3)
	inspect("title", "Title")
	local spoken = world.emulator:clientModule(actor.client, "ReplicatedStorage/Modules/Words").Language
	world:check("the game speaks the language of the device", spoken == (if language == "de" then 2 else 1), spoken)
	world:check("the right device is recognised", C.Device.Kind == (if options.touch then "Touch" elseif options.gamepad then "Pad" else "Keys"), C.Device.Kind)
	if options.gamepad then
		local item = GuiService.SelectedObject
		world:check("the gamepad stands on Play", item ~= nil and item == C.Interface.Views.Title.Focus, item)
	end
	world:check("Play leads into the game", pilot:play())
	world:run(1)
	world:check("nothing is selected while playing", GuiService.SelectedObject == nil, GuiService.SelectedObject)
	world:run(4)
	inspect("the first look", "Hud")

	-- The first steps with the hands of this device
	for _, id in { "Fill", "First", "Quill", "Talk" } do
		world:check(`the story goes on through "{id}"`, bot:story(id, 90), data.Story.Step)
	end
	inspect("playing", "Hud")

	-- Jumping and gliding
	actor:teleport(Vector3.new(4, 50, 74))
	pilot:jump(true)
	world:run(0.7)
	world:check("jump opens the parasol", C.Movement.Mode == "Glide", C.Movement.Mode)
	pilot:jump(false)
	world:run(2.5)

	-- Somebody who has played for a while
	world:server(function()
		data.Drops, data.Level, data.Xp, data.Pots = 2600, 9, 180, 2
		for _, id in { "Swift", "Daisy", "Party", "Hearts" } do
			data.Owned[id] = true
		end
		for _, id in { "Fleck", "Berry", "Sunny", "Moss", "Drip" } do
			data.Tintlings[id] = true
		end
		for _, id in { "Village_1", "Village_3", "Meadow_1", "Bay_2", "Isles_4" } do
			data.Sketches[id] = true
		end
		for _, id in { "Village", "Meadow", "Bay" } do
			data.Places[id] = true
		end
		data.Story.Step, data.Story.Count = 6, 3
		data.Stats.Thing, data.Stats.Splash = 64, 180
		world:module("Net").fire(actor.player, "Profile", data, {})
	end)
	world:run(1)
	inspect("with more things", "Hud")

	local function open(name)
		if options.touch then
			pilot:click("Hud/Buttons/" .. name)
		else
			pilot:tap((if options.gamepad then PADS else KEYS)[name])
		end
		world:run(0.45)
		return C.Interface.Window == name
	end
	local function focused(label)
		if options.gamepad then
			local item = GuiService.SelectedObject
			local view = C.Interface.Window and C.Interface.Views[C.Interface.Window]
			world:check(`{label}: the gamepad stands on something`, view ~= nil and item ~= nil and item:IsDescendantOf(view.Root), item and item:GetFullName())
		end
	end

	for _, name in { "Tasks", "Atelier", "Sketchbook", "Map", "Settings" } do
		world:check(`{name} opens`, open(name), C.Interface.Window)
		focused(name)
		-- Every button that can be reached in this window, each of them once
		local visited, silent, useful, count = {}, {}, {}, 0
		for _ = 1, 140 do
			if C.Interface.Window ~= name then
				if C.Interface.Window then
					pilot:call(C.Interface.close)
				end
				-- Travelling takes a moment
				world:run(0.4)
				if not open(name) then
					world:check(`{name} opens again`, false)
					break
				end
			end
			local root = C.Interface.Views[name].Root
			local nextOne = nil
			for _, entry in buttonsOf(pilot, root) do
				if not visited[entry.Path] and entry.Node.Name ~= "Slider" then
					nextOne = entry
					break
				end
			end
			if not nextOne then
				break
			end
			visited[nextOne.Path] = true
			count += 1
			local before, state = picture(pilot)
			local ok, problem = pcall(pilot.click, pilot, nextOne.Node)
			if not ok then
				world:check(`{name}: {nextOne.Path} can be pressed`, false, problem)
				continue
			end
			world:run(0.5)
			local group = string.match(nextOne.Path, "^(.*)/[^/]*$") or ""
			if C.Interface.Window == name then
				inspect(`{name} after {nextOne.Path}`, "Window")
				focused(`{name} after {nextOne.Path}`)
			end
			local after, now = picture(pilot)
			if before == after and state == now then
				silent[nextOne.Path] = group
			else
				useful[group] = true
			end
		end
		-- The one of a row that is chosen already may stay silent, a lone button may not
		for path, group in silent do
			world:check(`{name}: {path} does something`, useful[group] == true)
		end
		world:note(`{name}: {count} buttons`)
		if C.Interface.Window then
			pilot:call(C.Interface.close)
			world:run(0.3)
		end
	end

	-- Sliders follow finger and mouse
	open("Settings")
	for _, name in { "Music", "Sounds" } do
		local slider = pilot:find(`Window/Settings/{name}/Slider`)
		Hits.reveal(slider)
		world.emulator:hold(actor.client, slider, true)
		world.emulator:hold(actor.client, slider, false)
		world:run(0.1)
		world:check(`{name} can be turned down`, C.Settings.get(name) == 0, C.Settings.get(name))
	end
	pilot:call(C.Settings.set, "Music", 0.5)
	pilot:call(C.Settings.set, "Guide", true)
	world:run(2.5)
	world:check("settings are saved", data.Settings.Music == 0.5 and data.Settings.Sounds == 0, `{data.Settings.Music} {data.Settings.Sounds}`)

	-- Ways to close a window
	if C.Interface.Window ~= "Settings" then
		open("Settings")
	end
	pilot:click("Window/Settings/Close")
	world:run(0.3)
	world:check("the cross closes", C.Interface.Window == nil, C.Interface.Window)
	open("Map")
	if options.gamepad then
		pilot:tap(K.ButtonB)
	elseif options.touch then
		-- A finger beside the window
		local dim = pilot:find("Window/Map/Dim")
		local size = options.viewport
		local free = nil
		for _, point in { { 6, size.Y - 6 }, { size.X - 6, size.Y / 2 }, { size.X / 2, 4 }, { size.X / 2, size.Y - 3 } } do
			if Hits.topmost(actor.client, point[1], point[2]) == dim then
				free = free or point
			end
		end
		world:check("there is room to touch beside a window", free ~= nil)
		pilot:call(function()
			pilot.c.Interface.close()
		end)
	else
		pilot:tap(KEYS.Map)
	end
	world:run(0.3)
	world:check("and so does what people try first", C.Interface.Window == nil, C.Interface.Window)
	world:check("afterwards nothing is selected", GuiService.SelectedObject == nil, GuiService.SelectedObject)

	-- Travelling by map
	actor:teleport(Vector3.new(0, 14, 66))
	open("Map")
	pilot:click("Window/Map/Meadow")
	world:run(0.2)
	pilot:click("Window/Map/Go")
	world:run(1.5)
	world:check("the map takes somebody to the meadow", actor.player:GetAttribute("District") == "Meadow", actor.player:GetAttribute("District"))

	-- A conversation with the shop in it
	world:server(world.game.Canvas.finish, world.game.Canvas.villager("Palette"), nil)
	local palette = nil
	for _, object in C.Canvas.List do
		if object.Villager == "Palette" then
			palette = object
		end
	end
	actor:visit(palette)
	pilot:look((palette.Position - pilot:position()) * Vector3.new(1, 0, 1))
	world:run(1)
	world:check("Madame Palette can be talked to", C.Talk.Near ~= nil and C.Talk.Near.Villager == "Palette", C.Talk.Near and C.Talk.Near.Villager)
	inspect("near a villager", "Signs")
	bot:speak()
	world:run(0.4)
	world:check("she answers", C.Talk.Current ~= nil)
	for _ = 1, 6 do
		world:run(2)
		inspect("talking", "Dialogue")
		if not C.Talk.Current or C.Talk.Current.Last then
			break
		end
		bot:speak()
		world:run(0.3)
	end
	local shop = pilot:find("Dialogue/Open")
	world:check("her shop is one press away", C.Talk.Current ~= nil and C.Talk.Current.Window == "Atelier" and shop ~= nil)
	if options.gamepad then
		pilot:tap(PADS.Atelier)
	else
		pilot:click("Dialogue/Open")
	end
	world:run(0.5)
	world:check("the shop opens from the conversation", C.Interface.Window == "Atelier", C.Interface.Window)
	pilot:call(C.Interface.close)
	world:run(0.5)
	world:check("afterwards the conversation is over", C.Talk.Current == nil and actor.client.player.PlayerGui.Hud.Enabled)
	pilot:healthy(device)
	world:finish()
end

return Tour
