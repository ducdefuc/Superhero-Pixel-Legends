--!strict
-- The Comic-Tech Arcade Pet Vault modal, opened from the HUD's PETS tile.
-- The battle keeps running live behind it. Two focused tabs:
-- - HATCHERY: Unique 3-column Superhero Bio-Incubator Lab:
--   * Left: Embedded scrollable DROP RATES (all 6 rarity egg tiers + all 25 pets with exact %,
--     owned checks, and click-to-preview either any egg or any pet live inside the incubator!)
--   * Center: Bubbling Glass Bio-Incubator Core with interactive tap-to-wiggle Mystery Egg
--   * Right: Grade Roll Odds Scanner (D..S) + HATCH x1 / HATCH x10 (OVERDRIVE!) / FAST HATCH
-- - MY PETS: 5-column pet collection grid alongside a Comic-Tech Pet Dossier with a tilted rarity
--   comic spotlight, spinning sunburst + bio-nest pad, structured TEAM PASSIVE & AUTO SKILL cards,
--   and EQUIP / LOCK / FUSE. Above the grid, as in the BAG's GEAR tab: one ROLE button that turns through
--   the roles, AUTO SELL, SELL (the pet shown) and MULTI SELL (tick pets, or a whole rarity with the row
--   that opens under the bar, then SELL sells them all). Selling by hand is free; AUTO SELL needs the
--   Auto Sell Pets pass (owner, 2026-12-31): without it the button has a lock and a tap opens the pass's
--   purchase. It opens its own window (AutoSellGrid): which hatched pets are sold at once. A locked pet (owner, 2026-12-31) has a padlock and
--   can't be sold, ticked, used up by a fuse or traded until it's unlocked, like gear in the BAG.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local PetAutoSell = require(ReplicatedStorage.Features.Pets.PetAutoSell)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local RarityTicks = require(script.Parent.Parent.UI.RarityTicks)
local AutoSellGrid = require(script.Parent.Parent.Gear.AutoSellGrid)
local PetFuseModal = require(script.Parent.PetFuseModal)
local PetHatchReveal = require(script.Parent.PetHatchReveal)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PetSave = PetTypes.PetSave
type HatchResult = PetTypes.HatchResult
type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local PET_ICONS = UiIcons.Pets
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)
local GRADE_COLORS = MenuKit.GRADE_COLORS
local ROLE_COLORS = MenuKit.PET_ROLE_COLORS

local RARITY_DESC = { "Divine", "Secret", "Mythic", "Legendary", "Epic", "Rare" }
local GRADE_GRID_ODDS = {
	{ grade = "A", pct = "20%" },
	{ grade = "B", pct = "25%" },
	{ grade = "C", pct = "25%" },
	{ grade = "D", pct = "20%" },
}
local ROLE_FILTERS = { "All", "Attack", "Defense", "Support" }
local ROLE_FILTER_LABELS: { [string]: string } = {
	All = "ALL",
	Attack = "ATTACK",
	Defense = "DEFENSE",
	Support = "SUPPORT",
}

-- The pet grid's top, and with MULTI SELL's rarity row (RarityTicks) above it.
local LIST_TOP = 0.095
local LIST_TOP_MULTI = 0.222

-- The bar's SELL, and during MULTI SELL, when it takes AUTO SELL's place too.
local SELL_X, SELL_WIDTH = 0.305, 0.145
local SELL_X_MULTI, SELL_WIDTH_MULTI = 0.155, 0.295
local BAR_HEIGHT = 0.078

-- A tile's padlock: under the EQUIPPED tick or tick box, as on the gear tiles.
local LOCK_POSITION = UDim2.fromScale(0.96, 0.265)
local LOCK_SIZE = UDim2.fromScale(0.28, 0.28)

local GRID_COLUMNS = 5
local GRID_GAP = 0.018
local TILE_ASPECT = 0.80
local RATES_ROW_RATIO = 0.116
local SELL_CONFIRM_TIME = 3
local POP_TIME = 1.1

local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local ROLE_SHORT: { [string]: string } = { Attack = "ATK", Defense = "DEF", Support = "SUP" }
local SILHOUETTE_COLOR = Color3.fromRGB(10, 12, 20)
local UNOWNED_SLOT_BG = Color3.fromRGB(40, 56, 84)

local TAB_ACTIVE = SuperheroTheme.BUTTONS.Gold
local TAB_INACTIVE = SuperheroTheme.BUTTONS.Cobalt
local EMERALD = SuperheroTheme.BUTTONS.Green
local GOLD = SuperheroTheme.BUTTONS.Gold
local CRIMSON = SuperheroTheme.BUTTONS.Red
local SLATE = SuperheroTheme.BUTTONS.Disabled
local SKIP_OFF = SuperheroTheme.BUTTONS.Slate
local PASS_LOCKED = SuperheroTheme.BUTTONS.Purple
local FILTER_ACTIVE = SuperheroTheme.BUTTONS.Cyan

export type Callbacks = {
	-- HATCH: 1 or PetConfig.HATCH_MANY (the server hatches as many as there are eggs and room for).
	onHatch: (count: number) -> (),
	onEquip: (id: number) -> (),
	-- One pet, or many with MULTI SELL.
	onSell: (ids: { number }) -> (),
	-- LOCK or UNLOCK on a pet. lockAnswered passes the server's answer back.
	onLock: (id: number, locked: boolean) -> (),
	-- AUTO SELL's ticked boxes changed: every ticked box. autoSellAnswered passes the answer back.
	onAutoSell: (keys: { string }) -> (),
	-- The locked AUTO SELL was tapped: opens the pass's Roblox purchase.
	onBuyPass: (passId: string) -> (),
	onFuse: (targetId: number, fodderId: number) -> (),
	onClose: () -> (),
}

type HatchActionButton = {
	root: TextButton,
	face: ImageLabel,
	title: TextLabel,
	costLabel: TextLabel,
	activeSlice: string,
	enabled: boolean,
}

type PetTile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	equippedBadge: Frame,
	-- MULTI SELL's tick box, and the tick in it.
	markBox: Frame,
	markTick: ImageLabel,
	-- The padlock, shown while the pet is locked.
	lockBadge: Frame,
	gradeBadge: Frame,
	gradeLabel: TextLabel,
	starStrip: Frame,
	starIcons: { ImageLabel },
	rarity: string,
	rarityColor: Color3,
	-- The pet the tile was drawn for. A pet id can come back as another pet (admin mode swaps in
	-- its own save, whose ids start over), so a tile whose pet differs is drawn again.
	petId: string,
}

type BioBubble = {
	frame: Frame,
	baseX: number,
	speed: number,
	phase: number,
}

type RateEntry = {
	ownedCheck: ImageLabel,
	icon: ImageLabel?,
	iconSlot: Frame,
	nameLabel: TextLabel,
	rarityColor: Color3,
	-- Whether the player has ever had this pet (PlayerView.unlockedPets).
	unlocked: boolean,
}

type Details = {
	body: Frame,
	filled: Frame,
	empty: TextLabel,
	slashGradient: UIGradient,
	stageSunburst: ImageLabel,
	stageTrim: ImageLabel,
	stageNest: ImageLabel,
	picture: ImageLabel,
	pictureScale: UIScale,
	gradeBadge: Frame,
	gradeText: TextLabel,
	lockBadge: Frame,
	rarityTag: SuperheroTheme.RarityBadge,
	name: TextLabel,
	stars: { ImageLabel },
	starBoostText: TextLabel,
	roleBadge: Frame,
	roleText: TextLabel,
	qualityText: TextLabel,
	passive: TextLabel,
	skillName: TextLabel,
	skillCooldown: TextLabel,
	skillText: TextLabel,
	equipButton: ArcadeButton,
	lockButton: ArcadeButton,
	fuseButton: ArcadeButton,
}

export type PetsMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	revealLayer: Frame,
	tabs: { [string]: ArcadeButton },
	hatchNotify: ImageLabel,
	pages: { [string]: Frame },
	activeTab: string,
	eggCount: TextLabel,
	storage: TextLabel,
	gems: TextLabel,
	-- Hatchery Bio-Incubator Lab controls
	centerEgg: ImageLabel,
	centerEggScale: UIScale,
	centerSunburst: ImageLabel,
	centerSunburstScale: UIScale,
	incubatorBubbles: { BioBubble },
	hatchOne: HatchActionButton,
	hatchMany: HatchActionButton,
	hatchStatus: TextLabel,
	skipToggle: ArcadeButton,
	animConn: RBXScriptConnection?,
	animTime: number,
	-- My Pets tab controls
	filterButton: ArcadeButton,
	activeFilter: string,
	-- AUTO SELL: its button, window and grid, and the changes sent and not answered yet.
	autoSellButton: ArcadeButton,
	autoSellModal: SuperheroTheme.Modal,
	autoSell: AutoSellGrid.AutoSellGrid,
	autoSellPending: number,
	sellButton: ArcadeButton,
	multiButton: ArcadeButton,
	rarityTicks: RarityTicks.RarityTicks,
	listPanel: Frame,
	list: ScrollingFrame,
	listEmpty: TextLabel,
	tiles: { [number]: PetTile },
	order: { number },
	details: Details,
	fuseModal: PetFuseModal.PetFuseModal,
	-- Embedded Hatchery Drop Rates entries & collected count
	rateEntries: { [string]: RateEntry },
	rateOwnedCount: TextLabel,
	layoutRates: () -> (),
	-- State
	view: PlayerView?,
	selected: number?,
	-- The pets SELL asked "SURE?" about (saleKey); a second tap sells them.
	sellArmed: string?,
	-- MULTI SELL is on, and the pets ticked.
	multi: boolean,
	marked: { [number]: boolean },
	busy: boolean,
	manyCount: number,
	skipReveal: boolean,
}

local PetsMenu = {}

local function findPet(view: PlayerView, id: number?): PetSave?
	if id == nil then
		return nil
	end
	for _, pet in view.pets do
		if pet.id == id then
			return pet
		end
	end
	return nil
end

local function sortedIds(view: PlayerView, roleFilter: string): { number }
	local filtered = {}
	for _, pet in view.pets do
		local def = PetDefinitions[pet.petId]
		if roleFilter == "All" or (def and def.role == roleFilter) then
			table.insert(filtered, pet)
		end
	end
	table.sort(filtered, function(a: PetSave, b: PetSave): boolean
		local aEquipped = a.id == view.equippedPet
		local bEquipped = b.id == view.equippedPet
		if aEquipped ~= bEquipped then
			return aEquipped
		end
		local aDef = PetDefinitions[a.petId]
		local bDef = PetDefinitions[b.petId]
		local aRarity = if aDef then MenuKit.RARITY_RANK[aDef.rarity] or 0 else 0
		local bRarity = if bDef then MenuKit.RARITY_RANK[bDef.rarity] or 0 else 0
		if aRarity ~= bRarity then
			return aRarity > bRarity
		end
		local aStars = a.stars or 0
		local bStars = b.stars or 0
		if aStars ~= bStars then
			return aStars > bStars
		end
		local aGrade = GRADE_RANK[PetStats.grade(a.quality)]
		local bGrade = GRADE_RANK[PetStats.grade(b.quality)]
		if aGrade ~= bGrade then
			return aGrade > bGrade
		end
		local aName = if aDef then aDef.name else a.petId
		local bName = if bDef then bDef.name else b.petId
		if aName ~= bName then
			return aName < bName
		end
		if a.quality ~= b.quality then
			return a.quality > b.quality
		end
		return a.id < b.id
	end)
	local ids = {}
	for _, pet in filtered do
		table.insert(ids, pet.id)
	end
	return ids
end

local function setButton(button: ArcadeButton, text: string, palette: ButtonPalette, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then palette else SLATE)
	button.face.ImageColor3 = if enabled then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(184, 188, 204)
end

-- Crisp resource pill in the top header (all icons strictly ResampleMode.Pixelated!).
local function buildPill(
	name: string,
	icon: string?,
	word: string?,
	position: UDim2,
	size: UDim2,
	parent: Frame,
	rim: { Color3 }
): TextLabel
	local pill = SuperheroTheme.panel({
		name = name,
		position = position,
		size = size,
		parent = parent,
		rimLight = rim[1],
		rimMid = rim[2],
		rimDeep = rim[3],
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 2,
		rivets = false,
		zIndex = 6,
	})
	local valueX = 0.28
	if icon then
		local img =
			SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.24, 0.82), pill.body, true)
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.ZIndex = 7
	elseif word then
		SuperheroTheme.text(
			"Word",
			word,
			rim[1],
			UDim2.fromScale(0.06, 0.14),
			UDim2.fromScale(0.36, 0.72),
			pill.body,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 7 }
		)
		valueX = 0.42
	end
	return SuperheroTheme.text(
		"Value",
		"0",
		COLORS.White,
		UDim2.fromScale(valueX, 0.12),
		UDim2.fromScale(0.94 - valueX, 0.76),
		pill.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.8, zIndex = 7 }
	)
end

