--!strict
-- The gear picker, opened from one of the gear slots on a hero's details (HeroDetailView). The
-- battle keeps running behind it.
-- - The top bar: whose gear it is and which slot, how full the bag is (GearConfig.BAG) and the gems.
-- - Left: every piece the player owns for that slot: what the hero wears first, then the bag, then
--   pieces other heroes wear; by rarity, grade and name within each. A tile shows the piece, its
--   rarity, its grade, who wears it and, on a locked piece, a padlock.
-- - Right: the chosen piece's details: its picture, rarity, act and grade, its stats at its grade
--   (GearStats), its passive and (Mythic and up) its ability's name and cooldown (docs/GEAR_PLAN.md),
--   who wears it, and EQUIP or UNEQUIP, LOCK or UNLOCK, and SELL (a second tap sells; a worn or
--   locked piece can't be sold).
-- The server equips, locks and sells (GearService); the buttons wait for its answer before they work
-- again. New gear joins the battle when the Heroes menu closes, like a level-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local GearTile = require(script.Parent.Parent.Gear.GearTile)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local StatChips = require(script.Parent.Parent.UI.StatChips)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)

type GearSave = GearTypes.GearSave
type Slot = GearTypes.Slot
type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local GRADE_COLORS = MenuKit.GRADE_COLORS

-- The modal sits over the hero's details, whose own pieces go up to ZIndex 14.
local PICKER_Z = 30
-- The grid: tiles across, the gap between them as a share of the list's width, and a tile's width
-- over its height.
local GRID_COLUMNS = 4
local GRID_GAP = 0.02
local TILE_ASPECT = 0.82
-- How long SELL waits for its second tap.
local SELL_CONFIRM_TIME = 3
-- How long the "EQUIPPED!" and "+10 GEMS" pop-ups float.
local POP_TIME = 1.1
local DESC_TEXT_RATIO = 0.034
-- The gap between the details' STATS, PASSIVE and ability cards, a share of their height.
local CARD_GAP = 0.024

local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local SLOT_TITLES: { [string]: string } = { Weapon = "WEAPONS", Armor = "ARMOR", Accessory = "ACCESSORIES" }
local SLOT_WORDS: { [string]: string } = { Weapon = "WEAPON", Armor = "ARMOR", Accessory = "ACCESSORY" }

local EMERALD: ButtonPalette = {
	top = COLORS.EmeraldLight,
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Emerald,
}
local GOLD: ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}
local CRIMSON: ButtonPalette = {
	top = COLORS.CrimsonLight,
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Crimson,
}
local SLATE: ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

export type Callbacks = {
	onEquip: (id: number, heroId: string) -> (),
	onUnequip: (id: number) -> (),
	onSell: (ids: { number }) -> (),
	onLock: (id: number, locked: boolean) -> (),
}

type Tile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	wornBadge: Frame,
	heroBadge: MenuKit.HeroBadge,
	lockBadge: Frame,
	wornBy: TextLabel,
	-- The grade and power-up level (HEROES > UPGRADE > GEAR can change them).
	gradeBadge: Frame,
	gradeLetter: TextLabel,
	level: TextLabel,
	rarity: string,
	rarityColor: Color3,
	-- The gear the tile was drawn for. A piece id can come back as other gear (admin mode swaps in
	-- its own save, whose ids start over), so a tile whose gear differs is drawn again.
	gearId: string,
}

type Details = {
	panelRimGradient: UIGradient,
	body: Frame,
	filled: Frame,
	empty: TextLabel,
	pedestalRimGradient: UIGradient,
	pedestalPlateGradient: UIGradient,
	pedestalGlow: Frame,
	picture: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
	levelBadge: Frame,
	levelBadgeText: TextLabel,
	heroBadge: MenuKit.HeroBadge,
	lockBadge: Frame,
	rarityBadge: SuperheroTheme.RarityBadge,
	kindPillStroke: UIStroke,
	kindText: TextLabel,
	name: TextLabel,
	levelPillStroke: UIStroke,
	levelPillText: TextLabel,
	rollLabel: TextLabel,
	rollFill: Frame,
	statsBonusLabel: TextLabel,
	statChips: StatChips.StatChips,
	passiveCard: Frame,
	passiveName: TextLabel,
	passiveDesc: TextLabel,
	abilityCard: Frame,
	abilityStroke: UIStroke,
	abilityAccent: Frame,
	abilityName: TextLabel,
	abilityCooldown: TextLabel,
	abilityDesc: TextLabel,
	equipButton: ArcadeButton,
	lockButton: ArcadeButton,
	sellButton: ArcadeButton,
	fitDescriptions: () -> (),
	resetScroll: (shown: string) -> (),
}

export type GearPicker = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	heroLabel: TextLabel,
	bag: TextLabel,
	gems: TextLabel,
	list: ScrollingFrame,
	listEmpty: TextLabel,
	tiles: { [number]: Tile },
	-- The shown pieces' ids in the order the grid shows them.
	order: { number },
	details: Details,
	view: PlayerView?,
	-- Whose gear, and which slot.
	heroId: string?,
	slot: Slot,
	-- The chosen piece's id.
	selected: number?,
	-- The piece whose SELL was tapped once and waits for the second tap.
	sellArmed: number?,
	-- An equip or sale was asked for and the server hasn't answered.
	busy: boolean,
}

local GearPicker = {}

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

