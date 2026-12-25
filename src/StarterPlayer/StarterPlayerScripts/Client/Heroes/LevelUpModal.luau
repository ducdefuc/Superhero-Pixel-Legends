--!strict
-- The LEVEL UP sub-screen, popped up over HEROES (or Hero Details) when pressing LEVEL UP.
-- Shows the hero's live level progression, next-level stat gains, XP meter, all three XP scrolls
-- (Small / Medium / Large) with USE 1 and USE 10 buttons, and the level-cap / drop-source disclaimer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

-- Above HEROES, HeroDetailView (20), OriginRing (30), and TeamSwap (40).
local MODAL_Z = 45
local STAR_WIDTH = 0.14
local POP_TIME = 0.95

local DISCLAIMER =
	"SCROLLS ONLY GO UP TO THE LEVEL CAP: NONE IS WASTED. GET THEM FROM STORY MODE, BOSS WAVES, BOSS RUSH AND RAIDS"

type ScrollMeta = {
	kind: HeroStats.ScrollKind,
	title: string,
	rarity: string,
}

local SCROLL_META: { ScrollMeta } = {
	{ kind = "small", title = "SMALL SCROLL", rarity = "Rare" },
	{ kind = "medium", title = "MEDIUM SCROLL", rarity = "Epic" },
	{ kind = "large", title = "LARGE SCROLL", rarity = "Legendary" },
}

local USE_ONE_PALETTE: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(74, 224, 136),
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Emerald,
}
local USE_TEN_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}
local DISABLED_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

type ScrollRow = {
	kind: HeroStats.ScrollKind,
	ownedLabel: TextLabel,
	useOne: ArcadeButton,
	useTen: ArcadeButton,
	canOne: boolean,
	canTen: boolean,
}

export type Callbacks = {
	onUseScroll: (heroId: string, kind: string, count: number) -> (),
}

export type LevelUpModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	stageGlow: Frame,
	portrait: ImageLabel,
	stars: { ImageLabel },
	roleIcon: ImageLabel,
	nameLabel: TextLabel,
	rarityBadge: SuperheroTheme.RarityBadge,
	levelLabel: TextLabel,
	statPreview: TextLabel,
	xpMeter: SuperheroTheme.Meter,
	needLabel: TextLabel,
	rows: { ScrollRow },
	heroId: string?,
	view: PlayerView?,
}

local LevelUpModal = {}

