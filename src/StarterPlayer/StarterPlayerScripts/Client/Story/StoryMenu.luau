--!strict
-- The STORY menu, opened from the PLAY menu's story banner (and from a finished stage's result).
-- Laid out like the owner's reference (2026-12-11): the act's chapters down the left, the chosen
-- chapter's map on the right with its stages along a path (ELITE and BOSS marked, NEXT over the
-- stage to play), and under the map the chosen stage: its enemies, what a win pays, its stars and
-- FIGHT. NORMAL, HARD and NIGHTMARE switch the difficulty; a chapter's Hard opens once its Normal
-- boss is beaten, and its Nightmare once its Hard boss is (StoryRules).
-- Also the panel a finished stage shows (showResult): its stars, what it gave, and what's next:
-- NEXT STAGE, REPLAY, the MAP or back to INFINITE.
-- All of act 1 can be played (2026-12-11). A chapter that isn't playable yet shows on the map as
-- COMING SOON. A stage with its own map (chapter 9's Oscorp stages) switches the map when chosen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type StoryResult = PlayerDataTypes.StoryResult
type Difficulty = StoryConfig.Difficulty
type Chapter = StoryDefinitions.Chapter
type Stage = StoryDefinitions.Stage
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS

export type Callbacks = {
	-- FIGHT on the map, or NEXT STAGE or REPLAY on a result: start that stage.
	onFight: (key: string, difficulty: Difficulty) -> (),
	-- The map closed without starting a fight.
	onClose: () -> (),
	-- The result's INFINITE: back to the Infinite run.
	onInfinite: () -> (),
}

type ChapterCard = {
	root: TextButton,
	stroke: UIStroke,
	number: TextLabel,
	name: TextLabel,
	stars: TextLabel,
	starIcon: ImageLabel,
	lock: ImageLabel,
}

type Map = {
	image: ImageLabel,
	dim: Frame,
	title: TextLabel,
	stars: TextLabel,
	-- The path, nodes and markers of the chapter shown; rebuilt when it changes.
	pieces: Frame,
	soon: Frame,
}

type Details = {
	title: TextLabel,
	meta: TextLabel,
	power: TextLabel,
	enemyFrames: { Frame },
	enemyIcons: { ImageLabel },
	enemiesUnknown: TextLabel,
	gems: TextLabel,
	xp: TextLabel,
	scrolls: TextLabel,
	firstClear: TextLabel,
	-- The drop chances: the stage's boss or elite, then its goons (one line each).
	dropLines: { TextLabel },
	-- The chapter's gear, then what every win pays toward HEROES > UPGRADE > GEAR: its material and
	-- ore, with their counts (shown only on those two).
	gearFrames: { Frame },
	gearIcons: { ImageLabel },
	gearCounts: { TextLabel },
	rules: { TextLabel },
	best: { ImageLabel },
	fight: SuperheroTheme.ArcadeButton,
}

type Result = {
	shade: TextButton,
	scale: UIScale,
	title: TextLabel,
	subtitle: TextLabel,
	stars: { ImageLabel },
	newBest: TextLabel,
	checks: { ImageLabel },
	crosses: { TextLabel },
	lines: { TextLabel },
	rewards: Frame,
	-- The gear the stage's enemies dropped, in a row of its own.
	drops: Frame,
	note: TextLabel,
	infinite: SuperheroTheme.ArcadeButton,
	map: SuperheroTheme.ArcadeButton,
	replay: SuperheroTheme.ArcadeButton,
	nextStage: SuperheroTheme.ArcadeButton,
	-- The result shown, and the stage its NEXT STAGE starts (nil if none).
	shown: StoryResult?,
	nextKey: string?,
	version: number,
}

export type StoryMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	view: PlayerView?,
	act: number,
	chapter: number,
	difficulty: Difficulty,
	selected: string,
	actTitle: TextLabel,
	actStars: TextLabel,
	difficultyButtons: { [Difficulty]: SuperheroTheme.ArcadeButton },
	chapterCards: { ChapterCard },
	map: Map,
	details: Details,
	footer: TextLabel,
	toastVersion: number,
	result: Result,
}

local StoryMenu = {}

local DEFAULT_FOOTER = "BEAT A CHAPTER'S BOSS TO OPEN ITS NEXT DIFFICULTY"
local STAGE_KIND_NAMES = { Goons = "GOON STAGE", Elite = "ELITE STAGE", Boss = "BOSS STAGE" } :: { [string]: string }

local DIFFICULTY_PALETTES: { [Difficulty]: ButtonPalette } = {
	Normal = { top = COLORS.EmeraldLight, mid = COLORS.Emerald, deep = COLORS.EmeraldDeep, text = COLORS.White },
	Hard = { top = COLORS.GoldLight, mid = COLORS.Gold, deep = COLORS.AmberDeep, text = COLORS.White },
	Nightmare = { top = COLORS.CrimsonLight, mid = COLORS.Crimson, deep = COLORS.CrimsonDeep, text = COLORS.White },
}
local SLATE: ButtonPalette =
	{ top = COLORS.SlateLight, mid = COLORS.Slate, deep = COLORS.SlateDeep, text = COLORS.Muted }
local FIGHT_PALETTE: ButtonPalette =
	{ top = Color3.fromRGB(255, 110, 116), mid = COLORS.Crimson, deep = COLORS.CrimsonDeep, text = COLORS.White }
local NEXT_PALETTE: ButtonPalette =
	{ top = COLORS.EmeraldLight, mid = COLORS.Emerald, deep = COLORS.EmeraldDeep, text = COLORS.White }
local MAP_PALETTE: ButtonPalette =
	{ top = COLORS.CobaltLight, mid = COLORS.Cobalt, deep = COLORS.CobaltDeep, text = COLORS.White }
local REPLAY_PALETTE: ButtonPalette =
	{ top = COLORS.GoldLight, mid = COLORS.Gold, deep = COLORS.AmberDeep, text = COLORS.White }

-- The rarities the stage details give drop chances for, the rarest first, and their letters.
local DROP_ORDER = { "Mythic", "Legendary", "Epic", "Rare" }
local RARITY_LETTERS = { Mythic = "M", Legendary = "L", Epic = "E", Rare = "R" }

-- How many enemy and gear pictures the stage details have room for: every piece a chapter can drop
-- (nine, with room for ten), in rows of GEAR_ROW.
local ENEMY_SLOTS = 5
-- A chapter's 9 pieces, its material and ore.
local GEAR_SLOTS = 12
local GEAR_ROW = 6
-- The result panel's row of dropped gear shows at most this many pieces, the rarest first, and
-- "+N MORE" for the rest.
local RESULT_GEAR = 8
-- The gap between the result's chips in a row, as a share of the row.
local REWARD_GAP = 0.012
local RARITY_RANK = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Divine = 6 }
-- Dots along the path between two stages on the map.
local PATH_DOTS = 7

-- The color a difficulty is written in (the menu, the battle HUD's wave panel).
function StoryMenu.difficultyColor(difficulty: string): Color3
	if difficulty == "Hard" then
		return COLORS.AmberLight
	elseif difficulty == "Nightmare" then
		return COLORS.CrimsonLight
	end
	return COLORS.EmeraldLight
end

local function progressOf(menu: StoryMenu): StoryRules.Progress
	local view = menu.view
	return if view then view.story else {}
end

local function chapterOf(menu: StoryMenu, number: number): Chapter
	return StoryDefinitions.ACTS[menu.act].chapters[number]
end

local function frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance, zIndex: number): Frame
	local made = MenuKit.frame(name, color, position, size, parent)
	made.ZIndex = zIndex
	return made
