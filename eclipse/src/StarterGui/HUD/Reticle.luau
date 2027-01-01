--!nonstrict
--[[
	Reticle
	A turning diamond on the locked target, a point in the middle while a staff is ready,
	and the health of whatever is locked when it has no plate of its own.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any)
	local lock = UI.frame(root, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Size = offset(44, 44), Visible = false })
	local frame = UI.frame(lock, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(26, 26), Rotation = 45 })
	local edge = UI.stroke(frame, C.Text, 0.15, 2)
	UI.fade(edge, 45, { { 0, 0 }, { 0.28, 0 }, { 0.3, 1 }, { 0.7, 1 }, { 0.72, 0 }, { 1, 0 } })
	local dot = UI.new("Frame", lock, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(5, 5), BackgroundColor3 = C.Text })
	UI.corner(dot, 0.5)

	local aim = UI.new("Frame", root, { Name = "Aim", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = offset(5, 5), BackgroundColor3 = C.Text, BackgroundTransparency = 0.3, Visible = false })
	UI.corner(aim, 0.5)
	UI.stroke(aim, C.Ink, 0.5, 1)

	local grow = 0
	trove:Add(Client.Targets.LockChanged:Connect(function(target: any)
		if target then
			grow = 1
			UI.Sound("Hover")
		end
	end))
	trove:Add(Client.Combat.Hit:Connect(function()
		grow = math.max(grow, 0.5)
	end))

	return {
		Update = function(dt: number)
			local target = Client.Targets.Lock
			local camera = workspace.CurrentCamera
			local shown = false
			if target and target.Alive and camera then
				local point, visible = camera:WorldToViewportPoint(Client.Targets.center(target))
				if visible and point.Z > 0 then
					shown = true
					local spot = UI.toCanvas(root, point)
					lock.Position = offset(spot.X, spot.Y)
					grow = math.max(grow - dt * 4, 0)
					frame.Size = offset(26 + 26 * grow, 26 + 26 * grow)
					frame.Rotation = 45 + 90 * grow
				end
			end
			lock.Visible = shown
			aim.Visible = not shown and Client.Combat.weaponType() == "Staff"
		end,
	}
end
