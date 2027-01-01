--!nonstrict
--[[
	WorldBuilder
	Generates the entire world: terrain, architecture, props. Runs once at server start,
	or once in Studio from the command bar to bake the result into the place file:

		require(game.ServerScriptService.WorldService.WorldBuilder).build()

	A baked world is detected through the WorldVersion attribute and not rebuilt.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PartKit = require(ReplicatedStorage.Modules.PartKit)
local TerrainField = require(ReplicatedStorage.Shared.TerrainField)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)
local Detail = require(script.Parent.Detail)
local Nature = require(script.Parent.Kits.Nature)
local Radiance = require(script.Parent.Radiance)
local TerrainBuilder = require(script.Parent.TerrainBuilder)
local Log = require(ReplicatedStorage.Modules.Log).scope("World")

local WorldBuilder = {}
WorldBuilder.Version = 2

local REGIONS = { "FallenKingdom", "CelestialForest", "VoidLands", "SkyKingdom", "ForgottenDepths" }

local function progress(fraction, label)
	Workspace:SetAttribute("WorldProgress", math.floor(fraction * 1000) / 1000)
	Workspace:SetAttribute("WorldStage", label)
end

-- True when the ground at (x, z) is open land a tree or rock may stand on.
local function site(x, z)
	local height, water, road, _, building, crack = TerrainField.sample(x, z)
	return {
		Height = height,
		Slope = TerrainField.slope(x, z),
		Free = road < 0.12 and building < 0.16 and crack < 0.05 and (water == nil or height > water + 1),
	}
end

function WorldBuilder.isBuilt()
	return Workspace:GetAttribute("WorldVersion") == WorldBuilder.Version
end

function WorldBuilder.build(options)
	options = options or {}
	if WorldBuilder.isBuilt() and not options.Force then
		progress(1, "Ready")
		return
	end
	local started = os.clock()
	local regionsFolder = Workspace:WaitForChild("Regions")
	regionsFolder:ClearAllChildren()
	local terrain = Workspace.Terrain

	if options.Terrain ~= false then
		terrain:Clear()
		progress(0, "Shaping the land")
		TerrainBuilder.build(terrain, function(fraction)
			progress(fraction * 0.7, "Shaping the land")
		end)
	end

	local ctx = {
		terrain = terrain,
		ground = TerrainField.height,
		site = site,
		log = Log.debug,
		yield = function()
			task.wait()
		end,
	}
	local regionList = options.Regions or REGIONS
	for index, name in regionList do
		local module = script.Parent.Regions:FindFirstChild(name)
		if module then
			progress(0.7 + 0.3 * (index - 1) / #regionList, "Raising " .. name)
			local folder = PartKit.folder(nil, name)
			local before = PartKit.Created
			require(module).build(folder, ctx)
			for _, lookout in WorldLayout.Lookouts do
				if lookout.Region == name then
					local ground = if lookout.Cavern then TerrainField.cavern(lookout.X, lookout.Z) else TerrainField.height(lookout.X, lookout.Z)
					Nature.lookout(folder, lookout, ground)
				end
			end
			Radiance.apply(folder)
			local ornaments = Detail.apply(folder)
			folder.Parent = regionsFolder
			Log.debug(`{name}: {PartKit.Created - before} parts, {ornaments} of them ornaments`)
			task.wait()
		end
	end
	Workspace:SetAttribute("WorldVersion", WorldBuilder.Version)
	progress(1, "Ready")
	Log.info(`World ready: {PartKit.Created} parts in {math.floor((os.clock() - started) * 10) / 10}s`)
end

return WorldBuilder
