--!strict
-- The Summon menu, opened with the SUMMON button under the gems counter. The battle keeps going behind
-- it. Two tabs:
-- - BANNER: the standard banner, SUMMON x1 and x10 (gems), the pity counter and a setting to skip
--   the card-by-card reveal.
-- - ALL HEROES: every hero that can be summoned with its odds, each rarity's odds, and the rules
--   (pity, duplicates, prices).
-- A new player first gets a welcome screen instead, with their free recruits: the best of those
-- heroes become their team, and the battle starts once the reveal closes.
-- The server does every roll (SummonService); this sends the request and shows the results
-- (SummonReveal).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SummonReveal = require(script.Parent.SummonReveal)

type PlayerView = PlayerDataTypes.PlayerView
type SummonResult = SummonTypes.SummonResult

local GOLD = MenuKit.GOLD
local WHITE = MenuKit.WHITE
local BLACK = MenuKit.BLACK
local MUTED = MenuKit.MUTED
local DARK_TEXT = MenuKit.DARK_TEXT
local BANNER_COLOR = Color3.fromRGB(70, 30, 110)
local PITY_COLOR = Color3.fromRGB(255, 120, 200)

local PANEL_SIZE = Vector2.new(0.94, 0.9)
-- The ALL HEROES list's rows: a row's height as a share of the list's width.
local ROW_HEIGHT = 0.075
-- How many heroes the banner shows: the best ones in the game.
local FEATURED = 3

export type Callbacks = {
	onSummon: (count: number) -> (),
	onFreeRecruits: () -> (),
	-- The menu closed. Heroes it gave may have new grades, which the battle should get.
	onClose: () -> (),
	-- The free recruits' reveal closed: the player has their team now.
	onRecruited: () -> (),
}

type SummonButton = {
	button: TextButton,
	price: TextLabel,
	cost: number,
}

export type SummonMenu = {
	callbacks: Callbacks,
	openButton: TextButton,
	shade: TextButton,
	panelScale: UIScale,
	gems: TextLabel,
	tabs: { [string]: TextButton },
	pages: { [string]: Frame },
	pityText: TextLabel,
	pityFill: Frame,
	summonButtons: { SummonButton },
	skipToggle: TextButton,
	welcome: TextButton,
	revealLayer: Frame,
	view: PlayerView?,
	-- A summon was asked for and its results haven't come yet, or they're being revealed.
	busy: boolean,
	-- The free recruits were asked for: their results open the battle once revealed.
	recruiting: boolean,
	skipReveal: boolean,
}

local SummonMenu = {}

local function setTab(menu: SummonMenu, name: string)
	for tabName, tab in menu.tabs do
		local selected = tabName == name
		tab.BackgroundColor3 = if selected then GOLD else MenuKit.BOX_COLOR
		tab.TextColor3 = if selected then DARK_TEXT else GOLD
		menu.pages[tabName].Visible = selected
	end
end

