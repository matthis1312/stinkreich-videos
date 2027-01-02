--!nonstrict
--[[
	ArmorBuilder
	Dresses a player's own avatar. Plates are measured against the size of each body part,
	so they fit any proportions, and are welded without mass.

	The returned table lists cape joints; CharacterAnimator swings them.
	Custom armour: a Model named after the item id in ReplicatedStorage/Assets/Armor whose
	children are named after the body part they attach to.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PartKit = require(ReplicatedStorage.Modules.PartKit)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)

local ArmorBuilder = {}

local V3 = Vector3.new
local rad = math.rad
local M = Enum.Material

local function surface(color: Color3, material: Enum.Material, transparency: number?): any
	return { Color = color, Material = material, Transparency = transparency, Collide = false, Query = false, Shadow = false }
end

local function shade(color: Color3, amount: number): Color3
	return if amount < 0 then color:Lerp(Color3.new(), -amount) else color:Lerp(Color3.new(1, 1, 1), amount)
end

-- Drawing context: positions and sizes are fractions of the current body part.
local function context(character: Model, model: Model)
	local B = { Model = model }
	local host: BasePart? = nil
	local mirror = 1
	local function attach(part: BasePart)
		local body = host :: BasePart
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		local weld = Instance.new("Weld")
		weld.Part0 = body
		weld.Part1 = part
		weld.C0 = part.CFrame
		weld.Parent = part
		part.CFrame = body.CFrame * weld.C0
	end
	local function frame(p, angles)
		local size = (host :: BasePart).Size
		local result = CFrame.new(p[1] * mirror * size.X, p[2] * size.Y, p[3] * size.Z)
		if angles then
			result *= CFrame.Angles(rad(angles[1] or 0), rad((angles[2] or 0) * mirror), rad((angles[3] or 0) * mirror))
		end
		return result
	end
	local function measure(s)
		local size = (host :: BasePart).Size
		return V3(s[1] * size.X, s[2] * size.Y, s[3] * size.Z)
	end
	function B.on(name: string): boolean
		local found = character:FindFirstChild(name)
		host = if found and found:IsA("BasePart") then found else nil
		return host ~= nil
	end
	function B.pair(name: string, callback: () -> ())
		for _, side in { "Right", "Left" } do
			mirror = if side == "Right" then 1 else -1
			if B.on(side .. name) then
				callback()
			end
		end
		mirror = 1
	end
	function B.sides(callback: (number) -> ())
		for _, side in { 1, -1 } do
			mirror = side
			callback(side)
		end
		mirror = 1
	end
	function B.block(p, s, style, angles)
		attach(PartKit.block(model, frame(p, angles), measure(s), style))
	end
	function B.wedge(p, s, style, angles)
		attach(PartKit.wedge(model, frame(p, angles), measure(s), style))
	end
	function B.egg(p, s, style, angles)
		attach(PartKit.ellipsoid(model, frame(p, angles), measure(s), style))
	end
	function B.ball(p, radius, style)
		attach(PartKit.ball(model, frame(p).Position, radius * (host :: BasePart).Size.X, style))
	end
	-- A round plate lying front to back
	function B.drum(p, radius, depth, style)
		local size = (host :: BasePart).Size
		attach(PartKit.cylinder(model, frame(p, { 90, 0, 0 }), radius * size.X, depth * size.Z, style))
	end
	function B.spike(p, radius, height, style, angles)
		local width = (host :: BasePart).Size.X
		local base = frame(p, angles)
		local size = V3(radius * width, height * width, radius * width)
		attach(PartKit.wedge(model, base * CFrame.new(0, size.Y / 2, size.Z / 2) * CFrame.Angles(0, math.pi, 0), size, style))
		attach(PartKit.wedge(model, base * CFrame.new(0, size.Y / 2, -size.Z / 2), size, style))
	end
	-- The black sun in its ring, on the front of the current part
	function B.eclipse(p, radius, ring, disc, rays)
		local base, width = frame(p), (host :: BasePart).Size.X * radius
		local flat = CFrame.Angles(rad(90), 0, 0)
		attach(PartKit.cylinder(model, base * flat, width, 0.1, ring))
		attach(PartKit.cylinder(model, base * CFrame.new(0, 0, -0.04) * flat, width * 0.74, 0.1, disc))
		for index = 1, rays or 0 do
			local long = width * (if index % 2 == 0 then 0.62 else 0.36)
			local turn = CFrame.Angles(0, 0, index / (rays or 1) * math.pi * 2)
			attach(PartKit.block(model, base * turn * CFrame.new(0, width * 1.14 + long / 2, 0), V3(width * 0.15, long, 0.07), ring))
		end
	end
	-- A strip of cloth hanging from the current part in three jointed segments
	function B.cape(p, width, length, style, lean)
		local body = host :: BasePart
		local joints = {}
		local previous: BasePart = body
		local segment = length * body.Size.Y / 3
		for index = 1, 3 do
			local w = width * body.Size.X * (1 + 0.08 * index)
			local part = PartKit.block(model, body.CFrame, V3(w, segment * 1.08, 0.09), style)
			part.Anchored = false
			part.Massless = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			local joint = Instance.new("Motor6D")
			joint.Name = "Cape" .. index
			joint.Part0 = previous
			joint.Part1 = part
			joint.C0 = if index == 1 then frame(p) * CFrame.Angles(rad(lean or 4), 0, 0) else CFrame.new(0, -segment / 2, 0)
			joint.C1 = CFrame.new(0, segment / 2, 0)
			joint.Parent = part
			if index == 3 then
				-- Cut the hem into points
				host = part
				for corner = -1, 1 do
					B.wedge({ corner * 0.33, -0.62, 0 }, { 0.32, 0.34 + 0.12 * (corner % 2), 1 }, style, { 180, 0, 0 })
				end
				host = body
			end
			previous = part
			table.insert(joints, joint)
		end
		return joints
	end
	return B
end

--------------------------------------------------------------------------------
-- CUTS
-- Every set covers the whole figure: sleeves and trousers first, then what is worn on top.
--------------------------------------------------------------------------------
type Look = { Main: any, Trim: any, Cloth: any, Under: any, Dark: any, Glow: any }

local styles: { [string]: (any, Look) -> () } = {}

local function clothes(B, sleeve, trousers)
	if B.on("LowerTorso") then
		B.block({ 0, -0.04, 0 }, { 1.04, 1.06, 1.06 }, trousers)
	end
	B.pair("UpperArm", function()
		B.block({ 0, 0, 0 }, { 1.05, 1.02, 1.05 }, sleeve)
	end)
	B.pair("UpperLeg", function()
		B.block({ 0, 0, 0 }, { 1.03, 1.03, 1.04 }, trousers)
	end)
end

local function belt(B, color, buckle)
	if B.on("LowerTorso") then
		B.block({ 0, 0.34, 0 }, { 1.1, 0.56, 1.16 }, color)
		if buckle then
			B.block({ 0, 0.34, -0.6 }, { 0.17, 0.84, 0.12 }, buckle, { 0, 0, 45 })
		end
	end
end

-- Two bands that cross below the neck, the right one on top
local function collar(B, band, tilt)
	B.sides(function(side)
		B.block({ 0.13 - side * 0.01, 0.1, -0.55 - 0.02 * side }, { 0.13, 0.94, 0.08 }, band, { 0, 0, -(tilt or 20) })
	end)
end

local function boots(B, leather, cuff)
	B.pair("Foot", function()
		B.block({ 0, 0.02, -0.03 }, { 1.1, 1.14, 1.12 }, leather)
	end)
	B.pair("LowerLeg", function()
		B.block({ 0, -0.16, 0 }, { 1.09, 0.72, 1.1 }, leather)
		B.block({ 0, 0.22, 0 }, { 1.17, 0.14, 1.18 }, cuff)
	end)
end

-- A domed shoulder cap with raised rims, and two plates that slide under it
local function pauldron(B, main, trim, bulk)
	B.pair("UpperArm", function()
		B.drum({ 0.05, 0.26, 0 }, 0.64 * bulk, 1.3 * bulk, main)
		for index = -1, 1, 2 do
			B.drum({ 0.05, 0.26, index * 0.52 * bulk }, 0.7 * bulk, 0.1, trim)
		end
		B.block({ 0.08, 0.14, 0 }, { 1.38 * bulk, 0.3, 1.42 * bulk }, main, { 0, 0, 5 })
		B.block({ 0.085, 0.01, 0 }, { 1.43 * bulk, 0.07, 1.46 * bulk }, trim, { 0, 0, 5 })
		local low = 0.36 + (bulk - 1) * 0.65
		B.block({ 0.07, -low / 2, 0 }, { 1.28 * bulk, low, 1.34 * bulk }, main, { 0, 0, 3 })
	end)
end

-- The pilgrim: linen, a leather strap and the scarf everybody will know them by
styles.Wraps = function(B, look)
	clothes(B, look.Main, look.Dark)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.05, 1.01, 1.08 }, look.Main)
		collar(B, look.Trim)
		B.block({ 0, -0.03, 0 }, { 0.11, 1.14, 1.12 }, look.Under, { 0, 0, 38 })
		-- Scarf: two turns around the neck, one end over the chest
		B.block({ 0, 0.5, 0 }, { 0.72, 0.2, 1.24 }, look.Cloth, { 3, 0, 3 })
		B.egg({ 0, 0.5, -0.1 }, { 0.84, 0.28, 1.4 }, look.Cloth, { 6, 0, -4 })
		B.egg({ 0, 0.58, 0.06 }, { 0.72, 0.24, 1.3 }, look.Cloth, { -4, 0, 4 })
		B.block({ 0.17, 0.2, -0.66 }, { 0.15, 0.56, 0.08 }, look.Cloth, { -4, 0, 9 })
		B.block({ 0.21, -0.08, -0.65 }, { 0.16, 0.07, 0.1 }, look.Trim, { -4, 0, 9 })
	end
	belt(B, look.Under)
	if B.on("LowerTorso") then
		B.block({ 0.14, 0.36, -0.6 }, { 0.15, 0.7, 0.12 }, look.Trim, { 0, 0, 8 })
		B.block({ -0.38, -0.5, -0.58 }, { 0.24, 1.2, 0.3 }, look.Under, { 0, 0, -4 })
		B.block({ -0.38, -0.2, -0.62 }, { 0.27, 0.5, 0.3 }, look.Dark, { 0, 0, -4 })
		B.sides(function()
			B.block({ 0.27, -1.15, -0.53 }, { 0.46, 2, 0.1 }, look.Main, { 7, 0, 4 })
			B.block({ 0.28, -2.06, -0.63 }, { 0.47, 0.2, 0.12 }, look.Trim, { 7, 0, 4 })
			B.block({ 0.27, -1.1, 0.53 }, { 0.46, 2, 0.1 }, look.Main, { -7, 0, 4 })
		end)
	end
	B.pair("UpperArm", function()
		B.block({ 0.02, 0.24, 0 }, { 1.16, 0.56, 1.16 }, look.Main, { 0, 0, 4 })
		B.block({ 0.02, -0.06, 0 }, { 1.19, 0.08, 1.19 }, look.Trim, { 0, 0, 4 })
	end)
	B.pair("LowerArm", function()
		B.block({ 0, 0, 0 }, { 1.03, 1.02, 1.03 }, look.Dark)
		for index = -1, 1 do
			B.block({ 0, index * 0.27, 0 }, { 1.1, 0.19, 1.1 }, look.Trim, { 0, 0, 8 * (if index == 0 then -1 else 1) })
		end
	end)
	B.pair("LowerLeg", function()
		B.block({ 0, 0, 0 }, { 1.03, 1.02, 1.04 }, look.Dark)
		for index = -1, 1 do
			B.block({ 0, index * 0.25 - 0.04, 0 }, { 1.1, 0.17, 1.11 }, look.Trim, { 0, 0, -8 * (if index == 0 then -1 else 1) })
		end
	end)
	B.pair("Foot", function()
		B.block({ 0, 0.02, -0.03 }, { 1.1, 1.14, 1.12 }, look.Under)
	end)
