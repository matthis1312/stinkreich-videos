--!nonstrict
--[[
	Blots
	Draws the little drops of ink. The server only says where one hops and how it feels (see
	GameSystems/Blots); the jump, the squeezing, the looks and the sounds are made here.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Puppet = require(ReplicatedStorage.Modules.Puppet)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Blots = {}

Blots.All = {} :: { [string]: any }

local A, V = CFrame.Angles, Vector3.new
local sin, abs, pi = math.sin, math.abs, math.pi
local FAR = 260
local INK = Hues.Ink
local SKIN = { Skin = true, Sheen = true }

local asset: Model
local folder: Folder

local function soft(part: BasePart): boolean
	return SKIN[part.Name] == true
end

local function read(blot: any)
	local item = blot.Item
	for _, key in { "From", "To", "At", "Time", "Left", "Target", "SpitAt", "SpitOn", "District" } do
		blot[key] = item:GetAttribute(key)
	end
	local hue, mood = item:GetAttribute("Hue"), item:GetAttribute("Mood")
	if hue ~= blot.Hue then
		blot.Hue = hue
		if hue then
			blot.Joy += 0.34
			blot.Shaken = blot.Clock
		end
	end
	if mood ~= blot.Mood then
		blot.Before, blot.Mood, blot.Since = blot.Mood, mood, blot.Clock
		if mood == "Happy" then
			blot.Joy = 1
			Client.Sounds.play("Happy", blot.Position)
			Client.Fx.burst(blot.Position + V(0, 3, 0), { Hues.List[blot.Hue or "Yellow"].Main, Hues.List[blot.Hue or "Yellow"].Light, Color3.new(1, 1, 1) }, 18, 17)
		elseif mood == "Spit" and blot.SpitAt then
			Client.Sounds.play("Gulp", blot.Position)
			Client.Fx.warn(blot.SpitAt, Rules.Blot.Spit.Radius, blot.SpitOn - Client.State.clock())
		elseif mood == "Hop" and blot.Near then
			Client.Sounds.play("Hop", blot.Position)
		end
	end
end

local function add(item: Instance)
	if not item:IsA("Configuration") or Blots.All[item.Name] then
		return
	end
	local blot = { Id = item.Name, Item = item, Clock = 0, Joy = 0, Mood = "", Since = 0, Yaw = 0, Seed = math.random() * 6, Born = 0, Shaken = -9 }
	Blots.All[item.Name] = blot
	blot.Position = item:GetAttribute("To") or Vector3.zero
	read(blot)
	blot.Changed = item.AttributeChanged:Connect(function()
		blot.Dirty = true
	end)
end

local function drop(item: Instance)
	local blot = Blots.All[item.Name]
	if not blot then
		return
	end
	Blots.All[item.Name] = nil
	blot.Changed:Disconnect()
	if blot.Puppet then
		local colors = if blot.Hue then { Hues.List[blot.Hue].Main, Hues.List[blot.Hue].Light } else { INK, Color3.fromRGB(128, 118, 168) }
		Client.Fx.burst(blot.Position + V(0, 1.6, 0), colors, 12, 12)
		Client.Sounds.play("Pop", blot.Position)
		blot.Puppet:Destroy()
		blot.Puppet = nil
	end
end

--------------------------------------------------------------------------------
-- EVERY FRAME
--------------------------------------------------------------------------------
local function colorOf(blot: any): Color3
	local hue = blot.Hue
	if blot.Mood == "Drink" and blot.Goal then
		-- It takes on the colour it drinks
		local drunk = math.clamp((blot.Clock - blot.Since) / Rules.Blot.Drink, 0, 1)
		return INK:Lerp(Hues.List[blot.Goal.Hue].Deep, drunk * 0.8)
	end
	return if hue then INK:Lerp(Hues.List[hue].Main, math.min(1, blot.Joy)) else INK
end

local function draw(blot: any, dt: number, now: number, eye: Vector3, person: Vector3)
	blot.Clock += dt
	if blot.Dirty then
		blot.Dirty = false
		read(blot)
	end
	local alpha = math.clamp((now - (blot.At or 0)) / math.max(blot.Time or 0.1, 0.05), 0, 1)
	local from, to = blot.From or blot.Position, blot.To or blot.Position
	local ground = from:Lerp(to, alpha)
	local height = sin(alpha * pi) * 3.4 * (if (to - from).Magnitude > 1 then 1 else 0)
	blot.Position = ground
	blot.Near = (ground - eye).Magnitude < 90
	local seen = (ground - eye).Magnitude < FAR
	if not seen then
		if blot.Puppet then
			blot.Puppet:Destroy()
			blot.Puppet = nil
		end
		return
	end
	if not blot.Puppet then
		blot.Puppet = Puppet.new(asset, folder, soft)
		blot.Born = blot.Clock
	end
	local puppet = blot.Puppet
	local age = blot.Clock - blot.Since
	local looks, wide, tall = to - from, 1, 1
	local spin, tilt, sink = 0, 0, 0
	if height > 0 then
		-- Long in the air, flat before and after
		tall = 1 + sin(alpha * pi) * 0.22
	else
		local landed = blot.Clock - (blot.Landed or 0)
		tall = 1 + sin(blot.Clock * 4.4 + blot.Seed) * 0.05
		if landed < 0.35 then
			tall -= sin(landed / 0.35 * pi) * 0.34
		end
	end
	if alpha >= 1 and not blot.Down then
		blot.Down, blot.Landed = true, blot.Clock
		if (to - from).Magnitude > 1 and blot.Near then
			Client.Fx.blob(to + V(0, 0.06, 0), Vector3.yAxis, INK, 1.5, 3)
		end
	elseif alpha < 1 then
		blot.Down = false
	end
	if blot.Mood == "Drink" then
		blot.Goal = Client.Canvas.Objects[blot.Target or ""]
		if blot.Goal then
			looks = blot.Goal.Position - ground
			tilt = 0.24 + sin(age * 9) * 0.05
			tall = 1 + sin(age * 9) * 0.1
			blot.Sip = (blot.Sip or 0) + dt
			if blot.Sip > 0.42 and blot.Goal.Live then
				blot.Sip = 0
				Client.Fx.sip(blot.Goal.Box.Frame.Position, puppet, Hues.List[blot.Goal.Hue].Main)
				if blot.Near then
					Client.Sounds.play("Sip", ground)
				end
			end
		end
	elseif blot.Mood == "Spit" and blot.SpitAt then
		looks = blot.SpitAt - ground
		local share = math.clamp(age / Rules.Blot.Spit.Warn, 0, 1)
		wide, tall = 1 + share * 0.5, 1 + share * 0.3
		if share > 0.62 and not blot.Spat then
			blot.Spat = true
			Client.Fx.lob(ground + V(0, 2.4, 0), blot.SpitAt, INK, math.max(0.1, blot.SpitOn - now), 1.1)
			Client.Sounds.play("Spit", ground)
		end
		if share > 0.66 then
			wide, tall = 0.9, 0.86
		end
	elseif blot.Mood == "Happy" then
		looks = person - ground
		height = abs(sin(age * 6)) * 2.6
		spin = age * 7
		tall = 1 + sin(age * 12) * 0.12
	elseif (person - ground).Magnitude < 20 and height == 0 then
		looks = person - ground
	end
	if blot.Mood ~= "Spit" then
		blot.Spat = nil
	end
	-- A splash tickles
	local tickled = blot.Clock - blot.Shaken
	if tickled < 0.5 then
		tilt += sin(tickled * 40) * 0.24 * (1 - tickled * 2)
		wide += 0.2 * (1 - tickled * 2)
	end
	local grow = math.min(1, (blot.Clock - blot.Born) / 0.6)
	if grow < 1 then
		sink = (1 - grow) * 2.4
		tall *= 0.4 + grow * 0.6
	end
	if looks.X ~= 0 or looks.Z ~= 0 then
		local goal = math.atan2(-looks.X, -looks.Z)
		blot.Yaw += ((goal - blot.Yaw + pi) % (pi * 2) - pi) * math.min(1, dt * 10)
	end
	-- Blinks now and then
	local blink = (blot.Clock + blot.Seed) % 3.4 < 0.12
	local eyes = if blink then CFrame.new(0, 0.1, 0.34) else nil
	wide /= math.sqrt(math.max(tall, 0.3))
	puppet:Paint("Skin", colorOf(blot))
	puppet:Place(CFrame.new(ground + V(0, height - sink, 0)) * A(0, blot.Yaw + spin, 0), { Head = A(-tilt, 0, 0), Eyes = eyes }, V(wide, tall, wide))
end

-- What the brush may aim at
function Blots.targets(): { any }
	local list = {}
	for _, blot in Blots.All do
		if blot.Mood ~= "Happy" and blot.Puppet then
			table.insert(list, { Id = blot.Id, Position = blot.Position + V(0, 1.6, 0), Radius = 2, Blot = blot })
		end
	end
	return list
end

function Blots.nearest(position: Vector3, district: string?): any
	local best, closest = nil, math.huge
	for _, blot in Blots.All do
		if blot.Mood ~= "Happy" and (not district or blot.District == district) then
			local gap = (blot.Position - position).Magnitude
			if gap < closest then
				best, closest = blot, gap
			end
		end
	end
	return best
end

function Blots.Init()
	asset = ReplicatedStorage.SharedAssets.Creature.Blot
	folder = Instance.new("Folder")
	folder.Name = "Blots"
	folder.Parent = Workspace
	Net.on("Event", function(kind: string, details: any)
		if kind == "Pop" then
			Client.Fx.burst(details.At + V(0, 2, 0), { INK, Color3.fromRGB(128, 118, 168), Color3.new(1, 1, 1) }, 14, 14)
		end
	end)
end

function Blots.Start()
	local list = Client.State.World:WaitForChild("Blots")
	list.ChildAdded:Connect(add)
	list.ChildRemoved:Connect(drop)
	for _, item in list:GetChildren() do
		add(item)
	end
end

function Blots.Update(dt: number)
	local now = Client.State.clock()
	local eye = Workspace.CurrentCamera.CFrame.Position
	local person = Client.Movement.position()
	for _, blot in Blots.All do
		draw(blot, dt, now, eye, person)
	end
	Puppet.flush()
end

return Blots
