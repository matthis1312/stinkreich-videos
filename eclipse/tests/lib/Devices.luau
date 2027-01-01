--!nonstrict
--[[
	Devices
	One short session from the plaza to a won fight, played only with a gamepad or only with
	fingers on a phone: walking, looking, every action button, abilities, pages, waystone.
]]
local roblox = require("@lune/roblox")
local Harness = require("./Harness")
local Pilot = require("./Pilot")

local Enum, Vector3, Vector2 = roblox.Enum, roblox.Vector3, roblox.Vector2
local K = Enum.KeyCode

return function(device)
	local touch = device == "Touch"
	local world = Harness.boot({ Regions = "FallenKingdom", Client = true })
	local actor = world:join("Ayla", "Flame", if touch then { viewport = Vector2.new(844, 390), touch = true, notch = 47 } else { gamepad = true })
	local pilot = Pilot.new(world, actor)
	local c, emulator, client = pilot.c, world.emulator, pilot.client
	pilot:run(12, function()
		return c.Movement.Root ~= nil and c.State.Data ~= nil
	end)
	pilot:run(1)
	if c.Cinematics.Playing then
		if touch then
			pilot:run(1)
			local skip
			for _, item in client.player.PlayerGui:GetDescendants() do
				if item:IsA("GuiButton") and item.Parent.Name == "Skip" then
					skip = item
				end
			end
			world:check("there is a button to skip with a finger", skip ~= nil and skip.Parent.Visible)
			if skip then
				emulator:click(client, skip)
			end
		else
			pilot:press(K.ButtonB)
			pilot:run(1.2)
			pilot:release(K.ButtonB)
		end
		pilot:run(3)
	end
	world:check("the scene can be skipped", c.Cinematics.Playing == nil and not c.Input.Locked, c.Cinematics.Playing)
	world:check("the game knows the device", c.Input.Device == device, c.Input.Device)

	local function find(name, inside)
		for _, item in client.player.PlayerGui:GetDescendants() do
			if item.Name == name and item:IsA("GuiButton") and (not inside or item:FindFirstAncestor(inside)) then
				return item
			end
		end
		return nil
	end
	local BUTTONS = { Light = K.ButtonX, Heavy = K.ButtonY, Dodge = K.ButtonB, Jump = K.ButtonA, Block = K.ButtonL2, LockOn = K.ButtonR1, Flask = K.DPadDown, Sprint = K.ButtonR2 }
	local CHORDS = { Ability1 = K.ButtonX, Ability2 = K.ButtonY, Ability3 = K.ButtonB, Ability4 = K.ButtonR1 }
	local function down(action)
		if touch then
			local button = find(action)
			world:check(`there is a button for {action}`, button ~= nil)
			if button then
				emulator:hold(client, button, true)
			end
		elseif CHORDS[action] then
			pilot:press(K.ButtonL1)
			pilot:press(CHORDS[action])
		else
			pilot:press(BUTTONS[action])
		end
	end
	local function up(action)
		if touch then
			local button = find(action)
			if button then
				emulator:hold(client, button, false)
			end
		elseif CHORDS[action] then
			pilot:release(CHORDS[action])
			pilot:release(K.ButtonL1)
		else
			pilot:release(BUTTONS[action])
		end
	end
	local function tap(action)
		down(action)
		pilot:run(0.06)
		up(action)
	end
	local zone = touch and find("Stick")
	local function walk(x, y)
		if not touch then
			return pilot:stick(x, y)
		end
		if x == 0 and y == 0 then
			emulator:touch(client, "left", "Ended", 150, 250, true)
			return
		end
		emulator:touch(client, "left", "Began", 150, 250, true)
		emulator:call(client.context, function()
			emulator.Instances.fire(zone, "InputBegan", client.context.input.fingers.left)
		end)
		emulator:touch(client, "left", "Moved", 150 + x * 80, 250 + y * 80, true)
	end

	-- Looking
	local yaw = c.Camera.yaw()
	if touch then
		emulator:touch(client, "right", "Began", 600, 200)
		for index = 1, 10 do
			emulator:touch(client, "right", "Moved", 600 + index * 12, 200)
			pilot:run(0.02)
		end
		emulator:touch(client, "right", "Ended", 720, 200)
	else
		emulator:stick(client, K.Thumbstick2, 1, 0)
		pilot:run(0.4)
		emulator:stick(client, K.Thumbstick2, 0, 0)
	end
	pilot:run(0.3)
	world:check("the view turns", math.abs(c.Camera.yaw() - yaw) > 0.2, c.Camera.yaw() - yaw)
	yaw = c.Camera.yaw()
	pilot:run(0.5)
	world:check("and stands still when let go", math.abs(c.Camera.yaw() - yaw) < 0.02)

	-- Walking
	local start = pilot:position()
	walk(0, -1)
	pilot:run(1)
	walk(0, 0)
	pilot:run(0.4)
	local gone = pilot:position() - start
	world:check("walking covers ground", gone.Magnitude > 8, gone.Magnitude)
	world:check("towards where the camera looks", gone.Unit:Dot(Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))) > 0.8)
	start = pilot:position()
	pilot:run(0.5)
	world:check("and stops", (pilot:position() - start).Magnitude < 0.5)
	local top = start.Y
	tap("Jump")
	pilot:run(0.6, function()
		top = math.max(top, pilot:position().Y)
		return false
	end)
	world:check("jumps", top - start.Y > 5, top - start.Y)
	pilot:run(0.8)
	local before = world:server(function()
		return actor:state().DodgeStart
	end)
	tap("Dodge")
	pilot:run(0.4)
	world:check("dodges, and the server knows", world:server(function()
		return actor:state().DodgeStart
	end) ~= before)
	pilot:run(0.8)
	down("Block")
	pilot:run(0.3)
	world:check("guards", c.Combat.Blocking and world:server(function()
		return actor:state().Blocking
	end))
	up("Block")
	pilot:run(0.3)
	world:check("lowers the guard", not c.Combat.Blocking)

	-- Pages
	for _, entry in { { "Character", K.ButtonSelect }, { "Map", K.DPadLeft }, { "Journal", K.DPadRight } } do
		if touch then
			emulator:click(client, find(entry[1], "Pages"))
		else
			pilot:tap(entry[2])
		end
		pilot:run(0.6)
		world:check(`{entry[1]} opens`, c.Interface.Page == entry[1], c.Interface.Page)
		if touch then
			emulator:click(client, find("Close", "Top"))
		else
			world:check("something is selected for the stick", client.dm:GetService("GuiService").SelectedObject ~= nil)
			local page = c.Interface.Page
			pilot:tap(K.ButtonR1)
			pilot:run(0.5)
			world:check("the bumper turns the page", c.Interface.Page ~= page and c.Interface.Page ~= nil, c.Interface.Page)
			pilot:tap(K.ButtonB)
		end
		pilot:run(0.5)
		world:check("and closes again", c.Interface.Page == nil and not c.Input.Locked, c.Interface.Page)
	end

	-- Fighting
	local enemy = world:enemyNear(Vector3.new(60, 56, 672), 200, "HollowSoldier")
	if enemy then
		actor:teleport(enemy.Root.Position + Vector3.new(0, 4, 9), Vector3.new(0, 0, -1))
		pilot:run(1)
		tap("LockOn")
		pilot:run(0.3)
		world:check("locks on", c.Targets.Lock ~= nil)
		actor:level(20, "Crownfall", "WardensPlate")
		world:server(function()
			enemy.MaxHealth, enemy.Health = 4000, 4000
		end)
		for _, action in { "Light", "Heavy" } do
			local health = enemy.Health
			for _ = 1, 8 do
				world:server(function()
					actor:state().Health = actor:state().MaxHealth
				end)
				tap(action)
				pilot:run(0.5, function()
					return enemy.Health < health
				end)
			end
			world:check(`{action} wounds the enemy`, enemy.Health < health, enemy.Health - health)
		end
		local cast
		c.Abilities.Cast:Connect(function(id)
			cast = id
		end)
		pilot:run(1.5)
		tap("Ability1")
		pilot:run(1.5)
		world:check("an ability is cast", cast ~= nil)
		world:server(function()
			actor:state().Health = 60
		end)
		pilot:run(1)
		tap("Flask")
		pilot:run(1.6)
		world:check("the flask heals", actor:state().Health > 200, actor:state().Health)
		world:server(function()
			world.services.EnemyService.despawn(enemy)
		end)
	else
		world:check("there is an enemy", false)
	end

	-- A waystone
	local stone = world.workspace.InteractiveObjects:FindFirstChild("Waystone_Ashgate", true)
	local root = stone and stone:FindFirstChild("Root")
	world:check("there is a waystone", root ~= nil)
	if root then
		actor:teleport(root.Position + Vector3.new(0, 2, 6), Vector3.new(0, 0, -1))
		pilot:run(3)
		if c.Cinematics.Playing then
			pilot:run(8)
		end
		local prompt = c.Interaction.Current
		world:check("a prompt is offered", prompt ~= nil)
		if prompt and touch then
			local button = find("Prompt")
			emulator:hold(client, button, true)
			pilot:run(prompt.HoldDuration + 0.2)
			emulator:hold(client, button, false)
		elseif prompt then
			pilot:press(K.ButtonX)
			pilot:run(prompt.HoldDuration + 0.2)
			pilot:release(K.ButtonX)
		end
		pilot:run(0.6)
		world:check("the waystone wakes", actor:data().Unlocks.Waystones.Ashgate == true)
	end
	pilot:healthy(device)
	world:finish()
end
