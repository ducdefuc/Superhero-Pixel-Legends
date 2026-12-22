--!strict
-- The CELESTIAL RUSH menu (PLAY > BOSS RUSH), built on Superhero Pixel Legends' 16-bit Comic-Tech
-- Arcade system (SuperheroTheme + CelestialTheme):
--   • Clean golden 9-slice CELESTIAL RUSH title plaque, top-left RULES button, top-right X close,
--     and left-edge "<" back tab returning to PLAY.
--   • Left 16-bit Celestial Plate (CelestialTheme.plate): defaults (unselected) to the organic
--     1-10 curved stardust Galaxy Path featuring each Celestial's bespoke spinning pixel galaxy
--     (zero square halos or square badges). Pressing any galaxy smoothly scrolls the Boss Gallery
--     to that Celestial and opens its Boss Dossier; pressing any Boss Pillar directly also opens
--     its Boss Dossier (with "< GALAXIES" or tapping the selected boss again returning to the map).
--   • Right Horizontal Boss Gallery: Comic-Tech metallic beveled Boss Pillars (matching PlayMenu's
--     mode cards), each with its Celestial's bespoke galaxy halo, true pixel-art floor energy ring,
--     full-body pixel portrait, and inlaid 4-cell Secret/Divine Reliquary Pedestal. Supports direct
--     drag-to-scroll (mouse & touch with inertia), mouse wheel, AND a chunky 16-bit clickable &
--     draggable pixel-art scrollbar cleanly below the cards.
--   • Bottom 16-bit Telemetry Plate (BEST RUN + 10 pips, pixel-art CELESTIAL SEED count, FIRST
--     FULL CLEAR BONUS) + START RUSH (transforms into a locked daily countdown after a cash-out or clear).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local CelestialTheme = require(script.Parent.CelestialTheme)

type PlayerView = PlayerDataTypes.PlayerView
type BossRushResult = PlayerDataTypes.BossRushResult
type Boss = BossRushDefinitions.Boss

local COLORS = CelestialTheme.COLORS
local BASE_COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)

local FOOTER = "FREE RETRIES  •  CLEAR ALL 10 TO KEEP GEAR"
-- How many tall boss pillars fit across the gallery viewport (~2.62 -> 2 full + 3rd peeking).
local VISIBLE_PILLARS = 2.62
-- Pointer movement (px) before a press inside the gallery becomes a drag-scroll instead of a tap.
local DRAG_THRESHOLD = 7

-- Organic, asymmetric 1-10 cosmic star-map coordinates (sweeping natural curves, NOT a rigid
-- left-right zig-zag). Each pair (i -> i+1) curves smoothly through GALAXY_CONTROLS[i].
local GALAXY_NODES: { Vector2 } = {
	Vector2.new(0.24, 0.08),
	Vector2.new(0.62, 0.14),
	Vector2.new(0.80, 0.25),
	Vector2.new(0.46, 0.34),
	Vector2.new(0.20, 0.44),
	Vector2.new(0.46, 0.54),
	Vector2.new(0.78, 0.63),
	Vector2.new(0.54, 0.73),
	Vector2.new(0.25, 0.82),
	Vector2.new(0.68, 0.91),
}

local GALAXY_CONTROLS: { Vector2 } = {
	Vector2.new(0.46, 0.06),
	Vector2.new(0.84, 0.16),
	Vector2.new(0.72, 0.34),
	Vector2.new(0.24, 0.35),
	Vector2.new(0.22, 0.54),
	Vector2.new(0.72, 0.53),
	Vector2.new(0.80, 0.72),
	Vector2.new(0.32, 0.73),
	Vector2.new(0.38, 0.93),
}

export type Callbacks = {
	-- START RUSH (or back to the run that's on).
	onStart: () -> (),
	onClose: () -> (),
	-- Left-edge "<" back tab: return to PlayMenu (falls back to onClose if omitted).
	onBack: (() -> ())?,
	-- The result's LEAVE: back to the Infinite run.
	onLeave: () -> (),
	onEdit: (() -> ())?,
	-- CRAFT on boss `number`'s Divine piece (the server answers: crafted, craftRefused).
	onCraft: (number: number) -> (),
}

type RarityCard = {
	plate: Frame,
	rimGradient: UIGradient,
	plateGradient: UIGradient,
	glow: Frame,
	icon: ImageLabel,
}

type DropSlot = {
	button: TextButton,
	card: RarityCard,
	chance: TextLabel,
	-- The piece's chance before 2x DROPS (nil for an empty slot); refreshPillars shows it with the
	-- player's passes counted.
	base: number?,
}

type BossPillar = {
	number: number,
	root: Frame,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	selectedTag: Frame,
	statusBadge: Frame,
	statusStroke: UIStroke,
	statusCheck: ImageLabel,
	statusLabel: TextLabel,
	-- What the boss adds to the pile, before VIP and 2x GEMS (refreshPillars counts them).
	gems: TextLabel,
	baseGems: number,
	drops: { DropSlot },
}

type GalaxyNode = {
	number: number,
	button: TextButton,
	ring: ImageLabel,
	galaxy: ImageLabel,
	numLabel: TextLabel,
	check: ImageLabel,
}

export type BossRushMenu = {
	callbacks: Callbacks,
	modal: SuperheroTheme.Modal,
	selected: number?,
	view: PlayerView?,
	-- Whether a Boss Rush run is being fought (START RUSH then says BACK TO RUSH).
	running: boolean,
	-- Suppresses tap activation on boss cards / drops right after a drag-scroll ends.
	suppressClickUntil: number,
	-- Left 16-bit Celestial Plate (unselected = organic Galaxy Path; selected = Boss Dossier).
	mapPage: Frame,
	dossierPage: Frame,
	galaxyNodes: { GalaxyNode },
	galaxyTrails: { { Frame } },
	-- Selected Boss Dossier elements.
	rankBox: Frame,
	rankLabel: TextLabel,
	levelLabel: TextLabel,
	roleBadge: Frame,
	roleLabel: TextLabel,
	nameLabel: TextLabel,
	titleLabel: TextLabel,
	recommendedLabel: TextLabel,
	teamLabel: TextLabel,
	powerMeter: SuperheroTheme.Meter,
	traitIcon: ImageLabel,
	traitLabel: TextLabel,
	specialIcon: ImageLabel,
	specialLabel: TextLabel,
	pileGemsLabel: TextLabel,
	pileOreLabel: TextLabel,
	pileTokensLabel: TextLabel,
	infoShade: TextButton,
	infoLabel: TextLabel,
	-- Horizontal Boss Gallery + 16-bit pixel-art scrollbar.
	galleryHolder: Frame,
	gallery: ScrollingFrame,
	pillars: { BossPillar },
	scrollTrack: TextButton,
	scrollThumb: TextButton,
	scrollThumbFace: ImageLabel,
	scrollTween: Tween?,
	-- Overlays: Rules popup + Item Inspect & Craft Divine popup.
	rulesShade: TextButton,
	itemShade: TextButton,
	itemCard: RarityCard,
	itemBadge: SuperheroTheme.RarityBadge,
	itemSource: TextLabel,
	itemName: TextLabel,
	itemChance: TextLabel,
	itemStats: TextLabel,
	itemPassive: TextLabel,
	itemAbility: TextLabel,
	itemGearId: string?,
	itemBossNumber: number?,
	craft: SuperheroTheme.ArcadeButton,
	-- Bottom Telemetry Plate & Start/Locked Cooldown CTA.
	bestLabel: TextLabel,
	bestPips: { Frame },
	seedTitleLabel: TextLabel,
	seedSubLabel: TextLabel,
	firstClearTitle: TextLabel,
	firstClearIcons: Frame,
	firstClearGems: TextLabel,
	firstClearOre: TextLabel,
	rulesGearTitle: TextLabel,
	footer: TextLabel,
	start: SuperheroTheme.ArcadeButton,
	startLockShade: Frame,
	startLockIcon: ImageLabel,
	startCooldownSub: TextLabel,
	toastVersion: number,
	-- Run Result modal.
	result: SuperheroTheme.Modal,
	resultBannerGrad: UIGradient,
	resultBannerStroke: UIStroke,
	resultTitle: TextLabel,
	resultCountPill: TextLabel,
	resultCountStroke: UIStroke,
	resultTagPill: Frame,
	resultTagStroke: UIStroke,
	resultTagText: TextLabel,
	resultPips: { Frame },
	resultRewardsRow: Frame,
	resultGemsTile: Frame,
	resultGemsVal: TextLabel,
	resultOreTile: Frame,
	resultOreVal: TextLabel,
	resultTokensTile: Frame,
	resultTokensVal: TextLabel,
	resultSeedTile: Frame,
	resultSeedVal: TextLabel,
	resultSeedSub: TextLabel,
	resultGearTray: Frame,
	resultGearHeader: TextLabel,
	resultGear: RarityCard,
	resultGearName: TextLabel,
	resultDefeatCard: Frame,
	resultDefeatTitle: TextLabel,
	resultDefeatPortrait: ImageLabel,
	resultEmptyBag: ImageLabel,
	resultNote: TextLabel,
	resultClock: TextLabel,
	dismiss: (() -> ())?,
	setResultActions: (BossRushResult) -> (),
}

local BossRushMenu = {}

local function box(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number, color: Color3?): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.BackgroundColor3 = color or COLORS.Cell
	made.BorderSizePixel = 0
	made.Position = position
	made.Size = size
	made.ZIndex = zIndex
	made.Parent = parent
	SuperheroTheme.corner(made, 3)
	return made
end

local function wrapped(label: TextLabel, maxSize: number): TextLabel
	label.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

local function compactPower(power: number): string
	if power >= 1000000 then
		return `{string.format("%.1f", power / 1000000)}M`
	elseif power >= 1000 then
		return `{math.round(power / 1000)}K`
	end
	return tostring(power)
end

local function buildRarityCard(holder: GuiObject, zIndex: number, iconInset: number, bottomReserve: number?): RarityCard
	holder.BackgroundColor3 = COLORS.White
	holder.BackgroundTransparency = 0
	local rimGradient = SuperheroTheme.gradient(holder, COLORS.White, COLORS.White, 90)
	SuperheroTheme.stroke(holder, COLORS.Ink, 2)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(3, 3)
	plate.Size = UDim2.new(1, -6, 1, -6)
	plate.ClipsDescendants = true
	plate.ZIndex = zIndex + 1
	plate.Parent = holder
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, BASE_COLORS.PlateTop, BASE_COLORS.Inset, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.2)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = zIndex + 1
	glow.Parent = plate

	local reserve = bottomReserve or 0
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Position = UDim2.fromScale(iconInset, iconInset)
	icon.Size = UDim2.fromScale(1 - iconInset * 2, 1 - iconInset * 2 - reserve)
	icon.ZIndex = zIndex + 2
	icon.Parent = plate

	return { plate = plate, rimGradient = rimGradient, plateGradient = plateGradient, glow = glow, icon = icon }
end

local function showOnCard(card: RarityCard, gearId: string)
	MenuKit.showGear(card.icon, gearId)
	local definition = GearDefinitions[gearId]
	local rarity = if definition then definition.rarity else "Rare"
	SuperheroTheme.styleRarityRim(card.rimGradient, rarity)
	SuperheroTheme.styleRarityPlate(card.plateGradient, rarity)
	SuperheroTheme.styleRarityGlow(card.glow, rarity, true)
end

local function teamPower(view: PlayerView): number
	return HeroStats.teamPower(
		view.team,
		view.heroes,
		EmblemStats.heroBonuses(
			view.gear,
			view.emblems,
			view.heroes,
			PetStats.equippedPassive(view.pets, view.equippedPet)
		)
	)
end

local function seeds(menu: BossRushMenu): number
	local view = menu.view
	return if view then view.bossRush.seeds else 0
end

local function bestRun(menu: BossRushMenu): number
	local view = menu.view
	return if view then view.bossRush.best else 0
end

local function cooldownLeft(menu: BossRushMenu): number
	local view = menu.view
	return BossRushRules.cooldownLeft(if view then view.bossRush else nil, workspace:GetServerTimeNow())
end

local function showToast(menu: BossRushMenu, message: string, color: Color3?)
	menu.toastVersion += 1
	local version = menu.toastVersion
	menu.footer.Text = message
	menu.footer.TextColor3 = color or COLORS.CrimsonLight
	task.delay(2.8, function()
		if menu.toastVersion == version then
			menu.footer.Text = FOOTER
			menu.footer.TextColor3 = COLORS.Muted
		end
	end)
end

-- Syncs the 16-bit scrollbar thumb position & width with `gallery.CanvasPosition.X`.
local function syncScrollbar(menu: BossRushMenu)
	local gallery = menu.gallery
	local canvasW = gallery.AbsoluteCanvasSize.X
	local winW = gallery.AbsoluteWindowSize.X
	if canvasW <= 1 or winW <= 1 then
		return
	end
	local ratio = math.clamp(winW / canvasW, 0.16, 1)
	local maxScroll = math.max(1, canvasW - winW)
	local progress = math.clamp(gallery.CanvasPosition.X / maxScroll, 0, 1)
	menu.scrollThumb.Size = UDim2.fromScale(ratio, 1)
	menu.scrollThumb.Position = UDim2.fromScale(progress * (1 - ratio), 0)
end

local function cancelScrollTween(menu: BossRushMenu)
	if menu.scrollTween then
		menu.scrollTween:Cancel()
		menu.scrollTween = nil
	end
end

local function scrollToBoss(menu: BossRushMenu, number: number, animate: boolean)
	cancelScrollTween(menu)
	local gallery = menu.gallery
	local total = #BossRushDefinitions.BOSSES
	local canvasW = gallery.AbsoluteCanvasSize.X
	local winW = gallery.AbsoluteWindowSize.X
	local maxScroll = math.max(0, canvasW - winW)
	if maxScroll <= 0 or total <= 0 then
		return
	end
	local slotW = canvasW / total
	local targetX = math.clamp((number - 1) * slotW - slotW * 0.05, 0, maxScroll)
	local target = Vector2.new(targetX, 0)
	if animate then
		local tween = TweenService:Create(
			gallery,
			TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ CanvasPosition = target }
		)
		menu.scrollTween = tween
		tween:Play()
	else
		gallery.CanvasPosition = target
	end
end

