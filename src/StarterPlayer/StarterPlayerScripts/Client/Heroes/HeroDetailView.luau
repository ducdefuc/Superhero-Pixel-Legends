--!strict
-- Full-screen Comic-Tech pixel Hero Detail view, opened from the DETAILS button in HeroesMenu.
-- Features:
-- - Hero-colored diagonal comic spotlight slab behind large full-body pixelated hero artwork
-- - BASE FORM / ASCENDED form switcher (Ascended previews the locked silhouette and the +10% until
--   the hero ascends: docs/ASCENSION.md)
-- - SKINS under the hero, for one that has any (SkinsModal); the page takes the worn skin's art and color
-- - Left column: rarity badge, hero name, class/origin/range/grade specs (tapping the origin opens
--   the origins ring), ULTIMATE card, REMOVE/EQUIP
-- - Right column: LV & XP bar, STATS (with the hero's gear and emblem) with green NEXT LEVEL +delta
--   previews, the GEAR slots (weapon, armor and accessory open the gear picker, GearPicker; the
--   EMBLEM slot shows the hero's emblem and opens Heroes > UPGRADE > EMBLEMS on it), and chunky
--   9-slice LEVEL UP + ASCEND pixel buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local AbilitySwitch = require(script.Parent.AbilitySwitch)
local GearPicker = require(script.Parent.GearPicker)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local StatsPanel = require(script.Parent.StatsPanel)

type PlayerView = PlayerDataTypes.PlayerView
type HeroSave = PlayerDataTypes.HeroSave

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices.Buttons
-- A star's width in the star row, as a share of the row (narrower for Secret's and Divine's 7).
local STAR_WIDTH = 0.14
local GEAR_SLOT_NAMES = { "WEAPON", "ARMOR", "ACCESSORY", "EMBLEM" }
-- The gear slots that hold gear, in the same order (the fourth is the hero's emblem).
local GEAR_SLOTS: { GearTypes.Slot } = { "Weapon", "Armor", "Accessory" }
local SLAB_WIDTH = 0.268
local SLAB_SPEED_LINES = 10
local SLAB_SPARKS = 10
local HALFTONE_COLS = 3
local HALFTONE_ROWS = 26

local PAL_BACK: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.White,
	slice = SLICES.Slate,
}
local PAL_FORM_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
	slice = SLICES.Gold,
}
local PAL_ASCEND_ACTIVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.PurpleLight,
	mid = COLORS.Purple,
	deep = COLORS.PurpleDeep,
	text = COLORS.White,
	slice = SLICES.Purple,
}
local PAL_EQUIP: SuperheroTheme.ButtonPalette = {
	top = COLORS.EmeraldLight,
	mid = COLORS.Emerald,
	deep = COLORS.EmeraldDeep,
	text = COLORS.White,
	slice = SLICES.Emerald,
}
local PAL_REMOVE: SuperheroTheme.ButtonPalette = {
	top = COLORS.CrimsonLight,
	mid = COLORS.Crimson,
	deep = COLORS.CrimsonDeep,
	text = COLORS.White,
	slice = SLICES.Crimson,
}
local PAL_SWAP: SuperheroTheme.ButtonPalette = {
	top = Color3.fromRGB(255, 192, 84),
	mid = COLORS.Amber,
	deep = COLORS.AmberDeep,
	text = COLORS.White,
}
local PAL_DISABLED: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Slate,
}

export type Callbacks = {
	onEquipToggle: (heroId: string) -> (),
	onLevelUp: (heroId: string) -> (),
	-- ASCEND was pressed on a hero that isn't ascended: open the ASCEND popup (AscendModal).
	onAscend: (heroId: string) -> (),
	-- SKINS was pressed, on a hero that has any: open the SKINS popup (SkinsModal).
	onOpenSkins: (heroId: string) -> (),
	onClose: () -> (),
	-- The hero's origin was tapped: show the origins ring on it.
	onShowOrigin: (origin: Origins.Origin) -> (),
	-- The team-up's name was tapped: open its screen (TeamUpModal).
	onShowTeamUp: (teamUp: TeamUpDefinitions.TeamUp) -> (),
	-- The gear picker asks the server (GearService); gearAnswered passes its answer back.
	onGearEquip: (id: number, heroId: string) -> (),
	onGearUnequip: (id: number) -> (),
	onGearSell: (ids: { number }) -> (),
	-- The EMBLEM slot was tapped on a recruited hero: open Heroes > UPGRADE > EMBLEMS on it.
	onOpenEmblems: (heroId: string) -> (),
	-- The BOND button was tapped on a recruited hero: open the BOND sub-screen on it.
	onOpenBond: (heroId: string) -> (),
}

-- One gear slot: the worn piece's picture and grade, or a + (empty) or a lock.
type GearSlotView = {
	accent: Frame,
	lock: ImageLabel,
	plus: TextLabel,
	icon: ImageLabel,
	gradeBadge: Frame,
	gradeText: TextLabel,
}

type StatRow = {
	value: TextLabel,
	delta: TextLabel,
}

type SpeedLine = {
	frame: Frame,
	x: number,
	speed: number,
	phase: number,
	baseAlpha: number,
}

type EnergySpark = {
	frame: Frame,
	baseX: number,
	speed: number,
	phase: number,
	drift: number,
}

export type HeroDetailView = {
	callbacks: Callbacks,
	root: Frame,
	scale: UIScale,
	-- Animated Ult-style comic spotlight banner behind the hero
	slashSlab: Frame,
	slashGradient: UIGradient,
	slashAccent: Frame,
	slashFlash: Frame,
	energyWave: Frame,
	speedLines: { SpeedLine },
	energySparks: { EnergySpark },
	animConn: RBXScriptConnection?,
	animTime: number,
	-- Top header
	baseTab: SuperheroTheme.ArcadeButton,
	ascendTab: SuperheroTheme.ArcadeButton,
	gemsLabel: TextLabel,
	scrollCounts: { [string]: TextLabel },
	-- Left identity + Ultimate
	rarityTag: SuperheroTheme.RarityBadge,
	setGrade: (number) -> (),
	stars: { ImageLabel },
	nameLabel: TextLabel,
	subLabel: TextLabel,
	specClass: TextLabel,
	specOrigin: TextLabel,
	specOriginIcon: ImageLabel,
	specRange: TextLabel,
	specGrade: TextLabel,
	ultName: TextLabel,
	ultDesc: TextLabel,
	-- Flips the card between the ultimate and the passive.
	abilitySwitch: AbilitySwitch.Switch,
	bondButton: TextButton,
	bondFaceGrad: UIGradient,
	bondStroke: UIStroke,
	bondLabel: TextLabel,
	bondBarFill: Frame,
	teamButton: SuperheroTheme.ArcadeButton,
	-- Center spotlight
	heroImage: ImageLabel,
	heroScale: UIScale,
	skinsButton: SuperheroTheme.ArcadeButton,
	ascendOverlay: Frame,
	-- Right stats, gear & actions
	levelLabel: TextLabel,
	xpText: TextLabel,
	xpMeter: SuperheroTheme.Meter,
	deltaHeader: TextLabel,
	statPower: StatRow,
	statHealth: StatRow,
	statAttack: StatRow,
	statSpeed: StatRow,
	statCrit: StatRow,
	gearMeta: TextLabel,
	gearSlots: { GearSlotView },
	gearPicker: GearPicker.GearPicker,
	statsPanel: StatsPanel.StatsPanel,
	levelUpButton: SuperheroTheme.ArcadeButton,
	costLabel: TextLabel,
	ascendButton: SuperheroTheme.ArcadeButton,
	ascendNote: TextLabel,
	toastLabel: TextLabel,
	-- State
	toastVersion: number,
	heroId: string?,
	form: "Base" | "Ascended",
	view: PlayerView?,
	draftTeam: { string },
	canLevelUp: boolean,
}

local HeroDetailView = {}

local function makeSectionPill(text: string, color: Color3, parent: Instance): Frame
	local pill = Instance.new("Frame")
	pill.Name = `{text}Pill`
	pill.BackgroundColor3 = color
	pill.BorderSizePixel = 0
	pill.Size = UDim2.fromScale(0.32, 1)
	pill.ZIndex = 7
	pill.Parent = parent
	SuperheroTheme.stroke(pill, COLORS.Ink, 1.8)

	SuperheroTheme.text(
		"Text",
		text,
		COLORS.White,
		UDim2.fromScale(0.08, 0.08),
		UDim2.fromScale(0.84, 0.84),
		pill,
		{ strokeThickness = 1.5, zIndex = 8 }
	)
	return pill
end

local function makeStatRow(parent: Instance, name: string, iconImage: string, label: string, yScale: number): StatRow
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundColor3 = COLORS.Inset
	row.BackgroundTransparency = 0.22
	row.BorderSizePixel = 0
	row.Position = UDim2.fromScale(0, yScale)
	row.Size = UDim2.fromScale(1, 0.175)
	row.ZIndex = 6
	row.Parent = parent
	SuperheroTheme.stroke(row, COLORS.Ink, 1.4)

	local icon =
		SuperheroTheme.icon("Icon", iconImage, UDim2.fromScale(0.025, 0.5), UDim2.fromScale(0.09, 0.76), row, true)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.ZIndex = 7

	SuperheroTheme.text(
		"Name",
		label,
		COLORS.OffWhite,
		UDim2.fromScale(0.12, 0.14),
		UDim2.fromScale(0.34, 0.72),
		row,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)

	local value = SuperheroTheme.text(
		"Value",
		"0",
		COLORS.White,
		UDim2.fromScale(0.47, 0.10),
		UDim2.fromScale(0.28, 0.80),
		row,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 7 }
	)

	local delta = SuperheroTheme.text(
		"Delta",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.77, 0.14),
		UDim2.fromScale(0.20, 0.72),
		row,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)

	return { value = value, delta = delta }
end

