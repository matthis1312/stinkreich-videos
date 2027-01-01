--!nonstrict
--[[
	Creature
	A part rig with a life of its own: shared by enemies, bosses and townsfolk. Rigs are
	kept and reused, because building one costs more than animating it for a minute.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Animator = require(ReplicatedStorage.Shared.Rig.Animator)
local Client = require(script.Parent)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Particles = require(ReplicatedStorage.Modules.Particles)
local RigBuilder = require(ReplicatedStorage.Shared.Rig.RigBuilder)

local Creature = {}
Creature.__index = Creature

local V3 = Vector3.new
local shelves: { [string]: { any } } = {}

-- `key` names rigs that look exactly alike and may be exchanged for one another.
function Creature.new(key: string, blueprint: string, options: any, idle: string, parent: Instance): any
	local shelf = shelves[key]
	local rig = if shelf then table.remove(shelf) else nil
	if not rig then
		rig = RigBuilder.build(blueprint, options)
		rig.Solid = {}
		for _, part in rig.Parts do
			if part.Transparency < 0.99 then
				table.insert(rig.Solid, { part, part.Transparency })
			end
		end
	end
	rig.Model.Parent = parent
	rig:Settle()
	local self = setmetatable({
		Key = key,
		Rig = rig,
		Actor = Animator.actor(rig, idle),
		Yaw = 0,
		Opacity = 1,
		Trails = {},
		TrailUntil = 0,
		Extras = {},
		Last = nil,
	}, Creature)
	return self
end

-- World position of a bone.
function Creature.Point(self: any, bone: string, offset: Vector3?): Vector3
	return self.Rig:Point(bone, offset)
end

-- Somewhere in the middle of the body, for effects.
function Creature.Heart(self: any): Vector3
	local heart = self.Rig.Info.Heart
	if heart then
		return self.Rig:Point(heart[1], heart[2])
	end
	return self.Rig:Point(if self.Rig.Info.Kind == "Humanoid" then "Torso" else "Body")
end

function Creature.Play(self: any, clip: string?, options: any?): any
	return if clip then self.Actor:Play(clip, options) else nil
end

--[[
	Moves the rig to a spot on the ground. Speed and direction of its gait follow from how
	far it actually came since the last frame.
]]
function Creature.Step(self: any, dt: number, feet: Vector3, yaw: number)
	local actor = self.Actor
	local last = self.Last or feet
	local move = (feet - last) / math.max(dt, 1e-3)
	self.Last = feet
	local flat = V3(move.X, 0, move.Z)
	local turn = MathUtil.angleDelta(self.Yaw, yaw) / math.max(dt, 1e-3)
	self.Yaw = yaw
	local frame = CFrame.Angles(0, yaw, 0) + feet
	local speed = flat.Magnitude
	if speed > 90 then
		speed = 0 -- a teleport, not a run
		self.Rig:Settle()
	end
	actor.Speed = speed
	if speed > 0.5 then
		local body = frame:VectorToObjectSpace(flat.Unit)
		actor.Direction = V3(body.X, 0, body.Z)
	end
	actor.Turn = math.clamp(turn, -4, 4)
	actor:Update(dt, frame)
	self:StepTrails()
end

--------------------------------------------------------------------------------
-- TRAILS
--------------------------------------------------------------------------------
-- Ribbons behind weapons and claws while an attack is under way.
function Creature.Slash(self: any, seconds: number, color: Color3)
	self.TrailUntil = os.clock() + seconds
	if #self.Trails == 0 then
		for _, info in self.Rig.Trails do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = self.Rig.Root, self.Rig.Root
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a, b
			trail.Texture = Particles.Textures.Smoke
			trail.TextureMode = Enum.TextureMode.Stretch
			trail.LightEmission = 1
			trail.LightInfluence = 0
			trail.Brightness = 1.6
			trail.Lifetime = 0.2
			trail.MinLength = 0.05
			trail.Transparency = NumberSequence.new(0.3, 1)
			trail.Enabled = false
			trail.Parent = self.Rig.Root
			table.insert(self.Trails, { Info = info, A = a, B = b, Trail = trail })
			table.insert(self.Extras, a)
			table.insert(self.Extras, b)
			table.insert(self.Extras, trail)
		end
	end
	for _, item in self.Trails do
		item.Trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
	end
end

function Creature.StepTrails(self: any)
	local lit = os.clock() < self.TrailUntil
	for _, item in self.Trails do
		if lit then
			item.A.WorldPosition = self.Rig:Point(item.Info.Bone, item.Info.Base)
			item.B.WorldPosition = self.Rig:Point(item.Info.Bone, item.Info.Tip)
		end
		if item.Trail.Enabled ~= lit then
			item.Trail.Enabled = lit
		end
	end
end

--------------------------------------------------------------------------------
-- APPEARANCE
--------------------------------------------------------------------------------
-- 1 is solid, 0 is gone.
function Creature.Fade(self: any, opacity: number)
	if math.abs(opacity - self.Opacity) < 0.015 and opacity ~= 0 and opacity ~= 1 then
		return
	end
	if opacity == self.Opacity then
		return
	end
	self.Opacity = opacity
	for _, entry in self.Rig.Solid do
		entry[1].Transparency = 1 - (1 - entry[2]) * opacity
	end
end

-- A body-wide flash when it is struck.
local flashes: { Highlight } = {}
local active = 0
function Creature.Flash(self: any, color: Color3, seconds: number)
	if active >= 5 then
		return
	end
	active += 1
	local highlight = table.remove(flashes)
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.OutlineTransparency = 1
	end
	local shown = highlight :: Highlight
	shown.FillColor = color
	shown.Adornee = self.Rig.Model
	shown.Enabled = true
	shown.Parent = Client.Vfx.Pool.Folder
	Client.Vfx.Shapes.animate(seconds, function(alpha)
		shown.FillTransparency = 0.25 + 0.75 * alpha
	end, function()
		shown.Enabled = false
		shown.Adornee = nil
		active -= 1
		table.insert(flashes, shown)
	end)
end

-- Something that stays on the body until it is released (flames, auras, lights).
function Creature.Attach(self: any, instance: Instance)
	instance.Parent = self.Rig.Root
	table.insert(self.Extras, instance)
end

function Creature.Release(self: any)
	if self.Released then
		return
	end
	self.Released = true
	self:Fade(1)
	for _, extra in self.Extras do
		extra:Destroy()
	end
	local shelf = shelves[self.Key]
	if not shelf then
		shelf = {}
		shelves[self.Key] = shelf
	end
	if #shelf < 6 then
		self.Rig.Model.Parent = nil
		table.insert(shelf, self.Rig)
	else
		self.Rig:Destroy()
	end
end

return Creature