local function refreshStartButton(menu: BossRushMenu)
	if menu.running then
		menu.start.setPalette(CelestialTheme.START_PALETTE)
		menu.start.setText("BACK TO RUSH")
		menu.start.label.Position = UDim2.fromScale(0.08, 0.12)
		menu.start.label.Size = UDim2.fromScale(0.84, 0.64)
		menu.startLockShade.Visible = false
		menu.startLockIcon.Visible = false
		menu.startCooldownSub.Visible = false
		return
	end

	local remaining = cooldownLeft(menu)
	if remaining > 0 then
		menu.start.setPalette(CelestialTheme.LOCKED_PALETTE)
		menu.start.setText(BossRushRules.formatCooldown(remaining))
		menu.start.label.Position = UDim2.fromScale(0.28, 0.08)
		menu.start.label.Size = UDim2.fromScale(0.64, 0.48)
		menu.startLockShade.Visible = true
		menu.startLockIcon.Visible = true
		menu.startCooldownSub.Visible = true
	else
		menu.start.setPalette(CelestialTheme.START_PALETTE)
		menu.start.setText("START DAILY RUSH")
		menu.start.label.Position = UDim2.fromScale(0.08, 0.12)
		menu.start.label.Size = UDim2.fromScale(0.84, 0.64)
		menu.startLockShade.Visible = false
		menu.startLockIcon.Visible = false
		menu.startCooldownSub.Visible = false
	end
end

local function refreshLeftColumn(menu: BossRushMenu)
	local selected = menu.selected
	local best = bestRun(menu)

	menu.mapPage.Visible = (selected == nil)
	menu.dossierPage.Visible = (selected ~= nil)

	if selected ~= nil then
		local boss = BossRushDefinitions.get(selected) :: Boss
		local style = CelestialTheme.styleFor(boss.id)
		menu.rankBox.BackgroundColor3 = style.rimMid
		menu.rankLabel.Text = string.format("#%02d", boss.number)
		menu.levelLabel.Text = `LV. {boss.level}`
		menu.roleLabel.Text = style.role
		menu.nameLabel.Text = boss.name
		menu.titleLabel.Text = boss.title
		menu.titleLabel.TextColor3 = style.accent

		local view = menu.view
		local power = if view then teamPower(view) else 0
		local ready = power >= boss.power
		menu.recommendedLabel.Text = `REC {SuperheroTheme.withCommas(boss.power)}`
		menu.teamLabel.Text = `YOU {SuperheroTheme.withCommas(power)}`
		menu.teamLabel.TextColor3 = if ready then COLORS.EmeraldLight else COLORS.CrimsonLight

		local ratio = if boss.power > 0 then math.clamp(power / boss.power, 0.08, 1) else 1
		if ready then
			menu.powerMeter.setFillColor(COLORS.EmeraldLight, COLORS.Emerald)
		else
			menu.powerMeter.setFillColor(COLORS.CrimsonLight, BASE_COLORS.Crimson)
		end
		menu.powerMeter.setValue(ratio, 0.18)
		if menu.powerMeter.label then
			menu.powerMeter.label.Text = if ready then "READY TO CHALLENGE" else "HIGH DANGER"
		end

		menu.traitIcon.Image = UiIcons.Status[style.traitStatus] or ""
		menu.traitLabel.RichText = true
		StatusTip.attach(menu.traitLabel)
		menu.traitLabel.Text = StatusEffects.richText(boss.trait)
		menu.specialIcon.Image = UiIcons.Status[style.specialStatus] or ""
		menu.specialLabel.RichText = true
		StatusTip.attach(menu.specialLabel)
		menu.specialLabel.Text = `{StatusEffects.escape(boss.ability)}: {StatusEffects.richText(boss.special)}`
		menu.infoLabel.RichText = true
		StatusTip.attach(menu.infoLabel)
		menu.infoLabel.Text = StatusEffects.richText(boss.info)

		local added = BossRushRules.bossPile(boss.number)
		menu.pileGemsLabel.Text = `+{SuperheroTheme.withCommas(Passes.gems(menu.view, added.gems))}`
		menu.pileOreLabel.Text = `+{Passes.ore(menu.view, added.ore)}`
		menu.pileTokensLabel.Text = `+{added.emblemTokens}`
	end

	-- Update curved stardust trail colors by progress.
	for index, trail in menu.galaxyTrails do
		local color: Color3
		local alpha: number
		if index < best then
			color = COLORS.EmeraldLight
			alpha = 0.06
		elseif index == best then
			color = COLORS.GoldLight
			alpha = 0.06
		else
			color = Color3.fromRGB(142, 126, 206)
			alpha = 0.36
		end
		for _, dot in trail do
			dot.BackgroundColor3 = color
			dot.BackgroundTransparency = alpha
		end
	end

	-- Update the 10 bespoke spinning galaxies (zero square boxes!).
	for _, node in menu.galaxyNodes do
		local boss = BossRushDefinitions.get(node.number) :: Boss
		local style = CelestialTheme.styleFor(boss.id)
		local cleared = node.number <= best
		local isNext = node.number == best + 1
		local isPicked = node.number == selected

		node.check.Visible = cleared
		node.ring.Visible = isPicked or isNext
		if isPicked then
			node.ring.ImageColor3 = COLORS.GoldLight
			node.ring.ImageTransparency = 0.12
			node.numLabel.TextColor3 = COLORS.GoldLight
		elseif isNext then
			node.ring.ImageColor3 = style.accent
			node.ring.ImageTransparency = 0.28
			node.numLabel.TextColor3 = COLORS.GoldLight
		elseif cleared then
			node.numLabel.TextColor3 = COLORS.EmeraldLight
		else
			node.numLabel.TextColor3 = COLORS.OffWhite
		end
		node.galaxy.ImageTransparency = if cleared or isNext or isPicked then 0 else 0.14
	end
end

-- The rules card's gear line: the Secret and Divine chances, with `view`'s 2x DROPS counted.
local function gearRulesTitle(view: PlayerView?): string
	local secret = MenuKit.dropPercent(Passes.dropChance(view, BossRushConfig.DROP_ODDS.Secret))
	local divine = MenuKit.dropPercent(Passes.dropChance(view, BossRushConfig.DROP_ODDS.Divine))
	return `GEAR  •  {secret} SECRET  •  {divine} DIVINE`
end

local function refreshPillars(menu: BossRushMenu)
	local best = bestRun(menu)
	local total = #BossRushDefinitions.BOSSES
	for _, pillar in menu.pillars do
		local boss = BossRushDefinitions.get(pillar.number) :: Boss
		local style = CelestialTheme.styleFor(boss.id)
		local isSelected = (pillar.number == menu.selected)
		local cleared = pillar.number <= best
		local isNext = pillar.number == best + 1

		-- The pay and the drop chances with the player's VIP, 2x GEMS and 2x DROPS counted, as the run
		-- pays them (BossRushProgress).
		pillar.gems.Text = `+{SuperheroTheme.withCommas(Passes.gems(menu.view, pillar.baseGems))} GEMS`
		for _, drop in pillar.drops do
			local base = drop.base
			drop.chance.Text = if base then MenuKit.dropPercent(Passes.dropChance(menu.view, base)) else ""
		end

		-- Selected boss gets PlayMenu-style radiant gold bevel rim; others keep their sculpted metallic rim.
		if isSelected then
			pillar.rimGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, COLORS.GoldLight),
				ColorSequenceKeypoint.new(0.42, COLORS.Gold),
				ColorSequenceKeypoint.new(1, COLORS.GoldDeep),
			})
			pillar.rimStroke.Color = COLORS.GoldLight
			pillar.rimStroke.Thickness = 2.6
		else
			pillar.rimGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, style.rimTop),
				ColorSequenceKeypoint.new(0.45, style.rimMid),
				ColorSequenceKeypoint.new(1, style.rimDeep),
			})
			pillar.rimStroke.Color = COLORS.Ink
			pillar.rimStroke.Thickness = 2.2
		end
		pillar.selectedTag.Visible = isSelected

		if cleared then
			pillar.statusBadge.Visible = true
			pillar.statusBadge.BackgroundColor3 = BASE_COLORS.Emerald
			pillar.statusStroke.Color = COLORS.Ink
			pillar.statusCheck.Visible = true
			pillar.statusLabel.Position = UDim2.fromScale(0.32, 0.1)
			pillar.statusLabel.Size = UDim2.fromScale(0.64, 0.8)
			pillar.statusLabel.Text = "CLEAR"
			pillar.statusLabel.TextColor3 = COLORS.White
		elseif isNext then
			pillar.statusBadge.Visible = true
			pillar.statusBadge.BackgroundColor3 = BASE_COLORS.Purple
			pillar.statusStroke.Color = COLORS.Ink
			pillar.statusCheck.Visible = false
			pillar.statusLabel.Position = UDim2.fromScale(0.06, 0.1)
			pillar.statusLabel.Size = UDim2.fromScale(0.88, 0.8)
			pillar.statusLabel.Text = "NEXT"
			pillar.statusLabel.TextColor3 = COLORS.GoldLight
		elseif pillar.number == total then
			pillar.statusBadge.Visible = true
			pillar.statusBadge.BackgroundColor3 = BASE_COLORS.Crimson
			pillar.statusStroke.Color = COLORS.Ink
			pillar.statusCheck.Visible = false
			pillar.statusLabel.Position = UDim2.fromScale(0.06, 0.1)
			pillar.statusLabel.Size = UDim2.fromScale(0.88, 0.8)
			pillar.statusLabel.Text = "FINAL"
			pillar.statusLabel.TextColor3 = COLORS.GoldLight
		else
			pillar.statusBadge.Visible = false
		end
	end
end

local function refreshBottomBar(menu: BossRushMenu)
	local view = menu.view
	local best = bestRun(menu)
	local total = #BossRushDefinitions.BOSSES
	menu.bestLabel.Text = `BEST RUN: {best} / {total}`
	for index, pip in menu.bestPips do
		if index <= best then
			pip.BackgroundColor3 = COLORS.Emerald
		elseif index == best + 1 then
			pip.BackgroundColor3 = COLORS.Gold
		else
			pip.BackgroundColor3 = BASE_COLORS.Track
		end
	end

	local have = seeds(menu)
	local need = BossRushConfig.CRAFT_SEEDS
	menu.seedTitleLabel.Text = `CELESTIAL SEEDS: {have} / {need}`
	menu.seedTitleLabel.TextColor3 = if have >= need then COLORS.EmeraldLight else COLORS.AstralBright
	menu.seedSubLabel.Text = `+{BossRushConfig.SEEDS_PER_CLEAR} PER FULL CLEAR  •  {need} CRAFT DIVINE`

	menu.firstClearGems.Text = `+{SuperheroTheme.withCommas(Passes.gems(view, BossRushConfig.FIRST_CLEAR.gems))}`
	menu.firstClearOre.Text = `+{Passes.ore(view, BossRushConfig.FIRST_CLEAR.ore)}`
	menu.rulesGearTitle.Text = gearRulesTitle(view)
	if view and view.bossRush.firstCleared then
		menu.firstClearTitle.Text = "FIRST CLEAR: CLAIMED"
		menu.firstClearTitle.TextColor3 = COLORS.Muted
		menu.firstClearIcons.Visible = false
	else
		menu.firstClearTitle.Text = "FIRST FULL CLEAR BONUS"
		menu.firstClearTitle.TextColor3 = COLORS.GoldLight
		menu.firstClearIcons.Visible = true
	end

	refreshStartButton(menu)
end

local function refresh(menu: BossRushMenu)
	refreshLeftColumn(menu)
	refreshPillars(menu)
	refreshBottomBar(menu)
end

local function selectBoss(menu: BossRushMenu, number: number?, scroll: boolean)
	menu.infoShade.Visible = false
	menu.selected = number
	if number ~= nil and scroll then
		scrollToBoss(menu, number, true)
	end
	refreshLeftColumn(menu)
	refreshPillars(menu)
end

local function openItem(menu: BossRushMenu, boss: Boss, gearId: string, chance: number)
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return
	end
	SoundPlayer.play("ui_click")
	showOnCard(menu.itemCard, gearId)
	SuperheroTheme.setRarityBadge(menu.itemBadge, definition.rarity)
	menu.itemBadge.label.Text = `{string.upper(definition.rarity)} {string.upper(definition.slot)}`

	local style = CelestialTheme.styleFor(boss.id)
	menu.itemSource.Text = `{boss.name} (#{boss.number}) EXCLUSIVE`
	menu.itemSource.TextColor3 = style.accent

	local rimColor = BASE_COLORS.Rarity[definition.rarity] or BASE_COLORS.Steel
	menu.itemName.Text = string.upper(definition.name)
	menu.itemName.TextColor3 = if definition.rarity == "Divine" then COLORS.GoldLight else rimColor

	local divine = definition.rarity == "Divine"
	local shown = MenuKit.dropPercent(Passes.dropChance(menu.view, chance))
	menu.itemChance.Text = if divine
		then `DROP CHANCE {shown}  •  OR CRAFT WITH {BossRushConfig.CRAFT_SEEDS} CELESTIAL SEEDS`
		else `DROP CHANCE {shown}  •  BOSS RUSH EXCLUSIVE`
	menu.itemStats.Text = "AT GRADE S:  " .. string.upper(table.concat(GearStats.preview(gearId), "   •   "))

	local passiveName, passiveText = GearStats.describePassive(gearId, 1)
	menu.itemPassive.RichText = true
	StatusTip.attach(menu.itemPassive)
	menu.itemPassive.Text = if passiveName
		then `PASSIVE — {StatusEffects.escape(string.upper(passiveName))}\n{StatusEffects.richText(passiveText or "")}`
		else "NO PASSIVE"

	local abilityName, abilityText, cooldown = GearStats.describeAbility(gearId, 1)
	local abilityLine = StatusEffects.richText(abilityText or "")
	menu.itemAbility.RichText = true
	StatusTip.attach(menu.itemAbility)
	menu.itemAbility.Text = if abilityName
		then `ACTIVE ABILITY — {StatusEffects.escape(string.upper(abilityName))} (EVERY {cooldown}S)\n{abilityLine}`
		else "NO ACTIVE ABILITY"

	menu.itemGearId = gearId
	menu.itemBossNumber = boss.number
	menu.craft.root.Visible = divine
	if divine then
		local have = seeds(menu)
		local need = BossRushConfig.CRAFT_SEEDS
		menu.craft.setText(`CRAFT DIVINE: {need} SEEDS ({have}/{need})`)
		menu.craft.setPalette(if have >= need then CelestialTheme.START_PALETTE else CelestialTheme.MUTED_PALETTE)
	end
	menu.itemShade.Visible = true
