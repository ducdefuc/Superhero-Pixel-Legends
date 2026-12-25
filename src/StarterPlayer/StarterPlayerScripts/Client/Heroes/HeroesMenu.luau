--!strict
-- The Comic-Tech Arcade Heroes Roster menu, opened from the left-rail HEROES tile.
-- Organized into three top tabs (Gear skipped for now):
-- - TEAM: Four full-body Equipped Team slots (FRONT 1 / BACK 1 / FRONT 2 / BACK 2),
--   the saved team tabs 1 to 4 (owner, 2026-12-16: they replace AUTO BEST), Team Power, live
--   search / class / sort filters, and the owned heroes grid.
-- - UPGRADE: opens the UPGRADE pop-up (UpgradeHub) over the Heroes window, which stays open behind
--   it (owner, 2026-12-11), a card for each upgrade system: ASCENSIONS (coming soon), EMBLEMS, which
--   opens the EMBLEMS screen (EmblemsPage), and GEAR, which opens the GEAR screen (GearPage: power
--   up, reforge and craft, in a forge look). Those two have a back arrow to the Heroes window with
--   the UPGRADE pop-up. The hero details' EMBLEM slot opens EMBLEMS on its hero.
-- - INDEX: Separate full Hero Encyclopedia with collection progress bar, class & rarity filters,
--   and owned/locked silhouette cards, across the full width. Tapping a card opens that hero's
--   details (HeroDetailView) (owner, 2026-12-11). Its second page, TEAM-UPS, lists every team-up
--   (TeamUpsPage) (owner, 2026-12-22).
-- A team-up's underlined name (the TEAM-UP tab, the line under the team's cards) and its INDEX card
-- open the TEAM-UP screen (TeamUpModal). Now and then, tapping a hero who has one pops a callout on
-- the TEAM-UP tab (TeamUpCallout).
-- Secret and Divine recruits wait in BAG > HEROES until they're used (owner, 2026-12-22): INDEX tags
-- them IN BAG, and TEAM's first card is one shared card with how many there are, which opens the BAG.
-- TEAM has the right-side Comic Hero Dossier inspector with stats, ultimate,
-- EQUIP/REMOVE/SWAP, and scroll-powered LEVEL UP.
-- The team (owner, 2026-12-10 and 2026-12-11): each hero has its own place in the battle line
-- (TeamSlots: FRONT LEFT, FRONT RIGHT, BACK LEFT, BACK RIGHT, front being the enemies' side), and
-- keeps it: taking a hero off leaves its place open. Drag a hero from the grid onto a place to put
-- it there (the hero there goes back to the roster), drag between places to swap them, and drag a
-- place's hero onto the grid to take it off the team. When the team is full, EQUIP becomes SWAP,
-- which opens the SWAP screen (TeamSwap) to pick the hero to swap out. Hero cards show the class and origin icons; tapping the
-- origin in the dossier (or in the hero's details) opens the origins ring (OriginRing).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BondModal = require(script.Parent.BondModal)
local CollectionBar = require(script.Parent.CollectionBar)
local EmblemAutoModal = require(script.Parent.EmblemAutoModal)
local EmblemsPage = require(script.Parent.EmblemsPage)
local HeroDetailView = require(script.Parent.HeroDetailView)
local LevelUpModal = require(script.Parent.LevelUpModal)
local AscendModal = require(script.Parent.AscendModal)
local SkinsModal = require(script.Parent.SkinsModal)
local AscensionsList = require(script.Parent.AscensionsList)
local TeamSwap = require(script.Parent.TeamSwap)
local TeamUpCallout = require(script.Parent.TeamUpCallout)
local TeamUpModal = require(script.Parent.TeamUpModal)
local TeamUpsPage = require(script.Parent.TeamUpsPage)
local UpgradeHub = require(script.Parent.UpgradeHub)
local ForgeTheme = require(script.Parent.Parent.Gear.ForgeTheme)
local GearPage = require(script.Parent.Parent.Gear.GearPage)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local OriginRing = require(script.Parent.Parent.UI.OriginRing)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local AbilitySwitch = require(script.Parent.AbilitySwitch)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave

local COLORS = SuperheroTheme.COLORS

local TEAM_SIZE = TeamSlots.SIZE
local ROLE_FILTERS = { "ALL", "Tank", "Fighter", "Range", "Support" }
local SORT_MODES = { "RAREST", "LEVEL", "POWER", "NAME" }
local RARITY_FILTERS = { "ALL", "Divine", "Secret", "Mythic", "Legendary", "Epic", "Rare" }
-- The ORIGIN filter on TEAM and INDEX (owner, 2026-12-11): ALL, then round the origins ring.
local ORIGIN_FILTERS: { string } = { "ALL" }
for _, origin in Origins.RING do
	table.insert(ORIGIN_FILTERS, origin)
end
local ROLE_COLORS: { [string]: Color3 } = {
	Tank = Color3.fromRGB(130, 192, 255),
	Fighter = COLORS.CrimsonLight,
	Range = COLORS.CyanLight,
	Support = COLORS.EmeraldLight,
}

-- The TEAM-UP tag's color on both cards of a pair: the team's first team-up, and its second.
local TEAM_UP_COLORS = { COLORS.CyanDeep, COLORS.AmberDeep }

-- The TEAM roster: 5 cards a row (owner, 2026-12-11).
local GRID_COLUMNS = 5
local GRID_GAP = 0.014
local TILE_ASPECT = 0.82
-- The INDEX grid (owner, 2026-12-11) fills the whole width (INDEX has no dossier), 4 wide info
-- cards a row: the art on the left, the hero's info on the right.
local INDEX_GRID_COLUMNS = 4
local INDEX_TILE_ASPECT = 1.5
-- The INDEX card's info column, as a share of the card's plate.
local INDEX_INFO_X = 0.48
local INDEX_INFO_WIDTH = 0.49
-- The INDEX card's art column: square-ish bounding box (~0.96 aspect, matching TEAM cards) so tall
-- and wide heroes stand at a uniform height instead of wide sprites shrinking to fit a narrow strip.
local INDEX_ART_X = 0.23
local INDEX_ART_WIDTH = 0.45
local INDEX_ART_BOTTOM = 0.895
local INDEX_ART_HEIGHT = 0.70
-- A star's width in a star row, as a share of the row (narrower for Secret's and Divine's 7).
local STAR_WIDTH = 0.15
local LEVEL_UP_POP_TIME = 1.2
-- Dragging a hero: how far (pixels) the mouse moves before it's a drag, and how long a finger holds
-- a grid hero before it lifts (a finger that moves sooner scrolls the grid instead).
local DRAG_DISTANCE = 8
local HOLD_TIME = 0.25
-- A tap right after a drop is the drop's own release, not a tap.
local DROP_GRACE = 0.2

local TAB_ACTIVE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}
local TAB_IDLE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(78, 134, 242),
	mid = COLORS.Cobalt,
	deep = COLORS.CobaltDeep,
	text = COLORS.OffWhite,
}
local FILTER_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(64, 152, 232),
	mid = Color3.fromRGB(32, 98, 182),
	deep = Color3.fromRGB(18, 56, 114),
	text = COLORS.White,
}
local EQUIP_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(74, 224, 136),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
}
local REMOVE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(246, 98, 108),
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
}
local DETAILS_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.CyanLight,
	mid = COLORS.Cyan,
	deep = COLORS.CyanDeep,
	text = COLORS.White,
}
local ASCEND_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.PurpleLight,
	mid = COLORS.Purple,
	deep = COLORS.PurpleDeep,
	text = COLORS.White,
}
local UPGRADE_READY_PALETTE: SuperheroTheme.ButtonPalette = {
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
local SWAP_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 192, 84),
	mid = COLORS.Amber,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}

export type Callbacks = {
	onUseScroll: (heroId: string, kind: string, count: number) -> (),
	-- ASCEND in the ASCEND popup (AscendModal): asks the server (PlayerData "Ascend").
	onAscend: (heroId: string) -> (),
	-- WEAR in the SKINS popup (SkinsModal): asks the server (PlayerData "WearSkin"), "" for no skin.
	onWearSkin: (heroId: string, skinId: string) -> (),
	-- The saved teams (TeamSlots.PRESETS, each one entry per place) and which one fights.
	onClose: (teams: { { string } }, active: number) -> (),
	-- The hero details' gear picker (HeroDetailView); gearAnswered passes the server's answer back.
	onGearEquip: (id: number, heroId: string) -> (),
	onGearUnequip: (id: number) -> (),
	onGearSell: (ids: { number }) -> (),
	-- Emblems (EmblemsPage); emblemAnswered passes the server's answer back.
	onEmblemRoll: (heroId: string, minRarity: string?) -> (),
	-- INSTANT CREST ROLL (the Instant Emblem Roll pass): `count` rolls at once.
	onEmblemInstant: (heroId: string, count: number) -> (),
	-- Hero Bonding (BondModal).
	onSetBondHero: (heroId: string) -> (),
	-- The GEAR screen (GearPage); forgeAnswered passes the server's answer back.
	onForge: GearPage.Callbacks,
	-- EQUIP BEST (the Auto Equip Best pass) on the team shown; gearAnswered passes back the team
	-- filled with the strongest heroes.
	onEquipBest: (team: { string }) -> (),
	-- A locked button was tapped: the shop opens at the pass it needs.
	onOffer: (passId: string) -> (),
	-- The BAG opens on HEROES, where the unused Secret and Divine copies are.
	onBagHeroes: () -> (),
}

type TabName = "Team" | "Upgrade" | "Index"
-- INDEX's pages.
type IndexPage = "Heroes" | "TeamUps"
-- The menu's screens: the Heroes window, the Heroes window with the UPGRADE pop-up over it,
-- EMBLEMS and GEAR. One shows at a time.
type Screen = "Heroes" | "Upgrade" | "Emblems" | "Gear"

type TeamSlot = {
	setGrade: (number) -> (),
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	glow: Frame,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	emblemIcon: ImageLabel,
	art: ImageLabel,
	stars: { ImageLabel },
	nameLabel: TextLabel,
	levelLabel: TextLabel,
	-- Shown while the hero's team-up partner is on the team too.
	teamUpTag: TextLabel,
}

