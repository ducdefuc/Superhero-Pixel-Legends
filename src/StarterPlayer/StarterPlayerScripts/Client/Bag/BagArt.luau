--!strict
-- What the BAG's screens share (BagMenu, HeroChooser, GearCompare): a tile's worth of the bag (an
-- Entry), its picture (the art, or a letter on the rarity's color while there's none), hero names,
-- the UI scale and the rising pop-ups.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BagItems = require(ReplicatedStorage.Features.Bag.BagItems)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type GearSave = GearTypes.GearSave

local COLORS = SuperheroTheme.COLORS

-- How long a pop-up floats.
local POP_TIME = 1.1

-- One tile's worth: a stack of an item, or a piece of gear.
export type Entry = {
	key: string,
	name: string,
	rarity: string,
	tab: BagItems.Tab,
	item: BagItems.BagItem?,
	piece: GearSave?,
	count: number,
}

export type Picture = {
	image: ImageLabel,
	standIn: Frame,
	letter: TextLabel,
}

local BagArt = {}

function BagArt.heroName(heroId: string): string
	local definition = HeroDefinitions[heroId]
	return string.upper(if definition then definition.name else heroId)
end

-- How much the UI is scaled on the way down to `instance` (the menus' UIScales).
function BagArt.scaleAbove(instance: Instance): number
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

function BagArt.buildPicture(parent: Instance, position: UDim2, size: UDim2, zIndex: number): Picture
	local image = SuperheroTheme.icon("Picture", "", position, size, parent, true)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.ZIndex = zIndex

	local standIn = Instance.new("Frame")
	standIn.Name = "StandIn"
	standIn.AnchorPoint = Vector2.new(0.5, 0.5)
	standIn.Position = UDim2.fromScale(0.5, 0.5)
	standIn.Size = UDim2.fromScale(0.7, 0.7)
	standIn.BorderSizePixel = 0
	standIn.Visible = false
	standIn.ZIndex = zIndex
	standIn.Parent = image
	SuperheroTheme.corner(standIn, 4)
	SuperheroTheme.stroke(standIn, COLORS.Ink, 2)
	local letter = SuperheroTheme.text(
		"Letter",
		"",
		COLORS.White,
		UDim2.fromScale(0.1, 0.12),
		UDim2.fromScale(0.8, 0.76),
		standIn,
		{ strokeThickness = 2, zIndex = zIndex + 1 }
	)
	return { image = image, standIn = standIn, letter = letter }
end

-- Shows a piece of gear's picture, or nothing for nil.
function BagArt.showGear(picture: Picture, gearId: string?)
	picture.standIn.Visible = false
	if gearId then
		MenuKit.showGear(picture.image, gearId)
	else
		picture.image.Image = ""
	end
end

function BagArt.showEntry(picture: Picture, entry: Entry)
	local image = picture.image
	local piece = entry.piece
	local item = entry.item
	if piece then
		BagArt.showGear(picture, piece.gearId)
		return
	end
	picture.standIn.Visible = false
	image.ImageRectOffset = Vector2.zero
	image.ImageRectSize = Vector2.zero
	image.ScaleType = Enum.ScaleType.Fit
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	if item and item.heroId then
		-- The whole hero, as on the hero cards: the icon is a crop for boxed portraits, and its cut
		-- edges show on an open tile.
		MenuKit.showArt(image, item.heroId, true, true)
	elseif item and item.skinId then
		MenuKit.showArt(image, SkinDefinitions[item.skinId].hero, true, true, item.skinId)
	elseif item and item.icon then
		image.Image = item.icon
	else
		image.Image = ""
		picture.standIn.Visible = true
		picture.standIn.BackgroundColor3 = COLORS.Rarity[entry.rarity] or COLORS.Steel
		picture.letter.Text = if item then item.letter else "?"
	end
end

-- A word that pops up at `y` (a share of `parent`'s height) and floats up as it fades.
function BagArt.popUp(parent: Instance, text: string, color: Color3, y: number, grade: number?)
	local pop = SuperheroTheme.text(
		"PopUp",
		text,
		color,
		UDim2.fromScale(0.5, y),
		UDim2.fromScale(0.9, 0.08),
		parent,
		{ strokeThickness = 2.4, zIndex = 30 }
	)
	if grade then
		SuperheroTheme.styleHeroGrade(pop, grade, color)
	end
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, y - 0.15),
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

-- A comic stage for a big picture: a dark box with a disc of the rarity's light (`glow`).
function BagArt.stage(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number): (Frame, Frame)
	local stage = Instance.new("Frame")
	stage.Name = name
	stage.BackgroundColor3 = COLORS.Track
	stage.BorderSizePixel = 0
	stage.Position = position
	stage.Size = size
	stage.ClipsDescendants = true
	stage.ZIndex = zIndex
	stage.Parent = parent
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
	glow.ZIndex = zIndex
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
	glowFade.Rotation = 90
	glowFade.Parent = glow
	return stage, glow
end

return BagArt
