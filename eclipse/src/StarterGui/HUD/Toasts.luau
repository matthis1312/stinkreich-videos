--!nonstrict
--[[
	Toasts
	Everything the game has to tell in passing. Small things (loot, gold, purchases) slide
	in at the left and pile up; important ones (a new level, a finished quest, a discovery)
	take turns at the top. Both wait while a cinematic plays.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityConfig = require(ReplicatedStorage.Configurations.AbilityConfig)
local AchievementConfig = require(ReplicatedStorage.Configurations.AchievementConfig)
local EchoConfig = require(ReplicatedStorage.Configurations.EchoConfig)
local FormConfig = require(ReplicatedStorage.Configurations.FormConfig)
local ItemConfig = require(ReplicatedStorage.Configurations.ItemConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local Players = game:GetService("Players")
local QuestConfig = require(ReplicatedStorage.Configurations.QuestConfig)
local RarityConfig = require(ReplicatedStorage.Configurations.RarityConfig)
local RegionConfig = require(ReplicatedStorage.Configurations.RegionConfig)
local UI = require(ReplicatedStorage.Modules.UI)
local WorldLayout = require(ReplicatedStorage.Configurations.WorldLayout)

local C = UI.Theme
local offset, scale = UDim2.fromOffset, UDim2.fromScale

local WEAPON_ICONS = { Sword = "Sword", Greatsword = "Greatsword", Daggers = "Daggers", Staff = "Staff", DualBlades = "DualBlades" }

local function iconOf(item: any): string
	if item.Kind == "Weapon" then
		return WEAPON_ICONS[item.WeaponType] or "Sword"
	elseif item.Kind == "Armor" then
		return "Armor"
	elseif item.Kind == "Key" then
		return "Key"
	end
	local icon = item.Visual and item.Visual.Icon
	return if icon and UI.Icons.exists(icon) then icon elseif item.Kind == "Relic" then "Relic" else "Shard"
end

local function find(list: { any }, id: string): any
	for _, entry in list do
		if entry.Id == id then
			return entry
		end
	end
	return nil
end

return function(root: Frame, trove: any, Client: any)
	local State = Client.State

	--------------------------------------------------------------------------------
	-- THE PILE ON THE LEFT
	--------------------------------------------------------------------------------
	local LIMIT = if UI.Compact then 4 else 6
	local pile = UI.frame(root, { Name = "Pile" })
	local function placePile()
		local touch, compact = UI.Touch, UI.Compact
		pile.AnchorPoint = Vector2.new(0, 1)
		pile.Position = if touch then UDim2.new(0, 24, 0.62, 0) elseif compact then UDim2.new(0, 24, 1, -130) else UDim2.new(0, 40, 1, -170)
		pile.Size = offset(460, 300)
	end
	placePile()
	UI.list(pile, "V", 6, "Left", "Bottom")

	local rows: { any } = {}
	local order = 0

	local function drop(row: any)
		local index = table.find(rows, row)
		if index then
			table.remove(rows, index)
			row.Root:Destroy()
		end
	end

	-- key: rows with the same key add up instead of stacking
	local function add(key: string, icon: string, color: Color3, text: string, count: number, format: (string, number) -> string, strong: boolean?)
		for _, row in rows do
			if row.Key == key and row.Age < 4 then
				row.Count += count
				row.Label.Text = format(text, row.Count)
				row.Age = math.min(row.Age, 0.3)
				return
			end
		end
		order += 1
		if #rows >= LIMIT then
			drop(rows[1])
		end
		local holder = UI.frame(pile, { Name = "Row", Size = offset(420, if strong then 46 else 34), LayoutOrder = order })
		local body = UI.new("Frame", holder, { Name = "Body", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = if strong then color:Lerp(C.Ink, 0.55) else C.Ink, BackgroundTransparency = 0.3, Position = offset(-40, 0) })
		UI.fade(body, 0, { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } })
		UI.new("Frame", body, { Name = "Edge", Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = color })
		local inner = UI.frame(body, { Size = scale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
		UI.pad(inner, 14, 0, 46, 0)
		UI.list(inner, "H", 10)
		UI.icon(inner, icon, if strong then 26 else 19, color)
		local label = UI.text(inner, format(text, count), if strong then "Name" else "Strong", { TextColor3 = if strong then color:Lerp(Color3.new(1, 1, 1), 0.3) else C.Text, TextSize = if strong then 26 else 20, LayoutOrder = 1 })
		local row = { Key = key, Root = holder, Body = body, Label = label, Count = count, Age = 0, Fade = UI.fader(body) }
		table.insert(rows, row)
		row.Fade(0)
	end

	local function plain(text: string): string
		return text
	end
	local function times(text: string, count: number): string
		return if count > 1 then `{text}  <font color="#{C.Soft:ToHex()}">×{count}</font>` else text
	end
	local function gained(text: string, count: number): string
		return `+{UI.count(count)} {text}`
	end

	local CUES = { Common = "LootCommon", Uncommon = "LootCommon", Rare = "LootRare", Epic = "LootRare", Legendary = "LootLegendary", Mythic = "LootLegendary" }

	local function loot(rewards: { any })
		local cue: string? = nil
		for _, reward in rewards do
			if reward.Kind == "Gold" then
				add("Gold", "Coin", C.Gold, "Gold", reward.Count, gained)
				cue = cue or "Coins"
			elseif reward.Kind == "Xp" then
				add("Xp", "Spark", C.Corona, "Experience", reward.Count, gained)
			else
				local item = ItemConfig.get(reward.Id)
				if item then
					local rarity = RarityConfig.get(item.Rarity)
					local strong = rarity.Order >= 4 and item.Kind ~= "Material"
					add("Item" .. reward.Id, iconOf(item), rarity.Color, item.Name, reward.Count or 1, times, strong)
					if item.Kind ~= "Material" or not cue then
						cue = CUES[item.Rarity] or cue
					end
				end
			end
		end
		if cue then
			UI.Sound(cue)
		end
	end

	--------------------------------------------------------------------------------
	-- ONE AT A TIME AT THE TOP
	--------------------------------------------------------------------------------
	local queue: { any } = {}
	local current: any = nil

	local function announce(entry: any)
		-- Repeated news replaces what is still waiting
		if entry.Key then
			for index, waiting in queue do
				if waiting.Key == entry.Key then
					queue[index] = entry
					return
				end
			end
		end
		table.insert(queue, entry)
	end

	local function present(entry: any)
		local compact = UI.Compact
		local holder = UI.frame(root, { Name = "Notice", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 78 else 128), Size = offset(if compact then 620 else 760, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.mist(holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = scale(0.5, 0.5), Size = UDim2.new(1, 120, 1, 90) }, 0.62)
		local column = UI.frame(holder, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
		UI.list(column, "V", if compact then 0 else 2, "Center")
		local color = entry.Color or C.Corona
		if entry.Icon and not compact then
			UI.icon(column, entry.Icon, 34, color)
		end
		if entry.Label then
			UI.text(column, entry.Label, "Label", { LayoutOrder = 1, TextColor3 = color, TextSize = 18 })
		end
		UI.text(column, entry.Title, "Heading", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center, TextSize = if compact then 30 else 40 })
		if entry.Text then
			UI.text(column, entry.Text, if entry.Quote then "Quote" else "Body", { LayoutOrder = 3, Size = offset(if compact then 520 else 620, 0), Wrap = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Soft })
		end
		local line = UI.new("Frame", holder, { Name = "Line", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.new(0.6, 0, 0, 1), BackgroundColor3 = color })
		UI.fade(line, 0, { { 0, 1 }, { 0.5, 0.2 }, { 1, 1 } })
		local view = { Root = holder, Age = 0, Seconds = entry.Seconds or 3.4, Fade = UI.fader(holder), Top = if compact then 78 else 128 }
		view.Fade(0)
		if entry.Sound then
			UI.Sound(entry.Sound)
		end
		return view
	end

	--------------------------------------------------------------------------------
	-- WHAT THERE IS TO TELL
	--------------------------------------------------------------------------------
	local kinds: { [string]: (any) -> () } = {}

	function kinds.Ability(news: any)
		local config = AbilityConfig.get(news.Id)
		if config and Client.Interface.Page == "Skills" then
			-- The page already shows it
			UI.Sound("Learn")
		elseif config then
			local school = AbilityConfig.Schools[config.School]
			local new = news.Level <= 1
			announce({ Icon = config.Icon, Color = school.Color, Label = if new then "Ability learned" else `Ability level {news.Level}`, Title = config.Name, Text = if new then nil else config.Perks and config.Perks[news.Level], Sound = "Learn" })
		end
	end
	function kinds.Form(news: any)
		local form = FormConfig.Forms[news.Id]
		if form then
			announce({ Icon = "Eclipse", Color = form.Primary, Label = "Awakening unlocked", Title = form.Name, Text = form.Description, Seconds = 5.5, Sound = "AwakeningReady" })
		end
	end
	function kinds.Title(news: any)
		local title = AchievementConfig.Titles[news.Id]
		if title then
			announce({ Icon = "Crown", Color = title.Color, Label = "Title earned", Title = title.Name, Sound = "Achievement" })
		end
	end
	function kinds.Achievement(news: any)
		local entry = AchievementConfig.Achievements[news.Id]
		if entry then
			announce({ Icon = "Spark", Color = C.Gold, Label = "Achievement", Title = entry.Name, Text = entry.Text, Sound = "Achievement" })
		end
	end
	function kinds.Waystone(news: any)
		local stone = find(WorldLayout.Waystones, news.Id)
		if stone then
			announce({ Icon = "Waystone", Color = C.EnergyBright, Label = "Waystone attuned", Title = stone.Name, Text = "You can travel here from the map at any time.", Sound = "Attune" })
		end
	end
	function kinds.Echo(news: any)
		local echo = EchoConfig.Echoes[news.Id]
		if echo then
			local found = 0
			for _ in State.get("Unlocks.Echoes") or {} do
				found += 1
			end
			announce({ Icon = "Echo", Color = C.Corona, Label = `Echo Fragment  {found} / {EchoConfig.Total}`, Title = echo.Title, Text = echo.Text, Quote = true, Seconds = 7.5, Sound = "Secret" })
		end
	end
	function kinds.Landmark(news: any)
		local place = find(WorldLayout.Landmarks, news.Id)
		if place then
			announce({ Color = RegionConfig.get(place.Region).Color, Label = "Discovered", Title = place.Name, Sound = "Secret" })
		end
	end
	function kinds.Secret(news: any)
		local place = find(WorldLayout.Landmarks, news.Id)
		if place then
			announce({ Icon = "Eye", Color = C.Gold, Label = "A secret place", Title = place.Name, Seconds = 4.5, Sound = "Secret" })
		end
	end
	function kinds.BagFull(news: any)
		local item = ItemConfig.get(news.Id)
		add("BagFull", "Bag", C.Danger, `Your bag is full{if item then `: {item.Name} was turned into gold` else ""}`, 1, plain)
		UI.Sound("Denied")
	end
	function kinds.Info(news: any)
		add("Info" .. news.Text, "Info", C.Soft, news.Text, 1, plain)
		UI.Sound("Notice")
	end
	function kinds.Tempered(news: any)
		local item = ItemConfig.get(news.Id)
		if item then
			add("Tempered" .. news.Id, "Anvil", C.Gold, `{item.Name} +{news.Upgrade}`, 1, plain)
			UI.Sound("Forge")
		end
	end
	function kinds.Salvaged(news: any)
		add("Salvaged", "Ingot", C.Gold, `Salvaged {news.Count}: +{UI.count(news.Gold)} gold, +{news.Shards} shards`, 1, plain)
		UI.Sound("Forge")
	end
	function kinds.Bought(news: any)
		local item = ItemConfig.get(news.Id)
		if item then
			add("Bought" .. news.Id, iconOf(item), RarityConfig.get(item.Rarity).Color, item.Name, 1, times)
			UI.Sound("Coins")
		end
	end
	function kinds.Invite(news: any)
		announce({ Icon = "Party", Color = C.Good, Label = "Party", Title = `{UI.escape(news.Name)} invites you`, Text = "Open the party page to answer.", Seconds = 6, Sound = "Notice", Still = function(): boolean
			-- Answered in the meantime, or no longer standing
			for _, invite in Client.Interface.Invites do
				if invite.UserId == news.UserId then
					return true
				end
			end
			return false
		end })
	end

	local function tell(news: any)
		local handler = type(news) == "table" and kinds[news.Kind]
		if handler then
			handler(news)
		end
	end

	trove:Add(Net.on("Notify", tell))
	trove:Add(Client.Interface.Toast:Connect(tell))
	trove:Add(Net.on("Loot", loot))
	trove:Add(Net.on("LevelUp", function(player: Player, level: number)
		if player == Players.LocalPlayer then
			announce({ Key = "Level", Icon = "Eclipse", Color = C.Gold, Label = "Level up", Title = `Level {level}`, Text = "New points wait on your character and ability pages.", Seconds = 4, Sound = "LevelUp" })
		end
	end))
	trove:Add(Net.on("QuestEvent", function(kind: string, id: string)
		local quest = QuestConfig.get(id)
		if not quest then
			return
		end
		local color = if quest.Type == "Main" then C.Gold else C.Corona
		if kind == "Started" then
			announce({ Color = color, Label = if quest.Type == "Main" then "The story continues" else "New quest", Title = quest.Name, Sound = "QuestNew" })
		elseif kind == "Completed" then
			announce({ Icon = "Check", Color = color, Label = "Quest complete", Title = quest.Name, Seconds = 4, Sound = "QuestDone" })
		elseif kind == "Progress" or kind == "Ready" then
			UI.Sound("QuestStep")
		end
	end))

	return {
		Tell = tell,
		Loot = loot,
		Rebuild = placePile,
		Waiting = function(): number
			return #queue
		end,
		Update = function(dt: number)
			local hidden = Client.Cinematics.Playing ~= nil or Client.Interface.Title
			-- Pages are for reading; news waits until they are closed
			local reading = Client.Interface.Page ~= nil
			pile.Visible = not hidden
			if current then
				current.Root.Visible = not hidden and not reading
			end
			if hidden then
				return
			end
			for index = #rows, 1, -1 do
				local row = rows[index]
				row.Age += dt
				if row.Age > 5.2 then
					drop(row)
				elseif row.Age < 0.4 then
					local t = math.min(row.Age / 0.3, 1)
					t = 1 - (1 - t) ^ 3
					row.Body.Position = offset(-40 * (1 - t), 0)
					row.Fade(t)
				elseif row.Age > 4.6 then
					row.Fade(math.clamp((5.2 - row.Age) / 0.6, 0, 1))
				end
			end
			if reading then
				return
			end
			if current then
				current.Age += dt
				local age, long = current.Age, current.Seconds
				-- Something else is waiting: be brief
				if #queue > 0 then
					long = math.min(long, math.max(2, long * 0.6))
				end
				if age >= long + 0.45 then
					current.Root:Destroy()
					current = nil
				elseif age < 0.45 then
					local t = 1 - (1 - age / 0.45) ^ 3
					current.Fade(t)
					current.Root.Position = UDim2.new(0.5, 0, 0, current.Top - 16 * (1 - t))
				elseif age > long then
					current.Fade(math.clamp(1 - (age - long) / 0.45, 0, 1))
				end
			elseif #queue > 0 and not Client.Interface.Dialogue and not (Client.Interface.Views.Cards and Client.Interface.Views.Cards.Current()) then
				local entry = table.remove(queue, 1)
				if not entry.Still or entry.Still() then
					current = present(entry)
				end
			end
		end,
	}
end