-- A hero being dragged (or pressed, until it moves far enough or a finger has held it long enough).
type Drag = {
	heroId: string,
	-- The slot it was lifted from (nil: from the grid).
	fromSlot: number?,
	input: InputObject,
	start: Vector2,
	-- A finger on the grid has held long enough to lift the hero (the mouse and slots don't wait).
	held: boolean,
	started: boolean,
	ghost: Frame?,
	-- Where it would land: a slot, or the grid (to take it off the team).
	target: number?,
	overGrid: boolean,
}

type GridTile = {
	setGrade: (number) -> (),
	heroId: string,
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	glow: Frame,
	art: ImageLabel,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	emblemIcon: ImageLabel,
	checkBadge: Frame,
	lockIcon: ImageLabel,
	stars: { ImageLabel },
	levelLabel: TextLabel,
	-- INDEX cards only.
	nameLabel: TextLabel?,
	roleText: TextLabel?,
	originText: TextLabel?,
	bagTag: Frame?,
	bagText: TextLabel?,
}

-- TEAM's shared card for the unused Secret and Divine copies in the BAG.
type BagCard = {
	button: TextButton,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	countLabel: TextLabel,
}

type Dossier = {
	root: Frame,
	roleIcon: ImageLabel,
	nameLabel: TextLabel,
	rarityBadge: SuperheroTheme.RarityBadge,
	setGrade: (number) -> (),
	stageGlow: Frame,
	picture: ImageLabel,
	-- The hero's origin, in the picture's corner; tapping it opens the origins ring.
	originButton: ImageButton,
	emblemIcon: ImageLabel,
	stars: { ImageLabel },
	levelLabel: TextLabel,
	xpMeter: SuperheroTheme.Meter,
	combatTag: TextLabel,
	hpValue: TextLabel,
	atkValue: TextLabel,
	pwrValue: TextLabel,
	extraStats: TextLabel,
	equipButton: SuperheroTheme.ArcadeButton,
	levelUpButton: SuperheroTheme.ArcadeButton,
	ascendButton: SuperheroTheme.ArcadeButton,
	detailsButton: SuperheroTheme.ArcadeButton,
	ultimateName: TextLabel,
	ultimateText: TextLabel,
	-- Flips the card between the ultimate, the passive and the team-up.
	abilitySwitch: AbilitySwitch.Switch,
}

export type HeroesMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	detailView: HeroDetailView.HeroDetailView,
	levelUpModal: LevelUpModal.LevelUpModal,
	ascendModal: AscendModal.AscendModal,
	skinsModal: SkinsModal.SkinsModal,
	ascensionsList: AscensionsList.AscensionsList,
	bondModal: BondModal.BondModal,
	originRing: OriginRing.OriginRing,
	tabs: { [TabName]: SuperheroTheme.ArcadeButton },
	activeTab: TabName,
	-- Left pages (TEAM / INDEX share the right-side Dossier)
	teamLeft: Frame,
	indexLeft: Frame,
	-- The UPGRADE screen and the EMBLEMS screen, and the one showing (nil when the menu is closed).
	upgradeHub: UpgradeHub.UpgradeHub,
	emblemsModal: SuperheroTheme.Modal,
	emblemAutoModal: EmblemAutoModal.EmblemAutoModal,
	teamSwap: TeamSwap.TeamSwap,
	teamUpModal: TeamUpModal.TeamUpModal,
	teamUpCallout: TeamUpCallout.TeamUpCallout,
	emblemsPage: EmblemsPage.EmblemsPage,
	screen: Screen?,
	-- The hero details EMBLEMS was opened from, which its back arrow goes back to (else UPGRADE).
	emblemsFrom: { heroId: string, form: "Base" | "Ascended" }?,
	-- Set when EMBLEMS was opened from outside the menu (the BAG's emblem token): its back arrow
	-- closes the menu and calls this.
	emblemsBack: (() -> ())?,
	gearModal: SuperheroTheme.Modal,
	gearPage: GearPage.GearPage,
	-- Set when GEAR was opened from outside the menu (the BAG's ore and materials): its back arrow
	-- closes the menu and calls this.
	gearBack: (() -> ())?,
	-- TEAM widgets
	teamPowerLabel: TextLabel,
	-- The saved team tabs (1 to 4), the EQUIPPED TEAM title shown on the active team, and SET
	-- ACTIVE in its place on another one.
	presetTabs: { SuperheroTheme.ArcadeButton },
	teamHeader: TextLabel,
	setActiveButton: SuperheroTheme.ArcadeButton,
	equipBestButton: SuperheroTheme.ArcadeButton,
	-- EQUIP BEST was asked for and the server hasn't answered yet.
	equipBestBusy: boolean,
	slots: { TeamSlot },
	teamSearch: TextBox,
	teamClassButton: SuperheroTheme.ArcadeButton,
	teamSortButton: SuperheroTheme.ArcadeButton,
	teamOriginButton: SuperheroTheme.ArcadeButton,
	teamHintLabel: TextLabel,
	-- Over the hint while it names the team's team-ups (`hintTeamUps`, from the left).
	teamHintLink: TextButton,
	-- Whether the screen is a phone's or a small tablet's (layoutHintLine).
	smallScreen: boolean,
	hintTeamUps: { TeamUpDefinitions.TeamUp },
	teamCountLabel: TextLabel,
	teamGrid: ScrollingFrame,
	teamTiles: { [string]: GridTile },
	bagCard: BagCard,
	-- INDEX widgets
	indexPage: IndexPage,
	indexPageTabs: { [IndexPage]: SuperheroTheme.ArcadeButton },
	indexPages: { [IndexPage]: Frame },
	teamUpsPage: TeamUpsPage.TeamUpsPage,
	collectionBar: CollectionBar.CollectionBar,
	indexSearch: TextBox,
	indexClassButton: SuperheroTheme.ArcadeButton,
	indexRarityButton: SuperheroTheme.ArcadeButton,
	indexOriginButton: SuperheroTheme.ArcadeButton,
	indexGrid: ScrollingFrame,
	indexTiles: { [string]: GridTile },
	-- Shared right-side inspector
	dossier: Dossier,
	-- State
	order: { string },
	view: PlayerView?,
	-- The team being put together: one entry per place (TeamSlots), TeamSlots.OPEN where it's open.
	draft: { string },
	-- The saved teams (the shown one is `draft` while it's shown), the one that fights, and the
	-- one shown.
	presets: { { string } },
	activePreset: number,
	shownPreset: number,
	selectedHero: string?,
	-- The selected hero was tapped in the roster grid, so its gold rim shows there and not on its
	-- team place. Otherwise the rim shows on its team place (or in the grid when it isn't on the team).
	selectedInGrid: boolean,
	drag: Drag?,
	-- When the last drag was dropped (os.clock).
	droppedAt: number,
	canLevelUp: boolean,
	teamRoleIdx: number,
	teamSortIdx: number,
	teamOriginIdx: number,
	indexRoleIdx: number,
	indexRarityIdx: number,
	indexOriginIdx: number,
}

local HeroesMenu = {}

local function owned(menu: HeroesMenu, heroId: string): HeroSave?
	local view = menu.view
	return if view then view.heroes[heroId] else nil
end

local function showCardArt(image: ImageLabel, heroId: string?, isOwned: boolean, ascended: boolean?, skin: string?)
	if heroId == nil then
		image.Image = ""
		image.BackgroundTransparency = 1
		return
	end
	-- A hero shows its skin, or its ascended form (HeroArt).
	local art = HeroArt.of(heroId, ascended, skin)
	local source = if art == nil then "" else art.card.image
	image.Image = source
	image.BackgroundTransparency = if source == "" then 0 else 1
	image.BackgroundColor3 = if isOwned then Skins.color(heroId, skin) else Color3.fromRGB(24, 24, 34)
	image.ImageColor3 = if isOwned then COLORS.White else Color3.fromRGB(14, 16, 24)
end

local function showEmblemBadge(image: ImageLabel, emblemId: string?)
	local valid = emblemId ~= nil and EmblemDefinitions[emblemId] ~= nil
	image.Visible = valid
	MenuKit.showEmblem(image, if valid then emblemId else nil)
end

local function setStarRow(starImages: { ImageLabel }, heroId: string?, dim: boolean)
	if heroId then
		MenuKit.showStars(starImages, HeroDefinitions[heroId].rarity, STAR_WIDTH)
	end
	for _, img in starImages do
		img.Visible = heroId ~= nil and img.Visible
		img.ImageTransparency = if dim then 0.55 else 0
	end
end

local function makeStarRow(parent: Instance, position: UDim2, size: UDim2, zIndex: number): { ImageLabel }
	local row = Instance.new("Frame")
	row.Name = "Stars"
	row.BackgroundTransparency = 1
	row.Position = position
	row.Size = size
	row.ZIndex = zIndex
	row.Parent = parent

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 1)
	layout.Parent = row

	local stars: { ImageLabel } = {}
	for idx = 1, HeroStats.MAX_STARS do
		local star =
			SuperheroTheme.icon(`Star{idx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(STAR_WIDTH, 0.95), row, true)
		star.Visible = false
		star.ZIndex = zIndex
		table.insert(stars, star)
	end
	return stars
end

local function makeSearchBox(parent: Instance, position: UDim2, size: UDim2): TextBox
	local wrap = Instance.new("Frame")
	wrap.Name = "SearchWrap"
	wrap.BackgroundColor3 = COLORS.Track
	wrap.BorderSizePixel = 0
	wrap.Position = position
	wrap.Size = size
	wrap.ZIndex = 6
	wrap.Parent = parent
	SuperheroTheme.corner(wrap, 3)
	SuperheroTheme.stroke(wrap, COLORS.Steel, 1.8)

	local box = Instance.new("TextBox")
	box.Name = "SearchInput"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromScale(0.06, 0.08)
	box.Size = UDim2.fromScale(0.88, 0.84)
	box.Font = Enum.Font.Arcade
	box.Text = ""
	box.PlaceholderText = "SEARCH HERO..."
	box.PlaceholderColor3 = COLORS.Muted
	box.TextColor3 = COLORS.White
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ZIndex = 7
	box.Parent = wrap
	return box
end

local function buildTeamSlot(index: number, parent: Frame): TeamSlot
	local width = 0.238
	local gap = 0.016
	-- Laid out as the battle shows the line (owner, 2026-12-11): the front, nearest the enemies, on
	-- the right, so place 1 (FRONT LEFT) is the rightmost card and place 4 (BACK RIGHT) the leftmost.
	local x = (TEAM_SIZE - index) * (width + gap)

	local button = Instance.new("TextButton")
	button.Name = `TeamSlot{index}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale(x, 0)
	button.Size = UDim2.fromScale(width, 1)
	button.ZIndex = 6
	button.Parent = parent
	SuperheroTheme.corner(button, 4)
	local rimGradient = SuperheroTheme.triGradient(button, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)
	local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2.2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = button
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.4)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Steel
	glow.BackgroundTransparency = 0.65
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(0.75, 0.4),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	glowGrad.Rotation = 90
	glowGrad.Parent = glow

	-- Position tag (FRONT 1 / BACK 1 / FRONT 2 / BACK 2)
	local tag = SuperheroTheme.text(
		"PosTag",
		TeamSlots.NAMES[index] or `SLOT {index}`,
		if index <= 2 then COLORS.GoldLight else COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.02),
		UDim2.fromScale(0.68, 0.15),
		plate,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	tag.TextTransparency = 0.1

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0.95, 0.03),
		UDim2.fromScale(0.22, 0.17),
		plate,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(1, 0)
	roleIcon.ZIndex = 9

	local originIcon =
		SuperheroTheme.icon("OriginIcon", "", UDim2.fromScale(0.95, 0.21), UDim2.fromScale(0.22, 0.17), plate, true)
	originIcon.AnchorPoint = Vector2.new(1, 0)
	originIcon.ZIndex = 9

	local emblemIcon =
		MenuKit.portrait("EmblemIcon", UDim2.fromScale(0.04, 0.19), UDim2.fromScale(0.28, 0.24), plate, true)
	emblemIcon.Visible = false
	emblemIcon.ZIndex = 9

	-- Full-body hero card artwork!
	local art = SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.84, 0.60), plate, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 8

	local levelLabel = SuperheroTheme.text(
		"Level",
		"",
		COLORS.White,
		UDim2.fromScale(0.50, 0.606),
		UDim2.fromScale(0.45, 0.12),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 9 }
	)

	local stars = makeStarRow(plate, UDim2.fromScale(0.06, 0.74), UDim2.fromScale(0.88, 0.11), 9)

	local nameLabel = SuperheroTheme.text(
		"Name",
		"EMPTY",
		COLORS.White,
		UDim2.fromScale(0.04, 0.855),
		UDim2.fromScale(0.92, 0.125),
		plate,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	-- TEAM-UP, over the grade, in the color its partner's has.
	local teamUpTag = SuperheroTheme.text(
		"TeamUp",
		"TEAM-UP",
		COLORS.White,
		UDim2.fromScale(0.05, 0.47),
		UDim2.fromScale(0.44, 0.1),
		plate,
		{ strokeThickness = 1.4, zIndex = 11 }
	)
	teamUpTag.BorderSizePixel = 0
	teamUpTag.Visible = false
	SuperheroTheme.corner(teamUpTag, 3)

	return {
		setGrade = SuperheroTheme.heroGradeBadge(plate, UDim2.fromScale(0.06, 0.585), UDim2.fromScale(0.32, 0.13), 10),
		button = button,
		teamUpTag = teamUpTag,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		plateGradient = plateGradient,
		glow = glow,
		roleIcon = roleIcon,
		originIcon = originIcon,
		emblemIcon = emblemIcon,
		art = art,
		stars = stars,
		nameLabel = nameLabel,
		levelLabel = levelLabel,
	}
end

local function buildGridTile(heroId: string, list: ScrollingFrame, showName: boolean): GridTile
	local button = Instance.new("TextButton")
	button.Name = heroId
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	local rimGradient = SuperheroTheme.triGradient(button, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)
	local rimStroke = SuperheroTheme.stroke(button, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = button
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Steel
	glow.BackgroundTransparency = 0.65
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	glowGrad.Rotation = 90
	glowGrad.Parent = glow

	-- `showName` makes the INDEX's wide info card: the art on the left, and on the right the name,
	-- stars, class and origin, ultimate and owned state (owner, 2026-12-11). Otherwise it's the
	-- TEAM grid's small card.
	local art = SuperheroTheme.icon(
		"Art",
		"",
		if showName then UDim2.fromScale(INDEX_ART_X, INDEX_ART_BOTTOM) else UDim2.fromScale(0.5, 0.43),
		if showName then UDim2.fromScale(INDEX_ART_WIDTH, INDEX_ART_HEIGHT) else UDim2.fromScale(0.90, 0.70),
		plate,
		false
	)
	art.AnchorPoint = if showName then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5)
	art.ZIndex = 8
	local sheet = SpriteSheets.heroes[heroId]
	if showName and sheet then
		-- The box takes the art's own shape, so the hero's feet sit on the floor instead of the art
		-- floating in the middle of a taller box.
		local shape = Instance.new("UIAspectRatioConstraint")
		shape.AspectRatio = sheet.card.size.X / sheet.card.size.Y
		shape.Parent = art
	end

	local roleIcon: ImageLabel
	local originIcon: ImageLabel
	local nameLabel: TextLabel? = nil
	local roleText: TextLabel? = nil
	local originText: TextLabel? = nil

	if showName then
		local def = HeroDefinitions[heroId]
		local roleColor = ROLE_COLORS[def.role] or COLORS.OffWhite
		local originColor = Origins.COLORS[def.origin] or COLORS.OffWhite

		roleIcon = SuperheroTheme.icon(
			"RoleIcon",
			UiIcons.Roles[def.role] or UiIcons.Roles.Tank,
			UDim2.fromScale(INDEX_INFO_X, 0.455),
			UDim2.fromScale(0.078, 0.118),
			plate,
			true
		)
		roleIcon.ZIndex = 9

		originIcon = SuperheroTheme.icon(
			"OriginIcon",
			UiIcons.Origins[def.origin],
			UDim2.fromScale(INDEX_INFO_X, 0.610),
			UDim2.fromScale(0.078, 0.118),
			plate,
			true
		)
		originIcon.ZIndex = 9

		local function infoText(name: string, text: string, color: Color3, y: number, x: number, w: number, h: number)
			local label = SuperheroTheme.text(
				name,
				text,
				color,
				UDim2.fromScale(x, y),
				UDim2.fromScale(w, h),
				plate,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 9 }
			)
			label.TextScaled = false
			label.TextWrapped = true
			return label
		end
		roleText = infoText(
			"Role",
			string.upper(def.role),
			roleColor,
			0.460,
			INDEX_INFO_X + 0.09,
			INDEX_INFO_WIDTH - 0.09,
			0.108
		)
		originText = infoText(
			"Origin",
			string.upper(def.origin),
			originColor,
			0.615,
			INDEX_INFO_X + 0.09,
			INDEX_INFO_WIDTH - 0.09,
			0.108
		)
	else
		roleIcon = SuperheroTheme.icon(
			"RoleIcon",
			UiIcons.Roles.Tank,
			UDim2.fromScale(0.95, 0.04),
			UDim2.fromScale(0.24, 0.18),
			plate,
			true
		)
		roleIcon.AnchorPoint = Vector2.new(1, 0)
		roleIcon.ZIndex = 9

		originIcon = SuperheroTheme.icon(
			"OriginIcon",
			UiIcons.Origins[HeroDefinitions[heroId].origin],
			UDim2.fromScale(0.95, 0.23),
			UDim2.fromScale(0.24, 0.18),
			plate,
			true
		)
		originIcon.AnchorPoint = Vector2.new(1, 0)
		originIcon.ZIndex = 9
	end

	-- The emblem badge on the left, under the checkmark (or lifted to the top-left when not on the
	-- team). TEAM cards only: INDEX shows no status but whether the hero is owned.
	local emblemIcon =
		MenuKit.portrait("EmblemIcon", UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.24, 0.18), plate, true)
	emblemIcon.Visible = false
	emblemIcon.ZIndex = 9

	-- On the team: a small emerald checkmark in the top-left corner (owner, 2026-12-11: the place's
	-- name in it was too big and covered too much). TEAM cards only.
	local checkBadge = Instance.new("Frame")
	checkBadge.Name = "EquippedBadge"
	checkBadge.AnchorPoint = Vector2.new(0, 0)
	checkBadge.Position = UDim2.fromScale(0.05, 0.04)
	checkBadge.Size = UDim2.fromScale(0.2, 0.2)
	checkBadge.BackgroundColor3 = COLORS.Emerald
	checkBadge.BorderSizePixel = 0
	checkBadge.Visible = false
	checkBadge.ZIndex = 10
	checkBadge.Parent = plate
	SuperheroTheme.corner(checkBadge, 2)
	SuperheroTheme.stroke(checkBadge, COLORS.Ink, 1.2)
	local checkSquare = Instance.new("UIAspectRatioConstraint")
	checkSquare.AspectRatio = 1
	checkSquare.Parent = checkBadge

	local checkImg = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.78, 0.78),
		checkBadge,
		true
	)
	checkImg.AnchorPoint = Vector2.new(0.5, 0.5)
	checkImg.ZIndex = 11

	-- Center padlock overlay when unowned in INDEX (on the hero's body there)
	local lockIcon = SuperheroTheme.icon(
		"Lock",
		UiIcons.Lock,
		if showName
			then UDim2.fromScale(INDEX_ART_X, INDEX_ART_BOTTOM - INDEX_ART_HEIGHT * 0.45)
			else UDim2.fromScale(0.5, 0.44),
		if showName then UDim2.fromScale(0.2, 0.3) else UDim2.fromScale(0.36, 0.28),
		plate,
		true
	)
	lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	lockIcon.Visible = false
	lockIcon.ZIndex = 10

	-- On INDEX this is the owned line ("OWNED" or "NOT RECRUITED").
	local levelLabel = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		if showName then UDim2.fromScale(INDEX_INFO_X, 0.825) else UDim2.fromScale(0.42, 0.666),
		if showName then UDim2.fromScale(INDEX_INFO_WIDTH, 0.108) else UDim2.fromScale(0.54, 0.135),
		plate,
		{
			align = if showName then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
			strokeThickness = 1.3,
			zIndex = 9,
		}
	)

	local stars = makeStarRow(
		plate,
		if showName then UDim2.fromScale(INDEX_INFO_X, 0.305) else UDim2.fromScale(0.05, 0.835),
		if showName then UDim2.fromScale(INDEX_INFO_WIDTH * 0.78, 0.11) else UDim2.fromScale(0.90, 0.13),
		9
	)

	if showName then
		local def = HeroDefinitions[heroId]
		local starLayout = (stars[1].Parent :: Instance):FindFirstChildOfClass("UIListLayout")
		if starLayout then
			starLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		end
		local label = SuperheroTheme.text(
			"Name",
			string.upper(def.name),
			COLORS.White,
			UDim2.fromScale(INDEX_INFO_X, 0.035),
			UDim2.fromScale(INDEX_INFO_WIDTH, 0.265),
			plate,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.9, zIndex = 9 }
		)
		label.TextScaled = false
		label.TextWrapped = true
		nameLabel = label
		levelLabel.TextScaled = false
		levelLabel.TextWrapped = true
	end

	-- INDEX's IN BAG tag, over the hero's feet: copies waiting in BAG > HEROES.
	local bagTag: Frame? = nil
	local bagText: TextLabel? = nil
	if showName then
		local tag = Instance.new("Frame")
		tag.Name = "InBag"
		tag.AnchorPoint = Vector2.new(0.5, 1)
		tag.Position = UDim2.fromScale(INDEX_ART_X, 0.965)
		tag.Size = UDim2.fromScale(0.42, 0.155)
		tag.BackgroundColor3 = COLORS.AmberDeep
		tag.BorderSizePixel = 0
		tag.Visible = false
		tag.ZIndex = 11
		tag.Parent = plate
		SuperheroTheme.corner(tag, 3)
		SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)
		local bagIcon =
			SuperheroTheme.icon("Bag", UiIcons.Bag, UDim2.fromScale(0.03, 0.5), UDim2.fromScale(0.2, 1.1), tag, true)
		bagIcon.AnchorPoint = Vector2.new(0, 0.5)
		bagIcon.ZIndex = 12
		bagText = SuperheroTheme.text(
			"Text",
			"IN BAG",
			COLORS.White,
			UDim2.fromScale(0.24, 0.12),
			UDim2.fromScale(0.73, 0.76),
			tag,
			{ strokeThickness = 1.3, zIndex = 12 }
		)
		bagTag = tag
	end

	return {
		heroId = heroId,
		setGrade = SuperheroTheme.heroGradeBadge(
			plate,
			if showName then UDim2.fromScale(0.045, 0.05) else UDim2.fromScale(0.06, 0.655),
			if showName then UDim2.fromScale(0.17, 0.135) else UDim2.fromScale(0.32, 0.135),
			10
		),
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		plateGradient = plateGradient,
		glow = glow,
		art = art,
		roleIcon = roleIcon,
		originIcon = originIcon,
		emblemIcon = emblemIcon,
		checkBadge = checkBadge,
		lockIcon = lockIcon,
		stars = stars,
		levelLabel = levelLabel,
		nameLabel = nameLabel,
		roleText = roleText,
		originText = originText,
		bagTag = bagTag,
		bagText = bagText,
	}