local function showToast(detail: HeroDetailView, message: string)
	detail.toastVersion += 1
	local mine = detail.toastVersion
	detail.toastLabel.Text = message
	detail.toastLabel.Visible = true
	task.delay(2.2, function()
		if detail.toastVersion == mine then
			detail.toastLabel.Visible = false
		end
	end)
end

-- Plays a punchy comic Ult Cut-in slam & flash on the tilted banner behind the hero
-- whenever opening Hero Detail, switching between BASE FORM and ASCENDED or changing its skin.
local function playBannerSlam(detail: HeroDetailView)
	SoundPlayer.play("prog_banner_slam")
	detail.slashSlab.Size = UDim2.fromScale(0.06, 1.5)
	TweenService:Create(
		detail.slashSlab,
		TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(SLAB_WIDTH, 1.5) }
	):Play()

	detail.slashFlash.BackgroundTransparency = 0.28
	TweenService:Create(detail.slashFlash, TweenInfo.new(0.32, Enum.EasingStyle.Quad), {
		BackgroundTransparency = 1,
	}):Play()

	detail.heroScale.Scale = 0.86
	TweenService
		:Create(detail.heroScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

local function stopBannerAnim(detail: HeroDetailView)
	if detail.animConn then
		detail.animConn:Disconnect()
		detail.animConn = nil
	end
end

local function startBannerAnim(detail: HeroDetailView)
	if detail.animConn then
		return
	end
	detail.animConn = RunService.RenderStepped:Connect(function(dt: number)
		if not detail.root.Visible then
			stopBannerAnim(detail)
			return
		end
		local ascended = detail.form == "Ascended"
		local tempo = if ascended then 1.65 else 1.0
		detail.animTime += dt * tempo
		local t = detail.animTime

		-- 1. Continuous streaming anime/comic Ult speed lines shooting up along the tilted banner
		for _, line in detail.speedLines do
			local progress = (t * line.speed + line.phase) % 1
			line.frame.Position = UDim2.fromScale(line.x, 1.15 - progress * 1.30)
			local edgeFade = if progress < 0.14
				then progress / 0.14
				elseif progress > 0.86 then (1 - progress) / 0.14
				else 1
			line.frame.BackgroundTransparency = 1 - (1 - line.baseAlpha) * edgeFade
		end

		-- 2. Rising pixel energy sparks drifting smoothly up through the comic spotlight
		for idx, spark in detail.energySparks do
			local progress = (t * spark.speed + spark.phase) % 1
			local sway = math.sin(t * 2.6 + idx * 1.3) * spark.drift
			spark.frame.Position = UDim2.fromScale(math.clamp(spark.baseX + sway, 0.08, 0.92), 1.08 - progress * 1.16)
			local alpha = if progress < 0.15
				then 1 - progress / 0.15
				elseif progress > 0.78 then (progress - 0.78) / 0.22
				else 0.12 + 0.30 * (0.5 + 0.5 * math.sin(t * 7 + idx))
			spark.frame.BackgroundTransparency = math.clamp(alpha, 0.08, 1)
		end

		-- 3. Sweeping superpower energy wave gliding upward through the banner
		local waveP = (t * 0.42) % 1.45
		detail.energyWave.Position = UDim2.fromScale(0.5, 1.18 - waveP * 1.12)

		-- 4. Living pulse on the flanking accent pinstripe + subtle heroic hover on the center sprite
		local pulse = 0.5 + 0.5 * math.sin(t * 3.4)
		detail.slashAccent.BackgroundTransparency = 0.14 + pulse * 0.34
		local hoverAmp = if ascended then 0.011 else 0.006
		detail.heroImage.Position = UDim2.fromScale(0.5, 0.52 + math.sin(t * 2.4) * hoverAmp)
	end)
end

local function refresh(detail: HeroDetailView)
	local view = detail.view
	local heroId = detail.heroId
	if view == nil or heroId == nil then
		return
	end
	local def = HeroDefinitions[heroId]
	local hero: HeroSave? = view.heroes[heroId]
	local isOwned = hero ~= nil
	local level = if hero then hero.level else 1
	local grade = if hero then hero.grade else 0
	local ascended = hero ~= nil and hero.ascended == true
	-- Secret and Divine heroes don't ascend: no BASE FORM / ASCENDED tabs or ASCEND button, and
	-- LEVEL UP takes the whole row.
	local ascends = HeroStats.canAscend(heroId)
	if not ascends then
		detail.form = "Base"
	end
	detail.baseTab.root.Visible = ascends
	detail.ascendTab.root.Visible = ascends
	detail.ascendButton.root.Visible = ascends
	detail.ascendNote.Visible = ascends
	local levelUpWidth = if ascends then 0.56 else 1
	detail.levelUpButton.root.Size = UDim2.fromScale(levelUpWidth, 0.13)
	detail.costLabel.Size = UDim2.fromScale(levelUpWidth, 0.05)
	local ascendedPreview = detail.form == "Ascended"
	-- The ascended form not unlocked yet: a silhouette and what ascending would add.
	local lockedPreview = ascendedPreview and not ascended
	-- The worn skin, and the hero's color in it.
	local skin = if hero then hero.skin else nil
	local heroColor = Skins.color(heroId, skin)
	detail.skinsButton.root.Visible = #Skins.of(heroId) > 0

	-- Form toggle tab visuals
	detail.baseTab.setPalette(if not ascendedPreview then PAL_FORM_ACTIVE else PAL_BACK)
	detail.ascendTab.setPalette(if ascendedPreview then PAL_ASCEND_ACTIVE else PAL_BACK)
	detail.ascendTab.setIcon(if ascended then UiIcons.Check else UiIcons.Lock)

	-- Dynamic comic Ult-banner palette (hero signature color for Base Form, electric cosmic purple for Ascended!)
	local slabColor = if ascendedPreview then COLORS.Purple else heroColor
	local accentColor = if ascendedPreview then COLORS.PurpleLight else heroColor:Lerp(COLORS.GoldLight, 0.55)
	local secondarySpark = if ascendedPreview then COLORS.CyanLight else COLORS.GoldLight
	detail.slashGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, slabColor:Lerp(COLORS.Ink, 0.52)),
		ColorSequenceKeypoint.new(0.5, slabColor:Lerp(COLORS.Ink, 0.10)),
		ColorSequenceKeypoint.new(1, slabColor:Lerp(COLORS.Ink, 0.56)),
	})
	detail.slashAccent.BackgroundColor3 = if ascendedPreview then COLORS.PurpleLight else COLORS.Gold
	detail.slashFlash.BackgroundColor3 = accentColor
	detail.energyWave.BackgroundColor3 = accentColor
	for idx, line in detail.speedLines do
		if ascendedPreview then
			line.frame.BackgroundColor3 = if idx % 3 == 0 then COLORS.CyanLight else COLORS.PurpleLight
		else
			line.frame.BackgroundColor3 = if idx % 3 == 0 then COLORS.GoldLight else COLORS.White
		end
	end
	for idx, spark in detail.energySparks do
		spark.frame.BackgroundColor3 = if idx % 2 == 0 then secondarySpark else accentColor
	end

	-- Currencies
	detail.gemsLabel.Text = SuperheroTheme.withCommas(view.gems)
	local scrolls = view.scrolls :: any
	for _, kind in HeroStats.SCROLL_ORDER do
		local qty = scrolls[kind] or 0
		detail.scrollCounts[kind].Text = SuperheroTheme.withCommas(qty)
	end

	-- Left identity block
	SuperheroTheme.setRarityBadge(detail.rarityTag, def.rarity)
	detail.setGrade(if isOwned then grade else 0)

	MenuKit.showStars(detail.stars, def.rarity, STAR_WIDTH)
	for _, star in detail.stars do
		star.ImageTransparency = if isOwned then 0 else 0.5
	end

	-- Once ascended the hero goes by its ascended name; the BASE FORM tab keeps the old one.
	detail.nameLabel.Text = string.upper(HeroStats.displayName(heroId, ascendedPreview))
	-- What the hero wears, its Bond passive, the equipped pet's passive and, on the team with its
	-- partner, its team-up count in its stats, as in battle (only a recruited hero wears anything).
	local bondLevel = if hero then hero.bondLevel or 1 else 1
	local gear = if isOwned then EmblemStats.heroBonus(view.gear, view.emblems, heroId, bondLevel, skin) else nil
	local petPassive = nil
	for _, pet in view.pets do
		if pet.id == view.equippedPet then
			petPassive = PetStats.passive(pet.petId, pet.quality, pet.stars)
		end
	end
	gear = HeroStats.addBonuses(gear :: any, petPassive :: any, TeamUps.bonus(detail.draftTeam, heroId))
	local stats = HeroStats.stats(heroId, level, grade, gear, ascended)
	local rangeText = if stats.range > BattleConfig.MELEE_RANGE then "RANGED" else "MELEE"
	detail.subLabel.Text = if lockedPreview
		then `ASCENDED {string.upper(def.role)}  •  NEW FORM`
		elseif ascendedPreview then `ASCENDED {string.upper(def.role)}  •  {rangeText}`
		else `{string.upper(def.role)}  •  {rangeText}`
	detail.subLabel.TextColor3 = if ascendedPreview then COLORS.PurpleLight else heroColor:Lerp(COLORS.White, 0.35)

	detail.specClass.Text = string.upper(def.role)
	detail.specOrigin.Text = string.upper(def.origin)
	detail.specOrigin.TextColor3 = Origins.COLORS[def.origin]
	detail.specOriginIcon.Image = UiIcons.Origins[def.origin]
	detail.specRange.Text = rangeText
	detail.specGrade.Text = `+{grade} / +{SummonConfig.MAX_GRADE}`
	SuperheroTheme.styleHeroGrade(detail.specGrade, grade)

	-- The ultimate (or, with its switch, the passive: the ascended one in the ascended preview; or the
	-- team-up).
	AbilitySwitch.show(detail.abilitySwitch, heroId, ascendedPreview, detail.draftTeam)
	-- Three tabs need more of the row, so the Bond button beside them gets a little narrower.
	local switchWidth = if TeamUps.of(heroId) then 0.59 else 0.52
	local bondWidth = 0.98 - switchWidth
	detail.abilitySwitch.root.Size = UDim2.fromScale(switchWidth, 0.96)
	detail.bondButton.Size = UDim2.fromScale(bondWidth, 0.96)
	detail.bondButton.Position = UDim2.fromScale(1 - bondWidth / 2, 0.5)

	-- Tactile 3D Bond arcade button beside the [ULTIMATE | PASSIVE] switcher
	detail.bondButton.Visible = isOwned
	if isOwned and hero then
		local bLv = hero.bondLevel or 1
		local bXp = hero.bondXp or 0
		local bMax = bLv >= BondConfig.MAX_LEVEL
		local isBonding = view.bondingHero == heroId
		local need = BondConfig.xpToNext(bLv)
		local frac = if bMax then 1 else math.clamp(bXp / math.max(need, 1), 0, 1)
		detail.bondBarFill.Size = UDim2.fromScale(frac, 1)
		if bMax then
			detail.bondLabel.Text = "BOND MAX"
			detail.bondLabel.TextColor3 = COLORS.White
			detail.bondFaceGrad.Color = ColorSequence.new(COLORS.Gold, COLORS.AmberDeep)
			detail.bondBarFill.BackgroundColor3 = COLORS.GoldLight
			detail.bondStroke.Color = COLORS.GoldLight
		elseif isBonding then
			detail.bondLabel.Text = `BONDING LV {bLv}`
			detail.bondLabel.TextColor3 = COLORS.White
			detail.bondFaceGrad.Color = ColorSequence.new(COLORS.Emerald, COLORS.EmeraldDeep)
			detail.bondBarFill.BackgroundColor3 = COLORS.EmeraldLight
			detail.bondStroke.Color = COLORS.EmeraldLight
		else
			detail.bondLabel.Text = `BOND LV {bLv}`
			detail.bondLabel.TextColor3 = COLORS.White
			detail.bondFaceGrad.Color = ColorSequence.new(Color3.fromRGB(224, 62, 138), Color3.fromRGB(118, 22, 74))
			detail.bondBarFill.BackgroundColor3 = Color3.fromRGB(255, 146, 204)
			detail.bondStroke.Color = Color3.fromRGB(255, 132, 194)
		end
	end

	-- Center Hero Spotlight
	-- The ascended preview shows the ascended form (HeroArt: its sheet once its build batch has cut it,
	-- the base art until then). A worn skin shows instead, except over a form still locked.
	local art = HeroArt.of(heroId, ascendedPreview, if lockedPreview then nil else skin)
	local img = if art then art.card.image else ""
	detail.heroImage.Image = img
	detail.heroImage.BackgroundTransparency = if img == "" then 0 else 1
	detail.heroImage.BackgroundColor3 = heroColor
	-- Unused Secret and Divine copies wait in the BAG; the team button goes there.
	local inBag = view.heroItems[heroId] or 0
	if lockedPreview or (not isOwned and inBag == 0) then
		detail.heroImage.ImageColor3 = Color3.fromRGB(10, 12, 22)
	else
		detail.heroImage.ImageColor3 = COLORS.White
	end
	detail.ascendOverlay.Visible = lockedPreview

	-- Right Level & XP
	local maxed = level >= HeroStats.MAX_LEVEL
	local toNext = HeroStats.xpToNext(level)
	local xp = if hero then hero.xp else 0
	detail.levelLabel.Text = `LV. {level}`
	detail.xpText.Text = if not isOwned
		then if inBag > 0 then `IN BAG x{inBag}` else "NOT RECRUITED"
		elseif maxed then "MAX LEVEL"
		else `{SuperheroTheme.withCommas(xp)} / {SuperheroTheme.withCommas(toNext)} XP`
	detail.xpMeter.setValue(if maxed then 1 elseif isOwned then xp / math.max(toNext, 1) else 0, 0.2)

	-- Stats + NEXT LEVEL (or, before ascending, what ascending adds) green/violet deltas
	local pwr = HeroStats.power(heroId, level, grade, gear, ascended)
	detail.statPower.value.Text = SuperheroTheme.withCommas(pwr)
	detail.statHealth.value.Text = SuperheroTheme.withCommas(stats.maxHp)
	detail.statAttack.value.Text = SuperheroTheme.withCommas(stats.attack)
	detail.statSpeed.value.Text = `{string.format("%.2f", 1 / stats.attackInterval)}/S`
	detail.statCrit.value.Text = `{math.round(stats.critChance * 100)}%`

	if lockedPreview then
		local upStats = HeroStats.stats(heroId, level, grade, gear, true)
		local upPwr = HeroStats.power(heroId, level, grade, gear, true)
		detail.deltaHeader.Text = `ASCENDED (+{math.round((HeroStats.ASCENDED_STATS - 1) * 100)}%)`
		detail.deltaHeader.TextColor3 = COLORS.PurpleLight
		detail.statPower.delta.TextColor3 = COLORS.PurpleLight
		detail.statHealth.delta.TextColor3 = COLORS.PurpleLight
		detail.statAttack.delta.TextColor3 = COLORS.PurpleLight
		detail.statPower.delta.Text = `+{SuperheroTheme.withCommas(math.max(upPwr - pwr, 0))}`
		detail.statHealth.delta.Text = `+{SuperheroTheme.withCommas(math.max(upStats.maxHp - stats.maxHp, 0))}`
		detail.statAttack.delta.Text =
			`+{SuperheroTheme.withCommas(math.round(math.max(upStats.attack - stats.attack, 0) * 10) / 10)}`
		detail.statSpeed.delta.Text = "NEW FORM"
		detail.statSpeed.delta.TextColor3 = COLORS.GoldLight
		detail.statCrit.delta.Text = ""
	elseif not maxed then
		local nextStats = HeroStats.stats(heroId, level + 1, grade, gear, ascended)
		local nextPwr = HeroStats.power(heroId, level + 1, grade, gear, ascended)
		detail.deltaHeader.Text = "NEXT LEVEL"
		detail.deltaHeader.TextColor3 = COLORS.EmeraldLight
		detail.statPower.delta.TextColor3 = COLORS.EmeraldLight
		detail.statHealth.delta.TextColor3 = COLORS.EmeraldLight
		detail.statAttack.delta.TextColor3 = COLORS.EmeraldLight
		detail.statPower.delta.Text = `+{SuperheroTheme.withCommas(math.max(nextPwr - pwr, 0))}`
		detail.statHealth.delta.Text = `+{SuperheroTheme.withCommas(math.max(nextStats.maxHp - stats.maxHp, 0))}`
		detail.statAttack.delta.Text = `+{SuperheroTheme.withCommas(math.max(nextStats.attack - stats.attack, 0))}`
		detail.statSpeed.delta.Text = ""
		detail.statCrit.delta.Text = ""
	else
		detail.deltaHeader.Text = "MAX LEVEL"
		detail.deltaHeader.TextColor3 = COLORS.GoldLight
		detail.statPower.delta.Text = ""
		detail.statHealth.delta.Text = ""
		detail.statAttack.delta.Text = ""
		detail.statSpeed.delta.Text = ""
		detail.statCrit.delta.Text = ""
	end

	-- GEAR slots: the piece worn in each, its rarity on the accent bar and its grade; the last is the
	-- hero's emblem.
	local worn = GearStats.worn(view.gear, heroId)
	local wornCount = 0
	for index, slotView in detail.gearSlots do
		local slot = GEAR_SLOTS[index]
		if slot == nil then
			local emblemId = if isOwned then view.emblems[heroId] else nil
			local emblemDef = if emblemId then EmblemDefinitions[emblemId] else nil
			MenuKit.showEmblem(slotView.icon, if emblemDef then emblemId else nil)
			slotView.accent.BackgroundColor3 = if emblemDef
				then COLORS.Rarity[emblemDef.rarity] or COLORS.Steel
				else COLORS.Steel
			slotView.icon.Visible = emblemDef ~= nil
			slotView.gradeBadge.Visible = false
			slotView.lock.Visible = not isOwned
			slotView.plus.Visible = isOwned and emblemDef == nil
			continue
		end
		local piece = if slot and isOwned then worn[slot] else nil
		local gearDef = if piece then GearDefinitions[piece.gearId] else nil
		if piece and gearDef then
			wornCount += 1
			local pieceGrade = GearStats.grade(piece.quality)
			MenuKit.showGear(slotView.icon, piece.gearId)
			slotView.accent.BackgroundColor3 = COLORS.Rarity[gearDef.rarity] or COLORS.Steel
			slotView.gradeBadge.BackgroundColor3 = MenuKit.GRADE_COLORS[pieceGrade]
			slotView.gradeText.Text = pieceGrade
		else
			slotView.accent.BackgroundColor3 = COLORS.Steel
		end
		slotView.icon.Visible = piece ~= nil
		slotView.gradeBadge.Visible = piece ~= nil
		-- Every slot of a hero not recruited yet stays locked.
		slotView.lock.Visible = not isOwned
		slotView.plus.Visible = isOwned and piece == nil
	end
	detail.gearMeta.Text = if isOwned then `{wornCount} / {#GEAR_SLOTS} EQUIPPED` else "RECRUIT TO EQUIP"
	detail.gearMeta.TextColor3 = if wornCount > 0 then COLORS.EmeraldLight else COLORS.Muted
	if GearPicker.isOpen(detail.gearPicker) then
		GearPicker.setData(detail.gearPicker, view)
	end
	if StatsPanel.isOpen(detail.statsPanel) then
		StatsPanel.show(
			detail.statsPanel,
			heroId,
			HeroStats.sheet(heroId, level, grade, gear, ascended),
			grade,
			HeroStats.power(heroId, level, grade, gear, ascended),
			ascended
		)
	end

	-- REMOVE / EQUIP / SWAP team button (SWAP opens the SWAP screen over the details). The team has
	-- one entry per place (TeamSlots).
	local inTeam = table.find(detail.draftTeam, heroId) ~= nil
	if not isOwned and inBag > 0 then
		detail.teamButton.setText("USE IN BAG")
		detail.teamButton.setPalette(PAL_EQUIP)
	elseif not isOwned then
		detail.teamButton.setText("LOCKED")
		detail.teamButton.setPalette(PAL_DISABLED)
	elseif inTeam then
		if TeamSlots.count(detail.draftTeam) <= 1 then
			detail.teamButton.setText("LAST HERO")
			detail.teamButton.setPalette(PAL_DISABLED)
		else
			detail.teamButton.setText("REMOVE FROM TEAM")
			detail.teamButton.setPalette(PAL_REMOVE)
		end
	else
		if TeamSlots.firstOpen(detail.draftTeam) == nil then
			detail.teamButton.setText("SWAP INTO TEAM")
			detail.teamButton.setPalette(PAL_SWAP)
		else
			detail.teamButton.setText("EQUIP TO TEAM")
			detail.teamButton.setPalette(PAL_EQUIP)
		end
	end

	-- LEVEL UP button (opens the Level Up scroll sub-screen)
	local needed = math.max(toNext - xp, 0)
	detail.canLevelUp = isOwned and not maxed
	if not isOwned then
		detail.levelUpButton.setText("LOCKED")
		detail.levelUpButton.setPalette(PAL_DISABLED)
		detail.costLabel.Text = if inBag > 0 then "USE THE COPY IN YOUR BAG" else "RECRUIT IN THE VAULT"
		detail.costLabel.TextColor3 = COLORS.Muted
	elseif maxed then
		detail.levelUpButton.setText("MAX LEVEL")
		detail.levelUpButton.setPalette(PAL_DISABLED)
		detail.costLabel.Text = "MAX LEVEL REACHED"
		detail.costLabel.TextColor3 = COLORS.GoldLight
	else
		detail.levelUpButton.setText("LEVEL UP")
		detail.levelUpButton.setPalette(PAL_FORM_ACTIVE)
		detail.costLabel.Text = `NEXT LV: {SuperheroTheme.withCommas(needed)} XP`
		detail.costLabel.TextColor3 = COLORS.EmeraldLight
	end

	-- ASCEND button: what stops the hero ascending, or its cost.
	if ascends then
		local problem = HeroStats.ascendProblem(heroId, hero, view.gems)
		if ascended then
			detail.ascendButton.setText("ASCENDED")
			detail.ascendButton.setPalette(PAL_ASCEND_ACTIVE)
			detail.ascendNote.Text = "NEW FORM UNLOCKED"
			detail.ascendNote.TextColor3 = COLORS.PurpleLight
		elseif problem == nil or problem == "NOT ENOUGH GEMS" then
			detail.ascendButton.setText("ASCEND")
			detail.ascendButton.setPalette(PAL_ASCEND_ACTIVE)
			detail.ascendNote.Text = `{SuperheroTheme.withCommas(HeroStats.ASCEND_COST)} GEMS`
			detail.ascendNote.TextColor3 = if problem then COLORS.Muted else COLORS.CyanLight
		else
			detail.ascendButton.setText("ASCEND")
			detail.ascendButton.setPalette(PAL_DISABLED)
			detail.ascendNote.Text = problem
			detail.ascendNote.TextColor3 = COLORS.Muted
		end
	end