end

styles.Mail = function(B, look)
	clothes(B, look.Main, look.Dark)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.06, 1.02, 1.1 }, look.Main)
		-- Tabard with a border, and the sign of the watch
		B.block({ 0, 0, -0.57 }, { 0.56, 1.02, 0.08 }, look.Cloth)
		B.block({ 0, 0, 0.57 }, { 0.56, 1.02, 0.08 }, look.Cloth)
		B.sides(function()
			B.block({ 0.3, 0, -0.58 }, { 0.05, 1.03, 0.1 }, look.Trim)
		end)
		B.eclipse({ 0, 0.1, -0.61 }, 0.13, look.Trim, look.Dark, 6)
		B.egg({ 0, 0.48, 0 }, { 0.94, 0.3, 1.22 }, look.Main)
	end
	belt(B, look.Under, look.Trim)
	if B.on("LowerTorso") then
		B.block({ 0, -1.5, -0.56 }, { 0.5, 2.9, 0.1 }, look.Cloth, { 4, 0, 0 })
		B.block({ 0, -2.86, -0.66 }, { 0.52, 0.22, 0.12 }, look.Trim, { 4, 0, 0 })
		B.block({ 0, -1.4, 0.56 }, { 0.6, 2.7, 0.1 }, look.Cloth, { -4, 0, 0 })
		B.sides(function()
			B.block({ 0.52, -0.9, 0 }, { 0.12, 1.7, 1.02 }, look.Main, { 0, 0, 9 })
		end)
	end
	pauldron(B, look.Main, look.Trim, 0.94)
	B.pair("LowerArm", function()
		B.block({ 0, 0, 0 }, { 1.1, 0.94, 1.1 }, look.Under)
		B.block({ 0, 0.3, 0 }, { 1.17, 0.1, 1.17 }, look.Trim)
	end)
	boots(B, look.Under, look.Trim)
	B.pair("LowerLeg", function()
		B.block({ 0, 0.06, -0.52 }, { 0.66, 0.84, 0.18 }, look.Main)
	end)
