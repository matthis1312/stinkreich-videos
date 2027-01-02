--!nonstrict
--[[
	Dialogue
	A conversation from the player's side: turns to the speaker, frames both faces, and
	passes lines and choices on to the interface. What can be said is decided by the server;
	the answer is the number of a choice.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = require(script.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local NpcConfig = require(ReplicatedStorage.Configurations.NpcConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)

local Dialogue = {}

local V3 = Vector3.new

Dialogue.Current = nil :: any -- { Npc, Node, Lines, Choices, Quest }
Dialogue.Changed = Signal.new() -- (current?)
Dialogue.Trade = Signal.new() -- (shopId | "Forge", npcId)
Dialogue.Speaking = false -- the line is still being written; mouths move along

local framed: string? = nil
local answered = false

local function frame(id: string)
	if framed == id then
		return
	end
	framed = id
	local face = Client.Npcs.face(id)
	local root = Client.Movement.Root
	if not face or not root then
		return
	end
	local flat = MathUtil.flatUnit(face - root.Position, Client.Movement.facing())
	Client.Movement.turnTo(MathUtil.yawOf(flat), 0.3)
	-- Over the player's shoulder, whichever side has more room
	local right = V3(-flat.Z, 0, flat.X)
	local head = root.Position + V3(0, 2.1, 0)
	local best, room = nil, -1
	for _, side in { 1, -1 } do
		local eye = head - flat * 3.4 + right * side * 2.5 + V3(0, 0.5, 0)
		local clear = Client.Camera.clear(head, eye)
		local distance = (clear - head).Magnitude
		if distance > room + 0.4 then
			best, room = { Eye = clear, Side = side }, distance
		end
	end
	local start = (best :: any).Eye
	Client.Camera.direct(function(_, time)
		local mouth = Client.Npcs.face(id) or face
		local push = Easing.OutQuad(math.min(time / 9, 1))
		local eye = start:Lerp(mouth, 0.14 * push)
		-- The speaker stands beside the middle, so the text has room
		return CFrame.lookAt(eye, mouth + right * (best :: any).Side * -0.5), 50 - 4 * push
	end, 0.7)
end

local function close()
	if Dialogue.Current then
		Dialogue.Current = nil
		Dialogue.Speaking = false
		framed = nil
		Client.Npcs.talk(nil)
		Client.Camera.release(0.6)
		Client.Input.unlock("Dialogue")
		Dialogue.Changed:Fire(nil)
	end
end

local function receive(message: any)
	if not message then
		close()
		return
	end
	local first = Dialogue.Current == nil
	Dialogue.Current = message
	answered = false
	if first then
		Client.Input.lock("Dialogue")
		Client.Combat.setBlock(false)
	end
	if Client.Settings.get("Cinematics") ~= false then
		frame(message.Npc)
	end
	Client.Npcs.talk(message.Npc)
	Dialogue.Changed:Fire(message)
end

-- Answers with choice `index`.
function Dialogue.choose(index: number)
	local current = Dialogue.Current
	if current and not answered and current.Choices[index] then
		answered = true
		Net.send("DialogueChoice", current.Npc, current.Node, index)
	end
end

function Dialogue.leave()
	if Dialogue.Current then
		Net.send("DialogueClose")
		close()
	end
end

function Dialogue.config(id: string): any
	return NpcConfig.Npcs[id]
end

function Dialogue.Init()
	Net.on("Dialogue", receive)
	Net.on("Shop", function(shop: string, npc: string)
		close()
		Dialogue.Trade:Fire(shop, npc)
	end)
end

function Dialogue.Start()
	Client.Combat.Hurt:Connect(function(info: any)
		if info.Kind ~= "Heal" and Dialogue.Current then
			Dialogue.leave()
		end
	end)
	Client.Combat.Died:Connect(close)
end

return Dialogue
