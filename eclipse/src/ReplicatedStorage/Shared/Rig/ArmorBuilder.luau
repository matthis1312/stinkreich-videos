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
	function B.sides(callback: () -> ())
		mirror = 1
		callback()
		mirror = -1
		callback()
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
	function B.spike(p, radius, height, style, angles)
		local width = (host :: BasePart).Size.X
		local base = frame(p, angles)
		local size = V3(radius * width, height * width, radius * width)
		attach(PartKit.wedge(model, base * CFrame.new(0, size.Y / 2, size.Z / 2) * CFrame.Angles(0, math.pi, 0), size, style))
		attach(PartKit.wedge(model, base * CFrame.new(0, size.Y / 2, -size.Z / 2), size, style))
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

local styles = {}

local function belt(B, color, buckle)
	if B.on("LowerTorso") then
		B.block({ 0, 0.3, 0 }, { 1.06, 0.62, 1.1 }, color)
		if buckle then
			B.block({ 0, 0.3, -0.56 }, { 0.24, 0.8, 0.12 }, buckle, { 0, 0, 45 })
		end
	end
end

styles.Wraps = function(B, main, trim)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.04, 0.9, 1.06 }, main)
		B.block({ 0.02, 0.05, 0 }, { 0.24, 1.12, 1.12 }, trim, { 0, 0, 34 })
		B.egg({ 0, 0.48, 0 }, { 0.86, 0.34, 1.12 }, main)
	end
	belt(B, trim)
	B.pair("LowerArm", function()
		for index = -1, 1 do
			B.block({ 0, index * 0.27, 0 }, { 1.08, 0.2, 1.08 }, trim, { 0, 0, 9 })
		end
	end)
	B.pair("LowerLeg", function()
		for index = -1, 1 do
			B.block({ 0, index * 0.27, 0 }, { 1.07, 0.2, 1.07 }, trim, { 0, 0, -8 })
		end
	end)
	return true
end

styles.Mail = function(B, main, trim, accent)
	if B.on("UpperTorso") then
		B.block({ 0, -0.02, 0 }, { 1.07, 1.02, 1.12 }, main)
		B.block({ 0, 0, -0.58 }, { 0.42, 1.04, 0.08 }, accent)
		B.egg({ 0, 0.46, 0 }, { 0.96, 0.4, 1.2 }, trim)
	end
	belt(B, trim, accent)
	if B.on("LowerTorso") then
		B.block({ 0, -1.4, -0.54 }, { 0.4, 2.8, 0.09 }, accent, { 3, 0, 0 })
		B.block({ 0, -1.4, 0.54 }, { 0.6, 2.6, 0.09 }, accent, { -3, 0, 0 })
	end
	B.pair("UpperArm", function()
		B.egg({ 0.1, 0.36, 0 }, { 1.28, 0.62, 1.32 }, trim, { 0, 0, -14 })
	end)
	B.pair("LowerArm", function()
		B.block({ 0, 0, 0 }, { 1.12, 0.72, 1.12 }, trim)
	end)
	B.pair("LowerLeg", function()
		B.block({ 0, -0.02, -0.06 }, { 1.1, 0.86, 1.12 }, trim)
	end)
	return true
end

local function plate(B, main, trim, glow, bulk)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.06, 1, 1.08 }, main)
		B.wedge({ 0, 0.12, -0.62 }, { 0.96, 0.72, 0.26 }, main, { 4, 180, 0 })
		B.block({ 0, 0.42, 0.02 }, { 0.98, 0.2, 1.2 }, trim)
		B.sides(function()
			B.block({ 0.2, -0.28, -0.56 }, { 0.36, 0.14, 0.1 }, trim, { 0, 0, 18 })
		end)
		if glow then
			B.block({ 0, 0.12, -0.76 }, { 0.09, 0.44, 0.06 }, glow)
		end
	end
	belt(B, trim, glow or main)
	if B.on("LowerTorso") then
		B.sides(function()
			B.block({ 0.34, -1.1, -0.5 }, { 0.38, 2, 0.14 }, main, { 10, 0, 8 })
			B.block({ 0.56, -1, 0 }, { 0.1, 1.9, 0.8 }, main, { 0, 0, 12 })
		end)
	end
	B.pair("UpperArm", function()
		B.egg({ 0.14, 0.38, 0 }, { 1.36 * bulk, 0.68 * bulk, 1.42 * bulk }, main, { 0, 0, -16 })
		B.egg({ 0.24, 0.12, 0 }, { 1.14 * bulk, 0.52 * bulk, 1.24 * bulk }, trim, { 0, 0, -22 })
		if bulk > 1.1 then
			B.spike({ 0.42, 0.62, 0 }, 0.26, 0.8, main, { 0, 0, -36 })
		end
	end)
	B.pair("LowerArm", function()
		B.block({ 0, 0.02, 0 }, { 1.16, 0.84, 1.16 }, main)
		B.block({ 0, 0.4, 0 }, { 1.24, 0.12, 1.24 }, trim)
	end)
	B.pair("Hand", function()
		B.block({ 0, 0, 0 }, { 1.1, 1.05, 1.1 }, trim)
	end)
	B.pair("LowerLeg", function()
		B.block({ 0, 0, -0.04 }, { 1.12, 0.94, 1.14 }, main)
		B.wedge({ 0, 0.44, -0.6 }, { 0.7, 0.3, 0.3 }, trim, { 0, 180, 0 })
	end)
	B.pair("Foot", function()
		B.block({ 0, 0, -0.04 }, { 1.08, 1.1, 1.12 }, trim)
	end)
