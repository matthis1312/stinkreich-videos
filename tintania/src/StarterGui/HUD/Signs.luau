--!nonstrict
--[[
	Little round stickers above everything that still wants colour: one for every splash it
	needs. Also the speech sign above villagers one can talk to.

	They are drawn on the screen and not in the world, so they stay sharp and readable.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Extents = require(ReplicatedStorage.Modules.Extents)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local MOST = { 9, 15, 20 } -- at a time, by quality
local FEW = 7 -- on a small screen
local REACH = 46
local SIZE = 38
local SINGLE = 4 -- with more splashes than this a number says how many

return function(root: Frame, trove: any, Client: any): any
	local entries: { [any]: any } = {}
	local order: { any } = {}
	local nextLook = 0

	local function fill(entry: any, object: any)
		for _, child in entry.Frame:GetChildren() do
			if child.Name ~= "Layout" and child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local total = 0
		for _, base in Hues.Base do
			total += object.Left[base] or 0
		end
		local symbols = Client.Settings.get("Symbols")
		local place = 0
		for _, base in Hues.Base do
			local left = object.Left[base] or 0
			local several = total > SINGLE
			for _ = 1, if several then math.min(left, 1) else left do
				place += 1
				local chip = UI.chip(entry.Frame, base, SIZE, { LayoutOrder = place })
				chip.Icon.Frame.Visible = symbols
				if several and left > 1 then
					UI.label(chip.Root, tostring(left), 22, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.94, 0.92), ZIndex = 3 })
				end
			end
		end
		entry.Key = table.concat({ object.Left.Red or 0, object.Left.Yellow or 0, object.Left.Blue or 0 }, ",")
	end

	local function make(object: any): any
		local frame = UI.frame(root, { Name = "Sign", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(SIZE * 4, SIZE), Visible = false })
		UI.list(frame, "H", 5, "Center").Name = "Layout"
		local entry = { Frame = frame, Scale = UI.new("UIScale", frame, { Scale = 0.1 }), Size = 0, Jump = 0 }
		fill(entry, object)
		return entry
	end

	-- The nearest things that still want colour
	local function look()
		local position = Client.Movement.position()
		local list = {}
		for _, object in Client.Canvas.List do
			if object.Live and not object.Done then
				local gap = Extents.distance(object.Box, position)
				if gap < REACH then
					table.insert(list, { Object = object, Gap = gap })
				end
			end
		end
		table.sort(list, function(a, b)
			return a.Gap < b.Gap
		end)
		local keep = {}
		table.clear(order)
		local most = if UI.Compact then FEW else MOST[Client.Settings.Quality]
		for index = 1, math.min(#list, most) do
			local object = list[index].Object
			keep[object] = true
			local entry = entries[object]
			if not entry then
				entry = make(object)
				entries[object] = entry
			end
			entry.Gap = list[index].Gap
			table.insert(order, object)
		end
		for object, entry in entries do
			if not keep[object] then
				entry.Frame:Destroy()
				entries[object] = nil
			end
		end
	end

	-- Where the sign of a thing hangs: above it, but never out of sight above a tall one
	local function spot(object: any, position: Vector3): Vector3
		local half = object.Box.Half
		local middle = object.Box.Frame.Position
		local near = Extents.nearest(object.Box, position)
		local large = math.max(half.X, half.Z) > 6
		local top = middle.Y + half.Y
		return Vector3.new(if large then near.X else middle.X, math.min(top + 1.2, position.Y + 7), if large then near.Z else middle.Z)
	end

	-- The sign above somebody who has something to say
	local prompt = UI.new("TextButton", root, { Name = "Talk", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(0, UI.finger(44)), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Paper, Visible = false })
	UI.corner(prompt, 0.5)
	UI.edge(prompt)
	UI.pad(prompt, 14, 0)
	UI.list(prompt, "H", 8)
	UI.key(prompt, "Talk", 28)
	UI.icon(prompt, "Talk", 28, C.Ink, { LayoutOrder = 1 })
	UI.text(prompt, Words.get("Talk"), "Large", { LayoutOrder = 2, TextSize = 22 })
	UI.press(prompt, function(hot)
		prompt.BackgroundColor3 = if hot then C.Go else C.Paper
	end, function()
		Client.Talk.start(Client.Talk.Near)
	end)

	trove:Connect(Client.Settings.Changed, function(id: string)
		if id == "Symbols" then
			for object, entry in entries do
				fill(entry, object)
			end
		end
	end)

	local function onScreen(camera: Camera, at: Vector3): (Vector2?, number)
		local point, visible = camera:WorldToViewportPoint(at)
		if not visible then
			return nil, 0
		end
		return UI.toCanvas(root, point), point.Z
	end

	-- The speech sign is the only way to talk with fingers. It is also shown while the head
	-- itself is above the edge of the screen, and never behind the name of the place.
	local lowest = (if UI.Compact then 86 else 96) + UI.finger(44)
	local function overHead(camera: Camera, at: Vector3): Vector2?
		local point = camera:WorldToViewportPoint(at)
		if point.Z <= 0 then
			return nil
		end
		local place = UI.toCanvas(root, point)
		if place.X < 0 or place.X > UI.Canvas.X or place.Y > UI.Canvas.Y then
			return nil
		end
		return Vector2.new(place.X, math.max(place.Y, lowest))
	end

	-- Signs keep clear of what stands at the top of the screen
	local top = math.max(UI.Top, 20) + (if UI.Compact then 66 else 84)
	local function room(y: number): number
		return math.clamp((y - SIZE - top) / 34, 0, 1)
	end

	return {
		Update = function(dt: number)
			nextLook -= dt
			if nextLook <= 0 then
				nextLook = 0.18
				look()
			end
			local camera = Workspace.CurrentCamera
			local position = Client.Movement.position()
			local talking = Client.Talk.Current ~= nil
			local target = Client.Brush.Target
			-- Large letters want to be read alone
			local banner = Client.Interface.Views.Banner
			local quiet = banner ~= nil and banner.Busy()
			for rank, object in order do
				local entry = entries[object]
				local key = table.concat({ object.Left.Red or 0, object.Left.Yellow or 0, object.Left.Blue or 0 }, ",")
				if key ~= entry.Key then
					fill(entry, object)
					entry.Jump = 1
				end
				local at, depth = nil, 0
				if not object.Done and not talking then
					at, depth = onScreen(camera, spot(object, position))
				end
				local aimed = target ~= nil and target.Object == object
				local goal = 0
				if at and aimed then
					-- The one that is meant is always shown, if need be a little lower
					at = Vector2.new(at.X, math.max(at.Y, top + SIZE * 1.3))
				end
				if at and (not quiet or (aimed and math.abs(at.Y / UI.Canvas.Y - 0.3) > 0.16)) then
					goal = math.clamp(34 / math.max(depth, 1), 0.46, 1) * math.clamp((REACH - (entry.Gap or 0)) / 8, 0, 1)
					goal *= if aimed then 1.2 else room(at.Y)
				end
				entry.Size += (goal - entry.Size) * math.min(1, dt * 12)
				entry.Jump = math.max(0, entry.Jump - dt * 4)
				entry.Frame.Visible = at ~= nil and entry.Size > 0.08
				if at then
					entry.Scale.Scale = math.max(entry.Size * (1 + math.sin(entry.Jump * math.pi) * 0.35), 0.01)
					entry.Frame.Position = UDim2.fromOffset(at.X, at.Y)
					entry.Frame.ZIndex = 60 - rank + (if aimed then 60 else 0)
				end
			end
			local near = Client.Talk.Near
			local at = nil
			if near and not talking then
				at = overHead(camera, near.Box.Frame.Position + Vector3.new(0, near.Box.Half.Y + 1, 0))
			end
			if at then
				if not prompt.Visible then
					UI.popIn(prompt, 0.5)
				end
				prompt.Position = UDim2.fromOffset(at.X, at.Y)
			end
			prompt.Visible = at ~= nil
		end,
	}
end
