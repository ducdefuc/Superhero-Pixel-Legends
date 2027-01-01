--!strict
-- The STORY menu. The PLAY menu's story banner opens its act select (ActSelect: the acts' covers),
-- and ENTER ACT there opens this campaign map, whose "<" tab goes back to the covers. A finished
-- stage's result opens the map itself.
-- Comic-Tech Arcade campaign map:
--   • Top-left Act dossier with overall star progress bar; top-right Difficulty switcher (NORMAL,
--     HARD, NIGHTMARE) paired with a live difficulty reward/level modifier pill.
--   • Left chapter rail with numbered accent tabs, lock/star status pills, and per-chapter progress.
--   • Right campaign map with vibrant stage backdrop, top/bottom cinematic scrim, glowing routed
--     connectors, villain-portrait Boss & Elite medallions, crisp corner lock badges, and dark-ink
--     star pills under every stage.
--   • Bottom 3-zone Stage Briefing Deck: Mission Intel & Enemies (left), Guaranteed Win Rewards +
--     Chapter Gear Drops with pixel icons (middle), and Star Objectives + FIGHT CTA (right).
--   • Celebratory Victory / Defeat Result modal with dynamic mood framing, star pop-ins, pixel
--     reward chips, loot tray, and auto-centered action buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local BattleArt = require(script.Parent.Parent.Battle.BattleArt)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
type AutoMode = "Off" | "Next" | "Repeat"
local ActSelect = require(script.Parent.ActSelect)
local GearPreview = require(script.Parent.Parent.UI.GearPreview)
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
	-- The map or the act select closed without starting a fight.
	onClose: () -> (),
	-- The act select's left-edge "<" tab: return to PlayMenu (falls back to onClose if omitted).
	onBack: (() -> ())?,
	-- The result's LEAVE: back to the Infinite run.
	onInfinite: () -> (),
	onAuto: ((AutoMode) -> ())?,
	onEdit: (() -> ())?,
	onBag: (() -> ())?,
	-- SKIP (the Skip Fight pass) or BEAT (Infinity Gems) on the map: win the stage at once (the
	-- server's "InstantStage"; it answers StageResult or StageRefused). `how` is "Skip" or "Beat".
	onInstant: ((key: string, difficulty: Difficulty, how: string) -> ())?,
	-- A locked SKIP, or BEAT without enough Infinity Gems: the SHOP at that pass (the Infinity Gems
	-- tab if nil), with `hint` saying why.
	onShop: ((passId: string?, hint: string) -> ())?,
}

type ChapterCard = {
	root: TextButton,
	grad: UIGradient,
	stroke: UIStroke,
	accentBar: Frame,
	badge: Frame,
	badgeGrad: UIGradient,
	badgeText: TextLabel,
	name: TextLabel,
	starPill: Frame,
	starPillStroke: UIStroke,
	starIcon: ImageLabel,
	stars: TextLabel,
	lock: ImageLabel,
	progressTrack: Frame,
	progressFill: Frame,
}

type Map = {
	box: Frame,
	image: ImageLabel,
	dim: Frame,
	chapterBadge: TextLabel,
	title: TextLabel,
	zonePill: Frame,
	zoneText: TextLabel,
	stars: TextLabel,
	starFill: Frame,
	-- The path, nodes and markers of the chapter shown; rebuilt when it changes.
	pieces: Frame,
	soon: Frame,
}

type EnemySlot = {
	holder: Frame,
	stroke: UIStroke,
	icon: ImageLabel,
	originBadge: Frame,
	originIcon: ImageLabel,
	rankTag: TextLabel,
}

type Details = {
	stageCode: Frame,
	stageCodeText: TextLabel,
	title: TextLabel,
	kindBadge: Frame,
	kindText: TextLabel,
	levelText: TextLabel,
	powerBox: Frame,
	powerStroke: UIStroke,
	power: TextLabel,
	powerStatus: TextLabel,
	enemySlots: { EnemySlot },
	enemiesUnknown: TextLabel,
	-- Middle: guaranteed win rewards row + first clear tag, then chapter gear drops.
	firstClearBadge: Frame,
	firstClearText: TextLabel,
	winRewardsRow: Frame,
	dropLines: { TextLabel },
	gearFrames: { Frame },
	gearIcons: { ImageLabel },
	-- The piece in each gear square (tap one for its preview).
	gearIds: { string },
	-- Right: star objectives, best stars, 3-star egg hint, and FIGHT CTA.
	rules: { TextLabel },
	ruleStars: { ImageLabel },
	best: { ImageLabel },
	eggHint: Frame,
	fight: SuperheroTheme.ArcadeButton,
	-- Beside FIGHT: SKIP on a cleared stage, BEAT on an open one not cleared yet (docs/MONETIZATION.md).
	instant: SuperheroTheme.ArcadeButton,
}

type Result = {
	shade: TextButton,
	scale: UIScale,
	panel: SuperheroTheme.Panel,
	banner: Frame,
	bannerGrad: UIGradient,
	title: TextLabel,
	subtitlePill: Frame,
	subtitleStroke: UIStroke,
	subtitle: TextLabel,
	stars: { ImageLabel },
	newBest: Frame,
	checks: { ImageLabel },
	crosses: { Frame },
	lines: { TextLabel },
	rewardsLabel: TextLabel,
	rewards: Frame,
	dropsSection: Frame,
	drops: Frame,
	note: TextLabel,
	buttonRow: Frame,
	infinite: SuperheroTheme.ArcadeButton,
	map: SuperheroTheme.ArcadeButton,
	replay: SuperheroTheme.ArcadeButton,
	nextStage: SuperheroTheme.ArcadeButton,
	-- The result shown, and the stage its NEXT STAGE starts (nil if none).
	shown: StoryResult?,
	nextKey: string?,
	edit: SuperheroTheme.ArcadeButton,
	auto: SuperheroTheme.ArcadeButton,
	stop: SuperheroTheme.ArcadeButton,
	loss: SuperheroTheme.ArcadeButton,
	inspect: TextButton,
	timer: number,
	autoMode: AutoMode,
	exitOnLoss: boolean,
	bagFull: boolean,
	-- What the last win of a difficulty opened, for its VIEW button: the act's next difficulty, or the
	-- next act.
	unlock: { act: number, difficulty: Difficulty, label: string }?,
	dismiss: (() -> ())?,
	version: number,
	-- Whether a stage's result is in, and whether it's kept off the screen because AUTO goes on behind a menu
	-- the player has open (showResult).
	up: boolean,
	held: boolean,
}

-- The act shown: its name, number and stars, with "<" and ">" to the other acts.
type Dossier = {
	title: TextLabel,
	number: TextLabel,
	icon: ImageLabel,
	stars: TextLabel,
	track: Frame,
	fill: Frame,
	fillGrad: UIGradient,
	previous: SuperheroTheme.ArcadeButton,
	following: SuperheroTheme.ArcadeButton,
}

export type StoryMenu = {
	callbacks: Callbacks,
	-- The acts' covers, before the map.
	acts: ActSelect.ActSelect,
	-- The story stage being fought while the covers and the map are up, if there is one.
	fighting: { key: string, difficulty: Difficulty }?,
	modal: SuperheroTheme.Modal,
	view: PlayerView?,
	act: number,
	chapter: number,
	difficulty: Difficulty,
	selected: string,
	dossier: Dossier,
	diffPill: Frame,
	diffPillStroke: UIStroke,
	diffPillText: TextLabel,
	difficultyButtons: { [Difficulty]: SuperheroTheme.ArcadeButton },
	chapterCards: { ChapterCard },
	map: Map,
	details: Details,
	footer: TextLabel,
	toastVersion: number,
	result: Result,
	-- The preview of a tapped chapter gear piece (UI/GearPreview, as in the World Boss menu).
	preview: GearPreview.Preview,
	-- What the button beside FIGHT does for the stage shown: "Skip", "Beat" or nil (hidden).
	instantHow: string?,
	-- Closes BEAT FLOOR's "are you sure" popup while it's up.
	confirmClose: (() -> ())?,
}

local StoryMenu = {}

local DEFAULT_FOOTER =
	"CLEAR AN ACT ON NORMAL TO OPEN ITS HARD, ON HARD FOR ITS NIGHTMARE, AND ON NIGHTMARE FOR THE NEXT ACT"
-- The most chapters an act has: the cards down the left side.
local CHAPTER_CARDS = 0
for _, act in StoryDefinitions.ACTS do
	CHAPTER_CARDS = math.max(CHAPTER_CARDS, #act.chapters)
end

local SLATE = SuperheroTheme.BUTTONS.Disabled
local FIGHT_PALETTE = SuperheroTheme.BUTTONS.Red
-- NEXT STAGE, RETRY and the map's REPLAY. A won stage's REPLAY is gold beside NEXT STAGE (owner, 2026-12-25).
local PLAY_PALETTE = SuperheroTheme.BUTTONS.Green
-- MAP and the other ways to another screen.
local MAP_PALETTE = SuperheroTheme.BUTTONS.Cyan
-- The act's arrows, EDIT TEAM, and what a lost fight does while it repeats.
local CHOICE_PALETTE = SuperheroTheme.BUTTONS.Cobalt
-- SKIP and BEAT, the shop's buttons on the map.
local INSTANT_PALETTE = SuperheroTheme.BUTTONS.Purple

-- What the map's pill calls a stage's own map (StoryDefinitions), for a chapter fought in two places. No
-- chapter is since both acts' chapter 9 was split (2026-12-24).
local ZONE_NAMES: { [string]: string } = {
	Chinatown = "CHINATOWN",
	OscorpLab = "OSCORP LAB",
	ExtremisLab = "EXTREMIS LAB",
	TenRingsTemple = "TEN RINGS TEMPLE",
}

local DROP_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret" }
local RARITY_LETTERS = { Secret = "S", Mythic = "M", Legendary = "L", Epic = "E", Rare = "R" }
local RARITY_RANK = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Divine = 6 }

local ENEMY_SLOTS = 5
-- The most pieces a chapter drops. A chapter with fewer hides the rest.
local GEAR_SLOTS = 8
-- Each gear square's share of the strip's width, so GEAR_SLOTS of them and their gaps fit.
local GEAR_GAP = 0.012
local GEAR_WIDTH = (1 - GEAR_GAP * (GEAR_SLOTS - 1)) / GEAR_SLOTS
local RESULT_GEAR = 8
local REWARD_GAP = 0.014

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

-- Whether the player has ever defeated this stage on any difficulty (reveals Boss/Elite portraits).
local function stageEverCleared(progress: StoryRules.Progress, key: string): boolean
	for _, difficulty in StoryConfig.DIFFICULTIES do
		if StoryRules.cleared(progress, difficulty, key) then
			return true
		end
	end
	return false
end

local function chapterOf(menu: StoryMenu, number: number): Chapter
	return StoryDefinitions.ACTS[menu.act].chapters[number]
end

local function frame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance, zIndex: number): Frame
	local made = MenuKit.frame(name, color, position, size, parent)
	made.ZIndex = zIndex
	return made
end

-- Centers an ArcadeButton's label cleanly when its optional icon is hidden, and leaves room when shown.
local function setButtonIconVisible(button: SuperheroTheme.ArcadeButton, visible: boolean)
	local icon = button.icon
	if icon then
		icon.Visible = visible
		if visible then
			icon.Position = UDim2.fromScale(0.09, 0.45)
			icon.Size = UDim2.fromScale(0.20, 0.54)
			button.label.Position = UDim2.fromScale(0.31, 0.12)
			button.label.Size = UDim2.fromScale(0.62, 0.64)
		else
			button.label.Position = UDim2.fromScale(0.08, 0.12)
			button.label.Size = UDim2.fromScale(0.84, 0.64)
		end
	end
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

