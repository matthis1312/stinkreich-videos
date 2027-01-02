--!nonstrict
--[[
	Alive
	Colour is life in Tintania: a grey thing stands still, a painted one moves. Mill wheels
	turn, boats rock, bees set off, villagers breathe and look at whoever comes near.

	And things notice the players: flowers and hedges give way, painted things hop.

	A rig is one model. Its groups (see Pen:group in world/lib/Paper) move on their own; the
	rest of the model moves as one piece when it hops, sways or rocks. All parts of a frame
	are moved with a single call.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)

local Alive = {}

Alive.Rigs = {} :: { [Model]: any }

local A, V = CFrame.Angles, Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local IDENTITY = CFrame.identity
local player = Players.LocalPlayer

-- How many parts may be moved in a frame, and how far away things still move
local MOST = { 220, 500, 900 }
local REACH = { 130, 200, 300 }
-- Beyond these distances a thing moves only in every second, every third frame. Nobody can
-- tell, and the same work keeps twice as much land alive.
local SECOND, THIRD = 50, 110

-- What gives way when somebody walks through: how far it bends, how quickly it returns
local SOFT: { [string]: any } = {
	Grass = { Bend = 0.5, Spring = 90, Reach = 2.6 },
	Flower = { Bend = 0.22, Spring = 60, Reach = 3.4 },
	Lily = { Bend = 0.1, Spring = 50, Reach = 4 },
	Hedge = { Bend = 0.08, Spring = 130, Reach = 4.6 },
	Bush = { Bend = 0.1, Spring = 120, Reach = 4 },
	Sheaf = { Bend = 0.14, Spring = 90, Reach = 3.4 },
	Tree = { Bend = 0.04, Spring = 70, Reach = 3.6 },
	SpiralTree = { Bend = 0.05, Spring = 60, Reach = 3.6 },
	Palm = { Bend = 0.06, Spring = 40, Reach = 3.4 },
	Cactus = { Bend = 0.08, Spring = 160, Reach = 3.4 },
	Coral = { Bend = 0.08, Spring = 120, Reach = 3.4 },
	Lamp = { Bend = 0.07, Spring = 110, Reach = 2.6 },
	Umbrella = { Bend = 0.07, Spring = 80, Reach = 3 },
	StarLamp = { Bend = 0.06, Spring = 90, Reach = 2.6 },
	Fence = { Bend = 0.05, Spring = 170, Reach = 3 },
}
local WIND = { Flower = 1, Tree = 0.35, Palm = 0.7, Bunting = 0.5, Umbrella = 0.3, Grass = 1.6, SpiralTree = 0.3 }

local active: { any } = {} -- rigs near enough to move, nearest first
local nextLook = 0
local clock = 0
local beat = 0 -- counts the frames
local moved: { BasePart } = {}
local frames: { CFrame } = {}
local people: { any } = {} -- { Position, Speed } of the players around

--------------------------------------------------------------------------------
-- RIGS
--------------------------------------------------------------------------------
local function build(model: Model, object: any?): any
	local pivot = if object then object.Pivot else model:GetPivot()
	local rig = {
		Model = model,
		Object = object,
		Pivot = pivot,
		Base = pivot, -- where the whole model is right now
		Position = pivot.Position,
		Kind = model.Name,
		Groups = {},
		Parts = {}, -- everything outside the groups
		Offsets = {},
		Energy = if object then (if object.Lit then 1 else 0) else 1,
		Seed = (pivot.X * 0.37 + pivot.Z * 0.61) % 6.28,
		Bend = Vector2.zero,
		Speed = Vector2.zero,
		Still = true,
		Wait = 0, -- time since it was moved last
		Float = model:GetAttribute("Float"),
		Roam = model:GetAttribute("Roam"),
		Animal = model:GetAttribute("Animal"),
		Villager = model:GetAttribute("Villager"),
		Soft = SOFT[model.Name],
		Wind = WIND[model.Name],
		Count = 0,
	}
	local function walk(item: Instance, group: any?)
		for _, child in item:GetChildren() do
			if child:IsA("Model") then
				local hub = child.PrimaryPart
				if hub and hub.Name == "Hub" then
					local base = if group then group.Home else pivot
					local entry = {
						Name = child.Name,
						Parent = group,
						Home = hub.CFrame,
						Rest = base:ToObjectSpace(hub.CFrame),
						Parts = {},
						Offsets = {},
						Axis = child:GetAttribute("Axis") or "Y",
						Rate = child:GetAttribute("Speed") or 1,
						Height = child:GetAttribute("Height") or 1,
						Phase = child:GetAttribute("Phase") or 0,
						Swing = child:GetAttribute("Swing") or 0.5,
						Side = child:GetAttribute("Side") or 1,
						Angle = 0,
						Yaw = 0,
						Pitch = 0,
					}
					table.insert(rig.Groups, entry)
					walk(child, entry)
				else
					walk(child, group)
				end
			elseif child:IsA("BasePart") then
				local holder: any = group or rig
				table.insert(holder.Parts, child)
				table.insert(holder.Offsets, (if group then group.Home else pivot):ToObjectSpace(child.CFrame))
				rig.Count += 1
			end
		end
	end
	walk(model, nil)
	rig.Moves = #rig.Groups > 0 or rig.Float ~= nil or rig.Roam ~= nil
	return rig
end

function Alive.add(model: Model, object: any?)
	if Alive.Rigs[model] or (not object and model:HasTag("Paintable")) then
		return
	end
	local rig = build(model, object)
	if rig.Moves or rig.Soft or object then
		Alive.Rigs[model] = rig
		nextLook = 0
	end
end

function Alive.remove(model: Model)
	local rig = Alive.Rigs[model]
	if rig then
		Alive.Rigs[model] = nil
		local index = table.find(active, rig)
		if index then
			table.remove(active, index)
		end
	end
end

-- Hop! Things do this when they get their colour, or when something lands on them.
function Alive.hop(model: Model, strength: number?)
	local rig = Alive.Rigs[model]
	if rig then
		rig.Hop = { At = clock, Strength = strength or 1 }
		if not table.find(active, rig) then
			table.insert(active, 1, rig)
		end
	end
end

-- "No, not that colour": shakes its head
function Alive.refuse(model: Model)
	local rig = Alive.Rigs[model]
	if rig and rig.Count < 160 then
		rig.No = clock
		if not table.find(active, rig) then
			table.insert(active, 1, rig)
		end
	end
end

-- Pushes a thing so that it sways, `direction` in the world
function Alive.push(model: Model, direction: Vector3, strength: number)
	local rig = Alive.Rigs[model]
	if rig then
		rig.Speed += Vector2.new(direction.X, direction.Z) * strength
		rig.Still = false
	end
end

-- Where a moving group is right now, for anything that wants to hold on to it
function Alive.groupFrame(model: Model, name: string): CFrame?
	local rig = Alive.Rigs[model]
	for _, group in if rig then rig.Groups else {} do
		if group.Name == name then
			return group.Frame or group.Home
		end
	end
	return nil
end

--------------------------------------------------------------------------------
-- MOTIONS. Each returns how a group differs from its place of rest.
--------------------------------------------------------------------------------
local function turnTo(rig: any, group: any, dt: number, wide: number, steep: number): CFrame
	-- Looks at the nearest player within 26 studs, otherwise dreams along
	local goalYaw, goalPitch = sin(clock * 0.3 + rig.Seed) * 0.35, sin(clock * 0.23 + rig.Seed) * 0.06
	local nearest, closest = nil, 26
	for _, person in people do
		local gap = (person.Position - rig.Position).Magnitude
		if gap < closest then
			nearest, closest = person, gap
		end
	end
	if nearest and rig.Energy > 0.5 then
		local offset = (rig.Base or rig.Pivot):PointToObjectSpace(nearest.Position + V(0, 1.5, 0)) - group.Rest.Position
		local yaw = math.atan2(-offset.X, -offset.Z)
		if math.abs(yaw) < 2.2 then
			goalYaw = math.clamp(yaw, -wide, wide)
			goalPitch = math.clamp(math.atan2(offset.Y, math.max(1, V(offset.X, 0, offset.Z).Magnitude)), -steep, steep)
		end
		rig.Seen = (rig.Seen or 0) + dt
	else
		rig.Seen = math.max(0, math.min(rig.Seen or 0, 3) - dt)
	end
	local step = math.min(1, dt * 5)
	group.Yaw += (goalYaw * rig.Energy - group.Yaw) * step
	group.Pitch += (goalPitch * rig.Energy - group.Pitch) * step
	return A(0, group.Yaw, 0) * A(group.Pitch, 0, sin(clock * 1.1 + rig.Seed) * 0.04 * rig.Energy)
end

local MOTIONS: { [string]: (any, any, number) -> CFrame } = {
	Spin = function(rig, group, dt)
		group.Angle = (group.Angle + dt * group.Rate * rig.Energy) % (pi * 2)
		local a = group.Angle
		return if group.Axis == "Z" then A(0, 0, a) elseif group.Axis == "X" then A(a, 0, 0) else A(0, a, 0)
	end,
	Bob = function(rig, group)
		return CFrame.new(0, sin(clock * group.Rate * 2 + rig.Seed) * group.Height * rig.Energy, 0) * A(sin(clock * group.Rate * 1.3) * 0.03 * rig.Energy, 0, sin(clock * group.Rate * 1.7 + 1) * 0.04 * rig.Energy)
	end,
	Flutter = function(rig, group)
		local t, e = clock * group.Rate * 2, rig.Energy
		return CFrame.new(sin(t * 0.7) * 1.4 * e, sin(t * 0.9 + 1) * 1.8 * e, 0) * A(sin(t) * 0.12 * e, sin(t * 0.63) * 0.24 * e, sin(t * 1.31) * 0.16 * e)
	end,
	Swing = function(rig, group)
		return A(sin(clock * 1.7 + group.Phase) * 0.14 * rig.Energy + rig.Bend.Y * 2, 0, sin(clock * 1.3 + group.Phase) * 0.12 * rig.Energy - rig.Bend.X * 2)
	end,
	Roll = function(rig, group)
		local t = clock * 0.9 + group.Phase
		return CFrame.new(0, sin(t) * 0.34 * rig.Energy, cos(t) * group.Swing * rig.Energy)
	end,
	Book = function(rig, group)
		local t = clock + group.Phase
		return CFrame.new(0, sin(t) * 0.5 * rig.Energy, 0) * A(sin(t * 0.8) * 0.16 * rig.Energy, sin(t * 0.5) * 0.4 * rig.Energy, 0)
	end,
	Air = function(rig, group)
		-- Four rings one after the other, each rises from the stove to the top
		local base = group.Phase + 0.125
		local now = (base + clock * 0.17) % 1
		return CFrame.new(0, (now - base) * group.Height, 0) * A(0, clock * 0.8 + group.Phase * 9, 0)
	end,
	Head = function(rig, group, dt)
		return turnTo(rig, group, dt, 1, 0.35)
	end,
	ArmL = function(rig, group)
		local e = rig.Energy
		return if rig.Animal then A(sin(clock * 3 + rig.Seed) * 0.3 * e, 0, 0) else A(sin(clock * 1.2 + rig.Seed) * 0.12 * e, 0, 0.05 * e)
	end,
	ArmR = function(rig, group)
		local e = rig.Energy
		if rig.Animal then
			return A(sin(clock * 3 + rig.Seed + 1.6) * 0.3 * e, 0, 0)
		end
		-- Waves when somebody has just come near
		local seen = rig.Seen or 0
		if seen > 0.2 and seen < 2.2 then
			local up = math.clamp(math.min(seen - 0.2, 2.2 - seen) * 4, 0, 1)
			return A(0, 0, (-2.3 + sin(clock * 11) * 0.3) * up)
		end
		return A(sin(clock * 1.2 + rig.Seed + 2) * 0.12 * e, 0, -0.05 * e)
	end,
	Page = function(rig)
		return CFrame.new(0, sin(clock * 1.6 + rig.Seed) * 0.4, 0) * A(0, clock * 1.1 + rig.Seed, sin(clock * 1.2) * 0.1)
	end,
}

local BEATS = { bee = 34, butterfly = 9, crane = 5 }
local function wing(rig, group)
	local beat = BEATS[rig.Animal] or 8
	local wide = if rig.Animal == "bee" then 0.5 else 0.8
	return A(0, 0, group.Side * (sin(clock * beat + rig.Seed) * wide * rig.Energy + 0.1))
end
MOTIONS.WingL = wing
MOTIONS.WingR = wing

-- Animals with wings circle around the place where they slept
MOTIONS.Flight = function(rig, group, dt)
	local wide = (rig.Roam or 6) * rig.Energy
	group.Angle += dt * (if rig.Animal == "bee" then 0.9 elseif rig.Animal == "crane" then 0.42 else 0.6)
	local t = group.Angle + rig.Seed
	local at = V(sin(t) * wide, sin(t * 2.3) * 0.9 * rig.Energy + wide * 0.16, sin(t * 2) * wide * 0.5)
	local ahead = V(cos(t), 0, cos(t * 2)) * wide
	if wide < 0.5 then
		return CFrame.new(at)
	end
	local goal = math.atan2(-ahead.X, -ahead.Z)
	local turn = (goal - group.Yaw + pi) % (pi * 2) - pi
	group.Yaw += turn * math.min(1, dt * 6)
	return CFrame.new(at) * A(0, group.Yaw, math.clamp(turn, -0.5, 0.5))
end

--------------------------------------------------------------------------------
-- THE MODEL AS A WHOLE
--------------------------------------------------------------------------------
-- A crawling animal: its way over the ground around its home
local function crawl(rig: any, dt: number): CFrame
	local wide = math.min(rig.Roam or 0, 7) * rig.Energy
	if wide < 0.3 then
		return IDENTITY
	end
	local pace = if rig.Animal == "crab" then 0.5 else 0.11
	-- Stops now and then to think
	rig.Way = (rig.Way or 0) + dt * pace * math.max(0, sin(clock * 0.5 + rig.Seed) + 0.4)
	local t = rig.Way
	local at = V(sin(t) * wide, 0, (1 - cos(t)) * wide * 0.6)
	local yaw = math.atan2(-cos(t) * wide, -sin(t) * wide * 0.6)
	if rig.Animal == "crab" then
		yaw += pi / 2 -- crabs walk sideways
	end
	return CFrame.new(at) * A(0, yaw, 0) * CFrame.new(0, math.abs(sin(t * (if rig.Animal == "crab" then 24 else 30))) * 0.08, 0)
end

local function whole(rig: any, dt: number): CFrame
	local frame = IDENTITY
	if rig.Float and rig.Energy > 0 then
		local t, e = clock * 0.9 + rig.Float, rig.Energy
		frame = CFrame.new(0, sin(t) * 0.32 * e, 0) * A(sin(t * 0.8) * 0.045 * e, 0, cos(t * 0.67) * 0.07 * e)
	elseif rig.Roam and (rig.Animal == "snail" or rig.Animal == "crab") then
		frame = crawl(rig, dt)
	end
	local hop = rig.Hop
	if hop then
		local t = clock - hop.At
		if t > 0.9 then
			rig.Hop = nil
		else
			local up = if t < 0.34 then sin(t / 0.34 * pi) * 0.9 else math.max(0, sin((t - 0.34) / 0.2 * pi)) * 0.22 * (if t < 0.54 then 1 else 0)
			local calm = (1 - t / 0.9) ^ 2
			frame *= CFrame.new(0, up * hop.Strength, 0) * A(sin(t * 17) * 0.05 * calm * hop.Strength, 0, sin(t * 14 + rig.Seed) * 0.06 * calm * hop.Strength)
		end
	end
	if rig.No then
		local t = (clock - rig.No) / 0.5
		if t >= 1 then
			rig.No = nil
		else
			frame *= A(0, sin(t * 19) * 0.12 * (1 - t), 0)
		end
	end
	local bend = rig.Bend
	if bend ~= Vector2.zero then
		-- Bends away around its foot, in the directions of the world
		local turned = rig.Pivot:VectorToObjectSpace(V(bend.X, 0, bend.Y))
		frame *= A(turned.Z, 0, -turned.X)
	end
	return frame
end

-- A spring pulls a bent thing back upright, past the middle and back
local function sway(rig: any, dt: number)
	local goal = Vector2.zero
	if rig.Wind and rig.Energy > 0 and rig.Near then
		local w = rig.Wind * 0.022 * rig.Energy
		goal = Vector2.new(sin(clock * 1.1 + rig.Seed) * w + w * 0.6, sin(clock * 0.83 + rig.Seed * 2) * w * 0.6)
	elseif rig.Still then
		return
	end
	local pull = if rig.Soft then rig.Soft.Spring else 90
	rig.Speed += ((goal - rig.Bend) * pull - rig.Speed * 6) * dt
	rig.Bend += rig.Speed * dt
	local most = if rig.Soft then rig.Soft.Bend * 1.6 else 0.12
	if rig.Bend.Magnitude > most then
		rig.Bend = rig.Bend.Unit * most
	end
	if goal == Vector2.zero and rig.Bend.Magnitude < 0.002 and rig.Speed.Magnitude < 0.02 then
		rig.Bend, rig.Speed, rig.Still = Vector2.zero, Vector2.zero, true
	else
		rig.Still = false
	end
end

local function place(parts: { BasePart }, offsets: { CFrame }, base: CFrame)
	local count = #moved
	for index, part in parts do
		moved[count + index] = part
		frames[count + index] = base * offsets[index]
	end
end

local function animate(rig: any, dt: number)
	local goal = if rig.Object then (if rig.Object.Lit then 1 else 0) else 1
	rig.Energy += math.clamp(goal - rig.Energy, -dt * 0.9, dt * 0.7)
	sway(rig, dt)
	local base = rig.Pivot * whole(rig, dt)
	local shifted = base ~= rig.Base
	if shifted then
		rig.Base = base
		place(rig.Parts, rig.Offsets, base)
	end
	if #rig.Groups > 0 and (shifted or rig.Energy > 0 or not rig.Rested) then
		rig.Rested = rig.Energy <= 0
		for _, group in rig.Groups do
			local motion = MOTIONS[group.Name]
			local parent = if group.Parent then group.Parent.Frame else base
			local frame = parent * group.Rest
			if motion then
				frame *= motion(rig, group, dt)
			end
			group.Frame = frame
			if #group.Parts > 0 then
				place(group.Parts, group.Offsets, frame)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- WHO IS NEAR
--------------------------------------------------------------------------------
local function look()
	local camera = Workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local quality = Client.Settings.Quality
	local reach = REACH[quality]
	local list = {}
	for _, rig in Alive.Rigs do
		local gap = (rig.Position - eye).Magnitude
		-- Large things are seen from further away
		rig.Gap = gap - math.min(rig.Count, 120) * 0.5
		rig.Near = gap < 70
		if rig.Gap < reach or rig.Hop then
			table.insert(list, rig)
		end
	end
	table.sort(list, function(a, b)
		return a.Gap < b.Gap
	end)
	active = list
end

local function crowd()
	table.clear(people)
	local camera = Workspace.CurrentCamera.CFrame.Position
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - camera).Magnitude < 160 then
			table.insert(people, { Position = root.Position, Velocity = root.AssemblyLinearVelocity, Own = other == player })
		end
	end