end

local function buildGalaxyMap(menu: BossRushMenu, mapPage: Frame)
	-- Deep ambient starfield scattered organically in empty sky pockets.
	local bgStars = {
		Vector2.new(0.08, 0.16),
		Vector2.new(0.42, 0.09),
		Vector2.new(0.88, 0.12),
		Vector2.new(0.14, 0.30),
		Vector2.new(0.86, 0.40),
		Vector2.new(0.66, 0.47),
		Vector2.new(0.12, 0.58),
		Vector2.new(0.32, 0.66),
		Vector2.new(0.88, 0.78),
		Vector2.new(0.14, 0.90),
		Vector2.new(0.46, 0.94),
		Vector2.new(0.90, 0.52),
	}
	for index, pos in bgStars do
		local star = Instance.new("Frame")
		star.Name = `Star{index}`
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(pos.X, pos.Y)
		local sz = if index % 3 == 0 then 3 else 2
		star.Size = UDim2.fromOffset(sz, sz)
		star.BackgroundColor3 = if index % 2 == 0 then COLORS.GoldLight else COLORS.AstralBright
		star.BackgroundTransparency = 0.48
		star.BorderSizePixel = 0
		star.ZIndex = 7
		star.Parent = mapPage
		CelestialTheme.twinkle(star, 1.8 + (index % 4) * 0.45, index * 0.9, 0.2, 0.85)
	end

	SuperheroTheme.text(
		"MapTitle",
		"CELESTIAL PATH",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.012),
		UDim2.fromScale(0.92, 0.048),
		mapPage,
		{ strokeThickness = 1.8, zIndex = 9 }
	)
	SuperheroTheme.text(
		"MapHint",
		"TAP A GALAXY OR BOSS",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.950),
		UDim2.fromScale(0.92, 0.042),
		mapPage,
		{ strokeThickness = 1.2, zIndex = 9 }
	)

	local chart = Instance.new("Frame")
	chart.Name = "Chart"
	chart.BackgroundTransparency = 1
	chart.Position = UDim2.fromScale(0.02, 0.066)
	chart.Size = UDim2.fromScale(0.96, 0.875)
	chart.ZIndex = 8
	chart.Parent = mapPage

	-- Smooth curved Bézier stardust trails connecting consecutive galaxies organically!
	menu.galaxyTrails = {}
	for i = 1, #GALAXY_NODES - 1 do
		local dots = CelestialTheme.curvedTrail(
			`Trail{i}`,
			GALAXY_NODES[i],
			GALAXY_NODES[i + 1],
			GALAXY_CONTROLS[i],
			6,
			chart,
			8
		)
		table.insert(menu.galaxyTrails, dots)
	end

	-- 10 bespoke spinning pixel-art Galaxies with true pixel-art ring glow (zero yellow squares!).
	menu.galaxyNodes = {}
	for _, boss in BossRushDefinitions.BOSSES do
		local pos = GALAXY_NODES[boss.number] or Vector2.new(0.5, 0.5)
		local style = CelestialTheme.styleFor(boss.id)
		local orbScale = 0.118 * style.galaxyScale

		local btn = Instance.new("TextButton")
		btn.Name = `Galaxy{boss.number}`
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BackgroundTransparency = 1
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.fromScale(pos.X, pos.Y)
		btn.Size = UDim2.fromScale(orbScale * 2.2, orbScale)
		btn.ZIndex = 10
		btn.Parent = chart

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = btn

		local hoverScale = Instance.new("UIScale")
		hoverScale.Parent = btn

		-- True circular 16-bit pixel-art energy ring (UiIcons.ShockwaveRing) for frontier / hover!
		local ring = Instance.new("ImageLabel")
		ring.Name = "EnergyRing"
		ring.BackgroundTransparency = 1
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromScale(1.36, 1.36)
		ring.Image = UiIcons.ShockwaveRing
		ring.ImageColor3 = style.accent
		ring.ImageTransparency = 0.25
		ring.ResampleMode = Enum.ResamplerMode.Pixelated
		ring.ScaleType = Enum.ScaleType.Fit
		ring.Visible = false
		ring.ZIndex = 10
		ring.Parent = btn
		CelestialTheme.spin(ring, -20, boss.number * 19)

		-- Bespoke uploaded pixel-art Galaxy sprite in full original color!
		local galaxy = Instance.new("ImageLabel")
		galaxy.Name = "Galaxy"
		galaxy.BackgroundTransparency = 1
		galaxy.AnchorPoint = Vector2.new(0.5, 0.5)
		galaxy.Position = UDim2.fromScale(0.5, 0.5)
		galaxy.Size = UDim2.fromScale(1.06, 1.06)
		galaxy.Image = CelestialTheme.galaxyIcon(boss.id)
		galaxy.ResampleMode = Enum.ResamplerMode.Pixelated
		galaxy.ScaleType = Enum.ScaleType.Fit
		galaxy.ZIndex = 11
		galaxy.Parent = btn
		local spinDir = if boss.number % 2 == 0 then -1 else 1
		CelestialTheme.spin(galaxy, spinDir * (12 + boss.number * 1.0), boss.number * 31)

		-- Crisp stroked Arcade digit (NO colored square box behind it!).
		local numLabel = SuperheroTheme.text(
			"Num",
			tostring(boss.number),
			COLORS.OffWhite,
			UDim2.fromScale(0.68, 0.66),
			UDim2.fromScale(0.46, 0.36),
			btn,
			{ strokeThickness = 2.2, zIndex = 13 }
		)

		-- Cleared check badge on top-right of galaxy.
		local check =
			SuperheroTheme.icon("Check", UiIcons.Check, UDim2.fromScale(0.68, -0.06), UDim2.fromScale(0.38, 0.38), btn)
		check.ZIndex = 14
		check.Visible = false

		-- Crisp spring hover (zero ugly square box!).
		btn.MouseEnter:Connect(function()
			TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1.24 }):Play()
			ring.Visible = true
			ring.ImageColor3 = COLORS.GoldLight
			ring.ImageTransparency = 0.14
			SoundPlayer.play("ui_hover")
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(hoverScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
			local best = bestRun(menu)
			local keepRing = (boss.number == menu.selected) or (boss.number == best + 1)
			ring.Visible = keepRing
			if boss.number == menu.selected then
				ring.ImageColor3 = COLORS.GoldLight
				ring.ImageTransparency = 0.12
			else
				ring.ImageColor3 = style.accent
				ring.ImageTransparency = 0.28
			end
		end)
		btn.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			selectBoss(menu, boss.number, true)
		end)

		table.insert(menu.galaxyNodes, {
			number = boss.number,
			button = btn,
			ring = ring,
			galaxy = galaxy,
			numLabel = numLabel,
			check = check,
		})
	end
end

local function buildDossierPage(menu: BossRushMenu, dossierPage: Frame, leftBody: Frame)
	-- Compact 16-bit "< GALAXIES" button + Role badge.
	local backMap = SuperheroTheme.arcadeButton({
		name = "BackToGalaxies",
		text = "< GALAXIES",
		position = UDim2.fromScale(0, 0.008),
		size = UDim2.fromScale(0.54, 0.072),
		parent = dossierPage,
		palette = CelestialTheme.MUTED_PALETTE,
		zIndex = 9,
	})
	backMap.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		selectBoss(menu, nil, false)
	end)

	menu.roleBadge =
		box("RoleBadge", UDim2.fromScale(0.64, 0.014), UDim2.fromScale(0.36, 0.056), dossierPage, 8, BASE_COLORS.Inset)
	SuperheroTheme.stroke(menu.roleBadge, COLORS.Ink, 1.8)
	menu.roleLabel = SuperheroTheme.text(
		"Role",
		"RANGED",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		menu.roleBadge,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	-- #Rank + LV + Name + Epithet.
	menu.rankBox =
		box("RankBox", UDim2.fromScale(0, 0.092), UDim2.fromScale(0.22, 0.052), dossierPage, 8, COLORS.Astral)
	SuperheroTheme.stroke(menu.rankBox, COLORS.Ink, 1.8)
	menu.rankLabel = SuperheroTheme.text(
		"Rank",
		"#01",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		menu.rankBox,
		{ strokeThickness = 1.6, zIndex = 9 }
	)
	menu.levelLabel = SuperheroTheme.text(
		"Level",
		"LV. 115",
		COLORS.GoldLight,
		UDim2.fromScale(0.25, 0.094),
		UDim2.fromScale(0.45, 0.048),
		dossierPage,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)

	menu.nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.150),
		UDim2.fromScale(1, 0.078),
		dossierPage,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.2, zIndex = 8 }
	)
	menu.titleLabel = SuperheroTheme.text(
		"Title",
		"",
		COLORS.AstralBright,
		UDim2.fromScale(0, 0.226),
		UDim2.fromScale(1, 0.042),
		dossierPage,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)

	-- Power Check box using SuperheroTheme.meter (consistent with the rest of the game!).
	local powerBox =
		box("PowerBox", UDim2.fromScale(0, 0.278), UDim2.fromScale(1, 0.136), dossierPage, 8, BASE_COLORS.Inset)
	SuperheroTheme.stroke(powerBox, COLORS.Ink, 1.8)
	local pIcon = SuperheroTheme.icon(
		"PowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.03, 0.10),
		UDim2.fromScale(0.09, 0.34),
		powerBox
	)
	pIcon.ZIndex = 9
	-- Both powers can have seven digits: each label keeps to its own half of the line.
	menu.recommendedLabel = SuperheroTheme.text(
		"Recommended",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.13, 0.08),
		UDim2.fromScale(0.41, 0.36),
		powerBox,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	menu.teamLabel = SuperheroTheme.text(
		"Team",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.565, 0.08),
		UDim2.fromScale(0.405, 0.36),
		powerBox,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.4, zIndex = 9 }
	)
	menu.powerMeter = SuperheroTheme.meter({
		name = "PowerMeter",
		position = UDim2.fromScale(0.03, 0.54),
		size = UDim2.fromScale(0.94, 0.34),
		parent = powerBox,
		fillLight = COLORS.EmeraldLight,
		fillMain = COLORS.Emerald,
		text = "READY TO CHALLENGE",
		zIndex = 9,
	})

	-- PASSIVE TRAIT card.
	local traitCard =
		box("TraitCard", UDim2.fromScale(0, 0.428), UDim2.fromScale(1, 0.136), dossierPage, 8, BASE_COLORS.Inset)
	SuperheroTheme.stroke(traitCard, COLORS.Ink, 1.8)
	menu.traitIcon = SuperheroTheme.icon(
		"Icon",
		UiIcons.Status.ArmorBreak,
		UDim2.fromScale(0.03, 0.08),
		UDim2.fromScale(0.1, 0.28),
		traitCard
	)
	menu.traitIcon.ZIndex = 9
	SuperheroTheme.text(
		"Header",
		"PASSIVE TRAIT",
		COLORS.GoldLight,
		UDim2.fromScale(0.14, 0.06),
		UDim2.fromScale(0.82, 0.28),
		traitCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	menu.traitLabel = wrapped(
		SuperheroTheme.text(
			"Text",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.36),
			UDim2.fromScale(0.92, 0.58),
			traitCard,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 9 }
		),
		14
	)
	menu.traitLabel.TextYAlignment = Enum.TextYAlignment.Top

	-- CELESTIAL SPECIAL card.
	local specCard =
		box("SpecialCard", UDim2.fromScale(0, 0.578), UDim2.fromScale(1, 0.152), dossierPage, 8, BASE_COLORS.Inset)
	SuperheroTheme.stroke(specCard, COLORS.Ink, 1.8)
	menu.specialIcon = SuperheroTheme.icon(
		"Icon",
		UiIcons.Status.Weaken,
		UDim2.fromScale(0.03, 0.08),
		UDim2.fromScale(0.1, 0.25),
		specCard
	)
	menu.specialIcon.ZIndex = 9
	SuperheroTheme.text(
		"Header",
		"CELESTIAL SPECIAL",
		COLORS.AstralBright,
		UDim2.fromScale(0.14, 0.06),
		UDim2.fromScale(0.82, 0.25),
		specCard,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
	)
	menu.specialLabel = wrapped(
		SuperheroTheme.text(
			"Text",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.04, 0.33),
			UDim2.fromScale(0.92, 0.62),
			specCard,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 9 }
		),
		14
	)
	menu.specialLabel.TextYAlignment = Enum.TextYAlignment.Top

	-- WIN ADDS TO RUN PILE 3-chip row.
	SuperheroTheme.text(
		"PileHeader",
		"WIN ADDS TO RUN PILE:",
		COLORS.Muted,
		UDim2.fromScale(0, 0.742),
		UDim2.fromScale(1, 0.034),
		dossierPage,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)
	local function pileChip(name: string, x: number, iconImg: string, color: Color3): TextLabel
		local chip =
			box(name, UDim2.fromScale(x, 0.780), UDim2.fromScale(0.32, 0.068), dossierPage, 8, BASE_COLORS.Inset)
		SuperheroTheme.stroke(chip, COLORS.Ink, 1.6)
		local ico = SuperheroTheme.icon("Icon", iconImg, UDim2.fromScale(0.08, 0.16), UDim2.fromScale(0.28, 0.68), chip)
		ico.ZIndex = 9
		return SuperheroTheme.text(
			"Value",
			"+0",
			color,
			UDim2.fromScale(0.38, 0.14),
			UDim2.fromScale(0.56, 0.72),
			chip,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
		)
	end
	menu.pileGemsLabel = pileChip("PileGems", 0, UiIcons.Gem, COLORS.CyanLight)
	menu.pileOreLabel = pileChip("PileOre", 0.34, UiIcons.Ore, COLORS.AmberLight)
	menu.pileTokensLabel = pileChip("PileTokens", 0.68, UiIcons.Emblem, COLORS.GoldLight)

	-- Bottom MORE INFO & STRATEGY 16-bit arcade button.
	local moreInfo = SuperheroTheme.arcadeButton({
		name = "MoreInfo",
		text = "MORE INFO",
		position = UDim2.fromScale(0, 0.872),
		size = UDim2.fromScale(1, 0.112),
		parent = dossierPage,
		palette = CelestialTheme.INTEL_PALETTE,
		zIndex = 9,
	})

	-- MORE INFO overlay covering the left plate; a tap closes it.
	local infoShade = Instance.new("TextButton")
	infoShade.Name = "InfoShade"
	infoShade.Text = ""
	infoShade.AutoButtonColor = false
	infoShade.BackgroundColor3 = COLORS.Void
	infoShade.BackgroundTransparency = 0.04
	infoShade.BorderSizePixel = 0
	infoShade.Size = UDim2.fromScale(1, 1)
	infoShade.ZIndex = 24
	infoShade.Visible = false
	infoShade.Parent = leftBody
	SuperheroTheme.stroke(infoShade, COLORS.Ink, 2)

	SuperheroTheme.text(
		"Header",
		"STRATEGY & LORE",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.04),
		UDim2.fromScale(0.9, 0.07),
		infoShade,
		{ strokeThickness = 1.8, zIndex = 25 }
	)
	menu.infoLabel = wrapped(
		SuperheroTheme.text(
			"Info",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.06, 0.14),
			UDim2.fromScale(0.88, 0.48),
			infoShade,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 25 }
		),
		18
	)
	menu.infoLabel.TextYAlignment = Enum.TextYAlignment.Top

	local rulesText = string.format(
		"AT %d%% HP IT TURNS CELESTIAL: +%d%% DMG, +%d%% ATK SPD.\n\nAFTER %dS, FURY: +%d%% DMG, +%d%% MORE EVERY %dS.",
		math.round(BossRushConfig.CELESTIAL_AT * 100),
		math.round(BossRushConfig.CELESTIAL_ATTACK * 100),
		math.round(BossRushConfig.CELESTIAL_SPEED * 100),
		BossRushConfig.FURY_AFTER,
		math.round(BossRushConfig.FURY_ATTACK * 100),
		math.round(BossRushConfig.FURY_STEP_ATTACK * 100),
		BossRushConfig.FURY_STEP
	)
	wrapped(
		SuperheroTheme.text(
			"Rules",
			rulesText,
			COLORS.AstralBright,
			UDim2.fromScale(0.06, 0.65),
			UDim2.fromScale(0.88, 0.24),
			infoShade,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 25 }
		),
		16
	)
	SuperheroTheme.text(
		"CloseHint",
		"TAP ANYWHERE TO CLOSE",
		COLORS.Muted,
		UDim2.fromScale(0.06, 0.91),
		UDim2.fromScale(0.88, 0.05),
		infoShade,
		{ strokeThickness = 1.1, zIndex = 25 }
	)
	infoShade.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		infoShade.Visible = false
	end)
	menu.infoShade = infoShade

	moreInfo.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		infoShade.Visible = true
	end)