end

local function buildBagCard(list: ScrollingFrame): BagCard
	local button = Instance.new("TextButton")
	button.Name = "BagCopies"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.Visible = false
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	SuperheroTheme.stroke(button, COLORS.Ink, 2)
	local rimGradient = SuperheroTheme.triGradient(button, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 7
	plate.Parent = button
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate

	local bagIcon =
		SuperheroTheme.icon("Bag", UiIcons.Bag, UDim2.fromScale(0.5, 0.41), UDim2.fromScale(0.86, 0.72), plate, true)
	bagIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	bagIcon.ZIndex = 9
	local countLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.42, 0.63),
		UDim2.fromScale(0.53, 0.2),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 2, zIndex = 10 }
	)
	SuperheroTheme.text(
		"Title",
		"SECRET & DIVINE",
		COLORS.White,
		UDim2.fromScale(0.04, 0.85),
		UDim2.fromScale(0.92, 0.12),
		plate,
		{ strokeThickness = 1.3, zIndex = 10 }
	)

	return {
		button = button,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		glow = glow,
		countLabel = countLabel,
	}
end

local function buildStatRow(
	parent: Instance,
	name: string,
	iconImage: string,
	labelText: string,
	valueColor: Color3,
	yScale: number
): TextLabel
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundColor3 = COLORS.Inset
	row.BackgroundTransparency = 0.22
	row.BorderSizePixel = 0
	row.Position = UDim2.fromScale(0, yScale)
	row.Size = UDim2.fromScale(1, 0.185)
	row.ZIndex = 7
	row.Parent = parent
	SuperheroTheme.corner(row, 2)
	SuperheroTheme.stroke(row, COLORS.Ink, 1.2)

	local icon =
		SuperheroTheme.icon("Icon", iconImage, UDim2.fromScale(0.04, 0.5), UDim2.fromScale(0.18, 0.78), row, true)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.ZIndex = 8

	SuperheroTheme.text(
		"Tag",
		labelText,
		COLORS.Muted,
		UDim2.fromScale(0.24, 0.14),
		UDim2.fromScale(0.28, 0.72),
		row,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)

	return SuperheroTheme.text(
		"Value",
		"0",
		valueColor,
		UDim2.fromScale(0.50, 0.10),
		UDim2.fromScale(0.46, 0.80),
		row,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 8 }
	)
end

local function buildDossier(content: Frame, onTeamUp: (teamUp: TeamUpDefinitions.TeamUp) -> ()): Dossier
	local panel = SuperheroTheme.panel({
		name = "HeroDossier",
		position = UDim2.fromScale(0.652, 0.082),
		size = UDim2.fromScale(0.348, 0.918),
		parent = content,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = Color3.fromRGB(26, 38, 72),
		bodyBottom = Color3.fromRGB(13, 20, 42),
		rimPixels = 3,
		rivets = false,
		zIndex = 5,
	})
	local box = panel.body

	-- Header bar: Hero Name + Rarity pill
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = COLORS.Inset
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.Position = UDim2.fromScale(0.025, 0.015)
	header.Size = UDim2.fromScale(0.95, 0.082)
	header.ZIndex = 6
	header.Parent = box
	SuperheroTheme.corner(header, 3)

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.63, 0.80),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "Rarity",
		position = UDim2.fromScale(0.69, 0.16),
		size = UDim2.fromScale(0.28, 0.68),
		parent = header,
		cornerPixels = 3,
		strokeThickness = 1.6,
		textStrokeThickness = 1.6,
		zIndex = 7,
	})

	-- Upper Split: Left Comic Stage (portrait + stars) & Right Stat Sheet
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.Inset
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromScale(0.03, 0.112)
	stage.Size = UDim2.fromScale(0.45, 0.345)
	stage.ClipsDescendants = true
	stage.ZIndex = 6
	stage.Parent = box
	SuperheroTheme.corner(stage, 4)
	SuperheroTheme.stroke(stage, COLORS.Ink, 2)

	local stageGlow = Instance.new("Frame")
	stageGlow.Name = "Glow"
	stageGlow.BackgroundColor3 = COLORS.Gold
	stageGlow.BackgroundTransparency = 0.6
	stageGlow.BorderSizePixel = 0
	stageGlow.Size = UDim2.fromScale(1, 1)
	stageGlow.ZIndex = 6
	stageGlow.Parent = stage
	local stageGrad = Instance.new("UIGradient")
	stageGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.88),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	stageGrad.Rotation = 90
	stageGrad.Parent = stageGlow

	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.88, 0.78), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 7

	-- Class icon in top-left of portrait stage, symmetrical with Origin icon on the top-right.
	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0.05, 0.04),
		UDim2.fromScale(0.24, 0.2),
		stage,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0)
	roleIcon.ZIndex = 9
	local roleAspect = Instance.new("UIAspectRatioConstraint")
	roleAspect.AspectRatio = 1
	roleAspect.Parent = roleIcon

	local setGrade = SuperheroTheme.heroGradeBadge(stage, UDim2.fromScale(0.05, 0.27), UDim2.fromScale(0.32, 0.15), 9)

	local originButton = Instance.new("ImageButton")
	originButton.Name = "Origin"
	originButton.BackgroundTransparency = 1
	originButton.BorderSizePixel = 0
	originButton.AutoButtonColor = true
	originButton.ResampleMode = Enum.ResamplerMode.Pixelated
	originButton.ScaleType = Enum.ScaleType.Fit
	originButton.AnchorPoint = Vector2.new(1, 0)
	originButton.Position = UDim2.fromScale(0.95, 0.04)
	originButton.Size = UDim2.fromScale(0.24, 0.2)
	originButton.ZIndex = 9
	originButton.Parent = stage
	local originAspect = Instance.new("UIAspectRatioConstraint")
	originAspect.AspectRatio = 1
	originAspect.Parent = originButton

	local emblemIcon =
		MenuKit.portrait("EmblemIcon", UDim2.fromScale(0.95, 0.26), UDim2.fromScale(0.28, 0.24), stage, true)
	emblemIcon.AnchorPoint = Vector2.new(1, 0)
	emblemIcon.Visible = false
	emblemIcon.ZIndex = 9

	local stars = makeStarRow(stage, UDim2.fromScale(0.05, 0.84), UDim2.fromScale(0.90, 0.14), 8)

	-- Right Stat Column beside stage
	local statsCol = Instance.new("Frame")
	statsCol.Name = "StatsCol"
	statsCol.BackgroundTransparency = 1
	statsCol.Position = UDim2.fromScale(0.505, 0.112)
	statsCol.Size = UDim2.fromScale(0.465, 0.345)
	statsCol.ZIndex = 6
	statsCol.Parent = box

	local levelLabel = SuperheroTheme.text(
		"Level",
		"LV 1 / 100",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.0),
		UDim2.fromScale(0.58, 0.14),
		statsCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)

	local combatTag = SuperheroTheme.text(
		"Combat",
		"MELEE",
		COLORS.CyanLight,
		UDim2.fromScale(0.58, 0.01),
		UDim2.fromScale(0.42, 0.125),
		statsCol,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 7 }
	)

	local xpMeter = SuperheroTheme.meter({
		name = "Xp",
		position = UDim2.fromScale(0, 0.16),
		size = UDim2.fromScale(1, 0.13),
		parent = statsCol,
		fillLight = COLORS.EmeraldLight,
		fillMain = COLORS.Emerald,
		text = "0 / 100 XP",
		zIndex = 7,
	})

	local hpValue = buildStatRow(statsCol, "HpRow", UiIcons.Hp, "HP", COLORS.EmeraldLight, 0.32)
	local atkValue = buildStatRow(statsCol, "AtkRow", UiIcons.Atk, "ATK", COLORS.CyanLight, 0.525)
	local pwrValue = buildStatRow(statsCol, "PwrRow", UiIcons.Power, "PWR", COLORS.GoldLight, 0.73)

	local extraStats = SuperheroTheme.text(
		"ExtraStats",
		"SPD 1.0/S  •  CRIT 10%",
		COLORS.Muted,
		UDim2.fromScale(0, 0.925),
		UDim2.fromScale(1, 0.085),
		statsCol,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 7 }
	)

	-- Action Row: REMOVE / EQUIP button + LEVEL UP button
	local equipButton = SuperheroTheme.arcadeButton({
		name = "EquipButton",
		text = "EQUIP",
		position = UDim2.fromScale(0.03, 0.472),
		size = UDim2.fromScale(0.45, 0.098),
		parent = box,
		palette = EQUIP_PALETTE,
		zIndex = 7,
	})

	local levelUpButton = SuperheroTheme.arcadeButton({
		name = "LevelUpButton",
		text = "LEVEL UP",
		position = UDim2.fromScale(0.51, 0.472),
		size = UDim2.fromScale(0.46, 0.098),
		parent = box,
		palette = UPGRADE_READY_PALETTE,
		zIndex = 7,
	})

	-- Ultimate Ability Dossier Card
	local ultBox = Instance.new("Frame")
	ultBox.Name = "UltimateBox"
	ultBox.BackgroundColor3 = COLORS.Inset
	ultBox.BackgroundTransparency = 0.18
	ultBox.BorderSizePixel = 0
	ultBox.Position = UDim2.fromScale(0.03, 0.585)
	ultBox.Size = UDim2.fromScale(0.94, 0.275)
	ultBox.ZIndex = 6
	ultBox.Parent = box
	SuperheroTheme.stroke(ultBox, COLORS.Steel, 1.5)

	local ultAccent = Instance.new("Frame")
	ultAccent.Name = "Accent"
	ultAccent.BackgroundColor3 = COLORS.Gold
	ultAccent.BorderSizePixel = 0
	ultAccent.Size = UDim2.new(0, 4, 1, 0)
	ultAccent.ZIndex = 7
	ultAccent.Parent = ultBox

	local ultBolt = SuperheroTheme.icon(
		"Bolt",
		UiIcons.Power,
		UDim2.fromScale(0.04, 0.30),
		UDim2.fromScale(0.10, 0.19),
		ultBox,
		true
	)
	ultBolt.ZIndex = 7

	local ultimateName = SuperheroTheme.text(
		"UltName",
		"ULTIMATE",
		COLORS.GoldLight,
		UDim2.fromScale(0.14, 0.29),
		UDim2.fromScale(0.82, 0.20),
		ultBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)

	local ultimateText = SuperheroTheme.text(
		"UltDesc",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.51),
		UDim2.fromScale(0.91, 0.44),
		ultBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	ultimateText.TextWrapped = true
	ultimateText.TextYAlignment = Enum.TextYAlignment.Top
	local abilitySwitch = AbilitySwitch.new({
		card = ultBox,
		nameLabel = ultimateName,
		descLabel = ultimateText,
		position = UDim2.fromScale(0.04, 0.05),
		size = UDim2.fromScale(0.92, 0.21),
		zIndex = 8,
		onChange = function(side: AbilitySwitch.Side)
			ultAccent.BackgroundColor3 = if side == "Passive"
				then COLORS.Purple
				elseif side == "TeamUp" then COLORS.Cyan
				else COLORS.Gold
			ultBolt.Image = if side == "Passive"
				then UiIcons.Spark
				elseif side == "TeamUp" then UiIcons.Bond
				else UiIcons.Power
		end,
		onTeamUp = onTeamUp,
	})

	-- ASCEND opens the preview. DETAILS opens the hero's current form.
	local ascendButton = SuperheroTheme.arcadeButton({
		name = "AscendButton",
		text = "ASCEND",
		position = UDim2.fromScale(0.03, 0.878),
		size = UDim2.fromScale(0.45, 0.104),
		parent = box,
		palette = ASCEND_PALETTE,
		icon = UiIcons.Lock,
		zIndex = 7,
	})

	local detailsButton = SuperheroTheme.arcadeButton({
		name = "DetailsButton",
		text = "DETAILS",
		position = UDim2.fromScale(0.51, 0.878),
		size = UDim2.fromScale(0.46, 0.104),
		parent = box,
		palette = DETAILS_PALETTE,
		zIndex = 7,
	})

	return {
		root = panel.root,
		roleIcon = roleIcon,
		nameLabel = nameLabel,
		rarityBadge = rarityBadge,
		setGrade = setGrade,
		stageGlow = stageGlow,
		picture = picture,
		originButton = originButton,
		emblemIcon = emblemIcon,
		stars = stars,
		levelLabel = levelLabel,
		xpMeter = xpMeter,
		combatTag = combatTag,
		hpValue = hpValue,
		atkValue = atkValue,
		pwrValue = pwrValue,
		extraStats = extraStats,
		equipButton = equipButton,
		levelUpButton = levelUpButton,
		ascendButton = ascendButton,
		detailsButton = detailsButton,
		ultimateName = ultimateName,
		ultimateText = ultimateText,
		abilitySwitch = abilitySwitch,
	}
