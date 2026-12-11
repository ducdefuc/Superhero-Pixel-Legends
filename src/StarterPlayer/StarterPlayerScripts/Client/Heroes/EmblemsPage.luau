--!strict
-- Heroes > UPGRADE > EMBLEMS: pick a hero, then ROLL its emblem with an emblem token (the server
-- rolls: EmblemService). The hero's first emblem goes straight on; after that a roll replaces it
-- unless its rarity is ticked under AUTO SKIP. AUTO keeps rolling until a roll is kept, the tokens
-- run out or it's stopped. ALL EMBLEMS lists every emblem with its stats and its chance.
-- The hero details' EMBLEM slot opens this page on its hero (HeroesMenu.openEmblems).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

local BY_RARITY = EmblemStats.byRarity()
-- Every emblem, rarest first (ALL EMBLEMS, and the pictures a roll flickers through).
local ALL_EMBLEMS: { string } = {}
for index = #EmblemConfig.RARITIES, 1, -1 do
	for _, emblemId in BY_RARITY[EmblemConfig.RARITIES[index]] do
		table.insert(ALL_EMBLEMS, emblemId)
	end
end

local HERO_COLUMNS = 4
local ALL_COLUMNS = 4
-- A roll flickers through emblems at least this long, so even a fast answer reads as a roll.
local MIN_ROLL_TIME = 0.22
local FLICKER_STEP = 0.05
-- How long a skipped roll shows before the hero's own emblem comes back.
local SKIPPED_HOLD = 0.7

local ROLL_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}
local DISABLED_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
}
local ALL_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.PurpleLight,
	mid = COLORS.Purple,
	deep = COLORS.PurpleDeep,
	text = COLORS.White,
}

export type Callbacks = {
	onRoll: (heroId: string) -> (),
	-- The full list of rarities ticked under AUTO SKIP.
	onSkip: (rarities: { string }) -> (),
}

type HeroTile = {
	button: TextButton,
	stroke: UIStroke,
	emblem: ImageLabel,
}

type SkipRow = {
	rarity: string,
	tick: TextLabel,
	box: Frame,
}

-- An emblem's stats, one per line: in two columns when there are more than three and `split` is
-- set, else in one.
type StatsBlock = {
	frame: Frame,
	left: TextLabel,
	right: TextLabel,
	split: boolean,
	lines: number,
}

type AllCard = {
	emblemId: string,
	worn: TextLabel,
}

export type EmblemsPage = {
	callbacks: Callbacks,
	root: Frame,
	heroList: ScrollingFrame,
	heroGrid: UIGridLayout,
	heroTiles: { [string]: HeroTile },
	noHeroes: TextLabel,
	heroName: TextLabel,
	glow: Frame,
	art: ImageLabel,
	artScale: UIScale,
	noEmblem: TextLabel,
	stamp: TextLabel,
	emblemName: TextLabel,
	rarityLabel: TextLabel,
	stats: StatsBlock,
	resultLabel: TextLabel,
	rollButton: SuperheroTheme.ArcadeButton,
	autoButton: SuperheroTheme.ArcadeButton,
	tokensLabel: TextLabel,
	skipRows: { SkipRow },
	pityLabel: TextLabel,
	allOverlay: Frame,
	allCards: { AllCard },
	-- State
	view: PlayerView?,
	order: { string },
	selectedHero: string?,
	skip: { string },
	rolling: boolean,
	rollStarted: number,
	-- Bumped by every roll and every landing, so a delayed step can tell it's stale.
	version: number,
	auto: boolean,
}

local EmblemsPage = {}

local function ownedHeroes(page: EmblemsPage): { string }
	local view = page.view
	local list: { string } = {}
	if view == nil then
		return list
	end
	-- The team first, then the rest rarest first.
	for _, heroId in view.team do
		if view.heroes[heroId] and HeroDefinitions[heroId] then
			table.insert(list, heroId)
		end
	end
	for _, heroId in page.order do
		if view.heroes[heroId] and not table.find(list, heroId) then
			table.insert(list, heroId)
		end
	end
	return list
end

