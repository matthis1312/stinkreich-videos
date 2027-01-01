--!nonstrict
--[[
	Compass
	A strip at the top with the directions and what lies in them: the current quest,
	waystones, companions. Markers sit at the edge when their goal is behind the player.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Configurations.BossConfig)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Navigator = require(script.Parent.Navigator)
local UI = require(ReplicatedStorage.Modules.UI)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local C = UI.Theme
local offset = UDim2.fromOffset

-- North is -Z, where the kingdom lies as seen from the shrine
local POINTS = { { "N", 0 }, { "NW", 45 }, { "W", 90 }, { "SW", 135 }, { "S", 180 }, { "SE", 225 }, { "E", 270 }, { "NE", 315 } }
local VIEW = math.rad(82) -- what fits on half of the strip

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local width = if UI.Compact then 420 else 620
	local top = if UI.Compact then 10 else 20
	local strip = UI.frame(root, { Name = "Strip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top), Size = offset(width, 50) })
	local veil = UI.new("Frame", strip, { Name = "Veil", Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.Ink })
	UI.fade(veil, 0, { { 0, 1 }, { 0.25, 0.42 }, { 0.75, 0.42 }, { 1, 1 } })
	UI.divider(strip, { Position = offset(0, 30) }, false).BackgroundColor3 = C.Line
	local needle = UI.diamond(strip, 6, C.Text, { Position = UDim2.new(0.5, 0, 0, 30) })
	needle.ZIndex = 4

	local letters, ticks = {}, {}
	for _, point in POINTS do
		local main = #point[1] == 1
		local label = UI.text(strip, point[1], if main then "Strong" else "Tiny", { AnchorPoint = Vector2.new(0.5, 0.5), TextColor3 = if point[1] == "N" then C.Gold elseif main then C.Text else C.Soft })
		table.insert(letters, { Item = label, Yaw = math.rad(point[2]) })
	end
	for index = 0, 23 do
		if index % 3 ~= 0 then
			table.insert(ticks, { Item = UI.new("Frame", strip, { AnchorPoint = Vector2.new(0.5, 0.5), Size = offset(1, 8), BackgroundColor3 = C.Soft }), Yaw = math.rad(index * 15) })
		end
	end

	-- Places an item for a direction; returns how visible it is
	local function place(item: GuiObject, yaw: number, facing: number, height: number, clampIt: boolean?): number
		local delta = MathUtil.angleDelta(yaw, facing)
		if clampIt then
			delta = math.clamp(delta, -VIEW * 0.97, VIEW * 0.97)
		end
		local x = delta / VIEW
		local seen = math.clamp((1 - math.abs(x)) * 4, 0, 1)
		if clampIt then
			seen = math.max(seen, 0.75)
		end
		item.Visible = seen > 0.02
		if seen > 0.02 then
			item.Position = UDim2.new(0.5, x * width * 0.5, 0, height)
		end
		return seen
	end

	local function marker(icon: string, size: number, color: Color3): any
		local item = UI.frame(strip, { AnchorPoint = Vector2.new(0.5, 0.5), Size = offset(size, size), Visible = false, ZIndex = 3 })
		return { Root = item, Icon = UI.icon(item, icon, size, color, { Thickness = 2 }) }
	end

	local quest = marker("Quest", 24, C.Gold)
	local distance = UI.text(strip, "", "Tiny", { AnchorPoint = Vector2.new(0.5, 0), TextColor3 = C.Gold, Visible = false })
	local stones = {}
	for index = 1, 4 do
		stones[index] = marker("Waystone", 17, C.EnergyBright)
	end
	local friends = {}
	for index = 1, 3 do
		friends[index] = marker("Person", 17, C.Good)
	end

	-- What to point at is worked out a few times a second, the strip itself every frame
	local goal: Vector3? = nil
	local near: { Vector3 } = {}
	local company: { BasePart } = {}
	local wait = 0
	local function survey(from: Vector3)
		local data = State.Data
		local _, _, spot = Navigator.goal(data, from)
		goal = spot
		table.clear(near)
		local known = {}
		for _, stone in WorldLayout.Waystones do
			local away = (stone.Position - from).Magnitude
			if away < 420 and away > 18 then
				table.insert(known, { Position = stone.Position, Away = away })
			end
		end
		table.sort(known, function(a, b)
			return a.Away < b.Away
		end)
		for index = 1, math.min(#known, #stones) do
			near[index] = known[index].Position
		end
		table.clear(company)
		local party = State.attribute("PartyId")
		if party then
			for _, other in Players:GetPlayers() do
				if other ~= Players.LocalPlayer and other:GetAttribute("PartyId") == party and #company < #friends then
					local body = Client.Characters.rootOf(other)
					if body then
						table.insert(company, body)
					end
				end
			end
		end
	end

	-- A boss bar takes the place of the strip while a fight lasts
	local function cover()
		local boss = Client.Bosses.Current
		strip.Visible = boss == nil or BossConfig.get(boss.BossId) == nil
	end
	trove:Add(Client.Bosses.Changed:Connect(cover))
	cover()

	return {
		Update = function(dt: number)
			local body = Client.Movement.Root
			if not body or not State.Data or not strip.Visible then
				return
			end
			wait -= dt
			if wait <= 0 then
				wait = 0.3
				survey(body.Position)
			end
			local facing = Client.Camera.yaw()
			for _, letter in letters do
				letter.Item.TextTransparency = 1 - place(letter.Item, letter.Yaw, facing, 15)
			end
			for _, tick in ticks do
				tick.Item.BackgroundTransparency = 1 - place(tick.Item, tick.Yaw, facing, 15) * 0.6
			end
			local from = body.Position
			local function towards(spot: Vector3): number
				return MathUtil.yawOf(spot - from)
			end
			if goal then
				place(quest.Root, towards(goal), facing, 30, true)
				local away = (goal - from).Magnitude
				distance.Visible = away > 14
				distance.Text = `{math.floor(away / 3 + 0.5)} m`
				distance.Position = quest.Root.Position + offset(0, 12)
			else
				quest.Root.Visible = false
				distance.Visible = false
			end
			for index, item in stones do
				if near[index] then
					place(item.Root, towards(near[index]), facing, 30)
				else
					item.Root.Visible = false
				end
			end
			for index, item in friends do
				local other = company[index]
				if other and other.Parent then
					place(item.Root, towards(other.Position), facing, 30, true)
				else
					item.Root.Visible = false
				end
			end
		end,
	}
end