end

local function plate(B, look, bulk)
	local main, trim = look.Main, look.Trim
	clothes(B, look.Under, look.Under)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.05, 1.01, 1.06 }, main)
		-- Breastplate with a keel down the middle, closed by three narrow plates
		B.sides(function()
			B.block({ 0.24, 0.16, -0.54 }, { 0.5, 0.62, 0.24 }, main, { -5, -13, 0 })
			B.block({ 0.25, -0.17, -0.57 }, { 0.5, 0.07, 0.24 }, trim, { 0, -13, 12 })
			B.block({ 0.27, 0.46, -0.5 }, { 0.42, 0.08, 0.28 }, trim, { 0, -10, -12 })
		end)
		for index = 0, 1 do
			B.block({ 0, -0.3 - index * 0.15, -0.5 }, { 0.84 - index * 0.06, 0.13, 0.2 }, main, { 7, 0, 0 })
		end
		B.egg({ 0, 0.5, 0.02 }, { 0.78, 0.26, 1.16 }, look.Dark)
	end
	belt(B, trim, look.Glow or main)
	if B.on("LowerTorso") then
		B.block({ 0, -1.3, -0.52 }, { 0.26, 2.5, 0.08 }, look.Cloth, { 4, 0, 0 })
		B.sides(function()
			B.block({ 0.33, -0.86, -0.56 }, { 0.38, 1.7, 0.14 }, main, { 10, 0, 7 })
			B.block({ 0.35, -1.72, -0.64 }, { 0.38, 0.16, 0.16 }, trim, { 10, 0, 7 })
			B.block({ 0.56, -0.8, 0 }, { 0.12, 1.6, 0.9 }, main, { 0, 0, 12 })
		end)
		B.block({ 0, -0.9, 0.56 }, { 0.8, 1.7, 0.12 }, main, { -9, 0, 0 })
	end
	pauldron(B, main, trim, bulk)
	B.pair("LowerArm", function()
		B.block({ 0, 0, 0 }, { 1.12, 0.96, 1.12 }, main)
		B.block({ 0, 0.42, 0 }, { 1.22, 0.13, 1.22 }, trim)
		B.block({ 0.57, 0.1, 0 }, { 0.12, 0.3, 0.34 }, trim, { 45, 0, 0 })
	end)
	B.pair("Hand", function()
		B.block({ 0, 0.02, 0 }, { 1.1, 1.06, 1.1 }, look.Under)
	end)
	B.pair("UpperLeg", function()
		B.block({ 0, 0.02, -0.06 }, { 1.06, 0.8, 1.04 }, main)
	end)
	B.pair("LowerLeg", function()
		B.block({ 0, -0.06, 0 }, { 1.1, 0.92, 1.1 }, main)
		B.block({ 0, 0.42, -0.5 }, { 0.44, 0.37, 0.28 }, trim, { 0, 0, 45 })
		B.block({ 0, -0.16, -0.56 }, { 0.12, 0.66, 0.1 }, trim)
	end)
	B.pair("Foot", function()
		B.block({ 0, 0.02, -0.03 }, { 1.12, 1.14, 1.14 }, trim)
	end)
