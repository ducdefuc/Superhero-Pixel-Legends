--!strict
-- Heroes > UPGRADE > GEAR (owner, 2026-12-11): three tabs along the top, with the gems and ore on
-- the right, in the forge's blacksmith look (ForgeTheme).
-- - POWER UP: pick a piece on the left; the right shows its level (+0 to +10, gem levels then limit
--   break levels), its stats now and at the next level, and what the next level takes: gems up to
--   +5 (160, 320, 480, 640, 800), then a spare copy of the same piece (LIMIT BREAK) up to +10
--   (GearUpgrade).
-- - REFORGE: pick a piece; ore rolls its grade again (D to S, never X). The new roll waits next to
--   the old one until the player keeps one (KEEP OLD or TAKE NEW). While a choice waits, REFORGE
--   shows it. AUTO (ReforgeAutoModal, like the emblems' AUTO ROLL) rolls again and again until a
--   chosen grade, keeping only better rolls; STOP ends it.
-- - CRAFT: pick an act and a chapter (each chapter with its own material, GearMaterials) and one of
--   its pieces: Rare to Legendary craft for the chapter's material, Mythic only drops. The act tabs
--   and chapter buttons come from GearMaterials, so a new act's materials bring their own.
-- AUTO SELL is in the BAG (owner, 2026-12-11).
-- The server does it all (Forge remote, Server/Gear/ForgeService); the buttons wait for its answer.
-- A stronger piece joins the battle when the Heroes menu closes, like a level-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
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
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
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
local GRID_GAP = 6
local GRID_PAD = 6
local TILE_ASPECT = 0.82
-- How many text lines the details have.
local LINES = 6
-- A request the server never answered stops blocking the buttons after this long.
local BUSY_TIMEOUT = 5
-- How long a reforge's new grade flickers before it lands.
local REFORGE_FLICKER = 0.45
local GRADE_RANK: { [string]: number } = { X = 6, S = 5, A = 4, B = 3, C = 2, D = 1 }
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

type CompareCard = {
	root: Frame,
	stroke: UIStroke,
	title: TextLabel,
	badge: Frame,
	letter: TextLabel,
	stats: TextLabel,
}

type Details = {
	body: Frame,
	empty: TextLabel,
	filled: Frame,
	stage: Frame,
	glow: Frame,
	picture: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
	levelText: TextLabel,
	levelScale: UIScale,
	name: TextLabel,
	info: TextLabel,
	lines: { TextLabel },
	pipRow: Frame,
	pips: { Frame },
	compare: Frame,
	oldCard: CompareCard,
	newCard: CompareCard,
	costIcon: ImageLabel,
	costText: TextLabel,
	mainButton: ArcadeButton,
	keepButton: ArcadeButton,
	takeButton: ArcadeButton,
	autoButton: ArcadeButton,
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
	-- Bumped by each reforge answer, so an older flicker stops.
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

-- The piece's stats as rich text lines: `now`'s values, and `after`'s after an arrow where they
-- differ (green if more).
local function statLines(gearId: string, quality: number, level: number, after: number?): { string }
	local now = GearStats.stats(gearId, quality, level)
	local later = if after then GearStats.stats(gearId, quality, after) else nil
	local lines = {}
	for _, stat in GearStats.STAT_ORDER do
		local value = now[stat]
		if value then
			local line = GearStats.describeStat(stat, value)
			local next = if later then later[stat] else nil
			if next and math.abs(next - value) > 1e-9 then
				line ..= `  >  {colored(`+{percent(next)}%`, COLORS.EmeraldLight)}`
			end
			table.insert(lines, line)
		end
	end
	return lines
end

-- A quality's stats compared with `other`'s, as one rich text block: green where they're more,
-- red where less.
local function compareText(gearId: string, quality: number, level: number, other: number): string
	local mine = GearStats.stats(gearId, quality, level)
	local theirs = GearStats.stats(gearId, other, level)
	local lines = {}
	for _, stat in GearStats.STAT_ORDER do
		local value = mine[stat]
		if value then
			local base = theirs[stat] or value
			local color = if value > base + 1e-9
				then COLORS.EmeraldLight
				elseif value < base - 1e-9 then COLORS.CrimsonLight
				else COLORS.OffWhite
			table.insert(lines, colored(GearStats.describeStat(stat, value), color))
		end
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
	root.BackgroundColor3 = FORGE.Soot
	root.BackgroundTransparency = 0.1
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(x, 0)
	root.Size = UDim2.fromScale(0.44, 1)
	root.ZIndex = 8
	root.Parent = parent
	SuperheroTheme.corner(root, 3)
	local stroke = SuperheroTheme.stroke(root, FORGE.Iron, 2)
	local titleLabel = SuperheroTheme.text(
		"Title",
		title,
		FORGE.BrassLight,
		UDim2.fromScale(0.06, 0.03),
		UDim2.fromScale(0.88, 0.13),
		root,
		{ strokeThickness = 1.6, zIndex = 9 }
	)
	local badge = Instance.new("Frame")
	badge.Name = "Grade"
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.fromScale(0.5, 0.2)
	badge.Size = UDim2.fromScale(0.36, 0.32)
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	badge.BackgroundColor3 = GRADE_COLORS.S
	badge.BorderSizePixel = 0
	badge.Rotation = -4
	badge.ZIndex = 9
	badge.Parent = root
	SuperheroTheme.corner(badge, 3)
	SuperheroTheme.stroke(badge, COLORS.Ink, 2)
	local letter = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		badge,
		{ strokeThickness = 2, zIndex = 10 }
	)
	local stats = SuperheroTheme.text(
		"Stats",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.58),
		UDim2.fromScale(0.88, 0.38),
		root,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	stats.RichText = true
	stats.TextWrapped = true
	stats.TextYAlignment = Enum.TextYAlignment.Top
	return { root = root, stroke = stroke, title = titleLabel, badge = badge, letter = letter, stats = stats }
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

	local stage, glow = BagArt.stage("Stage", UDim2.fromScale(0.04, 0.025), UDim2.fromScale(0.92, 0.27), filled, 7)
	-- The forge's anvil-dark stage: soot instead of the comic halftone.
	stage.BackgroundColor3 = FORGE.Soot
	local halftone = stage:FindFirstChild("Halftone")
	if halftone and halftone:IsA("GuiObject") then
		halftone.Visible = false
	end
	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.54), UDim2.fromScale(0.8, 0.78), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 8
	TweenService:Create(
		picture,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.03, 0.06)
	gradeBadge.Size = UDim2.fromScale(0.15, 0.28)
	gradeBadge.BackgroundColor3 = GRADE_COLORS.S
	gradeBadge.BorderSizePixel = 0
	gradeBadge.Rotation = -6
	gradeBadge.ZIndex = 9
	gradeBadge.Parent = stage
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 2)
	local gradeText = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		gradeBadge,
		{ strokeThickness = 2, zIndex = 10 }
	)

	local levelText = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.97, 0.06),
		UDim2.fromScale(0.3, 0.24),
		stage,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 2.2, zIndex = 10 }
	)
	levelText.AnchorPoint = Vector2.new(1, 0)
	local levelScale = Instance.new("UIScale")
	levelScale.Parent = levelText

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.31),
		UDim2.fromScale(0.9, 0.055),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)
	local info = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.372),
		UDim2.fromScale(0.9, 0.034),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	info.RichText = true

	local lines: { TextLabel } = {}
	for index = 1, LINES do
		local line = SuperheroTheme.text(
			`Line{index}`,
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.05, 0.425 + (index - 1) * 0.048),
			UDim2.fromScale(0.9, 0.038),
			filled,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
		)
		line.RichText = true
		table.insert(lines, line)
	end

	-- POWER UP's level pips, on the second line: the gem levels, a gap, then the limit breaks.
	local pipRow = Instance.new("Frame")
	pipRow.Name = "Pips"
	pipRow.BackgroundTransparency = 1
	pipRow.Position = UDim2.fromScale(0.05, 0.425 + 0.048)
	pipRow.Size = UDim2.fromScale(0.9, 0.034)
	pipRow.Visible = false
	pipRow.ZIndex = 8
	pipRow.Parent = filled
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
		pip.ZIndex = 9
		pip.Parent = pipRow
		SuperheroTheme.corner(pip, 2)
		SuperheroTheme.stroke(pip, COLORS.Ink, 1.4)
		table.insert(pips, pip)
	end

	-- REFORGE's choice: the old roll and the new one side by side.
	local compare = Instance.new("Frame")
	compare.Name = "Compare"
	compare.BackgroundTransparency = 1
	compare.Position = UDim2.fromScale(0.04, 0.42)
	compare.Size = UDim2.fromScale(0.92, 0.29)
	compare.Visible = false
	compare.ZIndex = 8
	compare.Parent = filled
	local oldCard = buildCompareCard("Old", "NOW", 0, compare)
	local newCard = buildCompareCard("New", "NEW ROLL", 0.56, compare)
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
	costRow.BackgroundTransparency = 0.1
	costRow.BorderSizePixel = 0
	costRow.Position = UDim2.fromScale(0.04, 0.725)
	costRow.Size = UDim2.fromScale(0.92, 0.075)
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
		position = UDim2.fromScale(0.04, 0.83),
		size = UDim2.fromScale(0.92, 0.13),
		parent = filled,
		palette = EMBER,
		zIndex = 8,
	})
	local keepButton = SuperheroTheme.arcadeButton({
		name = "Keep",
		text = "KEEP OLD",
		position = UDim2.fromScale(0.04, 0.83),
		size = UDim2.fromScale(0.44, 0.13),
		parent = filled,
		palette = BRASS,
		zIndex = 8,
	})
	local takeButton = SuperheroTheme.arcadeButton({
		name = "Take",
		text = "TAKE NEW",
		position = UDim2.fromScale(0.52, 0.83),
		size = UDim2.fromScale(0.44, 0.13),
		parent = filled,
		palette = EMBER,
		zIndex = 8,
	})
	-- REFORGE's AUTO (ReforgeAutoModal), beside its REFORGE button; STOP while it runs.
	local autoButton = SuperheroTheme.arcadeButton({
		name = "Auto",
		text = "AUTO",
		position = UDim2.fromScale(0.68, 0.83),
		size = UDim2.fromScale(0.28, 0.13),
		parent = filled,
		palette = BRASS,
		icon = UiIcons.Flame,
		zIndex = 8,
	})
	autoButton.root.Visible = false

	return {
		body = body,
		empty = empty,
		filled = filled,
		stage = stage,
		glow = glow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		levelText = levelText,
		levelScale = levelScale,
		name = name,
		info = info,
		lines = lines,
		pipRow = pipRow,
		pips = pips,
		compare = compare,
		oldCard = oldCard,
		newCard = newCard,
		costIcon = costIcon,
		costText = costText,
		mainButton = mainButton,
		keepButton = keepButton,
		takeButton = takeButton,
		autoButton = autoButton,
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

-- === AUTO REFORGE ===
-- Like the emblems' auto roll: one roll is sent, its answer ("AutoReforged") lands, and the next
-- goes after GearConfig.AUTO_REFORGE_INTERVAL, until the grade is reached or something stops it.

-- Stops AUTO REFORGE; `why` pops up if the screen shows.
local function stopAuto(page: GearPage, why: string?, color: Color3?)
	if not page.auto then
		return
	end
	page.auto = false
	page.autoId = nil
	page.autoTarget = nil
	page.autoVersion += 1
	if page.open then
		GearPage.refresh(page)
		if why then
			pop(page, why, color or FORGE.BrassLight)
		end
	end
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
	page.autoVersion += 1
	page.tab = "Reforge"
	page.selected = id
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
	local width = list.AbsoluteSize.X / scale - list.ScrollBarThickness - GRID_PAD * 2 - GRID_GAP * (GRID_COLUMNS - 1)
	if width <= 0 then
		return
	end
	local cell = width / GRID_COLUMNS
	page.grid.CellSize = UDim2.fromOffset(cell, cell / TILE_ASPECT)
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
		GearTile.show(page.tiles[index], {
			gearId = piece.gearId,
			grade = GearStats.grade(piece.quality),
			level = piece.level,
			note = note,
			noteColor = noteColor,
			selected = id == page.selected,
			dim = false,
		})
	end
	page.listEmpty.Visible = #page.order == 0
	page.listEmpty.Text = "NO GEAR YET. STORY MODE'S ENEMIES DROP IT, AND CRAFT MAKES IT!"
	page.leftTitle.Text = if page.tab == "Reforge" then "PICK A PIECE TO REFORGE" else "PICK A PIECE TO POWER UP"
	page.leftCount.Text = `{#view.gear} / {GearConfig.BAG}`
	page.leftCount.TextColor3 = if #view.gear >= GearConfig.BAG then COLORS.CrimsonLight else COLORS.OffWhite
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
	page.leftCount.Text = `{#view.gear} / {GearConfig.BAG}`
	page.leftCount.TextColor3 = if #view.gear >= GearConfig.BAG then COLORS.CrimsonLight else COLORS.OffWhite
end

-- The top of the details: the piece's picture, grade, level, name and info line.
local function showHeader(page: GearPage, gearId: string, grade: string?, level: number)
	local details = page.details
	local definition = GearDefinitions[gearId]
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	MenuKit.showGear(details.picture, gearId)
	details.glow.BackgroundColor3 = rarityColor
	details.gradeBadge.Visible = grade ~= nil
	if grade then
		details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade] or COLORS.Steel
		details.gradeText.Text = grade
	end
	details.levelText.Text = if level > 0 then `+{level}` else ""
	details.name.Text = string.upper(definition.name)
	local act, chapter = GearMaterials.gearChapter(gearId)
	local parts = {
		colored(string.upper(definition.rarity), rarityColor),
		SLOT_WORDS[definition.slot] or "",
		if act and chapter then `CHAPTER {act}-{chapter}` else "",
	}
	if grade then
		table.insert(parts, `GRADE {colored(grade, GRADE_COLORS[grade] or COLORS.White)}`)
	end
	details.info.Text = table.concat(parts, "   ")
