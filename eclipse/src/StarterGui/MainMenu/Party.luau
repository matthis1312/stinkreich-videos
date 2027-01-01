--!nonstrict
--[[
	Party
	Who the player travels with, who else is out there, and invitations waiting for an
	answer. Members share kills, quest progress and boss fights.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new

local MOST = 4

return function(root: Frame, trove: any, Client: any)
	local Interface = Client.Interface
	local me = Players.LocalPlayer
	local compact = UI.Compact
	local canvas = UI.Canvas
	local edge, top = if compact then 20 else 56, if compact then 66 else 122
	local tall = canvas.Y - top - (if compact then 14 else 48)
	local wide = math.min(canvas.X - edge * 2, 1380)
	local left = math.floor((canvas.X - wide) / 2)
	local gap = if compact then 12 else 22
	local half = math.floor((wide - gap) / 2)
	local pad = if compact then 16 else 30
	local inner = half - pad * 2 - 14
	local api: any = { Rows = {} }
	local dirty = true
	local asked: { [number]: number } = {} -- userId -> when the invitation was sent
	local bars: { any } = {}

	local function panel(x: number, title: string): (ScrollingFrame, Frame)
		local item = UI.panel(root, { Position = offset(left + x, top), Size = offset(half, tall) })
		UI.text(item, title, "Heading", { Position = offset(pad, if compact then 10 else 24), TextSize = if compact then 27 else 36 })
		local start = if compact then 50 else 84
		return UI.scroll(item, { Name = "List", Position = offset(pad - 2, start), Size = UDim2.new(1, -pad - 2, 1, -start - (if compact then 64 else 92)) }, if compact then 7 else 10), item
	end
	local mine, mineFrame = panel(0, "Your party")
	local others, othersFrame = panel(half + gap, "On this server")
	local foot = UI.frame(mineFrame, { Name = "Foot", AnchorPoint = V2(0, 1), Position = UDim2.new(0, pad, 1, if compact then -10 else -26), Size = offset(half - pad * 2, if compact then 48 else 52) })
	UI.text(othersFrame, "Party members share kills, quest progress and boss fights.", "Small", { AnchorPoint = V2(0, 1), Position = UDim2.new(0, pad, 1, if compact then -16 else -34), Size = offset(half - pad * 2, 0), Wrap = true })

	local function person(parent: Instance, order: number, player: Player?, name: string, leader: boolean): Frame
		local high = if compact then 62 else 84
		local row = UI.new("Frame", parent, { Name = name, LayoutOrder = order, Size = offset(inner, high), BackgroundColor3 = C.Raised, BackgroundTransparency = 0.6 })
		UI.corner(row)
		local about: any = if player then player:GetAttributes() else {}
		local school = AbilityConfig.Schools[about.School or ""]
		local color = if school then school.Color else C.Line
		UI.stroke(row, color, 0.7)
		local face = UI.new("Frame", row, { Name = "Face", AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = offset(high - 20, high - 20), BackgroundColor3 = C.Ink })
		UI.corner(face, 0.5)
		UI.stroke(face, color, 0.2, 1.5)
		UI.text(face, tostring(about.Level or "?"), "Number", { AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 19 else 25 })
		UI.text(row, UI.escape(name), "Strong", { Position = offset(high + 2, if compact then 9 else 15), TextSize = if compact then 20 else 24 })
		if leader then
			UI.icon(row, "Crown", 18, C.Gold, { Position = offset(high - 22, 4), ZIndex = 3 })
		end
		local words = {}
		local title = AchievementConfig.Titles[about.Title or ""]
		if title then
			table.insert(words, UI.tint(title.Name, title.Color))
		end
		local region = about.Region
		if region and region ~= "" then
			table.insert(words, RegionConfig.get(region).Name)
		end
		UI.text(row, table.concat(words, "   "), "Small", { Position = offset(high + 2, if compact then 33 else 46), TextSize = if compact then 16 else 18 })
		return row
	end

	local function build()
		dirty = false
		UI.clear(mine)
		UI.clear(others)
		UI.clear(foot)
		table.clear(bars)
		table.clear(api.Rows)
		local party = Interface.Party
		local inParty: { [number]: boolean } = {}
		local order = 0
		-- Invitations come first
		for _, invite in Interface.Invites do
			if os.clock() < invite.Until then
				order += 1
				local row = UI.new("Frame", mine, { Name = "Invite", LayoutOrder = order, Size = offset(inner, if compact then 62 else 76), BackgroundColor3 = C.Raised, BackgroundTransparency = 0.4 })
				UI.corner(row)
				UI.stroke(row, C.Gold, 0.3)
				UI.text(row, `{UI.escape(invite.Name)} invites you`, "Strong", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0) })
				local answers = UI.frame(row, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = offset(0, 46), AutomaticSize = Enum.AutomaticSize.X })
				UI.list(answers, "H", 8, "Right")
				api.Accept = UI.button(answers, { Text = "Join", Style = "Primary", Height = 44 }, function()
					Interface.answer(invite.UserId, true)
				end)
				UI.button(answers, { Icon = "Close", Style = "Ghost", Width = 44, Height = 44, Color = C.Soft }, function()
					Interface.answer(invite.UserId, false)
				end, { LayoutOrder = 1 })
			end
		end
		local leading = party ~= nil and party.Leader == me.UserId
		local members = if party then party.Members else { { UserId = me.UserId, Name = me.DisplayName } }
		for _, member in members do
			inParty[member.UserId] = true
			order += 1
			local player = Players:GetPlayerByUserId(member.UserId)
			local row = person(mine, order, player, member.Name, party ~= nil and party.Leader == member.UserId)
			api.Rows[member.UserId] = row
			if player then
				local bar = UI.bar(row, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, if leading and player ~= me then -68 else -18, 0.5, 0), Size = offset(if compact then 120 else 170, 7) }, { Color = C.Health, Bright = C.HealthBright })
				table.insert(bars, { Bar = bar, Player = player })
			end
			if leading and member.UserId ~= me.UserId then
				UI.button(row, { Icon = "Close", Style = "Ghost", Name = "Kick", Width = 44, Height = 44, Color = C.Soft, IconSize = 18 }, function()
					Net.send("PartyKick", member.UserId)
				end, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
			end
		end
		if not party then
			UI.text(mine, "You walk alone. That is allowed. Nobody has to, though.", "Quote", { LayoutOrder = 90, Size = offset(inner, 0), Wrap = true, TextColor3 = C.Faint, TextSize = if compact then 21 else 25 })
		else
			api.Leave = UI.button(foot, { Text = "Leave the party", Style = "Ghost", Color = C.Danger, Height = if compact then 46 else 50 }, function()
				Net.send("PartyLeave")
			end)
		end

		local room = #members < MOST and (party == nil or leading)
		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			return a.Name < b.Name
		end)
		local found = 0
		for index, player in list do
			if player ~= me and not inParty[player.UserId] and player:GetAttribute("Level") then
				found += 1
				local row = person(others, index, player, player.DisplayName, false)
				api.Rows[player.UserId] = row
				local waiting = asked[player.UserId] ~= nil and os.clock() < asked[player.UserId]
				local taken = player:GetAttribute("PartyId") ~= nil
				local button = UI.button(row, { Text = if taken then "In a party" elseif waiting then "Asked" else "Invite", Name = "Invite", Height = if compact then 44 else 46 }, function()
					asked[player.UserId] = os.clock() + 20
					Net.send("PartyInvite", player.UserId)
					dirty = true
					trove:Delay(20.2, function()
						dirty = true
					end)
				end, { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) })
				button:SetEnabled(room and not waiting and not taken)
				api.Rows["Invite" .. player.UserId] = button
			end
		end
		if found == 0 then
			UI.text(others, "No one else is here right now.", "Quote", { LayoutOrder = 999, TextColor3 = C.Faint, TextSize = if compact then 21 else 25 })
		end
	end

	local function mark()
		dirty = true
	end
	trove:Connect(Interface.PartyChanged, mark)
	trove:Connect(Players.PlayerAdded, mark)
	trove:Connect(Players.PlayerRemoving, function()
		task.defer(mark)
	end)
	for _, player in Players:GetPlayers() do
		for _, name in { "Level", "PartyId", "Region", "Title" } do
			trove:Connect(player:GetAttributeChangedSignal(name), mark)
		end
	end
	build()
	function api.Update(dt: number)
		if dirty then
			build()
		end
		for _, entry in bars do
			local most = math.max(entry.Player:GetAttribute("MaxHealth") or 1, 1)
			entry.Bar:Set((entry.Player:GetAttribute("Health") or 0) / most)
			entry.Bar:Step(dt)
		end
	end
	return api
end