-- The best heroes in the game, for the banner's picture.
local function featuredHeroes(): { string }
	local order = MenuKit.heroOrder()
	return table.move(order, 1, math.min(FEATURED, #order), 1, {})
end

local function buildBannerPage(page: Frame): (TextLabel, Frame, { SummonButton }, TextButton)
	local banner = MenuKit.frame("Banner", BANNER_COLOR, UDim2.fromScale(0.02, 0.02), UDim2.fromScale(0.96, 0.6), page)
	banner.ClipsDescendants = true
	MenuKit.corner(banner, 0.03)
	MenuKit.stroke(banner, GOLD, 3)
	-- Stripes behind the heroes, comic style.
	for index = 1, 7 do
		local stripe = MenuKit.frame(
			`Stripe{index}`,
			WHITE,
			UDim2.fromScale(0.3 + index * 0.1, 0.5),
			UDim2.fromScale(0.035, 2),
			banner
		)
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Rotation = 20
		stripe.BackgroundTransparency = 0.9
	end
	local featured = featuredHeroes()
	for index, heroId in featured do
		local picture = MenuKit.portrait(
			`Hero{index}`,
			UDim2.fromScale(0.37 + (index - 1) * 0.19, 0.08),
			UDim2.fromScale(0.24, 0.9),
			banner,
			false
		)
		picture.ZIndex = if index == 1 then 2 else 1
		MenuKit.showArt(picture, heroId, true, true)
	end
	local title =
		MenuKit.label("Title", "STANDARD BANNER", GOLD, UDim2.fromScale(0.03, 0.07), UDim2.fromScale(0.4, 0.14), banner)
	title.ZIndex = 3
	local subtitle = MenuKit.label(
		"Subtitle",
		"EVERY HERO CAN APPEAR",
		WHITE,
		UDim2.fromScale(0.03, 0.23),
		UDim2.fromScale(0.36, 0.075),
		banner
	)
	subtitle.ZIndex = 3
	-- Each rarity's odds, best first.
	local odds = SummonOdds.rarityOdds()
	local line = 0
	for index = #SummonConfig.RARITY_ORDER, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		if odds[rarity] > 0 then
			local oddsLabel = MenuKit.label(
				`Odds{rarity}`,
				`{string.upper(rarity)}  {MenuKit.percent(odds[rarity])}`,
				MenuKit.RARITY_COLORS[rarity] or WHITE,
				UDim2.fromScale(0.03, 0.4 + line * 0.1),
				UDim2.fromScale(0.3, 0.075),
				banner
			)
			oddsLabel.ZIndex = 3
			line += 1
		end
	end

	local pityBox =
		MenuKit.frame("Pity", MenuKit.BOX_COLOR, UDim2.fromScale(0.02, 0.65), UDim2.fromScale(0.96, 0.1), page)
	MenuKit.corner(pityBox, 0.15)
	local pityText = MenuKit.label("Text", "", WHITE, UDim2.fromScale(0.02, 0.12), UDim2.fromScale(0.6, 0.76), pityBox)
	local track =
		MenuKit.frame("Track", MenuKit.TRACK_COLOR, UDim2.fromScale(0.64, 0.3), UDim2.fromScale(0.34, 0.4), pityBox)
	MenuKit.stroke(track, BLACK, 1)
	local pityFill = MenuKit.frame("Fill", PITY_COLOR, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), track)

	local buttons: { SummonButton } = {}
	for index, count in { 1, 10 } do
		local cost = if count == 1 then SummonConfig.COST_ONE else SummonConfig.COST_TEN
		local button = MenuKit.blankButton(
			`Summon{count}`,
			GOLD,
			UDim2.fromScale(0.02 + (index - 1) * 0.33, 0.79),
			UDim2.fromScale(0.31, 0.18),
			page
		)
		button.AutoButtonColor = true
		MenuKit.corner(button, 0.12)
		MenuKit.stroke(button, BLACK, 3)
		local text = MenuKit.label(
			"Text",
			`SUMMON x{count}`,
			DARK_TEXT,
			UDim2.fromScale(0.06, 0.1),
			UDim2.fromScale(0.88, 0.45),
			button
		)
		text.TextStrokeTransparency = 1
		text.TextXAlignment = Enum.TextXAlignment.Center
		MenuKit.gem(UDim2.fromScale(0.31, 0.75), UDim2.fromScale(0.25, 0.25), button)
		local price = MenuKit.label(
			"Price",
			MenuKit.withCommas(cost),
			WHITE,
			UDim2.fromScale(0.4, 0.6),
			UDim2.fromScale(0.4, 0.3),
			button
		)
		table.insert(buttons, { button = button, price = price, cost = cost })
	end

	local skipToggle =
		MenuKit.textButton("SkipReveal", "", UDim2.fromScale(0.68, 0.82), UDim2.fromScale(0.3, 0.12), page)
	return pityText, pityFill, buttons, skipToggle
end

-- Lays out ALL HEROES' rows. A scrolling list can't size its contents in shares of its own size, so
-- this works in pixels (see HeroesMenu's index).
local function buildOddsList(page: Frame, panelScale: UIScale)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Odds"
	list.BackgroundColor3 = MenuKit.TRACK_COLOR
	list.BackgroundTransparency = 0.3
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.02, 0.02)
	list.Size = UDim2.fromScale(0.56, 0.96)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = GOLD
	list.Parent = page

	local rarityOdds = SummonOdds.rarityOdds()
	local heroOdds = SummonOdds.heroOdds()
	local byRarity = SummonOdds.heroesByRarity()
	local rows: { Frame } = {}
	local function row(name: string, header: boolean): Frame
		local made = MenuKit.frame(
			name,
			if header then MenuKit.BOX_COLOR else MenuKit.PANEL_COLOR,
			UDim2.new(),
			UDim2.new(),
			list
		)
		made.BackgroundTransparency = if header then 0 else 0.4
		table.insert(rows, made)
		return made
	end
	for index = #SummonConfig.RARITY_ORDER, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		local color = MenuKit.RARITY_COLORS[rarity] or WHITE
		local header = row(rarity, true)
		local stars = MenuKit.label(
			"Stars",
			string.rep("★", HeroStats.STARS[rarity] or 0),
			color,
			UDim2.fromScale(0.02, 0.15),
			UDim2.fromScale(0.2, 0.7),
			header
		)
		stars.Font = Enum.Font.GothamBlack
		MenuKit.label(
			"Rarity",
			string.upper(rarity),
			color,
			UDim2.fromScale(0.24, 0.15),
			UDim2.fromScale(0.4, 0.7),
			header
		)
		local chance = MenuKit.label(
			"Chance",
			MenuKit.percent(rarityOdds[rarity]),
			color,
			UDim2.fromScale(0.66, 0.15),
			UDim2.fromScale(0.3, 0.7),
			header
		)
		chance.TextXAlignment = Enum.TextXAlignment.Right
		local heroes = byRarity[rarity]
		table.sort(heroes, function(a: string, b: string): boolean
			return HeroDefinitions[a].name < HeroDefinitions[b].name
		end)
		if #heroes == 0 then
			local empty = row(`{rarity}Empty`, false)
			MenuKit.label(
				"Text",
				`NO {string.upper(rarity)} HEROES YET: THEIR {MenuKit.percent(SummonConfig.ODDS[rarity])} GOES TO THE OTHERS`,
				MUTED,
				UDim2.fromScale(0.04, 0.22),
				UDim2.fromScale(0.92, 0.56),
				empty
			)
		end
		for _, heroId in heroes do
			local heroRow = row(heroId, false)
			local icon =
				MenuKit.portrait("Icon", UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.1, 0.84), heroRow, true)
			MenuKit.showArt(icon, heroId, true, false)
			local definition = HeroDefinitions[heroId]
			MenuKit.label(
				"HeroName",
				string.upper(definition.name),
				WHITE,
				UDim2.fromScale(0.16, 0.2),
				UDim2.fromScale(0.4, 0.6),
				heroRow
			)
			MenuKit.label(
				"Role",
				string.upper(definition.role),
				MUTED,
				UDim2.fromScale(0.6, 0.25),
				UDim2.fromScale(0.16, 0.5),
				heroRow
			)
			local heroChance = MenuKit.label(
				"Chance",
				MenuKit.percent(heroOdds[heroId] or 0),
				WHITE,
				UDim2.fromScale(0.76, 0.2),
				UDim2.fromScale(0.2, 0.6),
				heroRow
			)
			heroChance.TextXAlignment = Enum.TextXAlignment.Right
		end
	end

	local function layout()
		local scale = math.max(panelScale.Scale, 0.01)
		local width = (list.AbsoluteSize.X - list.ScrollBarThickness) / scale
		if width <= 0 then
			return
		end
		local height = width * ROW_HEIGHT
		local gap = math.max(2, height * 0.08)
		for index, made in rows do
			made.Position = UDim2.fromOffset(0, (index - 1) * (height + gap))
			made.Size = UDim2.fromOffset(width, height)
		end
		list.CanvasSize = UDim2.fromOffset(0, #rows * (height + gap))
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

local function buildRules(page: Frame)
	local box = MenuKit.frame("Rules", MenuKit.BOX_COLOR, UDim2.fromScale(0.6, 0.02), UDim2.fromScale(0.38, 0.96), page)
	MenuKit.corner(box, 0.03)
	MenuKit.stroke(box, GOLD, 2)
	MenuKit.label("Title", "RULES", GOLD, UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.5, 0.07), box)
	local best = SummonOdds.bestRarity() or "Mythic"
	local pityLine = if best == "Mythic"
		then `PITY: EVERY SUMMON COUNTS. GO {MenuKit.withCommas(SummonConfig.PITY_SUMMONS)} SUMMONS WITHOUT A MYTHIC AND THE LAST ONE IS A MYTHIC.`
		else `PITY: EVERY SUMMON COUNTS. GO {MenuKit.withCommas(SummonConfig.PITY_SUMMONS)} SUMMONS WITHOUT A MYTHIC AND THE LAST ONE IS A MYTHIC (A {string.upper(
			best
		)} UNTIL THE FIRST MYTHIC HERO ARRIVES).`
	local lines = {
		"EACH SUMMON GIVES ONE HERO. EVERY HERO OF A RARITY IS EQUALLY LIKELY.",
		"A RARITY WITH NO HEROES YET PASSES ITS ODDS ON TO THE OTHERS.",
		pityLine,
		`A HERO YOU ALREADY HAVE ADDS A GRADE (+5% HP AND ATK), UP TO +{SummonConfig.MAX_GRADE}. AFTER THAT IT'S SOLD FOR {SummonConfig.SOLD_GEMS} GEMS.`,
		`x1: {SummonConfig.COST_ONE} GEMS.  x10: {MenuKit.withCommas(SummonConfig.COST_TEN)} GEMS.`,
	}
	local text = MenuKit.label(
		"Text",
		table.concat(lines, "\n\n"),
		WHITE,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.9, 0.84),
		box
	)
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	-- As big as fits, but no bigger than this, so a short text doesn't get huge.
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = text
end

