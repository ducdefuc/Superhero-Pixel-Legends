--!strict
-- The Pets menu, opened from the HUD's PETS tile (docs/PETS.md, step 6). The battle keeps running
-- behind it.
-- - The top bar: the eggs waiting, HATCH x1 and HATCH x10 (or as many as there are eggs and room
--   for), how full storage is (PetConfig.STORAGE) and the gems.
-- - Left: every pet the player owns, the equipped one first, then by rarity, grade and name. A tile
--   shows the pet's portrait, its rarity on the rim, its grade and its role.
-- - Right: the chosen pet's details: its picture, rarity, role and grade, its passive and skill with
--   the numbers at its grade (PetStats), and EQUIP and SELL (a second tap sells).
-- Hatching plays PetHatchReveal over everything. The server hatches, equips and sells (PetService);
-- the buttons wait for its answer before they work again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local PetHatchReveal = require(script.Parent.PetHatchReveal)

type PetSave = PetTypes.PetSave
type HatchResult = PetTypes.HatchResult
type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local GRADE_COLORS = MenuKit.GRADE_COLORS
local ROLE_COLORS = MenuKit.PET_ROLE_COLORS

-- The pets grid: tiles across, the gap between them as a share of the list's width, and a tile's
-- width over its height.
local GRID_COLUMNS = 5
local GRID_GAP = 0.018
local TILE_ASPECT = 0.8
-- How long SELL waits for its second tap.
local SELL_CONFIRM_TIME = 3
-- How long the "+10" and "EQUIPPED!" pop-ups float.
local POP_TIME = 1.1

local GRADE_RANK: { [string]: number } = { S = 5, A = 4, B = 3, C = 2, D = 1 }
local ROLE_SHORT: { [string]: string } = { Attack = "ATK", Defense = "DEF", Support = "SUP" }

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
	-- HATCH: 1 or PetConfig.HATCH_MANY (the server hatches as many as there are eggs and room for).
	onHatch: (count: number) -> (),
	onEquip: (id: number) -> (),
	onSell: (ids: { number }) -> (),
	onClose: () -> (),
}

type PetTile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	equippedBadge: Frame,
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
	passive: TextLabel,
	skillName: TextLabel,
	skillCooldown: TextLabel,
	skillText: TextLabel,
	equipButton: ArcadeButton,
	sellButton: ArcadeButton,
}

export type PetsMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	revealLayer: Frame,
	eggCount: TextLabel,
	hatchOne: ArcadeButton,
	hatchMany: ArcadeButton,
	storage: TextLabel,
	gems: TextLabel,
	list: ScrollingFrame,
	listEmpty: TextLabel,
	tiles: { [number]: PetTile },
	-- The pets' ids in the order the grid shows them.
	order: { number },
	details: Details,
	view: PlayerView?,
	-- The chosen pet's id.
	selected: number?,
	-- The pet whose SELL was tapped once and waits for the second tap.
	sellArmed: number?,
	-- A hatch, equip or sale was asked for and the server hasn't answered, or the hatch is showing.
	busy: boolean,
	-- How many eggs HATCH x10 opens now.
	manyCount: number,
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