local function statsColumn(name: string, parent: Frame, zIndex: number): TextLabel
	local label = SuperheroTheme.text(
		name,
		"",
		COLORS.EmeraldLight,
		UDim2.new(),
		UDim2.fromScale(1, 1),
		parent,
		{ strokeThickness = 1.2, zIndex = zIndex }
	)
	-- Sized by fitStats: Roblox's own scaling measures every line as one when wrapping is off.
	label.TextScaled = false
	label.TextWrapped = false
	return label
end

-- One text size for the block: the biggest at which every line fits its column across, with room
-- for `lines` lines down (more if a column has more).
local function fitStats(block: StatsBlock)
	-- Measured on the block, as a column's own size lags a frame behind a change.
	local size = block.frame.AbsoluteSize
	local columnWidth = size.X * (if block.right.Visible then 0.5 else 1)
	local best = math.huge
	for _, label in { block.left, block.right } do
		if not label.Visible or label.Text == "" or size.X <= 0 or size.Y <= 0 then
			continue
		end
		local rows = string.split(label.Text, "\n")
		best = math.min(best, size.Y / math.max(block.lines, #rows))
		for _, row in rows do
			local width = TextService:GetTextSize(row, 100, label.Font, Vector2.new(100000, 100000)).X / 100
			if width > 0 then
				best = math.min(best, columnWidth * 0.94 / width)
			end
		end
	end
	if best ~= math.huge then
		local textSize = math.max(math.floor(best), 1)
		block.left.TextSize = textSize
		block.right.TextSize = textSize
	end
end

local function statsBlock(position: UDim2, size: UDim2, parent: Instance, zIndex: number, split: boolean): StatsBlock
	local frame = Instance.new("Frame")
	frame.Name = "Stats"
	frame.BackgroundTransparency = 1
	frame.Position = position
	frame.Size = size
	frame.ZIndex = zIndex
	frame.Parent = parent
	local block: StatsBlock = {
		frame = frame,
		left = statsColumn("Left", frame, zIndex),
		right = statsColumn("Right", frame, zIndex),
		split = split,
		-- Three lines a column when split, four when not (six stats still fit, smaller).
		lines = if split then 3 else 4,
	}
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitStats(block)
	end)
	return block
end

local function showStats(block: StatsBlock, emblemId: string?)
	local lines = if emblemId then EmblemStats.describe(emblemId) else {}
	local twoColumns = block.split and #lines > 3
	if twoColumns then
		local left, right = {}, {}
		for index, line in lines do
			table.insert(if index % 2 == 1 then left else right, line)
		end
		block.left.Text = table.concat(left, "\n")
		block.right.Text = table.concat(right, "\n")
	else
		block.left.Text = table.concat(lines, "\n")
		block.right.Text = ""
	end
	block.left.Size = UDim2.fromScale(if twoColumns then 0.5 else 1, 1)
	block.right.Position = UDim2.fromScale(0.5, 0)
	block.right.Size = UDim2.fromScale(0.5, 1)
	block.right.Visible = twoColumns
	fitStats(block)
end

-- Shows `emblemId` (or none) in the big picture, with its name, rarity and stats.
local function showEmblem(page: EmblemsPage, emblemId: string?)
	local definition = if emblemId then EmblemDefinitions[emblemId] else nil
	MenuKit.showEmblem(page.art, if definition then emblemId else nil)
	page.noEmblem.Visible = definition == nil
	if definition and emblemId then
		local color = COLORS.Rarity[definition.rarity] or COLORS.Steel
		page.glow.BackgroundColor3 = color
		page.glow.BackgroundTransparency = 0.72
		page.emblemName.Text = definition.name
		page.emblemName.TextColor3 = color
		page.rarityLabel.Text = string.upper(definition.rarity)
		page.rarityLabel.TextColor3 = color
		showStats(page.stats, emblemId)
	else
		page.glow.BackgroundColor3 = COLORS.Steel
		page.glow.BackgroundTransparency = 0.88
		page.emblemName.Text = ""
		page.rarityLabel.Text = ""
		showStats(page.stats, nil)
	end
end

local function refreshButtons(page: EmblemsPage)
	local view = page.view
	local tokens = if view then view.emblemTokens else 0
	local canRoll = page.selectedHero ~= nil and tokens > 0
	page.rollButton.setPalette(if canRoll then ROLL_PALETTE else DISABLED_PALETTE)
	page.rollButton.setText(if tokens > 0 then "ROLL  x1" else "NO TOKENS")
	page.autoButton.setPalette(
		if page.auto
			then SuperheroTheme.PALETTES.AutoOn
			elseif canRoll then SuperheroTheme.PALETTES.AutoOff
			else DISABLED_PALETTE
	)
	page.autoButton.setText(if page.auto then "STOP" else "AUTO")
end

local function refreshSide(page: EmblemsPage)
	local view = page.view
	page.tokensLabel.Text = SuperheroTheme.withCommas(if view then view.emblemTokens else 0)
	for _, row in page.skipRows do
		local ticked = table.find(page.skip, row.rarity) ~= nil
		row.tick.Visible = ticked
		row.box.BackgroundColor3 = if ticked then COLORS.Rarity[row.rarity] or COLORS.Steel else COLORS.Track
	end
	local left = EmblemConfig.PITY_ROLLS - (if view then view.emblemPity else 0)
	page.pityLabel.Text = `DIVINE GUARANTEED IN {SuperheroTheme.withCommas(math.max(left, 1))} ROLLS`
end

local function refreshHeroes(page: EmblemsPage)
	local view = page.view
	local list = ownedHeroes(page)
	for heroId, tile in page.heroTiles do
		local index = table.find(list, heroId)
		tile.button.Visible = index ~= nil
		if index and view then
			tile.button.LayoutOrder = index
			local emblemId = view.emblems[heroId]
			local definition = if emblemId then EmblemDefinitions[emblemId] else nil
			MenuKit.showEmblem(tile.emblem, if definition then emblemId else nil)
			local selected = page.selectedHero == heroId
			tile.stroke.Color = if selected
				then COLORS.GoldLight
				elseif definition then COLORS.Rarity[definition.rarity] or COLORS.Steel
				else COLORS.SteelDeep
			tile.stroke.Thickness = if selected then 3 else 1.8
		end
	end
	page.noHeroes.Visible = #list == 0
end

-- Everything but the big picture while a roll is flickering.
local function refresh(page: EmblemsPage)
	local view = page.view
	local heroId = page.selectedHero
	refreshHeroes(page)
	refreshSide(page)
	refreshButtons(page)
	if heroId and view then
		local definition = HeroDefinitions[heroId]
		page.heroName.Text = string.upper(definition.name)
		page.heroName.TextColor3 = definition.color:Lerp(COLORS.White, 0.35)
		if not page.rolling then
			showEmblem(page, view.emblems[heroId])
		end
	else
		page.heroName.Text = "PICK A HERO"
		page.heroName.TextColor3 = COLORS.Muted
		showEmblem(page, nil)
	end
	for _, card in page.allCards do
		card.worn.Visible = heroId ~= nil and view ~= nil and view.emblems[heroId] == card.emblemId
	end
end

local function setResult(page: EmblemsPage, text: string, color: Color3)
	page.resultLabel.Text = text
	page.resultLabel.TextColor3 = color
end

local function stopAuto(page: EmblemsPage)
	if page.auto then
		page.auto = false
		refreshButtons(page)
	end
end

local function roll(page: EmblemsPage)
	local view = page.view
	local heroId = page.selectedHero
	if page.rolling or view == nil or heroId == nil or view.heroes[heroId] == nil then
		return
	end
	if view.emblemTokens < 1 then
		stopAuto(page)
		setResult(page, "OUT OF TOKENS: DEFEATED ENEMIES DROP THEM", COLORS.CrimsonLight)
		return
	end
	page.rolling = true
	page.rollStarted = os.clock()
	page.version += 1
	local mine = page.version
	page.stamp.Visible = false
	page.noEmblem.Visible = false
	task.spawn(function()
		local step = 0
		while page.rolling and page.version == mine do
			step += 1
			MenuKit.showEmblem(page.art, ALL_EMBLEMS[(step * 5) % #ALL_EMBLEMS + 1])
			task.wait(FLICKER_STEP)
		end
	end)
	page.callbacks.onRoll(heroId)
end

local function pop(page: EmblemsPage, rarity: string)
	page.artScale.Scale = 0.7
	TweenService:Create(page.artScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- A Legendary or better gets its stamp.
	if (MenuKit.RARITY_RANK[rarity] or 0) >= MenuKit.RARITY_RANK.Legendary then
		page.stamp.Text = MenuKit.RARITY_STAMPS[rarity] or ""
		page.stamp.TextColor3 = COLORS.Rarity[rarity] or COLORS.GoldLight
		page.stamp.Visible = true
		local mine = page.version
		task.delay(1.4, function()
			if page.version == mine then
				page.stamp.Visible = false
			end
		end)
	end
end

-- The server's roll lands: show it, then go on (AUTO) or settle back on the hero's emblem.
local function land(page: EmblemsPage, heroId: string, emblemId: string, kept: boolean)
	page.rolling = false
	page.version += 1
	local mine = page.version
	local definition = EmblemDefinitions[emblemId]
	if heroId ~= page.selectedHero or definition == nil then
		refresh(page)
		return
	end
	showEmblem(page, emblemId)
	pop(page, definition.rarity)
	local color = COLORS.Rarity[definition.rarity] or COLORS.White
	if kept then
		setResult(page, `NEW EMBLEM: {definition.name}!`, color)
		if page.auto then
			page.auto = false
			setResult(page, `AUTO KEPT: {definition.name}!`, color)
		end
	else
		setResult(page, `{definition.name} ({string.upper(definition.rarity)}): SKIPPED`, COLORS.Muted)
	end
	refreshButtons(page)
	if page.auto then
		task.delay(EmblemConfig.AUTO_INTERVAL, function()
			if page.auto and page.version == mine then
				roll(page)
			end
		end)
	elseif not kept then
		task.delay(SKIPPED_HOLD, function()
			if page.version == mine and not page.rolling then
				refresh(page)
			end
		end)
	end
end

local function panel(name: string, x: number, width: number, rim: Color3, parent: Frame): Frame
	return SuperheroTheme.panel({
		name = name,
		position = UDim2.fromScale(x, 0),
		size = UDim2.fromScale(width, 1),
		parent = parent,
		rimLight = rim,
		rimMid = COLORS.Cobalt,
		rimDeep = COLORS.CobaltDeep,
		halftone = true,
		zIndex = 6,
	}).body
end

local function buildHeroTile(heroId: string, parent: ScrollingFrame): HeroTile
	local button = Instance.new("TextButton")
	button.Name = heroId
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.Inset
	button.BorderSizePixel = 0
	button.Visible = false
	button.Parent = parent
	SuperheroTheme.corner(button, 3)
	local stroke = SuperheroTheme.stroke(button, COLORS.SteelDeep, 1.8)

	local art = MenuKit.portrait("Art", UDim2.fromScale(0.08, 0.04), UDim2.fromScale(0.84, 0.66), button, false)
	MenuKit.showArt(art, heroId, true, false)

	local emblem = MenuKit.portrait("Emblem", UDim2.fromScale(0.56, 0.42), UDim2.fromScale(0.44, 0.38), button, true)

	SuperheroTheme.text(
		"Name",
		string.upper(HeroDefinitions[heroId].name),
		COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.8),
		UDim2.fromScale(0.92, 0.17),
		button,
		{ strokeThickness = 1, zIndex = 3 }
	)
	return { button = button, stroke = stroke, emblem = emblem }
end

-- The ALL EMBLEMS list: a card for each emblem, as the reference sheet lays them out.
local function buildAllOverlay(root: Frame): (Frame, ScrollingFrame, { AllCard }, TextButton)
	local overlay = Instance.new("Frame")
	overlay.Name = "AllEmblems"
	overlay.BackgroundColor3 = COLORS.Ink
	overlay.BackgroundTransparency = 0.15
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Visible = false
	overlay.ZIndex = 20
	overlay.Parent = root

	local box = SuperheroTheme.panel({
		name = "Box",
		position = UDim2.fromScale(0.5, 0.5),
		size = UDim2.fromScale(0.98, 0.98),
		anchor = Vector2.new(0.5, 0.5),
		parent = overlay,
		rimLight = COLORS.PurpleLight,
		rimMid = COLORS.Purple,
		rimDeep = COLORS.PurpleDeep,
		zIndex = 2,
	}).body

	SuperheroTheme.text(
		"Title",
		"ALL EMBLEMS",
		COLORS.GoldLight,
		UDim2.fromScale(0.02, 0.01),
		UDim2.fromScale(0.5, 0.08),
		box,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 3 }
	)
	local close = SuperheroTheme.arcadeButton({
		name = "Close",
		text = "BACK",
		position = UDim2.fromScale(0.84, 0.01),
		size = UDim2.fromScale(0.15, 0.08),
		parent = box,
		palette = { top = COLORS.CrimsonLight, mid = COLORS.Crimson, deep = COLORS.CrimsonDeep, text = COLORS.White },
		zIndex = 3,
	})

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.01, 0.11)
	list.Size = UDim2.fromScale(0.98, 0.88)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 3
	list.Parent = box
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.Parent = list
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = (list.AbsoluteSize.X - 12 - 8 * (ALL_COLUMNS - 1)) / ALL_COLUMNS
		grid.CellSize = UDim2.fromOffset(width, width * 1.08)
	end)

	local cards: { AllCard } = {}
	for index, emblemId in ALL_EMBLEMS do
		local definition = EmblemDefinitions[emblemId]
		local color = COLORS.Rarity[definition.rarity] or COLORS.Steel
		local count = #BY_RARITY[definition.rarity]
		local card = Instance.new("Frame")
		card.Name = emblemId
		card.LayoutOrder = index
		card.BackgroundColor3 = COLORS.PlateTop
		card.BorderSizePixel = 0
		card.Parent = list
		SuperheroTheme.corner(card, 3)
		SuperheroTheme.stroke(card, color, 2.4)

		local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.03), UDim2.fromScale(0.5, 0.42), card, true)
		art.AnchorPoint = Vector2.new(0.5, 0)
		MenuKit.showEmblem(art, emblemId)

		SuperheroTheme.text(
			"Name",
			definition.name,
			color,
			UDim2.fromScale(0.04, 0.46),
			UDim2.fromScale(0.92, 0.09),
			card,
			{ strokeThickness = 1.4, zIndex = 2 }
		)
		SuperheroTheme.text(
			"Rarity",
			`{string.upper(definition.rarity)}  •  {MenuKit.percent(EmblemConfig.ODDS[definition.rarity] / count)}`,
			COLORS.OffWhite,
			UDim2.fromScale(0.1, 0.55),
			UDim2.fromScale(0.8, 0.07),
			card,
			{ strokeThickness = 1, zIndex = 2 }
		)
		showStats(statsBlock(UDim2.fromScale(0.04, 0.63), UDim2.fromScale(0.92, 0.35), card, 2, false), emblemId)
		local worn = SuperheroTheme.text(
			"Worn",
			"WORN",
			COLORS.GoldLight,
			UDim2.fromScale(0.03, 0.02),
			UDim2.fromScale(0.3, 0.08),
			card,
			{ strokeThickness = 1.4, zIndex = 3 }
		)
		worn.Visible = false
		table.insert(cards, { emblemId = emblemId, worn = worn })
	end
	return overlay, list, cards, close.root