-- The shown pieces: the ones for the slot, worn by the hero first, then the bag, then other heroes';
-- the rarest, the best grade, by name, and the best quality within each.
local function sortedIds(view: PlayerView, heroId: string, slot: Slot): { number }
	local pieces: { GearSave } = {}
	for _, piece in view.gear do
		local definition = GearDefinitions[piece.gearId]
		if definition and definition.slot == slot then
			table.insert(pieces, piece)
		end
	end
	local function place(piece: GearSave): number
		return if piece.hero == heroId then 0 elseif piece.hero == "" then 1 else 2
	end
	table.sort(pieces, function(a: GearSave, b: GearSave): boolean
		if place(a) ~= place(b) then
			return place(a) < place(b)
		end
		local aDef = GearDefinitions[a.gearId]
		local bDef = GearDefinitions[b.gearId]
		local aRarity = MenuKit.RARITY_RANK[aDef.rarity] or 0
		local bRarity = MenuKit.RARITY_RANK[bDef.rarity] or 0
		if aRarity ~= bRarity then
			return aRarity > bRarity
		end
		local aGrade = GRADE_RANK[GearStats.grade(a.quality)]
		local bGrade = GRADE_RANK[GearStats.grade(b.quality)]
		if aGrade ~= bGrade then
			return aGrade > bGrade
		end
		if aDef.name ~= bDef.name then
			return aDef.name < bDef.name
		end
		if a.quality ~= b.quality then
			return a.quality > b.quality
		end
		return a.id < b.id
	end)
	local ids = {}
	for _, piece in pieces do
		table.insert(ids, piece.id)
	end
	return ids
end

local function heroName(heroId: string): string
	local definition = HeroDefinitions[heroId]
	return string.upper(if definition then definition.name else heroId)
end

local function setButton(button: ArcadeButton, text: string, palette: ButtonPalette, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then palette else SLATE)
	button.face.ImageColor3 = if enabled then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(190, 194, 208)
end

-- How much the UI is scaled on the way down to `instance` (the menus' UIScales).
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

-- A small panel in the top bar, with an icon (or a word) on the left and a value on the right.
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
	local valueX = 0.3
	if icon then
		local image =
			SuperheroTheme.icon("Icon", icon, UDim2.fromScale(0.05, 0.5), UDim2.fromScale(0.24, 0.84), pill.body, true)
		image.AnchorPoint = Vector2.new(0, 0.5)
		image.ResampleMode = Enum.ResamplerMode.Default
		image.ZIndex = 7
	elseif word then
		SuperheroTheme.text(
			"Word",
			word,
			rim[1],
			UDim2.fromScale(0.06, 0.14),
			UDim2.fromScale(0.34, 0.72),
			pill.body,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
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

local function buildTile(piece: GearSave, list: ScrollingFrame): Tile
	local definition = GearDefinitions[piece.gearId]
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	local grade = GearStats.grade(piece.quality)

	local button = Instance.new("TextButton")
	button.Name = `Gear{piece.id}`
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
	SuperheroTheme.styleRarityPlate(plateGradient, definition.rarity)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	-- The rarity's light rising from the bottom of the tile.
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
		NumberSequenceKeypoint.new(0, 0.95),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow
	SuperheroTheme.styleRarityGlow(glow, definition.rarity, true)

	local icon = SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.74, 0.56), plate, true)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 8
	MenuKit.showGear(icon, piece.gearId)
	SuperheroTheme.styleCard(glow, icon, definition.rarity, "Item")

	-- Top left: the grade.
	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.04, 0.03)
	gradeBadge.Size = UDim2.fromScale(0.26, 0.19)
	gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 10
	gradeBadge.Parent = plate
	SuperheroTheme.corner(gradeBadge, 2)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)
	local gradeLetter = SuperheroTheme.text(
		"Letter",
		grade,
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)
	-- Under the grade: the power-up level, once it has one.
	local level = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.23),
		UDim2.fromScale(0.3, 0.13),
		plate,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 10 }
	)

	-- Top right: the equipped hero's portrait icon, with a check pip when this hero wears it.
	local heroBadge =
		MenuKit.heroBadge(plate, UDim2.fromScale(0.96, 0.03), UDim2.fromScale(0.32, 0.32), 10, COLORS.Cyan)
	local wornBadge = Instance.new("Frame")
	wornBadge.Name = "Worn"
	wornBadge.AnchorPoint = Vector2.new(1, 1)
	wornBadge.Position = UDim2.fromScale(1, 1)
	wornBadge.Size = UDim2.fromScale(0.42, 0.42)
	wornBadge.BackgroundColor3 = COLORS.Emerald
	wornBadge.BorderSizePixel = 0
	wornBadge.Visible = false
	wornBadge.ZIndex = 12
	wornBadge.Parent = heroBadge.root
	SuperheroTheme.corner(wornBadge, 2)
	SuperheroTheme.stroke(wornBadge, COLORS.Ink, 1.2)
	local check = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.82, 0.82),
		wornBadge,
		true
	)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.ZIndex = 13

	-- Under it: the padlock of a locked piece.
	local lockBadge = MenuKit.lockBadge(plate, GearTile.LOCK_POSITION, GearTile.LOCK_SIZE, 10)

	-- Who else wears it, if anyone.
	local wornBy = SuperheroTheme.text(
		"WornBy",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.68),
		UDim2.fromScale(0.92, 0.11),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	SuperheroTheme.text(
		"Name",
		string.upper(definition.name),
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
		wornBadge = wornBadge,
		heroBadge = heroBadge,
		lockBadge = lockBadge,
		wornBy = wornBy,
		gradeBadge = gradeBadge,
		gradeLetter = gradeLetter,
		level = level,
		rarity = definition.rarity,
		rarityColor = rarityColor,
		gearId = piece.gearId,
	}
end

