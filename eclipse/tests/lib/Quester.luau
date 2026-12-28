--!nonstrict
--[[
	Quester
	Plays quests the way a player would, minus the walking: goes where the objective is, uses
	the real prompts and dialogue choices, and fights with a lot of borrowed strength.
]]
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3

local Quester = {}
Quester.__index = Quester

function Quester.new(world, actor)
	local self = setmetatable({ world = world, actor = actor, services = world.services }, Quester)
	self.QuestConfig = world:config("QuestConfig")
	self.QuestLogic = world:shared("QuestLogic")
	self.Layout = world:config("WorldLayout")
	self.Content = world:config("WorldContent")
	self.Enemies = world:config("EnemyConfig")
	self.dialogue = actor:listen("Dialogue")
	return self
end

-- Teleports next to an interactive object and uses its prompt.
function Quester:use(root)
	if not self.actor:living() then
		self.world:run(2.4)
		self.actor:send("Respawn")
		self.world:run(4)
	end
	local prompt = root:FindFirstChildOfClass("ProximityPrompt")
	assert(prompt, "no prompt on " .. root.Name)
	self.actor:teleport(root.Position + Vector3.new(3.5, 2, 3.5))
	self.world.emulator:trigger(self.actor.client, prompt)
	self.world:run(0.12)
end

function Quester:object(name)
	local holder = self.world.workspace.InteractiveObjects:FindFirstChild(name)
	return holder and (holder:IsA("BasePart") and holder or holder:FindFirstChild("Root"))
end

