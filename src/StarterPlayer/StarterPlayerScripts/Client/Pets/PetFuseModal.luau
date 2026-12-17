--!strict
-- Comic-Tech Pet Fusion modal opened from the MY PETS dossier when clicking FUSE.
-- Shows a live BEFORE -> AFTER comparison (grade, quality, 5-star row, % boost, and team passive),
-- lets the player pick which unequipped duplicate to sacrifice (pre-selecting the lowest quality
-- copy while highlighting higher-quality copies that will upgrade grade), and triggers the server
-- fuse action on confirmation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PetSave = PetTypes.PetSave
type ArcadeButton = SuperheroTheme.ArcadeButton
type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local GRADE_COLORS = MenuKit.GRADE_COLORS

local GOLD_PALETTE: ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}

local SLATE_PALETTE: ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.OffWhite,
	slice = SLICES.Buttons.Slate,
}

local DISABLED_PALETTE: ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

type PreviewCard = {
	trim: ImageLabel,
	portrait: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
	qualityText: TextLabel,
	boostText: TextLabel,
	stars: { ImageLabel },
	upgradeTag: Frame?,
}

type FodderTile = {
	id: number,
	button: TextButton,
	stroke: UIStroke,
	trim: ImageLabel,
}

export type PetFuseModal = {
	shade: TextButton,
	holderScale: UIScale,
	titleText: TextLabel,
	beforeCard: PreviewCard,
	afterCard: PreviewCard,
	starGainLabel: TextLabel,
	passiveBefore: TextLabel,
	passiveAfter: TextLabel,
	pickerCount: TextLabel,
	pickerList: ScrollingFrame,
	fuseButton: ArcadeButton,
	onConfirm: (targetId: number, fodderId: number) -> (),
	target: PetSave?,
	fodders: { PetSave },
	selectedFodderId: number?,
	tiles: { FodderTile },
}

local PetFuseModal = {}

