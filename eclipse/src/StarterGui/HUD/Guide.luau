--!nonstrict
--[[
	Guide
	Teaches the controls by letting the player use them. One line at the bottom at a time;
	it disappears the moment the thing was done, and the whole guide is over after the first
	fight. Later a few lessons come back when they first matter (a flask at low health, an
	awakening that is ready).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

-- Id, keys to show, text, touch text. `When` decides if it is time, `Done` if it is learned.
type Lesson = { Id: string, Keys: { string }, Text: string, Touch: string?, When: ((any) -> boolean)?, Done: (any, any) -> boolean, After: number? }

local LESSONS: { Lesson } = {
	{
		Id = "Move",
		Keys = { "Move" },
		Text = "Walk",
		Touch = "Walk with the left thumb, look with the right",
		Done = function(_, memory)
			return memory.Walked > 14
		end,
	},
	{
		Id = "Sprint",
		Keys = { "Sprint" },
		Text = "Hold to sprint, tap to dash",
		Touch = "Push the stick all the way to sprint",
		Done = function(Client, memory)
			return Client.Movement.Sprinting or memory.Dodges > 0
		end,
	},
	{
		Id = "Strike",
		Keys = { "Light", "Heavy" },
		Text = "Strike. Mix both to end a combo differently",
		Touch = "Strike with the large button; the one above it is a heavy blow",
		When = function(Client)
			return Client.State.attribute("InCombat") == true or Client.Targets.best(Client.Movement.Root.Position, Client.Camera.forward(), 46, 90) ~= nil
		end,
		Done = function(_, memory)
			return memory.Hits >= 4
		end,
	},
	{
		Id = "Dodge",
		Keys = { "Dodge" },
		Text = "Dodge just before a blow lands and time slows down",
		When = function(Client)
			return Client.State.attribute("InCombat") == true
		end,
		Done = function(_, memory)
			return memory.Dodges >= 2
		end,
	},
	{
		Id = "Ability",
		Keys = { "Ability1" },
		Text = "Cast an ability",
		Touch = "Cast an ability with the small round buttons",
		When = function(Client)
			return Client.State.attribute("InCombat") == true and Client.Abilities.inSlot(1) ~= nil
		end,
		Done = function(_, memory)
			return memory.Casts >= 1
		end,
	},
	{
		Id = "Lock",
		Keys = { "LockOn" },
		Text = "Keep your eyes on one enemy",
		When = function(Client)
			return Client.State.attribute("InCombat") == true
		end,
		Done = function(Client, _)
			return Client.Targets.Lock ~= nil
		end,
		After = 12,
	},
	{
		Id = "Flask",
		Keys = { "Flask" },
		Text = "Drink before it is too late",
		When = function(Client)
			local State = Client.State
			return (State.attribute("Flasks") or 0) > 0 and (State.attribute("Health") or 1) < (State.attribute("MaxHealth") or 1) * 0.45
		end,
		Done = function(_, memory)
			return memory.Drinks >= 1
		end,
	},
	{
		Id = "Journal",
		Keys = { "Journal", "Map" },
		Text = "Your journal and the map",
		Touch = "The buttons at the top open your journal, the map and your gear",
		When = function(Client)
			return not Client.State.attribute("InCombat") and next(Client.State.get("Quests.Completed") or {}) ~= nil
		end,
		Done = function(_, memory)
			return memory.Pages >= 1
		end,
		After = 14,
	},
	{
		Id = "Glide",
		Keys = { "Jump" },
		Text = "Press again in the air to glide",
		When = function(Client)
			return Client.Movement.AirTime > 0.5 and Client.Movement.Mode == "Air" and Client.Movement.height(60) > 16
		end,
		Done = function(Client, _)
			return Client.Movement.Mode == "Glide"
		end,
	},
}

-- What was learned stays learned for the session, even when the HUD is rebuilt
local learned: { [string]: boolean } = {}
local memory = { Walked = 0, Dodges = 0, Hits = 0, Casts = 0, Drinks = 0, Pages = 0 }

return function(root: Frame, trove: any, Client: any)
	local veteran = (Client.State.get("Level") or 1) >= 4
	local touch = UI.Touch

	local box = UI.frame(root, { Name = "Box", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(if touch then 0.44 else 0.5, 0, 1, if touch then -212 elseif UI.Compact then -120 else -170), Size = offset(0, 44), AutomaticSize = Enum.AutomaticSize.X, Visible = false })
	local veil = UI.new("Frame", box, { Name = "Veil", Size = scale(1, 1), BackgroundColor3 = C.Ink, ZIndex = 0 })
	UI.fade(veil, 0, { { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.35 }, { 1, 1 } })
	local inner = UI.frame(box, { Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	UI.pad(inner, 60, 0)
	UI.list(inner, "H", 10)
	local keys = UI.frame(inner, { Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(keys, "H", 6)
	local label = UI.text(inner, "", "Body", { LayoutOrder = 1, TextStrokeTransparency = 0.7, TextSize = if UI.Compact then 20 else 22 })

	local current: Lesson? = nil
	local shown, pause = 0, 1.2

	local function show(lesson: Lesson?)
		current = lesson
		shown = 0
		box.Visible = lesson ~= nil
		if not lesson then
			return
		end
		UI.clear(keys)
		for _, action in lesson.Keys do
			UI.key(keys, action, 30)
		end
		label.Text = if touch and lesson.Touch then lesson.Touch else lesson.Text
		keys.Visible = not touch
	end

	trove:Add(Client.Movement.Dodged:Connect(function()
		memory.Dodges += 1
	end))
	trove:Add(Client.Combat.Hit:Connect(function()
		memory.Hits += 1
	end))
	trove:Add(Client.Abilities.Cast:Connect(function()
		memory.Casts += 1
	end))
	trove:Add(Client.Combat.Hurt:Connect(function(info: any)
		if info.Kind == "Heal" then
			memory.Drinks += 1
		end
	end))
	trove:Add(Client.Interface.Changed:Connect(function(page: string?)
		if page then
			memory.Pages += 1
		end
	end))

	local last: Vector3? = nil
	return {
		Update = function(dt: number)
			local body = Client.Movement.Root
			if not body then
				return
			end
			if last then
				memory.Walked += math.min((body.Position - last).Magnitude, 2)
			end
			last = body.Position
			local lesson = current
			if lesson then
				shown += dt
				if lesson.Done(Client, memory) or shown > (lesson.After or 40) then
					learned[lesson.Id] = true
					pause = 1.4
					show(nil)
				elseif lesson.When and shown > 5 and not lesson.When(Client) then
					-- The moment has passed; it will come again
					pause = 1
					show(nil)
				end
				return
			end
			pause -= dt
			if pause > 0 then
				return
			end
			pause = 0.4
			for _, entry in LESSONS do
				if not learned[entry.Id] then
					if entry.Done(Client, memory) or (veteran and entry.Id ~= "Glide") then
						learned[entry.Id] = true
					elseif not entry.When or entry.When(Client) then
						show(entry)
						return
					end
				end
			end
		end,
	}
end
