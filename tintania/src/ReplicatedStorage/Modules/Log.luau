--!strict
-- Namespaced logging. Debug output is limited to Studio so live servers stay quiet.

local RunService = game:GetService("RunService")

local Log = {}
Log.Verbose = false

local side = if RunService:IsServer() then "Server" else "Client"

function Log.scope(name: string)
	local prefix = `[Tintania/{side}/{name}]`
	return {
		info = function(...: any)
			print(prefix, ...)
		end,
		debug = function(...: any)
			if Log.Verbose and RunService:IsStudio() then
				print(prefix, ...)
			end
		end,
		warn = function(...: any)
			warn(prefix, ...)
		end,
	}
end

return Log