-- The equipped pet first, then the rarest, the best grade, by name, and the best quality.
local function sortedIds(view: PlayerView): { number }
	local pets = table.clone(view.pets)
	table.sort(pets, function(a: PetSave, b: PetSave): boolean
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
	for _, pet in pets do
		table.insert(ids, pet.id)
	end
	return ids
end

local function setButton(button: ArcadeButton, text: string, palette: ButtonPalette, enabled: boolean)
	button.setText(text)
	button.setPalette(if enabled then palette else SLATE)
	button.face.ImageColor3 = if enabled then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(190, 194, 208)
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
	SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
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

	if art then
		local portrait = SuperheroTheme.icon(
			"Portrait",
			art.portrait.image,
			UDim2.fromScale(0.5, 0.43),
			UDim2.fromScale(0.82, 0.62),
			plate,
			true
		)
		portrait.AnchorPoint = Vector2.new(0.5, 0.5)
		portrait.ZIndex = 8
	end

	-- Top left: the grade.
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
	SuperheroTheme.text(
		"Letter",
		grade,
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Top right: a check while it's equipped.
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
		rarityColor = rarityColor,
	}
end

local function styleTile(tile: PetTile, equipped: boolean, selected: boolean)
	tile.equippedBadge.Visible = equipped
	if selected then
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	else
		tile.rimGradient.Color =
			ColorSequence.new(tile.rarityColor:Lerp(COLORS.White, 0.3), tile.rarityColor:Lerp(COLORS.Ink, 0.4))
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	end
end

-- Places the tiles in the grid in `menu.order`, in the list's pixels before the menu's scale.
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
		end
	end
	local rows = math.ceil(#menu.order / GRID_COLUMNS)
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

	-- The picture on a comic backdrop lit in the pet's rarity.
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundColor3 = COLORS.Track
	stage.BorderSizePixel = 0
	stage.Position = UDim2.fromScale(0.04, 0.025)
	stage.Size = UDim2.fromScale(0.92, 0.37)
	stage.ClipsDescendants = true
	stage.ZIndex = 7
	stage.Parent = filled
	SuperheroTheme.corner(stage, 3)
	SuperheroTheme.stroke(stage, COLORS.Ink, 1.8)
	SuperheroTheme.addHalftoneStrip(stage, 14, true, 0.82)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.62)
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
	local glowFade = Instance.new("UIGradient")
	glowFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	-- A disc of the rarity's light behind the pet, brightest at its top.
	glowFade.Rotation = 90
	glowFade.Parent = glow

	local picture =
		SuperheroTheme.icon("Picture", "", UDim2.fromScale(0.5, 0.54), UDim2.fromScale(0.86, 0.8), stage, false)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.ZIndex = 8
	-- A slow hover while the menu is open.
	TweenService:Create(
		picture,
		TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0.5, 0.5) }
	):Play()

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.03, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.16, 0.24)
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
		UDim2.fromScale(0.05, 0.41),
		UDim2.fromScale(0.9, 0.065),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)
	local info = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.48),
		UDim2.fromScale(0.9, 0.04),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	info.RichText = true

	SuperheroTheme.text(
		"PassiveHeader",
		"TEAM PASSIVE",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.54),
		UDim2.fromScale(0.6, 0.038),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	local passive = SuperheroTheme.text(
		"Passive",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.05, 0.582),
		UDim2.fromScale(0.9, 0.04),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	local skillName = SuperheroTheme.text(
		"SkillName",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.64),
		UDim2.fromScale(0.62, 0.038),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	local skillCooldown = SuperheroTheme.text(
		"SkillCooldown",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.62, 0.64),
		UDim2.fromScale(0.33, 0.038),
		filled,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)
	local skillText = SuperheroTheme.text(
		"SkillText",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.685),
		UDim2.fromScale(0.9, 0.15),
		filled,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
	)
	skillText.TextWrapped = true
	skillText.TextYAlignment = Enum.TextYAlignment.Top
	local skillTextSize = Instance.new("UITextSizeConstraint")
	skillTextSize.MaxTextSize = 22
	skillTextSize.Parent = skillText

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
		passive = passive,
		skillName = skillName,
		skillCooldown = skillCooldown,
		skillText = skillText,
		equipButton = equipButton,
		sellButton = sellButton,
	}
end

local function refreshDetails(menu: PetsMenu, view: PlayerView)
	local details = menu.details
	local pet = findPet(view, menu.selected)
	local definition = if pet then PetDefinitions[pet.petId] else nil
	if pet == nil or definition == nil then
		details.filled.Visible = false
		details.empty.Visible = true
		details.empty.Text = if view.eggs > 0
			then "HATCH AN EGG TO MEET YOUR FIRST PET!"
			else "NO PETS YET. BEAT BOSS WAVES TO EARN EGGS!"
		return
	end
	details.filled.Visible = true
	details.empty.Visible = false

	local grade = PetStats.grade(pet.quality)
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.Steel
	local art = SpriteSheets.pets[pet.petId]
	details.picture.Image = if art then art.picture.image else ""
	details.glow.BackgroundColor3 = rarityColor
	details.gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	details.gradeText.Text = grade
	details.name.Text = string.upper(definition.name)
	local roleColor = ROLE_COLORS[definition.role] or COLORS.OffWhite
	details.info.Text = table.concat({
		`<font color="#{rarityColor:ToHex()}">{string.upper(definition.rarity)}</font>`,
		`<font color="#{roleColor:ToHex()}">{string.upper(definition.role)}</font>`,
		`GRADE <font color="#{GRADE_COLORS[grade]:ToHex()}">{grade}</font>`,
	}, "   ")
	details.passive.Text = PetStats.describePassive(pet.petId, pet.quality)
	details.skillName.Text = `SKILL: {string.upper(definition.skill.name)}`
	details.skillCooldown.Text = `EVERY {string.format("%g", definition.skill.cooldown)}S`
	details.skillText.Text = PetStats.describeSkill(pet.petId, pet.quality)

	local equipped = pet.id == view.equippedPet
	if equipped then
		setButton(details.equipButton, "EQUIPPED", EMERALD, false)
	else
		setButton(details.equipButton, "EQUIP", EMERALD, not menu.busy)
	end
	local gems = PetConfig.SELL_GEMS[definition.rarity] or 0
	if equipped then
		setButton(details.sellButton, "SELL", CRIMSON, false)
	elseif menu.sellArmed == pet.id then
		setButton(details.sellButton, "SURE?", GOLD, not menu.busy)
	else
		setButton(details.sellButton, `+{gems}`, CRIMSON, not menu.busy)
	end