-- A row of `count` star pictures in `parent`, centered.
local function starRow(name: string, parent: Instance, count: number, zIndex: number, padding: number?): { ImageLabel }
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
	list.Padding = UDim.new(padding or 0.04, 0)
	list.Parent = row
	local stars = {}
	local share = (1 - (padding or 0.04) * math.max(count - 1, 0)) / count
	for index = 1, count do
		local star = SuperheroTheme.icon(`Star{index}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(share, 1), row)
		star.LayoutOrder = index
		star.ZIndex = zIndex
		table.insert(stars, star)
	end
	return stars
end

local function lightStars(stars: { ImageLabel }, lit: number)
	for index, star in stars do
		local on = index <= lit
		star.ImageColor3 = if on then COLORS.White else Color3.fromRGB(54, 62, 88)
		star.ImageTransparency = if on then 0 else 0.18
	end
end

-- The chances of everything rarer than `rarity` in the same roll (it goes rarest first).
local function rarerChance(chances: { [string]: number }, rarity: string): number
	local rarer = 0
	for index = (table.find(DROP_ORDER, rarity) or #DROP_ORDER) + 1, #DROP_ORDER do
		rarer += chances[DROP_ORDER[index]] or 0
	end
	return rarer
end

-- An enemy's drop chances (StoryConfig.drops) as RichText, the rarest last (as the gear strip), with
-- `view`'s 2x DROPS counted.
local function dropText(chances: { [string]: number }, view: PlayerView?): string
	local parts = {}
	for _, rarity in DROP_ORDER do
		local chance = chances[rarity]
		if chance and chance > 0 then
			local color = (COLORS.Rarity[rarity] or COLORS.OffWhite):ToHex()
			local shown = MenuKit.percent(Passes.dropChance(view, chance, rarerChance(chances, rarity)))
			table.insert(parts, `<font color="#{color}">{RARITY_LETTERS[rarity]} {shown}</font>`)
		end
	end
	return table.concat(parts, "  ")
end

local RANK_NAMES: { [string]: string } = { Boss = "BOSS", Elite = "ELITE", Goon = "GOON" }

-- Where a chapter piece drops, for its preview: the chapter and stage, and its chance per kill on the
-- chosen stage (its rarity's chance from the stage's best enemy for it, 2x DROPS counted, shared by the
-- chapter's pieces of that rarity, as the drop is rolled). Pieces this stage can't drop say which
-- stages do.
local function gearSource(menu: StoryMenu, gearId: string): GearPreview.Source
	local _, chapter, stage = StoryDefinitions.find(menu.selected)
	local rarity = GearDefinitions[gearId].rarity
	local chances = StoryRules.drops(menu.act, menu.difficulty)
	if chapter == nil or stage == nil then
		return { text = "", chance = "" }
	end
	local same = 0
	for _, id in StoryRules.chapterGear(menu.act, chapter.number) do
		if GearDefinitions[id].rarity == rarity then
			same += 1
		end
	end
	local best, bestRank = 0, "Goon"
	for _, enemyId in StoryRules.enemiesIn(stage) do
		local rank = StoryRules.enemyRank(enemyId)
		local chance = chances[rank][rarity] or 0
		if chance > best then
			best, bestRank = chance, rank
		end
	end
	local chance: string
	if best > 0 then
		local mine = Passes.dropChance(menu.view, best, rarerChance(chances[bestRank], rarity))
		chance = `{MenuKit.percent(mine / math.max(same, 1))} / {RANK_NAMES[bestRank]}`
	elseif (chances.Boss[rarity] or 0) > 0 then
		chance = "BOSS STAGES"
	else
		chance = "ELITE STAGES"
	end
	return {
		text = `CH {string.format("%02d", chapter.number)} {chapter.name}  •  {StoryDefinitions.label(menu.selected)}`,
		chance = chance,
	}
end

-- Finds the featured villain id (Boss or Elite) in a stage, for its map medallion portrait.
local function featuredVillain(stage: Stage): string?
	local lastRound = stage.rounds[#stage.rounds]
	if lastRound == nil then
		return nil
	end
	for _, enemyId in lastRound do
		local def = EnemyDefinitions[enemyId]
		if def and ((stage.kind == "Boss" and def.boss) or (stage.kind == "Elite" and def.elite)) then
			return enemyId
		end
	end
	return nil
end

-- Maps a stage's raw layout Vector2 into a cleanly balanced safe zone inside the map's stage area
-- so 3-stage, 5-stage, 6-stage, and 7-stage chapters all sit centered with generous headroom for
-- BOSS/ELITE/NEXT tags and bottom star pills.
local function mapNodePosition(chapter: Chapter, index: number): Vector2
	local raw = chapter.stages[index].node
	local minX, maxX = math.huge, -math.huge
	for _, stage in chapter.stages do
		if stage.node.X < minX then
			minX = stage.node.X
		end
		if stage.node.X > maxX then
			maxX = stage.node.X
		end
	end
	local count = #chapter.stages
	local padX = if count <= 3 then 0.19 elseif count <= 5 then 0.12 else 0.085
	local tX = if maxX > minX then (raw.X - minX) / (maxX - minX) else 0.5
	local x = padX + tX * (1 - padX * 2)
	-- Raw Y sits around 0.36 (upper) and 0.66..0.72 (lower). Remap to 0.38..0.73 so upper tags
	-- stay clear of the chapter header bar and lower star pills stay clear of the bottom rim.
	local tY = math.clamp((raw.Y - 0.36) / (0.72 - 0.36), 0, 1)
	local y = 0.38 + tY * 0.35
	return Vector2.new(x, y)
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

-- Turns the menu to an act: on the difficulty chosen if it's open there, else on the hardest one
-- that is (Normal for a locked act), and on the first chapter still to clear.
local function chooseAct(menu: StoryMenu, number: number)
	local progress = progressOf(menu)
	menu.act = number
	if not StoryRules.difficultyOpen(progress, menu.difficulty, number, 1) then
		menu.difficulty = "Normal"
		for index = #StoryConfig.DIFFICULTIES, 1, -1 do
			if StoryRules.difficultyOpen(progress, StoryConfig.DIFFICULTIES[index], number, 1) then
				menu.difficulty = StoryConfig.DIFFICULTIES[index]
				break
			end
		end
	end
	menu.chapter = 1
	for _, chapter in StoryDefinitions.ACTS[number].chapters do
		local first = StoryDefinitions.key(number, chapter.number, 1)
		if not StoryRules.unlocked(progress, menu.difficulty, first) then
			break
		end
		menu.chapter = chapter.number
		if not StoryRules.chapterCleared(progress, menu.difficulty, number, chapter.number) then
			break
		end
	end
	menu.selected = defaultStage(menu, chapterOf(menu, menu.chapter))
end

-- The team's power with its gear, emblems and pet.
local function teamPower(view: PlayerView?): number
	return if view
		then HeroStats.teamPower(
			view.team,
			view.heroes,
			EmblemStats.heroBonuses(
				view.gear,
				view.emblems,
				view.heroes,
				PetStats.equippedPassive(view.pets, view.equippedPet)
			)
		)
		else 0
end

-- What the act select's covers show.
local function actsState(menu: StoryMenu): ActSelect.State
	local fighting = menu.fighting
	return {
		progress = progressOf(menu),
		power = teamPower(menu.view),
		fighting = if fighting then fighting.key else nil,
	}
end

------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------

local function buildHeader(content: Frame): (Dossier, Frame, Frame, UIStroke, TextLabel)
	-- Top-left Act Dossier card
	local actBox = frame("ActDossier", COLORS.White, UDim2.fromScale(0, 0), UDim2.fromScale(0.268, 0.095), content, 6)
	SuperheroTheme.corner(actBox, 4)
	SuperheroTheme.gradient(actBox, Color3.fromRGB(34, 48, 90), Color3.fromRGB(16, 23, 46), 90)
	SuperheroTheme.stroke(actBox, COLORS.Gold, 1.8)

	local actAccent = frame("Accent", COLORS.Gold, UDim2.fromScale(0, 0), UDim2.fromOffset(4, 0), actBox, 7)
	actAccent.Size = UDim2.new(0, 4, 1, 0)

	-- "<" and ">" at its ends turn to the act before and after this one, going round.
	local function turn(name: string, text: string, x: number): SuperheroTheme.ArcadeButton
		return SuperheroTheme.arcadeButton({
			name = name,
			text = text,
			position = UDim2.fromScale(x, 0.1),
			size = UDim2.fromScale(0.125, 0.8),
			parent = actBox,
			palette = CHOICE_PALETTE,
			zIndex = 9,
		})
	end
	local previous = turn("PreviousAct", "<", 0.025)
	local following = turn("NextAct", ">", 0.855)

	local actTitle = SuperheroTheme.text(
		"ActTitle",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.17, 0.08),
		UDim2.fromScale(0.665, 0.44),
		actBox,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	local actNumber = SuperheroTheme.text(
		"ActNumber",
		"ACT 1",
		COLORS.OffWhite,
		UDim2.fromScale(0.17, 0.56),
		UDim2.fromScale(0.17, 0.34),
		actBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	local starIcon = SuperheroTheme.icon(
		"ActStarIcon",
		UiIcons.Star,
		UDim2.fromScale(0.35, 0.56),
		UDim2.fromScale(0.08, 0.34),
		actBox
	)
	starIcon.ZIndex = 8

	local actStars = SuperheroTheme.text(
		"ActStars",
		"0/129",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.44, 0.56),
		UDim2.fromScale(0.19, 0.34),
		actBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	local actTrack = frame(
		"ProgressTrack",
		Color3.fromRGB(6, 9, 18),
		UDim2.fromScale(0.65, 0.63),
		UDim2.fromScale(0.185, 0.22),
		actBox,
		7
	)
	actTrack.ClipsDescendants = true
	SuperheroTheme.corner(actTrack, 2)
	SuperheroTheme.stroke(actTrack, COLORS.SteelDeep, 1.3)
	local actFill = frame("Fill", COLORS.White, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), actTrack, 8)
	local actFillGrad = SuperheroTheme.gradient(actFill, COLORS.EmeraldLight, COLORS.Emerald, 0)

	-- Top-right Difficulty bar + modifier pill
	local switch = Instance.new("Frame")
	switch.Name = "Difficulty"
	switch.BackgroundTransparency = 1
	switch.Position = UDim2.fromScale(0.28, 0)
	switch.Size = UDim2.fromScale(0.72, 0.095)
	switch.ZIndex = 6
	switch.Parent = content

	local diffPill =
		frame("DifficultyInfo", COLORS.Inset, UDim2.fromScale(0.675, 0.08), UDim2.fromScale(0.325, 0.84), switch, 6)
	SuperheroTheme.corner(diffPill, 4)
	SuperheroTheme.gradient(diffPill, Color3.fromRGB(22, 32, 62), Color3.fromRGB(11, 16, 34), 90)
	local diffPillStroke = SuperheroTheme.stroke(diffPill, COLORS.Emerald, 1.8)
	local diffPillText = SuperheroTheme.text(
		"Text",
		"1X REWARDS",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.14),
		UDim2.fromScale(0.90, 0.72),
		diffPill,
		{ strokeThickness = 1.5, zIndex = 7 }
	)

	return {
		title = actTitle,
		number = actNumber,
		icon = starIcon,
		stars = actStars,
		track = actTrack,
		fill = actFill,
		fillGrad = actFillGrad,
		previous = previous,
		following = following,
	},
		switch,
		diffPill,
		diffPillStroke,
		diffPillText
end

local function buildChapterCard(index: number, column: Frame, onSelect: () -> ()): ChapterCard
	local step = 1 / CHAPTER_CARDS
	local root = Instance.new("TextButton")
	root.Name = `Chapter{index}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(0, (index - 1) * step)
	root.Size = UDim2.fromScale(1, step - 0.009)
	root.ClipsDescendants = true
	root.ZIndex = 6
	root.Parent = column
	SuperheroTheme.corner(root, 4)
	local grad = SuperheroTheme.gradient(root, Color3.fromRGB(36, 50, 92), Color3.fromRGB(17, 25, 50), 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Ink, 2)

	-- Left vertical glow accent bar (bright gold when selected)
	local accentBar = frame("AccentBar", COLORS.Steel, UDim2.fromScale(0, 0), UDim2.new(0, 4, 1, 0), root, 7)

	-- Numbered chapter badge ("01".."10")
	local badge = frame("Badge", COLORS.White, UDim2.fromScale(0.032, 0.14), UDim2.fromScale(0.145, 0.64), root, 7)
	SuperheroTheme.corner(badge, 3)
	local badgeGrad = SuperheroTheme.gradient(badge, COLORS.CobaltLight, COLORS.CobaltDeep, 90)
	SuperheroTheme.stroke(badge, COLORS.Ink, 1.4)
	local badgeText = SuperheroTheme.text(
		"Num",
		string.format("%02d", index),
		COLORS.White,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		badge,
		{ strokeThickness = 1.6, zIndex = 8 }
	)

	-- Chapter title
	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.20, 0.14),
		UDim2.fromScale(0.51, 0.62),
		root,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)

	-- Right status pill: star count when unlocked, lock icon when locked
	local starPill = frame("StarPill", COLORS.Inset, UDim2.fromScale(0.725, 0.16), UDim2.fromScale(0.25, 0.60), root, 7)
	SuperheroTheme.corner(starPill, 3)
	local starPillStroke = SuperheroTheme.stroke(starPill, COLORS.SteelDeep, 1.3)

	local starIcon =
		SuperheroTheme.icon("StarIcon", UiIcons.Star, UDim2.fromScale(0.08, 0.5), UDim2.fromScale(0.28, 0.68), starPill)
	starIcon.AnchorPoint = Vector2.new(0, 0.5)
	starIcon.ZIndex = 8
	local stars = SuperheroTheme.text(
		"Stars",
		"0/9",
		COLORS.GoldLight,
		UDim2.fromScale(0.36, 0.12),
		UDim2.fromScale(0.58, 0.76),
		starPill,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 8 }
	)
	local lock =
		SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.45, 0.72), starPill)
	lock.AnchorPoint = Vector2.new(0.5, 0.5)
	lock.ZIndex = 8
	lock.Visible = false

	-- Thin completion bar along bottom of card
	local progressTrack =
		frame("ProgressTrack", COLORS.Track, UDim2.fromScale(0.032, 0.86), UDim2.fromScale(0.943, 0.08), root, 7)
	progressTrack.ClipsDescendants = true
	local progressFill = frame("Fill", COLORS.Gold, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), progressTrack, 8)

	root.MouseEnter:Connect(function()
		SoundPlayer.play("ui_hover")
		root.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	end)
	root.MouseLeave:Connect(function()
		root.BackgroundColor3 = Color3.fromRGB(238, 240, 248)
	end)
	root.BackgroundColor3 = Color3.fromRGB(238, 240, 248)
	root.Activated:Connect(onSelect)

	return {
		root = root,
		grad = grad,
		stroke = stroke,
		accentBar = accentBar,
		badge = badge,
		badgeGrad = badgeGrad,
		badgeText = badgeText,
		name = name,
		starPill = starPill,
		starPillStroke = starPillStroke,
		starIcon = starIcon,
		stars = stars,
		lock = lock,
		progressTrack = progressTrack,
		progressFill = progressFill,
	}
end

local function buildMap(content: Frame): Map
	local box = frame("Map", COLORS.Ink, UDim2.fromScale(0.28, 0.108), UDim2.fromScale(0.72, 0.49), content, 6)
	box.ClipsDescendants = true
	SuperheroTheme.corner(box, 5)
	SuperheroTheme.stroke(box, COLORS.Gold, 2.5)

	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Crop
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Size = UDim2.fromScale(1, 1)
	image.ZIndex = 6
	image.Parent = box

	-- Soft cinematic scrim: darker at top/bottom edges, clearer in the center so pixel art shines.
	local dim = frame("Dim", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), box, 7)
	dim.BackgroundTransparency = 0
	local dimGrad = Instance.new("UIGradient")
	dimGrad.Rotation = 90
	dimGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.22, 0.62),
		NumberSequenceKeypoint.new(0.72, 0.62),
		NumberSequenceKeypoint.new(1, 0.22),
	})
	dimGrad.Parent = dim

	-- Sleek Comic-Tech Header Bar across top of map
	local titleBar = frame("TitleBar", COLORS.Ink, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.145), box, 9)
	titleBar.BackgroundTransparency = 0.22
	local barLine = frame("BottomLine", COLORS.Gold, UDim2.new(0, 0, 1, -2), UDim2.new(1, 0, 0, 2), titleBar, 10)
	barLine.BackgroundTransparency = 0.45

	local chapterBadgeFrame =
		frame("ChapterBadge", COLORS.White, UDim2.fromScale(0.015, 0.16), UDim2.fromScale(0.095, 0.68), titleBar, 10)
	SuperheroTheme.corner(chapterBadgeFrame, 3)
	SuperheroTheme.gradient(chapterBadgeFrame, COLORS.GoldLight, COLORS.Amber, 90)
	SuperheroTheme.stroke(chapterBadgeFrame, COLORS.Ink, 1.5)
	local chapterBadge = SuperheroTheme.text(
		"Text",
		"CH 01",
		COLORS.Ink,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		chapterBadgeFrame,
		{ strokeThickness = 0, zIndex = 11 }
	)

	local title = SuperheroTheme.text(
		"Title",
		"",
		COLORS.White,
		UDim2.fromScale(0.125, 0.14),
		UDim2.fromScale(0.47, 0.72),
		titleBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 10 }
	)

	-- Optional zone tag (for a stage fought on its own map)
	local zonePill =
		frame("ZonePill", COLORS.Inset, UDim2.fromScale(0.605, 0.18), UDim2.fromScale(0.165, 0.64), titleBar, 10)
	SuperheroTheme.corner(zonePill, 3)
	SuperheroTheme.stroke(zonePill, COLORS.Cyan, 1.4)
	zonePill.Visible = false
	local zoneText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		zonePill,
		{ strokeThickness = 1.2, zIndex = 11 }
	)

	-- Right chapter stars pill + miniature fill bar
	local starPill =
		frame("MapStarPill", COLORS.Inset, UDim2.fromScale(0.785, 0.14), UDim2.fromScale(0.20, 0.72), titleBar, 10)
	SuperheroTheme.corner(starPill, 3)
	SuperheroTheme.stroke(starPill, COLORS.Gold, 1.5)
	local starIcon = SuperheroTheme.icon(
		"StarIcon",
		UiIcons.Star,
		UDim2.fromScale(0.06, 0.44),
		UDim2.fromScale(0.19, 0.64),
		starPill
	)
	starIcon.AnchorPoint = Vector2.new(0, 0.5)
	starIcon.ZIndex = 11
	local stars = SuperheroTheme.text(
		"Stars",
		"0/9",
		COLORS.GoldLight,
		UDim2.fromScale(0.26, 0.08),
		UDim2.fromScale(0.36, 0.66),
		starPill,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 11 }
	)
	local starTrack =
		frame("Track", Color3.fromRGB(6, 9, 18), UDim2.fromScale(0.62, 0.30), UDim2.fromScale(0.32, 0.40), starPill, 11)
	starTrack.ClipsDescendants = true
	SuperheroTheme.corner(starTrack, 2)
	SuperheroTheme.stroke(starTrack, COLORS.SteelDeep, 1.3)
	local starFill = frame("Fill", COLORS.Gold, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), starTrack, 12)

	local pieces = Instance.new("Frame")
	pieces.Name = "Pieces"
	pieces.BackgroundTransparency = 1
	pieces.Position = UDim2.fromScale(0, 0.145)
	pieces.Size = UDim2.fromScale(1, 0.855)
	pieces.ZIndex = 8
	pieces.Parent = box

	local soon = frame("ComingSoon", COLORS.Ink, UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.42, 0.24), box, 16)
	soon.AnchorPoint = Vector2.new(0.5, 0.5)
	soon.BackgroundTransparency = 0.12
	SuperheroTheme.corner(soon, 4)
	SuperheroTheme.stroke(soon, COLORS.Gold, 2)
	local lock = SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.2, 0.7), soon)
	lock.AnchorPoint = Vector2.new(0, 0.5)
	lock.ZIndex = 17
	SuperheroTheme.text(
		"Text",
		"COMING SOON",
		COLORS.GoldLight,
		UDim2.fromScale(0.27, 0.18),
		UDim2.fromScale(0.68, 0.64),
		soon,
		{ strokeThickness = 2, zIndex = 17 }
	)

	return {
		box = box,
		image = image,
		dim = dim,
		chapterBadge = chapterBadge,
		title = title,
		zonePill = zonePill,
		zoneText = zoneText,
		stars = stars,
		starFill = starFill,
		pieces = pieces,
		soon = soon,
	}
end

local function makeSubCard(name: string, x: number, w: number, parent: Instance): Frame
	local card = frame(name, COLORS.White, UDim2.fromScale(x, 0), UDim2.fromScale(w, 1), parent, 6)
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.gradient(card, Color3.fromRGB(28, 40, 76), Color3.fromRGB(13, 19, 40), 90)
	SuperheroTheme.stroke(card, COLORS.Steel, 1.8)
	return card
end

local function buildEnemySlot(index: number, parent: Instance): EnemySlot
	local holder = frame(`Enemy{index}`, COLORS.Inset, UDim2.fromScale(0, 0), UDim2.fromScale(0.185, 0.96), parent, 7)
	holder.LayoutOrder = index
	holder.ClipsDescendants = false
	SuperheroTheme.corner(holder, 4)
	local stroke = SuperheroTheme.stroke(holder, COLORS.Steel, 1.8)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = holder

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(0.06, 0.06)
	icon.Size = UDim2.fromScale(0.88, 0.88)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.ZIndex = 8
	icon.Parent = holder

	-- Small top-left origin emblem badge (tucked flush inside corner)
	local originBadge =
		frame("OriginBadge", COLORS.Ink, UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.31, 0.31), holder, 9)
	SuperheroTheme.corner(originBadge, 2)
	SuperheroTheme.stroke(originBadge, COLORS.Steel, 1.1)
	originBadge.Visible = false
	local originIcon =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8), originBadge)
	originIcon.ZIndex = 10

	-- Micro rank ribbon along bottom for Boss / Elite enemies
	local rankTag = SuperheroTheme.text(
		"RankTag",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.72),
		UDim2.fromScale(0.92, 0.26),
		holder,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	rankTag.BackgroundTransparency = 0.05
	rankTag.BackgroundColor3 = COLORS.Crimson
	rankTag.Visible = false
	SuperheroTheme.corner(rankTag, 2)

	return {
		holder = holder,
		stroke = stroke,
		icon = icon,
		originBadge = originBadge,
		originIcon = originIcon,
		rankTag = rankTag,
	}
