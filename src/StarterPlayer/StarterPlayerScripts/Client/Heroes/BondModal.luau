--!strict
-- The BOND sub-screen popped up from the small Bond icon in Heroes Dossier or the Bond button in
-- Hero Details. Shows the hero's Bond level (1..10), progress bar, active bonding toggle, Lv 2..10
-- milestone rewards, and Title / Border cosmetic toggles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

-- Above HEROES, HeroDetailView (20), OriginRing (30), and TeamSwap (40).
local MODAL_Z = 45

local BOND_PINK_LIGHT = Color3.fromRGB(255, 134, 192)
local BOND_PINK = Color3.fromRGB(224, 66, 138)

local PAL_ACTIVE_GREEN: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(74, 224, 136),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Emerald,
}
local PAL_GOLD: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}
local PAL_CYAN: SuperheroTheme.ButtonPalette = {
	top = COLORS.CyanLight,
	mid = COLORS.Cyan,
	deep = COLORS.CyanDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Cyan,
}
local PAL_DISABLED: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

type MilestoneRow = {
	level: number,
	frame: Frame,
	stroke: UIStroke,
	icon: ImageLabel,
	rewardLabel: TextLabel,
}

export type Callbacks = {
	onSetBondHero: (heroId: string) -> (),
	onToggleTitle: (heroId: string) -> (),
	onToggleBorder: (heroId: string) -> (),
}

export type BondModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	stageGlow: Frame,
	portrait: ImageLabel,
	nameLabel: TextLabel,
	bondLevelLabel: TextLabel,
	bondActionButton: ArcadeButton,
	xpMeter: SuperheroTheme.Meter,
	xpFillGrad: UIGradient?,
	bonusLabel: TextLabel,
	rows: { MilestoneRow },
	titleButton: ArcadeButton,
	borderButton: ArcadeButton,
	feedbackLabel: TextLabel,
	equippedSummary: TextLabel,
	-- State
	heroId: string?,
	view: PlayerView?,
	activeTeam: { string }?,
	canPickBond: boolean,
	canToggleTitle: boolean,
	canToggleBorder: boolean,
	feedbackVersion: number,
}

local BondModal = {}

local function setFeedback(popup: BondModal, text: string, color: Color3)
	popup.feedbackVersion += 1
	local mine = popup.feedbackVersion
	popup.feedbackLabel.Text = text
	popup.feedbackLabel.TextColor3 = color
	popup.feedbackLabel.Visible = text ~= ""
	if text ~= "" then
		task.delay(3.0, function()
			if popup.feedbackVersion == mine then
				popup.feedbackLabel.Visible = false
			end
		end)
	end
end

