-- Everything placed by hand stands on something, and is neither buried nor hanging in the air.
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Spatial = require("../emulator/Spatial")
local Types = require("../emulator/Types")
local Vector3 = roblox.Vector3

local world = Harness.boot({})
local content, layout, npcs = world:config("WorldContent"), world:config("WorldLayout"), world:config("NpcConfig")
local workspace = world.workspace
local params = Types.RaycastParams.new()
params.FilterType = roblox.Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain, workspace.Regions }
params.RespectCanCollide = true
params.IgnoreWater = false -- some echoes float over a lake

local function look(label, position)
	local below = Spatial.raycast(workspace, position + Vector3.new(0, 2.5, 0), Vector3.new(0, -9, 0), params)
	-- Buried when the land itself is overhead
	local above = Spatial.raycast(workspace, position + Vector3.new(0, 7, 0), Vector3.new(0, -5, 0), params)
	local buried = above ~= nil and above.Instance.Name == "Terrain"
	local x, y, z = math.round(position.X), math.round(position.Y), math.round(position.Z)
	world:check(`{label} stands on something`, below ~= nil, `{x}, {y}, {z}`)
	world:check(`{label} is not buried`, not buried, `{x}, {y}, {z}`)
end
local function placed(name, hint)
	local found = workspace.InteractiveObjects:FindFirstChild(name, true)
	local root = found and (found:FindFirstChild("Root") or (found:IsA("BasePart") and found))
	return if root then root.Position else hint
end
for _, entry in content.Chests do
	look("chest " .. entry[1], placed("Chest_" .. entry[1], entry[3]))
end
for _, entry in content.Echoes do
	look("echo " .. entry[1], placed("Echo_" .. entry[1], entry[2]))
end
for _, stone in layout.Waystones do
	look("waystone " .. stone.Id, placed("Waystone_" .. stone.Id, stone.Position) + Vector3.new(0, 0, 6))
end
local camps = 0
for _, camp in content.Camps do
	look("camp " .. camp.Id, camp.Position)
	camps += 1
end
-- Where the enemies really stand
for _, enemy in world.services.EnemyService.All do
	local below = Spatial.raycast(workspace, enemy.Root.Position + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), params)
	world:check(`{enemy.Config.Name} of {enemy.Camp and enemy.Camp.Id or "?"} has ground`, below ~= nil, tostring(enemy.Root.Position))
end
world:note(`{camps} camps`)
world:finish()
