--!nonstrict
--[[
	GreatBlot
	The one who emptied the great inkwell. When three districts have bloomed it wakes up in
	the middle of the village. It shows a colour on its belly; whoever mixes it makes the
	giant laugh. After a few rounds it is cheerful enough to give back the last stripe of
	the rainbow.

	State.GreatBlot carries everything clients need:
	  Mode       Sleep, Warning, Fight, Won
	  Until      server time at which the mode ends
	  Round, Rounds, Hue, Red, Yellow, Blue (missing splashes), Total
	Rain and rings are announced with the remote "Event", with the server time they arrive.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Game = require(script.Parent)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local GreatBlot = {}

local RULES = Rules.GreatBlot
local HOME = Vector3.new(0, 10, 0) -- the square around the inkwell
local dice = Random.new()
local folder = nil
local fight = nil

GreatBlot.Home = HOME

local function clock(): number
	return Workspace:GetServerTimeNow()
end

local function pick(list: { number }, count: number): number
	return list[math.clamp(count, 1, #list)]
end

local function show(mode: string, seconds: number?)
	folder:SetAttribute("Mode", mode)
	folder:SetAttribute("Until", clock() + (seconds or 0))
end

-- Who is near enough to take part
local function crowd(): { Player }
	local result = {}
	for _, player in Players:GetPlayers() do
		local root = Game.PlayerManager.root(player)
		if root and (root.Position - HOME).Magnitude < RULES.Reach then
			table.insert(result, player)
		end
	end
	return result
end

local function newRound()
	local hue
	repeat
		hue = Hues.Order[dice:NextInteger(1, #Hues.Order)]
	until hue ~= fight.Hue
	fight.Hue = hue
	local count = pick(RULES.Need, #crowd())
	fight.Left, fight.Total = {}, 0
	for base in Hues.List[hue].Mix do
		-- A pure colour needs as many hands as a mixed one
		fight.Left[base] = if #Hues.parts(hue) > 1 then count else math.ceil(count * 1.5)
		fight.Total += fight.Left[base]
	end
	for _, base in Hues.Base do
		folder:SetAttribute(base, fight.Left[base])
	end
	folder:SetAttribute("Hue", hue)
	folder:SetAttribute("Total", fight.Total)
	folder:SetAttribute("Round", fight.Round)
end

local function finish(won: boolean)
	local ended = fight
	fight = nil
	Game.Blots.Calm = false
	if won then
		show("Won", 9)
		Game.Districts.Blooms = 0
		for _, player in Players:GetPlayers() do
			local near = table.find(crowd(), player) ~= nil
			if ended.Helpers[player] or near then
				Game.Rewards.give(player, Rules.Reward.GreatBlot.Drops, Rules.Reward.GreatBlot.Xp, "Great", HOME + Vector3.new(0, 12, 0))
				Game.Deeds.note(player, "Great")
			end
		end
		Net.fireAll("Event", "GreatWon", {})
		Game.Districts.band("Great")
		task.delay(2, Game.Districts.bloom, "Village", HOME)
		task.delay(9, show, "Sleep")
	else
		-- It tries again as soon as the next place blooms
		Game.Districts.Blooms = RULES.Blooms - 1
		Net.fireAll("Event", "GreatLost", {})
		show("Sleep")
	end
end

local function hit(_, player: Player, base: string): boolean
	if not fight or (fight.Left[base] or 0) < 1 or clock() < fight.Ready then
		return false
	end
	fight.Left[base] -= 1
	fight.Helpers[player] = (fight.Helpers[player] or 0) + 1
	folder:SetAttribute(base, fight.Left[base])
	for _, rest in fight.Left do
		if rest > 0 then
			return true
		end
	end
	if fight.Round >= fight.Rounds then
		finish(true)
	else
		fight.Round += 1
		fight.Ready = clock() + 1.6 -- it has to laugh first
		task.delay(0.9, function()
			if fight then
				newRound()
			end
		end)
	end
	return true
end

function GreatBlot.find(id: string): any
	if id ~= "GreatBlot" or not fight then
		return nil
	end
	return { Position = HOME + Vector3.new(0, 16, 0), Radius = 14, Hit = hit }
end

--------------------------------------------------------------------------------
-- WHAT IT DOES
--------------------------------------------------------------------------------
-- Ink rains where people stand
local function rain(players: { Player })
	local spots = {}
	for index = 1, pick(RULES.Rain.Count, #players) do
		local player = players[(index - 1) % #players + 1]
		local root = Game.PlayerManager.root(player)
		if root then
			local aside = if index > #players then Vector3.new(dice:NextNumber(-12, 12), 0, dice:NextNumber(-12, 12)) else Vector3.zero
			table.insert(spots, Vector3.new(root.Position.X, math.min(root.Position.Y - 3, HOME.Y), root.Position.Z) + aside)
		end
	end
	local at = clock() + RULES.Rain.Warn
	Net.fireAll("Event", "Rain", { Spots = spots, At = at, Radius = RULES.Rain.Radius })
	task.delay(RULES.Rain.Warn, function()
		if fight then
			for _, spot in spots do
				Game.Blots.spill(spot, RULES.Rain.Radius)
			end
		end
	end)
end

-- A wave of ink runs outwards: jump!
local function ring()
	local at = clock() + RULES.Ring.Warn
	Net.fireAll("Event", "Ring", { At = at, From = HOME, Speed = RULES.Ring.Speed, Reach = RULES.Ring.Reach })
	table.insert(fight.Rings, { At = at, Last = 0 })
end

local function runRings(now: number)
	for index = #fight.Rings, 1, -1 do
		local wave = fight.Rings[index]
		local radius = (now - wave.At) * RULES.Ring.Speed
		if radius > RULES.Ring.Reach then
			table.remove(fight.Rings, index)
			continue
		end
		if radius > 8 then
			for _, player in Players:GetPlayers() do
				local root = Game.PlayerManager.root(player)
				if root then
					local offset = root.Position - HOME
					local distance = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
					-- Only who stands low on the square; the position is a moment old, so be kind
					if distance > wave.Last and distance <= radius and offset.Y < RULES.Ring.Height + 0.6 and offset.Y > 0 then
						Game.Painting.ink(player)
					end
				end
			end
		end
		wave.Last = radius
	end
end

local function begin()
	local players = crowd()
	fight = { Round = 1, Rounds = pick(RULES.Rounds, #players), Helpers = {}, Rings = {}, Ready = 0, Hue = nil }
	Game.Blots.clear("Village")
	Game.Blots.Calm = true
	folder:SetAttribute("Rounds", fight.Rounds)
	newRound()
	show("Fight", RULES.Seconds)
	local own = fight
	local nextRain, nextRing, nextBlot = clock() + 5, clock() + 9, clock() + 14
	while fight == own do
		task.wait(0.1)
		local now = clock()
		if fight ~= own then
			return
		end
		if now > folder:GetAttribute("Until") then
			return finish(false)
		end
		players = crowd()
		if #players == 0 then
			continue
		end
		if now > nextRain then
			nextRain = now + RULES.Rain.Every
			rain(players)
		end
		if now > nextRing and fight.Round > 1 then
			nextRing = now + RULES.Ring.Every
			ring()
		end
		if now > nextBlot then
			nextBlot = now + 16
			local angle = dice:NextNumber(0, math.pi * 2)
			Game.Blots.spawn("Village", HOME + Vector3.new(math.cos(angle) * 24, 0, math.sin(angle) * 24))
		end
		runRings(now)
	end
end

-- The inkwell bubbles, then it comes
function GreatBlot.wake()
	if folder:GetAttribute("Mode") ~= "Sleep" then
		return
	end
	show("Warning", RULES.Warning)
	Net.fireAll("Event", "GreatWarning", {})
	task.delay(RULES.Warning, begin)
end

function GreatBlot.state(): any
	return fight
end

function GreatBlot.Init()
	folder = Instance.new("Configuration")
	folder.Name = "GreatBlot"
	folder:SetAttribute("Mode", "Sleep")
	folder:SetAttribute("Until", 0)
	folder.Parent = ReplicatedStorage.State
	Game.Districts.Bloomed:Connect(function()
		if Game.Districts.Blooms >= RULES.Blooms and folder:GetAttribute("Mode") == "Sleep" then
			task.delay(6, GreatBlot.wake) -- first the cheering, then the bubbling
		end
	end)
end

return GreatBlot