local function buildPreviewCard(
	parent: Frame,
	name: string,
	pos: UDim2,
	heading: string,
	accent: Color3,
	withUpgradeTag: boolean
): PreviewCard
	local card = Instance.new("Frame")
	card.Name = name
	card.Position = pos
	card.Size = UDim2.fromScale(0.41, 0.72)
	card.BackgroundColor3 = COLORS.Inset
	card.BackgroundTransparency = 0.08
	card.BorderSizePixel = 0
	card.ZIndex = 13
	card.Parent = parent
	SuperheroTheme.corner(card, 4)
	SuperheroTheme.stroke(card, accent, 1.8)
	local trim = SuperheroTheme.cardBevel(card, SLICES.Raid.Steel, 14, 0.4)

	SuperheroTheme.text(
		"Heading",
		heading,
		accent,
		UDim2.fromScale(0.06, 0.04),
		UDim2.fromScale(0.88, 0.14),
		card,
		{ strokeThickness = 1.4, zIndex = 14 }
	)

	local portrait =
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.24, 0.45), UDim2.fromScale(0.36, 0.50), card, true)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 14

	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.47, 0.22)
	gradeBadge.Size = UDim2.fromScale(0.18, 0.24)
	gradeBadge.BackgroundColor3 = GRADE_COLORS.S
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 14
	gradeBadge.Parent = card
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.6)

	local gradeText = SuperheroTheme.text(
		"Letter",
		"S",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		gradeBadge,
		{ strokeThickness = 1.6, zIndex = 15 }
	)

	local qualityText = SuperheroTheme.text(
		"Quality",
		"100%",
		COLORS.OffWhite,
		UDim2.fromScale(0.67, 0.24),
		UDim2.fromScale(0.29, 0.20),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 14 }
	)

	local boostText = SuperheroTheme.text(
		"Boost",
		"+0% BOOST",
		COLORS.GoldLight,
		UDim2.fromScale(0.47, 0.49),
		UDim2.fromScale(0.49, 0.18),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 14 }
	)

	-- 5-star row along the bottom of the card
	local starsRow = Instance.new("Frame")
	starsRow.Name = "Stars"
	starsRow.Position = UDim2.fromScale(0.06, 0.74)
	starsRow.Size = UDim2.fromScale(0.88, 0.20)
	starsRow.BackgroundTransparency = 1
	starsRow.ZIndex = 14
	starsRow.Parent = card

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 3)
	layout.Parent = starsRow

	local stars: { ImageLabel } = {}
	for idx = 1, PetConfig.MAX_STARS do
		local star =
			SuperheroTheme.icon(`Star{idx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(0.16, 0.92), starsRow, true)
		star.ZIndex = 15
		table.insert(stars, star)
	end

	local upgradeTag: Frame? = nil
	if withUpgradeTag then
		local tag = Instance.new("Frame")
		tag.Name = "UpgradeTag"
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.fromScale(0.98, -0.06)
		tag.Size = UDim2.fromScale(0.44, 0.18)
		tag.Rotation = 4
		tag.BackgroundColor3 = COLORS.White
		tag.BorderSizePixel = 0
		tag.Visible = false
		tag.ZIndex = 16
		tag.Parent = card
		SuperheroTheme.corner(tag, 3)
		SuperheroTheme.gradient(tag, COLORS.EmeraldLight, COLORS.EmeraldDeep, 90)
		SuperheroTheme.stroke(tag, COLORS.Ink, 1.5)
		SuperheroTheme.text(
			"Label",
			"GRADE UP!",
			COLORS.White,
			UDim2.fromScale(0.06, 0.10),
			UDim2.fromScale(0.88, 0.80),
			tag,
			{ strokeThickness = 1.3, zIndex = 17 }
		)
		upgradeTag = tag
	end

	return {
		trim = trim,
		portrait = portrait,
		gradeBadge = gradeBadge,
		gradeText = gradeText,
		qualityText = qualityText,
		boostText = boostText,
		stars = stars,
		upgradeTag = upgradeTag,
	}
end

local function styleStars(stars: { ImageLabel }, count: number, highlightFrom: number?)
	for idx, star in stars do
		local lit = idx <= count
		if lit then
			star.ImageTransparency = 0
			if highlightFrom and idx > highlightFrom then
				star.ImageColor3 = COLORS.EmeraldLight:Lerp(COLORS.GoldLight, 0.5)
			else
				star.ImageColor3 = COLORS.White
			end
		else
			star.ImageColor3 = COLORS.Slate
			star.ImageTransparency = 0.58
		end
	end
end

local function refreshPreview(modal: PetFuseModal)
	local target = modal.target
	if target == nil then
		return
	end
	local fodder: PetSave? = nil
	for _, candidate in modal.fodders do
		if candidate.id == modal.selectedFodderId then
			fodder = candidate
			break
		end
	end

	local art = SpriteSheets.pets[target.petId]
	local portraitImg = if art then art.portrait.image else ""
	local curStars = target.stars or 0
	local curGrade = PetStats.grade(target.quality)
	local curBoost = math.round(curStars * PetConfig.STAR_BONUS * 100)

	local definition = PetDefinitions[target.petId]
	local rarity = if definition then definition.rarity else nil
	SuperheroTheme.rarityTrim(modal.beforeCard.trim, rarity)
	SuperheroTheme.rarityTrim(modal.afterCard.trim, rarity)
	modal.beforeCard.portrait.Image = portraitImg
	modal.beforeCard.gradeBadge.BackgroundColor3 = GRADE_COLORS[curGrade]
	modal.beforeCard.gradeText.Text = curGrade
	modal.beforeCard.qualityText.Text = `{math.round(target.quality * 100)}%`
	modal.beforeCard.boostText.Text = `+{curBoost}% BOOST`
	styleStars(modal.beforeCard.stars, curStars, nil)

	local nextStars = curStars
	local nextQuality = target.quality
	local gain = 0
	if fodder then
		gain = math.min(PetConfig.MAX_STARS - curStars, 1 + (fodder.stars or 0))
		nextStars = curStars + gain
		nextQuality = math.max(target.quality, fodder.quality)
	end
	local nextGrade = PetStats.grade(nextQuality)
	local nextBoost = math.round(nextStars * PetConfig.STAR_BONUS * 100)

	modal.afterCard.portrait.Image = portraitImg
	modal.afterCard.gradeBadge.BackgroundColor3 = GRADE_COLORS[nextGrade]
	modal.afterCard.gradeText.Text = nextGrade
	modal.afterCard.qualityText.Text = `{math.round(nextQuality * 100)}%`
	modal.afterCard.boostText.Text = `+{nextBoost}% BOOST`
	styleStars(modal.afterCard.stars, nextStars, curStars)
	if modal.afterCard.upgradeTag then
		modal.afterCard.upgradeTag.Visible = fodder ~= nil and nextQuality > target.quality
	end

	modal.starGainLabel.Text = if gain > 0 then `+{gain} ★` else "PICK ONE"
	modal.passiveBefore.Text = `NOW: {string.upper(PetStats.describePassive(target.petId, target.quality, curStars))}`
	modal.passiveAfter.Text = `AFTER: {string.upper(PetStats.describePassive(target.petId, nextQuality, nextStars))}`

	for _, tile in modal.tiles do
		local selected = tile.id == modal.selectedFodderId
		tile.stroke.Color = if selected then COLORS.GoldLight else COLORS.SteelDeep
		tile.stroke.Thickness = if selected then 2.6 else 1.5
		SuperheroTheme.setTrim(tile.trim, selected)
	end

	local canConfirm = fodder ~= nil and curStars < PetConfig.MAX_STARS
	modal.fuseButton.setText(if canConfirm then `FUSE (+{gain} ★)` else "SELECT DUPLICATE")
	modal.fuseButton.setPalette(if canConfirm then GOLD_PALETTE else DISABLED_PALETTE)
end

local function rebuildPicker(modal: PetFuseModal)
	for _, tile in modal.tiles do
		tile.button:Destroy()
	end
	table.clear(modal.tiles)

	local target = modal.target
	if target == nil then
		return
	end
	local art = SpriteSheets.pets[target.petId]
	local portraitImg = if art then art.portrait.image else ""
	modal.pickerCount.Text = `{#modal.fodders} AVAILABLE`

	local perRow = 5
	local tileW = 0.184
	local gap = 0.015
	local rowH = 82

	for idx, fodder in modal.fodders do
		local col = (idx - 1) % perRow
		local row = (idx - 1) // perRow
		local grade = PetStats.grade(fodder.quality)
		local stars = fodder.stars or 0
		local upgradesQuality = fodder.quality > target.quality

		local btn = Instance.new("TextButton")
		btn.Name = `Fodder_{fodder.id}`
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BackgroundColor3 = COLORS.PlateBottom
		btn.BorderSizePixel = 0
		btn.Position = UDim2.new(col * (tileW + gap) + 0.01, 0, 0, row * (rowH + 8) + 4)
		btn.Size = UDim2.new(tileW, 0, 0, rowH)
		btn.ZIndex = 14
		btn.Parent = modal.pickerList
		SuperheroTheme.corner(btn, 4)
		local stroke = SuperheroTheme.stroke(btn, COLORS.SteelDeep, 1.6)
		local trim = SuperheroTheme.cardBevel(btn, SLICES.Raid.Steel, 15, 0.3)

		local icon = SuperheroTheme.icon(
			"Portrait",
			portraitImg,
			UDim2.fromScale(0.5, 0.42),
			UDim2.fromScale(0.68, 0.56),
			btn,
			true
		)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.ZIndex = 15

		local gBadge = Instance.new("Frame")
		gBadge.Name = "Grade"
		gBadge.Position = UDim2.fromScale(0.05, 0.05)
		gBadge.Size = UDim2.fromScale(0.28, 0.26)
		gBadge.BackgroundColor3 = GRADE_COLORS[grade]
		gBadge.BorderSizePixel = 0
		gBadge.ZIndex = 16
		gBadge.Parent = btn
		SuperheroTheme.corner(gBadge, 2)
		SuperheroTheme.stroke(gBadge, COLORS.Ink, 1.2)
		SuperheroTheme.text(
			"Letter",
			grade,
			COLORS.White,
			UDim2.fromScale(0.06, 0.06),
			UDim2.fromScale(0.88, 0.88),
			gBadge,
			{ strokeThickness = 1.3, zIndex = 17 }
		)

		if upgradesQuality then
			local up = Instance.new("Frame")
			up.Name = "Up"
			up.AnchorPoint = Vector2.new(1, 0)
			up.Position = UDim2.fromScale(0.95, 0.05)
			up.Size = UDim2.fromScale(0.56, 0.22)
			up.BackgroundColor3 = COLORS.Emerald
			up.BorderSizePixel = 0
			up.ZIndex = 16
			up.Parent = btn
			SuperheroTheme.corner(up, 2)
			SuperheroTheme.stroke(up, COLORS.Ink, 1.1)
			SuperheroTheme.text(
				"Text",
				"UPGRADE",
				COLORS.White,
				UDim2.fromScale(0.04, 0.08),
				UDim2.fromScale(0.92, 0.84),
				up,
				{ strokeThickness = 1.1, zIndex = 17 }
			)
		elseif stars > 0 then
			SuperheroTheme.text(
				"Stars",
				`{stars}★`,
				COLORS.GoldLight,
				UDim2.fromScale(0.52, 0.05),
				UDim2.fromScale(0.42, 0.24),
				btn,
				{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 16 }
			)
		end

		SuperheroTheme.text(
			"Qual",
			`{math.round(fodder.quality * 100)}%`,
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.72),
			UDim2.fromScale(0.88, 0.22),
			btn,
			{ strokeThickness = 1.3, zIndex = 16 }
		)

		local fodderId = fodder.id
		btn.Activated:Connect(function()
			if modal.selectedFodderId ~= fodderId then
				SoundPlayer.play("ui_click")
				modal.selectedFodderId = fodderId
				refreshPreview(modal)
			end
		end)

		table.insert(modal.tiles, { id = fodderId, button = btn, stroke = stroke, trim = trim })
	end

	local totalRows = math.max(1, math.ceil(#modal.fodders / perRow))
	modal.pickerList.CanvasSize = UDim2.fromOffset(0, totalRows * (rowH + 8) + 8)
end

function PetFuseModal.create(parentLayer: Frame, onConfirm: (targetId: number, fodderId: number) -> ()): PetFuseModal
	local shade = Instance.new("TextButton")
	shade.Name = "PetFuseModal"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.Visible = false
	shade.ZIndex = 11
	shade.Parent = parentLayer

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	stage.ZIndex = 12
	stage.Parent = shade

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.62, 0.78)
	holder.Active = true
	holder.ZIndex = 12
	holder.Parent = stage

	local holderScale = Instance.new("UIScale")
	holderScale.Parent = holder

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = holder,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(26, 36, 70),
		bodyBottom = Color3.fromRGB(12, 18, 38),
		rimPixels = 4,
		rivets = true,
		zIndex = 12,
	})
	local body = panel.body

	-- Header strip
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.03, 0.025)
	header.Size = UDim2.fromScale(0.84, 0.082)
	header.BackgroundColor3 = COLORS.White
	header.BorderSizePixel = 0
	header.ZIndex = 13
	header.Parent = body
	SuperheroTheme.corner(header, 4)
	SuperheroTheme.gradient(header, COLORS.GoldLight, COLORS.AmberDeep, 90)
	SuperheroTheme.stroke(header, COLORS.Ink, 1.8)

	local titleText = SuperheroTheme.text(
		"Title",
		"FUSE PET",
		COLORS.White,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.92, 0.80),
		header,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 14 }
	)

	local closeBtn = SuperheroTheme.arcadeButton({
		name = "Close",
		text = "X",
		position = UDim2.fromScale(0.89, 0.025),
		size = UDim2.fromScale(0.08, 0.082),
		parent = body,
		palette = {
			top = COLORS.CrimsonLight,
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Crimson,
		},
		zIndex = 14,
	})

	-- BEFORE -> AFTER Preview area
	local preview = Instance.new("Frame")
	preview.Name = "Preview"
	preview.Position = UDim2.fromScale(0.03, 0.125)
	preview.Size = UDim2.fromScale(0.94, 0.375)
	preview.BackgroundColor3 = COLORS.Track
	preview.BackgroundTransparency = 0.20
	preview.BorderSizePixel = 0
	preview.ZIndex = 13
	preview.Parent = body
	SuperheroTheme.corner(preview, 4)
	SuperheroTheme.stroke(preview, COLORS.SteelDeep, 1.6)

	local beforeCard =
		buildPreviewCard(preview, "Before", UDim2.fromScale(0.02, 0.05), "CURRENT", COLORS.SteelLight, false)
	local afterCard =
		buildPreviewCard(preview, "After", UDim2.fromScale(0.57, 0.05), "AFTER FUSE", COLORS.GoldLight, true)

	local starGainLabel = SuperheroTheme.text(
		"StarGain",
		"+1 ★",
		COLORS.GoldLight,
		UDim2.fromScale(0.435, 0.18),
		UDim2.fromScale(0.13, 0.18),
		preview,
		{ strokeThickness = 1.8, zIndex = 14 }
	)
	SuperheroTheme.text(
		"Arrow",
		">>>",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.435, 0.38),
		UDim2.fromScale(0.13, 0.22),
		preview,
		{ strokeThickness = 2.0, zIndex = 14 }
	)

	-- Before -> After passive comparison strip
	local passiveBox = Instance.new("Frame")
	passiveBox.Name = "PassiveCompare"
	passiveBox.Position = UDim2.fromScale(0.02, 0.79)
	passiveBox.Size = UDim2.fromScale(0.96, 0.18)
	passiveBox.BackgroundColor3 = COLORS.Inset
	passiveBox.BorderSizePixel = 0
	passiveBox.ZIndex = 13
	passiveBox.Parent = preview
	SuperheroTheme.corner(passiveBox, 3)
	SuperheroTheme.stroke(passiveBox, COLORS.SteelDeep, 1.2)

	local passiveBefore = SuperheroTheme.text(
		"BeforePassive",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.02, 0.10),
		UDim2.fromScale(0.47, 0.80),
		passiveBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 14 }
	)
	local passiveAfter = SuperheroTheme.text(
		"AfterPassive",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.51, 0.10),
		UDim2.fromScale(0.47, 0.80),
		passiveBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 14 }
	)

	-- Middle duplicate picker section
	SuperheroTheme.text(
		"PickHeader",
		"SELECT DUPLICATE TO SACRIFICE (KEEPS HIGHER GRADE)",
		COLORS.OffWhite,
		UDim2.fromScale(0.03, 0.518),
		UDim2.fromScale(0.72, 0.048),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 13 }
	)

	local pickerCount = SuperheroTheme.text(
		"PickCount",
		"0 AVAILABLE",
		COLORS.GoldLight,
		UDim2.fromScale(0.76, 0.518),
		UDim2.fromScale(0.21, 0.048),
		body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 13 }
	)

	local pickerFrame = Instance.new("Frame")
	pickerFrame.Name = "PickerFrame"
	pickerFrame.Position = UDim2.fromScale(0.03, 0.575)
	pickerFrame.Size = UDim2.fromScale(0.94, 0.265)
	pickerFrame.BackgroundColor3 = COLORS.Inset
	pickerFrame.BorderSizePixel = 0
	pickerFrame.ZIndex = 13
	pickerFrame.Parent = body
	SuperheroTheme.corner(pickerFrame, 4)
	SuperheroTheme.stroke(pickerFrame, COLORS.SteelDeep, 1.5)

	local pickerList = Instance.new("ScrollingFrame")
	pickerList.Name = "PickerList"
	pickerList.BackgroundTransparency = 1
	pickerList.BorderSizePixel = 0
	pickerList.Position = UDim2.fromScale(0.01, 0.04)
	pickerList.Size = UDim2.fromScale(0.98, 0.92)
	pickerList.ScrollingDirection = Enum.ScrollingDirection.Y
	pickerList.ScrollBarThickness = 6
	pickerList.ScrollBarImageColor3 = COLORS.Gold
	pickerList.CanvasSize = UDim2.fromOffset(0, 0)
	pickerList.ZIndex = 14
	pickerList.Parent = pickerFrame

	-- Bottom confirm & cancel buttons
	local fuseButton = SuperheroTheme.arcadeButton({
		name = "ConfirmFuse",
		text = "FUSE (+1 ★)",
		position = UDim2.fromScale(0.03, 0.862),
		size = UDim2.fromScale(0.58, 0.112),
		parent = body,
		palette = GOLD_PALETTE,
		zIndex = 14,
	})

	local cancelButton = SuperheroTheme.arcadeButton({
		name = "CancelFuse",
		text = "CANCEL",
		position = UDim2.fromScale(0.63, 0.862),
		size = UDim2.fromScale(0.34, 0.112),
		parent = body,
		palette = SLATE_PALETTE,
		zIndex = 14,
	})

	local modal: PetFuseModal = {
		shade = shade,
		holderScale = holderScale,
		titleText = titleText,
		beforeCard = beforeCard,
		afterCard = afterCard,
		starGainLabel = starGainLabel,
		passiveBefore = passiveBefore,
		passiveAfter = passiveAfter,
		pickerCount = pickerCount,
		pickerList = pickerList,
		fuseButton = fuseButton,
		onConfirm = onConfirm,
		target = nil,
		fodders = {},
		selectedFodderId = nil,
		tiles = {},
	}

	local function close()
		if shade.Visible then
			shade.Visible = false
			SoundPlayer.play("ui_modal_close")
		end
	end

	closeBtn.root.Activated:Connect(close)
	cancelButton.root.Activated:Connect(close)
	shade.Activated:Connect(close)

	fuseButton.root.Activated:Connect(function()
		local target = modal.target
		local fodderId = modal.selectedFodderId
		if target == nil or fodderId == nil or (target.stars or 0) >= PetConfig.MAX_STARS then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		modal.onConfirm(target.id, fodderId)
	end)

	return modal
