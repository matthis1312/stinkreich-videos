--!nonstrict
--[[
	Awakening
	The transformation itself: 1.5 seconds in which power gathers, breaks out and becomes a
	shape. Each form stages it in its own element.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = require(script.Parent.Parent)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local Pool = require(script.Parent.Pool)
local Screen = require(script.Parent.Screen)
local Shapes = require(script.Parent.Shapes)

local Awakening = {}

local V3 = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local rng = Random.new()

local gatherings: { [string]: (any, any, Vector3) -> () } = {}
local breaks: { [string]: (any, any, Vector3) -> () } = {}

gatherings.UmbralSovereign = function(avatar, form, base)
	Shapes.sigil(base, 13, 1.9, form.Primary, "Shadow", { Spin = -80 })
	Shapes.gather(function()
		return avatar.Root.Position
	end, 26, 1, Color3.fromRGB(60, 20, 110), 26)
	for index = 0, 5 do
		Shapes.after(index * 0.13, function()
			Pool.burst(avatar.Root.Position, "Implode", 1)
			Pool.burst(base + V3(0, 1, 0), "Shade", 7)
		end)
	end
end
breaks.UmbralSovereign = function(avatar, form, base)
	Shapes.dome(avatar.Root.Position, 1, 24, 0.55, Color3.fromRGB(14, 6, 24), { Transparency = 0.1, Material = Enum.Material.SmoothPlastic })
	for index = 1, 3 do
		Shapes.ring(CF(avatar.Root.Position) * A(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)), 2, 18 + index * 5, 0.5 + index * 0.12, form.Primary, { Width = 1, Void = index == 2 })
	end
	Shapes.cracks(base, 18, 12, form.Primary, 2.2)
	Pool.burst(avatar.Root.Position, "Shade", 40, { Speed = NumberRange.new(16, 44) })
end

gatherings.PhoenixAscendant = function(avatar, form, base)
	Shapes.sigil(base, 13, 1.9, form.Primary, "Flame", { Spin = 90 })
	for index = 0, 13 do
		Shapes.after(index * 0.06, function()
			-- Fire climbs around the body in a double helix
			for side = 0, 1 do
				local angle = index * 0.9 + side * math.pi
				Pool.burst(base + V3(math.cos(angle) * 5, index * 0.6, math.sin(angle) * 5), "Blaze", 3, { Speed = NumberRange.new(1, 5) })
			end
		end)
	end
end
breaks.PhoenixAscendant = function(avatar, form, base)
	Shapes.pillar(base, 7, 90, 1, form.Primary)
	Shapes.ring(base + V3(0, 1, 0), 2, 34, 0.6, form.Primary, { Width = 1.4 })
	Pool.burst(avatar.Root.Position, "Cinders", 70, { Speed = NumberRange.new(20, 56) })
	Pool.burst(avatar.Root.Position, "Blaze", 30, { Speed = NumberRange.new(16, 40) })
	Shapes.cracks(base, 15, 10, form.Primary, 2.4)
end

gatherings.StormIncarnate = function(avatar, form, base)
	Shapes.sigil(base, 12, 1.9, form.Primary, "Lightning", { Spin = 130 })
	Shapes.sigil(base + V3(0, 30, 0), 20, 1.9, form.Primary, "Lightning", { Air = true, Spin = -60 })
	for index = 0, 7 do
		Shapes.after(0.1 + index * 0.1, function()
			local angle = rng:NextNumber(0, math.pi * 2)
			local out = base + V3(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(8, 15)
			Shapes.lightning(base + V3(0, 30, 0), out, form.Primary, { Width = 0.3, Branches = 1 })
			Pool.burst(out, "Sparks", 8, { Color = ColorSequence.new(form.Secondary, form.Primary) })
		end)
	end
end
breaks.StormIncarnate = function(avatar, form, base)
	Shapes.lightning(base + V3(0, 110, 0), base, form.Primary, { Width = 1.7, Branches = 5, Duration = 0.5, Jitter = 0.05 })
	Shapes.pillar(base, 4, 110, 0.45, form.Primary)
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2
		Shapes.lightning(avatar.Root.Position, base + V3(math.cos(angle) * 20, 0.5, math.sin(angle) * 20), form.Primary, { Width = 0.4, Duration = 0.4 })
	end
	Shapes.ring(base + V3(0, 0.8, 0), 2, 28, 0.35, form.Primary, { Width = 1.1 })
end

gatherings.CelestialArbiter = function(avatar, form, base)
	Shapes.sigil(base, 15, 2, form.Primary, "Arcane", { Spin = 40 })
	Shapes.sigil(avatar.Root.Position + V3(0, 9, 0), 9, 2, form.Secondary, "Arcane", { Air = true, Spin = -70 })
	Shapes.gather(function()
		return avatar.Root.Position + V3(0, 1, 0)
	end, 34, 1.05, form.Secondary, 34)
end
breaks.CelestialArbiter = function(avatar, form, base)
	local middle = avatar.Root.Position
	for index = 0, 2 do
		Shapes.ring(CF(middle) * A(math.rad(60 * index), 0, math.rad(35)), 1, 22, 0.7, if index == 1 then form.Secondary else form.Primary, { Width = 0.8 })
	end
	Shapes.pillar(base, 5, 70, 0.9, form.Primary)
	Pool.burst(middle, "Arcane", 70, { Speed = NumberRange.new(14, 46) })
	for index = 0, 11 do
		local angle = index / 12 * math.pi * 2
		Shapes.shards(middle + V3(math.cos(angle), 0, math.sin(angle)) * 3, V3(math.cos(angle), 0.4, math.sin(angle)), 1, form.Secondary, { Speed = 50, Cone = 6, Size = 0.9, Gravity = 10, Life = 0.8 })
	end
end

function Awakening.begin(avatar: any, form: any, own: boolean)
	local base = avatar.Root.Position - V3(0, 3, 0)
	local lead = FormConfig.CastTime * 0.68
	gatherings[form.Id](avatar, form, base)
	Client.Audio.at("AwakenRise", base)
	if own then
		Client.Combat.occupy(FormConfig.CastTime)
		Client.Movement.root(FormConfig.CastTime)
		Client.Sky.grade("Awaken", { Saturation = -0.35, Contrast = 0.25, Brightness = -0.12, Tint = form.Primary:Lerp(Color3.new(1, 1, 1), 0.55) }, 0.25)
		Client.Cinematics.awakening(avatar, form, FormConfig.CastTime)
	end
	Shapes.after(lead, function()
		if not avatar.Root.Parent then
			return
		end
		avatar:SetForm(form.Id)
		breaks[form.Id](avatar, form, base)
		Shapes.flash(avatar.Root.Position, form.Primary, 22, 9, 0.7)
		Shapes.rubble(base, 11, 20, { Speed = 44 })
		Client.Audio.at("AwakenBurst", base)
		Client.Camera.shake(0.95, avatar.Root.Position)
		if own then
			Screen.flash(form.Secondary, 0.75, 0.55)
			Screen.tint(form.Primary, 0.3)
			Client.Sky.grade("Awaken", nil, 0.8)
			Client.Camera.punch(9)
			Screen.focus(1)
			Shapes.after(0.35, function()
				Screen.focus(0)
			end)
		end
	end)
	if own then
		local ending = Players.LocalPlayer:GetAttributeChangedSignal("Form")
		local link: RBXScriptConnection
		link = ending:Connect(function()
			if not Players.LocalPlayer:GetAttribute("Form") then
				link:Disconnect()
				Screen.tint(nil, 0)
			end
		end)
	end
end

return Awakening