-- Chunky 16-bit 9-slice HATCH x1 / HATCH x10 action button with recessed Egg Cost tray.
local function buildHatchButton(
	parent: Frame,
	name: string,
	titleText: string,
	costText: string,
	pos: UDim2,
	size: UDim2,
	activeSlice: string,
	cornerTag: string?
): HatchActionButton
	local root = Instance.new("TextButton")
	root.Name = name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Position = pos
	root.Size = size
	root.ZIndex = 7
	root.Parent = parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.42
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.Size = UDim2.new(1, -2, 1, -2)
	shadow.ZIndex = 1
	shadow.Parent = root

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Image = activeSlice
	face.ResampleMode = Enum.ResamplerMode.Pixelated
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = BTN_SLICE_CENTER
	face.SliceScale = 0.65
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 2
	face.Parent = root

	local title = SuperheroTheme.text(
		"Text",
		titleText,
		COLORS.White,
		UDim2.fromScale(0.06, 0.09),
		UDim2.fromScale(0.88, 0.40),
		face,
		{ strokeThickness = 2.4, zIndex = 4 }
	)

	local costTray = Instance.new("Frame")
	costTray.Name = "CostTray"
	costTray.AnchorPoint = Vector2.new(0.5, 0)
	costTray.Position = UDim2.fromScale(0.5, 0.51)
	costTray.Size = UDim2.fromScale(0.62, 0.31)
	costTray.BackgroundColor3 = COLORS.Ink
	costTray.BackgroundTransparency = 0.34
	costTray.BorderSizePixel = 0
	costTray.ZIndex = 4
	costTray.Parent = face
	SuperheroTheme.corner(costTray, 3)

	local eggIcon = SuperheroTheme.icon(
		"Egg",
		PET_ICONS.EggIcon,
		UDim2.fromScale(0.15, 0.5),
		UDim2.fromScale(0.24, 0.84),
		costTray,
		true
	)
	eggIcon.AnchorPoint = Vector2.new(0, 0.5)
	eggIcon.ZIndex = 5

	local costLabel = SuperheroTheme.text(
		"Cost",
		costText,
		COLORS.White,
		UDim2.fromScale(0.37, 0.08),
		UDim2.fromScale(0.56, 0.84),
		costTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 5 }
	)

	if cornerTag then
		local badge = Instance.new("Frame")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.fromScale(1.01, -0.02)
		badge.Size = UDim2.fromScale(0.36, 0.24)
		badge.Rotation = -4
		badge.BackgroundColor3 = COLORS.White
		badge.BorderSizePixel = 0
		badge.ZIndex = 10
		badge.Parent = root
		SuperheroTheme.corner(badge, 3)
		SuperheroTheme.triGradient(badge, COLORS.CrimsonLight, COLORS.Crimson, COLORS.CrimsonDeep)
		SuperheroTheme.stroke(badge, COLORS.Ink, 1.8)
		SuperheroTheme.text(
			"Label",
			cornerTag,
			COLORS.White,
			UDim2.fromScale(0.05, 0.08),
			UDim2.fromScale(0.90, 0.84),
			badge,
			{ strokeThickness = 1.4, zIndex = 11 }
		)
	end

	local button: HatchActionButton = {
		root = root,
		face = face,
		title = title,
		costLabel = costLabel,
		activeSlice = activeSlice,
		enabled = false,
	}

	root.MouseEnter:Connect(function()
		if button.enabled then
			face.ImageColor3 = COLORS.White
		end
	end)
	root.MouseLeave:Connect(function()
		face.ImageColor3 = if button.enabled then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
		face.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		if button.enabled then
			face.Position = UDim2.fromOffset(0, 2)
		end
	end)
	root.MouseButton1Up:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
	end)

	return button
end