end

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
end

local function showToast(menu: StoryMenu, message: string, color: Color3?)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.footer.Text = message
	menu.footer.TextColor3 = color or COLORS.GoldLight
	task.delay(2.6, function()
		if menu.toastVersion == version then
			menu.footer.Text = DEFAULT_FOOTER
			menu.footer.TextColor3 = COLORS.Muted
		end
	end)
end

-- A row of `count` star pictures in `parent`, centered, `size` wide each.
local function starRow(name: string, parent: Instance, count: number, zIndex: number): { ImageLabel }
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.ZIndex = zIndex
	row.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = row
	local stars = {}
	for index = 1, count do
		local star = SuperheroTheme.icon(`Star{index}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(1 / count, 1), row)
		star.LayoutOrder = index
		star.ZIndex = zIndex
		table.insert(stars, star)
	end
	return stars
end

-- Lights the first `lit` stars of a row, the rest dark.
-- An enemy's drop chances (StoryConfig.drops) as RichText, the rarest first: each rarity's letter
-- and chance in its color, the color of the gear's frames below them.
local function dropText(chances: { [string]: number }): string
	local parts = {}
	for _, rarity in DROP_ORDER do
		local chance = chances[rarity]
		if chance and chance > 0 then
			local color = (COLORS.Rarity[rarity] or COLORS.OffWhite):ToHex()
			table.insert(parts, `<font color="#{color}">{RARITY_LETTERS[rarity]} {MenuKit.percent(chance)}</font>`)
		end
	end
	return table.concat(parts, " ")
end

local function lightStars(stars: { ImageLabel }, lit: number)
	for index, star in stars do
		local on = index <= lit
		star.ImageColor3 = if on then COLORS.White else Color3.fromRGB(40, 44, 64)
		star.ImageTransparency = if on then 0 else 0.25
	end
end

-- The stage to show when a chapter opens: the first open one not won yet, else the last open one,
-- else its first.
local function defaultStage(menu: StoryMenu, chapter: Chapter): string
	local progress = progressOf(menu)
	local chosen = StoryDefinitions.key(menu.act, chapter.number, 1)
	for index in chapter.stages do
		local key = StoryDefinitions.key(menu.act, chapter.number, index)
		if StoryRules.unlocked(progress, menu.difficulty, key) then
			if not StoryRules.cleared(progress, menu.difficulty, key) then
				return key
			end
			chosen = key
		end
	end
	return chosen
end

------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------

local function buildHeader(content: Frame): (TextLabel, TextLabel, Frame)
	local actTitle = SuperheroTheme.text(
		"ActTitle",
		"ACT 1: STREET LEGENDS",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.005),
		UDim2.fromScale(0.27, 0.05),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)
	local actStars = SuperheroTheme.text(
		"ActStars",
		"0/0",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.055),
		UDim2.fromScale(0.2, 0.035),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)
	local starIcon = SuperheroTheme.icon(
		"ActStarIcon",
		UiIcons.Star,
		UDim2.fromScale(0, 0.052),
		UDim2.fromScale(0.04, 0.042),
		content
	)
	starIcon.ZIndex = 7

	local switch = Instance.new("Frame")
	switch.Name = "Difficulty"
	switch.BackgroundTransparency = 1
	switch.Position = UDim2.fromScale(0.285, 0)
	switch.Size = UDim2.fromScale(0.715, 0.088)
	switch.ZIndex = 6
	switch.Parent = content
	return actTitle, actStars, switch
end

local function buildChapterCard(index: number, column: Frame, onSelect: () -> ()): ChapterCard
	local step = 1 / 9
	local root = Instance.new("TextButton")
	root.Name = `Chapter{index}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(0, (index - 1) * step)
	root.Size = UDim2.fromScale(1, step - 0.01)
	root.ZIndex = 6
	root.Parent = column
	SuperheroTheme.corner(root, 3)
	SuperheroTheme.gradient(root, Color3.fromRGB(38, 52, 96), Color3.fromRGB(18, 26, 52), 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Ink, 2)
	root.Activated:Connect(onSelect)

	local number = SuperheroTheme.text(
		"Number",
		`CHAPTER {index}`,
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.08),
		UDim2.fromScale(0.6, 0.36),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.46),
		UDim2.fromScale(0.68, 0.46),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)
	local starIcon =
		SuperheroTheme.icon("StarIcon", UiIcons.Star, UDim2.fromScale(0.74, 0.5), UDim2.fromScale(0.1, 0.5), root)
	starIcon.AnchorPoint = Vector2.new(0, 0.5)
	starIcon.ZIndex = 7
	local stars = SuperheroTheme.text(
		"Stars",
		"0/9",
		COLORS.GoldLight,
		UDim2.fromScale(0.83, 0.28),
		UDim2.fromScale(0.15, 0.44),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 7 }
	)
	local lock = SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.82, 0.5), UDim2.fromScale(0.14, 0.6), root)
	lock.AnchorPoint = Vector2.new(0, 0.5)
	lock.ZIndex = 7
	return {
		root = root,
		stroke = stroke,
		number = number,
		name = name,
		stars = stars,
		starIcon = starIcon,
		lock = lock,
	}
end

local function buildMap(content: Frame): Map
	local box = frame("Map", COLORS.Ink, UDim2.fromScale(0.285, 0.1), UDim2.fromScale(0.715, 0.5), content, 6)
	box.ClipsDescendants = true
	SuperheroTheme.corner(box, 4)
	SuperheroTheme.stroke(box, COLORS.Gold, 2.5)

	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Crop
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = 6
	image.Parent = box

	local dim = frame("Dim", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), box, 7)
	dim.BackgroundTransparency = 0.5

	local titleBar = frame("TitleBar", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.13), box, 8)
	titleBar.BackgroundTransparency = 0.3
	local title = SuperheroTheme.text(
		"Title",
		"",
		COLORS.White,
		UDim2.fromScale(0.02, 0.12),
		UDim2.fromScale(0.7, 0.76),
		titleBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 9 }
	)
	local starIcon =
		SuperheroTheme.icon("StarIcon", UiIcons.Star, UDim2.fromScale(0.83, 0.5), UDim2.fromScale(0.06, 0.7), titleBar)
	starIcon.AnchorPoint = Vector2.new(0, 0.5)
	starIcon.ZIndex = 9
	local stars = SuperheroTheme.text(
		"Stars",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.88, 0.15),
		UDim2.fromScale(0.11, 0.7),
		titleBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 9 }
	)

	local pieces = Instance.new("Frame")
	pieces.Name = "Pieces"
	pieces.BackgroundTransparency = 1
	pieces.Position = UDim2.fromScale(0, 0.1)
	pieces.Size = UDim2.fromScale(1, 0.9)
	pieces.ZIndex = 8
	pieces.Parent = box

	local soon = frame("ComingSoon", COLORS.Ink, UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.42, 0.24), box, 14)
	soon.AnchorPoint = Vector2.new(0.5, 0.5)
	soon.BackgroundTransparency = 0.15
	SuperheroTheme.corner(soon, 4)
	SuperheroTheme.stroke(soon, COLORS.Gold, 2)
	local lock = SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.2, 0.7), soon)
	lock.AnchorPoint = Vector2.new(0, 0.5)
	lock.ZIndex = 15
	SuperheroTheme.text(
		"Text",
		"COMING SOON",
		COLORS.GoldLight,
		UDim2.fromScale(0.27, 0.18),
		UDim2.fromScale(0.68, 0.64),
		soon,
		{ strokeThickness = 2, zIndex = 15 }
	)

	return { image = image, dim = dim, title = title, stars = stars, pieces = pieces, soon = soon }
