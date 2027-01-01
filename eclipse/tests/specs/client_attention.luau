--!nonstrict
--[[ What leads the eye: the light over the quest, sparks ahead, waystones that change
     colour, decoration that steps back in a fight, and a land that wakes up. ]]
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Vector3 = roblox.Vector3

local world = Harness.boot({ Regions = "FallenKingdom", Client = true })
local actor = world:join("Ayla", "Shadow")
local pilot = Pilot.new(world, actor)
local c = pilot.c
pilot:ready()
local function check(...)
	world:check(...)
end
local function folder(name)
	return pilot:call(function()
		return c.Vfx.Pool.Folder:FindFirstChild(name)
	end)
end
local Colors = world:config("ColorConfig")
local service = world.services

actor:teleport(world:config("WorldLayout").Waystones[2].Position + Vector3.new(9, 4, 0))
pilot:run(4)
check("the quest has a place", c.Beacon.Goal ~= nil)
check("light stands over it", c.Beacon.Shown > 0.5 and folder("Beacon").Low.Beam.Enabled, c.Beacon.Shown)
local flew = false
pilot:run(9, function()
	flew = flew or c.Beacon.Flying
	return flew
end)
check("sparks fly ahead", flew, `{c.Movement.Mode} {c.Beacon.Shown} {pilot:position()}`)
pilot:call(function()
	c.Settings.set("Guidance", false)
end)
pilot:run(4)
check("the setting turns it off", c.Beacon.Shown < 0.05 and not folder("Beacon").Low.Beam.Enabled, c.Beacon.Shown)
pilot:call(function()
	c.Settings.set("Guidance", true)
end)
pilot:run(3)

check("the player has a light of their own", folder("Glow").HeroLight.PointLight.Enabled)
world:server(function()
	actor.player:SetAttribute("InCombat", true)
end)
pilot:run(1.2)
check("decoration steps back in a fight", c.Glow.Focus > 0.6, c.Glow.Focus)
check("the quest light steps back too", c.Beacon.Shown < 0.4, c.Beacon.Shown)
world:server(function()
	actor.player:SetAttribute("InCombat", false)
end)
pilot:run(4)
check("and everything returns", c.Glow.Focus < 0.05, c.Glow.Focus)

local stone = world:config("WorldLayout").Waystones[1]
local function core()
	local model = pilot:call(function()
		return c.Vfx.Pool.Folder:FindFirstAncestorOfClass("Workspace").InteractiveObjects:FindFirstChild("Waystone_" .. stone.Id)
	end)
	return model and model:FindFirstChild("Core")
end
world:server(function()
	service.PlayerData.set(actor.player, "Unlocks.Waystones." .. stone.Id, nil)
end)
actor:teleport(stone.Position + Vector3.new(8, 4, 0))
pilot:run(2)
local function like(a, b)
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.03
end
check("a waystone waits in gold", like(core().Color, Colors.Guide), core().Color)
world:server(function()
	service.PlayerData.set(actor.player, "Unlocks.Waystones." .. stone.Id, true)
end)
pilot:run(2)
check("and rests in blue", like(core().Color, Colors.Known), core().Color)

local before = pilot:call(function()
	return c.Sky.Effects.Grade.Saturation
end)
world:server(function()
	service.PlayerData.set(actor.player, "Unlocks.Bosses.Aldric", 1)
end)
pilot:run(8)
local after = pilot:call(function()
	return c.Sky.Effects.Grade.Saturation
end)
check("colour returns to a freed land", c.Sky.Freed and after > before + 0.08, `{before} {after}`)

world:server(function()
	actor.player:SetAttribute("Health", (actor.player:GetAttribute("MaxHealth") or 100) * 0.05)
end)
local drained = 0
pilot:run(2, function()
	drained = math.min(drained, pilot:call(function()
		return c.Sky.Effects.Events.Saturation
	end))
	return drained < -0.2
end)
check("colour drains near death", drained < -0.2, drained)
pilot:healthy("the player")
world:finish()
