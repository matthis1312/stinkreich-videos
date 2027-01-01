--!nonstrict
--[[
	GreatBlot
	The giant out of the inkwell, as everybody sees it: how it rises, hops, laughs, makes
	ink rain and stamps its rings. What it wants stands on its belly, in a colour and as the
	signs of what has to be mixed.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Puppet = require(ReplicatedStorage.Modules.Puppet)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Signal = require(ReplicatedStorage.Modules.Signal)

local GreatBlot = {}

GreatBlot.Mode = "Sleep"
GreatBlot.Changed = Signal.new() -- (mode)
GreatBlot.Hit = Signal.new() -- (base, left)
GreatBlot.Left = {} :: { [string]: number }
GreatBlot.Hue = nil :: string?
GreatBlot.Round = nil :: number?
GreatBlot.Rounds = 3
GreatBlot.Total = 1
GreatBlot.Until = 0

local A, V = CFrame.Angles, Vector3.new
local sin, abs, pi = math.sin, math.abs, math.pi
local HOME = V(0, 10, 0)
local INK = Hues.Ink
local BONES = { Skin = true }

local asset: Model
local folder: Instance
local state: any = nil
local puppet: any = nil
local clock, since, tickled, laughed, sneezed = 0, 0, -9, -9, -9
local yaw = pi
local mark: Color3 = Hues.Paper
local colour = 0 -- how much of it is colour instead of ink
local rings: { any } = {}
local bubble = 0
local dirty = true

local function read()
	dirty = false
	local mode = state:GetAttribute("Mode") or "Sleep"
	local round = state:GetAttribute("Round")
	for _, base in Hues.Base do
		local left = state:GetAttribute(base)
		local before = GreatBlot.Left[base]
		GreatBlot.Left[base] = left
		if mode == "Fight" and before and left and left < before then
			tickled = clock
			GreatBlot.Hit:Fire(base, left)
		end
	end
	if round ~= GreatBlot.Round and mode == "Fight" then
		if GreatBlot.Round and round and round > 1 then
			laughed = clock
			Client.Sounds.play("Laugh", HOME + V(0, 16, 0))
			Client.Fx.burst(HOME + V(0, 24, 0), { Hues.List[GreatBlot.Hue or "Red"].Main, Hues.List[GreatBlot.Hue or "Red"].Light }, 40, 34)
			Client.Movement.shake(0.5)
		end
		GreatBlot.Round = round
	end
	GreatBlot.Rounds = state:GetAttribute("Rounds") or 3
	GreatBlot.Total = state:GetAttribute("Total") or 1
	GreatBlot.Hue = state:GetAttribute("Hue")
	GreatBlot.Until = state:GetAttribute("Until") or 0
	if mode ~= GreatBlot.Mode then
		GreatBlot.Mode, since = mode, clock
		if mode == "Fight" then
			Client.Sounds.play("Rise", HOME)
			Client.Fx.burst(HOME + V(0, 6, 0), { INK, Color3.fromRGB(128, 118, 168) }, 50, 40)
			Client.Movement.shake(1)
		elseif mode == "Sleep" then
			GreatBlot.Round = nil
		end
		GreatBlot.Changed:Fire(mode)
	end
end

function GreatBlot.active(): boolean
	return GreatBlot.Mode == "Fight"
end

-- How much of the current colour has landed, 0 to 1, and of the whole fight
function GreatBlot.progress(): (number, number)
	local left = 0
	for _, base in Hues.Base do
		left += GreatBlot.Left[base] or 0
	end
	local share = 1 - left / math.max(GreatBlot.Total or 1, 1)
	return share, ((GreatBlot.Round or 1) - 1 + share) / math.max(GreatBlot.Rounds or 1, 1)
end

function GreatBlot.target(): any
	if GreatBlot.Mode ~= "Fight" or not puppet then
		return nil
	end
	return { Id = "GreatBlot", Position = puppet:Point("Mark"), Radius = 12, Great = true }
end

--------------------------------------------------------------------------------
-- RINGS OF INK
--------------------------------------------------------------------------------
local function ring(details: any)
	local wave = { At = details.At, Speed = details.Speed, Reach = details.Reach, Parts = {} }
	sneezed = clock
	for index = 1, 40 do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = if index % 2 == 0 then INK else INK:Lerp(Color3.fromRGB(128, 118, 168), 0.4)
		part.Transparency = 1
		part.Name = "Wave"
		part.Parent = folder
		wave.Parts[index] = part
	end
	table.insert(rings, wave)
end

local function runRings(now: number)
	for index = #rings, 1, -1 do
		local wave = rings[index]
		local radius = (now - wave.At) * wave.Speed
		if radius > wave.Reach or GreatBlot.Mode ~= "Fight" then
			for _, part in wave.Parts do
				part:Destroy()
			end
			table.remove(rings, index)
			continue
		end
		if radius < 6 then
			continue
		end
		if not wave.Heard then
			wave.Heard = true
			Client.Sounds.play("Stamp", HOME)
			Client.Movement.shake(0.6)
		end
		local count = #wave.Parts
		local long = 2 * pi * radius / count * 1.16
		local high = Rules.GreatBlot.Ring.Height * (0.7 + 0.3 * sin(radius * 0.4)) * math.min(1, (wave.Reach - radius) / 10)
		local parts, frames = {}, {}
		for step, part in wave.Parts do
			local angle = step / count * pi * 2
			local lift = high * (0.8 + 0.2 * sin(step * 2.3 + radius * 0.3))
			part.Size = V(long, math.max(lift, 0.1), 1.6)
			part.Transparency = 0
			parts[step] = part
			frames[step] = CFrame.new(HOME) * A(0, angle, 0) * CFrame.new(0, lift / 2, radius) * A(0.3, 0, 0)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

--------------------------------------------------------------------------------
-- THE GIANT
--------------------------------------------------------------------------------
local function remove()
	if puppet then
		puppet:Destroy()
		puppet = nil
	end
end

local function draw(dt: number, now: number)
	local mode, age = GreatBlot.Mode, clock - since
	if mode == "Sleep" and (not puppet or age > 2.5) then
		return remove()
	end
	if mode == "Warning" then
		-- The ink bubbles more and more
		remove()
		bubble -= dt
		if bubble <= 0 then
			local left = math.max(0, GreatBlot.Until - now)
			bubble = 0.1 + left * 0.03
			local angle = math.random() * pi * 2
			Client.Fx.lob(HOME + V(0, 9, 0), HOME + V(math.cos(angle) * (9 + math.random() * 10), 0.1, math.sin(angle) * (9 + math.random() * 10)), INK, 0.9, 0.5 + math.random() * 0.8)
			Client.Sounds.play("Bubble", HOME + V(0, 8, 0))
		end
		return
	end
	if not puppet then
		puppet = Puppet.new(asset, folder, function(part)
			return BONES[part.Name] == true
		end)
		for _, part in puppet.Parts do
			part.Part.CastShadow = part.Part.Name == "Skin"
		end
		yaw = pi
	end
	local rise = if mode == "Sleep" then 1 - math.clamp(age / 2.2, 0, 1) else Easing.OutBack(math.clamp(age / 1.6, 0, 1))
	local person = Client.Movement.position()
	local offset = person - HOME
	if V(offset.X, 0, offset.Z).Magnitude < 130 and mode == "Fight" then
		local goal = math.atan2(-offset.X, -offset.Z)
		yaw += math.clamp(((goal - yaw + pi) % (pi * 2) - pi), -0.9 * dt, 0.9 * dt)
	end
	local tall = 1 + sin(clock * 1.7) * 0.03
	local head, arms = A(sin(clock * 0.9) * 0.04, 0, sin(clock * 0.7) * 0.05), sin(clock * 1.7) * 0.14
	local height = 0
	-- Every splash tickles it
	local t = clock - tickled
	if t < 0.5 then
		tall += sin(t * 26) * 0.07 * (1 - t * 2)
		head *= A(0, 0, sin(t * 30) * 0.1 * (1 - t * 2))
	end
	-- Laughing it holds its belly and shakes
	t = clock - laughed
	if t < 1.6 then
		tall += abs(sin(t * 11)) * 0.13 * (1 - t / 1.6)
		head *= A(0.3 * sin(t / 1.6 * pi), 0, 0)
		arms = -0.7 * sin(t / 1.6 * pi)
	end
	-- It lifts itself up for a ring and drops
	t = clock - sneezed
	if t < 1.2 then
		local up = math.clamp(t / 0.85, 0, 1)
		height = if t < 0.85 then Easing.OutQuad(up) * 7 else 7 * (1 - Easing.InQuad(math.clamp((t - 0.85) / 0.15, 0, 1)))
		tall += if t > 1 then -0.24 * (1 - (t - 1) / 0.2) else up * 0.12
		arms = up * 1.3
	end
	if mode == "Won" then
		height = abs(sin(age * 4.4)) * 6
		arms = 1.5 + sin(age * 9) * 0.3
		colour = math.min(1, colour + dt * 0.8)
		rise = if age > 7.6 then math.max(0, 1 - (age - 7.6) / 1.2) else 1
	end
	local _, whole = GreatBlot.progress()
	if mode == "Fight" then
		colour += (whole * 0.75 - colour) * math.min(1, dt * 2)
	end
	local hue = GreatBlot.Hue or "Yellow"
	if mode == "Won" then
		-- All six, one after the other, like the rainbow it gives back
		hue = Hues.Order[math.floor(age * 3) % 6 + 1]
	end
	mark = mark:Lerp(Hues.List[hue].Main, math.min(1, dt * 6))
	local skin = INK:Lerp(Hues.List[hue].Main, colour * (if mode == "Won" then 0.9 else 0.5))
	puppet:Paint("Skin", skin)
	puppet:Paint("Mark", if clock - laughed < 0.9 then Hues.Paper else mark)
	local blink = clock % 4.2 < 0.16 or clock - laughed < 1.2 or mode == "Won"
	puppet:Place(CFrame.new(HOME + V(0, height - (1 - rise) * 30, 0)) * A(0, yaw, 0), {
		Head = head,
		ArmL = A(0, 0, arms),
		ArmR = A(0, 0, -arms),
		Eyes = if blink then CFrame.new(0, 0.6, 2.6) else CFrame.new(0, sin(clock * 0.8) * 0.2, 0),
	}, V(1 / math.sqrt(tall), tall, 1 / math.sqrt(tall)))
end

function GreatBlot.Init()
	asset = ReplicatedStorage.SharedAssets.Creature.GreatBlot
	folder = Instance.new("Folder")
	folder.Name = "GreatBlot"
	folder.Parent = Workspace
	Net.on("Event", function(kind: string, details: any)
		if kind == "Ring" then
			ring(details)
		elseif kind == "Rain" then
			local left = details.At - Client.State.clock()
			for _, spot in details.Spots do
				Client.Fx.warn(spot, details.Radius, left)
				Client.Fx.lob(HOME + V(0, 26, 0), spot, INK, math.max(0.2, left), 2.4, 30)
			end
			Client.Sounds.play("Spit", HOME + V(0, 20, 0))
		end
	end)
end

function GreatBlot.Start()
	state = Client.State.World:WaitForChild("GreatBlot")
	state.AttributeChanged:Connect(function()
		dirty = true
	end)
	read()
	laughed, tickled = -9, -9
end

function GreatBlot.Update(dt: number)
	clock += dt
	if dirty then
		read()
	end
	local now = Client.State.clock()
	draw(dt, now)
	runRings(now)
	Puppet.flush()
end

return GreatBlot
