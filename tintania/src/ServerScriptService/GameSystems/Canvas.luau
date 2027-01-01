--!nonstrict
--[[
	Canvas
	Knows every thing that can be painted and how much colour it still wants. The server
	never repaints a part: it only writes attributes on the model, and every client draws
	the colours from them.

	Attributes:  Hue    the colour it wants to have
	             Red, Yellow, Blue   splashes still missing
	             Total  splashes it wanted in the beginning
	             Done   it has its colour
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Extents = require(ReplicatedStorage.Modules.Extents)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Log = require(ReplicatedStorage.Modules.Log).scope("Canvas")
local Rules = require(ReplicatedStorage.Configurations.Rules)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Canvas = {}

Canvas.Objects = {} :: { [string]: any } -- by id
Canvas.List = {} :: { any }
Canvas.Splashed = Signal.new() -- (object, player, base)
Canvas.Finished = Signal.new() -- (object, hands, last player or nil)
Canvas.Cleared = Signal.new() -- (object, whether it had its colour)

local dice = Random.new()

-- Splashes of one colour a thing wants, more when many painters are around
local function need(object: any): number
	local steps = math.max(0, (#Players:GetPlayers() - 1) // Rules.Need.PlayersPerStep)
	return math.min(object.Base * (1 + steps), math.max(object.Base, Rules.Need.Most))
end

local function write(object: any)
	local model = object.Model
	for _, base in Hues.Base do
		model:SetAttribute(base, object.Left[base])
	end
	model:SetAttribute("Hue", object.Hue)
	model:SetAttribute("Total", object.Total)
	model:SetAttribute("Done", object.Done)
end

local function reset(object: any)
	local count = need(object)
	object.Left = {}
	object.Total = 0
	for base in Hues.List[object.Hue].Mix do
		object.Left[base] = count
		object.Total += count
	end
	object.Hands = {}
	object.Done = false
end

local function register(model: Model)
	local id = model:GetAttribute("Id")
	local hue = model:GetAttribute("Hue")
	if type(id) ~= "string" or not Hues.List[hue] or Canvas.Objects[id] then
		Log.warn(`{model:GetFullName()} cannot be painted: id {id}, hue {hue}`)
		return
	end
	local choices = {}
	for name in string.gmatch(tostring(model:GetAttribute("Choices") or ""), "%a+") do
		if Hues.List[name] then
			table.insert(choices, name)
		end
	end
	local object = {
		Id = id,
		Model = model,
		District = model:GetAttribute("District"),
		Kind = model:GetAttribute("Kind"),
		Fn = model:GetAttribute("Fn"),
		Keep = model:GetAttribute("Keep") == true,
		Gateway = model:GetAttribute("Gateway"),
		Villager = model:GetAttribute("Villager"),
		Landmark = model:GetAttribute("Landmark") == true,
		Base = model:GetAttribute("Need") or 1,
		Hue = hue,
		Choices = choices,
		Box = Extents.of(model),
		Position = model:GetPivot().Position,
	}
	reset(object)
	write(object)
	Canvas.Objects[id] = object
	table.insert(Canvas.List, object)
end

-- One splash. Returns whether the thing wanted it.
function Canvas.splash(object: any, base: string, player: Player): boolean
	local left = object.Left[base]
	if object.Done or not left or left < 1 then
		return false
	end
	object.Left[base] = left - 1
	object.Hands[player] = (object.Hands[player] or 0) + 1
	object.Model:SetAttribute(base, left - 1)
	Canvas.Splashed:Fire(object, player, base)
	for _, rest in object.Left do
		if rest > 0 then
			return true
		end
	end
	Canvas.finish(object, player)
	return true
end

-- Gives a thing its colour. Without a player it was the wave of a blooming district.
function Canvas.finish(object: any, player: Player?)
	if object.Done then
		return
	end
	for base in object.Left do
		object.Left[base] = 0
	end
	object.Done = true
	write(object)
	Canvas.Finished:Fire(object, object.Hands, player)
end

-- Takes the colour away again. With `change` it asks for another one than before.
function Canvas.clear(object: any, change: boolean?)
	if object.Keep then
		return
	end
	if change and #object.Choices > 1 then
		local others = {}
		for _, hue in object.Choices do
			if hue ~= object.Hue then
				table.insert(others, hue)
			end
		end
		object.Hue = if #others > 0 then others[dice:NextInteger(1, #others)] else object.Hue
	end
	local was = object.Done
	reset(object)
	write(object)
	Canvas.Cleared:Fire(object, was)
end

function Canvas.villager(name: string): any
	for _, object in Canvas.List do
		if object.Villager == name then
			return object
		end
	end
	return nil
end

-- Has anybody painted a way out of the village yet?
function Canvas.openWay(): boolean
	for _, object in Canvas.List do
		if object.Gateway and object.Done then
			return true
		end
	end
	return false
end

-- What the deed of finishing this thing looks like to tasks and story
function Canvas.describe(object: any): { [string]: any }
	local hue = object.Hue
	return {
		Hue = hue,
		Kind = object.Kind,
		District = object.District,
		Villager = object.Villager,
		Gateway = object.Gateway ~= nil,
		Warm = hue == "Red" or hue == "Orange",
		Cold = hue == "Blue" or hue == "Violet",
		Mixed = #Hues.parts(hue) > 1,
		Animal = object.Fn == "Creature",
		House = object.Model:FindFirstAncestor("Buildings") ~= nil,
	}
end

function Canvas.Init()
	for _, model in CollectionService:GetTagged("Paintable") do
		register(model)
	end
	table.sort(Canvas.List, function(a, b)
		return a.Id < b.Id
	end)
end

return Canvas