end

function EmblemsPage.create(parent: Frame, order: { string }, callbacks: Callbacks): EmblemsPage
	local root = Instance.new("Frame")
	root.Name = "EmblemsPage"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 5
	root.Parent = parent

	-- === LEFT: the heroes to pick from ===
	local left = panel("Heroes", 0, 0.34, COLORS.CyanLight, root)
	SuperheroTheme.text(
		"Title",
		"PICK A HERO",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.015),
		UDim2.fromScale(0.92, 0.07),
		left,
		{ strokeThickness = 1.8, zIndex = 3 }
	)
	local heroList = Instance.new("ScrollingFrame")
	heroList.Name = "HeroList"
	heroList.BackgroundColor3 = COLORS.Track
	heroList.BackgroundTransparency = 0.25
	heroList.BorderSizePixel = 0
	heroList.Position = UDim2.fromScale(0.03, 0.1)
	heroList.Size = UDim2.fromScale(0.94, 0.88)
	heroList.ScrollingDirection = Enum.ScrollingDirection.Y
	heroList.ScrollBarThickness = 6
	heroList.ScrollBarImageColor3 = COLORS.Gold
	heroList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	heroList.CanvasSize = UDim2.new()
	heroList.ZIndex = 3
	heroList.Parent = left
	SuperheroTheme.stroke(heroList, COLORS.Ink, 1.6)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = heroList
	local heroGrid = Instance.new("UIGridLayout")
	heroGrid.SortOrder = Enum.SortOrder.LayoutOrder
	heroGrid.CellPadding = UDim2.fromOffset(6, 6)
	heroGrid.Parent = heroList
	heroList:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = (heroList.AbsoluteSize.X - 12 - heroList.ScrollBarThickness - 6 * (HERO_COLUMNS - 1))
			/ HERO_COLUMNS
		heroGrid.CellSize = UDim2.fromOffset(width, width * 1.2)
	end)
	local noHeroes = SuperheroTheme.text(
		"NoHeroes",
		"RECRUIT HEROES IN SUMMON FIRST!",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.4),
		UDim2.fromScale(0.84, 0.1),
		left,
		{ strokeThickness = 1.2, zIndex = 4 }
	)
	noHeroes.Visible = false

	-- === MIDDLE: the hero's emblem and the roll ===
	local middle = panel("Emblem", 0.355, 0.345, COLORS.GoldLight, root)
	local heroName = SuperheroTheme.text(
		"HeroName",
		"PICK A HERO",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.015),
		UDim2.fromScale(0.9, 0.07),
		middle,
		{ strokeThickness = 1.8, zIndex = 3 }
	)
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.33)
	glow.Size = UDim2.fromScale(0.5, 0.5)
	glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glow.BackgroundColor3 = COLORS.Steel
	glow.BackgroundTransparency = 0.88
	glow.BorderSizePixel = 0
	glow.ZIndex = 2
	glow.Parent = middle
	SuperheroTheme.corner(glow, 999)
	local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.33), UDim2.fromScale(0.5, 0.46), middle, true)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 3
	local artScale = Instance.new("UIScale")
	artScale.Parent = art
	local noEmblem = SuperheroTheme.text(
		"NoEmblem",
		"NO EMBLEM YET\nROLL TO GET ONE!",
		COLORS.Muted,
		UDim2.fromScale(0.15, 0.27),
		UDim2.fromScale(0.7, 0.12),
		middle,
		{ strokeThickness = 1.4, zIndex = 4 }
	)
	local stamp = SuperheroTheme.text(
		"Stamp",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.47),
		UDim2.fromScale(0.9, 0.09),
		middle,
		{ strokeThickness = 2.4, zIndex = 6 }
	)
	stamp.Rotation = -6
	stamp.Visible = false
	local emblemName = SuperheroTheme.text(
		"EmblemName",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.585),
		UDim2.fromScale(0.92, 0.07),
		middle,
		{ strokeThickness = 1.8, zIndex = 3 }
	)
	local rarityLabel = SuperheroTheme.text(
		"Rarity",
		"",
		COLORS.White,
		UDim2.fromScale(0.25, 0.655),
		UDim2.fromScale(0.5, 0.045),
		middle,
		{ strokeThickness = 1.2, zIndex = 3 }
	)
	local stats = statsBlock(UDim2.fromScale(0.04, 0.705), UDim2.fromScale(0.92, 0.12), middle, 3, true)
	local resultLabel = SuperheroTheme.text(
		"Result",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.83),
		UDim2.fromScale(0.92, 0.045),
		middle,
		{ strokeThickness = 1.2, zIndex = 3 }
	)
	local rollButton = SuperheroTheme.arcadeButton({
		name = "Roll",
		text = "ROLL  x1",
		position = UDim2.fromScale(0.04, 0.885),
		size = UDim2.fromScale(0.5, 0.1),
		parent = middle,
		palette = ROLL_PALETTE,
		zIndex = 4,
	})
	local autoButton = SuperheroTheme.arcadeButton({
		name = "Auto",
		text = "AUTO",
		position = UDim2.fromScale(0.58, 0.885),
		size = UDim2.fromScale(0.38, 0.1),
		parent = middle,
		palette = SuperheroTheme.PALETTES.AutoOff,
		zIndex = 4,
	})

	-- === RIGHT: tokens, AUTO SKIP, the pity and ALL EMBLEMS ===
	local right = panel("Rolls", 0.715, 0.285, COLORS.PurpleLight, root)
	local tokenBox = Instance.new("Frame")
	tokenBox.Name = "Tokens"
	tokenBox.BackgroundColor3 = COLORS.Inset
	tokenBox.BorderSizePixel = 0
	tokenBox.Position = UDim2.fromScale(0.05, 0.02)
	tokenBox.Size = UDim2.fromScale(0.9, 0.14)
	tokenBox.ZIndex = 3
	tokenBox.Parent = right
	SuperheroTheme.corner(tokenBox, 3)
	SuperheroTheme.stroke(tokenBox, COLORS.Gold, 1.8)
	SuperheroTheme.text(
		"Title",
		"EMBLEM TOKENS",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.36),
		tokenBox,
		{ strokeThickness = 1.2, zIndex = 4 }
	)
	local tokensLabel = SuperheroTheme.text(
		"Count",
		"0",
		COLORS.White,
		UDim2.fromScale(0.05, 0.44),
		UDim2.fromScale(0.9, 0.5),
		tokenBox,
		{ strokeThickness = 1.6, zIndex = 4 }
	)

	SuperheroTheme.text(
		"SkipTitle",
		"AUTO SKIP",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.19),
		UDim2.fromScale(0.9, 0.06),
		right,
		{ strokeThickness = 1.6, zIndex = 3 }
	)
	SuperheroTheme.text(
		"SkipHint",
		"TICKED RARITIES WON'T REPLACE YOUR EMBLEM",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.25),
		UDim2.fromScale(0.9, 0.05),
		right,
		{ strokeThickness = 1, zIndex = 3 }
	).TextWrapped =
		true

	local page: EmblemsPage
	local skipRows: { SkipRow } = {}
	for index, rarity in EmblemConfig.RARITIES do
		local color = COLORS.Rarity[rarity] or COLORS.Steel
		local row = Instance.new("TextButton")
		row.Name = `Skip{rarity}`
		row.Text = ""
		row.AutoButtonColor = false
		row.BackgroundColor3 = COLORS.Inset
		row.BackgroundTransparency = 0.2
		row.BorderSizePixel = 0
		row.Position = UDim2.fromScale(0.05, 0.315 + (index - 1) * 0.082)
		row.Size = UDim2.fromScale(0.9, 0.07)
		row.ZIndex = 3
		row.Parent = right
		SuperheroTheme.corner(row, 3)
		SuperheroTheme.stroke(row, COLORS.SteelDeep, 1.4)

		local box = Instance.new("Frame")
		box.Name = "Box"
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0.03, 0.5)
		box.Size = UDim2.fromScale(0.7, 0.7)
		box.SizeConstraint = Enum.SizeConstraint.RelativeYY
		box.BackgroundColor3 = COLORS.Track
		box.BorderSizePixel = 0
		box.ZIndex = 4
		box.Parent = row
		SuperheroTheme.corner(box, 2)
		SuperheroTheme.stroke(box, color, 1.6)
		local tick = SuperheroTheme.text(
			"Tick",
			"X",
			COLORS.White,
			UDim2.fromScale(0.1, 0.1),
			UDim2.fromScale(0.8, 0.8),
			box,
			{ strokeThickness = 1.2, zIndex = 5 }
		)
		tick.Visible = false

		SuperheroTheme.text(
			"Rarity",
			string.upper(rarity),
			color,
			UDim2.fromScale(0.16, 0.15),
			UDim2.fromScale(0.48, 0.7),
			row,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 4 }
		)
		SuperheroTheme.text(
			"Odds",
			MenuKit.percent(EmblemConfig.ODDS[rarity]),
			COLORS.OffWhite,
			UDim2.fromScale(0.62, 0.15),
			UDim2.fromScale(0.35, 0.7),
			row,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 4 }
		)
		table.insert(skipRows, { rarity = rarity, tick = tick, box = box })

		row.Activated:Connect(function()
			local at = table.find(page.skip, rarity)
			if at then
				table.remove(page.skip, at)
			else
				table.insert(page.skip, rarity)
			end
			refreshSide(page)
			page.callbacks.onSkip(table.clone(page.skip))
		end)
	end

	local pityLabel = SuperheroTheme.text(
		"Pity",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.05, 0.74),
		UDim2.fromScale(0.9, 0.06),
		right,
		{ strokeThickness = 1.2, zIndex = 3 }
	)
	pityLabel.TextWrapped = true
	local allButton = SuperheroTheme.arcadeButton({
		name = "AllEmblems",
		text = "ALL EMBLEMS",
		position = UDim2.fromScale(0.05, 0.86),
		size = UDim2.fromScale(0.9, 0.12),
		parent = right,
		palette = ALL_PALETTE,
		zIndex = 4,
	})

	local allOverlay, _allList, allCards, allClose = buildAllOverlay(root)

	page = {
		callbacks = callbacks,
		root = root,
		heroList = heroList,
		heroGrid = heroGrid,
		heroTiles = {},
		noHeroes = noHeroes,
		heroName = heroName,
		glow = glow,
		art = art,
		artScale = artScale,
		noEmblem = noEmblem,
		stamp = stamp,
		emblemName = emblemName,
		rarityLabel = rarityLabel,
		stats = stats,
		resultLabel = resultLabel,
		rollButton = rollButton,
		autoButton = autoButton,
		tokensLabel = tokensLabel,
		skipRows = skipRows,
		pityLabel = pityLabel,
		allOverlay = allOverlay,
		allCards = allCards,
		view = nil,
		order = order,
		selectedHero = nil,
		skip = {},
		rolling = false,
		rollStarted = 0,
		version = 0,
		auto = false,
	}

	for _, heroId in order do
		local tile = buildHeroTile(heroId, heroList)
		page.heroTiles[heroId] = tile
		tile.button.Activated:Connect(function()
			EmblemsPage.select(page, heroId)
		end)
	end

	rollButton.root.Activated:Connect(function()
		stopAuto(page)
		roll(page)
	end)
	autoButton.root.Activated:Connect(function()
		if page.auto then
			stopAuto(page)
			return
		end
		local view = page.view
		if page.selectedHero == nil or view == nil or view.emblemTokens < 1 then
			return
		end
		page.auto = true
		refreshButtons(page)
		roll(page)
	end)
	allButton.root.Activated:Connect(function()
		refresh(page)
		allOverlay.Visible = true
	end)
	allClose.Activated:Connect(function()
		allOverlay.Visible = false
	end)

	return page