end
styles.Plate = function(B, look)
	plate(B, look, 1)
end
styles.Heavy = function(B, look)
	plate(B, look, 1.2)
	if B.on("UpperTorso") then
		B.eclipse({ 0, 0.17, -0.72 }, 0.17, look.Glow or look.Trim, look.Dark, 8)
	end
	B.pair("UpperArm", function()
		B.spike({ 0.34, 0.62, 0.1 }, 0.24, 0.8, look.Main, { 8, 0, -32 })
	end)
end

local function robe(B, look, grand)
	clothes(B, look.Main, look.Dark)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.05, 1.02, 1.09 }, look.Main)
		collar(B, look.Trim)
		-- Standing collar behind the neck
		B.block({ 0, 0.56, 0.48 }, { 0.62, 0.3, 0.12 }, look.Cloth, { 12, 0, 0 })
		B.sides(function()
			B.block({ 0.32, 0.55, 0.24 }, { 0.07, 0.28, 0.6 }, look.Cloth, { 0, 8, -14 })
			B.block({ 0.3, 0.5, 0 }, { 0.44, 0.1, 1.2 }, look.Trim, { 0, 0, -6 })
		end)
		if look.Glow and not grand then
			B.eclipse({ 0, -0.12, -0.63 }, 0.085, look.Glow, look.Dark)
		end
	end
	belt(B, look.Trim, look.Glow)
	B.pair("UpperArm", function()
		if grand then
			return
		end
		-- Short mantle that falls over the shoulders
		B.drum({ 0.02, 0.28, 0 }, 0.6, 1.2, look.Cloth)
		B.block({ 0.04, 0.2, 0 }, { 1.2, 0.34, 1.2 }, look.Cloth, { 0, 0, 5 })
		B.block({ 0.045, 0.02, 0 }, { 1.24, 0.09, 1.25 }, look.Trim, { 0, 0, 5 })
	end)
	B.pair("LowerArm", function()
		-- Wide sleeve, dark inside
		B.block({ 0, -0.02, 0.05 }, { 1.2, 0.98, 1.34 }, look.Main)
		B.block({ 0, -0.48, 0.05 }, { 1.27, 0.13, 1.42 }, look.Trim)
		B.block({ 0, -0.52, 0.05 }, { 1.06, 0.1, 1.2 }, look.Dark)
	end)
	boots(B, look.Under, look.Trim)
