--!nonstrict
--[[
	Services
	Registry filled by Bootstrap. Services reach each other through this table instead of
	requiring one another, which keeps the dependency graph free of cycles:

		local Services = require(ServerScriptService.Services)
		Services.CombatService.damagePlayer(...)

	Only use it inside functions that run after Init.
]]

return {} :: { [string]: any }
