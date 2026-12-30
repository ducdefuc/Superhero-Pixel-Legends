--!strict
-- Heroes > UPGRADE > GEAR (owner, 2026-12-11): three tabs along the top, with the gems and ore on
-- the right, in the forge's blacksmith look (ForgeTheme).
-- - POWER UP: pick a piece on the left; the right shows its level (+0 to +10, gem levels then limit
--   break levels), its stats now and at the next level, and what the next level takes: gems up to
--   +5 (160, 320, 480, 640, 800), then a spare copy of the same piece (LIMIT BREAK) up to +10
--   (GearUpgrade).
-- - REFORGE: pick a piece; ore rolls its grade and its stats again (D to S). The new roll spins, with
--   its stats and numbers, and lands next to the old one, where it waits until the player keeps one
--   (KEEP OLD or TAKE NEW). While a choice waits, REFORGE
--   shows it. AUTO (ReforgeAutoModal, like the emblems' AUTO ROLL) rolls again and again until a
--   chosen grade, keeping only better rolls; STOP ends it.
-- - CRAFT: pick an act and a chapter (each chapter with its own material, GearMaterials) and one of
--   its pieces: Rare to Legendary craft for the chapter's material, Mythic only drops. The act tabs
--   and chapter buttons come from GearMaterials, so a new act's materials bring their own.
-- AUTO SELL is in the BAG (owner, 2026-12-11).
-- The server does it all (Forge remote, Server/Gear/ForgeService); the buttons wait for its answer.
-- A stronger piece joins the battle when the Heroes menu closes, like a level-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local GearRolls = require(ReplicatedStorage.Features.Gear.GearRolls)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ForgeTheme = require(script.Parent.ForgeTheme)
local GearTile = require(script.Parent.GearTile)
local ReforgeAutoModal = require(script.Parent.ReforgeAutoModal)
local BagArt = require(script.Parent.Parent.Bag.BagArt)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local StatChips = require(script.Parent.Parent.UI.StatChips)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type GearSave = GearTypes.GearSave
type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local GRADE_COLORS = MenuKit.GRADE_COLORS

export type Tab = "PowerUp" | "Reforge" | "Craft"

local TABS: { { key: Tab, title: string, icon: string } } = {
	{ key = "PowerUp", title = "POWER UP", icon = UiIcons.Hammer },
	{ key = "Reforge", title = "REFORGE", icon = UiIcons.Flame },
	{ key = "Craft", title = "CRAFT", icon = UiIcons.Forge },
}

-- The grids: tiles across, the gap and padding between them (pixels before any UIScale), and a
-- tile's width over its height.
local GRID_COLUMNS = 5
-- CRAFT shows a chapter's eight pieces as two rows of four, all in view without scrolling (owner, 2026-12-24).
local CRAFT_COLUMNS = 4
local CRAFT_ROWS = 2
local GRID_GAP = 6
local GRID_PAD = 6
local TILE_ASPECT = 0.82
local DESC_TEXT_RATIO = 0.034
-- A request the server never answered stops blocking the buttons after this long.
local BUSY_TIMEOUT = 5
-- A reforge's new roll spins (its grade, its percentage and its stats with their numbers) this long
-- before the first stat lands; the others land one by one after it, and the grade last.
local REFORGE_FLICKER = 0.45
local REFORGE_LAND_STEP = 0.09
-- How often the spinning numbers change.
local SPIN_TICK = 0.05
-- The size of a reforge card's stats, which is what their longest line fits on one row, and about the
-- longest one there is, which sets it while they spin (so the size holds still).
local COMPARE_TEXT_MIN, COMPARE_TEXT_MAX = 6, 15
local COMPARE_LONGEST = "+99.9%\u{00A0}ENERGY\u{00A0}GAIN"
-- How long AUTO REFORGE shows a roll before the numbers spin again for the next one.
local AUTO_SHOWN = 0.2
local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }

local EMBER = ForgeTheme.EMBER
local IRON = ForgeTheme.IRON
local BRASS = ForgeTheme.BRASS
local FORGE = ForgeTheme.COLORS
local PURPLE: ButtonPalette = {
	top = COLORS.PurpleLight,
	mid = COLORS.Purple,
	deep = COLORS.PurpleDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Purple,
}
-- Effects (sparks, the hammer) go above the piece's picture.
local EFFECT_Z = 12

export type Callbacks = {
	onPowerUp: (id: number) -> (),
	onReforge: (id: number) -> (),
	-- One roll of AUTO REFORGE: kept only if better (Forge.autoReforge).
	onAutoReforge: (id: number) -> (),
	onChoose: (takeNew: boolean) -> (),
	onCraft: (gearId: string) -> (),
}

type ChapterButton = {
	button: TextButton,
	stroke: UIStroke,
	count: TextLabel,
	chapter: number,
}

-- The numbers a reforge shows while it spins: a made-up roll, and how many of the real one's stats
-- have landed.
type Spin = {
	quality: number,
	rolls: GearTypes.Rolls,
	landed: number,
}

type CompareCard = {
	root: Frame,
	stroke: UIStroke,
	title: TextLabel,
	badge: Frame,
	badgeScale: UIScale,
	letter: TextLabel,
	rollText: TextLabel,
	stats: TextLabel,
	statsLimit: UITextSizeConstraint,
}

type Details = {
	body: Frame,
	empty: TextLabel,
	filled: Frame,
	stage: Frame,
	pedestalRimGradient: UIGradient,
	pedestalPlateGradient: UIGradient,
	glow: Frame,
	picture: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
	levelBadge: Frame,
	levelText: TextLabel,
	levelScale: UIScale,
	heroBadge: MenuKit.HeroBadge,
	lockBadge: Frame,
	rarityBadge: SuperheroTheme.RarityBadge,
	kindPillStroke: UIStroke,
	kindText: TextLabel,
	name: TextLabel,
	gearMeta: Frame,
	levelPillStroke: UIStroke,
	levelPillText: TextLabel,
	rollLabel: TextLabel,
	rollFill: Frame,
	craftMeta: Frame,
	craftOwnedText: TextLabel,
	craftRangeText: TextLabel,
	modeCard: Frame,
	modeAccent: Frame,
	modeTitle: TextLabel,
	modeSub: TextLabel,
	pipRow: Frame,
	pips: { Frame },
	oddsRow: Frame,
	craftNote: TextLabel,
	statsCard: Frame,
	statsRightTag: TextLabel,
	statChips: StatChips.StatChips,
	effectCard: Frame,
	effectAccent: Frame,
	passiveName: TextLabel,
	abilityPill: Frame,
	abilityPillStroke: UIStroke,
	abilityPillText: TextLabel,
	effectDesc: TextLabel,
	compare: Frame,
	oldCard: CompareCard,
	newCard: CompareCard,
	costIcon: ImageLabel,
	costText: TextLabel,
	mainButton: ArcadeButton,
	keepButton: ArcadeButton,
	takeButton: ArcadeButton,
	autoButton: ArcadeButton,
	fitDescriptions: () -> (),
	resetScroll: (shown: string) -> (),
}

export type GearPage = {
	root: Frame,
	callbacks: Callbacks,
	tab: Tab,
	tabButtons: { [Tab]: ArcadeButton },
	gems: TextLabel,
	ore: TextLabel,
	left: GuiObject,
	right: GuiObject,
	leftTitle: TextLabel,
	leftCount: TextLabel,
	-- CRAFT's acts (one tab each) and the chosen act's chapters.
	actStrip: Frame,
	actButtons: { [number]: ArcadeButton },
	chapterStrip: Frame,
	chapterButtons: { ChapterButton },
	list: ScrollingFrame,
	grid: UIGridLayout,
	listEmpty: TextLabel,
	tiles: { GearTile.GearTile },
	-- The pieces' ids the grid shows (POWER UP, REFORGE), and the gear ids (CRAFT), in order.
	order: { number },
	craftOrder: { string },
	details: Details,
	autoModal: ReforgeAutoModal.ReforgeAutoModal,
	view: PlayerView?,
	-- The chosen piece (POWER UP, REFORGE), and the chosen act, chapter and piece (CRAFT).
	selected: number?,
	craftAct: number,
	craftChapter: number,
	craftSelected: string?,
	-- A request was sent and the server hasn't answered, and when it was sent.
	busy: boolean,
	busySince: number,
	-- The reforge that spins now, and a count bumped when it ends, so its loop stops.
	spin: Spin?,
	flickerVersion: number,
	-- Whether the GEAR screen shows (new data only redraws it then).
	open: boolean,
	-- AUTO REFORGE: whether it runs, on which piece, the grade it rolls until, the rolls so far, and
	-- a count bumped when it stops (so a roll queued before then doesn't go).
	auto: boolean,
	autoId: number?,
	autoTarget: string?,
	autoRolls: number,
	autoVersion: number,
	-- Its last roll, and whether that was better and kept.
	autoRolled: { quality: number, kept: boolean }?,
}

local GearPage = {}

local function findPiece(view: PlayerView, id: number?): GearSave?
	if id == nil then
		return nil
	end
	for _, piece in view.gear do
		if piece.id == id then
			return piece
		end
	end
	return nil
end

local function heroName(heroId: string): string
	local definition = HeroDefinitions[heroId]
	return string.upper(if definition then definition.name else heroId)
end

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

local function colored(text: string, color: Color3): string
	return `<font color="{hex(color)}">{text}</font>`
end

-- A share as a percentage with at most one decimal: 0.105 is "10.5".
local function percent(value: number): string
	return string.format("%g", math.round(value * 1000) / 10)
end

local function setButton(button: ArcadeButton, text: string, palette: ButtonPalette, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then palette else IRON)
	button.face.ImageColor3 = if enabled then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(190, 194, 208)
end

-- The piece's stats as rich text lines. With `after`, a power-up level, what they become there: after
-- an arrow for one or two stats, or in place of the values they have now, so more still fit.
local function statLines(piece: GearSave, after: number?): { string }
	local now = GearStats.stats(piece.gearId, piece.quality, piece.level, piece.rolls)
	local later = if after then GearStats.stats(piece.gearId, piece.quality, after, piece.rolls) else nil
	local order = GearStats.order(piece.gearId, now)
	local lines = {}
	for _, stat in order do
		if later == nil then
			table.insert(lines, GearStats.describeStat(stat, now[stat]))
		elseif #order <= 2 then
			local next = colored(`+{percent(later[stat])}%`, COLORS.EmeraldLight)
			table.insert(lines, `{GearStats.describeStat(stat, now[stat])}  >  {next}`)
		else
			table.insert(lines, colored(GearStats.describeStat(stat, later[stat]), COLORS.EmeraldLight))
		end
	end
	return lines
end

-- One of a reforge's two rolls as a rich text block, compared with the `other`: green where a stat is
-- more than the other's, red where it's less, and cyan for a stat only this roll has (all plain
-- without `other`). While it spins, the stats that haven't landed are the spin's.
local function compareText(
	gearId: string,
	level: number,
	rolls: GearTypes.Rolls,
	other: GearTypes.Rolls?,
	spin: Spin?
): string
	local mine = GearStats.stats(gearId, 0, level, rolls)
	local theirs = if other then GearStats.stats(gearId, 0, level, other) else nil
	local spun = if spin then GearStats.stats(gearId, 0, level, spin.rolls) else {}
	local order = GearStats.order(gearId, mine)
	-- The spin's stats without the ones that landed, so no stat shows twice. Both rolls have the same
	-- number of stats, so there are always enough.
	local spinning = {}
	for _, stat in GearStats.order(gearId, spun) do
		local landed = table.find(order, stat)
		if spin and (landed == nil or landed > spin.landed) then
			table.insert(spinning, stat)
		end
	end
	local lines = {}
	for index, landedStat in order do
		local stat, value, color = landedStat, mine[landedStat], COLORS.OffWhite
		local spunStat = if spin and index > spin.landed then spinning[index - spin.landed] else nil
		if spunStat then
			stat, value = spunStat, spun[spunStat]
		elseif theirs then
			local base = theirs[stat]
			color = if base == nil
				then COLORS.CyanLight
				elseif value > base + 1e-9 then COLORS.EmeraldLight
				elseif value < base - 1e-9 then COLORS.CrimsonLight
				else COLORS.OffWhite
		end
		-- No-break spaces keep a stat on one line ("+7.2% ENERGY GAIN") in the narrow card.
		local text = string.gsub(GearStats.describeStat(stat, value), " ", "\u{00A0}")
		table.insert(lines, colored(text, color))
	end
	return table.concat(lines, "\n")
end

-- The chapter's name ("STREET JUSTICE").
local function chapterName(act: number, chapter: number): string
	local story = StoryDefinitions.ACTS[act]
	local found = if story then story.chapters[chapter] else nil
	return if found then found.name else `CHAPTER {chapter}`
end

-- === BUILDING ===

local function buildPill(
	name: string,
	icon: string,
	position: UDim2,
	size: UDim2,
	rim: Color3,
	parent: Instance
): TextLabel
	local pill = SuperheroTheme.panel({
		name = name,
		position = position,
		size = size,
		parent = parent,
		rimLight = rim,
		rimMid = FORGE.Iron,
		rimDeep = FORGE.IronDeep,
		bodyTop = FORGE.SootLight,
		bodyBottom = FORGE.Soot,
		rimPixels = 2,
		rivets = false,
		zIndex = 6,
	})
	local image =
		SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.24, 0.84), pill.body, true)
	image.AnchorPoint = Vector2.new(0, 0.5)
	image.ZIndex = 7
	return SuperheroTheme.text(
		"Value",
		"0",
		COLORS.White,
		UDim2.fromScale(0.3, 0.12),
		UDim2.fromScale(0.64, 0.76),
		pill.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 7 }
	)