end
styles.Robe = function(B, look)
	robe(B, look, false)
end
styles.Regalia = function(B, look)
	robe(B, look, true)
	pauldron(B, look.Main, look.Trim, 1.02)
	B.pair("UpperArm", function()
		B.spike({ 0.34, 0.6, 0.16 }, 0.2, 1, look.Trim, { 14, 0, -28 })
		B.spike({ 0.06, 0.62, 0.3 }, 0.15, 0.66, look.Glow or look.Trim, { 20, 0, -12 })
	end)
	if B.on("UpperTorso") then
		B.eclipse({ 0, 0.1, -0.64 }, 0.16, look.Glow or look.Trim, look.Dark, 8)
	end
end

export type Outfit = { Model: Model, Capes: { { Motor6D } } }

function ArmorBuilder.build(character: Model, id: string): Outfit?
	local item = ItemConfig.get(id)
	if not item or item.Kind ~= "Armor" then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Outfit"
	model:SetAttribute("Item", id)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Armor")
	local custom = folder and folder:FindFirstChild(id)
	if custom then
		for _, piece in custom:GetChildren() do
			local body = character:FindFirstChild(piece.Name)
			if piece:IsA("BasePart") and body and body:IsA("BasePart") then
				local clone = piece:Clone()
				clone.Anchored = false
				clone.Massless = true
				clone.CanCollide = false
				clone.CFrame = body.CFrame
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = body, clone
				weld.Parent = clone
				clone.Parent = model
			end
		end
		model.Parent = character
		return { Model = model, Capes = {} }
	end

	local visual = item.Visual
	local hard = visual.Style == "Mail" or visual.Style == "Plate" or visual.Style == "Heavy"
	local cloth = visual.Cape or shade(visual.Main, -0.35)
	local look: Look = {
		Main = surface(visual.Main, if hard then M.Metal else M.Fabric),
		Trim = surface(visual.Trim, if visual.Style == "Wraps" then M.Fabric else M.Metal),
		Cloth = surface(cloth, M.Fabric),
		Under = surface(if visual.Style == "Wraps" then shade(visual.Trim, -0.62) else shade(cloth, -0.42), M.Leather),
		Dark = surface(shade(visual.Main, -0.62), M.Fabric),
		Glow = if visual.Glow then surface(visual.Glow, M.Neon) else nil,
	}
	local B = context(character, model)
	local cut = styles[visual.Style] or styles.Wraps
	cut(B, look)
	local capes = {}
	if visual.Cape and B.on("UpperTorso") then
		table.insert(capes, B.cape({ 0, 0.42, 0.62 }, 0.86, 2.3, look.Cloth, 5))
	end
	if (visual.Style == "Robe" or visual.Style == "Regalia") and B.on("LowerTorso") then
		-- Split skirt: front and back fall separately so legs never cut through
		table.insert(capes, B.cape({ 0, 0, 0.56 }, 0.98, 6.4, look.Main, 6))
		table.insert(capes, B.cape({ 0, 0, -0.58 }, 0.56, 5.6, look.Main, -4))
	end
	model.Parent = character
	return { Model = model, Capes = capes }
end

return ArmorBuilder
