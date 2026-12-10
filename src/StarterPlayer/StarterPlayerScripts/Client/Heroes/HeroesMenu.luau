--!strict
-- The Comic-Tech Arcade Heroes Roster menu, opened from the left-rail HEROES tile.
-- Organized into three top tabs (Gear skipped for now):
-- - TEAM: Four full-body Equipped Team slots (FRONT 1 / BACK 1 / FRONT 2 / BACK 2),
--   AUTO BEST button, Team Power, live search / class / sort filters, and the owned heroes grid.
-- - UPGRADE: Upgrade Lab staging panel (ready for upcoming upgrade systems, showing scroll counts).
-- - INDEX: Separate full Hero Encyclopedia with collection progress bar, class & rarity filters,
--   and owned/locked silhouette cards.
-- Both TEAM and INDEX share the right-side Comic Hero Dossier inspector with stats, ultimate,
-- EQUIP/SWAP, and scroll-powered LEVEL UP. Hero cards show the class and origin icons; tapping the
-- origin in the dossier (or in the hero's details) opens the origins ring (OriginRing).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local HeroDetailView = require(script.Parent.HeroDetailView)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local OriginRing = require(script.Parent.Parent.UI.OriginRing)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave

local COLORS = SuperheroTheme.COLORS

local TEAM_SIZE = #BattleConfig.HERO_HOME_X
local SLOT_TAGS = { "FRONT 1", "BACK 1", "FRONT 2", "BACK 2" }
local ROLE_FILTERS = { "ALL", "Tank", "Fighter", "Range", "Support" }
local SORT_MODES = { "RAREST", "LEVEL", "POWER", "NAME" }
local RARITY_FILTERS = { "ALL", "Divine", "Secret", "Mythic", "Legendary", "Epic", "Rare" }
local ROLE_ORDER: { [string]: number } = { Tank = 1, Fighter = 2, Support = 3, Range = 4 }

local SCROLL_COLORS: { [string]: Color3 } = {
	small = COLORS.Emerald,
	medium = COLORS.Cyan,
	large = COLORS.Purple,
}
local SCROLL_LETTERS: { [string]: string } = { small = "S", medium = "M", large = "L" }

local GRID_COLUMNS = 6
local GRID_GAP = 0.014
local TILE_ASPECT = 0.78
-- A star's width in a star row, as a share of the row (narrower for Secret's and Divine's 7).
local STAR_WIDTH = 0.15
local LEVEL_UP_POP_TIME = 1.2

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

export type Callbacks = {
	onLevelUp: (heroId: string) -> (),
	onClose: (team: { string }) -> (),
	-- The hero details' gear picker (HeroDetailView); gearAnswered passes the server's answer back.
	onGearEquip: (id: number, heroId: string) -> (),
	onGearUnequip: (id: number) -> (),
	onGearSell: (ids: { number }) -> (),
}

type TabName = "Team" | "Upgrade" | "Index"

type TeamSlot = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	glow: Frame,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	art: ImageLabel,
	stars: { ImageLabel },
	nameLabel: TextLabel,
	levelLabel: TextLabel,
}

type GridTile = {
	heroId: string,
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	glow: Frame,
	art: ImageLabel,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	checkBadge: Frame,
	slotText: TextLabel,
	lockIcon: ImageLabel,
	stars: { ImageLabel },
	levelLabel: TextLabel,
	nameLabel: TextLabel,
}

type Dossier = {
	root: Frame,
	roleIcon: ImageLabel,
	nameLabel: TextLabel,
	rarityBadge: TextLabel,
	gradeBadge: TextLabel,
	stageGlow: Frame,
	picture: ImageLabel,
	-- The hero's origin, in the picture's corner; tapping it opens the origins ring.
	originButton: ImageButton,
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
	costLabel: TextLabel,
	scrollCounts: { [string]: TextLabel },
}

export type HeroesMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	detailView: HeroDetailView.HeroDetailView,
	originRing: OriginRing.OriginRing,
	tabs: { [TabName]: SuperheroTheme.ArcadeButton },
	activeTab: TabName,
	-- Left pages (TEAM / INDEX share the right-side Dossier; UPGRADE uses full width)
	teamLeft: Frame,
	indexLeft: Frame,
	upgradePage: Frame,
	-- TEAM widgets
	teamPowerLabel: TextLabel,
	slots: { TeamSlot },
	teamSearch: TextBox,
	teamClassButton: SuperheroTheme.ArcadeButton,
	teamSortButton: SuperheroTheme.ArcadeButton,
	teamHintLabel: TextLabel,
	teamCountLabel: TextLabel,
	teamGrid: ScrollingFrame,
	teamTiles: { [string]: GridTile },
	-- INDEX widgets
	indexCollectedLabel: TextLabel,
	indexProgressMeter: SuperheroTheme.Meter,
	indexSearch: TextBox,
	indexClassButton: SuperheroTheme.ArcadeButton,
	indexRarityButton: SuperheroTheme.ArcadeButton,
	indexGrid: ScrollingFrame,
	indexTiles: { [string]: GridTile },
	-- UPGRADE tab scroll counts
	upgradeScrolls: { [string]: TextLabel },
	-- Shared right-side inspector
	dossier: Dossier,
	-- State
	order: { string },
	view: PlayerView?,
	draft: { string },
	selectedHero: string?,
	canLevelUp: boolean,
	teamRoleIdx: number,
	teamSortIdx: number,
	indexRoleIdx: number,
	indexRarityIdx: number,
}

local HeroesMenu = {}

local function owned(menu: HeroesMenu, heroId: string): HeroSave?
	local view = menu.view
	return if view then view.heroes[heroId] else nil
end

