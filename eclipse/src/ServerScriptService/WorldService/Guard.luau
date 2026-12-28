--!nonstrict
--[[
	Guard
	Clients own their character's physics, so the server watches where characters go. Moving
	further in a second than any combination of sprint, dash and dodge allows sends the
	character back to where it was. Falling out of the world, or off the sky islands, returns
	it to the last solid ground.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Services = require(ServerScriptService.Services)

local Guard = {}

local MAX_FLAT_SPEED = 135 -- studs per second, averaged over one second
local MAX_RISE_SPEED = 120
local ISLAND_HEIGHT = 480
local FALL_BELOW_ISLAND = 95
local WORLD_FLOOR = -440

local tracks: { [Player]: any } = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local function solidBelow(position: Vector3): boolean
	params.FilterDescendantsInstances = { Workspace.Terrain, Workspace.Regions }
	local hit = Workspace:Raycast(position, Vector3.new(0, -5.5, 0), params)
	return hit ~= nil and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.7
end

-- Forgets history: the server itself is about to move this player.
function Guard.allow(player: Player, seconds: number)
	local track = tracks[player]
	if track then
		track.FreeUntil = math.max(track.FreeUntil, os.clock() + seconds)
		track.Sample = nil
	end
end

-- An ability carries the player up to `distance` studs, on top of normal movement.
function Guard.extend(player: Player, distance: number)
	local track = tracks[player]
	if track then
		track.Extra = distance + 12
		track.ExtraUntil = os.clock() + 2.2
	end
end

function Guard.begin(player: Player, position: Vector3)
	tracks[player] = { Sample = nil, FreeUntil = os.clock() + 2, Ground = position, Next = 0, Strikes = 0, Extra = 0, ExtraUntil = 0 }
end

function Guard.forget(player: Player)
	tracks[player] = nil
end

-- Returns a position to send the player back to, or nil when all is well.
local function judge(track: any, root: BasePart, now: number): (Vector3?, string?)
	local position = root.Position
	if position.Y < WORLD_FLOOR then
		return track.Ground, "Fall"
	end
	if track.Ground.Y > ISLAND_HEIGHT and position.Y < track.Ground.Y - FALL_BELOW_ISLAND and root.AssemblyLinearVelocity.Y < -55 then
		return track.Ground, "Fall"
	end
	if now < track.FreeUntil then
		track.Sample = nil
		return nil
	end
	local sample = track.Sample
	if not sample then
		track.Sample = { Position = position, Time = now }
		return nil
	end
	local elapsed = now - sample.Time
	if elapsed < 1 then
		return nil
	end
	local offset = position - sample.Position
	local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
	local extra = if now < track.ExtraUntil then track.Extra else 0
	track.Sample = { Position = position, Time = now }
	if flat > MAX_FLAT_SPEED * elapsed + extra or offset.Y > MAX_RISE_SPEED * elapsed + extra then
		return sample.Position, "Speed"
	end
	return nil
end

function Guard.step(player: Player, root: BasePart, now: number)
	local track = tracks[player]
	if not track then
		return
	end
	local back, reason = judge(track, root, now)
	if back then
		track.Strikes += if reason == "Speed" then 1 else 0
		Services.WorldService.moveCharacter(player, CFrame.new(back + Vector3.new(0, 1, 0)) * root.CFrame.Rotation, reason)
		if reason == "Fall" then
			Services.CombatService.hurt(player, { Pure = 0.08, Source = nil })
		end
		return
	end
	if now >= track.Next then
		track.Next = now + 0.4
		if solidBelow(root.Position) and math.abs(root.AssemblyLinearVelocity.Y) < 12 then
			track.Ground = root.Position
		end
	end
end

return Guard
