--[[
	Poses rigs in a grid and exports them for the preview renderer.
	usage: lune run tests/render/rigs.luau <place> <out.json> <sheet.json>

	sheet.json: { "columns": 9, "spacing": 7, "rowHeight": 9, "yaw": 35, "rows": [
	  { "rig": "Person", "options": {...}, "clip": "Sword1" },
	  { "rig": "Person", "options": {...}, "move": { "Speed": 17, "Sprint": 0 } },
	  { "cells": [ {...}, {...} ] }        one spec per column
	] }
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Emulator = require("../emulator/Emulator")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local place, out, sheetPath = process.args[1], process.args[2], process.args[3]
local sheet = serde.decode("json", fs.readFile(sheetPath))
local emulator = Emulator.new(place, {})
local function module(path)
	return emulator:serverModule("ReplicatedStorage/" .. path)
end
local RigBuilder, Keys, Clips = module("Shared/Rig/RigBuilder"), module("Shared/Rig/Keys"), module("Shared/Rig/Clips")
local Locomotion = module("Shared/Rig/Locomotion")
local Gaits = emulator.dm:GetService("ReplicatedStorage").Shared.Rig:FindFirstChild("Gaits") and module("Shared/Rig/Gaits")
local NpcConfig = module("Configurations/NpcConfig")
local EnemyConfig = module("Configurations/EnemyConfig")
local BossConfig = module("Configurations/BossConfig")

local columns, spacing, rowHeight = sheet.columns or 9, sheet.spacing or 7, sheet.rowHeight or 9
local done, failure = false, nil

local function round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end
local materials, materialIndex, parts, lights = {}, {}, {}, {}

local function export(model)
	for _, instance in model:GetDescendants() do
		local class = instance.ClassName
		if (class == "Part" or class == "WedgePart" or class == "CornerWedgePart") and instance.Transparency < 0.99 then
			local shape = if class == "WedgePart" then 1 elseif class == "CornerWedgePart" then 4 else 0
			if class == "Part" then
				local name = instance.Shape.Name
				shape = if name == "Cylinder" then 2 elseif name == "Ball" then 3 else 0
				if instance:FindFirstChildOfClass("SpecialMesh") then
					shape = 3
				end
			end
			local material = instance.Material.Name
			if not materialIndex[material] then
				table.insert(materials, material)
				materialIndex[material] = #materials - 1
			end
			local s, color = instance.Size, instance.Color
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = instance.CFrame:GetComponents()
			table.insert(parts, {
				shape, materialIndex[material],
				round(x), round(y), round(z), round(r00), round(r01), round(r02), round(r10), round(r11), round(r12), round(r20), round(r21), round(r22),
				round(s.X), round(s.Y), round(s.Z), round(color.R), round(color.G), round(color.B), round(instance.Transparency), 1,
			})
		end
	end
end

local function resolveOptions(row)
	local options = {}
	for key, value in row.options or {} do
		options[key] = value
	end
	if row.npc then
		options.Look = NpcConfig.get(row.npc).Look
	end
	if row.enemy then
		local enemy = EnemyConfig.get(row.enemy)
		options.Palette = EnemyConfig.Palettes[enemy.Palette or "Default"]
		options.Scale = enemy.Scale
		return enemy.Rig, options
	end
	if row.boss then
		local boss = BossConfig.Bosses[row.boss]
		options.Scale = boss.Scale
		return boss.Rig, options
	end
	return row.rig or "Person", options
end

Emulator.Scheduler.spawnIn(emulator.server, function()
	for rowIndex, source in sheet.rows do
		local count = if source.cells then #source.cells else source.count or columns
		for column = 1, count do
			local row = if source.cells then source.cells[column] else source
			local name, options = resolveOptions(row)
			local clip = if row.clip then Clips.get(row.clip) else nil
			assert(not row.clip or clip, `no clip {row.clip}`)
			local rig = RigBuilder.build(name, options)
			local pose = {}
			if rig.Targets then
				rig.Targets.HandR = nil
			end
			local t = if source.cells then row.at or 0 elseif count > 1 then (column - 1) / (count - 1) else 0
			if row.base then
				Keys.sample(Clips.get(row.base), 0, pose)
			end
			if clip then
				local from, to = row.from or 0, row.to or clip.Duration
				Keys.sample(clip, from + (to - from) * t * (if clip.Loop then 0.999 else 1), pose)
				if clip.Two then
					Keys.gripLeft(pose)
				end
			end
			if row.move then
				local state = { Speed = 0, Direction = Vector3.new(0, 0, -1), Phase = 0, Sprint = 0, Armed = 0, Lean = 0, Time = 0 }
				for key, value in row.move do
					state[key] = if key == "Direction" then Vector3.new(value[1], value[2], value[3]) else value
				end
				state.Phase = (column - 1) / count
				state.Time = (column - 1) / count * 3
				local gait = rig.Info.Gait
				if gait and Gaits then
					Gaits.sample(gait, state, pose, rig.Info)
				else
					Locomotion.sample(state, pose)
				end
			end
			if row.special then
				local fn = Locomotion[row.special]
				fn(table.unpack(row.args and row.args[column] or {}), pose)
			end
			local yaw = math.rad(row.yaw or sheet.yaw or 35)
			local root = CFrame.new(-(column - 1) * (row.spacing or spacing), -(rowIndex - 1) * rowHeight, 0) * CFrame.Angles(0, yaw, 0)
			for _ = 1, 40 do
				rig:Apply(root, pose, 1 / 30)
			end
			export(rig.Model)
			if column == 1 or source.cells then
				print(string.format("%-28s %3d parts", `{name} {row.clip or row.base or "move"}`, #rig.Parts))
			end
			rig:Destroy()
		end
	end
	done = true
end)
emulator:run(5, function()
	return done or #Emulator.Scheduler.errors > 0
end)
if emulator:reportErrors() > 0 then
	process.exit(1)
end
fs.writeFile(out, serde.encode("json", { materials = materials, parts = parts, lights = lights }))
local width, height = (columns - 1) * spacing, (#sheet.rows - 1) * rowHeight
local aspect = (sheet.size and sheet.size[1] or 1600) / (sheet.size and sheet.size[2] or 900)
local fov = 14
local need = math.max(height + rowHeight * 1.05, (width + spacing * 1.2) / aspect)
local distance = need / 2 / math.tan(math.rad(fov / 2))
local center = { -width / 2, -height / 2 + (sheet.lift or rowHeight * 0.32), 0 }
fs.writeFile(out .. ".shot.json", serde.encode("json", {
	[sheet.name or "rigs"] = {
		eye = { center[1], center[2] + distance * math.sin(math.rad(sheet.pitch or 6)), -distance * math.cos(math.rad(sheet.pitch or 6)) },
		target = center,
		fov = fov,
		size = sheet.size or { 1600, 900 },
		terrain = false,
		sky = false,
		background = { 0.13, 0.13, 0.18 },
		shadows = false,
		exposure = 1.5,
		light = { fogDensity = 0, ambientPower = 1.6, keyPower = 2.6, keyDir = { -0.45, 0.6, -0.7 }, key = { 1, 0.96, 0.92 }, ambient = { 0.55, 0.56, 0.72 } },
	},
}))
