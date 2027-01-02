--!nonstrict
--[[
	Painting
	Pots, springs and splashes. The client only says "I splash blue at Village07"; whether
	there is paint left, whether the brush reaches that far and whether enough time has
	passed is decided here.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Extents = require(ReplicatedStorage.Modules.Extents)
local Game = require(script.Parent)
local Gear = require(ReplicatedStorage.Modules.Gear)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)

local Painting = {}

local hands: { [Player]: any } = {}
local springs: { any } = {}

Painting.Hands = hands

local function send(player: Player)
	local hand = hands[player]
	Net.fire(player, "Pots", hand.Red, hand.Yellow, hand.Blue)
end

Painting.tell = send -- after something else has changed the pots

local function begin(player: Player, data: any)
	local hand = { Red = 0, Yellow = 0, Blue = 0, Last = 0, Mend = 0, Clean = 0, Filled = {} }
	-- The first lesson is to fill the brush
	if data.Story.Step > 1 then
		for _, base in Hues.Base do
			hand[base] = Gear.pot(data, base)
		end
	end
	hands[player] = hand
end

-- Ink spoils some paint. Returns false while the player is still dripping from the last time.
function Painting.ink(player: Player): boolean
	local hand = hands[player]
	local now = os.clock()
	if not hand or now < hand.Clean then
		return false
	end
	hand.Clean = now + Rules.Inked.Seconds + 1
	local fullest = "Red"
	for _, base in Hues.Base do
		if hand[base] > hand[fullest] then
			fullest = base
		end
	end
	hand[fullest] = math.max(0, hand[fullest] - Rules.Inked.Lose)
	send(player)
	Net.fire(player, "Notice", "Inked", {})
	return true
end

--------------------------------------------------------------------------------
-- SPLASHES
--------------------------------------------------------------------------------
-- Everybody near enough sees the splash
local function relay(player: Player, id: string?, base: string, at: Vector3)
	Net.fireNear(at, 260, "Splat", player, player, id, base, at)
end

local function paid(player: Player, object: any, base: string)
	Game.Rewards.give(player, Rules.Reward.Splash.Drops, Rules.Reward.Splash.Xp, "Splash", nil)
	relay(player, object.Id, base, object.Position)
end

-- A roller also colours the next thing that wants the same
local function spill(player: Player, object: any, base: string, reach: number)
	local best, closest = nil, reach
	for _, other in Game.Canvas.List do
		if other ~= object and not other.Done and (other.Left[base] or 0) > 0 and other.District == object.District then
			local gap = Extents.distance(other.Box, object.Box.Frame.Position)
			if gap < closest then
				best, closest = other, gap
			end
		end
	end
	if best and Game.Canvas.splash(best, base, player) then
		relay(player, best.Id, base, best.Position)
		Net.fire(player, "Event", "Spill", { Id = best.Id, Base = base })
	end
end

local function onSplash(player: Player, number: number, id: string?, base: string, at: Vector3)
	local hand = hands[player]
	local data = Game.DataManager.data(player)
	local root = Game.PlayerManager.root(player)
	if not hand or not data or not root then
		return
	end
	local brush = Gear.brush(data)
	local now = os.clock()
	local function answer(result: string)
		Net.fire(player, "Painted", number, result, base, hand[base])
	end
	if now - hand.Last < brush.Cooldown * Rules.Splash.Early then
		return answer("Slow")
	end
	local limit = brush.Range + Rules.Splash.Slack
	if not id then
		-- Just for fun: costs nothing, does nothing, looks nice
		if (at - root.Position).Magnitude > limit then
			return answer("Far")
		end
		hand.Last = now
		relay(player, nil, base, at)
		return answer("Air")
	end
	if hand[base] < 1 then
		return answer("Empty")
	end
	local creature = Game.Blots.find(id) or Game.GreatBlot.find(id)
	local object = Game.Canvas.Objects[id]
	local distance
	if creature then
		distance = (creature.Position - root.Position).Magnitude - (creature.Radius or 0)
	elseif object then
		distance = Extents.distance(object.Box, root.Position)
	else
		return answer("No")
	end
	if distance > limit then
		return answer("Far")
	end
	local wanted
	if creature then
		wanted = creature.Hit(creature, player, base)
	else
		wanted = Game.Canvas.splash(object, base, player)
	end
	if not wanted then
		return answer("No")
	end
	hand.Last = now
	hand.Mend += 1
	if not (Gear.perk(data) == "Mend" and hand.Mend % 10 == 0) then
		hand[base] -= 1
	end
	answer("Hit")
	Game.Deeds.note(player, "Splash")
	if object then
		paid(player, object, base)
		if brush.Spill > 0 then
			spill(player, object, base, brush.Spill)
		end
	else
		relay(player, id, base, creature.Position)
	end
end

-- Everybody who painted a thing is paid when it is done
local function onFinished(object: any, helpers: { [Player]: number }, last: Player?)
	if not last then
		return
	end
	local rules = Rules.Reward.Thing
	local count = 0
	for player in helpers do
		count += if player.Parent then 1 else 0
	end
	local factor = if count > 1 then Rules.Reward.Duet else 1
	local details = Game.Canvas.describe(object)
	for player, splashes in helpers do
		local data = player.Parent and Game.DataManager.data(player)
		if data then
			local drops = (rules.Drops + rules.PerSplash * splashes) * factor + (if Gear.perk(data) == "Coins" then 1 else 0)
			Game.Rewards.give(player, drops, (rules.Xp + rules.XpPerSplash * splashes) * factor, if count > 1 then "Duet" else "Thing", object.Position)
			Game.Deeds.note(player, "Thing", details)
			if count > 1 then
				Game.Deeds.note(player, "Duet", details)
			end
			Game.PlayerManager.refresh(player)
		end
	end
end

--------------------------------------------------------------------------------
-- SPRINGS
--------------------------------------------------------------------------------
local function fill()
	for player, hand in hands do
		local root = Game.PlayerManager.root(player)
		local data = Game.DataManager.data(player)
		if not root or not data then
			continue
		end
		for _, spring in springs do
			local offset = root.Position - spring.Position
			local base = spring.Base
			if offset.X * offset.X + offset.Z * offset.Z > Rules.Spring.Reach ^ 2 or math.abs(offset.Y) > 14 then
				continue
			end
			local size = Gear.pot(data, base)
			if hand[base] < size then
				hand.Filled[base] = (hand.Filled[base] or 0) + math.min(Rules.Spring.Amount, size - hand[base])
				hand[base] = math.min(size, hand[base] + Rules.Spring.Amount)
				send(player)
				if hand[base] == size then
					-- Topping up one splash at a time does not count
					if hand.Filled[base] >= 4 then
						Game.Deeds.note(player, "Fill", { Base = base })
					end
					hand.Filled[base] = 0
				end
			end
		end
	end
end

function Painting.Init()
	for _, model in CollectionService:GetTagged("Spring") do
		table.insert(springs, { Base = model:GetAttribute("Spring"), Position = model:GetPivot().Position, Model = model })
	end
	Painting.Springs = springs
	Game.Canvas.Finished:Connect(onFinished)
	Game.DataManager.Loaded:Connect(begin)
	Players.PlayerRemoving:Connect(function(player)
		hands[player] = nil
	end)
end

-- Bigger pots or another brush: nothing is lost, the rest has to be filled
function Painting.refresh(player: Player)
	local hand, data = hands[player], Game.DataManager.data(player)
	if hand and data then
		for _, base in Hues.Base do
			hand[base] = math.min(hand[base], Gear.pot(data, base))
		end
		send(player)
	end
end

function Painting.Start()
	Net.on("Splash", onSplash)
	task.spawn(function()
		while true do
			task.wait(Rules.Spring.Every)
			fill()
		end
	end)
end

return Painting
