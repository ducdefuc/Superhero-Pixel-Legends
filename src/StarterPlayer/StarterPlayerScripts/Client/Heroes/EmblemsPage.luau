--!strict
-- Heroes > UPGRADE > EMBLEMS: pick a hero on the left, roll its emblem in the middle (with ROLL x1
-- or AUTO, which opens the AUTO ROLL sub-screen for ROLL UNTIL / INSTANT CREST ROLL), and browse
-- every emblem's art, rarity, drop rate and stats directly in the right-side showcase.
-- The hero details' EMBLEM slot opens this page on its hero (HeroesMenu.openEmblems).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local EmblemEffects = require(script.Parent.EmblemEffects)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

local BY_RARITY = EmblemStats.byRarity()
-- Every emblem, rarest first (right-side showcase, and the pictures a roll flickers through).
local ALL_EMBLEMS: { string } = {}
for index = #EmblemConfig.RARITIES, 1, -1 do
	for _, emblemId in BY_RARITY[EmblemConfig.RARITIES[index]] do
		table.insert(ALL_EMBLEMS, emblemId)
	end
end

local HERO_COLUMNS = 4
-- A roll flickers through emblems at least this long, so even a fast answer reads as a roll.
local MIN_ROLL_TIME = 0.22
local FLICKER_STEP = 0.05
-- How long a skipped roll shows before the hero's own emblem comes back.
local SKIPPED_HOLD = 0.55

local ROLL_PALETTE = SuperheroTheme.BUTTONS.Gold
local DISABLED_PALETTE = SuperheroTheme.BUTTONS.Disabled

export type Callbacks = {
	-- `target`: what ROLL UNTIL rolls for (a rarity or an emblem id), nil for one roll.
	onRoll: (heroId: string, target: string?) -> (),
	onOpenAuto: (heroId: string) -> (),
}