local function popFeedback(portrait: ImageLabel, text: string, color: Color3)
	local pop = SuperheroTheme.text(
		"PopUp",
		text,
		color,
		UDim2.fromScale(0.5, 0.72),
		UDim2.fromScale(1.1, 0.24),
		portrait,
		{ strokeThickness = 2.2, zIndex = 16 }
	)
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = pop
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(pop, TweenInfo.new(POP_TIME, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.16),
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

local function refresh(popup: LevelUpModal)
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

	local art = HeroArt.of(heroId, hero.ascended, hero.skin)
	popup.portrait.Image = if art then art.card.image else ""
	SuperheroTheme.styleRarityRim(popup.rimGradient, def.rarity)
	SuperheroTheme.styleRarityPlate(popup.plateGradient, def.rarity)
	SuperheroTheme.styleRarityGlow(popup.stageGlow, def.rarity, true)
	MenuKit.showStars(popup.stars, def.rarity, STAR_WIDTH)

	popup.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Tank
	popup.nameLabel.Text = string.upper(HeroStats.displayName(heroId, hero.ascended))
	SuperheroTheme.setRarityBadge(popup.rarityBadge, def.rarity)

	local level = hero.level
	local maxed = level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(level)
	local xp = hero.xp
	local gear = EmblemStats.heroBonus(view.gear, view.emblems, heroId, hero.bondLevel, hero.skin)
	local curStats = HeroStats.stats(heroId, level, hero.grade, gear, hero.ascended)

	if maxed then
		popup.levelLabel.Text = `LV {level} / {HeroStats.MAX_LEVEL}  •  MAX`
		popup.levelLabel.TextColor3 = COLORS.GoldLight
		popup.statPreview.Text =
			`HP {SuperheroTheme.withCommas(curStats.maxHp)}  •  ATK {SuperheroTheme.withCommas(curStats.attack)}`
		popup.statPreview.TextColor3 = COLORS.GoldLight
		popup.xpMeter.setValue(1, 0.2)
		if popup.xpMeter.label then
			popup.xpMeter.label.Text = "MAX LEVEL"
		end
		popup.needLabel.Text = "MAXIMUM LEVEL REACHED"
		popup.needLabel.TextColor3 = COLORS.GoldLight
	else
		local nextStats = HeroStats.stats(heroId, level + 1, hero.grade, gear, hero.ascended)
		local hpGain = math.max(nextStats.maxHp - curStats.maxHp, 0)
		local atkGain = math.max(nextStats.attack - curStats.attack, 0)
		local needed = math.max(toNext - xp, 0)
		popup.levelLabel.Text = `LV {level} / {HeroStats.MAX_LEVEL} → LV {level + 1}`
		popup.levelLabel.TextColor3 = COLORS.GoldLight
		popup.statPreview.Text =
			`HP {SuperheroTheme.withCommas(curStats.maxHp)} (+{SuperheroTheme.withCommas(hpGain)})  •  ATK {SuperheroTheme.withCommas(
				curStats.attack
			)} (+{SuperheroTheme.withCommas(atkGain)})`
		popup.statPreview.TextColor3 = COLORS.EmeraldLight
		popup.xpMeter.setValue(xp / math.max(toNext, 1), 0.2)
		if popup.xpMeter.label then
			popup.xpMeter.label.Text = `{SuperheroTheme.withCommas(xp)} / {SuperheroTheme.withCommas(toNext)} XP`
		end
		popup.needLabel.Text = `NEEDS {SuperheroTheme.withCommas(needed)} XP TO REACH LV {level + 1}`
		popup.needLabel.TextColor3 = COLORS.OffWhite
	end

	local scrolls = view.scrolls :: any
	for _, row in popup.rows do
		local qty = scrolls[row.kind] or 0
		row.ownedLabel.Text = `OWNED: {SuperheroTheme.withCommas(qty)}`
		row.ownedLabel.TextColor3 = if qty > 0 then COLORS.White else COLORS.Muted

		row.canOne = not maxed and qty >= 1
		row.canTen = not maxed and qty >= 10
		row.useOne.setPalette(if row.canOne then USE_ONE_PALETTE else DISABLED_PALETTE)
		row.useTen.setPalette(if row.canTen then USE_TEN_PALETTE else DISABLED_PALETTE)
	end
end

function LevelUpModal.create(parent: Frame, callbacks: Callbacks): LevelUpModal
	local modal = SuperheroTheme.modal({
		name = "LevelUpModal",
		title = "LEVEL UP",
		parent = parent,
		size = UDim2.fromScale(0.70, 0.80),
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	-- === TOP HERO LEVEL PROGRESSION & XP CARD ===
	local heroBox = Instance.new("Frame")
	heroBox.Name = "HeroProgression"
	heroBox.BackgroundColor3 = COLORS.Inset
	heroBox.BackgroundTransparency = 0.20
	heroBox.BorderSizePixel = 0
	heroBox.Position = UDim2.fromScale(0, 0.005)
	heroBox.Size = UDim2.fromScale(1, 0.335)
	heroBox.ZIndex = 6
	heroBox.Parent = content
	SuperheroTheme.corner(heroBox, 4)
	SuperheroTheme.stroke(heroBox, COLORS.Steel, 1.8)

	-- Left Rarity-Framed Portrait Stage
	local portraitRim = Instance.new("Frame")
	portraitRim.Name = "PortraitRim"
	portraitRim.BackgroundColor3 = COLORS.White
	portraitRim.BorderSizePixel = 0
	portraitRim.Position = UDim2.fromScale(0.018, 0.07)
	portraitRim.Size = UDim2.fromScale(0.20, 0.86)
	portraitRim.ZIndex = 7
	portraitRim.Parent = heroBox
	SuperheroTheme.corner(portraitRim, 4)
	local rimGradient = SuperheroTheme.gradient(portraitRim, COLORS.SteelLight, COLORS.SteelDeep, 90)
	SuperheroTheme.stroke(portraitRim, COLORS.Ink, 2)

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
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.88, 0.74), plate, false)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 9

	local starsRow = Instance.new("Frame")
	starsRow.Name = "Stars"
	starsRow.BackgroundTransparency = 1
	starsRow.Position = UDim2.fromScale(0.05, 0.81)
	starsRow.Size = UDim2.fromScale(0.90, 0.16)
	starsRow.ZIndex = 10
	starsRow.Parent = plate
	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
	starsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starsLayout.Padding = UDim.new(0, 1)
	starsLayout.Parent = starsRow

	local stars: { ImageLabel } = {}
	for idx = 1, HeroStats.MAX_STARS do
		local star = SuperheroTheme.icon(
			`Star{idx}`,
			UiIcons.Star,
			UDim2.new(),
			UDim2.fromScale(STAR_WIDTH, 0.95),
			starsRow,
			true
		)
		star.Visible = false
		star.ZIndex = 10
		table.insert(stars, star)
	end

	-- Right Progression Block: Name + Rarity, Level + Stat Gains, XP Meter, Needed XP
	local infoCol = Instance.new("Frame")
	infoCol.Name = "Info"
	infoCol.BackgroundTransparency = 1
	infoCol.Position = UDim2.fromScale(0.24, 0.06)
	infoCol.Size = UDim2.fromScale(0.74, 0.88)
	infoCol.ZIndex = 7
	infoCol.Parent = heroBox

	local roleIcon = SuperheroTheme.icon(
		"Role",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0, 0.11),
		UDim2.fromScale(0.065, 0.21),
		infoCol,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 8

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.068, 0.0),
		UDim2.fromScale(0.62, 0.22),
		infoCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 8 }
	)

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "Rarity",
		position = UDim2.fromScale(0.72, 0.01),
		size = UDim2.fromScale(0.28, 0.21),
		parent = infoCol,
		cornerPixels = 3,
		strokeThickness = 1.6,
		textStrokeThickness = 1.6,
		zIndex = 8,
	})

	local levelLabel = SuperheroTheme.text(
		"Level",
		"LV 1 / 100",
		COLORS.GoldLight,
		UDim2.fromScale(0, 0.27),
		UDim2.fromScale(0.39, 0.19),
		infoCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
	)

	local statPreview = SuperheroTheme.text(
		"Stats",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.41, 0.29),
		UDim2.fromScale(0.59, 0.16),
		infoCol,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 8 }
	)

	local xpMeter = SuperheroTheme.meter({
		name = "XpMeter",
		position = UDim2.fromScale(0, 0.51),
		size = UDim2.fromScale(1, 0.24),
		parent = infoCol,
		fillLight = COLORS.EmeraldLight,
		fillMain = COLORS.Emerald,
		text = "0 / 100 XP",
		zIndex = 8,
	})

	local needLabel = SuperheroTheme.text(
		"NeedXp",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0, 0.79),
		UDim2.fromScale(1, 0.17),
		infoCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 8 }
	)

	-- === MIDDLE SECTION: 3 SCROLL ROWS (SMALL / MEDIUM / LARGE) WITH USE 1 & USE 10 ===
	local rows: { ScrollRow } = {}
	local popup: LevelUpModal

	local rowTop = 0.36
	local rowH = 0.148
	local rowGap = 0.014
	for idx, meta in SCROLL_META do
		local rarityColor = COLORS.Rarity[meta.rarity] or COLORS.Steel
		local y = rowTop + (idx - 1) * (rowH + rowGap)

		local card = Instance.new("Frame")
		card.Name = `ScrollRow_{meta.kind}`
		card.BackgroundColor3 = COLORS.PlateBottom
		card.BackgroundTransparency = 0.08
		card.BorderSizePixel = 0
		card.Position = UDim2.fromScale(0, y)
		card.Size = UDim2.fromScale(1, rowH)
		card.ZIndex = 6
		card.Parent = content
		SuperheroTheme.corner(card, 4)
		SuperheroTheme.stroke(card, rarityColor:Lerp(COLORS.Steel, 0.35), 1.6)

		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.BackgroundColor3 = rarityColor
		accent.BorderSizePixel = 0
		accent.Size = UDim2.new(0, 4, 1, 0)
		accent.ZIndex = 7
		accent.Parent = card

		local iconSlot = Instance.new("Frame")
		iconSlot.Name = "IconSlot"
		iconSlot.AnchorPoint = Vector2.new(0, 0.5)
		iconSlot.Position = UDim2.fromScale(0.022, 0.5)
		iconSlot.Size = UDim2.fromScale(0.11, 0.80)
		iconSlot.BackgroundColor3 = rarityColor:Lerp(COLORS.Inset, 0.72)
		iconSlot.BorderSizePixel = 0
		iconSlot.ZIndex = 7
		iconSlot.Parent = card
		SuperheroTheme.corner(iconSlot, 3)
		SuperheroTheme.stroke(iconSlot, rarityColor, 1.5)
		local slotAspect = Instance.new("UIAspectRatioConstraint")
		slotAspect.AspectRatio = 1
		slotAspect.Parent = iconSlot

		local icon = SuperheroTheme.icon(
			"ScrollIcon",
			UiIcons.Scrolls[meta.kind] or "",
			UDim2.fromScale(0.5, 0.5),
			UDim2.fromScale(0.86, 0.86),
			iconSlot,
			true
		)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.ZIndex = 8

		SuperheroTheme.text(
			"Title",
			meta.title,
			COLORS.White,
			UDim2.fromScale(0.135, 0.12),
			UDim2.fromScale(0.32, 0.38),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
		)

		local xpAmount = HeroStats.SCROLL_XP[meta.kind] or 0
		SuperheroTheme.text(
			"XpTag",
			`+{SuperheroTheme.withCommas(xpAmount)} XP`,
			rarityColor:Lerp(COLORS.White, 0.25),
			UDim2.fromScale(0.135, 0.52),
			UDim2.fromScale(0.21, 0.34),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
		)

		local ownedLabel = SuperheroTheme.text(
			"Owned",
			"OWNED: 0",
			COLORS.White,
			UDim2.fromScale(0.365, 0.52),
			UDim2.fromScale(0.21, 0.34),
			card,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
		)

		local useOne = SuperheroTheme.arcadeButton({
			name = `Use1_{meta.kind}`,
			text = "USE 1",
			position = UDim2.fromScale(0.59, 0.14),
			size = UDim2.fromScale(0.185, 0.72),
			parent = card,
			palette = USE_ONE_PALETTE,
			zIndex = 7,
		})

		local useTen = SuperheroTheme.arcadeButton({
			name = `Use10_{meta.kind}`,
			text = "USE 10",
			position = UDim2.fromScale(0.795, 0.14),
			size = UDim2.fromScale(0.185, 0.72),
			parent = card,
			palette = USE_TEN_PALETTE,
			zIndex = 7,
		})

		local row: ScrollRow = {
			kind = meta.kind,
			ownedLabel = ownedLabel,
			useOne = useOne,
			useTen = useTen,
			canOne = false,
			canTen = false,
		}
		table.insert(rows, row)

		useOne.root.Activated:Connect(function()
			if popup.heroId and row.canOne then
				callbacks.onUseScroll(popup.heroId, row.kind, 1)
			else
				SoundPlayer.play("ui_error")
			end
		end)
		useTen.root.Activated:Connect(function()
			if popup.heroId and row.canTen then
				callbacks.onUseScroll(popup.heroId, row.kind, 10)
			else
				SoundPlayer.play("ui_error")
			end
		end)
	end

	-- === BOTTOM DISCLAIMER BANNER ===
	local disclaimerBox = Instance.new("Frame")
	disclaimerBox.Name = "Disclaimer"
	disclaimerBox.BackgroundColor3 = COLORS.Track
	disclaimerBox.BackgroundTransparency = 0.12
	disclaimerBox.BorderSizePixel = 0
	disclaimerBox.Position = UDim2.fromScale(0, 0.858)
	disclaimerBox.Size = UDim2.fromScale(1, 0.135)
	disclaimerBox.ZIndex = 6
	disclaimerBox.Parent = content
	SuperheroTheme.corner(disclaimerBox, 4)
	SuperheroTheme.stroke(disclaimerBox, COLORS.GoldDeep, 1.5)

	local disclaimerText = SuperheroTheme.text(
		"Text",
		DISCLAIMER,
		COLORS.GoldLight,
		UDim2.fromScale(0.03, 0.12),
		UDim2.fromScale(0.94, 0.76),
		disclaimerBox,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 7 }
	)
	disclaimerText.TextWrapped = true

	popup = {
		modal = modal,
		callbacks = callbacks,
		rimGradient = rimGradient,
		plateGradient = plateGradient,
		stageGlow = stageGlow,
		portrait = portrait,
		stars = stars,
		roleIcon = roleIcon,
		nameLabel = nameLabel,
		rarityBadge = rarityBadge,
		levelLabel = levelLabel,
		statPreview = statPreview,
		xpMeter = xpMeter,
		needLabel = needLabel,
		rows = rows,
		heroId = nil,
		view = nil,
	}

	local function closePopup()
		LevelUpModal.close(popup)
	end
	modal.closeButton.root.Activated:Connect(closePopup)
	modal.shade.Activated:Connect(closePopup)

	return popup
end

function LevelUpModal.open(popup: LevelUpModal, heroId: string, view: PlayerView)
	popup.heroId = heroId
	popup.view = view
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function LevelUpModal.close(popup: LevelUpModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
	popup.heroId = nil
end

function LevelUpModal.isOpen(popup: LevelUpModal): boolean
	return popup.modal.shade.Visible
end

function LevelUpModal.setData(popup: LevelUpModal, view: PlayerView)
	local before = popup.view
	popup.view = view
	if not popup.modal.shade.Visible or popup.heroId == nil then
		return
	end
	local heroId = popup.heroId
	if before then
		local was = before.heroes[heroId]
		local now = view.heroes[heroId]
		if was and now then
			if now.level > was.level then
				local gain = now.level - was.level
				SoundPlayer.play("prog_level_up")
				popFeedback(popup.portrait, if gain > 1 then `+{gain} LEVELS!` else "LEVEL UP!", COLORS.GoldLight)
			elseif now.xp > was.xp then
				SoundPlayer.play("prog_scroll_use")
				popFeedback(popup.portrait, `+{SuperheroTheme.withCommas(now.xp - was.xp)} XP`, COLORS.EmeraldLight)
			end
		end
	end
	refresh(popup)
end

return LevelUpModal
