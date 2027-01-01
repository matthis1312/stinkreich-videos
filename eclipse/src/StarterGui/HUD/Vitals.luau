--!nonstrict
--[[
	Vitals
	Level, health, energy, awakening and active blessings. Bottom left with a keyboard or
	gamepad; on touch screens it moves to the top so thumbs never cover it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local ProgressionConfig = require(ReplicatedStorage.Configurations.ProgressionConfig)
local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

local BUFFS: { [string]: { any } } = {
	Perfect = { "Hourglass", C.Good },
	Ambush = { "Eye", C.Corona },
	DashReset = { "Dash", C.EnergyBright },
	Leap = { "Up", C.EnergyBright },
	Airborne = { "Feather", C.Shield },
	Infernal = { "Flame", Color3.fromRGB(255, 150, 80) },
	Phoenix = { "Phoenix", Color3.fromRGB(255, 180, 90) },
	ThunderCrown = { "Corona", Color3.fromRGB(150, 210, 255) },
	Barrier = { "Shield", C.Shield },
}

return function(root: Frame, trove: any, Client: any)
	local State = Client.State
	local touch, compact = UI.Touch, UI.Compact
	local wide = if compact then 250 else 340
	local disc = if compact then 66 else 84

	local box = UI.frame(root, {
		Name = "Box",
		AnchorPoint = Vector2.new(0, if touch then 0 else 1),
		Position = if touch then UDim2.fromOffset(18, if compact then 52 else 70) else UDim2.new(0, 40, 1, -36),
		Size = offset(disc + 18 + wide, disc + 30),
	})

	-- The disc: level in the middle, experience around it, awakening as the corona
	local badge = UI.frame(box, { Name = "Level", AnchorPoint = Vector2.new(0, 0.5), Position = scale(0, 0.5), Size = offset(disc, disc) })
	local face = UI.new("Frame", badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, -18, 1, -18), BackgroundColor3 = C.Ink, BackgroundTransparency = 0.15 })
	UI.corner(face, 0.5)
	local glow = UI.stroke(face, C.Corona, 0.55, 1)
	local xp = UI.ring(badge, disc - 8, 3, C.Corona:Lerp(C.Faint, 0.35))
	xp.Root.AnchorPoint, xp.Root.Position = Vector2.new(0.5, 0.5), scale(0.5, 0.5)
	local awakening = UI.ring(badge, disc + 8, 3, C.Awakening)
	awakening.Root.AnchorPoint, awakening.Root.Position = Vector2.new(0.5, 0.5), scale(0.5, 0.5)
	local level = UI.text(badge, "1", "Number", { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), TextSize = if compact then 25 else 32, TextXAlignment = Enum.TextXAlignment.Center })

	local side = UI.frame(box, { Name = "Bars", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, disc + 16, 0.5, 2), Size = offset(wide, 56) })
	local numbers = UI.text(side, "", "Strong", { Position = offset(2, -3), TextColor3 = C.Text, TextStrokeTransparency = 0.75 })
	local health = UI.bar(side, { Position = offset(0, 22), Size = UDim2.new(1, 0, 0, if compact then 13 else 16) }, { Color = C.Health, Bright = C.HealthBright })
	local shield = UI.new("Frame", health.Root, { Name = "Shield", BackgroundColor3 = C.Shield, BackgroundTransparency = 0.15, Size = scale(0, 1), ZIndex = 3 })
	local energy = UI.bar(side, { Position = offset(0, if compact then 40 else 44), Size = UDim2.new(0.8, 0, 0, if compact then 6 else 7) }, { Color = C.Energy, Bright = C.EnergyBright, Trail = false })

	-- "Ready" line above the bars once the awakening is full
	local call = UI.frame(box, { Name = "Awaken", AnchorPoint = Vector2.new(0, if touch then 0 else 1), Position = if touch then UDim2.new(0, 2, 1, 4) else UDim2.fromOffset(2, -6), Size = offset(300, 28), Visible = false })
	UI.list(call, "H", 9)
	UI.key(call, "Transform")
	local callText = UI.text(call, "Awaken", "Name", { TextColor3 = C.Awakening, LayoutOrder = 2 })

	local buffs = UI.frame(box, { Name = "Buffs", AnchorPoint = Vector2.new(0, if touch then 0 else 1), Position = if touch then UDim2.new(0, disc + 16, 1, -12) else UDim2.fromOffset(disc + 16, 14), Size = offset(wide, 30) })
	UI.list(buffs, "H", 7, "Left", "Bottom")
	local active: { [string]: any } = {}

	local function refreshHealth()
		local now, most = State.attribute("Health") or 0, math.max(State.attribute("MaxHealth") or 1, 1)
		local extra = State.attribute("Shield") or 0
		health:Set(now / most)
		shield.Size = scale(math.clamp(extra / most, 0, 1), 1)
		shield.Visible = extra > 0
		numbers.Text = `{UI.count(math.ceil(now))} <font color="#{C.Faint:ToHex()}">/ {UI.count(most)}</font>` .. (if extra > 0 then `  <font color="#{C.Shield:ToHex()}">+{UI.count(math.ceil(extra))}</font>` else "")
	end
	local function refreshEnergy()
		energy:Set((State.attribute("Energy") or 0) / math.max(State.attribute("MaxEnergy") or 1, 1))
	end
	local function refreshLevel()
		local now = State.get("Level") or 1
		level.Text = tostring(now)
		local need = ProgressionConfig.xpToNext(now)
		xp:Set(if now >= ProgressionConfig.MaxLevel or need <= 0 then 1 else (State.get("Xp") or 0) / need)
	end
	local ready = false
	local function refreshAwakening()
		local value = State.attribute("Awakening") or 0
		local form = State.attribute("Form")
		local transformed = type(form) == "string" and form ~= ""
		awakening:Set(value / 100)
		local can = value >= 100 and State.get("Form") ~= nil and State.get("Form") ~= "" and not transformed
		if can ~= ready then
			ready = can
			call.Visible = can and not touch
			if can then
				local config = FormConfig.Forms[State.get("Form")]
				callText.Text = if config then `Awaken  ·  {config.Name}` else "Awaken"
				UI.Sound("AwakeningReady")
			end
		end
		-- Nothing to awaken yet: the outer ring stays hidden until a form is known
		awakening.Root.Visible = next(State.get("Unlocks.Forms") or {}) ~= nil
	end

	for _, name in { "Health", "MaxHealth", "Shield" } do
		trove:Add(State.onAttribute(name, refreshHealth))
	end
	for _, name in { "Energy", "MaxEnergy" } do
		trove:Add(State.onAttribute(name, refreshEnergy))
	end
	for _, name in { "Awakening", "Form" } do
		trove:Add(State.onAttribute(name, refreshAwakening))
	end
	trove:Add(State.watch("Level", refreshLevel))
	trove:Add(State.watch("Xp", refreshLevel))
	trove:Add(State.watch("Unlocks.Forms", refreshAwakening))
	trove:Add(State.watch("Form", refreshAwakening))
	refreshHealth()
	refreshEnergy()
	refreshLevel()
	refreshAwakening()
	health:Set(health.Value, true)

	trove:Add(Client.Combat.BuffChanged:Connect(function(name: string, seconds: number)
		local look = BUFFS[name]
		local entry = active[name]
		if seconds <= 0 then
			if entry then
				entry.Root:Destroy()
				active[name] = nil
			end
			return
		elseif not look then
			return
		end
		if not entry then
			local ring = UI.ring(buffs, 30, 2, look[2])
			UI.icon(ring.Root, look[1], 18, look[2], { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5) })
			entry = { Root = ring.Root, Ring = ring }
			active[name] = entry
		end
		entry.Until, entry.Length = os.clock() + seconds, seconds
	end))

	local clock = 0
	return {
		Update = function(dt: number)
			clock += dt
			health:Step(dt)
			for _, entry in active do
				entry.Ring:Set((entry.Until - os.clock()) / entry.Length)
			end
			if ready then
				local beat = 0.5 + 0.5 * math.sin(clock * 4)
				glow.Color = C.Corona:Lerp(C.Awakening, beat)
				glow.Transparency = 0.5 - 0.5 * beat
				callText.TextTransparency = 0.25 * beat
			end
		end,
	}
end