end

-- Whoever walks through something soft bends it
local function brushPast(dt: number)
	for _, rig in active do
		local soft = rig.Soft
		if not soft or not rig.Near then
			continue
		end
		for _, person in people do
			local offset = person.Position - rig.Position
			if math.abs(offset.Y) > 9 then
				continue
			end
			local flat = Vector2.new(offset.X, offset.Z)
			local gap = flat.Magnitude
			local speed = V(person.Velocity.X, 0, person.Velocity.Z).Magnitude
			if gap < soft.Reach and speed > 3 then
				local away = if gap > 0.1 then -flat / gap else Vector2.xAxis
				rig.Speed += away * soft.Bend * soft.Spring * (1 - gap / soft.Reach) * dt * math.min(2, speed / 14) * 1.4
				rig.Still = false
				if person.Own and clock - (rig.Rustled or -9) > 1.2 then
					rig.Rustled = clock
					Client.Sounds.play("Rustle", rig.Position)
				end
			end
		end
	end
end

function Alive.Start()
	for _, root in { Workspace.Buildings, Workspace.Environment, Workspace.InteractiveObjects } do
		local function look(item: Instance)
			if item:IsA("Model") and item.Parent and item.Parent.Parent == root and not item:HasTag("Sun") and not item:HasTag("SkyCloud") and not item:HasTag("RainbowBand") then
				Alive.add(item, nil)
			end
		end
		for _, folder in root:GetChildren() do
			for _, item in folder:GetChildren() do
				look(item)
			end
		end
		root.DescendantAdded:Connect(function(item)
			if item:IsA("Model") and item.Parent and item.Parent.Parent == root then
				-- Its parts arrive in the same moment; wait until they are all there
				task.delay(0.3, look, item)
			end
		end)
		root.DescendantRemoving:Connect(function(item)
			if Alive.Rigs[item] then
				Alive.remove(item)
			end
		end)
	end
	Client.Canvas.Finished:Connect(function(object)
		local half = object.Box.Half
		local large = math.max(half.X, half.Z)
		if object.Fn ~= "Grow" and object.Fn ~= "Stream" and object.Fn ~= "Rush" and not Client.Movement.standsOn(object) then
			Alive.hop(object.Model, if large > 14 then 0.5 else 1)
		end
	end)
end

function Alive.Update(dt: number)
	clock += dt
	nextLook -= dt
	if nextLook <= 0 then
		nextLook = 0.5
		look()
	end
	crowd()
	brushPast(dt)
	table.clear(moved)
	table.clear(frames)
	local most = MOST[Client.Settings.Quality]
	beat += 1
	for index, rig in active do
		if #moved > most and not rig.Hop then
			break
		end
		rig.Wait += dt
		local every = if rig.Hop or rig.Gap < SECOND then 1 elseif rig.Gap < THIRD then 2 else 3
		if (beat + index) % every == 0 then
			animate(rig, math.min(rig.Wait, 0.1))
			rig.Wait = 0
		end
	end
	if #moved > 0 then
		Workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Alive