end

local function slotFrame(name: string, position: UDim2, size: UDim2, parent: Instance): (Frame, ImageLabel)
	local holder = frame(name, COLORS.Inset, position, size, parent, 7)
	SuperheroTheme.corner(holder, 3)
	SuperheroTheme.stroke(holder, COLORS.Steel, 1.5)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = holder
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(0.08, 0.08)
	icon.Size = UDim2.fromScale(0.84, 0.84)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = 8
	icon.Parent = holder
	return holder, icon
end

local function buildDetails(content: Frame, onFight: () -> ()): Details
	local box = frame("Stage", COLORS.White, UDim2.fromScale(0.285, 0.615), UDim2.fromScale(0.715, 0.335), content, 6)
	SuperheroTheme.corner(box, 4)
	SuperheroTheme.gradient(box, Color3.fromRGB(30, 42, 80), Color3.fromRGB(14, 20, 42), 90)
	SuperheroTheme.stroke(box, COLORS.Steel, 2)

	local function text(
		name: string,
		color: Color3,
		x: number,
		y: number,
		w: number,
		h: number,
		stroke: number?
	): TextLabel
		return SuperheroTheme.text(
			name,
			"",
			color,
			UDim2.fromScale(x, y),
			UDim2.fromScale(w, h),
			box,
			{ align = Enum.TextXAlignment.Left, strokeThickness = stroke or 1.5, zIndex = 7 }
		)
	end

	-- Left: the stage, its power check and its enemies.
	local title = text("Title", COLORS.GoldLight, 0.02, 0.05, 0.4, 0.16, 2)
	local meta = text("Meta", COLORS.OffWhite, 0.02, 0.23, 0.4, 0.11)
	local powerIcon =
		SuperheroTheme.icon("PowerIcon", UiIcons.Power, UDim2.fromScale(0.02, 0.36), UDim2.fromScale(0.04, 0.13), box)
	powerIcon.ZIndex = 7
	local power = text("Power", COLORS.OffWhite, 0.055, 0.365, 0.37, 0.11)
	text("EnemiesTitle", COLORS.Muted, 0.02, 0.52, 0.2, 0.09, 1.2).Text = "ENEMIES"
	local enemyFrames, enemyIcons = {}, {}
	for index = 1, ENEMY_SLOTS do
		local holder, icon = slotFrame(
			`Enemy{index}`,
			UDim2.fromScale(0.02 + (index - 1) * 0.078, 0.63),
			UDim2.fromScale(0.07, 0.32),
			box
		)
		table.insert(enemyFrames, holder)
		table.insert(enemyIcons, icon)
	end
	local enemiesUnknown = text("EnemiesUnknown", COLORS.Muted, 0.02, 0.68, 0.38, 0.14)
	enemiesUnknown.Text = "??? (COMING SOON)"

	-- Middle: what a win pays, and the gear it can drop.
	local divider = frame("Divider", COLORS.Steel, UDim2.fromScale(0.43, 0.08), UDim2.new(0, 1, 0.84, 0), box, 7)
	divider.BackgroundTransparency = 0.4
	text("PaysTitle", COLORS.Muted, 0.45, 0.03, 0.3, 0.07, 1.2).Text = "A WIN PAYS"
	local gemIcon =
		SuperheroTheme.icon("GemIcon", UiIcons.Gem, UDim2.fromScale(0.45, 0.1), UDim2.fromScale(0.035, 0.1), box)
	gemIcon.ZIndex = 7
	local gems = text("Gems", COLORS.CyanLight, 0.49, 0.105, 0.1, 0.085)
	local xp = text("Xp", COLORS.EmeraldLight, 0.59, 0.105, 0.14, 0.085)
	local scrolls = text("Scrolls", COLORS.OffWhite, 0.45, 0.2, 0.29, 0.075)
	local firstClear = text("FirstClear", COLORS.GoldLight, 0.45, 0.285, 0.29, 0.075)
	local dropLines = {}
	for index = 1, 2 do
		local line = text(`Drops{index}`, COLORS.OffWhite, 0.45, 0.37 + (index - 1) * 0.085, 0.29, 0.08, 1.2)
		line.RichText = true
		table.insert(dropLines, line)
	end
	local gearFrames, gearIcons, gearCounts = {}, {}, {}
	for index = 1, GEAR_SLOTS do
		local column, row = (index - 1) % GEAR_ROW, (index - 1) // GEAR_ROW
		local holder, icon = slotFrame(
			`Gear{index}`,
			UDim2.fromScale(0.45 + column * 0.0485, 0.56 + row * 0.205),
			UDim2.fromScale(0.044, 0.185),
			box
		)
		icon.ResampleMode = Enum.ResamplerMode.Default
		local count = SuperheroTheme.text(
			"Count",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0, 0.62),
			UDim2.fromScale(1, 0.38),
			holder,
			{ strokeThickness = 1.5, zIndex = 9 }
		)
		count.Visible = false
		table.insert(gearFrames, holder)
		table.insert(gearIcons, icon)
		table.insert(gearCounts, count)
	end

	-- Right: the stars and FIGHT.
	local divider2 = frame("Divider2", COLORS.Steel, UDim2.fromScale(0.75, 0.08), UDim2.new(0, 1, 0.84, 0), box, 7)
	divider2.BackgroundTransparency = 0.4
	local rules = {}
	for index = 1, 3 do
		local y = 0.05 + (index - 1) * 0.12
		local star = SuperheroTheme.icon(
			`RuleStar{index}`,
			UiIcons.Star,
			UDim2.fromScale(0.765, y),
			UDim2.fromScale(0.03, 0.1),
			box
		)
		star.ZIndex = 7
		table.insert(rules, text(`Rule{index}`, COLORS.OffWhite, 0.8, y, 0.19, 0.1, 1.2))
	end
	text("BestTitle", COLORS.Muted, 0.765, 0.42, 0.08, 0.09, 1.2).Text = "BEST"
	local bestRow = Instance.new("Frame")
	bestRow.Name = "Best"
	bestRow.BackgroundTransparency = 1
	bestRow.Position = UDim2.fromScale(0.85, 0.4)
	bestRow.Size = UDim2.fromScale(0.13, 0.13)
	bestRow.ZIndex = 7
	bestRow.Parent = box
	local best = starRow("Stars", bestRow, 3, 7)

	local fight = SuperheroTheme.arcadeButton({
		name = "Fight",
		text = "FIGHT!",
		position = UDim2.fromScale(0.765, 0.58),
		size = UDim2.fromScale(0.22, 0.36),
		parent = box,
		palette = FIGHT_PALETTE,
		zIndex = 8,
	})
	fight.root.Activated:Connect(onFight)

	return {
		title = title,
		meta = meta,
		power = power,
		enemyFrames = enemyFrames,
		enemyIcons = enemyIcons,
		enemiesUnknown = enemiesUnknown,
		gems = gems,
		xp = xp,
		scrolls = scrolls,
		firstClear = firstClear,
		dropLines = dropLines,
		gearFrames = gearFrames,
		gearIcons = gearIcons,
		gearCounts = gearCounts,
		rules = rules,
		best = best,
		fight = fight,
	}