end

local function refresh(menu: PetsMenu)
	local view = menu.view
	if view == nil then
		return
	end

	-- The top bar.
	local room = PetConfig.STORAGE - #view.pets
	local canHatch = math.max(math.min(view.eggs, room), 0)
	menu.manyCount = math.min(PetConfig.HATCH_MANY, canHatch)
	menu.eggCount.Text = `x{SuperheroTheme.withCommas(view.eggs)}`
	menu.eggCount.TextColor3 = if view.eggs > 0 then COLORS.GoldLight else COLORS.Muted
	setButton(menu.hatchOne, "HATCH x1", EMERALD, canHatch >= 1 and not menu.busy)
	setButton(
		menu.hatchMany,
		`HATCH x{if menu.manyCount >= 2 then menu.manyCount else PetConfig.HATCH_MANY}`,
		GOLD,
		menu.manyCount >= 2 and not menu.busy
	)
	menu.storage.Text = `{#view.pets}/{PetConfig.STORAGE}`
	menu.storage.TextColor3 = if room <= 0 then COLORS.CrimsonLight else COLORS.White
	menu.gems.Text = SuperheroTheme.withCommas(view.gems)

	-- The grid: a tile for every pet, made once per pet.
	local owned: { [number]: PetSave } = {}
	for _, pet in view.pets do
		owned[pet.id] = pet
		if menu.tiles[pet.id] == nil then
			local tile = buildTile(pet, menu.list)
			menu.tiles[pet.id] = tile
			local id = pet.id
			tile.button.Activated:Connect(function()
				if menu.selected ~= id then
					menu.selected = id
					menu.sellArmed = nil
					refresh(menu)
				end
			end)
		end
	end
	for id, tile in menu.tiles do
		if owned[id] == nil then
			tile.button:Destroy()
			menu.tiles[id] = nil
		end
	end
	menu.order = sortedIds(view)
	if menu.selected == nil or owned[menu.selected] == nil then
		menu.selected = menu.order[1]
		menu.sellArmed = nil
	end
	for id, tile in menu.tiles do
		styleTile(tile, id == view.equippedPet, id == menu.selected)
	end
	layoutGrid(menu)
	menu.listEmpty.Visible = #view.pets == 0

	refreshDetails(menu, view)
end

-- Text that pops up over the details' picture and floats away.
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

local function open(menu: PetsMenu)
	if menu.view == nil then
		return
	end
	menu.sellArmed = nil
	refresh(menu)
	menu.list.CanvasPosition = Vector2.zero
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function close(menu: PetsMenu)
	if not menu.modal.shade.Visible or menu.busy then
		return
	end
	menu.modal.shade.Visible = false
	menu.callbacks.onClose()
end

