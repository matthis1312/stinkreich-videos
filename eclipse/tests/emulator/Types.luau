--!nonstrict
-- Datatypes Lune does not ship: TweenInfo, Random, RaycastParams, OverlapParams, ...
local roblox = require("@lune/roblox")
local Enum = roblox.Enum :: any
local Vector3 = roblox.Vector3

local Types = {}

--------------------------------------------------------------------------------
-- Easing (matches Roblox's EasingStyle curves)
--------------------------------------------------------------------------------
local pi = math.pi
local easeIn = {
	Linear = function(t) return t end,
	Sine = function(t) return 1 - math.cos(t * pi / 2) end,
	Quad = function(t) return t * t end,
	Cubic = function(t) return t ^ 3 end,
	Quart = function(t) return t ^ 4 end,
	Quint = function(t) return t ^ 5 end,
	Exponential = function(t) return if t <= 0 then 0 else 2 ^ (10 * t - 10) end,
	Circular = function(t) return 1 - math.sqrt(math.max(0, 1 - t * t)) end,
	Back = function(t) return t * t * (2.70158 * t - 1.70158) end,
	Elastic = function(t)
		if t <= 0 or t >= 1 then return math.clamp(t, 0, 1) end
		return -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * (2 * pi) / 3)
	end,
	Bounce = function(t)
		t = 1 - t
		local value
		if t < 1 / 2.75 then value = 7.5625 * t * t
		elseif t < 2 / 2.75 then t -= 1.5 / 2.75 value = 7.5625 * t * t + 0.75
		elseif t < 2.5 / 2.75 then t -= 2.25 / 2.75 value = 7.5625 * t * t + 0.9375
		else t -= 2.625 / 2.75 value = 7.5625 * t * t + 0.984375 end
		return 1 - value
	end,
}
function Types.ease(style, direction, t)
	t = math.clamp(t, 0, 1)
	local curve = easeIn[style]
	assert(curve, `unknown easing style {style}`)
	if direction == "In" then
		return curve(t)
	elseif direction == "Out" then
		return 1 - curve(1 - t)
	end
	return if t < 0.5 then curve(t * 2) / 2 else 1 - curve((1 - t) * 2) / 2
end

--------------------------------------------------------------------------------
local function sealed(name, fields, optional)
	local meta = { __robloxType = name }
	meta.__index = function(self, key)
		local value = rawget(self, "__data")[key]
		if value ~= nil then
			return value
		end
		if optional and optional[key] then
			return nil
		end
		error(`{key} is not a valid member of {name}`, 2)
	end
	meta.__newindex = function(_, key)
		error(`{key} cannot be assigned to on {name}`, 2)
	end
	meta.__tostring = function()
		return name
	end
	return function(data)
		return setmetatable({ __data = data }, meta)
	end, meta, fields
end

local makeTweenInfo = sealed("TweenInfo")
Types.TweenInfo = {
	new = function(time, style, direction, repeatCount, reverses, delayTime)
		if time ~= nil and type(time) ~= "number" then
			error("TweenInfo.new expects a number as its first argument", 2)
		end
		if style ~= nil and typeof(style) ~= "EnumItem" then
			error("TweenInfo.new expects an EasingStyle as its second argument", 2)
		end
		if direction ~= nil and typeof(direction) ~= "EnumItem" then
			error("TweenInfo.new expects an EasingDirection as its third argument", 2)
		end
		if reverses ~= nil and type(reverses) ~= "boolean" then
			error("TweenInfo.new expects a boolean as its fifth argument", 2)
		end
		return makeTweenInfo({
			Time = time or 1,
			EasingStyle = style or Enum.EasingStyle.Quad,
			EasingDirection = direction or Enum.EasingDirection.Out,
			RepeatCount = repeatCount or 0,
			Reverses = reverses or false,
			DelayTime = delayTime or 0,
		})
	end,
}

--------------------------------------------------------------------------------
-- Random: PCG32, not bit-identical to Roblox but same interface and determinism.
--------------------------------------------------------------------------------
local randomMeta = { __robloxType = "Random" }
randomMeta.__index = randomMeta
local seedCounter = 17
local function nextUnit(self)
	-- 48-bit LCG split to stay within double precision
	local state = (self.state * 25214903917 % 281474976710656 + 11) % 281474976710656
	-- multiplication above can exceed 2^53, so do it in two halves
	local low = self.state % 16777216
	local high = (self.state - low) / 16777216
	local product = (high * 25214903917 % 16777216) * 16777216 + low * 25214903917 % 281474976710656
	state = (product + 11) % 281474976710656
	self.state = state
	return state / 281474976710656
