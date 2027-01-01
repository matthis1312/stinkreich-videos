--!nonstrict
--[[
	Eclipse
	The black sun. It hangs low in the north and never moves; castles and mountains stand in
	front of it.

	The disc is a distant ball filled by a Highlight, which ignores fog and is still hidden
	by nearer things. The corona around it is interface light on top of the picture, so it
	has to fade by itself when something covers the disc: a few rays test how much of it can
	be seen.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent)
local MathUtil = require(game:GetService("ReplicatedStorage").Modules.MathUtil)

local Eclipse = {}

local V3 = Vector3.new
local rgb = Color3.fromRGB
local DISTANCE = 2400
local ANGLE = math.rad(6.4)
local RIM = 0.30 -- radius of the disc as a fraction of the corona's width

Eclipse.Direction = V3(0, math.sin(math.rad(21)), -math.cos(math.rad(21)))
Eclipse.Visible = 0 -- 0..1, how much of it can be seen; the sun rays follow it
Eclipse.Dawn = 0 -- 0..1, a thin line of gold at its edge; the story decides

local folder: Folder
local disc: Part
local rim: Highlight
local anchor: Part
local corona: BillboardGui
local glows: { any } = {}
local rays: { any } = {}
local spark: any = nil
local check, seen = 0, 1

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local item: any = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function key(time: number, value: number): NumberSequenceKeypoint
	return NumberSequenceKeypoint.new(time, value)
end

-- A soft ring of light with a dark hole. Newer engines draw it with one radial gradient;
-- where that is missing, a stack of outlines gives nearly the same picture.
local function halo(parent: Instance, size: number, hole: number, strength: number): any
	local frame = make("Frame", parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, ZIndex = 1 })
	make("UICorner", frame, { CornerRadius = UDim.new(0.5, 0) })
	local ok = pcall(function()
		local gradient: any = Instance.new("UIGradient")
		gradient.Type = Enum.GradientType.Radial
		local edge = math.clamp(hole * 2 / size, 0.02, 0.9)
		gradient.Transparency = NumberSequence.new({
			key(0, 1),
			key(edge * 0.94, 1),
			key(edge, 1 - strength),
			key(edge + (1 - edge) * 0.18, 1 - strength * 0.42),
			key(edge + (1 - edge) * 0.5, 1 - strength * 0.12),
			key(1, 1),
		})
		gradient.Parent = frame
	end)
	if ok then
		return { Frame = frame, Set = function(color: Color3, opacity: number)
			frame.BackgroundColor3 = color
			frame.BackgroundTransparency = 1 - opacity
		end }
	end
	frame.BackgroundTransparency = 1
	local strokes = {}
	for index = 0, 9 do
		local width = (hole * 2 / size) * (1 + index * 0.075)
		local ring = make("Frame", frame, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(width, width), BackgroundTransparency = 1 })
		make("UICorner", ring, { CornerRadius = UDim.new(0.5, 0) })
		local stroke = make("UIStroke", ring, { Thickness = 5 + index * 1.5, Transparency = 1 })
		table.insert(strokes, { Stroke = stroke, Share = strength * (1 - index / 10) ^ 2 })
	end
	return { Frame = frame, Set = function(color: Color3, opacity: number)
		for _, item in strokes do
			item.Stroke.Color = color
			item.Stroke.Transparency = 1 - item.Share * opacity
		end
	end }
end

Eclipse.halo = halo