local function styleTile(tile: Tile, piece: GearSave, heroId: string, view: PlayerView, selected: boolean)
	local wornHero = if piece.hero ~= "" then piece.hero else nil
	local heroSave = if wornHero then view.heroes[wornHero] else nil
	local border = if piece.hero == heroId then COLORS.EmeraldLight else COLORS.Cyan
	MenuKit.showHeroBadge(
		tile.heroBadge,
		wornHero,
		if heroSave then heroSave.ascended else nil,
		border,
		if heroSave then heroSave.skin else nil
	)
	tile.wornBadge.Visible = piece.hero == heroId
	tile.lockBadge.Visible = piece.locked == true
	tile.wornBy.Text = if piece.hero ~= "" and piece.hero ~= heroId then `ON {heroName(piece.hero)}` else ""
	local grade = GearStats.grade(piece.quality)
	tile.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	tile.gradeLetter.Text = grade
	tile.level.Text = if piece.level > 0 then `+{piece.level}` else ""
	if selected then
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

-- Places the shown tiles in the grid in `picker.order`, in the list's pixels before any UIScale,
-- and hides the others (the other slots' pieces).
local function layoutGrid(picker: GearPicker)
	local shown: { [number]: boolean } = {}
	for _, id in picker.order do
		shown[id] = true
	end
	for id, tile in picker.tiles do
		tile.button.Visible = shown[id] == true
	end
	local list = picker.list
	local width = (list.AbsoluteSize.X - list.ScrollBarThickness) / scaleAbove(list)
	if width <= 0 then
		return
	end
	local gap = width * GRID_GAP
	local tileW = (width - gap * (GRID_COLUMNS + 1)) / GRID_COLUMNS
	local tileH = tileW / TILE_ASPECT
	for index, id in picker.order do
		local tile = picker.tiles[id]
		if tile then
			local column = (index - 1) % GRID_COLUMNS
			local row = (index - 1) // GRID_COLUMNS
			tile.button.Position = UDim2.fromOffset(gap + column * (tileW + gap), gap + row * (tileH + gap))
			tile.button.Size = UDim2.fromOffset(tileW, tileH)
		end
	end
	local rows = math.ceil(#picker.order / GRID_COLUMNS)
	list.CanvasSize = UDim2.fromOffset(0, gap + rows * (tileH + gap))
end

local function scrollingLabel(
	name: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	parent: Instance,
	zIndex: number
): (TextLabel, ScrollingFrame)
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = `{name}Scroll`
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.Position = position
	scroller.Size = size
	scroller.ScrollingDirection = Enum.ScrollingDirection.Y
	scroller.ScrollBarThickness = 4
	scroller.ScrollBarImageColor3 = COLORS.Gold
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroller.CanvasSize = UDim2.new()
	scroller.ZIndex = zIndex
	scroller.Parent = parent

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = scroller

	local label = SuperheroTheme.text(
		name,
		"",
		color,
		UDim2.new(),
		-- Clear of the scroll bar, which cut the last letter of a full line.
		UDim2.new(1, -10, 0, 0),
		scroller,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = zIndex + 1 }
	)
	label.TextScaled = false
	label.TextSize = 14
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	SuperheroTheme.growToText(label)
	return label, scroller
end

local function makeSubCard(
	name: string,
	position: UDim2,
	size: UDim2,
	accentColor: Color3,
	parent: Instance,
	zIndex: number
): (Frame, UIStroke, Frame)
	local card = Instance.new("Frame")
	card.Name = name
	card.BackgroundColor3 = COLORS.White
	card.BorderSizePixel = 0
	card.Position = position
	card.Size = size
	card.ClipsDescendants = true
	card.ZIndex = zIndex
	card.Parent = parent
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.gradient(card, Color3.fromRGB(24, 34, 66), Color3.fromRGB(13, 19, 40), 90)
	local stroke = SuperheroTheme.stroke(card, COLORS.Ink, 1.6)

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BackgroundColor3 = accentColor
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(0, 3, 1, 0)
	accent.ZIndex = zIndex + 1
	accent.Parent = card

	return card, stroke, accent
end

local function buildDetails(parent: Frame): Details
	local panel = SuperheroTheme.panel({
		name = "Details",
		position = UDim2.fromScale(0.6, 0.102),
		size = UDim2.fromScale(0.4, 0.898),
		parent = parent,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = Color3.fromRGB(26, 38, 72),
		bodyBottom = Color3.fromRGB(11, 16, 36),
		rimPixels = 3,
		rivets = true,
		zIndex = 6,
	})
	local body = panel.body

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

	-- Top Showcase Header: Rarity-Framed Pedestal (left) + Identity & Telemetry (right)
	local pedestal = Instance.new("Frame")
	pedestal.Name = "Pedestal"
	pedestal.BackgroundColor3 = COLORS.White
	pedestal.BorderSizePixel = 0
	pedestal.Position = UDim2.fromScale(0.032, 0.022)
	pedestal.Size = UDim2.fromScale(0.295, 0.225)
	pedestal.ZIndex = 7
	pedestal.Parent = filled
	SuperheroTheme.corner(pedestal, 4)
	local pedestalRimGradient = SuperheroTheme.gradient(pedestal, COLORS.SteelLight, COLORS.SteelDeep, 90)
	SuperheroTheme.stroke(pedestal, COLORS.Ink, 2)
	local pedestalAspect = Instance.new("UIAspectRatioConstraint")
	pedestalAspect.AspectRatio = 1
	pedestalAspect.Parent = pedestal

	local pedestalPlate = Instance.new("Frame")
	pedestalPlate.Name = "Plate"
	pedestalPlate.BackgroundColor3 = COLORS.White
	pedestalPlate.BorderSizePixel = 0
	pedestalPlate.Position = UDim2.fromOffset(3, 3)
	pedestalPlate.Size = UDim2.new(1, -6, 1, -6)
	pedestalPlate.ClipsDescendants = true
	pedestalPlate.ZIndex = 8
	pedestalPlate.Parent = pedestal
	SuperheroTheme.corner(pedestalPlate, 3)
	local pedestalPlateGradient = SuperheroTheme.gradient(pedestalPlate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(pedestalPlate, COLORS.Ink, 1.2)
	SuperheroTheme.addHalftoneStrip(pedestalPlate, 10, true, 0.84)

	local pedestalGlow = Instance.new("Frame")
	pedestalGlow.Name = "Glow"
	pedestalGlow.BackgroundColor3 = COLORS.Rarity.Rare
	pedestalGlow.BackgroundTransparency = 0.5
	pedestalGlow.BorderSizePixel = 0
	pedestalGlow.Size = UDim2.fromScale(1, 1)
	pedestalGlow.ZIndex = 8
	pedestalGlow.Parent = pedestalPlate
	local pedestalGlowGrad = Instance.new("UIGradient")
	pedestalGlowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.92),
		NumberSequenceKeypoint.new(1, 0.14),
	})
	pedestalGlowGrad.Rotation = 90
	pedestalGlowGrad.Parent = pedestalGlow

	local picture = SuperheroTheme.icon(
		"Picture",
		"",
		UDim2.fromScale(0.5, 0.52),
		UDim2.fromScale(0.82, 0.82),
		pedestalPlate,
		false
	)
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
	gradeBadge.ZIndex = 11
	gradeBadge.Parent = pedestalPlate
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.8)
	local gradeText = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.8, zIndex = 12 }
	)

	local levelBadge = Instance.new("Frame")
	levelBadge.Name = "LevelBadge"
	levelBadge.AnchorPoint = Vector2.new(1, 1)
	levelBadge.Position = UDim2.fromScale(0.96, 0.96)
	levelBadge.Size = UDim2.fromScale(0.46, 0.24)
	levelBadge.BackgroundColor3 = COLORS.Ink
	levelBadge.BackgroundTransparency = 0.08
	levelBadge.BorderSizePixel = 0
	levelBadge.Visible = false
	levelBadge.ZIndex = 11
	levelBadge.Parent = pedestalPlate
	SuperheroTheme.corner(levelBadge, 3)
	SuperheroTheme.stroke(levelBadge, COLORS.Gold, 1.4)
	local levelBadgeText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		levelBadge,
		{ strokeThickness = 1.4, zIndex = 12 }
	)

	local heroBadge =
		MenuKit.heroBadge(pedestalPlate, UDim2.fromScale(0.95, 0.05), UDim2.fromScale(0.34, 0.34), 11, COLORS.Cyan)
	local lockBadge = MenuKit.lockBadge(pedestalPlate, UDim2.fromScale(0.95, 0.42), UDim2.fromScale(0.27, 0.27), 11)

	local headerRight = Instance.new("Frame")
	headerRight.Name = "HeaderRight"
	headerRight.BackgroundTransparency = 1
	headerRight.Position = UDim2.fromScale(0.348, 0.022)
	headerRight.Size = UDim2.fromScale(0.620, 0.225)
	headerRight.ZIndex = 7
	headerRight.Parent = filled

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "Rarity",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.49, 0.25),
		parent = headerRight,
		cornerPixels = 3,
		strokeThickness = 1.5,
		textStrokeThickness = 1.5,
		zIndex = 8,
	})

	local kindPill = Instance.new("Frame")
	kindPill.Name = "KindPill"
	kindPill.BackgroundColor3 = COLORS.Inset
	kindPill.BorderSizePixel = 0
	kindPill.Position = UDim2.fromScale(0.52, 0.01)
	kindPill.Size = UDim2.fromScale(0.48, 0.23)
	kindPill.ZIndex = 8
	kindPill.Parent = headerRight
	SuperheroTheme.corner(kindPill, 3)
	local kindPillStroke = SuperheroTheme.stroke(kindPill, COLORS.Steel, 1.3)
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
	nameLimit.MinTextSize = 10
	nameLimit.MaxTextSize = 18
	nameLimit.Parent = name

	local gearMeta = Instance.new("Frame")
	gearMeta.Name = "GearMeta"
	gearMeta.BackgroundTransparency = 1
	gearMeta.Position = UDim2.fromScale(0, 0.69)
	gearMeta.Size = UDim2.fromScale(1, 0.31)
	gearMeta.ZIndex = 8
	gearMeta.Parent = headerRight

	local levelPill = Instance.new("Frame")
	levelPill.Name = "LevelPill"
	levelPill.BackgroundColor3 = COLORS.Inset
	levelPill.BorderSizePixel = 0
	levelPill.Position = UDim2.fromScale(0, 0.08)
	levelPill.Size = UDim2.fromScale(0.45, 0.84)
	levelPill.ZIndex = 8
	levelPill.Parent = gearMeta
	SuperheroTheme.corner(levelPill, 3)
	local levelPillStroke = SuperheroTheme.stroke(levelPill, COLORS.Steel, 1.4)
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
		"ROLL 100%",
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

	-- Middle Gear Cards: Stats Chips + Passive Card + Active Ability Card
	local gearBody = Instance.new("Frame")
	gearBody.Name = "GearBody"
	gearBody.BackgroundTransparency = 1
	gearBody.Position = UDim2.fromScale(0.032, 0.264)
	gearBody.Size = UDim2.fromScale(0.936, 0.578)
	gearBody.ZIndex = 7
	gearBody.Parent = filled

	local statsCard =
		makeSubCard("StatsCard", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.225), COLORS.Gold, gearBody, 7)
	local statsHeader = SuperheroTheme.text(
		"Header",
		"STATS",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.06),
		UDim2.fromScale(0.32, 0.28),
		statsCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	local statsBonusLabel = SuperheroTheme.text(
		"Bonus",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.36, 0.08),
		UDim2.fromScale(0.61, 0.24),
		statsCard,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.2, zIndex = 9 }
	)
	local statChips = StatChips.create(statsCard, 9, { 1, 1.4, 1.75 }, { statsHeader, statsBonusLabel })

	local passiveCard =
		makeSubCard("PassiveCard", UDim2.fromScale(0, 0.248), UDim2.fromScale(1, 0.360), COLORS.Cyan, gearBody, 7)
	local passiveTag = Instance.new("Frame")
	passiveTag.Name = "Tag"
	passiveTag.BackgroundColor3 = COLORS.Cobalt
	passiveTag.BorderSizePixel = 0
	passiveTag.Position = UDim2.fromScale(0.035, 0.07)
	passiveTag.Size = UDim2.fromScale(0.24, 0.20)
	passiveTag.ZIndex = 9
	passiveTag.Parent = passiveCard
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
		UDim2.fromScale(0.295, 0.06),
		UDim2.fromScale(0.675, 0.22),
		passiveCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	-- An Origin Boss piece's ORIGIN BONUS, after the passive's name.
	passiveName.RichText = true
	local passiveDesc, passiveScroll = scrollingLabel(
		"Desc",
		UDim2.fromScale(0.035, 0.32),
		UDim2.fromScale(0.935, 0.62),
		COLORS.OffWhite,
		passiveCard,
		9
	)

	local abilityCard, abilityStroke, abilityAccent =
		makeSubCard("AbilityCard", UDim2.fromScale(0, 0.630), UDim2.fromScale(1, 0.370), COLORS.Gold, gearBody, 7)
	local abilitySpark = SuperheroTheme.icon(
		"Spark",
		UiIcons.Spark,
		UDim2.fromScale(0.032, 0.06),
		UDim2.fromScale(0.075, 0.21),
		abilityCard,
		true
	)
	abilitySpark.ZIndex = 9
	local abilityName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.115, 0.055),
		UDim2.fromScale(0.62, 0.22),
		abilityCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 9 }
	)
	local cdPill = Instance.new("Frame")
	cdPill.Name = "Cooldown"
	cdPill.AnchorPoint = Vector2.new(1, 0)
	cdPill.BackgroundColor3 = COLORS.Track
	cdPill.BorderSizePixel = 0
	cdPill.Position = UDim2.fromScale(0.97, 0.065)
	cdPill.Size = UDim2.fromScale(0.22, 0.20)
	cdPill.ZIndex = 9
	cdPill.Parent = abilityCard
	SuperheroTheme.corner(cdPill, 2)
	SuperheroTheme.stroke(cdPill, COLORS.Cyan, 1.2)
	local abilityCooldown = SuperheroTheme.text(
		"Text",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		cdPill,
		{ strokeThickness = 1.2, zIndex = 10 }
	)
	local abilityDesc, abilityScroll = scrollingLabel(
		"Desc",
		UDim2.fromScale(0.035, 0.31),
		UDim2.fromScale(0.935, 0.63),
		COLORS.AmberLight,
		abilityCard,
		9
	)

	local equipButton = SuperheroTheme.arcadeButton({
		name = "Equip",
		text = "EQUIP",
		position = UDim2.fromScale(0.032, 0.864),
		size = UDim2.fromScale(0.44, 0.114),
		parent = filled,
		palette = EMERALD,
		zIndex = 8,
	})
	local lockButton = SuperheroTheme.arcadeButton({
		name = "Lock",
		text = "LOCK",
		position = UDim2.fromScale(0.484, 0.864),
		size = UDim2.fromScale(0.236, 0.114),
		parent = filled,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 8,
	})
	local sellButton = SuperheroTheme.arcadeButton({
		name = "Sell",
		text = "SELL",
		position = UDim2.fromScale(0.732, 0.864),
		size = UDim2.fromScale(0.236, 0.114),
		parent = filled,
		palette = CRIMSON,
		icon = UiIcons.Gem,
		zIndex = 8,
	})

	local descLabels = { passiveDesc, abilityDesc }
	local descScrollers = { passiveScroll, abilityScroll }
	local function fitDescriptions()
		local height = body.AbsoluteSize.Y / scaleAbove(body)
		if height <= 0 then
			return
		end
		local size = math.max(10, math.floor(height * DESC_TEXT_RATIO))
		for _, label in descLabels do
			label.TextSize = size
		end
	end
	-- Back to the top for another piece only: the details are filled again on every save update (every
	-- few seconds in a fight), which must not take a reader back up.
	local lastShown = ""
	local function resetScroll(shown: string)
		if shown == lastShown then
			return
		end
		lastShown = shown
		for _, scroller in descScrollers do
			scroller.CanvasPosition = Vector2.zero
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDescriptions)

	return {
		panelRimGradient = panel.rimGradient,
		body = body,
		filled = filled,
		empty = empty,
		pedestalRimGradient = pedestalRimGradient,
		pedestalPlateGradient = pedestalPlateGradient,
		pedestalGlow = pedestalGlow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		levelBadge = levelBadge,
		levelBadgeText = levelBadgeText,
		heroBadge = heroBadge,
		lockBadge = lockBadge,
		rarityBadge = rarityBadge,
		kindPillStroke = kindPillStroke,
		kindText = kindText,
		name = name,
		levelPillStroke = levelPillStroke,
		levelPillText = levelPillText,
		rollLabel = rollLabel,
		rollFill = rollFill,
		statsBonusLabel = statsBonusLabel,
		statChips = statChips,
		passiveCard = passiveCard,
		passiveName = passiveName,
		passiveDesc = passiveDesc,
		abilityCard = abilityCard,
		abilityStroke = abilityStroke,
		abilityAccent = abilityAccent,
		abilityName = abilityName,
		abilityCooldown = abilityCooldown,
		abilityDesc = abilityDesc,
		equipButton = equipButton,
		lockButton = lockButton,
		sellButton = sellButton,
		fitDescriptions = fitDescriptions,
		resetScroll = resetScroll,
	}
