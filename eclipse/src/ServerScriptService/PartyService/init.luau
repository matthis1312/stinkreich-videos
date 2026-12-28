--!nonstrict
--[[
	PartyService
	Groups of up to four. Party members share kill credit and quest progress when close, see
	each other's health, and receive each other's healing.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)

local PartyService = {}

local MAX_MEMBERS = 4
local INVITE_SECONDS = 30

type Party = { Id: string, Leader: Player, Members: { Player } }

local parties: { [Player]: Party } = {}
local invites: { [Player]: { [Player]: number } } = {}
local nextId = 0

function PartyService.of(player: Player): Party?
	return parties[player]
end

-- Always contains the player themself.
function PartyService.members(player: Player): { Player }
	local party = parties[player]
	return if party then party.Members else { player }
end

local function broadcast(party: Party)
	local members = {}
	for _, member in party.Members do
		table.insert(members, { UserId = member.UserId, Name = member.DisplayName })
	end
	for _, member in party.Members do
		member:SetAttribute("PartyId", party.Id)
		Net.fire(member, "PartyState", { Id = party.Id, Leader = party.Leader.UserId, Members = members })
	end
end

local function remove(player: Player)
	local party = parties[player]
	if not party then
		return
	end
	parties[player] = nil
	table.remove(party.Members, table.find(party.Members, player))
	if player.Parent then
		player:SetAttribute("PartyId", nil)
		Net.fire(player, "PartyState", nil)
	end
	if #party.Members <= 1 then
		-- A party of one is just a person
		local last = party.Members[1]
		if last then
			parties[last] = nil
			party.Members = {}
			last:SetAttribute("PartyId", nil)
			Net.fire(last, "PartyState", nil)
		end
		return
	end
	if party.Leader == player then
		party.Leader = party.Members[1]
	end
	broadcast(party)
end

local function invite(player: Player, userId: number)
	local target = Players:GetPlayerByUserId(userId)
	if not target or target == player or parties[target] then
		return
	end
	local party = parties[player]
	if party and (party.Leader ~= player or #party.Members >= MAX_MEMBERS) then
		return
	end
	local list = invites[target] or {}
	invites[target] = list
	local now = os.clock()
	if list[player] and now < list[player] then
		return -- already asked
	end
	list[player] = now + INVITE_SECONDS
	Net.fire(target, "PartyInvited", tostring(player.UserId), player.DisplayName, INVITE_SECONDS)
end

local function respond(player: Player, inviterId: string, accept: boolean)
	local inviter = Players:GetPlayerByUserId(tonumber(inviterId) or 0)
	local list = invites[player]
	local expires = inviter and list and list[inviter]
	if not inviter or not expires then
		return
	end
	list[inviter] = nil
	if not accept or os.clock() > expires or parties[player] then
		return
	end
	local party = parties[inviter]
	if not party then
		nextId += 1
		party = { Id = "p" .. nextId, Leader = inviter, Members = { inviter } }
		parties[inviter] = party
	end
	if #party.Members >= MAX_MEMBERS then
		Net.fire(player, "Notify", { Kind = "Info", Text = "That party is full." })
		return
	end
	table.insert(party.Members, player)
	parties[player] = party
	broadcast(party)
end

function PartyService.Init()
	Players.PlayerRemoving:Connect(function(player)
		remove(player)
		invites[player] = nil
		for _, list in invites do
			list[player] = nil
		end
	end)
end

function PartyService.Start()
	Net.on("PartyInvite", invite)
	Net.on("PartyRespond", respond)
	Net.on("PartyLeave", remove)
	Net.on("PartyKick", function(player: Player, userId: number)
		local party = parties[player]
		local target = Players:GetPlayerByUserId(userId)
		if party and party.Leader == player and target and target ~= player and parties[target] == party then
			remove(target)
		end
	end)
end

return PartyService