end

local function buildResult(menuLayer: Frame): Result
	local shade = Instance.new("TextButton")
	shade.Name = "StoryResult"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.4
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.Visible = false
	shade.ZIndex = 20
	shade.Parent = menuLayer

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	-- Taller than the others for the row of dropped gear (2026-12-11).
	holder.Size = UDim2.fromScale(0.56 / 3, 0.74 / 3)
	holder.ZIndex = 21
	holder.Parent = shade
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = holder,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(24, 34, 66),
		bodyBottom = Color3.fromRGB(12, 18, 38),
		rimPixels = 4,
		rivets = true,
		halftone = true,
		zIndex = 21,
	})
	local body = panel.body

	local function text(name: string, color: Color3, y: number, h: number, stroke: number?): TextLabel
		return SuperheroTheme.text(
			name,
			"",
			color,
			UDim2.fromScale(0.05, y),
			UDim2.fromScale(0.9, h),
			body,
			{ strokeThickness = stroke or 1.6, zIndex = 24 }
		)
	end

	local title = text("Title", COLORS.GoldLight, 0.027, 0.107, 3)
	local subtitle = text("Subtitle", COLORS.OffWhite, 0.134, 0.054)

	local starHolder = Instance.new("Frame")
	starHolder.Name = "Stars"
	starHolder.BackgroundTransparency = 1
	starHolder.Position = UDim2.fromScale(0.3, 0.196)
	starHolder.Size = UDim2.fromScale(0.4, 0.134)
	starHolder.ZIndex = 24
	starHolder.Parent = body
	local stars = starRow("Row", starHolder, 3, 24)

	local newBest = SuperheroTheme.text(
		"NewBest",
		"NEW BEST!",
		COLORS.Ink,
		UDim2.fromScale(0.73, 0.223),
		UDim2.fromScale(0.2, 0.071),
		body,
		{ strokeThickness = 0, zIndex = 25 }
	)
	newBest.BackgroundTransparency = 0
	newBest.BackgroundColor3 = COLORS.Gold
	newBest.Rotation = 8
	SuperheroTheme.corner(newBest, 3)

	local checks, crosses, lines = {}, {}, {}
	for index = 1, 3 do
		local y = 0.348 + (index - 1) * 0.067
		local check = SuperheroTheme.icon(
			`Check{index}`,
			UiIcons.Check,
			UDim2.fromScale(0.22, y),
			UDim2.fromScale(0.05, 0.058),
			body
		)
		check.ZIndex = 24
		local cross = SuperheroTheme.text(
			`Cross{index}`,
			"X",
			COLORS.CrimsonLight,
			UDim2.fromScale(0.22, y),
			UDim2.fromScale(0.05, 0.058),
			body,
			{ strokeThickness = 1.5, zIndex = 24 }
		)
		local line = SuperheroTheme.text(
			`Line{index}`,
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.29, y),
			UDim2.fromScale(0.5, 0.058),
			body,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 24 }
		)
		table.insert(checks, check)
		table.insert(crosses, cross)
		table.insert(lines, line)
	end

	-- What the win paid, then a row of the gear that dropped.
	local function row(name: string, y: number): Frame
		local strip = Instance.new("Frame")
		strip.Name = name
		strip.BackgroundTransparency = 1
		strip.Position = UDim2.fromScale(0.04, y)
		strip.Size = UDim2.fromScale(0.92, 0.107)
		strip.ZIndex = 24
		strip.Parent = body
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(REWARD_GAP, 0)
		list.Parent = strip
		return strip
	end
	local rewards = row("Rewards", 0.553)
	local drops = row("Drops", 0.672)

	local note = text("Note", COLORS.Muted, 0.79, 0.054, 1.3)

	local function button(name: string, label: string, x: number, palette: ButtonPalette): SuperheroTheme.ArcadeButton
		return SuperheroTheme.arcadeButton({
			name = name,
			text = label,
			position = UDim2.fromScale(x, 0.858),
			size = UDim2.fromScale(0.215, 0.116),
			parent = body,
			palette = palette,
			zIndex = 25,
		})
	end
	local infinite = button("Infinite", "INFINITE", 0.03, SLATE)
	infinite.label.TextColor3 = COLORS.OffWhite
	local map = button("Map", "MAP", 0.268, MAP_PALETTE)
	local replay = button("Replay", "REPLAY", 0.506, REPLAY_PALETTE)
	local nextStage = button("Next", "NEXT", 0.744, NEXT_PALETTE)

	return {
		shade = shade,
		scale = scale,
		title = title,
		subtitle = subtitle,
		stars = stars,
		newBest = newBest,
		checks = checks,
		crosses = crosses,
		lines = lines,
		rewards = rewards,
		drops = drops,
		note = note,
		infinite = infinite,
		map = map,
		replay = replay,
		nextStage = nextStage,
		shown = nil,
		nextKey = nil,
		version = 0,
	}
end

------------------------------------------------------------------------------------------------
-- Showing
------------------------------------------------------------------------------------------------

local function refreshDifficulty(menu: StoryMenu)
	local progress = progressOf(menu)
	for _, difficulty in StoryConfig.DIFFICULTIES do
		local button = menu.difficultyButtons[difficulty]
		local open = StoryRules.difficultyOpen(progress, difficulty, menu.act, menu.chapter)
		local chosen = difficulty == menu.difficulty
		button.setPalette(if chosen then DIFFICULTY_PALETTES[difficulty] else SLATE)
		button.label.TextColor3 = if chosen then COLORS.White elseif open then COLORS.OffWhite else COLORS.Muted
		local icon = button.icon
		if icon then
			icon.Visible = not open
		end
	end
end

local function refreshChapters(menu: StoryMenu)
	local progress = progressOf(menu)
	local act = StoryDefinitions.ACTS[menu.act]
	local total, most = 0, 0
	for index, card in menu.chapterCards do
		local chapter = act.chapters[index]
		local have, max = StoryRules.chapterStars(progress, menu.difficulty, menu.act, chapter)
		local open = chapter.playable
		total += have
		most += max
		card.name.Text = if open then chapter.name else "???"
		card.name.TextColor3 = if index == menu.chapter
			then COLORS.GoldLight
			elseif open then COLORS.White
			else COLORS.Muted
		card.stars.Text = `{have}/{max}`
		card.stars.Visible = open
		card.starIcon.Visible = open
		card.lock.Visible = not open
		card.stroke.Color = if index == menu.chapter then COLORS.Gold else COLORS.Ink
		card.stroke.Thickness = if index == menu.chapter then 3 else 2
		card.root.BackgroundTransparency = if open then 0 else 0.35
	end
	menu.actTitle.Text = `ACT {act.number}: {act.name}`
	menu.actStars.Text = `{total}/{most}  {StoryConfig.RULES[menu.difficulty].name}`
	menu.actStars.TextColor3 = StoryMenu.difficultyColor(menu.difficulty)
end