end

function HeroDetailView.create(parent: Frame, callbacks: Callbacks): HeroDetailView
	local root = Instance.new("Frame")
	root.Name = "HeroDetailView"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ClipsDescendants = false
	root.Active = true
	root.Visible = false
	root.ZIndex = 20
	root.Parent = parent

	local scale = Instance.new("UIScale")
	scale.Parent = root

	-- Edge-to-edge dark superhero slate backdrop (fills wide phone & ultrawide screens seamlessly)
	local backdropFill = Instance.new("TextButton")
	backdropFill.Name = "BackdropFill"
	backdropFill.Text = ""
	backdropFill.AutoButtonColor = false
	backdropFill.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
	backdropFill.BorderSizePixel = 0
	backdropFill.AnchorPoint = Vector2.new(0.5, 0.5)
	backdropFill.Position = UDim2.fromScale(0.5, 0.5)
	backdropFill.Size = UDim2.fromScale(3, 3)
	backdropFill.ZIndex = 0
	backdropFill.Parent = root
	SuperheroTheme.gradient(backdropFill, Color3.fromRGB(16, 20, 38), Color3.fromRGB(8, 10, 20), 90)

	-- Iconic tilted comic Ult-style animated banner slab behind the center hero!
	-- Mirrors CutIn.luau's comic halftone edges + streaming speed lines + rising energy sparks.
	local slashSlab = Instance.new("Frame")
	slashSlab.Name = "HeroSlash"
	slashSlab.AnchorPoint = Vector2.new(0.5, 0.5)
	slashSlab.Position = UDim2.fromScale(0.476, 0.5)
	slashSlab.Size = UDim2.fromScale(SLAB_WIDTH, 1.5)
	slashSlab.Rotation = 11
	slashSlab.BackgroundColor3 = COLORS.White
	slashSlab.ClipsDescendants = true
	slashSlab.BorderSizePixel = 0
	slashSlab.ZIndex = 1
	slashSlab.Parent = root
	local slashGradient = SuperheroTheme.triGradient(slashSlab, COLORS.CrimsonDeep, COLORS.Crimson, COLORS.CrimsonDeep)
	SuperheroTheme.stroke(slashSlab, COLORS.Ink, 4)

	-- Comic-book halftone dots along both inner vertical edges (shrinking toward center, just like CutIn!)
	for col = 0, HALFTONE_COLS - 1 do
		local share = 1 - col / HALFTONE_COLS
		local dotPx = math.max(3, math.floor(7 * share + 0.5))
		local xFrac = 0.045 + col * 0.055
		for row = 0, HALFTONE_ROWS - 1 do
			local yFrac = (row + 0.5 + (col % 2) * 0.5) / HALFTONE_ROWS
			for _, onLeft in { true, false } do
				local dot = Instance.new("Frame")
				dot.Name = "HalftoneDot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(if onLeft then xFrac else 1 - xFrac, yFrac)
				dot.Size = UDim2.fromOffset(dotPx, dotPx)
				dot.BackgroundColor3 = COLORS.Ink
				dot.BackgroundTransparency = 0.64
				dot.BorderSizePixel = 0
				dot.ZIndex = 2
				dot.Parent = slashSlab
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0.5, 0)
				round.Parent = dot
			end
		end
	end

	-- Soft sweeping superpower energy wave gliding upward through the banner
	local energyWave = Instance.new("Frame")
	energyWave.Name = "EnergyWave"
	energyWave.AnchorPoint = Vector2.new(0.5, 0.5)
	energyWave.Position = UDim2.fromScale(0.5, 1.1)
	energyWave.Size = UDim2.fromScale(1.1, 0.22)
	energyWave.BackgroundColor3 = COLORS.GoldLight
	energyWave.BackgroundTransparency = 0.78
	energyWave.BorderSizePixel = 0
	energyWave.ZIndex = 2
	energyWave.Parent = slashSlab
	local waveGrad = Instance.new("UIGradient")
	waveGrad.Rotation = 90
	waveGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	waveGrad.Parent = energyWave

	-- Continuous streaming Ult speed lines shooting upward parallel to the tilted comic slash
	local speedLines: { SpeedLine } = {}
	for idx = 1, SLAB_SPEED_LINES do
		local line = Instance.new("Frame")
		line.Name = `SpeedLine{idx}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		local xPos = 0.08 + ((idx - 0.5) / SLAB_SPEED_LINES) * 0.84
		local widthPx = if idx % 3 == 0 then 4 elseif idx % 2 == 0 then 3 else 2
		local heightScale = 0.14 + ((idx * 37) % 19) * 0.011
		line.Position = UDim2.fromScale(xPos, 0.5)
		line.Size = UDim2.new(0, widthPx, heightScale, 0)
		line.BackgroundColor3 = COLORS.White
		line.BackgroundTransparency = 0.52
		line.BorderSizePixel = 0
		line.ZIndex = 3
		line.Parent = slashSlab

		local lineFade = Instance.new("UIGradient")
		lineFade.Rotation = 90
		lineFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.10),
			NumberSequenceKeypoint.new(0.65, 0.10),
			NumberSequenceKeypoint.new(1, 1),
		})
		lineFade.Parent = line

		table.insert(speedLines, {
			frame = line,
			x = xPos,
			speed = 0.42 + ((idx * 29) % 11) * 0.048,
			phase = (idx * 0.173) % 1,
			baseAlpha = if idx % 3 == 0 then 0.36 else 0.56,
		})
	end

	-- Rising pixel energy sparks drifting upward inside the Ult spotlight
	local energySparks: { EnergySpark } = {}
	for idx = 1, SLAB_SPARKS do
		local spark = Instance.new("Frame")
		spark.Name = `EnergySpark{idx}`
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if idx % 3 == 0 then 5 else 4
		spark.Size = UDim2.fromOffset(sz, sz)
		spark.BackgroundColor3 = COLORS.GoldLight
		spark.BorderSizePixel = 0
		spark.ZIndex = 3
		spark.Parent = slashSlab

		table.insert(energySparks, {
			frame = spark,
			baseX = 0.12 + ((idx * 0.237) % 0.76),
			speed = 0.24 + ((idx * 17) % 9) * 0.032,
			phase = (idx * 0.131) % 1,
			drift = 0.03 + (idx % 3) * 0.015,
		})
	end

	-- Brief white/hero-colored flash overlay on form switch or Ult-banner slam-in
	local slashFlash = Instance.new("Frame")
	slashFlash.Name = "SlashFlash"
	slashFlash.Size = UDim2.fromScale(1, 1)
	slashFlash.BackgroundColor3 = COLORS.White
	slashFlash.BackgroundTransparency = 1
	slashFlash.BorderSizePixel = 0
	slashFlash.ZIndex = 4
	slashFlash.Parent = slashSlab

	-- Crisp flanking comic accent pinstripe beside the diagonal slab (clear of LV. header)
	local slashAccent = Instance.new("Frame")
	slashAccent.Name = "AccentLine"
	slashAccent.AnchorPoint = Vector2.new(0.5, 0.5)
	slashAccent.Position = UDim2.fromScale(0.620, 0.5)
	slashAccent.Size = UDim2.fromScale(0.010, 1.5)
	slashAccent.Rotation = 11
	slashAccent.BackgroundColor3 = COLORS.Gold
	slashAccent.BackgroundTransparency = 0.25
	slashAccent.BorderSizePixel = 0
	slashAccent.ZIndex = 1
	slashAccent.Parent = root

	-- Subtle halftone dots on the top & bottom of the comic backdrop
	SuperheroTheme.addHalftoneStrip(root, 26, false, 0.90)
	SuperheroTheme.addHalftoneStrip(root, 26, true, 0.90)

	-- Mobile-first left-edge "<" back tab button (replaces top-left button covered by Roblox topbar)
	local backButton = SuperheroTheme.sideBackButton({
		name = "ReturnButton",
		position = UDim2.fromScale(0.004, 0.5),
		size = UDim2.fromScale(0.046, 0.116),
		anchor = Vector2.new(0, 0.5),
		parent = root,
		zIndex = 12,
	})

	-- === TOP BAR === (placed on the right two-thirds, completely clear of Roblox mobile topbar)
	-- Form switcher tabs: BASE FORM | ASCENDED
	local baseTab = SuperheroTheme.arcadeButton({
		name = "BaseFormTab",
		text = "BASE FORM",
		position = UDim2.fromScale(0.32, 0.025),
		size = UDim2.fromScale(0.145, 0.072),
		parent = root,
		palette = PAL_FORM_ACTIVE,
		zIndex = 8,
	})
	local ascendTab = SuperheroTheme.arcadeButton({
		name = "AscendedTab",
		text = "ASCENDED",
		position = UDim2.fromScale(0.475, 0.025),
		size = UDim2.fromScale(0.145, 0.072),
		parent = root,
		palette = PAL_BACK,
		icon = UiIcons.Lock,
		zIndex = 8,
	})

	-- Top-right live currency strip (Gems + S/M/L Scrolls)
	local currencyBar = Instance.new("Frame")
	currencyBar.Name = "Currencies"
	currencyBar.BackgroundColor3 = COLORS.Inset
	currencyBar.BackgroundTransparency = 0.15
	currencyBar.BorderSizePixel = 0
	currencyBar.AnchorPoint = Vector2.new(1, 0)
	currencyBar.Position = UDim2.fromScale(0.98, 0.025)
	currencyBar.Size = UDim2.fromScale(0.34, 0.072)
	currencyBar.ZIndex = 8
	currencyBar.Parent = root
	SuperheroTheme.stroke(currencyBar, COLORS.Gold, 2)

	local gemIcon = SuperheroTheme.icon(
		"GemIcon",
		UiIcons.Gem,
		UDim2.fromScale(0.03, 0.5),
		UDim2.fromScale(0.10, 0.72),
		currencyBar,
		true
	)
	gemIcon.AnchorPoint = Vector2.new(0, 0.5)
	gemIcon.ZIndex = 9
	local gemsLabel = SuperheroTheme.text(
		"Gems",
		"0",
		COLORS.White,
		UDim2.fromScale(0.12, 0.14),
		UDim2.fromScale(0.22, 0.72),
		currencyBar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 9 }
	)

	local scrollCounts: { [string]: TextLabel } = {}
	for idx, kind in HeroStats.SCROLL_ORDER do
		local x = 0.36 + (idx - 1) * 0.21
		local scrollIcon = SuperheroTheme.icon(
			`Scroll_{kind}`,
			UiIcons.Scrolls[kind] or "",
			UDim2.fromScale(x, 0.5),
			UDim2.fromScale(0.08, 0.78),
			currencyBar,
			true
		)
		scrollIcon.AnchorPoint = Vector2.new(0, 0.5)
		scrollIcon.ZIndex = 9
		scrollCounts[kind] = SuperheroTheme.text(
			"Count",
			"0",
			COLORS.White,
			UDim2.fromScale(x + 0.085, 0.14),
			UDim2.fromScale(0.12, 0.72),
			currencyBar,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
		)
	end

	-- === LEFT IDENTITY & ULTIMATE COLUMN ===
	local leftCol = Instance.new("Frame")
	leftCol.Name = "LeftColumn"
	leftCol.BackgroundTransparency = 1
	leftCol.Position = UDim2.fromScale(0.060, 0.160)
	leftCol.Size = UDim2.fromScale(0.264, 0.808)
	leftCol.ZIndex = 6
	leftCol.Parent = root

	local rarityTag = SuperheroTheme.rarityBadge({
		name = "RarityTag",
		position = UDim2.fromScale(0, 0.0),
		size = UDim2.fromScale(0.46, 0.062),
		parent = leftCol,
		cornerPixels = 3,
		strokeThickness = 2,
		textStrokeThickness = 1.6,
		zIndex = 7,
	})

	local setGrade = SuperheroTheme.heroGradeBadge(leftCol, UDim2.fromScale(0.49, 0), UDim2.fromScale(0.16, 0.062), 7)

	local starsRow = Instance.new("Frame")
	starsRow.Name = "Stars"
	starsRow.BackgroundTransparency = 1
	starsRow.Position = UDim2.fromScale(0, 0.075)
	starsRow.Size = UDim2.fromScale(0.75, 0.052)
	starsRow.ZIndex = 7
	starsRow.Parent = leftCol
	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
	starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starsLayout.Padding = UDim.new(0, 2)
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
		star.ZIndex = 7
		table.insert(stars, star)
	end

	local nameLabel = SuperheroTheme.text(
		"HeroName",
		"HERO",
		COLORS.White,
		UDim2.fromScale(0, 0.135),
		UDim2.fromScale(1, 0.115),
		leftCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.6, zIndex = 7 }
	)

	local subLabel = SuperheroTheme.text(
		"Subtitle",
		"FIGHTER • MELEE",
		COLORS.CrimsonLight,
		UDim2.fromScale(0, 0.255),
		UDim2.fromScale(1, 0.048),
		leftCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 7 }
	)

	-- 3-column CLASS | RANGE | GRADE spec bar (inspired by reference image 1!)
	local specBar = Instance.new("Frame")
	specBar.Name = "SpecBar"
	specBar.BackgroundColor3 = COLORS.Inset
	specBar.BackgroundTransparency = 0.25
	specBar.BorderSizePixel = 0
	specBar.Position = UDim2.fromScale(0, 0.335)
	specBar.Size = UDim2.fromScale(1, 0.125)
	specBar.ZIndex = 6
	specBar.Parent = leftCol
	SuperheroTheme.stroke(specBar, COLORS.Steel, 1.5)

	local SPEC_COLUMNS = 4
	local columnWidth = 1 / SPEC_COLUMNS
	local function makeSpecCell(title: string, colIdx: number): TextLabel
		local x = colIdx * columnWidth
		SuperheroTheme.text(
			`{title}Tag`,
			title,
			COLORS.Muted,
			UDim2.fromScale(x + 0.015, 0.10),
			UDim2.fromScale(columnWidth - 0.03, 0.32),
			specBar,
			{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 7 }
		)
		if colIdx > 0 then
			local sep = Instance.new("Frame")
			sep.BackgroundColor3 = COLORS.Steel
			sep.BackgroundTransparency = 0.5
			sep.BorderSizePixel = 0
			sep.Position = UDim2.fromScale(x, 0.18)
			sep.Size = UDim2.new(0, 1, 0.64, 0)
			sep.ZIndex = 7
			sep.Parent = specBar
		end
		return SuperheroTheme.text(
			`{title}Val`,
			"--",
			COLORS.White,
			UDim2.fromScale(x + 0.015, 0.48),
			UDim2.fromScale(columnWidth - 0.03, 0.42),
			specBar,
			{ align = Enum.TextXAlignment.Center, strokeThickness = 1.5, zIndex = 7 }
		)
	end
	local specClass = makeSpecCell("CLASS", 0)
	local specOrigin = makeSpecCell("ORIGIN", 1)
	local specRange = makeSpecCell("RANGE", 2)
	local specGrade = makeSpecCell("GRADE", 3)
	-- The origin's value is its icon and name, and tapping it opens the origins ring.
	specOrigin.Position = UDim2.fromScale(columnWidth + 0.075, 0.48)
	specOrigin.Size = UDim2.fromScale(columnWidth - 0.085, 0.42)
	specOrigin.TextXAlignment = Enum.TextXAlignment.Left
	local specOriginIcon = SuperheroTheme.icon(
		"OriginIcon",
		"",
		UDim2.fromScale(columnWidth + 0.012, 0.69),
		UDim2.fromScale(0.06, 0.5),
		specBar,
		true
	)
	specOriginIcon.AnchorPoint = Vector2.new(0, 0.5)
	specOriginIcon.ZIndex = 7
	local specOriginButton = Instance.new("TextButton")
	specOriginButton.Name = "OriginButton"
	specOriginButton.Text = ""
	specOriginButton.BackgroundTransparency = 1
	specOriginButton.Position = UDim2.fromScale(columnWidth, 0)
	specOriginButton.Size = UDim2.fromScale(columnWidth, 1)
	specOriginButton.ZIndex = 8
	specOriginButton.Parent = specBar

	-- Tactile [ULTIMATE | PASSIVE] tab bar + chunky 3D BOND arcade button right beside it!
	local ultHeader = Instance.new("Frame")
	ultHeader.Name = "UltHeader"
	ultHeader.BackgroundTransparency = 1
	ultHeader.Position = UDim2.fromScale(0, 0.484)
	ultHeader.Size = UDim2.fromScale(1, 0.074)
	ultHeader.ZIndex = 6
	ultHeader.Parent = leftCol

	local bondButton = Instance.new("TextButton")
	bondButton.Name = "BondButton"
	bondButton.Text = ""
	bondButton.AutoButtonColor = false
	bondButton.BackgroundTransparency = 1
	bondButton.AnchorPoint = Vector2.new(0.5, 0.5)
	bondButton.Position = UDim2.fromScale(0.77, 0.5)
	bondButton.Size = UDim2.fromScale(0.46, 0.96)
	bondButton.ZIndex = 7
	bondButton.Parent = ultHeader

	local bondScale = Instance.new("UIScale")
	bondScale.Parent = bondButton

	local bondShadow = Instance.new("Frame")
	bondShadow.Name = "Shadow"
	bondShadow.BackgroundColor3 = COLORS.Ink
	bondShadow.BackgroundTransparency = 0.35
	bondShadow.BorderSizePixel = 0
	bondShadow.Position = UDim2.fromOffset(2, 3)
	bondShadow.Size = UDim2.fromScale(1, 1)
	bondShadow.ZIndex = 7
	bondShadow.Parent = bondButton
	SuperheroTheme.corner(bondShadow, 4)

	local bondFace = Instance.new("Frame")
	bondFace.Name = "Face"
	bondFace.BackgroundColor3 = COLORS.White
	bondFace.BorderSizePixel = 0
	bondFace.Size = UDim2.fromScale(1, 1)
	bondFace.ClipsDescendants = true
	bondFace.ZIndex = 8
	bondFace.Parent = bondButton
	SuperheroTheme.corner(bondFace, 4)
	local bondFaceGrad =
		SuperheroTheme.gradient(bondFace, Color3.fromRGB(224, 62, 138), Color3.fromRGB(118, 22, 74), 90)
	local bondStroke = SuperheroTheme.stroke(bondFace, Color3.fromRGB(255, 132, 194), 1.8)

	local bondGleam = Instance.new("Frame")
	bondGleam.Name = "Gleam"
	bondGleam.BackgroundColor3 = COLORS.White
	bondGleam.BackgroundTransparency = 0.7
	bondGleam.BorderSizePixel = 0
	bondGleam.Size = UDim2.new(1, 0, 0, 2)
	bondGleam.ZIndex = 9
	bondGleam.Parent = bondFace

	local bondIcon = SuperheroTheme.icon(
		"Icon",
		UiIcons.Bond,
		UDim2.fromScale(0.035, 0.5),
		UDim2.fromScale(0.20, 0.78),
		bondFace,
		true
	)
	bondIcon.AnchorPoint = Vector2.new(0, 0.5)
	bondIcon.ZIndex = 9

	local bondLabel = SuperheroTheme.text(
		"Label",
		"BOND LV 1",
		COLORS.White,
		UDim2.fromScale(0.24, 0.08),
		UDim2.fromScale(0.60, 0.50),
		bondFace,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 9 }
	)

	local bondTrack = Instance.new("Frame")
	bondTrack.Name = "Track"
	bondTrack.BackgroundColor3 = COLORS.Track
	bondTrack.BorderSizePixel = 0
	bondTrack.Position = UDim2.fromScale(0.24, 0.66)
	bondTrack.Size = UDim2.fromScale(0.58, 0.22)
	bondTrack.ZIndex = 9
	bondTrack.Parent = bondFace
	SuperheroTheme.corner(bondTrack, 2)
	SuperheroTheme.stroke(bondTrack, COLORS.Ink, 1.1)

	local bondBarFill = Instance.new("Frame")
	bondBarFill.Name = "Fill"
	bondBarFill.BackgroundColor3 = Color3.fromRGB(255, 146, 204)
	bondBarFill.BorderSizePixel = 0
	bondBarFill.Size = UDim2.fromScale(0, 1)
	bondBarFill.ZIndex = 10
	bondBarFill.Parent = bondTrack
	SuperheroTheme.corner(bondBarFill, 2)

	-- Clear ">" chevron affordance on right edge of Bond button
	SuperheroTheme.text(
		"Arrow",
		">",
		COLORS.White,
		UDim2.fromScale(0.84, 0.14),
		UDim2.fromScale(0.13, 0.72),
		bondFace,
		{ strokeThickness = 1.8, zIndex = 9 }
	)

	bondButton.MouseEnter:Connect(function()
		SoundPlayer.play("ui_hover")
		TweenService:Create(bondScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.04 }):Play()
		bondFace.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	end)
	bondButton.MouseLeave:Connect(function()
		TweenService:Create(bondScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		bondFace.Position = UDim2.fromOffset(0, 0)
		bondFace.BackgroundColor3 = Color3.fromRGB(244, 244, 250)
	end)
	bondButton.MouseButton1Down:Connect(function()
		bondFace.Position = UDim2.fromOffset(0, 2)
	end)
	bondButton.MouseButton1Up:Connect(function()
		bondFace.Position = UDim2.fromOffset(0, 0)
	end)
	bondFace.BackgroundColor3 = Color3.fromRGB(244, 244, 250)

	local ultCard = Instance.new("Frame")
	ultCard.Name = "UltCard"
	ultCard.BackgroundColor3 = COLORS.Inset
	ultCard.BackgroundTransparency = 0.15
	ultCard.BorderSizePixel = 0
	ultCard.Position = UDim2.fromScale(0, 0.570)
	ultCard.Size = UDim2.fromScale(1, 0.273)
	ultCard.ZIndex = 6
	ultCard.Parent = leftCol
	local ultCardStroke = SuperheroTheme.stroke(ultCard, COLORS.Gold, 1.8)

	local ultBolt = SuperheroTheme.icon(
		"Bolt",
		UiIcons.Power,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.14, 0.26),
		ultCard,
		true
	)
	ultBolt.ZIndex = 7

	local ultName = SuperheroTheme.text(
		"UltName",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.18, 0.09),
		UDim2.fromScale(0.78, 0.26),
		ultCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 7 }
	)

	local ultDesc = SuperheroTheme.text(
		"UltDesc",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.40),
		UDim2.fromScale(0.90, 0.54),
		ultCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 7 }
	)
	ultDesc.TextWrapped = true
	ultDesc.TextYAlignment = Enum.TextYAlignment.Top
	local abilitySwitch = AbilitySwitch.new({
		card = ultHeader,
		nameLabel = ultName,
		descLabel = ultDesc,
		position = UDim2.fromScale(0, 0.02),
		size = UDim2.fromScale(0.52, 0.96),
		zIndex = 8,
		ultimateLabel = "ULT",
		passiveLabel = "PASSIVE",
		onChange = function(side: AbilitySwitch.Side)
			ultCardStroke.Color = if side == "Passive"
				then COLORS.PurpleLight
				elseif side == "TeamUp" then COLORS.Cyan
				else COLORS.Gold
			ultBolt.Image = if side == "Passive"
				then UiIcons.Spark
				elseif side == "TeamUp" then UiIcons.Bond
				else UiIcons.Power
		end,
		onTeamUp = callbacks.onShowTeamUp,
	})

	-- Bottom-left REMOVE / EQUIP button
	local teamButton = SuperheroTheme.arcadeButton({
		name = "TeamButton",
		text = "REMOVE FROM TEAM",
		position = UDim2.fromScale(0, 0.875),
		size = UDim2.fromScale(1, 0.125),
		parent = leftCol,
		palette = PAL_REMOVE,
		zIndex = 7,
	})

	-- === CENTER FULL-BODY HERO SPOTLIGHT ===
	local stage = Instance.new("Frame")
	stage.Name = "HeroSpotlight"
	stage.BackgroundTransparency = 1
	stage.Position = UDim2.fromScale(0.332, 0.12)
	stage.Size = UDim2.fromScale(0.296, 0.84)
	stage.ZIndex = 5
	stage.Parent = root

	local heroImage =
		SuperheroTheme.icon("HeroSprite", "", UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.95, 0.78), stage, false)
	heroImage.AnchorPoint = Vector2.new(0.5, 0.5)
	heroImage.ZIndex = 6

	local heroScale = Instance.new("UIScale")
	heroScale.Parent = heroImage

	-- SKINS, under the hero's feet (shown for a hero that has any).
	local skinsButton = SuperheroTheme.arcadeButton({
		name = "SkinsButton",
		text = "SKINS",
		position = UDim2.fromScale(0.5, 1),
		size = UDim2.fromScale(0.56, 0.092),
		anchor = Vector2.new(0.5, 1),
		parent = stage,
		palette = PAL_FORM_ACTIVE,
		zIndex = 9,
	})

	-- Ascended silhouette lock overlay (visible when previewing ASCENDED form!)
	local ascendOverlay = Instance.new("Frame")
	ascendOverlay.Name = "AscendOverlay"
	ascendOverlay.BackgroundTransparency = 1
	ascendOverlay.Size = UDim2.fromScale(1, 1)
	ascendOverlay.Visible = false
	ascendOverlay.ZIndex = 8
	ascendOverlay.Parent = stage

	local lockBadge = SuperheroTheme.icon(
		"AscendLock",
		UiIcons.Lock,
		UDim2.fromScale(0.5, 0.44),
		UDim2.fromScale(0.28, 0.22),
		ascendOverlay,
		true
	)
	lockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	lockBadge.ZIndex = 9

	local revealTag = SuperheroTheme.text(
		"RevealTag",
		"ASCEND TO REVEAL",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.60),
		UDim2.fromScale(0.88, 0.095),
		ascendOverlay,
		{ strokeThickness = 2.2, zIndex = 9 }
	)
	revealTag.BackgroundTransparency = 0.18
	revealTag.BackgroundColor3 = COLORS.Ink
	SuperheroTheme.stroke(revealTag, COLORS.PurpleLight, 2)
	local revealPad = Instance.new("UIPadding")
	revealPad.PaddingLeft = UDim.new(0, 8)
	revealPad.PaddingRight = UDim.new(0, 8)
	revealPad.PaddingTop = UDim.new(0, 3)
	revealPad.PaddingBottom = UDim.new(0, 3)
	revealPad.Parent = revealTag

	SuperheroTheme.text(
		"RevealSub",
		`NEW HERO FORM  •  LEVEL {HeroStats.ASCEND_LEVEL}`,
		COLORS.PurpleLight,
		UDim2.fromScale(0.06, 0.715),
		UDim2.fromScale(0.88, 0.055),
		ascendOverlay,
		{ strokeThickness = 1.6, zIndex = 9 }
	)

	-- === RIGHT STATS, GEAR & UPGRADE COLUMN ===
	local rightCol = Instance.new("Frame")
	rightCol.Name = "RightColumn"
	rightCol.BackgroundTransparency = 1
	rightCol.Position = UDim2.fromScale(0.642, 0.13)
	rightCol.Size = UDim2.fromScale(0.338, 0.835)
	rightCol.ZIndex = 6
	rightCol.Parent = root

	-- Level & XP bar
	local levelLabel = SuperheroTheme.text(
		"Level",
		"LV. 1",
		COLORS.White,
		UDim2.fromScale(0, 0.0),
		UDim2.fromScale(0.42, 0.085),
		rightCol,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 7 }
	)
	local xpText = SuperheroTheme.text(
		"XpText",
		"0 / 100 XP",
		COLORS.OffWhite,
		UDim2.fromScale(0.42, 0.025),
		UDim2.fromScale(0.58, 0.052),
		rightCol,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 7 }
	)
	local xpMeter = SuperheroTheme.meter({
		name = "XpBar",
		position = UDim2.fromScale(0, 0.095),
		size = UDim2.fromScale(1, 0.036),
		parent = rightCol,
		fillLight = COLORS.GoldLight,
		fillMain = COLORS.Amber,
		zIndex = 7,
	})

	-- STATS header + 5 stat rows with green NEXT LEVEL deltas
	local statsHeader = Instance.new("Frame")
	statsHeader.Name = "StatsHeader"
	statsHeader.BackgroundTransparency = 1
	statsHeader.Position = UDim2.fromScale(0, 0.155)
	statsHeader.Size = UDim2.fromScale(1, 0.055)
	statsHeader.ZIndex = 6
	statsHeader.Parent = rightCol
	makeSectionPill("STATS", COLORS.Crimson, statsHeader)

	local deltaHeader = SuperheroTheme.text(
		"DeltaHeader",
		"NEXT LEVEL",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.675, 0.12),
		UDim2.fromScale(0.325, 0.76),
		statsHeader,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 7 }
	)

	local statsList = Instance.new("Frame")
	statsList.Name = "StatsList"
	statsList.BackgroundTransparency = 1
	statsList.Position = UDim2.fromScale(0, 0.22)
	statsList.Size = UDim2.fromScale(1, 0.305)
	statsList.ZIndex = 6
	statsList.Parent = rightCol

	local statPower = makeStatRow(statsList, "PowerRow", UiIcons.Power, "POWER", 0.00)
	local statHealth = makeStatRow(statsList, "HealthRow", UiIcons.Hp, "HEALTH", 0.205)
	local statAttack = makeStatRow(statsList, "AttackRow", UiIcons.Atk, "ATTACK", 0.41)
	local statSpeed = makeStatRow(statsList, "SpeedRow", UiIcons.Speed, "ATK SPEED", 0.615)
	local statCrit = makeStatRow(statsList, "CritRow", UiIcons.Crit, "CRIT RATE", 0.82)

	-- GEAR section: weapon, armor and accessory, and the emblem.
	local gearHeader = Instance.new("Frame")
	gearHeader.Name = "GearHeader"
	gearHeader.BackgroundTransparency = 1
	gearHeader.Position = UDim2.fromScale(0, 0.55)
	gearHeader.Size = UDim2.fromScale(1, 0.055)
	gearHeader.ZIndex = 6
	gearHeader.Parent = rightCol
	makeSectionPill("GEAR", COLORS.Cobalt, gearHeader)

	local gearMeta = SuperheroTheme.text(
		"GearMeta",
		"0 / 3 EQUIPPED",
		COLORS.Muted,
		UDim2.fromScale(0.40, 0.14),
		UDim2.fromScale(0.60, 0.72),
		gearHeader,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 7 }
	)

	local gearRow = Instance.new("Frame")
	gearRow.Name = "GearRow"
	gearRow.BackgroundColor3 = COLORS.Inset
	gearRow.BackgroundTransparency = 0.25
	gearRow.BorderSizePixel = 0
	gearRow.Position = UDim2.fromScale(0, 0.615)
	gearRow.Size = UDim2.fromScale(1, 0.165)
	gearRow.ZIndex = 6
	gearRow.Parent = rightCol
	SuperheroTheme.stroke(gearRow, COLORS.Steel, 1.5)

	local detail: HeroDetailView
	local gearSlots: { GearSlotView } = {}

	for idx, slotName in GEAR_SLOT_NAMES do
		local slotBtn = Instance.new("TextButton")
		slotBtn.Name = `GearSlot{idx}`
		slotBtn.Text = ""
		slotBtn.AutoButtonColor = false
		slotBtn.BackgroundColor3 = COLORS.Track
		slotBtn.BorderSizePixel = 0
		slotBtn.Position = UDim2.fromScale(0.025 + (idx - 1) * 0.242, 0.10)
		slotBtn.Size = UDim2.fromScale(0.222, 0.80)
		slotBtn.ZIndex = 7
		slotBtn.Parent = gearRow
		SuperheroTheme.stroke(slotBtn, COLORS.SteelDeep, 1.8)

		-- Colored rarity/slot bottom bar accent
		local accent = Instance.new("Frame")
		accent.Name = "Accent"
		accent.BackgroundColor3 = COLORS.Steel
		accent.BorderSizePixel = 0
		accent.Position = UDim2.new(0, 0, 1, -3)
		accent.Size = UDim2.new(1, 0, 0, 3)
		accent.ZIndex = 8
		accent.Parent = slotBtn

		local lock = SuperheroTheme.icon(
			"Lock",
			UiIcons.Lock,
			UDim2.fromScale(0.5, 0.40),
			UDim2.fromScale(0.45, 0.45),
			slotBtn,
			true
		)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.ImageTransparency = 0.35
		lock.ZIndex = 8

		-- An empty slot the hero can fill.
		local plus = SuperheroTheme.text(
			"Plus",
			"+",
			COLORS.Steel,
			UDim2.fromScale(0.5, 0.40),
			UDim2.fromScale(0.5, 0.5),
			slotBtn,
			{ strokeThickness = 1.6, zIndex = 8 }
		)
		plus.AnchorPoint = Vector2.new(0.5, 0.5)
		plus.Visible = false

		-- The worn piece and its grade.
		local icon =
			SuperheroTheme.icon("Gear", "", UDim2.fromScale(0.5, 0.39), UDim2.fromScale(0.7, 0.62), slotBtn, true)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Visible = false
		icon.ZIndex = 8

		local gradeBadge = Instance.new("Frame")
		gradeBadge.Name = "Grade"
		gradeBadge.Position = UDim2.fromScale(0.05, 0.05)
		gradeBadge.Size = UDim2.fromScale(0.3, 0.28)
		gradeBadge.BackgroundColor3 = MenuKit.GRADE_COLORS.S
		gradeBadge.BorderSizePixel = 0
		gradeBadge.Visible = false
		gradeBadge.ZIndex = 9
		gradeBadge.Parent = slotBtn
		SuperheroTheme.corner(gradeBadge, 2)
		SuperheroTheme.stroke(gradeBadge, COLORS.Ink, 1.2)
		local gradeText = SuperheroTheme.text(
			"Letter",
			"S",
			COLORS.White,
			UDim2.fromScale(0.05, 0.06),
			UDim2.fromScale(0.9, 0.88),
			gradeBadge,
			{ strokeThickness = 1.2, zIndex = 10 }
		)

		table.insert(gearSlots, {
			accent = accent,
			lock = lock,
			plus = plus,
			icon = icon,
			gradeBadge = gradeBadge,
			gradeText = gradeText,
		})

		SuperheroTheme.text(
			"SlotName",
			slotName,
			COLORS.Muted,
			UDim2.fromScale(0.06, 0.70),
			UDim2.fromScale(0.88, 0.24),
			slotBtn,
			{ strokeThickness = 1.2, zIndex = 8 }
		)

		slotBtn.Activated:Connect(function()
			local slot = GEAR_SLOTS[idx]
			local heroId = detail.heroId
			local view = detail.view
			if heroId == nil or view == nil or view.heroes[heroId] == nil then
				SoundPlayer.play("ui_error")
				showToast(
					detail,
					if slot == nil then "RECRUIT THIS HERO TO ROLL EMBLEMS!" else "RECRUIT THIS HERO TO EQUIP GEAR!"
				)
			elseif slot == nil then
				detail.callbacks.onOpenEmblems(heroId)
			else
				GearPicker.open(detail.gearPicker, heroId, slot, view)
			end
		end)
	end

	-- Bottom Action Row: LEVEL UP (Gold) + ASCEND (Purple/Locked)
	local levelUpButton = SuperheroTheme.arcadeButton({
		name = "LevelUpButton",
		text = "LEVEL UP",
		position = UDim2.fromScale(0, 0.815),
		size = UDim2.fromScale(0.56, 0.13),
		parent = rightCol,
		palette = PAL_FORM_ACTIVE,
		zIndex = 7,
	})
	local costLabel = SuperheroTheme.text(
		"Cost",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0, 0.95),
		UDim2.fromScale(0.56, 0.05),
		rightCol,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 7 }
	)

	local ascendButton = SuperheroTheme.arcadeButton({
		name = "AscendButton",
		text = "ASCEND",
		position = UDim2.fromScale(0.59, 0.815),
		size = UDim2.fromScale(0.41, 0.13),
		parent = rightCol,
		palette = PAL_ASCEND_ACTIVE,
		zIndex = 7,
	})
	local ascendNote = SuperheroTheme.text(
		"AscendNote",
		"NEW FORM • SOON",
		COLORS.PurpleLight,
		UDim2.fromScale(0.59, 0.95),
		UDim2.fromScale(0.41, 0.05),
		rightCol,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.2, zIndex = 7 }
	)

	-- Floating bottom-center toast for upcoming features (Gear / Ascension)
	local toastLabel = SuperheroTheme.text(
		"Toast",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.48, 0.915),
		UDim2.fromScale(0.32, 0.055),
		root,
		{ strokeThickness = 1.8, zIndex = 14 }
	)
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.BackgroundTransparency = 0.15
	toastLabel.BackgroundColor3 = COLORS.Ink
	toastLabel.Visible = false
	SuperheroTheme.stroke(toastLabel, COLORS.Gold, 1.5)

	-- The STATS panel (every stat, its cap and overcap), over everything else here.
	local statsPanel = StatsPanel.create(root)
	local allStatsButton = SuperheroTheme.arcadeButton({
		name = "AllStatsButton",
		text = "ALL STATS",
		position = UDim2.fromScale(0.355, 0.02),
		size = UDim2.fromScale(0.295, 0.96),
		parent = statsHeader,
		palette = {
			top = COLORS.CyanLight,
			mid = COLORS.Cyan,
			deep = COLORS.Cobalt,
			text = COLORS.White,
		},
		zIndex = 7,
	})

	-- The gear picker, over everything else here.
	local gearPicker = GearPicker.create(root, {
		onEquip = function(id: number, heroId: string)
			callbacks.onGearEquip(id, heroId)
		end,
		onUnequip = function(id: number)
			callbacks.onGearUnequip(id)
		end,
		onSell = function(ids: { number })
			callbacks.onGearSell(ids)
		end,
	})

	detail = {
		callbacks = callbacks,
		root = root,
		scale = scale,
		slashSlab = slashSlab,
		slashGradient = slashGradient,
		slashAccent = slashAccent,
		slashFlash = slashFlash,
		energyWave = energyWave,
		speedLines = speedLines,
		energySparks = energySparks,
		animConn = nil,
		animTime = 0,
		baseTab = baseTab,
		ascendTab = ascendTab,
		gemsLabel = gemsLabel,
		scrollCounts = scrollCounts,
		rarityTag = rarityTag,
		setGrade = setGrade,
		stars = stars,
		nameLabel = nameLabel,
		subLabel = subLabel,
		specClass = specClass,
		specOrigin = specOrigin,
		specOriginIcon = specOriginIcon,
		specRange = specRange,
		specGrade = specGrade,
		ultName = ultName,
		ultDesc = ultDesc,
		abilitySwitch = abilitySwitch,
		bondButton = bondButton,
		bondFaceGrad = bondFaceGrad,
		bondStroke = bondStroke,
		bondLabel = bondLabel,
		bondBarFill = bondBarFill,
		teamButton = teamButton,
		heroImage = heroImage,
		heroScale = heroScale,
		skinsButton = skinsButton,
		ascendOverlay = ascendOverlay,
		levelLabel = levelLabel,
		xpText = xpText,
		xpMeter = xpMeter,
		deltaHeader = deltaHeader,
		statPower = statPower,
		statHealth = statHealth,
		statAttack = statAttack,
		statSpeed = statSpeed,
		statCrit = statCrit,
		gearMeta = gearMeta,
		gearSlots = gearSlots,
		gearPicker = gearPicker,
		statsPanel = statsPanel,
		levelUpButton = levelUpButton,
		costLabel = costLabel,
		ascendButton = ascendButton,
		ascendNote = ascendNote,
		toastLabel = toastLabel,
		toastVersion = 0,
		heroId = nil,
		form = "Base",
		view = nil,
		draftTeam = {},
		canLevelUp = false,
	}

	allStatsButton.root.Activated:Connect(function()
		local view = detail.view
		local heroId = detail.heroId
		if view == nil or heroId == nil then
			return
		end
		StatsPanel.open(statsPanel)
		refresh(detail)
	end)
	backButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_modal_close")
		stopBannerAnim(detail)
		GearPicker.close(gearPicker, true)
		StatsPanel.close(statsPanel)
		root.Visible = false
		callbacks.onClose()
	end)
	baseTab.root.Activated:Connect(function()
		if detail.form ~= "Base" then
			SoundPlayer.play("ui_tab")
			detail.form = "Base"
			refresh(detail)
			playBannerSlam(detail)
		end
	end)
	ascendTab.root.Activated:Connect(function()
		if detail.form ~= "Ascended" then
			SoundPlayer.play("ui_tab")
			detail.form = "Ascended"
			refresh(detail)
			playBannerSlam(detail)
		end
	end)
	teamButton.root.Activated:Connect(function()
		if detail.heroId then
			callbacks.onEquipToggle(detail.heroId)
		end
	end)
	specOriginButton.Activated:Connect(function()
		local heroId = detail.heroId
		if heroId then
			callbacks.onShowOrigin(HeroDefinitions[heroId].origin)
		end
	end)
	bondButton.Activated:Connect(function()
		local heroId = detail.heroId
		if heroId and detail.view and detail.view.heroes[heroId] then
			callbacks.onOpenBond(heroId)
		end
	end)
	skinsButton.root.Activated:Connect(function()
		if detail.heroId then
			callbacks.onOpenSkins(detail.heroId)
		end
	end)
	levelUpButton.root.Activated:Connect(function()
		if detail.heroId and detail.canLevelUp then
			callbacks.onLevelUp(detail.heroId)
		else
			SoundPlayer.play("ui_error")
		end
	end)
	ascendButton.root.Activated:Connect(function()
		local heroId = detail.heroId
		local view = detail.view
		if heroId == nil or view == nil then
			return
		end
		local switched = detail.form ~= "Ascended"
		detail.form = "Ascended"
		refresh(detail)
		if switched then
			playBannerSlam(detail)
		end
		local hero = view.heroes[heroId]
		if hero and hero.ascended then
			return
		end
		local problem = HeroStats.ascendProblem(heroId, hero, view.gems)
		if problem == nil or problem == "NOT ENOUGH GEMS" then
			-- The popup says what it costs and what the player has.
			callbacks.onAscend(heroId)
		else
			SoundPlayer.play("ui_error")
			showToast(detail, problem)
		end
	end)

	PixelCanvas.onTopbarChanged(parent, function(safeLeftX: number, safeBottomY: number)
		local leftStart = math.max(0.32, safeLeftX + 0.015)
		local rightEnd = 0.98
		local gap = 0.010
		local avail = math.max(rightEnd - leftStart - gap * 2, 0.45)
		local tabW = math.min(0.145, avail * 0.225)
		local currencyW = math.min(0.34, avail - tabW * 2)
		baseTab.root.Position = UDim2.fromScale(leftStart, 0.025)
		baseTab.root.Size = UDim2.fromScale(tabW, 0.072)
		ascendTab.root.Position = UDim2.fromScale(leftStart + tabW + gap, 0.025)
		ascendTab.root.Size = UDim2.fromScale(tabW, 0.072)
		currencyBar.Position = UDim2.fromScale(rightEnd, 0.025)
		currencyBar.Size = UDim2.fromScale(currencyW, 0.072)

		local colTop = math.max(0.160, safeBottomY + 0.016)
		leftCol.Position = UDim2.fromScale(0.060, colTop)
		leftCol.Size = UDim2.fromScale(0.264, 0.968 - colTop)
	end)

	return detail
end

function HeroDetailView.open(
	detail: HeroDetailView,
	heroId: string,
	view: PlayerView,
	draftTeam: { string },
	initialForm: ("Base" | "Ascended")?
)
	detail.heroId = heroId
	-- An ascended hero opens on its ascended form.
	local hero = view.heroes[heroId]
	detail.form = initialForm or (if hero and hero.ascended then "Ascended" else "Base")
	detail.view = view
	detail.draftTeam = draftTeam
	detail.toastLabel.Visible = false
	refresh(detail)
	detail.root.Visible = true
	detail.scale.Scale = 0.94
	TweenService:Create(detail.scale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	playBannerSlam(detail)
	startBannerAnim(detail)
end

function HeroDetailView.close(detail: HeroDetailView)
	stopBannerAnim(detail)
	GearPicker.close(detail.gearPicker, true)
	StatsPanel.close(detail.statsPanel)
	detail.root.Visible = false
end

function HeroDetailView.isOpen(detail: HeroDetailView): boolean
	return detail.root.Visible
end

function HeroDetailView.sync(detail: HeroDetailView, view: PlayerView, draftTeam: { string })
	local heroId = detail.heroId
	local before = if detail.view and heroId then detail.view.heroes[heroId] else nil
	local now = if heroId then view.heroes[heroId] else nil
	detail.view = view
	detail.draftTeam = draftTeam
	if detail.root.Visible then
		refresh(detail)
		-- It put a skin on or took it off: the new look slams in.
		if before and now and before.skin ~= now.skin then
			playBannerSlam(detail)
		end
	end
end

-- The server's answer to the gear picker (GearService): "Equipped", "Unequipped", "Sold" (with the
-- gems) or "Refused".
function HeroDetailView.gearAnswered(detail: HeroDetailView, kind: string, value: any)
	GearPicker.answered(detail.gearPicker, kind, value)
end

return HeroDetailView