local function buildWelcome(menuLayer: Frame): (TextButton, TextButton)
	local shade = MenuKit.blankButton("Welcome", BLACK, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), menuLayer)
	shade.BackgroundTransparency = 0.25
	shade.Visible = false
	local panel =
		MenuKit.frame("Panel", MenuKit.PANEL_COLOR, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.56, 0.64), shade)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Active = true
	MenuKit.corner(panel, 0.03)
	MenuKit.stroke(panel, GOLD, 4)
	local title =
		MenuKit.label("Title", "WELCOME, HERO!", GOLD, UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.9, 0.13), panel)
	title.TextXAlignment = Enum.TextXAlignment.Center
	local line1 = MenuKit.label(
		"Line1",
		"THE CITY NEEDS A TEAM.",
		WHITE,
		UDim2.fromScale(0.05, 0.24),
		UDim2.fromScale(0.9, 0.07),
		panel
	)
	line1.TextXAlignment = Enum.TextXAlignment.Center
	local count = MenuKit.label(
		"Count",
		`{SummonConfig.FREE_RECRUITS} FREE RECRUITS`,
		MenuKit.GEM_COLOR,
		UDim2.fromScale(0.05, 0.36),
		UDim2.fromScale(0.9, 0.12),
		panel
	)
	count.TextXAlignment = Enum.TextXAlignment.Center
	local line2 = MenuKit.label(
		"Line2",
		`AT LEAST {SummonConfig.FREE_RECRUITS_DIFFERENT} DIFFERENT HEROES. THE BEST {SummonConfig.FREE_RECRUITS_DIFFERENT} BECOME YOUR TEAM.`,
		WHITE,
		UDim2.fromScale(0.08, 0.52),
		UDim2.fromScale(0.84, 0.12),
		panel
	)
	line2.TextWrapped = true
	line2.TextXAlignment = Enum.TextXAlignment.Center
	local recruit = MenuKit.blankButton("Recruit", GOLD, UDim2.fromScale(0.5, 0.72), UDim2.fromScale(0.6, 0.18), panel)
	recruit.AnchorPoint = Vector2.new(0.5, 0)
	recruit.AutoButtonColor = true
	MenuKit.corner(recruit, 0.15)
	MenuKit.stroke(recruit, BLACK, 3)
	local text =
		MenuKit.label("Text", "RECRUIT!", DARK_TEXT, UDim2.fromScale(0.05, 0.18), UDim2.fromScale(0.9, 0.64), recruit)
	text.TextStrokeTransparency = 1
	text.TextXAlignment = Enum.TextXAlignment.Center
	return shade, recruit
