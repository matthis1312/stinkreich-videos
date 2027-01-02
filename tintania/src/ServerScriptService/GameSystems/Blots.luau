--!nonstrict
--[[
	Blots
	Little drops of ink with eyes. They crawl out of puddles, hop to something colourful and
	drink its colour. Splashes of paint cheer them up; then they are friends.

	The server only decides where a Blot hops and when. Each one is a Configuration in
	ReplicatedStorage.State.Blots, and every client draws the hops from its attributes:
	  From, To, At, Time    the current hop: start, goal, server time, seconds
	  Mood                  Hop, Drink, Spit, Happy
	  Hue, Left             colour of the last splash, splashes until it is a friend
	  SpitAt, SpitOn        where the ink will land, and when
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Configurations.Districts)
local Extents = require(ReplicatedStorage.Modules.Extents)
local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Blots = {}

Blots.All = {} :: { [string]: any }
Blots.Calm = false -- while the Great Blot is about, it sends its own

local RULES = Rules.Blot
local dice = Random.new()
local number = 0
local nextSpawn: { [string]: number } = {}
local puddles: { [string]: { Vector3 } } = {}
local folder = nil
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function flat(offset: Vector3): Vector3
	return Vector3.new(offset.X, 0, offset.Z)
end

local function groundAt(position: Vector3): Vector3?
	local hit = Workspace:Raycast(position + Vector3.new(0, 9, 0), Vector3.new(0, -20, 0), ground)
	return if hit and hit.Normal.Y > 0.9 then hit.Position else nil
end

--------------------------------------------------------------------------------
-- LIFE OF A BLOT
--------------------------------------------------------------------------------
local function remove(blot: any)
	Blots.All[blot.Id] = nil
	blot.Folder:Destroy()
end

local function mood(blot: any, name: string, seconds: number)
	blot.Mood = name
	blot.Next = clock() + seconds
	blot.Folder:SetAttribute("Mood", name)
end

-- Which row of the rules counts: how many players are in a place
local function crowd(district: string): number
	return math.clamp(#Game.Districts.playersIn(district), 1, #RULES.Every)
end

-- What it would like to drink: something finished nearby on the same ground
local function choose(blot: any): any
	if blot.Drunk >= RULES.Drinks[crowd(blot.District)] then
		return nil
	end
	local best, closest = nil, 70
	for _, object in Game.Canvas.List do
		if object.District ~= blot.District or not object.Done or object.Keep or object.Landmark or object.Fn == "Creature" then
			continue
		end
		local offset = object.Position - blot.Position
		if math.abs(offset.Y) > 7 then
			continue
		end
		-- A little chance, so that not all of them run to the same flower
		local gap = flat(offset).Magnitude * dice:NextNumber(0.6, 1.5)
		if gap < closest then
			best, closest = object, gap
		end
	end
	return best
end

local function hop(blot: any)
	local goal = blot.Goal
	local offset = if goal then flat(goal.Box.Frame.Position - blot.Position) else dice:NextUnitVector() * Vector3.new(20, 0, 20)
	local length = math.min(RULES.Hop, math.max(offset.Magnitude - 1, 3))
	local direction = if offset.Magnitude > 0.1 then offset.Unit else Vector3.xAxis
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4, 2.6 } do
		local way = CFrame.Angles(0, turn, 0) * direction
		local to = groundAt(blot.Position + way * length)
		if to and math.abs(to.Y - blot.Position.Y) < 5 then
			blot.Folder:SetAttribute("From", blot.Position)
			blot.Folder:SetAttribute("To", to)
			blot.Folder:SetAttribute("Time", RULES.HopSeconds)
			blot.Folder:SetAttribute("At", clock())
			blot.Position = to
			mood(blot, "Hop", RULES.HopSeconds + dice:NextNumber(RULES.Rest[1], RULES.Rest[2]))
			return
		end
	end
	blot.Goal = nil
	blot.Next = clock() + 1
end

local function nearestPlayer(position: Vector3, reach: number): (Player?, Vector3?)
	local best, at, closest = nil, nil, reach
	for _, player in Players:GetPlayers() do
		local root = Game.PlayerManager.root(player)
		if root and (root.Position - position).Magnitude < closest then
			best, at, closest = player, root.Position, (root.Position - position).Magnitude
		end
	end
	return best, at
end

-- Ink lands on everybody who still stands there
function Blots.spill(at: Vector3, radius: number)
	for _, player in Players:GetPlayers() do
		local root = Game.PlayerManager.root(player)
		if root and flat(root.Position - at).Magnitude < radius and math.abs(root.Position.Y - 3 - at.Y) < 5 then
			Game.Painting.ink(player)
		end
	end
end

local function think(blot: any, now: number)
	if blot.Mood == "Happy" then
		return remove(blot)
	elseif blot.Mood == "Spit" then
		Blots.spill(blot.SpitAt, RULES.Spit.Radius)
		blot.NextSpit = now + dice:NextNumber(RULES.Spit.Every[1], RULES.Spit.Every[2])
		return mood(blot, "Rest", 0.5)
	elseif blot.Mood == "Drink" then
		local goal = blot.Goal
		blot.Goal = nil
		if goal and goal.Done and Game.Districts.State[blot.District].Mode ~= "Bloom" then
			Game.Canvas.clear(goal, true)
			blot.Drunk += 1
			if blot.Drunk >= RULES.Drinks[crowd(blot.District)] then
				-- Full: it strolls about for a while and then goes home
				blot.Ends = math.min(blot.Ends, now + RULES.Stroll)
			end
		end
		return mood(blot, "Rest", 1)
	end
	if now > blot.Ends then
		return remove(blot)
	end
	if now > blot.NextSpit then
		local player, at = nearestPlayer(blot.Position, RULES.Spit.Range)
		local spot = player and groundAt(at :: Vector3)
		if spot then
			blot.SpitAt = spot
			blot.Folder:SetAttribute("SpitAt", spot)
			blot.Folder:SetAttribute("SpitOn", now + RULES.Spit.Warn)
			return mood(blot, "Spit", RULES.Spit.Warn)
		end
		blot.NextSpit = now + 1
	end
	if not blot.Goal or not blot.Goal.Done then
		blot.Goal = choose(blot)
	end
	if blot.Goal and Extents.distance(blot.Goal.Box, blot.Position + Vector3.new(0, 1, 0)) < 4 then
		blot.Folder:SetAttribute("Target", blot.Goal.Id)
		return mood(blot, "Drink", RULES.Drink)
	end
	hop(blot)
end

-- A splash of any colour. Everybody who helped gets a friend.
local function hit(blot: any, player: Player, base: string): boolean
	if blot.Mood == "Happy" then
		return false
	end
	blot.Left -= 1
	blot.Helpers[player] = true
	blot.Folder:SetAttribute("Hue", base)
	blot.Folder:SetAttribute("Left", blot.Left)
	if blot.Left > 0 then
		if blot.Mood == "Drink" or blot.Mood == "Spit" then
			mood(blot, "Rest", 0.8)
		end
		return true
	end
	mood(blot, "Happy", 3)
	for helper in blot.Helpers do
		if helper.Parent then
			Game.Rewards.give(helper, Rules.Reward.Blot.Drops, Rules.Reward.Blot.Xp, "Blot", blot.Position)
			Game.Deeds.note(helper, "Blot", { District = blot.District })
		end
	end
	return true
end

function Blots.spawn(district: string, position: Vector3): any
	number += 1
	local id = "Blot" .. number
	local item = Instance.new("Configuration")
	item.Name = id
	local now = clock()
	local blot = {
		Id = id,
		District = district,
		Folder = item,
		Position = position,
		Radius = 1.5,
		Left = dice:NextInteger(RULES.Hits[1], RULES.Hits[2]),
		Helpers = {},
		Drunk = 0,
		Mood = "Rest",
		Next = now + 1.4,
		NextSpit = now + dice:NextNumber(4, 7),
		Ends = now + RULES.Life,
		Hit = hit,
	}
	for key, value in { District = district, From = position, To = position, At = now, Time = 0.1, Mood = "Rest", Left = blot.Left } do
		item:SetAttribute(key, value)
	end
	item.Parent = folder
	Blots.All[id] = blot
	return blot
end

function Blots.find(id: string): any
	local blot = Blots.All[id]
	return if blot and blot.Mood ~= "Happy" then blot else nil
end

function Blots.clear(district: string?)
	for _, blot in table.clone(Blots.All) do
		if not district or blot.District == district then
			remove(blot)
		end
	end
end

--------------------------------------------------------------------------------
-- COMING OUT OF THE PUDDLES
--------------------------------------------------------------------------------
local function breed(now: number)
	for _, name in Config.Order do
		local state = Game.Districts.State[name]
		local players = #Game.Districts.playersIn(name)
		if players == 0 or state.Mode == "Bloom" or not puddles[name] or (Blots.Calm and name == "Village") then
			nextSpawn[name] = nil
			continue
		end
		if not nextSpawn[name] then
			nextSpawn[name] = now + RULES.First
			continue
		end
		if now < nextSpawn[name] then
			continue
		end
		local step = crowd(name)
		nextSpawn[name] = now + RULES.Every[step] * dice:NextNumber(0.8, 1.2)
		local count = 0
		for _, blot in Blots.All do
			count += if blot.District == name then 1 else 0
		end
		-- There has to be something worth drinking
		if count < RULES.Most[step] and state.Done >= 4 then
			local list = puddles[name]
			Blots.spawn(name, list[dice:NextInteger(1, #list)])
		end
	end
end

function Blots.Init()
	folder = Instance.new("Folder")
	folder.Name = "Blots"
	folder.Parent = ReplicatedStorage.State
	ground.FilterDescendantsInstances = { Workspace.Map }
	for _, model in game:GetService("CollectionService"):GetTagged("Puddle") do
		local name = model:GetAttribute("District")
		puddles[name] = puddles[name] or {}
		table.insert(puddles[name], model:GetPivot().Position)
	end
	Blots.Puddles = puddles
	-- Nobody drinks from a place in full bloom
	Game.Districts.Bloomed:Connect(function(name)
		for _, blot in table.clone(Blots.All) do
			if blot.District == name then
				Net.fireAll("Event", "Pop", { At = blot.Position })
				remove(blot)
			end
		end
	end)
end

function Blots.Start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			local now = clock()
			breed(now)
			for _, blot in table.clone(Blots.All) do
				if now >= blot.Next and Blots.All[blot.Id] then
					think(blot, now)
				end
			end
		end
	end)
end

return Blots
