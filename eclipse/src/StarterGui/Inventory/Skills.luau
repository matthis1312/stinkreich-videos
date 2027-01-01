--!nonstrict
--[[
	Skills
	The four schools as constellations around a black sun. Each star is an ability, the
	outermost one the form that school can awaken. Choosing a star explains it, teaches it,
	and puts it on the hotbar.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local Slots = require(StarterGui:WaitForChild("HUD"):WaitForChild("Slots"))
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new

-- Where the stars of one school stand, seen from the sun; the other schools are mirrored
local STARS = { V2(178, -96), V2(338, -84), V2(286, -232), V2(456, -214), V2(566, -322) }
local LINES = { { 0, 1 }, { 1, 2 }, { 1, 3 }, { 2, 4 }, { 3, 4 }, { 4, 5 } }
local SIDES = { Shadow = V2(-1, 1), Flame = V2(1, 1), Lightning = V2(1, -1), Arcane = V2(-1, -1) }
local METERS = 0.28 -- per stud

local remembered: string? = nil

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local compact = UI.Compact
	local canvas = UI.Canvas
	local top = if compact then 58 else 84
	local edge = if compact then 20 else 56
	local sheetWide = if compact then 372 else 470
	local areaWide = canvas.X - sheetWide - edge * 2
	local areaHigh = canvas.Y - top
	local middle = V2(edge * 0.5 + areaWide / 2, top + areaHigh / 2)
	local stretch = V2(math.min(areaWide / 1290, 1.16), math.min((areaHigh - 20) / 830, 1.16))
	local api: any = {}

	local schools: { [string]: { string } } = {}
	for _, id in AbilityConfig.Order do
		local school = (AbilityConfig.get(id) :: any).School
		schools[school] = schools[school] or {}
		table.insert(schools[school], id)
	end
	local forms: { [string]: any } = {}
	for _, id in FormConfig.Order do
		forms[FormConfig.Forms[id].School] = FormConfig.Forms[id]
	end

	----------------------------------------------------------------------------
	-- THE SKY
	----------------------------------------------------------------------------
	local sky = UI.frame(root, { Name = "Sky", Size = scale(1, 1) })
	local lines = UI.frame(sky, { Name = "Lines", Size = scale(1, 1), ZIndex = 1 })
	local random = Random.new(11)
	local twinkling = {}
	for index = 1, if compact then 50 else 110 do
		local size = random:NextNumber(1, 3)
		local dot = UI.new("Frame", sky, { Name = "Dot", Position = offset(random:NextNumber(0, areaWide + edge), top + random:NextNumber(6, areaHigh - 6)), Size = offset(size, size), BackgroundColor3 = C.Soft, BackgroundTransparency = random:NextNumber(0.35, 0.85), ZIndex = 0 })
		UI.corner(dot, 0.5)
		if index % 5 == 0 then
			table.insert(twinkling, { Dot = dot, Base = dot.BackgroundTransparency, Phase = random:NextNumber(0, 6) })
		end
	end

	local stars: { [string]: any } = {} -- ability or form id -> star
	local links: { any } = {}
	local choose: (string) -> ()

	local function place(school: string, index: number): Vector2
		if index == 0 then
			return middle
		end
		local spot = STARS[index]
		local side = SIDES[school]
		return middle + V2(spot.X * side.X * stretch.X, spot.Y * side.Y * stretch.Y)
	end

	for name, side in SIDES do
		local school = AbilityConfig.Schools[name]
		UI.mist(sky, { AnchorPoint = V2(0.5, 0.5), Position = offset(middle.X + side.X * 330 * stretch.X, middle.Y - side.Y * 190 * stretch.Y), Size = offset(660 * stretch.X, 480 * stretch.Y) }, 0.16, nil, school.Color)
		local label = UI.frame(sky, {
			Name = name,
			AnchorPoint = V2(if side.X > 0 then 0 else 1, 0.5),
			Position = offset(middle.X + side.X * 128 * stretch.X, middle.Y - side.Y * (if compact then 338 else 330) * stretch.Y),
			Size = offset(0, if compact then 46 else 70),
			AutomaticSize = Enum.AutomaticSize.X,
		})
		UI.list(label, "V", 0, if side.X > 0 then "Left" else "Right", "Center")
		UI.text(label, school.Name, "Heading", { TextSize = if compact then 25 else 38, TextColor3 = school.Color:Lerp(Color3.new(1, 1, 1), 0.45) })
		if not compact then
			UI.text(label, school.Epithet, "Small", { LayoutOrder = 1, TextColor3 = school.Color:Lerp(C.Soft, 0.5) })
		end

		for _, pair in LINES do
			local a, b = place(name, pair[1]), place(name, pair[2])
			local way = (b - a).Unit
			local startGap = if pair[1] == 0 then (if compact then 56 else 96) else (if compact then 33 else 48)
			local line = UI.line(lines, a + way * startGap, b - way * (if compact then 33 else 50), school.Color, 1.5)
			table.insert(links, { Line = line, School = name, From = pair[1], To = pair[2], Color = school.Color })
		end

		for index = 1, 5 do
			local id = schools[name][index] or (forms[name] and forms[name].Id)
			local form = if index == 5 then forms[name] else nil
			local config = if form then nil else AbilityConfig.get(id)
			local big = index >= 4
			local size = if compact then (if big then 64 else 56) else (if big then 94 else 78)
			local spot = place(name, index)
			local star = UI.new("TextButton", sky, { Name = id, Text = "", AutoButtonColor = false, AnchorPoint = V2(0.5, 0.5), Position = offset(spot.X, spot.Y), Size = offset(size, size), BackgroundColor3 = school.Dark:Lerp(C.Ink, 0.35), ZIndex = 3, Rotation = if form then 45 else 0 })
			UI.corner(star, if form then 8 else 0.5)
			local fill = UI.new("Frame", star, { Name = "Fill", Size = scale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false })
			UI.corner(fill, if form then 8 else 0.5)
			UI.new("UIGradient", fill, { Rotation = 60, Color = ColorSequence.new(school.Color:Lerp(C.Ink, 0.3), school.Dark:Lerp(C.Ink, 0.3)) })
			local ring = UI.stroke(star, school.Color, 0.5, 1.5)
			local halo = UI.frame(star, { Name = "Halo", AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = scale(1.22, 1.22) })
			UI.corner(halo, if form then 12 else 0.5)
			local haloLine = UI.stroke(halo, C.Text, 1, 1.5)
			local symbol = UI.frame(star, { Name = "Symbol", AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(size * 0.52, size * 0.52), Rotation = if form then -45 else 0, ZIndex = 2 })
			local icon = UI.icon(symbol, if config then config.Icon else "Crown", size * 0.52, C.Text)
			local under = UI.frame(sky, { Name = "Under", AnchorPoint = V2(0.5, 0), Position = offset(spot.X, spot.Y + size * (if form then 0.74 else 0.5) + 5), Size = offset(0, 20), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3 })
			UI.list(under, "H", if compact then 4 else 5, "Center")
			local pips = {}
			if config then
				for level = 1, AbilityConfig.MaxLevel do
					local pip = UI.new("Frame", under, { Name = "Pip", LayoutOrder = level, Size = offset(if compact then 5 else 7, if compact then 5 else 7), BackgroundColor3 = school.Color })
					UI.corner(pip, 0.5)
					pips[level] = pip
				end
			end
			local note = UI.text(under, "", "Tiny", { LayoutOrder = 9, TextColor3 = C.Faint, Visible = false })
			local badge = UI.new("Frame", sky, { Name = "Badge", AnchorPoint = V2(0.5, 0.5), Position = offset(spot.X + size * 0.37, spot.Y - size * 0.37), Size = offset(if compact then 20 else 25, if compact then 20 else 25), BackgroundColor3 = C.Ink, ZIndex = 5, Visible = false })
			UI.corner(badge, 5)
			UI.stroke(badge, C.Text, 0.3, 1)
			local number = UI.text(badge, "", "Strong", { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), TextSize = if compact then 14 else 17, TextXAlignment = Enum.TextXAlignment.Center })
			local made: any = { Id = id, School = name, Index = index, Config = config, Form = form, Button = star, Ring = ring, Halo = haloLine, Icon = icon, Fill = fill, Pips = pips, Note = note, Badge = badge, Number = number, Color = school.Color, Dark = school.Dark:Lerp(C.Ink, 0.35), Ready = false }
			stars[id] = made
			UI.press(star, function(hot)
				ring.Thickness = if hot then 2.5 else 1.5
				if hot and Client.Input.Device == "Gamepad" then
					choose(id)
				end
			end, function()
				UI.Sound("Click")
				choose(id)
			end)
		end
	end

	-- The sun that went out, holding the points still to be spent
	local sunSize = if compact then 92 else 156
	local sun = UI.new("Frame", sky, { Name = "Sun", AnchorPoint = V2(0.5, 0.5), Position = offset(middle.X, middle.Y), Size = offset(sunSize, sunSize), BackgroundColor3 = Color3.fromRGB(4, 3, 8), ZIndex = 4 })
	UI.corner(sun, 0.5)
	local corona = UI.stroke(sun, C.Corona, 0, 2)
	for index = 1, 3 do
		local ray = UI.frame(sun, { Name = "Ray", AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, index * 12, 1, index * 12) })
		UI.corner(ray, 0.5)
		UI.stroke(ray, C.Corona, 0.55 + index * 0.13, 6)
	end
	local pointsText = UI.text(sun, "0", "Title", { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, if compact then 0.42 else 0.44), TextSize = if compact then 38 else 60, TextXAlignment = Enum.TextXAlignment.Center })
	local pointsName = UI.text(sun, "points", "Small", { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, if compact then 0.72 else 0.7), TextSize = if compact then 15 else 18, TextXAlignment = Enum.TextXAlignment.Center })

	----------------------------------------------------------------------------
	-- THE SHEET
	----------------------------------------------------------------------------
	local sheetTop = if compact then 66 else 122
	local sheet = UI.panel(root, { Name = "Sheet", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -edge, 0, sheetTop), Size = offset(sheetWide, canvas.Y - sheetTop - (if compact then 14 else 48)) })
	local pad = if compact then 18 else 32
	local wide = sheetWide - pad * 2
	local content = UI.frame(sheet, { Name = "Content", Position = offset(pad, if compact then 12 else 26), Size = UDim2.new(1, -pad * 2, 1, if compact then -24 else -52) })
	local selected = ""
	local dirty = true
	local learnButton: any = nil

	local function row(parent: Instance, order: number, name: string, value: string, after: string?)
		local item = UI.frame(parent, { Name = name, LayoutOrder = order, Size = offset(wide - 8, if compact then 24 else 29) })
		UI.text(item, name, "Body", { AnchorPoint = V2(0, 0.5), Position = scale(0, 0.5), TextColor3 = C.Soft, TextSize = if compact then 18 else 20 })
		UI.text(item, if after and after ~= value then `{value}   {UI.tint(after, C.Good)}` else value, "Strong", { AnchorPoint = V2(1, 0.5), Position = scale(1, 0.5), TextXAlignment = Enum.TextXAlignment.Right, TextSize = if compact then 18 else 21 })
	end

	local function heading(body: Instance, school: any, title: string, kind: string)
		UI.text(body, school.Name, "Strong", { LayoutOrder = 1, TextColor3 = school.Color:Lerp(Color3.new(1, 1, 1), 0.25), TextSize = if compact then 17 else 20 })
		UI.text(body, title, "Heading", { LayoutOrder = 2, TextSize = if compact then 30 else 42 })
		UI.text(body, kind, "Small", { LayoutOrder = 3, TextSize = if compact then 17 else 19 })
	end

	local function seconds(value: number): string
		return string.format("%.1f s", value)
	end

	local function showAbility(star: any)
		local data = State.Data
		local config = star.Config
		local school = AbilityConfig.Schools[star.School]
		local level = data.Abilities.Levels[star.Id] or 0
		local known = math.max(level, 1)
		local nextLevel = if level > 0 and level < AbilityConfig.MaxLevel then level + 1 else nil
		local foot = if level > 0 then (if compact then 118 else 168) else (if compact then 60 else 84)
		local body = UI.scroll(content, { Name = "Body", Size = UDim2.new(1, 6, 1, -foot) }, if compact then 3 else 6)
		heading(body, school, config.Name, if config.Slot == "Ultimate" then "Ultimate ability" else "Ability")

		local pips = UI.frame(body, { Name = "Pips", LayoutOrder = 4, Size = offset(wide, if compact then 18 else 26) })
		UI.list(pips, "H", 6)
		for index = 1, AbilityConfig.MaxLevel do
			UI.new("Frame", pips, { LayoutOrder = index, Size = offset(if compact then 30 else 40, 4), BackgroundColor3 = if index <= level then school.Color else C.Line, BackgroundTransparency = if index <= level then 0 else 0.7 })
		end
		UI.frame(pips, { LayoutOrder = 8, Size = offset(4, 4) })
		UI.text(pips, if level == 0 then "Not learned" else `Level {level}`, "Small", { LayoutOrder = 9, TextSize = if compact then 16 else 18 })
		UI.text(body, config.Description, "Body", { LayoutOrder = 5, Size = offset(wide - 8, 0), Wrap = true, TextSize = if compact then 19 else 22 })
		UI.frame(body, { LayoutOrder = 6, Size = offset(10, if compact then 2 else 6) })

		local function damage(at: number): string
			return `{math.round(AbilityConfig.damage(star.Id, at) * 100)}%`
		end
		if config.Damage > 0 then
			row(body, 10, "Damage", damage(known), nextLevel and damage(nextLevel))
		end
		row(body, 11, "Cooldown", seconds(AbilityConfig.cooldown(star.Id, known)), nextLevel and seconds(AbilityConfig.cooldown(star.Id, nextLevel)))
		row(body, 12, "Energy", tostring(config.Energy))
		if config.Range > 0 then
			row(body, 13, "Reach", `{math.round(config.Range * METERS)} m`)
		end
		if config.Radius > 0 then
			row(body, 14, "Radius", `{math.round(config.Radius * METERS)} m`)
		end
		UI.frame(body, { LayoutOrder = 15, Size = offset(10, if compact then 2 else 6) })
		for _, at in { 3, 5 } do
			if config.Perks[at] then
				local on = level >= at
				local perk = UI.frame(body, { Name = "Perk", LayoutOrder = 15 + at, Size = offset(wide - 8, 0), AutomaticSize = Enum.AutomaticSize.Y })
				UI.diamond(perk, 9, if on then school.Color else C.Faint, { Position = offset(6, if compact then 12 else 14), BackgroundTransparency = if on then 0 else 0.4 })
				UI.text(perk, `{UI.tint(`Level {at}`, if on then school.Color:Lerp(Color3.new(1, 1, 1), 0.25) else C.Faint)}  {config.Perks[at]}`, "Body", { Position = offset(24, 0), Size = offset(wide - 34, 0), Wrap = true, TextColor3 = if on then C.Text else C.Soft, TextSize = if compact then 18 else 20 })
			end
		end

		-- Hotbar
		if level > 0 then
			local line = UI.frame(content, { Name = "Hotbar", AnchorPoint = V2(0, 1), Position = UDim2.new(0, 0, 1, if compact then -58 else -72), Size = offset(wide, if compact then 54 else 74) })
			UI.text(line, "Hotbar", "Strong", { AnchorPoint = V2(0, 0.5), Position = scale(0, 0.5), TextColor3 = C.Soft })
			local holder = UI.frame(line, { AnchorPoint = V2(1, 0.5), Position = scale(1, 0.5), Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
			UI.list(holder, "H", if compact then 10 else 14, "Right")
			local range = if config.Slot == "Ultimate" then { 4 } else { 1, 2, 3 }
			for _, number in range do
				local slot = Slots.new(holder, UI.finger(if compact then 48 else 60), "TextButton")
				slot.Root.Name = "Slot" .. number
				slot.Root.LayoutOrder = number
				local held = data.Abilities.Hotbar[tostring(number)]
				slot:Set(held)
				if held == star.Id then
					local mark = UI.frame(slot.Root, { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, 10, 1, 10) })
					UI.corner(mark, 0.5)
					UI.stroke(mark, C.Text, 0.1, 1.5)
				elseif not held then
					UI.text(slot.Root, tostring(number), "Strong", { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), TextColor3 = C.Faint, TextXAlignment = Enum.TextXAlignment.Center })
				end
				UI.press(slot.Root, function(hot)
					slot.Edge.Thickness = if hot then 3 else 1.5
				end, function()
					UI.Sound("Equip")
					Net.send("SetHotbar", number, if held == star.Id then nil else star.Id)
				end)
			end
		end

		-- Learning
		local cost = if level == 0 then AbilityConfig.unlockCost(star.Id) else AbilityConfig.upgradeCost(star.Id, level)
		local text, able = "Mastered", false
		if cost then
			local price = if cost == 1 then "1 point" else `{cost} points`
			if level == 0 and data.Level < config.Unlock then
				text = `Awakens at level {config.Unlock}`
			else
				text = `{if level == 0 then "Learn" else "Deepen"} for {price}`
				able = data.SkillPoints >= cost
			end
		end
		learnButton = UI.button(content, { Text = text, Style = "Primary", Width = wide, Height = if compact then 50 else 56, Sound = "Hover" }, function()
			Net.send("UpgradeAbility", star.Id)
		end, { AnchorPoint = V2(0, 1), Position = scale(0, 1) })
		learnButton:SetEnabled(able)
	end

	local function showForm(star: any)
		local data = State.Data
		local form = star.Form
		local school = AbilityConfig.Schools[star.School]
		local body = UI.scroll(content, { Name = "Body", Size = UDim2.new(1, 6, 1, if compact then -60 else -84) }, if compact then 4 else 8)
		heading(body, school, form.Name, "Awakened form")
		UI.text(body, form.Description, "Body", { LayoutOrder = 5, Size = offset(wide - 8, 0), Wrap = true, TextSize = if compact then 19 else 22 })
		UI.frame(body, { LayoutOrder = 6, Size = offset(10, 4) })
		row(body, 10, "Lasts", `{FormConfig.Duration} s`)
		row(body, 11, "Damage", `+{math.round(FormConfig.DamageBonus * 100)}%`)
		row(body, 12, "Speed", `+{math.round(FormConfig.SpeedBonus * 100)}%`)
		UI.text(body, "Fighting fills the Awakening. When it is full, take this form and every wound closes a little.", "Body", { LayoutOrder = 14, Size = offset(wide - 8, 0), Wrap = true, TextColor3 = C.Soft, TextSize = if compact then 18 else 20 })
		local owned = data.Unlocks.Forms[form.Id] == true
		if not owned then
			UI.text(body, form.Unlock, "Body", { LayoutOrder = 15, Size = offset(wide - 8, 0), Wrap = true, TextColor3 = C.Gold, TextSize = if compact then 18 else 20 })
		end
		local chosen = data.Form == form.Id
		learnButton = UI.button(content, { Text = if not owned then "Still asleep" elseif chosen then "Your form" else "Take this form", Style = "Primary", Width = wide, Height = if compact then 50 else 56, Sound = "Equip" }, function()
			Net.send("SelectForm", form.Id)
		end, { AnchorPoint = V2(0, 1), Position = scale(0, 1) })
		learnButton:SetEnabled(owned and not chosen)
	end

	local function show()
		dirty = false
		UI.clear(content)
		local star = stars[selected]
		if not star or not State.Data then
			return
		end
		if star.Form then
			showForm(star)
		else
			showAbility(star)
		end
	end

	----------------------------------------------------------------------------
	-- STATE OF THE STARS
	----------------------------------------------------------------------------
	local function level(star: any): number
		local data = State.Data
		if star.Form then
			return if data.Unlocks.Forms[star.Id] then 1 else 0
		end
		return data.Abilities.Levels[star.Id] or 0
	end

	local function paint()
		local data = State.Data
		if not data then
			return
		end
		local free = data.SkillPoints
		pointsText.Text = tostring(free)
		pointsText.TextColor3 = if free > 0 then C.Text else C.Faint
		pointsName.Text = if free == 1 then "skill point" else "skill points"
		if compact then
			pointsName.Text = if free == 1 then "point" else "points"
		end
		corona.Color = if free > 0 then C.Gold else C.Corona
		local slotted = {}
		for slot, id in data.Abilities.Hotbar do
			slotted[id] = slot
		end
		for id, star in stars do
			local now = level(star)
			local config = star.Config
			star.Fill.Visible = now > 0
			for index, pip in star.Pips do
				pip.BackgroundTransparency = if index <= now then 0 else 0.75
				pip.Visible = now > 0
			end
			if config then
				local reach = data.Level >= config.Unlock
				local cost = if now == 0 then AbilityConfig.unlockCost(id) else AbilityConfig.upgradeCost(id, now)
				star.Ready = cost ~= nil and free >= cost and (now > 0 or reach)
				star.Note.Visible = now == 0
				star.Note.Text = if reach then "Learn" else `Level {config.Unlock}`
				star.Note.TextColor3 = if star.Ready then C.Gold elseif reach then C.Soft else C.Faint
			else
				star.Ready = false
				star.Note.Visible = now > 0 and data.Form == id
				star.Note.Text = "Your form"
				star.Note.TextColor3 = C.Gold
			end
			-- Colour only where there is something to do: what has to wait is grey
			local awake = now > 0 or (config ~= nil and data.Level >= config.Unlock)
			star.Ring.Color = if awake then star.Color else C.Asleep
			star.Ring.Transparency = if now > 0 then 0.1 elseif star.Ready then 0.25 else 0.62
			star.Button.BackgroundColor3 = if awake then star.Dark else C.Panel
			star.Icon:SetColor(if now > 0 then Color3.new(1, 1, 1) elseif star.Ready then star.Color:Lerp(Color3.new(1, 1, 1), 0.25) elseif awake then star.Color:Lerp(C.Ink, 0.45) else C.Asleep)
			star.Badge.Visible = slotted[id] ~= nil
			star.Number.Text = slotted[id] or ""
		end
		for _, link in links do
			if link.Line then
				local ids = schools[link.School]
				local function lit(index: number): boolean
					if index == 0 then
						return true
					end
					local star = stars[ids[index] or forms[link.School].Id]
					return level(star) > 0
				end
				local on = lit(link.From) and lit(link.To)
				link.Line.Color3 = link.Color:Lerp(C.Ink, if on then 0.1 else 0.72)
				link.Line.Thickness = if on then 2.2 else 1.4
			end
		end
	end

	choose = function(id: string)
		if not stars[id] then
			return
		end
		if stars[selected] then
			stars[selected].Halo.Transparency = 1
		end
		selected = id
		remembered = id
		stars[id].Halo.Transparency = 0.15
		dirty = true
	end

	for _, path in { "Abilities", "SkillPoints", "Level", "Unlocks.Forms", "Form" } do
		trove:Add(State.watch(path, function()
			paint()
			dirty = true
		end))
	end
	-- Number keys put the chosen ability on the hotbar
	trove:Connect(UserInputService.InputBegan, function(input: InputObject)
		local number = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
		local star = stars[selected]
		if number >= 1 and number <= 4 and star and star.Config and level(star) > 0 and (star.Config.Slot == "Ultimate") == (number == 4) then
			Net.send("SetHotbar", number, selected)
			UI.Sound("Equip")
		end
	end)

	local own = State.Data and schools[State.Data.School]
	choose(remembered or (own and own[1]) or "ShadowStep")
	paint()
	show()
	api.Focus = stars[selected].Button
	api.Choose = choose
	api.Stars = stars
	api.Learn = function(): any
		return learnButton
	end
	local clock = 0
	function api.Update(dt: number)
		clock += dt
		if dirty then
			show()
		end
		for _, info in twinkling do
			info.Dot.BackgroundTransparency = math.clamp(info.Base + math.sin(clock * 1.3 + info.Phase) * 0.2, 0, 1)
		end
		local pulse = 0.5 + 0.5 * math.sin(clock * 3.2)
		for id, star in stars do
			if star.Ready and id ~= selected then
				star.Halo.Color = C.Gold
				star.Halo.Transparency = 0.45 + 0.5 * pulse
			elseif id ~= selected then
				star.Halo.Transparency = 1
			else
				star.Halo.Color = C.Text
				star.Halo.Transparency = 0.15
			end
		end
	end
	return api
end