end
styles.Plate = function(B, main, trim, accent, glow)
	plate(B, main, trim, glow, 1)
	return true
end
styles.Heavy = function(B, main, trim, accent, glow)
	plate(B, main, trim, glow, 1.26)
	if B.on("UpperTorso") and glow then
		B.ball({ 0, 0.1, -0.7 }, 0.15, glow)
	end
	return true
end

styles.Robe = function(B, main, trim, accent, glow)
	if B.on("UpperTorso") then
		B.block({ 0, 0, 0 }, { 1.06, 1.02, 1.1 }, main)
		B.sides(function()
			B.block({ 0.17, 0.08, -0.57 }, { 0.13, 0.98, 0.08 }, trim, { 0, 0, 20 })
			B.wedge({ 0.36, 0.62, 0.1 }, { 0.34, 0.4, 0.9 }, main, { 0, 180, -10 })
		end)
		if glow then
			B.ball({ 0, 0.05, -0.6 }, 0.07, glow)
		end
	end
	belt(B, trim, glow)
	B.pair("LowerArm", function()
		B.block({ 0, -0.12, 0.08 }, { 1.24, 0.9, 1.5 }, main)
		B.block({ 0, -0.54, 0.08 }, { 1.3, 0.1, 1.56 }, trim)
	end)
	return true
end
styles.Regalia = function(B, main, trim, accent, glow)
	styles.Robe(B, main, trim, accent, glow)
	B.pair("UpperArm", function()
		B.egg({ 0.14, 0.4, 0 }, { 1.4, 0.6, 1.44 }, trim, { 0, 0, -16 })
		B.spike({ 0.4, 0.5, 0.1 }, 0.2, 1.1, trim, { 14, 0, -30 })
		B.spike({ 0.2, 0.56, 0.2 }, 0.16, 0.8, if glow then glow else trim, { 18, 0, -14 })
	end)
	if B.on("UpperTorso") then
		B.wedge({ 0, 0.14, -0.62 }, { 0.6, 0.6, 0.2 }, trim, { 4, 180, 0 })
	end
	B.pair("LowerLeg", function()
		B.block({ 0, 0, -0.04 }, { 1.1, 0.9, 1.12 }, main)
		B.block({ 0, 0.42, -0.04 }, { 1.18, 0.12, 1.2 }, trim)
	end)
	return true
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
	local main = surface(visual.Main, if hard then M.Metal else M.Fabric)
	local trim = surface(visual.Trim, if visual.Style == "Wraps" then M.Fabric else M.Metal)
	local accent = surface(visual.Cape or shade(visual.Main, -0.35), M.Fabric)
	local glow = if visual.Glow then surface(visual.Glow, M.Neon) else nil
	local B = context(character, model)
	local build = styles[visual.Style] or styles.Wraps
	build(B, main, trim, accent, glow)
	local capes = {}
	if visual.Cape and B.on("UpperTorso") then
		table.insert(capes, B.cape({ 0, 0.42, 0.6 }, 0.86, 2.3, accent, 5))
	end
	if (visual.Style == "Robe" or visual.Style == "Regalia") and B.on("LowerTorso") then
		-- Split skirt: front and back fall separately so legs never cut through
		table.insert(capes, B.cape({ 0, 0, 0.5 }, 0.92, 6.4, main, 6))
		table.insert(capes, B.cape({ 0, 0, -0.52 }, 0.5, 5.6, main, -4))
	end
	model.Parent = character
	return { Model = model, Capes = capes }
end

return ArmorBuilder
