--!nonstrict
--[[
	Plays the real game with a real client and saves what is on its screen: the interface and
	the world behind it. tests/render/shots.sh turns the files into pictures.

		lune run tests/render/screens.luau <out folder> <device> [name,name,...]

	device: pc, tablet, phone, pad. LANGUAGE=de for German.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Layout = require("../../../eclipse/tests/emulator/Layout")
local Scene = require("./scene")
local Ui = require("../../../eclipse/tests/render/ui")

local Vector2, Vector3 = roblox.Vector2, roblox.Vector3
local out, device, wanted = process.args[1], process.args[2] or "pc", process.args[3]

local DEVICES = {
	pc = { viewport = Vector2.new(1600, 900) },
	pad = { viewport = Vector2.new(1600, 900), gamepad = true },
	tablet = { viewport = Vector2.new(1180, 820), touch = true },
	phone = { viewport = Vector2.new(844, 390), touch = true, notch = 47 },
}
local only = nil
if wanted and wanted ~= "" then
	only = {}
	for name in string.gmatch(wanted, "[^,]+") do
		only[name] = true
	end
end
local function need(...)
	if not only then
		return true
	end
	for _, name in { ... } do
		if only[name] then
			return true
		end
	end
	return false
end

local world = Harness.boot({ Client = true })
local options = DEVICES[device]
local actor = world:join("Ayla", options)
if options.notch then
	Layout.notches[actor.client.dm] = options.notch
end
local pilot = Pilot.new(world, actor)
local C = pilot.c

local saved = {}
local function shot(name, scene)
	if not need(name) then
		return
	end
	Ui.write(actor.client, `{out}/{device}_{name}.ui.json`)
	if scene ~= false then
		Scene.write(actor.client, `{out}/{device}_{name}.scene.json`)
	end
	table.insert(saved, `{device}_{name}` .. (if scene == false then " plain" else ""))
end

if need("loading") then
	world:run(0.6)
	shot("loading", false)
end
world:run(20, function()
	return actor.client.player:GetAttribute("Curtain") == true
end)
pilot:wake()
world:run(2.2)
shot("title")
if need("dream", "titleSettings") then
	world:run(4.2)
	shot("dream")
	pilot:call(C.Interface.open, "Settings")
	world:run(0.6)
	shot("titleSettings")
	pilot:call(C.Interface.close)
	world:run(0.2)
end
pilot:play()
if process.env.LANGUAGE == "de" then
	pilot:call(C.Settings.set, "Language", 2)
	world:run(0.5)
end
world:run(1.1)
shot("arrive")
world:run(4)
shot("start")

local data = actor:data()
if need("aim") then
	actor:fill(12)
	local planter = nil
	for _, object in C.Canvas.List do
		if object.Model.Name == "Planter" and not object.Done then
			planter = planter or object
		end
	end
	actor:teleport(planter.Position + Vector3.new(6, 4, 12))
	world:run(0.3)
	pilot:look((planter.Position - pilot:position()) * Vector3.new(1, 0, 1))
	world:run(0.1)
	pilot:aim(planter.Position)
	world:run(0.6)
	shot("aim")
end
if need("bloom", "painted", "glide") then
	for _, object in world.game.Canvas.List do
		if object.District == "Village" then
			world:server(world.game.Canvas.finish, object, nil)
		end
	end
	world:server(world.game.Districts.bloom, "Village")
	actor:teleport(Vector3.new(10, 14, 66), Vector3.new(-0.1, 0, -1))
	pilot:look(Vector3.new(-0.2, 0, -1))
	world:run(1.6)
	shot("bloom")
	world:run(6)
	shot("painted")
	if need("glide") then
		actor:teleport(Vector3.new(4, 46, 74), Vector3.new(-0.1, 0, -1))
		pilot:press(roblox.Enum.KeyCode.Space)
		world:run(0.9)
		shot("glide")
		pilot:release(roblox.Enum.KeyCode.Space)
		world:run(2)
	end
end

-- Somebody who has played for a while, for the windows
world:server(function()
	data.Drops = 2450
	data.Level = 9
	data.Xp = 180
	data.Owned.Swift, data.Owned.Daisy, data.Owned.Party = true, true, true
	for _, id in { "Fleck", "Berry", "Sunny", "Moss", "Drip" } do
		data.Tintlings[id] = true
	end
	for _, id in { "Village_1", "Village_3", "Meadow_1", "Bay_2" } do
		data.Sketches[id] = true
	end
	for _, id in { "Village", "Meadow", "Bay" } do
		data.Places[id] = true
	end
	data.Story.Step, data.Story.Count = 6, 3
	data.Stats.Thing, data.Stats.Splash = 64, 180
end)
world:server(function()
	world:module("Net").fire(actor.player, "Profile", data, {})
end)
world:run(1)
local function window(name, view, argument)
	if not need(name) then
		return
	end
	pilot:call(C.Interface.open, view, argument)
	world:run(0.6)
	shot(name)
	pilot:call(C.Interface.close)
	world:run(0.3)
end
window("atelier", "Atelier")
window("atelierHat", "Atelier", { Kind = "Hat" })
window("atelierPots", "Atelier", { Kind = "Pots" })
window("tintlings", "Sketchbook", { Tab = "Tintlings" })
window("pages", "Sketchbook", { Tab = "Pages" })
window("stamps", "Sketchbook", { Tab = "Stamps" })
window("tasks", "Tasks")
window("map", "Map")
window("settings", "Settings")

if need("talk", "near") then
	local quill = nil
	for _, object in C.Canvas.List do
		if object.Villager == "Quill" then
			quill = object
		end
	end
	world:server(world.game.Canvas.finish, world.game.Canvas.Objects[quill.Id], nil)
	actor:teleport(quill.Position + Vector3.new(2, 3, 9), Vector3.new(0, 0, -1))
	pilot:look((quill.Position - pilot:position()) * Vector3.new(1, 0, 1))
	world:run(1.5)
	shot("near")
	pilot:call(C.Talk.start, quill)
	world:run(1.6)
	shot("talk")
end
fs.writeFile(`{out}/{device}.list`, table.concat(saved, "\n") .. "\n")
for key, count in C.Strikes do
	print("FAILED", key, count)
end
world.emulator:reportErrors(6)
process.exit(0)