end

local function buildDetails(
	content: Frame,
	onFight: () -> (),
	onGear: (index: number) -> (),
	onInstant: () -> ()
): Details
	local deck = Instance.new("Frame")
	deck.Name = "Stage"
	deck.BackgroundTransparency = 1
	deck.Position = UDim2.fromScale(0.28, 0.612)
	deck.Size = UDim2.fromScale(0.72, 0.342)
	deck.ZIndex = 6
	deck.Parent = content

	--------------------------------------------------------------------------------------------
	-- Zone 1 (Left): Mission Intel & Enemies
	--------------------------------------------------------------------------------------------
	local intelCard = makeSubCard("IntelCard", 0, 0.345, deck)

	local stageCode =
		frame("StageCode", COLORS.White, UDim2.fromScale(0.03, 0.05), UDim2.fromScale(0.21, 0.17), intelCard, 7)
	SuperheroTheme.corner(stageCode, 3)
	SuperheroTheme.gradient(stageCode, COLORS.GoldLight, COLORS.Amber, 90)
	SuperheroTheme.stroke(stageCode, COLORS.Ink, 1.4)
	local stageCodeText = SuperheroTheme.text(
		"Text",
		"1-1",
		COLORS.Ink,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		stageCode,
		{ strokeThickness = 0, zIndex = 8 }
	)

	local title = SuperheroTheme.text(
		"Title",
		"KITCHEN MARKET",
		COLORS.GoldLight,
		UDim2.fromScale(0.265, 0.045),
		UDim2.fromScale(0.71, 0.18),
		intelCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 7 }
	)

	-- Stage Kind pill + Level tag
	local kindBadge =
		frame("KindBadge", COLORS.Cobalt, UDim2.fromScale(0.03, 0.255), UDim2.fromScale(0.32, 0.125), intelCard, 7)
	SuperheroTheme.corner(kindBadge, 3)
	SuperheroTheme.stroke(kindBadge, COLORS.Ink, 1.2)
	local kindText = SuperheroTheme.text(
		"Text",
		"GOON STAGE",
		COLORS.White,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		kindBadge,
		{ strokeThickness = 1.2, zIndex = 8 }
	)

	local levelText = SuperheroTheme.text(
		"Level",
		"LV 1  •  NORMAL",
		COLORS.OffWhite,
		UDim2.fromScale(0.38, 0.255),
		UDim2.fromScale(0.59, 0.125),
		intelCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)

	-- Power check recessed bar
	local powerBox =
		frame("PowerBox", COLORS.Inset, UDim2.fromScale(0.03, 0.41), UDim2.fromScale(0.94, 0.155), intelCard, 7)
	SuperheroTheme.corner(powerBox, 3)
	local powerStroke = SuperheroTheme.stroke(powerBox, COLORS.Emerald, 1.4)
	local powerIcon = SuperheroTheme.icon(
		"PowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.025, 0.5),
		UDim2.fromScale(0.09, 0.78),
		powerBox
	)
	powerIcon.AnchorPoint = Vector2.new(0, 0.5)
	powerIcon.ZIndex = 8
	local power = SuperheroTheme.text(
		"Power",
		"1,224 / 200",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.115, 0.14),
		UDim2.fromScale(0.575, 0.72),
		powerBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	local statusPill = frame(
		"StatusPill",
		Color3.fromRGB(14, 20, 40),
		UDim2.fromScale(0.71, 0.14),
		UDim2.fromScale(0.265, 0.72),
		powerBox,
		8
	)
	SuperheroTheme.corner(statusPill, 3)
	SuperheroTheme.stroke(statusPill, COLORS.SteelDeep, 1.1)
	local powerStatus = SuperheroTheme.text(
		"Status",
		"READY",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		statusPill,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 9 }
	)

	-- Enemies row
	SuperheroTheme.text(
		"EnemiesTitle",
		"ENEMIES",
		COLORS.Muted,
		UDim2.fromScale(0.03, 0.595),
		UDim2.fromScale(0.4, 0.085),
		intelCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	local enemyRow = Instance.new("Frame")
	enemyRow.Name = "EnemyRow"
	enemyRow.BackgroundTransparency = 1
	enemyRow.Position = UDim2.fromScale(0.03, 0.695)
	enemyRow.Size = UDim2.fromScale(0.94, 0.265)
	enemyRow.ZIndex = 7
	enemyRow.Parent = intelCard
	local enemyList = Instance.new("UIListLayout")
	enemyList.FillDirection = Enum.FillDirection.Horizontal
	enemyList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	enemyList.VerticalAlignment = Enum.VerticalAlignment.Center
	enemyList.SortOrder = Enum.SortOrder.LayoutOrder
	enemyList.Padding = UDim.new(0.025, 0)
	enemyList.Parent = enemyRow

	local enemySlots: { EnemySlot } = {}
	for index = 1, ENEMY_SLOTS do
		table.insert(enemySlots, buildEnemySlot(index, enemyRow))
	end
	local enemiesUnknown = SuperheroTheme.text(
		"EnemiesUnknown",
		"???  (COMING SOON)",
		COLORS.Muted,
		UDim2.fromScale(0.03, 0.72),
		UDim2.fromScale(0.94, 0.18),
		intelCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	--------------------------------------------------------------------------------------------
	-- Zone 2 (Middle): Guaranteed Win Rewards + Chapter Gear Drops
	--------------------------------------------------------------------------------------------
	local lootCard = makeSubCard("LootCard", 0.355, 0.395, deck)

	-- Upper recessed tray: Guaranteed Win Rewards (with actual pixel icons!)
	local rewardsTray =
		frame("RewardsTray", COLORS.Inset, UDim2.fromScale(0.025, 0.045), UDim2.fromScale(0.95, 0.42), lootCard, 7)
	SuperheroTheme.corner(rewardsTray, 4)
	SuperheroTheme.stroke(rewardsTray, COLORS.SteelDeep, 1.4)

	SuperheroTheme.text(
		"Title",
		"WIN REWARDS",
		COLORS.Muted,
		UDim2.fromScale(0.028, 0.07),
		UDim2.fromScale(0.36, 0.24),
		rewardsTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)

	local firstClearBadge =
		frame("FirstClear", COLORS.Gold, UDim2.fromScale(0.975, 0.06), UDim2.fromScale(0.54, 0.26), rewardsTray, 8)
	firstClearBadge.AnchorPoint = Vector2.new(1, 0)
	SuperheroTheme.corner(firstClearBadge, 3)
	SuperheroTheme.stroke(firstClearBadge, COLORS.Ink, 1.2)
	local firstClearText = SuperheroTheme.text(
		"Text",
		"1ST CLEAR +50 GEMS",
		COLORS.Ink,
		UDim2.fromScale(0.04, 0.08),
		UDim2.fromScale(0.92, 0.84),
		firstClearBadge,
		{ strokeThickness = 0, zIndex = 9 }
	)

	local winRewardsRow = Instance.new("Frame")
	winRewardsRow.Name = "WinRewardsRow"
	winRewardsRow.BackgroundTransparency = 1
	winRewardsRow.Position = UDim2.fromScale(0.025, 0.38)
	winRewardsRow.Size = UDim2.fromScale(0.95, 0.54)
	winRewardsRow.ZIndex = 8
	winRewardsRow.Parent = rewardsTray
	local rewardList = Instance.new("UIListLayout")
	rewardList.FillDirection = Enum.FillDirection.Horizontal
	rewardList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	rewardList.VerticalAlignment = Enum.VerticalAlignment.Center
	rewardList.SortOrder = Enum.SortOrder.LayoutOrder
	rewardList.Padding = UDim.new(0.018, 0)
	rewardList.Parent = winRewardsRow

	-- Lower recessed tray: Chapter Gear Drops (only the 9 chapter gear pieces + clean drop odds!)
	local gearTray =
		frame("GearTray", COLORS.Inset, UDim2.fromScale(0.025, 0.495), UDim2.fromScale(0.95, 0.46), lootCard, 7)
	SuperheroTheme.corner(gearTray, 4)
	SuperheroTheme.stroke(gearTray, COLORS.SteelDeep, 1.4)

	SuperheroTheme.text(
		"Title",
		"GEAR DROPS",
		COLORS.Muted,
		UDim2.fromScale(0.028, 0.05),
		UDim2.fromScale(0.28, 0.22),
		gearTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)

	-- The goons' odds beside the title, and the elite's or boss's under both, as wide as the box: an act 3
	-- boss drops four rarities.
	local dropLines: { TextLabel } = {}
	for index = 1, 2 do
		local left = if index == 1 then 0.32 else 0.028
		local line = SuperheroTheme.text(
			`Drops{index}`,
			"",
			COLORS.OffWhite,
			UDim2.fromScale(left, 0.04 + (index - 1) * 0.21),
			UDim2.fromScale(0.975 - left, 0.20),
			gearTray,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 8 }
		)
		line.RichText = true
		table.insert(dropLines, line)
	end

	local gearRow = Instance.new("Frame")
	gearRow.Name = "GearRow"
	gearRow.BackgroundTransparency = 1
	gearRow.Position = UDim2.fromScale(0.02, 0.47)
	gearRow.Size = UDim2.fromScale(0.96, 0.47)
	gearRow.ZIndex = 8
	gearRow.Parent = gearTray
	local gearList = Instance.new("UIListLayout")
	gearList.FillDirection = Enum.FillDirection.Horizontal
	gearList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gearList.VerticalAlignment = Enum.VerticalAlignment.Center
	gearList.SortOrder = Enum.SortOrder.LayoutOrder
	gearList.Padding = UDim.new(GEAR_GAP, 0)
	gearList.Parent = gearRow

	local gearFrames: { Frame } = {}
	local gearIcons: { ImageLabel } = {}
	for index = 1, GEAR_SLOTS do
		local holder =
			frame(`Gear{index}`, Color3.fromRGB(16, 22, 44), UDim2.new(), UDim2.fromScale(GEAR_WIDTH, 0.94), gearRow, 8)
		holder.LayoutOrder = index
		SuperheroTheme.corner(holder, 3)
		SuperheroTheme.stroke(holder, COLORS.Steel, 1.8)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = holder

		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Position = UDim2.fromScale(0.07, 0.07)
		icon.Size = UDim2.fromScale(0.86, 0.86)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ResampleMode = Enum.ResamplerMode.Default
		icon.ZIndex = 9
		icon.Parent = holder

		-- Tap for the piece's preview; it grows a little under the pointer.
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 10
		hit.Parent = holder
		local grow = Instance.new("UIScale")
		grow.Parent = holder
		hit.MouseEnter:Connect(function()
			TweenService:Create(grow, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.1 }):Play()
		end)
		hit.MouseLeave:Connect(function()
			TweenService:Create(grow, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)
		local slot = index
		hit.Activated:Connect(function()
			onGear(slot)
		end)

		table.insert(gearFrames, holder)
		table.insert(gearIcons, icon)
	end

	--------------------------------------------------------------------------------------------
	-- Zone 3 (Right): Star Objectives & Deploy Button
	--------------------------------------------------------------------------------------------
	local actionCard = makeSubCard("ActionCard", 0.76, 0.24, deck)

	local goalsBox =
		frame("GoalsBox", COLORS.Inset, UDim2.fromScale(0.04, 0.045), UDim2.fromScale(0.92, 0.56), actionCard, 7)
	SuperheroTheme.corner(goalsBox, 4)
	SuperheroTheme.stroke(goalsBox, COLORS.SteelDeep, 1.4)

	-- Best stars header strip
	SuperheroTheme.text(
		"BestTitle",
		"BEST",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.05),
		UDim2.fromScale(0.30, 0.19),
		goalsBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)
	local bestRow = Instance.new("Frame")
	bestRow.Name = "Best"
	bestRow.BackgroundTransparency = 1
	bestRow.Position = UDim2.fromScale(0.42, 0.04)
	bestRow.Size = UDim2.fromScale(0.54, 0.22)
	bestRow.ZIndex = 8
	bestRow.Parent = goalsBox
	local best = starRow("Stars", bestRow, 3, 8, 0.06)

	local goalLine = frame("Line", COLORS.SteelDeep, UDim2.fromScale(0.04, 0.28), UDim2.new(0.92, 0, 0, 1), goalsBox, 8)
	goalLine.BackgroundTransparency = 0.2

	local rules: { TextLabel } = {}
	local ruleStars: { ImageLabel } = {}
	for index = 1, 3 do
		local y = 0.32 + (index - 1) * 0.175
		local star = SuperheroTheme.icon(
			`RuleStar{index}`,
			UiIcons.Star,
			UDim2.fromScale(0.05, y),
			UDim2.fromScale(0.11, 0.145),
			goalsBox
		)
		star.ZIndex = 8
		table.insert(ruleStars, star)
		local rule = SuperheroTheme.text(
			`Rule{index}`,
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.18, y),
			UDim2.fromScale(0.78, 0.15),
			goalsBox,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
		)
		table.insert(rules, rule)
	end

	-- 3-star Egg bonus micro-banner along bottom of GoalsBox (shown until 3-starred)
	local eggHint = frame(
		"EggHint",
		Color3.fromRGB(48, 36, 12),
		UDim2.fromScale(0.04, 0.84),
		UDim2.fromScale(0.92, 0.13),
		goalsBox,
		8
	)
	SuperheroTheme.corner(eggHint, 2)
	SuperheroTheme.stroke(eggHint, COLORS.Gold, 1)
	local eggIcon = SuperheroTheme.icon(
		"Egg",
		UiIcons.Pets.EggIcon,
		UDim2.fromScale(0.04, 0.5),
		UDim2.fromScale(0.14, 0.9),
		eggHint
	)
	eggIcon.AnchorPoint = Vector2.new(0, 0.5)
	eggIcon.ZIndex = 9
	SuperheroTheme.text(
		"Text",
		"3-STAR BONUS: +1 EGG",
		COLORS.GoldLight,
		UDim2.fromScale(0.18, 0.05),
		UDim2.fromScale(0.79, 0.90),
		eggHint,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 9 }
	)

	local fight = SuperheroTheme.arcadeButton({
		name = "Fight",
		text = "FIGHT!",
		position = UDim2.fromScale(0.04, 0.64),
		size = UDim2.fromScale(0.92, 0.315),
		parent = actionCard,
		palette = FIGHT_PALETTE,
		icon = UiIcons.Lock,
		zIndex = 8,
	})
	setButtonIconVisible(fight, false)
	fight.root.Activated:Connect(onFight)

	-- SKIP (a cleared stage, Skip Fight pass) or BEAT (an open one not cleared yet, Infinity Gems)
	-- beside FIGHT, which narrows while it shows (refreshDetails).
	local instant = SuperheroTheme.arcadeButton({
		name = "Instant",
		text = "SKIP",
		position = UDim2.fromScale(0.56, 0.64),
		size = UDim2.fromScale(0.4, 0.315),
		parent = actionCard,
		palette = INSTANT_PALETTE,
		icon = UiIcons.InfinityGem,
		zIndex = 8,
	})
	instant.root.Visible = false
	instant.root.Activated:Connect(onInstant)

	return {
		stageCode = stageCode,
		stageCodeText = stageCodeText,
		title = title,
		kindBadge = kindBadge,
		kindText = kindText,
		levelText = levelText,
		powerBox = powerBox,
		powerStroke = powerStroke,
		power = power,
		powerStatus = powerStatus,
		enemySlots = enemySlots,
		enemiesUnknown = enemiesUnknown,
		firstClearBadge = firstClearBadge,
		firstClearText = firstClearText,
		winRewardsRow = winRewardsRow,
		dropLines = dropLines,
		gearFrames = gearFrames,
		gearIcons = gearIcons,
		gearIds = {},
		rules = rules,
		ruleStars = ruleStars,
		best = best,
		eggHint = eggHint,
		fight = fight,
		instant = instant,
	}
end