type HeroTile = {
	button: TextButton,
	stroke: UIStroke,
	art: ImageLabel,
	emblem: ImageLabel,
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

type ShowcaseCard = {
	emblemId: string,
	rarity: string,
	root: Frame,
	rimStroke: UIStroke,
	wornTag: TextLabel,
}

export type EmblemsPage = {
	callbacks: Callbacks,
	root: Frame,
	heroList: ScrollingFrame,
	heroGrid: UIGridLayout,
	heroTiles: { [string]: HeroTile },
	noHeroes: TextLabel,
	heroName: TextLabel,
	tokensLabel: TextLabel,
	pityLabel: TextLabel,
	effects: EmblemEffects.EmblemEffects,
	art: ImageLabel,
	artScale: UIScale,
	noEmblem: TextLabel,
	stamp: TextLabel,
	emblemName: TextLabel,
	rarityBadge: SuperheroTheme.RarityBadge,
	stats: StatsBlock,
	resultLabel: TextLabel,
	rollButton: SuperheroTheme.ArcadeButton,
	autoButton: SuperheroTheme.ArcadeButton,
	showcaseCards: { ShowcaseCard },
	-- State
	view: PlayerView?,
	order: { string },
	selectedHero: string?,
	rolling: boolean,
	rollStarted: number,
	-- Bumped by every roll and every landing, so a delayed step can tell it's stale.
	version: number,
	auto: boolean,
	-- What ROLL UNTIL rolls for: a rarity (it or better) or an emblem id (only that one).
	autoTarget: string?,
}

local EmblemsPage = {}

-- An emblem card's stats: beside its picture, or, in a list narrower than this (a phone), under it with
-- this many pixels a line.
local STATS_AT, STATS_SIZE = UDim2.fromScale(0.275, 0.518), UDim2.fromScale(0.7, 0.422)
local NARROW_LIST, NARROW_LINE = 240, 10

type CardLayout = {
	emblemId: string,
	root: Frame,
	well: Frame,
	info: Frame,
	stats: StatsBlock,
	lines: number,
}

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

local function rarityTextColor(rarity: string): Color3
	if rarity == "Secret" then
		return Color3.fromRGB(224, 130, 255)
	elseif rarity == "Divine" then
		return COLORS.GoldLight
	end
	return COLORS.Rarity[rarity] or COLORS.White
end

local function targetColor(target: string): Color3
	local emblem = EmblemDefinitions[target]
	return rarityTextColor(if emblem then emblem.rarity else target)
end

local function targetDisplay(target: string): string
	local emblem = EmblemDefinitions[target]
	if emblem then
		return emblem.name
	elseif target == "Secret" then
		return "SECRET"
	end
	return `{string.upper(target)}+`
end

local function statsColumn(name: string, parent: Frame, zIndex: number, align: Enum.TextXAlignment): TextLabel
	local label = SuperheroTheme.text(
		name,
		"",
		COLORS.EmeraldLight,
		UDim2.new(),
		UDim2.fromScale(1, 1),
		parent,
		{ align = align, strokeThickness = 1.2, zIndex = zIndex }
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

local function statsBlock(
	position: UDim2,
	size: UDim2,
	parent: Instance,
	zIndex: number,
	split: boolean,
	align: Enum.TextXAlignment?,
	minLines: number?
): StatsBlock
	local frame = Instance.new("Frame")
	frame.Name = "Stats"
	frame.BackgroundTransparency = 1
	frame.Position = position
	frame.Size = size
	frame.ZIndex = zIndex
	frame.Parent = parent
	local textAlign = align or Enum.TextXAlignment.Center
	local block: StatsBlock = {
		frame = frame,
		left = statsColumn("Left", frame, zIndex, textAlign),
		right = statsColumn("Right", frame, zIndex, textAlign),
		split = split,
		lines = minLines or (if split then 3 else 4),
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

-- Shows `emblemId` (or none) in the center spotlight, with its name, rarity badge and stats.
local function showEmblem(page: EmblemsPage, emblemId: string?)
	local definition = if emblemId then EmblemDefinitions[emblemId] else nil
	MenuKit.showEmblem(page.art, if definition then emblemId else nil)
	page.noEmblem.Visible = definition == nil
	if definition and emblemId then
		EmblemEffects.setRarity(page.effects, definition.rarity)
		page.emblemName.Text = definition.name
		page.emblemName.TextColor3 = rarityTextColor(definition.rarity)
		page.rarityBadge.root.Visible = true
		SuperheroTheme.setRarityBadge(page.rarityBadge, definition.rarity)
		showStats(page.stats, emblemId)
	else
		EmblemEffects.setRarity(page.effects, nil)
		page.emblemName.Text = ""
		page.rarityBadge.root.Visible = false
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
			then SuperheroTheme.BUTTONS.Red
			elseif page.selectedHero ~= nil then SuperheroTheme.BUTTONS.Cyan
			else DISABLED_PALETTE
	)
	page.autoButton.setText(if page.auto then "STOP" else "AUTO")
end

local function refreshMeta(page: EmblemsPage)
	local view = page.view
	page.tokensLabel.Text = SuperheroTheme.withCommas(if view then view.emblemTokens else 0)
	local left = EmblemConfig.PITY_ROLLS - (if view then view.emblemPity else 0)
	page.pityLabel.Text = `SECRET GUARANTEED IN {SuperheroTheme.withCommas(math.max(left, 1))} ROLLS`
end

local function refreshHeroes(page: EmblemsPage)
	local view = page.view
	local list = ownedHeroes(page)
	for heroId, tile in page.heroTiles do
		local index = table.find(list, heroId)
		tile.button.Visible = index ~= nil
		if index and view then
			tile.button.LayoutOrder = index
			MenuKit.showArt(tile.art, heroId, true, false, view.heroes[heroId].skin)
			local emblemId = view.emblems[heroId]
			local definition = if emblemId then EmblemDefinitions[emblemId] else nil
			MenuKit.showEmblem(tile.emblem, if definition then emblemId else nil)
			local selected = page.selectedHero == heroId
			tile.stroke.Color = if selected
				then COLORS.GoldLight
				elseif definition then rarityTextColor(definition.rarity)
				else COLORS.SteelDeep
			tile.stroke.Thickness = if selected then 3 else 1.8
		end
	end
	page.noHeroes.Visible = #list == 0
end

local function refreshShowcase(page: EmblemsPage)
	local view = page.view
	local heroId = page.selectedHero
	local wornId = if heroId and view then view.emblems[heroId] else nil
	for _, card in page.showcaseCards do
		local isWorn = wornId ~= nil and wornId == card.emblemId
		card.wornTag.Visible = isWorn
		card.rimStroke.Color = if isWorn then COLORS.GoldLight else COLORS.Ink
		card.rimStroke.Thickness = if isWorn then 2.6 else 1.6
	end
end

-- Everything but the big picture while a roll is flickering.
local function refresh(page: EmblemsPage)
	local view = page.view
	local heroId = page.selectedHero
	refreshHeroes(page)
	refreshMeta(page)
	refreshButtons(page)
	refreshShowcase(page)
	if heroId and view then
		local hero = view.heroes[heroId]
		page.heroName.Text = string.upper(HeroStats.displayName(heroId, hero ~= nil and hero.ascended))
		page.heroName.TextColor3 = Skins.color(heroId, if hero then hero.skin else nil):Lerp(COLORS.White, 0.35)
		if not page.rolling then
			showEmblem(page, view.emblems[heroId])
		end
	else
		page.heroName.Text = "PICK A HERO"
		page.heroName.TextColor3 = COLORS.Muted
		showEmblem(page, nil)
	end
end

local function setResult(page: EmblemsPage, text: string, color: Color3)
	page.resultLabel.Text = text
	page.resultLabel.TextColor3 = color
end

local function stopAuto(page: EmblemsPage)
	if page.auto or page.autoTarget ~= nil then
		page.auto = false
		page.autoTarget = nil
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
		SoundPlayer.play("ui_error")
		setResult(page, "OUT OF TOKENS: DEFEATED ENEMIES DROP THEM", COLORS.CrimsonLight)
		return
	end
	page.rolling = true
	page.rollStarted = os.clock()
	page.version += 1
	local mine = page.version
	page.stamp.Visible = false
	page.noEmblem.Visible = false
	EmblemEffects.setRolling(page.effects, true)
	task.spawn(function()
		local step = 0
		while page.rolling and page.version == mine do
			step += 1
			MenuKit.showEmblem(page.art, ALL_EMBLEMS[(step * 5) % #ALL_EMBLEMS + 1])
			SoundPlayer.play("emblem_roll_tick")
			task.wait(FLICKER_STEP)
		end
	end)
	page.callbacks.onRoll(heroId, if page.auto then page.autoTarget else nil)
end

local function pop(page: EmblemsPage, rarity: string, emblemId: string)
	local big = (MenuKit.RARITY_RANK[rarity] or 0) >= MenuKit.RARITY_RANK.Legendary
	page.artScale.Scale = if big then 0.55 else 0.72
	TweenService:Create(page.artScale, TweenInfo.new(if big then 0.28 else 0.20, Enum.EasingStyle.Back), { Scale = 1 })
		:Play()
	EmblemEffects.playHit(page.effects, rarity, emblemId)
	-- Legendary gets the inline comic stamp (Mythic & Secret launch full-modal cinematic banners).
	if rarity == "Legendary" then
		page.stamp.Text = MenuKit.RARITY_STAMPS[rarity] or ""
		page.stamp.TextColor3 = rarityTextColor(rarity)
		page.stamp.Visible = true
		local mine = page.version
		task.delay(1.3, function()
			if page.version == mine then
				page.stamp.Visible = false
			end
		end)
	end
end

-- The server's roll lands: show it, then continue ROLL UNTIL or settle on the hero's emblem.
local function land(page: EmblemsPage, heroId: string, emblemId: string, kept: boolean)
	page.rolling = false
	page.version += 1
	local mine = page.version
	EmblemEffects.setRolling(page.effects, false)
	local definition = EmblemDefinitions[emblemId]
	if heroId ~= page.selectedHero or definition == nil then
		refresh(page)
		return
	end
	showEmblem(page, emblemId)
	pop(page, definition.rarity, emblemId)
	local color = rarityTextColor(definition.rarity)
	if page.auto and page.autoTarget then
		if EmblemStats.hitsTarget(page.autoTarget, emblemId) then
			page.auto = false
			page.autoTarget = nil
			SoundPlayer.playEmblemHit(definition.rarity)
			setResult(page, `TARGET HIT: {definition.name}!`, color)
		elseif kept and EmblemStats.rank(emblemId) > EmblemStats.rank(page.autoTarget) then
			-- Rolling for one emblem, and the hero got a rarer one: going on would swap it for the target.
			page.auto = false
			page.autoTarget = nil
			SoundPlayer.playEmblemHit(definition.rarity)
			setResult(page, `EVEN RARER: {definition.name}! AUTO ROLL STOPPED`, color)
		elseif kept then
			SoundPlayer.playEmblemHit(definition.rarity)
			setResult(page, `UPGRADED: {definition.name} • ROLLING FOR {targetDisplay(page.autoTarget)}`, color)
		else
			SoundPlayer.play("emblem_skip")
			setResult(
				page,
				`{definition.name} ({string.upper(definition.rarity)}) • ROLLING FOR {targetDisplay(page.autoTarget)}`,
				COLORS.Muted
			)
		end
	elseif kept then
		SoundPlayer.playEmblemHit(definition.rarity)
		setResult(page, `NEW EMBLEM: {definition.name}!`, color)
	else
		SoundPlayer.play("emblem_skip")
		setResult(page, `{definition.name} ({string.upper(definition.rarity)}): SKIPPED`, COLORS.Muted)
	end
	refreshButtons(page)
	refreshShowcase(page)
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
	return { button = button, stroke = stroke, art = art, emblem = emblem }
end

local function buildShowcase(right: Frame): { ShowcaseCard }
	SuperheroTheme.text(
		"Title",
		"EMBLEMS",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.015),
		UDim2.fromScale(0.56, 0.068),
		right,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 3 }
	)
	SuperheroTheme.text(
		"Total",
		`{#ALL_EMBLEMS} TOTAL`,
		COLORS.Muted,
		UDim2.fromScale(0.60, 0.025),
		UDim2.fromScale(0.36, 0.050),
		right,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 3 }
	)

	local list = Instance.new("ScrollingFrame")
	list.Name = "ShowcaseList"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.03, 0.095)
	list.Size = UDim2.fromScale(0.94, 0.885)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 3
	list.Parent = right
	SuperheroTheme.stroke(list, COLORS.Ink, 1.6)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = list

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list

	local cards: { ShowcaseCard } = {}
	local layouts: { CardLayout } = {}
	for index, emblemId in ALL_EMBLEMS do
		local definition = EmblemDefinitions[emblemId]
		local rarity = definition.rarity
		local count = #BY_RARITY[rarity]
		local odds = MenuKit.percent((EmblemConfig.ODDS[rarity] or 0) / math.max(count, 1))

		local card = Instance.new("Frame")
		card.Name = emblemId
		card.LayoutOrder = index
		card.BackgroundColor3 = COLORS.White
		card.BorderSizePixel = 0
		card.Size = UDim2.new(1, 0, 0, 96)
		card.ZIndex = 4
		card.Parent = list
		SuperheroTheme.corner(card, 4)
		local rimGradient = SuperheroTheme.gradient(card, COLORS.SteelLight, COLORS.SteelDeep, 90)
		SuperheroTheme.styleRarityRim(rimGradient, rarity)
		local rimStroke = SuperheroTheme.stroke(card, COLORS.Ink, 1.6)

		local plate = Instance.new("Frame")
		plate.Name = "Plate"
		plate.BackgroundColor3 = COLORS.White
		plate.BorderSizePixel = 0
		plate.Position = UDim2.fromOffset(3, 3)
		plate.Size = UDim2.new(1, -6, 1, -6)
		plate.ClipsDescendants = true
		plate.ZIndex = 5
		plate.Parent = card
		SuperheroTheme.corner(plate, 3)
		local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
		SuperheroTheme.styleRarityPlate(plateGradient, rarity)

		-- Left square icon well
		local iconWell = Instance.new("Frame")
		iconWell.Name = "IconWell"
		iconWell.AnchorPoint = Vector2.new(0, 0.5)
		iconWell.Position = UDim2.fromScale(0.025, 0.5)
		iconWell.Size = UDim2.fromScale(0.24, 0.84)
		iconWell.BackgroundColor3 = COLORS.Inset
		iconWell.BackgroundTransparency = 0.15
		iconWell.BorderSizePixel = 0
		iconWell.ZIndex = 6
		iconWell.Parent = plate
		SuperheroTheme.corner(iconWell, 3)
		SuperheroTheme.stroke(iconWell, rarityTextColor(rarity):Lerp(COLORS.Ink, 0.35), 1.4)
		local iconAspect = Instance.new("UIAspectRatioConstraint")
		iconAspect.AspectRatio = 1
		iconAspect.Parent = iconWell

		local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.88, 0.88), iconWell, true)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.ZIndex = 7
		MenuKit.showEmblem(art, emblemId)

		-- Right info column
		local info = Instance.new("Frame")
		info.Name = "Info"
		info.BackgroundTransparency = 1
		info.Position = UDim2.fromScale(0.275, 0.06)
		info.Size = UDim2.fromScale(0.70, 0.88)
		info.ZIndex = 6
		info.Parent = plate

		SuperheroTheme.text(
			"Name",
			definition.name,
			rarityTextColor(rarity),
			UDim2.fromScale(0, 0),
			UDim2.fromScale(0.62, 0.30),
			info,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
		)

		local badge = SuperheroTheme.rarityBadge({
			name = "RarityBadge",
			position = UDim2.fromScale(0.64, 0.02),
			size = UDim2.fromScale(0.36, 0.26),
			parent = info,
			cornerPixels = 2,
			strokeThickness = 1.2,
			textStrokeThickness = 1.2,
			zIndex = 7,
		})
		SuperheroTheme.setRarityBadge(badge, rarity)

		SuperheroTheme.text(
			"Odds",
			`CHANCE: {odds}`,
			COLORS.Muted,
			UDim2.fromScale(0, 0.31),
			UDim2.fromScale(0.62, 0.19),
			info,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 7 }
		)

		local wornTag = SuperheroTheme.text(
			"Worn",
			"EQUIPPED",
			COLORS.GoldLight,
			UDim2.fromScale(0.64, 0.31),
			UDim2.fromScale(0.36, 0.19),
			info,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 7 }
		)
		wornTag.Visible = false

		-- On the plate, as sizeCards moves it under the picture when the list is narrow.
		local stats = statsBlock(STATS_AT, STATS_SIZE, plate, 7, true, Enum.TextXAlignment.Left, 2)
		showStats(stats, emblemId)

		table.insert(cards, {
			emblemId = emblemId,
			rarity = rarity,
			root = card,
			rimStroke = rimStroke,
			wornTag = wornTag,
		})
		table.insert(layouts, {
			emblemId = emblemId,
			root = card,
			well = iconWell,
			info = info,
			stats = stats,
			lines = #EmblemStats.describe(emblemId),
		})
	end

	local function sizeCards()
		local w = list.AbsoluteSize.X - 22
		if w <= 0 then
			return
		end
		local h = math.clamp(math.floor(w * 0.315), 82, 128)
		for _, item in layouts do
			-- Four or more stats in two columns came out 5 pixels tall on a phone, so there they get the
			-- whole width in one column, under the picture and name.
			local under = w < NARROW_LIST and item.lines > 3
			local total = if under then h + item.lines * NARROW_LINE else h
			local top = h / total
			item.root.Size = UDim2.new(1, 0, 0, total)
			item.well.Position = UDim2.fromScale(0.025, 0.5 * top)
			item.well.Size = UDim2.fromScale(0.24, 0.84 * top)
			item.info.Position = UDim2.fromScale(0.275, 0.06 * top)
			item.info.Size = UDim2.fromScale(0.70, 0.88 * top)
			item.stats.split = not under
			item.stats.lines = if under then item.lines else 2
			item.stats.frame.Position = if under then UDim2.fromScale(0.04, 0.78 * top) else STATS_AT
			item.stats.frame.Size = if under then UDim2.fromScale(0.94, 0.97 - 0.78 * top) else STATS_SIZE
			showStats(item.stats, item.emblemId)
		end
	end
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeCards)
	sizeCards()

	return cards
