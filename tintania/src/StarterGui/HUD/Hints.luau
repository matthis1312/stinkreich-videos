--!nonstrict
--[[
	One strip of paper above the pots: why a splash did not work, and, for beginners, what
	can be done right now. Never more than one thing at a time.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hues = require(ReplicatedStorage.Configurations.Hues)
local UI = require(ReplicatedStorage.Modules.UI)
local Words = require(ReplicatedStorage.Modules.Words)

local C = UI.Theme

return function(root: Frame, trove: any, Client: any): any
	local strip = UI.new("Frame", root, { Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if UI.Compact then -112 else -182), Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = C.Paper, Visible = false })
	UI.corner(strip, 0.5)
	UI.edge(strip)
	UI.pad(strip, 18, 0)
	UI.list(strip, "H", 8)
	local text = UI.text(strip, "", "Strong", { Name = "Text", TextSize = if UI.Compact then 19 else 22 })
	local chips = {}
	for index, base in Hues.Base do
		chips[base] = UI.chip(strip, base, 32, { LayoutOrder = index, Visible = false })
	end

	local rest, current = 0, ""
	local function show(key: string, words: string, seconds: number, wanted: { [string]: boolean }?)
		if current ~= key or not strip.Visible then
			current = key
			text.Text = words
			for base, chip in chips do
				chip.Root.Visible = wanted ~= nil and wanted[base] == true
			end
			strip.Visible = true
			UI.popIn(strip, 0.7)
		end
		rest = seconds
	end

	trove:Connect(Client.Brush.Denied, function(kind: string, base: string, target: any)
		if kind == "Wrong" and target then
			local wanted = {}
			for _, other in Hues.Base do
				wanted[other] = Client.Brush.wants(target, other) > 0
			end
			-- The signs say which colour, so nobody has to read
			show("Wrong" .. target.Id, string.format(Words.get("NeedColor"), ""), 2.4, wanted)
		elseif kind == "Empty" then
			show("Empty" .. base, Words.get("EmptyPot", Words.get(base .. "Pot")), 3)
		elseif kind == "Far" then
			show("Far", Words.get("TooFar"), 1.4)
		end
	end)

	-- What a beginner can do right now: fill a pot, paint something, mix two colours
	local function lesson(target: any, stats: any)
		local pots, base = Client.State.Pots, Client.Brush.Base
		local story = Client.State.get("Story")
		if pots.Red + pots.Yellow + pots.Blue < 1 then
			if story and story.Step <= 3 then
				show("Fill", Words.get("HintFill"), 0.3)
			end
			return
		end
		if not target or not target.Object or target.Far then
			return
		end
		if (stats.Splash or 0) < 6 and Client.Brush.wants(target, base) > 0 and pots[base] > 0 then
			local kind = Client.Device.Kind
			show("Paint", Words.get(if kind == "Touch" then "HintPaintTouch" elseif kind == "Pad" then "HintPaintPad" else "HintPaint"), 0.3)
		elseif (stats.Thing or 0) < 9 and #Hues.parts(target.Object.Hue) > 1 then
			for _, other in Hues.Base do
				if Client.Brush.wants(target, other) > 0 and pots[other] > 0 then
					show("Mix", Words.get("HintMix"), 0.3)
					return
				end
			end
		end
	end

	local glided, fell = 0, 0
	return {
		Update = function(dt: number)
			rest -= dt
			local stats = Client.State.get("Stats") or {}
			local mode = Client.Movement.Mode
			glided += if mode == "Glide" then dt else 0
			fell = if mode == "Air" and Client.Movement.Root and Client.Movement.Root.AssemblyLinearVelocity.Y < -30 then fell + dt else 0
			if rest <= 0 then
				if fell > 0.25 and glided < 2 and (stats.PlayTime or 0) < 3600 then
					show("Glide", Words.get("HintGlide"), 1.2)
				else
					lesson(Client.Brush.Target, stats)
				end
			end
			if strip.Visible and rest <= -0.05 then
				strip.Visible = false
			end
		end,
	}
end
