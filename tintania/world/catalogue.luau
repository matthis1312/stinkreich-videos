--!nonstrict
--[[
	Draws single models on a sheet, before and after they are painted.
	lune run world/catalogue.luau <out.json> <name,name|all>
]]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Dice = require("./lib/Dice")
local Export = require("./lib/Export")
local Paper = require("./lib/Paper")
local Catalogue = require("./kits/Index")

local out, wanted = process.args[1], process.args[2] or "all"
local only = {}
for name in string.gmatch(wanted, "[^,]+") do
	only[name] = true
end
local cells = {}
for _, entry in Catalogue do
	if wanted ~= "all" and not only[entry.Name] and not only[entry.Group] then
		continue
	end
	local folder = Paper.folder("Show")
	local pen = Paper.pen(entry.Name, folder, roblox.CFrame.new(), entry.Options)
	entry.Draw(pen, Dice.new(entry.Seed or 7))
	local lo, hi = roblox.Vector3.one * 1e6, roblox.Vector3.one * -1e6
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 0.98 and not string.find(part.Name, "Patch") then
			local c, s = part.CFrame, part.Size / 2
			local x = math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z
			local y = math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z
			local z = math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z
			local half = roblox.Vector3.new(x, y, z)
			lo, hi = lo:Min(c.Position - half), hi:Max(c.Position + half)
		end
	end
	for _, state in { "sketch", "painted" } do
		if state == "sketch" and not entry.Options.Hue then
			continue
		end
		table.insert(cells, {
			name = entry.Name .. (if state == "sketch" then " (before)" else ""),
			box = { { lo.X, lo.Y, lo.Z }, { hi.X, hi.Y, hi.Z } },
			parts = Export.parts({ folder }, state),
			yaw = entry.Yaw,
			pitch = entry.Pitch,
			figure = entry.Figure,
			floor = entry.Floor,
		})
	end
end
Export.write(out, { cells = cells })
print(#cells)
