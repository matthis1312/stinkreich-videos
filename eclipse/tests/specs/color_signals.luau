--!nonstrict
--[[ Can the colours that mean something be told from the lights around them, in every
     region? Distances are measured in CIE Lab, where about 2 is the smallest difference
     people see and 20 is another colour at a glance. ]]
local Harness = require("../lib/Harness")

local world = Harness.boot({ Terrain = false })
local Colors = world:config("ColorConfig")

local function lab(color)
	local function linear(v)
		return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	local r, g, b = linear(color.R), linear(color.G), linear(color.B)
	local function curve(t)
		return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116
	end
	local x, y, z = curve((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505), curve(0.2126 * r + 0.7152 * g + 0.0722 * b), curve((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089)
	return { 116 * y - 16, 500 * (x - y), 200 * (y - z) }
end
local function apart(a, b)
	local p, q = lab(a), lab(b)
	return math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2)
end

local service = world.emulator.dm:GetService("CollectionService")
local around = {}
for _, tag in { "GlowSource", "WorldLight" } do
	for _, item in service:GetTagged(tag) do
		local node = item
		while node.Parent and node.Parent.Name ~= "Regions" and node.Parent ~= world.workspace do
			node = node.Parent
		end
		if node.Parent and node.Parent.Name == "Regions" then
			local list = around[node.Name] or {}
			around[node.Name] = list
			local key = item.Color:ToHex()
			list[key] = list[key] or { Color = item.Color, Count = 0 }
			list[key].Count += 1
		end
	end
end

for _, name in { "Danger", "Safe", "Guide" } do
	for region, list in around do
		local least, which = math.huge, ""
		for key, entry in list do
			local distance = apart(Colors[name], entry.Color)
			if entry.Count >= 4 and distance < least then
				least, which = distance, key
			end
		end
		print(string.format("%-7s %-16s %5.1f  nearest #%s", name, region, least, which))
		world:check(`{name} stands out in {region}`, least >= 18, string.format("%.1f from #%s", least, which))
	end
end
world:check("danger and safety differ", apart(Colors.Danger, Colors.Safe) > 80)
world:check("danger and guide differ", apart(Colors.Danger, Colors.Guide) > 60)
world:check("safety and guide differ", apart(Colors.Safe, Colors.Guide) > 40)
world:check("the rim of heavy blows differs from that of others", apart(Colors.Danger, Colors.Hot) > 60)
world:check("danger and safety differ in brightness too, for the colour-blind", math.abs(lab(Colors.Danger)[1] - lab(Colors.Safe)[1]) > 25)
world:check("found things fall back behind things to find", apart(Colors.Known, Colors.Guide) > 60)
world:finish()
