--!strict
-- The gear picker, opened from one of the gear slots on a hero's details (HeroDetailView). The
-- battle keeps running behind it.
-- - The top bar: whose gear it is and which slot, how full the bag is (GearConfig.BAG) and the gems.
-- - Left: every piece the player owns for that slot: what the hero wears first, then the bag, then
--   pieces other heroes wear; by rarity, grade and name within each. A tile shows the piece, its
--   rarity, its grade and who wears it.
-- - Right: the chosen piece's details: its picture, rarity, act and grade, its stats at its grade
--   (GearStats), its passive and (Mythic and up) its ability's name and cooldown (docs/GEAR_PLAN.md),
--   who wears it, and EQUIP or UNEQUIP and SELL (a second tap sells; a
--   worn piece can't be sold).
-- The server equips and sells (GearService); the buttons wait for its answer before they work
-- again. New gear joins the battle when the Heroes menu closes, like a level-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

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
-- A piece of this rarity or rarer has an ability.
local ABILITY_RANK = MenuKit.RARITY_RANK.Mythic
-- How many stat lines the details have room for (every piece has two).
local STAT_LINES = 2

local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local SLOT_TITLES: { [string]: string } = { Weapon = "WEAPONS", Armor = "ARMOR", Accessory = "ACCESSORIES" }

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
}

type Tile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	wornBadge: Frame,
	wornBy: TextLabel,
	-- The grade and power-up level (HEROES > UPGRADE > GEAR can change them).
	gradeBadge: Frame,
	gradeLetter: TextLabel,
	level: TextLabel,
	rarity: string,
	rarityColor: Color3,
}

type Details = {
	body: Frame,
	filled: Frame,
	empty: TextLabel,
	glow: Frame,
	picture: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
	name: TextLabel,
	info: TextLabel,
	stats: { TextLabel },
	passive: TextLabel,
	passiveText: TextLabel,
	ability: TextLabel,
	worn: TextLabel,
	equipButton: ArcadeButton,
	sellButton: ArcadeButton,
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

	-- Top right: a check while this hero wears it.
	local wornBadge = Instance.new("Frame")
	wornBadge.Name = "Worn"
	wornBadge.AnchorPoint = Vector2.new(1, 0)
	wornBadge.Position = UDim2.fromScale(0.96, 0.03)
	wornBadge.Size = UDim2.fromScale(0.26, 0.19)
	wornBadge.BackgroundColor3 = COLORS.Emerald
	wornBadge.BorderSizePixel = 0
	wornBadge.Visible = false
	wornBadge.ZIndex = 10
	wornBadge.Parent = plate
	SuperheroTheme.corner(wornBadge, 2)
	SuperheroTheme.stroke(wornBadge, COLORS.Ink, 1.4)
	local check = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.5, 0.5),
		UDim2.fromScale(0.8, 0.8),
		wornBadge,
		true
	)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.ZIndex = 11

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
		wornBy = wornBy,
		gradeBadge = gradeBadge,
		gradeLetter = gradeLetter,
		level = level,
		rarity = definition.rarity,
		rarityColor = rarityColor,
	}
end

local function styleTile(tile: Tile, piece: GearSave, heroId: string, selected: boolean)
	tile.wornBadge.Visible = piece.hero == heroId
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

