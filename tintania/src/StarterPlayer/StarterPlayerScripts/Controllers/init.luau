--!nonstrict
--[[
	Controllers
	Everything that runs on the player's device. Controllers reach each other through this
	table, so they never have to require one another:

		local Client = require(script.Parent)
		Client.Sounds.play("Splash", position)

	A controller is a module with any of
	  Init()        connect to other controllers
	  Start()       begin work; the profile has arrived by now
	  Update(dt)    every frame after the camera has moved, in the order below
	  Simulate(dt)  every frame right before physics, after the engine's own animations
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Log = require(ReplicatedStorage.Modules.Log).scope("Client")

local Controllers: any = {}

local ORDER = {
	"State", -- the profile, pots, what the server says
	"Settings",
	"Device", -- mouse and keys, fingers, gamepad
	"Movement", -- glide, bounce, stream, rush
	"Canvas", -- grey and coloured things
	"Land", -- ground, grass and everything that colours itself
	"Alive", -- what moves once it has its colour
	"Blots",
	"GreatBlot",
	"Brush", -- what is aimed at, splashes
	"Pose", -- brush, parasol and hat of every player
	"Tintlings",
	"Pages", -- what has been torn out of the sketchbook
	"Fx",
	"Sky",
	"Sounds",
	"Music",
	"Guide", -- shows the way
	"Talk",
	"View", -- what the camera does besides following
	"Interface",
}

local strikes: { [string]: number } = {}

-- One controller failing must never take the others down with it.
local function protect(name: string, phase: string, callback: (...any) -> (), ...: any)
	local ok, message = xpcall(callback, debug.traceback, ...)
	if not ok then
		local key = name .. "." .. phase
		strikes[key] = (strikes[key] or 0) + 1
		if strikes[key] <= 3 then
			Log.warn(`{key} failed: {message}`)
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
		Controllers[name] = require(script:WaitForChild(name))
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
	RunService:BindToRenderStep("Tintania", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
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
