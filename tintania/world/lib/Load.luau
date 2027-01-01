--!nonstrict
--[[
	Load
	Lets the map tools read the game's own modules, so that colours, places and sizes are
	written down once. Only plain configuration modules can be loaded this way.
]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Load = {}
local cache = {}

local base = {
	Color3 = roblox.Color3,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	Enum = roblox.Enum,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	ColorSequence = roblox.ColorSequence,
}

-- path: "ReplicatedStorage/Configurations/Hues"
function Load.module(path)
	if cache[path] then
		return cache[path]
	end
	local file = `src/{path}.luau`
	local environment = table.clone(base)
	-- Inside a configuration module only its neighbours are ever required
	local folder = string.match(path, "^(.*)/[^/]+$")
	environment.script = { Parent = setmetatable({}, {
		__index = function(_, name)
			return folder .. "/" .. name
		end,
	}) }
	environment.require = Load.module
	local chunk = luau.load(fs.readFile(file), { debugName = path, environment = environment })
	cache[path] = chunk()
	return cache[path]
end

return Load