end

-- A riveted iron plate (ForgeTheme), and the soot inside it.
local function buildPanel(name: string, position: UDim2, size: UDim2, parent: Instance): (GuiObject, Frame)
	return ForgeTheme.plate(name, position, size, parent, 6)
end

local function buildCompareCard(name: string, title: string, x: number, parent: Frame): CompareCard
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(x, 0)
	root.Size = UDim2.fromScale(0.45, 1)
	root.ZIndex = 8
	root.Parent = parent
	SuperheroTheme.corner(root, 4)
	SuperheroTheme.gradient(root, FORGE.SootLight, FORGE.Soot, 90)
	local stroke = SuperheroTheme.stroke(root, FORGE.Iron, 2)
	local titleLabel = SuperheroTheme.text(
		"Title",
		title,
		FORGE.BrassLight,
		UDim2.fromScale(0.06, 0.04),
		UDim2.fromScale(0.88, 0.12),
		root,
		{ strokeThickness = 1.6, zIndex = 9 }
	)
	local badge = Instance.new("Frame")
	badge.Name = "Grade"
	badge.Position = UDim2.fromScale(0.09, 0.18)
	badge.Size = UDim2.fromScale(0.22, 0.20)
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	badge.BackgroundColor3 = GRADE_COLORS.S
	badge.BorderSizePixel = 0
	badge.Rotation = -4
	badge.ZIndex = 9
	badge.Parent = root
	SuperheroTheme.corner(badge, 3)
	SuperheroTheme.stroke(badge, COLORS.Ink, 2)
	local badgeScale = Instance.new("UIScale")
	badgeScale.Parent = badge
	local letter = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		badge,
		{ strokeThickness = 2, zIndex = 10 }
	)
	local rollText = SuperheroTheme.text(
		"Roll",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.41, 0.22),
		UDim2.fromScale(0.55, 0.12),
		root,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	local stats = SuperheroTheme.text(
		"Stats",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.43),
		UDim2.fromScale(0.96, 0.54),
		root,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	stats.RichText = true
	stats.TextWrapped = true
	stats.TextYAlignment = Enum.TextYAlignment.Top
	local statsLimit = Instance.new("UITextSizeConstraint")
	statsLimit.MinTextSize = COMPARE_TEXT_MIN
	statsLimit.MaxTextSize = COMPARE_TEXT_MAX
	statsLimit.Parent = stats
	return {
		root = root,
		stroke = stroke,
		title = titleLabel,
		badge = badge,
		badgeScale = badgeScale,
		letter = letter,
		rollText = rollText,
		stats = stats,
		statsLimit = statsLimit,
	}
end

local function makeForgeCard(
	name: string,
	position: UDim2,
	size: UDim2,
	accentColor: Color3,
	parent: Instance
): (Frame, Frame)
	local card = Instance.new("Frame")
	card.Name = name
	card.BackgroundColor3 = COLORS.White
	card.BorderSizePixel = 0
	card.Position = position
	card.Size = size
	card.ClipsDescendants = true
	card.ZIndex = 8
	card.Parent = parent
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.gradient(card, FORGE.SootLight, FORGE.Soot, 90)
	SuperheroTheme.stroke(card, COLORS.Ink, 1.6)

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BackgroundColor3 = accentColor
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(0, 3, 1, 0)
	accent.ZIndex = 9
	accent.Parent = card
	return card, accent
end

