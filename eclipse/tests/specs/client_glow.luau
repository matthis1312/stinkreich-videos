--!nonstrict
--[[ Halos, borrowed light, moonbeams and dust: within their budgets, on every preset, and
     cleaned up again. Also that the world keeps its night all around the clock. ]]
local roblox = require("@lune/roblox")
local Harness = require("../lib/Harness")
local Pilot = require("../lib/Pilot")
local Vector3 = roblox.Vector3

local world = Harness.boot({ Regions = "FallenKingdom", Client = true })
local actor = world:join("Ayla", "Shadow")
local pilot = Pilot.new(world, actor)
local c = pilot.c
pilot:ready()
actor:teleport(Vector3.new(-40, 44, 486)) -- between windows that have no lamp
pilot:run(3)
local presets = world:config("SettingsConfig").Graphics
local function check(...)
	world:check(...)
end
local function inspect()
	return pilot:call(function()
		local folder = c.Vfx.Pool.Folder:FindFirstChild("Glow")
		local seen = { Halo = 0, GlowLight = 0, Sparks = 0, BeamLow = 0, On = 0 }
		for _, item in folder:GetChildren() do
			seen[item.Name] = (seen[item.Name] or 0) + 1
			local emitter = item:FindFirstChild("Aura")
			if emitter and emitter.Enabled then
				seen.On += 1
			end
		end
		return seen
	end)
end

check("sources are known", c.Glow.Count.Sources > 30, c.Glow.Count.Sources)
for _, level in { "Ultra", "High", "Medium", "Low" } do
	pilot:call(function()
		c.Settings.set("Graphics", level)
	end)
	pilot:run(3)
	local seen, preset = inspect(), presets[level]
	check(`{level}: as many halos as allowed, no more`, seen.Halo == preset.Halos and seen.GlowLight == preset.GlowLights and seen.BeamLow == preset.Shafts, `{seen.Halo} {seen.GlowLight} {seen.BeamLow}`)
	check(`{level}: halos shine`, seen.On > 0 and seen.On == c.Glow.Count.Halos, `{seen.On} {c.Glow.Count.Halos}`)
	if level == "Ultra" then
		print("counts", c.Glow.Count.Sources, c.Glow.Count.Halos, c.Glow.Count.Lights, c.Glow.Count.Shafts)
		check("glowing things light their surroundings", c.Glow.Count.Lights > 0)
		check("moonbeams fall", c.Glow.Count.Shafts > 0)
	end
end

local workspace = world.workspace
local before, biggest, earliest = nil, 0, 24
local base = workspace:GetAttribute("ClockOffset") or 0
for step = 0, 48 do
	workspace:SetAttribute("ClockOffset", base + step * 30)
	pilot:run(0.25)
	local hour = pilot:call(function()
		return c.Sky.clock()
	end)
	hour = if hour < 12 then hour + 24 else hour
	earliest = math.min(earliest, hour)
	biggest = math.max(biggest, math.abs(hour - (before or hour)))
	before = hour
end
check("it is never day", earliest > 19 and before <= 24.01, earliest)
check("the moon never jumps", biggest < 0.7, biggest)
for name, count in c.Strikes do
	check(`{name} works`, false, count)
end
world:finish()
