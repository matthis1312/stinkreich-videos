--!nonstrict
--[[
	ProximityPrompts the way the engine runs them: the nearest enabled prompt in reach is
	shown, its key has to be held for HoldDuration, and the server hears about it a moment
	later if the character is still close enough.
]]
local roblox = require("@lune/roblox")
local Instances = require("./Instances")
local Scheduler = require("./Scheduler")

local Enum = roblox.Enum

local Prompts = {}
Prompts.latency = 0.045

local function positionOf(prompt)
	local parent = rawget(prompt, "__parent")
	if not parent then
		return nil
	end
	local ancestors = parent.__c.ancestors
	if ancestors.BasePart or parent.__c.name == "Part" then
		return parent.Position
	elseif parent.__c.name == "Attachment" then
		return parent.WorldPosition
	elseif ancestors.Model and parent.PrimaryPart then
		return parent.PrimaryPart.Position
	end
	return nil
end

local function alive(prompt, dm)
	local node = rawget(prompt, "__parent")
	while node do
		if node == dm then
			return true
		end
		node = rawget(node, "__parent")
	end
	return false
end

local function hide(client, prompt)
	local index = table.find(client.shownPrompts, prompt)
	if index then
		table.remove(client.shownPrompts, index)
		if rawget(prompt, "__holding") then
			Prompts.stop(client, prompt)
		end
		Instances.fire(prompt, "PromptHidden")
		Instances.fire(client.dm:GetService("ProximityPromptService"), "PromptHidden", prompt)
	end
end

local function inputType(client)
	local last = client.context.input.lastType
	if client.context.input.touch then
		return Enum.ProximityPromptInputType.Touch
	elseif last == Enum.UserInputType.Gamepad1 then
		return Enum.ProximityPromptInputType.Gamepad
	end
	return Enum.ProximityPromptInputType.Keyboard
end

function Prompts.step(client)
	client.prompts = client.prompts or {}
	client.shownPrompts = client.shownPrompts or {}
	local service = client.dm:GetService("ProximityPromptService")
	local character = client.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local reachable = {}
	for prompt in client.prompts do
		if rawget(prompt, "__destroyed") then
			client.prompts[prompt] = nil
		elseif root and service.Enabled and prompt.Enabled then
			local spot = positionOf(prompt)
			local distance = spot and (spot - root.Position).Magnitude
			if distance and distance <= prompt.MaxActivationDistance and alive(prompt, client.dm) then
				table.insert(reachable, { prompt, distance })
			end
		end
	end
	table.sort(reachable, function(a, b)
		return a[2] < b[2]
	end)
	local wanted = {}
	for index = 1, math.min(#reachable, service.MaxPromptsVisible) do
		wanted[reachable[index][1]] = true
		if reachable[index][1].Exclusivity == Enum.ProximityPromptExclusivity.OneGlobally or reachable[index][1].Exclusivity == Enum.ProximityPromptExclusivity.OnePerButton then
			break
		end
	end
	for _, prompt in table.clone(client.shownPrompts) do
		if not wanted[prompt] then
			hide(client, prompt)
		end
	end
	for prompt in wanted do
		if not table.find(client.shownPrompts, prompt) then
			table.insert(client.shownPrompts, prompt)
			Instances.fire(prompt, "PromptShown", inputType(client))
			Instances.fire(service, "PromptShown", prompt, inputType(client))
		end
	end
end

local function trigger(client, prompt)
	local service = client.dm:GetService("ProximityPromptService")
	prompt.__done = true
	Instances.fire(prompt, "Triggered", client.context.localPlayer)
	Instances.fire(service, "PromptTriggered", prompt, client.context.localPlayer)
	local source = rawget(prompt, "__fromServer")
	if source then
		Scheduler.delay(Prompts.latency, function()
			-- The engine only believes it when the character is really there
			local character = client.serverPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local spot = positionOf(source)
			if root and spot and source.Enabled and (spot - root.Position).Magnitude <= source.MaxActivationDistance * 1.5 + 4 then
				Instances.signal(source, "Triggered"):fire(client.serverPlayer)
			end
		end)
	end
end

-- The key goes down, or the finger on a prompt the game draws itself.
function Prompts.start(client, prompt)
	if rawget(prompt, "__holding") or not table.find(client.shownPrompts or {}, prompt) then
		return
	end
	prompt.__holding = true
	prompt.__done = false
	if prompt.HoldDuration <= 0 then
		trigger(client, prompt)
		return
	end
	Instances.fire(prompt, "PromptButtonHoldBegan", client.context.localPlayer)
	Instances.fire(client.dm:GetService("ProximityPromptService"), "PromptButtonHoldBegan", prompt, client.context.localPlayer)
	local token = {}
	prompt.__token = token
	Scheduler.delay(prompt.HoldDuration, function()
		if rawget(prompt, "__holding") and rawget(prompt, "__token") == token then
			trigger(client, prompt)
			Instances.fire(prompt, "PromptButtonHoldEnded", client.context.localPlayer)
		end
	end)
end

function Prompts.stop(client, prompt)
	if not rawget(prompt, "__holding") then
		return
	end
	prompt.__holding = false
	if rawget(prompt, "__done") then
		Instances.fire(prompt, "TriggerEnded", client.context.localPlayer)
	elseif prompt.HoldDuration > 0 then
		Instances.fire(prompt, "PromptButtonHoldEnded", client.context.localPlayer)
	end
end

function Prompts.key(client, key, down)
	for _, prompt in table.clone(client.shownPrompts or {}) do
		if key == prompt.KeyboardKeyCode or key == prompt.GamepadKeyCode then
			if down then
				Prompts.start(client, prompt)
			else
				Prompts.stop(client, prompt)
			end
		end
	end
end

return Prompts