local function buildDetails(body: Frame): Details
	local empty = SuperheroTheme.text(
		"Empty",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.08, 0.3),
		UDim2.fromScale(0.84, 0.3),
		body,
		{ strokeThickness = 1.6, zIndex = 8 }
	)
	empty.TextWrapped = true

	local filled = Instance.new("Frame")
	filled.Name = "Filled"
	filled.BackgroundTransparency = 1
	filled.Size = UDim2.fromScale(1, 1)
	filled.ZIndex = 7
	filled.Parent = body

	-- Top Forge Showcase: Rarity-Framed Pedestal (`stage`, hosts hammer strike & spark VFX) + Header Info
	local pedestal = Instance.new("Frame")
	pedestal.Name = "Pedestal"
	pedestal.BackgroundColor3 = COLORS.White
	pedestal.BorderSizePixel = 0
	pedestal.Position = UDim2.fromScale(0.032, 0.020)
	pedestal.Size = UDim2.fromScale(0.295, 0.224)
	pedestal.ZIndex = 7
	pedestal.Parent = filled
	SuperheroTheme.corner(pedestal, 4)
	local pedestalRimGradient = SuperheroTheme.gradient(pedestal, FORGE.IronLight, FORGE.IronDeep, 90)
	SuperheroTheme.stroke(pedestal, COLORS.Ink, 2)
	local pedestalAspect = Instance.new("UIAspectRatioConstraint")
	pedestalAspect.AspectRatio = 1
	pedestalAspect.Parent = pedestal

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.White
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromOffset(3, 3)
	stage.Size = UDim2.new(1, -6, 1, -6)
	stage.ClipsDescendants = true
	stage.ZIndex = 8
	stage.Parent = pedestal
	SuperheroTheme.corner(stage, 3)
	local pedestalPlateGradient = SuperheroTheme.gradient(stage, FORGE.SootLight, FORGE.Soot, 90)
	SuperheroTheme.stroke(stage, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Rarity.Rare
	glow.BackgroundTransparency = 0.5
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 8
	glow.Parent = stage
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(1, 0.14),
	})
	glowGrad.Rotation = 90
	glowGrad.Parent = glow

	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.82, 0.82), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 9
	TweenService:Create(
		picture,
		TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.47) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.05, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.31, 0.31)
	gradeBadge.BackgroundColor3 = GRADE_COLORS.S
	gradeBadge.BorderSizePixel = 0
	gradeBadge.Rotation = -6
	gradeBadge.ZIndex = 10
	gradeBadge.Parent = stage
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.8)
	local gradeText = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		gradeBadge,
		{ strokeThickness = 1.8, zIndex = 11 }
	)

	local levelBadge = Instance.new("Frame")
	levelBadge.Name = "LevelBadge"
	levelBadge.AnchorPoint = Vector2.new(1, 1)
	levelBadge.Position = UDim2.fromScale(0.96, 0.96)
	levelBadge.Size = UDim2.fromScale(0.46, 0.25)
	levelBadge.BackgroundColor3 = COLORS.Ink
	levelBadge.BackgroundTransparency = 0.08
	levelBadge.BorderSizePixel = 0
	levelBadge.Visible = false
	levelBadge.ZIndex = 10
	levelBadge.Parent = stage
	SuperheroTheme.corner(levelBadge, 3)
	SuperheroTheme.stroke(levelBadge, COLORS.Gold, 1.4)
	local levelText = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		levelBadge,
		{ strokeThickness = 1.5, zIndex = 11 }
	)
	local levelScale = Instance.new("UIScale")
	levelScale.Parent = levelBadge

	local heroBadge =
		MenuKit.heroBadge(stage, UDim2.fromScale(0.95, 0.05), UDim2.fromScale(0.34, 0.34), 10, COLORS.Cyan)
	local lockBadge = MenuKit.lockBadge(stage, UDim2.fromScale(0.95, 0.42), UDim2.fromScale(0.27, 0.27), 10)

	-- Right Header Identity Column
	local headerRight = Instance.new("Frame")
	headerRight.Name = "HeaderRight"
	headerRight.BackgroundTransparency = 1
	headerRight.Position = UDim2.fromScale(0.348, 0.020)
	headerRight.Size = UDim2.fromScale(0.620, 0.224)
	headerRight.ZIndex = 7
	headerRight.Parent = filled

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "Rarity",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.50, 0.25),
		parent = headerRight,
		cornerPixels = 3,
		strokeThickness = 1.5,
		textStrokeThickness = 1.5,
		zIndex = 8,
	})
	local kindPill = Instance.new("Frame")
	kindPill.Name = "KindPill"
	kindPill.BackgroundColor3 = FORGE.Soot
	kindPill.BorderSizePixel = 0
	kindPill.Position = UDim2.fromScale(0.53, 0.01)
	kindPill.Size = UDim2.fromScale(0.47, 0.23)
	kindPill.ZIndex = 8
	kindPill.Parent = headerRight
	SuperheroTheme.corner(kindPill, 3)
	local kindPillStroke = SuperheroTheme.stroke(kindPill, FORGE.Iron, 1.3)
	local kindText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		kindPill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.28),
		UDim2.fromScale(1, 0.38),
		headerRight,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 8 }
	)
	name.TextWrapped = true
	local nameLimit = Instance.new("UITextSizeConstraint")
	-- Small enough that a long name's second line isn't cut on a small phone.
	nameLimit.MinTextSize = 7
	nameLimit.MaxTextSize = 18
	nameLimit.Parent = name

	-- PowerUp / Reforge Meta Row: Level Pill + Quality Roll Bar
	local gearMeta = Instance.new("Frame")
	gearMeta.Name = "GearMeta"
	gearMeta.BackgroundTransparency = 1
	gearMeta.Position = UDim2.fromScale(0, 0.69)
	gearMeta.Size = UDim2.fromScale(1, 0.31)
	gearMeta.ZIndex = 8
	gearMeta.Parent = headerRight

	local levelPill = Instance.new("Frame")
	levelPill.Name = "LevelPill"
	levelPill.BackgroundColor3 = FORGE.Soot
	levelPill.BorderSizePixel = 0
	levelPill.Position = UDim2.fromScale(0, 0.08)
	levelPill.Size = UDim2.fromScale(0.45, 0.84)
	levelPill.ZIndex = 8
	levelPill.Parent = gearMeta
	SuperheroTheme.corner(levelPill, 3)
	local levelPillStroke = SuperheroTheme.stroke(levelPill, FORGE.Iron, 1.4)
	local levelPillText = SuperheroTheme.text(
		"Text",
		"LV +0/10",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		levelPill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	local rollBox = Instance.new("Frame")
	rollBox.Name = "RollBox"
	rollBox.BackgroundTransparency = 1
	rollBox.Position = UDim2.fromScale(0.48, 0)
	rollBox.Size = UDim2.fromScale(0.52, 1)
	rollBox.ZIndex = 8
	rollBox.Parent = gearMeta
	local rollLabel = SuperheroTheme.text(
		"Label",
		"GRADE S • 100%",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 0.54),
		rollBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 9 }
	)
	local rollTrack = Instance.new("Frame")
	rollTrack.Name = "Track"
	rollTrack.BackgroundColor3 = COLORS.Track
	rollTrack.BorderSizePixel = 0
	rollTrack.Position = UDim2.fromScale(0, 0.60)
	rollTrack.Size = UDim2.fromScale(1, 0.34)
	rollTrack.ClipsDescendants = true
	rollTrack.ZIndex = 8
	rollTrack.Parent = rollBox
	SuperheroTheme.corner(rollTrack, 2)
	SuperheroTheme.stroke(rollTrack, COLORS.Ink, 1.3)
	local rollFill = Instance.new("Frame")
	rollFill.Name = "Fill"
	rollFill.BackgroundColor3 = COLORS.Gold
	rollFill.BorderSizePixel = 0
	rollFill.Size = UDim2.fromScale(1, 1)
	rollFill.ZIndex = 9
	rollFill.Parent = rollTrack
	SuperheroTheme.corner(rollFill, 2)

	-- Craft Meta Row: Owned count + Grade range
	local craftMeta = Instance.new("Frame")
	craftMeta.Name = "CraftMeta"
	craftMeta.BackgroundTransparency = 1
	craftMeta.Position = UDim2.fromScale(0, 0.70)
	craftMeta.Size = UDim2.fromScale(1, 0.28)
	craftMeta.Visible = false
	craftMeta.ZIndex = 8
	craftMeta.Parent = headerRight
	local craftOwnedPill = Instance.new("Frame")
	craftOwnedPill.Name = "Owned"
	craftOwnedPill.BackgroundColor3 = FORGE.Soot
	craftOwnedPill.BorderSizePixel = 0
	craftOwnedPill.Size = UDim2.fromScale(0.47, 1)
	craftOwnedPill.ZIndex = 8
	craftOwnedPill.Parent = craftMeta
	SuperheroTheme.corner(craftOwnedPill, 3)
	SuperheroTheme.stroke(craftOwnedPill, FORGE.Brass, 1.3)
	local craftOwnedText = SuperheroTheme.text(
		"Text",
		"OWNED: 0",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		craftOwnedPill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	local craftRangePill = Instance.new("Frame")
	craftRangePill.Name = "Range"
	craftRangePill.BackgroundColor3 = FORGE.Soot
	craftRangePill.BorderSizePixel = 0
	craftRangePill.Position = UDim2.fromScale(0.50, 0)
	craftRangePill.Size = UDim2.fromScale(0.50, 1)
	craftRangePill.ZIndex = 8
	craftRangePill.Parent = craftMeta
	SuperheroTheme.corner(craftRangePill, 3)
	SuperheroTheme.stroke(craftRangePill, FORGE.Iron, 1.3)
	local craftRangeText = SuperheroTheme.text(
		"Text",
		"ROLLS D – S",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		craftRangePill,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	-- Middle Forge Workspace (`Y = 0.260..0.710`, height `0.450`)
	local middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.BackgroundTransparency = 1
	middle.Position = UDim2.fromScale(0.032, 0.260)
	middle.Size = UDim2.fromScale(0.936, 0.450)
	middle.ZIndex = 7
	middle.Parent = filled

	-- Card A: Mode strip (Level Pips on PowerUp | Grade Odds on Reforge | Craft note on Craft)
	local modeCard, modeAccent =
		makeForgeCard("ModeCard", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.268), FORGE.EmberLight, middle)
	local modeTitle = SuperheroTheme.text(
		"Title",
		"",
		COLORS.White,
		UDim2.fromScale(0.035, 0.08),
		UDim2.fromScale(0.58, 0.34),
		modeCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	modeTitle.RichText = true
	local modeSub = SuperheroTheme.text(
		"Sub",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.58, 0.10),
		UDim2.fromScale(0.39, 0.30),
		modeCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 9 }
	)

	local pipRow = Instance.new("Frame")
	pipRow.Name = "Pips"
	pipRow.BackgroundTransparency = 1
	pipRow.Position = UDim2.fromScale(0.035, 0.52)
	pipRow.Size = UDim2.fromScale(0.935, 0.34)
	pipRow.Visible = false
	pipRow.ZIndex = 9
	pipRow.Parent = modeCard
	local pips: { Frame } = {}
	local pipWidth = 0.082
	for index = 1, GearConfig.MAX_LEVEL do
		local gap = if index > GearConfig.GEM_LEVELS then 0.04 else 0
		local pip = Instance.new("Frame")
		pip.Name = `Pip{index}`
		pip.BackgroundColor3 = COLORS.Track
		pip.BorderSizePixel = 0
		pip.Position = UDim2.fromScale((index - 1) * (pipWidth + 0.012) + gap, 0)
		pip.Size = UDim2.fromScale(pipWidth, 1)
		pip.ZIndex = 10
		pip.Parent = pipRow
		SuperheroTheme.corner(pip, 2)
		SuperheroTheme.stroke(pip, COLORS.Ink, 1.3)
		table.insert(pips, pip)
	end

	local oddsRow = Instance.new("Frame")
	oddsRow.Name = "Odds"
	oddsRow.BackgroundTransparency = 1
	oddsRow.Position = UDim2.fromScale(0.035, 0.48)
	oddsRow.Size = UDim2.fromScale(0.935, 0.42)
	oddsRow.Visible = false
	oddsRow.ZIndex = 9
	oddsRow.Parent = modeCard
	local oddsCount = #GearConfig.REFORGE_ODDS
	local oddsGap = 0.016
	local oddsW = (1 - oddsGap * (oddsCount - 1)) / oddsCount
	for index, entry in GearConfig.REFORGE_ODDS do
		local chip = Instance.new("Frame")
		chip.Name = `Odd{entry.grade}`
		chip.BackgroundColor3 = COLORS.Track
		chip.BorderSizePixel = 0
		chip.Position = UDim2.fromScale((index - 1) * (oddsW + oddsGap), 0)
		chip.Size = UDim2.fromScale(oddsW, 1)
		chip.ZIndex = 10
		chip.Parent = oddsRow
		SuperheroTheme.corner(chip, 2)
		SuperheroTheme.stroke(chip, GRADE_COLORS[entry.grade] or FORGE.Iron, 1.2)
		SuperheroTheme.text(
			"Text",
			`{entry.grade} {percent(entry.chance)}%`,
			GRADE_COLORS[entry.grade] or COLORS.OffWhite,
			UDim2.fromScale(0.05, 0.1),
			UDim2.fromScale(0.9, 0.8),
			chip,
			{ strokeThickness = 1.2, zIndex = 11 }
		)
	end

	local craftNote = SuperheroTheme.text(
		"CraftNote",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.035, 0.48),
		UDim2.fromScale(0.935, 0.42),
		modeCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 9 }
	)
	craftNote.Visible = false

	-- Card B: Stats Chips
	local statsCard =
		makeForgeCard("StatsCard", UDim2.fromScale(0, 0.295), UDim2.fromScale(1, 0.285), COLORS.Gold, middle)
	local statsHeader = SuperheroTheme.text(
		"Header",
		"STATS",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.07),
		UDim2.fromScale(0.32, 0.28),
		statsCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	local statsRightTag = SuperheroTheme.text(
		"Tag",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.36, 0.09),
		UDim2.fromScale(0.61, 0.24),
		statsCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 9 }
	)
	local statChips = StatChips.create(statsCard, 9, { 1, 1.2, 1.45 }, { statsHeader, statsRightTag })

	-- Card C: Passive & Ability Summary
	local effectCard, effectAccent =
		makeForgeCard("EffectCard", UDim2.fromScale(0, 0.608), UDim2.fromScale(1, 0.392), COLORS.Cyan, middle)
	local passiveTag = Instance.new("Frame")
	passiveTag.Name = "Tag"
	passiveTag.BackgroundColor3 = COLORS.Cobalt
	passiveTag.BorderSizePixel = 0
	passiveTag.Position = UDim2.fromScale(0.035, 0.08)
	passiveTag.Size = UDim2.fromScale(0.22, 0.22)
	passiveTag.ZIndex = 9
	passiveTag.Parent = effectCard
	SuperheroTheme.corner(passiveTag, 2)
	SuperheroTheme.stroke(passiveTag, COLORS.Ink, 1.2)
	SuperheroTheme.text(
		"Text",
		"PASSIVE",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		passiveTag,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	local passiveName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.27, 0.07),
		UDim2.fromScale(0.44, 0.24),
		effectCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	local abilityPill = Instance.new("Frame")
	abilityPill.Name = "AbilityPill"
	abilityPill.AnchorPoint = Vector2.new(1, 0)
	abilityPill.BackgroundColor3 = COLORS.Track
	abilityPill.BorderSizePixel = 0
	abilityPill.Position = UDim2.fromScale(0.97, 0.075)
	abilityPill.Size = UDim2.fromScale(0.27, 0.23)
	abilityPill.Visible = false
	abilityPill.ZIndex = 9
	abilityPill.Parent = effectCard
	SuperheroTheme.corner(abilityPill, 2)
	local abilityPillStroke = SuperheroTheme.stroke(abilityPill, COLORS.Gold, 1.2)
	local abilityPillText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.AmberLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		abilityPill,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	local effectScroll = Instance.new("ScrollingFrame")
	effectScroll.Name = "DescScroll"
	effectScroll.BackgroundTransparency = 1
	effectScroll.BorderSizePixel = 0
	effectScroll.Position = UDim2.fromScale(0.035, 0.34)
	effectScroll.Size = UDim2.fromScale(0.935, 0.60)
	effectScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	effectScroll.ScrollBarThickness = 4
	effectScroll.ScrollBarImageColor3 = FORGE.Brass
	effectScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	effectScroll.CanvasSize = UDim2.new()
	effectScroll.ZIndex = 9
	effectScroll.Parent = effectCard
	local effectPad = Instance.new("UIPadding")
	effectPad.PaddingBottom = UDim.new(0, 4)
	effectPad.PaddingRight = UDim.new(0, 6)
	effectPad.Parent = effectScroll
	local effectDesc = SuperheroTheme.text(
		"Desc",
		"",
		COLORS.OffWhite,
		UDim2.new(),
		UDim2.fromScale(1, 0),
		effectScroll,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 10 }
	)
	effectDesc.RichText = true
	StatusTip.attach(effectDesc)
	effectDesc.TextScaled = false
	effectDesc.TextSize = 14
	effectDesc.TextWrapped = true
	effectDesc.TextYAlignment = Enum.TextYAlignment.Top
	SuperheroTheme.growToText(effectDesc)

	-- REFORGE's choice: the old roll and the new one side by side.
	local compare = Instance.new("Frame")
	compare.Name = "Compare"
	compare.BackgroundTransparency = 1
	compare.Size = UDim2.fromScale(1, 1)
	compare.Visible = false
	compare.ZIndex = 8
	compare.Parent = middle
	local oldCard = buildCompareCard("Old", "NOW", 0, compare)
	local newCard = buildCompareCard("New", "NEW ROLL", 0.55, compare)
	SuperheroTheme.text(
		"Or",
		"OR",
		COLORS.GoldLight,
		UDim2.fromScale(0.45, 0.4),
		UDim2.fromScale(0.1, 0.16),
		compare,
		{ strokeThickness = 1.8, zIndex = 9 }
	)

	-- What it costs.
	local costRow = Instance.new("Frame")
	costRow.Name = "Cost"
	costRow.BackgroundColor3 = FORGE.Soot
	costRow.BackgroundTransparency = 0.08
	costRow.BorderSizePixel = 0
	costRow.Position = UDim2.fromScale(0.032, 0.728)
	costRow.Size = UDim2.fromScale(0.936, 0.076)
	costRow.ZIndex = 8
	costRow.Parent = filled
	SuperheroTheme.corner(costRow, 3)
	SuperheroTheme.stroke(costRow, FORGE.Iron, 1.5)
	local costIcon =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.02, 0.5), UDim2.fromScale(0.12, 0.8), costRow, true)
	costIcon.AnchorPoint = Vector2.new(0, 0.5)
	costIcon.ResampleMode = Enum.ResamplerMode.Default
	costIcon.ZIndex = 9
	local costText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.White,
		UDim2.fromScale(0.14, 0.14),
		UDim2.fromScale(0.83, 0.72),
		costRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	costText.RichText = true

	local mainButton = SuperheroTheme.arcadeButton({
		name = "Main",
		text = "POWER UP",
		position = UDim2.fromScale(0.032, 0.828),
		size = UDim2.fromScale(0.936, 0.138),
		parent = filled,
		palette = EMBER,
		zIndex = 8,
	})
	local keepButton = SuperheroTheme.arcadeButton({
		name = "Keep",
		text = "KEEP OLD",
		position = UDim2.fromScale(0.032, 0.828),
		size = UDim2.fromScale(0.45, 0.138),
		parent = filled,
		palette = BRASS,
		zIndex = 8,
	})
	local takeButton = SuperheroTheme.arcadeButton({
		name = "Take",
		text = "TAKE NEW",
		position = UDim2.fromScale(0.518, 0.828),
		size = UDim2.fromScale(0.45, 0.138),
		parent = filled,
		palette = EMBER,
		zIndex = 8,
	})
	-- REFORGE's AUTO (ReforgeAutoModal), beside its REFORGE button; STOP while it runs.
	local autoButton = SuperheroTheme.arcadeButton({
		name = "Auto",
		text = "AUTO",
		position = UDim2.fromScale(0.688, 0.828),
		size = UDim2.fromScale(0.28, 0.138),
		parent = filled,
		palette = BRASS,
		icon = UiIcons.Flame,
		zIndex = 8,
	})
	autoButton.root.Visible = false

	local function fitDescriptions()
		local height = body.AbsoluteSize.Y / BagArt.scaleAbove(body)
		if height <= 0 then
			return
		end
		effectDesc.TextSize = math.max(10, math.floor(height * DESC_TEXT_RATIO))
	end
	-- Back to the top for another piece only: the details are filled again on every save update (every
	-- few seconds in a fight), which must not take a reader back up.
	local lastShown = ""
	local function resetScroll(shown: string)
		if shown == lastShown then
			return
		end
		lastShown = shown
		effectScroll.CanvasPosition = Vector2.zero
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDescriptions)

	return {
		body = body,
		empty = empty,
		filled = filled,
		stage = stage,
		pedestalRimGradient = pedestalRimGradient,
		pedestalPlateGradient = pedestalPlateGradient,
		glow = glow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		levelBadge = levelBadge,
		levelText = levelText,
		levelScale = levelScale,
		heroBadge = heroBadge,
		lockBadge = lockBadge,
		rarityBadge = rarityBadge,
		kindPillStroke = kindPillStroke,
		kindText = kindText,
		name = name,
		gearMeta = gearMeta,
		levelPillStroke = levelPillStroke,
		levelPillText = levelPillText,
		rollLabel = rollLabel,
		rollFill = rollFill,
		craftMeta = craftMeta,
		craftOwnedText = craftOwnedText,
		craftRangeText = craftRangeText,
		modeCard = modeCard,
		modeAccent = modeAccent,
		modeTitle = modeTitle,
		modeSub = modeSub,
		pipRow = pipRow,
		pips = pips,
		oddsRow = oddsRow,
		craftNote = craftNote,
		statsCard = statsCard,
		statsRightTag = statsRightTag,
		statChips = statChips,
		effectCard = effectCard,
		effectAccent = effectAccent,
		passiveName = passiveName,
		abilityPill = abilityPill,
		abilityPillStroke = abilityPillStroke,
		abilityPillText = abilityPillText,
		effectDesc = effectDesc,
		compare = compare,
		oldCard = oldCard,
		newCard = newCard,
		costIcon = costIcon,
		costText = costText,
		mainButton = mainButton,
		keepButton = keepButton,
		takeButton = takeButton,
		autoButton = autoButton,
		fitDescriptions = fitDescriptions,
		resetScroll = resetScroll,
	}