end

local function buildLeftMonolith(menu: BossRushMenu, content: Frame)
	-- True hand-pixelled 16-bit 9-slice Celestial Plate (matches ForgeTheme.plate!).
	local _, body =
		CelestialTheme.plate("InfoMonolith", UDim2.fromScale(0, 0), UDim2.fromScale(0.268, 0.835), content, 6)

	local function makePage(name: string): Frame
		local page = Instance.new("Frame")
		page.Name = name
		page.BackgroundTransparency = 1
		page.Position = UDim2.fromScale(0.02, 0.01)
		page.Size = UDim2.fromScale(0.96, 0.98)
		page.ZIndex = 8
		page.Parent = body
		return page
	end

	menu.mapPage = makePage("GalaxyMapPage")
	menu.dossierPage = makePage("DossierPage")

	buildGalaxyMap(menu, menu.mapPage)
	buildDossierPage(menu, menu.dossierPage, body)
end

local function buildBossPillar(
	menu: BossRushMenu,
	boss: Boss,
	slotScale: number,
	gapScale: number,
	gallery: ScrollingFrame
): BossPillar
	local style = CelestialTheme.styleFor(boss.id)
	local x = (boss.number - 1) * slotScale + gapScale * 0.5
	local w = slotScale - gapScale

	-- PlayMenu-consistent Comic-Tech double-framed beveled Boss Pillar card!
	local root = Instance.new("Frame")
	root.Name = `BossPillar{boss.number}`
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = UDim2.fromScale(x, 0.008)
	root.Size = UDim2.fromScale(w, 0.984)
	root.ZIndex = 6
	root.Parent = gallery
	SuperheroTheme.corner(root, 4)
	local rimGradient = SuperheroTheme.triGradient(root, style.rimTop, style.rimMid, style.rimDeep)
	local rimStroke = SuperheroTheme.stroke(root, COLORS.Ink, 2.2)

	-- Inner dark cosmic comic body inset inside the metallic rim.
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundColor3 = COLORS.White
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(3, 3)
	inner.Size = UDim2.new(1, -6, 1, -6)
	inner.ClipsDescendants = true
	inner.ZIndex = 7
	inner.Parent = root
	SuperheroTheme.corner(inner, 3)
	SuperheroTheme.gradient(inner, style.bgTop, style.bgBottom, 90)
	SuperheroTheme.stroke(inner, COLORS.Ink, 1.4)

	-- Subtle Comic-Tech top sheen + halftone dots + live twinkling cosmic starfield!
	local sheen = Instance.new("Frame")
	sheen.Name = "Sheen"
	sheen.BackgroundColor3 = COLORS.White
	sheen.BackgroundTransparency = 0.86
	sheen.BorderSizePixel = 0
	sheen.Size = UDim2.new(1, 0, 0, 2)
	sheen.ZIndex = 8
	sheen.Parent = inner
	SuperheroTheme.addHalftoneStrip(inner, 10, false, 0.91)
	CelestialTheme.addCardStars(inner, style.accent, style.accent2, boss.number, 8)

	-- Vertical cosmic energy beam rising behind the Celestial.
	local beam = Instance.new("Frame")
	beam.Name = "CosmicBeam"
	beam.AnchorPoint = Vector2.new(0.5, 0)
	beam.Position = UDim2.fromScale(0.5, 0.02)
	beam.Size = UDim2.fromScale(0.54, 0.66)
	beam.BackgroundColor3 = style.accent
	beam.BackgroundTransparency = 0.86
	beam.BorderSizePixel = 0
	beam.ZIndex = 7
	beam.Parent = inner
	local beamFade = Instance.new("UIGradient")
	beamFade.Rotation = 0
	beamFade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	beamFade.Parent = beam

	-- Slowly spinning bespoke Galaxy halo behind the Celestial's upper body.
	local halo = Instance.new("ImageLabel")
	halo.Name = "GalaxyHalo"
	halo.BackgroundTransparency = 1
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromScale(0.5, 0.36)
	halo.Size = UDim2.fromScale(0.76, 0.44)
	halo.Image = CelestialTheme.galaxyIcon(boss.id)
	halo.ImageTransparency = 0.66
	halo.ResampleMode = Enum.ResamplerMode.Pixelated
	halo.ScaleType = Enum.ScaleType.Fit
	halo.ZIndex = 8
	halo.Parent = inner
	local haloAspect = Instance.new("UIAspectRatioConstraint")
	haloAspect.AspectRatio = 1
	haloAspect.Parent = halo
	CelestialTheme.spin(halo, (if boss.number % 2 == 0 then -1 else 1) * 9, boss.number * 29)

	-- True pixel-art floor energy ring (squashed ShockwaveRing — ZERO boxy Miter rectangle!).
	local floorRing = Instance.new("ImageLabel")
	floorRing.Name = "FloorRing"
	floorRing.BackgroundTransparency = 1
	floorRing.AnchorPoint = Vector2.new(0.5, 0.5)
	floorRing.Position = UDim2.fromScale(0.5, 0.648)
	floorRing.Size = UDim2.fromScale(0.84, 0.115)
	floorRing.Image = UiIcons.ShockwaveRing
	floorRing.ImageColor3 = style.accent
	floorRing.ImageTransparency = 0.32
	floorRing.ResampleMode = Enum.ResamplerMode.Pixelated
	floorRing.ScaleType = Enum.ScaleType.Stretch
	floorRing.ZIndex = 8
	floorRing.Parent = inner

	-- Full-body towering Celestial pixel-art portrait.
	local sprite = SpriteSheets.enemies[boss.id]
	local portrait = SuperheroTheme.icon(
		"Portrait",
		if sprite then sprite.card.image else "",
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.58),
		inner,
		false
	)
	portrait.ZIndex = 9

	-- Top-left chunky dark-ink rank & level pills (matching PlayMenu's district tags!).
	local rankBox = box("Rank", UDim2.fromScale(0.035, 0.022), UDim2.fromScale(0.18, 0.062), inner, 10, COLORS.Ink)
	rankBox.BackgroundTransparency = 0.12
	SuperheroTheme.stroke(rankBox, style.rimTop, 1.6)
	SuperheroTheme.text(
		"Text",
		string.format("#%02d", boss.number),
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		rankBox,
		{ strokeThickness = 1.6, zIndex = 11 }
	)

	local lvBox = box("Level", UDim2.fromScale(0.23, 0.026), UDim2.fromScale(0.24, 0.054), inner, 10, COLORS.Ink)
	lvBox.BackgroundTransparency = 0.24
	SuperheroTheme.stroke(lvBox, COLORS.Ink, 1.5)
	SuperheroTheme.text(
		"Text",
		`LV. {boss.level}`,
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.1),
		UDim2.fromScale(0.88, 0.8),
		lvBox,
		{ strokeThickness = 1.4, zIndex = 11 }
	)

	-- Top-center SELECTED gold ribbon.
	local selectedTag =
		box("SelectedTag", UDim2.fromScale(0.35, 0.004), UDim2.fromScale(0.30, 0.036), inner, 12, COLORS.Gold)
	SuperheroTheme.stroke(selectedTag, COLORS.Ink, 1.6)
	SuperheroTheme.text(
		"Text",
		"SELECTED",
		COLORS.Ink,
		UDim2.fromScale(0.04, 0.06),
		UDim2.fromScale(0.92, 0.88),
		selectedTag,
		{ strokeThickness = 0, zIndex = 13 }
	)
	selectedTag.Visible = false

	-- Top-right status badge (matches PlayMenu's LIVE emerald badge!).
	local statusBadge =
		box("StatusBadge", UDim2.fromScale(0.69, 0.022), UDim2.fromScale(0.275, 0.058), inner, 10, BASE_COLORS.Emerald)
	local statusStroke = SuperheroTheme.stroke(statusBadge, COLORS.Ink, 1.8)
	local statusCheck = SuperheroTheme.icon(
		"Check",
		UiIcons.Check,
		UDim2.fromScale(0.06, 0.16),
		UDim2.fromScale(0.26, 0.68),
		statusBadge
	)
	statusCheck.ZIndex = 11
	local statusLabel = SuperheroTheme.text(
		"Text",
		"CLEAR",
		COLORS.White,
		UDim2.fromScale(0.32, 0.1),
		UDim2.fromScale(0.64, 0.8),
		statusBadge,
		{ strokeThickness = 1.5, zIndex = 11 }
	)
	statusBadge.Visible = false

	-- Nameplate band docked right above the 4-slot Loot Pedestal.
	local plate = Instance.new("Frame")
	plate.Name = "Nameplate"
	plate.BackgroundColor3 = BASE_COLORS.Inset
	plate.BackgroundTransparency = 0.08
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromScale(0.015, 0.660)
	plate.Size = UDim2.fromScale(0.97, 0.110)
	plate.ZIndex = 10
	plate.Parent = inner

	local plateAccent = Instance.new("Frame")
	plateAccent.Name = "Line"
	plateAccent.BackgroundColor3 = style.rimTop
	plateAccent.BorderSizePixel = 0
	plateAccent.Size = UDim2.new(1, 0, 0, 2)
	plateAccent.ZIndex = 11
	plateAccent.Parent = plate

	SuperheroTheme.text(
		"Name",
		boss.name,
		COLORS.White,
		UDim2.fromScale(0.04, 0.10),
		UDim2.fromScale(0.58, 0.50),
		plate,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 11 }
	)
	SuperheroTheme.text(
		"Title",
		boss.title,
		style.accent,
		UDim2.fromScale(0.04, 0.60),
		UDim2.fromScale(0.58, 0.34),
		plate,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 11 }
	)
	local added = BossRushRules.bossPile(boss.number)
	SuperheroTheme.text(
		"Power",
		`{compactPower(boss.power)} PWR`,
		COLORS.GoldLight,
		UDim2.fromScale(0.62, 0.14),
		UDim2.fromScale(0.34, 0.38),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 11 }
	)
	local gemsLabel = SuperheroTheme.text(
		"Gems",
		`+{SuperheroTheme.withCommas(added.gems)} GEMS`,
		COLORS.CyanLight,
		UDim2.fromScale(0.62, 0.56),
		UDim2.fromScale(0.34, 0.34),
		plate,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.3, zIndex = 11 }
	)

	-- Full upper portrait tap button (suppressed right after a drag-scroll).
	local selectBtn = Instance.new("TextButton")
	selectBtn.Name = "SelectBoss"
	selectBtn.Text = ""
	selectBtn.AutoButtonColor = false
	selectBtn.BackgroundTransparency = 1
	selectBtn.Position = UDim2.fromScale(0, 0)
	selectBtn.Size = UDim2.fromScale(1, 0.775)
	selectBtn.ZIndex = 14
	selectBtn.Parent = inner
	selectBtn.Activated:Connect(function()
		if os.clock() < menu.suppressClickUntil then
			return
		end
		SoundPlayer.play("ui_click")
		if menu.selected == boss.number then
			selectBoss(menu, nil, false)
		else
			selectBoss(menu, boss.number, false)
		end
	end)

	-- Recessed 4-Cell Reliquary Pedestal Tray docked cleanly at the base of the Boss Pillar.
	local tray =
		box("LootPedestal", UDim2.fromScale(0.02, 0.778), UDim2.fromScale(0.96, 0.204), inner, 10, BASE_COLORS.Track)
	SuperheroTheme.stroke(tray, COLORS.Ink, 1.8)

	local drops: { DropSlot } = {}
	local chances = BossRushRules.dropChances(boss)
	local count = 4
	local padX = 0.022
	local gapX = 0.02
	local slotW = (1 - padX * 2 - gapX * (count - 1)) / count
	for index = 1, count do
		local gearId = boss.items[index]
		local btn = Instance.new("TextButton")
		btn.Name = `Drop{index}`
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.BackgroundColor3 = COLORS.Ink
		btn.BorderSizePixel = 0
		btn.Position = UDim2.fromScale(padX + (index - 1) * (slotW + gapX), 0.07)
		btn.Size = UDim2.fromScale(slotW, 0.86)
		btn.ZIndex = 11
		btn.Parent = tray
		SuperheroTheme.corner(btn, 4)

		local rarityCard = buildRarityCard(btn, 11, 0.07, 0.2)
		local strip = Instance.new("Frame")
		strip.Name = "ChanceStrip"
		strip.BackgroundColor3 = COLORS.Void
		strip.BackgroundTransparency = 0.14
		strip.BorderSizePixel = 0
		strip.Position = UDim2.fromScale(0, 0.77)
		strip.Size = UDim2.fromScale(1, 0.23)
		strip.ZIndex = 14
		strip.Parent = rarityCard.plate

		local definition = if gearId then GearDefinitions[gearId] else nil
		local isDivine = definition ~= nil and definition.rarity == "Divine"
		local chanceLabel = SuperheroTheme.text(
			"Chance",
			if chances[index] then MenuKit.dropPercent(chances[index]) else "",
			if isDivine then COLORS.GoldLight else COLORS.AstralBright,
			UDim2.fromScale(0.04, 0.06),
			UDim2.fromScale(0.92, 0.88),
			strip,
			{ strokeThickness = 1.2, zIndex = 15 }
		)

		if gearId then
			showOnCard(rarityCard, gearId)
		else
			btn.Visible = false
		end

		local dropScale = Instance.new("UIScale")
		dropScale.Parent = btn
		btn.MouseEnter:Connect(function()
			TweenService:Create(dropScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.07 }):Play()
			SoundPlayer.play("ui_hover")
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(dropScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		end)
		btn.Activated:Connect(function()
			if os.clock() < menu.suppressClickUntil then
				return
			end
			if gearId then
				openItem(menu, boss, gearId, chances[index] or 0)
			end
		end)

		table.insert(drops, { button = btn, card = rarityCard, chance = chanceLabel, base = chances[index] })
	end

	return {
		number = boss.number,
		root = root,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		selectedTag = selectedTag,
		statusBadge = statusBadge,
		statusStroke = statusStroke,
		statusCheck = statusCheck,
		statusLabel = statusLabel,
		gems = gemsLabel,
		baseGems = added.gems,
		drops = drops,
	}