end

-- The cost row's icon: a whole image (an icon), or a piece of gear's picture.
local function setCostIcon(details: Details, image: string)
	details.costIcon.Image = image
	details.costIcon.ImageRectOffset = Vector2.zero
	details.costIcon.ImageRectSize = Vector2.zero
	details.costIcon.ResampleMode = Enum.ResamplerMode.Pixelated
end

local function setLines(page: GearPage, texts: { string })
	for index, line in page.details.lines do
		line.Text = texts[index] or ""
		line.TextColor3 = COLORS.OffWhite
	end
end

local function showPowerUp(page: GearPage, view: PlayerView, piece: GearSave)
	local details = page.details
	local reforgeId = if view.reforge then view.reforge.id else nil
	local step, gems = GearUpgrade.nextStep(piece)
	local level = piece.level
	local texts: { string } = {}
	if step == "Max" then
		table.insert(
			texts,
			`LEVEL {colored(`+{level}`, COLORS.GoldLight)}  {colored("MAXED OUT!", COLORS.EmeraldLight)}`
		)
	else
		table.insert(
			texts,
			`LEVEL {colored(`+{level}`, COLORS.GoldLight)}  >  {colored(`+{level + 1}`, COLORS.EmeraldLight)}`
				.. `   {colored(`(+{percent(GearConfig.LEVEL_GAIN)}% STATS A LEVEL)`, COLORS.Muted)}`
		)
	end
	table.insert(texts, "")
	table.insert(texts, colored("STATS", COLORS.GoldLight))
	for _, line in statLines(piece.gearId, piece.quality, level, if step == "Max" then nil else level + 1) do
		table.insert(texts, line)
	end
	setLines(page, texts)
	details.pipRow.Visible = true
	for index, pip in details.pips do
		local reached = index <= level
		local limit = index > GearConfig.GEM_LEVELS
		pip.BackgroundColor3 = if not reached then COLORS.Track elseif limit then COLORS.Purple else COLORS.Gold
	end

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
			details.costText.Text = colored("NEEDS A SPARE COPY OF THIS PIECE", COLORS.CrimsonLight)
		end
		setButton(details.mainButton, if busy then "..." else "LIMIT BREAK", PURPLE, copy ~= nil and not busy)
	else
		setCostIcon(details, UiIcons.Spark)
		details.costText.Text = colored(`+{GearConfig.MAX_LEVEL} IS THE TOP LEVEL`, COLORS.EmeraldLight)
		setButton(details.mainButton, "MAXED", IRON, false)
	end