end

-- The INDEX cards' text: names in up to two lines; class, origin, and owned lines in one compact size.
local function fitIndexCards(tiles: { [string]: GridTile }, tileW: number, tileH: number)
	local names, roles, origins, owns = {}, {}, {}, {}
	for _, tile in tiles do
		if tile.nameLabel and tile.roleText and tile.originText then
			table.insert(names, tile.nameLabel)
			table.insert(roles, tile.roleText)
			table.insert(origins, tile.originText)
			table.insert(owns, tile.levelLabel)
		end
	end
	-- The plate is inset 3px on each side.
	local plateW, plateH = tileW - 6, tileH - 6
	MenuKit.fitShared(names, plateW, plateH, 2)
	MenuKit.fitShared(roles, plateW, plateH, 1)
	MenuKit.fitShared(origins, plateW, plateH, 1)
	MenuKit.fitShared(owns, plateW, plateH, 1)
	-- Class, origin, and owned lines all share a smaller compact size below the hero's name.
	if names[1] and roles[1] and origins[1] and owns[1] then
		local maxSub = math.max(math.floor(names[1].TextSize * 0.78), 8)
		local small = math.min(roles[1].TextSize, origins[1].TextSize, owns[1].TextSize, maxSub)
		for _, label in roles do
			label.TextSize = small
		end
		for _, label in origins do
			label.TextSize = small
		end
		for _, label in owns do
			label.TextSize = small
		end
	end
end