end

local function screenPos(gui: GuiObject, pos: Vector3): (number, number)
	local screenGui = gui:FindFirstAncestorOfClass("ScreenGui")
	local px, py = pos.X, pos.Y
	if screenGui and screenGui.IgnoreGuiInset then
		local inset = GuiService:GetGuiInset()
		px += inset.X
		py += inset.Y
	end
	return px, py
end

local function insideGui(gui: GuiObject, pos: Vector3): boolean
	local p = gui.AbsolutePosition
	local s = gui.AbsoluteSize
	local px, py = screenPos(gui, pos)
	return px >= p.X and px <= p.X + s.X and py >= p.Y and py <= p.Y + s.Y
end

local function buildGallery(menu: BossRushMenu, content: Frame)
	local holder = Instance.new("Frame")
	holder.Name = "GalleryHolder"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromScale(0.280, 0)
	holder.Size = UDim2.fromScale(0.720, 0.835)
	holder.ZIndex = 6
	holder.Parent = content
	menu.galleryHolder = holder

	local total = #BossRushDefinitions.BOSSES
	-- Native ScrollingEnabled is turned off so Roblox never fights our unified click-and-drag,
	-- touch-drag, mouse-wheel, and 16-bit scrollbar thumb controller!
	local gallery = Instance.new("ScrollingFrame")
	gallery.Name = "BossGallery"
	gallery.BackgroundTransparency = 1
	gallery.BorderSizePixel = 0
	gallery.Position = UDim2.fromScale(0, 0)
	gallery.Size = UDim2.fromScale(1, 0.934)
	gallery.ScrollingDirection = Enum.ScrollingDirection.X
	gallery.ScrollingEnabled = false
	gallery.CanvasSize = UDim2.fromScale(total / VISIBLE_PILLARS, 0)
	gallery.ScrollBarThickness = 0
	gallery.ZIndex = 6
	gallery.Parent = holder
	menu.gallery = gallery

	local slotScale = 1 / total
	local gapScale = slotScale * 0.042
	menu.pillars = {}
	for _, boss in BossRushDefinitions.BOSSES do
		table.insert(menu.pillars, buildBossPillar(menu, boss, slotScale, gapScale, gallery))
	end

	-- Chunky 16-bit Pixel-Art Comic-Tech Scrollbar (matches SuperheroTheme.meter + 9-slice thumb!).
	local track = Instance.new("TextButton")
	track.Name = "ScrollTrack"
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundColor3 = BASE_COLORS.Track
	track.BorderSizePixel = 0
	track.Position = UDim2.fromScale(0.004, 0.950)
	track.Size = UDim2.fromScale(0.992, 0.046)
	track.ZIndex = 10
	track.Parent = holder
	SuperheroTheme.stroke(track, COLORS.Ink, 2)
	menu.scrollTrack = track

	local innerShade = Instance.new("Frame")
	innerShade.Name = "InnerShade"
	innerShade.BackgroundColor3 = COLORS.Ink
	innerShade.BackgroundTransparency = 0.45
	innerShade.BorderSizePixel = 0
	innerShade.Size = UDim2.new(1, 0, 0, 2)
	innerShade.ZIndex = 11
	innerShade.Parent = track

	local thumb = Instance.new("TextButton")
	thumb.Name = "ScrollThumb"
	thumb.Text = ""
	thumb.AutoButtonColor = false
	thumb.BackgroundTransparency = 1
	thumb.Position = UDim2.fromScale(0, 0)
	thumb.Size = UDim2.fromScale(0.38, 1)
	thumb.ZIndex = 12
	thumb.Parent = track
	menu.scrollThumb = thumb

	local thumbFace = Instance.new("ImageLabel")
	thumbFace.Name = "Face"
	thumbFace.BackgroundTransparency = 1
	thumbFace.Image = SLICES.Buttons.Purple
	thumbFace.ResampleMode = Enum.ResamplerMode.Pixelated
	thumbFace.ScaleType = Enum.ScaleType.Slice
	thumbFace.SliceCenter = BTN_SLICE_CENTER
	thumbFace.SliceScale = 0.42
	thumbFace.Size = UDim2.fromScale(1, 1)
	thumbFace.ZIndex = 13
	thumbFace.Parent = thumb
	menu.scrollThumbFace = thumbFace

	-- 3 crisp pixel grip ticks centered on the 16-bit thumb so it unmistakably reads as draggable!
	for _, offset in { -6, 0, 6 } do
		local grip = Instance.new("Frame")
		grip.Name = "Grip"
		grip.AnchorPoint = Vector2.new(0.5, 0.5)
		grip.Position = UDim2.new(0.5, offset, 0.44, 0)
		grip.Size = UDim2.fromOffset(2, 8)
		grip.BackgroundColor3 = COLORS.White
		grip.BackgroundTransparency = 0.32
		grip.BorderSizePixel = 0
		grip.ZIndex = 14
		grip.Parent = thumbFace
	end

	gallery:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		syncScrollbar(menu)
	end)
	gallery:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(function()
		syncScrollbar(menu)
	end)
	gallery:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
		syncScrollbar(menu)
	end)

	-- Unified, bulletproof drag controller: direct Thumb grab & hold, Track click-and-hold scrub,
	-- Gallery drag-to-scroll with smooth inertia, and Mouse Wheel horizontal scrolling!
	local mode: "None" | "Gallery" | "Thumb" = "None"
	local activeInput: InputObject? = nil
	local startX = 0
	local startCanvasX = 0
	local lastX = 0
	local lastTime = 0
	local velocity = 0
	local dragging = false

	local function canInteract(): boolean
		return menu.modal.shade.Visible
			and not menu.itemShade.Visible
			and not menu.rulesShade.Visible
			and not menu.infoShade.Visible
	end

	local function maxScrollX(): number
		return math.max(0, gallery.AbsoluteCanvasSize.X - gallery.AbsoluteWindowSize.X)
	end

	local function setThumbActive(active: boolean)
		thumbFace.Image = if active then SLICES.Buttons.Gold else SLICES.Buttons.Purple
	end

	-- 1. Direct click-and-hold on the 16-bit Scrollbar Thumb!
	thumb.InputBegan:Connect(function(input: InputObject)
		if not canInteract() then
			return
		end
		local isPointer = input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		if not isPointer then
			return
		end
		cancelScrollTween(menu)
		mode = "Thumb"
		activeInput = input
		startX = input.Position.X
		startCanvasX = gallery.CanvasPosition.X
		dragging = true
		setThumbActive(true)
	end)

	-- 2. Click-and-hold anywhere on the Scrollbar Track jumps immediately AND lets you keep scrubbing!
	track.InputBegan:Connect(function(input: InputObject)
		if not canInteract() or mode == "Thumb" then
			return
		end
		local isPointer = input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		if not isPointer or insideGui(thumb, input.Position) then
			return
		end
		cancelScrollTween(menu)
		local clickX = screenPos(track, input.Position)
		local trackPos = track.AbsolutePosition.X
		local trackW = math.max(1, track.AbsoluteSize.X)
		local thumbW = thumb.AbsoluteSize.X
		local usable = math.max(1, trackW - thumbW)
		local frac = math.clamp((clickX - trackPos - thumbW * 0.5) / usable, 0, 1)
		local targetX = frac * maxScrollX()
		gallery.CanvasPosition = Vector2.new(targetX, 0)
		mode = "Thumb"
		activeInput = input
		startX = input.Position.X
		startCanvasX = targetX
		dragging = true
		setThumbActive(true)
	end)

	-- 3. Direct drag-to-scroll anywhere inside the Boss Gallery!
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if not canInteract() or mode ~= "None" then
			return
		end
		local isPointer = input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		if not isPointer then
			return
		end
		if insideGui(gallery, input.Position) then
			cancelScrollTween(menu)
			mode = "Gallery"
			activeInput = input
			startX = input.Position.X
			startCanvasX = gallery.CanvasPosition.X
			lastX = startX
			lastTime = os.clock()
			velocity = 0
			dragging = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not canInteract() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel and insideGui(holder, input.Position) then
			local step = (gallery.AbsoluteCanvasSize.X / total) * 0.55
			local targetX = math.clamp(gallery.CanvasPosition.X - input.Position.Z * step, 0, maxScrollX())
			cancelScrollTween(menu)
			local tween = TweenService:Create(
				gallery,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CanvasPosition = Vector2.new(targetX, 0) }
			)
			menu.scrollTween = tween
			tween:Play()
			return
		end

		if mode == "None" then
			return
		end
		local isMove = input.UserInputType == Enum.UserInputType.MouseMovement
			or (input.UserInputType == Enum.UserInputType.Touch and input == activeInput)
		if not isMove then
			return
		end

		local nowX = input.Position.X
		local maxS = maxScrollX()
		if mode == "Thumb" then
			local usable = math.max(1, track.AbsoluteSize.X - thumb.AbsoluteSize.X)
			local deltaFrac = (nowX - startX) / usable
			gallery.CanvasPosition = Vector2.new(math.clamp(startCanvasX + deltaFrac * maxS, 0, maxS), 0)
		elseif mode == "Gallery" then
			local dx = nowX - startX
			if not dragging and math.abs(dx) >= DRAG_THRESHOLD then
				dragging = true
				setThumbActive(true)
			end
			if dragging then
				local now = os.clock()
				local dt = math.max(0.008, now - lastTime)
				velocity = (lastX - nowX) / dt
				lastX = nowX
				lastTime = now
				gallery.CanvasPosition = Vector2.new(math.clamp(startCanvasX - dx, 0, maxS), 0)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if mode == "None" then
			return
		end
		local isRelease = input.UserInputType == Enum.UserInputType.MouseButton1
			or (input.UserInputType == Enum.UserInputType.Touch and input == activeInput)
		if not isRelease then
			return
		end
		local endedMode = mode
		local wasDragging = dragging
		mode = "None"
		activeInput = nil
		dragging = false
		setThumbActive(false)

		if endedMode == "Gallery" and wasDragging then
			menu.suppressClickUntil = os.clock() + 0.14
			if math.abs(velocity) > 120 then
				local targetX = math.clamp(gallery.CanvasPosition.X + velocity * 0.18, 0, maxScrollX())
				local tween = TweenService:Create(
					gallery,
					TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
					{ CanvasPosition = Vector2.new(targetX, 0) }
				)
				menu.scrollTween = tween
				tween:Play()
			end
		end
	end)
end

