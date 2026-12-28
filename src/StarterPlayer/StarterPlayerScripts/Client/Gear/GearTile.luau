--!strict
-- A tile in Heroes > UPGRADE > GEAR's grids: a piece's picture on its rarity's plate, its grade in
-- the top-left corner (none for a craft tile), its power-up level under it, a short line under the
-- picture (who wears it, or what crafting it costs) and its name. A locked piece has a padlock on
-- the right. A tile is made once and shown with any piece (GearTile.show), so a grid reuses its tiles
-- as the gear changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS

export type GearTile = {
	button: TextButton,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
	gradeBadge: Frame,
	gradeLetter: TextLabel,
	heroBadge: MenuKit.HeroBadge,
	lockBadge: Frame,
	level: TextLabel,
	note: TextLabel,
	name: TextLabel,
	-- Darkens a tile that can't be used (a Mythic on CRAFT).
	dim: Frame,
}

-- What a tile shows.
export type Look = {
	gearId: string,
	-- The grade letter, or nil to hide the badge.
	grade: string?,
	level: number,
	heroId: string?,
	heroAscended: boolean?,
	heroSkin: string?,
	-- Shows the padlock.
	locked: boolean?,
	note: string,
	noteColor: Color3,
	selected: boolean,
	dim: boolean,
}

local GearTile = {}

-- Where a gear tile's padlock goes, in every grid: under the hero portrait or tick box, over the
-- line that says who wears it.
GearTile.LOCK_POSITION = UDim2.fromScale(0.96, 0.4)
GearTile.LOCK_SIZE = UDim2.fromScale(0.28, 0.28)

function GearTile.create(name: string, parent: Instance): GearTile
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.ZIndex = 6
	button.Parent = parent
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
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	-- The rarity's light rising from the bottom of the tile.
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundColor3 = COLORS.Steel
	glow.BackgroundTransparency = 0.55
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 7
	glow.Parent = plate

	local icon = SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.72, 0.52), plate, true)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 8

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.04, 0.03)
	gradeBadge.Size = UDim2.fromScale(0.26, 0.19)
	gradeBadge.BackgroundColor3 = COLORS.Steel
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 10
	gradeBadge.Parent = plate
	SuperheroTheme.corner(gradeBadge, 2)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.4)
	local gradeLetter = SuperheroTheme.text(
		"Letter",
		"",
		COLORS.White,
		UDim2.fromScale(0.05, 0.06),
		UDim2.fromScale(0.9, 0.88),
		gradeBadge,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Top right: the equipped hero's portrait icon.
	local heroBadge =
		MenuKit.heroBadge(plate, UDim2.fromScale(0.96, 0.03), UDim2.fromScale(0.32, 0.32), 10, COLORS.Cyan)
	-- Under it: the padlock of a locked piece.
	local lockBadge = MenuKit.lockBadge(plate, GearTile.LOCK_POSITION, GearTile.LOCK_SIZE, 10)

	-- Under the grade: the power-up level, once it has one.
	local level = SuperheroTheme.text(
		"Level",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.23),
		UDim2.fromScale(0.34, 0.13),
		plate,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 10 }
	)

	local note = SuperheroTheme.text(
		"Note",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.04, 0.67),
		UDim2.fromScale(0.92, 0.12),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)
	note.RichText = true
	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.8),
		UDim2.fromScale(0.92, 0.15),
		plate,
		{ strokeThickness = 1.3, zIndex = 9 }
	)

	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.BackgroundColor3 = COLORS.Ink
	dim.BackgroundTransparency = 0.45
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.Visible = false
	dim.ZIndex = 12
	dim.Parent = plate

	return {
		button = button,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		plateGradient = plateGradient,
		glow = glow,
		icon = icon,
		gradeBadge = gradeBadge,
		gradeLetter = gradeLetter,
		heroBadge = heroBadge,
		lockBadge = lockBadge,
		level = level,
		note = note,
		name = nameLabel,
		dim = dim,
	}
end

function GearTile.show(tile: GearTile, look: Look)
	local definition = GearDefinitions[look.gearId]
	local rarity = if definition then definition.rarity else "Rare"
	tile.button.Visible = true
	MenuKit.showGear(tile.icon, look.gearId)
	SuperheroTheme.styleRarityPlate(tile.plateGradient, rarity)
	SuperheroTheme.styleRarityGlow(tile.glow, rarity, true)
	SuperheroTheme.styleCard(tile.glow, tile.icon, rarity, "Item")
	local grade = look.grade
	tile.gradeBadge.Visible = grade ~= nil
	if grade then
		tile.gradeBadge.BackgroundColor3 = MenuKit.GRADE_COLORS[grade] or COLORS.Steel
		tile.gradeLetter.Text = grade
	end
	tile.level.Text = if look.level > 0 then `+{look.level}` else ""
	MenuKit.showHeroBadge(tile.heroBadge, look.heroId, look.heroAscended, nil, look.heroSkin)
	tile.lockBadge.Visible = look.locked == true
	tile.note.Text = look.note
	tile.note.TextColor3 = look.noteColor
	tile.name.Text = string.upper(if definition then definition.name else look.gearId)
	tile.dim.Visible = look.dim
	if look.selected then
		SuperheroTheme.stopRarityShimmer(tile.rimGradient)
		tile.rimGradient.Rotation = 90
		tile.rimGradient.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Gold)
		tile.rimStroke.Color = COLORS.GoldLight
		tile.rimStroke.Thickness = 2.5
	else
		SuperheroTheme.styleRarityRim(tile.rimGradient, rarity)
		tile.rimStroke.Color = COLORS.Ink
		tile.rimStroke.Thickness = 2
	end
end

return GearTile
