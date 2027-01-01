--!nonstrict
--[[ The real client scripts against the real server: starting up, moving, fighting. ]]
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")

local Enum, Vector3 = roblox.Enum, roblox.Vector3
local K = Enum.KeyCode

local world = Harness.boot({ Regions = "FallenKingdom", Client = true })
local actor = world:join("Ayla", "Shadow")
local pilot = Pilot.new(world, actor)
local c = pilot.c

world:check("profile arrived on the client", pilot:run(5, function()
	return c.State.Data ~= nil
end) or c.State.Data ~= nil)
world:check("the awakening plays for a new character", pilot:run(6, function()
	return c.Cinematics.Playing == "Awakening"
end) or c.Cinematics.Playing == "Awakening")
world:check("controls come back after skipping it", pilot:ready())

--------------------------------------------------------------------------------
-- MOVING
--------------------------------------------------------------------------------
local start = pilot:position()
pilot:look(Vector3.new(0, 0, -1))
pilot:stick(0, -1)
pilot:run(1)
local walked = (pilot:position() - start).Magnitude
world:check("walking covers ground", walked > 12 and walked < 22, walked)
world:check("walks where the camera looks", pilot:position().Z < start.Z - 10)
pilot:press(K.LeftShift)
pilot:run(0.6)
start = pilot:position()
pilot:run(1)
local sprinted = (pilot:position() - start).Magnitude
pilot:release(K.LeftShift)
world:check("sprinting is faster", sprinted > walked * 1.3, sprinted)
pilot:stick(0, 0)
pilot:run(0.5)

local ground = pilot:position().Y
local top = ground
pilot:tap(K.Space)
pilot:run(0.6, function()
	top = math.max(top, pilot:position().Y)
	return false
end)
world:check("jumping leaves the ground", top - ground > 6 and top - ground < 12, top - ground)
pilot:run(0.8)

start = pilot:position()
pilot:stick(1, 0)
pilot:tap(K.Q)
pilot:run(0.5)
pilot:stick(0, 0)
world:check("a dodge carries the body sideways", math.abs(pilot:position().X - start.X) > 14, pilot:position().X - start.X)
world:check("the server saw the dodge", world:server(function()
	return actor:state().DodgeStart
end) > 0)
pilot:run(1)

-- Gliding: off the edge of the shrine's plateau
actor:teleport(Vector3.new(0, 210, 600), Vector3.new(0, 0, -1))
pilot:run(0.4)
pilot:tap(K.Space)
pilot:run(0.5)
world:check("a second jump opens the glide", c.Movement.Mode == "Glide", c.Movement.Mode)
local height = pilot:position().Y
start = pilot:position()
pilot:look(Vector3.new(0, 0, -1))
pilot:stick(0, -1)
pilot:run(1.5)
world:check("gliding sinks slowly", height - pilot:position().Y < 20, height - pilot:position().Y)
world:check("gliding carries far", (pilot:position() - start).Magnitude > 35, (pilot:position() - start).Magnitude)
pilot:stick(0, 0)
pilot:run(12, function()
	return c.Movement.Mode == "Ground"
end)
world:check("and ends on the ground", c.Movement.Mode == "Ground", c.Movement.Mode)
pilot:healthy("moving")

--------------------------------------------------------------------------------
-- FIGHTING
--------------------------------------------------------------------------------
actor:teleport(Vector3.new(0, 90, 760), Vector3.new(0, 0, -1))
pilot:run(3)
local enemy = world:enemyNear(pilot:position(), 260, "HollowSoldier") or world:enemyNear(pilot:position(), 400)
world:check("there is an enemy to fight", enemy ~= nil)
if enemy then
	local spot = enemy.Root.Position
	actor:teleport(spot + Vector3.new(0, 4, 12), Vector3.new(0, 0, -1))
	pilot:run(1.2)
	local seen = c.Enemies.All[enemy.Id]
	world:check("the client shows the enemy", seen ~= nil and seen.Body ~= nil)
	local target = c.Targets.get(enemy.Id)
	world:check("the enemy can be targeted", target ~= nil)
	pilot:look((enemy.Root.Position - pilot:position()) * Vector3.new(1, 0, 1))
	pilot:tap(K.T)
	pilot:run(0.3)
	world:check("lock-on finds it", c.Targets.Lock ~= nil)
	pilot:tap(K.T)
	pilot:run(0.1)
	world:check("lock-on lets go again", c.Targets.Lock == nil)
	local before = enemy.Health
	local won = pilot:fight(enemy, 30, { Immortal = true })
	world:check("clicking kills it", won, `{before} -> {enemy.Health}`)
	world:check("the fight can be heard", (function()
		local swings, impacts = 0, 0
		for name, count in c.Audio.Played do
			if string.find(name, "^Swing") or name == "Thrust" then
				swings += count
			elseif string.find(name, "^Impact") then
				impacts += count
			end
		end
		return swings > 0 and impacts > 0
	end)())
	pilot:run(5)
	world:check("its body is cleared away", c.Enemies.All[enemy.Id] == nil)
end
pilot:press(K.F)
pilot:run(0.3)
world:check("holding block raises the guard on both sides", c.Combat.Blocking and world:server(function()
	return actor:state().Blocking
end))
pilot:release(K.F)
pilot:run(0.3)
world:check("releasing lowers it", not c.Combat.Blocking)
world:server(function()
	actor:state().Health = 40
end)
pilot:tap(K.R)
pilot:run(1)
world:check("the flask heals", actor:state().Health > 60, actor:state().Health)
pilot:healthy("fighting")
world:finish()