local function buildResult(menuLayer: Frame): Result
	local shade = Instance.new("TextButton")
	shade.Name = "StoryResult"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.38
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
	holder.Size = UDim2.fromScale(0.72 / 3, 0.88 / 3)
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
		bodyTop = Color3.fromRGB(24, 34, 68),
		bodyBottom = Color3.fromRGB(11, 17, 36),
		rimPixels = 4,
		rivets = true,
		halftone = true,
		zIndex = 21,
	})
	local body = panel.body

	-- Top Victory / Defeat header banner
	local banner = frame("Banner", COLORS.White, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.165), body, 23)
	local bannerGrad = SuperheroTheme.gradient(banner, Color3.fromRGB(48, 66, 126), Color3.fromRGB(20, 30, 62), 90)
	local bannerLine = frame("BannerLine", COLORS.Gold, UDim2.new(0, 0, 1, -2), UDim2.new(1, 0, 0, 2), banner, 24)
	bannerLine.BackgroundTransparency = 0.25

	local title = SuperheroTheme.text(
		"Title",
		"STAGE CLEAR!",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.08),
		UDim2.fromScale(0.9, 0.58),
		banner,
		{ strokeThickness = 3, zIndex = 25 }
	)

	local subtitlePill =
		frame("SubtitlePill", COLORS.Inset, UDim2.fromScale(0.5, 0.70), UDim2.fromScale(0.56, 0.24), banner, 24)
	subtitlePill.AnchorPoint = Vector2.new(0.5, 0)
	SuperheroTheme.corner(subtitlePill, 3)
	local subtitleStroke = SuperheroTheme.stroke(subtitlePill, COLORS.Emerald, 1.3)
	local subtitle = SuperheroTheme.text(
		"Subtitle",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.04, 0.08),
		UDim2.fromScale(0.92, 0.84),
		subtitlePill,
		{ strokeThickness = 1.4, zIndex = 25 }
	)

	-- Stars showcase strip
	local starHolder = Instance.new("Frame")
	starHolder.Name = "Stars"
	starHolder.BackgroundTransparency = 1
	starHolder.Position = UDim2.fromScale(0.045, 0.195)
	starHolder.Size = UDim2.fromScale(0.32, 0.132)
	starHolder.ZIndex = 24
	starHolder.Parent = body
	local stars = starRow("Row", starHolder, 3, 24, 0.06)

	local newBest = frame("NewBest", COLORS.White, UDim2.fromScale(0.09, 0.338), UDim2.fromScale(0.23, 0.054), body, 25)
	SuperheroTheme.corner(newBest, 3)
	SuperheroTheme.gradient(newBest, COLORS.GoldLight, COLORS.Amber, 90)
	SuperheroTheme.stroke(newBest, COLORS.Ink, 1.6)
	SuperheroTheme.text(
		"Text",
		"NEW BEST!",
		COLORS.Ink,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		newBest,
		{ strokeThickness = 0, zIndex = 26 }
	)

	-- Recessed Star Checklist Card
	local checklist =
		frame("Checklist", COLORS.Inset, UDim2.fromScale(0.395, 0.194), UDim2.fromScale(0.56, 0.196), body, 23)
	SuperheroTheme.corner(checklist, 4)
	SuperheroTheme.stroke(checklist, COLORS.SteelDeep, 1.5)

	local checks: { ImageLabel } = {}
	local crosses: { Frame } = {}
	local lines: { TextLabel } = {}
	for index = 1, 3 do
		local y = 0.08 + (index - 1) * 0.30
		local check = SuperheroTheme.icon(
			`Check{index}`,
			UiIcons.Check,
			UDim2.fromScale(0.06, y),
			UDim2.fromScale(0.075, 0.24),
			checklist
		)
		check.ZIndex = 25

		local crossBox = frame(
			`Cross{index}`,
			COLORS.CrimsonDeep,
			UDim2.fromScale(0.06, y + 0.01),
			UDim2.fromScale(0.055, 0.22),
			checklist,
			25
		)
		SuperheroTheme.corner(crossBox, 3)
		SuperheroTheme.stroke(crossBox, COLORS.CrimsonLight, 1.2)
		local crossAspect = Instance.new("UIAspectRatioConstraint")
		crossAspect.AspectRatio = 1
		crossAspect.Parent = crossBox
		SuperheroTheme.text(
			"X",
			"X",
			COLORS.CrimsonLight,
			UDim2.fromScale(0.1, 0.08),
			UDim2.fromScale(0.8, 0.84),
			crossBox,
			{ strokeThickness = 1.2, zIndex = 26 }
		)

		local line = SuperheroTheme.text(
			`Line{index}`,
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.15, y),
			UDim2.fromScale(0.80, 0.24),
			checklist,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 25 }
		)
		table.insert(checks, check)
		table.insert(crosses, crossBox)
		table.insert(lines, line)
	end

	-- Rewards section
	local rewardsLabel = SuperheroTheme.text(
		"RewardsTitle",
		"REWARDS EARNED",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.399),
		UDim2.fromScale(0.9, 0.046),
		body,
		{ strokeThickness = 1.2, zIndex = 24 }
	)

	local function chipRow(name: string, y: number, h: number, parent: Instance): Frame
		local strip = Instance.new("Frame")
		strip.Name = name
		strip.BackgroundTransparency = 1
		strip.Position = UDim2.fromScale(0.04, y)
		strip.Size = UDim2.fromScale(0.92, h)
		strip.ZIndex = 24
		strip.Parent = parent
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(REWARD_GAP, 0)
		list.Parent = strip
		return strip
	end

	local rewards = chipRow("Rewards", 0.452, 0.097, body)

	-- Gear Drops section (framed tray)
	local dropsSection =
		frame("DropsSection", COLORS.Inset, UDim2.fromScale(0.05, 0.568), UDim2.fromScale(0.90, 0.103), body, 23)
	SuperheroTheme.corner(dropsSection, 4)
	SuperheroTheme.stroke(dropsSection, COLORS.SteelDeep, 1.4)
	SuperheroTheme.text(
		"DropsLabel",
		"VIEW LOOT  >",
		COLORS.Muted,
		UDim2.fromScale(0.025, 0.06),
		UDim2.fromScale(0.24, 0.88),
		dropsSection,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 24 }
	)
	local drops = Instance.new("Frame")
	drops.Name = "Drops"
	drops.BackgroundTransparency = 1
	drops.Position = UDim2.fromScale(0.26, 0.08)
	drops.Size = UDim2.fromScale(0.72, 0.84)
	drops.ZIndex = 24
	drops.Parent = dropsSection
	local dropsList = Instance.new("UIListLayout")
	dropsList.FillDirection = Enum.FillDirection.Horizontal
	dropsList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	dropsList.VerticalAlignment = Enum.VerticalAlignment.Center
	dropsList.SortOrder = Enum.SortOrder.LayoutOrder
	dropsList.Padding = UDim.new(0.015, 0)
	dropsList.Parent = drops

	local note = SuperheroTheme.text(
		"Note",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.676),
		UDim2.fromScale(0.92, 0.052),
		body,
		{ strokeThickness = 1.3, zIndex = 24 }
	)

	-- Auto-centered Action Footer Bar (handles 3 or 4 buttons symmetrically!)
	local buttonRow = Instance.new("Frame")
	buttonRow.Name = "Actions"
	buttonRow.BackgroundTransparency = 1
	buttonRow.Position = UDim2.fromScale(0.035, 0.862)
	buttonRow.Size = UDim2.fromScale(0.93, 0.115)
	buttonRow.ZIndex = 25
	buttonRow.Parent = body
	local buttonList = Instance.new("UIListLayout")
	buttonList.FillDirection = Enum.FillDirection.Horizontal
	buttonList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	buttonList.VerticalAlignment = Enum.VerticalAlignment.Center
	buttonList.SortOrder = Enum.SortOrder.LayoutOrder
	buttonList.Padding = UDim.new(0.022, 0)
	buttonList.Parent = buttonRow

	local function actionBtn(
		name: string,
		label: string,
		order: number,
		palette: ButtonPalette
	): SuperheroTheme.ArcadeButton
		local made = SuperheroTheme.arcadeButton({
			name = name,
			text = label,
			position = UDim2.new(),
			size = UDim2.fromScale(0.23, 1),
			parent = buttonRow,
			palette = palette,
			zIndex = 25,
		})
		made.root.LayoutOrder = order
		return made
	end
	local infinite = actionBtn("Infinite", "LEAVE", 1, SuperheroTheme.PALETTES.Leave)
	local edit = actionBtn("Edit", "EDIT TEAM", 3, CHOICE_PALETTE)
	local auto =
		ResultKit.button(body, "Auto", "AUTO OFF", 0.038, 0.742, 0.29, 0.098, SuperheroTheme.BUTTONS.Slate, nil)
	local loss = ResultKit.button(body, "OnLoss", "LOSS • STAY", 0.347, 0.742, 0.305, 0.098, CHOICE_PALETTE, nil)
	local stop = ResultKit.button(body, "Stop", "STOP", 0.67, 0.742, 0.29, 0.098, SuperheroTheme.BUTTONS.Red, nil)
	local inspect = MenuKit.blankButton("Inspect", COLORS.Ink, UDim2.new(), UDim2.fromScale(1, 1), dropsSection)
	inspect.BackgroundTransparency = 1
	inspect.ZIndex = 29
	local map = actionBtn("Map", "MAP", 2, MAP_PALETTE)
	local replay = actionBtn("Replay", "REPLAY", 4, PLAY_PALETTE)
	local nextStage = actionBtn("Next", "NEXT STAGE", 5, PLAY_PALETTE)

	return {
		shade = shade,
		scale = scale,
		panel = panel,
		banner = banner,
		bannerGrad = bannerGrad,
		title = title,
		subtitlePill = subtitlePill,
		subtitleStroke = subtitleStroke,
		subtitle = subtitle,
		stars = stars,
		newBest = newBest,
		checks = checks,
		crosses = crosses,
		lines = lines,
		rewardsLabel = rewardsLabel,
		rewards = rewards,
		dropsSection = dropsSection,
		drops = drops,
		note = note,
		buttonRow = buttonRow,
		infinite = infinite,
		map = map,
		replay = replay,
		nextStage = nextStage,
		shown = nil,
		nextKey = nil,
		edit = edit,
		stop = stop,
		auto = auto,
		loss = loss,
		inspect = inspect,
		timer = 0,
		autoMode = "Off",
		exitOnLoss = false,
		bagFull = false,
		version = 0,
		up = false,
		held = false,
	}
end

------------------------------------------------------------------------------------------------
-- Showing / Refreshing
------------------------------------------------------------------------------------------------

local function refreshDifficulty(menu: StoryMenu)
	local progress = progressOf(menu)
	for rank, difficulty in StoryConfig.DIFFICULTIES do
		local button = menu.difficultyButtons[difficulty]
		local open = StoryRules.difficultyOpen(progress, difficulty, menu.act, menu.chapter)
		local chosen = difficulty == menu.difficulty
		button.setPalette(SuperheroTheme.difficultyButton(rank, chosen, open))
		setButtonIconVisible(button, not open)
	end

	-- 1x, 2x and 3x in every act (owner, 2026-12-29). From act 2 on only the material is that much more
	-- than on Normal and the rest climbs slower, so it's "up to".
	local times = StoryConfig.RULES[menu.difficulty].rewardScale
	local color = StoryMenu.difficultyColor(menu.difficulty)
	menu.diffPillText.Text = if menu.act > 1 and times > 1 then `UP TO {times}X REWARDS` else `{times}X REWARDS`
	menu.diffPillText.TextColor3 = color
	menu.diffPillStroke.Color = color
end

local function refreshChapters(menu: StoryMenu)
	local progress = progressOf(menu)
	local act = StoryDefinitions.ACTS[menu.act]
	for index, card in menu.chapterCards do
		local chapter = act.chapters[index]
		card.root.Visible = chapter ~= nil
		if chapter == nil then
			continue
		end
		local have, max = StoryRules.chapterStars(progress, menu.difficulty, menu.act, chapter)
		local playable = chapter.playable
		local firstKey = StoryDefinitions.key(menu.act, chapter.number, 1)
		local chapterUnlocked = playable and StoryRules.unlocked(progress, menu.difficulty, firstKey)
		local chapterDone = playable and StoryRules.chapterCleared(progress, menu.difficulty, menu.act, chapter.number)
		local selected = index == menu.chapter

		card.name.Text = if playable then chapter.name else "???"
		card.name.TextColor3 = if selected
			then COLORS.GoldLight
			elseif chapterUnlocked then COLORS.White
			else COLORS.Muted

		card.stars.Text = `{have}/{max}`
		card.stars.TextColor3 = if have >= max and max > 0 then COLORS.GoldLight else COLORS.OffWhite
		card.stars.Visible = chapterUnlocked
		card.starIcon.Visible = chapterUnlocked
		card.lock.Visible = not chapterUnlocked
		card.starPillStroke.Color = if have >= max and max > 0
			then COLORS.Gold
			elseif selected then COLORS.GoldDeep
			else COLORS.SteelDeep

		-- Left number badge & card gradient reflect state: Selected, Cleared, Open, Locked
		if selected then
			card.grad.Color = ColorSequence.new(Color3.fromRGB(54, 72, 132), Color3.fromRGB(24, 34, 72))
			card.stroke.Color = COLORS.GoldLight
			card.stroke.Thickness = 2.5
			card.accentBar.BackgroundColor3 = COLORS.Gold
			card.badgeGrad.Color = ColorSequence.new(COLORS.Gold, COLORS.AmberDeep)
			card.badgeText.TextColor3 = COLORS.White
		elseif chapterDone then
			card.grad.Color = ColorSequence.new(Color3.fromRGB(28, 62, 74), Color3.fromRGB(15, 32, 46))
			card.stroke.Color = COLORS.EmeraldDeep
			card.stroke.Thickness = 1.6
			card.accentBar.BackgroundColor3 = COLORS.Emerald
			card.badgeGrad.Color = ColorSequence.new(COLORS.EmeraldLight, COLORS.EmeraldDeep)
			card.badgeText.TextColor3 = COLORS.White
		elseif chapterUnlocked then
			card.grad.Color = ColorSequence.new(Color3.fromRGB(36, 50, 92), Color3.fromRGB(17, 25, 50))
			card.stroke.Color = COLORS.SteelDeep
			card.stroke.Thickness = 1.6
			card.accentBar.BackgroundColor3 = COLORS.Cobalt
			card.badgeGrad.Color = ColorSequence.new(COLORS.CobaltLight, COLORS.CobaltDeep)
			card.badgeText.TextColor3 = COLORS.White
		else
			card.grad.Color = ColorSequence.new(Color3.fromRGB(24, 30, 52), Color3.fromRGB(14, 18, 34))
			card.stroke.Color = COLORS.Ink
			card.stroke.Thickness = 1.5
			card.accentBar.BackgroundColor3 = COLORS.SlateDeep
			card.badgeGrad.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
			card.badgeText.TextColor3 = COLORS.Muted
		end

		local ratio = if max > 0 then math.clamp(have / max, 0, 1) else 0
		card.progressFill.Size = UDim2.fromScale(ratio, 1)
		card.progressFill.BackgroundColor3 = if ratio >= 1 then COLORS.GoldLight else COLORS.Emerald
		card.progressTrack.Visible = chapterUnlocked
	end

	-- The act: its stars on this difficulty, or that it's still locked.
	local dossier = menu.dossier
	local open = StoryRules.actOpen(progress, act.number)
	local total, most = StoryRules.actStars(progress, menu.difficulty, act.number)
	local diffColor = StoryMenu.difficultyColor(menu.difficulty)
	dossier.title.Text = act.name
	dossier.title.TextColor3 = if open then COLORS.GoldLight else COLORS.Muted
	dossier.number.Text = `ACT {act.number}`
	dossier.icon.Image = if open then UiIcons.Star else UiIcons.Lock
	dossier.stars.Text = if open then `{total}/{most}` else "LOCKED"
	dossier.stars.TextColor3 = if open then diffColor else COLORS.CrimsonLight
	dossier.track.Visible = open
	local actRatio = if most > 0 then math.clamp(total / most, 0, 1) else 0
	dossier.fill.Size = UDim2.fromScale(actRatio, 1)
	dossier.fillGrad.Color = ColorSequence.new(diffColor, diffColor:Lerp(COLORS.Ink, 0.35))
end

-- Draws a clean comic-styled route connector between two normalized stage positions using
-- evenly-spaced oriented energy dashes (dark ink casing + bright inner core).
local function buildRouteConnector(parent: Frame, from: Vector2, to: Vector2, walked: boolean)
	local count = 6
	local diff = to - from
	-- Approximate aspect ratio of the map stage area (~2.15 wide : 1 tall) so dash rotation aligns cleanly.
	local angle = math.deg(math.atan2(diff.Y, diff.X * 2.15))
	for step = 1, count do
		local t = step / (count + 1)
		local at = from:Lerp(to, t)
		local dash = frame(
			"RouteDash",
			if walked then COLORS.GoldLight else COLORS.SteelLight,
			UDim2.fromScale(at.X, at.Y),
			UDim2.fromOffset(if walked then 12 else 9, if walked then 5 else 4),
			parent,
			8
		)
		dash.AnchorPoint = Vector2.new(0.5, 0.5)
		dash.Rotation = angle
		dash.BackgroundTransparency = if walked then 0 else 0.25
		SuperheroTheme.corner(dash, 2)
		SuperheroTheme.stroke(dash, COLORS.Ink, 1.5)
	end
end

