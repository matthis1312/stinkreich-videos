local Dice = require("../world/lib/Dice")
local d = Dice.new(7)
local sum, buckets = 0, {}
for i = 1, 20000 do local v = d:NextNumber() sum += v local b = math.floor(v * 10) buckets[b] = (buckets[b] or 0) + 1 end
print(sum / 20000, buckets)