end

-- New numbers from the server.
function EmblemsPage.setData(page: EmblemsPage, view: PlayerView)
	page.view = view
	page.skip = table.clone(view.emblemSkip)
	if page.selectedHero and view.heroes[page.selectedHero] == nil then
		page.selectedHero = nil
	end
	refresh(page)
end

-- Shows `heroId`'s emblem (a hero the player owns), or the first owned hero for nil.
function EmblemsPage.select(page: EmblemsPage, heroId: string?)
	local view = page.view
	if heroId == nil or view == nil or view.heroes[heroId] == nil then
		heroId = page.selectedHero or ownedHeroes(page)[1]
	end
	if heroId ~= page.selectedHero then
		stopAuto(page)
		page.rolling = false
		page.version += 1
		page.stamp.Visible = false
		setResult(page, "", COLORS.Muted)
	end
	page.selectedHero = heroId
	refresh(page)
end

-- Stops AUTO and closes ALL EMBLEMS (the page was hidden or the menu closed).
function EmblemsPage.stop(page: EmblemsPage)
	stopAuto(page)
	page.allOverlay.Visible = false
end

-- The server's answer to a roll (EmblemService): "Rolled" with the hero, the emblem and whether it
-- was kept, or "Refused".
function EmblemsPage.answered(page: EmblemsPage, kind: string, heroId: any, emblemId: any, kept: any)
	if kind == "Rolled" and typeof(heroId) == "string" and typeof(emblemId) == "string" then
		local mine = page.version
		local wait = MIN_ROLL_TIME - (os.clock() - page.rollStarted)
		local function go()
			if page.version == mine then
				land(page, heroId, emblemId, kept == true)
			end
		end
		if wait > 0 then
			task.delay(wait, go)
		else
			go()
		end
	elseif kind == "Refused" then
		page.rolling = false
		page.version += 1
		stopAuto(page)
		refresh(page)
	end
end

return EmblemsPage