local function nodeColors(cleared: boolean, open: boolean): (Color3, Color3)
	if cleared then
		return COLORS.GoldLight, COLORS.GoldDeep
	elseif open then
		return COLORS.CyanLight, COLORS.CyanDeep
	end
	return COLORS.SlateLight, COLORS.SlateDeep
end

-- Shows a chapter on the map (`pick` picks a stage on it).
local function refreshMap(menu: StoryMenu, pick: (key: string) -> ())
	local map = menu.map
	local chapter = chapterOf(menu, menu.chapter)
	local progress = progressOf(menu)
	-- The chosen stage's map, if it has its own (chapter 9's Oscorp stages).
	local _, selectedChapter, selectedStage = StoryDefinitions.find(menu.selected)
	local background = StoryDefinitions.background(chapter, if selectedChapter == chapter then selectedStage else nil)
	local picture = if background then SpriteSheets.backgrounds[background] else nil
	map.image.Image = (picture or SpriteSheets.backgrounds.NewYork).image
	map.dim.BackgroundTransparency = if chapter.playable then 0.55 else 0.25
	map.title.Text = if chapter.playable
		then `CHAPTER {chapter.number}: {chapter.name}`
		else `CHAPTER {chapter.number}: ???`
	local have, max = StoryRules.chapterStars(progress, menu.difficulty, menu.act, chapter)
	map.stars.Text = `{have}/{max}`
	map.soon.Visible = not chapter.playable
	map.pieces:ClearAllChildren()

	local nextKey: string? = nil
	if chapter.playable then
		for index in chapter.stages do
			local key = StoryDefinitions.key(menu.act, chapter.number, index)
			if
				StoryRules.unlocked(progress, menu.difficulty, key)
				and not StoryRules.cleared(progress, menu.difficulty, key)
			then
				nextKey = key
				break
			end
		end
	end

	-- The path: dots from each stage to the next, lit up to the furthest one won.
	for index = 1, #chapter.stages - 1 do
		local from, to = chapter.stages[index].node, chapter.stages[index + 1].node
		local key = StoryDefinitions.key(menu.act, chapter.number, index)
		local walked = StoryRules.cleared(progress, menu.difficulty, key)
		for dot = 1, PATH_DOTS do
			local at = from:Lerp(to, dot / (PATH_DOTS + 1))
			local piece = frame(
				"PathDot",
				if walked then COLORS.GoldLight else COLORS.SteelLight,
				UDim2.fromScale(at.X, at.Y),
				UDim2.fromScale(0.012, 0.025),
				map.pieces,
				8
			)
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.BackgroundTransparency = if walked then 0 else 0.35
			SuperheroTheme.stroke(piece, COLORS.Ink, 1)
		end
	end

	for index, stage in chapter.stages do
		local key = StoryDefinitions.key(menu.act, chapter.number, index)
		local open = chapter.playable and StoryRules.unlocked(progress, menu.difficulty, key)
		local best = StoryRules.best(progress, menu.difficulty, key)
		local big = stage.kind == "Boss"
		local size = if big then 0.24 else 0.19
		local light, deep = nodeColors(best > 0, open)

		local node = Instance.new("TextButton")
		node.Name = `Stage{index}`
		node.Text = ""
		node.AutoButtonColor = false
		node.AnchorPoint = Vector2.new(0.5, 0.5)
		node.Position = UDim2.fromScale(stage.node.X, stage.node.Y)
		node.Size = UDim2.fromScale(size, size)
		node.BackgroundColor3 = COLORS.White
		node.BorderSizePixel = 0
		node.ZIndex = 10
		node.Parent = map.pieces
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = node
		round(node)
		SuperheroTheme.gradient(node, light, deep, 90)
		local rim = if stage.kind == "Boss"
			then COLORS.Crimson
			elseif stage.kind == "Elite" then COLORS.Purple
			else COLORS.Ink
		local selected = key == menu.selected
		SuperheroTheme.stroke(node, if selected then COLORS.White else rim, if selected then 4 else 3)
		node.Activated:Connect(function()
			pick(key)
		end)

		if big then
			local skull = SuperheroTheme.icon(
				"BossIcon",
				UiIcons.Boss,
				UDim2.fromScale(0.5, 0.36),
				UDim2.fromScale(0.42, 0.42),
				node
			)
			skull.AnchorPoint = Vector2.new(0.5, 0.5)
			skull.ZIndex = 11
		end
		SuperheroTheme.text(
			"Label",
			StoryDefinitions.label(key),
			if open then COLORS.White else COLORS.Muted,
			UDim2.fromScale(0.1, if big then 0.56 else 0.24),
			UDim2.fromScale(0.8, if big then 0.32 else 0.5),
			node,
			{ strokeThickness = 2, zIndex = 11 }
		)
		if not open then
			local lock = SuperheroTheme.icon(
				"Lock",
				UiIcons.Lock,
				UDim2.fromScale(0.78, 0.78),
				UDim2.fromScale(0.42, 0.42),
				node
			)
			lock.AnchorPoint = Vector2.new(0.5, 0.5)
			lock.ZIndex = 12
		end

		-- Its best stars under it.
		local starHolder = Instance.new("Frame")
		starHolder.Name = `Stars{index}`
		starHolder.BackgroundTransparency = 1
		starHolder.AnchorPoint = Vector2.new(0.5, 0)
		starHolder.Position = UDim2.fromScale(stage.node.X, stage.node.Y + size / 2 + 0.01)
		starHolder.Size = UDim2.fromScale(0.12, 0.08)
		starHolder.ZIndex = 10
		starHolder.Parent = map.pieces
		lightStars(starRow("Row", starHolder, 3, 10), best)

		-- ELITE and BOSS tags, and NEXT over the stage to play.
		local tagY = stage.node.Y - size / 2 - 0.02
		if stage.kind ~= "Goons" then
			local tag = SuperheroTheme.text(
				"Tag",
				if big then "BOSS" else "ELITE",
				COLORS.White,
				UDim2.fromScale(stage.node.X, tagY),
				UDim2.fromScale(0.1, 0.075),
				map.pieces,
				{ strokeThickness = 1.5, zIndex = 12 }
			)
			tag.AnchorPoint = Vector2.new(0.5, 1)
			tag.BackgroundTransparency = 0
			tag.BackgroundColor3 = if big then COLORS.Crimson else COLORS.Purple
			SuperheroTheme.corner(tag, 3)
			SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)
			tagY -= 0.085
		end
		if key == nextKey then
			local marker = SuperheroTheme.text(
				"Next",
				"NEXT",
				COLORS.Ink,
				UDim2.fromScale(stage.node.X, tagY),
				UDim2.fromScale(0.1, 0.08),
				map.pieces,
				{ strokeThickness = 0, zIndex = 13 }
			)
			marker.AnchorPoint = Vector2.new(0.5, 1)
			marker.BackgroundTransparency = 0
			marker.BackgroundColor3 = COLORS.Gold
			SuperheroTheme.corner(marker, 3)
			SuperheroTheme.stroke(marker, COLORS.Ink, 1.5)
			local bob = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(marker, bob, { Position = UDim2.fromScale(stage.node.X, tagY - 0.03) }):Play()
		end
	end
end

