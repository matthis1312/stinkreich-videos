--!nonstrict
--[[
	What lies around the land: the sea, paper mountains, clouds on strings, a sun that is
	still asleep, and the rainbow. Each band of the rainbow belongs to one district; the
	last one to the Great Blot.
]]
local roblox = require("@lune/roblox")
local Folk = require("../kits/Folk")
local Paper = require("../lib/Paper")
local Stage = require("../lib/Stage")

local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, rad, V, A = Color3.fromRGB, math.rad, Vector3.new, CFrame.Angles

return function()
	local stage = Stage.new("World", 97, rgb(255, 255, 255))
	local folder = stage.Land.Folder

	-- Water: too large for one part
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			local part = Paper.rawPart("Part", "Sea", folder, CFrame.new(x * 1000, -2, z * 1000), V(2000, 4, 2000), rgb(86, 178, 224))
			part.CanCollide = false
			part.CanQuery = false
			part.CastShadow = false
		end
	end
	local dice = stage.Dice
	local function water(x, z)
		for _, other in Stage.All do
			if other.Land:height(x, z, 40) or other.Land:height(x + 30, z, 40) or other.Land:height(x - 30, z, 40) or other.Land:height(x, z + 30, 40) or other.Land:height(x, z - 30, 40) then
				return false
			end
		end
		return true
	end
	-- Ripples: small folded strips, lighter than the water
	local ripples = 0
	for _ = 1, 400 do
		local x, z = dice:NextInteger(-560, 560), dice:NextInteger(-620, 640)
		if ripples < 54 and water(x, z) then
			ripples += 1
			local pen = Paper.pen("Ripple", stage:folder("Environment"), CFrame.new(x, 0.02, z) * A(0, rad(dice:NextInteger(-16, 16)), 0), {})
			pen.Shadow = false
			for side = -1, 1, 2 do
				pen:block("Fix", CFrame.new(side * 2.4, 0.06, 0) * A(0, side * 0.3, 0), V(5.2, 0.1, 0.9), rgb(186, 228, 246))
			end
			Stage.plain(pen)
		end
	end

	-- Mountains like the back of a paper theatre: three rows, the last one almost sky
	local ROWS = {
		{ 760, 20, 170, 120, rgb(122, 156, 214), rgb(232, 242, 255) },
		{ 900, 18, 250, 200, rgb(156, 186, 232), rgb(240, 246, 255) },
		{ 1060, 15, 340, 290, rgb(190, 212, 244), rgb(246, 250, 255) },
	}
	for row, data in ROWS do
		local radius, count, width, height, color, snow = table.unpack(data)
		for index = 1, count do
			local angle = (index + row * 0.37) / count * math.pi * 2
			local wide = width * dice:NextNumber(0.8, 1.35)
			local tall = height * dice:NextNumber(0.55, 1.15)
			-- Low in the north, where the isles and the rainbow are
			if math.cos(angle) > 0.72 then
				tall *= 0.5
			end
			local at = V(math.sin(angle) * radius, -6, -math.cos(angle) * radius)
			local pen = Paper.pen("Mountain", stage:folder("Environment"), CFrame.lookAt(at, V(0, -6, 0)), {})
			pen.Shadow = false
			pen:triangle("Fix", V(0, 0, 0), wide, tall, 5, color)
			pen:triangle("Fix", V(0, tall * 0.7, -1.4), wide * 0.3, tall * 0.3, 5, snow)
			if row < 3 then
				pen:triangle("Fix", V(wide * 0.3, 0, -4), wide * 0.62, tall * 0.55, 4, color:Lerp(snow, 0.25))
			end
			Stage.plain(pen)
		end
	end

	-- Clouds hang on threads
	for index = 1, 16 do
		local angle = index * 2.399
		local reach = 190 + (index % 5) * 74
		local size = dice:NextNumber(0.8, 1.5)
		local at = V(math.cos(angle) * reach, 150 + (index * 37) % 90, math.sin(angle) * reach)
		local pen = Paper.pen("SkyCloud", stage:folder("Environment"), CFrame.new(at) * A(0, rad(dice:NextInteger(-30, 30)), 0), { Scale = size })
		pen.Model:AddTag("SkyCloud")
		pen.Shadow = false
		local WHITE, SHADE = rgb(255, 255, 255), rgb(222, 234, 250)
		pen:wheel("Fix", V(0, 2, 0), 11, 3, WHITE)
		pen:wheel("Fix", V(-12, -1, 1), 8, 3, WHITE)
		pen:wheel("Fix", V(12, -2, -1), 7, 3, WHITE)
		pen:wheel("Fix", V(4, -3, 2.4), 8, 2.4, SHADE)
		pen:block("Fix", V(0, -7, 0.6), V(32, 4.4, 3.4), SHADE)
		pen:rod("Ink", V(0, 12, 0), V(0, 150, 0), 0.1)
	end

	-- The sun sleeps until the land has its colours back
	do
		local at = V(-880, 430, 250)
		local pen = Paper.pen("Sun", stage:folder("Environment"), CFrame.lookAt(at, V(0, 40, 0)), { Scale = 7 })
		pen.Model:AddTag("Sun")
		pen.Shadow = false
		local GOLD, LIGHT, DEEP = rgb(255, 206, 70), rgb(255, 232, 140), rgb(255, 168, 52)
		local rays = pen:group("Spin", V(0, 0, 0.5), { Speed = 0.05, Axis = "Z" })
		rays.Shadow = false
		for index = 0, 11 do
			rays:triangle("Fix", A(0, 0, index * math.pi / 6) * CFrame.new(0, 9.4, 0), 3.4, if index % 2 == 0 then 6 else 4, 0.5, if index % 2 == 0 then GOLD else DEEP)
		end
		pen:wheel("Fix", V(0, 0, 0), 10, 1, GOLD)
		pen:wheel("Fix", V(0, 0, -0.2), 8.8, 1, LIGHT)
		for side = -1, 1, 2 do
			pen:wheel("Fix", V(side * 5.2, -1.8, -0.4), 1.4, 1, rgb(255, 176, 120))
			local open = pen:group("Open", V(side * 2.9, 1, -0.8), {})
			open:egg("Ink_Bloom", V(0, 0, 0), V(1.9, 2.8, 0.5))
			open:egg("Always_Bloom", V(-0.3, 0.6, -0.2), V(0.6, 0.8, 0.5), rgb(255, 255, 255))
			for step = -1, 1 do
				pen:block("Ink_Sketch", CFrame.new(side * 2.9 + step * 0.9, 0.9 + math.abs(step) * 0.34, -0.8) * A(0, 0, step * 0.5), V(1.1, 0.34, 0.3))
			end
		end
		for step = -2, 2 do
			pen:block("Ink", CFrame.new(step * 0.9, -3.4 + step * step * 0.26, -0.8) * A(0, 0, step * 0.34), V(1.1, 0.4, 0.3))
		end
	end

	-- The rainbow
	local bands = { { "Village", "Red" }, { "Hills", "Orange" }, { "Great", "Yellow" }, { "Meadow", "Green" }, { "Bay", "Blue" }, { "Isles", "Violet" } }
	for index, band in bands do
		local pen = Paper.pen("Rainbow_" .. band[1], stage:folder("Environment"), CFrame.new(0, -50, -860) * A(0, math.pi, 0), { Attributes = { Band = band[1], Hue = band[2] } })
		pen.Hue = band[2]
		pen.Model:AddTag("RainbowBand")
		pen.Shadow = false
		pen:arc("Main", CFrame.new(0, 0, index * 0.6), 520 - index * 21, 21.4, 5, 30, nil, 0, math.pi)
	end
	-- The horizon is there from the first moment and never leaves
	for _, model in stage:folder("Environment"):GetChildren() do
		if model.Name ~= "Ripple" and model:IsA("Model") then
			model.ModelStreamingMode = roblox.Enum.ModelStreamingMode.Persistent
		end
	end
	return stage
end