end

-- === SHOWING ===

local function isBusy(page: GearPage): boolean
	if page.busy and os.clock() - page.busySince > BUSY_TIMEOUT then
		page.busy = false
	end
	return page.busy
end

local function send(page: GearPage)
	page.busy = true
	page.busySince = os.clock()
end

local function pop(page: GearPage, text: string, color: Color3)
	BagArt.popUp(page.details.body, text, color, 0.3)
end

-- === A REFORGE'S SPIN ===

local spinRandom = Random.new()

-- Starts a spin; its loop ends when page.flickerVersion moves on.
local function startSpin(page: GearPage): Spin
	page.flickerVersion += 1
	local spin: Spin = { quality = 0, rolls = {}, landed = 0 }
	page.spin = spin
	return spin
end

-- Ends the spin, so the next refresh shows the real numbers.
local function stopSpin(page: GearPage)
	page.flickerVersion += 1
	page.spin = nil
end

-- The next made-up roll it shows: never the same grade twice in a row, so the letter always moves.
local function turnSpin(spin: Spin, gearId: string)
	local before = GearStats.grade(spin.quality)
	repeat
		spin.quality = spinRandom:NextNumber()
	until GearStats.grade(spin.quality) ~= before
	spin.rolls = GearRolls.roll(gearId, spin.quality)
end

-- === AUTO REFORGE ===
-- Like the emblems' auto roll: one roll is sent, its answer ("AutoReforged") lands, and the next
-- goes after GearConfig.AUTO_REFORGE_INTERVAL, until the grade is reached or something stops it.
-- The STATS card shows each roll, and its stats and numbers spin until the next one lands.

-- Stops AUTO REFORGE; `why` pops up if the screen shows.
local function stopAuto(page: GearPage, why: string?, color: Color3?)
	if not page.auto then
		return
	end
	page.auto = false
	page.autoId = nil
	page.autoTarget = nil
	page.autoRolled = nil
	page.autoVersion += 1
	stopSpin(page)
	if page.open then
		GearPage.refresh(page)
		if why then
			pop(page, why, color or FORGE.BrassLight)
		end
	end
end

