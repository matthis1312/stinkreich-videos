--!nonstrict
--[[
	Secrets
	The torn pages of Quill's sketchbook. They hang in places that are not easy to reach;
	whoever touches one has found it, for good.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(script.Parent)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local TableUtil = require(ReplicatedStorage.Modules.TableUtil)

local Secrets = {}

Secrets.Pages = {} :: { any }

local REACH = 6.5

local function look()
	for _, player in Players:GetPlayers() do
		local root = Game.PlayerManager.root(player)
		local data = Game.DataManager.data(player)
		if not root or not data then
			continue
		end
		for _, page in Secrets.Pages do
			if not data.Sketches[page.Id] and (root.Position - page.Position).Magnitude < REACH then
				Game.DataManager.set(player, "Sketches." .. page.Id, true)
				Net.fire(player, "Notice", "Sketch", { Id = page.Id, Count = TableUtil.count(data.Sketches), Of = #Secrets.Pages })
				Game.Rewards.give(player, Rules.Reward.Sketch.Drops, Rules.Reward.Sketch.Xp, "Sketch", page.Position)
				Game.Deeds.note(player, "Sketch", { Id = page.Id })
			end
		end
	end
end

function Secrets.Init()
	for _, model in CollectionService:GetTagged("LostSketch") do
		table.insert(Secrets.Pages, { Id = model:GetAttribute("Id"), Position = model:GetPivot().Position })
	end
end

function Secrets.Start()
	task.spawn(function()
		while true do
			task.wait(0.2)
			look()
		end
	end)
end

return Secrets