end

function PetFuseModal.open(modal: PetFuseModal, target: PetSave, fodders: { PetSave })
	local sorted = table.clone(fodders)
	-- Pre-select the lowest-star, lowest-quality duplicate so the player doesn't accidentally
	-- sacrifice a better copy unless they intentionally tap it to inherit its higher grade.
	table.sort(sorted, function(a: PetSave, b: PetSave): boolean
		local aStars = a.stars or 0
		local bStars = b.stars or 0
		if aStars ~= bStars then
			return aStars < bStars
		end
		if a.quality ~= b.quality then
			return a.quality < b.quality
		end
		return a.id < b.id
	end)

	modal.target = target
	modal.fodders = sorted
	modal.selectedFodderId = if sorted[1] then sorted[1].id else nil

	local def = PetDefinitions[target.petId]
	local name = if def then string.upper(def.name) else string.upper(target.petId)
	modal.titleText.Text = `FUSE {name}  ({target.stars or 0}/{PetConfig.MAX_STARS} ★)`

	rebuildPicker(modal)
	refreshPreview(modal)

	modal.shade.Visible = true
	modal.holderScale.Scale = 0.90
	TweenService:Create(modal.holderScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function PetFuseModal.close(modal: PetFuseModal)
	modal.shade.Visible = false
end

function PetFuseModal.isOpen(modal: PetFuseModal): boolean
	return modal.shade.Visible
end

return PetFuseModal