local function layoutScrollGrid(
	list: ScrollingFrame,
	panelScale: UIScale,
	tiles: { [string]: GridTile },
	visibleOrder: { string },
	columns: number,
	aspect: number,
	-- A card before the heroes' (TEAM's BagCard), or nil.
	first: GuiObject?
)
	local scale = math.max(panelScale.Scale, 0.01)
	local width = (list.AbsoluteSize.X - list.ScrollBarThickness) / scale
	if width <= 0 then
		return
	end
	local visibleSet: { [string]: boolean } = {}
	for _, id in visibleOrder do
		visibleSet[id] = true
	end
	for heroId, tile in tiles do
		tile.button.Visible = visibleSet[heroId] == true
	end
	local gap = width * GRID_GAP
	local tileW = (width - gap * (columns + 1)) / columns
	local tileH = tileW / aspect
	local buttons: { GuiObject } = {}
	if first then
		table.insert(buttons, first)
	end
	for _, heroId in visibleOrder do
		table.insert(buttons, tiles[heroId].button)
	end
	for index, btn in buttons do
		local col = (index - 1) % columns
		local row = (index - 1) // columns
		btn.Position = UDim2.fromOffset(gap + col * (tileW + gap), gap + row * (tileH + gap))
		btn.Size = UDim2.fromOffset(tileW, tileH)
	end
	local rows = math.ceil(#buttons / columns)
	list.CanvasSize = UDim2.fromOffset(0, gap + rows * (tileH + gap))
	fitIndexCards(tiles, tileW, tileH)
end

-- `inBag`: the hero's unused copies in the BAG (INDEX shows them).
local function applyTileStyle(
	tile: GridTile,
	hero: HeroSave?,
	slotIndex: number?,
	selected: boolean,
	emblemId: string?,
	inBag: number
)
	local def = HeroDefinitions[tile.heroId]
	local isOwned = hero ~= nil

	local skin = if hero then hero.skin else nil
	showCardArt(tile.art, tile.heroId, isOwned or inBag > 0, hero ~= nil and hero.ascended, skin)
	if tile.bagTag and tile.bagText then
		tile.bagTag.Visible = inBag > 0
		tile.bagText.Text = `IN BAG x{inBag}`
	end
	tile.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
	tile.roleIcon.ImageTransparency = if isOwned then 0 else 0.45
	tile.originIcon.ImageTransparency = if isOwned then 0 else 0.45
	local onTeam = slotIndex ~= nil
	showEmblemBadge(tile.emblemIcon, if isOwned then emblemId else nil)
	tile.emblemIcon.Position = if onTeam then UDim2.fromScale(0.05, 0.23) else UDim2.fromScale(0.05, 0.04)
	tile.lockIcon.Visible = not isOwned and inBag == 0
	tile.checkBadge.Visible = onTeam
	tile.setGrade(if hero then hero.grade else 0)

	SuperheroTheme.styleRarityGlow(tile.glow, def.rarity, isOwned)
	SuperheroTheme.styleCard(
		tile.glow,
		tile.art,
		if isOwned then def.rarity else nil,
		if tile.nameLabel then "Index" else "Hero"
	)
	if isOwned then
		SuperheroTheme.styleRarityPlate(tile.plateGradient, def.rarity)
	else
		tile.plateGradient.Rotation = 90
		tile.plateGradient.Color = ColorSequence.new(COLORS.DownPlateTop, COLORS.Track)
	end

	if tile.roleText then
		-- An INDEX card: owned status + class & origin rows.
		local roleColor = ROLE_COLORS[def.role] or COLORS.OffWhite
		tile.levelLabel.Text = if hero then "OWNED" elseif inBag > 0 then "READY TO USE" else "NOT RECRUITED"
		tile.levelLabel.TextColor3 = if isOwned
			then COLORS.EmeraldLight
			elseif inBag > 0 then COLORS.GoldLight
			else COLORS.Muted
		tile.roleText.TextColor3 = if isOwned then roleColor else COLORS.Muted
	else
		tile.levelLabel.Text = if hero then `LV {hero.level}` else "LOCKED"
		tile.levelLabel.TextColor3 = if isOwned then COLORS.GoldLight else COLORS.Muted
	end
	if tile.nameLabel then
		-- An ascended hero goes by its ascended name (docs/ASCENSION.md).
		tile.nameLabel.Text = string.upper(HeroStats.displayName(tile.heroId, hero ~= nil and hero.ascended))
		tile.nameLabel.TextColor3 = if isOwned then COLORS.White else COLORS.Muted
	end
	if tile.originText then
		local originColor = Origins.COLORS[def.origin] or COLORS.OffWhite
		tile.originText.TextColor3 = if isOwned then originColor else COLORS.Muted
	end
	setStarRow(tile.stars, tile.heroId, not isOwned)

	if selected then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	elseif isOwned then
		SuperheroTheme.styleRarityRim(tile.rimGradient, def.rarity)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	else
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 1.6
	end
end

local function refreshTabs(menu: HeroesMenu)
	for tabName, btn in menu.tabs do
		btn.setPalette(if tabName == menu.activeTab then TAB_ACTIVE_PALETTE else TAB_IDLE_PALETTE)
	end
	menu.teamLeft.Visible = menu.activeTab == "Team"
	menu.indexLeft.Visible = menu.activeTab == "Index"
	-- INDEX has no dossier: its grid takes the full width, and a tap opens the hero's details.
	menu.dossier.root.Visible = menu.activeTab ~= "Index"
	for page, frame in menu.indexPages do
		frame.Visible = page == menu.indexPage
		menu.indexPageTabs[page].setPalette(if page == menu.indexPage then DETAILS_PALETTE else DISABLED_PALETTE)
	end
end

-- The hero in team place `index`, or nil when it's open.
local function heroAt(menu: HeroesMenu, index: number): string?
	local heroId = menu.draft[index]
	return if heroId and heroId ~= TeamSlots.OPEN then heroId else nil
end

local function refreshSlots(menu: HeroesMenu)
	local view = menu.view
	local teamUps = TeamUps.active(menu.draft)
	for index, slot in menu.slots do
		local heroId = heroAt(menu, index)
		local pair = if heroId then table.find(teamUps, TeamUps.of(heroId) :: any) else nil
		slot.teamUpTag.Visible = pair ~= nil
		if pair then
			slot.teamUpTag.BackgroundColor3 = TEAM_UP_COLORS[pair]
			slot.teamUpTag.BackgroundTransparency = 0
		end
		local hero = if heroId then owned(menu, heroId) else nil
		local selected = heroId ~= nil and menu.selectedHero == heroId and not menu.selectedInGrid
		slot.setGrade(if hero then hero.grade else 0)
		showCardArt(slot.art, heroId, true, hero ~= nil and hero.ascended, if hero then hero.skin else nil)
		if heroId then
			local def = HeroDefinitions[heroId]
			slot.roleIcon.Visible = true
			slot.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
			slot.originIcon.Visible = true
			slot.originIcon.Image = UiIcons.Origins[def.origin]
			showEmblemBadge(slot.emblemIcon, if view then view.emblems[heroId] else nil)
			SuperheroTheme.styleRarityGlow(slot.glow, def.rarity, true)
			SuperheroTheme.styleCard(slot.glow, slot.art, def.rarity, "Team")
			SuperheroTheme.styleRarityPlate(slot.plateGradient, def.rarity)
			slot.nameLabel.Text = string.upper(HeroStats.displayName(heroId :: string, hero ~= nil and hero.ascended))
			slot.nameLabel.TextColor3 = COLORS.White
			slot.levelLabel.Text = if hero then `LV {hero.level}` else ""
			setStarRow(slot.stars, heroId, false)
			if selected then
				SuperheroTheme.stopRarityShimmer(slot.rimGradient)
				slot.rimGradient.Rotation = 90
				slot.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
				slot.rimStroke.Color = COLORS.GoldLight
				slot.rimStroke.Thickness = 3
			else
				SuperheroTheme.styleRarityRim(slot.rimGradient, def.rarity)
				slot.rimStroke.Color = COLORS.Ink
				slot.rimStroke.Thickness = 2.2
			end
		else
			slot.roleIcon.Visible = false
			slot.originIcon.Visible = false
			showEmblemBadge(slot.emblemIcon, nil)
			SuperheroTheme.styleRarityGlow(slot.glow, "Rare", false)
			SuperheroTheme.styleCard(slot.glow, slot.art, nil, "Team")
			slot.plateGradient.Rotation = 90
			slot.plateGradient.Color = ColorSequence.new(COLORS.PlateTop, COLORS.Inset)
			slot.nameLabel.Text = "OPEN SLOT"
			slot.nameLabel.TextColor3 = COLORS.Muted
			slot.levelLabel.Text = ""
			setStarRow(slot.stars, nil, true)
			SuperheroTheme.stopRarityShimmer(slot.rimGradient)
			slot.rimGradient.Rotation = 90
			slot.rimGradient.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
			slot.rimStroke.Color = COLORS.Ink
			slot.rimStroke.Thickness = 2
		end
	end
	-- Where a dragged hero would land.
	local drag = menu.drag
	local target = if drag and drag.started then drag.target else nil
	if target then
		local slot = menu.slots[target]
		SuperheroTheme.stopRarityShimmer(slot.rimGradient)
		slot.rimGradient.Rotation = 90
		slot.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		slot.rimStroke.Color = COLORS.GoldLight
		slot.rimStroke.Thickness = 4
	end
end

-- TEAM's shared card: every unused Secret and Divine copy, whatever the filters say. Returns it to
-- lay out first, or nil when the BAG has none.
local function refreshBagCard(menu: HeroesMenu, view: PlayerView): GuiObject?
	local card = menu.bagCard
	local total = 0
	-- The card takes the look of the rarest copy.
	local rarity = "Secret"
	for heroId, count in view.heroItems do
		local def = HeroDefinitions[heroId]
		if count > 0 and def then
			total += count
			if def.rarity == "Divine" then
				rarity = "Divine"
			end
		end
	end
	card.button.Visible = total > 0
	if total == 0 then
		return nil
	end
	SuperheroTheme.styleRarityGlow(card.glow, rarity, true)
	SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
	SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	card.countLabel.Text = `x{total}`
	return card.button
end

local function refreshTeamGrid(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	local query = string.lower(menu.teamSearch.Text)
	local roleFilter = ROLE_FILTERS[menu.teamRoleIdx]
	local sortMode = SORT_MODES[menu.teamSortIdx]
	local originFilter = ORIGIN_FILTERS[menu.teamOriginIdx]

	menu.teamClassButton.setText(`CLASS: {string.upper(roleFilter)}`)
	menu.teamSortButton.setText(`SORT: {sortMode}`)
	menu.teamOriginButton.setText(`ORIGIN: {string.upper(originFilter)}`)

	local list: { string } = {}
	local ownedCount = 0
	for _, heroId in menu.order do
		local hero = view.heroes[heroId]
		if hero then
			ownedCount += 1
			local def = HeroDefinitions[heroId]
			local matchesRole = roleFilter == "ALL" or def.role == roleFilter
			local matchesOrigin = originFilter == "ALL" or def.origin == originFilter
			local matchesQuery = query == ""
				or string.find(string.lower(def.name), query, 1, true) ~= nil
				or string.find(string.lower(def.ascendedName or ""), query, 1, true) ~= nil
			if matchesRole and matchesOrigin and matchesQuery then
				table.insert(list, heroId)
			end
		end
	end

	local gear = EmblemStats.heroBonuses(
		view.gear,
		view.emblems,
		view.heroes,
		PetStats.equippedPassive(view.pets, view.equippedPet)
	)
	table.sort(list, function(a: string, b: string): boolean
		local ha, hb = view.heroes[a], view.heroes[b]
		if sortMode == "LEVEL" then
			if ha.level ~= hb.level then
				return ha.level > hb.level
			end
		elseif sortMode == "POWER" then
			local pa = HeroStats.power(a, ha.level, ha.grade, gear[a], ha.ascended)
			local pb = HeroStats.power(b, hb.level, hb.grade, gear[b], hb.ascended)
			if pa ~= pb then
				return pa > pb
			end
		elseif sortMode == "NAME" then
			return HeroDefinitions[a].name < HeroDefinitions[b].name
		end
		local ra = MenuKit.RARITY_RANK[HeroDefinitions[a].rarity] or 0
		local rb = MenuKit.RARITY_RANK[HeroDefinitions[b].rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return HeroDefinitions[a].name < HeroDefinitions[b].name
	end)

	for _, heroId in list do
		local tile = menu.teamTiles[heroId]
		if tile then
			applyTileStyle(
				tile,
				view.heroes[heroId],
				table.find(menu.draft, heroId),
				menu.selectedHero == heroId and (menu.selectedInGrid or table.find(menu.draft, heroId) == nil),
				view.emblems[heroId],
				0
			)
		end
	end
	layoutScrollGrid(
		menu.teamGrid,
		menu.modal.panelScale,
		menu.teamTiles,
		list,
		GRID_COLUMNS,
		TILE_ASPECT,
		refreshBagCard(menu, view)
	)

	menu.teamPowerLabel.Text = SuperheroTheme.withCommas(HeroStats.teamPower(menu.draft, view.heroes, gear))
	local drag = menu.drag
	local members = TeamSlots.count(menu.draft)
	local teamUps = TeamUps.active(menu.draft)
	local teamUpWords = {}
	for _, teamUp in teamUps do
		-- Underlined: a tap on it opens the TEAM-UP screen.
		local name = StatusEffects.escape(string.upper(teamUp.name))
		-- Two with their stats would be tiny on a phone, so there it's just the names.
		local short = menu.smallScreen and #teamUps > 1
		table.insert(teamUpWords, if short then `<u>{name}</u>` else `<u>{name}</u>: {TeamUps.statText(teamUp)}`)
	end
	local dragging = drag ~= nil and drag.started
	menu.hintTeamUps = teamUps
	menu.teamHintLink.Visible = #teamUps > 0 and not dragging
	menu.teamHintLabel.RichText = menu.teamHintLink.Visible
	if drag and drag.started then
		if drag.target then
			menu.teamHintLabel.Text = `LET GO TO PUT THEM IN {TeamSlots.NAMES[drag.target]}`
			menu.teamHintLabel.TextColor3 = COLORS.GoldLight
		elseif drag.fromSlot and drag.overGrid then
			menu.teamHintLabel.Text = if members > 1
				then "LET GO TO TAKE THEM OFF THE TEAM"
				else "YOUR LAST HERO STAYS ON THE TEAM"
			menu.teamHintLabel.TextColor3 = COLORS.CrimsonLight
		else
			menu.teamHintLabel.Text = "DROP ON A TEAM SLOT"
			menu.teamHintLabel.TextColor3 = COLORS.OffWhite
		end
	elseif #teamUps > 0 then
		menu.teamHintLabel.Text = table.concat(teamUpWords, "   •   ")
		menu.teamHintLabel.TextColor3 = COLORS.CyanLight
	elseif members < TEAM_SIZE then
		menu.teamHintLabel.Text = if menu.smallScreen
			then "OPEN SLOT: DRAG A HERO IN"
			else "OPEN SLOT: DRAG A HERO IN, OR PICK ONE AND TAP EQUIP"
		menu.teamHintLabel.TextColor3 = COLORS.EmeraldLight
	else
		menu.teamHintLabel.Text = if menu.smallScreen
			then "DRAG OR TAP A HERO"
			else "DRAG HEROES ONTO THE TEAM, OR TAP ONE TO INSPECT"
		menu.teamHintLabel.TextColor3 = COLORS.Muted
	end
	menu.teamCountLabel.Text = `TEAM {members}/{TEAM_SIZE}  •  OWNED {ownedCount}/{#menu.order}`
end

local function refreshIndexGrid(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	local query = string.lower(menu.indexSearch.Text)
	local roleFilter = ROLE_FILTERS[menu.indexRoleIdx]
	local rarityFilter = RARITY_FILTERS[menu.indexRarityIdx]
	local originFilter = ORIGIN_FILTERS[menu.indexOriginIdx]

	menu.indexClassButton.setText(`CLASS: {string.upper(roleFilter)}`)
	menu.indexRarityButton.setText(`RARITY: {string.upper(rarityFilter)}`)
	menu.indexOriginButton.setText(`ORIGIN: {string.upper(originFilter)}`)

	local ownedRarities: { string } = {}
	local visible: { string } = {}
	for _, heroId in menu.order do
		local def = HeroDefinitions[heroId]
		if view.heroes[heroId] then
			table.insert(ownedRarities, def.rarity)
		end
		local matchesRole = roleFilter == "ALL" or def.role == roleFilter
		local matchesRarity = rarityFilter == "ALL" or def.rarity == rarityFilter
		local matchesOrigin = originFilter == "ALL" or def.origin == originFilter
		local matchesQuery = query == ""
			or string.find(string.lower(def.name), query, 1, true) ~= nil
			or string.find(string.lower(def.ascendedName or ""), query, 1, true) ~= nil
		if matchesRole and matchesRarity and matchesOrigin and matchesQuery then
			table.insert(visible, heroId)
		end
	end

	CollectionBar.set(menu.collectionBar, ownedRarities)

	for _, heroId in visible do
		local tile = menu.indexTiles[heroId]
		if tile then
			-- No selected look: INDEX has no dossier, a tap opens the hero's details instead. And no
			-- team or emblem badge: INDEX only says whether the hero is owned or in the BAG.
			applyTileStyle(tile, view.heroes[heroId], nil, false, nil, view.heroItems[heroId] or 0)
		end
	end
	layoutScrollGrid(
		menu.indexGrid,
		menu.modal.panelScale,
		menu.indexTiles,
		visible,
		INDEX_GRID_COLUMNS,
		INDEX_TILE_ASPECT
	)
end

local function refreshDossier(menu: HeroesMenu)
	local view = menu.view
	local heroId = menu.selectedHero
	if view == nil or heroId == nil then
		return
	end
	local d = menu.dossier
	local def = HeroDefinitions[heroId]
	local hero = owned(menu, heroId)
	local isOwned = hero ~= nil
	local level = if hero then hero.level else 1
	local grade = if hero then hero.grade else 0

	local ascended = hero ~= nil and hero.ascended == true
	local showAscend = not ascended and HeroStats.canAscend(heroId)
	d.ascendButton.root.Visible = showAscend
	d.detailsButton.root.Position = UDim2.fromScale(if showAscend then 0.51 else 0.03, 0.878)
	d.detailsButton.root.Size = UDim2.fromScale(if showAscend then 0.46 else 0.94, 0.104)

	d.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
	d.originButton.Image = UiIcons.Origins[def.origin]
	d.nameLabel.Text = string.upper(HeroStats.displayName(heroId, ascended))
	SuperheroTheme.setRarityBadge(d.rarityBadge, def.rarity)
	SuperheroTheme.styleRarityGlow(d.stageGlow, def.rarity, isOwned)
	local skin = if hero then hero.skin else nil
	showCardArt(d.picture, heroId, isOwned, ascended, skin)
	SuperheroTheme.styleCard(d.stageGlow, d.picture, if isOwned then def.rarity else nil, "Preview")
	setStarRow(d.stars, heroId, not isOwned)

	d.setGrade(if isOwned then grade else 0)
	showEmblemBadge(d.emblemIcon, if isOwned then view.emblems[heroId] else nil)

	local maxed = level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(level)
	local xp = if hero then hero.xp else 0
	d.levelLabel.Text = `LV {level} / {HeroStats.MAX_LEVEL}`

	local bondLevel = if hero then hero.bondLevel or 1 else 1
	-- Its gear, emblem, Bond, the equipped pet and its team-up (with its partner on the team shown)
	-- count, as in battle and in the team's power.
	local gear = if isOwned then EmblemStats.heroBonus(view.gear, view.emblems, heroId, bondLevel, skin) else nil
	gear = HeroStats.addBonuses(
		gear :: any,
		PetStats.equippedPassive(view.pets, view.equippedPet) :: any,
		TeamUps.bonus(menu.draft, heroId)
	)
	local stats = HeroStats.stats(heroId, level, grade, gear, ascended)
	local rangeKind = if stats.range > BattleConfig.MELEE_RANGE then "RANGED" else "MELEE"
	d.combatTag.Text = rangeKind

	d.xpMeter.setValue(if maxed then 1 elseif isOwned then xp / math.max(toNext, 1) else 0, 0.22)
	if d.xpMeter.label then
		d.xpMeter.label.Text = if not isOwned
			then "NOT RECRUITED"
			elseif maxed then "MAX LEVEL"
			else `{SuperheroTheme.withCommas(xp)} / {SuperheroTheme.withCommas(toNext)} XP`
	end

	d.hpValue.Text = SuperheroTheme.withCommas(stats.maxHp)
	d.atkValue.Text = SuperheroTheme.withCommas(stats.attack)
	d.pwrValue.Text = SuperheroTheme.withCommas(HeroStats.power(heroId, level, grade, gear, ascended))
	d.extraStats.Text =
		`SPD {string.format("%.2f", 1 / stats.attackInterval)}/S  •  CRIT {math.round(stats.critChance * 100)}%`

	AbilitySwitch.show(d.abilitySwitch, heroId, ascended, menu.draft)

	-- REMOVE / EQUIP / SWAP button state
	local slotIndex = table.find(menu.draft, heroId)
	if not isOwned then
		d.equipButton.setText("LOCKED")
		d.equipButton.setPalette(DISABLED_PALETTE)
	elseif slotIndex then
		if TeamSlots.count(menu.draft) <= 1 then
			d.equipButton.setText("LAST HERO")
			d.equipButton.setPalette(DISABLED_PALETTE)
		else
			d.equipButton.setText("REMOVE")
			d.equipButton.setPalette(REMOVE_PALETTE)
		end
	else
		if TeamSlots.firstOpen(menu.draft) == nil then
			d.equipButton.setText("SWAP")
			d.equipButton.setPalette(SWAP_PALETTE)
		else
			d.equipButton.setText("EQUIP")
			d.equipButton.setPalette(EQUIP_PALETTE)
		end
	end

	-- Level Up button state (opens the Level Up scroll sub-screen)
	menu.canLevelUp = isOwned and not maxed
	if not isOwned then
		d.levelUpButton.setText("LOCKED")
		d.levelUpButton.setPalette(DISABLED_PALETTE)
	elseif maxed then
		d.levelUpButton.setText("MAX LV")
		d.levelUpButton.setPalette(DISABLED_PALETTE)
	else
		d.levelUpButton.setText("LEVEL UP")
		d.levelUpButton.setPalette(UPGRADE_READY_PALETTE)
	end
end

-- The saved team tabs: the active team's is gold, the shown one (when another) blue, the rest
-- grey. The active team has the EQUIPPED TEAM title; another one has SET ACTIVE in its place.
local function refreshPresets(menu: HeroesMenu)
	for index, tab in menu.presetTabs do
		tab.setPalette(
			if index == menu.activePreset
				then TAB_ACTIVE_PALETTE
				elseif index == menu.shownPreset then FILTER_PALETTE
				else DISABLED_PALETTE
		)
	end
	local shownActive = menu.shownPreset == menu.activePreset
	menu.teamHeader.Visible = shownActive
	menu.setActiveButton.root.Visible = not shownActive
	menu.setActiveButton.setPalette(if TeamSlots.count(menu.draft) > 0 then EQUIP_PALETTE else DISABLED_PALETTE)
end

-- Loads the saved teams from `view`, showing the active one.
local function loadTeams(menu: HeroesMenu, view: PlayerView)
	menu.presets = {}
	for index = 1, TeamSlots.PRESETS do
		local team = if view.teamPresets then view.teamPresets[index] else nil
		if index == view.activePreset or view.teamPresets == nil and index == 1 then
			team = view.team
		end
		menu.presets[index] = TeamSlots.padded(team or {})
	end
	menu.activePreset = math.clamp(view.activePreset or 1, 1, TeamSlots.PRESETS)
	menu.shownPreset = menu.activePreset
	menu.draft = menu.presets[menu.activePreset]
end

-- Shows saved team `index` (the one shown so far keeps its changes).
local function showPreset(menu: HeroesMenu, index: number)
	menu.presets[menu.shownPreset] = menu.draft
	menu.shownPreset = index
	menu.draft = menu.presets[index]
	local members = TeamSlots.members(menu.draft)
	if #members > 0 and table.find(members, menu.selectedHero or "") == nil then
		menu.selectedHero = members[1]
		menu.selectedInGrid = false
	end
end

local function activeTeamOf(menu: HeroesMenu): { string }?
	if menu.screen ~= nil then
		if menu.shownPreset == menu.activePreset then
			return menu.draft
		end
		return menu.presets[menu.activePreset]
	end
	return if menu.view then menu.view.team else nil
end

local function refresh(menu: HeroesMenu)
	refreshTabs(menu)
	refreshPresets(menu)
	refreshSlots(menu)
	refreshTeamGrid(menu)
	refreshIndexGrid(menu)
	refreshDossier(menu)
	local view = menu.view
	if view then
		HeroDetailView.sync(menu.detailView, view, menu.draft)
		TeamUpsPage.refresh(menu.teamUpsPage, view, menu.draft)
		TeamUpModal.sync(menu.teamUpModal, view, menu.draft)
	end
	-- The callout is about the hero on the dossier.
	if menu.activeTab ~= "Team" or menu.teamUpCallout.heroId ~= menu.selectedHero then
		TeamUpCallout.hide(menu.teamUpCallout)
	end
end

-- The REMOVE / EQUIP / SWAP button: takes a hero off the team (down to 1; its place stays open),
-- puts an owned hero in the first open place, or, when the team is full, opens the SWAP screen.
local function toggleTeamMember(menu: HeroesMenu, heroId: string)
	local view = menu.view
	if view == nil or not owned(menu, heroId) then
		SoundPlayer.play("ui_error")
		return
	end
	local existing = table.find(menu.draft, heroId)
	local open = TeamSlots.firstOpen(menu.draft)
	if existing then
		if TeamSlots.count(menu.draft) > 1 then
			menu.draft[existing] = TeamSlots.OPEN
			SoundPlayer.play("prog_unequip")
		else
			SoundPlayer.play("ui_error")
			return
		end
	elseif open then
		menu.draft[open] = heroId
		SoundPlayer.play("ui_drag_drop")
	else
		TeamSwap.open(menu.teamSwap, heroId, menu.draft, view)
		return
	end
	refresh(menu)
end

local function playIndexBar(menu: HeroesMenu)
	if menu.indexPage == "TeamUps" then
		TeamUpsPage.play(menu.teamUpsPage)
	else
		CollectionBar.play(menu.collectionBar)
	end
end

-- A hero was tapped: now and then the callout says it has a team-up, unless that tab is open.
local function offerTeamUp(menu: HeroesMenu, heroId: string)
	if menu.dossier.abilitySwitch.side ~= "TeamUp" then
		TeamUpCallout.offer(menu.teamUpCallout, heroId)
	end
end

local function popUp(menu: HeroesMenu, text: string)
	local picture = menu.dossier.picture
	local pop = SuperheroTheme.text(
		"PopUp",
		text,
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.75),
		UDim2.fromScale(0.95, 0.24),
		picture,
		{ strokeThickness = 2.2, zIndex = 12 }
	)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(LEVEL_UP_POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.3),
	}):Play()
	local stroke = pop:FindFirstChildOfClass("UIStroke")
	local fade = TweenInfo.new(
		LEVEL_UP_POP_TIME * 0.4,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.In,
		0,
		false,
		LEVEL_UP_POP_TIME * 0.6
	)
	TweenService:Create(pop, fade, { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(LEVEL_UP_POP_TIME, pop.Destroy, pop)
end

-- The SWAP screen's SWAP: `heroId` takes team place `index`, and the hero there goes back to the
-- roster. From the hero details, they close, to show the team.
local function swapInto(menu: HeroesMenu, heroId: string, index: number)
	if heroAt(menu, index) == nil or table.find(menu.draft, heroId) or not owned(menu, heroId) then
		return
	end
	menu.draft[index] = heroId
	menu.selectedHero = heroId
	menu.selectedInGrid = false
	menu.activeTab = "Team"
	HeroDetailView.close(menu.detailView)
	refresh(menu)
	SoundPlayer.play("ui_drag_drop")
	popUp(menu, "SWAPPED IN!")
end

-- How much the UI is scaled on the way down to `instance` (the canvas's and the window's UIScales).
local function scaleAbove(instance: Instance): number
	local scale = 1
	local node: Instance? = instance
	while node do
		local uiScale = node:FindFirstChildOfClass("UIScale")
		if uiScale then
			scale *= uiScale.Scale
		end
		node = node.Parent
	end
	return math.max(scale, 0.01)
end

local function pointIn(gui: GuiObject, point: Vector2): boolean
	local corner, size = gui.AbsolutePosition, gui.AbsoluteSize
	return point.X >= corner.X and point.X <= corner.X + size.X and point.Y >= corner.Y and point.Y <= corner.Y + size.Y
end

-- Lifts the pressed hero: a picture of it follows the pointer.
local function liftDrag(menu: HeroesMenu, drag: Drag)
	drag.started = true
	SoundPlayer.play("ui_drag_lift")
	menu.teamGrid.ScrollingEnabled = false
	local content = menu.modal.content
	local scale = scaleAbove(content)
	local slotSize = menu.slots[1].button.AbsoluteSize / scale

	local ghost = Instance.new("Frame")
	ghost.Name = "DragGhost"
	ghost.AnchorPoint = Vector2.new(0.5, 0.5)
	ghost.Size = UDim2.fromOffset(slotSize.X * 0.8, slotSize.Y * 0.8)
	ghost.BackgroundColor3 = COLORS.White
	ghost.BackgroundTransparency = 0.15
	ghost.BorderSizePixel = 0
	ghost.ZIndex = 60
	ghost.Parent = content
	SuperheroTheme.corner(ghost, 4)
	SuperheroTheme.gradient(ghost, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(ghost, COLORS.GoldLight, 3)
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.48)
	art.Size = UDim2.fromScale(0.9, 0.86)
	art.BackgroundTransparency = 1
	art.ScaleType = Enum.ScaleType.Fit
	art.ResampleMode = Enum.ResamplerMode.Pixelated
	art.ZIndex = 61
	art.Parent = ghost
	local hero = owned(menu, drag.heroId)
	showCardArt(art, drag.heroId, true, hero ~= nil and hero.ascended, if hero then hero.skin else nil)
	drag.ghost = ghost
	-- The hint says to drop it on a place.
	refreshSlots(menu)
	refreshTeamGrid(menu)
end

-- The pointer moved: the picture follows it, and the slot under it lights up.
local function moveDrag(menu: HeroesMenu, drag: Drag, point: Vector2)
	local ghost = drag.ghost
	if ghost then
		local content = menu.modal.content
		local at = (point - content.AbsolutePosition) / scaleAbove(content)
		ghost.Position = UDim2.fromOffset(at.X, at.Y)
	end
	local target: number? = nil
	for index, slot in menu.slots do
		if pointIn(slot.button, point) then
			target = index
		end
	end
	local overGrid = target == nil and pointIn(menu.teamGrid, point)
	-- The slots and the hint only change when where it would land does.
	if target ~= drag.target or overGrid ~= drag.overGrid then
		drag.target = target
		drag.overGrid = overGrid
		if target ~= nil then
			SoundPlayer.play("ui_hover", { pitch = 1.08 })
		end
		refreshSlots(menu)
		refreshTeamGrid(menu)
	end
end

local function cancelDrag(menu: HeroesMenu)
	local drag = menu.drag
	menu.drag = nil
	menu.teamGrid.ScrollingEnabled = true
	if drag and drag.ghost then
		drag.ghost:Destroy()
	end
end

-- Let go: the hero goes where it was dropped.
-- - On a place: it stands there. From the grid, the hero there (if any) goes back to the roster;
--   from another place, the two swap (or it moves, if the place was open).
-- - A place's hero dropped on the grid comes off the team, and its place stays open (the last
--   hero stays).
local function dropDrag(menu: HeroesMenu, drag: Drag)
	cancelDrag(menu)
	menu.droppedAt = os.clock()
	local draft = menu.draft
	local heroId = drag.heroId
	local at = table.find(draft, heroId)
	local target = drag.target
	if target then
		if at then
			draft[at] = draft[target] or TeamSlots.OPEN
		end
		draft[target] = heroId
		menu.selectedHero = heroId
		menu.selectedInGrid = false
		SoundPlayer.play("ui_drag_drop")
	elseif drag.fromSlot and drag.overGrid and at then
		if TeamSlots.count(draft) > 1 then
			draft[at] = TeamSlots.OPEN
			SoundPlayer.play("prog_unequip")
		else
			SoundPlayer.play("ui_error")
		end
	end
	refresh(menu)
end

-- A press on a grid hero or a team slot's hero: it may become a drag.
local function pressHero(menu: HeroesMenu, heroId: string, fromSlot: number?, input: InputObject)
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
		return
	end
	if menu.drag or not owned(menu, heroId) then
		return
	end
	local drag: Drag = {
		heroId = heroId,
		fromSlot = fromSlot,
		input = input,
		start = Vector2.new(input.Position.X, input.Position.Y),
		held = kind ~= Enum.UserInputType.Touch or fromSlot ~= nil,
		started = false,
		ghost = nil,
		target = nil,
		overGrid = false,
	}
	menu.drag = drag
	if not drag.held then
		-- A finger on the grid lifts the hero once it has held it still for a moment.
		task.delay(HOLD_TIME, function()
			if menu.drag == drag and not drag.started then
				drag.held = true
				liftDrag(menu, drag)
				moveDrag(menu, drag, drag.start)
			end
		end)
	end
end

-- Follows the pointer for the hero being pressed or dragged (connected once, in create).
local function watchDrags(menu: HeroesMenu)
	local function isDragInput(drag: Drag, input: InputObject, moving: boolean): boolean
		if drag.input.UserInputType == Enum.UserInputType.MouseButton1 then
			return input.UserInputType
				== (if moving then Enum.UserInputType.MouseMovement else Enum.UserInputType.MouseButton1)
		end
		return input == drag.input
	end
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local drag = menu.drag
		if drag == nil or not isDragInput(drag, input, true) then
			return
		end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		if not drag.started then
			if (point - drag.start).Magnitude < DRAG_DISTANCE then
				return
			end
			if not drag.held then
				-- The finger moved before the hold: it's scrolling the grid.
				menu.drag = nil
				return
			end
			liftDrag(menu, drag)
		end
		moveDrag(menu, drag, point)
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local drag = menu.drag
		if drag == nil or not isDragInput(drag, input, false) then
			return
		end
		if drag.started then
			dropDrag(menu, drag)
		else
			menu.drag = nil
		end
	end)
end

-- Shows one of the menu's screens and hides the others (nil hides them all).
local function showScreen(menu: HeroesMenu, screen: Screen?)
	if screen ~= "Emblems" then
		EmblemsPage.stop(menu.emblemsPage)
		EmblemAutoModal.close(menu.emblemAutoModal)
	end
	if screen ~= "Heroes" then
		TeamUpCallout.hide(menu.teamUpCallout)
		TeamUpModal.close(menu.teamUpModal)
		HeroDetailView.close(menu.detailView)
		OriginRing.close(menu.originRing)
	end
	if screen ~= "Gear" then
		GearPage.hide(menu.gearPage)
	end
	-- ASCENSIONS sits over UPGRADE only.
	if screen ~= "Upgrade" then
		AscensionsList.close(menu.ascensionsList)
	end
	-- The UPGRADE pop-up shows over the Heroes window, which stays open behind it.
	local shownModals: { [SuperheroTheme.Modal]: boolean } = {
		[menu.modal] = screen == "Heroes" or screen == "Upgrade",
		[menu.upgradeHub.modal] = screen == "Upgrade",
		[menu.emblemsModal] = screen == "Emblems",
		[menu.gearModal] = screen == "Gear",
	}
	local opened = false
	for modal, shown in shownModals do
		if shown and not modal.shade.Visible then
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			opened = true
		end
		modal.shade.Visible = shown
	end
	if opened then
		SoundPlayer.play("ui_modal_open")
	elseif menu.screen == "Upgrade" and screen == "Heroes" then
		-- Just the pop-up closed.
		SoundPlayer.play("ui_modal_close")
	end
	menu.screen = screen
end

local function open(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	loadTeams(menu, view)
	menu.selectedHero = TeamSlots.members(menu.draft)[1] or menu.order[1]
	menu.selectedInGrid = false
	menu.activeTab = "Team"
	menu.indexPage = "Heroes"
	HeroDetailView.close(menu.detailView)
	LevelUpModal.close(menu.levelUpModal)
	BondModal.close(menu.bondModal)
	refresh(menu)
	showScreen(menu, "Heroes")
end

local function close(menu: HeroesMenu)
	if menu.screen == nil then
		return
	end
	SoundPlayer.play("ui_modal_close")
	showScreen(menu, nil)
	cancelDrag(menu)
	TeamSwap.close(menu.teamSwap)
	LevelUpModal.close(menu.levelUpModal)
	AscendModal.close(menu.ascendModal)
	SkinsModal.close(menu.skinsModal)
	AscensionsList.close(menu.ascensionsList)
	BondModal.close(menu.bondModal)
	EmblemAutoModal.close(menu.emblemAutoModal)
	menu.emblemsBack = nil
	menu.gearBack = nil
	menu.presets[menu.shownPreset] = menu.draft
	local teams: { { string } } = {}
	for index, team in menu.presets do
		teams[index] = table.clone(team)
	end
	menu.callbacks.onClose(teams, menu.activePreset)
end

-- Leaves for BAG > HEROES, where a Secret or Divine copy is used.
local function goToBag(menu: HeroesMenu)
	close(menu)
	menu.callbacks.onBagHeroes()
end

-- The EMBLEMS screen, on `heroId` (or the hero picked in the Heroes window).
local function openEmblems(menu: HeroesMenu, heroId: string?)
	local detail = menu.detailView
	menu.emblemsFrom = if heroId and HeroDetailView.isOpen(detail) then { heroId = heroId, form = detail.form } else nil
	menu.emblemsBack = nil
	EmblemsPage.select(menu.emblemsPage, heroId or menu.selectedHero)
	showScreen(menu, "Emblems")
end

-- The GEAR screen, on `tab` (and for CRAFT, `act`'s `chapter`'s materials).
local function openGear(menu: HeroesMenu, tab: GearPage.Tab, act: number?, chapter: number?)
	menu.gearBack = nil
	showScreen(menu, "Gear")
	GearPage.show(menu.gearPage, tab, act, chapter)
end

-- The line under the filters (the hint or the team's team-ups, and the counts) with the roster below
-- it. On phones and small tablets the line is as tall as the filter buttons: at its usual share its
-- words were 4 pixels high there, and too thin to tap (owner, 2026-12-22).
local HINT_TOP = 0.529
local HINT_ROW = 0.03
local HINT_ROW_SMALL = 0.062
-- TEAM's height, in pixels, under which a screen counts as small, and its words' size there.
local SMALL_TEAM = 410
local HINT_TEXT_SMALL = 0.042

local function layoutHintLine(menu: HeroesMenu)
	local height = menu.teamLeft.AbsoluteSize.Y / math.max(menu.modal.panelScale.Scale, 0.01)
	if height <= 0 then
		return
	end
	local small = height < SMALL_TEAM
	local row = if small then HINT_ROW_SMALL else HINT_ROW
	for _, label in { menu.teamHintLabel, menu.teamCountLabel } do
		label.Size = UDim2.fromScale(label.Size.X.Scale, row)
		local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = if small then math.max(math.floor(height * HINT_TEXT_SMALL), 9) else 100
		limit.Parent = label
	end
	local top = HINT_TOP + row + 0.005
	menu.smallScreen = small
	menu.teamGrid.Position = UDim2.fromScale(0, top)
	menu.teamGrid.Size = UDim2.fromScale(1, 1 - top)
end

local function buildScrollingList(name: string, position: UDim2, size: UDim2, parent: Frame): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = name
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = position
	list.Size = size
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.ZIndex = 6
	list.Parent = parent
	SuperheroTheme.corner(list, 3)
	SuperheroTheme.stroke(list, COLORS.Ink, 1.8)
	return list
end

function HeroesMenu.create(_hudLayer: Frame, menuLayer: Frame, callbacks: Callbacks): HeroesMenu
	local modal = SuperheroTheme.modal({
		name = "Heroes",
		title = "HEROES",
		parent = menuLayer,
		size = UDim2.fromScale(0.90, 0.84),
	})
	local content = modal.content

	-- Top 3-Tab Strip: TEAM | UPGRADE | INDEX (no Gear tab)
	local tabBar = Instance.new("Frame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundTransparency = 1
	tabBar.Position = UDim2.fromScale(0, 0.002)
	tabBar.Size = UDim2.fromScale(1, 0.068)
	tabBar.ZIndex = 6
	tabBar.Parent = content

	local tabDefs: { { key: TabName, title: string } } = {
		{ key = "Team", title = "TEAM" },
		{ key = "Upgrade", title = "UPGRADE" },
		{ key = "Index", title = "INDEX" },
	}
	local tabs: { [TabName]: SuperheroTheme.ArcadeButton } = {}
	for idx, def in tabDefs do
		tabs[def.key] = SuperheroTheme.arcadeButton({
			name = `{def.key}Tab`,
			text = def.title,
			position = UDim2.fromScale((idx - 1) * 0.34, 0),
			size = UDim2.fromScale(0.32, 1),
			parent = tabBar,
			palette = if def.key == "Team" then TAB_ACTIVE_PALETTE else TAB_IDLE_PALETTE,
			zIndex = 6,
		})
	end

	-- === LEFT COLUMN: TEAM TAB ===
	local teamLeft = Instance.new("Frame")
	teamLeft.Name = "TeamLeft"
	teamLeft.BackgroundTransparency = 1
	teamLeft.Position = UDim2.fromScale(0, 0.082)
	teamLeft.Size = UDim2.fromScale(0.638, 0.918)
	teamLeft.ZIndex = 5
	teamLeft.Parent = content

	-- Equipped Team panel. Tall, so the team's cards are big and stand out over the roster below
	-- (owner, 2026-12-11).
	local teamBox = Instance.new("Frame")
	teamBox.Name = "EquippedTeamBox"
	teamBox.BackgroundColor3 = COLORS.Inset
	teamBox.BackgroundTransparency = 0.25
	teamBox.BorderSizePixel = 0
	teamBox.Position = UDim2.fromScale(0, 0)
	teamBox.Size = UDim2.fromScale(1, 0.45)
	teamBox.ZIndex = 5
	teamBox.Parent = teamLeft
	SuperheroTheme.corner(teamBox, 4)
	SuperheroTheme.stroke(teamBox, COLORS.Steel, 1.8)

	local teamHeader = SuperheroTheme.text(
		"TeamHeader",
		"EQUIPPED TEAM",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.021),
		UDim2.fromScale(0.27, 0.111),
		teamBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)
	-- On a saved team that isn't the active one, SET ACTIVE takes the title's place.
	local setActiveButton = SuperheroTheme.arcadeButton({
		name = "SetActive",
		text = "SET ACTIVE",
		position = UDim2.fromScale(0.015, 0.017),
		size = UDim2.fromScale(0.265, 0.121),
		parent = teamBox,
		palette = EQUIP_PALETTE,
		zIndex = 7,
	})
	setActiveButton.root.Visible = false

	-- The saved team tabs 1 to 4 (owner, 2026-12-16: they replace AUTO BEST).
	local presetTabs: { SuperheroTheme.ArcadeButton } = {}
	for index = 1, TeamSlots.PRESETS do
		table.insert(
			presetTabs,
			SuperheroTheme.arcadeButton({
				name = `TeamTab{index}`,
				text = tostring(index),
				position = UDim2.fromScale(0.295 + (index - 1) * 0.068, 0.017),
				size = UDim2.fromScale(0.058, 0.121),
				parent = teamBox,
				palette = if index == 1 then TAB_ACTIVE_PALETTE else DISABLED_PALETTE,
				zIndex = 7,
			})
		)
	end

	-- EQUIP BEST: the Auto Equip Best pass fills the team shown with the strongest heroes (owner,
	-- 2026-12-18: by hero power, not gear).
	local equipBestButton = SuperheroTheme.arcadeButton({
		name = "EquipBest",
		text = "EQUIP BEST",
		position = UDim2.fromScale(0.57, 0.017),
		size = UDim2.fromScale(0.19, 0.121),
		parent = teamBox,
		palette = UPGRADE_READY_PALETTE,
		zIndex = 7,
	})

	local pwrIcon = SuperheroTheme.icon(
		"TeamPowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.775, 0.076),
		UDim2.fromScale(0.05, 0.09),
		teamBox,
		true
	)
	pwrIcon.AnchorPoint = Vector2.new(0, 0.5)
	pwrIcon.ZIndex = 6

	local teamPowerLabel = SuperheroTheme.text(
		"TeamPower",
		"0",
		COLORS.GoldLight,
		UDim2.fromScale(0.83, 0.017),
		UDim2.fromScale(0.15, 0.118),
		teamBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 6 }
	)

	local slotsRow = Instance.new("Frame")
	slotsRow.Name = "SlotsRow"
	slotsRow.BackgroundTransparency = 1
	slotsRow.Position = UDim2.fromScale(0.015, 0.149)
	slotsRow.Size = UDim2.fromScale(0.97, 0.83)
	slotsRow.ZIndex = 6
	slotsRow.Parent = teamBox

	local slots: { TeamSlot } = {}
	for index = 1, TEAM_SIZE do
		table.insert(slots, buildTeamSlot(index, slotsRow))
	end

	-- Filter bar: Search + Class filter + Origin filter + Sort
	local teamSearch = makeSearchBox(teamLeft, UDim2.fromScale(0, 0.461), UDim2.fromScale(0.25, 0.062))
	local teamClassButton = SuperheroTheme.arcadeButton({
		name = "ClassFilter",
		text = "CLASS: ALL",
		position = UDim2.fromScale(0.26, 0.461),
		size = UDim2.fromScale(0.24, 0.062),
		parent = teamLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local teamOriginButton = SuperheroTheme.arcadeButton({
		name = "OriginFilter",
		text = "ORIGIN: ALL",
		position = UDim2.fromScale(0.51, 0.461),
		size = UDim2.fromScale(0.24, 0.062),
		parent = teamLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local teamSortButton = SuperheroTheme.arcadeButton({
		name = "SortFilter",
		text = "SORT: RAREST",
		position = UDim2.fromScale(0.76, 0.461),
		size = UDim2.fromScale(0.24, 0.062),
		parent = teamLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})

	local teamHintLabel = SuperheroTheme.text(
		"Hint",
		"DRAG HEROES ONTO THE TEAM, OR TAP ONE TO INSPECT",
		COLORS.Muted,
		UDim2.fromScale(0.005, 0.529),
		UDim2.fromScale(0.58, 0.030),
		teamLeft,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 6 }
	)
	local teamHintLink = Instance.new("TextButton")
	teamHintLink.Name = "TeamUpLink"
	teamHintLink.BackgroundTransparency = 1
	teamHintLink.Text = ""
	teamHintLink.AutoButtonColor = false
	teamHintLink.Size = UDim2.fromScale(1, 1)
	teamHintLink.Visible = false
	teamHintLink.Parent = teamHintLabel
	local teamCountLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.59, 0.529),
		UDim2.fromScale(0.405, 0.030),
		teamLeft,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 6 }
	)

	-- The owned roster, below the filter bar and the hint line.
	local teamGrid = buildScrollingList("OwnedRoster", UDim2.fromScale(0, 0.564), UDim2.fromScale(1, 0.436), teamLeft)

	-- === LEFT COLUMN: SEPARATE INDEX TAB ===
	local indexLeft = Instance.new("Frame")
	indexLeft.Name = "IndexLeft"
	indexLeft.BackgroundTransparency = 1
	indexLeft.Position = UDim2.fromScale(0, 0.082)
	indexLeft.Size = UDim2.fromScale(1, 0.918)
	indexLeft.Visible = false
	indexLeft.ZIndex = 5
	indexLeft.Parent = content

	-- INDEX's two pages, HEROES and TEAM-UPS, with their tabs over them.
	local indexPageTabs: { [IndexPage]: SuperheroTheme.ArcadeButton } = {}
	local indexPages: { [IndexPage]: Frame } = {}
	local indexPageDefs: { { key: IndexPage, title: string } } =
		{ { key = "Heroes", title = "HEROES" }, { key = "TeamUps", title = "TEAM-UPS" } }
	for idx, def in indexPageDefs do
		indexPageTabs[def.key] = SuperheroTheme.arcadeButton({
			name = `{def.key}PageTab`,
			text = def.title,
			position = UDim2.fromScale((idx - 1) * 0.505, 0),
			size = UDim2.fromScale(0.495, 0.064),
			parent = indexLeft,
			palette = if def.key == "Heroes" then DETAILS_PALETTE else DISABLED_PALETTE,
			zIndex = 6,
		})
		local page = Instance.new("Frame")
		page.Name = `{def.key}Page`
		page.BackgroundTransparency = 1
		page.Position = UDim2.fromScale(0, 0.076)
		page.Size = UDim2.fromScale(1, 0.924)
		page.Visible = def.key == "Heroes"
		page.ZIndex = 5
		page.Parent = indexLeft
		indexPages[def.key] = page
	end
	local indexHeroes = indexPages.Heroes

	local order = MenuKit.heroOrder()
	local collectionBar = CollectionBar.create(indexHeroes, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.105), #order)

	local indexSearch = makeSearchBox(indexHeroes, UDim2.fromScale(0, 0.118), UDim2.fromScale(0.25, 0.062))
	local indexClassButton = SuperheroTheme.arcadeButton({
		name = "IndexClassFilter",
		text = "CLASS: ALL",
		position = UDim2.fromScale(0.26, 0.118),
		size = UDim2.fromScale(0.24, 0.062),
		parent = indexHeroes,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local indexOriginButton = SuperheroTheme.arcadeButton({
		name = "IndexOriginFilter",
		text = "ORIGIN: ALL",
		position = UDim2.fromScale(0.51, 0.118),
		size = UDim2.fromScale(0.24, 0.062),
		parent = indexHeroes,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local indexRarityButton = SuperheroTheme.arcadeButton({
		name = "IndexRarityFilter",
		text = "RARITY: ALL",
		position = UDim2.fromScale(0.76, 0.118),
		size = UDim2.fromScale(0.24, 0.062),
		parent = indexHeroes,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})

	local indexGrid = buildScrollingList("IndexGrid", UDim2.fromScale(0, 0.194), UDim2.fromScale(1, 0.806), indexHeroes)

	local menu: HeroesMenu
	local function showTeamUp(teamUp: TeamUpDefinitions.TeamUp)
		TeamUpModal.open(menu.teamUpModal, teamUp, menu.view, menu.draft)
	end
	local teamUpsPage = TeamUpsPage.create(
		indexPages.TeamUps,
		buildScrollingList("TeamUpList", UDim2.fromScale(0, 0.178), UDim2.fromScale(1, 0.822), indexPages.TeamUps),
		modal.panelScale,
		showTeamUp
	)

	-- === THE UPGRADE, EMBLEMS AND GEAR SCREENS ===
	local upgradeHub = UpgradeHub.create(menuLayer)
	local gearModal = SuperheroTheme.modal({
		name = "Gear",
		title = "GEAR",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
		showBack = true,
	})
	ForgeTheme.dressModal(gearModal)
	local gearPage = GearPage.create(gearModal.content, menuLayer, callbacks.onForge)
	local emblemsModal = SuperheroTheme.modal({
		name = "Emblems",
		title = "EMBLEMS",
		parent = menuLayer,
		size = UDim2.fromScale(0.9, 0.84),
		showBack = true,
	})
	local emblemsPage = EmblemsPage.create(emblemsModal.content, order, {
		onRoll = callbacks.onEmblemRoll,
		onOpenAuto = function(heroId: string)
			if menu.view then
				EmblemAutoModal.open(menu.emblemAutoModal, heroId, menu.view)
			end
		end,
	})
	-- AUTO ROLL sub-screen (ROLL UNTIL / INSTANT CREST ROLL), over EMBLEMS.
	local emblemAutoModal = EmblemAutoModal.create(menuLayer, {
		onStartRollUntil = function(heroId: string, targetRarity: string)
			EmblemsPage.startAuto(menu.emblemsPage, heroId, targetRarity)
		end,
		onInstantRoll = callbacks.onEmblemInstant,
		onOffer = callbacks.onOffer,
	})

	-- === RIGHT COLUMN: SHARED HERO DOSSIER ===
	local dossier = buildDossier(content, showTeamUp)
	local teamUpCallout =
		TeamUpCallout.create(modal.panel.root.Parent :: Frame, dossier.abilitySwitch.teamUpTab.button, showTeamUp)

	-- Puts a hero on the team shown (or takes it off); one whose copy waits in the BAG is used there.
	local function equipOrUse(heroId: string)
		local view = menu.view
		if view and not view.heroes[heroId] and (view.heroItems[heroId] or 0) > 0 then
			goToBag(menu)
			return
		end
		toggleTeamMember(menu, heroId)
	end
	local detailView = HeroDetailView.create(menuLayer, {
		onEquipToggle = equipOrUse,
		onLevelUp = function(heroId: string)
			if menu.view then
				LevelUpModal.open(menu.levelUpModal, heroId, menu.view)
			end
		end,
		onAscend = function(heroId: string)
			if menu.view then
				AscendModal.open(menu.ascendModal, heroId, menu.view)
			end
		end,
		onOpenSkins = function(heroId: string)
			if menu.view then
				SkinsModal.open(menu.skinsModal, heroId, menu.view)
			end
		end,
		onClose = function()
			refresh(menu)
		end,
		onShowOrigin = function(origin)
			OriginRing.open(menu.originRing, origin)
		end,
		onShowTeamUp = showTeamUp,
		onGearEquip = callbacks.onGearEquip,
		onGearUnequip = callbacks.onGearUnequip,
		onGearSell = callbacks.onGearSell,
		onOpenEmblems = function(heroId: string)
			HeroesMenu.openEmblems(menu, heroId)
		end,
		onOpenBond = function(heroId: string)
			if menu.view then
				BondModal.open(menu.bondModal, heroId, menu.view, activeTeamOf(menu))
			end
		end,
	})
	-- Over the hero's details (which sit at ZIndex 20).
	local originRing = OriginRing.create(menuLayer, 30)
	-- A team-up's details, over all of those.
	local teamUpModal = TeamUpModal.create(menuLayer, { onEquip = equipOrUse })
	-- SWAP, over all of those.
	local teamSwap = TeamSwap.create(menuLayer, {
		onSwap = function(heroId: string, index: number)
			swapInto(menu, heroId, index)
		end,
	})
	-- LEVEL UP scroll sub-screen, over Heroes and Hero Details.
	local levelUpModal = LevelUpModal.create(menuLayer, {
		onUseScroll = callbacks.onUseScroll,
	})
	-- ASCEND popup and the ascending scene, over Heroes and Hero Details.
	local ascendModal = AscendModal.create(menuLayer, {
		onAscend = callbacks.onAscend,
	})
	-- SKINS popup, over Heroes and Hero Details.
	local skinsModal = SkinsModal.create(menuLayer, {
		onWear = callbacks.onWearSkin,
	})
	-- UPGRADE > ASCENSIONS: a tap on a hero opens its details on the ascended form.
	local ascensionsList = AscensionsList.create(menuLayer, {
		onPick = function(heroId: string)
			AscensionsList.close(menu.ascensionsList)
			local view = menu.view
			if view then
				showScreen(menu, "Heroes")
				menu.selectedHero = heroId
				menu.selectedInGrid = false
				HeroDetailView.open(menu.detailView, heroId, view, menu.draft, "Ascended")
			end
		end,
	})
	-- BOND sub-screen, over Heroes and Hero Details.
	local bondModal = BondModal.create(menuLayer, {
		onSetBondHero = callbacks.onSetBondHero,
	})

	menu = {
		callbacks = callbacks,
		modal = modal,
		detailView = detailView,
		levelUpModal = levelUpModal,
		ascendModal = ascendModal,
		skinsModal = skinsModal,
		ascensionsList = ascensionsList,
		bondModal = bondModal,
		originRing = originRing,
		teamSwap = teamSwap,
		teamUpModal = teamUpModal,
		teamUpCallout = teamUpCallout,
		tabs = tabs,
		activeTab = "Team",
		teamLeft = teamLeft,
		indexLeft = indexLeft,
		upgradeHub = upgradeHub,
		emblemsModal = emblemsModal,
		emblemAutoModal = emblemAutoModal,
		emblemsPage = emblemsPage,
		screen = nil,
		emblemsFrom = nil,
		emblemsBack = nil,
		gearModal = gearModal,
		gearPage = gearPage,
		gearBack = nil,
		teamPowerLabel = teamPowerLabel,
		presetTabs = presetTabs,
		teamHeader = teamHeader,
		setActiveButton = setActiveButton,
		equipBestButton = equipBestButton,
		equipBestBusy = false,
		slots = slots,
		teamSearch = teamSearch,
		teamClassButton = teamClassButton,
		teamSortButton = teamSortButton,
		teamOriginButton = teamOriginButton,
		teamHintLabel = teamHintLabel,
		teamHintLink = teamHintLink,
		smallScreen = false,
		hintTeamUps = {},
		teamCountLabel = teamCountLabel,
		teamGrid = teamGrid,
		teamTiles = {},
		bagCard = buildBagCard(teamGrid),
		indexPage = "Heroes",
		indexPageTabs = indexPageTabs,
		indexPages = indexPages,
		teamUpsPage = teamUpsPage,
		collectionBar = collectionBar,
		indexSearch = indexSearch,
		indexClassButton = indexClassButton,
		indexRarityButton = indexRarityButton,
		indexOriginButton = indexOriginButton,
		indexGrid = indexGrid,
		indexTiles = {},
		dossier = dossier,
		order = order,
		view = nil,
		draft = {},
		presets = {},
		activePreset = 1,
		shownPreset = 1,
		selectedHero = nil,
		selectedInGrid = false,
		canLevelUp = false,
		teamRoleIdx = 1,
		teamSortIdx = 1,
		teamOriginIdx = 1,
		indexRoleIdx = 1,
		indexRarityIdx = 1,
		indexOriginIdx = 1,
		drag = nil,
		droppedAt = 0,
	}

	menu.bagCard.button.Activated:Connect(function()
		if os.clock() - menu.droppedAt >= DROP_GRACE then
			goToBag(menu)
		end
	end)

	-- Populate both grids (Team shows owned without names; Index shows every hero with names)
	for _, heroId in order do
		local teamTile = buildGridTile(heroId, teamGrid, false)
		menu.teamTiles[heroId] = teamTile
		teamTile.button.Activated:Connect(function()
			if os.clock() - menu.droppedAt < DROP_GRACE then
				return
			end
			if menu.selectedHero ~= heroId or not menu.selectedInGrid then
				SoundPlayer.play("ui_click")
			end
			menu.selectedHero = heroId
			menu.selectedInGrid = true
			refresh(menu)
			offerTeamUp(menu, heroId)
		end)
		teamTile.button.InputBegan:Connect(function(input: InputObject)
			pressHero(menu, heroId, nil, input)
		end)

		local indexTile = buildGridTile(heroId, indexGrid, true)
		menu.indexTiles[heroId] = indexTile
		indexTile.button.Activated:Connect(function()
			menu.selectedHero = heroId
			menu.selectedInGrid = false
			refresh(menu)
			if menu.view then
				HeroDetailView.open(menu.detailView, heroId, menu.view, menu.draft)
			end
		end)
	end

	-- Wire tabs
	for tabName, btn in tabs do
		btn.root.Activated:Connect(function()
			if tabName == "Upgrade" then
				-- UPGRADE is a pop-up over the Heroes window, not a page of it: the page under it stays.
				showScreen(menu, "Upgrade")
				return
			end
			local switched = menu.activeTab ~= tabName
			if switched then
				SoundPlayer.play("ui_tab")
			end
			menu.activeTab = tabName
			refresh(menu)
			if switched and tabName == "Index" then
				-- The COLLECTED bar fills up from empty each time INDEX opens.
				playIndexBar(menu)
			end
		end)
	end
	for page, btn in indexPageTabs do
		btn.root.Activated:Connect(function()
			if menu.indexPage == page then
				return
			end
			SoundPlayer.play("ui_tab")
			menu.indexPage = page
			refresh(menu)
			playIndexBar(menu)
		end)
	end
	-- With two team-ups on the line, the one under the tap: its half of the words.
	teamHintLink.Activated:Connect(function(input: InputObject)
		local first, second = menu.hintTeamUps[1], menu.hintTeamUps[2]
		if first then
			local middle = teamHintLabel.AbsolutePosition.X + teamHintLabel.TextBounds.X / 2
			showTeamUp(if second and input.Position.X > middle then second else first)
		end
	end)
	-- The callout has done its job once the tab is open.
	dossier.abilitySwitch.teamUpTab.button.Activated:Connect(function()
		TeamUpCallout.hide(teamUpCallout)
	end)
	watchDrags(menu)

	-- The UPGRADE pop-up: X, or a tap outside it, closes just the pop-up.
	upgradeHub.modal.closeButton.root.Activated:Connect(function()
		showScreen(menu, "Heroes")
	end)
	upgradeHub.modal.shade.Activated:Connect(function()
		showScreen(menu, "Heroes")
	end)
	-- The EMBLEMS and GEAR screens: back goes to the screen before, X and the shade close the menu.
	local emblemsBack = emblemsModal.backButton
	if emblemsBack then
		emblemsBack.root.Activated:Connect(function()
			local from = menu.emblemsFrom
			local view = menu.view
			local back = menu.emblemsBack
			if back then
				close(menu)
				back()
			elseif from and view then
				showScreen(menu, "Heroes")
				HeroDetailView.open(menu.detailView, from.heroId, view, menu.draft, from.form)
			else
				showScreen(menu, "Upgrade")
			end
		end)
	end
	upgradeHub.emblemsCard.Activated:Connect(function()
		openEmblems(menu, nil)
	end)
	upgradeHub.ascensionsCard.Activated:Connect(function()
		if menu.view then
			AscensionsList.open(ascensionsList, menu.view)
		end
	end)
	-- ASCENSIONS: back goes to UPGRADE (still open behind it); X and the shade close just the list.
	local ascensionsBack = ascensionsList.modal.backButton
	if ascensionsBack then
		ascensionsBack.root.Activated:Connect(function()
			AscensionsList.close(ascensionsList)
		end)
	end
	ascensionsList.modal.closeButton.root.Activated:Connect(function()
		AscensionsList.close(ascensionsList)
	end)
	ascensionsList.modal.shade.Activated:Connect(function()
		AscensionsList.close(ascensionsList)
	end)
	local gearBack = gearModal.backButton
	if gearBack then
		gearBack.root.Activated:Connect(function()
			local back = menu.gearBack
			if back then
				close(menu)
				back()
			else
				showScreen(menu, "Upgrade")
			end
		end)
	end
	upgradeHub.gearCard.Activated:Connect(function()
		openGear(menu, "PowerUp", nil, nil)
	end)
	for _, screenModal in { emblemsModal, gearModal } do
		screenModal.closeButton.root.Activated:Connect(function()
			close(menu)
		end)
		screenModal.shade.Activated:Connect(function()
			close(menu)
		end)
	end

	-- Wire team places: tap to inspect the hero there; press and drag to move it.
	for index, slot in slots do
		slot.button.Activated:Connect(function()
			if os.clock() - menu.droppedAt < DROP_GRACE then
				return
			end
			local heroId = heroAt(menu, index)
			if heroId then
				if menu.selectedHero ~= heroId or menu.selectedInGrid then
					SoundPlayer.play("ui_click")
				end
				menu.selectedHero = heroId
				menu.selectedInGrid = false
				refresh(menu)
				offerTeamUp(menu, heroId)
			end
		end)
		slot.button.InputBegan:Connect(function(input: InputObject)
			local heroId = heroAt(menu, index)
			if heroId then
				pressHero(menu, heroId, index, input)
			end
		end)
	end

	for index, tab in presetTabs do
		tab.root.Activated:Connect(function()
			if menu.view == nil or index == menu.shownPreset then
				return
			end
			cancelDrag(menu)
			SoundPlayer.play("ui_click")
			showPreset(menu, index)
			refresh(menu)
		end)
	end

	equipBestButton.root.Activated:Connect(function()
		if not Passes.has(menu.view, "AutoEquip") then
			SoundPlayer.play("ui_error")
			callbacks.onOffer("AutoEquip")
			return
		end
		if menu.equipBestBusy then
			return
		end
		if TeamSlots.count(menu.draft) == 0 then
			SoundPlayer.play("ui_error")
			popUp(menu, "ADD A HERO FIRST")
			return
		end
		menu.equipBestBusy = true
		SoundPlayer.play("ui_click")
		callbacks.onEquipBest(table.clone(menu.draft))
	end)

	-- Makes the shown saved team the one that fights (once it has a hero).
	setActiveButton.root.Activated:Connect(function()
		if TeamSlots.count(menu.draft) == 0 then
			SoundPlayer.play("ui_error")
			popUp(menu, "ADD A HERO FIRST")
			return
		end
		SoundPlayer.play("prog_auto_best")
		menu.activePreset = menu.shownPreset
		refresh(menu)
	end)

	-- Wire Dossier actions: pure REMOVE / EQUIP, LEVEL UP, and full-screen HERO DETAILS
	dossier.equipButton.root.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId then
			toggleTeamMember(menu, heroId)
		end
	end)

	dossier.levelUpButton.root.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId and menu.canLevelUp and menu.view then
			LevelUpModal.open(menu.levelUpModal, heroId, menu.view)
		else
			SoundPlayer.play("ui_error")
		end
	end)

	dossier.ascendButton.root.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId and menu.view then
			HeroDetailView.open(menu.detailView, heroId, menu.view, menu.draft, "Ascended")
		end
	end)

	dossier.originButton.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId then
			OriginRing.open(originRing, HeroDefinitions[heroId].origin)
		end
	end)
	dossier.detailsButton.root.Activated:Connect(function()
		local heroId = menu.selectedHero
		if heroId and menu.view then
			HeroDetailView.open(menu.detailView, heroId, menu.view, menu.draft)
		end
	end)

	-- Wire filters & search
	teamSearch:GetPropertyChangedSignal("Text"):Connect(function()
		refreshTeamGrid(menu)
	end)
	teamClassButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.teamRoleIdx = (menu.teamRoleIdx % #ROLE_FILTERS) + 1
		refreshTeamGrid(menu)
	end)
	teamSortButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.teamSortIdx = (menu.teamSortIdx % #SORT_MODES) + 1
		refreshTeamGrid(menu)
	end)
	teamOriginButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.teamOriginIdx = (menu.teamOriginIdx % #ORIGIN_FILTERS) + 1
		refreshTeamGrid(menu)
	end)

	indexSearch:GetPropertyChangedSignal("Text"):Connect(function()
		refreshIndexGrid(menu)
	end)
	indexClassButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.indexRoleIdx = (menu.indexRoleIdx % #ROLE_FILTERS) + 1
		refreshIndexGrid(menu)
	end)
	indexRarityButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.indexRarityIdx = (menu.indexRarityIdx % #RARITY_FILTERS) + 1
		refreshIndexGrid(menu)
	end)
	indexOriginButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_filter")
		menu.indexOriginIdx = (menu.indexOriginIdx % #ORIGIN_FILTERS) + 1
		refreshIndexGrid(menu)
	end)

	teamLeft:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layoutHintLine(menu)
	end)
	layoutHintLine(menu)
	teamGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		refreshTeamGrid(menu)
	end)
	indexGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		refreshIndexGrid(menu)
	end)
	teamUpsPage.list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if menu.view then
			TeamUpsPage.refresh(teamUpsPage, menu.view, menu.draft)
		end
	end)

	modal.closeButton.root.Activated:Connect(function()
		close(menu)
	end)
	modal.shade.Activated:Connect(function()
		close(menu)
	end)

	return menu