local function showCardArt(image: ImageLabel, heroId: string?, isOwned: boolean)
	if heroId == nil then
		image.Image = ""
		image.BackgroundTransparency = 1
		return
	end
	local art = SpriteSheets.heroes[heroId]
	local source = if art == nil then "" else art.card.image
	image.Image = source
	image.BackgroundTransparency = if source == "" then 0 else 1
	image.BackgroundColor3 = if isOwned then HeroDefinitions[heroId].color else Color3.fromRGB(24, 24, 34)
	image.ImageColor3 = if isOwned then COLORS.White else Color3.fromRGB(14, 16, 24)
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
	local x = (index - 1) * (width + gap)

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
	SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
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
		SLOT_TAGS[index] or `SLOT {index}`,
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.03),
		UDim2.fromScale(0.56, 0.13),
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

	-- Full-body hero card artwork!
	local art = SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.84, 0.60), plate, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 8

	local levelLabel = SuperheroTheme.text(
		"Level",
		"",
		COLORS.White,
		UDim2.fromScale(0.50, 0.63),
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

	return {
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		glow = glow,
		roleIcon = roleIcon,
		originIcon = originIcon,
		art = art,
		stars = stars,
		nameLabel = nameLabel,
		levelLabel = levelLabel,
	}
end

local function buildGridTile(heroId: string, list: ScrollingFrame): GridTile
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

	local art = SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.86, 0.62), plate, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 8

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0.05, 0.04),
		UDim2.fromScale(0.24, 0.18),
		plate,
		true
	)
	roleIcon.ZIndex = 9

	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		UiIcons.Origins[HeroDefinitions[heroId].origin],
		UDim2.fromScale(0.05, 0.23),
		UDim2.fromScale(0.24, 0.18),
		plate,
		true
	)
	originIcon.ZIndex = 9

	-- Top-right equipped badge (emerald checkmark + slot #)
	local checkBadge = Instance.new("Frame")
	checkBadge.Name = "EquippedBadge"
	checkBadge.AnchorPoint = Vector2.new(1, 0)
	checkBadge.Position = UDim2.fromScale(0.96, 0.04)
	checkBadge.Size = UDim2.fromScale(0.34, 0.19)
	checkBadge.BackgroundColor3 = COLORS.Emerald
	checkBadge.BorderSizePixel = 0
	checkBadge.Visible = false
	checkBadge.ZIndex = 10
	checkBadge.Parent = plate
	SuperheroTheme.corner(checkBadge, 2)
	SuperheroTheme.stroke(checkBadge, COLORS.Ink, 1.2)

	local checkImg = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.06, 0.5),
		UDim2.fromScale(0.45, 0.8),
		checkBadge,
		true
	)
	checkImg.AnchorPoint = Vector2.new(0, 0.5)
	checkImg.ZIndex = 11

	local slotText = SuperheroTheme.text(
		"Slot",
		"1",
		COLORS.White,
		UDim2.fromScale(0.48, 0.05),
		UDim2.fromScale(0.48, 0.9),
		checkBadge,
		{ strokeThickness = 1.2, zIndex = 11 }
	)

	-- Center padlock overlay when unowned in INDEX
	local lockIcon =
		SuperheroTheme.icon("Lock", UiIcons.Lock, UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.36, 0.28), plate, true)
	lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	lockIcon.Visible = false
	lockIcon.ZIndex = 10

	local levelLabel = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.46, 0.62),
		UDim2.fromScale(0.50, 0.12),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 9 }
	)

	local stars = makeStarRow(plate, UDim2.fromScale(0.05, 0.74), UDim2.fromScale(0.90, 0.11), 9)

	local nameLabel = SuperheroTheme.text(
		"Name",
		string.upper(HeroDefinitions[heroId].name),
		COLORS.White,
		UDim2.fromScale(0.04, 0.855),
		UDim2.fromScale(0.92, 0.125),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	return {
		heroId = heroId,
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		plateGradient = plateGradient,
		glow = glow,
		art = art,
		roleIcon = roleIcon,
		originIcon = originIcon,
		checkBadge = checkBadge,
		slotText = slotText,
		lockIcon = lockIcon,
		stars = stars,
		levelLabel = levelLabel,
		nameLabel = nameLabel,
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

local function buildDossier(content: Frame): Dossier
	local panel = SuperheroTheme.panel({
		name = "HeroDossier",
		position = UDim2.fromScale(0.652, 0.102),
		size = UDim2.fromScale(0.348, 0.896),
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

	-- Header bar: Role icon + Hero Name + Rarity pill + optional Grade pill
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

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0.025, 0.5),
		UDim2.fromScale(0.11, 0.78),
		header,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 7

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.14, 0.10),
		UDim2.fromScale(0.54, 0.80),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)

	local rarityBadge = SuperheroTheme.text(
		"Rarity",
		"RARE",
		COLORS.White,
		UDim2.fromScale(0.69, 0.18),
		UDim2.fromScale(0.28, 0.64),
		header,
		{ strokeThickness = 1.3, zIndex = 7 }
	)
	rarityBadge.BackgroundTransparency = 0
	rarityBadge.BackgroundColor3 = COLORS.Cobalt
	SuperheroTheme.corner(rarityBadge, 2)
	SuperheroTheme.stroke(rarityBadge, COLORS.Ink, 1.3)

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

	local gradeBadge = SuperheroTheme.text(
		"Grade",
		"",
		COLORS.Ink,
		UDim2.fromScale(0.05, 0.04),
		UDim2.fromScale(0.32, 0.16),
		stage,
		{ strokeThickness = 0, zIndex = 9 }
	)
	gradeBadge.BackgroundTransparency = 0
	gradeBadge.BackgroundColor3 = COLORS.Gold
	gradeBadge.Visible = false
	SuperheroTheme.corner(gradeBadge, 2)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)

	local originButton = Instance.new("ImageButton")
	originButton.Name = "Origin"
	originButton.BackgroundColor3 = COLORS.Inset
	originButton.BackgroundTransparency = 0.2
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
	SuperheroTheme.corner(originButton, 2)
	local originStroke = SuperheroTheme.stroke(originButton, COLORS.Ink, 1.4)
	originStroke.Name = "OriginStroke"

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
	ultBox.Size = UDim2.fromScale(0.94, 0.215)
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
		UDim2.fromScale(0.04, 0.08),
		UDim2.fromScale(0.10, 0.25),
		ultBox,
		true
	)
	ultBolt.ZIndex = 7

	local ultimateName = SuperheroTheme.text(
		"UltName",
		"ULTIMATE",
		COLORS.GoldLight,
		UDim2.fromScale(0.14, 0.07),
		UDim2.fromScale(0.83, 0.25),
		ultBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
	)

	local ultimateText = SuperheroTheme.text(
		"UltDesc",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.35),
		UDim2.fromScale(0.91, 0.40),
		ultBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)
	ultimateText.TextWrapped = true
	ultimateText.TextYAlignment = Enum.TextYAlignment.Top

	local costLabel = SuperheroTheme.text(
		"Cost",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.77),
		UDim2.fromScale(0.91, 0.19),
		ultBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)

	-- Side-by-side ASCEND (opens Ascended preview) + DETAILS (opens Base Form detail view)
	local ascendButton = SuperheroTheme.arcadeButton({
		name = "AscendButton",
		text = "ASCEND",
		position = UDim2.fromScale(0.03, 0.812),
		size = UDim2.fromScale(0.45, 0.082),
		parent = box,
		palette = ASCEND_PALETTE,
		icon = UiIcons.Lock,
		zIndex = 7,
	})

	local detailsButton = SuperheroTheme.arcadeButton({
		name = "DetailsButton",
		text = "DETAILS",
		position = UDim2.fromScale(0.51, 0.812),
		size = UDim2.fromScale(0.46, 0.082),
		parent = box,
		palette = DETAILS_PALETTE,
		zIndex = 7,
	})

	-- XP Scrolls Inventory Strip at bottom of Dossier
	local scrollsBar = Instance.new("Frame")
	scrollsBar.Name = "ScrollsBar"
	scrollsBar.BackgroundColor3 = COLORS.Inset
	scrollsBar.BackgroundTransparency = 0.25
	scrollsBar.BorderSizePixel = 0
	scrollsBar.Position = UDim2.fromScale(0.03, 0.905)
	scrollsBar.Size = UDim2.fromScale(0.94, 0.082)
	scrollsBar.ZIndex = 6
	scrollsBar.Parent = box
	SuperheroTheme.stroke(scrollsBar, COLORS.Ink, 1.4)

	SuperheroTheme.text(
		"Tag",
		"SCROLLS",
		COLORS.Muted,
		UDim2.fromScale(0.025, 0.18),
		UDim2.fromScale(0.24, 0.64),
		scrollsBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 7 }
	)

	local scrollCounts: { [string]: TextLabel } = {}
	for idx, kind in HeroStats.SCROLL_ORDER do
		local chip = Instance.new("Frame")
		chip.Name = `Scroll_{kind}`
		chip.BackgroundTransparency = 1
		chip.Position = UDim2.fromScale(0.28 + (idx - 1) * 0.235, 0.12)
		chip.Size = UDim2.fromScale(0.225, 0.76)
		chip.ZIndex = 7
		chip.Parent = scrollsBar

		local badge = Instance.new("Frame")
		badge.Name = "Mark"
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.fromScale(0, 0.5)
		badge.Size = UDim2.fromScale(0.36, 0.88)
		badge.BackgroundColor3 = SCROLL_COLORS[kind]
		badge.BorderSizePixel = 0
		badge.ZIndex = 8
		badge.Parent = chip
		SuperheroTheme.corner(badge, 2)
		SuperheroTheme.stroke(badge, COLORS.Ink, 1.3)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = badge

		SuperheroTheme.text(
			"Letter",
			SCROLL_LETTERS[kind],
			COLORS.Ink,
			UDim2.fromScale(0.1, 0.08),
			UDim2.fromScale(0.8, 0.84),
			badge,
			{ strokeThickness = 0, zIndex = 9 }
		)

		scrollCounts[kind] = SuperheroTheme.text(
			"Count",
			"0",
			COLORS.White,
			UDim2.fromScale(0.40, 0.10),
			UDim2.fromScale(0.58, 0.80),
			chip,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
		)
	end

	return {
		root = panel.root,
		roleIcon = roleIcon,
		nameLabel = nameLabel,
		rarityBadge = rarityBadge,
		gradeBadge = gradeBadge,
		stageGlow = stageGlow,
		picture = picture,
		originButton = originButton,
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
		costLabel = costLabel,
		scrollCounts = scrollCounts,
	}