local function refreshDetails(menu: StoryMenu)
	local details = menu.details
	local _, chapter, stage = StoryDefinitions.find(menu.selected)
	if chapter == nil or stage == nil then
		return
	end
	local key = menu.selected
	local progress = progressOf(menu)
	local difficulty = menu.difficulty
	local level = StoryDefinitions.level(stage, difficulty)
	local label = StoryDefinitions.label(key)
	details.title.Text = if chapter.playable then `{label}  {stage.name}` else `{label}  ???`
	details.meta.Text = `{STAGE_KIND_NAMES[stage.kind]}  •  LV {level}  •  {StoryConfig.RULES[difficulty].name}`

	local view = menu.view
	local recommended = StoryRules.recommendedPower(level)
	local yours = if view
		then HeroStats.teamPower(view.team, view.heroes, EmblemStats.heroBonuses(view.gear, view.emblems))
		else 0
	details.power.Text = `POWER {SuperheroTheme.withCommas(yours)} / {SuperheroTheme.withCommas(recommended)}`
	details.power.TextColor3 = if yours >= recommended
		then COLORS.EmeraldLight
		elseif yours >= recommended * 0.75 then COLORS.AmberLight
		else COLORS.CrimsonLight

	local enemies = if chapter.playable then StoryRules.enemiesIn(stage) else {}
	details.enemiesUnknown.Visible = not chapter.playable
	for index, holder in details.enemyFrames do
		local enemyId = enemies[index]
		holder.Visible = enemyId ~= nil
		if enemyId then
			local art = SpriteSheets.enemies[enemyId]
			details.enemyIcons[index].Image = if art then art.icon.image else ""
			local definition = EnemyDefinitions[enemyId]
			local stroke = holder:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if definition.boss
					then COLORS.Crimson
					elseif definition.elite then COLORS.Purple
					else COLORS.Steel
				stroke.Thickness = if definition.boss or definition.elite then 2.5 else 1.5
			end
		end
	end

	local cleared = StoryRules.cleared(progress, difficulty, key)
	local pay = StoryRules.winPay(key, difficulty, not cleared)
	details.gems.Text = `+{pay.gems}`
	details.xp.Text = `+{pay.xp} XP`
	local scrollWords = if pay.mediumScrolls > 0
		then `+{pay.smallScrolls} SMALL  +{pay.mediumScrolls} MEDIUM SCROLLS`
		else `+{pay.smallScrolls} SMALL SCROLLS`
	details.scrolls.Text = scrollWords
	details.firstClear.Text = if cleared
		then "FIRST CLEAR BONUS TAKEN"
		else `FIRST CLEAR: +{StoryRules.firstClearGems(stage, difficulty)} GEMS`
	details.firstClear.TextColor3 = if cleared then COLORS.Muted else COLORS.GoldLight
	-- Every enemy that falls may drop one of the chapter's pieces (StoryConfig.drops): the chance of
	-- each rarity for the stage's boss or elite, then for its goons.
	local drops = StoryConfig.RULES[difficulty].drops
	local lines = {}
	if stage.kind == "Boss" then
		table.insert(lines, `BOSS: {dropText(drops.Boss)}`)
	elseif stage.kind == "Elite" then
		table.insert(lines, `ELITE: {dropText(drops.Elite)}`)
	end
	table.insert(lines, `GOONS: {dropText(drops.Goon)}`)
	for index, line in details.dropLines do
		line.Text = lines[index] or ""
	end
	local gear = StoryRules.chapterGear(menu.act, chapter.number)
	-- The rarest first, as those are the ones worth having.
	local shown = {}
	for index = #gear, 1, -1 do
		table.insert(shown, gear[index])
	end
	-- After the gear: the chapter's crafting material and ore a win pays, for HEROES > UPGRADE > GEAR.
	local material = GearMaterials.forChapter(menu.act, chapter.number)
	local paid = {}
	if material and pay.materials > 0 then
		table.insert(
			paid,
			{ image = UiIcons.Materials[material.id] or "", count = pay.materials, color = COLORS.GoldLight }
		)
	end
	if pay.ore > 0 then
		table.insert(paid, { image = UiIcons.Ore, count = pay.ore, color = COLORS.OffWhite })
	end
	for index, holder in details.gearFrames do
		local gearId = shown[index]
		local reward = paid[index - #shown]
		local icon, count = details.gearIcons[index], details.gearCounts[index]
		holder.Visible = gearId ~= nil or reward ~= nil
		count.Visible = reward ~= nil
		local stroke = holder:FindFirstChildOfClass("UIStroke")
		if gearId then
			MenuKit.showGear(icon, gearId)
			if stroke then
				stroke.Color = COLORS.Rarity[GearDefinitions[gearId].rarity] or COLORS.Steel
				stroke.Thickness = 2
			end
		elseif reward then
			icon.Image = reward.image
			icon.ImageRectOffset = Vector2.zero
			icon.ImageRectSize = Vector2.zero
			icon.ResampleMode = Enum.ResamplerMode.Pixelated
			count.Text = `+{reward.count}`
			if stroke then
				stroke.Color = reward.color
				stroke.Thickness = 2.5
			end
		end
	end

	details.rules[1].Text = "WIN"
	details.rules[2].Text = "NOBODY FALLS"
	details.rules[3].Text = `UNDER {StoryRules.timeLimit(stage)}S`
	lightStars(details.best, StoryRules.best(progress, difficulty, key))

	local fight = details.fight
	if not chapter.playable then
		fight.setPalette(SLATE)
		fight.setText("SOON")
	elseif not StoryRules.unlocked(progress, difficulty, key) then
		fight.setPalette(SLATE)
		fight.setText("LOCKED")
	else
		fight.setPalette(FIGHT_PALETTE)
		fight.setText(if cleared then "REPLAY" else "FIGHT!")
	end
end

local function refresh(menu: StoryMenu)
	refreshDifficulty(menu)
	refreshChapters(menu)
	refreshMap(menu, function(key: string)
		if menu.selected ~= key then
			SoundPlayer.play("ui_click")
		end
		menu.selected = key
		refresh(menu)
	end)
	refreshDetails(menu)
end

-- Why the chosen stage can't be fought, or nil if it can.
local function lockedReason(menu: StoryMenu): string?
	local _, chapter = StoryDefinitions.find(menu.selected)
	if chapter == nil or not chapter.playable then
		return "THIS CHAPTER IS COMING SOON!"
	end
	local progress = progressOf(menu)
	if not StoryRules.difficultyOpen(progress, menu.difficulty, menu.act, chapter.number) then
		local before = if menu.difficulty == "Nightmare" then "HARD" else "NORMAL"
		return `BEAT CHAPTER {chapter.number}'S BOSS ON {before} TO OPEN {StoryConfig.RULES[menu.difficulty].name}`
	end
	if not StoryRules.unlocked(progress, menu.difficulty, menu.selected) then
		local _, _, index = StoryDefinitions.numbers(menu.selected)
		if index == 1 then
			return `BEAT CHAPTER {chapter.number - 1}'S BOSS FIRST`
		end
		return `WIN STAGE {chapter.number}-{index - 1} FIRST`
	end
	return nil
end

------------------------------------------------------------------------------------------------
-- The menu
------------------------------------------------------------------------------------------------

function StoryMenu.create(menuLayer: Frame, callbacks: Callbacks): StoryMenu
	local modal = SuperheroTheme.modal({
		name = "StoryMenu",
		title = "STORY",
		parent = menuLayer,
		size = UDim2.fromScale(0.92, 0.86),
	})
	local content = modal.content
	local menu: StoryMenu

	local actTitle, actStars, switch = buildHeader(content)
	local difficultyButtons: { [Difficulty]: SuperheroTheme.ArcadeButton } = {} :: any
	for index, difficulty in StoryConfig.DIFFICULTIES do
		local button = SuperheroTheme.arcadeButton({
			name = difficulty,
			text = StoryConfig.RULES[difficulty].name,
			position = UDim2.fromScale((index - 1) * 0.25, 0.05),
			size = UDim2.fromScale(0.24, 0.9),
			parent = switch,
			palette = SLATE,
			icon = UiIcons.Lock,
			zIndex = 7,
		})
		button.root.Activated:Connect(function()
			if menu.difficulty ~= difficulty then
				SoundPlayer.play("ui_tab")
			end
			menu.difficulty = difficulty
			menu.selected = defaultStage(menu, chapterOf(menu, menu.chapter))
			refresh(menu)
		end)
		difficultyButtons[difficulty] = button
	end

	local column = Instance.new("Frame")
	column.Name = "Chapters"
	column.BackgroundTransparency = 1
	column.Position = UDim2.fromScale(0, 0.1)
	column.Size = UDim2.fromScale(0.27, 0.85)
	column.ZIndex = 6
	column.Parent = content
	local chapterCards = {}
	for index in StoryDefinitions.ACTS[1].chapters do
		table.insert(
			chapterCards,
			buildChapterCard(index, column, function()
				if menu.chapter ~= index then
					SoundPlayer.play("ui_filter")
				end
				menu.chapter = index
				menu.selected = defaultStage(menu, chapterOf(menu, index))
				refresh(menu)
			end)
		)
	end

	local map = buildMap(content)
	local details = buildDetails(content, function()
		local reason = lockedReason(menu)
		if reason then
			SoundPlayer.play("ui_error")
			showToast(menu, reason, COLORS.CrimsonLight)
			return
		end
		SoundPlayer.play("ui_click")
		modal.shade.Visible = false
		callbacks.onFight(menu.selected, menu.difficulty)
	end)

	local footer = SuperheroTheme.text(
		"Footer",
		DEFAULT_FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0, 0.958),
		UDim2.fromScale(1, 0.04),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local result = buildResult(menuLayer)

	menu = {
		callbacks = callbacks,
		modal = modal,
		view = nil,
		act = 1,
		chapter = 1,
		difficulty = "Normal",
		selected = StoryDefinitions.key(1, 1, 1),
		actTitle = actTitle,
		actStars = actStars,
		difficultyButtons = difficultyButtons,
		chapterCards = chapterCards,
		map = map,
		details = details,
		footer = footer,
		toastVersion = 0,
		result = result,
	}

	local function closeMenu()
		StoryMenu.close(menu)
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)

	result.infinite.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		StoryMenu.hideResult(menu)
		callbacks.onInfinite()
	end)
	result.map.root.Activated:Connect(function()
		local shown = result.shown
		SoundPlayer.play("ui_click")
		StoryMenu.hideResult(menu)
		if shown then
			StoryMenu.open(menu, shown.key, StoryRules.readDifficulty(shown.difficulty))
		end
	end)
	result.replay.root.Activated:Connect(function()
		local shown = result.shown
		local difficulty = if shown then StoryRules.readDifficulty(shown.difficulty) else nil
		SoundPlayer.play("ui_click")
		StoryMenu.hideResult(menu)
		if shown and difficulty then
			callbacks.onFight(shown.key, difficulty)
		end
	end)
	result.nextStage.root.Activated:Connect(function()
		local shown = result.shown
		local nextKey = result.nextKey
		local difficulty = if shown then StoryRules.readDifficulty(shown.difficulty) else nil
		SoundPlayer.play("ui_click")
		StoryMenu.hideResult(menu)
		if nextKey and difficulty then
			callbacks.onFight(nextKey, difficulty)
		end
	end)

	refresh(menu)
	return menu
