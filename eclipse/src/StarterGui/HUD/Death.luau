--!nonstrict
--[[
	Death
	The light goes out, and comes back: who did it, and a button to wake at the last
	waystone as soon as the server allows it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)
local UI = require(ReplicatedStorage.Modules.UI)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

return function(root: Frame, trove: any, Client: any, info: any)
	local veil = UI.new("Frame", root, { Name = "Veil", Size = scale(1, 1), BackgroundColor3 = C.Ink, BackgroundTransparency = 1 })
	local column = UI.frame(root, { Name = "Words", AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.46), Size = offset(900, 0), AutomaticSize = Enum.AutomaticSize.Y })
	UI.list(column, "V", 12, "Center")
	UI.icon(column, "Eclipse", if UI.Compact then 44 else 60, C.Danger)
	UI.text(column, "The light goes out", "Display", { LayoutOrder = 1, TextSize = if UI.Compact then 56 else 84 })
	UI.divider(UI.frame(column, { LayoutOrder = 2, Size = offset(520, 12) }), { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), BackgroundColor3 = C.Danger }, true)

	local name = info and info.Killer
	local place = "the Shrine of First Light"
	for _, stone in WorldLayout.Waystones do
		if stone.Id == Client.State.get("LastWaystone") then
			place = stone.Name
		end
	end
	UI.text(column, if name then `Fallen to {name}` else "Fallen", "Story", { LayoutOrder = 3, TextColor3 = C.Soft, TextSize = if UI.Compact then 24 else 30 })
	local fade = UI.fader(column)

	local wait = (info and info.Wait) or 2.2
	local foot = UI.frame(root, { Name = "Foot", AnchorPoint = Vector2.new(0.5, 0), Position = scale(0.5, 0.68), Size = offset(700, 100) })
	UI.list(foot, "V", 12, "Center")
	local sent = false
	local button = UI.button(foot, { Text = "Wake again", Style = "Primary", Action = if Client.Input.Device == "Gamepad" then "Jump" else nil, Name = "Wake", Height = 54, TextSize = 23 }, function()
		if not sent then
			sent = true
			Client.Vfx.Screen.fade(1, 0.35)
			Net.send("Respawn")
		end
	end)
	UI.text(foot, `At {place}. Nothing you carry is lost.`, "Small", { LayoutOrder = 1 })
	button:SetEnabled(false)
	foot.Visible = false

	local age = 0
	return {
		Focus = button.Root,
		Update = function(dt: number)
			age += dt
			veil.BackgroundTransparency = 1 - 0.62 * math.clamp((age - 0.5) / 1.4, 0, 1)
			fade(math.clamp((age - 0.7) / 1, 0, 1))
			if age > wait and not foot.Visible then
				foot.Visible = true
				button:SetEnabled(true)
				Client.Interface.select(button.Root)
			end
		end,
	}
end
