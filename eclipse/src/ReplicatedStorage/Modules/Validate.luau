--!strict
--[[
	Validate
	Composable validators for untrusted remote arguments. Each validator returns true
	only when the value is exactly what the server expects - including rejecting NaN,
	infinities, oversized strings and oversized arrays, which are common exploit payloads.
]]

export type Validator = (value: any) -> boolean

local Validate = {}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

Validate.finite = finite

function Validate.boolean(value: any): boolean
	return type(value) == "boolean"
end

function Validate.number(min: number, max: number): Validator
	return function(value)
		return finite(value) and value >= min and value <= max
	end
end

function Validate.integer(min: number, max: number): Validator
	return function(value)
		return finite(value) and value % 1 == 0 and value >= min and value <= max
	end
end

function Validate.string(maxLength: number): Validator
	return function(value)
		return type(value) == "string" and #value <= maxLength and utf8.len(value) ~= nil
	end
end

-- Identifiers used as config keys: short, no control characters or whitespace.
function Validate.id(value: any): boolean
	return type(value) == "string" and #value > 0 and #value <= 48 and string.match(value, "^[%w_%-:%.]+$") ~= nil
end

function Validate.oneOf(options: { any }): Validator
	local lookup = {}
	for _, option in options do
		lookup[option] = true
	end
	return function(value)
		return value ~= nil and lookup[value] == true
	end
end

-- World positions: finite and inside a sane bounding box.
function Validate.position(value: any): boolean
	return typeof(value) == "Vector3"
		and finite(value.X)
		and finite(value.Y)
		and finite(value.Z)
		and math.abs(value.X) < 20_000
		and math.abs(value.Y) < 20_000
		and math.abs(value.Z) < 20_000
end

function Validate.direction(value: any): boolean
	return typeof(value) == "Vector3"
		and finite(value.X)
		and finite(value.Y)
		and finite(value.Z)
		and value.Magnitude <= 1.01
end

function Validate.optional(validator: Validator): Validator
	return function(value)
		return value == nil or validator(value)
	end
end

function Validate.array(validator: Validator, maxLength: number): Validator
	return function(value)
		if type(value) ~= "table" then
			return false
		end
		local count = 0
		for key in value do
			count += 1
			if count > maxLength or type(key) ~= "number" then
				return false
			end
		end
		if count ~= #value then
			return false
		end
		for _, item in value do
			if not validator(item) then
				return false
			end
		end
		return true
	end
end

-- Accepts a table that contains only the listed keys, each passing its validator.
function Validate.shape(fields: { [string]: Validator }): Validator
	return function(value)
		if type(value) ~= "table" then
			return false
		end
		for key in value do
			if type(key) ~= "string" or fields[key] == nil then
				return false
			end
		end
		for key, validator in fields do
			if not validator(value[key]) then
				return false
			end
		end
		return true
	end
end

return Validate
