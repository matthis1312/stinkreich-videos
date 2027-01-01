--!nonstrict
--[[
	Party
	Health of the player's companions, on the left. Invitations appear here as well.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage.Modules.UI)

local C = UI.Theme
local offset = UDim2.fromOffset

return function(root: Frame, trove: any, Client: any)
	local top = if UI.Touch then 168 else 92
	local box = UI.frame(root, { Name = "Box", Position = offset(if UI.Compact then 18 else 40, top), Size = offset(230, 300) })
	UI.list(box, "V", 14)
	local rows: { any } = {}
	local links: any = nil

	local function build()
		if links then
			trove:Remove(links)
			links = nil
		end
		UI.clear(box)
		table.clear(rows)
		local party = Client.Interface.Party
		if not party then
			return
		end
		links = trove:Extend()
		for _, member in party.Members do
			if member.UserId ~= Players.LocalPlayer.UserId then
				local row = UI.frame(box, { Name = "Member", Size = offset(220, 40) })
				local other = Players:GetPlayerByUserId(member.UserId)
				local title = UI.text(row, UI.escape(member.Name), "Strong", { TextSize = 18, TextStrokeTransparency = 0.65 })
				if party.Leader == member.UserId then
					UI.icon(row, "Crown", 16, C.Gold, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 3) })
				end
				local bar = UI.bar(row, { Position = offset(0, 25), Size = UDim2.new(1, 0, 0, 8) }, { Color = C.Health, Bright = C.HealthBright })
				table.insert(rows, bar)
				local function refresh()
					local player = other :: Player
					local now, most = player:GetAttribute("Health") or 0, math.max(player:GetAttribute("MaxHealth") or 1, 1)
					bar:Set(now / most)
					title.Text = `{UI.escape(member.Name)}  <font color="#{C.Faint:ToHex()}">{player:GetAttribute("Level") or ""}</font>`
					title.TextTransparency = if player:GetAttribute("Dead") then 0.5 else 0
				end
				if other then
					for _, name in { "Health", "MaxHealth", "Level", "Dead" } do
						links:Connect(other:GetAttributeChangedSignal(name), refresh)
					end
					refresh()
				end
			end
		end
	end
	trove:Add(Client.Interface.PartyChanged:Connect(build))
	build()

	return {
		Update = function(dt: number)
			for _, bar in rows do
				bar:Step(dt)
			end
		end,
	}
end