local function buildBottomRow(menu: BossRushMenu, content: Frame)
	-- Bottom-Left Wide 16-bit Telemetry Plate (CelestialTheme.plate!).
	local _, bar =
		CelestialTheme.plate("TelemetryBar", UDim2.fromScale(0, 0.852), UDim2.fromScale(0.735, 0.148), content, 6)

	-- Zone 1: BEST RUN + 10 pixel progress pips + footer / toast line.
	menu.bestLabel = SuperheroTheme.text(
		"BestRun",
		"BEST RUN: 0 / 10",
		COLORS.White,
		UDim2.fromScale(0.012, 0.04),
		UDim2.fromScale(0.32, 0.32),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 8 }
	)

	menu.bestPips = {}
	local total = #BossRushDefinitions.BOSSES
	local pipRowW = 0.320
	local pipGap = 0.005
	local pipW = (pipRowW - pipGap * (total - 1)) / total
	for i = 1, total do
		local pip = Instance.new("Frame")
		pip.Name = `Pip{i}`
		pip.BackgroundColor3 = BASE_COLORS.Track
		pip.BorderSizePixel = 0
		pip.Position = UDim2.fromScale(0.012 + (i - 1) * (pipW + pipGap), 0.42)
		pip.Size = UDim2.fromScale(pipW, 0.24)
		pip.ZIndex = 8
		pip.Parent = bar
		SuperheroTheme.stroke(pip, COLORS.Ink, 1.4)
		table.insert(menu.bestPips, pip)
	end

	menu.footer = SuperheroTheme.text(
		"Footer",
		FOOTER,
		COLORS.Muted,
		UDim2.fromScale(0.012, 0.72),
		UDim2.fromScale(0.34, 0.24),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 8 }
	)

	for _, xDiv in { 0.358, 0.688 } do
		local div = Instance.new("Frame")
		div.Name = "Divider"
		div.BackgroundColor3 = COLORS.AstralBorder
		div.BackgroundTransparency = 0.25
		div.BorderSizePixel = 0
		div.Position = UDim2.fromScale(xDiv, 0.12)
		div.Size = UDim2.new(0, 2, 0.76, 0)
		div.ZIndex = 8
		div.Parent = bar
	end

	-- Zone 2: CELESTIAL SEEDS + the owner's uploaded pixel-art Celestial Seed icon.
	CelestialTheme.seedCrystal(UDim2.fromScale(0.368, 0.08), UDim2.fromScale(0.072, 0.84), bar, 9)
	menu.seedTitleLabel = SuperheroTheme.text(
		"SeedTitle",
		"CELESTIAL SEEDS: 0 / 5",
		COLORS.AstralBright,
		UDim2.fromScale(0.440, 0.12),
		UDim2.fromScale(0.242, 0.36),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 8 }
	)
	menu.seedSubLabel = SuperheroTheme.text(
		"SeedSub",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.440, 0.54),
		UDim2.fromScale(0.242, 0.32),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 8 }
	)

	-- Zone 3: FIRST FULL CLEAR BONUS with real pixel currency icons.
	menu.firstClearTitle = SuperheroTheme.text(
		"FirstClearTitle",
		"FIRST FULL CLEAR BONUS",
		COLORS.GoldLight,
		UDim2.fromScale(0.702, 0.12),
		UDim2.fromScale(0.288, 0.32),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 8 }
	)
	local bonusRow = Instance.new("Frame")
	bonusRow.Name = "FirstClearIcons"
	bonusRow.BackgroundTransparency = 1
	bonusRow.Position = UDim2.fromScale(0.702, 0.48)
	bonusRow.Size = UDim2.fromScale(0.288, 0.42)
	bonusRow.ZIndex = 8
	bonusRow.Parent = bar
	menu.firstClearIcons = bonusRow

	local bonus = BossRushConfig.FIRST_CLEAR
	local bonusChips = {
		{
			icon = UiIcons.Gem,
			text = `+{SuperheroTheme.withCommas(bonus.gems)}`,
			color = COLORS.CyanLight,
			x = 0,
			w = 0.38,
		},
		{ icon = UiIcons.Emblem, text = `+{bonus.emblemTokens}`, color = COLORS.GoldLight, x = 0.39, w = 0.28 },
		{ icon = UiIcons.Ore, text = `+{bonus.ore}`, color = COLORS.AmberLight, x = 0.68, w = 0.32 },
	}
	for index, spec in bonusChips do
		local ico = SuperheroTheme.icon(
			`Icon{index}`,
			spec.icon,
			UDim2.fromScale(spec.x, 0.08),
			UDim2.fromScale(0.11, 0.84),
			bonusRow
		)
		ico.ZIndex = 9
		local value = SuperheroTheme.text(
			`Val{index}`,
			spec.text,
			spec.color,
			UDim2.fromScale(spec.x + 0.095, 0.08),
			UDim2.fromScale(spec.w - 0.09, 0.84),
			bonusRow,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 9 }
		)
		-- refreshBottomBar shows the gems with VIP and 2x GEMS counted, and the ore with VIP's.
		if spec.icon == UiIcons.Gem then
			menu.firstClearGems = value
		elseif spec.icon == UiIcons.Ore then
			menu.firstClearOre = value
		end
	end

	-- Bottom-Right chunky START RUSH CTA (transforms into locked daily countdown after a cash-out or clear).
	menu.start = SuperheroTheme.arcadeButton({
		name = "StartRush",
		text = "START DAILY RUSH",
		position = UDim2.fromScale(0.750, 0.852),
		size = UDim2.fromScale(0.250, 0.148),
		parent = content,
		palette = CelestialTheme.START_PALETTE,
		zIndex = 8,
	})

	local lockShade = Instance.new("Frame")
	lockShade.Name = "LockShade"
	lockShade.BackgroundColor3 = COLORS.Void
	lockShade.BackgroundTransparency = 0.56
	lockShade.BorderSizePixel = 0
	lockShade.Position = UDim2.fromScale(0.03, 0.05)
	lockShade.Size = UDim2.fromScale(0.94, 0.82)
	lockShade.Visible = false
	lockShade.ZIndex = 3
	lockShade.Parent = menu.start.face
	SuperheroTheme.corner(lockShade, 4)
	menu.startLockShade = lockShade

	local lockIcon = SuperheroTheme.icon(
		"LockIcon",
		UiIcons.Lock,
		UDim2.fromScale(0.09, 0.16),
		UDim2.fromScale(0.20, 0.56),
		menu.start.face,
		true
	)
	lockIcon.Visible = false
	lockIcon.ZIndex = 5
	menu.startLockIcon = lockIcon

	local cooldownSub = SuperheroTheme.text(
		"CooldownSub",
		"DAILY RESET",
		COLORS.Muted,
		UDim2.fromScale(0.26, 0.55),
		UDim2.fromScale(0.68, 0.24),
		menu.start.face,
		{ strokeThickness = 1.2, zIndex = 5 }
	)
	cooldownSub.Visible = false
	menu.startCooldownSub = cooldownSub
end

local function buildRulesPopup(menu: BossRushMenu, content: Frame, modalHolder: Instance)
	-- Clean "RULES" 16-bit arcade button perched symmetrically opposite X (no "?" clutter!).
	local rulesBtn = SuperheroTheme.arcadeButton({
		name = "RulesButton",
		text = "RULES",
		position = UDim2.fromScale(0.018, -0.012),
		size = UDim2.fromScale(0.088, 0.074),
		parent = modalHolder,
		palette = CelestialTheme.INTEL_PALETTE,
		zIndex = 12,
	})

	local shade = Instance.new("TextButton")
	shade.Name = "RulesShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 36
	shade.Visible = false
	shade.Parent = content

	local _, card =
		CelestialTheme.plate("RulesCard", UDim2.fromScale(0.18, 0.08), UDim2.fromScale(0.64, 0.84), shade, 37)

	SuperheroTheme.text(
		"Header",
		"CELESTIAL RUSH RULES",
		COLORS.GoldLight,
		UDim2.fromScale(0.05, 0.02),
		UDim2.fromScale(0.9, 0.09),
		card,
		{ strokeThickness = 2.2, zIndex = 39 }
	)

	local rules = {
		{
			title = "FREE RETRIES  •  RESETS AT 00:00 UTC",
			body = "Cash out or clear all 10 to finish for the day. Defeat or leaving pays nothing. Retry from boss 1 with fresh drops.",
			color = COLORS.GoldLight,
		},
		{
			title = `CELESTIAL MODE AT {math.round(BossRushConfig.CELESTIAL_AT * 100)}% HP`,
			body = `At half HP, each Celestial awakens: +{math.round(BossRushConfig.CELESTIAL_ATTACK * 100)}% damage and +{math.round(
				BossRushConfig.CELESTIAL_SPEED * 100
			)}% attack speed for the rest of the fight.`,
			color = COLORS.AstralBright,
		},
		{
			title = `FURY ENRAGE AFTER {BossRushConfig.FURY_AFTER}S`,
			body = `After {BossRushConfig.FURY_AFTER} seconds of battle, the boss enters Fury (+{math.round(
				BossRushConfig.FURY_ATTACK * 100
			)}% damage) and grows +{math.round(BossRushConfig.FURY_STEP_ATTACK * 100)}% stronger every {BossRushConfig.FURY_STEP}s.`,
			color = COLORS.CrimsonLight,
		},
		{
			title = `SURVIVOR HEAL & CASH OUT`,
			body = `Survivors heal {math.round(BossRushConfig.SURVIVOR_HEAL * 100)}% after each win. Cash out for gems, ore and emblem tokens only. Beat all 10 to keep gear.`,
			color = COLORS.EmeraldLight,
		},
		{
			title = gearRulesTitle(nil),
			body = `Every full clear grants +{BossRushConfig.SEEDS_PER_CLEAR} Celestial Seed. Spend {BossRushConfig.CRAFT_SEEDS} Seeds on any boss's Divine drop to craft it guaranteed.`,
			color = COLORS.CyanLight,
		},
	}

	local listY = 0.13
	local listH = 0.78
	local step = listH / #rules
	for index, spec in rules do
		local row = box(
			`Rule{index}`,
			UDim2.fromScale(0.03, listY + (index - 1) * step + 0.006),
			UDim2.fromScale(0.94, step - 0.016),
			card,
			39,
			BASE_COLORS.Inset
		)
		SuperheroTheme.stroke(row, COLORS.Ink, 1.8)
		local title = SuperheroTheme.text(
			"Title",
			spec.title,
			spec.color,
			UDim2.fromScale(0.03, 0.08),
			UDim2.fromScale(0.94, 0.30),
			row,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 40 }
		)
		-- refreshBottomBar redraws the gear rates with the player's 2x DROPS.
		if spec.title == gearRulesTitle(nil) then
			menu.rulesGearTitle = title
		end
		local body = wrapped(
			SuperheroTheme.text(
				"Body",
				spec.body,
				COLORS.OffWhite,
				UDim2.fromScale(0.03, 0.40),
				UDim2.fromScale(0.94, 0.54),
				row,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1, zIndex = 40 }
			),
			16
		)
		body.TextYAlignment = Enum.TextYAlignment.Top
	end

	SuperheroTheme.text(
		"CloseHint",
		"TAP ANYWHERE TO CLOSE",
		COLORS.Muted,
		UDim2.fromScale(0.05, 0.93),
		UDim2.fromScale(0.9, 0.055),
		card,
		{ strokeThickness = 1.2, zIndex = 39 }
	)

	rulesBtn.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		shade.Visible = not shade.Visible
	end)
	shade.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		shade.Visible = false
	end)
	menu.rulesShade = shade
end

local function buildItemPopup(menu: BossRushMenu, content: Frame)
	local shade = Instance.new("TextButton")
	shade.Name = "ItemShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.28
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 40
	shade.Visible = false
	shade.Parent = content

	local _, card = CelestialTheme.plate("Card", UDim2.fromScale(0.14, 0.08), UDim2.fromScale(0.72, 0.84), shade, 41)

	local iconFrame = box("IconFrame", UDim2.fromScale(0.025, 0.038), UDim2.fromScale(0.20, 0.30), card, 43, COLORS.Ink)
	SuperheroTheme.corner(iconFrame, 4)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = iconFrame
	menu.itemCard = buildRarityCard(iconFrame, 43, 0.06)

	menu.itemBadge = SuperheroTheme.rarityBadge({
		name = "RarityBadge",
		position = UDim2.fromScale(0.248, 0.042),
		size = UDim2.fromScale(0.24, 0.068),
		parent = card,
		zIndex = 43,
	})
	menu.itemSource = SuperheroTheme.text(
		"Source",
		"",
		COLORS.AstralBright,
		UDim2.fromScale(0.505, 0.046),
		UDim2.fromScale(0.47, 0.058),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 43 }
	)
	menu.itemName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.248, 0.125),
		UDim2.fromScale(0.72, 0.115),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2.4, zIndex = 43 }
	)
	menu.itemChance = SuperheroTheme.text(
		"Chance",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.248, 0.250),
		UDim2.fromScale(0.72, 0.062),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 43 }
	)

	local statsBar =
		box("StatsBar", UDim2.fromScale(0.025, 0.370), UDim2.fromScale(0.950, 0.095), card, 43, BASE_COLORS.Inset)
	SuperheroTheme.stroke(statsBar, COLORS.Ink, 1.8)
	menu.itemStats = wrapped(
		SuperheroTheme.text(
			"Stats",
			"",
			COLORS.EmeraldLight,
			UDim2.fromScale(0.025, 0.12),
			UDim2.fromScale(0.95, 0.76),
			statsBar,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 44 }
		),
		18
	)

	local passiveBox =
		box("PassiveBox", UDim2.fromScale(0.025, 0.485), UDim2.fromScale(0.950, 0.172), card, 43, BASE_COLORS.Inset)
	SuperheroTheme.stroke(passiveBox, COLORS.Ink, 1.8)
	menu.itemPassive = wrapped(
		SuperheroTheme.text(
			"Passive",
			"",
			COLORS.OffWhite,
			UDim2.fromScale(0.025, 0.08),
			UDim2.fromScale(0.95, 0.84),
			passiveBox,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 44 }
		),
		17
	)
	menu.itemPassive.TextYAlignment = Enum.TextYAlignment.Top

	local abilityBox =
		box("AbilityBox", UDim2.fromScale(0.025, 0.675), UDim2.fromScale(0.950, 0.175), card, 43, BASE_COLORS.Inset)
	SuperheroTheme.stroke(abilityBox, COLORS.Ink, 1.8)
	menu.itemAbility = wrapped(
		SuperheroTheme.text(
			"Ability",
			"",
			COLORS.AmberLight,
			UDim2.fromScale(0.025, 0.08),
			UDim2.fromScale(0.95, 0.84),
			abilityBox,
			{ align = Enum.TextXAlignment.Left, strokeThickness = 1.1, zIndex = 44 }
		),
		17
	)
	menu.itemAbility.TextYAlignment = Enum.TextYAlignment.Top

	SuperheroTheme.text(
		"Hint",
		"TAP OUTSIDE TO CLOSE",
		COLORS.Muted,
		UDim2.fromScale(0.025, 0.892),
		UDim2.fromScale(0.42, 0.06),
		card,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = 43 }
	)
	local craft = SuperheroTheme.arcadeButton({
		name = "Craft",
		text = "CRAFT DIVINE",
		position = UDim2.fromScale(0.54, 0.872),
		size = UDim2.fromScale(0.435, 0.11),
		parent = card,
		palette = CelestialTheme.START_PALETTE,
		zIndex = 44,
	})
	craft.root.Visible = false
	craft.root.Activated:Connect(function()
		local bossNum = menu.itemBossNumber
		if menu.itemGearId == nil or bossNum == nil or seeds(menu) < BossRushConfig.CRAFT_SEEDS then
			SoundPlayer.play("ui_error")
			return
		end
		SoundPlayer.play("ui_click")
		menu.callbacks.onCraft(bossNum)
	end)
	menu.craft = craft

	shade.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		shade.Visible = false
	end)
	menu.itemShade = shade
