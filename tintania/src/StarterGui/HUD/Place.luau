--!nonstrict
-- Where you are, how much of it is painted, and which stripes of the rainbow are back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Districts = require(ReplicatedStorage.Configurations.Districts)
local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme
local own = Players.LocalPlayer

-- Stripes from red to violet
local BANDS = { "Village", "Hills", "Great", "Meadow", "Bay", "Isles" }

return function(root: Frame, trove: any, Client: any): any
	local holder = UI.frame(root, { Name = "Place", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(330, 78) })
	local name = UI.label(holder, "", if UI.Compact then 26 else 30, { Name = "Name", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0) })
	local bar = UI.bar(holder, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 32 else 38), Size = UDim2.fromOffset(if UI.Compact then 210 else 260, 20) }, { Color = Hues.List.Red.Main, Back = C.Paper })
	local amount = UI.label(bar.Root, "", 16, { Name = "Amount", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ZIndex = 3 })
	-- The goal at the end of the bar: the place in bloom
	local flower = UI.new("Frame", bar.Root, { Name = "Flower", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.Paper, ZIndex = 4 })
	UI.corner(flower, 0.5)
	UI.edge(flower)
	local sign = UI.icon(flower, "Flower", 28, C.Faint, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local row = UI.frame(holder, { Name = "Bands", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if UI.Compact then 58 else 66), Size = UDim2.fromOffset(150, 14) })
	UI.list(row, "H", 6, "Center")
	local dots = {}
	for index, id in BANDS do
		local dot = UI.new("Frame", row, { Name = id, LayoutOrder = index, Size = UDim2.fromOffset(18, 10), BackgroundColor3 = C.Paper })
		UI.corner(dot, 0.5)
		UI.edge(dot, 2)
		dots[id] = dot
	end

	local place, state = "", nil
	local world = Client.State.World
	local blooming = false

	local function bands()
		for index, id in BANDS do
			dots[id].BackgroundColor3 = if world:GetAttribute("Band_" .. id) then Hues.List[Hues.Order[index]].Main else C.Paper
		end
	end

	local function progress(instant: boolean?)
		if not state then
			return
		end
		local bloom = state:GetAttribute("Mode") == "Bloom"
		local share = state:GetAttribute("Progress") or 0
		bar:Set(if bloom then 1 else share, instant)
		amount.Text = if bloom then "" else `{math.floor(share * 100)}%`
		if bloom ~= blooming then
			blooming = bloom
			sign:SetColor(if bloom then Hues.List[Districts.List[place].Band].Main else C.Faint)
			if bloom then
				UI.popIn(flower, 0.3)
			end
		end
	end

	local link = nil
	local function arrive(instant: boolean?)
		local id: any = own:GetAttribute("District") or "Village"
		if id == place then
			return
		end
		place = id
		state = world:FindFirstChild(id)
		local district = Districts.List[id]
		name.Text = Words.pick(district.Name)
		bar:SetColor(Hues.List[district.Band].Main)
		blooming = false
		sign:SetColor(C.Faint)
		if link then
			trove:Remove(link)
		end
		link = trove:Connect(state.AttributeChanged, function()
			progress()
		end)
		progress(true)
		if not instant then
			UI.popIn(holder, 0.8)
		end
	end
	arrive(true)
	bands()
	trove:Connect(own:GetAttributeChangedSignal("District"), function()
		arrive()
	end)
	trove:Connect(world.AttributeChanged, bands)

	return {
		Update = function()
			-- The giant takes this place on the screen
			holder.Visible = Client.GreatBlot.Mode ~= "Fight" and Client.GreatBlot.Mode ~= "Warning"
			if blooming then
				amount.Text = Words.clock((state:GetAttribute("Until") or 0) - Client.State.clock())
			end
		end,
	}
end
