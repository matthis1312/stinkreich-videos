--!nonstrict
--[[
	Moon
	The luminous ring of haze around the engine's moon. Like the corona it is drawn on top
	of the picture, so a ray tests whether something stands in front of the moon.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent)
local Eclipse = require(script.Parent.Eclipse)
local MathUtil = require(game:GetService("ReplicatedStorage").Modules.MathUtil)

local Moon = { Visible = 0 }

local DISTANCE = 2400
local WIDTH = 2 * DISTANCE * math.tan(math.rad(21))
local PALE = Color3.fromRGB(206, 214, 255)

local anchor: Part
local gui: BillboardGui
local near: any, far: any
local check, seen = 0, 0
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true

function Moon.build()
	anchor = Instance.new("Part")
	anchor.Name = "MoonHalo"
	anchor.Anchored = true
	anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Parent = Workspace.CurrentCamera or Workspace
	gui = Instance.new("BillboardGui")
	gui.Name = "MoonHalo"
	gui.Adornee = anchor
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(WIDTH, WIDTH)
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	near, far = Eclipse.halo(gui, 0.5, 0.0001, 0.42), Eclipse.halo(gui, 1, 0.0001, 0.26)
end

function Moon.update(dt: number, light: any, underground: boolean)
	local direction = Lighting:GetMoonDirection()
	local eye = Client.Camera.CFrame.Position
	check -= dt
	if check <= 0 then
		check = 0.25
		params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
		local open = not underground and direction.Y > 0.05 and not Workspace:Raycast(eye, direction * 1900, params)
		-- Where the black sun stands there is no moon to be seen
		seen = if open and direction:Dot(Eclipse.Direction) < 0.97 then 1 else 0
	end
	Moon.Visible = MathUtil.approach(Moon.Visible, seen, 5, dt)
	gui.Enabled = Moon.Visible > 0.02
	if gui.Enabled then
		anchor.CFrame = CFrame.new(eye + direction * DISTANCE)
		local breath = Moon.Visible * (0.93 + 0.07 * math.sin(os.clock() * 0.4))
		near.Set(PALE, breath)
		far.Set(PALE:Lerp(light.Horizon, 0.55), breath)
	end
end

return Moon