end

local function refresh(menu: SummonMenu)
	local view = menu.view
	if view == nil then
		return
	end
	menu.gems.Text = MenuKit.withCommas(view.gems)
	local best = SummonOdds.bestRarity() or "Mythic"
	local left = math.max(SummonConfig.PITY_SUMMONS - view.pity, 1)
	local summons = if left == 1 then "SUMMON" else "SUMMONS"
	menu.pityText.Text = `{string.upper(best)} GUARANTEED IN {MenuKit.withCommas(left)} {summons}`
	TweenService:Create(menu.pityFill, TweenInfo.new(0.3), {
		Size = UDim2.fromScale(math.clamp(view.pity / SummonConfig.PITY_SUMMONS, 0, 1), 1),
	}):Play()
	for _, summon in menu.summonButtons do
		local affordable = view.gems >= summon.cost and not menu.busy
		summon.button.BackgroundColor3 = if affordable then GOLD else MenuKit.BOX_COLOR
		summon.button.AutoButtonColor = affordable
		summon.price.TextColor3 = if view.gems >= summon.cost then WHITE else Color3.fromRGB(255, 110, 110)
	end
	menu.skipToggle.Text = if menu.skipReveal then "SKIP REVEAL: ON" else "SKIP REVEAL: OFF"
	menu.openButton.Visible = not view.freeRecruits
	menu.welcome.Visible = view.freeRecruits and not menu.recruiting
