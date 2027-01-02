--!nonstrict
--[[
	Writes what a client's camera sees to JSON for view.js: all visible parts with the
	colours they have on that client right now, the camera, and the mood of the sky.
]]
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Scene = {}

local function round(value)
	return math.floor(value * 1000 + 0.5) / 1000
end

local function tint(color)
	return { round(color.R), round(color.G), round(color.B) }
end

-- The emulator's characters are plain brown boxes. In the game everybody has their own avatar.
local CLOTHES = {
	Head = { 0.98, 0.84, 0.7 }, Hand = { 0.98, 0.84, 0.7 }, Foot = { 0.2, 0.19, 0.28 },
	LowerArm = { 0.98, 0.84, 0.7 }, UpperArm = { 0.95, 0.95, 0.97 }, Torso = { 0.95, 0.95, 0.97 },
	UpperLeg = { 0.27, 0.36, 0.55 }, LowerLeg = { 0.27, 0.36, 0.55 },
}
local function dress(part)
	local model = part.Parent
	if model and model:FindFirstChildOfClass("Humanoid") then
		for ending, color in CLOTHES do
			if string.sub(part.Name, -#ending) == ending then
				return color
			end
		end
	end
	return nil
end

function Scene.snapshot(client, reach)
	local workspace = client.dm:GetService("Workspace")
	local lighting = client.dm:GetService("Lighting")
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local parts = {}
	for _, part in workspace:GetDescendants() do
		if not part:IsA("BasePart") or part:IsA("Terrain") then
			continue
		end
		local clear = 1 - (1 - part.Transparency) * (1 - (part.LocalTransparencyModifier or 0))
		if clear >= 0.98 or (part.Position - eye).Magnitude > (reach or 2600) + part.Size.Magnitude then
			continue
		end
		local shape = 0
		if part.ClassName == "WedgePart" then
			shape = 1
		elseif part.ClassName == "CornerWedgePart" then
			shape = 4
		elseif part:FindFirstChildOfClass("SpecialMesh") then
			shape = 3
		elseif part.ClassName == "Part" then
			shape = if part.Shape.Name == "Cylinder" then 2 elseif part.Shape.Name == "Ball" then 3 else 0
		end
		local x, y, z, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
		local s, color = part.Size, part.Color
		local cloth = dress(part)
		table.insert(parts, {
			shape, round(x), round(y), round(z), round(a), round(b), round(c), round(d), round(e), round(f), round(g), round(h), round(i),
			round(s.X), round(s.Y), round(s.Z), if cloth then cloth[1] else round(color.R), if cloth then cloth[2] else round(color.G), if cloth then cloth[3] else round(color.B), round(clear),
			if part.CastShadow then 1 else 0, if part.Material.Name == "Neon" then 1 else 0,
		})
	end
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	local sun = lighting:GetSunDirection()
	local mood = {
		light = { direction = { sun.X, sun.Y, sun.Z } },
	}
	if air then
		mood.low = tint(air.Color)
		mood.fog = tint(air.Color)
	end
	local look = camera.CFrame.Position + camera.CFrame.LookVector * 10
	return { parts = parts, mood = mood, camera = { eye = { eye.X, eye.Y, eye.Z }, target = { look.X, look.Y, look.Z }, fov = camera.FieldOfView } }
end

function Scene.write(client, path, reach)
	fs.writeFile(path, serde.encode("json", Scene.snapshot(client, reach)))
end

return Scene
