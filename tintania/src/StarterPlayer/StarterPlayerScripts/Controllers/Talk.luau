--!nonstrict
--[[
	Talk
	Conversations with the villagers. Nobody is held in place: who walks away simply ends it.

		Talk.Near      a villager in colour who is close enough to talk to
		Talk.Current   { Name, Villager, Text, Window, Last } while somebody speaks
		Talk.Changed   (current)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent)
local Errands = require(ReplicatedStorage.Configurations.Errands)
local Net = require(ReplicatedStorage.Modules.Net)
local Signal = require(ReplicatedStorage.Modules.Signal)
local Villagers = require(ReplicatedStorage.Configurations.Villagers)

local Talk = {}

Talk.Near = nil :: any
Talk.Current = nil :: any
Talk.Changed = Signal.new()

local REACH, LEAVE = 11, 17
local VIEW, CLOSE = 70, 58 -- field of view while walking and while talking

local greeted: { [string]: boolean } = {}
local turn: { [string]: number } = {}
local queue: { any } = {}
local speaker: any = nil
local nextLook = 0

local function distance(object: any): number
	return (object.Position - Client.Movement.position()).Magnitude
end

-- What somebody says now: hello the first time, then what helps with the story, then a
-- little of their own life
local function lines(name: string): { any }
	local villager: any = Villagers[name]
	local list = {}
	if not greeted[name] then
		greeted[name] = true
		table.insert(list, villager.Hello)
	end
	local progress = Client.State.get("Story")
	local step = progress and Errands.Story[progress.Step]
	local hint = step and villager.Story and villager.Story[step.Id]
	if hint then
		table.insert(list, hint)
	else
		turn[name] = (turn[name] or 0) % #villager.Lines + 1
		table.insert(list, villager.Lines[turn[name]])
	end
	return list
end

local function say()
	local text = table.remove(queue, 1)
	if not text then
		return Talk.stop()
	end
	local villager: any = Villagers[speaker.Villager]
	Talk.Current = { Name = villager.Name, Job = villager.Job, Villager = speaker.Villager, Text = text, Object = speaker, Window = if #queue == 0 then villager.Window else nil, Last = #queue == 0 }
	Client.Alive.hop(speaker.Model, 0.35)
	Talk.Changed:Fire(Talk.Current)
end

function Talk.start(object: any)
	if Talk.Current or not object or not object.Done or not Villagers[object.Villager] then
		return
	end
	speaker = object
	queue = lines(object.Villager)
	Net.send("Talk", object.Villager)
	say()
end

function Talk.next()
	if Talk.Current then
		Client.Sounds.play("Page")
		say()
	end
end

function Talk.stop()
	if Talk.Current then
		Talk.Current = nil
		speaker = nil
		table.clear(queue)
		Talk.Changed:Fire(nil)
	end
end

function Talk.Init()
	Client.Device.Pressed:Connect(function(action: string)
		if action == "Talk" then
			if Talk.Current then
				Talk.next()
			elseif Talk.Near then
				Talk.start(Talk.Near)
			end
		elseif action == "Back" and Talk.Current then
			Talk.stop()
		end
	end)
end

function Talk.Update(dt: number)
	nextLook -= dt
	if nextLook <= 0 then
		nextLook = 0.15
		local position = Client.Movement.position()
		local object, gap = Client.Canvas.nearest(position, function(object)
			return object.Villager ~= nil
		end)
		local close = object ~= nil and gap < REACH and Client.Movement.Root ~= nil
		Talk.Near = if close and object.Done then object else nil
		if speaker and (distance(speaker) > LEAVE or not speaker.Done) then
			Talk.stop()
		end
	end
	local camera = Workspace.CurrentCamera
	local goal = if Talk.Current then CLOSE else VIEW + 9 * Client.Movement.Fast
	if math.abs(camera.FieldOfView - goal) > 0.05 then
		camera.FieldOfView += (goal - camera.FieldOfView) * math.min(1, dt * 6)
	end
end

return Talk
