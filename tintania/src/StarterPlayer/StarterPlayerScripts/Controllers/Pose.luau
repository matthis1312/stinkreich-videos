--!nonstrict
--[[
	Pose
	Puts the brush into the right hand of every character, the parasol into the left one
	and the hat on the head, and moves the arms: holding the brush, throwing paint, hanging
	under the parasol, sitting on a stream.

	What somebody wears stands in the attributes of the player (see PlayerManager).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)

local Pose = {}

Pose.Outfits = {} :: { [Player]: any }

local A, V = CFrame.Angles, Vector3.new
local sin, pi = math.sin, math.pi
local KINDS = { "Brush", "Parasol", "Hat" }
local REACH = { 110, 170, 260 }
local STRIKE = 0.36 -- seconds

-- In the hand the handle points forward; the parasol points away from the shoulder
local GRIPS = {
	Brush = CFrame.new(0, -0.12, 0) * A(-pi / 2, 0, 0),
	Parasol = CFrame.new(0, -0.15, 0) * A(pi, 0, 0),
}

local own = Players.LocalPlayer
local folder: Folder
local clock = 0

--------------------------------------------------------------------------------
-- DRESSING
--------------------------------------------------------------------------------
local function joint(character: Model, name: string): any
	for _, item in character:GetDescendants() do
		if item.Name == name and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
			return item
		end
	end
	return nil
end

local function take(outfit: any, kind: string)
	local item = outfit[kind]
	if item then
		outfit[kind] = nil
		item.Model:Destroy()
	end
	if kind == "Hat" and outfit.Hidden then
		for handle, clear in outfit.Hidden do
			handle.Transparency = clear
		end
		outfit.Hidden = nil
	end
end

-- Welds a copy of a model to a part of the body
local function wear(outfit: any, kind: string, id: string)
	local asset = ReplicatedStorage.SharedAssets[kind]:FindFirstChild(id)
	local holder = if kind == "Brush" then outfit.Right elseif kind == "Parasol" then outfit.Left else outfit.Head
	if not asset or not holder then
		return
	end
	local model = asset:Clone()
	local root = model.PrimaryPart
	local item = { Id = id, Model = model, Parts = {}, Tips = {} }
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			part.Massless = true
			if part ~= root then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = root, part
				weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
				table.insert(item.Parts, { Part = part, Weld = weld, Rest = weld.C0, Size = part.Size, Stick = part.Size.X > 2 })
				if part.Name == "Tip" then
					table.insert(item.Tips, part)
				end
			end
		end
	end
	local grip = GRIPS[kind]
	if kind == "Hat" then
		local top = holder:FindFirstChild("HatAttachment")
		grip = CFrame.new(0, (if top then top.Position.Y else holder.Size.Y / 2) - 0.12, 0)
		-- Two hats on one head look silly
		outfit.Hidden = {}
		for _, accessory in outfit.Character:GetChildren() do
			if accessory:IsA("Accessory") and accessory.AccessoryType == Enum.AccessoryType.Hat then
				local handle = accessory:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") then
					outfit.Hidden[handle] = handle.Transparency
					handle.Transparency = 1
				end
			end
		end
	end
	local hold = Instance.new("Weld")
	hold.Name = "Hold"
	hold.Part0, hold.Part1 = holder, root
	hold.C0 = grip
	root.CFrame = holder.CFrame * grip
	hold.Parent = root
	item.Point = root:FindFirstChild(if kind == "Brush" then "Tip" else "Top")
	outfit[kind] = item
	model.Parent = folder
	if kind == "Parasol" then
		outfit.Open = -1
	end
end

local function undress(player: Player)
	local outfit = Pose.Outfits[player]
	if outfit then
		for _, kind in KINDS do
			take(outfit, kind)
		end
		Pose.Outfits[player] = nil
	end
end

local function dress(player: Player, character: Model): any
	undress(player)
	local right = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local left = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	local head, root = character:FindFirstChild("Head"), character:FindFirstChild("HumanoidRootPart")
	if not right or not left or not head or not root then
		return nil
	end
	local outfit = {
		Player = player,
		Character = character,
		Right = right,
		Left = left,
		Head = head,
		Root = root,
		Joints = {},
		Turned = {}, -- by joint: the last frame in which it was moved here
		Written = {}, -- and how
		Strike = -9,
		Base = "Red",
		Glide = 0,
		Sit = 0,
		Soar = 0,
		Slow = 0,
		Open = -1,
	}
	for _, name in { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee" } do
		outfit.Joints[name] = joint(character, name)
	end
	Pose.Outfits[player] = outfit
	return outfit
end

--------------------------------------------------------------------------------
-- WHAT OTHERS ASK FOR
--------------------------------------------------------------------------------
-- Where the splash leaves the brush
function Pose.tip(player: Player): Vector3
	local outfit = Pose.Outfits[player]
	local brush = outfit and outfit.Brush
	if brush and brush.Point then
		return brush.Point.WorldPosition
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root then (root.CFrame * CFrame.new(1.4, 1, -1.4)).Position else Vector3.zero
end

local function tint(outfit: any)
	local brush = outfit.Brush
	if brush then
		for _, part in brush.Tips do
			part.Color = Hues.List[outfit.Base].Main
		end
	end
end

function Pose.dip(player: Player, base: string)
	local outfit = Pose.Outfits[player]
	if outfit and outfit.Base ~= base then
		outfit.Base = base
		tint(outfit)
	end
end

-- Throws paint: a short swing back and a quick one forward
function Pose.strike(player: Player, base: string)
	local outfit = Pose.Outfits[player]
	if outfit then
		outfit.Strike = clock
		Pose.dip(player, base)
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
-- The parasol unfolds from a stick
local function unfold(outfit: any, goal: number)
	local item = outfit.Parasol
	if not item or outfit.Open == goal then
		return
	end
	outfit.Open = goal
	local wide = math.max(goal, 0.04)
	for _, entry in item.Parts do
		entry.Part.Transparency = if goal <= 0 then 1 else 0
		if goal > 0 and not entry.Stick then
			local at = entry.Rest.Position
			entry.Weld.C0 = entry.Rest.Rotation + V(at.X * wide, at.Y - (1 - wide) * 0.9, at.Z * wide)
			entry.Part.Size = V(entry.Size.X, entry.Size.Y * wide, entry.Size.Z * wide)
		end
	end
end

local function guess(outfit: any, dt: number): (boolean, boolean, boolean)
	if outfit.Player == own then
		local mode = Client.Movement.Mode
		return mode == "Glide", mode == "Ride", mode == "Fly"
	end
	local velocity = outfit.Root.AssemblyLinearVelocity
	local position = outfit.Root.Position
	local slow = velocity.Y < -6 and velocity.Y > -14
	local lifted = velocity.Y > 6 and velocity.Y < 32 and Client.Movement.isLifted(position)
	outfit.Slow = if slow or lifted then outfit.Slow + dt else 0
	local sits = velocity.Magnitude > 24 and Client.Movement.isStream(position)
	return outfit.Slow > 0.25 and not sits, sits, false
end

function Pose.Update(dt: number)
	clock += dt
	local eye = Workspace.CurrentCamera.CFrame.Position
	local reach = REACH[Client.Settings.Quality]
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local outfit = Pose.Outfits[player]
		if not root or not character:IsDescendantOf(Workspace) or (root.Position - eye).Magnitude > reach then
			undress(player)
			continue
		end
		if not outfit or outfit.Character ~= character or outfit.Root ~= root or not outfit.Right.Parent or not outfit.Left.Parent then
			outfit = dress(player, character)
			if not outfit then
				continue
			end
		end
		for _, kind in KINDS do
			local id = player:GetAttribute(kind) or ""
			local item = outfit[kind]
			if (if item then item.Id else "") ~= id then
				take(outfit, kind)
				if id ~= "" then
					wear(outfit, kind, id)
					tint(outfit)
				end
			end
		end
		local glides, sits, soars = guess(outfit, dt)
		local before = outfit.Glide
		outfit.Glide = math.clamp(before + (if glides then dt * 7 else -dt * 5), 0, 1)
		outfit.Sit = math.clamp(outfit.Sit + (if sits then dt * 7 else -dt * 5), 0, 1)
		outfit.Soar = math.clamp(outfit.Soar + (if soars then dt * 5 else -dt * 4), 0, 1)
		if glides and before == 0 then
			Client.Sounds.play("Parasol", root.Position)
		end
		local share = outfit.Glide
		unfold(outfit, if share <= 0 then 0 elseif share >= 1 then 1 else share + sin(share * pi) * 0.25)
	end
end

local round = 0
local function turn(outfit: any, name: string, goal: CFrame, weight: number)
	local item = outfit.Joints[name]
	if item and weight > 0 then
		local frame = item.Transform:Lerp(goal, math.min(weight, 1))
		item.Transform = frame
		outfit.Turned[name], outfit.Written[name] = round, frame
	end
end

-- A limb that nobody moves any more must not stay where it was, even if no animation of the
-- engine takes it over
local function release(outfit: any)
	for name, last in outfit.Turned do
		if last ~= round then
			outfit.Turned[name] = nil
			local item = outfit.Joints[name]
			if item.Transform == outfit.Written[name] then
				item.Transform = CFrame.identity
			end
		end
	end
end

-- After the animations of the engine have been applied
function Pose.Simulate()
	round += 1
	for _, outfit in Pose.Outfits do
		if not outfit.Root.Parent then
			continue
		end
		local glide, sit, soar = outfit.Glide, outfit.Sit, outfit.Soar
		-- Brush arm
		local t = clock - outfit.Strike
		local lift, bend, weight = 0.35, 1.15, 0.72
		if t < STRIKE then
			weight = 1
			if t < 0.08 then
				lift, bend = 0.35 + t / 0.08 * 2, 1.15
			elseif t < 0.2 then
				local share = (t - 0.08) / 0.12
				lift, bend = 2.35 - share * 1.35, 1.15 - share
			else
				local share = (t - 0.2) / (STRIKE - 0.2)
				lift, bend = 1 - share * 0.65, 0.15 + share
			end
		end
		if soar > 0 and t >= STRIKE then
			lift, bend, weight = 2.7, 0.2, soar
		end
		turn(outfit, "RightShoulder", A(lift, 0, 0.1), weight)
		turn(outfit, "RightElbow", A(bend, 0, 0), weight)
		-- Parasol arm
		if glide > 0 then
			turn(outfit, "LeftShoulder", A(2.95, 0, sin(clock * 2.4) * 0.06), glide)
			turn(outfit, "LeftElbow", A(0.14, 0, 0), glide)
			for index, name in { "RightHip", "LeftHip" } do
				turn(outfit, name, A(0.12 + sin(clock * 2.6 + index * 2) * 0.2, 0, 0), glide * 0.9)
			end
			turn(outfit, "RightKnee", A(-0.3, 0, 0), glide * 0.9)
			turn(outfit, "LeftKnee", A(-0.5, 0, 0), glide * 0.9)
		end
		if soar > 0 then
			turn(outfit, "LeftShoulder", A(2.7, 0, 0), soar)
			turn(outfit, "RightHip", A(-0.25 + sin(clock * 9) * 0.2, 0, 0), soar)
			turn(outfit, "LeftHip", A(-0.25 - sin(clock * 9) * 0.2, 0, 0), soar)
		end
		if sit > 0 then
			turn(outfit, "RightHip", A(1.45, 0, 0.12), sit)
			turn(outfit, "LeftHip", A(1.45, 0, -0.12), sit)
			turn(outfit, "RightKnee", A(-0.4, 0, 0), sit)
			turn(outfit, "LeftKnee", A(-0.4, 0, 0), sit)
			turn(outfit, "LeftShoulder", A(2.5 + sin(clock * 7) * 0.2, 0, -0.3), sit)
			if t >= STRIKE then
				turn(outfit, "RightShoulder", A(2.5 - sin(clock * 7) * 0.2, 0, 0.3), sit)
			end
		end
		release(outfit)
	end
end

function Pose.Init()
	folder = Instance.new("Folder")
	folder.Name = "Gear"
	folder.Parent = Workspace
	Players.PlayerRemoving:Connect(undress)
end

return Pose
