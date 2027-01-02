--!nonstrict
--[[
	Land
	Ground, grass, hedges, hills: everything nobody paints by hand. It gets its colour
	little by little while people paint the things around it, and all of it at once when the
	place blooms.
]]
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = require(script.Parent)
local Districts = require(ReplicatedStorage.Configurations.Districts)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Land = {}

Land.Ready = false
Land.Levels = {} :: { [string]: number } -- how colourful a place is now, 0 to 1

local SHARE = 0.62 -- how much colour the land has when nearly everything is painted
local STEP = 0.08 -- it changes in steps: every change makes the engine build it anew
local SKIP = { Ink = true, Always = true, Root = true, Hub = true, Body = true }
local TAGS = { "Paintable", "RainbowBand", "Sun", "Spring", "Puddle", "LostSketch" }

local places: { [string]: any } = {}
local stale = false

local function plain(item: Instance, folder: Instance): boolean
	local model: Instance? = item
	while model and model ~= folder do
		if model:IsA("Model") then
			for _, tag in TAGS do
				if model:HasTag(tag) then
					return false
				end
			end
		end
		model = model.Parent
	end
	return true
end

local function add(place: any, part: BasePart)
	if place.Known[part] then
		return
	end
	local entry = { Part = part, Own = part.Color, Grey = Hues.sketch(part.Color), Level = 1 }
	place.Known[part] = entry
	table.insert(place.Parts, entry)
	place.Busy = true
end

local function watch(name: string, folder: Instance)
	local place = places[name]
	local function look(item: Instance)
		if item:IsA("BasePart") and not SKIP[string.split(item.Name, "_")[1]] and plain(item, folder) then
			add(place, item)
		end
	end
	for _, item in folder:GetDescendants() do
		look(item)
	end
	folder.DescendantAdded:Connect(look)
	folder.DescendantRemoving:Connect(function(item)
		local entry = place.Known[item]
		if entry then
			place.Known[item] = nil
			entry.Gone = true
		end
	end)
end

local function goalOf(name: string): number
	local folder = Client.State.World:FindFirstChild(name)
	if not folder then
		return 0
	end
	return if folder:GetAttribute("Mode") == "Bloom" then 1 else (folder:GetAttribute("Progress") or 0) * SHARE
end

local function average(): number
	local sum = 0
	for _, name in Districts.Order do
		sum += goalOf(name)
	end
	return sum / #Districts.Order
end

local function setGoal(place: any, goal: number)
	goal = if goal >= 1 or place.Dream then 1 else math.floor(goal / STEP + 0.5) * STEP
	if goal == place.Goal then
		return
	end
	local folder = Client.State.World:FindFirstChild(place.Name)
	local waveAt = folder and folder:GetAttribute("WaveAt")
	place.Before = place.Goal
	place.Goal = goal
	place.Busy = true
	if waveAt and Client.State.clock() - waveAt < 2 then
		place.Wave = { At = waveAt, From = folder:GetAttribute("WaveFrom"), Speed = Rules.District.WaveSpeed }
	elseif not place.Wave or Client.State.clock() - place.Wave.At > 14 then
		place.Wave = nil
	end
end

-- One step through the list of a place; returns how many parts were changed
local function run(place: any, budget: number, now: number): number
	local parts = place.Parts
	local changed, looked = 0, 0
	local wave = place.Wave
	local reach = if wave then (now - wave.At) * wave.Speed else 0
	while changed < budget and looked < #parts do
		place.Cursor = place.Cursor % #parts + 1
		looked += 1
		local entry = parts[place.Cursor]
		if entry.Gone then
			parts[place.Cursor] = parts[#parts]
			table.remove(parts)
			if #parts == 0 then
				break
			end
			continue
		end
		local goal = place.Goal
		if wave then
			local gap = (entry.Part.Position - wave.From).Magnitude
			-- Outwards from the middle, or back into it
			if (if wave.Inward then gap < wave.Inward - reach else gap > reach) then
				goal = place.Before
				place.Open = true
			end
		end
		if entry.Level ~= goal then
			entry.Level = goal
			entry.Part.Color = if goal >= 1 then entry.Own else entry.Grey:Lerp(entry.Own, goal)
			changed += 1
		end
	end
	if looked >= #parts then
		-- A whole round without work: done, unless the wave is still on its way
		if not place.Open then
			place.Busy = changed > 0
			if not place.Busy then
				place.Wave = nil
			end
		end
		place.Open = false
	end
	return changed
end

-- How colourful the place around a position looks; the sky follows it
function Land.levelAt(name: string): number
	return Land.Levels[name] or 0
end

local function refresh()
	for _, name in Districts.Order do
		setGoal(places[name], goalOf(name))
	end
	setGoal(places.World, average())
end

-- The ground's part of Canvas.dream
function Land.dream(name: string, on: boolean, from: Vector3, reach: number, speed: number)
	local place = places[name]
	if place.Dream == on then
		return
	end
	place.Dream = on
	setGoal(place, goalOf(name))
	place.Wave = { At = Client.State.clock(), From = from, Speed = speed, Inward = if on then nil else reach }
end

function Land.Start()
	for _, name in { "World", table.unpack(Districts.Order) } do
		places[name] = { Name = name, Parts = {}, Known = {}, Cursor = 0, Goal = 0, Before = 0, Busy = true, Dream = false }
		Land.Levels[name] = 0
	end
	for _, root in { Workspace.Map, Workspace.Buildings, Workspace.Environment } do
		for name in places do
			local folder = root:FindFirstChild(name)
			if folder then
				watch(name, folder)
			end
		end
		root.ChildAdded:Connect(function(folder)
			if places[folder.Name] then
				watch(folder.Name, folder)
			end
		end)
	end
	for _, name in Districts.Order do
		local folder = Client.State.World:WaitForChild(name)
		folder.AttributeChanged:Connect(function()
			stale = true
		end)
	end
	refresh()
end

function Land.Update(dt: number)
	if stale then
		stale = false
		refresh()
	end
	local now = Client.State.clock()
	local budget = if Land.Ready then 110 else 2600
	local busy = false
	for name, place in places do
		if place.Busy and budget > 0 then
			budget -= run(place, if place.Wave then budget * 3 else budget, now)
			busy = true
		end
		Land.Levels[name] += math.clamp(place.Goal - Land.Levels[name], -dt * 0.4, dt * 0.4)
	end
	if not busy then
		Land.Ready = true
	end
end

return Land
