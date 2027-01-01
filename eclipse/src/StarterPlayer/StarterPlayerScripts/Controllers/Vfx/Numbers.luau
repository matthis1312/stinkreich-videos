--!nonstrict
--[[
	Numbers
	Damage and healing that float up from whatever was hit. Quick blows on the same target
	are added together instead of stacking up into an unreadable tower.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Client = require(script.Parent.Parent)
local MathUtil = require(game:GetService("ReplicatedStorage").Modules.MathUtil)

local Numbers = {}

type Item = { Gui: BillboardGui, Label: TextLabel, Stroke: UIStroke, Scale: UIScale, Anchor: Attachment, Time: number, Life: number, Value: number, Key: string?, Rise: number, Drift: number, Big: number }

local LIMIT = 28
local free: { Item } = {}
local live: { Item } = {}
local holder: ScreenGui? = nil

local function create(): Item
	if not holder or not holder.Parent then
		local gui = Instance.new("ScreenGui")
		gui.Name = "Numbers"
		gui.ResetOnSpawn = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		holder = gui
	end
	local anchor = Instance.new("Attachment")
	anchor.Name = "Number"
	anchor.Parent = Workspace.Terrain
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 60)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Adornee = anchor
	gui.ResetOnSpawn = false
	gui.Parent = holder
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.TitilliumWeb)
	label.FontFace.Weight = Enum.FontWeight.Bold
	label.TextSize = 30
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(16, 8, 24)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { Gui = gui, Label = label, Stroke = stroke, Scale = scale, Anchor = anchor, Time = 0, Life = 0, Value = 0, Key = nil, Rise = 0, Drift = 0, Big = 1 }
end

local function take(): Item?
	local item = table.remove(free)
	if not item then
		if #live >= LIMIT then
			item = table.remove(live, 1)
		else
			item = create()
		end
	end
	local fresh = item :: Item
	fresh.Gui.Enabled = true
	table.insert(live, fresh)
	return fresh
end

--[[
	style: Color, Size, Life, Key (numbers with the same key add up while they are young),
	Prefix, Suffix
]]
function Numbers.show(position: Vector3, value: number, style: any)
	if not Client.Settings.get("DamageNumbers") then
		return
	end
	local amount = math.max(math.floor(value + 0.5), 0)
	if style.Key then
		for _, item in live do
			if item.Key == style.Key and item.Time < 0.4 then
				item.Value += amount
				item.Label.Text = (style.Prefix or "") .. MathUtil.abbreviate(item.Value) .. (style.Suffix or "")
				item.Time = math.min(item.Time, 0.06)
				return
			end
		end
	end
	local item = take()
	if not item then
		return
	end
	item.Key = style.Key
	item.Value = amount
	item.Time = 0
	item.Life = style.Life or 0.9
	item.Big = (style.Size or 30) / 30
	item.Drift = (math.random() - 0.5) * 3.4
	item.Rise = 2.6 + math.random() * 1.4
	item.Anchor.WorldPosition = position + Vector3.new(item.Drift * 0.4, 0.5, (math.random() - 0.5) * 1.5)
	item.Label.Text = (style.Prefix or "") .. (if style.Text then style.Text else MathUtil.abbreviate(amount)) .. (style.Suffix or "")
	item.Label.TextColor3 = style.Color or Color3.new(1, 1, 1)
	item.Label.TextTransparency = 0
	item.Stroke.Transparency = 0.2
end

function Numbers.update(dt: number)
	for index = #live, 1, -1 do
		local item = live[index]
		item.Time += dt
		local alpha = item.Time / item.Life
		if alpha >= 1 then
			item.Gui.Enabled = false
			table.remove(live, index)
			table.insert(free, item)
		else
			-- Pops in oversized, settles, then drifts off
			local pop = if item.Time < 0.09 then 1.7 - item.Time / 0.09 * 0.7 else 1
			item.Scale.Scale = item.Big * pop
			local eased = 1 - (1 - alpha) ^ 2.4
			item.Gui.StudsOffsetWorldSpace = Vector3.new(0, item.Rise * eased, 0)
			local fade = math.clamp((alpha - 0.62) / 0.38, 0, 1)
			item.Label.TextTransparency = fade
			item.Stroke.Transparency = 0.2 + fade * 0.8
		end
	end
end

function Numbers.count(): number
	return #live
end

return Numbers