end

local function open(menu: SummonMenu)
	if menu.view == nil then
		return
	end
	setTab(menu, "Banner")
	refresh(menu)
	menu.shade.Visible = true
	menu.panelScale.Scale = 0.92
	TweenService:Create(menu.panelScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function close(menu: SummonMenu)
	if not menu.shade.Visible or menu.busy then
		return
	end
	menu.shade.Visible = false
	menu.callbacks.onClose()
end

-- Builds the menu (hidden) on menuLayer, its SUMMON button on hudLayer and the reveal on
-- revealLayer (over everything). They show once the player's data has come (setData).
function SummonMenu.create(hudLayer: Frame, menuLayer: Frame, revealLayer: Frame, callbacks: Callbacks): SummonMenu
	-- Under the gems counter: the screen's bottom right is where enemies stand.
	local openButton =
		MenuKit.blankButton("SummonButton", GOLD, UDim2.fromScale(0.985, 0.12), UDim2.fromScale(0.12, 0.07), hudLayer)
	openButton.AnchorPoint = Vector2.new(1, 0)
	openButton.AutoButtonColor = true
	openButton.Visible = false
	MenuKit.corner(openButton, 0.15)
	MenuKit.stroke(openButton, BLACK, 3)
	local openText =
		MenuKit.label("Text", "SUMMON", DARK_TEXT, UDim2.fromScale(0.08, 0.2), UDim2.fromScale(0.84, 0.6), openButton)
	openText.TextStrokeTransparency = 1
	openText.TextXAlignment = Enum.TextXAlignment.Center

	-- Darkens the battle and keeps taps from reaching it while the menu is open.
	local shade = MenuKit.blankButton("Summon", BLACK, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), menuLayer)
	shade.BackgroundTransparency = 0.35
	shade.Visible = false
	local panel = MenuKit.frame(
		"Panel",
		MenuKit.PANEL_COLOR,
		UDim2.fromScale(0.5, 0.51),
		UDim2.fromScale(PANEL_SIZE.X, PANEL_SIZE.Y),
		shade
	)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Active = true
	MenuKit.corner(panel, 0.02)
	MenuKit.stroke(panel, GOLD, 3)
	local panelScale = Instance.new("UIScale")
	panelScale.Parent = panel

	MenuKit.label("Title", "SUMMON", GOLD, UDim2.fromScale(0.02, 0.025), UDim2.fromScale(0.14, 0.065), panel)
	local tabs: { [string]: TextButton } = {
		Banner = MenuKit.textButton(
			"BannerTab",
			"BANNER",
			UDim2.fromScale(0.18, 0.03),
			UDim2.fromScale(0.14, 0.06),
			panel
		),
		AllHeroes = MenuKit.textButton(
			"AllHeroesTab",
			"ALL HEROES",
			UDim2.fromScale(0.33, 0.03),
			UDim2.fromScale(0.18, 0.06),
			panel
		),
	}
	local gemsBox =
		MenuKit.frame("Gems", MenuKit.BOX_COLOR, UDim2.fromScale(0.76, 0.03), UDim2.fromScale(0.16, 0.06), panel)
	MenuKit.corner(gemsBox, 0.2)
	MenuKit.gem(UDim2.fromScale(0.14, 0.5), UDim2.fromScale(0.55, 0.55), gemsBox)
	local gems = MenuKit.label("Count", "0", WHITE, UDim2.fromScale(0.3, 0.12), UDim2.fromScale(0.64, 0.76), gemsBox)
	local closeButton =
		MenuKit.textButton("Close", "X", UDim2.fromScale(0.985, 0.022), UDim2.fromScale(0.045, 0.08), panel)
	closeButton.AnchorPoint = Vector2.new(1, 0)

	local pages: { [string]: Frame } = {}
	for name in tabs do
		local page = MenuKit.frame(`{name}Page`, BLACK, UDim2.fromScale(0, 0.11), UDim2.fromScale(1, 0.89), panel)
		page.BackgroundTransparency = 1
		pages[name] = page
	end
	local pityText, pityFill, summonButtons, skipToggle = buildBannerPage(pages.Banner)
	buildOddsList(pages.AllHeroes, panelScale)
	buildRules(pages.AllHeroes)
	local welcome, recruit = buildWelcome(menuLayer)

	local menu: SummonMenu = {
		callbacks = callbacks,
		openButton = openButton,
		shade = shade,
		panelScale = panelScale,
		gems = gems,
		tabs = tabs,
		pages = pages,
		pityText = pityText,
		pityFill = pityFill,
		summonButtons = summonButtons,
		skipToggle = skipToggle,
		welcome = welcome,
		revealLayer = revealLayer,
		view = nil,
		busy = false,
		recruiting = false,
		skipReveal = false,
	}
	setTab(menu, "Banner")

	for name, tab in tabs do
		tab.Activated:Connect(function()
			setTab(menu, name)
		end)
	end
	for index, summon in summonButtons do
		local count = if index == 1 then 1 else 10
		summon.button.Activated:Connect(function()
			local view = menu.view
			if view == nil or menu.busy or view.gems < summon.cost then
				return
			end
			menu.busy = true
			refresh(menu)
			callbacks.onSummon(count)
		end)
	end
	skipToggle.Activated:Connect(function()
		menu.skipReveal = not menu.skipReveal
		refresh(menu)
	end)
	recruit.Activated:Connect(function()
		if menu.busy then
			return
		end
		menu.busy = true
		menu.recruiting = true
		welcome.Visible = false
		callbacks.onFreeRecruits()
	end)
	openButton.Activated:Connect(function()
		open(menu)
	end)
	closeButton.Activated:Connect(function()
		close(menu)
	end)
	return menu
end

-- The player's latest data from the server.
function SummonMenu.setData(menu: SummonMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
end

-- The server's results for the summon asked for: reveals them.
function SummonMenu.showResults(menu: SummonMenu, results: { SummonResult })
	local recruiting = menu.recruiting
	local view = menu.view
	SummonReveal.play(menu.revealLayer, results, {
		skip = menu.skipReveal,
		title = if recruiting then "YOUR FIRST RECRUITS" else "SUMMON RESULTS",
		team = if recruiting and view then view.team else nil,
	}, function()
		menu.busy = false
		menu.recruiting = false
		refresh(menu)
		if recruiting then
			menu.callbacks.onRecruited()
		end
	end)
end

-- The server turned the summon down (not enough gems, say): the buttons work again.
function SummonMenu.refused(menu: SummonMenu)
	menu.busy = false
	if menu.recruiting then
		menu.recruiting = false
	end
	refresh(menu)
end

return SummonMenu