local function refresh(popup: BondModal)
	local heroId = popup.heroId
	local view = popup.view
	if heroId == nil or view == nil then
		return
	end
	local def = HeroDefinitions[heroId]
	local hero: HeroSave? = view.heroes[heroId]
	if def == nil or hero == nil then
		return
	end

	local bondLevel = hero.bondLevel or 1
	local bondXp = hero.bondXp or 0
	local maxed = bondLevel >= BondConfig.MAX_LEVEL
	local isBonding = view.bondingHero == heroId

	-- Portrait & Rarity / Moving Border showcase
	local art = SpriteSheets.heroes[heroId]
	popup.portrait.Image = if art then art.card.image else ""
	SuperheroTheme.styleRarityRim(popup.rimGradient, def.rarity)
	SuperheroTheme.styleRarityPlate(popup.plateGradient, def.rarity)
	SuperheroTheme.styleRarityGlow(popup.stageGlow, def.rarity, true)

	popup.nameLabel.Text = string.upper(HeroStats.displayName(heroId, hero.ascended))
	popup.nameLabel.TextColor3 = def.color:Lerp(COLORS.White, 0.35)
	popup.bondLevelLabel.Text = if maxed then "BOND MAX" else `BOND LEVEL {bondLevel}`
	popup.bondLevelLabel.TextColor3 = if maxed then COLORS.GoldLight else COLORS.OffWhite

	-- Top-right BOND WITH HERO / BONDING NOW / EQUIP ON TEAM / BOND MAX button
	local team = popup.activeTeam or view.team
	local onTeam = table.find(team, heroId) ~= nil
	popup.canPickBond = not maxed and onTeam and not isBonding
	if maxed then
		popup.bondActionButton.setText("BOND MAX")
		popup.bondActionButton.setPalette(PAL_DISABLED)
	elseif not onTeam then
		popup.bondActionButton.setText("EQUIP ON TEAM")
		popup.bondActionButton.setPalette(PAL_DISABLED)
	elseif isBonding then
		popup.bondActionButton.setText("BONDING NOW")
		popup.bondActionButton.setPalette(PAL_ACTIVE_GREEN)
	else
		popup.bondActionButton.setText("BOND WITH HERO")
		popup.bondActionButton.setPalette(PAL_GOLD)
	end

	-- Progress meter
	local need = BondConfig.xpToNext(bondLevel)
	if maxed then
		popup.xpMeter.setValue(1, 0.2)
		if popup.xpMeter.label then
			popup.xpMeter.label.Text = "MAX LEVEL"
		end
		if popup.xpFillGrad then
			popup.xpFillGrad.Color = ColorSequence.new(COLORS.GoldLight, COLORS.Amber)
		end
	else
		popup.xpMeter.setValue(bondXp / math.max(need, 1), 0.2)
		if popup.xpMeter.label then
			popup.xpMeter.label.Text =
				`{SuperheroTheme.withCommas(bondXp)} / {SuperheroTheme.withCommas(need)} TO LEVEL {bondLevel + 1}`
		end
		if popup.xpFillGrad then
			popup.xpFillGrad.Color = ColorSequence.new(BOND_PINK_LIGHT, BOND_PINK)
		end
	end

	-- Passive stat bonus readout
	if bondLevel >= BondConfig.MAX_LEVEL then
		popup.bonusLabel.Text = "THIS HERO: +10% HP AND ATK, +3% ENERGY"
		popup.bonusLabel.TextColor3 = COLORS.CyanLight
	elseif bondLevel >= BondConfig.TITLE_LEVEL then
		popup.bonusLabel.Text = "THIS HERO: +5% HP AND ATK  •  LEVEL 10 GIVES +10% HP & ATK, +3% ENERGY"
		popup.bonusLabel.TextColor3 = COLORS.EmeraldLight
	else
		popup.bonusLabel.Text = "NO BONUS YET  •  LEVEL 5 GIVES +5% HP AND ATK"
		popup.bonusLabel.TextColor3 = COLORS.OffWhite
	end

	-- Milestone rows (LV 2..10)
	for _, row in popup.rows do
		local unlocked = bondLevel >= row.level
		row.icon.Image = if unlocked then UiIcons.Check else UiIcons.Lock
		row.rewardLabel.Text = BondConfig.describeMilestone(heroId, row.level)
		row.rewardLabel.TextColor3 = if unlocked then COLORS.White else COLORS.OffWhite
		row.stroke.Color = if unlocked then COLORS.Emerald else COLORS.SteelDeep
		row.frame.BackgroundColor3 = if unlocked then COLORS.PlateTop else COLORS.PlateBottom
	end

	-- Bottom Title & Border buttons
	local titleUnlocked = bondLevel >= BondConfig.TITLE_LEVEL
	local titleEquipped = view.equippedTitleHero == heroId
	popup.canToggleTitle = titleUnlocked
	if not titleUnlocked then
		popup.titleButton.setText(`TITLE: BOND LEVEL {BondConfig.TITLE_LEVEL}`)
		popup.titleButton.setPalette(PAL_DISABLED)
	elseif titleEquipped then
		popup.titleButton.setText("TITLE ON  •  TAP TO TAKE OFF")
		popup.titleButton.setPalette(PAL_ACTIVE_GREEN)
	else
		popup.titleButton.setText("EQUIP TITLE")
		popup.titleButton.setPalette(PAL_CYAN)
	end

	local borderUnlocked = bondLevel >= BondConfig.BORDER_LEVEL
	local borderEquipped = view.equippedBorderHero == heroId
	popup.canToggleBorder = borderUnlocked
	if not borderUnlocked then
		popup.borderButton.setText(`BORDER: BOND LEVEL {BondConfig.BORDER_LEVEL}`)
		popup.borderButton.setPalette(PAL_DISABLED)
	elseif borderEquipped then
		popup.borderButton.setText("BORDER ON  •  TAP TO TAKE OFF")
		popup.borderButton.setPalette(PAL_ACTIVE_GREEN)
	elseif bondLevel >= BondConfig.MOVING_BORDER_LEVEL then
		popup.borderButton.setText("EQUIP MOVING BORDER")
		popup.borderButton.setPalette(PAL_GOLD)
	else
		popup.borderButton.setText("EQUIP BORDER")
		popup.borderButton.setPalette(PAL_CYAN)
	end

	-- Footer equipped summary
	local activeTitle = "NONE"
	if view.equippedTitleHero ~= "" then
		local titleHero = view.heroes[view.equippedTitleHero]
		if titleHero then
			activeTitle = BondConfig.unlockedTitle(view.equippedTitleHero, titleHero.bondLevel) or "NONE"
		end
	end
	local activeBorder = "NONE"
	if view.equippedBorderHero ~= "" then
		local borderDef = HeroDefinitions[view.equippedBorderHero]
		if borderDef then
			activeBorder = string.upper(borderDef.name)
		end
	end
	popup.equippedSummary.Text = `YOUR TITLE NOW: {activeTitle}     •     BORDER: {activeBorder}`