end

local function showReforge(page: GearPage, view: PlayerView, piece: GearSave)
	local details = page.details
	local grade = GearStats.grade(piece.quality)
	local waiting = view.reforge
	local busy = isBusy(page)
	setCostIcon(details, UiIcons.Ore)
	if waiting and waiting.id == piece.id then
		setLines(page, {})
		details.compare.Visible = true
		local function fill(card: CompareCard, quality: number, other: number)
			local shownGrade = GearStats.grade(quality)
			card.badge.BackgroundColor3 = GRADE_COLORS[shownGrade] or COLORS.Steel
			card.letter.Text = shownGrade
			card.stats.Text = compareText(piece.gearId, quality, piece.level, other)
		end
		fill(details.oldCard, piece.quality, waiting.quality)
		fill(details.newCard, waiting.quality, piece.quality)
		local better = waiting.quality > piece.quality
		details.newCard.stroke.Color = if better then COLORS.EmeraldLight else COLORS.CrimsonLight
		details.oldCard.stroke.Color = if better then FORGE.Iron else FORGE.BrassLight
		details.costText.Text = colored("THE ORE IS SPENT: KEEP ONE OF THE TWO ROLLS", COLORS.GoldLight)
		details.mainButton.root.Visible = false
		details.autoButton.root.Visible = false
		details.keepButton.root.Visible = true
		details.takeButton.root.Visible = true
		setButton(details.keepButton, if busy then "..." else "KEEP OLD", BRASS, not busy)
		setButton(details.takeButton, if busy then "..." else "TAKE NEW", EMBER, not busy)
		return
	end
	local odds = {}
	for _, entry in GearConfig.REFORGE_ODDS do
		table.insert(odds, colored(`{entry.grade} {percent(entry.chance)}%`, GRADE_COLORS[entry.grade]))
	end
	local texts = {
		`GRADE {colored(grade, GRADE_COLORS[grade])}   {colored("A REFORGE ROLLS D TO S", COLORS.Muted)}`,
		table.concat(odds, "  "),
		colored("STATS", COLORS.GoldLight),
	}
	for _, line in statLines(piece.gearId, piece.quality, piece.level, nil) do
		table.insert(texts, line)
	end
	if grade == "X" then
		table.insert(texts, colored("A PERFECT ROLL! A REFORGE CAN'T ROLL X", COLORS.Muted))
	end
	setLines(page, texts)
	local cost = GearUpgrade.reforgeCost(piece.gearId)
	local enough = view.ore >= cost
	-- REFORGE and AUTO share the row.
	details.mainButton.root.Size = UDim2.fromScale(0.62, 0.13)
	details.autoButton.root.Visible = true
	if page.auto then
		local target = page.autoTarget or "S"
		details.costText.Text = `{colored("AUTO", FORGE.EmberLight)}  ROLL {page.autoRolls}  UNTIL {colored(
			target,
			GRADE_COLORS[target] or COLORS.White
		)}` .. `   {colored(`{MenuKit.withCommas(view.ore)} ORE LEFT`, COLORS.Muted)}`
		setButton(details.mainButton, "AUTO...", EMBER, false)
		setButton(details.autoButton, "STOP", EMBER, true)
		return
	end
	details.costText.Text = `{colored(MenuKit.withCommas(cost), if enough then COLORS.OffWhite else COLORS.CrimsonLight)} ORE`
		.. `   {colored(`YOU HAVE {MenuKit.withCommas(view.ore)}`, COLORS.Muted)}`
	local ready = enough and not busy and waiting == nil
	setButton(details.mainButton, if busy then "..." else "REFORGE", EMBER, ready)
	-- AUTO rolls until a grade better than the piece's, so not once it's S (or X).
	setButton(details.autoButton, "AUTO", BRASS, ready and GRADE_RANK[grade] < GRADE_RANK.S)