-- Talks and picks the first choice whose kind is listed, until the conversation ends.
function Quester:talk(npc, wanted)
	local part = self.world.workspace.NPCs:FindFirstChild(npc)
	if not part then
		return false
	end
	table.clear(self.dialogue)
	self:use(part)
	for _ = 1, 6 do
		local message = self.dialogue[#self.dialogue]
		local node = message and message[1]
		if not node then
			return true
		end
		local pick
		for index, choice in node.Choices do
			if wanted[choice.Kind] and (choice.Quest == nil or wanted.Quest == nil or choice.Quest == wanted.Quest) then
				pick = pick or index
			end
		end
		if not pick then
			self.actor:send("DialogueClose")
			self.world:run(0.1)
			return false
		end
		self.actor:send("DialogueChoice", npc, node.Node, pick)
		self.world:run(0.15)
	end
	return true
end

function Quester:strike(target, multiplier)
	self.world:server(function()
		self.services.CombatService.restore(self.actor.player)
		self.services.CombatService.invulnerable(self.actor.player, 3)
		self.services.CombatService.damage(self.actor.player, target, { Multiplier = multiplier, Source = "Attack" })
	end)
end

function Quester:campsFor(objective)
	local list = {}
	for _, camp in self.Content.Camps do
		local region = self.Layout.regionAt(camp.Position)
		if not objective.Region or objective.Region == region then
			for _, entry in camp.Enemies do
				local config = self.Enemies.get(entry[1])
				if
					(objective.Family and config.Family == objective.Family)
					or (objective.Enemy and (objective.Enemy == entry[1] or objective.Enemy == config.Base))
					or (objective.Elite and config.Elite)
				then
					table.insert(list, camp)
					break
				end
			end
		end
	end
	return list
end

function Quester:hunt(objective, done)
	local camps = self:campsFor(objective)
	assert(#camps > 0, "nobody to hunt: " .. objective.Text)
	for round = 1, 6 do
		for _, camp in camps do
			if done() then
				return true
			end
			self.actor:teleport(camp.Position + Vector3.new(0, 6, 0))
			self.world:run(1.2)
			for _, enemy in table.clone(self.services.EnemyService.All) do
				local config = enemy.Config
				local wanted = (objective.Family and config.Family == objective.Family)
					or (objective.Enemy and (objective.Enemy == config.Id or objective.Enemy == config.Base))
					or (objective.Elite and config.Elite)
				if enemy.Alive and wanted and (enemy.Position - self.actor:position()).Magnitude < 90 then
					self:strike(enemy, 1e4)
					self.world:run(0.05)
				end
			end
		end
		if done() then
			return true
		end
		self.world:run(60)
		local _ = round
	end
	return done()
end

function Quester:boss(id)
	local fight = self.services.BossService.Fights[id]
	local arena = self.Layout.Arenas[id]
	self.world:run(60, function()
		return fight.State == "Idle"
	end)
	self.actor:state().Taken = 0
	self.actor:teleport(arena.Gate + arena.ExitFacing * 8 + Vector3.new(0, 4, 0))
	local gate = self.world.workspace.InteractiveObjects["BossGate_" .. id]
	self.world.emulator:trigger(self.actor.client, gate.Root:FindFirstChildOfClass("ProximityPrompt"))
	self.world:run(9, function()
		return fight.State == "Fighting"
	end)
	for _ = 1, 40 do
		if fight.State ~= "Fighting" then
			break
		end
		self:strike(fight.Boss, 1e3)
		self.world:run(1.5)
	end
	self.world:run(12)
	self.actor:state().Taken = nil
end

function Quester:objective(quest, index)
	local actor, services = self.actor, self.services
	local objective = quest.Objectives[index]
	local function active()
		return actor:data().Quests.Active[quest.Id]
	end
	local function done()
		local entry = active()
		return entry == nil or self.QuestLogic.objectiveDone(quest, entry, index)
	end
	local kind = objective.Type
	if kind == "Attune" then
		self:use(self:object("Waystone_" .. objective.Waystone))
	elseif kind == "Kill" then
		self:hunt(objective, done)
	elseif kind == "Boss" then
		self:boss(objective.Boss)
	elseif kind == "Reach" or kind == "Discover" then
		for _, landmark in self.Layout.Landmarks do
			if landmark.Id == objective.Landmark or (objective.Ids and table.find(objective.Ids, landmark.Id)) then
				actor:teleport(landmark.Position + Vector3.new(0, 4, 0))
				self.world:run(0.8)
			end
		end
	elseif kind == "Talk" then
		self:talk(objective.Npc, { Continue = true, Talk = true, Quest = quest.Id })
	elseif kind == "Kindle" then
		for _, id in objective.Ids do
			self:use(assert(self:object("Flame_" .. id), "no flame " .. id))
		end
	elseif kind == "Interact" then
		for _, id in objective.Ids or { objective.Id } do
			self:use(assert(self:object("Inspect_" .. id), "no inspectable " .. id))
		end
	elseif kind == "Upgrade" then
		self.world:server(function()
			services.PlayerData.add(actor.player, "Gold", 100000)
			for _, material in { "EclipseShard", "GraveIron", "MoonDew", "DeepCrystal", "SkyFeather", "VoidEssence" } do
				services.PlayerData.add(actor.player, "Inventory.Materials." .. material, 500)
			end
		end)
		actor:teleport(self.world.workspace.NPCs.Bram.Position + Vector3.new(4, 2, 4))
		for _ = 1, objective.Count do
			actor:send("UpgradeItem", actor:data().Equipment.Weapon)
			self.world:run(0.3)
		end
	elseif kind == "Counter" then
		if objective.Stat == "Echoes" then
			for _, echo in self.Content.Echoes do
				if not done() then
					self:use(self:object("Echo_" .. echo[1]))
				end
			end
		elseif objective.Stat == "Chests" then
			for _, chest in self.Content.Chests do
				if not done() then
					self:use(self:object("Chest_" .. chest[1]))
				end
			end
		else
			self.world:server(function()
				services.AchievementService.count(actor.player, objective.Stat, objective.Count)
			end)
			self.world:run(0.1)
		end
	end
	return done(), objective.Text
end

-- Works through every objective of a running quest and hands it in.
function Quester:finish(quest)
	local actor = self.actor
	for _ = 1, 14 do
		local active = actor:data().Quests.Active[quest.Id]
		if not active then
			break
		end
		local live = self.QuestLogic.live(quest, active)
		if #live == 0 then
			if quest.TurnIn then
				self:talk(quest.TurnIn, { TurnIn = true, Quest = quest.Id })
			end
			break
		end
		local ok, text = self:objective(quest, live[1])
		if not ok then
			return false, text
		end
	end
	if quest.Type == "Daily" then
		return actor:data().Quests.Daily.Done[quest.Id] == true, "not completed"
	end
	return actor:data().Quests.Completed[quest.Id] ~= nil, "not completed"
end

function Quester:start(quest)
	if self.actor:data().Quests.Active[quest.Id] then
		return true
	end
	if quest.Giver then
		self:talk(quest.Giver, { Accept = true, Offer = true, Quest = quest.Id })
		if not self.actor:data().Quests.Active[quest.Id] then
			-- A story beat may come first; ask again
			self:talk(quest.Giver, { Accept = true, Offer = true, Back = true, Quest = quest.Id })
		end
	end
	return self.actor:data().Quests.Active[quest.Id] ~= nil
end

return Quester
