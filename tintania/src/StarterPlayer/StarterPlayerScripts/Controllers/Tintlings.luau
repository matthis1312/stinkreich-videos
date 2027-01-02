--!nonstrict
--[[
	Tintlings
	The little creature behind every player. On the ground it hops along in the player's own
	footsteps, so it never walks through a wall, and sits down beside somebody who stops. As
	soon as the player leaves the ground it jumps on their shoulder and holds tight.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Config = require(ReplicatedStorage.Configurations.Tintlings)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Puppet = require(ReplicatedStorage.Modules.Puppet)

local Tintlings = {}

Tintlings.All = {} :: { [Player]: any }

local A, V = CFrame.Angles, Vector3.new
local sin, abs, pi = math.sin, math.abs, math.pi
local REACH = { 90, 150, 220 }
local BEHIND = 4.4 -- studs along the path of the player
local SIZE = 0.92

local own = Players.LocalPlayer
local folder: Folder
local clock = 0
local parade: { any } = {} -- new ones that are being celebrated
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include

local function soft(part: BasePart): boolean
	return part.Name ~= "Ink" and part.Name ~= "Always"
end

local function lids(puppet: any): { any }
	local list = {}
	for _, part in puppet.Named.Ink or {} do
		if abs(part.Size.Y - 0.42) < 0.01 then
			table.insert(list, part)
		end
	end
	return list
end

local function feet(character: Model, root: BasePart): Vector3
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local low = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	return root.Position - V(0, low, 0)
end

local function drop(player: Player)
	local pet = Tintlings.All[player]
	if pet then
		Tintlings.All[player] = nil
		pet.Puppet:Destroy()
	end
end

local function adopt(player: Player, id: string, at: Vector3)
	drop(player)
	local asset = ReplicatedStorage.SharedAssets.Tintling:FindFirstChild(id)
	if not asset then
		return
	end
	local puppet = Puppet.new(asset, folder, soft)
	puppet.Scale = SIZE
	Tintlings.All[player] = {
		Id = id,
		Puppet = puppet,
		Lids = lids(puppet),
		Position = at,
		Path = {},
		Yaw = 0,
		Hop = 0,
		Seed = math.random() * 6,
		Ride = 0,
		Idle = 0,
		Fresh = clock,
	}
end

--------------------------------------------------------------------------------
-- FOLLOWING
--------------------------------------------------------------------------------
-- The point of the player's path that lies a few studs back
local function trail(pet: any, at: Vector3): Vector3
	local path = pet.Path
	local last = path[#path]
	if not last or (last - at).Magnitude > 0.7 then
		if last and (last - at).Magnitude > 24 then
			table.clear(path) -- travelled by map
		end
		table.insert(path, at)
		if #path > 24 then
			table.remove(path, 1)
		end
	end
	local rest, from = BEHIND, at
	for index = #path, 1, -1 do
		local point = path[index]
		local gap = (from - point).Magnitude
		if gap >= rest then
			return from:Lerp(point, rest / gap)
		end
		rest -= gap
		from = point
	end
	return from
end

-- A place at the side of somebody who stands still, where it can be seen and the ground is
-- level; nil if there is none
local function beside(player: Player, root: BasePart, low: Vector3): Vector3?
	local right = if player == own then Workspace.CurrentCamera.CFrame.RightVector else root.CFrame.RightVector
	local level = right * V(1, 0, 1)
	if level.Magnitude < 0.1 then
		return nil
	end
	local hit = Workspace:Raycast(low - level.Unit * 2.8 + V(0, 2.5, 0), V(0, -3.5, 0), ground)
	return if hit and hit.Normal.Y > 0.9 then hit.Position else nil
end

local function follow(player: Player, pet: any, character: Model, root: BasePart, dt: number)
	local low = feet(character, root)
	local velocity = root.AssemblyLinearVelocity
	local flying
	if player == own then
		flying = Client.Movement.Mode ~= "Walk"
	else
		flying = abs(velocity.Y) > 9
	end
	pet.Ride = math.clamp(pet.Ride + (if flying then dt * 5 else -dt * 3.4), 0, 1)
	local goal = trail(pet, low)
	if flying or velocity.Magnitude > 2 then
		pet.Still, pet.Seat = 0, nil
	else
		local before = pet.Still or 0
		pet.Still = before + dt
		if before < 0.5 and pet.Still >= 0.5 then
			pet.Seat = beside(player, root, low)
		end
		goal = pet.Seat or goal
	end
	local before = pet.Position
	local gap = goal - before
	if gap.Magnitude > 60 then
		before, gap = goal, Vector3.zero
	end
	local position = before + gap * math.min(1, dt * 7)
	local speed = (position - before).Magnitude / math.max(dt, 0.001)
	pet.Position = position
	local hopping = speed > 1.6
	pet.Hop = if hopping then pet.Hop + dt * math.clamp(speed * 0.55, 5, 15) else pet.Hop
	local lift, tall, wide = 0, 1, 1
	local looks = velocity * V(1, 0, 1)
	if hopping then
		pet.Idle = 0
		local wave = abs(sin(pet.Hop))
		lift = wave * 0.9
		tall = 0.86 + wave * 0.26
		looks = gap * V(1, 0, 1)
	else
		pet.Idle += dt
		tall = 1 + sin(clock * 3 + pet.Seed) * 0.035
		looks = (root.Position - position) * V(1, 0, 1)
		-- One that knows where colour is missing points there
		if player == own and Config.List[pet.Id].Perk == "Guide" and pet.Idle > 1.2 then
			pet.Look = (pet.Look or 0) - dt
			if pet.Look <= 0 then
				pet.Look = 0.5
				local thing, far = Client.Canvas.nearest(root.Position, function(object)
					return not object.Done
				end)
				pet.Grey = if thing and far < 70 then thing else nil
			end
			if pet.Grey then
				looks = (pet.Grey.Position - position) * V(1, 0, 1)
				lift = abs(sin(clock * 5)) * 0.8 * (if clock % 3 < 1.3 then 1 else 0)
			end
		end
	end
	if looks.Magnitude > 0.2 then
		local yaw = math.atan2(-looks.X, -looks.Z)
		pet.Yaw += ((yaw - pet.Yaw + pi) % (pi * 2) - pi) * math.min(1, dt * 9)
	end
	local frame = CFrame.new(position + V(0, lift, 0)) * A(0, pet.Yaw, 0)
	if pet.Ride > 0 then
		-- On the shoulder, clinging
		local seat = root.CFrame * CFrame.new(-1.5, 0.95, 0.35) * A(0.1, 0.25, sin(clock * 9) * 0.06)
		local share = pet.Ride * pet.Ride * (3 - 2 * pet.Ride)
		frame = frame:Lerp(seat, share) + V(0, sin(share * pi) * 2, 0)
		wide = 1 + 0.06 * share
	end
	local blink = (clock + pet.Seed) % 3.7 < 0.13
	if blink ~= pet.Blink then
		pet.Blink = blink
		for _, part in pet.Lids do
			part.Size = if blink then V(part.Size.X, 0.07, part.Size.Z) else V(part.Size.X, 0.42, part.Size.Z)
		end
		pet.Puppet.Scaled = nil -- sizes have to be written again
	end
	pet.Puppet:Place(frame, nil, V(wide / math.sqrt(tall), tall, wide / math.sqrt(tall)))
end

--------------------------------------------------------------------------------
-- A NEW ONE
--------------------------------------------------------------------------------
-- It slips out, turns once for everybody to see, and hops to its painter
function Tintlings.celebrate(id: string, at: Vector3)
	local asset = ReplicatedStorage.SharedAssets.Tintling:FindFirstChild(id)
	if not asset then
		return
	end
	local puppet = Puppet.new(asset, folder, soft)
	table.insert(parade, { Puppet = puppet, From = at, Start = clock, Color = Config.List[id].Look.Body })
	Client.Fx.burst(at + V(0, 3, 0), { Config.List[id].Look.Body, Color3.new(1, 1, 1), Hues.List.Yellow.Main }, 30, 22)
end

local function celebrate()
	for index = #parade, 1, -1 do
		local entry = parade[index]
		local age = clock - entry.Start
		local home = Client.Movement.position()
		if age > 4 then
			Client.Fx.burst(home + V(0, 2, 0), { entry.Color, Color3.new(1, 1, 1) }, 14, 12)
			entry.Puppet:Destroy()
			table.remove(parade, index)
			continue
		end
		local up = entry.From + V(0, 7, 0)
		local rise = math.clamp(age / 0.8, 0, 1)
		local position = entry.From:Lerp(up, 1 - (1 - rise) ^ 3)
		if age > 3 then
			local share = age - 3
			position = up:Lerp(home + V(0, 1, 0), share * share) + V(0, sin(share * pi) * 5, 0)
		end
		entry.Puppet.Scale = (1 + sin(math.min(1, age / 3) * pi) * 0.8) * math.min(1, age * 3 + 0.2)
		entry.Puppet:Place(CFrame.new(position) * A(0, age * 5, sin(age * 8) * 0.1), nil, nil)
	end
end

function Tintlings.Init()
	folder = Instance.new("Folder")
	folder.Name = "Tintlings"
	folder.Parent = Workspace
	ground.FilterDescendantsInstances = { Workspace.Map, Workspace.Buildings, Workspace.InteractiveObjects }
	Players.PlayerRemoving:Connect(drop)
	Net.on("Notice", function(kind: string, details: any)
		if kind == "Tintling" then
			Tintlings.celebrate(details.Id, details.At or Client.Movement.position() + V(0, 2, 0))
		end
	end)
end

function Tintlings.Update(dt: number)
	clock += dt
	local eye = Workspace.CurrentCamera.CFrame.Position
	local reach = REACH[Client.Settings.Quality]
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local id = player:GetAttribute("Companion")
		if not root or not id or (root.Position - eye).Magnitude > reach then
			drop(player)
			continue
		end
		local pet = Tintlings.All[player]
		if not pet or pet.Id ~= id then
			adopt(player, id, feet(character, root))
			pet = Tintlings.All[player]
		end
		if pet then
			follow(player, pet, character, root, dt)
		end
	end
	celebrate()
	Puppet.flush()
end

return Tintlings