local function hatch(menu: PetsMenu, count: number)
	local view = menu.view
	if view == nil or menu.busy then
		return
	end
	local canHatch = math.min(view.eggs, PetConfig.STORAGE - #view.pets)
	if canHatch < (if count == 1 then 1 else 2) then
		return
	end
	menu.busy = true
	menu.sellArmed = nil
	refresh(menu)
	menu.callbacks.onHatch(count)
end

-- Builds the Pets modal (hidden) on menuLayer; hatches play on revealLayer, over everything.
function PetsMenu.create(menuLayer: Frame, revealLayer: Frame, callbacks: Callbacks): PetsMenu
	local modal = SuperheroTheme.modal({
		name = "Pets",
		title = "PETS",
		parent = menuLayer,
		size = UDim2.fromScale(0.88, 0.84),
	})
	local content = modal.content

	-- The top bar: eggs, the two hatch buttons, storage and gems.
	local eggCount = buildPill(
		"EggsBox",
		SpriteSheets.eggs.plain.image,
		nil,
		UDim2.fromScale(0, 0.002),
		UDim2.fromScale(0.15, 0.078),
		content,
		{ COLORS.GoldLight, COLORS.Gold, COLORS.GoldDeep }
	)
	local plainEgg = SpriteSheets.eggs.plain.image
	local hatchOne = SuperheroTheme.arcadeButton({
		name = "HatchOne",
		text = "HATCH x1",
		position = UDim2.fromScale(0.165, 0),
		size = UDim2.fromScale(0.205, 0.082),
		parent = content,
		palette = EMERALD,
		icon = plainEgg,
		zIndex = 6,
	})
	local hatchMany = SuperheroTheme.arcadeButton({
		name = "HatchMany",
		text = `HATCH x{PetConfig.HATCH_MANY}`,
		position = UDim2.fromScale(0.385, 0),
		size = UDim2.fromScale(0.205, 0.082),
		parent = content,
		palette = GOLD,
		icon = plainEgg,
		zIndex = 6,
	})
	for _, button in { hatchOne, hatchMany } do
		local icon = button.icon
		if icon then
			icon.ResampleMode = Enum.ResamplerMode.Default
		end
	end

	-- "PETS 37/100"
	local storage = buildPill(
		"StorageBox",
		nil,
		"PETS",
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

	-- Left: the pets grid.
	local list = Instance.new("ScrollingFrame")
	list.Name = "PetList"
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
		"YOUR PETS SHOW HERE",
		COLORS.Muted,
		UDim2.fromScale(0.1, 0.42),
		UDim2.fromScale(0.8, 0.08),
		list,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	local details = buildDetails(content)

	local menu: PetsMenu = {
		callbacks = callbacks,
		modal = modal,
		revealLayer = revealLayer,
		eggCount = eggCount,
		hatchOne = hatchOne,
		hatchMany = hatchMany,
		storage = storage,
		gems = gems,
		list = list,
		listEmpty = listEmpty,
		tiles = {},
		order = {},
		details = details,
		view = nil,
		selected = nil,
		sellArmed = nil,
		busy = false,
		manyCount = 0,
	}

	hatchOne.root.Activated:Connect(function()
		hatch(menu, 1)
	end)
	hatchMany.root.Activated:Connect(function()
		hatch(menu, PetConfig.HATCH_MANY)
	end)

	details.equipButton.root.Activated:Connect(function()
		local view = menu.view
		local pet = if view then findPet(view, menu.selected) else nil
		if view == nil or pet == nil or menu.busy or pet.id == view.equippedPet then
			return
		end
		menu.busy = true
		menu.sellArmed = nil
		refresh(menu)
		callbacks.onEquip(pet.id)
	end)

	details.sellButton.root.Activated:Connect(function()
		local view = menu.view
		local pet = if view then findPet(view, menu.selected) else nil
		if view == nil or pet == nil or menu.busy or pet.id == view.equippedPet then
			return
		end
		if menu.sellArmed ~= pet.id then
			-- The first tap asks; the second, within SELL_CONFIRM_TIME, sells.
			local id = pet.id
			menu.sellArmed = id
			refresh(menu)
			task.delay(SELL_CONFIRM_TIME, function()
				if menu.sellArmed == id then
					menu.sellArmed = nil
					refresh(menu)
				end
			end)
			return
		end
		menu.busy = true
		menu.sellArmed = nil
		refresh(menu)
		callbacks.onSell({ pet.id })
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

function PetsMenu.close(menu: PetsMenu)
	close(menu)
end

function PetsMenu.isOpen(menu: PetsMenu): boolean
	return menu.modal.shade.Visible
end

-- The player's latest data from the server.
function PetsMenu.setData(menu: PetsMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
end

-- The server's hatch: plays the reveal, then shows the best pet it gave.
function PetsMenu.showHatched(menu: PetsMenu, results: { HatchResult })
	PetHatchReveal.play(menu.revealLayer, results, function()
		local best: HatchResult? = nil
		local bestRank = -1
		for _, result in results do
			local definition = PetDefinitions[result.petId]
			local rank = (if definition then MenuKit.RARITY_RANK[definition.rarity] or 0 else 0) + result.quality
			if rank > bestRank then
				best = result
				bestRank = rank
			end
		end
		menu.busy = false
		if best then
			menu.selected = best.id
		end
		refresh(menu)
		-- Scroll the grid to the chosen pet.
		local tile = if menu.selected then menu.tiles[menu.selected] else nil
		if tile then
			local top = tile.button.Position.Y.Offset - 8
			menu.list.CanvasPosition = Vector2.new(0, math.max(top, 0))
		end
	end)
end

-- The server equipped the pet: the battle starts the wave over with it.
function PetsMenu.equipped(menu: PetsMenu)
	menu.busy = false
	refresh(menu)
	if menu.modal.shade.Visible then
		popUp(menu, "EQUIPPED!", COLORS.EmeraldLight)
	end
end

-- The server sold the pet for `gems`.
function PetsMenu.sold(menu: PetsMenu, gems: number)
	menu.busy = false
	refresh(menu)
	if menu.modal.shade.Visible then
		popUp(menu, `+{SuperheroTheme.withCommas(gems)} GEMS`, COLORS.CyanLight)
	end
end

-- The server turned the request down: the buttons work again.
function PetsMenu.refused(menu: PetsMenu)
	menu.busy = false
	refresh(menu)
end

return PetsMenu