end

local function refreshDetails(picker: GearPicker, view: PlayerView, heroId: string)
	local details = picker.details
	local piece = findPiece(view, picker.selected)
	local definition = if piece then GearDefinitions[piece.gearId] else nil
	if piece == nil or definition == nil then
		details.filled.Visible = false
		details.empty.Visible = true
		details.empty.Text = `NO {SLOT_TITLES[picker.slot]} YET. STORY MODE WILL DROP GEAR!`
		SuperheroTheme.stopRarityShimmer(details.panelRimGradient)
		details.panelRimGradient.Rotation = 90
		details.panelRimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.SteelLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Steel),
			ColorSequenceKeypoint.new(1, COLORS.SteelDeep),
		})
		return
	end
	details.filled.Visible = true
	details.empty.Visible = false
	details.fitDescriptions()
	details.resetScroll(`{heroId}/{piece.id}`)

	local grade = GearStats.grade(piece.quality)
	local gradeColor = GRADE_COLORS[grade] or COLORS.Gold
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	local level = piece.level or 0
	local maxLevel = GearConfig.MAX_LEVEL

	SuperheroTheme.styleRarityRim(details.panelRimGradient, definition.rarity)
	SuperheroTheme.styleRarityRim(details.pedestalRimGradient, definition.rarity)
	SuperheroTheme.styleRarityPlate(details.pedestalPlateGradient, definition.rarity)
	SuperheroTheme.styleRarityGlow(details.pedestalGlow, definition.rarity, true)
	SuperheroTheme.setRarityBadge(details.rarityBadge, definition.rarity)
	MenuKit.showGear(details.picture, piece.gearId)
	SuperheroTheme.styleCard(details.pedestalGlow, details.picture, definition.rarity, "Preview")

	details.gradeBadge.BackgroundColor3 = gradeColor
	details.gradeText.Text = grade
	details.levelBadge.Visible = level > 0
	details.levelBadgeText.Text = `+{level}`
	details.levelBadgeText.TextColor3 = if level > GearConfig.GEM_LEVELS then COLORS.CyanLight else COLORS.GoldLight
	details.name.Text = string.upper(definition.name)

	local wornHere = piece.hero == heroId
	local wornHero = if piece.hero ~= "" then piece.hero else nil
	local heroSave = if wornHero then view.heroes[wornHero] else nil
	MenuKit.showHeroBadge(
		details.heroBadge,
		wornHero,
		if heroSave then heroSave.ascended else nil,
		if wornHere then COLORS.EmeraldLight else COLORS.Gold,
		if heroSave then heroSave.skin else nil
	)
	details.lockBadge.Visible = piece.locked == true
	if wornHere then
		details.kindText.Text = "EQUIPPED"
		details.kindText.TextColor3 = COLORS.EmeraldLight
		details.kindPillStroke.Color = COLORS.Emerald
	elseif piece.hero ~= "" then
		details.kindText.Text = `ON {heroName(piece.hero)}`
		details.kindText.TextColor3 = COLORS.GoldLight
		details.kindPillStroke.Color = COLORS.Gold
	else
		details.kindText.Text = SLOT_WORDS[definition.slot] or "GEAR"
		details.kindText.TextColor3 = COLORS.OffWhite
		details.kindPillStroke.Color = COLORS.Steel
	end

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
		details.levelPillStroke.Color = COLORS.Steel
	end

	local rollPct = math.round(math.clamp(piece.quality, 0, 1) * 100)
	details.rollLabel.Text = `GRADE {grade} • {rollPct}%`
	details.rollLabel.TextColor3 = gradeColor
	details.rollFill.BackgroundColor3 = gradeColor
	details.rollFill.Size = UDim2.fromScale(math.max(0.06, math.clamp(piece.quality, 0, 1)), 1)

	local statLines = GearStats.describePiece(piece)
	local levelPct = math.round(level * GearConfig.LEVEL_GAIN * 100)
	details.statsBonusLabel.Text = if levelPct > 0 then `+{levelPct}% FROM LV` else "GRADE SCALED"
	details.statsBonusLabel.TextColor3 = if levelPct > 0 then COLORS.EmeraldLight else COLORS.Muted
	local statsHeight = StatChips.show(details.statChips, statLines)

	-- On a hero of an Origin Boss piece's origin, the passive shows with its bonus, and its name says
	-- ORIGIN BONUS; on any other hero it says which origin would get it.
	local heroOrigin = HeroDefinitions[heroId] and HeroDefinitions[heroId].origin
	local passiveName, passiveDesc = GearStats.describePassive(piece.gearId, piece.quality, heroOrigin)
	local abilityName, abilityDesc, abilityCd = GearStats.describeAbility(piece.gearId, piece.quality)
	local hasAbility = abilityName ~= nil and abilityDesc ~= nil

	details.passiveCard.Visible = passiveName ~= nil
	if passiveName and passiveDesc then
		local passiveLine = string.upper(passiveName)
		local pieceOrigin = definition.origin
		if pieceOrigin then
			local percent = math.round((OriginBossConfig.ORIGIN_BONUS - 1) * 100)
			local color = (Origins.COLORS :: any)[pieceOrigin] or COLORS.GoldLight
			passiveLine ..= if GearStats.originBonus(piece.gearId, heroOrigin)
				then `   <font color="#{color:ToHex()}">ORIGIN BONUS +{percent}%</font>`
				else `   <font color="#{COLORS.Steel:ToHex()}">+{percent}% ON {string.upper(pieceOrigin)}</font>`
		end
		details.passiveName.Text = passiveLine
		details.passiveDesc.RichText = true
		StatusTip.attach(details.passiveDesc)
		details.passiveDesc.Text = StatusEffects.richText(passiveDesc)
	end

	details.abilityCard.Visible = hasAbility
	if hasAbility and abilityName and abilityDesc then
		details.abilityName.Text = string.upper(abilityName)
		details.abilityCooldown.Text = `{abilityCd or 0}S CD`
		details.abilityDesc.RichText = true
		StatusTip.attach(details.abilityDesc)
		details.abilityDesc.Text = StatusEffects.richText(abilityDesc)
		details.abilityAccent.BackgroundColor3 = rarityColor
		SuperheroTheme.rarityStroke(details.abilityStroke, definition.rarity)
	end
	-- The three cards share the height: PASSIVE and the ability split what STATS leaves.
	local left = 1 - statsHeight - CARD_GAP
	local half = (left - CARD_GAP) / 2
	details.passiveCard.Position = UDim2.fromScale(0, statsHeight + CARD_GAP)
	details.passiveCard.Size = UDim2.fromScale(1, if hasAbility then half else left)
	details.abilityCard.Position = UDim2.fromScale(0, 1 - half)
	details.abilityCard.Size = UDim2.fromScale(1, half)

	if wornHere then
		setButton(details.equipButton, "UNEQUIP", CRIMSON, not picker.busy)
	elseif piece.hero ~= "" then
		setButton(details.equipButton, "TAKE & EQUIP", EMERALD, not picker.busy)
	else
		setButton(details.equipButton, "EQUIP", EMERALD, not picker.busy)
	end
	setButton(
		details.lockButton,
		if piece.locked then "UNLOCK" else "LOCK",
		SuperheroTheme.BUTTONS.Cyan,
		not picker.busy
	)
	local gems = GearConfig.SELL_GEMS[definition.rarity] or 0
	details.sellButton.setIcon(if GearUpgrade.canSell(piece) then UiIcons.Gem else "")
	if piece.hero ~= "" then
		setButton(details.sellButton, "WORN", CRIMSON, false)
	elseif piece.locked then
		setButton(details.sellButton, "LOCKED", CRIMSON, false)
	elseif picker.sellArmed == piece.id then
		setButton(details.sellButton, "SURE?", GOLD, not picker.busy)
	else
		setButton(details.sellButton, `+{gems}`, CRIMSON, not picker.busy)
	end
