--!strict
-- The Emperor God event's screen beyond the fight (docs/EMPEROR_GOD.md, "Doom Tokens"): its tab row with the
-- Doom Tokens at the right, and the QUESTS, TOKEN SHOP, CRYSTALS and token pack pages. RaidsMenu draws the FIGHT
-- tab and says which page shows. A page is built once and then only updated, so the game's many updates never
-- interrupt a tap or an opening. The server decides everything (Server/Events/DoomService); the packs for Robux
-- are ShopMenu's.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local EventClock = require(ReplicatedStorage.Features.Events.EventClock)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Chrome = require(script.Parent.RaidChrome)
local CrystalScene = require(script.Parent.CrystalScene)

type View = PlayerDataTypes.PlayerView
type DoomView = PlayerDataTypes.DoomView

export type Callbacks = {
	-- The player wants this page (one of PAGES' ids, or FIGHT).
	go: (page: string) -> (),
	buyPack: (packId: string) -> (),
	-- Robux prices: a pack's, and the skin's own in the shop (nil while it isn't sold there).
	packPrice: (pack: DoomTokens.Pack) -> number,
	skinPrice: () -> number?,
	-- Whether paid random items are closed to this player (Roblox's rules).
	restricted: () -> boolean,
}

export type Pages = {
	-- Shows the tab row, and the page (FIGHT: only the row, the caller draws the rest).
	show: (page: string, view: View) -> (),
	hide: () -> (),
	update: (view: View) -> (),
	step: (dt: number) -> (),
	toast: (text: string, good: boolean) -> (),
	-- Closes an opening that's up. Returns whether there was one.
	closeScene: () -> boolean,
}

-- What a page is made of: what the player's numbers change, what the clock does (twice a second) and what moves.
type Page = { frame: Frame, set: (view: View, doom: DoomView) -> (), clock: () -> (), step: ((dt: number) -> ())? }

local C = Theme.COLORS
local at = UDim2.fromScale
local CENTER = Vector2.new(0.5, 0.5)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local commas = Theme.withCommas
local GREEN_LIGHT = Color3.fromRGB(150, 255, 178)
-- Seconds without an answer before a button may ask again.
local PATIENCE = 4

local DoomPages = {}

DoomPages.FIGHT = "Boss"
-- The ids RaidsMenu has for them, with the titles over the window.
DoomPages.PAGES = {
	DoomQuests = "DAILY QUESTS",
	DoomShop = "TOKEN SHOP",
	DoomCrystals = "DOOM CRYSTALS",
	DoomPacks = "GET DOOM TOKENS",
} :: { [string]: string }
local TABS = {
	{ page = DoomPages.FIGHT, label = "FIGHT" },
	{ page = "DoomQuests", label = "QUESTS" },
	{ page = "DoomShop", label = "TOKEN SHOP" },
	{ page = "DoomCrystals", label = "CRYSTALS" },
}
local QUESTS_TAB = 2
-- How much of the window the row takes from the top, for the caller's own page too.
DoomPages.ROW = 0.118

local PALETTES = MoreKit.PALETTES

-- The view's event part as it stands today: the server only sends a new one when something happens, so past
-- midnight the day's part is an old one, and nothing of it counts.
local function today(doom: DoomView): DoomView
	local day = RewardsConfig.dayOf(workspace:GetServerTimeNow())
	if day <= doom.day then
		return doom
	end
	local fresh = table.clone(doom)
	fresh.day, fresh.won, fresh.claimable = day, 0, 0
	fresh.progress, fresh.claimed, fresh.stock = {}, {}, {}
	return fresh
end
DoomPages.today = today

-- Tokens his wins still pay today, and what they've paid.
function DoomPages.winsToday(doom: DoomView): string
	return `{commas(today(doom).won)} / {commas(DoomTokens.WIN_CAP)}`
end

local function text(
	parent: Instance,
	name: string,
	content: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number,
	align: Enum.TextXAlignment?,
	stroke: number?
): TextLabel
	return Theme.text(name, content, color, at(x, y), at(w, h), parent, {
		align = align,
		strokeThickness = stroke or 1.6,
		zIndex = z,
	})
end

-- A square picture around (x, y), `h` of its parent's height.
local function icon(parent: Instance, name: string, image: string, x: number, y: number, h: number, z: number)
	local made = Theme.icon(name, image, at(x, y), at(h, h), parent, false)
	made.AnchorPoint = CENTER
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ZIndex = z
	return made
end

local function duration(seconds: number): string
	return MoreKit.duration(math.max(0, seconds))
end

local function setButton(button: Theme.ArcadeButton, label: string, palette: Theme.ButtonPalette)
	button.setText(label)
	button.setPalette(palette)
end

-- What to know about one more copy of the skin: it goes into the BAG sealed.
local function skinLine(view: View?): string
	local problem = if view then Skins.useProblem(DoomTokens.SKIN, view.skins, view.heroes) else nil
	return if problem == "Owned"
		then "YOU HAVE THIS SKIN: THIS ONE IS FOR TRADING"
		elseif problem == "Hero" then "IT WAITS IN YOUR BAG FOR DR DEMISE"
		else "IT'S IN YOUR BAG: USE IT OR TRADE IT"
end

-- Whether the TOKEN SHOP's skin was bought in this event.
local function skinBought(doom: DoomView): boolean
	local item = DoomTokens.item("Skin") :: DoomTokens.Item
	return (doom.bought[item.id] or 0) >= item.limit
end

-- A button with a Doom Token on it, for what costs some.
local function costButton(parent: Instance, name: string, x: number, y: number, w: number, h: number, z: number)
	return Theme.arcadeButton({
		name = name,
		text = "",
		position = at(x, y),
		size = at(w, h),
		parent = parent,
		palette = PALETTES.Green,
		icon = Icons.Doom.Token,
		zIndex = z,
	})
end

-- The event's hall in a gold frame, for the skin and the crystal to stand in.
local function stage(parent: Instance, name: string, x: number, y: number, w: number, h: number, shade: Color3): Frame
	local body = Chrome.armorFrame({
		parent = parent,
		name = name,
		position = at(x, y),
		size = at(w, h),
		sliceId = Chrome.bossFrameId(DoomTokens.BOSS),
		sliceScale = 0.85,
		insetPixels = 9,
		zIndex = 5,
		overlayZ = 14,
	}).stage
	local map = Theme.icon("Map", SpriteSheets.backgrounds.EmperorGodMap.image, at(0, 0), at(1, 1), body, false)
	map.ScaleType = Enum.ScaleType.Crop
	map.ImageColor3 = shade
	map.ZIndex = 6
	local dark = MoreKit.frame("Fade", at(0, 0.5), at(1, 0.5), body, 7)
	dark.BackgroundTransparency = 0
	dark.BackgroundColor3 = C.Track
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 0.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	fade.Parent = dark
	return body
end

function DoomPages.create(content: Frame, callbacks: Callbacks): Pages
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Doom") :: RemoteEvent

	local row = MoreKit.frame("DoomRow", at(0, 0), at(1, 1), content, 7)
	row.Visible = false
	local body = MoreKit.frame("DoomBody", at(0, DoomPages.ROW), at(1, 1 - DoomPages.ROW), content, 5)
	body.Visible = false

	local view: View? = nil
	local shown = DoomPages.FIGHT
	local built: { [string]: Page } = {}
	local scene: CrystalScene.Scene? = nil
	-- When the server was asked for something it hasn't answered yet.
	local asked = -math.huge
	local rainbows: { UIGradient } = {}
	local elapsed, waited = 0, 0

	-- Under the tabs, away from the buttons that are tapped again and again.
	local function toast(message: string, good: boolean)
		local old = content:FindFirstChild("DoomToast")
		if old then
			old:Destroy()
		end
		local panels = Icons.Slices.Panels
		local plate, outer = Chrome.alertPlate(
			content,
			"DoomToast",
			0.16,
			0.108,
			0.68,
			0.115,
			if good then panels.Gold else panels.Crimson,
			60
		)
		text(plate, "Text", message, 0.03, 0.1, 0.94, 0.8, if good then C.GoldLight else C.White, 62, nil, 2)
		task.delay(2.4, outer.Destroy, outer)
	end

	local function ask(verb: string, value: any?)
		if os.clock() - asked < PATIENCE then
			return
		end
		asked = os.clock()
		remote:FireServer(verb, value)
	end

	-- What it costs is short: says so and shows the packs.
	local function afford(cost: number): boolean
		local doom = if view then view.doom else nil
		if doom == nil then
			return false
		elseif doom.tokens < cost then
			SoundPlayer.play("ui_error")
			callbacks.go("DoomPacks")
			toast(`YOU NEED {commas(cost - doom.tokens)} MORE DOOM TOKENS`, false)
			return false
		end
		return true
	end

	-- =====================================================================
	-- THE TAB ROW
	-- =====================================================================
	local labels = {}
	for _, tab in TABS do
		table.insert(labels, tab.label)
	end
	local tabs = MoreKit.tabBar(row, labels, at(0.008, 0.006), at(0.7, 0.1), function(index: number)
		SoundPlayer.play("ui_tab")
		callbacks.go(TABS[index].page)
	end)
	local purse = Chrome.plaque(row, "Purse", 0.72, 0.006, 0.236, 0.1, 8, C.Emerald)
	icon(purse, "Token", Icons.Doom.Token, 0.17, 0.5, 0.86, 10)
	local balance = text(purse, "Tokens", "0", 0.3, 0.14, 0.44, 0.72, GREEN_LIGHT, 10, LEFT, 2)
	local plus = MoreKit.button("Plus", "+", at(0.78, 0.07), at(0.2, 0.86), purse, "Green", 10)
	-- The whole pill leads to the packs.
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = at(1, 1)
	tap.ZIndex = 9
	tap.Parent = purse
	local function packs()
		SoundPlayer.play("ui_click")
		callbacks.go("DoomPacks")
	end
	plus.root.Activated:Connect(packs)
	tap.Activated:Connect(packs)

	-- =====================================================================
	-- QUESTS
	-- =====================================================================
	local function questsPage(frame: Frame): Page
		-- Left: what the day has paid, and how far the skin is.
		local side = Chrome.plate(frame, "Day", 0.008, 0.01, 0.3, 0.97, 5)
		text(side, "Head", "TODAY", 0.04, 0.012, 0.92, 0.085, C.GoldLight, 7, LEFT, 2)
		local clock = text(side, "Resets", "", 0.04, 0.105, 0.92, 0.055, C.Muted, 7, LEFT, 1.3)
		local function part(name: string, title: string, y: number)
			text(side, `{name}Head`, title, 0.04, y, 0.6, 0.06, C.OffWhite, 7, LEFT, 1.4)
			icon(side, `{name}Token`, Icons.Doom.Token, 0.93, y + 0.03, 0.07, 8)
			return Theme.meter({
				name = name,
				position = at(0.04, y + 0.07),
				size = at(0.92, 0.075),
				parent = side,
				fillLight = C.EmeraldLight,
				fillMain = C.EmeraldDeep,
				text = "",
				zIndex = 7,
			})
		end
		local quests = part("Quests", "QUESTS", 0.185)
		local wins = part("Wins", "BOSS WINS", 0.355)

		local goal = Chrome.tray(side, "Goal", 0.02, 0.535, 0.96, 0.455, 6)
		icon(goal, "Skin", CrystalScene.icon({ skin = DoomTokens.SKIN }), 0.19, 0.36, 0.5, 8)
		text(goal, "Head", "EMPEROR GOD", 0.42, 0.07, 0.55, 0.19, C.GoldLight, 8, LEFT, 1.6)
		text(goal, "Kind", "SKIN", 0.42, 0.265, 0.55, 0.13, C.GoldLight, 8, LEFT, 1.6)
		local togo = text(goal, "ToGo", "", 0.42, 0.47, 0.55, 0.16, C.OffWhite, 8, LEFT, 1.3)
		local skin = Theme.meter({
			name = "SkinMeter",
			position = at(0.05, 0.7),
			size = at(0.9, 0.19),
			parent = goal,
			fillLight = C.GoldLight,
			fillMain = C.GoldDeep,
			text = "",
			zIndex = 8,
		})

		-- Right: the day's five, and the bonus for all of them.
		local list = MoreKit.frame("List", at(0.32, 0.01), at(0.672, 0.97), frame, 5)
		local day = 0
		local lines: { { quest: DoomTokens.Quest, set: (progress: number, claimed: boolean) -> () } } = {}

		local function line(quest: DoomTokens.Quest, index: number)
			local card, stroke = MoreKit.card(`Quest{index}`, at(0, (index - 1) * 0.162), at(1, 0.15), list, 6)
			icon(card, "Icon", MoreKit.MEASURE_ICONS[quest.stat] or Icons.Boss, 0.045, 0.5, 0.72, 8)
			text(card, "Text", quest.text, 0.095, 0.1, 0.48, 0.4, C.White, 8, LEFT)
			local meter = Theme.meter({
				name = "Meter",
				position = at(0.095, 0.57),
				size = at(0.46, 0.3),
				parent = card,
				fillLight = C.CyanLight,
				fillMain = C.CobaltDeep,
				text = "",
				zIndex = 8,
			})
			icon(card, "Token", Icons.Doom.Token, 0.625, 0.5, 0.74, 8)
			text(card, "Pay", `+{quest.tokens}`, 0.665, 0.22, 0.12, 0.56, GREEN_LIGHT, 8, LEFT, 1.8)
			local claim = MoreKit.button("Claim", "CLAIM", at(0.8, 0.12), at(0.185, 0.76), card, "Green", 9)
			claim.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				ask("Claim", quest.id)
			end)
			local check = icon(card, "Check", Icons.Check, 0.89, 0.5, 0.66, 9)
			local percent = text(card, "Percent", "", 0.8, 0.26, 0.185, 0.48, C.Muted, 9, nil, 1.4)
			table.insert(lines, {
				quest = quest,
				set = function(progress: number, claimed: boolean)
					local done = progress >= quest.goal
					meter.setValue(progress / quest.goal)
					if meter.label then
						meter.label.Text = `{commas(progress)} / {commas(quest.goal)}`
					end
					meter.setFillColor(
						if done then C.EmeraldLight else C.CyanLight,
						if done then C.EmeraldDeep else C.CobaltDeep
					)
					claim.root.Visible = done and not claimed
					check.Visible = claimed
					percent.Visible = not done
					percent.Text = `{math.floor(progress / quest.goal * 100)}%`
					stroke.Color = if done and not claimed then C.Gold else C.Steel
					MoreKit.trim(card, done and not claimed, if claimed then C.EmeraldLight else nil)
					card.BackgroundTransparency = if claimed then 0.35 else 0
				end,
			})
		end

		local bonus = Chrome.alertPlate(frame, "Bonus", 0.32, 0.802, 0.672, 0.178, Icons.Slices.Panels.Gold, 6)
		text(bonus, "Text", "FINISH ALL FIVE", 0.02, 0.08, 0.5, 0.42, C.GoldLight, 8, LEFT, 2)
		local pips: { Frame } = {}
		for index = 1, 5 do
			local pip = MoreKit.frame(`Pip{index}`, at(0.022 + (index - 1) * 0.097, 0.62), at(0.085, 0.26), bonus, 8)
			pip.BackgroundTransparency = 0
			Theme.stroke(pip, C.Ink, 1.6)
			table.insert(pips, pip)
		end
		icon(bonus, "Token", Icons.Doom.Token, 0.6, 0.5, 0.72, 8)
		text(bonus, "Pay", `+{DoomTokens.QUEST_BONUS}`, 0.65, 0.2, 0.14, 0.6, GREEN_LIGHT, 8, LEFT, 2)
		local all = MoreKit.button("ClaimAll", "CLAIM ALL", at(0.792, 0.04), at(0.2, 0.92), bonus, "Green", 9)
		all.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			ask("Claim")
		end)
		local allDone = icon(bonus, "Check", Icons.Check, 0.892, 0.5, 0.86, 9)

		return {
			frame = frame,
			set = function(current: View, doom: DoomView)
				if doom.day ~= day then
					day = doom.day
					list:ClearAllChildren()
					table.clear(lines)
					for index, quest in DoomTokens.questsForDay(day) do
						line(quest, index)
					end
				end
				local claimed, paid = 0, 0
				for index, entry in lines do
					local got = doom.claimed[entry.quest.id] == true
					entry.set(doom.progress[entry.quest.id] or 0, got)
					if got then
						claimed += 1
						paid += entry.quest.tokens
					end
					pips[index].BackgroundColor3 = if got then C.Emerald else C.Track
				end
				local finished = claimed == #lines
				if finished then
					paid += DoomTokens.QUEST_BONUS
				end
				all.root.Visible = not finished
				all.setPalette(if doom.claimable > 0 then PALETTES.Green else PALETTES.Slate)
				allDone.Visible = finished
				quests.setValue(paid / DoomTokens.QUEST_DAY)
				wins.setValue(doom.won / DoomTokens.WIN_CAP)
				if quests.label and wins.label then
					quests.label.Text = `{commas(paid)} / {commas(DoomTokens.QUEST_DAY)}`
					wins.label.Text = `{commas(doom.won)} / {commas(DoomTokens.WIN_CAP)}`
				end
				local item = DoomTokens.item("Skin") :: DoomTokens.Item
				local bought = skinBought(doom)
				skin.setValue(if bought then 1 else doom.tokens / item.cost)
				if skin.label then
					skin.label.Text = if bought then "BOUGHT" else `{commas(doom.tokens)} / {commas(item.cost)}`
				end
				togo.Text = if bought
					then "IT WENT TO YOUR BAG"
					elseif doom.tokens >= item.cost then "READY TO BUY!"
					else `{commas(item.cost - doom.tokens)} TO GO`
			end,
			clock = function()
				clock.Text = `NEW QUESTS IN {duration(DoomTokens.resets())}`
			end,
		}
	end

	-- =====================================================================
	-- TOKEN SHOP
	-- =====================================================================
	local function shopPage(frame: Frame): Page
		local item = DoomTokens.item("Skin") :: DoomTokens.Item
		local arena = stage(frame, "Skin", 0.008, 0.01, 0.326, 0.97, Color3.fromRGB(226, 208, 176))
		local rays = icon(arena, "Rays", Icons.Pets.Sunburst, 0.5, 0.42, 0.94, 7)
		rays.ImageColor3 = C.Gold
		rays.ImageTransparency = 0.55
		local sprite =
			IdleSprite.make("Hero", arena, at(0.5, 0.445), at(1.1, 0.54), 8, false, 0.012, 2.1, 0, C.GoldLight)
		IdleSprite.setHero(sprite, DoomTokens.SKIN)
		local name = text(arena, "Name", "EMPEROR GOD", 0.05, 0.03, 0.9, 0.105, C.White, 10, nil, 2.4)
		table.insert(rainbows, Rainbow.paint(name))
		local stronger = `SKIN  •  {math.round(SkinDefinitions[DoomTokens.SKIN].bonus * 100)}% STRONGER`
		text(arena, "What", stronger, 0.06, 0.135, 0.88, 0.055, C.OffWhite, 10, nil, 1.5)
		local note = text(arena, "Note", "", 0.05, 0.682, 0.9, 0.055, C.GoldLight, 10, nil, 1.6)
		local meter = Theme.meter({
			name = "Meter",
			position = at(0.06, 0.745),
			size = at(0.88, 0.075),
			parent = arena,
			fillLight = C.GoldLight,
			fillMain = C.GoldDeep,
			text = "",
			zIndex = 10,
		})
		local buySkin = costButton(arena, "Buy", 0.06, 0.84, 0.88, 0.135, 10)
		buySkin.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			if view and view.doom and skinBought(view.doom) then
				toast("YOU BOUGHT IT ALREADY: LOOK IN YOUR BAG", false)
			elseif afford(item.cost) then
				ask("Buy", item.id)
			end
		end)

		text(frame, "Head", "SPEND DOOM TOKENS", 0.35, 0.01, 0.3, 0.07, C.GoldLight, 7, LEFT, 1.8)
		local clock = text(frame, "Resets", "", 0.66, 0.016, 0.332, 0.058, C.Muted, 7, RIGHT, 1.3)

		-- Two rows of four: what's sold for the whole event and the way to the crystals, over the day's.
		local w, h = 0.1534, 0.436
		local cards: { (doom: DoomView) -> () } = {}
		local places = { [true] = 0, [false] = 0 }
		local function place(daily: boolean): (number, number)
			places[daily] += 1
			return 0.35 + (places[daily] - 1) * (w + 0.0095), if daily then 0.095 + h + 0.013 else 0.095
		end
		for _, entry in DoomTokens.SHOP do
			if entry.prize.skin then
				continue
			end
			local x, y = place(entry.daily)
			local tile = Chrome.rarityTile(frame, entry.id, x, y, w, h, 6, if entry.daily then "Rare" else "Mythic")
			-- A long name takes two lines instead of getting tiny.
			local long = #entry.name > 13 and entry.about == nil
			text(tile.plate, "Name", entry.name, 0.05, 0.035, 0.9, if long then 0.19 else 0.14, C.White, 10, nil, 1.7)
			local about =
				text(tile.plate, "About", entry.about or "", 0.03, 0.165, 0.94, 0.1, C.GoldLight, 10, nil, 1.3)
			local iconY = if entry.about then 0.415 elseif long then 0.395 else 0.37
			local iconH = if entry.about or long then 0.31 else 0.36
			icon(tile.plate, "Icon", CrystalScene.icon(entry.prize), 0.5, iconY, iconH, 10)
			local left = text(tile.plate, "Left", "", 0.05, 0.575, 0.9, 0.1, C.OffWhite, 10, nil, 1.4)
			local buy = costButton(tile.plate, "Buy", 0.06, 0.705, 0.88, 0.26, 10)
			local stock = entry.limit
			local function shut(): boolean
				return DoomTokens.paidRandom(entry.id) and callbacks.restricted()
			end
			buy.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				if shut() then
					toast("NOT AVAILABLE IN YOUR REGION", false)
				elseif stock > 0 and afford(entry.cost) then
					ask("Buy", entry.id)
				end
			end)
			table.insert(cards, function(doom: DoomView)
				stock = entry.limit - ((if entry.daily then doom.stock else doom.bought)[entry.id] or 0)
				local closed = shut()
				-- Tickets keep until the arena opens; whoever buys one before then is told.
				if entry.prize.arenaTickets then
					local open = ArenaRules.clock(workspace:GetServerTimeNow()).open
					about.Text = if open then entry.about or "" else "OPENS SOON"
				end
				left.Text = if closed
					then "NOT IN YOUR REGION"
					elseif stock <= 0 then (if entry.daily then "BACK TOMORROW" else "ALL BOUGHT")
					elseif entry.daily then `{stock} LEFT TODAY`
					else `{stock} LEFT`
				local open = stock > 0 and not closed
				buy.setIcon(if open then Icons.Doom.Token else "")
				setButton(
					buy,
					if open then commas(entry.cost) elseif closed then "CLOSED" else "SOLD OUT",
					if open and doom.tokens >= entry.cost then PALETTES.Green else PALETTES.Slate
				)
			end)
		end
		local x, y = place(false)
		local tile = Chrome.rarityTile(frame, "Crystals", x, y, w, h, 6, "Legendary")
		text(tile.plate, "Name", "DOOM CRYSTALS", 0.05, 0.035, 0.9, 0.14, C.White, 10, nil, 1.7)
		icon(tile.plate, "Icon", Icons.Doom.Crystal[1], 0.5, 0.4, 0.46, 10)
		local look = MoreKit.button("Look", "OPEN", at(0.06, 0.705), at(0.88, 0.26), tile.plate, "Gold", 10)
		look.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			callbacks.go("DoomCrystals")
		end)

		return {
			frame = frame,
			set = function(current: View, doom: DoomView)
				local bought = skinBought(doom)
				meter.setValue(if bought then 1 else doom.tokens / item.cost)
				if meter.label then
					meter.label.Text = `{commas(doom.tokens)} / {commas(item.cost)}`
				end
				meter.track.Visible = not bought
				local problem = Skins.useProblem(DoomTokens.SKIN, current.skins, current.heroes)
				note.Text = if bought
					then "IT WENT TO YOUR BAG"
					elseif problem == "Owned" then "YOU HAVE IT: ONE MORE IS FOR TRADING"
					elseif problem == "Hero" then "YOU NEED DR DEMISE TO WEAR IT"
					else "GOES IN YOUR BAG: USE IT OR TRADE IT"
				buySkin.setIcon(if bought then "" else Icons.Doom.Token)
				setButton(
					buySkin,
					if bought then "BOUGHT" else commas(item.cost),
					if bought or doom.tokens < item.cost then PALETTES.Slate else PALETTES.Green
				)
				for _, set in cards do
					set(doom)
				end
			end,
			clock = function()
				clock.Text = `NEW STOCK IN {duration(DoomTokens.resets())}`
			end,
			step = function()
				IdleSprite.tick(sprite, elapsed)
				rays.Rotation = elapsed * 12 % 360
			end,
		}
	end

	-- =====================================================================
	-- CRYSTALS
	-- =====================================================================
	local function openCrystals(count: number)
		if callbacks.restricted() then
			SoundPlayer.play("ui_error")
			toast("NOT AVAILABLE IN YOUR REGION", false)
		elseif afford(DoomTokens.CRYSTAL_COST * count) then
			ask("Open", count)
		end
	end

	local function crystalsPage(frame: Frame): Page
		-- The opening's pictures load before the first one is opened.
		task.spawn(function()
			local labels = {}
			for _, list in { Icons.Doom.Crystal, Icons.Doom.Shards } do
				for _, image in list do
					local label = Instance.new("ImageLabel")
					label.Image = image
					table.insert(labels, label)
				end
			end
			ContentProvider:PreloadAsync(labels)
			for _, label in labels do
				label:Destroy()
			end
		end)
		local arena = stage(frame, "Crystal", 0.008, 0.01, 0.43, 0.97, Color3.fromRGB(120, 168, 146))
		local halo = icon(arena, "Glow", "rbxasset://textures/glow.png", 0.5, 0.42, 1.2, 7)
		halo.ResampleMode = Enum.ResamplerMode.Default
		halo.ImageColor3 = C.Emerald
		local rays = icon(arena, "Rays", Icons.Pets.Sunburst, 0.5, 0.42, 0.9, 7)
		rays.ImageColor3 = GREEN_LIGHT
		rays.ImageTransparency = 0.68
		local crystal = icon(arena, "Crystal", Icons.Doom.Crystal[1], 0.5, 0.42, 0.62, 9)
		text(arena, "Head", "DOOM CRYSTAL", 0.1, 0.025, 0.8, 0.085, GREEN_LIGHT, 10, nil, 2.2)
		local opened = text(arena, "Opened", "", 0.1, 0.745, 0.8, 0.05, C.Muted, 10, nil, 1.3)
		local buttons: { { button: Theme.ArcadeButton, cost: number } } = {}
		for index, count in { 1, DoomTokens.CRYSTAL_MANY } do
			local cost = DoomTokens.CRYSTAL_COST * count
			local button = costButton(arena, `Open{count}`, 0.04 + (index - 1) * 0.47, 0.805, 0.45, 0.165, 10)
			-- How many, over what they cost.
			button.label.Position, button.label.Size = at(0.36, 0.44), at(0.58, 0.36)
			text(button.face, "Count", `OPEN {count}`, 0.36, 0.1, 0.58, 0.33, C.White, 4, nil, 1.8)
			button.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				openCrystals(count)
			end)
			table.insert(buttons, { button = button, cost = cost })
		end
		local closed =
			text(arena, "Closed", "NOT AVAILABLE IN YOUR REGION", 0.06, 0.84, 0.88, 0.1, C.White, 11, nil, 1.8)

		-- What can be in it, always on the screen with its chance.
		local odds = Chrome.plate(frame, "Odds", 0.449, 0.01, 0.543, 0.97, 5)
		text(odds, "Head", "WHAT'S INSIDE", 0.015, 0.005, 0.6, 0.07, C.GoldLight, 7, LEFT, 1.8)
		text(odds, "Chance", "CHANCE", 0.72, 0.012, 0.265, 0.056, C.Muted, 7, RIGHT, 1.3)
		-- The skin over the whole width, and the rest two by two under it.
		local step = 0.845 / (1 + math.ceil((#DoomTokens.CRYSTALS - 1) / 2))
		for index, entry in DoomTokens.CRYSTALS do
			local rarity = CrystalScene.rarity(entry)
			local color = C.Rarity[rarity] or C.Steel
			local light = color:Lerp(C.White, 0.4)
			local first = index == 1
			local x, y = if index % 2 == 1 and not first then 0.505 else 0.005, 0.082 + index // 2 * step
			local line = Chrome.tray(odds, `Prize{index}`, x, y, if first then 0.99 else 0.49, step * 0.93, 6, color)
			icon(line, "Icon", CrystalScene.icon(entry.prize), if first then 0.075 else 0.13, 0.5, 0.86, 8)
			local chance = DoomTokens.percent(entry.chance)
			local label, value
			if first then
				label = text(line, "Name", entry.name, 0.15, 0.16, 0.58, 0.68, light, 8, LEFT, 1.4)
				value = text(line, "Chance", chance, 0.74, 0.16, 0.235, 0.68, C.White, 8, RIGHT, 1.4)
			else
				label = text(line, "Name", entry.name, 0.225, 0.08, 0.47, 0.78, light, 8, LEFT, 1.4)
				value = text(line, "Chance", chance, 0.7, 0.2, 0.275, 0.54, C.White, 8, RIGHT, 1.4)
			end
			if entry.prize.skin then
				table.insert(rainbows, Rainbow.paint(label))
				table.insert(rainbows, Rainbow.paint(value))
				label.TextColor3 = C.White
			end
		end
		local sealed = "THE SKIN GOES IN YOUR BAG: USE IT OR TRADE IT"
		text(odds, "Sealed", sealed, 0.015, 0.94, 0.97, 0.052, C.Muted, 7, nil, 1.2)

		return {
			frame = frame,
			set = function(_, doom: DoomView)
				local shut = callbacks.restricted()
				closed.Visible = shut
				for _, entry in buttons do
					entry.button.root.Visible = not shut
					setButton(
						entry.button,
						commas(entry.cost),
						if doom.tokens >= entry.cost then PALETTES.Green else PALETTES.Slate
					)
				end
				opened.Text = if doom.opened > 0 then `YOU OPENED {commas(doom.opened)}` else ""
			end,
			clock = function() end,
			step = function()
				crystal.Position = at(0.5, 0.42 + 0.014 * math.sin(elapsed * 1.9))
				halo.ImageTransparency = 0.45 + 0.14 * math.sin(elapsed * 2.3)
				rays.Rotation = elapsed * 9 % 360
			end,
		}
	end

	-- =====================================================================
	-- THE PACKS
	-- =====================================================================
	local function packsPage(frame: Frame): Page
		local buttons: { { button: Theme.ArcadeButton, pack: DoomTokens.Pack } } = {}
		local count = #DoomTokens.PACKS
		local w = (0.984 - 0.014 * (count - 1)) / count
		for index, pack in DoomTokens.PACKS do
			local rarity = ({ "Rare", "Epic", "Legendary", "Mythic" })[index] or "Mythic"
			local x = 0.008 + (index - 1) * (w + 0.014)
			local plate = Chrome.rarityTile(frame, pack.id, x, 0.03, w, 0.8, 6, rarity).plate
			text(plate, "Name", pack.name, 0.05, 0.03, 0.9, 0.09, C.White, 10, nil, 1.7)
			local pile = Theme.icon("Pile", Icons.Doom.Packs[pack.id], at(0.04, 0.17), at(0.92, 0.33), plate, false)
			pile.ZIndex = 10
			text(plate, "Tokens", commas(pack.tokens), 0.05, 0.525, 0.9, 0.13, GREEN_LIGHT, 10, nil, 2.4)
			text(plate, "What", "DOOM TOKENS", 0.1, 0.66, 0.8, 0.06, C.OffWhite, 10, nil, 1.4)
			if pack.tag then
				local tag = Chrome.slicePill(plate, "Tag", 0.14, 0.13, 0.72, 0.085, 12, Icons.Slices.Buttons.Crimson)
				text(tag, "Text", pack.tag, 0.08, 0.1, 0.84, 0.66, C.White, 13, nil, 1.5)
			end
			local buy = MoreKit.button("Buy", "", at(0.06, 0.765), at(0.88, 0.195), plate, "Gold", 10)
			buy.root.Activated:Connect(function()
				SoundPlayer.play("ui_click")
				if pack.productId == 0 then
					toast("THIS ISN'T ON SALE YET", false)
				else
					callbacks.buyPack(pack.id)
				end
			end)
			table.insert(buttons, { button = buy, pack = pack })
		end
		-- Said before anyone pays: when they run out, and what the skin costs on its own.
		local ends = text(frame, "Ends", "", 0.02, 0.85, 0.96, 0.062, C.GoldLight, 7, nil, 1.6)
		local skin = text(frame, "Skin", "", 0.02, 0.92, 0.96, 0.055, C.OffWhite, 7, nil, 1.4)
		return {
			frame = frame,
			set = function()
				for _, entry in buttons do
					entry.button.setText(`R$ {commas(callbacks.packPrice(entry.pack))}`)
				end
				local price = callbacks.skinPrice()
				skin.Text = if price then `ONLY WANT THE SKIN? IT'S R$ {commas(price)} IN THE SHOP` else ""
			end,
			clock = function()
				local left = EventClock.left(DoomTokens.EVENT)
				ends.Text = `DOOM TOKENS ONLY WORK IN THIS EVENT. IT ENDS IN {EventClock.text(left)}`
			end,
		}
	end

	local BUILDERS: { [string]: (frame: Frame) -> Page } = {
		DoomQuests = questsPage,
		DoomShop = shopPage,
		DoomCrystals = crystalsPage,
		DoomPacks = packsPage,
	}

	local function update(nextView: View)
		view = nextView
		local doom = nextView.doom
		if doom == nil or not row.Visible then
			return
		end
		local now = today(doom)
		balance.Text = commas(now.tokens)
		tabs.setNotify(QUESTS_TAB, now.claimable > 0)
		local page = built[shown]
		if page then
			page.set(nextView, now)
			page.clock()
		end
	end

	local function closeScene(): boolean
		local open = scene
		scene = nil
		if open then
			open.close()
		end
		return open ~= nil
	end

	local function show(page: string, nextView: View)
		if page ~= shown then
			closeScene()
		end
		shown = page
		row.Visible = true
		local build = BUILDERS[page]
		body.Visible = build ~= nil
		if build and not built[page] then
			built[page] = build(MoreKit.frame(page, at(0, 0), at(1, 1), body, 5))
		end
		for id, entry in built do
			entry.frame.Visible = id == page
		end
		local index = 0
		for place, tab in TABS do
			if tab.page == page then
				index = place
			end
		end
		tabs.select(index)
		update(nextView)
	end

	local function hide()
		closeScene()
		row.Visible = false
		body.Visible = false
	end

	remote.OnClientEvent:Connect(function(kind: string, value: any)
		asked = -math.huge
		if not row.Visible then
			return
		end
		if kind == "Claimed" then
			SoundPlayer.play("prog_gems_clink")
			SoundPlayer.play("battle_drop_special")
			toast(`+{commas(value)} DOOM TOKENS!`, true)
		elseif kind == "Got" then
			local item = DoomTokens.item(value)
			if item and item.prize.skin then
				closeScene()
				scene = CrystalScene.skin(content, item.prize.skin, "NEW SKIN!", skinLine(view), closeScene :: any)
			elseif item then
				SoundPlayer.play("prog_gems_clink")
				toast(`+{item.name}`, true)
			end
		elseif kind == "Opened" and typeof(value) == "table" and #value > 0 then
			closeScene()
			local count = #value
			local cost = DoomTokens.CRYSTAL_COST * count
			scene = CrystalScene.open(content, value, {
				text = `AGAIN: {commas(cost)}`,
				go = function()
					openCrystals(count)
				end,
			}, skinLine(view), closeScene :: any)
		elseif kind == "Refused" then
			SoundPlayer.play("ui_error")
			toast(tostring(value), false)
		end
	end)

	return {
		show = show,
		hide = hide,
		update = update,
		toast = toast,
		closeScene = closeScene,
		step = function(dt: number)
			if not row.Visible then
				return
			end
			elapsed += dt
			if scene then
				scene.step(dt)
			end
			local page = built[shown]
			if body.Visible and page and not scene then
				local flow = Rainbow.flow(elapsed * 0.22)
				for _, gradient in rainbows do
					gradient.Color = flow
				end
				if page.step then
					page.step(dt)
				end
			end
			waited += dt
			if waited >= 0.5 then
				waited = 0
				-- Past midnight the day starts over on the screen too.
				if view then
					update(view)
				end
			end
		end,
	}
end

return DoomPages