-- Shows a chapter on the map (`pick` picks a stage on it).
local function refreshMap(menu: StoryMenu, pick: (key: string) -> ())
	local map = menu.map
	local chapter = chapterOf(menu, menu.chapter)
	local progress = progressOf(menu)
	local _, selectedChapter, selectedStage = StoryDefinitions.find(menu.selected)
	local background = StoryDefinitions.background(chapter, if selectedChapter == chapter then selectedStage else nil)
	local picture = if background then SpriteSheets.backgrounds[background] else nil
	map.image.Image = (picture or SpriteSheets.backgrounds.NewYork).image
	map.chapterBadge.Text = string.format("CH %02d", chapter.number)
	map.title.Text = if chapter.playable then chapter.name else "???"

	-- The zone pill shows when the chapter switches arenas for this stage.
	local zoneName = if background and background ~= chapter.background then ZONE_NAMES[background] else nil
	map.zonePill.Visible = zoneName ~= nil
	if zoneName then
		map.zoneText.Text = zoneName
	end

	local have, max = StoryRules.chapterStars(progress, menu.difficulty, menu.act, chapter)
	map.stars.Text = `{have}/{max}`
	map.starFill.Size = UDim2.fromScale(if max > 0 then math.clamp(have / max, 0, 1) else 0, 1)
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

	local positions: { Vector2 } = {}
	for index in chapter.stages do
		positions[index] = mapNodePosition(chapter, index)
	end

	-- Route connectors between stages
	for index = 1, #chapter.stages - 1 do
		local key = StoryDefinitions.key(menu.act, chapter.number, index)
		local walked = StoryRules.cleared(progress, menu.difficulty, key)
		buildRouteConnector(map.pieces, positions[index], positions[index + 1], walked)
	end

	local dense = #chapter.stages >= 6
	for index, stage in chapter.stages do
		local key = StoryDefinitions.key(menu.act, chapter.number, index)
		local open = chapter.playable and StoryRules.unlocked(progress, menu.difficulty, key)
		local best = StoryRules.best(progress, menu.difficulty, key)
		local cleared = best > 0
		local isBoss = stage.kind == "Boss"
		local isElite = stage.kind == "Elite"
		local selected = key == menu.selected
		local pos = positions[index]

		local nodeSize = if isBoss
			then (if dense then 0.25 else 0.28)
			elseif isElite then (if dense then 0.22 else 0.24)
			else (if dense then 0.19 else 0.21)

		-- Outer clickable node container (using crisp chamfered square comic medallion — NO UICorner 0.5 stroke artifacts!)
		local node = Instance.new("TextButton")
		node.Name = `Stage{index}`
		node.Text = ""
		node.AutoButtonColor = false
		node.AnchorPoint = Vector2.new(0.5, 0.5)
		node.Position = UDim2.fromScale(pos.X, pos.Y)
		node.Size = UDim2.fromScale(nodeSize, nodeSize)
		node.BackgroundTransparency = 1
		node.ZIndex = if selected then 12 else 10
		node.Parent = map.pieces
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = node

		local nodeScale = Instance.new("UIScale")
		nodeScale.Scale = if selected then 1.08 else 1
		nodeScale.Parent = node

		-- Drop shadow under medallion
		local shadow = frame("Shadow", COLORS.Ink, UDim2.fromOffset(3, 4), UDim2.fromScale(1, 1), node, 1)
		shadow.BackgroundTransparency = 0.35
		SuperheroTheme.corner(shadow, 6)

		-- Selected glowing outer ring (hollow outline so the medallion stays sharp)
		if selected then
			local halo =
				frame("SelectedHalo", COLORS.GoldLight, UDim2.fromOffset(-4, -4), UDim2.new(1, 8, 1, 8), node, 1)
			halo.BackgroundTransparency = 1
			SuperheroTheme.corner(halo, 7)
			local haloStroke = SuperheroTheme.stroke(halo, COLORS.GoldLight, 3)
			local pulse = TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(haloStroke, pulse, { Transparency = 0.6 }):Play()
		end

		-- Metallic outer bevel rim
		local rimTop: Color3, rimBottom: Color3
		if selected then
			rimTop, rimBottom = COLORS.GoldLight, COLORS.Amber
		elseif isBoss then
			rimTop, rimBottom = COLORS.CrimsonLight, COLORS.CrimsonDeep
		elseif isElite then
			rimTop, rimBottom = COLORS.PurpleLight, COLORS.PurpleDeep
		elseif cleared then
			rimTop, rimBottom = COLORS.GoldLight, COLORS.GoldDeep
		elseif open then
			rimTop, rimBottom = COLORS.CyanLight, COLORS.CyanDeep
		else
			rimTop, rimBottom = COLORS.SlateLight, COLORS.SlateDeep
		end

		local rim = frame("Rim", COLORS.White, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), node, 2)
		SuperheroTheme.corner(rim, 6)
		SuperheroTheme.gradient(rim, rimTop, rimBottom, 90)
		SuperheroTheme.stroke(rim, COLORS.Ink, 2)

		local villainRevealed = stageEverCleared(progress, key)

		-- Inner recessed plate (richer crimson/violet backdrop behind undefeated black silhouettes so they pop)
		local plateTop: Color3, plateBottom: Color3
		if isBoss then
			if villainRevealed then
				plateTop, plateBottom = Color3.fromRGB(92, 22, 36), Color3.fromRGB(24, 10, 18)
			else
				plateTop, plateBottom = Color3.fromRGB(132, 32, 50), Color3.fromRGB(58, 14, 26)
			end
		elseif isElite then
			if villainRevealed then
				plateTop, plateBottom = Color3.fromRGB(68, 30, 118), Color3.fromRGB(20, 12, 36)
			else
				plateTop, plateBottom = Color3.fromRGB(102, 46, 168), Color3.fromRGB(46, 20, 82)
			end
		elseif cleared then
			plateTop, plateBottom = Color3.fromRGB(64, 54, 22), Color3.fromRGB(28, 22, 10)
		elseif open then
			plateTop, plateBottom = Color3.fromRGB(22, 68, 118), Color3.fromRGB(12, 32, 64)
		else
			plateTop, plateBottom = Color3.fromRGB(32, 38, 56), Color3.fromRGB(16, 20, 32)
		end

		local plate = frame("Plate", COLORS.White, UDim2.fromOffset(3, 3), UDim2.new(1, -6, 1, -6), rim, 3)
		plate.ClipsDescendants = true
		SuperheroTheme.corner(plate, 4)
		SuperheroTheme.gradient(plate, plateTop, plateBottom, 90)
		SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

		-- Top pixel gleam
		local gleam = frame("Gleam", COLORS.White, UDim2.fromScale(0, 0), UDim2.new(1, 0, 0, 2), plate, 4)
		gleam.BackgroundTransparency = 0.78

		local villainId = if isBoss or isElite then featuredVillain(stage) else nil
		local villainArt = if villainId then SpriteSheets.enemies[villainId] else nil

		if villainArt then
			-- Show the featured Boss/Elite portrait in full color once beaten, or as a black silhouette before!
			local portrait = Instance.new("ImageLabel")
			portrait.Name = "Portrait"
			portrait.BackgroundTransparency = 1
			portrait.Image = villainArt.icon.image
			portrait.ScaleType = Enum.ScaleType.Fit
			portrait.ResampleMode = Enum.ResamplerMode.Pixelated
			portrait.Position = UDim2.fromScale(0.08, 0.04)
			portrait.Size = UDim2.fromScale(0.84, 0.66)
			portrait.ImageColor3 = if villainRevealed then COLORS.White else Color3.new(0, 0, 0)
			portrait.ZIndex = 5
			portrait.Parent = plate

			-- Clean dark bottom strip for stage number ("1-3", "9-7") — never overlapped!
			local strip = frame("NumStrip", COLORS.Ink, UDim2.fromScale(0, 0.68), UDim2.fromScale(1, 0.32), plate, 6)
			strip.BackgroundTransparency = 0.12
			SuperheroTheme.text(
				"Label",
				StoryDefinitions.label(key),
				if open then COLORS.White else COLORS.Muted,
				UDim2.fromScale(0.06, 0.06),
				UDim2.fromScale(0.88, 0.88),
				strip,
				{ strokeThickness = 1.5, zIndex = 7 }
			)
		elseif isBoss then
			local skull = SuperheroTheme.icon(
				"BossIcon",
				UiIcons.Boss,
				UDim2.fromScale(0.5, 0.36),
				UDim2.fromScale(0.46, 0.46),
				plate
			)
			skull.AnchorPoint = Vector2.new(0.5, 0.5)
			skull.ZIndex = 5
			local strip = frame("NumStrip", COLORS.Ink, UDim2.fromScale(0, 0.66), UDim2.fromScale(1, 0.34), plate, 6)
			strip.BackgroundTransparency = 0.15
			SuperheroTheme.text(
				"Label",
				StoryDefinitions.label(key),
				if open then COLORS.White else COLORS.Muted,
				UDim2.fromScale(0.06, 0.06),
				UDim2.fromScale(0.88, 0.88),
				strip,
				{ strokeThickness = 1.5, zIndex = 7 }
			)
		else
			-- Goon stage: clean bold centered stage code, nearly edge to edge: "2-10-1" is long
			SuperheroTheme.text(
				"Label",
				StoryDefinitions.label(key),
				if cleared then COLORS.GoldLight elseif open then COLORS.White else COLORS.Muted,
				UDim2.fromScale(0.01, 0.18),
				UDim2.fromScale(0.98, 0.64),
				plate,
				{ strokeThickness = 1.5, zIndex = 6 }
			)
		end

		-- Corner Lock badge (tucked neatly at top-right corner so stage number & portrait stay readable!)
		if not open then
			local lockBadge =
				frame("LockBadge", COLORS.Ink, UDim2.fromScale(0.72, -0.10), UDim2.fromScale(0.40, 0.40), node, 13)
			SuperheroTheme.corner(lockBadge, 4)
			SuperheroTheme.stroke(lockBadge, COLORS.SlateLight, 1.4)
			local lockIcon = SuperheroTheme.icon(
				"Lock",
				UiIcons.Lock,
				UDim2.fromScale(0.5, 0.5),
				UDim2.fromScale(0.76, 0.76),
				lockBadge
			)
			lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
			lockIcon.ZIndex = 14
		elseif cleared then
			-- Crisp green checkmark corner pip for cleared stages
			local checkBadge = frame(
				"ClearPip",
				COLORS.EmeraldDeep,
				UDim2.fromScale(0.74, -0.10),
				UDim2.fromScale(0.36, 0.36),
				node,
				13
			)
			SuperheroTheme.corner(checkBadge, 4)
			SuperheroTheme.stroke(checkBadge, COLORS.EmeraldLight, 1.4)
			local checkIcon = SuperheroTheme.icon(
				"Check",
				UiIcons.Check,
				UDim2.fromScale(0.5, 0.5),
				UDim2.fromScale(0.78, 0.78),
				checkBadge
			)
			checkIcon.AnchorPoint = Vector2.new(0.5, 0.5)
			checkIcon.ZIndex = 14
		end

		node.MouseEnter:Connect(function()
			SoundPlayer.play("ui_hover")
			TweenService
				:Create(
					nodeScale,
					TweenInfo.new(0.1, Enum.EasingStyle.Quad),
					{ Scale = if selected then 1.13 else 1.07 }
				)
				:Play()
		end)
		node.MouseLeave:Connect(function()
			TweenService
				:Create(nodeScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = if selected then 1.08 else 1 })
				:Play()
		end)
		node.Activated:Connect(function()
			pick(key)
		end)

		-- Dark-ink 3-star pill directly below node (high contrast on every map!)
		local starPillW = if dense then 0.095 else 0.115
		local starPill = frame(
			`Stars{index}`,
			COLORS.Ink,
			UDim2.fromScale(pos.X, pos.Y + nodeSize / 2 + 0.025),
			UDim2.fromScale(starPillW, 0.088),
			map.pieces,
			11
		)
		starPill.AnchorPoint = Vector2.new(0.5, 0)
		starPill.BackgroundTransparency = 0.18
		SuperheroTheme.corner(starPill, 3)
		SuperheroTheme.stroke(starPill, if best == 3 then COLORS.Gold else COLORS.SteelDeep, 1.2)
		local starInner = Instance.new("Frame")
		starInner.Name = "Inner"
		starInner.BackgroundTransparency = 1
		starInner.Position = UDim2.fromScale(0.08, 0.1)
		starInner.Size = UDim2.fromScale(0.84, 0.8)
		starInner.ZIndex = 12
		starInner.Parent = starPill
		lightStars(starRow("Row", starInner, 3, 12, 0.05), best)

		-- BOSS / ELITE and NEXT tags cleanly above the node
		local tagY = pos.Y - nodeSize / 2 - 0.025
		if isBoss or isElite then
			local tagBox = frame(
				"KindTag",
				COLORS.White,
				UDim2.fromScale(pos.X, tagY),
				UDim2.fromScale(if dense then 0.092 else 0.105, 0.078),
				map.pieces,
				13
			)
			tagBox.AnchorPoint = Vector2.new(0.5, 1)
			SuperheroTheme.corner(tagBox, 3)
			SuperheroTheme.gradient(
				tagBox,
				if isBoss then COLORS.CrimsonLight else COLORS.PurpleLight,
				if isBoss then COLORS.CrimsonDeep else COLORS.PurpleDeep,
				90
			)
			SuperheroTheme.stroke(tagBox, COLORS.Ink, 1.5)
			SuperheroTheme.text(
				"Text",
				if isBoss then "BOSS" else "ELITE",
				COLORS.White,
				UDim2.fromScale(0.06, 0.08),
				UDim2.fromScale(0.88, 0.84),
				tagBox,
				{ strokeThickness = 1.4, zIndex = 14 }
			)
			tagY -= 0.088
		end

		if key == nextKey then
			local marker = frame(
				"Next",
				COLORS.White,
				UDim2.fromScale(pos.X, tagY),
				UDim2.fromScale(if dense then 0.092 else 0.105, 0.082),
				map.pieces,
				14
			)
			marker.AnchorPoint = Vector2.new(0.5, 1)
			SuperheroTheme.corner(marker, 3)
			SuperheroTheme.gradient(marker, COLORS.GoldLight, COLORS.Amber, 90)
			SuperheroTheme.stroke(marker, COLORS.Ink, 1.6)
			SuperheroTheme.text(
				"Text",
				"NEXT",
				COLORS.Ink,
				UDim2.fromScale(0.06, 0.1),
				UDim2.fromScale(0.88, 0.8),
				marker,
				{ strokeThickness = 0, zIndex = 15 }
			)
			local bob = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(marker, bob, { Position = UDim2.fromScale(pos.X, tagY - 0.032) }):Play()
		end
	end
end

-- Creates one compact icon + count reward pill inside the Stage Briefing's WIN REWARDS row.
local function addWinRewardChip(
	parent: Frame,
	order: number,
	icon: string?,
	text: string,
	textColor: Color3,
	rimColor: Color3,
	widthShare: number
)
	local chip =
		frame(`WinReward{order}`, Color3.fromRGB(16, 24, 48), UDim2.new(), UDim2.fromScale(widthShare, 0.92), parent, 8)
	chip.LayoutOrder = order
	SuperheroTheme.corner(chip, 3)
	SuperheroTheme.stroke(chip, rimColor, 1.5)

	if icon then
		local img = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.06, 0.5), UDim2.fromScale(0.38, 0.78), chip)
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.ZIndex = 9
		SuperheroTheme.text(
			"Text",
			text,
			textColor,
			UDim2.fromScale(0.42, 0.12),
			UDim2.fromScale(0.54, 0.76),
			chip,
			{ align = Enum.TextXAlignment.Center, strokeThickness = 1.3, zIndex = 9 }
		)
	else
		SuperheroTheme.text(
			"Text",
			text,
			textColor,
			UDim2.fromScale(0.06, 0.12),
			UDim2.fromScale(0.88, 0.76),
			chip,
			{ align = Enum.TextXAlignment.Center, strokeThickness = 1.3, zIndex = 9 }
		)
	end
end

type RewardSpec = { icon: string?, text: string, textColor: Color3, rimColor: Color3, weight: number }

-- The chips for what a win pays (`pay`, StoryRules.winPay), the gems with VIP and 2x GEMS counted as
-- the win pays them (StoryProgress.finish).
local function winRewardSpecs(
	view: PlayerView?,
	act: number,
	chapterNumber: number,
	pay: StoryRules.WinPay
): { RewardSpec }
	local rewardSpecs: { RewardSpec } = {
		{
			icon = UiIcons.Gem,
			text = `+{Passes.gems(view, pay.gems)}`,
			textColor = COLORS.CyanLight,
			rimColor = COLORS.CyanDeep,
			weight = 1.05,
		},
		{
			icon = nil,
			text = `+{Passes.playerXp(view, pay.xp)}\u{00A0}XP`,
			textColor = COLORS.EmeraldLight,
			rimColor = COLORS.EmeraldDeep,
			weight = 1.45,
		},
	}
	if pay.smallScrolls > 0 then
		table.insert(rewardSpecs, {
			icon = UiIcons.Scrolls.small,
			text = `+{pay.smallScrolls}`,
			textColor = COLORS.OffWhite,
			rimColor = COLORS.Steel,
			weight = 0.9,
		})
	end
	if pay.mediumScrolls > 0 then
		table.insert(rewardSpecs, {
			icon = UiIcons.Scrolls.medium,
			text = `+{pay.mediumScrolls}`,
			textColor = COLORS.CobaltLight,
			rimColor = COLORS.Cobalt,
			weight = 0.9,
		})
	end
	local material = GearMaterials.forChapter(act, chapterNumber)
	if material and pay.materials > 0 then
		table.insert(rewardSpecs, {
			icon = UiIcons.Materials[material.id],
			text = `+{pay.materials}`,
			textColor = material.color,
			rimColor = material.color,
			weight = 0.95,
		})
	end
	if pay.ore > 0 then
		table.insert(rewardSpecs, {
			icon = UiIcons.Ore,
			text = `+{Passes.ore(view, pay.ore)}`,
			textColor = COLORS.OffWhite,
			rimColor = COLORS.SteelLight,
			weight = 0.9,
		})
	end
	return rewardSpecs