end

local function refresh(picker: GearPicker)
	local view = picker.view
	local heroId = picker.heroId
	if view == nil or heroId == nil then
		return
	end

	-- The top bar.
	picker.modal.titleLabel.Text = SLOT_TITLES[picker.slot]
	picker.heroLabel.Text = `{heroName(heroId)}'S {string.upper(picker.slot)}`
	picker.bag.Text = `{#view.gear}/{Passes.gearBag(view)}`
	picker.bag.TextColor3 = if #view.gear >= Passes.gearBag(view) then COLORS.CrimsonLight else COLORS.White
	picker.gems.Text = SuperheroTheme.withCommas(view.gems)

	-- The grid: a tile for every piece, made once per piece; only the slot's pieces show.
	local owned: { [number]: GearSave } = {}
	for _, piece in view.gear do
		if GearDefinitions[piece.gearId] then
			owned[piece.id] = piece
			local old = picker.tiles[piece.id]
			if old and old.gearId ~= piece.gearId then
				old.button:Destroy()
				picker.tiles[piece.id] = nil
			end
			if picker.tiles[piece.id] == nil then
				local tile = buildTile(piece, picker.list)
				picker.tiles[piece.id] = tile
				local id = piece.id
				tile.button.Activated:Connect(function()
					if picker.selected ~= id then
						SoundPlayer.play("ui_click")
						picker.selected = id
						picker.sellArmed = nil
						refresh(picker)
					end
				end)
			end
		end
	end
	for id, tile in picker.tiles do
		if owned[id] == nil then
			tile.button:Destroy()
			picker.tiles[id] = nil
		end
	end
	picker.order = sortedIds(view, heroId, picker.slot)
	if picker.selected == nil or table.find(picker.order, picker.selected) == nil then
		picker.selected = picker.order[1]
		picker.sellArmed = nil
	end
	for _, id in picker.order do
		styleTile(picker.tiles[id], owned[id], heroId, view, id == picker.selected)
	end
	layoutGrid(picker)
	picker.listEmpty.Visible = #picker.order == 0

	refreshDetails(picker, view, heroId)