-- === TAB 1: UNIQUE 3-COLUMN SUPERHERO BIO-INCUBATOR LAB ===
-- Left: Embedded scrollable DROP RATES (all 6 rarity egg tiers + all 25 pets — click any egg OR pet to preview live in the incubator!)
-- Center: Live Bubbling Glass Incubator Chamber (tappable Mystery Egg bursts cute paw sparks!)
-- Right: Grade Roll Scanner + Stacked Overdrive Launch Deck + Fast Hatch toggle
local function buildHatcheryPage(
	page: Frame,
	panelScale: UIScale
): (
	ImageLabel,
	UIScale,
	ImageLabel,
	UIScale,
	{ BioBubble },
	HatchActionButton,
	HatchActionButton,
	TextLabel,
	ArcadeButton,
	{ [string]: RateEntry },
	TextLabel,
	() -> ()
)
	-- === COLUMN 1 (LEFT): EMBEDDED SCROLLABLE DROP RATES (EGGS + ALL 25 PETS!) ===
	local ratesPanel = SuperheroTheme.panel({
		name = "DropRatesPanel",
		position = UDim2.fromScale(0.0, 0.0),
		size = UDim2.fromScale(0.348, 1.0),
		parent = page,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = Color3.fromRGB(16, 30, 48),
		bodyBottom = Color3.fromRGB(10, 18, 30),
		rimPixels = 3,
		rivets = false,
		zIndex = 5,
	})
	local ratesBody = ratesPanel.body

	local ratesHeader = Instance.new("Frame")
	ratesHeader.Name = "Header"
	ratesHeader.Position = UDim2.fromScale(0.032, 0.022)
	ratesHeader.Size = UDim2.fromScale(0.936, 0.080)
	ratesHeader.BackgroundColor3 = COLORS.White
	ratesHeader.BorderSizePixel = 0
	ratesHeader.ZIndex = 7
	ratesHeader.Parent = ratesBody
	SuperheroTheme.corner(ratesHeader, 3)
	SuperheroTheme.gradient(ratesHeader, COLORS.EmeraldLight, COLORS.EmeraldDeep, 90)
	SuperheroTheme.stroke(ratesHeader, COLORS.Ink, 1.5)
	SuperheroTheme.text(
		"Title",
		"DROP RATES",
		COLORS.White,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.62, 0.76),
		ratesHeader,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	local rateOwnedCount = SuperheroTheme.text(
		"OwnedCount",
		"0/25",
		COLORS.GoldLight,
		UDim2.fromScale(0.66, 0.12),
		UDim2.fromScale(0.29, 0.76),
		ratesHeader,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)

	local ratesList = Instance.new("ScrollingFrame")
	ratesList.Name = "RatesList"
	ratesList.BackgroundTransparency = 1
	ratesList.BorderSizePixel = 0
	ratesList.Position = UDim2.fromScale(0.025, 0.114)
	ratesList.Size = UDim2.fromScale(0.955, 0.870)
	ratesList.ScrollingDirection = Enum.ScrollingDirection.Y
	ratesList.ScrollBarThickness = 6
	ratesList.ScrollBarImageColor3 = COLORS.Gold
	ratesList.ZIndex = 6
	ratesList.Parent = ratesBody

	-- === COLUMN 2 (CENTER): LIVE GLASS BIO-INCUBATOR CORE ===
	local chamberPanel = SuperheroTheme.panel({
		name = "IncubatorCore",
		position = UDim2.fromScale(0.360, 0.0),
		size = UDim2.fromScale(0.354, 1.0),
		parent = page,
		rimLight = COLORS.EmeraldLight,
		rimMid = COLORS.Emerald,
		rimDeep = COLORS.EmeraldDeep,
		bodyTop = Color3.fromRGB(14, 34, 48),
		bodyBottom = Color3.fromRGB(8, 16, 26),
		rimPixels = 3,
		rivets = true,
		zIndex = 5,
	})
	local chamberBody = chamberPanel.body
	chamberBody.ClipsDescendants = true

	local chamberBg = Instance.new("ImageLabel")
	chamberBg.Name = "ChamberBg"
	chamberBg.BackgroundTransparency = 1
	chamberBg.Image = PET_ICONS.ChamberBg
	chamberBg.ResampleMode = Enum.ResamplerMode.Pixelated
	chamberBg.ScaleType = Enum.ScaleType.Crop
	chamberBg.Size = UDim2.fromScale(1, 1)
	chamberBg.ZIndex = 2
	chamberBg.Parent = chamberBody

	-- Top chamber telemetry badge
	local coreBadge = Instance.new("Frame")
	coreBadge.Name = "CoreBadge"
	coreBadge.AnchorPoint = Vector2.new(0.5, 0)
	coreBadge.Position = UDim2.fromScale(0.5, 0.025)
	coreBadge.Size = UDim2.fromScale(0.88, 0.075)
	coreBadge.BackgroundColor3 = COLORS.Ink
	coreBadge.BackgroundTransparency = 0.24
	coreBadge.BorderSizePixel = 0
	coreBadge.ZIndex = 10
	coreBadge.Parent = chamberBody
	SuperheroTheme.corner(coreBadge, 3)
	local coreBadgeGrad = Instance.new("UIGradient")
	coreBadgeGrad.Enabled = false
	coreBadgeGrad.Parent = coreBadge
	local coreBadgeStroke = SuperheroTheme.stroke(coreBadge, COLORS.EmeraldLight, 1.4)
	local coreReadout = SuperheroTheme.text(
		"Readout",
		"BIO-INCUBATOR  •  25 PETS",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.90, 0.76),
		coreBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Soft spinning 16-bit Comic Sunburst radiating behind the egg inside the incubator!
	local centerSunburst = Instance.new("ImageLabel")
	centerSunburst.Name = "IncubatorSunburst"
	centerSunburst.AnchorPoint = Vector2.new(0.5, 0.5)
	centerSunburst.Position = UDim2.fromScale(0.5, 0.49)
	centerSunburst.Size = UDim2.fromScale(0.82, 0.62)
	centerSunburst.BackgroundTransparency = 1
	centerSunburst.Image = PET_ICONS.Sunburst
	centerSunburst.ImageColor3 = COLORS.EmeraldLight:Lerp(COLORS.White, 0.2)
	centerSunburst.ImageTransparency = 0.42
	centerSunburst.ResampleMode = Enum.ResamplerMode.Pixelated
	centerSunburst.ScaleType = Enum.ScaleType.Fit
	centerSunburst.ZIndex = 4
	centerSunburst.Parent = chamberBody

	local centerSunburstScale = Instance.new("UIScale")
	centerSunburstScale.Parent = centerSunburst

	-- 8 gentle rising bio-fluid bubbles inside the glass pod
	local incubatorBubbles: { BioBubble } = {}
	for bIdx = 1, 8 do
		local bubble = Instance.new("Frame")
		bubble.Name = `Bubble{bIdx}`
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if bIdx % 3 == 0 then 7 elseif bIdx % 2 == 0 then 5 else 4
		bubble.Size = UDim2.fromOffset(sz, sz)
		bubble.BackgroundColor3 = if bIdx % 2 == 0 then Color3.fromRGB(165, 255, 224) else COLORS.CyanLight
		bubble.BackgroundTransparency = 0.35
		bubble.BorderSizePixel = 0
		bubble.ZIndex = 6
		bubble.Parent = chamberBody
		table.insert(incubatorBubbles, {
			frame = bubble,
			baseX = 0.32 + ((bIdx - 0.5) / 8) * 0.36,
			speed = 0.24 + (bIdx % 4) * 0.08,
			phase = (bIdx * 0.19) % 1,
		})
	end

	-- Main hovering Mystery Egg (or previewed Pet / Rarity Egg) inside the glass cylinder!
	local centerEgg = SuperheroTheme.icon(
		"MysteryEgg",
		SpriteSheets.eggs.plain.image,
		UDim2.fromScale(0.5, 0.50),
		UDim2.fromScale(0.46, 0.43),
		chamberBody,
		false
	)
	centerEgg.AnchorPoint = Vector2.new(0.5, 0.5)
	centerEgg.ZIndex = 7

	local centerEggScale = Instance.new("UIScale")
	centerEggScale.Parent = centerEgg

	-- Translucent Glass Bio-Incubator Pod frame layered RIGHT OVER the egg!
	local podOverlay = Instance.new("ImageLabel")
	podOverlay.Name = "GlassPod"
	podOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
	podOverlay.Position = UDim2.fromScale(0.5, 0.50)
	podOverlay.Size = UDim2.fromScale(0.88, 0.76)
	podOverlay.BackgroundTransparency = 1
	podOverlay.Image = PET_ICONS.IncubatorPod
	podOverlay.ResampleMode = Enum.ResamplerMode.Pixelated
	podOverlay.ScaleType = Enum.ScaleType.Fit
	podOverlay.ZIndex = 8
	podOverlay.Parent = chamberBody

	-- Interactive invisible tap zone over the glass pod so players can poke/wiggle the egg!
	local pokeButton = Instance.new("TextButton")
	pokeButton.Name = "PokeEgg"
	pokeButton.Text = ""
	pokeButton.BackgroundTransparency = 1
	pokeButton.AnchorPoint = Vector2.new(0.5, 0.5)
	pokeButton.Position = UDim2.fromScale(0.5, 0.50)
	pokeButton.Size = UDim2.fromScale(0.60, 0.62)
	pokeButton.ZIndex = 12
	pokeButton.Parent = chamberBody

	local previewResetId = 0
	local function spawnPawPops(color: Color3, count: number, secondary: Color3?)
		for pIdx = 1, count do
			local paw = Instance.new("ImageLabel")
			paw.Name = "PawPop"
			paw.AnchorPoint = Vector2.new(0.5, 0.5)
			paw.Position = UDim2.fromScale(0.5, 0.48)
			paw.Size = UDim2.fromOffset(20, 20)
			paw.BackgroundTransparency = 1
			paw.Image = PET_ICONS.PawSpark
			paw.ImageColor3 = if secondary and pIdx % 2 == 0 then secondary else color
			paw.ResampleMode = Enum.ResamplerMode.Pixelated
			paw.ScaleType = Enum.ScaleType.Fit
			paw.Rotation = math.random(-28, 28)
			paw.ZIndex = 11
			paw.Parent = chamberBody
			local ang = -math.pi * 0.85 + ((pIdx - 0.5) / count) * math.pi * 0.70 + (math.random() - 0.5) * 0.25
			local dist = 0.24 + math.random() * 0.14
			TweenService:Create(paw, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(0.5 + math.cos(ang) * dist, 0.48 + math.sin(ang) * dist),
				ImageTransparency = 1,
				Rotation = paw.Rotation + math.random(-35, 35),
			}):Play()
			task.delay(0.48, paw.Destroy, paw)
		end
	end

	local function previewInPod(
		imageId: string,
		labelText: string,
		accentColor: Color3,
		shadowed: boolean?,
		rarity: string?
	)
		previewResetId += 1
		local ticket = previewResetId
		centerEgg.Image = imageId
		centerEgg.ImageColor3 = if shadowed then SILHOUETTE_COLOR else COLORS.White
		coreReadout.Text = labelText
		SuperheroTheme.rarityStroke(coreBadgeStroke, rarity, accentColor)
		if rarity == "Divine" then
			coreBadge.BackgroundColor3 = COLORS.White
			coreBadge.BackgroundTransparency = 0.04
			coreBadgeGrad.Enabled = true
			coreBadgeGrad.Rotation = 15
			coreBadgeGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 162, 22)),
				ColorSequenceKeypoint.new(0.40, Color3.fromRGB(168, 118, 22)),
				ColorSequenceKeypoint.new(0.60, Color3.fromRGB(26, 116, 232)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 206, 255)),
			})
			coreReadout.TextColor3 = Color3.fromRGB(255, 246, 186)
			centerSunburst.ImageColor3 = Color3.fromRGB(255, 226, 98)
			spawnPawPops(Color3.fromRGB(255, 224, 82), 6, Color3.fromRGB(64, 222, 255))
		elseif rarity == "Secret" then
			coreBadge.BackgroundColor3 = COLORS.White
			coreBadge.BackgroundTransparency = 0.04
			coreBadgeGrad.Enabled = true
			coreBadgeGrad.Rotation = 15
			coreBadgeGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 4, 14)),
				ColorSequenceKeypoint.new(0.44, Color3.fromRGB(22, 8, 42)),
				ColorSequenceKeypoint.new(0.78, Color3.fromRGB(142, 26, 224)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 56, 255)),
			})
			coreReadout.TextColor3 = Color3.fromRGB(242, 188, 255)
			centerSunburst.ImageColor3 = Color3.fromRGB(204, 68, 255)
			spawnPawPops(Color3.fromRGB(212, 68, 255), 6, Color3.fromRGB(68, 16, 128))
		else
			coreBadge.BackgroundColor3 = COLORS.Ink
			coreBadge.BackgroundTransparency = 0.24
			coreBadgeGrad.Enabled = false
			coreReadout.TextColor3 = accentColor:Lerp(COLORS.White, 0.20)
			centerSunburst.ImageColor3 = accentColor:Lerp(COLORS.White, 0.18)
			spawnPawPops(accentColor, 6)
		end
		centerEggScale.Scale = 1.22
		TweenService:Create(centerEggScale, TweenInfo.new(0.26, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(2.6, function()
			if previewResetId == ticket then
				centerEgg.Image = SpriteSheets.eggs.plain.image
				centerEgg.ImageColor3 = COLORS.White
				centerSunburst.ImageColor3 = COLORS.EmeraldLight:Lerp(COLORS.White, 0.2)
				coreBadge.BackgroundColor3 = COLORS.Ink
				coreBadge.BackgroundTransparency = 0.24
				coreBadgeGrad.Enabled = false
				SuperheroTheme.rarityStroke(coreBadgeStroke, nil, COLORS.EmeraldLight)
				coreReadout.Text = "BIO-INCUBATOR  •  25 PETS"
				coreReadout.TextColor3 = COLORS.EmeraldLight
			end
		end)
	end

	pokeButton.Activated:Connect(function()
		SoundPlayer.play("hatch_egg_poke")
		centerEggScale.Scale = 1.18
		TweenService:Create(centerEggScale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		spawnPawPops(COLORS.GoldLight, 5)
	end)

	-- Bottom chamber interactive status readout
	local hatchStatus = SuperheroTheme.text(
		"StatusHint",
		"TAP ANY PET OR EGG TO PREVIEW",
		COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.905),
		UDim2.fromScale(0.92, 0.068),
		chamberBody,
		{ strokeThickness = 1.4, zIndex = 10 }
	)

	-- Populate the Embedded Drop Rates list (all 6 rarity egg headers + all 25 pets!)
	local byRarity: { [string]: { string } } = {}
	for _, rarity in RARITY_DESC do
		byRarity[rarity] = {}
	end
	for petId, def in PetDefinitions do
		if byRarity[def.rarity] then
			table.insert(byRarity[def.rarity], petId)
		end
	end

	local rateRows: { TextButton } = {}
	local rateEntries: { [string]: RateEntry } = {}

	for _, rarity in RARITY_DESC do
		local color = COLORS.Rarity[rarity] or COLORS.White
		local eggArt = SpriteSheets.eggs.rarities[rarity]
		local pets = byRarity[rarity]
		table.sort(pets, function(a: string, b: string): boolean
			return PetDefinitions[a].name < PetDefinitions[b].name
		end)
		local rarityChance = PetConfig.EGG_ODDS[rarity] or 0
		local eachChance = if #pets > 0 then rarityChance / #pets else 0

		-- Rarity Egg Tier Header Row (click to preview that rarity egg in the incubator!)
		local isDual = rarity == "Secret" or rarity == "Divine"
		local tierTextColor = if rarity == "Divine"
			then Color3.fromRGB(255, 246, 186)
			elseif rarity == "Secret" then Color3.fromRGB(242, 188, 255)
			else color

		local tierRow = Instance.new("TextButton")
		tierRow.Name = `Tier_{rarity}`
		tierRow.Text = ""
		tierRow.AutoButtonColor = false
		tierRow.BackgroundColor3 = if isDual then COLORS.White else COLORS.PlateTop
		tierRow.BackgroundTransparency = 0.04
		tierRow.BorderSizePixel = 0
		tierRow.ZIndex = 7
		tierRow.Parent = ratesList
		SuperheroTheme.corner(tierRow, 3)
		local tierStroke = SuperheroTheme.stroke(tierRow, color, if isDual then 1.8 else 1.5)
		SuperheroTheme.rarityStroke(tierStroke, rarity)
		if rarity == "Secret" then
			local tg = Instance.new("UIGradient")
			tg.Rotation = 12
			tg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 5, 18)),
				ColorSequenceKeypoint.new(0.44, Color3.fromRGB(28, 10, 54)),
				ColorSequenceKeypoint.new(0.80, Color3.fromRGB(136, 26, 218)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(192, 56, 255)),
			})
			tg.Parent = tierRow
		elseif rarity == "Divine" then
			local tg = Instance.new("UIGradient")
			tg.Rotation = 12
			tg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 158, 22)),
				ColorSequenceKeypoint.new(0.36, Color3.fromRGB(146, 100, 20)),
				ColorSequenceKeypoint.new(0.58, Color3.fromRGB(24, 108, 224)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 206, 255)),
			})
			tg.Parent = tierRow
		end
		table.insert(rateRows, tierRow)
		SuperheroTheme.rarityTrim(SuperheroTheme.cardBevel(tierRow, UiIcons.Slices.Raid.Steel, 8, 0.25), rarity)

		local stripe = Instance.new("Frame")
		stripe.BackgroundColor3 = if isDual then COLORS.White else color
		stripe.BorderSizePixel = 0
		stripe.Size = UDim2.new(0, 4, 1, 0)
		stripe.ZIndex = 8
		stripe.Parent = tierRow
		if rarity == "Secret" then
			SuperheroTheme.gradient(stripe, Color3.fromRGB(224, 72, 255), Color3.fromRGB(8, 4, 14), 90)
		elseif rarity == "Divine" then
			SuperheroTheme.gradient(stripe, Color3.fromRGB(255, 228, 86), Color3.fromRGB(48, 208, 255), 90)
		end

		if eggArt then
			local eggThumb = SuperheroTheme.icon(
				"Egg",
				eggArt.egg.image,
				UDim2.fromScale(0.095, 0.5),
				UDim2.fromScale(0.13, 0.88),
				tierRow,
				false
			)
			eggThumb.AnchorPoint = Vector2.new(0.5, 0.5)
			eggThumb.ZIndex = 8
		end

		SuperheroTheme.text(
			"Rarity",
			string.upper(rarity),
			tierTextColor,
			UDim2.fromScale(0.18, 0.14),
			UDim2.fromScale(0.50, 0.72),
			tierRow,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
		)
		SuperheroTheme.text(
			"TierOdds",
			MenuKit.percent(rarityChance),
			if isDual then COLORS.White else color:Lerp(COLORS.White, 0.25),
			UDim2.fromScale(0.68, 0.14),
			UDim2.fromScale(0.28, 0.72),
			tierRow,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 8 }
		)

		tierRow.MouseEnter:Connect(function()
			if isDual then
				tierRow.BackgroundTransparency = 0
				tierStroke.Thickness = 2.4
			else
				tierRow.BackgroundColor3 = color:Lerp(COLORS.PlateTop, 0.72)
				tierStroke.Thickness = 2
			end
		end)
		tierRow.MouseLeave:Connect(function()
			if isDual then
				tierRow.BackgroundTransparency = 0.04
				tierStroke.Thickness = 1.8
			else
				tierRow.BackgroundColor3 = COLORS.PlateTop
				tierStroke.Thickness = 1.5
			end
		end)
		tierRow.Activated:Connect(function()
			if eggArt then
				SoundPlayer.play("hatch_egg_poke")
				previewInPod(
					eggArt.egg.image,
					`{string.upper(rarity)} EGG  •  {MenuKit.percent(rarityChance)}`,
					color,
					false,
					rarity
				)
			end
		end)

		-- Individual Pet Drop Rows under this tier (click to preview that pet right in the incubator!)
		for pIdx, petId in pets do
			local def = PetDefinitions[petId]
			local art = SpriteSheets.pets[petId]
			local baseBg = if rarity == "Secret"
				then (if pIdx % 2 == 0 then Color3.fromRGB(16, 7, 30) else Color3.fromRGB(10, 5, 20))
				elseif rarity == "Divine" then (if pIdx % 2 == 0
					then Color3.fromRGB(18, 34, 68)
					else Color3.fromRGB(14, 24, 52))
				else (if pIdx % 2 == 0 then COLORS.PlateBottom else COLORS.NavyBottom)

			local petRow = Instance.new("TextButton")
			petRow.Name = `Drop_{petId}`
			petRow.Text = ""
			petRow.AutoButtonColor = false
			petRow.BackgroundColor3 = baseBg
			petRow.BackgroundTransparency = 0.14
			petRow.BorderSizePixel = 0
			petRow.ZIndex = 7
			petRow.Parent = ratesList
			SuperheroTheme.corner(petRow, 2)
			table.insert(rateRows, petRow)

			local accent = Instance.new("Frame")
			accent.BackgroundColor3 = if isDual then COLORS.White else color
			accent.BackgroundTransparency = if isDual then 0 else 0.30
			accent.BorderSizePixel = 0
			accent.Size = UDim2.new(0, 3, 1, 0)
			accent.ZIndex = 8
			accent.Parent = petRow
			if rarity == "Secret" then
				SuperheroTheme.gradient(accent, Color3.fromRGB(224, 72, 255), Color3.fromRGB(10, 5, 20), 90)
			elseif rarity == "Divine" then
				SuperheroTheme.gradient(accent, Color3.fromRGB(255, 224, 78), Color3.fromRGB(54, 212, 255), 90)
			end

			local iconSlot = Instance.new("Frame")
			iconSlot.Name = "IconSlot"
			iconSlot.AnchorPoint = Vector2.new(0.5, 0.5)
			iconSlot.Position = UDim2.fromScale(0.095, 0.5)
			iconSlot.Size = UDim2.fromScale(0.135, 0.84)
			iconSlot.BackgroundColor3 = UNOWNED_SLOT_BG
			iconSlot.BackgroundTransparency = 0.22
			iconSlot.BorderSizePixel = 0
			iconSlot.ZIndex = 8
			iconSlot.Parent = petRow
			SuperheroTheme.corner(iconSlot, 3)

			local thumb: ImageLabel? = nil
			if art then
				local made = SuperheroTheme.icon(
					"Icon",
					art.portrait.image,
					UDim2.fromScale(0.5, 0.5),
					UDim2.fromScale(0.92, 0.92),
					iconSlot,
					true
				)
				made.AnchorPoint = Vector2.new(0.5, 0.5)
				made.ImageColor3 = SILHOUETTE_COLOR
				made.ZIndex = 9
				thumb = made
			end

			local nameLabel = SuperheroTheme.text(
				"PetName",
				string.upper(def.name),
				COLORS.Muted,
				UDim2.fromScale(0.185, 0.18),
				UDim2.fromScale(0.465, 0.64),
				petRow,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
			)

			local ownedCheck = SuperheroTheme.icon(
				"Owned",
				UiIcons.Check,
				UDim2.fromScale(0.675, 0.5),
				UDim2.fromScale(0.065, 0.56),
				petRow,
				true
			)
			ownedCheck.AnchorPoint = Vector2.new(0.5, 0.5)
			ownedCheck.Visible = false
			ownedCheck.ZIndex = 8

			local entry: RateEntry = {
				ownedCheck = ownedCheck,
				icon = thumb,
				iconSlot = iconSlot,
				nameLabel = nameLabel,
				rarityColor = color,
				unlocked = false,
			}
			rateEntries[petId] = entry

			SuperheroTheme.text(
				"Chance",
				MenuKit.percent(eachChance),
				COLORS.OffWhite,
				UDim2.fromScale(0.72, 0.18),
				UDim2.fromScale(0.24, 0.64),
				petRow,
				{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 8 }
			)

			petRow.MouseEnter:Connect(function()
				petRow.BackgroundColor3 = color:Lerp(baseBg, 0.72)
			end)
			petRow.MouseLeave:Connect(function()
				petRow.BackgroundColor3 = baseBg
			end)
			petRow.Activated:Connect(function()
				if art then
					SoundPlayer.play("hatch_egg_poke", { pitch = 1.08 })
					previewInPod(
						art.picture.image,
						`{string.upper(def.name)}  •  {MenuKit.percent(eachChance)}`,
						color,
						not entry.unlocked,
						rarity
					)
				end
			end)
		end
	end

	local function layoutRates()
		local scale = math.max(panelScale.Scale, 0.01)
		local width = (ratesList.AbsoluteSize.X - ratesList.ScrollBarThickness - 4) / scale
		if width <= 0 then
			return
		end
		local height = math.max(28, math.floor(width * RATES_ROW_RATIO))
		local gap = math.max(3, math.floor(height * 0.11))
		for index, rowBtn in rateRows do
			rowBtn.Position = UDim2.fromOffset(0, (index - 1) * (height + gap))
			rowBtn.Size = UDim2.fromOffset(width, height)
		end
		ratesList.CanvasSize = UDim2.fromOffset(0, #rateRows * (height + gap))
	end
	ratesList:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutRates)
	layoutRates()

	-- === COLUMN 3 (RIGHT): GRADE ROLL SCANNER + STACKED LAUNCH DECK ===
	local gradePanel = SuperheroTheme.panel({
		name = "GradeScanner",
		position = UDim2.fromScale(0.726, 0.0),
		size = UDim2.fromScale(0.274, 0.392),
		parent = page,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(24, 26, 52),
		bodyBottom = Color3.fromRGB(12, 16, 34),
		rimPixels = 3,
		rivets = false,
		zIndex = 5,
	})
	local gradeBody = gradePanel.body

	SuperheroTheme.text(
		"GradeHeading",
		"GRADE ROLL ODDS",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.05),
		UDim2.fromScale(0.90, 0.145),
		gradeBody,
		{ strokeThickness = 1.6, zIndex = 7 }
	)
	SuperheroTheme.text(
		"GradeSub",
		"BOOSTS PASSIVE & SKILL POWER",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.195),
		UDim2.fromScale(0.90, 0.105),
		gradeBody,
		{ strokeThickness = 1.1, zIndex = 7 }
	)

	-- Featured Golden S-Grade Jackpot Banner Row!
	local sCard = Instance.new("Frame")
	sCard.Name = "Grade_S"
	sCard.Position = UDim2.fromScale(0.05, 0.335)
	sCard.Size = UDim2.fromScale(0.90, 0.205)
	sCard.BackgroundColor3 = COLORS.GoldDeep:Lerp(COLORS.Ink, 0.45)
	sCard.BorderSizePixel = 0
	sCard.ZIndex = 7
	sCard.Parent = gradeBody
	SuperheroTheme.corner(sCard, 3)
	SuperheroTheme.stroke(sCard, COLORS.GoldLight, 1.8)

	local sBadge = Instance.new("Frame")
	sBadge.Name = "Badge"
	sBadge.BackgroundColor3 = GRADE_COLORS.S
	sBadge.BorderSizePixel = 0
	sBadge.Size = UDim2.fromScale(0.20, 1)
	sBadge.ZIndex = 8
	sBadge.Parent = sCard
	SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		sBadge,
		{ strokeThickness = 1.6, zIndex = 9 }
	)
	SuperheroTheme.text(
		"Label",
		"MAX POWER!",
		COLORS.GoldLight,
		UDim2.fromScale(0.24, 0.12),
		UDim2.fromScale(0.46, 0.76),
		sCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Pct",
		"10%",
		COLORS.White,
		UDim2.fromScale(0.70, 0.12),
		UDim2.fromScale(0.25, 0.76),
		sCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)

	-- Clean 2x2 grid for Grades A, B, C, D
	for idx, entry in GRADE_GRID_ODDS do
		local gColor = GRADE_COLORS[entry.grade] or COLORS.White
		local col = (idx - 1) % 2
		local rowIdx = (idx - 1) // 2
		local chip = Instance.new("Frame")
		chip.Name = `Grade_{entry.grade}`
		chip.Position = UDim2.fromScale(0.05 + col * 0.465, 0.575 + rowIdx * 0.20)
		chip.Size = UDim2.fromScale(0.435, 0.175)
		chip.BackgroundColor3 = COLORS.Inset
		chip.BorderSizePixel = 0
		chip.ZIndex = 7
		chip.Parent = gradeBody
		SuperheroTheme.corner(chip, 3)
		SuperheroTheme.stroke(chip, gColor, 1.5)

		local letterBox = Instance.new("Frame")
		letterBox.Name = "Badge"
		letterBox.BackgroundColor3 = gColor
		letterBox.BorderSizePixel = 0
		letterBox.Size = UDim2.fromScale(0.36, 1)
		letterBox.ZIndex = 8
		letterBox.Parent = chip
		SuperheroTheme.text(
			"Letter",
			entry.grade,
			COLORS.White,
			UDim2.fromScale(0.06, 0.08),
			UDim2.fromScale(0.88, 0.84),
			letterBox,
			{ strokeThickness = 1.4, zIndex = 9 }
		)
		SuperheroTheme.text(
			"Pct",
			entry.pct,
			COLORS.OffWhite,
			UDim2.fromScale(0.38, 0.12),
			UDim2.fromScale(0.58, 0.76),
			chip,
			{ strokeThickness = 1.2, zIndex = 8 }
		)
	end

	-- Stacked Launch Buttons right below Grade Scanner
	local hatchOne = buildHatchButton(
		page,
		"HatchOne",
		"HATCH x1",
		"1 EGG",
		UDim2.fromScale(0.726, 0.415),
		UDim2.fromScale(0.274, 0.205),
		SLICES.Buttons.Emerald,
		nil
	)
	local hatchMany = buildHatchButton(
		page,
		"HatchMany",
		`HATCH x{PetConfig.HATCH_MANY}`,
		`{PetConfig.HATCH_MANY} EGGS`,
		UDim2.fromScale(0.726, 0.642),
		UDim2.fromScale(0.274, 0.215),
		SLICES.Buttons.Gold,
		"OVERDRIVE!"
	)
	local skipToggle = SuperheroTheme.arcadeButton({
		name = "SkipReveal",
		text = "FAST HATCH: OFF",
		position = UDim2.fromScale(0.726, 0.878),
		size = UDim2.fromScale(0.274, 0.120),
		parent = page,
		palette = SKIP_OFF,
		zIndex = 7,
	})

	return centerEgg,
		centerEggScale,
		centerSunburst,
		centerSunburstScale,
		incubatorBubbles,
		hatchOne,
		hatchMany,
		hatchStatus,
		skipToggle,
		rateEntries,
		rateOwnedCount,
		layoutRates
