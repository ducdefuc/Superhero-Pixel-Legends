--!strict
-- Comic-Tech Arcade Hero Details Inspector opened by clicking any hero in the Recruit Vault
-- (LIMITED's heroes, STANDARD's featured hero or its NEXT UP, or any row of SHOW ODDS), from an event boss's
-- screen, and from the HERO PASS, where a hero can be looked at in a skin too: its art, name, color and strength.
-- Lets players inspect full stats (Lv.1 or Lv.100 Max), Base vs Ascended form & ultimate/passive
-- abilities, rarity/role/origin, and live pull chance without leaving the Recruit Vault.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local AbilitySwitch = require(script.Parent.Parent.Heroes.AbilitySwitch)
local TeamUpModal = require(script.Parent.Parent.Heroes.TeamUpModal)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterSprite = SpriteSheets.FighterSprite

local COLORS = SuperheroTheme.COLORS
local IDLE_FRAME_SECONDS = 0.40
local STAR_WIDTH = 0.145

local ORIGIN_BACKGROUNDS: { [string]: string } = {
	Cosmic = "BossRush",
	Mystic = "RaidDrDemiseMap",
	Tech = "RaidMadRobotMap",
	Science = "OscorpLab",
	Mutant = "HydraLab",
	Skill = "Chinatown",
}

local PAL_ACTIVE = SuperheroTheme.BUTTONS.Gold

local PAL_ASCEND = SuperheroTheme.BUTTONS.Purple

local PAL_INACTIVE = SuperheroTheme.BUTTONS.Slate

local PAL_CLOSE = SuperheroTheme.BUTTONS.Red

export type HeroPreviewModal = {
	shade: TextButton,
	scale: UIScale,
	arenaBg: ImageLabel,
	slab: Frame,
	rimImage: ImageLabel,
	heroImage: ImageLabel,
	oddsPill: Frame,
	oddsText: TextLabel,
	formRow: Frame,
	baseBtn: SuperheroTheme.ArcadeButton,
	ascendBtn: SuperheroTheme.ArcadeButton,
	heroName: TextLabel,
	stars: { ImageLabel },
	rarityBadge: Frame,
	rarityStroke: UIStroke,
	stageTrim: ImageLabel,
	rarityText: TextLabel,
	roleIcon: ImageLabel,
	roleText: TextLabel,
	originIcon: ImageLabel,
	originText: TextLabel,
	lv1Btn: SuperheroTheme.ArcadeButton,
	lvMaxBtn: SuperheroTheme.ArcadeButton,
	powerValue: TextLabel,
	hpValue: TextLabel,
	atkValue: TextLabel,
	spdValue: TextLabel,
	critValue: TextLabel,
	ability: AbilitySwitch.Switch,
	heroId: string?,
	-- One of the hero's skins, to show him in it.
	skin: string?,
	ascended: boolean,
	previewMax: boolean,
	oddsLabel: string?,
	artId: string?,
	lastFrame: number,
	animConn: RBXScriptConnection?,
	animStart: number,
}

local HeroPreviewModal = {}

