-- Renders TerrainField to raw height/colour data for a top-down relief preview.
local fs = require("@lune/fs")
local process = require("@lune/process")
local Emulator = require("../emulator/Emulator")
local place, out = process.args[1], process.args[2]
local step = tonumber(process.args[3]) or 4
local emulator = Emulator.new(place, {})
local Field = emulator:serverModule("ReplicatedStorage/Shared/TerrainField")
local Layout = emulator:serverModule("ReplicatedStorage/Configurations/WorldLayout")
local x0, x1, z0, z1 = -Layout.HalfExtentX, Layout.HalfExtentX, Layout.MinZ, Layout.MaxZ
local w, h = (x1 - x0) // step, (z1 - z0) // step
local data = buffer.create(w * h * 12)
local t0 = os.clock()
local offset = 0
for row = 0, h - 1 do
	for column = 0, w - 1 do
		local height, water, road, _, site, crack = Field.sample(x0 + column * step, z0 + row * step)
		buffer.writef32(data, offset, height)
		buffer.writef32(data, offset + 4, water or -999)
		buffer.writeu8(data, offset + 8, math.floor(road * 255))
		buffer.writeu8(data, offset + 9, math.floor(site * 255))
		buffer.writeu8(data, offset + 10, math.floor(crack * 255))
		offset += 12
	end
end
print(`sampled {w}x{h} in {os.clock() - t0}s`)
fs.writeFile(out, buffer.tostring(data))
print(w, h)
