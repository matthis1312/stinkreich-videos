--!nonstrict
--[[
	Detail
	Level of detail for the built world. Ornaments (see WorldService/Detail) are drawn only
	while they are close enough to be made out: the smaller they are, the sooner they go.
	A few hundred are looked at every frame, so the whole world is checked about once a
	second and nothing ever has to be counted in one go.
]]

local CollectionService = game:GetService("CollectionService")

local Client = require(script.Parent)

local Detail = {}

local PER_FRAME = 320
local MARGIN = 1.08 -- a little slack, so standing at the border makes nothing blink

Detail.Shown = 0

-- Parallel lists: thousands of small tables would cost more than the drawing they save
local parts: { BasePart } = {}
local spots: { Vector3 } = {}
local sizes: { number } = {}
local hidden: { boolean } = {}
local places: { [Instance]: number } = {}
local cursor = 0

-- How far away an ornament of this size is still drawn.
function Detail.reach(size: number, factor: number): number
	return math.max(26, (size + 0.6) * factor)
end

local function show(index: number, camera: Vector3, factor: number)
	local reach = Detail.reach(sizes[index], factor)
	local distance = (spots[index] - camera).Magnitude
	local was = hidden[index]
	local now = if was then distance > reach else distance > reach * MARGIN
	if now ~= was then
		hidden[index] = now
		Detail.Shown += if now then -1 else 1
		parts[index].LocalTransparencyModifier = if now then 1 else 0
	end
end

local function add(part: Instance)
	if not part:IsA("BasePart") or places[part] then
		return
	end
	local index = #parts + 1
	local size = part.Size
	parts[index], spots[index], sizes[index], hidden[index] = part, part.Position, math.max(size.X, size.Y, size.Z), false
	places[part] = index
	Detail.Shown += 1
	show(index, Client.Camera.CFrame.Position, Client.Settings.Quality.Detail)
end

local function remove(part: Instance)
	local index = places[part]
	if not index then
		return
	end
	if not hidden[index] then
		Detail.Shown -= 1
	end
	local last = #parts
	parts[index], spots[index], sizes[index], hidden[index] = parts[last], spots[last], sizes[last], hidden[last]
	places[parts[index]] = index
	parts[last], spots[last], sizes[last], hidden[last] = nil, nil, nil, nil
	places[part] = nil
end

function Detail.count(): number
	return #parts
end

function Detail.Update()
	local total = #parts
	if total == 0 then
		return
	end
	local camera, factor = Client.Camera.CFrame.Position, Client.Settings.Quality.Detail
	for _ = 1, math.min(PER_FRAME, total) do
		cursor = cursor % total + 1
		show(cursor, camera, factor)
	end
end

function Detail.Init()
	CollectionService:GetInstanceAddedSignal("Detail"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Detail"):Connect(remove)
	for _, part in CollectionService:GetTagged("Detail") do
		add(part)
	end
end

return Detail