end

-- Lays `specs` out in `row` (a horizontal UIListLayout), replacing what was there.
local function fillRewardRow(row: Frame, specs: { RewardSpec })
	for _, child in row:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local totalWeight = 0
	for _, spec in specs do
		totalWeight += spec.weight
	end
	local available = 1 - 0.018 * math.max(#specs - 1, 0)
	for order, spec in specs do
		addWinRewardChip(
			row,
			order,
			spec.icon,
			spec.text,
			spec.textColor,
			spec.rimColor,
			available * (spec.weight / totalWeight)
		)
	end
end

-- A horizontal row for reward chips (fillRewardRow / addWinRewardChip).
local function rewardRow(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.Position = position
	row.Size = size
	row.ZIndex = zIndex
	row.Parent = parent
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0.018, 0)
	list.Parent = row
	return row
end

-- The body of BEAT FLOOR's "are you sure" popup: the stage on a framed card at the left, and at the
-- right what the instant win pays (StoryProgress.finish: one star, the win's rewards and first-clear
-- gems, the drops rolled), how many BEAT FLOORs are left today and what the gems come to after.
local function buildBeatConfirm(
	body: Frame,
	act: number,
	key: string,
	difficulty: Difficulty,
	view: PlayerView,
	left: number
)
	local _, chapter, stage = StoryDefinitions.find(key)
	if chapter == nil or stage == nil then
		return
	end
	local cost = ShopConfig.BEAT_FLOOR_COST
	local perDay = ShopConfig.BEAT_FLOOR_PER_DAY
	local accent = StoryMenu.difficultyColor(difficulty)

	-- The stage card.
	local card = frame("StageCard", COLORS.Ink, UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.34, 0.72), body, 21)
	card.ClipsDescendants = true
	local background = StoryDefinitions.background(chapter, stage)
	local picture = if background then SpriteSheets.backgrounds[background] else nil
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.Image = (picture or SpriteSheets.backgrounds.NewYork).image
	art.ScaleType = Enum.ScaleType.Crop
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.Size = UDim2.fromScale(1, 1)
	art.ZIndex = 22
	art.Parent = card
	local scrim = frame("Scrim", COLORS.Ink, UDim2.fromScale(0, 0.38), UDim2.fromScale(1, 0.62), card, 23)
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.25),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	fade.Parent = scrim
	SuperheroTheme.cardBevel(card, UiIcons.Slices.Raid.Gold, 27, 0.45)

	local code = frame("Code", COLORS.Gold, UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.36, 0.12), card, 24)
	SuperheroTheme.corner(code, 2)
	SuperheroTheme.stroke(code, COLORS.Ink, 1.5)
	SuperheroTheme.text(
		"Text",
		StoryDefinitions.label(key),
		COLORS.Ink,
		UDim2.fromScale(0.08, 0.14),
		UDim2.fromScale(0.84, 0.72),
		code,
		{ strokeThickness = 0, zIndex = 25 }
	)
	local kindColor, kindText = COLORS.Cobalt, "GOONS"
	if stage.kind == "Boss" then
		kindColor, kindText = COLORS.Crimson, "BOSS"
	elseif stage.kind == "Elite" then
		kindColor, kindText = COLORS.Purple, "ELITE"
	end
	local kind = frame("Kind", kindColor, UDim2.fromScale(0.95, 0.04), UDim2.fromScale(0.4, 0.12), card, 24)
	kind.AnchorPoint = Vector2.new(1, 0)
	SuperheroTheme.corner(kind, 2)
	SuperheroTheme.stroke(kind, COLORS.Ink, 1.5)
	SuperheroTheme.text(
		"Text",
		kindText,
		COLORS.White,
		UDim2.fromScale(0.08, 0.14),
		UDim2.fromScale(0.84, 0.72),
		kind,
		{ strokeThickness = 1.2, zIndex = 25 }
	)

	local instant = frame("Instant", COLORS.Purple, UDim2.fromScale(0.5, 0.58), UDim2.fromScale(0.78, 0.11), card, 24)
	instant.AnchorPoint = Vector2.new(0.5, 0)
	SuperheroTheme.corner(instant, 2)
	SuperheroTheme.gradient(instant, COLORS.PurpleLight, COLORS.PurpleDeep, 90)
	SuperheroTheme.stroke(instant, COLORS.Ink, 1.5)
	SuperheroTheme.text(
		"Text",
		"INSTANT WIN",
		COLORS.White,
		UDim2.fromScale(0.06, 0.14),
		UDim2.fromScale(0.88, 0.72),
		instant,
		{ strokeThickness = 1.4, zIndex = 25 }
	)
	local title = SuperheroTheme.text(
		"Name",
		string.upper(stage.name),
		COLORS.White,
		UDim2.fromScale(0.05, 0.71),
		UDim2.fromScale(0.9, 0.14),
		card,
		{ strokeThickness = 2, zIndex = 25 }
	)
	title.TextWrapped = true
	SuperheroTheme.text(
		"Difficulty",
		`LV {math.round(StoryRules.level(key, difficulty))}  •  {StoryConfig.RULES[difficulty].name}`,
		accent,
		UDim2.fromScale(0.05, 0.86),
		UDim2.fromScale(0.9, 0.09),
		card,
		{ strokeThickness = 1.4, zIndex = 25 }
	)

	-- What it pays.
	local x, w = 0.4, 0.57
	SuperheroTheme.text(
		"YouGet",
		"YOU GET",
		COLORS.GoldLight,
		UDim2.fromScale(x, 0.03),
		UDim2.fromScale(0.3, 0.07),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 22 }
	)
	local rewards = rewardRow("Rewards", UDim2.fromScale(x, 0.11), UDim2.fromScale(w, 0.13), body, 22)
	fillRewardRow(rewards, winRewardSpecs(view, act, chapter.number, StoryRules.winPay(key, difficulty, true)))

	-- One star, the first-clear gems and the drops: chips whose text takes all the room the icon
	-- leaves (`iconShare` of the width).
	local bonus = Instance.new("Frame")
	bonus.Name = "Bonus"
	bonus.BackgroundTransparency = 1
	bonus.Position = UDim2.fromScale(x, 0.27)
	bonus.Size = UDim2.fromScale(w, 0.13)
	bonus.ZIndex = 22
	bonus.Parent = body
	local function bonusChip(
		name: string,
		at: number,
		width: number,
		image: string,
		text: string,
		textColor: Color3,
		rim: Color3,
		iconShare: number
	): ImageLabel
		local chip =
			frame(name, Color3.fromRGB(16, 24, 48), UDim2.fromScale(at, 0.04), UDim2.fromScale(width, 0.92), bonus, 23)
		SuperheroTheme.corner(chip, 3)
		SuperheroTheme.stroke(chip, rim, 1.5)
		local icon =
			SuperheroTheme.icon("Icon", image, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(iconShare, 0.74), chip)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.ZIndex = 24
		SuperheroTheme.text(
			"Text",
			text,
			textColor,
			UDim2.fromScale(0.07 + iconShare, 0.16),
			UDim2.fromScale(0.88 - iconShare, 0.68),
			chip,
			{ strokeThickness = 1.3, zIndex = 24 }
		)
		return icon
	end
	local firstGems = Passes.gems(view, StoryRules.firstClearGems(key, difficulty))
	local gear = StoryRules.chapterGear(act, chapter.number)
	local rarest = gear[#gear]
	bonusChip("Star", 0, 0.235, UiIcons.Star, "1\u{00A0}STAR", COLORS.GoldLight, COLORS.Gold, 0.3)
	bonusChip(
		"FirstClear",
		0.253,
		if rarest then 0.494 else 0.747,
		UiIcons.Gem,
		`+{firstGems}\u{00A0}1ST\u{00A0}CLEAR`,
		COLORS.GoldLight,
		COLORS.Gold,
		0.15
	)
	if rarest then
		local icon = bonusChip(
			"Drops",
			0.765,
			0.235,
			"",
			"DROPS",
			COLORS.OffWhite,
			COLORS.Rarity[GearDefinitions[rarest].rarity] or COLORS.Steel,
			0.3
		)
		MenuKit.showGear(icon, rarest)
	end

	-- Today's BEAT FLOORs: a pip each, the one this spends blinking.
	local uses = frame("Uses", COLORS.Inset, UDim2.fromScale(x, 0.45), UDim2.fromScale(w, 0.15), body, 22)
	SuperheroTheme.corner(uses, 3)
	SuperheroTheme.stroke(uses, COLORS.Steel, 1.5)
	SuperheroTheme.text(
		"Label",
		"BEATS LEFT TODAY",
		COLORS.OffWhite,
		UDim2.fromScale(0.03, 0.08),
		UDim2.fromScale(0.6, 0.4),
		uses,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 23 }
	)
	SuperheroTheme.text(
		"Count",
		`{left} / {perDay}`,
		COLORS.PurpleLight,
		UDim2.fromScale(0.6, 0.08),
		UDim2.fromScale(0.37, 0.4),
		uses,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 23 }
	)
	local gap = 0.008
	local pipWidth = (0.94 - gap * (perDay - 1)) / perDay
	for index = 1, perDay do
		local lit = index <= left
		local pip = frame(
			`Pip{index}`,
			if lit then COLORS.PurpleLight else COLORS.SlateDeep,
			UDim2.fromScale(0.03 + (index - 1) * (pipWidth + gap), 0.58),
			UDim2.fromScale(pipWidth, 0.26),
			uses,
			23
		)
		SuperheroTheme.corner(pip, 2)
		SuperheroTheme.stroke(pip, COLORS.Ink, 1.2)
		if index == left then
			local blink = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(pip, blink, { BackgroundTransparency = 0.7 }):Play()
		end
	end

	-- The wallet: what they have, and what's left after.
	local wallet = frame("Wallet", COLORS.Inset, UDim2.fromScale(x, 0.63), UDim2.fromScale(w, 0.12), body, 22)
	SuperheroTheme.corner(wallet, 3)
	SuperheroTheme.stroke(wallet, COLORS.Steel, 1.5)
	local gemIcon =
		SuperheroTheme.icon("Gem", UiIcons.InfinityGem, UDim2.fromScale(0.03, 0.5), UDim2.fromScale(0.1, 0.78), wallet)
	gemIcon.AnchorPoint = Vector2.new(0, 0.5)
	gemIcon.ZIndex = 23
	SuperheroTheme.text(
		"Have",
		SuperheroTheme.withCommas(view.infinityGems),
		COLORS.White,
		UDim2.fromScale(0.13, 0.18),
		UDim2.fromScale(0.36, 0.64),
		wallet,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 23 }
	)
	SuperheroTheme.text(
		"AfterLabel",
		"AFTER",
		COLORS.Muted,
		UDim2.fromScale(0.5, 0.28),
		UDim2.fromScale(0.13, 0.44),
		wallet,
		{ strokeThickness = 1.2, zIndex = 23 }
	)
	SuperheroTheme.text(
		"After",
		SuperheroTheme.withCommas(view.infinityGems - cost),
		COLORS.GoldLight,
		UDim2.fromScale(0.64, 0.18),
		UDim2.fromScale(0.33, 0.64),
		wallet,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 23 }
	)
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
	local level = StoryRules.level(key, difficulty)
	local label = StoryDefinitions.label(key)

	-- So its fight can start at once.
	if chapter.playable and menu.modal.shade.Visible then
		AssetLoader.want(BattleArt.stage(key), AssetLoader.NEXT_FIGHT)
	end

	details.stageCodeText.Text = label
	details.title.Text = if chapter.playable then stage.name else "???"

	if stage.kind == "Boss" then
		details.kindBadge.BackgroundColor3 = COLORS.Crimson
		details.kindText.Text = "BOSS STAGE"
	elseif stage.kind == "Elite" then
		details.kindBadge.BackgroundColor3 = COLORS.Purple
		details.kindText.Text = "ELITE STAGE"
	else
		details.kindBadge.BackgroundColor3 = COLORS.Cobalt
		details.kindText.Text = "GOON STAGE"
	end
	details.levelText.Text = `LV {math.round(level)}  •  {StoryConfig.RULES[difficulty].name}`
	details.levelText.TextColor3 = StoryMenu.difficultyColor(difficulty)

	local view = menu.view
	local recommended = StoryRules.recommendedPower(level)
	local yours = teamPower(view)
	details.power.Text = `{SuperheroTheme.powerText(yours, true)} / {SuperheroTheme.powerText(recommended, true)}`
	local powerColor: Color3, statusLabel: string
	if yours >= recommended then
		powerColor, statusLabel = COLORS.EmeraldLight, "READY"
	elseif yours >= recommended * 0.75 then
		powerColor, statusLabel = COLORS.AmberLight, "RISKY"
	else
		powerColor, statusLabel = COLORS.CrimsonLight, "DANGER"
	end
	details.power.TextColor3 = powerColor
	details.powerStatus.Text = statusLabel
	details.powerStatus.TextColor3 = powerColor
	details.powerStroke.Color = powerColor

	-- Enemies row with origin badges & Boss/Elite rank tags (black silhouette for undefeated Boss/Elite)
	local enemies = if chapter.playable then StoryRules.enemiesIn(stage) else {}
	local stageBeaten = stageEverCleared(progress, key)
	details.enemiesUnknown.Visible = not chapter.playable
	for index, slot in details.enemySlots do
		local enemyId = enemies[index]
		slot.holder.Visible = enemyId ~= nil
		if enemyId then
			local art = SpriteSheets.enemies[enemyId]
			slot.icon.Image = if art then art.icon.image else ""
			local definition = EnemyDefinitions[enemyId]
			local hiddenVillain = definition ~= nil and (definition.boss or definition.elite) and not stageBeaten
			slot.icon.ImageColor3 = if hiddenVillain then Color3.new(0, 0, 0) else COLORS.White
			if definition and definition.boss then
				slot.holder.BackgroundColor3 = if hiddenVillain then Color3.fromRGB(110, 28, 44) else COLORS.Inset
				slot.stroke.Color = COLORS.CrimsonLight
				slot.stroke.Thickness = 2.4
				slot.rankTag.Visible = true
				slot.rankTag.Text = "BOSS"
				slot.rankTag.BackgroundColor3 = COLORS.Crimson
			elseif definition and definition.elite then
				slot.holder.BackgroundColor3 = if hiddenVillain then Color3.fromRGB(84, 38, 140) else COLORS.Inset
				slot.stroke.Color = COLORS.PurpleLight
				slot.stroke.Thickness = 2.2
				slot.rankTag.Visible = true
				slot.rankTag.Text = "ELITE"
				slot.rankTag.BackgroundColor3 = COLORS.Purple
			else
				slot.holder.BackgroundColor3 = COLORS.Inset
				slot.stroke.Color = COLORS.Steel
				slot.stroke.Thickness = 1.6
				slot.rankTag.Visible = false
			end
			local originImg = if definition and definition.origin then UiIcons.Origins[definition.origin] else nil
			slot.originBadge.Visible = originImg ~= nil
			if originImg then
				slot.originIcon.Image = originImg
			end
		end
	end

	-- Guaranteed Win Rewards tray (using actual pixel-art icons!), the gems with VIP and 2x GEMS
	-- counted as the win pays them (StoryProgress.finish).
	local cleared = StoryRules.cleared(progress, difficulty, key)
	local pay = StoryRules.winPay(key, difficulty, not cleared)
	if cleared then
		details.firstClearBadge.BackgroundColor3 = COLORS.SlateDeep
		details.firstClearText.Text = "1ST CLEAR CLAIMED"
		details.firstClearText.TextColor3 = COLORS.Muted
	else
		details.firstClearBadge.BackgroundColor3 = COLORS.Gold
		details.firstClearText.Text = `1ST CLEAR +{Passes.gems(view, StoryRules.firstClearGems(key, difficulty))} GEMS`
		details.firstClearText.TextColor3 = COLORS.Ink
	end

	fillRewardRow(details.winRewardsRow, winRewardSpecs(view, menu.act, chapter.number, pay))

	-- Chapter Gear Drops tray (drop rates + gear strip of up to GEAR_SLOTS pieces, worst first and the
	-- rarest last, as the World Boss loot)
	local drops = StoryRules.drops(menu.act, difficulty)
	local lines = { `GOONS: {dropText(drops.Goon, view)}` }
	if stage.kind == "Boss" then
		table.insert(lines, `BOSS: {dropText(drops.Boss, view)}`)
	elseif stage.kind == "Elite" then
		table.insert(lines, `ELITE: {dropText(drops.Elite, view)}`)
	end
	for index, line in details.dropLines do
		line.Text = lines[index] or ""
	end

	local shown = StoryRules.chapterGear(menu.act, chapter.number)
	details.gearIds = shown
	for index, holder in details.gearFrames do
		local gearId = shown[index]
		holder.Visible = gearId ~= nil
		if gearId then
			MenuKit.showGear(details.gearIcons[index], gearId)
			local stroke = holder:FindFirstChildOfClass("UIStroke")
			if stroke then
				SuperheroTheme.rarityStroke(stroke, GearDefinitions[gearId].rarity)
				stroke.Thickness = 2
			end
		end
	end

	-- Star goals, best stars, and 3-star Egg bonus hint
	local bestStars = StoryRules.best(progress, difficulty, key)
	details.rules[1].Text = "WIN STAGE"
	details.rules[2].Text = "0 HEROES FALL"
	details.rules[3].Text = `UNDER {StoryRules.timeLimit(stage)}S`
	lightStars(details.best, bestStars)
	for index, star in details.ruleStars do
		local lit = bestStars >= index
		star.ImageColor3 = if lit then COLORS.White else Color3.fromRGB(165, 178, 208)
		star.ImageTransparency = if lit then 0 else 0.35
	end
	details.eggHint.Visible = bestStars < 3

	-- FIGHT / REPLAY / LOCKED button
	local fight = details.fight
	if not chapter.playable then
		fight.setPalette(SLATE)
		fight.setText("SOON")
		setButtonIconVisible(fight, true)
	elseif not StoryRules.unlocked(progress, difficulty, key) then
		fight.setPalette(SLATE)
		fight.setText("LOCKED")
		setButtonIconVisible(fight, true)
	else
		fight.setPalette(if cleared then PLAY_PALETTE else FIGHT_PALETTE)
		fight.setText(if cleared then "REPLAY" else "FIGHT!")
		setButtonIconVisible(fight, false)
	end

	-- SKIP / BEAT beside FIGHT (docs/MONETIZATION.md): SKIP on a stage cleared on this difficulty
	-- (the Skip Fight pass; locked without it, and gray with none left today), BEAT on an open stage not
	-- cleared yet (Infinity Gems).
	local how: string? = nil
	if chapter.playable and #stage.rounds > 0 and StoryRules.unlocked(progress, difficulty, key) then
		how = if cleared then "Skip" else "Beat"
	end
	menu.instantHow = how
	local instant = details.instant
	instant.root.Visible = how ~= nil
	fight.root.Size = UDim2.fromScale(if how then 0.5 else 0.92, 0.315)
	if how == "Skip" then
		local owned = Passes.has(view, "SkipFight")
		-- With none left it still asks: the server knows if a new day has begun, and says so if not.
		local left = math.max(0, ShopConfig.SKIPS_PER_DAY - (if view then view.skipsUsed else 0))
		instant.setText(if owned then `SKIP {left}/{ShopConfig.SKIPS_PER_DAY}` else "SKIP")
		instant.setPalette(if owned and left > 0 then INSTANT_PALETTE else SLATE)
		instant.setIcon(if owned then UiIcons.ShopArt.Passes.SkipFight else UiIcons.Lock)
	elseif how == "Beat" then
		instant.setText("BEAT")
		instant.setPalette(INSTANT_PALETTE)
		instant.setIcon(UiIcons.InfinityGem)
	end
	setButtonIconVisible(instant, true)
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
	if not StoryRules.actOpen(progress, menu.act) then
		local last = StoryConfig.RULES[StoryConfig.NEXT_ACT_AFTER].name
		return `CLEAR ACT {menu.act - 1} ON {last} TO OPEN ACT {menu.act}`
	end
	if not StoryRules.difficultyOpen(progress, menu.difficulty, menu.act, chapter.number) then
		local previous = StoryRules.previousDifficulty(menu.difficulty) or "Normal"
		return `CLEAR ACT {menu.act} ON {StoryConfig.RULES[previous].name} TO OPEN {StoryConfig.RULES[menu.difficulty].name}`
	end
	if not StoryRules.unlocked(progress, menu.difficulty, menu.selected) then
		local _, _, index = StoryDefinitions.numbers(menu.selected)
		if index == 1 then
			return `BEAT CHAPTER {chapter.number - 1}'S BOSS FIRST`
		end
		local before = StoryDefinitions.key(menu.act, chapter.number, index - 1)
		return `WIN STAGE {StoryDefinitions.label(before)} FIRST`
	end
	return nil