end

-- Opens the map on a stage (and difficulty), or on the next stage to play.
function StoryMenu.open(menu: StoryMenu, key: string?, difficulty: Difficulty?)
	local progress = progressOf(menu)
	if difficulty then
		menu.difficulty = difficulty
	end
	local chosen = key or StoryRules.nextStage(progress)
	local act, chapter
	if chosen then
		act, chapter = StoryDefinitions.find(chosen)
	end
	if chosen and act and chapter then
		menu.act = act.number
		menu.chapter = chapter.number
		menu.selected = chosen
	else
		menu.selected = defaultStage(menu, chapterOf(menu, menu.chapter))
	end
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function StoryMenu.close(menu: StoryMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function StoryMenu.isOpen(menu: StoryMenu): boolean
	return menu.modal.shade.Visible
end

function StoryMenu.setData(menu: StoryMenu, view: PlayerView)
	menu.view = view
	if menu.modal.shade.Visible then
		refresh(menu)
	end
end

-- The server wouldn't start the stage: the map comes back, saying why.
function StoryMenu.refused(menu: StoryMenu, reason: string)
	if not menu.modal.shade.Visible then
		StoryMenu.open(menu, menu.selected, menu.difficulty)
	end
	SoundPlayer.play("ui_error")
	showToast(menu, reason, COLORS.CrimsonLight)
end

-- A reward on the result panel: an icon (or none) and its text.
local function rewardChip(
	parent: Frame,
	order: number,
	icon: string?,
	text: string,
	color: Color3,
	width: number
): Frame
	local chip = Instance.new("Frame")
	chip.Name = `Reward{order}`
	chip.BackgroundColor3 = COLORS.Inset
	chip.BackgroundTransparency = 0.15
	chip.BorderSizePixel = 0
	chip.LayoutOrder = order
	chip.Size = UDim2.fromScale(width, 1)
	chip.ZIndex = 24
	chip.Parent = parent
	SuperheroTheme.corner(chip, 3)
	SuperheroTheme.stroke(chip, COLORS.Steel, 1.5)
	local textX = 0.06
	if icon then
		local image = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.35, 0.78), chip)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.ZIndex = 25
		textX = 0.36
	end
	SuperheroTheme.text(
		"Text",
		text,
		color,
		UDim2.fromScale(textX, 0.15),
		UDim2.fromScale(0.96 - textX, 0.7),
		chip,
		{ strokeThickness = 1.4, zIndex = 25 }
	)
	return chip
end

-- A piece of gear that dropped: its picture in its rarity's color.
local function gearChip(parent: Frame, order: number, gearId: string): Frame
	local chip = Instance.new("Frame")
	chip.Name = `Gear{order}`
	chip.BackgroundColor3 = COLORS.Inset
	chip.BorderSizePixel = 0
	chip.LayoutOrder = order
	chip.Size = UDim2.fromScale(0.09, 1)
	chip.ZIndex = 24
	chip.Parent = parent
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = chip
	SuperheroTheme.corner(chip, 3)
	SuperheroTheme.stroke(chip, COLORS.Rarity[GearDefinitions[gearId].rarity] or COLORS.Steel, 2.5)
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(0.08, 0.08)
	icon.Size = UDim2.fromScale(0.84, 0.84)
	icon.ZIndex = 25
	icon.Parent = chip
	MenuKit.showGear(icon, gearId)
	return chip
end