end

function HeroesMenu.open(menu: HeroesMenu)
	open(menu)
end

function HeroesMenu.close(menu: HeroesMenu)
	close(menu)
end

function HeroesMenu.isOpen(menu: HeroesMenu): boolean
	return menu.screen ~= nil
end

function HeroesMenu.setData(menu: HeroesMenu, view: PlayerView)
	local before = menu.view
	menu.view = view
	EmblemsPage.setData(menu.emblemsPage, view)
	EmblemAutoModal.setData(menu.emblemAutoModal, view)
	UpgradeHub.setData(menu.upgradeHub, view)
	GearPage.setData(menu.gearPage, view)
	TeamSwap.setData(menu.teamSwap, view)
	LevelUpModal.setData(menu.levelUpModal, view)
	AscendModal.setData(menu.ascendModal, view)
	SkinsModal.setData(menu.skinsModal, view)
	AscensionsList.setData(menu.ascensionsList, view)
	BondModal.setData(menu.bondModal, view, activeTeamOf(menu))
	if menu.screen == nil then
		return
	end
	local heroId = menu.selectedHero
	if before and heroId and not LevelUpModal.isOpen(menu.levelUpModal) then
		local was = before.heroes[heroId]
		local now = view.heroes[heroId]
		if was and now and now.level > was.level then
			SoundPlayer.play("prog_level_up")
			popUp(menu, if now.level - was.level > 1 then `+{now.level - was.level} LEVELS!` else "LEVEL UP!")
		end
	end
	refresh(menu)