end

local function buildResult(menu: BossRushMenu, menuLayer: Frame)
	local result = SuperheroTheme.modal({
		name = "BossRushResult",
		title = "CELESTIAL RUSH",
		parent = menuLayer,
		size = UDim2.fromScale(0.73, 0.81),
	})
	CelestialTheme.dressModal(result)
	local content = result.content

	-- =========================================================================
	-- TOP OUTCOME BANNER (0.02 .. 0.29): Title + Telemetry Pills + 10-Pip Bar
	-- =========================================================================
	local banner =
		box("Banner", UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.27), content, 6, BASE_COLORS.Inset)
	banner.ClipsDescendants = true
	SuperheroTheme.corner(banner, 5)
	menu.resultBannerGrad = SuperheroTheme.gradient(banner, BASE_COLORS.PlateTop, BASE_COLORS.Inset, 90)
	menu.resultBannerStroke = SuperheroTheme.stroke(banner, COLORS.Gold, 2)

	menu.resultTitle = SuperheroTheme.text(
		"Ending",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.06),
		UDim2.fromScale(0.92, 0.40),
		banner,
		{ strokeThickness = 2.6, zIndex = 8 }
	)

	-- Compact Pills Row: [7 / 10]  [NEW BEST! / FREE RETRY / 1ST CLEAR!]
	local pillRow = Instance.new("Frame")
	pillRow.Name = "Pills"
	pillRow.BackgroundTransparency = 1
	pillRow.Position = UDim2.fromScale(0.04, 0.49)
	pillRow.Size = UDim2.fromScale(0.92, 0.24)
	pillRow.ZIndex = 8
	pillRow.Parent = banner
	local pillLayout = Instance.new("UIListLayout")
	pillLayout.FillDirection = Enum.FillDirection.Horizontal
	pillLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pillLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pillLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pillLayout.Padding = UDim.new(0.025, 0)
	pillLayout.Parent = pillRow

	local countPill = box("CountPill", UDim2.new(), UDim2.fromScale(0.24, 0.92), pillRow, 8, BASE_COLORS.Track)
	countPill.LayoutOrder = 1
	SuperheroTheme.corner(countPill, 3)
	menu.resultCountStroke = SuperheroTheme.stroke(countPill, COLORS.Gold, 1.4)
	menu.resultCountPill = SuperheroTheme.text(
		"Text",
		"0 / 10",
		COLORS.GoldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		countPill,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	local tagPill = box("TagPill", UDim2.new(), UDim2.fromScale(0.36, 0.92), pillRow, 8, BASE_COLORS.Track)
	tagPill.LayoutOrder = 2
	tagPill.Visible = false
	SuperheroTheme.corner(tagPill, 3)
	menu.resultTagPill = tagPill
	menu.resultTagStroke = SuperheroTheme.stroke(tagPill, COLORS.Emerald, 1.4)
	menu.resultTagText = SuperheroTheme.text(
		"Text",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		tagPill,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	local clockBox = box("ResetClock", UDim2.new(), UDim2.fromScale(0.34, 0.92), pillRow, 8, BASE_COLORS.Track)
	clockBox.LayoutOrder = 3
	SuperheroTheme.corner(clockBox, 3)
	SuperheroTheme.stroke(clockBox, COLORS.CyanLight, 1.4)
	menu.resultClock = SuperheroTheme.text(
		"Time",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0.025, 0.08),
		UDim2.fromScale(0.95, 0.84),
		clockBox,
		{ strokeThickness = 1.4, zIndex = 9 }
	)

	-- 10-Celestial Progress Pip Strip along bottom of banner
	local pipRow = Instance.new("Frame")
	pipRow.Name = "Pips"
	pipRow.BackgroundTransparency = 1
	pipRow.Position = UDim2.fromScale(0.08, 0.78)
	pipRow.Size = UDim2.fromScale(0.84, 0.14)
	pipRow.ZIndex = 8
	pipRow.Parent = banner
	local pipLayout = Instance.new("UIListLayout")
	pipLayout.FillDirection = Enum.FillDirection.Horizontal
	pipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pipLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pipLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pipLayout.Padding = UDim.new(0.012, 0)
	pipLayout.Parent = pipRow

	menu.resultPips = {}
	local totalBosses = #BossRushDefinitions.BOSSES
	for index = 1, totalBosses do
		local pip = Instance.new("Frame")
		pip.Name = `Pip{index}`
		pip.BackgroundColor3 = BASE_COLORS.Track
		pip.BorderSizePixel = 0
		pip.Size = UDim2.fromScale(0.085, 0.85)
		pip.LayoutOrder = index
		pip.ZIndex = 8
		pip.Parent = pipRow
		SuperheroTheme.corner(pip, 2)
		SuperheroTheme.stroke(pip, COLORS.Ink, 1.2)
		table.insert(menu.resultPips, pip)
	end

	-- =========================================================================
	-- REWARD TILES ROW (0.31 .. 0.56): Big Icon + Number Currency/Seed Tiles
	-- =========================================================================
	local rewardsRow = Instance.new("Frame")
	rewardsRow.Name = "RewardsRow"
	rewardsRow.BackgroundTransparency = 1
	rewardsRow.Position = UDim2.fromScale(0.03, 0.31)
	rewardsRow.Size = UDim2.fromScale(0.94, 0.24)
	rewardsRow.ZIndex = 6
	rewardsRow.Parent = content
	local rewardsLayout = Instance.new("UIListLayout")
	rewardsLayout.FillDirection = Enum.FillDirection.Horizontal
	rewardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rewardsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rewardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rewardsLayout.Padding = UDim.new(0.025, 0)
	rewardsLayout.Parent = rewardsRow
	menu.resultRewardsRow = rewardsRow

	local function makeRewardTile(
		name: string,
		iconImg: string,
		tagText: string,
		accent: Color3,
		valColor: Color3,
		order: number
	): (Frame, TextLabel, TextLabel)
		local tile = box(name, UDim2.new(), UDim2.fromScale(0.22, 0.94), rewardsRow, 6, BASE_COLORS.Inset)
		tile.LayoutOrder = order
		SuperheroTheme.corner(tile, 5)
		SuperheroTheme.gradient(tile, BASE_COLORS.PlateBottom, BASE_COLORS.Track, 90)
		SuperheroTheme.stroke(tile, accent, 1.8)

		local tagLbl = SuperheroTheme.text(
			"Tag",
			tagText,
			accent,
			UDim2.fromScale(0.05, 0.05),
			UDim2.fromScale(0.90, 0.22),
			tile,
			{ strokeThickness = 1.3, zIndex = 8 }
		)
		local ic =
			SuperheroTheme.icon("Icon", iconImg, UDim2.fromScale(0.5, 0.48), UDim2.fromScale(0.46, 0.42), tile, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.ZIndex = 8
		local valLbl = SuperheroTheme.text(
			"Value",
			"+0",
			valColor,
			UDim2.fromScale(0.05, 0.70),
			UDim2.fromScale(0.90, 0.26),
			tile,
			{ strokeThickness = 1.8, zIndex = 8 }
		)
		return tile, valLbl, tagLbl
	end

	menu.resultGemsTile, menu.resultGemsVal =
		makeRewardTile("GemsTile", UiIcons.Gem, "GEMS", COLORS.Cyan, COLORS.CyanLight, 1)
	menu.resultOreTile, menu.resultOreVal =
		makeRewardTile("OreTile", UiIcons.Ore, "ORE", BASE_COLORS.SteelLight, COLORS.OffWhite, 2)
	menu.resultTokensTile, menu.resultTokensVal =
		makeRewardTile("TokensTile", UiIcons.Emblem, "TOKENS", BASE_COLORS.PurpleLight, BASE_COLORS.PurpleLight, 3)
	menu.resultSeedTile, menu.resultSeedVal, menu.resultSeedSub =
		makeRewardTile("SeedTile", UiIcons.CelestialSeed, "SEED", COLORS.Gold, COLORS.GoldLight, 4)

	-- =========================================================================
	-- SHIMMERING GEAR TRAY (0.57 .. 0.74): Kept or Forfeited Drops
	-- =========================================================================
	local gearTray =
		box("GearTray", UDim2.fromScale(0.03, 0.57), UDim2.fromScale(0.94, 0.18), content, 6, BASE_COLORS.Inset)
	gearTray.Visible = false
	SuperheroTheme.corner(gearTray, 4)
	SuperheroTheme.stroke(gearTray, COLORS.Ink, 1.8)
	menu.resultGearTray = gearTray
	menu.resultEmptyBag = SuperheroTheme.icon(
		"EmptyBag",
		UiIcons.Bag,
		UDim2.fromScale(0.02, 0.12),
		UDim2.fromScale(0.115, 0.76),
		gearTray,
		false
	)
	menu.resultEmptyBag.ZIndex = 8

	local holder = box("Featured", UDim2.fromScale(0.017, 0.08), UDim2.fromScale(0.12, 0.84), gearTray, 7, COLORS.Ink)
	SuperheroTheme.corner(holder, 3)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = holder
	menu.resultGear = buildRarityCard(holder, 7, 0.055)
	menu.resultGearHeader = SuperheroTheme.text(
		"GearHeader",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.15, 0.06),
		UDim2.fromScale(0.82, 0.36),
		gearTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 12 }
	)
	menu.resultGearName = SuperheroTheme.text(
		"GearName",
		"",
		COLORS.White,
		UDim2.fromScale(0.15, 0.47),
		UDim2.fromScale(0.82, 0.44),
		gearTray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 12 }
	)

	-- =========================================================================
	-- Show the last opponent in place of the reward tiles on a loss.
	-- =========================================================================
	local at = UDim2.fromScale
	local defeatCard = box("DefeatCard", at(0.03, 0.32), at(0.94, 0.22), content, 6)
	defeatCard.Visible = false
	menu.resultDefeatCard = defeatCard
	defeatCard.BackgroundTransparency = 1
	menu.resultDefeatTitle, menu.resultDefeatPortrait =
		ResultKit.tile(defeatCard, "Opponent", at(0, 0), at(0.49, 1), UiIcons.Boss, "FELL TO", "", COLORS.CrimsonLight)
	ResultKit.tile(
		defeatCard,
		"Rewards",
		at(0.51, 0),
		at(0.49, 1),
		UiIcons.Lock,
		"REWARDS KEPT",
		"NONE",
		COLORS.GoldLight
	)

	-- Subtle bottom micro-caption (e.g., SOLD +500 GEMS or RESETS 00:00 UTC)
	menu.resultNote = SuperheroTheme.text(
		"Note",
		"",
		COLORS.Muted,
		UDim2.fromScale(0.04, 0.755),
		UDim2.fromScale(0.92, 0.054),
		content,
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	local P = SuperheroTheme.PALETTES
	local current: BossRushResult? = nil
	local function exit()
		result.shade.Visible = false
		menu.callbacks.onLeave()
	end
	local function stay()
		menu.dismiss = nil
	end
	local function leaveRush()
		local s = current
		if not result.shade.Visible or not s or menu.dismiss then
			return
		end
		if s.ending == "Defeated" and #s.forfeitedGear > 0 then
			menu.dismiss = ResultKit.dialog(menuLayer, "LEAVE RUSH?", function(body, modal)
				CelestialTheme.dressModal(modal)
				ResultKit.tile(
					body,
					"Lost",
					UDim2.fromScale(0.03, 0.04),
					UDim2.fromScale(0.46, 0.22),
					UiIcons.Bag,
					"LOST ON DEFEAT",
					tostring(#s.forfeitedGear),
					COLORS.CrimsonLight
				)
				ResultKit.tile(
					body,
					"Retry",
					UDim2.fromScale(0.51, 0.04),
					UDim2.fromScale(0.46, 0.22),
					UiIcons.Play,
					"RETRY TODAY",
					"FREE",
					COLORS.EmeraldLight
				)
				ResultKit.list(body, s.forfeitedGear, 0.025, 0.30, 0.97, 0.45, 2)
			end, {
				{ label = "STAY", palette = P.SpeedNormal, go = stay },
				{
					label = "LEAVE",
					palette = P.Leave,
					go = function()
						stay()
						exit()
					end,
				},
			}, stay)
		else
			exit()
		end
	end
	local leave = ResultKit.button(content, "Leave", "LEAVE", 0.03, 0.82, 0.26, 0.15, P.Leave, leaveRush)
	local extra = ResultKit.button(content, "Setup", "EDIT TEAM", 0.31, 0.82, 0.31, 0.15, P.SpeedNormal, function()
		local s = current
		if not s or not result.shade.Visible then
			return
		end
		result.shade.Visible = false
		if s.ending == "Defeated" then
			if menu.callbacks.onEdit then
				menu.callbacks.onEdit()
			else
				menu.callbacks.onLeave()
			end
		else
			BossRushMenu.open(menu)
			local boss = BossRushDefinitions.BOSSES[1]
			selectBoss(menu, 1, true)
			local item = BossRushRules.divine(boss)
			if item then
				openItem(menu, boss, item, BossRushRules.dropChances(boss)[#boss.items])
			end
		end
	end)
	local again = ResultKit.button(
		content,
		"Again",
		"VIEW RUSH",
		0.64,
		0.82,
		0.33,
		0.15,
		CelestialTheme.START_PALETTE,
		function()
			if not current or not result.shade.Visible then
				return
			end
			result.shade.Visible = false
			if current.ending == "Defeated" then
				menu.callbacks.onStart()
			else
				BossRushMenu.open(menu)
			end
		end
	)
	local inspect = MenuKit.blankButton("Inspect", COLORS.Ink, UDim2.new(), UDim2.fromScale(1, 1), gearTray)
	inspect.BackgroundTransparency = 1
	inspect.ZIndex = 22
	inspect.Activated:Connect(function()
		local s = current
		if not s or menu.dismiss then
			return
		end
		local clear = s.ending == "Cleared"
		local pieces = table.clone(if clear then s.gear else s.forfeitedGear)
		for _, sale in s.sales or {} do
			table.insert(pieces, sale)
		end
		if #pieces == 0 then
			return
		end
		menu.dismiss = ResultKit.dialog(menuLayer, "GEAR DETAILS", function(body, modal)
			CelestialTheme.dressModal(modal)
			if clear then
				ResultKit.loot(body, pieces, #s.gear)
			else
				ResultKit.tile(
					body,
					"Lost",
					UDim2.fromScale(0.03, 0.04),
					UDim2.fromScale(0.94, 0.22),
					UiIcons.Bag,
					"GEAR LOST",
					if s.ending == "Defeated" then "ON DEFEAT" else "ON CASH OUT",
					COLORS.CrimsonLight
				)
				ResultKit.list(body, pieces, 0.025, 0.30, 0.97, 0.45, 2)
			end
		end, { { label = "BACK TO RESULTS", palette = P.SpeedNormal, go = stay } }, stay)
	end)
	menu.setResultActions = function(s: BossRushResult)
		if menu.dismiss then
			menu.dismiss()
			stay()
		end
		current = s
		local retry = s.ending == "Defeated"
		local canCraft = s.seedsOwned >= BossRushConfig.CRAFT_SEEDS
		extra.root.Visible = retry or canCraft
		extra.setText(if retry then "EDIT TEAM" else "CRAFT DIVINE")
		again.setText(if retry then "RETRY BOSS 1" else "VIEW RUSH")
		again.root.Position = UDim2.fromScale(if extra.root.Visible then 0.64 else 0.52, 0.82)
		again.root.Size = UDim2.fromScale(if extra.root.Visible then 0.33 else 0.45, 0.15)
		leave.root.Size = UDim2.fromScale(if extra.root.Visible then 0.26 else 0.45, 0.15)
		clockBox.Visible = not retry
		menu.resultClock.Text = ""
		if not retry then
			task.defer(function()
				while current == s and result.shade.Visible and result.shade.Parent do
					local waitLeft = cooldownLeft(menu)
					local reset = if waitLeft > 0
						then "NEXT " .. BossRushRules.formatCooldown(waitLeft)
						else "RESET 00:00 UTC"
					menu.resultClock.Text = reset
					task.wait(1)
				end
			end)
		end
	end
	result.closeButton.root.Activated:Connect(leaveRush)
	result.shade.Activated:Connect(leaveRush)
	menu.result = result
end

function BossRushMenu.create(menuLayer: Frame, callbacks: Callbacks): BossRushMenu
	local modal = SuperheroTheme.modal({
		name = "BossRushMenu",
		title = "CELESTIAL RUSH",
		parent = menuLayer,
		size = UDim2.fromScale(0.92, 0.87),
		showBack = true,
	})
	CelestialTheme.dressModal(modal)

	local content = modal.content
	local modalHolder = modal.panel.root.Parent :: Instance
	local menu = {
		callbacks = callbacks,
		modal = modal,
		selected = nil,
		view = nil,
		running = false,
		suppressClickUntil = 0,
		scrollTween = nil,
		toastVersion = 0,
	} :: any

	buildLeftMonolith(menu, content)
	buildGallery(menu, content)
	buildBottomRow(menu, content)
	buildRulesPopup(menu, content, modalHolder)
	buildItemPopup(menu, content)
	buildResult(menu, menuLayer)

	local function closeMenu()
		if not modal.shade.Visible then
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_modal_close")
		callbacks.onClose()
	end
	modal.closeButton.root.Activated:Connect(closeMenu)
	modal.shade.Activated:Connect(closeMenu)

	if modal.backButton then
		modal.backButton.root.Activated:Connect(function()
			if not modal.shade.Visible then
				return
			end
			modal.shade.Visible = false
			SoundPlayer.play("ui_click")
			if callbacks.onBack then
				callbacks.onBack()
			else
				callbacks.onClose()
			end
		end)
	end

	menu.start.root.Activated:Connect(function()
		if not menu.running then
			local remaining = cooldownLeft(menu)
			if remaining > 0 then
				SoundPlayer.play("ui_error")
				showToast(menu, `NEXT CELESTIAL RUSH IN {BossRushRules.formatCooldown(remaining)}`)
				return
			end
		end
		if menu.view and #menu.view.team == 0 then
			SoundPlayer.play("ui_error")
			showToast(menu, "RECRUIT YOUR TEAM FIRST")
			return
		end
		modal.shade.Visible = false
		SoundPlayer.play("ui_click")
		callbacks.onStart()
	end)

	task.spawn(function()
		while modal.shade.Parent do
			if modal.shade.Visible then
				refreshStartButton(menu)
			end
			task.wait(1)
		end
	end)

	refresh(menu)
	return menu :: BossRushMenu
end

function BossRushMenu.open(menu: BossRushMenu)
	menu.itemShade.Visible = false
	menu.infoShade.Visible = false
	menu.rulesShade.Visible = false
	menu.selected = nil
	refresh(menu)
	menu.modal.shade.Visible = true
	menu.modal.panelScale.Scale = 0.92
	TweenService:Create(menu.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	task.defer(function()
		syncScrollbar(menu)
	end)
end

function BossRushMenu.close(menu: BossRushMenu)
	if not menu.modal.shade.Visible then
		return
	end
	menu.modal.shade.Visible = false
	SoundPlayer.play("ui_modal_close")
	menu.callbacks.onClose()
end

function BossRushMenu.isOpen(menu: BossRushMenu): boolean
	return menu.modal.shade.Visible
end

function BossRushMenu.setData(menu: BossRushMenu, view: PlayerView)
	menu.view = view
	refresh(menu)
end

function BossRushMenu.setRunning(menu: BossRushMenu, running: boolean)
	menu.running = running
	refreshStartButton(menu)
end

function BossRushMenu.refused(menu: BossRushMenu, reason: string)
	BossRushMenu.open(menu)
	SoundPlayer.play("ui_error")
	showToast(menu, reason)
end

function BossRushMenu.crafted(menu: BossRushMenu, gearId: string, quality: number)
	menu.itemShade.Visible = false
	local definition = GearDefinitions[gearId]
	SoundPlayer.play("prog_craft", { force = true })
	showToast(
		menu,
		`CRAFTED {if definition then string.upper(definition.name) else gearId} (GRADE {GearStats.grade(quality)}): IN YOUR BAG`,
		COLORS.EmeraldLight
	)
end

function BossRushMenu.craftRefused(menu: BossRushMenu, reason: string)
	SoundPlayer.play("ui_error")
	showToast(menu, reason)
end

function BossRushMenu.showResult(menu: BossRushMenu, shown: BossRushResult)
	local total = #BossRushDefinitions.BOSSES
	local isCleared = shown.ending == "Cleared"
	local isBanked = shown.ending == "Banked"
	local isDefeated = shown.ending == "Defeated"

	if isCleared then
		menu.resultTitle.Text = "ALL CELESTIALS DOWN!"
		menu.resultTitle.TextColor3 = COLORS.GoldLight
		menu.resultBannerStroke.Color = COLORS.Gold
		menu.resultBannerGrad.Color = ColorSequence.new(Color3.fromRGB(52, 66, 126), BASE_COLORS.Inset)
		menu.resultCountStroke.Color = COLORS.Gold
		menu.resultCountPill.TextColor3 = COLORS.GoldLight
	elseif isBanked then
		menu.resultTitle.Text = "CASHED OUT!"
		menu.resultTitle.TextColor3 = COLORS.EmeraldLight
		menu.resultBannerStroke.Color = COLORS.Emerald
		menu.resultBannerGrad.Color = ColorSequence.new(Color3.fromRGB(20, 74, 58), BASE_COLORS.Inset)
		menu.resultCountStroke.Color = COLORS.Emerald
		menu.resultCountPill.TextColor3 = COLORS.EmeraldLight
	else
		menu.resultTitle.Text = "DEFEATED"
		menu.resultTitle.TextColor3 = COLORS.CrimsonLight
		menu.resultBannerStroke.Color = COLORS.Crimson
		menu.resultBannerGrad.Color = ColorSequence.new(Color3.fromRGB(86, 22, 36), BASE_COLORS.Inset)
		menu.resultCountStroke.Color = COLORS.Crimson
		menu.resultCountPill.TextColor3 = COLORS.CrimsonLight
	end

	menu.resultCountPill.Text = `{shown.beaten} / {total}`

	-- Highlight tag pill (1ST CLEAR / NEW BEST / FREE RETRY)
	if shown.firstClear then
		menu.resultTagPill.Visible = true
		menu.resultTagText.Text = "1ST CLEAR BONUS!"
		menu.resultTagText.TextColor3 = COLORS.GoldLight
		menu.resultTagStroke.Color = COLORS.Gold
	elseif shown.improved then
		menu.resultTagPill.Visible = true
		menu.resultTagText.Text = "NEW BEST!"
		menu.resultTagText.TextColor3 = COLORS.GoldLight
		menu.resultTagStroke.Color = COLORS.Gold
	elseif isDefeated then
		menu.resultTagPill.Visible = true
		menu.resultTagText.Text = "FREE RETRY"
		menu.resultTagText.TextColor3 = COLORS.EmeraldLight
		menu.resultTagStroke.Color = COLORS.Emerald
	else
		menu.resultTagPill.Visible = false
	end

	-- 10-Celestial progress bar pips
	local pipLit = if isCleared then COLORS.GoldLight elseif isBanked then COLORS.EmeraldLight else COLORS.Amber
	for index, pip in menu.resultPips do
		pip.BackgroundColor3 = if index <= shown.beaten then pipLit else BASE_COLORS.Track
	end

	-- Reward Tiles (shown on Cleared / Banked; hidden on Defeated)
	local kept = shown.kept
	local totalGems = kept.gems + (if shown.firstClear then shown.firstClearGems else 0)
	local totalOre = kept.ore + (if shown.firstClear then shown.firstClearOre else 0)
	local totalTokens = kept.emblemTokens + (if shown.firstClear then shown.firstClearTokens else 0)

	menu.resultRewardsRow.Visible = not isDefeated
	menu.resultGemsTile.Visible = totalGems > 0
	menu.resultGemsVal.Text = `+{SuperheroTheme.withCommas(totalGems)}`
	menu.resultOreTile.Visible = totalOre > 0
	menu.resultOreVal.Text = `+{SuperheroTheme.withCommas(totalOre)}`
	menu.resultTokensTile.Visible = totalTokens > 0
	menu.resultTokensVal.Text = `+{SuperheroTheme.withCommas(totalTokens)}`
	menu.resultSeedTile.Visible = shown.seeds > 0
	menu.resultSeedVal.Text = `+{shown.seeds}`
	menu.resultSeedSub.Text = `SEEDS {shown.seedsOwned}/{BossRushConfig.CRAFT_SEEDS}`

	-- Defeat Card
	menu.resultDefeatCard.Visible = isDefeated
	if isDefeated then
		local boss = BossRushDefinitions.get(shown.beaten + 1)
		local sprite = if boss then SpriteSheets.enemies[boss.id] else nil
		menu.resultDefeatTitle.Text = if boss then boss.name else "CELESTIAL"
		menu.resultDefeatPortrait.Image = if sprite then sprite.card.image else UiIcons.Boss
	end

	-- Feature one item. The tray opens the complete, scrollable receipt.
	local pieces = table.clone(if isCleared then shown.gear else shown.forfeitedGear)
	for _, sale in shown.sales or {} do
		table.insert(pieces, sale)
	end
	local first = pieces[1]
	local header = menu.resultGearHeader
	local name = menu.resultGearName
	local holder = menu.resultGear.plate.Parent :: Frame
	menu.resultGearTray.Visible = true
	menu.resultEmptyBag.Visible = first == nil
	holder.Visible = first ~= nil
	name.Visible = first ~= nil
	if first then
		showOnCard(menu.resultGear, first.gearId)
		local more = if #pieces > 1 then `  +{#pieces - 1} MORE` else ""
		local sale = if isCleared and #shown.gear == 0 and shown.sales then shown.sales[1] else nil
		local status = if isDefeated
			then "LOST THIS ATTEMPT"
			elseif not isCleared then "FORFEITED ON CASH-OUT"
			elseif sale then (if sale.auto then "AUTO-SOLD" else "BAG FULL • SOLD") .. ` +{sale.gems} GEMS`
			else "ADDED TO BAG"
		header.Position = UDim2.fromScale(0.15, 0.06)
		header.Size = UDim2.fromScale(0.82, 0.36)
		header.Text = status .. more .. "  >"
		header.TextColor3 = if isDefeated
			then COLORS.CrimsonLight
			elseif isCleared then COLORS.GoldLight
			else COLORS.Muted
		name.Text = `{string.upper(ResultKit.name(first))}  •  {GearStats.grade(first.quality)}`
	else
		header.Position = UDim2.fromScale(0.16, 0.27)
		header.Size = UDim2.fromScale(0.82, 0.46)
		header.Text = "NO GEAR DROPS"
		header.TextColor3 = COLORS.Muted
	end

	-- Compact bottom note (sold gear gems or daily reset)
	local notes: { string } = {}
	if shown.gearSold > 0 and (#pieces > 1 or not shown.sales) and not shown.firstClear then
		table.insert(notes, `SOLD {shown.gearSold} GEAR: +{SuperheroTheme.withCommas(shown.gearSoldGems)} GEMS`)
	end
	if shown.firstClear then
		table.insert(
			notes,
			`BONUS INCLUDED  +{shown.firstClearGems} GEMS • +{shown.firstClearOre} ORE • +{shown.firstClearTokens} TOKENS`
		)
	end
	if isDefeated then
		table.insert(notes, "FRESH DROPS ON EVERY RETRY")
	end
	if #notes == 0 and not isDefeated then
		table.insert(
			notes,
			if isBanked then "CURRENCIES KEPT  •  RUN SPENT" else "RUN COMPLETE  •  RESETS 00:00 UTC"
		)
	end
	menu.resultNote.Text = table.concat(notes, "  •  ")

	menu.setResultActions(shown)
	menu.running = false
	menu.modal.shade.Visible = false
	menu.result.shade.Visible = true
	menu.result.panelScale.Scale = 0.92
	TweenService:Create(menu.result.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play(if isDefeated then "ui_error" else "ui_modal_open")
end

function BossRushMenu.resultOpen(menu: BossRushMenu): boolean
	return menu.result.shade.Visible
end

function BossRushMenu.hideResult(menu: BossRushMenu)
	if menu.dismiss then
		menu.dismiss()
		menu.dismiss = nil
	end
	menu.result.shade.Visible = false
end

return BossRushMenu
