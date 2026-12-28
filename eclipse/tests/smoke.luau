-- Smoke test for the emulator itself.
local process = require("@lune/process")
local Emulator = require("./emulator/Emulator")
local place = process.args[#process.args]
local t0 = os.clock()
local emulator = Emulator.new(place, { verbose = true })
print("loaded place in", os.clock() - t0)
emulator:startServer()
emulator:run(1)
local client = emulator:addClient({})
emulator:run(2)
print("errors", emulator:reportErrors())
print("client map ok", client.player.Name)