end

function EmblemsPage.create(parent: Frame, order: { string }, callbacks: Callbacks): EmblemsPage
	local root = Instance.new("Frame")
	root.Name = "EmblemsPage"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 5
	root.Parent = parent

	-- === LEFT: the heroes to pick from ===
	local left = panel("Heroes", 0, 0.305, COLORS.CyanLight, root)
	SuperheroTheme.text(
		"Title",
		"PICK A HERO",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.015),
		UDim2.fromScale(0.92, 0.068),
		left,
		{ strokeThickness = 1.8, zIndex = 3 }
	)
	local heroList = Instance.new("ScrollingFrame")
	heroList.Name = "HeroList"
	heroList.BackgroundColor3 = COLORS.Track
	heroList.BackgroundTransparency = 0.25
	heroList.BorderSizePixel = 0
	heroList.Position = UDim2.fromScale(0.03, 0.095)
	heroList.Size = UDim2.fromScale(0.94, 0.885)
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
	heroGrid.CellPadding = UDim2.fromOffset(5, 5)
	heroGrid.Parent = heroList
	heroList:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = (heroList.AbsoluteSize.X - 12 - heroList.ScrollBarThickness - 5 * (HERO_COLUMNS - 1))
			/ HERO_COLUMNS
		heroGrid.CellSize = UDim2.fromOffset(width, width * 1.2)
	end)
	local noHeroes = SuperheroTheme.text(
		"NoHeroes",
		"RECRUIT HEROES IN THE VAULT FIRST!",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.4),
		UDim2.fromScale(0.84, 0.1),
		left,
		{ strokeThickness = 1.2, zIndex = 4 }
	)
	noHeroes.Visible = false

	-- === MIDDLE: the hero's emblem spotlight, token chip, pity, and ROLL / AUTO ===
	local middle = panel("Emblem", 0.318, 0.328, COLORS.GoldLight, root)
	local heroName = SuperheroTheme.text(
		"HeroName",
		"PICK A HERO",
		COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.015),
		UDim2.fromScale(0.56, 0.068),
		middle,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 3 }
	)

	-- Compact Emblem Token chip in top-right of the roll panel
	local tokenChip = Instance.new("Frame")
	tokenChip.Name = "TokensChip"
	tokenChip.BackgroundColor3 = COLORS.Inset
	tokenChip.BorderSizePixel = 0
	tokenChip.Position = UDim2.fromScale(0.62, 0.018)
	tokenChip.Size = UDim2.fromScale(0.34, 0.064)
	tokenChip.ZIndex = 3
	tokenChip.Parent = middle
	SuperheroTheme.corner(tokenChip, 3)
	SuperheroTheme.stroke(tokenChip, COLORS.Gold, 1.5)

	local tokenIcon = SuperheroTheme.icon(
		"Icon",
		UiIcons.Emblem,
		UDim2.fromScale(0.06, 0.5),
		UDim2.fromScale(0.26, 0.80),
		tokenChip,
		true
	)
	tokenIcon.AnchorPoint = Vector2.new(0, 0.5)
	tokenIcon.ZIndex = 4

	local tokensLabel = SuperheroTheme.text(
		"Count",
		"0",
		COLORS.GoldLight,
		UDim2.fromScale(0.34, 0.10),
		UDim2.fromScale(0.60, 0.80),
		tokenChip,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 4 }
	)

	local pityLabel = SuperheroTheme.text(
		"Pity",
		"",
		Color3.fromRGB(218, 136, 255),
		UDim2.fromScale(0.04, 0.092),
		UDim2.fromScale(0.92, 0.036),
		middle,
		{ strokeThickness = 1.2, zIndex = 3 }
	)

	-- Clipped comic-tech Energy Altar stage behind the emblem (replaces the flat circle)
	local stage = Instance.new("Frame")
	stage.Name = "EmblemStage"
	stage.BackgroundTransparency = 1
	stage.ClipsDescendants = true
	stage.Position = UDim2.fromScale(0.03, 0.135)
	stage.Size = UDim2.fromScale(0.94, 0.43)
	stage.ZIndex = 2
	stage.Parent = middle

	local effects = EmblemEffects.create(stage, root, root)

	local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.76, 0.76), stage, true)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.SizeConstraint = Enum.SizeConstraint.RelativeYY
	art.ZIndex = 5
	local artScale = Instance.new("UIScale")
	artScale.Parent = art

	local noEmblem = SuperheroTheme.text(
		"NoEmblem",
		"NO EMBLEM YET\nROLL TO GET ONE!",
		COLORS.Muted,
		UDim2.fromScale(0.10, 0.34),
		UDim2.fromScale(0.80, 0.32),
		stage,
		{ strokeThickness = 1.5, zIndex = 6 }
	)
	local stamp = SuperheroTheme.text(
		"Stamp",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.74),
		UDim2.fromScale(0.9, 0.22),
		stage,
		{ strokeThickness = 2.4, zIndex = 8 }
	)
	stamp.Rotation = -6
	stamp.Visible = false

	local emblemName = SuperheroTheme.text(
		"EmblemName",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.57),
		UDim2.fromScale(0.92, 0.062),
		middle,
		{ strokeThickness = 1.8, zIndex = 3 }
	)
	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "RarityBadge",
		position = UDim2.fromScale(0.26, 0.638),
		size = UDim2.fromScale(0.48, 0.048),
		parent = middle,
		cornerPixels = 3,
		strokeThickness = 1.4,
		textStrokeThickness = 1.4,
		zIndex = 3,
	})
	rarityBadge.root.Visible = false

	local stats = statsBlock(UDim2.fromScale(0.04, 0.696), UDim2.fromScale(0.92, 0.122), middle, 3, true)
	local resultLabel = SuperheroTheme.text(
		"Result",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.824),
		UDim2.fromScale(0.92, 0.045),
		middle,
		{ strokeThickness = 1.2, zIndex = 3 }
	)
	local rollButton = SuperheroTheme.arcadeButton({
		name = "Roll",
		text = "ROLL  x1",
		position = UDim2.fromScale(0.04, 0.878),
		size = UDim2.fromScale(0.51, 0.105),
		parent = middle,
		palette = ROLL_PALETTE,
		zIndex = 4,
	})
	local autoButton = SuperheroTheme.arcadeButton({
		name = "Auto",
		text = "AUTO",
		position = UDim2.fromScale(0.58, 0.878),
		size = UDim2.fromScale(0.38, 0.105),
		parent = middle,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 4,
	})

	-- === RIGHT: direct showcase of all emblems (rarity, chance & stats) ===
	local right = panel("Showcase", 0.659, 0.341, COLORS.PurpleLight, root)
	local showcaseCards = buildShowcase(right)

	local page: EmblemsPage = {
		callbacks = callbacks,
		root = root,
		heroList = heroList,
		heroGrid = heroGrid,
		heroTiles = {},
		noHeroes = noHeroes,
		heroName = heroName,
		tokensLabel = tokensLabel,
		pityLabel = pityLabel,
		effects = effects,
		art = art,
		artScale = artScale,
		noEmblem = noEmblem,
		stamp = stamp,
		emblemName = emblemName,
		rarityBadge = rarityBadge,
		stats = stats,
		resultLabel = resultLabel,
		rollButton = rollButton,
		autoButton = autoButton,
		showcaseCards = showcaseCards,
		view = nil,
		order = order,
		selectedHero = nil,
		rolling = false,
		rollStarted = 0,
		version = 0,
		auto = false,
		autoTarget = nil,
	}

	for _, heroId in order do
		local tile = buildHeroTile(heroId, heroList)
		page.heroTiles[heroId] = tile
		tile.button.Activated:Connect(function()
			if page.selectedHero ~= heroId then
				SoundPlayer.play("ui_click")
			end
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
			SoundPlayer.play("ui_toggle_off")
			setResult(page, "AUTO ROLL STOPPED", COLORS.Muted)
			return
		end
		if page.selectedHero then
			page.callbacks.onOpenAuto(page.selectedHero)
		end
	end)

	return page