local function buildDetails(parent: Frame): Details
	local panel = SuperheroTheme.panel({
		name = "Details",
		position = UDim2.fromScale(0.6, 0.102),
		size = UDim2.fromScale(0.4, 0.898),
		parent = parent,
		rimLight = COLORS.SteelLight,
		rimMid = COLORS.Steel,
		rimDeep = COLORS.SteelDeep,
		bodyTop = COLORS.PlateTop,
		bodyBottom = COLORS.Inset,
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

	-- The picture on a comic backdrop lit in the piece's rarity.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.Track
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromScale(0.04, 0.025)
	stage.Size = UDim2.fromScale(0.92, 0.33)
	stage.ClipsDescendants = true
	stage.ZIndex = 7
	stage.Parent = filled
	SuperheroTheme.corner(stage, 3)
	SuperheroTheme.stroke(stage, COLORS.Ink, 1.8)
	SuperheroTheme.addHalftoneStrip(stage, 14, true, 0.82)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.55)
	glow.Size = UDim2.fromScale(0.9, 0.9)
	glow.SizeConstraint = Enum.SizeConstraint.RelativeYY
	glow.BackgroundColor3 = COLORS.Rarity.Rare
	glow.BackgroundTransparency = 0.45
	glow.BorderSizePixel = 0
	glow.ZIndex = 7
	glow.Parent = stage
	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(0.5, 0)
	glowCorner.Parent = glow
	-- A disc of the rarity's light behind the piece, brightest at its top.
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowFade.Rotation = 90
	glowFade.Parent = glow

	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.54), UDim2.fromScale(0.8, 0.78), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 8
	-- A slow hover while the picker is open.
	TweenService:Create(
		picture,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.03, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.16, 0.26)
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

	local name = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.37),
		UDim2.fromScale(0.9, 0.06),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)
	local info = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.435),
		UDim2.fromScale(0.9, 0.038),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	info.RichText = true

	SuperheroTheme.text(
		"StatsHeader",
		"STATS",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.49),
		UDim2.fromScale(0.6, 0.036),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	local stats: { TextLabel } = {}
	for line = 1, STAT_LINES do
		table.insert(
			stats,
			SuperheroTheme.text(
				`Stat{line}`,
				"",
				COLORS.EmeraldLight,
				UDim2.fromScale(0.05, 0.53 + (line - 1) * 0.04),
				UDim2.fromScale(0.9, 0.036),
				filled,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
			)
		)
	end

	-- The passive at the piece's grade: its name, then what it does (wrapped, up to three lines).
	local passive = SuperheroTheme.text(
		"Passive",
		"PASSIVE",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.615),
		UDim2.fromScale(0.9, 0.034),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	-- An Origin Boss piece's ORIGIN BONUS, after the passive's name.
	passive.RichText = true
	local passiveText = SuperheroTheme.text(
		"PassiveText",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.65),
		UDim2.fromScale(0.9, 0.088),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)
	passiveText.TextWrapped = true
	passiveText.TextYAlignment = Enum.TextYAlignment.Top
	local passiveSize = Instance.new("UITextSizeConstraint")
	passiveSize.MaxTextSize = 16
	passiveSize.Parent = passiveText
	local ability = SuperheroTheme.text(
		"Ability",
		"ABILITY: COMING SOON",
		COLORS.PurpleLight,
		UDim2.fromScale(0.05, 0.743),
		UDim2.fromScale(0.9, 0.032),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
	)
	local worn = SuperheroTheme.text(
		"Worn",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.05, 0.785),
		UDim2.fromScale(0.9, 0.036),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	local equipButton = SuperheroTheme.arcadeButton({
		name = "Equip",
		text = "EQUIP",
		position = UDim2.fromScale(0.04, 0.855),
		size = UDim2.fromScale(0.5, 0.12),
		parent = filled,
		palette = EMERALD,
		zIndex = 8,
	})
	local sellButton = SuperheroTheme.arcadeButton({
		name = "Sell",
		text = "SELL",
		position = UDim2.fromScale(0.56, 0.855),
		size = UDim2.fromScale(0.4, 0.12),
		parent = filled,
		palette = CRIMSON,
		icon = UiIcons.Gem,
		zIndex = 8,
	})

	return {
		body = body,
		filled = filled,
		empty = empty,
		glow = glow,
		picture = picture,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		name = name,
		info = info,
		stats = stats,
		passive = passive,
		passiveText = passiveText,
		ability = ability,
		worn = worn,
		equipButton = equipButton,
		sellButton = sellButton,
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
		return
	end
	details.filled.Visible = true
	details.empty.Visible = false

	local grade = GearStats.grade(piece.quality)
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	MenuKit.showGear(details.picture, piece.gearId)
	details.glow.BackgroundColor3 = rarityColor
	details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	details.gradeText.Text = grade
	details.name.Text = GearStats.title(piece)
	details.info.Text = table.concat({
		`<font color="#{rarityColor:ToHex()}">{string.upper(definition.rarity)}</font>`,
		if definition.origin then "ORIGIN BOSS" elseif definition.act < 1 then "BOSS RUSH" else `ACT {definition.act}`,
		`GRADE <font color="#{GRADE_COLORS[grade]:ToHex()}">{grade}</font>`,
	}, "   ")
	local lines = GearStats.describePiece(piece)
	for index, label in details.stats do
		label.Text = lines[index] or ""
	end
	-- On a hero of an Origin Boss piece's origin, the passive shows with its bonus, and the line says
	-- ORIGIN BONUS; on any other hero it says which origin would get it.
	local heroOrigin = HeroDefinitions[heroId] and HeroDefinitions[heroId].origin
	local passiveName, passiveText = GearStats.describePassive(piece.gearId, piece.quality, heroOrigin)
	local passiveLine = if passiveName then `PASSIVE: {string.upper(passiveName)}` else "PASSIVE"
	local pieceOrigin = definition.origin
	if passiveName and pieceOrigin then
		local percent = math.round((OriginBossConfig.ORIGIN_BONUS - 1) * 100)
		local color = (Origins.COLORS :: any)[pieceOrigin] or COLORS.GoldLight
		passiveLine ..= if GearStats.originBonus(piece.gearId, heroOrigin)
			then `   <font color="#{color:ToHex()}">ORIGIN BONUS +{percent}%</font>`
			else `   <font color="#{COLORS.Steel:ToHex()}">+{percent}% ON {string.upper(pieceOrigin)}</font>`
	end
	details.passive.Text = passiveLine
	details.passiveText.Text = string.upper(passiveText or "")
	details.ability.Visible = (MenuKit.RARITY_RANK[definition.rarity] or 0) >= ABILITY_RANK
	local abilityName, _, cooldown = GearStats.describeAbility(piece.gearId, piece.quality)
	details.ability.Text = if abilityName
		then `ABILITY: {string.upper(abilityName)} ({cooldown}S COOLDOWN)`
		else "ABILITY: COMING SOON"

	local wornHere = piece.hero == heroId
	if wornHere then
		details.worn.Text = `WORN BY {heroName(heroId)}`
	elseif piece.hero ~= "" then
		details.worn.Text = `WORN BY {heroName(piece.hero)} (EQUIP TAKES IT)`
	else
		details.worn.Text = "IN THE BAG"
	end

	if wornHere then
		setButton(details.equipButton, "UNEQUIP", GOLD, not picker.busy)
	else
		setButton(details.equipButton, "EQUIP", EMERALD, not picker.busy)
	end
	local gems = GearConfig.SELL_GEMS[definition.rarity] or 0
	if piece.hero ~= "" then
		setButton(details.sellButton, "WORN", CRIMSON, false)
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
	picker.bag.Text = `{#view.gear}/{GearConfig.BAG}`
	picker.bag.TextColor3 = if #view.gear >= GearConfig.BAG then COLORS.CrimsonLight else COLORS.White
	picker.gems.Text = SuperheroTheme.withCommas(view.gems)

	-- The grid: a tile for every piece, made once per piece; only the slot's pieces show.
	local owned: { [number]: GearSave } = {}
	for _, piece in view.gear do
		if GearDefinitions[piece.gearId] then
			owned[piece.id] = piece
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
		styleTile(picker.tiles[id], owned[id], heroId, id == picker.selected)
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

	details.sellButton.root.Activated:Connect(function()
		local view = picker.view
		local piece = if view then findPiece(view, picker.selected) else nil
		if piece == nil or picker.busy then
			return
		end
		if piece.hero ~= "" then
			SoundPlayer.play("ui_error")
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
-- "Sold" (with the gems) or "Refused". The buttons work again.
function GearPicker.answered(picker: GearPicker, kind: string, value: any)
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
