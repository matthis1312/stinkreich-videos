--!nonstrict
-- What a finished thing was worth rises from it, and the drops fly to the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local SHOWN = { Thing = true, Duet = true, Blot = true, Sketch = true, Tintling = true }
local MOST = 8

return function(root: Frame, trove: any, Client: any): any
	local list = {}
	trove:Add(Net.on("Reward", function(drops: number, _xp: number, reason: string, at: Vector3?)
		if not SHOWN[reason] or not at or drops < 1 then
			return
		end
		if #list >= MOST then
			list[1].Frame:Destroy()
			table.remove(list, 1)
		end
		local duet = reason == "Duet"
		local frame = UI.frame(root, { Name = "Number", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(200, 60), Visible = false })
		UI.list(frame, "H", 4, "Center")
		local label = UI.label(frame, if duet then `{Words.get("Duet")} +{drops}` else `+{drops}`, if duet then 38 else 32)
		label.TextColor3 = if duet then Hues.List.Yellow.Main else UI.Theme.White
		UI.icon(frame, "Drop", 28, Hues.List.Blue.Light, { LayoutOrder = 1, Thickness = 4 })
		UI.popIn(frame, 0.3)
		table.insert(list, { Frame = frame, At = at, Age = 0 })
		Client.Fx.collect(at, Hues.List.Blue.Main, drops, function(index)
			Client.Sounds.raw("Note", "Sounds", 0.16, 1.6 + index * 0.16)
		end)
	end))
	return {
		Update = function(dt: number)
			local camera = Workspace.CurrentCamera
			for index = #list, 1, -1 do
				local entry = list[index]
				entry.Age += dt
				if entry.Age > 1.25 then
					entry.Frame:Destroy()
					table.remove(list, index)
					continue
				end
				local point, visible = camera:WorldToViewportPoint(entry.At + Vector3.new(0, 2 + entry.Age * 4, 0))
				entry.Frame.Visible = visible
				if visible then
					local spot = UI.toCanvas(root, point)
					entry.Frame.Position = UDim2.fromOffset(spot.X, spot.Y)
				end
			end
		end,
	}
end