end

-- Starts ROLL UNTIL from the AUTO ROLL modal for `heroId`: until `target`, a rarity (it or better) or an
-- emblem id (only that one).
function EmblemsPage.startAuto(page: EmblemsPage, heroId: string, target: string)
	local view = page.view
	if view == nil or view.heroes[heroId] == nil or view.emblemTokens < 1 then
		return
	end
	if heroId ~= page.selectedHero then
		EmblemsPage.select(page, heroId)
	end
	page.auto = true
	page.autoTarget = target
	SoundPlayer.play("ui_toggle_on")
	setResult(page, `AUTO ROLLING FOR {targetDisplay(target)}...`, targetColor(target))
	refreshButtons(page)
	roll(page)
end

-- New numbers from the server.
function EmblemsPage.setData(page: EmblemsPage, view: PlayerView)
	page.view = view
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
		EmblemEffects.setRolling(page.effects, false)
		EmblemEffects.clearCinematic(page.effects)
		setResult(page, "", COLORS.Muted)
	end
	page.selectedHero = heroId
	refresh(page)
end

-- Stops AUTO (the page was hidden or the menu closed).
function EmblemsPage.stop(page: EmblemsPage)
	stopAuto(page)
	EmblemEffects.setRolling(page.effects, false)
	EmblemEffects.clearCinematic(page.effects)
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
		SoundPlayer.play("ui_error")
		page.rolling = false
		page.version += 1
		EmblemEffects.setRolling(page.effects, false)
		stopAuto(page)
		refresh(page)
	end
end

return EmblemsPage