end

local function setAuto(menu: StoryMenu, mode: AutoMode)
	local result = menu.result
	result.timer += 1
	result.autoMode = mode
	result.auto.setText("AUTO • " .. string.upper(mode))
	local action = mode ~= "Off" or result.bagFull
	local shown = result.shown
	local enabled = shown ~= nil and shown.won and not result.bagFull
	result.auto.root.Visible = enabled
	result.loss.root.Visible = enabled
	result.auto.setPalette(if mode == "Off" then SuperheroTheme.BUTTONS.Slate else SuperheroTheme.BUTTONS.Green)
	result.auto.root.Size = UDim2.fromScale(if action then 0.29 else 0.45, 0.098)
	result.loss.root.Position = UDim2.fromScale(if action then 0.347 else 0.51, 0.742)
	result.loss.root.Size = UDim2.fromScale(if action then 0.305 else 0.45, 0.098)
	result.stop.root.Visible = action
	result.stop.root.Position = UDim2.fromScale(if enabled then 0.67 else 0.275, 0.742)
	result.stop.root.Size = UDim2.fromScale(if enabled then 0.29 else 0.45, 0.098)
	result.stop.setText(if result.bagFull then "MANAGE BAG" else "STOP")
	result.stop.root.Interactable = action
	result.stop.setPalette(if result.bagFull then MAP_PALETTE else SuperheroTheme.BUTTONS.Red)
	result.buttonRow.Size = UDim2.fromScale(0.93, if enabled or action then 0.115 else 0.155)
	result.buttonRow.Position = UDim2.fromScale(0.035, if enabled or action then 0.862 else 0.802)
	local changed = menu.callbacks.onAuto
	if changed then
		changed(mode)
	end
end

local function route(menu: StoryMenu)
	local result = menu.result
	local shown = result.shown
	if not shown then
		return
	end
	local difficulty = StoryRules.readDifficulty(shown.difficulty)
	if not difficulty then
		return
	end
	local progress = progressOf(menu)
	local following = StoryRules.following(shown.key)
	local act = StoryDefinitions.numbers(shown.key)
	result.nextKey = if shown.won
			and following
			and StoryRules.unlocked(progress, difficulty, following)
		then following
		else nil
	local higher: Difficulty? = if difficulty == "Normal"
		then "Hard"
		elseif difficulty == "Hard" then "Nightmare"
		else nil
	result.unlock = nil
	if shown.won and not following then
		if higher and StoryRules.difficultyCleared(progress, difficulty, act) then
			result.unlock = { act = act, difficulty = higher, label = string.upper(higher) }
		elseif difficulty == StoryConfig.NEXT_ACT_AFTER and StoryRules.actOpen(progress, act + 1) then
			result.unlock = { act = act + 1, difficulty = "Normal", label = `ACT {act + 1}` }
		end
	end
	local unlock = result.unlock
	result.nextStage.root.Visible = result.nextKey ~= nil or unlock ~= nil
	result.nextStage.setText(if unlock then `VIEW {unlock.label}` else "NEXT STAGE")
	result.edit.root.Visible = not shown.won
	result.replay.setText(if shown.won then "REPLAY" else "RETRY")
	result.replay.setPalette(if shown.won then SuperheroTheme.BUTTONS.Gold else PLAY_PALETTE)
	local width = if result.nextStage.root.Visible or not shown.won then 0.232 else 0.31
	for _, b in { result.infinite, result.map, result.edit, result.replay, result.nextStage } do
		b.root.Size = UDim2.fromScale(width, 1)
	end
	local view = menu.view
	local before = result.bagFull
	result.bagFull = view ~= nil and #view.gear >= Passes.gearBag(view)
	if before ~= result.bagFull then
		setAuto(menu, "Off")
	end
end
-- The result's LEAVE, REPLAY (or RETRY) and NEXT STAGE, from a tap or from AUTO (autoContinue).
local function resultLeave(menu: StoryMenu)
	if not menu.result.up then
		return
	end
	setAuto(menu, "Off")
	local shown = menu.result.shown
	StoryMenu.hideResult(menu)
	if shown and shown.instant then
		-- A SKIP or BEAT didn't leave whatever was being fought: just close.
		menu.callbacks.onClose()
	else
		menu.callbacks.onInfinite()
	end
end

local function resultReplay(menu: StoryMenu)
	if not menu.result.up then
		return
	end
	local shown = menu.result.shown
	local difficulty = if shown then StoryRules.readDifficulty(shown.difficulty) else nil
	StoryMenu.hideResult(menu)
	if shown and difficulty then
		menu.callbacks.onFight(shown.key, difficulty)
	end
end

local function resultNext(menu: StoryMenu)
	if not menu.result.up then
		return
	end
	local shown = menu.result.shown
	local nextKey = menu.result.nextKey
	local difficulty = if shown then StoryRules.readDifficulty(shown.difficulty) else nil
	StoryMenu.hideResult(menu)
	local unlock = menu.result.unlock
	if shown and unlock then
		StoryMenu.open(menu, StoryDefinitions.key(unlock.act, 1, 1), unlock.difficulty)
	elseif nextKey and difficulty then
		menu.callbacks.onFight(nextKey, difficulty)
	end
end

------------------------------------------------------------------------------------------------
-- The menu
------------------------------------------------------------------------------------------------

function StoryMenu.create(menuLayer: Frame, callbacks: Callbacks): StoryMenu
	local modal = SuperheroTheme.modal({
		name = "StoryMenu",
		title = "STORY",
		parent = menuLayer,
		size = UDim2.fromScale(0.93, 0.87),
		showBack = true,
	})
	local content = modal.content
	local menu: StoryMenu

	local dossier, switch, diffPill, diffPillStroke, diffPillText = buildHeader(content)
	for step, button in
		{ [-1] = dossier.previous, [1] = dossier.following } :: { [number]: SuperheroTheme.ArcadeButton }
	do
		button.root.Visible = #StoryDefinitions.ACTS > 1
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			chooseAct(menu, (menu.act - 1 + step) % #StoryDefinitions.ACTS + 1)
			refresh(menu)
		end)
	end
	local difficultyButtons: { [Difficulty]: SuperheroTheme.ArcadeButton } = {} :: any
	for index, difficulty in StoryConfig.DIFFICULTIES do
		local button = SuperheroTheme.arcadeButton({
			name = difficulty,
			text = StoryConfig.RULES[difficulty].name,
			position = UDim2.fromScale((index - 1) * 0.223, 0.04),
			size = UDim2.fromScale(0.212, 0.92),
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
	column.Position = UDim2.fromScale(0, 0.108)
	column.Size = UDim2.fromScale(0.268, 0.846)
	column.ZIndex = 6
	column.Parent = content
	local chapterCards = {}
	for index = 1, CHAPTER_CARDS do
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
		-- AUTO's next stage, still counting down behind the map, gives way to the one picked.
		StoryMenu.hideResult(menu)
		callbacks.onFight(menu.selected, menu.difficulty)
	end, function(index: number)
		local gearId = menu.details.gearIds[index]
		if gearId then
			SoundPlayer.play("ui_click")
			menu.preview.open(gearId, gearSource(menu, gearId))
		end
	end, function()
		-- SKIP or BEAT. The server checks it all again (Shop/StageSkips).
		local how = menu.instantHow
		local view = menu.view
		local onInstant = callbacks.onInstant
		if how == nil or view == nil or onInstant == nil or menu.confirmClose then
			return
		end
		local key, difficulty = menu.selected, menu.difficulty
		local onShop = callbacks.onShop
		if how == "Skip" then
			if not Passes.has(view, "SkipFight") then
				SoundPlayer.play("ui_error")
				if onShop then
					onShop("SkipFight", "SKIP NEEDS THE SKIP FIGHT PASS")
				else
					showToast(menu, "SKIP NEEDS THE SKIP FIGHT PASS", COLORS.CrimsonLight)
				end
				return
			end
			SoundPlayer.play("ui_click")
			onInstant(key, difficulty, "Skip")
			return
		end
		local cost = ShopConfig.BEAT_FLOOR_COST
		local left = ShopConfig.BEAT_FLOOR_PER_DAY - view.beatFloorUsed
		if left < 1 then
			SoundPlayer.play("ui_error")
			showToast(menu, "NO BEAT FLOORS LEFT TODAY: 10 MORE AT MIDNIGHT UTC", COLORS.CrimsonLight)
			return
		elseif view.infinityGems < cost then
			SoundPlayer.play("ui_error")
			if onShop then
				onShop(nil, `BEAT NEEDS {cost} INFINITY GEMS`)
			else
				showToast(menu, `BEAT NEEDS {cost} INFINITY GEMS`, COLORS.CrimsonLight)
			end
			return
		end
		-- Infinity Gems are bought with Robux: ask first.
		SoundPlayer.play("ui_click")
		local function closed()
			menu.confirmClose = nil
		end
		menu.confirmClose = ResultKit.dialog(menuLayer, "BEAT FLOOR", function(body: Frame)
			buildBeatConfirm(body, menu.act, key, difficulty, view, left)
		end, {
			{ label = "CANCEL", palette = SuperheroTheme.PALETTES.Leave, go = closed },
			{
				label = `BEAT FOR {cost}`,
				palette = INSTANT_PALETTE,
				icon = UiIcons.InfinityGem,
				go = function()
					closed()
					onInstant(key, difficulty, "Beat")
				end,
			},
		}, closed)
	end)

	local footer = SuperheroTheme.text(
		"Footer",
		DEFAULT_FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0, 0.962),
		UDim2.fromScale(1, 0.036),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local result = buildResult(menuLayer)

	local function leave()
		if callbacks.onBack then
			callbacks.onBack()
		else
			callbacks.onClose()
		end
	end
	local acts = ActSelect.create(menuLayer, {
		onEnter = function(act: number)
			StoryMenu.enterAct(menu, act)
		end,
		onBack = leave,
		onClose = callbacks.onClose,
	})

	menu = {
		callbacks = callbacks,
		acts = acts,
		fighting = nil,
		modal = modal,
		view = nil,
		act = 1,
		chapter = 1,
		difficulty = "Normal",
		selected = StoryDefinitions.key(1, 1, 1),
		dossier = dossier,
		diffPill = diffPill,
		diffPillStroke = diffPillStroke,
		diffPillText = diffPillText,
		difficultyButtons = difficultyButtons,
		chapterCards = chapterCards,
		map = map,
		details = details,
		footer = footer,
		toastVersion = 0,
		result = result,
		preview = GearPreview.create(content),
	}

	local function closeMenu()
		StoryMenu.close(menu)
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)

	if modal.backButton then
		modal.backButton.root.Activated:Connect(function()
			if not modal.shade.Visible then
				return
			end
			-- Back to the covers, on the act the map was showing.
			menu.preview.close()
			modal.shade.Visible = false
			ActSelect.open(menu.acts, actsState(menu), menu.act)
		end)
	end

	result.auto.root.Activated:Connect(function()
		local mode = result.autoMode
		local nextMode: AutoMode = if mode == "Off" and result.nextKey
			then "Next"
			elseif mode == "Repeat" then "Off"
			else "Repeat"
		StoryMenu.autoContinue(menu, nextMode, 3)
	end)
	result.stop.root.Activated:Connect(function()
		setAuto(menu, "Off")
		if result.bagFull and callbacks.onBag then
			StoryMenu.hideResult(menu)
			callbacks.onBag()
		end
	end)
	result.loss.root.Activated:Connect(function()
		result.exitOnLoss = not result.exitOnLoss
		result.loss.setText(if result.exitOnLoss then "LOSS • LEAVE" else "LOSS • STAY")
		result.loss.setPalette(if result.exitOnLoss then SuperheroTheme.BUTTONS.Gold else CHOICE_PALETTE)
		StoryMenu.autoContinue(menu, result.autoMode, 3)
	end)
	result.edit.root.Activated:Connect(function()
		setAuto(menu, "Off")
		StoryMenu.hideResult(menu)
		if callbacks.onEdit then
			callbacks.onEdit()
		end
	end)
	result.inspect.Activated:Connect(function()
		local s = result.shown
		if not s or result.dismiss then
			return
		end
		setAuto(menu, "Off")
		local items = table.clone(s.gear)
		for _, sale in s.sales or {} do
			table.insert(items, sale)
		end
		result.dismiss = ResultKit.dialog(menuLayer, "LOOT DETAILS", function(body)
			ResultKit.loot(body, items, #s.gear)
		end, {
			{
				label = "BACK TO RESULTS",
				palette = MAP_PALETTE,
				go = function()
					result.dismiss = nil
				end,
			},
		}, function()
			result.dismiss = nil
		end)
	end)
	result.infinite.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		resultLeave(menu)
	end)
	result.map.root.Activated:Connect(function()
		local shown = result.shown
		setAuto(menu, "Off")
		SoundPlayer.play("ui_click")
		StoryMenu.hideResult(menu)
		if shown then
			StoryMenu.open(menu, shown.key, StoryRules.readDifficulty(shown.difficulty))
		end
	end)
	result.replay.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		resultReplay(menu)
	end)
	result.nextStage.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		resultNext(menu)
	end)

	refresh(menu)
	return menu
