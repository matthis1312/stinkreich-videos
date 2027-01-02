--!nonstrict
-- The giant from the inkwell: what it wants, how far it is, and how much time is left.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local Net = require(ReplicatedStorage.Modules.Net)
local Rules = require(ReplicatedStorage.Configurations.Rules)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local own = Players.LocalPlayer

return function(root: Frame, trove: any, Client: any): any
	local holder = UI.frame(root, { Name = "GreatBlot", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(460, 130), Visible = false })
	local name = UI.label(holder, Words.get("GreatName"), if UI.Compact then 28 else 34, { Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0) })
	local bar = UI.bar(holder, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 36 else 44), Size = UDim2.fromOffset(if UI.Compact then 340 else 420, 24) }, { Color = Hues.List.Red.Main, Back = C.Ink })
	local time = UI.label(bar.Root, "", 20, { Name = "Time", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ZIndex = 4 })
	local row = UI.frame(holder, { Name = "Wanted", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 70 else 80), Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X })
	UI.list(row, "H", 12, "Center")
	local chips = {}
	for index, base in Hues.Base do
		local chip = UI.chip(row, base, 46, { LayoutOrder = index })
		chip.Count = UI.label(chip.Root, "", 26, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.95, 0.9), ZIndex = 3 })
		chips[base] = chip
	end
	-- From another place one is called to the village
	local call = UI.button(holder, { Text = Words.get("GoThere"), Icon = "Plane", Style = "Go", Height = 46 }, function()
		Net.send("Travel", "Village")
	end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 70 else 82) })

	return {
		Update = function()
			local great = Client.GreatBlot
			local mode = great.Mode
			local near = own:GetAttribute("District") == "Village"
			holder.Visible = mode == "Fight" or mode == "Warning"
			if not holder.Visible then
				return
			end
			local rest = great.Until - Client.State.clock()
			row.Visible = mode == "Fight" and near
			call.Root.Visible = not near
			if mode == "Warning" then
				name.Text = Words.get("GreatWarning")
				bar:Set(math.clamp(1 - rest / Rules.GreatBlot.Warning, 0, 1), true)
				bar:SetColor(Hues.List.Violet.Deep)
				time.Text = tostring(math.max(0, math.ceil(rest)))
				return
			end
			name.Text = Words.get("GreatName")
			local _, whole = great.progress()
			bar:Set(whole)
			local hue = great.Hue or "Red"
			bar:SetColor(Hues.List[hue].Main)
			time.Text = Words.clock(rest)
			for _, base in Hues.Base do
				local left = great.Left[base] or 0
				chips[base].Root.Visible = Hues.List[hue].Mix[base] ~= nil
				chips[base].Count.Text = if left > 0 then tostring(left) else ""
				chips[base].Icon:Set(if left > 0 then UI.Signs[base] else "Check")
				chips[base].Root.BackgroundTransparency = if left > 0 then 0 else 0.5
			end
		end,
	}
end
