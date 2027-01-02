--!nonstrict
--[[
	Relic kit: the small things people are sent to look for. Each one can be seen before
	anybody asks for it, and disappears for whoever took it (Controllers/Interaction), so
	a quest never points at an empty spot with a sparkle.

	Attributes of a relic: Id and Quest as in WorldContent.Inspectables; `Early` = false if
	it only appears once the quest runs, `Lasting` = true if it grows back afterwards.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartKit = require(ReplicatedStorage.Modules.PartKit)
local Exotic = require(script.Parent.Exotic)
local P = require(script.Parent.Palette)

local CF = CFrame.new
local A = CFrame.Angles
local rad = math.rad
local rgb = Color3.fromRGB
local M = Enum.Material

local Relics = {}

local function paint(color: Color3, material: Enum.Material?, extra: any?): any
	local style: any = { Color = color, Material = material or M.SmoothPlastic, Collide = false, Query = false, Shadow = false }
	for key, value in extra or {} do
		style[key] = value
	end
	return style
end

local builders: { [string]: (Model, CFrame, Random) -> () } = {}

-- Bell mushrooms that only come up between graves: pale stems, bruise-coloured hoods
builders.Gravecap = function(model, frame, rng)
	local B = PartKit.carver(model, frame, 1, paint(rgb(206, 200, 214)))
	local hood, gills, freckle = paint(rgb(98, 72, 128)), paint(rgb(224, 196, 236), M.Neon), paint(rgb(226, 214, 232))
	for index, spot in { { 0, 0, 1.15 }, { 0.62, 0.3, 0.72 }, { -0.5, 0.42, 0.82 }, { 0.16, -0.56, 0.5 }, { -0.62, -0.3, 0.42 } } do
		local x, z, tall = spot[1], spot[2], spot[3] * rng:NextNumber(0.9, 1.15)
		local lean = rng:NextNumber(-0.16, 0.16)
		B.taper({ x, 0, z }, { x + lean, tall + 0.1, z }, 0.1 + tall * 0.05, nil, 0.3)
		B.egg({ x + lean, tall, z }, { tall * 0.72, tall * 0.2, tall * 0.72 }, gills)
		B.egg({ x + lean, tall + tall * 0.2, z }, { tall * 0.84, tall * 0.62, tall * 0.84 }, hood, { lean * 60, 0, lean * -60 })
		if index <= 3 then
			B.ball({ x + lean + tall * 0.24, tall + tall * 0.4, z - tall * 0.18 }, tall * 0.06, freckle)
			B.ball({ x + lean - tall * 0.16, tall + tall * 0.44, z - tall * 0.2 }, tall * 0.045, freckle)
		end
	end
	B.egg({ 0, 0, 0 }, { 2.2, 0.3, 1.9 }, paint(rgb(64, 78, 70), M.Grass))
end

-- A splinter of a star: scorched ground, and light that will not lie still
builders.Star = function(model, frame, rng)
	local B = PartKit.carver(model, frame, 1, paint(rgb(58, 62, 84), M.Slate))
	for index = 0, 6 do
		local angle = index / 7 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local size = rng:NextNumber(0.34, 0.66)
		B.block({ math.cos(angle) * 1.4, size * 0.2, math.sin(angle) * 1.4 }, { size * 1.3, size, size }, nil, { rng:NextNumber(-20, 20), math.deg(-angle), rng:NextNumber(18, 40) })
	end
	B.egg({ 0, 0, 0 }, { 2.4, 0.14, 2.4 }, paint(rgb(30, 32, 52), M.Slate))
	local shard = PartKit.model(model, "Shard")
	local S = PartKit.carver(shard, frame * CF(0, 1.5, 0), 1, paint(rgb(214, 250, 255), M.Neon))
	for index = 0, 4 do
		-- Five uneven points; one of them broke off when it fell
		local angle = rad(90 + index * 72)
		local reach = if index == 3 then 0.34 else 0.8 - index * 0.05
		S.sheet({ math.cos(angle + 0.62) * 0.3, math.sin(angle + 0.62) * 0.3, 0 }, { math.cos(angle - 0.62) * 0.3, math.sin(angle - 0.62) * 0.3, 0 }, { math.cos(angle) * reach, math.sin(angle) * reach, 0 }, 0.16)
	end
	S.egg({ 0, 0, 0 }, { 0.62, 0.62, 0.34 })
	shard.WorldPivot = frame * CF(0, 1.5, 0)
	shard.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	shard:SetAttribute("Lift", 0.24)
	shard:SetAttribute("Turn", 38)
	shard:AddTag("Floater")
	PartKit.light(shard:FindFirstChildWhichIsA("BasePart") :: BasePart, rgb(150, 236, 255), 1.6, 12, false)
end

-- A library book that would rather stay out: it breathes, and lifts off a little
builders.Book = function(model, frame, rng)
	local covers = { rgb(122, 52, 66), rgb(58, 74, 136), rgb(70, 108, 96), rgb(138, 98, 52) }
	local tone = paint(covers[rng:NextInteger(1, #covers)], M.Fabric)
	local paper, gold = paint(rgb(236, 226, 200)), paint(P.SkyGold.Color, M.Metal)
	for _, side in { 1, -1 } do
		local wing = PartKit.model(model, if side == 1 then "Right" else "Left")
		local B = PartKit.carver(wing, frame * CF(0, 1.1, 0), 1, tone)
		B.block({ side * 0.62, 0, 0 }, { 1.24, 0.1, 1.7 })
		B.block({ side * 0.58, 0.12, 0 }, { 1.06, 0.16, 1.5 }, paper)
		B.block({ side * 0.5, 0.24, 0 }, { 0.92, 0.07, 1.44 }, paper, { 0, 0, side * 7 })
		B.block({ side * 1.12, 0, 0.72 }, { 0.26, 0.14, 0.28 }, gold)
		B.block({ side * 1.12, 0, -0.72 }, { 0.26, 0.14, 0.28 }, gold)
		for line = 0, 2 do
			B.block({ side * 0.58, 0.215, -0.4 + line * 0.34 }, { 0.72, 0.02, 0.05 }, paint(rgb(120, 104, 110)))
		end
		wing.WorldPivot = frame * CF(0, 1.1, 0)
	end
	local B = PartKit.carver(model, frame * CF(0, 1.1, 0), 1, tone)
	B.block({ 0.1, -0.2, 1.05 }, { 0.14, 0.04, 0.8 }, paint(rgb(214, 74, 92), M.Fabric), { 38, 8, 0 })
	model.WorldPivot = frame * CF(0, 1.1, 0)
	model:AddTag("Flutter")
end

-- A child's pendant with the sign of the sun, still on its chain
builders.TobinLocket = function(model, frame)
	local B = PartKit.carver(model, frame, 1, paint(rgb(236, 190, 110), M.Metal))
	B.eclipse({ 0, 0.34, 0 }, 0.3, paint(rgb(255, 214, 130), M.Neon), paint(rgb(40, 30, 46)), { 72, 18, 0 }, 6)
	local last = { 0.26, 0.36, 0.1 }
	for index = 1, 7 do
		local spot = { 0.26 + index * 0.16, 0.3 + math.sin(index * 1.4) * 0.05, 0.1 + math.sin(index * 0.9) * 0.34 }
		B.rod(last, spot, 0.035)
		last = spot
	end
end

-- A wound the size of a door
builders.Rift = function(model, frame, rng)
	Exotic.rift(model, frame * A(0, rng:NextNumber(0, 6), 0), 9, rgb(255, 96, 190))
	local B = PartKit.carver(model, frame, 1, paint(rgb(255, 130, 210), M.Neon))
	for index = 0, 4 do
		-- It weeps upwards
		local angle = index * 2.4
		local y = 2 + index * 1.5
		B.taper({ math.cos(angle) * 1.5, y, math.sin(angle) * 1.1 }, { math.cos(angle) * 1.5, y + 0.7, math.sin(angle) * 1.1 }, 0.1, nil, 0.3)
	end
end

local TRAITS: { [string]: { Early: boolean, Lasting: boolean } } = {
	Gravecap = { Early = true, Lasting = true },
	Star = { Early = false, Lasting = false },
	Book = { Early = true, Lasting = false },
	TobinLocket = { Early = false, Lasting = false },
	Rift = { Early = true, Lasting = false },
}

-- What stays behind for everybody.
local function scene(parent: Instance, frame: CFrame, kind: string)
	if kind ~= "TobinLocket" then
		return
	end
	local wood = PartKit.with(P.PlanksDark, { Collide = false })
	local B = PartKit.carver(PartKit.model(parent, "Floorboards"), frame, 1, wood)
	B.block({ 0, 0.03, 0 }, { 2, 0.06, 3 }, PartKit.with(P.DarkVoid, { Collide = false }))
	for index = -3, 3 do
		if math.abs(index) < 2 then
			-- Burnt through in the middle
			B.block({ index * 0.72, 0.14, 1.9 }, { 0.62, 0.16, 1.5 - index * 0.2 }, nil, { -3, index * 3, 0 })
			B.block({ index * 0.72, 0.14, -1.9 }, { 0.62, 0.16, 1.3 + index * 0.3 }, nil, { 4, index * -2, 0 })
		else
			B.block({ index * 0.72, 0.14, 0 }, { 0.64, 0.16, 5.4 }, nil, { 0, index, 0 })
		end
	end
	B.block({ 0.9, 0.3, 0.6 }, { 0.5, 0.12, 2 }, nil, { 8, 52, 6 })
end

function Relics.place(parent: Instance, position: Vector3, id: string, quest: string): Model?
	local kind = string.gsub(id, "%d+$", "")
	if string.sub(id, 1, 4) == "Rift" then
		kind = "Rift"
	end
	local build = builders[kind]
	if not build then
		return nil
	end
	local rng = Random.new(math.floor(position.X * 13 + position.Z * 7) % 1e6)
	local frame = CF(position) * A(0, rng:NextNumber(0, 6), 0)
	scene(parent, frame, kind)
	local model = PartKit.model(parent, "Relic_" .. id)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	build(model, frame, rng)
	model:SetAttribute("Id", id)
	model:SetAttribute("Quest", quest)
	model:SetAttribute("Early", TRAITS[kind].Early)
	model:SetAttribute("Lasting", TRAITS[kind].Lasting)
	model:AddTag("Relic")
	return model
end

return Relics