end

-- Opens the map on a stage (and difficulty), or on the next stage to play.
local function showMap(menu: StoryMenu)
	ActSelect.close(menu.acts)
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

-- PLAY STORY: the acts' covers. `key` and `difficulty` are the stage being fought, if there is one
-- (anything but a story stage is passed over).
function StoryMenu.openActs(menu: StoryMenu, key: string?, difficulty: Difficulty?)
	menu.fighting = if key
			and difficulty
			and StoryDefinitions.find(key)
		then { key = key, difficulty = difficulty }
		else nil
	menu.modal.shade.Visible = false
	ActSelect.open(menu.acts, actsState(menu))
end

-- ENTER ACT: the map on the stage being fought if it's in that act, else on the act's next stage.
function StoryMenu.enterAct(menu: StoryMenu, act: number)
	local fighting = menu.fighting
	if fighting and StoryDefinitions.numbers(fighting.key) == act then
		StoryMenu.open(menu, fighting.key, fighting.difficulty)
		return
	end
	local key, difficulty = StoryRules.nextStage(progressOf(menu), act)
	if key then
		StoryMenu.open(menu, key, difficulty)
	else
		-- Everything in it is won, or it isn't open yet (a look around).
		chooseAct(menu, act)
		showMap(menu)
	end
end

function StoryMenu.open(menu: StoryMenu, key: string?, difficulty: Difficulty?)
	local progress = progressOf(menu)
	local chosen, on = key, difficulty
	if chosen == nil then
		local nextKey, nextDifficulty = StoryRules.nextStage(progress)
		chosen, on = nextKey, difficulty or nextDifficulty
	end
	if on then
		menu.difficulty = on
	end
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
	showMap(menu)
end

-- Closes the map or the act select, whichever is up.
function StoryMenu.close(menu: StoryMenu)
	menu.preview.close()
	local confirmClose = menu.confirmClose
	if confirmClose then
		menu.confirmClose = nil
		confirmClose()
	end
	if not StoryMenu.isOpen(menu) then
		return
	end
	ActSelect.close(menu.acts)
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function StoryMenu.isOpen(menu: StoryMenu): boolean
	return menu.modal.shade.Visible or ActSelect.isOpen(menu.acts)
end

function StoryMenu.setData(menu: StoryMenu, view: PlayerView)
	menu.view = view
	if menu.result.up then
		route(menu)
	end
	if menu.modal.shade.Visible then
		refresh(menu)
	end
	if ActSelect.isOpen(menu.acts) then
		ActSelect.update(menu.acts, actsState(menu))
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
	rimColor: Color3,
	width: number
): Frame
	local chip = Instance.new("Frame")
	chip.Name = `Reward{order}`
	chip.BackgroundColor3 = COLORS.Inset
	chip.BackgroundTransparency = 0.08
	chip.BorderSizePixel = 0
	chip.LayoutOrder = order
	chip.Size = UDim2.fromScale(width, 1)
	chip.ZIndex = 24
	chip.Parent = parent
	SuperheroTheme.corner(chip, 4)
	SuperheroTheme.stroke(chip, rimColor, 1.6)
	local textX = 0.06
	if icon then
		local image = SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.06, 0.5), UDim2.fromScale(0.36, 0.78), chip)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.ZIndex = 25
		textX = 0.40
	end
	SuperheroTheme.text(
		"Text",
		text,
		color,
		UDim2.fromScale(textX, 0.14),
		UDim2.fromScale(0.95 - textX, 0.72),
		chip,
		{ strokeThickness = 1.4, zIndex = 25 }
	)
	return chip
end

-- A piece of gear that dropped: its picture in its rarity's color.
local function gearChip(parent: Frame, order: number, gearId: string): Frame
	local chip = Instance.new("Frame")
	chip.Name = `Gear{order}`
	chip.BackgroundColor3 = Color3.fromRGB(16, 22, 44)
	chip.BorderSizePixel = 0
	chip.LayoutOrder = order
	chip.Size = UDim2.fromScale(0.11, 0.94)
	chip.ZIndex = 24
	chip.Parent = parent
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = chip
	SuperheroTheme.corner(chip, 3)
	SuperheroTheme.rarityStroke(SuperheroTheme.stroke(chip, COLORS.Steel, 2.2), GearDefinitions[gearId].rarity)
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

-- Puts the result on the screen: the window pops, then its stars one by one.
local function reveal(menu: StoryMenu)
	local result = menu.result
	local version = result.version
	result.held = false
	result.shade.Visible = true
	result.scale.Scale = 0.9
	TweenService:Create(result.scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	local shown = result.shown
	for index = 1, if shown then shown.stars else 0 do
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

-- A finished stage's result: its stars (each pops in), what it gave and what's next. With `hold` (AUTO goes on
-- and the player has a menu open) it stays off the screen, so AUTO plays on without covering the menu;
-- releaseResult shows it if AUTO stops.
function StoryMenu.showResult(menu: StoryMenu, shown: StoryResult, hold: boolean?)
	local result = menu.result
	local _, chapter, stage = StoryDefinitions.find(shown.key)
	local difficulty = StoryRules.readDifficulty(shown.difficulty)
	if chapter == nil or stage == nil or difficulty == nil then
		return
	end
	result.version += 1
	result.shown = shown
	menu.fighting = nil
	if not hold then
		ActSelect.close(menu.acts)
		menu.modal.shade.Visible = false
	end

	-- Dynamic Victory vs Defeat mood on panel rim & header banner
	if shown.won then
		result.panel.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.GoldLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Gold),
			ColorSequenceKeypoint.new(1, COLORS.GoldDeep),
		})
		result.bannerGrad.Color = ColorSequence.new(Color3.fromRGB(48, 72, 134), Color3.fromRGB(18, 28, 60))
		result.title.Text = "STAGE CLEAR!"
		result.title.TextColor3 = COLORS.GoldLight
	else
		result.panel.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.CrimsonLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Crimson),
			ColorSequenceKeypoint.new(1, COLORS.CrimsonDeep),
		})
		result.bannerGrad.Color = ColorSequence.new(Color3.fromRGB(92, 24, 38), Color3.fromRGB(32, 12, 22))
		result.title.Text = "DEFEATED"
		result.title.TextColor3 = COLORS.CrimsonLight
	end
	-- SKIP and BEAT FLOOR win without a fight (docs/MONETIZATION.md).
	local instant = shown.instant
	if instant == "Skip" then
		result.title.Text = "STAGE SKIPPED!"
	elseif instant == "Beat" then
		result.title.Text = "FLOOR BEATEN!"
	end

	local diffColor = StoryMenu.difficultyColor(difficulty)
	result.subtitle.Text =
		`{StoryDefinitions.label(shown.key)}  {stage.name}  •  {StoryConfig.RULES[difficulty].name}`
	result.subtitle.TextColor3 = diffColor
	result.subtitleStroke.Color = diffColor
	result.newBest.Visible = shown.won and shown.improved

	local limit = StoryRules.timeLimit(stage)
	local met = { shown.won, shown.won and shown.falls == 0, shown.won and shown.seconds <= limit }
	result.lines[1].Text = if shown.won then "WIN STAGE" else "YOUR TEAM FELL"
	result.lines[2].Text = if shown.falls == 0
		then "0 HEROES FELL"
		elseif shown.falls == 1 then "1 HERO FELL"
		else `{shown.falls} HEROES FELL`
	result.lines[3].Text = `{string.format("%.1f", shown.seconds)}S / {limit}S STAR TARGET`
	for index = 1, 3 do
		result.checks[index].Visible = met[index]
		result.crosses[index].Visible = not met[index] and (index ~= 3 or shown.won)
		if index == 3 and not shown.won then
			result.lines[index].Text = "TIME STAR REQUIRES A WIN"
		end
		result.lines[index].TextColor3 = if met[index] then COLORS.OffWhite else COLORS.Muted
	end
	if instant then
		local stars = if shown.stars == 1 then "1 STAR" else `{shown.stars} STARS`
		result.lines[1].Text = if instant == "Skip"
			then `SKIPPED, {shown.skipsLeft or 0} LEFT TODAY`
			else "WON WITH BEAT FLOOR"
		result.lines[2].Text = if instant == "Skip" then `{stars}, YOUR BEST` else stars
		result.lines[3].Text = if instant == "Skip"
			then "NO FIGHT, NO PLAYER XP"
			else `{ShopConfig.BEAT_FLOOR_COST} INFINITY GEMS SPENT`
		for index = 1, 3 do
			result.checks[index].Visible = index < 3
			result.crosses[index].Visible = false
			result.lines[index].TextColor3 = COLORS.OffWhite
		end
	end

	for _, row in { result.rewards, result.drops } do
		for _, child in row:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end
	local order = 0
	local function add(icon: string?, text: string, color: Color3, rimColor: Color3, width: number)
		order += 1
		rewardChip(result.rewards, order, icon, text, color, rimColor, width)
	end
	local notes = {}
	result.rewardsLabel.Visible = true
	result.rewardsLabel.Text = if shown.won then "REWARDS EARNED" else "TEAM DEFEATED"
	if not shown.won then
		add(nil, "EDIT YOUR TEAM OR TRY AGAIN", COLORS.GoldLight, COLORS.GoldDeep, 0.72)
	end
	if shown.won then
		add(UiIcons.Gem, `+{shown.gems}`, COLORS.CyanLight, COLORS.CyanDeep, 0.165)
		-- SKIP pays no player XP.
		if shown.xp > 0 then
			add(nil, `+{shown.xp}\u{00A0}XP`, COLORS.EmeraldLight, COLORS.EmeraldDeep, 0.175)
		end
		if shown.smallScrolls > 0 then
			add(UiIcons.Scrolls.small, `+{shown.smallScrolls}`, COLORS.OffWhite, COLORS.Steel, 0.125)
		end
		if shown.mediumScrolls > 0 then
			add(UiIcons.Scrolls.medium, `+{shown.mediumScrolls}`, COLORS.CobaltLight, COLORS.Cobalt, 0.125)
		end
		if shown.eggs > 0 then
			add(UiIcons.Pets.EggIcon, `+{shown.eggs}`, COLORS.GoldLight, COLORS.Gold, 0.125)
		end
		if shown.emblemTokens > 0 then
			add(UiIcons.Emblem, `+{shown.emblemTokens}`, COLORS.PurpleLight, COLORS.Purple, 0.125)
		end
		if shown.ore > 0 then
			add(UiIcons.Ore, `+{shown.ore}`, COLORS.OffWhite, COLORS.SteelLight, 0.125)
		end
		local material = GearMaterials.byId[shown.material]
		if material and shown.materials > 0 then
			add(UiIcons.Materials[material.id], `+{shown.materials}`, material.color, material.color, 0.13)
		end
		if shown.firstClear and shown.firstClearGems > 0 then
			result.rewardsLabel.Text = `INCLUDES {shown.firstClearGems} FIRST-CLEAR GEMS`
		end
		if shown.levelsGained > 0 then
			table.insert(notes, "LEVEL UP!")
		end
		-- The team's heroes level by fighting too (PlayerDataConfig.HERO_XP_SHARE).
		local heroLevels = shown.heroLevels or {}
		if #heroLevels == 1 then
			local definition = HeroDefinitions[heroLevels[1].heroId]
			local name = if definition then string.upper(definition.name) else "HERO"
			table.insert(notes, `{name} LV {heroLevels[1].level}`)
		elseif #heroLevels > 1 then
			table.insert(notes, `+{#heroLevels} HERO LV UP`)
		end
	elseif #shown.gear > 0 then
		table.insert(notes, "DROPPED GEAR KEPT")
	else
		table.insert(notes, "NO GEAR KEPT")
	end

	local drops = table.clone(shown.gear)
	for _, sale in shown.sales or {} do
		table.insert(drops, sale)
	end
	table.sort(drops, function(a, b)
		local rankA = RARITY_RANK[GearDefinitions[a.gearId].rarity] or 0
		local rankB = RARITY_RANK[GearDefinitions[b.gearId].rarity] or 0
		return rankA > rankB
	end)
	result.dropsSection.Visible = true
	result.inspect.Interactable = #drops > 0
	if #drops == 0 then
		rewardChip(result.drops, 1, nil, "NO GEAR THIS RUN", COLORS.Muted, COLORS.SteelDeep, 0.86)
	end
	local heading = result.dropsSection:FindFirstChild("DropsLabel") :: TextLabel
	heading.Text = if #drops == 0 then "DROPS" else "VIEW LOOT >"
	heading.TextColor3 = if #drops == 0 then COLORS.Muted else COLORS.CyanLight
	for index, drop in drops do
		if index > RESULT_GEAR then
			rewardChip(result.drops, index, nil, `+{#drops - RESULT_GEAR}`, COLORS.PurpleLight, COLORS.Purple, 0.12)
			break
		end
		gearChip(result.drops, index, drop.gearId)
	end
	if shown.gearSold > 0 then
		table.insert(notes, `BAG FULL • SOLD {shown.gearSold} +{shown.gearSoldGems} GEMS`)
	end
	if (shown.gearAutoSold or 0) > 0 then
		table.insert(notes, `AUTO-SOLD {shown.gearAutoSold} +{shown.gearAutoSoldGems} GEMS`)
	end

	-- Auto-fit reward chips if a big boss/first-clear win produces many chips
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
	result.note.TextColor3 = if shown.won then COLORS.GoldLight else COLORS.Muted

	route(menu)
	setAuto(menu, "Off")

	lightStars(result.stars, 0)
	result.up = true
	if hold then
		result.held = true
		result.shade.Visible = false
	else
		reveal(menu)
	end
end

-- Shows a held result, if AUTO isn't about to go on from it. For when no menu is open any more.
function StoryMenu.releaseResult(menu: StoryMenu)
	local result = menu.result
	if result.up and result.held and result.autoMode == "Off" then
		reveal(menu)
	end
end

-- Whether a result is in but held off the screen.
function StoryMenu.resultHeld(menu: StoryMenu): boolean
	return menu.result.up and menu.result.held
end

function StoryMenu.autoContinue(menu: StoryMenu, mode: AutoMode, seconds: number)
	local r = menu.result
	local shown = r.shown
	if not shown or not r.up then
		return
	end
	setAuto(menu, if r.bagFull then "Off" else mode)
	if r.autoMode == "Off" then
		return
	end
	if not shown.won and not r.exitOnLoss then
		setAuto(menu, "Off")
		return
	end
	if shown.won and mode == "Next" and not r.nextKey then
		local token = r.timer
		local deadline = os.clock() + seconds
		r.stop.setText("STOP • CHECKING")
		task.spawn(function()
			-- The progress event can arrive after the battle result on a different remote.
			while
				r.timer == token
				and r.up
				and not r.nextKey
				and StoryRules.following(shown.key)
				and os.clock() < deadline
			do
				task.wait(0.1)
			end
			if r.timer ~= token or not r.up then
				return
			end
			if r.nextKey then
				StoryMenu.autoContinue(menu, "Next", seconds)
				return
			end
			setAuto(menu, "Off")
			r.note.Text = if r.unlock then `{r.unlock.label} UNLOCKED` else "AUTO STOPPED • CHECK THE MAP"
		end)
		return
	end
	local token = r.timer
	local deadline = os.clock() + seconds
	local action = if not shown.won then resultLeave elseif mode == "Next" then resultNext else resultReplay
	local label = if not shown.won then "EXIT" elseif mode == "Next" then "NEXT" else "REPLAY"
	r.stop.root.Interactable = true
	r.stop.setPalette(SuperheroTheme.BUTTONS.Red)
	task.spawn(function()
		while r.timer == token and r.up do
			local left = deadline - os.clock()
			if left <= 0 then
				if mode == "Next" and shown.won and not r.nextKey then
					setAuto(menu, "Off")
					return
				end
				action(menu)
				return
			end
			r.stop.setText(`STOP {label} ({math.ceil(left)})`)
			task.wait(0.1)
		end
	end)
end

function StoryMenu.hideResult(menu: StoryMenu)
	local r = menu.result
	r.timer += 1
	if r.dismiss then
		r.dismiss()
		r.dismiss = nil
	end
	r.version += 1
	r.up = false
	r.held = false
	r.shade.Visible = false
end

function StoryMenu.resultOpen(menu: StoryMenu): boolean
	return menu.result.up
end

return StoryMenu
