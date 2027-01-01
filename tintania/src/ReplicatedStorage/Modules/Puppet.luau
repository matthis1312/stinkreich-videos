--!nonstrict
--[[
	Puppet
	A copy of a model from SharedAssets that is moved by hand: a Blot, a Tintling. The parts
	stay anchored; every frame the whole crowd is moved with one call.

		local puppet = Puppet.new(asset, folder)
		puppet:Place(CFrame.new(position), { Head = CFrame.Angles(0, 1, 0) }, Vector3.new(1.2, 0.8, 1.2))
		...
		Puppet.flush()          once a frame, after everybody has been placed
		puppet:Destroy()
]]
local Workspace = game:GetService("Workspace")

local Puppet = {}
Puppet.__index = Puppet

local moved: { BasePart } = {}
local frames: { CFrame } = {}

-- `soft(part)` tells which parts change their shape when the puppet is squeezed
function Puppet.new(asset: Model, parent: Instance, soft: ((BasePart) -> boolean)?): any
	local model = asset:Clone()
	local self = setmetatable({ Model = model, Parts = {}, Groups = {}, Points = {}, Named = {}, Scale = 1, Squeeze = Vector3.one }, Puppet)
	local pivot = model:GetPivot()
	local function walk(item: Instance, group: any?)
		for _, child in item:GetChildren() do
			if child:IsA("Model") and child.PrimaryPart then
				local home = child.PrimaryPart.CFrame
				local entry = { Name = child.Name, Parent = group, Home = home, Rest = (if group then group.Home else pivot):ToObjectSpace(home) }
				table.insert(self.Groups, entry)
				walk(child, entry)
			elseif child:IsA("BasePart") then
				child.Anchored = true
				child.CanCollide = false
				child.CanQuery = false
				child.CanTouch = false
				local base = if group then group.Home else pivot
				for _, point in child:GetChildren() do
					if point:IsA("Attachment") then
						self.Points[point.Name] = { Group = group, Rest = base:ToObjectSpace(point.WorldCFrame) }
					end
				end
				if child.Name == "Root" or child.Name == "Hub" then
					continue
				end
				local part = { Part = child, Group = group, Offset = base:ToObjectSpace(child.CFrame), Size = child.Size, Soft = soft ~= nil and soft(child), Color = child.Color }
				table.insert(self.Parts, part)
				self.Named[child.Name] = self.Named[child.Name] or {}
				table.insert(self.Named[child.Name], part)
			end
		end
	end
	walk(model, nil)
	model.Parent = parent
	return self
end

--[[
	Puts the puppet at `base`. `moves` turns groups away from their rest; `squeeze` makes
	the soft parts wide and low or thin and tall around the foot of the puppet.
]]
function Puppet:Place(base: CFrame, moves: { [string]: CFrame }?, squeeze: Vector3?)
	local scale = self.Scale
	local shape = squeeze or Vector3.one
	local reshape = (shape - self.Squeeze).Magnitude > 0.004 or self.Scaled ~= scale
	if reshape then
		self.Squeeze, self.Scaled = shape, scale
	else
		shape = self.Squeeze
	end
	self.Base = base
	for _, group in self.Groups do
		local rest = group.Rest
		local from = if group.Parent then group.Parent.Frame else base
		local frame = from * (rest.Rotation + rest.Position * shape * scale)
		local move = moves and moves[group.Name]
		group.Frame = if move then frame * move else frame
	end
	local count = #moved
	for index, part in self.Parts do
		local offset = part.Offset
		moved[count + index] = part.Part
		frames[count + index] = (if part.Group then part.Group.Frame else base) * (offset.Rotation + offset.Position * shape * scale)
		if reshape then
			part.Part.Size = if part.Soft then part.Size * shape * scale else part.Size * scale
		end
	end
end

-- Where a named point of the model is right now
function Puppet:Point(name: string): Vector3
	local point = self.Points[name]
	if not point then
		return if self.Base then self.Base.Position else Vector3.zero
	end
	local from = if point.Group then point.Group.Frame else self.Base
	return (from * (point.Rest.Rotation + point.Rest.Position * self.Squeeze * self.Scale)).Position
end

function Puppet:Paint(name: string, color: Color3)
	for _, part in self.Named[name] or {} do
		part.Part.Color = color
	end
end

function Puppet:Destroy()
	self.Model:Destroy()
end

function Puppet.flush()
	if #moved > 0 then
		Workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

return Puppet