end

-- === TAB 2: POLISHED PET COLLECTION & COMIC SPOTLIGHT DOSSIER ===
local function buildTile(pet: PetSave, list: ScrollingFrame): PetTile
	local definition = PetDefinitions[pet.petId]
	local rarity = if definition then definition.rarity else "Rare"
	local role = if definition then definition.role else "Attack"
	local rarityColor = COLORS.Rarity[rarity] or COLORS.Steel
	local grade = PetStats.grade(pet.quality)
	local art = SpriteSheets.pets[pet.petId]

	local button = Instance.new("TextButton")
	button.Name = `Pet{pet.id}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = list
	SuperheroTheme.corner(button, 4)
	local rimGradient = SuperheroTheme.gradient(button, COLORS.White, COLORS.White, 90)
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
	SuperheroTheme.styleRarityPlate(plateGradient, rarity)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = rarityColor
	glow.BackgroundTransparency = 0.55
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.94),
		NumberSequenceKeypoint.new(1, 0.18),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow
	SuperheroTheme.styleRarityGlow(glow, rarity, true)

	local portrait = SuperheroTheme.icon(
		"Portrait",
		if art then art.portrait.image else "",
		UDim2.fromScale(0.5, 0.43),
		UDim2.fromScale(0.82, 0.62),
		plate,
		true
	)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 8
	SuperheroTheme.styleCard(glow, portrait, rarity, "Item")

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.04, 0.03)
	gradeBadge.Size = UDim2.fromScale(0.28, 0.2)
	gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 10
	gradeBadge.Parent = plate
	SuperheroTheme.corner(gradeBadge, 2)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)
	local gradeLabel = SuperheroTheme.text(
		"Letter",
		grade,
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Gold star pips tucked along the lower-left opposite the role tag when starred up.
	local starStrip = Instance.new("Frame")
	starStrip.Name = "Stars"
	starStrip.Position = UDim2.fromScale(0.04, 0.655)
	starStrip.Size = UDim2.fromScale(0.62, 0.13)
	starStrip.BackgroundTransparency = 1
	starStrip.Visible = false
	starStrip.ZIndex = 10
	starStrip.Parent = plate

	local starLayout = Instance.new("UIListLayout")
	starLayout.FillDirection = Enum.FillDirection.Horizontal
	starLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starLayout.Padding = UDim.new(0, 1)
	starLayout.Parent = starStrip

	local starIcons: { ImageLabel } = {}
	for idx = 1, PetConfig.MAX_STARS do
		local star =
			SuperheroTheme.icon(`Star{idx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(0.18, 0.92), starStrip, true)
		star.Visible = false
		star.ZIndex = 11
		table.insert(starIcons, star)
	end

	local equippedBadge = Instance.new("Frame")
	equippedBadge.Name = "Equipped"
	equippedBadge.AnchorPoint = Vector2.new(1, 0)
	equippedBadge.Position = UDim2.fromScale(0.96, 0.03)
	equippedBadge.Size = UDim2.fromScale(0.28, 0.2)
	equippedBadge.BackgroundColor3 = COLORS.Emerald
	equippedBadge.BorderSizePixel = 0
	equippedBadge.Visible = false
	equippedBadge.ZIndex = 10
	equippedBadge.Parent = plate
	SuperheroTheme.corner(equippedBadge, 2)
	SuperheroTheme.stroke(equippedBadge, COLORS.Ink, 1.4)
	local check = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.8, 0.8),
		equippedBadge,
		true
	)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.ZIndex = 11

	local markBox = Instance.new("Frame")
	markBox.Name = "Mark"
	markBox.AnchorPoint = Vector2.new(1, 0)
	markBox.Position = equippedBadge.Position
	markBox.Size = equippedBadge.Size
	markBox.BorderSizePixel = 0
	markBox.Visible = false
	markBox.ZIndex = 10
	markBox.Parent = plate
	SuperheroTheme.corner(markBox, 2)
	SuperheroTheme.stroke(markBox, COLORS.White, 1.4)
	local markTick =
		SuperheroTheme.icon("Tick", UiIcons.Check, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), markBox, true)
	markTick.AnchorPoint = Vector2.new(0.5, 0.5)
	markTick.ZIndex = 11
	local lockBadge = MenuKit.lockBadge(plate, LOCK_POSITION, LOCK_SIZE, 10)

	SuperheroTheme.text(
		"Role",
		ROLE_SHORT[role] or "",
		ROLE_COLORS[role] or COLORS.OffWhite,
		UDim2.fromScale(0.04, 0.665),
		UDim2.fromScale(0.92, 0.12),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 9 }
	)
	SuperheroTheme.text(
		"Name",
		string.upper(if definition then definition.name else pet.petId),
		COLORS.White,
		UDim2.fromScale(0.04, 0.8),
		UDim2.fromScale(0.92, 0.15),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	return {
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		equippedBadge = equippedBadge,
		markBox = markBox,
		markTick = markTick,
		lockBadge = lockBadge,
		gradeBadge = gradeBadge,
		gradeLabel = gradeLabel,
		starStrip = starStrip,
		starIcons = starIcons,
		rarity = rarity,
		rarityColor = rarityColor,
		petId = pet.petId,
	}
end

local function updateTile(tile: PetTile, pet: PetSave)
	local grade = PetStats.grade(pet.quality)
	tile.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	tile.gradeLabel.Text = grade
	tile.lockBadge.Visible = pet.locked == true
	local stars = pet.stars or 0
	tile.starStrip.Visible = stars > 0
	for idx, star in tile.starIcons do
		star.Visible = idx <= stars
	end
end

-- The copies a fuse into `target` can use up: never the equipped pet or a locked one.
local function eligibleDuplicates(view: PlayerView, target: PetSave): { PetSave }
	local list: { PetSave } = {}
	for _, other in view.pets do
		if other.id ~= target.id and other.petId == target.petId and PetStats.canPart(other, view.equippedPet) then
			table.insert(list, other)
		end
	end
	return list
end

-- Whether a copy of `target` could be used up if it weren't locked, so the menu can say why FUSE can't.
local function hasLockedDuplicate(view: PlayerView, target: PetSave): boolean
	for _, other in view.pets do
		if other.locked and other.id ~= target.id and other.id ~= view.equippedPet and other.petId == target.petId then
			return true
		end
	end
	return false
end

-- `marked`: ticked for MULTI SELL, or nil while that's off (no tick box).
local function styleTile(tile: PetTile, equipped: boolean, selected: boolean, marked: boolean?)
	tile.equippedBadge.Visible = equipped
	tile.markBox.Visible = marked ~= nil and not equipped
	tile.markBox.BackgroundColor3 = if marked then COLORS.Crimson else COLORS.Ink
	tile.markBox.BackgroundTransparency = if marked then 0 else 0.35
	tile.markTick.Visible = marked == true
	if marked then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.CrimsonLight, COLORS.Crimson)
		tile.rimStroke.Color = COLORS.CrimsonLight
		tile.rimStroke.Thickness = 2.5
	elseif selected then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	else
		SuperheroTheme.styleRarityRim(tile.rimGradient, tile.rarity)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	end