end

function BondModal.create(parent: Frame, callbacks: Callbacks): BondModal
	local modal = SuperheroTheme.modal({
		name = "BondModal",
		title = "BOND",
		parent = parent,
		size = UDim2.fromScale(0.74, 0.84),
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	-- === TOP HERO BOND HEADER ===
	local header = Instance.new("Frame")
	header.Name = "BondHeader"
	header.BackgroundColor3 = COLORS.Inset
	header.BackgroundTransparency = 0.22
	header.BorderSizePixel = 0
	header.Position = UDim2.fromScale(0, 0.004)
	header.Size = UDim2.fromScale(1, 0.242)
	header.ZIndex = 6
	header.Parent = content
	SuperheroTheme.corner(header, 4)
	SuperheroTheme.stroke(header, COLORS.Steel, 1.8)

	local portraitRim = Instance.new("Frame")
	portraitRim.Name = "PortraitRim"
	portraitRim.AnchorPoint = Vector2.new(0, 0.5)
	portraitRim.Position = UDim2.fromScale(0.015, 0.5)
	portraitRim.Size = UDim2.fromScale(0.165, 0.84)
	portraitRim.BackgroundColor3 = COLORS.White
	portraitRim.BorderSizePixel = 0
	portraitRim.ZIndex = 7
	portraitRim.Parent = header
	SuperheroTheme.corner(portraitRim, 4)
	local rimGradient = SuperheroTheme.gradient(portraitRim, COLORS.SteelLight, COLORS.SteelDeep, 90)
	SuperheroTheme.stroke(portraitRim, COLORS.Ink, 2)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = portraitRim

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = 8
	plate.Parent = portraitRim
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local stageGlow = Instance.new("Frame")
	stageGlow.Name = "Glow"
	stageGlow.BackgroundColor3 = COLORS.Steel
	stageGlow.BackgroundTransparency = 0.62
	stageGlow.BorderSizePixel = 0
	stageGlow.Size = UDim2.fromScale(1, 1)
	stageGlow.ZIndex = 8
	stageGlow.Parent = plate

	local portrait =
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.92), plate, false)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 9

	local info = Instance.new("Frame")
	info.Name = "Info"
	info.BackgroundTransparency = 1
	info.Position = UDim2.fromScale(0.185, 0.08)
	info.Size = UDim2.fromScale(0.80, 0.84)
	info.ZIndex = 7
	info.Parent = header

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(0.55, 0.28),
		info,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 8 }
	)
	local bondLevelLabel = SuperheroTheme.text(
		"BondLevel",
		"BOND LEVEL 1",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.29),
		UDim2.fromScale(0.55, 0.22),
		info,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)

	local bondActionButton = SuperheroTheme.arcadeButton({
		name = "BondAction",
		text = "BOND WITH HERO",
		position = UDim2.fromScale(0.58, 0.02),
		size = UDim2.fromScale(0.42, 0.48),
		parent = info,
		palette = PAL_GOLD,
		zIndex = 8,
	})

	local xpMeter = SuperheroTheme.meter({
		name = "BondXp",
		position = UDim2.fromScale(0, 0.58),
		size = UDim2.fromScale(1, 0.40),
		parent = info,
		fillLight = BOND_PINK_LIGHT,
		fillMain = BOND_PINK,
		text = "0 / 30 TO LEVEL 2",
		zIndex = 8,
	})
	local xpFillGrad = xpMeter.fill:FindFirstChildOfClass("UIGradient")

	-- === BONUS & RULE LINES ===
	local bonusLabel = SuperheroTheme.text(
		"Bonus",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.255),
		UDim2.fromScale(0.96, 0.046),
		content,
		{ strokeThickness = 1.4, zIndex = 7 }
	)
	SuperheroTheme.text(
		"Rule",
		"AUTO-BONDS YOUR EQUIPPED TEAM ONE AT A TIME — MOVES TO THE NEXT AT MAX BOND",
		COLORS.Muted,
		UDim2.fromScale(0.02, 0.304),
		UDim2.fromScale(0.96, 0.036),
		content,
		{ strokeThickness = 1.1, zIndex = 7 }
	)

	-- === SCROLLABLE MILESTONES LIST (LV 2..10) ===
	local list = Instance.new("ScrollingFrame")
	list.Name = "Milestones"
	list.BackgroundColor3 = COLORS.Track
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0, 0.348)
	list.Size = UDim2.fromScale(1, 0.42)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 6
	list.Parent = content
	SuperheroTheme.corner(list, 4)
	SuperheroTheme.stroke(list, COLORS.Ink, 1.8)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = list

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list

	local rows: { MilestoneRow } = {}
	for idx, milestone in BondConfig.MILESTONES do
		local rowFrame = Instance.new("Frame")
		rowFrame.Name = `Milestone_{milestone.level}`
		rowFrame.LayoutOrder = idx
		rowFrame.BackgroundColor3 = COLORS.PlateBottom
		rowFrame.BackgroundTransparency = 0.08
		rowFrame.BorderSizePixel = 0
		rowFrame.Size = UDim2.new(1, 0, 0, 38)
		rowFrame.ZIndex = 7
		rowFrame.Parent = list
		SuperheroTheme.corner(rowFrame, 3)
		local rowStroke = SuperheroTheme.stroke(rowFrame, COLORS.SteelDeep, 1.5)

		SuperheroTheme.text(
			"Level",
			`LV {milestone.level}`,
			COLORS.GoldLight,
			UDim2.fromScale(0.015, 0.14),
			UDim2.fromScale(0.10, 0.72),
			rowFrame,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
		)

		local statusIcon = SuperheroTheme.icon(
			"Status",
			UiIcons.Lock,
			UDim2.fromScale(0.13, 0.5),
			UDim2.fromScale(0.045, 0.72),
			rowFrame,
			true
		)
		statusIcon.AnchorPoint = Vector2.new(0, 0.5)
		statusIcon.ZIndex = 8

		local rewardLabel = SuperheroTheme.text(
			"Reward",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.195, 0.14),
			UDim2.fromScale(0.79, 0.72),
			rowFrame,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
		)

		table.insert(rows, {
			level = milestone.level,
			frame = rowFrame,
			stroke = rowStroke,
			icon = statusIcon,
			rewardLabel = rewardLabel,
		})
	end

	-- === BOTTOM COSMETIC TOGGLES (TITLE & BORDER) ===
	local titleButton = SuperheroTheme.arcadeButton({
		name = "TitleToggle",
		text = "TITLE: BOND LEVEL 5",
		position = UDim2.fromScale(0, 0.782),
		size = UDim2.fromScale(0.488, 0.112),
		parent = content,
		palette = PAL_DISABLED,
		zIndex = 7,
	})
	local borderButton = SuperheroTheme.arcadeButton({
		name = "BorderToggle",
		text = "BORDER: BOND LEVEL 7",
		position = UDim2.fromScale(0.512, 0.782),
		size = UDim2.fromScale(0.488, 0.112),
		parent = content,
		palette = PAL_DISABLED,
		zIndex = 7,
	})

	-- === FOOTER FEEDBACK & EQUIPPED SUMMARY ===
	local feedbackLabel = SuperheroTheme.text(
		"Feedback",
		"",
		BOND_PINK_LIGHT,
		UDim2.fromScale(0.02, 0.900),
		UDim2.fromScale(0.96, 0.036),
		content,
		{ strokeThickness = 1.5, zIndex = 7 }
	)
	feedbackLabel.Visible = false

	local equippedSummary = SuperheroTheme.text(
		"Equipped",
		"YOUR TITLE NOW: NONE     •     BORDER: NONE",
		COLORS.OffWhite,
		UDim2.fromScale(0.02, 0.938),
		UDim2.fromScale(0.96, 0.032),
		content,
		{ strokeThickness = 1.2, zIndex = 7 }
	)
	SuperheroTheme.text(
		"SubNote",
		"BOTH SHOW ON YOUR PLAYER LEVEL BAR & PROFILE",
		COLORS.Muted,
		UDim2.fromScale(0.02, 0.970),
		UDim2.fromScale(0.96, 0.028),
		content,
		{ strokeThickness = 1.0, zIndex = 7 }
	)

	local popup: BondModal = {
		modal = modal,
		callbacks = callbacks,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		stageGlow = stageGlow,
		portrait = portrait,
		nameLabel = nameLabel,
		bondLevelLabel = bondLevelLabel,
		bondActionButton = bondActionButton,
		xpMeter = xpMeter,
		xpFillGrad = xpFillGrad,
		bonusLabel = bonusLabel,
		rows = rows,
		titleButton = titleButton,
		borderButton = borderButton,
		feedbackLabel = feedbackLabel,
		equippedSummary = equippedSummary,
		heroId = nil,
		view = nil,
		activeTeam = nil,
		canPickBond = false,
		canToggleTitle = false,
		canToggleBorder = false,
		feedbackVersion = 0,
	}

	bondActionButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		if heroId and popup.canPickBond then
			local def = HeroDefinitions[heroId]
			local name = if def then string.upper(def.name) else "HERO"
			SoundPlayer.play("prog_bond_select")
			setFeedback(popup, `YOUR BOND NOW GROWS WITH {name}!`, BOND_PINK_LIGHT)
			callbacks.onSetBondHero(heroId)
		else
			SoundPlayer.play("ui_error")
		end
	end)
	titleButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		if heroId and popup.canToggleTitle then
			SoundPlayer.play("prog_bond_select", { pitch = 1.08 })
			callbacks.onToggleTitle(heroId)
		else
			SoundPlayer.play("ui_error")
		end
	end)
	borderButton.root.Activated:Connect(function()
		local heroId = popup.heroId
		if heroId and popup.canToggleBorder then
			SoundPlayer.play("prog_bond_select", { pitch = 1.12 })
			callbacks.onToggleBorder(heroId)
		else
			SoundPlayer.play("ui_error")
		end
	end)

	local function closePopup()
		BondModal.close(popup)
	end
	modal.closeButton.root.Activated:Connect(closePopup)
	modal.shade.Activated:Connect(closePopup)

	return popup
end

function BondModal.open(popup: BondModal, heroId: string, view: PlayerView, activeTeam: { string }?)
	popup.heroId = heroId
	popup.view = view
	popup.activeTeam = activeTeam
	popup.feedbackLabel.Visible = false
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function BondModal.close(popup: BondModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
	popup.heroId = nil
end

function BondModal.isOpen(popup: BondModal): boolean
	return popup.modal.shade.Visible
end

function BondModal.setData(popup: BondModal, view: PlayerView, activeTeam: { string }?)
	popup.view = view
	popup.activeTeam = activeTeam
	if popup.modal.shade.Visible and popup.heroId then
		refresh(popup)
	end
end

return BondModal