end
function randomMeta.NextNumber(self, low, high)
	local value = nextUnit(self)
	if low == nil then
		return value
	end
	return low + (high - low) * value
end
function randomMeta.NextInteger(self, low, high)
	if type(low) ~= "number" or type(high) ~= "number" then
		error("Random:NextInteger expects two numbers", 2)
	end
	if high < low then
		error(`Random:NextInteger interval is empty ({low}, {high})`, 2)
	end
	low, high = math.floor(low), math.floor(high)
	return low + math.floor(nextUnit(self) * (high - low + 1))
end
function randomMeta.NextUnitVector(self)
	local z = nextUnit(self) * 2 - 1
	local angle = nextUnit(self) * 2 * pi
	local r = math.sqrt(1 - z * z)
	return Vector3.new(r * math.cos(angle), r * math.sin(angle), z)
end
function randomMeta.Shuffle(self, list)
	for index = #list, 2, -1 do
		local other = self:NextInteger(1, index)
		list[index], list[other] = list[other], list[index]
	end
end
function randomMeta.Clone(self)
	return setmetatable({ state = self.state }, randomMeta)
end
Types.Random = {
	new = function(seed)
		seedCounter += 1
		local value = seed or (seedCounter * 7919)
		local generator = setmetatable({ state = (math.abs(math.floor(value * 1000)) * 2654435 + 12345) % 281474976710656 }, randomMeta)
		for _ = 1, 4 do
			nextUnit(generator)
		end
		return generator
	end,
}

--------------------------------------------------------------------------------
-- RaycastParams / OverlapParams
--------------------------------------------------------------------------------
local function paramsType(name, defaults)
	local meta = { __robloxType = name }
	local methods = {
		AddToFilter = function(self, instances)
			local list = if type(instances) == "table" and instances[1] ~= nil then instances else { instances }
			local set = rawget(self, "__set") or {}
			for _, instance in list do
				set[instance] = true
			end
			rawset(self, "__set", set)
		end,
	}
	meta.__index = function(self, key)
		if key == "__set" then
			return nil
		end
		local value = rawget(self, "__data")[key]
		if value ~= nil then
			return value
		end
		if methods[key] then
			return methods[key]
		end
		error(`{key} is not a valid member of {name}`, 2)
	end
	meta.__newindex = function(self, key, value)
		if defaults[key] == nil then
			error(`{key} is not a valid member of {name}`, 2)
		end
		if typeof(value) ~= typeof(defaults[key]) then
			error(`{name}.{key} expects {typeof(defaults[key])}, got {typeof(value)}`, 2)
		end
		rawget(self, "__data")[key] = value
		if key == "FilterDescendantsInstances" then
			local set = {}
			for _, instance in value do
				set[instance] = true
			end
			rawset(self, "__set", set)
		end
	end
	return {
		new = function()
			return setmetatable({ __data = table.clone(defaults) }, meta)
		end,
	}
end
Types.RaycastParams = paramsType("RaycastParams", {
	FilterDescendantsInstances = {},
	FilterType = Enum.RaycastFilterType.Exclude,
	IgnoreWater = false,
	CollisionGroup = "Default",
	RespectCanCollide = false,
	BruteForceAllSlow = false,
})
Types.OverlapParams = paramsType("OverlapParams", {
	FilterDescendantsInstances = {},
	FilterType = Enum.RaycastFilterType.Exclude,
	MaxParts = 0,
	CollisionGroup = "Default",
	RespectCanCollide = false,
	BruteForceAllSlow = false,
	Tolerance = 0,
})
Types.RaycastResult = { __robloxType = "RaycastResult" }

-- A point of a Path2D. Plain data, like the engine's.
Types.Path2DControlPoint = {
	new = function(position, left, right)
		local zero = roblox.UDim2.new()
		for index, value in { position or zero, left or zero, right or zero } do
			if typeof(value) ~= "UDim2" then
				error(`invalid argument #{index} to 'Path2DControlPoint.new' (UDim2 expected, got {typeof(value)})`, 2)
			end
		end
		return { __robloxType = "Path2DControlPoint", Position = position or zero, LeftTangent = left or zero, RightTangent = right or zero }
	end,
}

return Types