end

local function layoutGrid(menu: PetsMenu)
	local list = menu.list
	local scale = math.max(menu.modal.panelScale.Scale, 0.01)
	local width = (list.AbsoluteSize.X - list.ScrollBarThickness) / scale
	if width <= 0 then
		return
	end
	local gap = width * GRID_GAP
	local tileW = (width - gap * (GRID_COLUMNS + 1)) / GRID_COLUMNS
	local tileH = tileW / TILE_ASPECT
	for index, id in menu.order do
		local tile = menu.tiles[id]
		if tile then
			local column = (index - 1) % GRID_COLUMNS
			local row = (index - 1) // GRID_COLUMNS
			tile.button.Position = UDim2.fromOffset(gap + column * (tileW + gap), gap + row * (tileH + gap))
			tile.button.Size = UDim2.fromOffset(tileW, tileH)
			tile.button.Visible = true
		end
	end
	local shown: { [number]: boolean } = {}
	for _, id in menu.order do
		shown[id] = true
	end
	for id, tile in menu.tiles do
		if not shown[id] then
			tile.button.Visible = false
		end
	end
	local rows = math.ceil(#menu.order / GRID_COLUMNS)
	list.CanvasSize = UDim2.fromOffset(0, gap + rows * (tileH + gap))
end

-- The AUTO SKILL text is the biggest of these sizes that fits its box. On a phone nothing readable does,
-- so it stays at the smallest and scrolls.
local SKILL_TEXT_MAX, SKILL_TEXT_MIN, SKILL_TEXT_EDGE = 18, 9, 8

local function fitSkill(label: TextLabel)
	local box = label.Parent
	if not (box and box:IsA("GuiObject")) or box.AbsoluteSize.X <= SKILL_TEXT_EDGE then
		return
	end
	local plain = label.Text:gsub("<[^>]->", "")
	local width = box.AbsoluteSize.X - SKILL_TEXT_EDGE
	local size = SKILL_TEXT_MAX
	while size > SKILL_TEXT_MIN do
		if TextService:GetTextSize(plain, size, label.Font, Vector2.new(width, 1e5)).Y <= box.AbsoluteSize.Y then
			break
		end
		size -= 1
	end
	label.TextSize = size
end

local function buildDetails(parent: Frame): Details
	local panel = SuperheroTheme.panel({
		name = "Details",
		position = UDim2.fromScale(0.60, 0),
		size = UDim2.fromScale(0.40, 1),
		parent = parent,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = Color3.fromRGB(24, 34, 66),
		bodyBottom = Color3.fromRGB(12, 18, 38),
		rimPixels = 3,
		rivets = true,
		zIndex = 6,
	})
	local body = panel.body

	local empty = SuperheroTheme.text(
		"Empty",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.08, 0.34),
		UDim2.fromScale(0.84, 0.28),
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

	-- Dramatic Comic Spotlight Stage with tilted diagonal rarity slash + cosmic galaxy halo!
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.Track
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromScale(0.04, 0.025)
	stage.Size = UDim2.fromScale(0.92, 0.355)
	stage.ClipsDescendants = true
	stage.ZIndex = 7
	stage.Parent = filled
	SuperheroTheme.corner(stage, 3)
	SuperheroTheme.stroke(stage, COLORS.Ink, 2)

	-- The cards' metal trim, outside the stage so its clipping keeps the whole edge; under the
	-- grade and rarity badges.
	local stageFrame = Instance.new("Frame")
	stageFrame.Name = "StageFrame"
	stageFrame.BackgroundTransparency = 1
	stageFrame.Position = stage.Position
	stageFrame.Size = stage.Size
	stageFrame.ZIndex = 9
	stageFrame.Parent = filled
	local stageTrim = SuperheroTheme.cardBevel(stageFrame, UiIcons.Slices.Raid.Steel, 9, 0.5)

	local slash = Instance.new("Frame")
	slash.Name = "RaritySlash"
	slash.AnchorPoint = Vector2.new(0.5, 0.5)
	slash.Position = UDim2.fromScale(0.5, 0.5)
	slash.Size = UDim2.fromScale(0.46, 1.8)
	slash.Rotation = 12
	slash.BackgroundColor3 = COLORS.White
	slash.BorderSizePixel = 0
	slash.ZIndex = 7
	slash.Parent = stage
	local slashGradient = SuperheroTheme.triGradient(slash, COLORS.SteelDeep, COLORS.Steel, COLORS.SteelDeep)
	SuperheroTheme.stroke(slash, COLORS.Ink, 3)
	SuperheroTheme.addHalftoneStrip(stage, 16, true, 0.84)

	local stageSunburst = Instance.new("ImageLabel")
	stageSunburst.Name = "StageSunburst"
	stageSunburst.AnchorPoint = Vector2.new(0.5, 0.5)
	stageSunburst.Position = UDim2.fromScale(0.5, 0.50)
	stageSunburst.Size = UDim2.fromScale(0.78, 0.88)
	stageSunburst.BackgroundTransparency = 1
	stageSunburst.Image = PET_ICONS.Sunburst
	stageSunburst.ImageTransparency = 0.42
	stageSunburst.ResampleMode = Enum.ResamplerMode.Pixelated
	stageSunburst.ScaleType = Enum.ScaleType.Fit
	stageSunburst.ZIndex = 8
	stageSunburst.Parent = stage

	local stageNest = Instance.new("ImageLabel")
	stageNest.Name = "StageNest"
	stageNest.AnchorPoint = Vector2.new(0.5, 0.5)
	stageNest.Position = UDim2.fromScale(0.5, 0.86)
	stageNest.Size = UDim2.fromScale(0.54, 0.24)
	stageNest.BackgroundTransparency = 1
	stageNest.Image = PET_ICONS.NestPad
	stageNest.ResampleMode = Enum.ResamplerMode.Pixelated
	stageNest.ScaleType = Enum.ScaleType.Fit
	stageNest.ZIndex = 8
	stageNest.Parent = stage

	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.50), UDim2.fromScale(0.80, 0.76), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 9
	local pictureScale = Instance.new("UIScale")
	pictureScale.Parent = picture
	TweenService:Create(
		picture,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.45) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.AnchorPoint = Vector2.new(1, 0)
	gradeBadge.Position = UDim2.fromScale(0.965, 0.06)
	gradeBadge.Size = UDim2.fromScale(0.15, 0.24)
	gradeBadge.BackgroundColor3 = GRADE_COLORS.S
	gradeBadge.BorderSizePixel = 0
	gradeBadge.Rotation = 6
	gradeBadge.ZIndex = 10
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
		{ strokeThickness = 2, zIndex = 11 }
	)
	local lockBadge = MenuKit.lockBadge(stage, UDim2.fromScale(0.965, 0.37), UDim2.fromScale(0.13, 0.13), 10)

	local rarityTag = SuperheroTheme.rarityBadge({
		name = "RarityTag",
		position = UDim2.fromScale(0.035, 0.06),
		size = UDim2.fromScale(0.32, 0.165),
		parent = stage,
		cornerPixels = 3,
		strokeThickness = 1.6,
		textStrokeThickness = 1.6,
		zIndex = 10,
	})

	-- Pet Name + 5-Star Row + Role Pill + Quality %
	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.390),
		UDim2.fromScale(0.92, 0.062),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)

	local starRow = Instance.new("Frame")
	starRow.Name = "StarRow"
	starRow.Position = UDim2.fromScale(0.04, 0.456)
	starRow.Size = UDim2.fromScale(0.48, 0.042)
	starRow.BackgroundTransparency = 1
	starRow.ZIndex = 8
	starRow.Parent = filled

	local starRowLayout = Instance.new("UIListLayout")
	starRowLayout.FillDirection = Enum.FillDirection.Horizontal
	starRowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starRowLayout.Padding = UDim.new(0, 3)
	starRowLayout.Parent = starRow

	local stars: { ImageLabel } = {}
	for idx = 1, PetConfig.MAX_STARS do
		local star =
			SuperheroTheme.icon(`Star{idx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(0.16, 0.95), starRow, true)
		star.ZIndex = 9
		table.insert(stars, star)
	end

	local starBoostText = SuperheroTheme.text(
		"StarBoost",
		"0/5 ★",
		COLORS.GoldLight,
		UDim2.fromScale(0.52, 0.458),
		UDim2.fromScale(0.44, 0.038),
		filled,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)

	local roleBadge = Instance.new("Frame")
	roleBadge.Name = "RoleBadge"
	roleBadge.Position = UDim2.fromScale(0.04, 0.506)
	roleBadge.Size = UDim2.fromScale(0.30, 0.044)
	roleBadge.BackgroundColor3 = COLORS.Inset
	roleBadge.BorderSizePixel = 0
	roleBadge.ZIndex = 8
	roleBadge.Parent = filled
	SuperheroTheme.corner(roleBadge, 3)
	SuperheroTheme.stroke(roleBadge, COLORS.Steel, 1.4)
	local roleText = SuperheroTheme.text(
		"Role",
		"ATTACK",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		roleBadge,
		{ strokeThickness = 1.2, zIndex = 9 }
	)

	local qualityText = SuperheroTheme.text(
		"Quality",
		"QUALITY 100%",
		COLORS.GoldLight,
		UDim2.fromScale(0.38, 0.508),
		UDim2.fromScale(0.58, 0.040),
		filled,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)

	-- Structured TEAM PASSIVE Comic Card
	local passiveCard = Instance.new("Frame")
	passiveCard.Name = "PassiveCard"
	passiveCard.Position = UDim2.fromScale(0.04, 0.562)
	passiveCard.Size = UDim2.fromScale(0.92, 0.102)
	passiveCard.BackgroundColor3 = COLORS.Inset
	passiveCard.BackgroundTransparency = 0.12
	passiveCard.BorderSizePixel = 0
	passiveCard.ZIndex = 8
	passiveCard.Parent = filled
	SuperheroTheme.corner(passiveCard, 3)
	SuperheroTheme.stroke(passiveCard, COLORS.SteelDeep, 1.5)

	local passiveAccent = Instance.new("Frame")
	passiveAccent.BackgroundColor3 = COLORS.Emerald
	passiveAccent.BorderSizePixel = 0
	passiveAccent.Size = UDim2.new(0, 4, 1, 0)
	passiveAccent.ZIndex = 9
	passiveAccent.Parent = passiveCard

	SuperheroTheme.text(
		"PassiveHeader",
		"TEAM PASSIVE",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.08),
		UDim2.fromScale(0.90, 0.34),
		passiveCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	local passive = SuperheroTheme.text(
		"Passive",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.46),
		UDim2.fromScale(0.91, 0.44),
		passiveCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)

	-- Structured AUTO SKILL Comic Card
	local skillCard = Instance.new("Frame")
	skillCard.Name = "SkillCard"
	skillCard.Position = UDim2.fromScale(0.04, 0.674)
	skillCard.Size = UDim2.fromScale(0.92, 0.174)
	skillCard.BackgroundColor3 = COLORS.Inset
	skillCard.BackgroundTransparency = 0.12
	skillCard.BorderSizePixel = 0
	skillCard.ZIndex = 8
	skillCard.Parent = filled
	SuperheroTheme.corner(skillCard, 3)
	SuperheroTheme.stroke(skillCard, COLORS.SteelDeep, 1.5)

	local skillAccent = Instance.new("Frame")
	skillAccent.BackgroundColor3 = COLORS.Gold
	skillAccent.BorderSizePixel = 0
	skillAccent.Size = UDim2.new(0, 4, 1, 0)
	skillAccent.ZIndex = 9
	skillAccent.Parent = skillCard

	local skillName = SuperheroTheme.text(
		"SkillName",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.62, 0.22),
		skillCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local skillCooldown = SuperheroTheme.text(
		"SkillCooldown",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.66, 0.07),
		UDim2.fromScale(0.30, 0.20),
		skillCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 9 }
	)
	local skillScroll = Instance.new("ScrollingFrame")
	skillScroll.Name = "SkillScroll"
	skillScroll.BackgroundTransparency = 1
	skillScroll.BorderSizePixel = 0
	skillScroll.Position = UDim2.fromScale(0.05, 0.31)
	skillScroll.Size = UDim2.fromScale(0.93, 0.62)
	skillScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	skillScroll.ScrollBarThickness = 3
	skillScroll.ScrollBarImageColor3 = COLORS.Gold
	skillScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	skillScroll.CanvasSize = UDim2.new()
	skillScroll.ZIndex = 9
	skillScroll.Parent = skillCard
	local skillText = SuperheroTheme.text(
		"SkillText",
		"",
		COLORS.OffWhite,
		UDim2.new(),
		UDim2.new(1, -SKILL_TEXT_EDGE, 0, 0),
		skillScroll,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 9 }
	)
	skillText.TextWrapped = true
	skillText.TextYAlignment = Enum.TextYAlignment.Top
	skillText.TextScaled = false
	SuperheroTheme.growToText(skillText)
	skillScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitSkill(skillText)
	end)

	-- Bottom Actions: EQUIP (Emerald), LOCK (Cyan, as in the BAG) + FUSE ★ (Gold). SELL is above the grid.
	local equipButton = SuperheroTheme.arcadeButton({
		name = "Equip",
		text = "EQUIP",
		position = UDim2.fromScale(0.04, 0.862),
		size = UDim2.fromScale(0.3, 0.114),
		parent = filled,
		palette = EMERALD,
		zIndex = 8,
	})
	local lockButton = SuperheroTheme.arcadeButton({
		name = "Lock",
		text = "LOCK",
		position = UDim2.fromScale(0.355, 0.862),
		size = UDim2.fromScale(0.28, 0.114),
		parent = filled,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 8,
	})
	local fuseButton = SuperheroTheme.arcadeButton({
		name = "Fuse",
		text = "FUSE ★",
		position = UDim2.fromScale(0.65, 0.862),
		size = UDim2.fromScale(0.31, 0.114),
		parent = filled,
		palette = GOLD,
		zIndex = 8,
	})

	return {
		body = body,
		filled = filled,
		empty = empty,
		slashGradient = slashGradient,
		stageSunburst = stageSunburst,
		stageTrim = stageTrim,
		stageNest = stageNest,
		picture = picture,
		pictureScale = pictureScale,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		lockBadge = lockBadge,
		rarityTag = rarityTag,
		name = name,
		stars = stars,
		starBoostText = starBoostText,
		roleBadge = roleBadge,
		roleText = roleText,
		qualityText = qualityText,
		passive = passive,
		skillName = skillName,
		skillCooldown = skillCooldown,
		skillText = skillText,
		equipButton = equipButton,
		lockButton = lockButton,
		fuseButton = fuseButton,
	}
end

local function stopHatcheryAnim(menu: PetsMenu)
	if menu.animConn then
		menu.animConn:Disconnect()
		menu.animConn = nil
	end
end

local function startHatcheryAnim(menu: PetsMenu)
	if menu.animConn then
		return
	end
	menu.animConn = RunService.RenderStepped:Connect(function(dt: number)
		if not menu.modal.shade.Visible then
			stopHatcheryAnim(menu)
			return
		end
		menu.animTime += dt
		local t = menu.animTime
		if menu.activeTab == "Hatchery" then
			local hasEggs = menu.view ~= nil and menu.view.eggs > 0
			local bobAmp = if hasEggs then 0.024 else 0.012
			local rockAmp = if hasEggs then 6.5 else 2.5
			menu.centerEgg.Position = UDim2.fromScale(0.5, 0.49 + math.sin(t * 2.9) * bobAmp)
			menu.centerEgg.Rotation = math.sin(t * 2.1) * rockAmp
			menu.centerSunburst.Rotation = (t * 22) % 360
			menu.centerSunburstScale.Scale = 1.0 + 0.06 * math.sin(t * 2.6)
			for idx, bubble in menu.incubatorBubbles do
				local p = (t * bubble.speed + bubble.phase) % 1
				local bx = bubble.baseX + math.sin(t * 3.0 + idx) * 0.025
				bubble.frame.Position = UDim2.fromScale(bx, 0.72 - p * 0.48)
				bubble.frame.BackgroundTransparency = if p < 0.15
					then 1 - (p / 0.15) * 0.7
					elseif p > 0.75 then 0.3 + ((p - 0.75) / 0.25) * 0.7
					else 0.3
			end
		elseif menu.activeTab == "MyPets" then
			menu.details.stageSunburst.Rotation = (t * 18) % 360
		end
	end)
end

local function setTab(menu: PetsMenu, name: string)
	menu.activeTab = name
	for tabName, tab in menu.tabs do
		local selected = tabName == name
		tab.setPalette(if selected then TAB_ACTIVE else TAB_INACTIVE)
		menu.pages[tabName].Visible = selected
	end
	if name == "MyPets" then
		layoutGrid(menu)
	elseif name == "Hatchery" then
		menu.layoutRates()
	end
end

local function refreshDetails(menu: PetsMenu, view: PlayerView)
	local details = menu.details
	local pet = findPet(view, menu.selected)
	local definition = if pet then PetDefinitions[pet.petId] else nil
	if pet == nil or definition == nil then
		details.filled.Visible = false
		details.empty.Visible = true
		details.empty.Text = if view.eggs > 0
			then "OPEN THE HATCHERY TAB TO HATCH YOUR FIRST PET!"
			else "NO PETS YET. BOSS WAVES CAN DROP EGGS!"
		return
	end
	details.filled.Visible = true
	details.empty.Visible = false

	local grade = PetStats.grade(pet.quality)
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	local roleColor = ROLE_COLORS[definition.role] or COLORS.OffWhite
	local art = SpriteSheets.pets[pet.petId]
	details.picture.Image = if art then art.picture.image else ""
	SuperheroTheme.rarityTrim(details.stageTrim, definition.rarity)
	if definition.rarity == "Secret" then
		details.slashGradient.Rotation = 135
		details.slashGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 3, 12)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(20, 6, 38)),
			ColorSequenceKeypoint.new(0.80, Color3.fromRGB(132, 24, 214)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 56, 255)),
		})
		details.stageSunburst.ImageColor3 = Color3.fromRGB(204, 68, 255)
		details.stageNest.ImageColor3 = Color3.fromRGB(164, 48, 246)
	elseif definition.rarity == "Divine" then
		details.slashGradient.Rotation = 135
		details.slashGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 162, 22)),
			ColorSequenceKeypoint.new(0.36, Color3.fromRGB(122, 82, 18)),
			ColorSequenceKeypoint.new(0.62, Color3.fromRGB(22, 88, 198)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(64, 216, 255)),
		})
		details.stageSunburst.ImageColor3 = Color3.fromRGB(255, 224, 92)
		details.stageNest.ImageColor3 = Color3.fromRGB(76, 218, 255)
	else
		details.slashGradient.Rotation = 90
		details.slashGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rarityColor:Lerp(COLORS.Ink, 0.55)),
			ColorSequenceKeypoint.new(0.5, rarityColor:Lerp(COLORS.Ink, 0.14)),
			ColorSequenceKeypoint.new(1, rarityColor:Lerp(COLORS.Ink, 0.55)),
		})
		details.stageSunburst.ImageColor3 = rarityColor:Lerp(COLORS.White, 0.25)
		details.stageNest.ImageColor3 = rarityColor:Lerp(COLORS.White, 0.20)
	end
	details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	details.gradeText.Text = grade
	details.lockBadge.Visible = pet.locked == true
	SuperheroTheme.setRarityBadge(details.rarityTag, definition.rarity)
	details.name.Text = string.upper(definition.name)
	local petStars = pet.stars or 0
	for idx, star in details.stars do
		if idx <= petStars then
			star.ImageColor3 = COLORS.White
			star.ImageTransparency = 0
		else
			star.ImageColor3 = COLORS.Slate
			star.ImageTransparency = 0.58
		end
	end
	if petStars >= PetConfig.MAX_STARS then
		details.starBoostText.Text = `MAX (+{math.round(petStars * PetConfig.STAR_BONUS * 100)}%)`
		details.starBoostText.TextColor3 = COLORS.EmeraldLight
	elseif petStars > 0 then
		details.starBoostText.Text =
			`{petStars}/{PetConfig.MAX_STARS} ★ (+{math.round(petStars * PetConfig.STAR_BONUS * 100)}%)`
		details.starBoostText.TextColor3 = COLORS.GoldLight
	else
		details.starBoostText.Text = `0/{PetConfig.MAX_STARS} ★`
		details.starBoostText.TextColor3 = COLORS.Muted
	end
	details.roleText.Text = string.upper(definition.role)
	details.roleText.TextColor3 = roleColor
	local roleStroke = details.roleBadge:FindFirstChildOfClass("UIStroke")
	if roleStroke then
		roleStroke.Color = roleColor
	end
	details.qualityText.Text = `QUALITY {math.round(pet.quality * 100)}%`
	details.passive.Text = string.upper(PetStats.describePassive(pet.petId, pet.quality, petStars))
	details.skillName.Text = string.upper(definition.skill.name)
	details.skillCooldown.Text = `EVERY {string.format("%g", definition.skill.cooldown)}S`
	details.skillText.RichText = true
	StatusTip.attach(details.skillText)
	local skill = StatusEffects.richText(PetStats.describeSkill(pet.petId, pet.quality, petStars), true)
	if details.skillText.Text ~= skill then
		details.skillText.Text = skill
		local scroll = details.skillText.Parent
		if scroll and scroll:IsA("ScrollingFrame") then
			scroll.CanvasPosition = Vector2.zero
		end
		fitSkill(details.skillText)
	end

	local equipped = pet.id == view.equippedPet
	if equipped then
		setButton(details.equipButton, "EQUIPPED", EMERALD, false)
	else
		setButton(details.equipButton, "EQUIP", EMERALD, not menu.busy)
	end
	setButton(details.lockButton, if pet.locked then "UNLOCK" else "LOCK", SuperheroTheme.BUTTONS.Cyan, not menu.busy)
	local dupes = eligibleDuplicates(view, pet)
	if petStars >= PetConfig.MAX_STARS then
		setButton(details.fuseButton, "MAX ★", EMERALD, false)
	elseif #dupes > 0 then
		setButton(details.fuseButton, `FUSE ★ ({#dupes})`, GOLD, not menu.busy)
	else
		setButton(details.fuseButton, "FUSE ★", GOLD, false)
	end
end

-- The pets SELL would sell now, in the grid's order: the ticked ones during MULTI SELL (whatever
-- role is showing), else the pet in the dossier. The equipped pet and locked ones can't be sold.
local function idsToSell(menu: PetsMenu, view: PlayerView): { number }
	local ids: { number } = {}
	if menu.multi then
		for _, id in sortedIds(view, "All") do
			if menu.marked[id] then
				table.insert(ids, id)
			end
		end
	else
		local pet = findPet(view, menu.selected)
		if pet and PetStats.canPart(pet, view.equippedPet) then
			table.insert(ids, pet.id)
		end
	end
	return ids
end

-- What SELL asks "SURE?" about: any change to the pets to sell makes it ask again.
local function saleKey(ids: { number }): string
	return table.concat(ids, ",")
end

local function saleGems(view: PlayerView, ids: { number }): number
	local gems = 0
	for _, id in ids do
		local pet = findPet(view, id)
		local definition = if pet then PetDefinitions[pet.petId] else nil
		gems += if definition then PetConfig.SELL_GEMS[definition.rarity] or 0 else 0
	end
	return gems
end

-- The pets a rarity button ticks: that rarity's pets in the role showing, never the equipped one or a
-- locked one.
local function rarityIds(menu: PetsMenu, view: PlayerView, rarity: string): { number }
	local ids: { number } = {}
	for _, id in sortedIds(view, menu.activeFilter) do
		local pet = findPet(view, id)
		local definition = if pet then PetDefinitions[pet.petId] else nil
		if pet and definition and definition.rarity == rarity and PetStats.canPart(pet, view.equippedPet) then
			table.insert(ids, id)
		end
	end
	return ids
end

local function allMarked(menu: PetsMenu, ids: { number }): boolean
	for _, id in ids do
		if not menu.marked[id] then
			return false
		end
	end
	return #ids > 0
end

-- MULTI SELL's rarity row: ticked and outlined when all of that rarity's pets
-- showing are, grey with none to sell.
local function refreshRarityRow(menu: PetsMenu, view: PlayerView)
	menu.rarityTicks.root.Visible = menu.multi
	local top = if menu.multi then LIST_TOP_MULTI else LIST_TOP
	menu.listPanel.Position = UDim2.fromScale(0, top)
	menu.listPanel.Size = UDim2.fromScale(0.585, 1 - top)
	if not menu.multi then
		return
	end
	for _, rarity in RarityTicks.ORDER do
		local ids = rarityIds(menu, view, rarity)
		RarityTicks.show(menu.rarityTicks, rarity, #ids, allMarked(menu, ids), menu.busy)
	end
end

-- A bar button's icon ("" for none). The buttons are narrow, so the icon sits further left than usual and the
-- words get the rest: at the usual size they're too small to read on a phone.
local function setBarIcon(button: ArcadeButton, image: string)
	button.setIcon(image)
	if button.icon and image ~= "" then
		button.icon.Position = UDim2.fromScale(0.06, 0.44)
		button.icon.Size = UDim2.fromScale(0.17, 0.58)
		button.label.Position = UDim2.fromScale(0.235, 0.12)
		button.label.Size = UDim2.fromScale(0.705, 0.64)
	end
end

-- The bar above the grid: ROLE, AUTO SELL, SELL and MULTI SELL. During MULTI SELL, SELL takes AUTO
-- SELL's place too.
local function refreshBar(menu: PetsMenu, view: PlayerView)
	menu.filterButton.setText(`ROLE: {ROLE_FILTER_LABELS[menu.activeFilter]}`)
	menu.filterButton.setPalette(if menu.activeFilter == "All" then TAB_INACTIVE else FILTER_ACTIVE)

	menu.autoSellButton.root.Visible = not menu.multi
	menu.sellButton.root.Position = UDim2.fromScale(if menu.multi then SELL_X_MULTI else SELL_X, 0)
	menu.sellButton.root.Size = UDim2.fromScale(if menu.multi then SELL_WIDTH_MULTI else SELL_WIDTH, BAR_HEIGHT)
	local ids = idsToSell(menu, view)
	local gems = SuperheroTheme.withCommas(saleGems(view, ids))
	setBarIcon(menu.sellButton, if #ids > 0 then UiIcons.Gem else "")
	if #ids == 0 then
		local pet = findPet(view, menu.selected)
		local locked = pet ~= nil and pet.locked == true
		setButton(
			menu.sellButton,
			if menu.multi then "PICK PETS" elseif locked then "LOCKED" else "SELL",
			CRIMSON,
			false
		)
	elseif menu.sellArmed == saleKey(ids) then
		setButton(menu.sellButton, if menu.multi then `SURE? ({#ids})` else "SURE?", GOLD, not menu.busy)
	elseif menu.multi then
		setButton(menu.sellButton, `SELL {#ids}: +{gems}`, CRIMSON, not menu.busy)
	else
		setButton(menu.sellButton, `SELL +{gems}`, CRIMSON, not menu.busy)
	end

	setButton(menu.multiButton, if menu.multi then "CANCEL" else "MULTI SELL", CRIMSON, not menu.busy)
	local owned = Passes.has(view, PetAutoSell.PASS)
	setBarIcon(menu.autoSellButton, if owned then "" else UiIcons.Lock)
	setButton(menu.autoSellButton, "AUTO SELL", if owned then CRIMSON else PASS_LOCKED, not menu.busy)
end

-- Turns MULTI SELL on or off, with nothing ticked. The caller refreshes.
local function setMulti(menu: PetsMenu, on: boolean)
	menu.multi = on
	menu.marked = {}
	menu.sellArmed = nil
end

local function styleHatchButton(btn: HatchActionButton, titleText: string, costText: string, enabled: boolean)
	btn.enabled = enabled
	btn.title.Text = titleText
	btn.costLabel.Text = costText
	btn.face.Image = if enabled then btn.activeSlice else SLICES.Buttons.Slate
	btn.face.ImageColor3 = if enabled then Color3.fromRGB(244, 244, 250) else Color3.fromRGB(178, 182, 198)
	btn.costLabel.TextColor3 = if enabled then COLORS.White else COLORS.CrimsonLight
end

local function popUp(menu: PetsMenu, text: string, color: Color3)
	local pop = SuperheroTheme.text(
		"PopUp",
		text,
		color,
		UDim2.fromScale(0.5, 0.3),
		UDim2.fromScale(0.9, 0.08),
		menu.details.body,
		{ strokeThickness = 2.4, zIndex = 14 }
	)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.12),
	}):Play()
	local fade =
		TweenInfo.new(POP_TIME * 0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, POP_TIME * 0.6)
	TweenService:Create(pop, fade, { TextTransparency = 1 }):Play()
	local stroke = pop:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(POP_TIME, pop.Destroy, pop)
end

local function refresh(menu: PetsMenu)
	local view = menu.view
	if view == nil then
		return
	end

	-- Top resource pills + Hatchery notification dot
	local room = Passes.petStorage(view) - #view.pets
	local canHatch = math.max(math.min(view.eggs, room), 0)
	menu.manyCount = math.min(PetConfig.HATCH_MANY, canHatch)
	menu.eggCount.Text = `x{SuperheroTheme.withCommas(view.eggs)}`
	menu.eggCount.TextColor3 = if view.eggs > 0 then COLORS.GoldLight else COLORS.Muted
	menu.hatchNotify.Visible = canHatch >= 1
	menu.storage.Text = `{#view.pets}/{Passes.petStorage(view)}`
	menu.storage.TextColor3 = if room <= 0 then COLORS.CrimsonLight else COLORS.White
	menu.gems.Text = SuperheroTheme.withCommas(view.gems)

	-- Hatchery action deck
	styleHatchButton(menu.hatchOne, "HATCH x1", "1 EGG", canHatch >= 1 and not menu.busy)
	local manyLabelCount = if menu.manyCount >= 2 then menu.manyCount else PetConfig.HATCH_MANY
	styleHatchButton(
		menu.hatchMany,
		`HATCH x{manyLabelCount}`,
		`{manyLabelCount} EGGS`,
		menu.manyCount >= 2 and not menu.busy
	)
	menu.skipToggle.setText(if menu.skipReveal then "FAST HATCH: ON" else "FAST HATCH: OFF")
	menu.skipToggle.setPalette(if menu.skipReveal then EMERALD else SKIP_OFF)

	if room <= 0 then
		menu.hatchStatus.Text = "STORAGE FULL — SELL PETS!"
		menu.hatchStatus.TextColor3 = COLORS.CrimsonLight
	elseif view.eggs <= 0 then
		menu.hatchStatus.Text = "BOSS WAVES CAN DROP EGGS!"
		menu.hatchStatus.TextColor3 = COLORS.AmberLight
	else
		menu.hatchStatus.Text = "TAP ANY PET OR EGG TO PREVIEW"
		menu.hatchStatus.TextColor3 = COLORS.OffWhite
	end

	-- My Pets grid
	local ownedById: { [number]: PetSave } = {}
	for _, pet in view.pets do
		ownedById[pet.id] = pet
		local old = menu.tiles[pet.id]
		if old and old.petId ~= pet.petId then
			old.button:Destroy()
			menu.tiles[pet.id] = nil
		end
		if menu.tiles[pet.id] == nil then
			local tile = buildTile(pet, menu.list)
			menu.tiles[pet.id] = tile
			local id = pet.id
			tile.button.Activated:Connect(function()
				local now = menu.view
				if menu.multi and now and not menu.busy then
					local tapped = findPet(now, id)
					menu.selected = id
					menu.sellArmed = nil
					if id == now.equippedPet then
						SoundPlayer.play("ui_error")
						popUp(menu, "EQUIPPED: CAN'T SELL!", COLORS.CrimsonLight)
					elseif tapped and tapped.locked then
						SoundPlayer.play("ui_error")
						popUp(menu, "UNLOCK IT FIRST", COLORS.CrimsonLight)
					else
						SoundPlayer.play("ui_click")
						menu.marked[id] = if menu.marked[id] then nil else true
					end
					refresh(menu)
				elseif menu.selected ~= id then
					SoundPlayer.play("ui_click")
					menu.selected = id
					menu.sellArmed = nil
					refresh(menu)
				end
			end)
		end
		updateTile(menu.tiles[pet.id], pet)
	end
	for id, tile in menu.tiles do
		if ownedById[id] == nil then
			tile.button:Destroy()
			menu.tiles[id] = nil
		end
	end

	-- Embedded Drop Rates silhouette shadowing, checkmarks & collected count: a pet the player has ever
	-- had stays lit after it's sold, fused or traded away (owner, 2026-12-22)
	local unlockedTotal = 0
	local totalKinds = 0
	for petId, entry in menu.rateEntries do
		totalKinds += 1
		local hasIt = view.unlockedPets[petId] == true
		entry.unlocked = hasIt
		entry.ownedCheck.Visible = hasIt
		entry.nameLabel.TextColor3 = if hasIt then COLORS.White else COLORS.Muted
		entry.iconSlot.BackgroundColor3 = if hasIt then entry.rarityColor:Lerp(COLORS.Inset, 0.78) else UNOWNED_SLOT_BG
		if entry.icon then
			entry.icon.ImageColor3 = if hasIt then COLORS.White else SILHOUETTE_COLOR
		end
		if hasIt then
			unlockedTotal += 1
		end
	end
	menu.rateOwnedCount.Text = `{unlockedTotal}/{totalKinds}`

	-- A ticked pet that was sold, fused away, equipped or locked since isn't for sale any more.
	for id in menu.marked do
		local pet = ownedById[id]
		if pet == nil or not PetStats.canPart(pet, view.equippedPet) then
			menu.marked[id] = nil
		end
	end

	menu.order = sortedIds(view, menu.activeFilter)
	if menu.selected == nil or ownedById[menu.selected] == nil then
		menu.selected = menu.order[1]
		menu.sellArmed = nil
	end
	for id, tile in menu.tiles do
		styleTile(
			tile,
			id == view.equippedPet,
			id == menu.selected,
			if menu.multi then menu.marked[id] == true else nil
		)
	end
	layoutGrid(menu)
	menu.listEmpty.Visible = #menu.order == 0
	menu.listEmpty.Text = if #view.pets == 0 then "HATCH EGGS TO COLLECT PETS!" else "NO PETS IN THIS ROLE"

	refreshDetails(menu, view)
	refreshBar(menu, view)
	refreshRarityRow(menu, view)
end

-- Whether the pets' window or AUTO SELL's, which takes its place, is open.
local function isOpen(menu: PetsMenu): boolean
	return menu.modal.shade.Visible or menu.autoSellModal.shade.Visible
end

-- Shows AUTO SELL's window in place of the pets', or the pets' again.
local function showAutoSell(menu: PetsMenu, on: boolean)
	menu.modal.shade.Visible = not on
	menu.autoSellModal.shade.Visible = on
	local scale = if on then menu.autoSellModal.panelScale else menu.modal.panelScale
	scale.Scale = 0.92
	TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	if not on then
		startHatcheryAnim(menu)
	end
end

local function open(menu: PetsMenu, tab: string?)
	if menu.view == nil then
		return
	end
	setMulti(menu, false)
	-- Smart tab default: land straight in HATCHERY when eggs are ready or no pets owned yet!
	local preferHatchery = menu.view.eggs > 0 or #menu.view.pets == 0
	setTab(menu, tab or if preferHatchery then "Hatchery" else "MyPets")
	refresh(menu)
	menu.list.CanvasPosition = Vector2.zero
	menu.modal.panelScale.Scale = 1
	menu.autoSellModal.shade.Visible = false
	menu.modal.shade.Visible = true
	menu.layoutRates()
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	startHatcheryAnim(menu)
end

local function close(menu: PetsMenu)
	if not isOpen(menu) or menu.busy then
		return
	end
	PetFuseModal.close(menu.fuseModal)
	stopHatcheryAnim(menu)
	menu.modal.shade.Visible = false
	menu.autoSellModal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

local function hatch(menu: PetsMenu, count: number)
	local view = menu.view
	if view == nil or menu.busy then
		return
	end
	local canHatch = math.min(view.eggs, Passes.petStorage(view) - #view.pets)
	if canHatch < (if count == 1 then 1 else 2) then
		SoundPlayer.play("ui_error")
		return
	end
	SoundPlayer.play("ui_click")
	menu.busy = true
	menu.sellArmed = nil
	refresh(menu)
	menu.callbacks.onHatch(count)
end

-- Builds the Pet Vault modal (hidden) on menuLayer; hatches play on revealLayer, over everything.
function PetsMenu.create(menuLayer: Frame, revealLayer: Frame, callbacks: Callbacks): PetsMenu
	local modal = SuperheroTheme.modal({
		name = "Pets",
		title = "PET VAULT",
		parent = menuLayer,
		size = UDim2.fromScale(0.90, 0.86),
	})
	local content = modal.content

	-- Top navigation tabs (focused 2-tab Pet Vault: HATCHERY with embedded Drop Rates + MY PETS)
	local tabs: { [string]: ArcadeButton } = {
		Hatchery = SuperheroTheme.arcadeButton({
			name = "HatcheryTab",
			text = "HATCHERY",
			position = UDim2.fromScale(0.0, 0.0),
			size = UDim2.fromScale(0.215, 0.082),
			parent = content,
			palette = TAB_ACTIVE,
			zIndex = 6,
		}),
		MyPets = SuperheroTheme.arcadeButton({
			name = "MyPetsTab",
			text = "MY PETS",
			position = UDim2.fromScale(0.228, 0.0),
			size = UDim2.fromScale(0.205, 0.082),
			parent = content,
			palette = TAB_INACTIVE,
			zIndex = 6,
		}),
	}

	-- Crisp pixel notification pip on HATCHERY tab whenever eggs are waiting
	local hatchNotify = SuperheroTheme.icon(
		"NotifyDot",
		UiIcons.NotifyBadge,
		UDim2.new(1, -2, 0, 2),
		UDim2.fromOffset(16, 16),
		tabs.Hatchery.root,
		true
	)
	hatchNotify.AnchorPoint = Vector2.new(0.5, 0.5)
	hatchNotify.Visible = false
	hatchNotify.ZIndex = 12

	-- Top-right resource pills
	local eggCount = buildPill(
		"EggsBox",
		PET_ICONS.EggIcon,
		nil,
		UDim2.fromScale(0.580, 0.002),
		UDim2.fromScale(0.125, 0.078),
		content,
		{ COLORS.GoldLight, COLORS.Gold, COLORS.GoldDeep }
	)
	local storage = buildPill(
		"StorageBox",
		nil,
		"BAG",
		UDim2.fromScale(0.715, 0.002),
		UDim2.fromScale(0.135, 0.078),
		content,
		{ COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep }
	)
	local gems = buildPill(
		"GemsBox",
		UiIcons.Gem,
		nil,
		UDim2.fromScale(0.860, 0.002),
		UDim2.fromScale(0.140, 0.078),
		content,
		{ COLORS.GoldLight, COLORS.Gold, COLORS.GoldDeep }
	)

	-- Tab pages container
	local pages: { [string]: Frame } = {}
	for name in tabs do
		local page = Instance.new("Frame")
		page.Name = `{name}Page`
		page.BackgroundTransparency = 1
		page.Position = UDim2.fromScale(0, 0.100)
		page.Size = UDim2.fromScale(1, 0.900)
		page.ZIndex = 5
		page.Parent = content
		pages[name] = page
	end

	-- Build Tab 1: Unique 3-Column Bio-Incubator Lab (with embedded interactive Drop Rates!)
	local centerEgg, centerEggScale, centerSunburst, centerSunburstScale, incubatorBubbles, hatchOne, hatchMany, hatchStatus, skipToggle, rateEntries, rateOwnedCount, layoutRates =
		buildHatcheryPage(pages.Hatchery, modal.panelScale)

	-- Build Tab 2: My Pets (ROLE + AUTO SELL + SELL + MULTI SELL bar, pet grid, dossier)
	local filterButton = SuperheroTheme.arcadeButton({
		name = "RoleFilter",
		text = "ROLE: ALL",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.148, BAR_HEIGHT),
		parent = pages.MyPets,
		palette = TAB_INACTIVE,
		zIndex = 6,
	})
	local autoSellButton = SuperheroTheme.arcadeButton({
		name = "AutoSell",
		text = "AUTO SELL",
		position = UDim2.fromScale(0.155, 0),
		size = UDim2.fromScale(0.143, BAR_HEIGHT),
		parent = pages.MyPets,
		palette = PASS_LOCKED,
		icon = UiIcons.Lock,
		zIndex = 6,
	})
	local sellButton = SuperheroTheme.arcadeButton({
		name = "Sell",
		text = "SELL",
		position = UDim2.fromScale(SELL_X, 0),
		size = UDim2.fromScale(SELL_WIDTH, BAR_HEIGHT),
		parent = pages.MyPets,
		palette = CRIMSON,
		icon = UiIcons.Gem,
		zIndex = 6,
	})
	local multiButton = SuperheroTheme.arcadeButton({
		name = "MultiSell",
		text = "MULTI SELL",
		position = UDim2.fromScale(0.457, 0),
		size = UDim2.fromScale(0.128, BAR_HEIGHT),
		parent = pages.MyPets,
		palette = CRIMSON,
		zIndex = 6,
	})

	local listPanel = SuperheroTheme.panel({
		name = "PetListPanel",
		position = UDim2.fromScale(0, LIST_TOP),
		size = UDim2.fromScale(0.585, 1 - LIST_TOP),
		parent = pages.MyPets,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 3,
		rivets = false,
		zIndex = 5,
	})

	local list = Instance.new("ScrollingFrame")
	list.Name = "PetList"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.008, 0.012)
	list.Size = UDim2.fromScale(0.984, 0.976)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 7
	list.ScrollBarImageColor3 = COLORS.Gold
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.ZIndex = 6
	list.Parent = listPanel.body

	local listEmpty = SuperheroTheme.text(
		"Empty",
		"HATCH EGGS TO COLLECT PETS!",
		COLORS.Muted,
		UDim2.fromScale(0.08, 0.42),
		UDim2.fromScale(0.84, 0.08),
		list,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local details = buildDetails(pages.MyPets)
	local menu: PetsMenu
	-- A rarity's button ticks every pet of that rarity in the role showing, or unticks them.
	local rarityTicks = RarityTicks.create(
		pages.MyPets,
		UDim2.fromScale(0, 0.094),
		UDim2.fromScale(0.585, 0.114),
		function(rarity: string)
			local view = menu.view
			if view == nil or menu.busy or not menu.multi then
				return
			end
			local ids = rarityIds(menu, view, rarity)
			if #ids == 0 then
				SoundPlayer.play("ui_error")
				return
			end
			local ticking = not allMarked(menu, ids)
			for _, id in ids do
				menu.marked[id] = if ticking then true else nil
			end
			menu.sellArmed = nil
			SoundPlayer.play(if ticking then "ui_toggle_on" else "ui_toggle_off")
			refresh(menu)
			-- The best pets come first, so the ones just ticked are often further down: show them.
			local first = menu.tiles[ids[1]]
			if ticking and first then
				local panelScale = math.max(menu.modal.panelScale.Scale, 0.01)
				local y = first.button.Position.Y.Offset * panelScale
				TweenService:Create(menu.list, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
					CanvasPosition = Vector2.new(0, y),
				}):Play()
			end
		end
	)
	local fuseModal = PetFuseModal.create(menuLayer, function(targetId: number, fodderId: number)
		if menu == nil or menu.busy then
			return
		end
		menu.busy = true
		menu.sellArmed = nil
		PetFuseModal.close(menu.fuseModal)
		refresh(menu)
		callbacks.onFuse(targetId, fodderId)
	end)

	-- AUTO SELL: its own window, with a back arrow to MY PETS.
	local autoSellModal = SuperheroTheme.modal({
		name = "PetsAutoSell",
		title = "AUTO SELL",
		parent = menuLayer,
		size = UDim2.fromScale(0.8, 0.74),
		showBack = true,
	})
	local autoSell = AutoSellGrid.create(autoSellModal.content, AutoSellGrid.PETS, function(keys: { string })
		menu.autoSellPending += 1
		callbacks.onAutoSell(keys)
	end)

	menu = {
		callbacks = callbacks,
		modal = modal,
		revealLayer = revealLayer,
		tabs = tabs,
		hatchNotify = hatchNotify,
		pages = pages,
		activeTab = "Hatchery",
		eggCount = eggCount,
		storage = storage,
		gems = gems,
		centerEgg = centerEgg,
		centerEggScale = centerEggScale,
		centerSunburst = centerSunburst,
		centerSunburstScale = centerSunburstScale,
		incubatorBubbles = incubatorBubbles,
		hatchOne = hatchOne,
		hatchMany = hatchMany,
		hatchStatus = hatchStatus,
		skipToggle = skipToggle,
		animConn = nil,
		animTime = 0,
		filterButton = filterButton,
		activeFilter = "All",
		autoSellButton = autoSellButton,
		autoSellModal = autoSellModal,
		autoSell = autoSell,
		autoSellPending = 0,
		sellButton = sellButton,
		multiButton = multiButton,
		rarityTicks = rarityTicks,
		listPanel = listPanel.root,
		list = list,
		listEmpty = listEmpty,
		tiles = {},
		order = {},
		details = details,
		fuseModal = fuseModal,
		rateEntries = rateEntries,
		rateOwnedCount = rateOwnedCount,
		layoutRates = layoutRates,
		view = nil,
		selected = nil,
		sellArmed = nil,
		multi = false,
		marked = {},
		busy = false,
		manyCount = 0,
		skipReveal = false,
	}
	setTab(menu, "Hatchery")

	for name, tab in tabs do
		tab.root.Activated:Connect(function()
			if menu.activeTab ~= name then
				SoundPlayer.play("ui_tab")
				setTab(menu, name)
			end
		end)
	end

	filterButton.root.Activated:Connect(function()
		local at = table.find(ROLE_FILTERS, menu.activeFilter) or 0
		SoundPlayer.play("ui_filter")
		menu.activeFilter = ROLE_FILTERS[at % #ROLE_FILTERS + 1]
		menu.list.CanvasPosition = Vector2.zero
		refresh(menu)
	end)

	hatchOne.root.Activated:Connect(function()
		hatch(menu, 1)
	end)
	hatchMany.root.Activated:Connect(function()
		hatch(menu, PetConfig.HATCH_MANY)
	end)
	skipToggle.root.Activated:Connect(function()
		menu.skipReveal = not menu.skipReveal
		SoundPlayer.play(if menu.skipReveal then "ui_toggle_on" else "ui_toggle_off")
		refresh(menu)
	end)

	details.equipButton.root.Activated:Connect(function()
		local view = menu.view
		local pet = if view then findPet(view, menu.selected) else nil
		if view == nil or pet == nil or menu.busy then
			return
		end
		if pet.id == view.equippedPet then
			SoundPlayer.play("ui_error")
			return
		end
		menu.busy = true
		menu.sellArmed = nil
		refresh(menu)
		callbacks.onEquip(pet.id)
	end)

	details.lockButton.root.Activated:Connect(function()
		local view = menu.view
		local pet = if view then findPet(view, menu.selected) else nil
		if pet == nil or menu.busy then
			return
		end
		menu.sellArmed = nil
		SoundPlayer.play(if pet.locked then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onLock(pet.id, not pet.locked)
	end)

	details.fuseButton.root.Activated:Connect(function()
		local view = menu.view
		local pet = if view then findPet(view, menu.selected) else nil
		if view == nil or pet == nil or menu.busy then
			return
		end
		if (pet.stars or 0) >= PetConfig.MAX_STARS then
			SoundPlayer.play("ui_error")
			return
		end
		local dupes = eligibleDuplicates(view, pet)
		if #dupes == 0 then
			SoundPlayer.play("ui_error")
			local locked = hasLockedDuplicate(view, pet)
			popUp(menu, if locked then "YOUR COPY IS LOCKED" else "NEED DUPLICATE PET!", COLORS.CrimsonLight)
			return
		end
		menu.sellArmed = nil
		PetFuseModal.open(menu.fuseModal, pet, dupes)
	end)

	sellButton.root.Activated:Connect(function()
		local view = menu.view
		if view == nil or menu.busy then
			return
		end
		local ids = idsToSell(menu, view)
		if #ids == 0 then
			SoundPlayer.play("ui_error")
			return
		end
		local key = saleKey(ids)
		if menu.sellArmed ~= key then
			menu.sellArmed = key
			SoundPlayer.play("ui_arm_sell")
			refresh(menu)
			task.delay(SELL_CONFIRM_TIME, function()
				if menu.sellArmed == key then
					menu.sellArmed = nil
					refresh(menu)
				end
			end)
			return
		end
		menu.busy = true
		menu.sellArmed = nil
		refresh(menu)
		callbacks.onSell(ids)
	end)

	multiButton.root.Activated:Connect(function()
		if menu.view == nil or menu.busy then
			return
		end
		SoundPlayer.play(if menu.multi then "ui_toggle_off" else "ui_toggle_on")
		setMulti(menu, not menu.multi)
		refresh(menu)
	end)

	autoSellButton.root.Activated:Connect(function()
		local view = menu.view
		if view == nil or menu.busy then
			return
		end
		SoundPlayer.play("ui_click")
		if not Passes.has(view, PetAutoSell.PASS) then
			callbacks.onBuyPass(PetAutoSell.PASS)
			return
		end
		menu.sellArmed = nil
		if menu.autoSellPending == 0 then
			AutoSellGrid.setData(autoSell, view.petAutoSell)
		end
		showAutoSell(menu, true)
	end)
	if autoSellModal.backButton then
		autoSellModal.backButton.root.Activated:Connect(function()
			showAutoSell(menu, false)
			refresh(menu)
		end)
	end
	autoSellModal.closeButton.root.Activated:Connect(function()
		close(menu)
	end)
	autoSellModal.shade.Activated:Connect(function()
		close(menu)
	end)

	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layoutGrid(menu)
	end)
	modal.closeButton.root.Activated:Connect(function()
		close(menu)
	end)
	modal.shade.Activated:Connect(function()
		close(menu)
	end)

	return menu
end

function PetsMenu.open(menu: PetsMenu)
	open(menu)
end

-- Opens on the HATCHERY tab (the BAG's eggs send you here to hatch).
function PetsMenu.openHatchery(menu: PetsMenu)
	open(menu, "Hatchery")
end

function PetsMenu.close(menu: PetsMenu)
	close(menu)
end

function PetsMenu.isOpen(menu: PetsMenu): boolean
	return isOpen(menu)
end

function PetsMenu.setData(menu: PetsMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
	if menu.autoSellModal.shade.Visible and menu.autoSellPending == 0 then
		AutoSellGrid.setData(menu.autoSell, view.petAutoSell)
	end
end

-- The server's answer to an AUTO SELL change ("AutoSellSet" or "AutoSellRefused"): once every change is in,
-- the boxes show what the save has.
function PetsMenu.autoSellAnswered(menu: PetsMenu)
	menu.autoSellPending = math.max(menu.autoSellPending - 1, 0)
	if menu.view and menu.autoSellPending == 0 then
		AutoSellGrid.setData(menu.autoSell, menu.view.petAutoSell)
	end
end

-- Plays the high-dopamine hatch reveal, then selects the best pet hatched and kept!
function PetsMenu.showHatched(menu: PetsMenu, results: { HatchResult })
	PetHatchReveal.play(menu.revealLayer, results, function()
		local best: HatchResult? = nil
		local bestRank = -1
		for _, result in results do
			local definition = PetDefinitions[result.petId]
			local rank = (if definition then MenuKit.RARITY_RANK[definition.rarity] or 0 else 0) + result.quality
			if rank > bestRank and result.soldGems == nil then
				best = result
				bestRank = rank
			end
		end
		menu.busy = false
		if best then
			menu.selected = best.id
		end
		refresh(menu)
	end, { skip = menu.skipReveal })
end

function PetsMenu.equipped(menu: PetsMenu)
	menu.busy = false
	refresh(menu)
	SoundPlayer.play("prog_equip")
	if menu.modal.shade.Visible then
		popUp(menu, "EQUIPPED!", COLORS.EmeraldLight)
	end
end

function PetsMenu.sold(menu: PetsMenu, gems: number)
	menu.busy = false
	setMulti(menu, false)
	refresh(menu)
	SoundPlayer.play("prog_gems_clink")
	if menu.modal.shade.Visible then
		popUp(menu, `+{SuperheroTheme.withCommas(gems)} GEMS`, COLORS.CyanLight)
	end
end

-- The server's answer to LOCK or UNLOCK: whether it was done, and whether the pet is locked now. A sale,
-- a fuse or an EQUIP may still be waiting for its own answer, so the menu stays as busy as it was.
function PetsMenu.lockAnswered(menu: PetsMenu, done: boolean, locked: boolean)
	refresh(menu)
	if not menu.modal.shade.Visible then
		return
	end
	if done then
		popUp(menu, if locked then "LOCKED!" else "UNLOCKED", COLORS.GoldLight)
	else
		SoundPlayer.play("ui_error")
	end
end

function PetsMenu.fused(menu: PetsMenu, petId: number?, newStars: number?, _newQuality: number?)
	menu.busy = false
	PetFuseModal.close(menu.fuseModal)
	if petId then
		menu.selected = petId
	end
	refresh(menu)
	SoundPlayer.play("reveal_star_pop")
	if menu.modal.shade.Visible then
		menu.details.pictureScale.Scale = 1.24
		TweenService:Create(
			menu.details.pictureScale,
			TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		local stars = newStars or 0
		local msg = if stars >= PetConfig.MAX_STARS then `★ MAX {stars}★!` else `★ STAR UP! ({stars}★)`
		popUp(menu, msg, COLORS.GoldLight)
	end
end

function PetsMenu.refused(menu: PetsMenu)
	SoundPlayer.play("ui_error")
	menu.busy = false
	PetFuseModal.close(menu.fuseModal)
	refresh(menu)
end

return PetsMenu