end

-- Text that pops up over the details' picture and floats away.
local function popUp(picker: GearPicker, text: string, color: Color3)
	local pop = SuperheroTheme.text(
		"PopUp",
		text,
		color,
		UDim2.fromScale(0.5, 0.28),
		UDim2.fromScale(0.9, 0.08),
		picker.details.body,
		{ strokeThickness = 2.4, zIndex = 14 }
	)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.1),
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

-- Builds the picker (hidden) inside `parent`, the hero's details, over everything else in them.
function GearPicker.create(parent: GuiObject, callbacks: Callbacks): GearPicker
	local modal = SuperheroTheme.modal({
		name = "GearPicker",
		title = "GEAR",
		parent = parent,
		size = UDim2.fromScale(0.82, 0.8),
	})
	modal.shade.ZIndex = PICKER_Z
	local content = modal.content

	-- The top bar: whose gear, the bag and the gems.
	local heroPill = SuperheroTheme.panel({
		name = "HeroBox",
		position = UDim2.fromScale(0, 0.002),
		size = UDim2.fromScale(0.585, 0.078),
		parent = content,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 2,
		rivets = false,
		zIndex = 6,
	})
	local heroLabel = SuperheroTheme.text(
		"Hero",
		"",
		COLORS.White,
		UDim2.fromScale(0.03, 0.12),
		UDim2.fromScale(0.94, 0.76),
		heroPill.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)
	-- "BAG 81/100"
	local bag = buildPill(
		"BagBox",
		nil,
		"BAG",
		UDim2.fromScale(0.6, 0.002),
		UDim2.fromScale(0.18, 0.078),
		content,
		{ COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep }
	)
	local gems = buildPill(
		"GemsBox",
		UiIcons.Gem,
		nil,
		UDim2.fromScale(0.795, 0.002),
		UDim2.fromScale(0.205, 0.078),
		content,
		{ COLORS.GoldLight, COLORS.Gold, COLORS.GoldDeep }
	)

	-- Left: the slot's pieces.
	local list = Instance.new("ScrollingFrame")
	list.Name = "GearList"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, 0.102)
	list.Size = UDim2.fromScale(0.585, 0.898)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.ZIndex = 6
	list.Parent = content
	SuperheroTheme.corner(list, 3)
	SuperheroTheme.stroke(list, COLORS.Ink, 1.8)

	local listEmpty = SuperheroTheme.text(
		"Empty",
		"NOTHING FOR THIS SLOT YET",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.42),
		UDim2.fromScale(0.8, 0.08),
		list,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local details = buildDetails(content)

	local picker: GearPicker = {
		callbacks = callbacks,
		modal = modal,
		heroLabel = heroLabel,
		bag = bag,
		gems = gems,
		list = list,
		listEmpty = listEmpty,
		tiles = {},
		order = {},
		details = details,
		view = nil,
		heroId = nil,
		slot = "Weapon",
		selected = nil,
		sellArmed = nil,
		busy = false,
	}

	details.equipButton.root.Activated:Connect(function()
		local view = picker.view
		local heroId = picker.heroId
		local piece = if view then findPiece(view, picker.selected) else nil
		if piece == nil or heroId == nil or picker.busy then
			return
		end
		picker.busy = true
		picker.sellArmed = nil
		refresh(picker)
		if piece.hero == heroId then
			callbacks.onUnequip(piece.id)
		else
			callbacks.onEquip(piece.id, heroId)
		end
	end)

	details.lockButton.root.Activated:Connect(function()
		local view = picker.view
		local piece = if view then findPiece(view, picker.selected) else nil
		if piece == nil or picker.busy then
			return
		end
		picker.sellArmed = nil
		SoundPlayer.play(if piece.locked then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onLock(piece.id, not piece.locked)
	end)

	details.sellButton.root.Activated:Connect(function()
		local view = picker.view
		local piece = if view then findPiece(view, picker.selected) else nil
		if piece == nil or picker.busy then
			return
		end
		if not GearUpgrade.canSell(piece) then
			SoundPlayer.play("ui_error")
			if piece.hero == "" then
				popUp(picker, "UNLOCK IT FIRST", COLORS.CrimsonLight)
			end
			return
		end
		if picker.sellArmed ~= piece.id then
			-- The first tap asks; the second, within SELL_CONFIRM_TIME, sells.
			local id = piece.id
			picker.sellArmed = id
			SoundPlayer.play("ui_arm_sell")
			refresh(picker)
			task.delay(SELL_CONFIRM_TIME, function()
				if picker.sellArmed == id then
					picker.sellArmed = nil
					refresh(picker)
				end
			end)
			return
		end
		picker.busy = true
		picker.sellArmed = nil
		refresh(picker)
		callbacks.onSell({ piece.id })
	end)

	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		layoutGrid(picker)
	end)
	modal.closeButton.root.Activated:Connect(function()
		GearPicker.close(picker)
	end)
	modal.shade.Activated:Connect(function()
		GearPicker.close(picker)
	end)

	return picker
