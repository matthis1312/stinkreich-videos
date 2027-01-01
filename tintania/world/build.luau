--!nonstrict
--[[
	Builds the map of Tintania and writes it to build/*.rbxm, where Rojo picks it up.
		lune run world/build.luau            everything
		lune run world/build.luau preview    also build/map_sketch.json and map_painted.json
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Export = require("./lib/Export")
local Paper = require("./lib/Paper")
local Stage = require("./lib/Stage")

local World = { Paper = Paper, Stage = Stage }

-- True when nothing stands within `radius` of a place
function World.free(stage, x, z, radius)
	for _, item in stage.Items do
		if (x - item.X) ^ 2 + (z - item.Z) ^ 2 < (radius + item.Foot) ^ 2 then
			return false
		end
	end
	return true
end

local only = {}
for name in string.gmatch(process.args[2] or "", "[^,]+") do
	only[name] = true
end

for _, name in { "Village", "Meadow", "Bay", "Hills", "Isles", "Horizon" } do
	if fs.isFile(`world/districts/{name}.luau`) and (not next(only) or only[name]) then
		local before = Paper.Count
		require(`./districts/{name}`)(World)
		print(string.format("%-8s %5d parts", name, Paper.Count - before))
	end
end

if fs.isFile("world/assets.luau") then
	require("./assets")(World)
end

fs.writeDir("build")
for name, root in Stage.Roots do
	fs.writeFile(`build/{name}.rbxm`, roblox.serializeModel({ root }))
end

local paintable, need = 0, 0
for _, root in Stage.Roots do
	for _, item in root:GetDescendants() do
		if item:HasTag("Paintable") then
			paintable += 1
			need += item:GetAttribute("Need")
		end
	end
end
print(string.format("%d parts, %d things to paint", Paper.Count, paintable))
for _, text in Stage.Problems do
	print("  ! " .. text)
end

if process.args[1] == "preview" then
	for _, state in { "sketch", "painted" } do
		local roots = {}
		for _, root in Stage.Roots do
			table.insert(roots, root)
		end
		Export.write(`build/map_{state}.json`, { parts = Export.parts(roots, state) })
	end
end