function Eclipse.build()
	folder = make("Folder", Workspace.CurrentCamera or Workspace, { Name = "Eclipse" })
	disc = make("Part", folder, {
		Name = "BlackSun",
		Shape = Enum.PartType.Ball,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.SmoothPlastic,
		Color = rgb(6, 3, 12),
		Size = V3(1, 1, 1) * 2 * DISTANCE * math.tan(ANGLE),
	})
	rim = make("Highlight", folder, {
		Adornee = disc,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		FillColor = rgb(6, 3, 12),
		FillTransparency = 0,
		OutlineColor = rgb(255, 214, 250),
		OutlineTransparency = 0,
	})
	anchor = make("Part", folder, { Name = "Corona", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = V3(1, 1, 1) })
	local width = 2 * DISTANCE * math.tan(ANGLE) / (RIM * 2)
	corona = make("BillboardGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "Corona",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromScale(width, width),
		ResetOnSpawn = false,
		ClipsDescendants = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	glows = { halo(corona, 1, RIM, 0.55), halo(corona, 0.74, RIM, 0.75), halo(corona, 2.1, RIM, 0.22) }

	-- Streamers of the corona: a few long, many short, none of them even
	local random = Random.new(11)
	for index = 1, 14 do
		local angle = (index + random:NextNumber(-0.4, 0.4)) / 14 * 360
		local long = index % 4 == 0
		local pivot = make("Frame", corona, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Rotation = angle, ZIndex = 2 })
		local ray = make("Frame", pivot, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.5 + RIM * 0.97, 0.5),
			Size = UDim2.fromScale(if long then random:NextNumber(0.17, 0.2) else random:NextNumber(0.06, 0.12), if long then 0.012 else 0.02),
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
		})
		make("UIGradient", ray, { Transparency = NumberSequence.new({ key(0, 0.25), key(0.3, 0.62), key(1, 1) }) })
		table.insert(rays, { Frame = ray, Pivot = pivot, Phase = random:NextNumber() * 6, Angle = angle, Share = if long then 0.5 else 0.34 })
	end

	-- One bead of light where the last of the sun gets past
	spark = halo(corona, 0.16, 0.0001, 0.95)
	spark.Frame.Position = UDim2.fromScale(0.5 + RIM * math.cos(math.rad(-52)), 0.5 + RIM * math.sin(math.rad(-52)))

	-- The moon of this sky passes behind the disc at midnight, if the engine's moon does
	local ok, moon = pcall(function()
		local before = Lighting.ClockTime
		Lighting.ClockTime = 0
		local direction = Lighting:GetMoonDirection()
		Lighting.ClockTime = before
		return direction
	end)
	if ok and moon and moon.Z < -0.5 and moon.Y > 0.28 and moon.Y < 0.56 then
		Eclipse.Direction = moon.Unit
	end
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true

-- Share of the disc that is not covered by anything.
local function visibility(origin: Vector3, size: number): number
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	local right = Eclipse.Direction:Cross(Vector3.yAxis).Unit
	local up = right:Cross(Eclipse.Direction).Unit
	local spread = math.tan(ANGLE * size) * 0.8
	local open = 0
	for _, offset in { Vector3.zero, right, -right, up, -up } do
		local direction = (Eclipse.Direction + offset * spread).Unit
		if not Workspace:Raycast(origin, direction * 1900, params) then
			open += 1
		end
	end
	return open / 5
end

function Eclipse.update(dt: number, moment: any, light: any, region: any)
	local camera = Client.Camera.CFrame
	local hidden = region.Underground == true
	local size = region.Eclipse or 1
	check -= dt
	if check <= 0 then
		check = 0.2
		seen = if hidden then 0 else visibility(camera.Position, size)
	end
	Eclipse.Visible = MathUtil.approach(Eclipse.Visible, seen, 5, dt)
	disc.Transparency = if hidden then 1 else 0
	rim.Enabled = not hidden
	corona.Enabled = not hidden and Eclipse.Visible > 0.02
	if hidden then
		return
	end
	local spot = camera.Position + Eclipse.Direction * DISTANCE
	local width = 2 * DISTANCE * math.tan(ANGLE) * size
	if math.abs(disc.Size.X - width) > 1 then
		local now = MathUtil.approach(disc.Size.X, width, 0.8, dt)
		disc.Size = V3(now, now, now)
		corona.Size = UDim2.fromScale(now / (RIM * 2), now / (RIM * 2))
	end
	disc.CFrame = CFrame.new(spot)
	anchor.CFrame = CFrame.new(spot)
	if not corona.Enabled then
		return
	end

	local clock = os.clock()
	local breath = 0.92 + 0.08 * math.sin(clock * 0.5)
	local night = 1 - moment.Day
	local gold = Eclipse.Dawn
	local color = light.Horizon:Lerp(rgb(255, 226, 255), 0.5):Lerp(rgb(255, 84, 176), moment.Umbra * 0.7):Lerp(rgb(255, 206, 120), gold * 0.75)
	local strength = Eclipse.Visible * breath * (0.72 + night * 0.28 + moment.Umbra * 0.3)
	glows[1].Set(color:Lerp(light.AirColor, 0.35), math.min(strength, 1))
	glows[2].Set(color, math.min(strength, 1))
	glows[3].Set(light.Horizon:Lerp(color, 0.3), math.min(strength, 1))
	spark.Set(rgb(255, 240, 255):Lerp(rgb(255, 228, 170), gold), math.min(strength * (0.85 + 0.15 * math.sin(clock * 1.3)) * (1 + gold), 1))
	for _, ray in rays do
		local wave = 0.7 + 0.3 * math.sin(clock * 0.4 + ray.Phase)
		ray.Frame.BackgroundColor3 = color
		ray.Frame.BackgroundTransparency = 1 - math.min(strength * wave * ray.Share, 1)
		ray.Pivot.Rotation = ray.Angle + math.sin(clock * 0.11 + ray.Phase) * 1.6
	end
	rim.OutlineColor = rgb(255, 224, 252):Lerp(rgb(255, 120, 190), moment.Umbra):Lerp(rgb(255, 214, 138), gold)
end

return Eclipse
