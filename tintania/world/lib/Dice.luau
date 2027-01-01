--!nonstrict
--[[
	Dice
	Random numbers that are the same every time the map is built, with the two methods of
	Roblox's Random that the map tools need.
]]
local Dice = {}
Dice.__index = Dice

function Dice.new(seed)
	local self = setmetatable({ State = (seed * 2654435761 + 1013904223) % 4294967296 }, Dice)
	for _ = 1, 3 do
		self:_next()
	end
	return self
end

-- A 32 bit permuted congruential step
function Dice:_next()
	local state = (self.State * 747796405 + 2891336453) % 4294967296
	self.State = state
	local word = bit32.bxor(bit32.rshift(state, bit32.rshift(state, 28) + 4), state)
	-- Multiply in two halves: the full product does not fit into a double
	local low, high = word % 65536, word // 65536
	word = ((high * 277803737) % 65536 * 65536 + low * 277803737) % 4294967296
	return bit32.bxor(bit32.rshift(word, 22), word)
end

function Dice:NextNumber(low, high)
	local value = self:_next() / 4294967296
	if low then
		return low + value * (high - low)
	end
	return value
end

function Dice:NextInteger(low, high)
	return low + math.floor(self:_next() / 4294967296 * (high - low + 1))
end

function Dice:Pick(list)
	return list[self:NextInteger(1, #list)]
end

return Dice