end

local function showCraft(page: GearPage, view: PlayerView, gearId: string)
	local details = page.details
	local definition = GearDefinitions[gearId]
	local cost, material = GearUpgrade.craftCost(gearId)
	local owned = 0
	for _, piece in view.gear do
		if piece.gearId == gearId then
			owned += 1
		end
	end
	local texts = {
		`YOU OWN {colored(tostring(owned), COLORS.GoldLight)}`,
		colored("STATS, GRADE D TO X", COLORS.GoldLight),
	}
	local worst = GearStats.stats(gearId, 0)
	local best = GearStats.stats(gearId, 1)
	for _, stat in GearStats.STAT_ORDER do
		local low = worst[stat]
		local high = best[stat]
		if low and high then
			table.insert(texts, `+{percent(low)}% TO +{percent(high)}% {GearStats.STAT_NAMES[stat]}`)
		end
	end
	table.insert(
		texts,
		if cost
			then colored("ITS GRADE IS ROLLED, AS A DROP'S IS", COLORS.Muted)
			else colored(
				`{string.upper(definition.rarity)} GEAR ONLY DROPS: IT CAN'T BE CRAFTED`,
				COLORS.CrimsonLight
			)
	)
	setLines(page, texts)

	local busy = isBusy(page)
	local full = #view.gear >= GearConfig.BAG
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

	local details = page.details
	details.pipRow.Visible = false
	details.compare.Visible = false
	details.mainButton.root.Visible = true
	details.mainButton.root.Size = UDim2.fromScale(0.92, 0.13)
	details.autoButton.root.Visible = false
	details.keepButton.root.Visible = false
	details.takeButton.root.Visible = false

	if craft then
		showCraftGrid(page, view)
		local gearId = page.craftSelected
		details.filled.Visible = gearId ~= nil
		details.empty.Visible = gearId == nil
		if gearId then
			showHeader(page, gearId, nil, 0)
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
	showHeader(page, piece.gearId, GearStats.grade(piece.quality), piece.level)
	if tab == "PowerUp" then
		showPowerUp(page, view, piece)
	else
		showReforge(page, view, piece)
	end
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
		flickerVersion = 0,
		open = false,
		auto = false,
		autoId = nil,
		autoTarget = nil,
		autoRolls = 0,
		autoVersion = 0,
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
			if #view.gear >= GearConfig.BAG then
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
					pop(page, "NEEDS A SPARE COPY", COLORS.CrimsonLight)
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
		if page.view and page.view.reforge and not isBusy(page) then
			send(page)
			callbacks.onChoose(false)
			GearPage.refresh(page)
		end
	end)
	details.takeButton.root.Activated:Connect(function()
		if page.view and page.view.reforge and not isBusy(page) then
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
	page.flickerVersion += 1
end

-- New numbers from the server.
function GearPage.setData(page: GearPage, view: PlayerView)
	page.view = view
	ReforgeAutoModal.setData(page.autoModal, view)
	if page.open then
		GearPage.refresh(page)
	end
end

-- The NEW ROLL card's grade flickers through the grades, then lands on the roll.
local function flicker(page: GearPage)
	page.flickerVersion += 1
	local mine = page.flickerVersion
	local card = page.details.newCard
	local grades = { "D", "C", "B", "A", "S" }
	local started = os.clock()
	task.spawn(function()
		local index = 0
		while page.flickerVersion == mine and os.clock() - started < REFORGE_FLICKER do
			index = index % #grades + 1
			card.letter.Text = grades[index]
			card.badge.BackgroundColor3 = GRADE_COLORS[grades[index]]
			SoundPlayer.play("prog_reforge_tick")
			task.wait(0.05)
		end
		if page.flickerVersion == mine then
			GearPage.refresh(page)
			local view = page.view
			local waiting = if view then view.reforge else nil
			if waiting then
				local grade = GearStats.grade(waiting.quality)
				SoundPlayer.playReforgeLand(grade)
				pop(page, `NEW ROLL: {grade}!`, GRADE_COLORS[grade] or COLORS.White)
			end
		end
	end)
end

-- One roll of AUTO REFORGE landed: `quality` was rolled, and `kept` if it was better. Stops at the
-- grade it rolls until, otherwise sends the next roll after a moment.
local function autoLanded(page: GearPage, quality: number, kept: boolean)
	page.autoRolls += 1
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
		GearPage.refresh(page)
		ForgeTheme.sparks(details.stage, Vector2.new(0.5, 0.55), 10, EFFECT_Z)
		flicker(page)
	elseif kind == "AutoReforged" and typeof(second) == "number" then
		if page.auto and first == page.autoId then
			autoLanded(page, second, third == true)
		else
			GearPage.refresh(page)
		end
	elseif kind == "Chosen" then
		page.flickerVersion += 1
		GearPage.refresh(page)
		SoundPlayer.play("prog_reforge_keep", { pitch = if second == true then 1.08 else 0.94 })
		pop(
			page,
			if second == true then "NEW GRADE TAKEN!" else "OLD GRADE KEPT",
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