local function frameRect(art: FighterSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new((index % art.columns) * cell.X, (index // art.columns) * cell.Y)
end

local function applyFrame(modal: HeroPreviewModal, idleIndex: number)
	local artId = modal.artId
	if artId == nil then
		modal.heroImage.Image = ""
		modal.rimImage.Image = ""
		return
	end
	local art = SpriteSheets.heroes[artId]
	if art == nil or #art.idle == 0 then
		if modal.lastFrame ~= -1 then
			modal.lastFrame = -1
			modal.heroImage.ImageRectOffset = Vector2.zero
			modal.heroImage.ImageRectSize = Vector2.zero
			modal.rimImage.ImageRectOffset = Vector2.zero
			modal.rimImage.ImageRectSize = Vector2.zero
			MenuKit.showArt(modal.heroImage, artId, true, true)
			MenuKit.showArt(modal.rimImage, artId, true, true)
		end
		return
	end
	local frame = art.idle[((idleIndex - 1) % #art.idle) + 1]
	if modal.lastFrame == frame then
		return
	end
	modal.lastFrame = frame
	local img, offset = frameRect(art, frame)
	local cell = art.cellSize
	modal.heroImage.Image = img
	modal.heroImage.ImageRectOffset = offset
	modal.heroImage.ImageRectSize = cell
	modal.heroImage.ImageColor3 = COLORS.White
	modal.rimImage.Image = img
	modal.rimImage.ImageRectOffset = offset
	modal.rimImage.ImageRectSize = cell
end

local function stopAnim(modal: HeroPreviewModal)
	if modal.animConn then
		modal.animConn:Disconnect()
		modal.animConn = nil
	end
end

local function startAnim(modal: HeroPreviewModal)
	stopAnim(modal)
	modal.animStart = os.clock()
	modal.animConn = RunService.RenderStepped:Connect(function()
		if not modal.shade.Visible then
			stopAnim(modal)
			return
		end
		local elapsed = os.clock() - modal.animStart
		local idleIdx = math.floor(elapsed / IDLE_FRAME_SECONDS) + 1
		applyFrame(modal, idleIdx)
		local dy = math.sin(elapsed * 2.5) * 0.010
		modal.heroImage.Position = UDim2.fromScale(0.50, 0.48 + dy)
		modal.rimImage.Position = UDim2.fromScale(0.50, 0.48 + dy)
	end)
end

local function refresh(modal: HeroPreviewModal)
	local heroId = modal.heroId
	if heroId == nil then
		return
	end
	local def = HeroDefinitions[heroId]
	if def == nil then
		return
	end

	local canAscend = HeroStats.canAscend(heroId)
	if not canAscend then
		modal.ascended = false
	end
	modal.formRow.Visible = canAscend
	modal.baseBtn.setPalette(if not modal.ascended then PAL_ACTIVE else PAL_INACTIVE)
	modal.ascendBtn.setPalette(if modal.ascended then PAL_ASCEND else PAL_INACTIVE)

	modal.lv1Btn.setPalette(if not modal.previewMax then PAL_ACTIVE else PAL_INACTIVE)
	modal.lvMaxBtn.setPalette(if modal.previewMax then PAL_ACTIVE else PAL_INACTIVE)

	local bgName = ORIGIN_BACKGROUNDS[def.origin] or "BossRush"
	local bgArt = SpriteSheets.backgrounds[bgName]
	modal.arenaBg.Image = if bgArt then bgArt.image else UiIcons.SummonBannerBg

	local skin = Skins.valid(heroId, modal.skin)
	local accent = Skins.color(heroId, skin) or COLORS.Gold
	modal.slab.BackgroundColor3 = accent
	modal.rimImage.ImageColor3 = if modal.ascended then COLORS.PurpleLight else accent:Lerp(COLORS.White, 0.35)

	modal.artId = HeroArt.id(heroId, modal.ascended, skin)
	modal.lastFrame = 0
	applyFrame(modal, 1)

	modal.heroName.Text =
		string.upper(if skin then SkinDefinitions[skin].name else HeroStats.displayName(heroId, modal.ascended))
	MenuKit.showStars(modal.stars, def.look, STAR_WIDTH)

	local rarityColor = COLORS.Rarity[def.look] or COLORS.Gold
	modal.rarityText.Text = string.upper(def.look)
	modal.rarityText.TextColor3 = rarityColor:Lerp(COLORS.White, 0.25)
	SuperheroTheme.rarityStroke(modal.rarityStroke, def.look)
	SuperheroTheme.rarityTrim(modal.stageTrim, def.look)

	modal.roleIcon.Image = UiIcons.Roles[def.role] or UiIcons.Roles.Fighter
	modal.roleText.Text = string.upper(def.role)
	modal.originIcon.Image = UiIcons.Origins[def.origin] or UiIcons.Origins.Cosmic
	modal.originText.Text = string.upper(def.origin)

	if modal.oddsLabel and modal.oddsLabel ~= "" then
		modal.oddsPill.Visible = true
		modal.oddsText.Text = modal.oddsLabel
	else
		modal.oddsPill.Visible = false
	end

	local level = if modal.previewMax then HeroStats.MAX_LEVEL else 1
	local bonus = HeroStats.addBonuses({ skin = Skins.bonus(heroId, skin) })
	local sheet = HeroStats.sheet(heroId, level, 0, bonus, modal.ascended)
	local power = HeroStats.power(heroId, level, 0, bonus, modal.ascended)
	modal.powerValue.Text = SuperheroTheme.withCommas(power)
	modal.hpValue.Text = SuperheroTheme.withCommas(sheet.maxHp)
	modal.atkValue.Text = SuperheroTheme.withCommas(math.round(sheet.attack))
	modal.spdValue.Text = string.format("%.2f/S", sheet.speed.value)
	modal.critValue.Text = string.format("%d%%", math.round(sheet.critChance.value * 100))

	AbilitySwitch.show(modal.ability, heroId, modal.ascended)
end

local function makeStatTile(
	name: string,
	label: string,
	iconId: string,
	accent: Color3,
	pos: UDim2,
	size: UDim2,
	parent: Frame,
	z: number
): TextLabel
	local tile = Instance.new("Frame")
	tile.Name = name
	tile.Position = pos
	tile.Size = size
	tile.BackgroundColor3 = COLORS.Inset
	tile.BackgroundTransparency = 0.14
	tile.BorderSizePixel = 0
	tile.ZIndex = z
	tile.Parent = parent
	SuperheroTheme.corner(tile, 3)
	SuperheroTheme.stroke(tile, accent:Lerp(COLORS.SteelDeep, 0.45), 1.4)

	local bar = Instance.new("Frame")
	bar.Name = "Accent"
	bar.Size = UDim2.new(0, 3, 1, 0)
	bar.BackgroundColor3 = accent
	bar.BorderSizePixel = 0
	bar.ZIndex = z + 1
	bar.Parent = tile

	local ic = SuperheroTheme.icon("Icon", iconId, UDim2.fromScale(0.06, 0.5), UDim2.fromScale(0.20, 0.68), tile, true)
	ic.AnchorPoint = Vector2.new(0, 0.5)
	ic.ZIndex = z + 1

	SuperheroTheme.text(
		"Label",
		label,
		COLORS.Muted,
		UDim2.fromScale(0.27, 0.08),
		UDim2.fromScale(0.68, 0.34),
		tile,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = z + 1 }
	)

	return SuperheroTheme.text(
		"Value",
		"0",
		COLORS.White,
		UDim2.fromScale(0.27, 0.42),
		UDim2.fromScale(0.68, 0.52),
		tile,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = z + 1 }
	)
end

function HeroPreviewModal.create(parent: Frame): HeroPreviewModal
	local shade = Instance.new("TextButton")
	shade.Name = "HeroPreviewShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.30
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.Visible = false
	shade.ZIndex = 24
	shade.Parent = parent

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	stage.ZIndex = 25
	stage.Parent = shade

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.76, 0.72)
	holder.Active = true
	holder.ZIndex = 25
	holder.Parent = stage

	local scale = Instance.new("UIScale")
	scale.Parent = holder

	-- Catches taps on the window's empty spots, which would otherwise fall through to the shade
	-- behind it and close the window (frames don't stop taps; only buttons do).
	local catcher = Instance.new("TextButton")
	catcher.Name = "TapCatcher"
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.BackgroundTransparency = 1
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 24
	catcher.Parent = holder

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = holder,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(22, 30, 62),
		bodyBottom = Color3.fromRGB(11, 16, 36),
		rimPixels = 4,
		rivets = true,
		zIndex = 25,
	})
	local body = panel.body

	local closeBtn = SuperheroTheme.arcadeButton({
		name = "Close",
		text = "X",
		position = UDim2.fromScale(1.015, -0.025),
		size = UDim2.fromScale(0.068, 0.115),
		anchor = Vector2.new(1, 0),
		parent = holder,
		palette = PAL_CLOSE,
		zIndex = 34,
	})

	-- LEFT STAGE: Painted origin arena + diagonal spotlight + giant animated hero + Base/Ascended switch
	local heroStage = Instance.new("Frame")
	heroStage.Name = "HeroStage"
	heroStage.Position = UDim2.fromScale(0.020, 0.032)
	heroStage.Size = UDim2.fromScale(0.415, 0.936)
	heroStage.BackgroundColor3 = COLORS.Ink
	heroStage.BorderSizePixel = 0
	heroStage.ClipsDescendants = true
	heroStage.ZIndex = 26
	heroStage.Parent = body
	SuperheroTheme.corner(heroStage, 4)
	SuperheroTheme.stroke(heroStage, COLORS.Gold, 2.0)

	-- The hero cards' metal trim, in the hero's rarity, outside the stage so its clipping keeps
	-- the whole edge.
	local stageFrame = Instance.new("Frame")
	stageFrame.Name = "HeroStageFrame"
	stageFrame.BackgroundTransparency = 1
	stageFrame.Position = heroStage.Position
	stageFrame.Size = heroStage.Size
	stageFrame.ZIndex = 30
	stageFrame.Parent = body
	local stageTrim = SuperheroTheme.cardBevel(stageFrame, UiIcons.Slices.Raid.Steel, 30, 0.55)

	local arenaBg = Instance.new("ImageLabel")
	arenaBg.Name = "ArenaBg"
	arenaBg.Size = UDim2.fromScale(1, 1)
	arenaBg.BackgroundTransparency = 1
	arenaBg.Image = SpriteSheets.backgrounds.BossRush.image
	arenaBg.ImageColor3 = Color3.fromRGB(185, 195, 225)
	arenaBg.ResampleMode = Enum.ResamplerMode.Pixelated
	arenaBg.ScaleType = Enum.ScaleType.Crop
	arenaBg.ZIndex = 26
	arenaBg.Parent = heroStage

	local scrim = Instance.new("Frame")
	scrim.Name = "Scrim"
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundColor3 = COLORS.Ink
	scrim.BorderSizePixel = 0
	scrim.ZIndex = 27
	scrim.Parent = heroStage
	local scrimGrad = Instance.new("UIGradient")
	scrimGrad.Rotation = 90
	scrimGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.45, 0.62),
		NumberSequenceKeypoint.new(0.82, 0.28),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	scrimGrad.Parent = scrim

	local slab = Instance.new("Frame")
	slab.Name = "SpotlightSlab"
	slab.AnchorPoint = Vector2.new(0.5, 0.5)
	slab.Position = UDim2.fromScale(0.50, 0.50)
	slab.Size = UDim2.fromScale(0.46, 1.35)
	slab.Rotation = 12
	slab.BackgroundColor3 = COLORS.Gold
	slab.BackgroundTransparency = 0.72
	slab.BorderSizePixel = 0
	slab.ZIndex = 27
	slab.Parent = heroStage

	local rimImage = Instance.new("ImageLabel")
	rimImage.Name = "RimGlow"
	rimImage.AnchorPoint = Vector2.new(0.5, 0.5)
	rimImage.Position = UDim2.fromScale(0.50, 0.48)
	rimImage.Size = UDim2.fromScale(0.84, 0.76)
	rimImage.BackgroundTransparency = 1
	rimImage.ImageColor3 = COLORS.GoldLight
	rimImage.ImageTransparency = 0.48
	rimImage.ResampleMode = Enum.ResamplerMode.Pixelated
	rimImage.ScaleType = Enum.ScaleType.Fit
	rimImage.ZIndex = 28
	rimImage.Parent = heroStage

	local heroImage = Instance.new("ImageLabel")
	heroImage.Name = "HeroArt"
	heroImage.AnchorPoint = Vector2.new(0.5, 0.5)
	heroImage.Position = UDim2.fromScale(0.50, 0.48)
	heroImage.Size = UDim2.fromScale(0.78, 0.70)
	heroImage.BackgroundTransparency = 1
	heroImage.ResampleMode = Enum.ResamplerMode.Pixelated
	heroImage.ScaleType = Enum.ScaleType.Fit
	heroImage.ZIndex = 29
	heroImage.Parent = heroStage

	local oddsPill = Instance.new("Frame")
	oddsPill.Name = "OddsPill"
	oddsPill.Position = UDim2.fromScale(0.035, 0.032)
	oddsPill.Size = UDim2.fromScale(0.93, 0.088)
	oddsPill.BackgroundColor3 = COLORS.Ink
	oddsPill.BackgroundTransparency = 0.18
	oddsPill.BorderSizePixel = 0
	oddsPill.ZIndex = 30
	oddsPill.Parent = heroStage
	SuperheroTheme.corner(oddsPill, 3)
	SuperheroTheme.stroke(oddsPill, COLORS.Gold, 1.5)

	local oddsText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.92, 0.80),
		oddsPill,
		{ strokeThickness = 1.5, zIndex = 31 }
	)

	local formRow = Instance.new("Frame")
	formRow.Name = "FormRow"
	formRow.Position = UDim2.fromScale(0.04, 0.865)
	formRow.Size = UDim2.fromScale(0.92, 0.105)
	formRow.BackgroundTransparency = 1
	formRow.ZIndex = 30
	formRow.Parent = heroStage

	local baseBtn = SuperheroTheme.arcadeButton({
		name = "BaseForm",
		text = "BASE",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.48, 1),
		parent = formRow,
		palette = PAL_ACTIVE,
		zIndex = 31,
	})

	local ascendBtn = SuperheroTheme.arcadeButton({
		name = "AscendedForm",
		text = "ASCENDED",
		position = UDim2.fromScale(0.52, 0),
		size = UDim2.fromScale(0.48, 1),
		parent = formRow,
		palette = PAL_INACTIVE,
		zIndex = 31,
	})

	-- RIGHT DOSSIER: Name + Stars + Role/Origin + Lv.1/Lv.100 Stats Grid + AbilitySwitch
	local right = Instance.new("Frame")
	right.Name = "Dossier"
	right.Position = UDim2.fromScale(0.452, 0.032)
	right.Size = UDim2.fromScale(0.528, 0.936)
	right.BackgroundTransparency = 1
	right.ZIndex = 26
	right.Parent = body

	local heroName = SuperheroTheme.text(
		"HeroName",
		"HERO",
		COLORS.White,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(0.94, 0.115),
		right,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.6, zIndex = 27 }
	)

	-- Stars + Rarity + Role + Origin row
	local metaRow = Instance.new("Frame")
	metaRow.Name = "MetaRow"
	metaRow.Position = UDim2.fromScale(0, 0.125)
	metaRow.Size = UDim2.fromScale(1, 0.088)
	metaRow.BackgroundTransparency = 1
	metaRow.ZIndex = 27
	metaRow.Parent = right

	local starsBox = Instance.new("Frame")
	starsBox.Name = "Stars"
	starsBox.Position = UDim2.fromScale(0, 0.10)
	starsBox.Size = UDim2.fromScale(0.28, 0.80)
	starsBox.BackgroundTransparency = 1
	starsBox.ZIndex = 27
	starsBox.Parent = metaRow

	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
	starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starsLayout.Padding = UDim.new(0, 1)
	starsLayout.Parent = starsBox

	local stars: { ImageLabel } = {}
	for idx = 1, HeroStats.MAX_STARS do
		local star = SuperheroTheme.icon(
			`Star{idx}`,
			UiIcons.Star,
			UDim2.new(),
			UDim2.fromScale(STAR_WIDTH, 0.90),
			starsBox,
			true
		)
		star.ZIndex = 28
		table.insert(stars, star)
	end

	local rarityBadge = Instance.new("Frame")
	rarityBadge.Name = "RarityBadge"
	rarityBadge.Position = UDim2.fromScale(0.295, 0.10)
	rarityBadge.Size = UDim2.fromScale(0.185, 0.80)
	rarityBadge.BackgroundColor3 = COLORS.Inset
	rarityBadge.BorderSizePixel = 0
	rarityBadge.ZIndex = 27
	rarityBadge.Parent = metaRow
	SuperheroTheme.corner(rarityBadge, 3)
	local rarityStroke = SuperheroTheme.stroke(rarityBadge, COLORS.Gold, 1.5)

	local rarityText = SuperheroTheme.text(
		"Text",
		"MYTHIC",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.80),
		rarityBadge,
		{ strokeThickness = 1.4, zIndex = 28 }
	)

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Fighter,
		UDim2.fromScale(0.50, 0.5),
		UDim2.fromScale(0.072, 0.82),
		metaRow,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 28

	local roleText = SuperheroTheme.text(
		"RoleText",
		"FIGHTER",
		COLORS.OffWhite,
		UDim2.fromScale(0.58, 0.14),
		UDim2.fromScale(0.16, 0.72),
		metaRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 28 }
	)

	local originIcon = SuperheroTheme.icon(
		"OriginIcon",
		UiIcons.Origins.Cosmic,
		UDim2.fromScale(0.75, 0.5),
		UDim2.fromScale(0.072, 0.82),
		metaRow,
		true
	)
	originIcon.AnchorPoint = Vector2.new(0, 0.5)
	originIcon.ZIndex = 28

	local originText = SuperheroTheme.text(
		"OriginText",
		"COSMIC",
		COLORS.CyanLight,
		UDim2.fromScale(0.83, 0.14),
		UDim2.fromScale(0.17, 0.72),
		metaRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 28 }
	)

	-- Stats Header: LV.1 / LV.100 toggle + Power badge
	local statsHeader = Instance.new("Frame")
	statsHeader.Name = "StatsHeader"
	statsHeader.Position = UDim2.fromScale(0, 0.232)
	statsHeader.Size = UDim2.fromScale(1, 0.088)
	statsHeader.BackgroundTransparency = 1
	statsHeader.ZIndex = 27
	statsHeader.Parent = right

	local lv1Btn = SuperheroTheme.arcadeButton({
		name = "Lv1",
		text = "LV. 1",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.21, 1),
		parent = statsHeader,
		palette = PAL_ACTIVE,
		zIndex = 28,
	})

	local lvMaxBtn = SuperheroTheme.arcadeButton({
		name = "LvMax",
		text = `LV. {HeroStats.MAX_LEVEL}`,
		position = UDim2.fromScale(0.225, 0),
		size = UDim2.fromScale(0.23, 1),
		parent = statsHeader,
		palette = PAL_INACTIVE,
		zIndex = 28,
	})

	local powerPill = Instance.new("Frame")
	powerPill.Name = "PowerPill"
	powerPill.Position = UDim2.fromScale(0.56, 0.06)
	powerPill.Size = UDim2.fromScale(0.44, 0.88)
	powerPill.BackgroundColor3 = COLORS.Inset
	powerPill.BackgroundTransparency = 0.12
	powerPill.BorderSizePixel = 0
	powerPill.ZIndex = 27
	powerPill.Parent = statsHeader
	SuperheroTheme.corner(powerPill, 3)
	SuperheroTheme.stroke(powerPill, COLORS.Gold, 1.5)

	local pwrIc = SuperheroTheme.icon(
		"PwrIcon",
		UiIcons.Power,
		UDim2.fromScale(0.06, 0.5),
		UDim2.fromScale(0.18, 0.78),
		powerPill,
		true
	)
	pwrIc.AnchorPoint = Vector2.new(0, 0.5)
	pwrIc.ZIndex = 28

	local powerValue = SuperheroTheme.text(
		"Value",
		"0",
		COLORS.GoldLight,
		UDim2.fromScale(0.26, 0.10),
		UDim2.fromScale(0.68, 0.80),
		powerPill,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 28 }
	)

	-- 2x2 Stat Tiles (HP, ATK, SPD, CRIT)
	local hpValue = makeStatTile(
		"HpTile",
		"HP",
		UiIcons.Hp,
		COLORS.EmeraldLight,
		UDim2.fromScale(0, 0.336),
		UDim2.fromScale(0.488, 0.112),
		right,
		27
	)
	local atkValue = makeStatTile(
		"AtkTile",
		"ATK",
		UiIcons.Atk,
		COLORS.CrimsonLight,
		UDim2.fromScale(0.512, 0.336),
		UDim2.fromScale(0.488, 0.112),
		right,
		27
	)
	local spdValue = makeStatTile(
		"SpdTile",
		"SPEED",
		UiIcons.Speed,
		COLORS.CyanLight,
		UDim2.fromScale(0, 0.464),
		UDim2.fromScale(0.488, 0.112),
		right,
		27
	)
	local critValue = makeStatTile(
		"CritTile",
		"CRIT",
		UiIcons.Crit,
		COLORS.AmberLight,
		UDim2.fromScale(0.512, 0.464),
		UDim2.fromScale(0.488, 0.112),
		right,
		27
	)

	-- Ability Card (ULTIMATE | PASSIVE switcher)
	local abilityCard = Instance.new("Frame")
	abilityCard.Name = "AbilityCard"
	abilityCard.Position = UDim2.fromScale(0, 0.598)
	abilityCard.Size = UDim2.fromScale(1, 0.402)
	abilityCard.BackgroundColor3 = COLORS.Inset
	abilityCard.BackgroundTransparency = 0.10
	abilityCard.BorderSizePixel = 0
	abilityCard.ZIndex = 27
	abilityCard.Parent = right
	SuperheroTheme.corner(abilityCard, 4)
	SuperheroTheme.stroke(abilityCard, COLORS.Steel, 1.6)

	local abilityName = SuperheroTheme.text(
		"AbilityName",
		"ULTIMATE",
		COLORS.GoldLight,
		UDim2.fromScale(0.035, 0.25),
		UDim2.fromScale(0.93, 0.17),
		abilityCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 28 }
	)

	local abilityDesc = SuperheroTheme.text(
		"AbilityDesc",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.035, 0.44),
		UDim2.fromScale(0.93, 0.50),
		abilityCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 28 }
	)
	abilityDesc.TextYAlignment = Enum.TextYAlignment.Top

	local teamUpModal = TeamUpModal.create(parent)
	local ability = AbilitySwitch.new({
		card = abilityCard,
		nameLabel = abilityName,
		descLabel = abilityDesc,
		position = UDim2.fromScale(0.035, 0.05),
		size = UDim2.fromScale(0.58, 0.175),
		zIndex = 28,
		onTeamUp = function(teamUp)
			TeamUpModal.open(teamUpModal, teamUp)
		end,
	})

	local modal: HeroPreviewModal = {
		shade = shade,
		scale = scale,
		arenaBg = arenaBg,
		slab = slab,
		rimImage = rimImage,
		heroImage = heroImage,
		oddsPill = oddsPill,
		oddsText = oddsText,
		formRow = formRow,
		baseBtn = baseBtn,
		ascendBtn = ascendBtn,
		heroName = heroName,
		stars = stars,
		rarityBadge = rarityBadge,
		rarityStroke = rarityStroke,
		stageTrim = stageTrim,
		rarityText = rarityText,
		roleIcon = roleIcon,
		roleText = roleText,
		originIcon = originIcon,
		originText = originText,
		lv1Btn = lv1Btn,
		lvMaxBtn = lvMaxBtn,
		powerValue = powerValue,
		hpValue = hpValue,
		atkValue = atkValue,
		spdValue = spdValue,
		critValue = critValue,
		ability = ability,
		heroId = nil,
		skin = nil,
		ascended = false,
		previewMax = false,
		oddsLabel = nil,
		artId = nil,
		lastFrame = 0,
		animConn = nil,
		animStart = 0,
	}

	local function closeSelf()
		if not modal.shade.Visible then
			return
		end
		stopAnim(modal)
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
	end

	closeBtn.root.Activated:Connect(closeSelf)
	shade.Activated:Connect(closeSelf)

	baseBtn.root.Activated:Connect(function()
		if modal.ascended then
			SoundPlayer.play("ui_tab")
			modal.ascended = false
			refresh(modal)
		end
	end)
	ascendBtn.root.Activated:Connect(function()
		if not modal.ascended and modal.heroId and HeroStats.canAscend(modal.heroId) then
			SoundPlayer.play("ui_tab")
			modal.ascended = true
			refresh(modal)
		end
	end)

	lv1Btn.root.Activated:Connect(function()
		if modal.previewMax then
			SoundPlayer.play("ui_tab")
			modal.previewMax = false
			refresh(modal)
		end
	end)
	lvMaxBtn.root.Activated:Connect(function()
		if not modal.previewMax then
			SoundPlayer.play("ui_tab")
			modal.previewMax = true
			refresh(modal)
		end
	end)

	return modal
end

function HeroPreviewModal.open(modal: HeroPreviewModal, heroId: string, oddsLabel: string?, skin: string?)
	if HeroDefinitions[heroId] == nil then
		return
	end
	modal.heroId = heroId
	modal.skin = skin
	modal.ascended = false
	modal.previewMax = false
	modal.oddsLabel = oddsLabel
	modal.shade.Visible = true
	refresh(modal)
	modal.scale.Scale = 0.92
	TweenService:Create(modal.scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	startAnim(modal)
	SoundPlayer.play("ui_modal_open")
end

function HeroPreviewModal.close(modal: HeroPreviewModal)
	if not modal.shade.Visible then
		return
	end
	stopAnim(modal)
	modal.shade.Visible = false
end

return HeroPreviewModal
