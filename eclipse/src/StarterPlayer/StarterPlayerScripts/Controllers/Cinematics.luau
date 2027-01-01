--!nonstrict
--[[
	Cinematics
	The moments in which the camera tells the story: the first awakening, a new region, a
	boss stepping into the light, a transformation. Pictures here, words in the interface:
	title cards and captions are announced through Card and Caption.

	Rules for all of them: short, skippable, switched off by one setting, and never while
	something can hurt the player. A scene that is hit ends at once.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = require(script.Parent)
local Easing = require(ReplicatedStorage.Modules.Easing)
local MathUtil = require(ReplicatedStorage.Modules.MathUtil)
local Net = require(ReplicatedStorage.Modules.Net)
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local Signal = require(ReplicatedStorage.Modules.Signal)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local Cinematics = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB

Cinematics.Playing = nil :: string?
Cinematics.Skippable = false
Cinematics.Changed = Signal.new() -- (name?) a scene began or ended
Cinematics.Card = Signal.new() -- ({ Kind, Title, Subtitle, Quote, Color, Seconds })
Cinematics.Caption = Signal.new() -- (text?, seconds)

--------------------------------------------------------------------------------
-- STAGE
--------------------------------------------------------------------------------
type Scene = {
	Name: string,
	Seconds: number,
	Time: number,
	Shot: (number, number) -> (CFrame, number?),
	Beats: { { any } },
	Skippable: boolean,
	Tail: number,
	Finish: ((skipped: boolean) -> ())?,
	Locked: boolean,
}
local scene: Scene? = nil

local function allowed(): boolean
	return Client.Settings.get("Cinematics") ~= false
end

local function stop(skipped: boolean)
	local current = scene
	if not current then
		return
	end
	scene = nil
	Cinematics.Playing = nil
	Cinematics.Skippable = false
	Client.Camera.release(if skipped then 0.35 else current.Tail)
	Client.Vfx.Screen.bars(false)
	if current.Locked then
		Client.Input.unlock("Cinematic")
	end
	Cinematics.Caption:Fire(nil)
	Cinematics.Changed:Fire(nil)
	if current.Finish then
		current.Finish(skipped)
	end
end

--[[
	options:
	  Seconds     length
	  Shot        (time, dt) -> CFrame, fov
	  Beats       { { time, callback }, ... } things that happen along the way
	  Blend/Tail  seconds to fly into and out of the scene
	  Bars, Lock  default true
	  Skip        default true
]]
local function play(name: string, options: any)
	if scene then
		stop(true)
	end
	local locked = options.Lock ~= false
	local current: Scene = {
		Name = name,
		Seconds = options.Seconds,
		Time = 0,
		Shot = options.Shot,
		Beats = options.Beats or {},
		Skippable = options.Skip ~= false,
		Tail = options.Tail or 1,
		Finish = options.Finish,
		Locked = locked,
	}
	scene = current
	Cinematics.Playing = name
	Cinematics.Skippable = current.Skippable
	if locked then
		Client.Input.lock("Cinematic")
	end
	Client.Vfx.Screen.bars(options.Bars ~= false)
	Client.Camera.direct(function(dt, time)
		return current.Shot(time, dt)
	end, options.Blend or 0.8)
	Cinematics.Changed:Fire(name)
end

function Cinematics.skip()
	local current = scene
	if not current or not current.Skippable or current.Time < 0.25 then
		return
	end
	if current.Name == "Boss" then
		-- The fight starts for everybody at once: the server ends the scene when all agree
		Net.send("SkipCinematic")
		Cinematics.Skippable = false
		return
	end
	stop(true)
end

local function ease(time: number, from: number, to: number): number
	return Easing.InOutSine(math.clamp((time - from) / (to - from), 0, 1))
end

local function look(eye: Vector3, target: Vector3): CFrame
	return CFrame.lookAt(eye, target)
end

-- A steady flight between two camera positions, with the world's breathing in it.
local function dolly(from: Vector3, to: Vector3, lookFrom: Vector3, lookTo: Vector3, seconds: number, fovFrom: number, fovTo: number): (number) -> (CFrame, number)
	return function(time: number)
		local alpha = ease(time, 0, seconds)
		local sway = V3(math.sin(time * 0.7) * 0.3, math.cos(time * 0.9) * 0.2, 0)
		return look(from:Lerp(to, alpha) + sway, lookFrom:Lerp(lookTo, alpha)), fovFrom + (fovTo - fovFrom) * alpha
	end
end

--------------------------------------------------------------------------------
-- REGIONS
--------------------------------------------------------------------------------
local VISTAS: { [string]: any } = {
	CelestialForest = { From = V3(-742, 104, 62), To = V3(-828, 80, -12), LookFrom = V3(-900, 104, -70), LookTo = V3(-960, 128, -130), Fov = { 60, 70 } },
	VoidLands = { From = V3(636, 134, 176), To = V3(716, 116, 120), LookFrom = V3(900, 96, -60), LookTo = V3(964, 92, -130), Fov = { 64, 58 } },
	SkyKingdom = { From = V3(-210, 640, -560), To = V3(-120, 662, -600), LookFrom = V3(60, 560, -860), LookTo = V3(30, 608, -960), Fov = { 62, 66 } },
	ForgottenDepths = { From = V3(292, -262, 62), To = V3(250, -288, 14), LookFrom = V3(190, -310, -50), LookTo = V3(166, -288, -84), Fov = { 74, 66 } },
}
local waiting: { Region: string, Since: number }? = nil

local function card(region: string, seconds: number?)
	local config = RegionConfig.get(region)
	Cinematics.Card:Fire({ Kind = "Region", Title = config.Name, Subtitle = config.Subtitle, Color = config.Color, Seconds = seconds or 4.6 })
	Client.Audio.play("Region")
end

local function regionScene(region: string)
	local vista = VISTAS[region]
	if not vista or not allowed() then
		card(region)
		return
	end
	local seconds = 6.4
	play("Region", {
		Seconds = seconds,
		Shot = dolly(vista.From, vista.To, vista.LookFrom, vista.LookTo, seconds, vista.Fov[1], vista.Fov[2]),
		Blend = 1.3,
		Tail = 1.3,
		Beats = {
			{ 1.1, function()
				card(region, 4.4)
			end },
		},
		Finish = function(skipped)
			if skipped then
				Cinematics.Card:Fire(nil)
			end
		end,
	})
end

-- Held back until the player stands on firm ground with nothing trying to kill them.
function Cinematics.region(region: string)
	if region == "FallenKingdom" then
		return -- the awakening introduces it
	end
	waiting = { Region = region, Since = os.clock() }
end

local function tryRegion()
	local request = waiting
	if not request then
		return
	end
	local age = os.clock() - request.Since
	if age > 25 then
		waiting = nil
		card(request.Region)
		return
	end
	local calm = not Client.Bosses.Current and not Client.State.attribute("InCombat") and Client.Movement.Mode == "Ground" and Client.Movement.isGrounded()
	if calm and age > 0.6 and not scene and not Client.Input.Locked then
		waiting = nil
		regionScene(request.Region)
	end
end

--------------------------------------------------------------------------------
-- THE FIRST AWAKENING
--------------------------------------------------------------------------------
function Cinematics.opening()
	local screen = Client.Vfx.Screen
	local function finale(skipped: boolean)
		screen.fade(0, 0.6)
		Client.Camera.face(WorldLayout.Start.Facing, -6)
		local mine = Client.Characters.Mine
		if skipped and mine then
			mine:Stop(0.2)
		end
		Client.Movement.root(0)
		task.delay(0.5, card, "FallenKingdom", 4.8)
	end
	if not allowed() then
		finale(false)
		return
	end
	local start = WorldLayout.Start.Position
	local up = Client.Sky.Eclipse and Client.Sky.Eclipse.Direction or V3(0, 0.36, -0.93)
	local sky = V3(0, 150, 846)
	local valley = V3(0, 96, 420)
	local lying = start + V3(0, 1.4, 0)
	play("Awakening", {
		Seconds = 17.2,
		Blend = 0.001,
		Tail = 1.5,
		Finish = finale,
		Shot = function(time: number)
			if time < 6.4 then
				-- The thing in the sky, then the country beneath it
				local alpha = ease(time, 0.6, 6.4)
				local eye = V3(0, 152, 850):Lerp(V3(0, 142, 838), alpha)
				return look(eye, (sky + up * 300):Lerp(valley, alpha * 0.82)), 46 + 16 * alpha
			elseif time < 10.4 then
				-- Over the gate and back to the shrine
				local alpha = ease(time, 6.4, 10.4)
				return look(V3(-16, 131, 850):Lerp(V3(-9, 125, 874), alpha), V3(0, 124, 884):Lerp(lying, alpha)), 60 - 6 * alpha
			end
			-- Someone opens their eyes
			local alpha = ease(time, 10.4, 17)
			local angle = math.rad(212 - 74 * alpha)
			local reach = 6.2 + 4.4 * alpha
			local eye = lying + V3(math.sin(angle) * reach, 1 + 2.6 * alpha, math.cos(angle) * reach)
			return look(Client.Camera.clear(lying + V3(0, 1.4, 0), eye), lying + V3(0, 0.3 + 1.6 * alpha, 0)), 50 + 8 * alpha
		end,
		Beats = {
			{ 0, function()
				screen.cut(1)
				screen.fade(0, 2.4)
				Client.Audio.Music.hush(4)
				Client.Movement.root(17.4)
			end },
			{ 1.2, function()
				Cinematics.Caption:Fire("The sun did not set.", 2.4)
			end },
			{ 3.9, function()
				Cinematics.Caption:Fire("It went out.", 2.3)
				Client.Audio.play("WipeWarning", { Volume = 0.5 })
			end },
			{ 7, function()
				Cinematics.Caption:Fire("And still, now and then, someone wakes who should not.", 3.4)
			end },
			{ 10.2, function()
				screen.cut(1)
				screen.fade(0, 1)
				local mine = Client.Characters.Mine
				if mine then
					mine:Play("Wake", { Speed = 0.62 })
				end
				Client.Audio.play("AwakenRise", { Volume = 0.35 })
			end },
		},
	})
end

--------------------------------------------------------------------------------
-- BOSSES
--------------------------------------------------------------------------------
local EPITAPHS = {
	Aldric = "The king may rise from his throne.",
	Cernwyn = "The stag remembers its stars.",
	Gorrath = "The forge beneath the world falls silent.",
	Seraphine = "The broken wing is folded at last.",
	Nhal = "The dark has forgotten its own name.",
}

local function arenaShot(boss: any, angle: number, reach: number, height: number, aim: number): CFrame
	local base = boss.Shown or boss.Root.Position
	local center = base + V3(0, boss.Height * aim + (boss.Hover or 0), 0)
	local yaw = (boss.Yaw or 0) + math.rad(angle)
	local eye = base + V3(-math.sin(yaw) * reach, height, -math.cos(yaw) * reach)
	return look(Client.Camera.clear(center, eye), center)
end

function Cinematics.bossIntro(boss: any, remaining: number, length: number)
	local config = boss.Config
	local function announce(seconds: number)
		Cinematics.Card:Fire({ Kind = "Boss", Title = config.Name, Subtitle = config.Title, Quote = config.Quote, Color = config.Color, Seconds = seconds })
		Client.Audio.play("BossCard")
	end
	if not allowed() then
		announce(math.max(remaining, 2.6))
		Net.send("SkipCinematic")
		return
	end
	if remaining < 0.6 then
		return
	end
	local tall = boss.Height
	local late = length - remaining
	local long = length > 4
	local cut = if long then length * 0.42 else 0
	play("Boss", {
		Seconds = remaining + 1.5, -- the server ends it; this is only the safety net
		Blend = 0.5,
		Tail = 0.9,
		Shot = function(time: number)
			time += late
			if time < cut then
				-- From the ground up: a giant is shown by how long the camera needs
				local alpha = ease(time, 0, cut)
				return arenaShot(boss, 28 - 10 * alpha, tall * 1.25, tall * (0.1 + 0.25 * alpha), 0.12 + 0.72 * alpha), 52
			end
			local alpha = ease(time, cut, length + 0.4)
			local radius = math.min(2.1, WorldLayout.Arenas[boss.BossId].Radius * 0.85 / tall)
			return arenaShot(boss, -24 + 20 * alpha, tall * (1.5 + (radius - 1.5) * alpha), tall * (0.3 + 0.12 * alpha), 0.6), 58 + 6 * alpha
		end,
		Beats = {
			{ math.max(cut - late, 0), function()
				announce(length - cut)
				Client.Camera.shake(0.35)
			end },
		},
	})
	if long then
		Client.Audio.at("BossWindup", boss.Shown or boss.Root.Position)
	end
end

function Cinematics.endIntro()
	if scene and scene.Name == "Boss" then
		stop(false)
	end
end

function Cinematics.bossFalls(boss: any)
	local config = boss.Config
	local seconds = 4.2
	Client.Enemies.slowTime(0.22, 1.1)
	Client.Camera.shake(0.8)
	Client.Vfx.Screen.flash(config.Color, 0.5, 0.7)
	Client.Audio.Music.hush(9)
	task.delay(1.5, function()
		Cinematics.Card:Fire({ Kind = "Victory", Title = config.Title, Subtitle = EPITAPHS[boss.BossId], Color = config.Color, Seconds = 4.4 })
		Client.Audio.play("Victory")
	end)
	if not allowed() or not Client.State.isAlive() then
		return
	end
	local tall = boss.Height
	local root = Client.Movement.Root
	local side = 1
	if root then
		-- Keep to the side the player already looks from
		local offset = CFrame.Angles(0, boss.Yaw or 0, 0):VectorToObjectSpace(root.Position - boss.Shown)
		side = if offset.X > 0 then -1 else 1
	end
	play("Fall", {
		Seconds = seconds,
		Blend = 0.7,
		Tail = 1.1,
		Shot = function(time: number)
			local alpha = ease(time, 0, seconds)
			return arenaShot(boss, side * (52 - 34 * alpha), tall * (1.5 + 0.7 * alpha), tall * (0.25 + 0.3 * alpha), 0.45 - 0.2 * alpha), 54 + 6 * alpha
		end,
	})
end

--------------------------------------------------------------------------------
-- POWER
--------------------------------------------------------------------------------
-- The world steps back while the player becomes something else.
function Cinematics.awakening(avatar: any, form: any, seconds: number)
	if not allowed() or scene then
		return
	end
	local lead = seconds * 0.68
	Cinematics.Card:Fire({ Kind = "Form", Title = form.Name, Color = form.Primary, Seconds = seconds + 0.6 })
	play("Form", {
		Seconds = seconds,
		Blend = 0.16,
		Tail = 0.5,
		Lock = false,
		Skip = false,
		Shot = function(time: number)
			local root = avatar.Root
			local middle = root.Position + V3(0, 0.6, 0)
			local yaw = avatar.Root and MathUtil.yawOf(root.CFrame.LookVector) or 0
			local alpha = ease(time, 0, lead)
			local after = ease(time, lead, seconds)
			local angle = yaw + math.rad(38 - 30 * alpha + 12 * after)
			local reach = 9 - 3.4 * alpha + 9 * Easing.OutQuart(after)
			local eye = middle + V3(-math.sin(angle) * reach, -1.6 + 0.8 * alpha + 1.4 * after, -math.cos(angle) * reach)
			return look(Client.Camera.clear(middle, eye), middle + V3(0, 0.5, 0)), 46 - 4 * alpha + 22 * after
		end,
	})
end

-- A glance at the caster while an ultimate gathers; over before the blow falls.
function Cinematics.ultimate(config: any)
	if not allowed() or scene or config.CastTime < 0.8 then
		return
	end
	local avatar = Client.Characters.Mine
	if not avatar then
		return
	end
	local seconds = config.CastTime * 0.62
	play("Ultimate", {
		Seconds = seconds,
		Blend = 0.12,
		Tail = 0.3,
		Lock = false,
		Skip = false,
		Shot = function(time: number)
			local root = avatar.Root
			local middle = root.Position + V3(0, 0.9, 0)
			local yaw = MathUtil.yawOf(root.CFrame.LookVector)
			local alpha = math.clamp(time / seconds, 0, 1)
			local angle = yaw + math.rad(-46 + 16 * alpha)
			local reach = 7.4 - 1.4 * alpha
			local eye = middle + V3(-math.sin(angle) * reach, -1.4, -math.cos(angle) * reach)
			return look(Client.Camera.clear(middle, eye), middle + V3(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(-6)), 48
		end,
	})
end

--------------------------------------------------------------------------------
-- STORY
--------------------------------------------------------------------------------
-- Quest:objective -> a short look at what the player has just changed.
local STORY: { [string]: any } = {
	["EmbersOfAshgate:1"] = {
		From = V3(52, 84, 560), To = V3(34, 74, 540), LookFrom = V3(0, 40, 470), LookTo = V3(-4, 38, 460),
		Caption = "Three fires. The farms can see Ashgate again.", Seconds = 4.6,
	},
	["CloserToTheSun:3"] = {
		From = V3(-14, 590, -886), To = V3(-2, 604, -930), LookFrom = V3(12, 612, -1000), LookTo = V3(18, 640, -1100),
		Caption = "Three bells, one wind. The temple hears you coming.", Seconds = 5,
	},
	["TheUnmade:3"] = {
		From = V3(1040, 74, -250), To = V3(1052, 70, -286), LookFrom = V3(1068, 84, -420), LookTo = V3(1070, 104, -462),
		Caption = "Three rifts shut. Something behind the Maw turns its head.", Seconds = 5,
	},
}

local function story(quest: string, index: number, value: number)
	local shot = STORY[quest .. ":" .. index]
	if not shot then
		return
	end
	if value < QuestConfig.Quests[quest].Objectives[index].Count or not allowed() then
		return
	end
	task.delay(1.1, function()
		if scene or Client.State.attribute("InCombat") or not Client.State.isAlive() then
			Cinematics.Caption:Fire(shot.Caption, 4)
			return
		end
		play("Story", {
			Seconds = shot.Seconds,
			Blend = 1.2,
			Tail = 1.2,
			Shot = dolly(shot.From, shot.To, shot.LookFrom, shot.LookTo, shot.Seconds, 64, 56),
			Beats = { { 0.9, function()
				Cinematics.Caption:Fire(shot.Caption, shot.Seconds - 1.2)
			end } },
		})
	end)
end

-- After the last quest: the thin gold line.
function Cinematics.ending()
	local eclipse = Client.Sky.Eclipse
	local function gold()
		if eclipse then
			eclipse.Dawn = 0.55
		end
	end
	if not allowed() then
		gold()
		return
	end
	local lines = {
		{ 1.4, "Nobody cheered. They only stopped, one by one, and looked up." },
		{ 6.2, "A line, thin as a hair, along the edge of the dark." },
		{ 11, "Nobody had a word for the color any more." },
		{ 15.2, "So the children made one up." },
	}
	local beats = {
		{ 0, function()
			Client.Audio.Music.hush(7)
		end },
		{ 20, function()
			Cinematics.Card:Fire({ Kind = "Ending", Title = "ECLIPSE", Subtitle = "The Last Awakening", Color = rgb(255, 214, 138), Seconds = 6 })
			Client.Audio.play("Victory")
		end },
	}
	for _, line in lines do
		table.insert(beats, { line[1], function()
			Cinematics.Caption:Fire(line[2], 4.2)
		end })
	end
	table.sort(beats, function(a: any, b: any)
		return a[1] < b[1]
	end)
	local up = if eclipse then eclipse.Direction else V3(0, 0.36, -0.93)
	play("Ending", {
		Seconds = 27,
		Blend = 2.4,
		Tail = 2,
		Beats = beats,
		Finish = gold,
		Shot = function(time: number)
			local alpha = ease(time, 0, 24)
			if eclipse then
				eclipse.Dawn = ease(time, 5.5, 14)
			end
			local eye = V3(6, 128, 872):Lerp(V3(0, 146, 846), alpha)
			return look(eye, V3(0, 118, 700):Lerp(eye + up * 300, ease(time, 2, 16))), 64 - 20 * alpha
		end,
	})
end

--------------------------------------------------------------------------------
-- TRAVEL, DEATH, RETURN
--------------------------------------------------------------------------------
local function arrived(_frame: CFrame, reason: string)
	local screen = Client.Vfx.Screen
	if reason == "Spawn" or reason == "Travel" or reason == "Fall" then
		Client.Sky.grade("Death", nil, 0.5)
		Client.Audio.muffle(0)
		screen.cut(1)
		task.delay(0.35, function()
			if not (scene and scene.Name == "Awakening") then
				screen.fade(0, 0.9)
			end
		end)
	end
end

--------------------------------------------------------------------------------
function Cinematics.Update(dt: number)
	local current = scene
	if current then
		current.Time += dt
		while current.Beats[1] and current.Time >= current.Beats[1][1] do
			local beat = table.remove(current.Beats, 1) :: any
			beat[2]()
			if scene ~= current then
				return
			end
		end
		if current.Time >= current.Seconds then
			stop(false)
		end
	else
		tryRegion()
	end
end

function Cinematics.Init()
	Net.on("Cinematic", function(kind: string, id: string?)
		if kind == "Awakening" then
			Cinematics.opening()
		elseif kind == "Region" and id then
			Cinematics.region(id)
		end
	end)
	Net.on("Teleported", arrived)
	Net.on("QuestEvent", function(kind: string, quest: string, index: number?, value: number?)
		if kind == "Progress" and index and value then
			story(quest, index, value)
		elseif kind == "Completed" and quest == "TheLastAwakening" then
			-- Let the conversation end first
			task.spawn(function()
				repeat
					task.wait(0.3)
				until not Client.Input.Locked
				task.wait(0.8)
				if not scene then
					Cinematics.ending()
				end
			end)
		end
	end)
	Client.Input.Command:Connect(function(action: string)
		if action == "Skip" then
			Cinematics.skip()
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if scene and (input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Space) then
			Cinematics.skip()
		end
	end)
end

function Cinematics.Start()
	-- Nothing is worth watching while being hit
	Client.Combat.Hurt:Connect(function(info: any)
		if scene and scene.Locked and info.Kind ~= "Heal" and scene.Name ~= "Boss" and scene.Name ~= "Awakening" then
			stop(true)
		end
	end)
	Client.Combat.Died:Connect(function()
		if scene then
			stop(true)
		end
		Client.Sky.grade("Death", { Saturation = -0.75, Contrast = 0.12, Brightness = -0.1, Tint = rgb(214, 190, 224) }, 0.8)
		Client.Audio.muffle(0.8)
	end)
	if Client.State.get("Quests.Completed.TheLastAwakening") and Client.Sky.Eclipse then
		Client.Sky.Eclipse.Dawn = 0.55
	end
end

return Cinematics
