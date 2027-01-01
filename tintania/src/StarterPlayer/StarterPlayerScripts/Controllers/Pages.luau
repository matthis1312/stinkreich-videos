--!nonstrict
--[[
	Pages
	The twenty torn pages of the sketchbook. They twinkle and chime when somebody comes
	near, so that one finds them by looking around; a page that is in the book is gone.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)

local Pages = {}

Pages.All = {} :: { [string]: any } -- by id: { Model, Position, District, Found }

local GOLD, WHITE = Hues.List.Yellow.Main, Color3.new(1, 1, 1)
local TWINKLE, CHIME = 150, 34 -- studs

local nextTwinkle = 0

local function hide(page: any, hidden: boolean)
	page.Hidden = hidden
	for _, part in page.Model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Root" and part.Name ~= "Hub" then
			part.LocalTransparencyModifier = if hidden then 1 else 0
			part.CastShadow = not hidden
		end
	end
end

local function refresh()
	local found = Client.State.get("Sketches") or {}
	for id, page in Pages.All do
		page.Found = found[id] == true
		if page.Hidden ~= page.Found then
			hide(page, page.Found)
		end
	end
end

local function add(model: Instance)
	local id = model:GetAttribute("Id")
	if id and model:IsA("Model") then
		Pages.All[id] = { Id = id, Model = model, Position = model:GetPivot().Position, District = model:GetAttribute("District"), Found = false, Hidden = false }
	end
end

-- The nearest page that is not in the book yet
function Pages.nearest(position: Vector3): (any, number)
	local best, gap = nil, math.huge
	for _, page in Pages.All do
		local distance = (page.Position - position).Magnitude
		if not page.Found and distance < gap then
			best, gap = page, distance
		end
	end
	return best, gap
end

function Pages.Start()
	for _, model in CollectionService:GetTagged("LostSketch") do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal("LostSketch"):Connect(function(model)
		add(model)
		refresh()
	end)
	CollectionService:GetInstanceRemovedSignal("LostSketch"):Connect(function(model)
		local id = model:GetAttribute("Id")
		if id and Pages.All[id] and Pages.All[id].Model == model then
			Pages.All[id] = nil
		end
	end)
	Client.State.watch("Sketches", refresh)
	Net.on("Notice", function(kind: string, details: any)
		local page = kind == "Sketch" and Pages.All[details.Id]
		if page then
			Client.Fx.burst(page.Position, { GOLD, WHITE }, 16, 24)
			Client.Fx.collect(page.Position, WHITE, 6)
		end
	end)
end

function Pages.Update(dt: number)
	nextTwinkle -= dt
	if nextTwinkle > 0 then
		return
	end
	nextTwinkle = 1.1
	local page, gap = Pages.nearest(Client.Movement.position())
	if page and gap < TWINKLE then
		Client.Fx.burst(page.Position, { GOLD, WHITE }, 4, 9)
		if gap < CHIME then
			Client.Sounds.raw("Note", "Sounds", 0.12 * (1 - gap / CHIME), 2 + math.random(0, 2) * 0.5, page.Position, 60)
		end
	end
end

return Pages