-- A finished stage's result: its stars (each pops in), what it gave and what's next. The save has
-- already been updated by the time it comes (the server sends the new data first).
function StoryMenu.showResult(menu: StoryMenu, shown: StoryResult)
	local result = menu.result
	local _, chapter, stage = StoryDefinitions.find(shown.key)
	local difficulty = StoryRules.readDifficulty(shown.difficulty)
	if chapter == nil or stage == nil or difficulty == nil then
		return
	end
	result.version += 1
	local version = result.version
	result.shown = shown
	if menu.modal.shade.Visible then
		menu.modal.shade.Visible = false
	end

	result.title.Text = if shown.won then "STAGE CLEAR!" else "DEFEATED"
	result.title.TextColor3 = if shown.won then COLORS.GoldLight else COLORS.CrimsonLight
	result.subtitle.Text =
		`{StoryDefinitions.label(shown.key)}  {stage.name}  •  {StoryConfig.RULES[difficulty].name}`
	result.subtitle.TextColor3 = StoryMenu.difficultyColor(difficulty)
	result.newBest.Visible = shown.won and shown.improved

	local limit = StoryRules.timeLimit(stage)
	local met = { shown.won, shown.won and shown.falls == 0, shown.won and shown.seconds <= limit }
	result.lines[1].Text = if shown.won then "WIN" else "YOUR TEAM FELL"
	result.lines[2].Text = if shown.falls == 0
		then "NOBODY FELL"
		elseif shown.falls == 1 then "1 HERO FELL"
		else `{shown.falls} HEROES FELL`
	result.lines[3].Text = `{string.format("%.1f", shown.seconds)}S OF {limit}S`
	for index = 1, 3 do
		result.checks[index].Visible = met[index]
		result.crosses[index].Visible = not met[index]
		result.lines[index].TextColor3 = if met[index] then COLORS.OffWhite else COLORS.Muted
	end

	for _, row in { result.rewards, result.drops } do
		for _, child in row:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end
	local order = 0
	local function add(icon: string?, text: string, color: Color3, width: number)
		order += 1
		rewardChip(result.rewards, order, icon, text, color, width)
	end
	local notes = {}
	if shown.won then
		add(UiIcons.Gem, `+{shown.gems}`, COLORS.CyanLight, 0.15)
		add(nil, `+{shown.xp} XP`, COLORS.EmeraldLight, 0.15)
		if shown.smallScrolls > 0 then
			add(nil, `+{shown.smallScrolls} SMALL SCROLLS`, COLORS.OffWhite, 0.25)
		end
		if shown.mediumScrolls > 0 then
			add(nil, `+{shown.mediumScrolls} MEDIUM`, COLORS.CobaltLight, 0.17)
		end
		if shown.eggs > 0 then
			add(UiIcons.Pets.EggIcon, `+{shown.eggs}`, COLORS.GoldLight, 0.12)
		end
		if shown.emblemTokens > 0 then
			add(UiIcons.Emblem, `+{shown.emblemTokens}`, COLORS.PurpleLight, 0.12)
		end
		if shown.ore > 0 then
			add(UiIcons.Ore, `+{shown.ore}`, COLORS.OffWhite, 0.12)
		end
		local material = GearMaterials.byId[shown.material]
		if material and shown.materials > 0 then
			add(UiIcons.Materials[material.id], `+{shown.materials}`, material.color, 0.12)
		end
		if shown.firstClear then
			table.insert(notes, `FIRST CLEAR: +{shown.firstClearGems} GEMS`)
		end
		if shown.levelsGained > 0 then
			table.insert(notes, "LEVEL UP!")
		end
	elseif #shown.gear > 0 then
		table.insert(notes, "NO REWARDS, BUT THE GEAR THAT DROPPED IS YOURS. LEVEL UP AND TRY AGAIN!")
	else
		table.insert(notes, "NO REWARDS. LEVEL UP YOUR HEROES OR TRY ANOTHER TEAM!")
	end
	-- The gear the stage's enemies dropped went to the bag as they fell, so it's kept win or lose:
	-- the rarest first.
	local drops = table.clone(shown.gear)
	table.sort(drops, function(a, b)
		local rankA = RARITY_RANK[GearDefinitions[a.gearId].rarity] or 0
		local rankB = RARITY_RANK[GearDefinitions[b.gearId].rarity] or 0
		return rankA > rankB
	end)
	for index, drop in drops do
		if index > RESULT_GEAR then
			rewardChip(result.drops, index, nil, `+{#drops - RESULT_GEAR} MORE`, COLORS.PurpleLight, 0.13)
			break
		end
		gearChip(result.drops, index, drop.gearId)
	end
	if shown.gearSold > 0 then
		local pieces = if shown.gearSold == 1 then "1 PIECE" else `{shown.gearSold} PIECES`
		table.insert(notes, `BAG FULL: {pieces} SOLD FOR +{shown.gearSoldGems} GEMS`)
	end
	local autoSold = shown.gearAutoSold or 0
	if autoSold > 0 then
		local pieces = if autoSold == 1 then "1 PIECE" else `{autoSold} PIECES`
		table.insert(notes, `AUTO SOLD: {pieces} FOR +{shown.gearAutoSoldGems or 0} GEMS`)
	end
	-- The chips share the row: if a big win's don't fit, they all get narrower.
	local chips: { Frame } = {}
	local wanted = 0
	for _, child in result.rewards:GetChildren() do
		if child:IsA("Frame") then
			table.insert(chips, child)
			wanted += child.Size.X.Scale
		end
	end
	local room = 1 - REWARD_GAP * math.max(#chips - 1, 0)
	if wanted > room then
		for _, chip in chips do
			chip.Size = UDim2.fromScale(chip.Size.X.Scale * room / wanted, 1)
		end
	end
	result.note.Text = table.concat(notes, "  •  ")
	result.note.TextColor3 = COLORS.GoldLight

	-- NEXT STAGE: the one after it, if the win opened it and it can be played.
	local progress = progressOf(menu)
	local following = StoryRules.following(shown.key)
	local nextKey: string? = nil
	if shown.won and following then
		local _, nextChapter = StoryDefinitions.find(following)
		if nextChapter and nextChapter.playable and StoryRules.unlocked(progress, difficulty, following) then
			nextKey = following
		end
	end
	result.nextKey = nextKey
	result.nextStage.root.Visible = nextKey ~= nil
	result.replay.setText(if shown.won then "REPLAY" else "RETRY")

	lightStars(result.stars, 0)
	result.shade.Visible = true
	result.scale.Scale = 0.9
	TweenService:Create(result.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	for index = 1, shown.stars do
		task.delay(0.25 + index * 0.25, function()
			if result.version ~= version or not result.shade.Visible then
				return
			end
			SoundPlayer.playStar(index, true)
			local star = result.stars[index]
			lightStars({ star }, 1)
			local grow = Instance.new("UIScale")
			grow.Scale = 1.8
			grow.Parent = star
			local tween = TweenService:Create(grow, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 })
			tween.Completed:Once(function()
				grow:Destroy()
			end)
			tween:Play()
		end)
	end
end

function StoryMenu.hideResult(menu: StoryMenu)
	menu.result.version += 1
	menu.result.shade.Visible = false
end

function StoryMenu.resultOpen(menu: StoryMenu): boolean
	return menu.result.shade.Visible
end

return StoryMenu
