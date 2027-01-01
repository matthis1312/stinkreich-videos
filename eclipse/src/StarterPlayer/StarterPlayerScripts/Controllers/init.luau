--!nonstrict
--[[
	Controllers
	Registry and heartbeat of everything that runs on the player's device. Controllers reach
	each other through this table, so they never have to require one another:

		local Client = require(script.Parent)
		Client.Camera.shake(0.4)

	A controller is a module with any of
	  Init()        connect to other controllers
	  Start()       begin work; the profile has arrived by now
	  Update(dt)    every frame before rendering, in the order below
	  Simulate(dt)  every frame right before physics, after the engine's own animations
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Log = require(ReplicatedStorage.Modules.Log).scope("Client")

local Controllers: any = {}

-- Initialisation order and the order of work inside a frame: input moves the body, bodies
-- move the camera, and whatever follows the camera comes last.
local ORDER = {
	"State",
	"Settings",
	"Input",
	"Movement",
	"Targets",
	"Characters",
	"Enemies",
	"Bosses",
	"Npcs",
	"Combat",
	"Abilities",
	"Hazards",
	"Cinematics",
	"Camera",
	"Vfx",
	"Sky",
	"Weather",
	"Scenery",
	"Detail",
	"Glow",
	"Beacon",
	"Foliage",
	"Audio",
	"Interaction",
	"Dialogue",
	"Interface",
}

local strikes: { [string]: number } = {}

-- One controller failing must never take the others down with it.
local function protect(name: string, phase: string, callback: (...any) -> (), ...: any)
	local ok, message = xpcall(callback, debug.traceback, ...)
	if not ok then
		local key = name .. phase
		strikes[key] = (strikes[key] or 0) + 1
		if strikes[key] <= 3 then
			Log.warn(`{name}.{phase} failed: {message}`)
		end
	end
end

local function collect(phase: string): { any }
	local list = {}
	for _, name in ORDER do
		local controller = Controllers[name]
		if controller and controller[phase] then
			table.insert(list, { Name = name, Call = controller[phase] })
		end
	end
	return list
end

function Controllers.load()
	for _, name in ORDER do
		local module = script:FindFirstChild(name)
		if module then
			Controllers[name] = require(module)
		end
	end
	for _, entry in collect("Init") do
		protect(entry.Name, "Init", entry.Call)
	end
end

function Controllers.start()
	for _, entry in collect("Start") do
		protect(entry.Name, "Start", entry.Call)
	end
	local updates, simulations = collect("Update"), collect("Simulate")
	RunService:BindToRenderStep("Eclipse", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local step = math.min(dt, 0.1)
		for _, entry in updates do
			protect(entry.Name, "Update", entry.Call, step)
		end
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local step = math.min(dt, 0.1)
		for _, entry in simulations do
			protect(entry.Name, "Simulate", entry.Call, step)
		end
	end)
	Log.info(`{#ORDER} controllers running`)
end

-- How often each controller failed; read by the automated tests.
Controllers.Strikes = strikes

return Controllers