end

-- Opens the EMBLEMS screen on `heroId` (the hero details' EMBLEM slot); its back arrow goes back to
-- the details.
function HeroesMenu.openEmblems(menu: HeroesMenu, heroId: string)
	menu.selectedHero = heroId
	menu.selectedInGrid = false
	openEmblems(menu, heroId)
end

-- Opens the menu on EMBLEMS for `heroId` from outside it (the BAG's emblem token). Its back arrow
-- closes the menu and calls `onBack`; X closes it as usual.
function HeroesMenu.openEmblemsFrom(menu: HeroesMenu, heroId: string, onBack: () -> ())
	local view = menu.view
	if view == nil then
		return
	end
	menu.selectedHero = heroId
	menu.selectedInGrid = false
	if menu.screen == nil then
		loadTeams(menu, view)
		menu.activeTab = "Team"
		HeroDetailView.close(menu.detailView)
		refresh(menu)
	end
	openEmblems(menu, heroId)
	menu.emblemsBack = onBack
end

-- The server's answer to a roll (EmblemService).
function HeroesMenu.emblemAnswered(menu: HeroesMenu, kind: string, heroId: any, emblemId: any, kept: any, rolls: any)
	-- INSTANT CREST ROLL's answers go to the AUTO ROLL pop-up (a refusal says why in `heroId`).
	if kind == "InstantRolled" then
		EmblemAutoModal.instantAnswered(menu.emblemAutoModal, kind, emblemId, kept, rolls)
		return
	elseif kind == "Refused" and EmblemAutoModal.instantBusy(menu.emblemAutoModal) then
		EmblemAutoModal.instantAnswered(menu.emblemAutoModal, kind, heroId, nil, nil)
		return
	end
	EmblemsPage.answered(menu.emblemsPage, kind, heroId, emblemId, kept)
end

-- Opens the menu on GEAR from outside it (the BAG's ore and materials): `tab`, and for CRAFT the
-- act's chapter's materials. Its back arrow closes the menu and calls `onBack`; X closes it as usual.
function HeroesMenu.openGearFrom(menu: HeroesMenu, tab: GearPage.Tab, act: number?, chapter: number?, onBack: () -> ())
	local view = menu.view
	if view == nil then
		return
	end
	if menu.screen == nil then
		loadTeams(menu, view)
		menu.activeTab = "Team"
		HeroDetailView.close(menu.detailView)
		refresh(menu)
	end
	openGear(menu, tab, act, chapter)
	menu.gearBack = onBack
end

-- The server's answer to a power up, reforge (or auto reforge roll) or craft (ForgeService).
function HeroesMenu.forgeAnswered(menu: HeroesMenu, kind: string, first: any, second: any, third: any)
	GearPage.answered(menu.gearPage, kind, first, second, third)
end

-- The server's answer to the gear picker and EQUIP BEST (GearService).
function HeroesMenu.gearAnswered(menu: HeroesMenu, kind: string, value: any)
	if kind == "BestTeam" then
		menu.equipBestBusy = false
		-- The team shown, filled with the strongest heroes; it's saved with the others on close.
		local best = TeamSlots.padded(if typeof(value) == "table" then value else {})
		local changed = false
		for index = 1, TeamSlots.SIZE do
			local heroId = best[index]
			if typeof(heroId) == "string" and heroId ~= menu.draft[index] then
				menu.draft[index] = heroId
				changed = true
			end
		end
		SoundPlayer.play(if changed then "prog_auto_best" else "ui_click")
		popUp(menu, if changed then "STRONGEST TEAM SET!" else "THIS IS ALREADY YOUR STRONGEST TEAM")
		refresh(menu)
		return
	elseif kind == "Refused" and menu.equipBestBusy then
		menu.equipBestBusy = false
		popUp(menu, if typeof(value) == "string" then value else "CAN'T DO THAT RIGHT NOW")
		return
	end
	HeroDetailView.gearAnswered(menu.detailView, kind, value)
end

return HeroesMenu
