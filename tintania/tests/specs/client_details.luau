-- Small things that were wrong once: the arrow, key caps after another device was picked up,
-- limbs after a flight, stamps that were earned before they existed.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Visitors = require("../lib/Visitors")

local Enum, Vector3, CFrame = roblox.Enum, roblox.Vector3, roblox.CFrame
local K = Enum.KeyCode

local world = Harness.boot({ Client = true })
local Services = Visitors.Store
local Template = world.emulator:serverModule("ServerScriptService/DataManager/Template")
local record = world:server(Template.create)
record.Stats.Thing, record.Stats.Sketch = 120, 6
Services.stores["global/Tintania_Profiles_v1"]["player_1001"] = { Data = record, Meta = { Version = 1, Saved = 0 } }
local actor = world:join("Ayla")
local pilot = Pilot.new(world, actor)
local C = pilot.c
world:run(25, function()
	return actor.client.player:GetAttribute("Curtain") == true
end)
pilot:play()
world:run(2)

-- Stamps
local data = actor:data()
world:check("stamps that were earned already are given on arrival", data.Stamps.First and data.Stamps.Painter and data.Stamps.Pages, data.Stamps)
world:check("the others are not", not data.Stamps.Master and not data.Stamps.AllPages and not data.Stamps.Great)

-- The arrow above the goal ends in one tip that points down
world:run(1)
local wedges = {}
for _, part in actor.client.dm:GetService("Workspace").Guide:GetChildren() do
	if part.ClassName == "WedgePart" then
		table.insert(wedges, part)
	end
end
world:check("the arrow has two heads, a line and a fill", #wedges == 4, #wedges)
local out, pointed = 0, 0
for _, wedge in wedges do
	if wedge.Position.Y < 3000 then
		out += 1
	end
	local half = wedge.Size / 2
	-- The edge where the slope begins (top back) and the one where it ends (bottom front)
	local thick = (wedge.CFrame * CFrame.new(0, half.Y, half.Z)).Position
	local thin = (wedge.CFrame * CFrame.new(0, -half.Y, -half.Z)).Position
	for _, other in wedges do
		if other ~= wedge and (other.Size - wedge.Size).Magnitude < 0.01 then
			local twin = (other.CFrame * CFrame.new(0, other.Size.Y / 2, other.Size.Z / 2)).Position
			if (twin - thick).Magnitude < 0.02 and thick.Y < thin.Y - 1 then
				pointed += 1
			end
		end
	end
end
world:check("it is shown", out == 4, out)
world:check("both halves meet in one tip below", pointed == 4, pointed)

-- Key caps follow the device without a new interface
local function caps()
	local list = {}
	local pots = pilot:find("Hud/Pots")
	for _, item in pots:GetDescendants() do
		if item.Name == "Key" then
			local seen, node = true, item
			while node ~= pots do
				if not node.Visible then
					seen = false
				end
				node = node.Parent
			end
			if seen then
				for _, label in item:GetChildren() do
					if label.ClassName == "TextLabel" then
						table.insert(list, label.Text)
					end
				end
			end
		end
	end
	table.sort(list)
	return table.concat(list, " ")
end
local views = C.Interface.Views
local before = views.Pots
world:check("keys stand under the pots", caps() == "1 2 3", caps())
local function foot()
	local body = before.Root.Pots.Red.Body
	return body.AbsolutePosition.Y + body.AbsoluteSize.Y
end
local low = foot()
actor.client.gamepad = true
pilot:press(K.ButtonL3)
pilot:release(K.ButtonL3)
world:run(0.3)
world:check("a gamepad is noticed", C.Device.Kind == "Pad", C.Device.Kind)
world:check("its buttons stand beside the pots", caps() == "LB RB", caps())
world:check("nothing was built anew for it", views.Pots == before)
world:check("the pots moved down to where the keys were", foot() > low + 20, `{low} {foot()}`)
pilot:press(K.ButtonR1)
pilot:release(K.ButtonR1)
world:run(0.3)
world:check("and they work", C.Brush.Base == "Yellow", C.Brush.Base)
pilot:press(K.One)
pilot:release(K.One)
world:run(0.3)
world:check("back to the keyboard", C.Device.Kind == "Keys" and caps() == "1 2 3" and C.Brush.Base == "Red", caps())

-- Arms after a flight, as long as no animation of the engine runs (the emulator has none)
local function arm()
	for _, item in actor.client.player.Character:GetDescendants() do
		if item.Name == "LeftShoulder" then
			return item.Transform
		end
	end
	return nil
end
actor:teleport(Vector3.new(4, 60, 74), Vector3.new(0, 0, -1))
pilot:jump(true)
world:run(1)
world:check("the parasol is open and the arm is up", C.Movement.Mode == "Glide" and arm().UpVector.Y < -0.5, C.Movement.Mode)
pilot:jump(false)
world:run(4)
world:check("after landing the arm is down again", C.Movement.Mode == "Walk" and arm() == CFrame.identity, C.Movement.Mode)

pilot:healthy()
world:finish()