-- The STATS card's lines and tag while AUTO REFORGE rolls the piece: the numbers that spin, or the
-- roll that just landed (dimmed if it wasn't kept). Nothing before its first roll.
local function autoChips(page: GearPage, piece: GearSave): ({ string }?, string, Color3)
	local spin = page.spin
	local rolled = page.autoRolled
	if spin then
		return GearStats.describe(piece.gearId, spin.quality, piece.level, spin.rolls), "ROLLING...", FORGE.EmberLight
	elseif rolled then
		local lines = GearStats.describe(piece.gearId, rolled.quality, piece.level)
		if not rolled.kept then
			for index, line in lines do
				lines[index] = colored(line, COLORS.Muted)
			end
		end
		local grade = GearStats.grade(rolled.quality)
		local percentage = math.round(math.clamp(rolled.quality, 0, 1) * 100)
		return lines,
			`{if rolled.kept then "BETTER" else "ROLLED"}: {grade} {percentage}%`,
			GRADE_COLORS[grade] or COLORS.White
	end
	return nil, "", COLORS.Muted
end

-- Spins AUTO REFORGE's stats until its next roll lands or it stops.
local function spinAuto(page: GearPage)
	local spin = startSpin(page)
	local mine = page.flickerVersion
	task.spawn(function()
		while page.flickerVersion == mine do
			local view = page.view
			local piece = if view then findPiece(view, page.autoId) else nil
			if piece == nil then
				return
			end
			turnSpin(spin, piece.gearId)
			local lines, tag, color = autoChips(page, piece)
			if lines then
				StatChips.show(page.details.statChips, lines)
				page.details.statsRightTag.Text = tag
				page.details.statsRightTag.TextColor3 = color
			end
			task.wait(SPIN_TICK)
		end
	end)
end

-- Sends AUTO REFORGE's next roll, or stops it if it can't go on.
local function autoRoll(page: GearPage)
	local view = page.view
	if not page.auto or view == nil or not page.open then
		stopAuto(page)
		return
	end
	local piece = findPiece(view, page.autoId)
	if piece == nil then
		stopAuto(page, "AUTO STOPPED", COLORS.CrimsonLight)
		return
	elseif view.reforge then
		stopAuto(page, "KEEP OR TAKE FIRST!", COLORS.CrimsonLight)
		return
	elseif view.ore < GearUpgrade.reforgeCost(piece.gearId) then
		stopAuto(page, "OUT OF ORE!", COLORS.CrimsonLight)
		return
	end
	send(page)
	page.callbacks.onAutoReforge(piece.id)
	GearPage.refresh(page)
end

-- START in the AUTO REFORGE window: reforge the piece until `target` or better.
local function startAuto(page: GearPage, id: number, target: string)
	local view = page.view
	if view == nil or page.auto or isBusy(page) or view.reforge then
		return
	end
	local piece = findPiece(view, id)
	if piece == nil or GRADE_RANK[GearStats.grade(piece.quality)] >= (GRADE_RANK[target] or 0) then
		return
	end
	page.auto = true
	page.autoId = id
	page.autoTarget = target
	page.autoRolls = 0
	page.autoRolled = nil
	page.autoVersion += 1
	page.tab = "Reforge"
	page.selected = id
	spinAuto(page)
	autoRoll(page)
end

-- The pieces POWER UP and REFORGE list: worn first, then the rarest, highest level and best grade.
local function sortedPieces(view: PlayerView): { number }
	local pieces: { GearSave } = {}
	for _, piece in view.gear do
		if GearDefinitions[piece.gearId] then
			table.insert(pieces, piece)
		end
	end
	table.sort(pieces, function(a: GearSave, b: GearSave): boolean
		local aWorn = if a.hero ~= "" then 1 else 0
		local bWorn = if b.hero ~= "" then 1 else 0
		if aWorn ~= bWorn then
			return aWorn > bWorn
		end
		local aDef = GearDefinitions[a.gearId]
		local bDef = GearDefinitions[b.gearId]
		local aRarity = MenuKit.RARITY_RANK[aDef.rarity] or 0
		local bRarity = MenuKit.RARITY_RANK[bDef.rarity] or 0
		if aRarity ~= bRarity then
			return aRarity > bRarity
		end
		if a.level ~= b.level then
			return a.level > b.level
		end
		local aGrade = GRADE_RANK[GearStats.grade(a.quality)]
		local bGrade = GRADE_RANK[GearStats.grade(b.quality)]
		if aGrade ~= bGrade then
			return aGrade > bGrade
		end
		if aDef.name ~= bDef.name then
			return aDef.name < bDef.name
		end
		return a.id < b.id
	end)
	local ids = {}
	for _, piece in pieces do
		table.insert(ids, piece.id)
	end
	return ids
end

-- The chapter's pieces for CRAFT: the rarest first.
local function craftPieces(act: number, chapter: number): { string }
	local pool = StoryRules.chapterGear(act, chapter)
	local shown = {}
	for index = #pool, 1, -1 do
		table.insert(shown, pool[index])
	end
	return shown
end

local function sizeGrid(page: GearPage)
	local list = page.list
	local scale = BagArt.scaleAbove(list)
	local craft = page.tab == "Craft"
	local columns = if craft then CRAFT_COLUMNS else GRID_COLUMNS
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_PAD * 2 - GRID_GAP * (columns - 1)
	if width <= 0 then
		return
	end
	local cell = width / columns
	local height = cell / TILE_ASPECT
	if craft then
		local room = list.AbsoluteSize.Y / scale - GRID_PAD * 2 - GRID_GAP * (CRAFT_ROWS - 1)
		height = math.min(height, math.floor(room / CRAFT_ROWS))
	end
	page.grid.CellSize = UDim2.fromOffset(cell, height)
end

local function onTile(page: GearPage, index: number)
	if page.auto then
		pop(page, "STOP AUTO FIRST!", FORGE.EmberLight)
		return
	end
	if page.tab == "Craft" then
		local gearId = page.craftOrder[index]
		if gearId and page.craftSelected ~= gearId then
			SoundPlayer.play("ui_click")
			page.craftSelected = gearId
			GearPage.refresh(page)
		end
	else
		local id = page.order[index]
		local view = page.view
		-- While a reforge waits, REFORGE stays on its piece.
		if page.tab == "Reforge" and view and view.reforge then
			SoundPlayer.play("ui_error")
			pop(page, "KEEP OR TAKE FIRST!", COLORS.GoldLight)
			return
		end
		if id and page.selected ~= id then
			SoundPlayer.play("ui_click")
			page.selected = id
			GearPage.refresh(page)
		end
	end
end

-- Makes sure the grid has at least `count` tiles, and hides the rest.
local function tilesFor(page: GearPage, count: number)
	while #page.tiles < count do
		local index = #page.tiles + 1
		local tile = GearTile.create(`Tile{index}`, page.list)
		tile.button.LayoutOrder = index
		tile.button.Activated:Connect(function()
			onTile(page, index)
		end)
		table.insert(page.tiles, tile)
	end
	for index, tile in page.tiles do
		tile.button.Visible = index <= count
	end
end

local function showPieceGrid(page: GearPage, view: PlayerView)
	page.order = sortedPieces(view)
	tilesFor(page, #page.order)
	local reforgeId = if view.reforge then view.reforge.id else nil
	for index, id in page.order do
		local piece = findPiece(view, id) :: GearSave
		local note, noteColor = "", COLORS.CyanLight
		if page.tab == "Reforge" and id == reforgeId then
			note, noteColor = "CHOOSE!", COLORS.GoldLight
		elseif page.tab == "PowerUp" and piece.hero == "" then
			local step = GearUpgrade.nextStep(piece)
			if step == "Copy" and GearUpgrade.spareCount(view.gear, piece, reforgeId) > 0 then
				note, noteColor = "LIMIT BREAK!", COLORS.PurpleLight
			end
		end
		if note == "" and piece.hero ~= "" then
			note = `ON {heroName(piece.hero)}`
		end
		local heroId = if piece.hero ~= "" then piece.hero else nil
		local heroSave = if heroId then view.heroes[heroId] else nil
		GearTile.show(page.tiles[index], {
			gearId = piece.gearId,
			grade = GearStats.grade(piece.quality),
			level = piece.level,
			heroId = heroId,
			heroAscended = if heroSave then heroSave.ascended else nil,
			heroSkin = if heroSave then heroSave.skin else nil,
			locked = piece.locked,
			note = note,
			noteColor = noteColor,
			selected = id == page.selected,
			dim = false,
		})
	end
	page.listEmpty.Visible = #page.order == 0
	page.listEmpty.Text = "NO GEAR YET. STORY MODE'S ENEMIES DROP IT, AND CRAFT MAKES IT!"
	page.leftTitle.Text = if page.tab == "Reforge" then "PICK A PIECE TO REFORGE" else "PICK A PIECE TO POWER UP"
	page.leftCount.Text = `{#view.gear} / {Passes.gearBag(view)}`
	page.leftCount.TextColor3 = if #view.gear >= Passes.gearBag(view) then COLORS.CrimsonLight else COLORS.OffWhite
end

local function showCraftGrid(page: GearPage, view: PlayerView)
	for act, button in page.actButtons do
		local chosen = act == page.craftAct
		button.setPalette(if chosen then BRASS else IRON)
		button.face.ImageColor3 = if chosen then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(205, 200, 196)
	end
	for _, chapterButton in page.chapterButtons do
		local material = GearMaterials.forChapter(page.craftAct, chapterButton.chapter)
		local have = if material then view.materials[material.id] or 0 else 0
		chapterButton.count.Text = MenuKit.withCommas(have)
		local chosen = chapterButton.chapter == page.craftChapter
		chapterButton.stroke.Color = if chosen then FORGE.EmberGlow elseif material then material.color else FORGE.Iron
		chapterButton.stroke.Thickness = if chosen then 3 else 1.5
		chapterButton.button.BackgroundColor3 = if chosen then FORGE.EmberDeep else FORGE.SootLight
	end
	page.craftOrder = craftPieces(page.craftAct, page.craftChapter)
	-- Nothing picked yet: the first piece that can be crafted (Mythics only drop).
	if page.craftSelected == nil or table.find(page.craftOrder, page.craftSelected) == nil then
		page.craftSelected = page.craftOrder[1]
		for _, gearId in page.craftOrder do
			if GearUpgrade.craftCost(gearId) then
				page.craftSelected = gearId
				break
			end
		end
	end
	tilesFor(page, #page.craftOrder)
	local material = GearMaterials.forChapter(page.craftAct, page.craftChapter)
	local have = if material then view.materials[material.id] or 0 else 0
	for index, gearId in page.craftOrder do
		local cost = GearUpgrade.craftCost(gearId)
		local note, noteColor
		if cost then
			note = `{MenuKit.withCommas(cost)} {if material then string.upper(material.name) else ""}`
			noteColor = if have >= cost then COLORS.EmeraldLight else COLORS.CrimsonLight
		else
			note, noteColor = "DROP ONLY", COLORS.Muted
		end
		GearTile.show(page.tiles[index], {
			gearId = gearId,
			grade = nil,
			level = 0,
			note = note,
			noteColor = noteColor,
			selected = gearId == page.craftSelected,
			dim = cost == nil,
		})
	end
	page.listEmpty.Visible = #page.craftOrder == 0
	page.listEmpty.Text = "THIS CHAPTER HAS NO GEAR YET."
	page.leftTitle.Text = `CH {page.craftChapter}: {chapterName(page.craftAct, page.craftChapter)}`
	page.leftCount.Text = `{#view.gear} / {Passes.gearBag(view)}`
	page.leftCount.TextColor3 = if #view.gear >= Passes.gearBag(view) then COLORS.CrimsonLight else COLORS.OffWhite
end

-- The top of the details: the rarity-framed forge pedestal, grade, level, name, and telemetry.
local function showHeader(
	page: GearPage,
	gearId: string,
	quality: number?,
	level: number,
	craftOwned: number?,
	heroId: string?,
	heroAscended: boolean?,
	heroSkin: string?
)
	local details = page.details
	local definition = GearDefinitions[gearId]
	local grade = if quality ~= nil then GearStats.grade(quality) else nil

	SuperheroTheme.styleRarityRim(details.pedestalRimGradient, definition.rarity)
	SuperheroTheme.styleRarityPlate(details.pedestalPlateGradient, definition.rarity)
	SuperheroTheme.styleRarityGlow(details.glow, definition.rarity, true)
	SuperheroTheme.setRarityBadge(details.rarityBadge, definition.rarity)
	MenuKit.showGear(details.picture, gearId)
	SuperheroTheme.styleCard(details.glow, details.picture, definition.rarity, "Preview")

	details.gradeBadge.Visible = grade ~= nil
	if grade then
		details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade] or COLORS.Steel
		details.gradeText.Text = grade
	end
	details.levelBadge.Visible = level > 0
	details.levelText.Text = if level > 0 then `+{level}` else ""
	details.levelText.TextColor3 = if level > GearConfig.GEM_LEVELS then COLORS.CyanLight else COLORS.GoldLight
	MenuKit.showHeroBadge(details.heroBadge, heroId, heroAscended, nil, heroSkin)
	if heroId and heroId ~= "" then
		details.kindText.Text = `ON {heroName(heroId)}`
		details.kindText.TextColor3 = COLORS.CyanLight
		details.kindPillStroke.Color = COLORS.Cyan
	else
		details.kindText.Text = SLOT_WORDS[definition.slot] or "GEAR"
		details.kindText.TextColor3 = COLORS.OffWhite
		details.kindPillStroke.Color = FORGE.Iron
	end
	details.name.Text = string.upper(definition.name)

	if quality ~= nil and grade ~= nil then
		details.gearMeta.Visible = true
		details.craftMeta.Visible = false
		local maxLevel = GearConfig.MAX_LEVEL
		if level >= maxLevel then
			details.levelPillText.Text = `MAX +{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.EmeraldLight
			details.levelPillStroke.Color = COLORS.Emerald
		elseif level > GearConfig.GEM_LEVELS then
			details.levelPillText.Text = `LB +{level}/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.CyanLight
			details.levelPillStroke.Color = COLORS.Cyan
		elseif level > 0 then
			details.levelPillText.Text = `LV +{level}/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.GoldLight
			details.levelPillStroke.Color = COLORS.Gold
		else
			details.levelPillText.Text = `LV +0/{maxLevel}`
			details.levelPillText.TextColor3 = COLORS.OffWhite
			details.levelPillStroke.Color = FORGE.Iron
		end
		local gradeColor = GRADE_COLORS[grade] or COLORS.Gold
		local rollPct = math.round(math.clamp(quality, 0, 1) * 100)
		details.rollLabel.Text = `GRADE {grade} • {rollPct}%`
		details.rollLabel.TextColor3 = gradeColor
		details.rollFill.BackgroundColor3 = gradeColor
		details.rollFill.Size = UDim2.fromScale(math.max(0.06, math.clamp(quality, 0, 1)), 1)
	else
		details.gearMeta.Visible = false
		details.craftMeta.Visible = true
		details.craftOwnedText.Text = `OWNED: {craftOwned or 0}`
		details.craftRangeText.Text = "ROLLS D – S"
	end
end

-- The cost row's icon: a whole image (an icon), or a piece of gear's picture.
local function setCostIcon(details: Details, image: string)
	details.costIcon.Image = image
	details.costIcon.ImageRectOffset = Vector2.zero
	details.costIcon.ImageRectSize = Vector2.zero
	details.costIcon.ResampleMode = Enum.ResamplerMode.Pixelated
end

local function showStatChips(details: Details, lines: { string }, rightTag: string, rightColor: Color3?)
	details.statsRightTag.Text = rightTag
	details.statsRightTag.TextColor3 = rightColor or COLORS.Muted
	-- The passive's card gets what the stats leave.
	local below = details.statsCard.Position.Y.Scale + StatChips.show(details.statChips, lines) + 0.028
	details.effectCard.Position = UDim2.fromScale(0, below)
	details.effectCard.Size = UDim2.fromScale(1, 1 - below)
end

local function showEffectCard(details: Details, gearId: string, quality: number)
	details.fitDescriptions()
	details.resetScroll(gearId)
	local definition = GearDefinitions[gearId]
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Cyan
	local passiveName, passiveDesc = GearStats.describePassive(gearId, quality)
	local abilityName, abilityDesc, abilityCd = GearStats.describeAbility(gearId, quality)

	details.passiveName.Text = if passiveName then string.upper(passiveName) else "NO PASSIVE"
	if abilityName and abilityDesc then
		details.abilityPill.Visible = true
		SuperheroTheme.rarityStroke(details.abilityPillStroke, definition.rarity)
		details.abilityPillText.Text = `ULT • {abilityCd or 0}S`
		details.effectAccent.BackgroundColor3 = rarityColor
		details.passiveName.Size = UDim2.fromScale(0.41, 0.24)
		local pText = StatusEffects.richText(passiveDesc or "")
		local aText = StatusEffects.richText(abilityDesc)
		local aLine = `{colored(`{string.upper(abilityName)}:`, COLORS.GoldLight)} {colored(aText, COLORS.AmberLight)}`
		details.effectDesc.Text = if pText ~= "" then `{pText}\n{aLine}` else aLine
	else
		details.abilityPill.Visible = false
		details.effectAccent.BackgroundColor3 = COLORS.Cyan
		details.passiveName.Size = UDim2.fromScale(0.70, 0.24)
		details.effectDesc.Text = StatusEffects.richText(passiveDesc or "")
	end
end

local function showPowerUp(page: GearPage, view: PlayerView, piece: GearSave)
	local details = page.details
	local reforgeId = if view.reforge then view.reforge.id else nil
	local step, gems = GearUpgrade.nextStep(piece)
	local level = piece.level

	details.modeCard.Visible = true
	details.statsCard.Visible = true
	details.effectCard.Visible = true
	details.modeAccent.BackgroundColor3 = if step == "Copy" then COLORS.Purple else FORGE.EmberLight
	if step == "Max" then
		details.modeTitle.Text =
			`LEVEL {colored(`+{level}`, COLORS.GoldLight)}  {colored("MAXED!", COLORS.EmeraldLight)}`
		details.modeSub.Text = `+{percent(level * GearConfig.LEVEL_GAIN)}% STATS`
		details.modeSub.TextColor3 = COLORS.EmeraldLight
	else
		details.modeTitle.Text =
			`LEVEL {colored(`+{level}`, COLORS.GoldLight)}  >  {colored(`+{level + 1}`, COLORS.EmeraldLight)}`
		details.modeSub.Text = `+{percent(GearConfig.LEVEL_GAIN)}% PER LV`
		details.modeSub.TextColor3 = COLORS.Muted
	end
	details.pipRow.Visible = true
	for index, pip in details.pips do
		local reached = index <= level
		local limit = index > GearConfig.GEM_LEVELS
		pip.BackgroundColor3 = if not reached then COLORS.Track elseif limit then COLORS.Purple else COLORS.Gold
	end

	showStatChips(
		details,
		statLines(piece, if step == "Max" then nil else level + 1),
		if step == "Max" then "MAX LEVEL" else `AT +{level + 1}`,
		if step == "Max" then COLORS.EmeraldLight else COLORS.GoldLight
	)
	showEffectCard(details, piece.gearId, piece.quality)

	local busy = isBusy(page)
	if step == "Gems" then
		setCostIcon(details, UiIcons.Gem)
		local enough = view.gems >= gems
		details.costText.Text = `{colored(
			MenuKit.withCommas(gems),
			if enough then COLORS.CyanLight else COLORS.CrimsonLight
		)} GEMS` .. `   {colored(`YOU HAVE {MenuKit.withCommas(view.gems)}`, COLORS.Muted)}`
		setButton(details.mainButton, if busy then "..." else "POWER UP", EMBER, enough and not busy)
	elseif step == "Copy" then
		local copy = GearUpgrade.spareCopy(view.gear, piece, reforgeId)
		local spare = GearUpgrade.spareCount(view.gear, piece, reforgeId)
		MenuKit.showGear(details.costIcon, piece.gearId)
		if copy then
			local grade = GearStats.grade(copy.quality)
			local copyLevel = if copy.level > 0 then ` +{copy.level}` else ""
			details.costText.Text = `USES 1 COPY: GRADE {colored(grade, GRADE_COLORS[grade])}{copyLevel}`
				.. `   {colored(`{spare} SPARE`, COLORS.Muted)}`
		else
			-- A locked copy is never used up (GearUpgrade.spareCopy).
			local locked = GearUpgrade.hasLockedCopy(view.gear, piece, reforgeId)
			details.costText.Text = colored(
				if locked then "YOUR SPARE COPY IS LOCKED" else "NEEDS A SPARE COPY OF THIS PIECE",
				COLORS.CrimsonLight
			)
		end
		setButton(details.mainButton, if busy then "..." else "LIMIT BREAK", PURPLE, copy ~= nil and not busy)
	else
		setCostIcon(details, UiIcons.Spark)
		details.costText.Text = colored(`+{GearConfig.MAX_LEVEL} IS THE TOP LEVEL`, COLORS.EmeraldLight)
		setButton(details.mainButton, "MAXED", IRON, false)
	end
end

-- The biggest text size a reforge card's stats can have with `lines` on one row each.
local function compareSize(label: TextLabel, lines: { string }): number
	for size = COMPARE_TEXT_MAX, COMPARE_TEXT_MIN + 1, -1 do
		local widest = 0
		for _, line in lines do
			widest = math.max(widest, TextService:GetTextSize(line, size, label.Font, Vector2.new(1e5, 1e5)).X)
		end
		if widest < label.AbsoluteSize.X then
			return size
		end
	end
	return COMPARE_TEXT_MIN
end

-- One card of the choice: a roll's grade, percentage and stats, or the `spin`'s while it spins.
local function fillCompareCard(
	card: CompareCard,
	piece: GearSave,
	quality: number,
	rolls: GearTypes.Rolls,
	other: GearTypes.Rolls?,
	spin: Spin?
)
	local shown = if spin then spin.quality else quality
	local grade = GearStats.grade(shown)
	local gradeColor = GRADE_COLORS[grade] or COLORS.Steel
	card.badge.BackgroundColor3 = gradeColor
	card.letter.Text = grade
	card.rollText.Text = `ROLL {math.round(math.clamp(shown, 0, 1) * 100)}%`
	card.rollText.TextColor3 = gradeColor
	card.stats.Text = compareText(piece.gearId, piece.level, rolls, other, spin)
	local lines = if spin then { COMPARE_LONGEST } else string.split(card.stats.ContentText, "\n")
	card.statsLimit.MaxTextSize = compareSize(card.stats, lines)
end

-- The two cards. While the new roll spins, neither the borders nor the old roll's colors give away
-- how it ends.
local function showCompare(page: GearPage, piece: GearSave, newQuality: number)
	local details = page.details
	local spin = page.spin
	-- The new roll's stats are the ones its quality rolls, as the server gives them (GearRolls).
	local oldRolls = piece.rolls or GearRolls.roll(piece.gearId, piece.quality)
	local newRolls = GearRolls.roll(piece.gearId, newQuality)
	fillCompareCard(details.oldCard, piece, piece.quality, oldRolls, if spin then nil else newRolls, nil)
	fillCompareCard(details.newCard, piece, newQuality, newRolls, oldRolls, spin)
	local better = newQuality > piece.quality
	details.newCard.stroke.Color = if spin
		then FORGE.EmberLight
		elseif better then COLORS.EmeraldLight
		else COLORS.CrimsonLight
	details.oldCard.stroke.Color = if spin or better then FORGE.Iron else FORGE.BrassLight
end

local function showReforge(page: GearPage, view: PlayerView, piece: GearSave)
	local details = page.details
	local grade = GearStats.grade(piece.quality)
	local waiting = view.reforge
	local busy = isBusy(page)
	setCostIcon(details, UiIcons.Ore)
	if waiting and waiting.id == piece.id then
		details.modeCard.Visible = false
		details.statsCard.Visible = false
		details.effectCard.Visible = false
		details.compare.Visible = true
		showCompare(page, piece, waiting.quality)
		details.costText.Text = colored("THE ORE IS SPENT: KEEP ONE OF THE TWO ROLLS", COLORS.GoldLight)
		details.mainButton.root.Visible = false
		details.autoButton.root.Visible = false
		details.keepButton.root.Visible = true
		details.takeButton.root.Visible = true
		setButton(details.keepButton, if busy then "..." else "KEEP OLD", BRASS, not busy)
		setButton(details.takeButton, if busy then "..." else "TAKE NEW", EMBER, not busy)
		return
	end

	details.modeCard.Visible = true
	details.statsCard.Visible = true
	details.effectCard.Visible = true
	details.modeAccent.BackgroundColor3 = FORGE.EmberLight
	-- The piece's grade is in the header (its grade bar), so the title leaves room for the pity.
	details.modeTitle.Text = "REFORGE ODDS"
	-- This rarity's own S pity (GearConfig.REFORGE_PITY): reforges since its last S.
	local rarity = GearDefinitions[piece.gearId].rarity
	local pity = (view.reforgePity or {})[rarity] or 0
	details.modeSub.Text = `{string.upper(rarity)} S PITY {pity}/{GearConfig.REFORGE_PITY}`
	details.modeSub.TextColor3 = COLORS.GoldLight
	details.oddsRow.Visible = true

	local autoLines, autoTag, autoColor = nil, "", COLORS.Muted
	if page.auto then
		autoLines, autoTag, autoColor = autoChips(page, piece)
	end
	if autoLines then
		showStatChips(details, autoLines, autoTag, autoColor)
	else
		showStatChips(details, statLines(piece), "CURRENT STATS", COLORS.Muted)
	end
	showEffectCard(details, piece.gearId, piece.quality)

	local cost = GearUpgrade.reforgeCost(piece.gearId)
	local enough = view.ore >= cost
	-- REFORGE and AUTO share the row.
	details.mainButton.root.Size = UDim2.fromScale(0.635, 0.138)
	details.autoButton.root.Visible = true
	if page.auto then
		local target = page.autoTarget or "S"
		details.costText.Text = `{colored("AUTO", FORGE.EmberLight)}  ROLL {page.autoRolls}  UNTIL {colored(
			target,
			GRADE_COLORS[target] or COLORS.White
		)}` .. `   {colored(`{MenuKit.withCommas(view.ore)} ORE LEFT`, COLORS.Muted)}`
		setButton(details.mainButton, "AUTO...", EMBER, false)
		setButton(details.autoButton, "STOP", SuperheroTheme.BUTTONS.Red, true)
		return
	end
	details.costText.Text = `{colored(MenuKit.withCommas(cost), if enough then COLORS.OffWhite else COLORS.CrimsonLight)} ORE`
		.. `   {colored(`YOU HAVE {MenuKit.withCommas(view.ore)}`, COLORS.Muted)}`
	local ready = enough and not busy and waiting == nil
	setButton(details.mainButton, if busy then "..." else "REFORGE", EMBER, ready)
	-- AUTO rolls until a grade better than the piece's, so not once it's S.
	setButton(details.autoButton, "AUTO", BRASS, ready and GRADE_RANK[grade] < GRADE_RANK.S)
end

local function showCraft(page: GearPage, view: PlayerView, gearId: string)
	local details = page.details
	local definition = GearDefinitions[gearId]
	local cost, material = GearUpgrade.craftCost(gearId)

	details.modeCard.Visible = true
	details.statsCard.Visible = true
	details.effectCard.Visible = true
	details.modeAccent.BackgroundColor3 = if cost then FORGE.BrassLight else COLORS.Crimson
	details.modeTitle.Text = if cost then "FORGE CRAFTING" else "DROP ONLY"
	details.modeSub.Text = if cost then "RANDOM GRADE" else "STORY DROP"
	details.modeSub.TextColor3 = if cost then FORGE.BrassLight else COLORS.CrimsonLight
	details.craftNote.Visible = true
	details.craftNote.Text = if cost
		then "CRAFTED PIECES ROLL GRADE D TO S LIKE STORY DROPS"
		else `{string.upper(definition.rarity)} GEAR ONLY DROPS IN STORY STAGES`
	details.craftNote.TextColor3 = if cost then COLORS.OffWhite else COLORS.CrimsonLight

	local main = definition.main
	local worst = GearStats.stats(gearId, 0)[main]
	local best = GearStats.stats(gearId, 1)[main]
	local rangeLines = { `+{percent(worst)}–{percent(best)}% {GearStats.STAT_NAMES[main]}` }
	local extras = GearStats.describeExtras(gearId)
	if extras then
		table.insert(rangeLines, extras)
	end
	showStatChips(details, rangeLines, "GRADE D TO S", COLORS.GoldLight)
	showEffectCard(details, gearId, 1)

	local busy = isBusy(page)
	local full = #view.gear >= Passes.gearBag(view)
	if cost and material then
		setCostIcon(details, UiIcons.Materials[material.id] or "")
		local have = view.materials[material.id] or 0
		local enough = have >= cost
		details.costText.Text = `{colored(
			MenuKit.withCommas(cost),
			if enough then COLORS.EmeraldLight else COLORS.CrimsonLight
		)}` .. ` / {MenuKit.withCommas(have)} {colored(string.upper(material.name), material.color)}`
		local text = if busy then "..." elseif full then "BAG FULL" elseif enough then "CRAFT" else "NEED MORE"
		setButton(details.mainButton, text, EMBER, enough and not full and not busy)
	else
		setCostIcon(details, "")
		details.costText.Text = colored("A RARE DROP IN THIS CHAPTER'S STAGES", COLORS.Muted)
		setButton(details.mainButton, "DROP ONLY", IRON, false)
	end
end

-- Shows everything for the tab, from the latest data.
function GearPage.refresh(page: GearPage)
	local view = page.view
	if view == nil then
		return
	end
	page.gems.Text = MenuKit.withCommas(view.gems)
	page.ore.Text = MenuKit.withCommas(view.ore)
	for key, button in page.tabButtons do
		local active = key == page.tab
		button.setPalette(if active then EMBER else IRON)
		button.face.ImageColor3 = if active then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(205, 200, 196)
	end
	local tab = page.tab

	-- The left: act tabs and a chapter strip on CRAFT, then the grid.
	local craft = tab == "Craft"
	page.actStrip.Visible = craft
	page.chapterStrip.Visible = craft
	page.list.Position = if craft then UDim2.fromScale(0.03, 0.335) else UDim2.fromScale(0.03, 0.095)
	page.list.Size = if craft then UDim2.fromScale(0.94, 0.645) else UDim2.fromScale(0.94, 0.885)
	sizeGrid(page)

	local details = page.details
	details.lockBadge.Visible = false
	details.pipRow.Visible = false
	details.oddsRow.Visible = false
	details.craftNote.Visible = false
	details.compare.Visible = false
	details.mainButton.root.Visible = true
	details.mainButton.root.Size = UDim2.fromScale(0.936, 0.138)
	details.autoButton.root.Visible = false
	details.keepButton.root.Visible = false
	details.takeButton.root.Visible = false

	if craft then
		showCraftGrid(page, view)
		local gearId = page.craftSelected
		details.filled.Visible = gearId ~= nil
		details.empty.Visible = gearId == nil
		if gearId then
			local ownedCount = 0
			for _, p in view.gear do
				if p.gearId == gearId then
					ownedCount += 1
				end
			end
			showHeader(page, gearId, nil, 0, ownedCount, nil, nil)
			showCraft(page, view, gearId)
		end
		return
	end

	-- A waiting reforge keeps REFORGE on its piece.
	if tab == "Reforge" and view.reforge then
		page.selected = view.reforge.id
	end
	showPieceGrid(page, view)
	if findPiece(view, page.selected) == nil then
		page.selected = page.order[1]
		showPieceGrid(page, view)
	end
	local piece = findPiece(view, page.selected)
	details.filled.Visible = piece ~= nil
	details.empty.Visible = piece == nil
	details.empty.Text = "NO GEAR YET. PLAY STORY MODE OR CRAFT SOME!"
	if piece == nil then
		return
	end
	local equippedHero = if piece.hero ~= "" then piece.hero else nil
	local heroSave = if equippedHero then view.heroes[equippedHero] else nil
	showHeader(
		page,
		piece.gearId,
		piece.quality,
		piece.level,
		nil,
		equippedHero,
		if heroSave then heroSave.ascended else nil,
		if heroSave then heroSave.skin else nil
	)
	details.lockBadge.Visible = piece.locked == true
	if tab == "PowerUp" then
		showPowerUp(page, view, piece)
	else
		showReforge(page, view, piece)
	end
end

-- The new roll lands: its real grade, percentage and stats, and the two cards' colors.
local function landReforge(page: GearPage)
	stopSpin(page)
	GearPage.refresh(page)
	local view = page.view
	local waiting = if view then view.reforge else nil
	if waiting == nil then
		return
	end
	local grade = GearStats.grade(waiting.quality)
	local scale = page.details.newCard.badgeScale
	scale.Scale = 1.4
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.playReforgeLand(grade)
	pop(page, `NEW ROLL: {grade}!`, GRADE_COLORS[grade] or COLORS.White)
end

-- Spins the NEW ROLL card's grade, percentage, stats and numbers. The stats land one by one from the
-- top, then the grade with its percentage.
local function spinReforge(page: GearPage)
	local view = page.view
	local waiting = if view then view.reforge else nil
	local piece = if view and waiting then findPiece(view, waiting.id) else nil
	if waiting == nil or piece == nil then
		GearPage.refresh(page)
		return
	end
	local spin = startSpin(page)
	local mine = page.flickerVersion
	turnSpin(spin, piece.gearId)
	GearPage.refresh(page)
	local count = GearRolls.count(GearDefinitions[piece.gearId].rarity)
	local started = os.clock()
	task.spawn(function()
		while page.flickerVersion == mine do
			local past = os.clock() - started - REFORGE_FLICKER
			local landed = if past < 0 then 0 else math.floor(past / REFORGE_LAND_STEP) + 1
			if landed > count then
				landReforge(page)
				return
			end
			turnSpin(spin, piece.gearId)
			spin.landed = landed
			showCompare(page, piece, waiting.quality)
			-- (A little higher with each stat that lands.)
			SoundPlayer.play("prog_reforge_tick", { pitch = 1 + 0.06 * landed })
			task.wait(SPIN_TICK)
		end
	end)
end

-- CRAFT's chapters for the act on show: one button a chapter, with its material and how much of it
-- the player has. Built again when the act changes, so an act with more chapters gets narrower
-- buttons.
local function buildChapters(page: GearPage)
	for _, chapterButton in page.chapterButtons do
		chapterButton.button:Destroy()
	end
	table.clear(page.chapterButtons)
	local materials = GearMaterials.forAct(page.craftAct)
	local slotWidth = 1 / math.max(#materials, 1)
	for index, material in materials do
		local button = Instance.new("TextButton")
		button.Name = `Chapter{material.chapter}`
		button.Text = ""
		button.AutoButtonColor = true
		button.BackgroundColor3 = FORGE.SootLight
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale((index - 1) * slotWidth + slotWidth * 0.04, 0)
		button.Size = UDim2.fromScale(slotWidth * 0.92, 1)
		button.ZIndex = 8
		button.Parent = page.chapterStrip
		SuperheroTheme.corner(button, 3)
		local stroke = SuperheroTheme.stroke(button, material.color, 1.5)
		local icon = SuperheroTheme.icon(
			"Icon",
			UiIcons.Materials[material.id] or "",
			UDim2.fromScale(0.5, 0.05),
			UDim2.fromScale(0.8, 0.44),
			button,
			true
		)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.ZIndex = 9
		SuperheroTheme.text(
			"Chapter",
			`CH {material.chapter}`,
			FORGE.Ash,
			UDim2.fromScale(0.05, 0.5),
			UDim2.fromScale(0.9, 0.22),
			button,
			{ strokeThickness = 1.3, zIndex = 9 }
		)
		local count = SuperheroTheme.text(
			"Count",
			"0",
			material.color,
			UDim2.fromScale(0.05, 0.74),
			UDim2.fromScale(0.9, 0.22),
			button,
			{ strokeThickness = 1.3, zIndex = 9 }
		)
		local chapter = material.chapter
		button.Activated:Connect(function()
			if page.craftChapter ~= chapter then
				SoundPlayer.play("ui_filter")
				page.craftChapter = chapter
				page.craftSelected = nil
				GearPage.refresh(page)
			end
		end)
		table.insert(page.chapterButtons, { button = button, stroke = stroke, count = count, chapter = chapter })
	end
end

-- CRAFT shows `act` (and its first chapter, unless `chapter` is one of its own).
local function setCraftAct(page: GearPage, act: number, chapter: number?)
	local materials = GearMaterials.forAct(act)
	if #materials == 0 then
		return
	end
	local actChanged = page.craftAct ~= act or #page.chapterButtons == 0
	page.craftAct = act
	local wanted = materials[1].chapter
	if chapter and GearMaterials.forChapter(act, chapter) then
		wanted = chapter
	end
	if wanted ~= page.craftChapter or actChanged then
		page.craftChapter = wanted
		page.craftSelected = nil
	end
	if actChanged then
		buildChapters(page)
	end
end

function GearPage.create(parent: Frame, overlay: Instance, callbacks: Callbacks): GearPage
	local root = Instance.new("Frame")
	root.Name = "GearPage"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 5
	root.Parent = parent

	-- The tabs, and the gems and ore.
	local tabButtons: { [Tab]: ArcadeButton } = {}
	for index, tab in TABS do
		tabButtons[tab.key] = SuperheroTheme.arcadeButton({
			name = tab.key,
			text = tab.title,
			position = UDim2.fromScale((index - 1) * 0.185, 0),
			size = UDim2.fromScale(0.175, 0.075),
			parent = root,
			palette = IRON,
			icon = tab.icon,
			zIndex = 6,
		})
	end
	local gems = buildPill(
		"Gems",
		UiIcons.Gem,
		UDim2.fromScale(0.6, 0.005),
		UDim2.fromScale(0.19, 0.065),
		COLORS.CyanLight,
		root
	)
	local ore = buildPill(
		"Ore",
		UiIcons.Ore,
		UDim2.fromScale(0.81, 0.005),
		UDim2.fromScale(0.19, 0.065),
		FORGE.EmberLight,
		root
	)

	-- The left: what to pick.
	local left, leftBody = buildPanel("Pick", UDim2.fromScale(0, 0.09), UDim2.fromScale(0.585, 0.91), root)
	local leftTitle = SuperheroTheme.text(
		"Title",
		"",
		FORGE.BrassLight,
		UDim2.fromScale(0.04, 0.015),
		UDim2.fromScale(0.7, 0.065),
		leftBody,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 8 }
	)
	local leftCount = SuperheroTheme.text(
		"Count",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.74, 0.02),
		UDim2.fromScale(0.22, 0.055),
		leftBody,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 8 }
	)

	-- CRAFT's acts, one tab each (GearMaterials.acts), and the chosen act's chapters.
	local actStrip = Instance.new("Frame")
	actStrip.Name = "Acts"
	actStrip.BackgroundTransparency = 1
	actStrip.Position = UDim2.fromScale(0.03, 0.09)
	actStrip.Size = UDim2.fromScale(0.94, 0.065)
	actStrip.Visible = false
	actStrip.ZIndex = 7
	actStrip.Parent = leftBody
	local chapterStrip = Instance.new("Frame")
	chapterStrip.Name = "Chapters"
	chapterStrip.BackgroundTransparency = 1
	chapterStrip.Position = UDim2.fromScale(0.03, 0.17)
	chapterStrip.Size = UDim2.fromScale(0.94, 0.15)
	chapterStrip.Visible = false
	chapterStrip.ZIndex = 7
	chapterStrip.Parent = leftBody

	local list = Instance.new("ScrollingFrame")
	list.Name = "Grid"
	list.BackgroundColor3 = FORGE.Soot
	list.BackgroundTransparency = 0.15
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.03, 0.095)
	list.Size = UDim2.fromScale(0.94, 0.885)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = FORGE.Brass
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 7
	list.Parent = leftBody
	SuperheroTheme.stroke(list, COLORS.Ink, 1.6)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, GRID_PAD)
	padding.PaddingLeft = UDim.new(0, GRID_PAD)
	padding.PaddingRight = UDim.new(0, GRID_PAD)
	padding.PaddingBottom = UDim.new(0, GRID_PAD)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP)
	grid.Parent = list
	local listEmpty = SuperheroTheme.text(
		"Empty",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.4),
		UDim2.fromScale(0.8, 0.12),
		leftBody,
		{ strokeThickness = 1.4, zIndex = 9 }
	)
	listEmpty.TextWrapped = true
	listEmpty.Visible = false

	-- The right: the chosen piece and what to do with it.
	local right, rightBody = buildPanel("Details", UDim2.fromScale(0.6, 0.09), UDim2.fromScale(0.4, 0.91), root)
	local details = buildDetails(rightBody)

	local page: GearPage
	local autoModal = ReforgeAutoModal.create(overlay, {
		onStart = function(id: number, target: string)
			startAuto(page, id, target)
		end,
	})

	local acts = GearMaterials.acts()
	page = {
		root = root,
		callbacks = callbacks,
		tab = "PowerUp",
		tabButtons = tabButtons,
		gems = gems,
		ore = ore,
		left = left,
		right = right,
		leftTitle = leftTitle,
		leftCount = leftCount,
		actStrip = actStrip,
		actButtons = {},
		chapterStrip = chapterStrip,
		chapterButtons = {},
		list = list,
		grid = grid,
		listEmpty = listEmpty,
		tiles = {},
		order = {},
		craftOrder = {},
		details = details,
		autoModal = autoModal,
		view = nil,
		selected = nil,
		craftAct = acts[1] or 1,
		craftChapter = 1,
		craftSelected = nil,
		busy = false,
		busySince = 0,
		spin = nil,
		flickerVersion = 0,
		open = false,
		auto = false,
		autoId = nil,
		autoTarget = nil,
		autoRolls = 0,
		autoVersion = 0,
		autoRolled = nil,
	}

	-- One tab an act; narrower when there are many.
	local actWidth = math.min(0.18, 1 / math.max(#acts, 1) - 0.01)
	for index, act in acts do
		local button = SuperheroTheme.arcadeButton({
			name = `Act{act}`,
			text = `ACT {act}`,
			position = UDim2.fromScale((index - 1) * (actWidth + 0.01), 0),
			size = UDim2.fromScale(actWidth, 1),
			parent = actStrip,
			palette = IRON,
			zIndex = 8,
		})
		page.actButtons[act] = button
		button.root.Activated:Connect(function()
			if page.craftAct ~= act then
				SoundPlayer.play("ui_tab")
				setCraftAct(page, act, nil)
				GearPage.refresh(page)
			end
		end)
	end
	setCraftAct(page, page.craftAct, nil)

	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		sizeGrid(page)
	end)
	for key, button in tabButtons do
		button.root.Activated:Connect(function()
			if page.tab ~= key then
				SoundPlayer.play("ui_tab")
				stopAuto(page, "AUTO STOPPED")
				stopSpin(page)
				page.tab = key
				GearPage.refresh(page)
			end
		end)
	end

	details.mainButton.root.Activated:Connect(function()
		local view = page.view
		if view == nil or isBusy(page) or page.auto then
			return
		end
		if page.tab == "Craft" then
			local gearId = page.craftSelected
			if gearId == nil then
				return
			end
			local cost, material = GearUpgrade.craftCost(gearId)
			if cost == nil or material == nil then
				SoundPlayer.play("ui_error")
				return
			end
			if #view.gear >= Passes.gearBag(view) then
				SoundPlayer.play("ui_error")
				pop(page, "BAG FULL!", COLORS.CrimsonLight)
				return
			end
			if (view.materials[material.id] or 0) < cost then
				SoundPlayer.play("ui_error")
				pop(page, `NEED MORE {string.upper(material.name)}`, COLORS.CrimsonLight)
				return
			end
			send(page)
			callbacks.onCraft(gearId)
		else
			local piece = findPiece(view, page.selected)
			if piece == nil then
				return
			end
			if page.tab == "PowerUp" then
				local nextStep, price = GearUpgrade.nextStep(piece)
				local reforgeId = if view.reforge then view.reforge.id else nil
				if nextStep == "Max" then
					SoundPlayer.play("ui_error")
					return
				elseif nextStep == "Gems" and view.gems < price then
					SoundPlayer.play("ui_error")
					pop(page, "NOT ENOUGH GEMS", COLORS.CrimsonLight)
					return
				elseif nextStep == "Copy" and GearUpgrade.spareCopy(view.gear, piece, reforgeId) == nil then
					SoundPlayer.play("ui_error")
					local locked = GearUpgrade.hasLockedCopy(view.gear, piece, reforgeId)
					pop(page, if locked then "UNLOCK IT IN THE BAG" else "NEEDS A SPARE COPY", COLORS.CrimsonLight)
					return
				end
				send(page)
				callbacks.onPowerUp(piece.id)
			else
				if view.ore < GearUpgrade.reforgeCost(piece.gearId) then
					SoundPlayer.play("ui_error")
					pop(page, "NOT ENOUGH ORE", COLORS.CrimsonLight)
					return
				end
				send(page)
				callbacks.onReforge(piece.id)
			end
		end
		GearPage.refresh(page)
	end)
	details.autoButton.root.Activated:Connect(function()
		if page.auto then
			SoundPlayer.play("ui_toggle_off")
			stopAuto(page, "AUTO STOPPED")
			return
		end
		local view = page.view
		local piece = if view then findPiece(view, page.selected) else nil
		if view == nil or piece == nil or isBusy(page) or view.reforge then
			SoundPlayer.play("ui_error")
			return
		end
		if GRADE_RANK[GearStats.grade(piece.quality)] >= GRADE_RANK.S then
			SoundPlayer.play("ui_error")
			pop(page, "ALREADY GRADE S!", FORGE.BrassLight)
			return
		end
		if view.ore < GearUpgrade.reforgeCost(piece.gearId) then
			SoundPlayer.play("ui_error")
			pop(page, "NOT ENOUGH ORE", COLORS.CrimsonLight)
			return
		end
		ReforgeAutoModal.open(page.autoModal, piece.id, view)
	end)
	details.keepButton.root.Activated:Connect(function()
		if page.spin then
			-- Not a choice yet: a tap while it spins lands the roll at once.
			landReforge(page)
		elseif page.view and page.view.reforge and not isBusy(page) then
			send(page)
			callbacks.onChoose(false)
			GearPage.refresh(page)
		end
	end)
	details.takeButton.root.Activated:Connect(function()
		if page.spin then
			-- Not a choice yet: a tap while it spins lands the roll at once.
			landReforge(page)
		elseif page.view and page.view.reforge and not isBusy(page) then
			send(page)
			callbacks.onChoose(true)
			GearPage.refresh(page)
		end
	end)

	return page
end

-- Opens on `tab`, and on CRAFT on `act`'s `chapter` if given.
function GearPage.show(page: GearPage, tab: Tab, act: number?, chapter: number?)
	page.open = true
	page.tab = tab
	if act and chapter and GearMaterials.forChapter(act, chapter) then
		setCraftAct(page, act, chapter)
	end
	-- A waiting reforge is shown first.
	if page.view and page.view.reforge and tab == "PowerUp" then
		page.tab = "Reforge"
	end
	GearPage.refresh(page)
	sizeGrid(page)
end

-- The GEAR screen closed: AUTO REFORGE stops, and new data waits until it opens again.
function GearPage.hide(page: GearPage)
	stopAuto(page)
	ReforgeAutoModal.close(page.autoModal)
	page.open = false
	stopSpin(page)
end

-- New numbers from the server.
function GearPage.setData(page: GearPage, view: PlayerView)
	page.view = view
	ReforgeAutoModal.setData(page.autoModal, view)
	if page.open then
		GearPage.refresh(page)
	end
end

-- One roll of AUTO REFORGE landed: `quality` was rolled, and `kept` if it was better. Stops at the
-- grade it rolls until, otherwise sends the next roll after a moment.
local function autoLanded(page: GearPage, quality: number, kept: boolean)
	page.autoRolls += 1
	page.autoRolled = { quality = quality, kept = kept }
	stopSpin(page)
	GearPage.refresh(page)
	local details = page.details
	local grade = GearStats.grade(quality)
	local target = page.autoTarget or "S"
	if kept then
		ForgeTheme.sparks(details.stage, Vector2.new(0.5, 0.55), 12, EFFECT_Z)
		local scale = details.levelScale
		scale.Scale = 1.3
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		if GRADE_RANK[grade] >= (GRADE_RANK[target] or 0) then
			stopAuto(page)
			SoundPlayer.playReforgeLand(grade)
			ForgeTheme.strike(details.stage, EFFECT_Z)
			pop(page, `GRADE {grade}! IN {page.autoRolls} ROLLS`, GRADE_COLORS[grade] or COLORS.White)
			return
		end
		SoundPlayer.play("prog_reforge_keep", { pitch = 1.06 })
		pop(page, `BETTER: {grade}!`, GRADE_COLORS[grade] or COLORS.White)
	else
		SoundPlayer.play("prog_reforge_tick")
		ForgeTheme.sparks(details.stage, Vector2.new(0.5, 0.55), 4, EFFECT_Z)
	end
	local version = page.autoVersion
	task.delay(AUTO_SHOWN, function()
		if page.auto and page.autoVersion == version then
			spinAuto(page)
		end
	end)
	task.delay(GearConfig.AUTO_REFORGE_INTERVAL, function()
		if page.auto and page.autoVersion == version then
			autoRoll(page)
		end
	end)
end

-- The server's answer (ForgeService): "PoweredUp", "Reforged", "AutoReforged", "Chosen", "Crafted" or
-- "Refused". The buttons work again.
function GearPage.answered(page: GearPage, kind: string, first: any, second: any, third: any)
	page.busy = false
	if not page.open then
		return
	end
	local details = page.details
	if kind == "PoweredUp" and typeof(second) == "number" then
		GearPage.refresh(page)
		local limit = second > GearConfig.GEM_LEVELS
		SoundPlayer.play(if limit then "prog_limit_break" else "prog_power_up")
		pop(
			page,
			if limit then `LIMIT BREAK! +{second}` else `POWER UP! +{second}`,
			if limit then COLORS.PurpleLight else FORGE.EmberGlow
		)
		ForgeTheme.strike(details.stage, EFFECT_Z)
		local scale = details.levelScale
		scale.Scale = 1.6
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif kind == "Reforged" then
		page.tab = "Reforge"
		spinReforge(page)
		ForgeTheme.sparks(details.stage, Vector2.new(0.5, 0.55), 10, EFFECT_Z)
	elseif kind == "AutoReforged" and typeof(second) == "number" then
		if page.auto and first == page.autoId then
			autoLanded(page, second, third == true)
		else
			GearPage.refresh(page)
		end
	elseif kind == "Chosen" then
		stopSpin(page)
		GearPage.refresh(page)
		SoundPlayer.play("prog_reforge_keep", { pitch = if second == true then 1.08 else 0.94 })
		pop(
			page,
			if second == true then "NEW ROLL TAKEN!" else "OLD ROLL KEPT",
			if second == true then FORGE.EmberGlow else FORGE.BrassLight
		)
	elseif kind == "Crafted" and typeof(second) == "number" then
		GearPage.refresh(page)
		SoundPlayer.play("prog_craft")
		ForgeTheme.strike(details.stage, EFFECT_Z)
		local grade = GearStats.grade(second)
		pop(page, `CRAFTED! GRADE {grade}`, GRADE_COLORS[grade] or FORGE.EmberGlow)
	elseif kind == "Refused" then
		SoundPlayer.play("ui_error")
		if first == "AutoReforge" and page.auto then
			stopAuto(page, "AUTO STOPPED", COLORS.CrimsonLight)
			return
		end
		GearPage.refresh(page)
		pop(page, "CAN'T DO THAT NOW", COLORS.CrimsonLight)
	else
		GearPage.refresh(page)
	end
end

return GearPage