end

-- Computes the strongest 4-hero lineup (Tanks front, Ranged back) for the AUTO BEST button.
local function bestTeamFor(view: PlayerView): { string }
	local ids: { string } = {}
	local power: { [string]: number } = {}
	local gear = GearStats.bonuses(view.gear)
	for heroId, hero in view.heroes do
		if HeroDefinitions[heroId] then
			power[heroId] = HeroStats.power(heroId, hero.level, hero.grade, gear[heroId])
			table.insert(ids, heroId)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		if power[a] ~= power[b] then
			return power[a] > power[b]
		end
		return HeroDefinitions[a].name < HeroDefinitions[b].name
	end)
	local picked = table.move(ids, 1, math.min(#ids, TEAM_SIZE), 1, {})
	table.sort(picked, function(a: string, b: string): boolean
		local pa = ROLE_ORDER[HeroDefinitions[a].role] or 9
		local pb = ROLE_ORDER[HeroDefinitions[b].role] or 9
		if pa ~= pb then
			return pa < pb
		end
		return power[a] > power[b]
	end)
	return picked
end

local function layoutScrollGrid(
	list: ScrollingFrame,
	panelScale: UIScale,
	tiles: { [string]: GridTile },
	visibleOrder: { string }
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
	local tileW = (width - gap * (GRID_COLUMNS + 1)) / GRID_COLUMNS
	local tileH = tileW / TILE_ASPECT
	for index, heroId in visibleOrder do
		local col = (index - 1) % GRID_COLUMNS
		local row = (index - 1) // GRID_COLUMNS
		local btn = tiles[heroId].button
		btn.Position = UDim2.fromOffset(gap + col * (tileW + gap), gap + row * (tileH + gap))
		btn.Size = UDim2.fromOffset(tileW, tileH)
	end
	local rows = math.ceil(#visibleOrder / GRID_COLUMNS)
	list.CanvasSize = UDim2.fromOffset(0, gap + rows * (tileH + gap))
end

local function applyTileStyle(tile: GridTile, hero: HeroSave?, slotIndex: number?, selected: boolean)
	local def = HeroDefinitions[tile.heroId]
	local rarityColor = COLORS.Rarity[def.rarity] or COLORS.Steel
	local isOwned = hero ~= nil

	showCardArt(tile.art, tile.heroId, isOwned)
	tile.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
	tile.roleIcon.ImageTransparency = if isOwned then 0 else 0.45
	tile.originIcon.ImageTransparency = if isOwned then 0 else 0.45
	tile.lockIcon.Visible = not isOwned
	tile.checkBadge.Visible = slotIndex ~= nil
	tile.slotText.Text = if slotIndex then tostring(slotIndex) else ""

	tile.glow.BackgroundColor3 = if isOwned then rarityColor else COLORS.SlateDeep
	tile.glow.BackgroundTransparency = if isOwned then 0.62 else 0.85
	tile.plateGradient.Color = if isOwned
		then ColorSequence.new(COLORS.PlateTop, COLORS.Inset)
		else ColorSequence.new(COLORS.DownPlateTop, COLORS.Track)

	tile.levelLabel.Text = if hero then `LV {hero.level}` else "LOCKED"
	tile.levelLabel.TextColor3 = if isOwned then COLORS.GoldLight else COLORS.Muted
	tile.nameLabel.TextColor3 = if isOwned then COLORS.White else COLORS.Muted
	setStarRow(tile.stars, tile.heroId, not isOwned)

	if selected then
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	elseif isOwned then
		tile.rimGradient.Color =
			ColorSequence.new(rarityColor:Lerp(COLORS.White, 0.3), rarityColor:Lerp(COLORS.Ink, 0.4))
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	else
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
	menu.upgradePage.Visible = menu.activeTab == "Upgrade"
	menu.dossier.root.Visible = menu.activeTab ~= "Upgrade"
end

local function refreshSlots(menu: HeroesMenu)
	for index, slot in menu.slots do
		local heroId = menu.draft[index]
		local hero = if heroId then owned(menu, heroId) else nil
		local selected = heroId ~= nil and menu.selectedHero == heroId
		showCardArt(slot.art, heroId, true)
		if heroId then
			local def = HeroDefinitions[heroId]
			local rarityColor = COLORS.Rarity[def.rarity] or COLORS.Steel
			slot.roleIcon.Visible = true
			slot.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
			slot.originIcon.Visible = true
			slot.originIcon.Image = UiIcons.Origins[def.origin]
			slot.glow.BackgroundColor3 = rarityColor
			slot.nameLabel.Text = string.upper(def.name)
			slot.nameLabel.TextColor3 = COLORS.White
			slot.levelLabel.Text = if hero then `LV {hero.level}` else ""
			setStarRow(slot.stars, heroId, false)
			if selected then
				slot.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
				slot.rimStroke.Color = COLORS.GoldLight
				slot.rimStroke.Thickness = 3
			else
				slot.rimGradient.Color =
					ColorSequence.new(rarityColor:Lerp(COLORS.White, 0.32), rarityColor:Lerp(COLORS.Ink, 0.35))
				slot.rimStroke.Color = COLORS.Ink
				slot.rimStroke.Thickness = 2.2
			end
		else
			slot.roleIcon.Visible = false
			slot.originIcon.Visible = false
			slot.glow.BackgroundColor3 = COLORS.SlateDeep
			slot.nameLabel.Text = "OPEN SLOT"
			slot.nameLabel.TextColor3 = COLORS.Muted
			slot.levelLabel.Text = ""
			setStarRow(slot.stars, nil, true)
			slot.rimGradient.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
			slot.rimStroke.Color = COLORS.Ink
			slot.rimStroke.Thickness = 2
		end
	end
end

local function refreshTeamGrid(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	local query = string.lower(menu.teamSearch.Text)
	local roleFilter = ROLE_FILTERS[menu.teamRoleIdx]
	local sortMode = SORT_MODES[menu.teamSortIdx]

	menu.teamClassButton.setText(`CLASS: {string.upper(roleFilter)}`)
	menu.teamSortButton.setText(`SORT: {sortMode}`)

	local list: { string } = {}
	local ownedCount = 0
	for _, heroId in menu.order do
		local hero = view.heroes[heroId]
		if hero then
			ownedCount += 1
			local def = HeroDefinitions[heroId]
			local matchesRole = roleFilter == "ALL" or def.role == roleFilter
			local matchesQuery = query == "" or string.find(string.lower(def.name), query, 1, true) ~= nil
			if matchesRole and matchesQuery then
				table.insert(list, heroId)
			end
		end
	end

	local gear = GearStats.bonuses(view.gear)
	table.sort(list, function(a: string, b: string): boolean
		local ha, hb = view.heroes[a], view.heroes[b]
		if sortMode == "LEVEL" then
			if ha.level ~= hb.level then
				return ha.level > hb.level
			end
		elseif sortMode == "POWER" then
			local pa = HeroStats.power(a, ha.level, ha.grade, gear[a])
			local pb = HeroStats.power(b, hb.level, hb.grade, gear[b])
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
			applyTileStyle(tile, view.heroes[heroId], table.find(menu.draft, heroId), menu.selectedHero == heroId)
		end
	end
	layoutScrollGrid(menu.teamGrid, menu.modal.panelScale, menu.teamTiles, list)

	menu.teamPowerLabel.Text = SuperheroTheme.withCommas(HeroStats.teamPower(menu.draft, view.heroes, gear))
	if #menu.draft < TEAM_SIZE then
		menu.teamHintLabel.Text = "OPEN SLOT READY — PICK A HERO AND TAP EQUIP"
		menu.teamHintLabel.TextColor3 = COLORS.EmeraldLight
	else
		menu.teamHintLabel.Text = "TAP A HERO TO INSPECT, REMOVE, OR VIEW DETAILS"
		menu.teamHintLabel.TextColor3 = COLORS.Muted
	end
	menu.teamCountLabel.Text = `TEAM {#menu.draft}/{TEAM_SIZE}  •  OWNED {ownedCount}/{#menu.order}`
end

local function refreshIndexGrid(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	local query = string.lower(menu.indexSearch.Text)
	local roleFilter = ROLE_FILTERS[menu.indexRoleIdx]
	local rarityFilter = RARITY_FILTERS[menu.indexRarityIdx]

	menu.indexClassButton.setText(`CLASS: {string.upper(roleFilter)}`)
	menu.indexRarityButton.setText(`RARITY: {string.upper(rarityFilter)}`)

	local ownedCount = 0
	local visible: { string } = {}
	for _, heroId in menu.order do
		if view.heroes[heroId] then
			ownedCount += 1
		end
		local def = HeroDefinitions[heroId]
		local matchesRole = roleFilter == "ALL" or def.role == roleFilter
		local matchesRarity = rarityFilter == "ALL" or def.rarity == rarityFilter
		local matchesQuery = query == "" or string.find(string.lower(def.name), query, 1, true) ~= nil
		if matchesRole and matchesRarity and matchesQuery then
			table.insert(visible, heroId)
		end
	end

	menu.indexCollectedLabel.Text = `COLLECTED {ownedCount} / {#menu.order}`
	menu.indexProgressMeter.setValue(ownedCount / math.max(#menu.order, 1), 0.25)

	for _, heroId in visible do
		local tile = menu.indexTiles[heroId]
		if tile then
			applyTileStyle(tile, view.heroes[heroId], table.find(menu.draft, heroId), menu.selectedHero == heroId)
		end
	end
	layoutScrollGrid(menu.indexGrid, menu.modal.panelScale, menu.indexTiles, visible)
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
	local rarityColor = COLORS.Rarity[def.rarity] or COLORS.Steel

	d.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
	d.originButton.Image = UiIcons.Origins[def.origin]
	d.nameLabel.Text = string.upper(def.name)
	d.rarityBadge.Text = string.upper(def.rarity)
	d.rarityBadge.BackgroundColor3 = rarityColor
	d.stageGlow.BackgroundColor3 = if isOwned then rarityColor else COLORS.SlateDeep
	showCardArt(d.picture, heroId, isOwned)
	setStarRow(d.stars, heroId, not isOwned)

	d.gradeBadge.Visible = isOwned and grade > 0
	d.gradeBadge.Text = `+{grade}`

	local maxed = level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(level)
	local xp = if hero then hero.xp else 0
	d.levelLabel.Text = `LV {level} / {HeroStats.MAX_LEVEL}`

	local gear = if isOwned then GearStats.bonus(view.gear, heroId) else nil
	local stats = HeroStats.stats(heroId, level, grade, gear)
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
	d.pwrValue.Text = SuperheroTheme.withCommas(HeroStats.power(heroId, level, grade, gear))
	d.extraStats.Text =
		`SPD {string.format("%.2f", 1 / stats.attackInterval)}/S  •  CRIT {math.round(stats.critChance * 100)}%`

	d.ultimateName.Text = `ULT: {string.upper(def.ultimate.name)}`
	d.ultimateText.Text = string.upper(HeroStats.describeUltimate(def.ultimate))

	local scrolls = view.scrolls :: any
	local available = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		local qty = scrolls[kind] or 0
		available += qty * HeroStats.SCROLL_XP[kind]
		d.scrollCounts[kind].Text = SuperheroTheme.withCommas(qty)
		menu.upgradeScrolls[kind].Text = SuperheroTheme.withCommas(qty)
	end

	-- REMOVE / EQUIP button state (no swapping!)
	local slotIndex = table.find(menu.draft, heroId)
	if not isOwned then
		d.equipButton.setText("LOCKED")
		d.equipButton.setPalette(DISABLED_PALETTE)
	elseif slotIndex then
		if #menu.draft <= 1 then
			d.equipButton.setText("LAST HERO")
			d.equipButton.setPalette(DISABLED_PALETTE)
		else
			d.equipButton.setText("REMOVE")
			d.equipButton.setPalette(REMOVE_PALETTE)
		end
	else
		if #menu.draft >= TEAM_SIZE then
			d.equipButton.setText("TEAM FULL")
			d.equipButton.setPalette(DISABLED_PALETTE)
		else
			d.equipButton.setText("EQUIP")
			d.equipButton.setPalette(EQUIP_PALETTE)
		end
	end

	-- Level Up button state
	local needed = toNext - xp
	menu.canLevelUp = isOwned and not maxed and available >= needed
	if not isOwned then
		d.levelUpButton.setText("LOCKED")
		d.levelUpButton.setPalette(DISABLED_PALETTE)
		d.costLabel.Text = "SUMMON HEROES IN THE PORTAL TO RECRUIT"
		d.costLabel.TextColor3 = COLORS.Muted
	elseif maxed then
		d.levelUpButton.setText("MAX LV")
		d.levelUpButton.setPalette(DISABLED_PALETTE)
		d.costLabel.Text = "MAXIMUM HERO LEVEL REACHED"
		d.costLabel.TextColor3 = COLORS.GoldLight
	elseif menu.canLevelUp then
		d.levelUpButton.setText("LEVEL UP")
		d.levelUpButton.setPalette(UPGRADE_READY_PALETTE)
		d.costLabel.Text = `USES {SuperheroTheme.withCommas(needed)} XP OF SCROLLS`
		d.costLabel.TextColor3 = COLORS.EmeraldLight
	else
		d.levelUpButton.setText("LEVEL UP")
		d.levelUpButton.setPalette(DISABLED_PALETTE)
		d.costLabel.Text = `NEEDS {SuperheroTheme.withCommas(needed)} XP (MORE SCROLLS)`
		d.costLabel.TextColor3 = COLORS.CrimsonLight
	end
end

local function refresh(menu: HeroesMenu)
	refreshTabs(menu)
	refreshSlots(menu)
	refreshTeamGrid(menu)
	refreshIndexGrid(menu)
	refreshDossier(menu)
	if menu.view then
		HeroDetailView.sync(menu.detailView, menu.view, menu.draft)
	end
end

-- Pure REMOVE / EQUIP team toggle (no swapping): removes an equipped hero (down to 1)
-- or equips an unequipped owned hero into the first open slot (up to TEAM_SIZE).
local function toggleTeamMember(menu: HeroesMenu, heroId: string)
	if not owned(menu, heroId) then
		return
	end
	local existing = table.find(menu.draft, heroId)
	if existing then
		if #menu.draft > 1 then
			table.remove(menu.draft, existing)
		end
	elseif #menu.draft < TEAM_SIZE then
		table.insert(menu.draft, heroId)
	end
	refresh(menu)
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

local function open(menu: HeroesMenu)
	local view = menu.view
	if view == nil then
		return
	end
	menu.draft = table.clone(view.team)
	menu.selectedHero = menu.draft[1] or menu.order[1]
	menu.activeTab = "Team"
	HeroDetailView.close(menu.detailView)
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function close(menu: HeroesMenu)
	if not menu.modal.shade.Visible then
		return
	end
	HeroDetailView.close(menu.detailView)
	OriginRing.close(menu.originRing)
	menu.modal.shade.Visible = false
	menu.callbacks.onClose(table.clone(menu.draft))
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
	tabBar.Position = UDim2.fromScale(0, 0.004)
	tabBar.Size = UDim2.fromScale(1, 0.082)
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
	teamLeft.Position = UDim2.fromScale(0, 0.102)
	teamLeft.Size = UDim2.fromScale(0.638, 0.896)
	teamLeft.ZIndex = 5
	teamLeft.Parent = content

	-- Equipped Team panel
	local teamBox = Instance.new("Frame")
	teamBox.Name = "EquippedTeamBox"
	teamBox.BackgroundColor3 = COLORS.Inset
	teamBox.BackgroundTransparency = 0.25
	teamBox.BorderSizePixel = 0
	teamBox.Position = UDim2.fromScale(0, 0)
	teamBox.Size = UDim2.fromScale(1, 0.425)
	teamBox.ZIndex = 5
	teamBox.Parent = teamLeft
	SuperheroTheme.corner(teamBox, 4)
	SuperheroTheme.stroke(teamBox, COLORS.Steel, 1.8)

	SuperheroTheme.text(
		"TeamHeader",
		"EQUIPPED TEAM",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.03),
		UDim2.fromScale(0.29, 0.14),
		teamBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)

	local autoBestButton = SuperheroTheme.arcadeButton({
		name = "AutoBest",
		text = "AUTO BEST",
		position = UDim2.fromScale(0.33, 0.025),
		size = UDim2.fromScale(0.22, 0.155),
		parent = teamBox,
		palette = FILTER_PALETTE,
		zIndex = 7,
	})

	local pwrIcon = SuperheroTheme.icon(
		"TeamPowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.58, 0.10),
		UDim2.fromScale(0.06, 0.13),
		teamBox,
		true
	)
	pwrIcon.AnchorPoint = Vector2.new(0, 0.5)
	pwrIcon.ZIndex = 6

	SuperheroTheme.text(
		"PowerTag",
		"TEAM POWER",
		COLORS.Muted,
		UDim2.fromScale(0.635, 0.038),
		UDim2.fromScale(0.185, 0.12),
		teamBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 6 }
	)

	local teamPowerLabel = SuperheroTheme.text(
		"TeamPower",
		"0",
		COLORS.GoldLight,
		UDim2.fromScale(0.81, 0.025),
		UDim2.fromScale(0.17, 0.15),
		teamBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 6 }
	)

	local slotsRow = Instance.new("Frame")
	slotsRow.Name = "SlotsRow"
	slotsRow.BackgroundTransparency = 1
	slotsRow.Position = UDim2.fromScale(0.015, 0.20)
	slotsRow.Size = UDim2.fromScale(0.97, 0.76)
	slotsRow.ZIndex = 6
	slotsRow.Parent = teamBox

	local slots: { TeamSlot } = {}
	for index = 1, TEAM_SIZE do
		table.insert(slots, buildTeamSlot(index, slotsRow))
	end

	-- Filter bar: Search + Class filter + Sort filter
	local teamSearch = makeSearchBox(teamLeft, UDim2.fromScale(0, 0.442), UDim2.fromScale(0.34, 0.078))
	local teamClassButton = SuperheroTheme.arcadeButton({
		name = "ClassFilter",
		text = "CLASS: ALL",
		position = UDim2.fromScale(0.355, 0.442),
		size = UDim2.fromScale(0.315, 0.078),
		parent = teamLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local teamSortButton = SuperheroTheme.arcadeButton({
		name = "SortFilter",
		text = "SORT: RAREST",
		position = UDim2.fromScale(0.685, 0.442),
		size = UDim2.fromScale(0.315, 0.078),
		parent = teamLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})

	local teamHintLabel = SuperheroTheme.text(
		"Hint",
		"TAP A SLOT, THEN A HERO, TO SWAP YOUR TEAM",
		COLORS.Muted,
		UDim2.fromScale(0.005, 0.530),
		UDim2.fromScale(0.58, 0.038),
		teamLeft,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 6 }
	)
	local teamCountLabel = SuperheroTheme.text(
		"Count",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.59, 0.530),
		UDim2.fromScale(0.405, 0.038),
		teamLeft,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 6 }
	)

	local teamGrid = buildScrollingList("OwnedRoster", UDim2.fromScale(0, 0.576), UDim2.fromScale(1, 0.424), teamLeft)

	-- === LEFT COLUMN: SEPARATE INDEX TAB ===
	local indexLeft = Instance.new("Frame")
	indexLeft.Name = "IndexLeft"
	indexLeft.BackgroundTransparency = 1
	indexLeft.Position = UDim2.fromScale(0, 0.102)
	indexLeft.Size = UDim2.fromScale(0.638, 0.896)
	indexLeft.Visible = false
	indexLeft.ZIndex = 5
	indexLeft.Parent = content

	local indexHeader = Instance.new("Frame")
	indexHeader.Name = "IndexHeader"
	indexHeader.BackgroundColor3 = COLORS.Inset
	indexHeader.BackgroundTransparency = 0.25
	indexHeader.BorderSizePixel = 0
	indexHeader.Size = UDim2.fromScale(1, 0.115)
	indexHeader.ZIndex = 5
	indexHeader.Parent = indexLeft
	SuperheroTheme.corner(indexHeader, 4)
	SuperheroTheme.stroke(indexHeader, COLORS.Steel, 1.8)

	local indexCollectedLabel = SuperheroTheme.text(
		"Collected",
		"COLLECTED 0 / 0",
		COLORS.GoldLight,
		UDim2.fromScale(0.025, 0.16),
		UDim2.fromScale(0.42, 0.68),
		indexHeader,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 6 }
	)
	local indexProgressMeter = SuperheroTheme.meter({
		name = "CollectionProgress",
		position = UDim2.fromScale(0.46, 0.24),
		size = UDim2.fromScale(0.515, 0.52),
		parent = indexHeader,
		fillLight = COLORS.GoldLight,
		fillMain = COLORS.Amber,
		zIndex = 6,
	})

	local indexSearch = makeSearchBox(indexLeft, UDim2.fromScale(0, 0.132), UDim2.fromScale(0.34, 0.078))
	local indexClassButton = SuperheroTheme.arcadeButton({
		name = "IndexClassFilter",
		text = "CLASS: ALL",
		position = UDim2.fromScale(0.355, 0.132),
		size = UDim2.fromScale(0.315, 0.078),
		parent = indexLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})
	local indexRarityButton = SuperheroTheme.arcadeButton({
		name = "IndexRarityFilter",
		text = "RARITY: ALL",
		position = UDim2.fromScale(0.685, 0.132),
		size = UDim2.fromScale(0.315, 0.078),
		parent = indexLeft,
		palette = FILTER_PALETTE,
		zIndex = 6,
	})

	local indexGrid = buildScrollingList("IndexGrid", UDim2.fromScale(0, 0.228), UDim2.fromScale(1, 0.772), indexLeft)

	-- === FULL-WIDTH UPGRADE TAB (Ready for upcoming Upgrade systems!) ===
	local upgradePage = Instance.new("Frame")
	upgradePage.Name = "UpgradePage"
	upgradePage.BackgroundTransparency = 1
	upgradePage.Position = UDim2.fromScale(0, 0.102)
	upgradePage.Size = UDim2.fromScale(1, 0.896)
	upgradePage.Visible = false
	upgradePage.ZIndex = 5
	upgradePage.Parent = content

	local upgradeBox = SuperheroTheme.panel({
		name = "UpgradeLabPanel",
		position = UDim2.fromScale(0.5, 0.48),
		size = UDim2.fromScale(0.66, 0.62),
		anchor = Vector2.new(0.5, 0.5),
		parent = upgradePage,
		rimLight = COLORS.CyanLight,
		rimMid = COLORS.Cobalt,
		rimDeep = COLORS.CobaltDeep,
		rivets = true,
		halftone = true,
		zIndex = 6,
	})

	local labIcon = SuperheroTheme.icon(
		"Spark",
		UiIcons.Spark,
		UDim2.fromScale(0.5, 0.18),
		UDim2.fromScale(0.18, 0.22),
		upgradeBox.body,
		true
	)
	labIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	labIcon.ZIndex = 7

	SuperheroTheme.text(
		"Title",
		"HERO UPGRADE LAB",
		COLORS.GoldLight,
		UDim2.fromScale(0.08, 0.30),
		UDim2.fromScale(0.84, 0.16),
		upgradeBox.body,
		{ strokeThickness = 2.2, zIndex = 7 }
	)
	SuperheroTheme.text(
		"Sub",
		"UPGRADE SYSTEMS COMING SOON — USE LEVEL UP IN THE TEAM TAB FOR NOW!",
		COLORS.OffWhite,
		UDim2.fromScale(0.10, 0.48),
		UDim2.fromScale(0.80, 0.16),
		upgradeBox.body,
		{ strokeThickness = 1.4, zIndex = 7 }
	).TextWrapped =
		true

	-- Live scroll inventory preview inside Upgrade Lab
	local upgradeScrolls: { [string]: TextLabel } = {}
	for idx, kind in HeroStats.SCROLL_ORDER do
		local chip = Instance.new("Frame")
		chip.Name = `LabScroll_{kind}`
		chip.BackgroundColor3 = COLORS.Inset
		chip.BorderSizePixel = 0
		chip.Position = UDim2.fromScale(0.12 + (idx - 1) * 0.265, 0.72)
		chip.Size = UDim2.fromScale(0.23, 0.18)
		chip.ZIndex = 7
		chip.Parent = upgradeBox.body
		SuperheroTheme.corner(chip, 3)
		SuperheroTheme.stroke(chip, SCROLL_COLORS[kind], 1.8)

		SuperheroTheme.text(
			"Kind",
			`{SCROLL_LETTERS[kind]} SCROLLS`,
			SCROLL_COLORS[kind],
			UDim2.fromScale(0.08, 0.08),
			UDim2.fromScale(0.84, 0.36),
			chip,
			{ strokeThickness = 1.2, zIndex = 8 }
		)
		upgradeScrolls[kind] = SuperheroTheme.text(
			"Count",
			"0",
			COLORS.White,
			UDim2.fromScale(0.08, 0.44),
			UDim2.fromScale(0.84, 0.48),
			chip,
			{ strokeThickness = 1.6, zIndex = 8 }
		)
	end

	-- === RIGHT COLUMN: SHARED HERO DOSSIER ===
	local dossier = buildDossier(content)
	local order = MenuKit.heroOrder()

	local menu: HeroesMenu
	local detailView = HeroDetailView.create(menuLayer, {
		onEquipToggle = function(heroId: string)
			toggleTeamMember(menu, heroId)
		end,
		onLevelUp = function(heroId: string)
			callbacks.onLevelUp(heroId)
		end,
		onClose = function()
			refresh(menu)
		end,
		onShowOrigin = function(origin)
			OriginRing.open(menu.originRing, origin)
		end,
		onGearEquip = callbacks.onGearEquip,
		onGearUnequip = callbacks.onGearUnequip,
		onGearSell = callbacks.onGearSell,
	})
	-- Over the hero's details (which sit at ZIndex 20).
	local originRing = OriginRing.create(menuLayer, 30)

	menu = {
		callbacks = callbacks,
		modal = modal,
		detailView = detailView,
		originRing = originRing,
		tabs = tabs,
		activeTab = "Team",
		teamLeft = teamLeft,
		indexLeft = indexLeft,
		upgradePage = upgradePage,
		teamPowerLabel = teamPowerLabel,
		slots = slots,
		teamSearch = teamSearch,
		teamClassButton = teamClassButton,
		teamSortButton = teamSortButton,
		teamHintLabel = teamHintLabel,
		teamCountLabel = teamCountLabel,
		teamGrid = teamGrid,
		teamTiles = {},
		indexCollectedLabel = indexCollectedLabel,
		indexProgressMeter = indexProgressMeter,
		indexSearch = indexSearch,
		indexClassButton = indexClassButton,
		indexRarityButton = indexRarityButton,
		indexGrid = indexGrid,
		indexTiles = {},
		upgradeScrolls = upgradeScrolls,
		dossier = dossier,
		order = order,
		view = nil,
		draft = {},
		selectedHero = nil,
		canLevelUp = false,
		teamRoleIdx = 1,
		teamSortIdx = 1,
		indexRoleIdx = 1,
		indexRarityIdx = 1,
	}

	-- Populate both grids (Team shows owned; Index shows every hero)
	for _, heroId in order do
		local teamTile = buildGridTile(heroId, teamGrid)
		menu.teamTiles[heroId] = teamTile
		teamTile.button.Activated:Connect(function()
			menu.selectedHero = heroId
			refresh(menu)
		end)

		local indexTile = buildGridTile(heroId, indexGrid)
		menu.indexTiles[heroId] = indexTile
		indexTile.button.Activated:Connect(function()
			menu.selectedHero = heroId
			refresh(menu)
		end)
	end

	-- Wire tabs
	for tabName, btn in tabs do
		btn.root.Activated:Connect(function()
			menu.activeTab = tabName
			refresh(menu)
		end)
	end

	-- Wire team slots (tap to inspect the hero in that slot — no swap mode)
	for index, slot in slots do
		slot.button.Activated:Connect(function()
			local heroId = menu.draft[index]
			if heroId then
				menu.selectedHero = heroId
				refresh(menu)
			end
		end)
	end

	autoBestButton.root.Activated:Connect(function()
		if menu.view then
			menu.draft = bestTeamFor(menu.view)
			refresh(menu)
		end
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
		if heroId and menu.canLevelUp then
			callbacks.onLevelUp(heroId)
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
			HeroDetailView.open(menu.detailView, heroId, menu.view, menu.draft, "Base")
		end
	end)

	-- Wire filters & search
	teamSearch:GetPropertyChangedSignal("Text"):Connect(function()
		refreshTeamGrid(menu)
	end)
	teamClassButton.root.Activated:Connect(function()
		menu.teamRoleIdx = (menu.teamRoleIdx % #ROLE_FILTERS) + 1
		refreshTeamGrid(menu)
	end)
	teamSortButton.root.Activated:Connect(function()
		menu.teamSortIdx = (menu.teamSortIdx % #SORT_MODES) + 1
		refreshTeamGrid(menu)
	end)

	indexSearch:GetPropertyChangedSignal("Text"):Connect(function()
		refreshIndexGrid(menu)
	end)
	indexClassButton.root.Activated:Connect(function()
		menu.indexRoleIdx = (menu.indexRoleIdx % #ROLE_FILTERS) + 1
		refreshIndexGrid(menu)
	end)
	indexRarityButton.root.Activated:Connect(function()
		menu.indexRarityIdx = (menu.indexRarityIdx % #RARITY_FILTERS) + 1
		refreshIndexGrid(menu)
	end)

	teamGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		refreshTeamGrid(menu)
	end)
	indexGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		refreshIndexGrid(menu)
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
	return menu.modal.shade.Visible
end

function HeroesMenu.setData(menu: HeroesMenu, view: PlayerView)
	local before = menu.view
	menu.view = view
	if not menu.modal.shade.Visible then
		return
	end
	local heroId = menu.selectedHero
	if before and heroId then
		local was = before.heroes[heroId]
		local now = view.heroes[heroId]
		if was and now and now.level > was.level then
			popUp(menu, if now.level - was.level > 1 then `+{now.level - was.level} LEVELS!` else "LEVEL UP!")
		end
	end
	refresh(menu)
end

-- The server's answer to the gear picker (GearService).
function HeroesMenu.gearAnswered(menu: HeroesMenu, kind: string, value: any)
	HeroDetailView.gearAnswered(menu.detailView, kind, value)
end

return HeroesMenu
