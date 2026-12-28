--!strict
--[[
	Clips
	The animation library. Clips are written as key poses in the child modules and compiled
	the first time they are used.

	  Clips.get("Sword1")           compiled clip, or nil
	  Clips.exists("Sword1")        without compiling it
	  Clips.ids()                   every id, for tests and previews
]]

local Keys = require(script.Parent.Keys)

local Clips = {}

type Source = { Options: any, Keys: { any } }
local sources: { [string]: Source } = {}
local compiled: { [string]: Keys.Clip } = {}

local function define(id: string, options: any, keys: { any })
	assert(not sources[id], `Clip {id} is defined twice`)
	sources[id] = { Options = options, Keys = keys }
end

for _, module in script:GetChildren() do
	if module:IsA("ModuleScript") then
		(require(module) :: any)(define)
	end
end

function Clips.exists(id: string): boolean
	return sources[id] ~= nil
end

function Clips.get(id: string): Keys.Clip?
	local clip = compiled[id]
	if clip then
		return clip
	end
	local source = sources[id]
	if not source then
		return nil
	end
	clip = Keys.compile(id, source.Options, source.Keys)
	compiled[id] = clip
	return clip
end

function Clips.ids(): { string }
	local ids = {}
	for id in sources do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

return Clips