end

-- Opens the picker on `heroId`'s `slot`, the piece the hero wears there chosen.
function GearPicker.open(picker: GearPicker, heroId: string, slot: Slot, view: PlayerView)
	picker.heroId = heroId
	picker.slot = slot
	picker.view = view
	picker.selected = nil
	picker.sellArmed = nil
	refresh(picker)
	picker.list.CanvasPosition = Vector2.zero
	picker.modal.shade.Visible = true
	picker.modal.panelScale.Scale = 0.92
	TweenService:Create(picker.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

-- Closes the picker, unless it waits for the server (or `force`, when the hero's details close).
function GearPicker.close(picker: GearPicker, force: boolean?)
	if picker.busy and not force then
		return
	end
	if picker.modal.shade.Visible and not force then
		SoundPlayer.play("ui_modal_close")
	end
	picker.modal.shade.Visible = false
end

function GearPicker.isOpen(picker: GearPicker): boolean
	return picker.modal.shade.Visible
end

-- The player's latest data from the server.
function GearPicker.setData(picker: GearPicker, view: PlayerView)
	picker.view = view
	if picker.modal.shade.Visible then
		refresh(picker)
	end
end

-- The server's answer to an equip, unequip or sale (GearService): "Equipped", "Unequipped",
-- "Sold" (with the gems) or "Refused". The buttons work again. Also to LOCK: "Locked" (with the
-- piece's id and whether it's locked now) or "LockRefused", which leave an equip or sale waiting for
-- its own answer.
function GearPicker.answered(picker: GearPicker, kind: string, value: any, extra: any)
	if kind == "Locked" or kind == "LockRefused" then
		refresh(picker)
		if picker.modal.shade.Visible and kind == "Locked" then
			popUp(picker, if extra then "LOCKED!" else "UNLOCKED", COLORS.GoldLight)
		elseif picker.modal.shade.Visible then
			SoundPlayer.play("ui_error")
		end
		return
	end
	picker.busy = false
	refresh(picker)
	if not picker.modal.shade.Visible then
		return
	end
	if kind == "Equipped" then
		SoundPlayer.play("prog_equip")
		popUp(picker, "EQUIPPED!", COLORS.EmeraldLight)
	elseif kind == "Unequipped" then
		SoundPlayer.play("prog_unequip")
		popUp(picker, "UNEQUIPPED", COLORS.GoldLight)
	elseif kind == "Sold" and typeof(value) == "number" then
		SoundPlayer.play("prog_gems_clink")
		popUp(picker, `+{SuperheroTheme.withCommas(value)} GEMS`, COLORS.CyanLight)
	elseif kind == "Refused" then
		SoundPlayer.play("ui_error")
	end
end

return GearPicker
