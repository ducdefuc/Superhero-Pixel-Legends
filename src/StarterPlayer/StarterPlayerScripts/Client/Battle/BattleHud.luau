--!strict
-- The Comic-Tech Arcade Battle HUD:
-- - Top-center: Wave Command Banner (WAVE n + telemetry strip with BEST, BOSS IN n, and Team Power)
--   with tactile PAUSE / SPEED / AUTO arcade buttons underneath, and the crimson Boss HP bar below.
-- - Left rail: PLAY (opens Mission Select menu), HEROES (opens Heroes Roster menu, with smart
--   level-up notification pip) and PETS (opens the Pets menu, with a pip while eggs wait). Under
--   them, a small ADMIN button for players admin mode allows (AdminService), hidden for everyone else.
-- - Bottom row: Four floating rarity-framed Hero Cards with animated Hero-Color Ultimate Overcharge
--   VFX (rotating energy border current, outer power halo, rising pixel sparks, diagonal card sheen,
--   and tilted ULT! comic badge — no flat white box!) plus the animated Cosmic Portal SUMMON vault
--   (pixel-art vortex backdrop, orbiting sparks, live gem-charge meter, and a red tag: LIMITED BANNER! while
--   one runs, else xN! pulls).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local CardMeters = require(script.Parent.CardMeters)
local BattleLayout = require(script.Parent.BattleLayout)
local HopTag = require(script.Parent.Parent.UI.HopTag)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local ShopGlow = require(script.Parent.Parent.UI.ShopGlow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterInfo = BattleTypes.FighterInfo
type PetInfo = BattleTypes.PetView
type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local PALETTES = SuperheroTheme.PALETTES

-- Bottom row vertical placement inside the safe HUD (below y = 0.833 so cards sit on the bottom dock).
local CARD_Y = 0.850
local CARD_READY_Y = 0.845

local READY_PULSE_HZ = 2.2
-- A piece of gear landing in the bag makes the BAG tile's icon this much bigger for a moment.
local BAG_BUMP = 1.3
local BAG_BUMP_TIME = 0.3
-- A star's width in a card's star row, as a share of the row (narrower when more stars show).
local STAR_WIDTH = 0.16
local PORTRAIT_SPARKS = 4
local SUMMON_SPARKS = 6
-- How far the SHOP tile's faint light reaches (ShopGlow).
local SHOP_GLOW_SPREAD = 0.07
-- NEW SKINS! on the SHOP tile's top right corner (owner, 2026-12-28): over the battle on its right, where nothing
-- stands, so the shop's picture shows. Any higher and the MORE tile, which is drawn over this one, would cut it.
local SHOP_TAG: HopTag.Look = {
	name = "NewSkinsTag",
	place = UDim2.fromScale(1.2, 0.25),
	size = UDim2.fromScale(1.14, 0.52),
	tilt = -7,
	lines = { { text = "NEW", color = COLORS.GoldLight }, { text = "SKINS!", color = COLORS.White } },
}
-- CODES AVAILABLE! on the MORE tile, the same way, while a code waits that this player can use (owner, 2027-01-01).
-- It hops halfway between two hops of the SHOP's.
local CODES_TAG: HopTag.Look = {
	name = "CodesTag",
	place = UDim2.fromScale(1.46, 0.23),
	size = UDim2.fromScale(1.76, 0.58),
	tilt = -7,
	lines = { { text = "CODES", color = COLORS.GoldLight }, { text = "AVAILABLE!", color = COLORS.White } },
	after = 1.4,
}
-- The pet tile's grade letter colors, shared with the Pets menu.
local GRADE_COLORS = MenuKit.GRADE_COLORS
-- The pet tile's rim pulse when the skill fires: how big, and how long each way.
local PET_PULSE = 1.12
local PET_PULSE_TIME = 0.12
-- The boss's charge meter: violet while its ultimate charges, hot orange when it's ready.
local BOSS_CHARGE_LIGHT = Color3.fromRGB(214, 160, 255)
local BOSS_CHARGE_MAIN = Color3.fromRGB(140, 64, 222)
local BOSS_CHARGE_READY = Color3.fromRGB(242, 126, 22)

export type Callbacks = {
	onUltimate: (fighterId: number) -> (),
	onAuto: () -> (),
	onSpeed: () -> (),
	onPause: () -> (),
	onPlay: () -> (),
	onHeroes: () -> (),
	onBag: () -> (),
	onPets: () -> (),
	onMore: () -> (),
	onShop: () -> (),
	onSummon: () -> (),
	onAdmin: () -> (),
	-- The LEAVE row outside Infinite (setModeBar): LEAVE (after a second tap) and AUTO.
	onModeLeave: (() -> ())?,
	onModeAuto: (() -> ())?,
}

-- The LEAVE row on the battle screen outside Infinite (owner, 2026-12-16), under the level box: the
-- mode's red LEAVE and its AUTO toggle (none in Boss Rush, whose run goes on by itself).
export type ModeBar = {
	hasLeaveDialog: boolean?,
	leave: string,
	auto: string?,
	autoOn: boolean?,
}

type Card = {
	owner: TextLabel,
	ownerGrade: number?,
	ownerEmblem: string?,
	starsRow: Frame,
	slot: number,
	fighterId: number,
	defId: string,
	root: TextButton,
	auraOuter: Frame,
	auraInner: Frame,
	rim: Frame,
	rimGradient: UIGradient,
	trim: ImageLabel,
	rimStroke: UIStroke,
	plate: Frame,
	plateGradient: UIGradient,
	chargeSweep: Frame,
	portraitGlow: Frame,
	portraitSparks: { Frame },
	icon: ImageLabel,
	emblemIcon: ImageLabel,
	emblemShadow: ImageLabel,
	syncEmblem: () -> (),
	koBadge: TextLabel,
	setGrade: (number) -> (),
	ultBadge: Frame,
	ultBadgeLabel: TextLabel,
	ultBadgeScale: UIScale,
	nameLabel: TextLabel,
	roleIcon: ImageLabel,
	originIcon: ImageLabel,
	stars: { ImageLabel },
	levelLabel: TextLabel,
	hpMeter: SuperheroTheme.Meter,
	energyMeter: SuperheroTheme.Meter,
	energySweep: Frame,
	readyScale: UIScale,
	rarity: string,
	rarityColor: Color3,
	heroColor: Color3,
	hp: number,
	maxHp: number,
	energy: number,
	alive: boolean,
	requested: boolean,
	wasCharged: boolean,
	baseX: number,
}

-- The equipped pet's tile, left of the hero cards (Codex's pet HUD, docs/PETS.md "How pets look"):
-- its portrait, grade and name, the rarity on its trim, and under the portrait a cooldown strip
-- that fills, with the seconds left; at zero it says READY while the pet waits for something to
-- do, and its rim pulses once when the skill fires. Only a readout: pets fire by themselves.
-- A boss's special charging, as the battle last said (BossCharge): the seconds left of its cooldown
-- then (os.clock), and how fast they count down at 1x. ready: what the meter shows now.
type BossCharge = {
	timer: number,
	at: number,
	cooldown: number,
	pace: number,
	ready: boolean?,
}

type PetTile = {
	root: Frame,
	pulse: UIScale,
	rimGradient: UIGradient,
	trim: ImageLabel,
	plate: Frame,
	portrait: ImageLabel,
	gradeBadge: TextLabel,
	starStrip: Frame,
	starIcons: { ImageLabel },
	nameLabel: TextLabel,
	rarityLabel: TextLabel,
	meter: SuperheroTheme.Meter,
	readyScale: UIScale,
	rarityColor: Color3,
	-- The skill's cooldown; the seconds left when the battle last said, when (os.clock()) that was,
	-- and whether it was counting down then.
	cooldown: number,
	timer: number,
	timerAt: number,
	running: boolean,
	-- What the strip shows now ("12s" or "READY"), so it's only set when it changes.
	shown: string,
}

type SummonCard = {
	root: TextButton,
	holder: Frame,
	galaxy: ImageLabel,
	galaxyScale: UIScale,
	sparks: { Frame },
	orb: ImageLabel,
	orbShadow: ImageLabel,
	orbScale: UIScale,
	titleLabel: TextLabel,
	titleScale: UIScale,
	-- The red tag on its corner: LIMITED BANNER! while one runs, else how many recruits the gems pay for.
	pullBadge: Frame,
	pullBadgeLabel: TextLabel,
	pullBadgeGem: ImageLabel,
	pullBadgeScale: UIScale,
	-- The tag's rainbow rim, for a limited banner.
	pullBadgeRim: UIStroke,
	pullBadgeRainbow: UIGradient,
	limited: boolean,
	affordable: boolean,
}

-- A story stage, as the wave panel shows it in place of the wave: its label ("1-3"), its
-- difficulty's name and color, how many rounds it has, and whether its last round is a boss. A
-- Boss Rush run (`rush`) shows BOSS n/10 and its pile (setRushPile) instead.
export type StageHud = {
	origin: string?,
	label: string,
	difficulty: string,
	difficultyColor: Color3,
	rounds: number,
	bossLast: boolean,
	rush: boolean?,
	-- A World Boss fight: the wave panel shows the damage dealt him (setWorldDamage).
	world: boolean?,
}

type WorldMeters = {
	strip: Frame,
	ramp: TextLabel,
	pips: { Frame },
	judgement: SuperheroTheme.Meter,
}

type PileView = { root: Frame, gems: TextLabel, ore: TextLabel, tokens: TextLabel }

export type Hud = {
	firstGoal: boolean?,
	party: boolean,
	callbacks: Callbacks,
	-- Top-center wave command panel
	wavePanel: SuperheroTheme.Panel,
	waveLabel: TextLabel,
	bestLabel: TextLabel,
	bossIcon: ImageLabel,
	bossLine: TextLabel,
	powerLabel: TextLabel,
	isBossWave: boolean,
	-- Boss Rush: the wave panel's line for the run's pile (setRushPile).
	rushPile: PileView,
	-- The story stage being fought (nil in Infinite), and the player's best wave in Infinite.
	stage: StageHud?,
	bestWave: number,
	-- Control buttons beneath wave panel
	pauseButton: SuperheroTheme.ArcadeButton,
	speedButton: SuperheroTheme.ArcadeButton,
	autoButton: SuperheroTheme.ArcadeButton,
	autoLed: Frame,
	pausedBanner: Frame,
	-- Boss HP bar
	bossPanel: SuperheroTheme.Panel,
	bossPortrait: ImageLabel,
	bossName: TextLabel,
	bossHpText: TextLabel,
	bossMeter: SuperheroTheme.Meter,
	-- The boss's ultimate charging: the meter under its HP, and what the battle last said of it
	-- (BossCharge), nil until it says.
	bossCharge: SuperheroTheme.Meter,
	bossChargeState: BossCharge?,
	bossId: number?,
	worldMeters: WorldMeters,
	-- Left navigation rail
	playTile: SuperheroTheme.SidebarTile,
	heroesTile: SuperheroTheme.SidebarTile,
	-- BAG: opens the bag (BagMenu).
	bagTile: SuperheroTheme.SidebarTile,
	-- PETS: opens the Pets menu, with a red dot while eggs wait to hatch.
	petsTile: SuperheroTheme.SidebarTile,
	moreTile: SuperheroTheme.SidebarTile,
	shopTile: SuperheroTheme.SidebarTile,
	shopGlow: { Frame },
	-- NEW SKINS! on the SHOP tile's corner.
	shopTag: HopTag.Tag,
	-- CODES AVAILABLE! on the MORE tile's corner (setPlayerData).
	codesTag: HopTag.Tag,
	-- ADMIN: opens the admin panel (pinned top-right below Gems); only shown when admin mode allows.
	adminButton: SuperheroTheme.ArcadeButton,
	-- Bottom floating cards + Summon vault
	cards: { Card },
	summonCard: SummonCard,
	petTile: PetTile,
	-- Cached state
	paused: boolean,
	speed: number,
	auto: boolean,
	grades: { [string]: number },
	emblems: { [string]: string },
	-- Whether a pet is equipped (its tile shows and the cards make room for it), and lays the HUD
	-- out again for the screen as it is.
	withPet: boolean,
	relayout: () -> (),
	-- The LEAVE row (setModeBar), what it shows, until when a first LEAVE tap waits for the second,
	-- and the hint line under it (modeHint).
	modeBar: Frame,
	modeLeave: SuperheroTheme.ArcadeButton,
	modeAuto: SuperheroTheme.ArcadeButton,
	modeHintLabel: TextLabel,
	idleLabel: TextLabel,
	modeSpec: ModeBar?,
	modeArmedUntil: number,
	modeHintCount: number,
	-- Whether the row is narrow (placeModeBar), so its buttons' words take two lines.
	modeNarrow: boolean,
}

local BattleHud = {}

local function buildWavePanel(
	hudLayer: Frame,
	layout: BattleLayout.HudLayout
): (SuperheroTheme.Panel, TextLabel, TextLabel, ImageLabel, TextLabel, TextLabel, PileView)
	local panel = SuperheroTheme.panel({
		name = "WavePanel",
		position = UDim2.fromOffset(layout.waveCenterX, layout.topY),
		size = UDim2.fromOffset(layout.waveW, layout.waveH),
		anchor = Vector2.new(0.5, 0),
		parent = hudLayer,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		rivets = true,
		halftone = true,
		zIndex = 3,
	})

	local waveLabel = SuperheroTheme.text(
		"WaveLabel",
		"WAVE 1",
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.50),
		panel.body,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 2.5, zIndex = 5 }
	)
	local waveGrad = Instance.new("UIGradient")
	waveGrad.Color = ColorSequence.new(COLORS.White, COLORS.GoldLight)
	waveGrad.Rotation = 90
	waveGrad.Parent = waveLabel

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.BackgroundColor3 = COLORS.Steel
	divider.BackgroundTransparency = 0.35
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromScale(0.04, 0.60)
	divider.Size = UDim2.new(0.92, 0, 0, 1)
	divider.ZIndex = 5
	divider.Parent = panel.body

	local tray = Instance.new("Frame")
	tray.Name = "Telemetry"
	tray.BackgroundColor3 = COLORS.Inset
	tray.BackgroundTransparency = 0.25
	tray.BorderSizePixel = 0
	tray.Position = UDim2.fromScale(0.02, 0.63)
	tray.Size = UDim2.fromScale(0.96, 0.32)
	tray.ZIndex = 4
	tray.Parent = panel.body
	SuperheroTheme.corner(tray, 2)

	local bestLabel = SuperheroTheme.text(
		"Best",
		"BEST --",
		COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.26, 0.76),
		tray,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)

	local bossGroup = Instance.new("Frame")
	bossGroup.Name = "BossGroup"
	bossGroup.BackgroundTransparency = 1
	bossGroup.Position = UDim2.fromScale(0.32, 0.06)
	bossGroup.Size = UDim2.fromScale(0.37, 0.88)
	bossGroup.ZIndex = 5
	bossGroup.Parent = tray

	local bossIcon = SuperheroTheme.icon(
		"BossIcon",
		UiIcons.Boss,
		UDim2.fromScale(0.0, 0.5),
		UDim2.fromScale(0.22, 0.86),
		bossGroup,
		true
	)
	bossIcon.AnchorPoint = Vector2.new(0, 0.5)
	bossIcon.ZIndex = 5

	local bossLine = SuperheroTheme.text(
		"BossLine",
		`BOSS IN {Waves.wavesToBoss(1)}`,
		COLORS.AmberLight,
		UDim2.fromScale(0.21, 0.08),
		UDim2.fromScale(0.79, 0.84),
		bossGroup,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)

	local powerGroup = Instance.new("Frame")
	powerGroup.Name = "PowerGroup"
	powerGroup.BackgroundTransparency = 1
	powerGroup.Position = UDim2.fromScale(0.71, 0.06)
	powerGroup.Size = UDim2.fromScale(0.27, 0.88)
	powerGroup.ZIndex = 5
	powerGroup.Parent = tray

	local powerIcon = SuperheroTheme.icon(
		"PowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.04, 0.5),
		UDim2.fromScale(0.26, 0.9),
		powerGroup,
		true
	)
	powerIcon.AnchorPoint = Vector2.new(0, 0.5)
	powerIcon.ZIndex = 5

	local powerLabel = SuperheroTheme.text(
		"Power",
		"--",
		COLORS.GoldLight,
		UDim2.fromScale(0.32, 0.08),
		UDim2.fromScale(0.66, 0.84),
		powerGroup,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 5 }
	)

	local pile = MenuKit.frame("RushPile", COLORS.Inset, UDim2.new(), UDim2.fromScale(1, 1), bossGroup)
	pile.BackgroundTransparency = 1
	pile.Visible = false
	pile.ZIndex = 5
	local function amount(name: string, image: string, color: Color3, x: number, width: number)
		local icon = SuperheroTheme.icon(
			name .. "Icon",
			image,
			UDim2.fromScale(x, 0.12),
			UDim2.fromScale(0.115, 0.76),
			pile,
			false
		)
		icon.ZIndex = 6
		return SuperheroTheme.text(
			name,
			"0",
			color,
			UDim2.fromScale(x + 0.12, 0.13),
			UDim2.fromScale(width - 0.13, 0.74),
			pile,
			{ zIndex = 6, strokeThickness = 1.1 }
		)
	end
	local pileView = {
		root = pile,
		gems = amount("Gems", UiIcons.Gem, COLORS.CyanLight, 0, 0.405),
		ore = amount("Ore", UiIcons.Ore, COLORS.OffWhite, 0.41, 0.29),
		tokens = amount("Tokens", UiIcons.Emblem, COLORS.PurpleLight, 0.705, 0.29),
	}
	return panel, waveLabel, bestLabel, bossIcon, bossLine, powerLabel, pileView
end

local function buildControlStrip(
	hudLayer: Frame,
	layout: BattleLayout.HudLayout
): (
	Frame,
	SuperheroTheme.ArcadeButton,
	SuperheroTheme.ArcadeButton,
	SuperheroTheme.ArcadeButton,
	Frame
)
	local strip = Instance.new("Frame")
	strip.Name = "ControlStrip"
	strip.BackgroundTransparency = 1
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Position = UDim2.fromOffset(layout.controlsCenterX, layout.controlsY)
	strip.Size = UDim2.fromOffset(layout.controlsW, layout.controlsH)
	strip.ZIndex = 4
	strip.Parent = hudLayer

	local pauseButton = SuperheroTheme.arcadeButton({
		name = "PauseButton",
		text = "PAUSE",
		position = UDim2.fromScale(0.0, 0),
		size = UDim2.fromScale(0.318, 1),
		parent = strip,
		palette = PALETTES.PauseIdle,
		icon = UiIcons.Pause,
		zIndex = 4,
	})

	local speedButton = SuperheroTheme.arcadeButton({
		name = "SpeedButton",
		text = "1x",
		position = UDim2.fromScale(0.341, 0),
		size = UDim2.fromScale(0.318, 1),
		parent = strip,
		palette = PALETTES.SpeedNormal,
		icon = UiIcons.Speed,
		zIndex = 4,
	})

	local autoButton = SuperheroTheme.arcadeButton({
		name = "AutoButton",
		text = "AUTO",
		position = UDim2.fromScale(0.682, 0),
		size = UDim2.fromScale(0.318, 1),
		parent = strip,
		palette = PALETTES.AutoOff,
		zIndex = 4,
	})
	autoButton.label.Position = UDim2.fromScale(0.24, 0.12)
	autoButton.label.Size = UDim2.fromScale(0.68, 0.64)

	local autoLed = Instance.new("Frame")
	autoLed.Name = "Led"
	autoLed.AnchorPoint = Vector2.new(0.5, 0.5)
	autoLed.Position = UDim2.fromScale(0.15, 0.44)
	autoLed.Size = UDim2.fromOffset(10, 10)
	autoLed.BackgroundColor3 = COLORS.SlateDeep
	autoLed.BorderSizePixel = 0
	autoLed.ZIndex = 6
	autoLed.Parent = autoButton.face
	SuperheroTheme.corner(autoLed, 5)
	SuperheroTheme.stroke(autoLed, COLORS.Ink, 1.5)

	return strip, pauseButton, speedButton, autoButton, autoLed
end

-- How long a first LEAVE tap waits for the second, and how long the AUTO hint stays.
local LEAVE_CONFIRM = 3
local MODE_HINT_TIME = 3.5

-- The LEAVE row (BattleHud.setModeBar): a red LEAVE and an AUTO toggle side by side, and a hint
-- under them. placeModeBar places and sizes them.
local function buildModeBar(
	hudLayer: Frame
): (Frame, SuperheroTheme.ArcadeButton, SuperheroTheme.ArcadeButton, TextLabel)
	local bar = Instance.new("Frame")
	bar.Name = "ModeBar"
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.ZIndex = 4
	bar.Parent = hudLayer
	local leave = SuperheroTheme.arcadeButton({
		name = "ModeLeave",
		text = "LEAVE",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(0.49, 1),
		parent = bar,
		palette = PALETTES.Leave,
		zIndex = 4,
	})
	local auto = SuperheroTheme.arcadeButton({
		name = "ModeAuto",
		text = "AUTO: OFF",
		position = UDim2.fromScale(0.51, 0),
		size = UDim2.fromScale(0.49, 1),
		parent = bar,
		palette = PALETTES.AutoOff,
		zIndex = 4,
	})
	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.EmeraldLight,
		UDim2.fromScale(0, 1),
		UDim2.fromScale(1, 0),
		bar,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 5 }
	)
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.Visible = false
	return bar, leave, auto, hint
end

-- A LEAVE row button's words: on a narrow row the last one goes on a second line, so they stay
-- readable ("AUTO:" over "REPEAT").
local function setModeText(hud: Hud, button: SuperheroTheme.ArcadeButton, text: string)
	button.setText(if hud.modeNarrow then (string.gsub(text, " (%S+)$", "\n%1")) else text)
end

-- Under the level box (BattleLayout.underLevel). Where the row is narrower than that, the buttons get
-- two lines. The hint has the space under the row, down to the boss bar.
local function placeModeBar(hud: Hud, layout: BattleLayout.HudLayout)
	local row = BattleLayout.underLevel(layout, layout.levelW * 1.5)
	local width, top = row.w, row.y
	BattleLayout.put(hud.modeBar, row)
	local hintGap = math.max(2, math.round(layout.viewH * 0.006))
	local hintTop = layout.controlsH + hintGap
	hud.modeHintLabel.Position = UDim2.fromOffset(0, hintTop)
	hud.modeHintLabel.Size = UDim2.fromOffset(width, layout.bossY - hintGap - top - hintTop)

	local narrow = width < layout.levelW
	for _, button in { hud.modeLeave, hud.modeAuto } do
		button.label.Position = if narrow then UDim2.fromScale(0.04, 0.05) else UDim2.fromScale(0.08, 0.12)
		button.label.Size = if narrow then UDim2.fromScale(0.92, 0.78) else UDim2.fromScale(0.84, 0.64)
	end
	if narrow ~= hud.modeNarrow then
		hud.modeNarrow = narrow
		-- The words again, on one line or two.
		BattleHud.setModeBar(hud, hud.modeSpec)
	end
end

-- The idle rejoin's line (docs/IDLE_REJOIN.md), in every mode: on the floor between the fighters' feet
-- and the hero cards, clear of the cards' ULT! badges.
local function buildIdleLabel(hudLayer: Frame): TextLabel
	local label = SuperheroTheme.text(
		"IdleNotice",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0),
		UDim2.fromOffset(0, 0),
		hudLayer,
		{ strokeThickness = 2, zIndex = 6 }
	)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Visible = false
	return label
end

local function placeIdleLabel(label: TextLabel, layout: BattleLayout.HudLayout)
	label.Position = UDim2.new(0.5, 0, 0, layout.viewH - layout.cardH - math.round(layout.viewH * 0.045))
	label.Size = UDim2.fromOffset(layout.waveW, math.max(12, math.round(layout.viewH * 0.03)))
end

local function buildPausedBanner(hudLayer: Frame, layout: BattleLayout.HudLayout, onResume: () -> ()): Frame
	local banner = Instance.new("Frame")
	banner.Name = "PausedBanner"
	banner.BackgroundTransparency = 1
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.37)
	banner.Size = UDim2.fromOffset(layout.pausedW, layout.pausedH)
	banner.Visible = false
	banner.ZIndex = 7
	banner.Parent = hudLayer

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = banner,
		rimLight = COLORS.AmberLight,
		rimMid = COLORS.Amber,
		rimDeep = COLORS.AmberDeep,
		rivets = true,
		zIndex = 7,
	})

	local click = Instance.new("TextButton")
	click.Name = "ResumeClick"
	click.Text = ""
	click.BackgroundTransparency = 1
	click.Size = UDim2.fromScale(1, 1)
	click.ZIndex = 9
	click.Parent = panel.body
	click.Activated:Connect(function()
		SoundPlayer.play("ui_resume")
		onResume()
	end)

	SuperheroTheme.text(
		"Title",
		"PAUSED",
		COLORS.AmberLight,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.54),
		panel.body,
		{ strokeThickness = 2.2, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Sub",
		"TAP TO RESUME",
		COLORS.OffWhite,
		UDim2.fromScale(0.06, 0.62),
		UDim2.fromScale(0.88, 0.30),
		panel.body,
		{ strokeThickness = 1.4, zIndex = 8 }
	)

	return banner
end

-- The ramp and Judgement share the boss bar's scale. Keep both separate from
-- the charge meter so an incoming ultimate remains visible during Judgement.
local function buildWorldMeters(root: Frame): WorldMeters
	local strip = Instance.new("Frame")
	strip.Name = "WorldRamp"
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Position = UDim2.fromScale(0.5, 1.04)
	strip.Size = UDim2.fromScale(0.78, 0.39)
	strip.BackgroundColor3 = COLORS.Inset
	strip.BorderSizePixel = 0
	strip.ZIndex = 8
	strip.Visible = false
	strip.Parent = root
	SuperheroTheme.corner(strip, 3)
	SuperheroTheme.stroke(strip, COLORS.Ink, 2)
	local ramp = SuperheroTheme.text(
		"Damage",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.02, 0.08),
		UDim2.fromScale(0.26, 0.84),
		strip,
		{ strokeThickness = 1.4, zIndex = 9 }
	)
	-- The cap ends combat before a ramp at the exact same instant can apply.
	local steps = math.ceil(WorldBossConfig.CAP / WorldBossConfig.RAMP_EVERY) - 1
	local pips = {}
	for i = 1, steps do
		local pip = Instance.new("Frame")
		pip.Name = `Step{i}`
		pip.Position = UDim2.fromScale(0.3 + (i - 1) * 0.68 / steps, 0.2)
		pip.Size = UDim2.fromScale(0.55 / steps, 0.6)
		pip.BorderSizePixel = 0
		pip.ZIndex = 9
		pip.Parent = strip
		table.insert(pips, pip)
	end

	local judgement = SuperheroTheme.meter({
		name = "FinalJudgement",
		position = UDim2.fromScale(0, 1.24),
		size = UDim2.fromScale(1, 1.2),
		parent = strip,
		fillLight = COLORS.GoldLight,
		fillMain = COLORS.Gold,
		text = "",
		zIndex = 9,
	})
	judgement.track.Visible = false
	return { strip = strip, ramp = ramp, pips = pips, judgement = judgement }
end

local function buildBossBar(
	hudLayer: Frame,
	layout: BattleLayout.HudLayout
): (
	SuperheroTheme.Panel,
	ImageLabel,
	TextLabel,
	TextLabel,
	SuperheroTheme.Meter,
	SuperheroTheme.Meter
)
	local panel = SuperheroTheme.panel({
		name = "BossBar",
		position = UDim2.fromOffset(layout.bossCenterX, layout.bossY),
		size = UDim2.fromOffset(layout.bossW, layout.bossH),
		anchor = Vector2.new(0.5, 0),
		parent = hudLayer,
		rimLight = COLORS.CrimsonLight,
		rimMid = COLORS.Crimson,
		rimDeep = COLORS.CrimsonDeep,
		rivets = true,
		zIndex = 4,
	})
	panel.root.Visible = false

	local portraitWell = Instance.new("Frame")
	portraitWell.Name = "PortraitWell"
	portraitWell.BackgroundColor3 = COLORS.Inset
	portraitWell.BorderSizePixel = 0
	portraitWell.AnchorPoint = Vector2.new(0, 0.5)
	portraitWell.Position = UDim2.fromScale(0.015, 0.5)
	portraitWell.Size = UDim2.fromScale(0.11, 0.84)
	portraitWell.ZIndex = 5
	portraitWell.Parent = panel.body
	SuperheroTheme.corner(portraitWell, 2)
	SuperheroTheme.stroke(portraitWell, COLORS.Crimson, 1.5)
	local wellAspect = Instance.new("UIAspectRatioConstraint")
	wellAspect.AspectRatio = 1
	wellAspect.Parent = portraitWell

	local portrait =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.92), portraitWell, true)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 6

	local bossTag = SuperheroTheme.text(
		"Tag",
		"BOSS",
		COLORS.White,
		UDim2.fromScale(0.125, 0.10),
		UDim2.fromScale(0.11, 0.34),
		panel.body,
		{ strokeThickness = 1.4, zIndex = 6 }
	)
	bossTag.BackgroundTransparency = 0
	bossTag.BackgroundColor3 = COLORS.Crimson
	SuperheroTheme.corner(bossTag, 2)
	SuperheroTheme.stroke(bossTag, COLORS.Ink, 1.5)

	local nameLabel = SuperheroTheme.text(
		"BossName",
		"",
		COLORS.White,
		UDim2.fromScale(0.248, 0.08),
		UDim2.fromScale(0.42, 0.38),
		panel.body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)

	local hpText = SuperheroTheme.text(
		"BossHpText",
		"",
		COLORS.White,
		UDim2.fromScale(0.68, 0.10),
		UDim2.fromScale(0.295, 0.34),
		panel.body,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = 6 }
	)

	local hpMeter = SuperheroTheme.meter({
		name = "Hp",
		position = UDim2.fromScale(0.125, 0.47),
		size = UDim2.fromScale(0.85, 0.27),
		parent = panel.body,
		fillLight = COLORS.CrimsonLight,
		fillMain = COLORS.Crimson,
		zIndex = 5,
	})

	-- Its ultimate (its special) charging, under the HP.
	local chargeMeter = SuperheroTheme.meter({
		name = "Charge",
		position = UDim2.fromScale(0.125, 0.79),
		size = UDim2.fromScale(0.85, 0.12),
		parent = panel.body,
		fillLight = BOSS_CHARGE_LIGHT,
		fillMain = BOSS_CHARGE_MAIN,
		zIndex = 5,
	})
	chargeMeter.track.Visible = false

	return panel, portrait, nameLabel, hpText, hpMeter, chargeMeter
end

-- Where the left rail's tile number `index` (from 1, top first) goes.
local function railTileY(layout: BattleLayout.HudLayout, index: number): number
	return layout.railY + (index - 1) * (layout.tileH + layout.tileGap)
end

-- The left rail's tiles, top first: PLAY, HEROES, BAG, PETS, MORE, SHOP.
local RAIL_BAG = 3
local RAIL_PETS = 4
local RAIL_MORE = 5
local RAIL_SHOP = 6

local function buildLeftRail(
	hudLayer: Frame,
	layout: BattleLayout.HudLayout
): (
	SuperheroTheme.SidebarTile,
	SuperheroTheme.SidebarTile,
	SuperheroTheme.SidebarTile,
	SuperheroTheme.SidebarTile,
	SuperheroTheme.SidebarTile,
	SuperheroTheme.SidebarTile
)
	local playTile = SuperheroTheme.sidebarTile({
		name = "PlayTile",
		text = "PLAY",
		icon = UiIcons.Play,
		position = UDim2.fromOffset(layout.railX, layout.railY),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.PlayTile,
		zIndex = 4,
	})
	playTile.setActive(true)

	local heroesTile = SuperheroTheme.sidebarTile({
		name = "HeroesTile",
		text = "HEROES",
		icon = UiIcons.Heroes,
		position = UDim2.fromOffset(layout.railX, railTileY(layout, 2)),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.HeroesTile,
		zIndex = 4,
	})

	local bagTile = SuperheroTheme.sidebarTile({
		name = "BagTile",
		text = "BAG",
		icon = UiIcons.Bag,
		position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_BAG)),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.BagTile,
		zIndex = 4,
	})

	-- Crisp 16-bit paw-egg emblem on the PETS rail tile.
	local petsTile = SuperheroTheme.sidebarTile({
		name = "PetsTile",
		text = "PETS",
		icon = UiIcons.PetsNav,
		position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_PETS)),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.PetsTile,
		zIndex = 4,
	})

	local moreTile = SuperheroTheme.sidebarTile({
		name = "MoreTile",
		text = "MORE",
		icon = UiIcons.More,
		position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_MORE)),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.MoreTile,
		zIndex = 4,
	})

	local shopTile = SuperheroTheme.sidebarTile({
		name = "ShopTile",
		text = "SHOP",
		icon = UiIcons.Shop,
		position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_SHOP)),
		size = UDim2.fromOffset(layout.tileW, layout.tileH),
		parent = hudLayer,
		palette = PALETTES.ShopTile,
		zIndex = 4,
	})

	return playTile, heroesTile, bagTile, petsTile, moreTile, shopTile
end

-- Its colors while admin mode is off (gold while it's on).
local ADMIN_PALETTE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.GoldLight,
	slice = UiIcons.Slices.Buttons.Slate,
}

-- Top-right, under STATS (BattleLayout.topRight).
local function placeAdminButton(button: SuperheroTheme.ArcadeButton, layout: BattleLayout.HudLayout)
	BattleLayout.put(button.root, BattleLayout.topRight(layout).admin)
end

local function buildAdminButton(hudLayer: Frame, layout: BattleLayout.HudLayout): SuperheroTheme.ArcadeButton
	local button = SuperheroTheme.arcadeButton({
		name = "AdminButton",
		text = "ADMIN",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(1, 1),
		parent = hudLayer,
		palette = ADMIN_PALETTE,
		zIndex = 4,
	})
	button.root.Visible = false
	placeAdminButton(button, layout)
	return button
end

-- Fires a brief bright comic flash across a card when the player triggers its ultimate.
local function flashCard(plate: Frame, heroColor: Color3)
	local flash = Instance.new("Frame")
	flash.Name = "TriggerFlash"
	flash.BackgroundColor3 = heroColor:Lerp(COLORS.White, 0.6)
	flash.BackgroundTransparency = 0.12
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 12
	flash.Parent = plate
	TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	task.delay(0.3, flash.Destroy, flash)
end

-- Use the same sliced metal corners as the Heroes collection. Leave some
-- of the animated rarity current visible through the metal when charged.
local function cardTrim(rim: Frame, well: Frame): ImageLabel
	local trim = SuperheroTheme.cardBevel(rim, UiIcons.Slices.Raid.Steel, 6, 0.62)
	local inset = SuperheroTheme.cardBevel(well, UiIcons.Slices.Raid.Steel, 9, 0.22)
	inset.Position = UDim2.new()
	inset.Size = UDim2.fromScale(1, 1)
	inset.ImageColor3 = COLORS.SteelLight
	local function fit()
		local height = rim.AbsoluteSize.Y
		trim.SliceScale = math.clamp(height / 210, 0.3, 0.72)
		inset.SliceScale = math.clamp(height / 540, 0.1, 0.28)
	end
	rim:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return trim
end

local function buildCard(slot: number, hudLayer: Frame, layout: BattleLayout.HudLayout): Card
	local baseX = layout.cardsLeftX + (slot - 1) * (layout.cardW + layout.cardGap)

	local root = Instance.new("TextButton")
	root.Name = `HeroCard{slot}`
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Position = UDim2.new(0, baseX, CARD_Y, 0)
	root.Size = UDim2.fromOffset(layout.cardW, layout.cardH)
	root.Visible = false
	root.ZIndex = 4
	root.Parent = hudLayer

	-- Layered hero-color energy aura behind the card (ignites when ultimate is charged!)
	local auraOuter = Instance.new("Frame")
	auraOuter.Name = "AuraOuter"
	auraOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	auraOuter.Position = UDim2.fromScale(0.5, 0.5)
	auraOuter.Size = UDim2.new(1, 12, 1, 12)
	auraOuter.BackgroundColor3 = COLORS.Gold
	auraOuter.BackgroundTransparency = 0.72
	auraOuter.BorderSizePixel = 0
	auraOuter.Visible = false
	auraOuter.ZIndex = 0
	auraOuter.Parent = root
	SuperheroTheme.corner(auraOuter, 8)

	local auraInner = Instance.new("Frame")
	auraInner.Name = "AuraInner"
	auraInner.AnchorPoint = Vector2.new(0.5, 0.5)
	auraInner.Position = UDim2.fromScale(0.5, 0.5)
	auraInner.Size = UDim2.new(1, 6, 1, 6)
	auraInner.BackgroundColor3 = COLORS.GoldLight
	auraInner.BackgroundTransparency = 0.52
	auraInner.BorderSizePixel = 0
	auraInner.Visible = false
	auraInner.ZIndex = 0
	auraInner.Parent = root
	SuperheroTheme.corner(auraInner, 6)

	-- Hard comic drop shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.28
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.ZIndex = 1
	shadow.Parent = root
	SuperheroTheme.corner(shadow, 4)

	-- Outer rarity/overcharge metallic bezel rim (ink outline NEVER turns into an ugly white box!)
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = COLORS.White
	rim.BorderSizePixel = 0
	rim.Size = UDim2.fromScale(1, 1)
	rim.ZIndex = 2
	rim.Parent = root
	SuperheroTheme.corner(rim, 4)
	local rimGradient = SuperheroTheme.triGradient(rim, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)
	local rimStroke = SuperheroTheme.stroke(rim, COLORS.Ink, 2.5)

	-- Inner hero-navy plate
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(4, 4)
	plate.Size = UDim2.new(1, -8, 1, -8)
	plate.ClipsDescendants = true
	plate.ZIndex = 3
	plate.Parent = rim
	SuperheroTheme.corner(plate, 3)
	local plateGradient = SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.PlateBottom, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.5)

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = COLORS.White
	gleam.BackgroundTransparency = 0.84
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.new(1, 0, 0, 2)
	gleam.ZIndex = 4
	gleam.Parent = plate

	-- Sweeping diagonal energy glint across the entire card when ultimate is READY
	local chargeSweep = Instance.new("Frame")
	chargeSweep.Name = "ChargeSweep"
	chargeSweep.AnchorPoint = Vector2.new(0.5, 0.5)
	chargeSweep.Position = UDim2.fromScale(-0.3, 0.5)
	chargeSweep.Size = UDim2.fromScale(0.24, 2.2)
	chargeSweep.Rotation = 24
	chargeSweep.BackgroundColor3 = COLORS.GoldLight
	chargeSweep.BackgroundTransparency = 0.80
	chargeSweep.BorderSizePixel = 0
	chargeSweep.Visible = false
	chargeSweep.ZIndex = 4
	chargeSweep.Parent = plate

	-- Left portrait well (square framed inset with hero glow + rising pixel energy sparks)
	local portraitWell = Instance.new("Frame")
	portraitWell.Name = "PortraitWell"
	portraitWell.BackgroundColor3 = COLORS.Inset
	portraitWell.BorderSizePixel = 0
	portraitWell.AnchorPoint = Vector2.new(0, 0.5)
	portraitWell.Position = UDim2.fromScale(0.032, 0.5)
	portraitWell.Size = UDim2.fromScale(0.32, 0.84)
	portraitWell.ClipsDescendants = true
	portraitWell.ZIndex = 5
	portraitWell.Parent = plate
	SuperheroTheme.corner(portraitWell, 3)
	SuperheroTheme.stroke(portraitWell, COLORS.Ink, 2)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = portraitWell

	local trim = cardTrim(rim, portraitWell)
	local portraitGlow = Instance.new("Frame")
	portraitGlow.Name = "Glow"
	portraitGlow.BackgroundColor3 = COLORS.Steel
	portraitGlow.BackgroundTransparency = 0.65
	portraitGlow.BorderSizePixel = 0
	portraitGlow.Size = UDim2.fromScale(1, 1)
	portraitGlow.ZIndex = 1
	portraitGlow.Parent = portraitWell
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	glowGrad.Rotation = 90
	glowGrad.Parent = portraitGlow

	local icon =
		SuperheroTheme.icon("Icon", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.94, 0.94), portraitWell, true)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 2

	-- Rising 16-bit pixel sparks inside portrait well when ultimate is charged!
	local portraitSparks: { Frame } = {}
	for idx = 1, PORTRAIT_SPARKS do
		local spark = Instance.new("Frame")
		spark.Name = `Spark{idx}`
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if idx % 2 == 0 then 3 else 4
		spark.Size = UDim2.fromOffset(sz, sz)
		spark.BackgroundColor3 = if idx % 2 == 0 then COLORS.GoldLight else COLORS.White
		spark.BorderSizePixel = 0
		spark.Visible = false
		spark.ZIndex = 3
		spark.Parent = portraitWell
		table.insert(portraitSparks, spark)
	end

	local setGrade =
		SuperheroTheme.heroGradeBadge(portraitWell, UDim2.fromScale(0.045, 0.05), UDim2.fromScale(0.44, 0.25), 4)

	local koBadge = SuperheroTheme.text(
		"KO",
		"K.O.",
		COLORS.CrimsonLight,
		UDim2.fromScale(0.5, 0.52),
		UDim2.fromScale(0.84, 0.36),
		portraitWell,
		{ strokeThickness = 2, zIndex = 5 }
	)
	koBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	koBadge.Rotation = -10
	koBadge.Visible = false

	-- Floating tilted comic action burst tag ("ULT!") perched on the top-right rim
	-- so it never covers hero names and stays clear of fighters' feet on the walkway
	local ultBadge = Instance.new("Frame")
	ultBadge.Name = "UltBadge"
	ultBadge.AnchorPoint = Vector2.new(1, 1)
	ultBadge.Position = UDim2.fromScale(0.99, 0.05)
	ultBadge.Size = UDim2.fromScale(0.29, 0.21)
	ultBadge.Rotation = -5
	ultBadge.BackgroundColor3 = COLORS.White
	ultBadge.BorderSizePixel = 0
	ultBadge.Visible = false
	ultBadge.ZIndex = 10
	ultBadge.Parent = root
	SuperheroTheme.corner(ultBadge, 3)
	SuperheroTheme.triGradient(ultBadge, COLORS.GoldLight, COLORS.Amber, COLORS.Crimson)
	SuperheroTheme.stroke(ultBadge, COLORS.Ink, 2)

	local ultBadgeScale = Instance.new("UIScale")
	ultBadgeScale.Parent = ultBadge

	local bolt = SuperheroTheme.icon(
		"Bolt",
		UiIcons.Power,
		UDim2.fromScale(0.06, 0.5),
		UDim2.fromScale(0.28, 0.82),
		ultBadge,
		true
	)
	bolt.AnchorPoint = Vector2.new(0, 0.5)
	bolt.ZIndex = 11

	local ultBadgeLabel = SuperheroTheme.text(
		"Text",
		"ULT!",
		COLORS.White,
		UDim2.fromScale(0.32, 0.08),
		UDim2.fromScale(0.64, 0.84),
		ultBadge,
		{ align = Enum.TextXAlignment.Center, strokeThickness = 1.8, zIndex = 11 }
	)

	-- Equipped Emblem crest straddling the top-right corner of the portrait well (unclipped above
	-- the card rim so it stands out like a medallion, sized cleanly clear of the hero name).
	local emblemShadow = Instance.new("ImageLabel")
	emblemShadow.Name = "EmblemShadow"
	emblemShadow.BackgroundTransparency = 1
	emblemShadow.AnchorPoint = Vector2.new(0.5, 0.5)
	emblemShadow.ImageColor3 = COLORS.Ink
	emblemShadow.ImageTransparency = 0.42
	emblemShadow.Visible = false
	emblemShadow.ZIndex = 8
	emblemShadow.Parent = root

	local emblemIcon = Instance.new("ImageLabel")
	emblemIcon.Name = "EmblemIcon"
	emblemIcon.BackgroundTransparency = 1
	emblemIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	emblemIcon.Visible = false
	emblemIcon.ZIndex = 9
	emblemIcon.Parent = root

	local function syncEmblem()
		local cardW = root.Size.X.Offset
		local cardH = root.Size.Y.Offset
		local plateW = math.max(cardW - 8, 1)
		local plateH = math.max(cardH - 8, 1)
		local wellSize = math.min(plateW * 0.32, plateH * 0.84)
		local wellRight = 4 + plateW * 0.032 + wellSize
		local wellTop = 4 + (plateH - wellSize) * 0.5
		local sizePx = math.max(18, math.min(math.round(cardH * 0.44), math.round(wellSize * 0.62)))
		local cx = math.round(wellRight - sizePx * 0.24)
		local cy = math.round(wellTop + sizePx * 0.10)
		emblemIcon.Size = UDim2.fromOffset(sizePx, sizePx)
		emblemIcon.Position = UDim2.fromOffset(cx, cy)
		emblemShadow.Size = UDim2.fromOffset(sizePx, sizePx)
		emblemShadow.Position = UDim2.fromOffset(cx + 1, cy + 2)
	end
	syncEmblem()

	-- Right column info container
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.BackgroundTransparency = 1
	info.Position = UDim2.fromScale(0.395, 0.05)
	info.Size = UDim2.fromScale(0.573, 0.90)
	info.ZIndex = 5
	info.Parent = plate

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.0),
		UDim2.fromScale(1, 0.23),
		info,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 5 }
	)

	local metaRow = Instance.new("Frame")
	metaRow.Name = "Meta"
	metaRow.BackgroundTransparency = 1
	metaRow.Position = UDim2.fromScale(0, 0.24)
	metaRow.Size = UDim2.fromScale(1, 0.21)
	metaRow.ZIndex = 5
	metaRow.Parent = info

	local roleIcon = SuperheroTheme.icon(
		"RoleIcon",
		UiIcons.Roles.Tank,
		UDim2.fromScale(0, 0.5),
		UDim2.fromScale(0.14, 0.92),
		metaRow,
		true
	)
	roleIcon.AnchorPoint = Vector2.new(0, 0.5)
	roleIcon.ZIndex = 5

	local originIcon =
		SuperheroTheme.icon("OriginIcon", "", UDim2.fromScale(0.15, 0.5), UDim2.fromScale(0.14, 0.92), metaRow, true)
	originIcon.AnchorPoint = Vector2.new(0, 0.5)
	originIcon.ZIndex = 5

	local owner = SuperheroTheme.text(
		"Owner",
		"",
		COLORS.CyanLight,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(0.69, 1),
		metaRow,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 6 }
	)
	owner.Visible = false
	local starsRow = Instance.new("Frame")
	starsRow.Name = "Stars"
	starsRow.BackgroundTransparency = 1
	starsRow.Position = UDim2.fromScale(0.31, 0.08)
	starsRow.Size = UDim2.fromScale(0.39, 0.84)
	starsRow.ZIndex = 5
	starsRow.Parent = metaRow

	local starsLayout = Instance.new("UIListLayout")
	starsLayout.FillDirection = Enum.FillDirection.Horizontal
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
		star.ZIndex = 5
		table.insert(stars, star)
	end

	local levelLabel = SuperheroTheme.text(
		"Level",
		"LV 1",
		COLORS.GoldLight,
		UDim2.fromScale(0.70, 0.04),
		UDim2.fromScale(0.30, 0.92),
		metaRow,
		{ align = Enum.TextXAlignment.Right, strokeThickness = 1.5, zIndex = 5 }
	)

	local hpMeter = SuperheroTheme.meter({
		name = "Hp",
		position = UDim2.fromScale(0, 0.49),
		size = UDim2.fromScale(1, 0.22),
		parent = info,
		fillLight = COLORS.EmeraldLight,
		fillMain = COLORS.Emerald,
		text = "0 / 0",
		zIndex = 5,
	})

	local energyMeter = SuperheroTheme.meter({
		name = "Energy",
		position = UDim2.fromScale(0, 0.75),
		size = UDim2.fromScale(1, 0.23),
		parent = info,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.Cyan,
		text = "",
		zIndex = 5,
	})

	CardMeters.finish(hpMeter, false)
	CardMeters.finish(energyMeter, true)

	-- Animated light sweep gliding left-to-right across the charged READY! energy bar
	local energySweep = Instance.new("Frame")
	energySweep.Name = "EnergySweep"
	energySweep.AnchorPoint = Vector2.new(0.5, 0.5)
	energySweep.Position = UDim2.fromScale(-0.2, 0.5)
	energySweep.Size = UDim2.fromScale(0.26, 2.2)
	energySweep.Rotation = 22
	energySweep.BackgroundColor3 = COLORS.White
	energySweep.BackgroundTransparency = 0.48
	energySweep.BorderSizePixel = 0
	energySweep.Visible = false
	energySweep.ZIndex = 4
	energySweep.Parent = energyMeter.track

	local readyScale = Instance.new("UIScale")
	readyScale.Name = "Pulse"
	if energyMeter.label then
		readyScale.Parent = energyMeter.label
	end

	return {
		slot = slot,
		owner = owner,
		starsRow = starsRow,
		fighterId = 0,
		defId = "",
		root = root,
		auraOuter = auraOuter,
		auraInner = auraInner,
		rim = rim,
		rimGradient = rimGradient,
		trim = trim,
		rimStroke = rimStroke,
		plate = plate,
		plateGradient = plateGradient,
		chargeSweep = chargeSweep,
		portraitGlow = portraitGlow,
		portraitSparks = portraitSparks,
		icon = icon,
		emblemIcon = emblemIcon,
		emblemShadow = emblemShadow,
		syncEmblem = syncEmblem,
		koBadge = koBadge,
		setGrade = setGrade,
		ultBadge = ultBadge,
		ultBadgeLabel = ultBadgeLabel,
		ultBadgeScale = ultBadgeScale,
		nameLabel = nameLabel,
		roleIcon = roleIcon,
		originIcon = originIcon,
		stars = stars,
		levelLabel = levelLabel,
		hpMeter = hpMeter,
		energyMeter = energyMeter,
		energySweep = energySweep,
		readyScale = readyScale,
		rarity = "Rare",
		rarityColor = COLORS.Steel,
		heroColor = COLORS.Gold,
		hp = 0,
		maxHp = 1,
		energy = 0,
		alive = false,
		requested = false,
		wasCharged = false,
		baseX = baseX,
	}
end

local function buildPetTile(hudLayer: Frame, layout: BattleLayout.HudLayout): PetTile
	local root = Instance.new("Frame")
	root.Name = "PetTile"
	root.BackgroundTransparency = 1
	root.Position = UDim2.new(0, layout.petX, CARD_Y, 0)
	root.Size = UDim2.fromOffset(math.max(layout.petW, 1), layout.cardH)
	root.Visible = false
	root.ZIndex = 4
	root.Parent = hudLayer

	local pulse = Instance.new("UIScale")
	pulse.Parent = root

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.28
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.ZIndex = 1
	shadow.Parent = root
	SuperheroTheme.corner(shadow, 4)

	-- The rim carries the rarity.
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = COLORS.White
	rim.BorderSizePixel = 0
	rim.Size = UDim2.fromScale(1, 1)
	rim.ZIndex = 2
	rim.Parent = root
	SuperheroTheme.corner(rim, 4)
	local rimGradient = SuperheroTheme.triGradient(rim, COLORS.SteelLight, COLORS.Steel, COLORS.SteelDeep)
	SuperheroTheme.stroke(rim, COLORS.Ink, 2.5)

	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.Position = UDim2.fromOffset(4, 4)
	plate.Size = UDim2.new(1, -8, 1, -8)
	plate.ClipsDescendants = true
	plate.ZIndex = 3
	plate.Parent = rim
	SuperheroTheme.corner(plate, 3)
	SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.PlateBottom, 90)
	SuperheroTheme.stroke(plate, COLORS.Ink, 1.5)

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.06, 0.04),
		UDim2.fromScale(0.88, 0.18),
		plate,
		{ strokeThickness = 1.6, zIndex = 5 }
	)

	local well = Instance.new("Frame")
	well.Name = "PortraitWell"
	well.BackgroundColor3 = COLORS.Inset
	well.BorderSizePixel = 0
	well.Position = UDim2.fromScale(0.06, 0.25)
	well.Size = UDim2.fromScale(0.5, 0.5)
	well.ClipsDescendants = true
	well.ZIndex = 5
	well.Parent = plate
	SuperheroTheme.corner(well, 3)
	SuperheroTheme.stroke(well, COLORS.Ink, 2)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = well

	local trim = cardTrim(rim, well)
	local portrait =
		SuperheroTheme.icon("Portrait", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.94, 0.94), well, true)
	portrait.AnchorPoint = Vector2.new(0.5, 0.5)
	portrait.ZIndex = 6

	-- Gold star pips along the bottom of the portrait well when the equipped pet has been starred up.
	local starStrip = Instance.new("Frame")
	starStrip.Name = "Stars"
	starStrip.Position = UDim2.fromScale(0.04, 0.74)
	starStrip.Size = UDim2.fromScale(0.92, 0.24)
	starStrip.BackgroundColor3 = COLORS.Ink
	starStrip.BackgroundTransparency = 0.30
	starStrip.BorderSizePixel = 0
	starStrip.Visible = false
	starStrip.ZIndex = 7
	starStrip.Parent = well
	SuperheroTheme.corner(starStrip, 2)

	local starLayout = Instance.new("UIListLayout")
	starLayout.FillDirection = Enum.FillDirection.Horizontal
	starLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	starLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	starLayout.Padding = UDim.new(0, 1)
	starLayout.Parent = starStrip

	local starIcons: { ImageLabel } = {}
	for idx = 1, 5 do
		local star =
			SuperheroTheme.icon(`Star{idx}`, UiIcons.Star, UDim2.new(), UDim2.fromScale(0.18, 0.88), starStrip, true)
		star.Visible = false
		star.ZIndex = 8
		table.insert(starIcons, star)
	end

	local gradeBadge = SuperheroTheme.text(
		"Grade",
		"",
		COLORS.Gold,
		UDim2.fromScale(0.6, 0.24),
		UDim2.fromScale(0.34, 0.33),
		plate,
		{ strokeThickness = 2.2, zIndex = 5 }
	)
	local rarityLabel = SuperheroTheme.text(
		"Rarity",
		"",
		COLORS.White,
		UDim2.fromScale(0.58, 0.58),
		UDim2.fromScale(0.38, 0.14),
		plate,
		{ strokeThickness = 1.4, zIndex = 5 }
	)

	local meter = SuperheroTheme.meter({
		name = "Cooldown",
		position = UDim2.fromScale(0.06, 0.79),
		size = UDim2.fromScale(0.88, 0.17),
		parent = plate,
		fillLight = COLORS.CyanLight,
		fillMain = COLORS.Cyan,
		text = "",
		zIndex = 5,
	})
	CardMeters.finish(meter, true)
	local readyScale = Instance.new("UIScale")
	readyScale.Name = "Pulse"
	if meter.label then
		readyScale.Parent = meter.label
	end

	return {
		root = root,
		pulse = pulse,
		rimGradient = rimGradient,
		trim = trim,
		plate = plate,
		portrait = portrait,
		gradeBadge = gradeBadge,
		starStrip = starStrip,
		starIcons = starIcons,
		nameLabel = nameLabel,
		rarityLabel = rarityLabel,
		meter = meter,
		readyScale = readyScale,
		rarityColor = COLORS.Steel,
		cooldown = 1,
		timer = 0,
		timerAt = 0,
		running = false,
		shown = "",
	}
end

-- Standalone floating 16-bit Cosmic Galaxy & Purple Summon Orb in the bottom-right dock:
-- ZERO card box or heavy border so it reads instantly as a mystical portal summon, completely
-- distinct from the 4 framed battle hero cards. Features our organic transparent pixel star-galaxy
-- nebula, hovering cosmic orb, 6 orbiting twinkling star sparks, floating SUMMON title,
-- and crimson-red animated xN! comic burst when pulls are ready.
local function buildSummonCard(hudLayer: Frame, layout: BattleLayout.HudLayout): SummonCard
	local root = Instance.new("TextButton")
	root.Name = "SummonCard"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0, layout.summonCenterX, 0.812, 0)
	root.Size = UDim2.fromOffset(layout.summonW, layout.summonH)
	root.Visible = false
	root.ZIndex = 5
	root.Parent = hudLayer

	-- Inner holder shifts down 2px on press for tactile feedback
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 2
	holder.Parent = root

	-- Hand-pixelled 16-bit Star-Galaxy Nebula with organic transparent outer silhouette (NO box!)
	local galaxy = Instance.new("ImageLabel")
	galaxy.Name = "StarGalaxy"
	galaxy.BackgroundTransparency = 1
	galaxy.AnchorPoint = Vector2.new(0.5, 0.5)
	galaxy.Position = UDim2.fromScale(0.5, 0.43)
	galaxy.Size = UDim2.fromScale(1.0, 0.88)
	galaxy.Image = UiIcons.SummonGalaxy
	galaxy.ResampleMode = Enum.ResamplerMode.Pixelated
	galaxy.ScaleType = Enum.ScaleType.Fit
	galaxy.ZIndex = 2
	galaxy.Parent = holder

	local galaxyScale = Instance.new("UIScale")
	galaxyScale.Parent = galaxy

	-- 6 twinkling pixel stardust sparks orbiting gently through the galaxy plane
	local sparkColors = {
		COLORS.CyanLight,
		COLORS.GoldLight,
		COLORS.PurpleLight,
		COLORS.White,
		COLORS.GoldLight,
		COLORS.CyanLight,
	}
	local sparks: { Frame } = {}
	for idx = 1, SUMMON_SPARKS do
		local spark = Instance.new("Frame")
		spark.Name = `StarSpark{idx}`
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if idx % 3 == 0 then 5 else 4
		spark.Size = UDim2.fromOffset(sz, sz)
		spark.BackgroundColor3 = sparkColors[idx] or COLORS.GoldLight
		spark.BorderSizePixel = 0
		spark.ZIndex = 6
		spark.Parent = holder
		table.insert(sparks, spark)
	end

	-- Standalone glowing purple cosmic orb hovering prominently at the center of the galaxy
	local orbShadow = SuperheroTheme.icon(
		"OrbShadow",
		UiIcons.Summon,
		UDim2.new(0.5, 2, 0.42, 3),
		UDim2.fromScale(0.58, BattleLayout.RECRUIT_ORB),
		holder,
		true
	)
	orbShadow.AnchorPoint = Vector2.new(0.5, 0.5)
	orbShadow.ImageColor3 = COLORS.Ink
	orbShadow.ImageTransparency = 0.48
	orbShadow.ZIndex = 3

	local orb = SuperheroTheme.icon(
		"Orb",
		UiIcons.Summon,
		UDim2.fromScale(0.5, 0.42),
		UDim2.fromScale(0.58, BattleLayout.RECRUIT_ORB),
		holder,
		true
	)
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.ZIndex = 4

	local orbScale = Instance.new("UIScale")
	orbScale.Parent = orb

	-- Clean floating comic SUMMON label underneath the galaxy orb (glows gold when ready!)
	local titleLabel = SuperheroTheme.text(
		"SummonTitle",
		"RECRUIT",
		COLORS.OffWhite,
		UDim2.fromScale(0.5, 0.855),
		UDim2.fromScale(0.76, BattleLayout.RECRUIT_TITLE),
		holder,
		{ strokeThickness = 2.6, zIndex = 8 }
	)
	titleLabel.AnchorPoint = Vector2.new(0.5, 0.5)

	local titleScale = Instance.new("UIScale")
	titleScale.Parent = titleLabel

	-- Red-themed angled comic badge perched at upper-right of the galaxy (showPullBadge)
	local pullBadge = Instance.new("Frame")
	pullBadge.Name = "PullBadge"
	pullBadge.AnchorPoint = Vector2.new(1, 0.5)
	pullBadge.Position = UDim2.fromScale(0.97, 0.17)
	pullBadge.Size = UDim2.fromScale(0.44, 0.24)
	pullBadge.Rotation = -7
	pullBadge.BackgroundColor3 = COLORS.White
	pullBadge.BorderSizePixel = 0
	pullBadge.Visible = false
	pullBadge.ZIndex = 10
	pullBadge.Parent = holder
	SuperheroTheme.corner(pullBadge, 3)
	SuperheroTheme.triGradient(pullBadge, COLORS.CrimsonLight, COLORS.Crimson, COLORS.CrimsonDeep)
	local pullBadgeRim = SuperheroTheme.stroke(pullBadge, COLORS.Ink, 2)
	local pullBadgeRainbow = Rainbow.paint(pullBadgeRim)

	local pullBadgeScale = Instance.new("UIScale")
	pullBadgeScale.Parent = pullBadge

	local badgeGem = SuperheroTheme.icon(
		"Gem",
		UiIcons.Gem,
		UDim2.fromScale(0.08, 0.5),
		UDim2.fromScale(0.26, 0.78),
		pullBadge,
		true
	)
	badgeGem.AnchorPoint = Vector2.new(0, 0.5)
	badgeGem.ZIndex = 11

	local pullBadgeLabel = SuperheroTheme.text(
		"Text",
		"x1!",
		COLORS.White,
		UDim2.fromScale(0.32, 0.06),
		UDim2.fromScale(0.64, 0.88),
		pullBadge,
		{ strokeThickness = 1.8, zIndex = 11 }
	)

	-- Hover & press feel
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.08 }):Play()
	end)
	root.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		holder.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		holder.Position = UDim2.fromOffset(0, 2)
	end)
	root.MouseButton1Up:Connect(function()
		holder.Position = UDim2.fromOffset(0, 0)
	end)

	return {
		root = root,
		holder = holder,
		galaxy = galaxy,
		galaxyScale = galaxyScale,
		sparks = sparks,
		orb = orb,
		orbShadow = orbShadow,
		orbScale = orbScale,
		titleLabel = titleLabel,
		titleScale = titleScale,
		pullBadge = pullBadge,
		pullBadgeLabel = pullBadgeLabel,
		pullBadgeGem = badgeGem,
		pullBadgeScale = pullBadgeScale,
		pullBadgeRim = pullBadgeRim,
		pullBadgeRainbow = pullBadgeRainbow,
		limited = false,
		affordable = false,
	}
end

-- The tag on RECRUIT: LIMITED BANNER! while one runs, else the recruits the gems pay for ("x1!" to "x10!").
local function showPullBadge(summon: SummonCard, pulls: number)
	local limited = SummonOdds.eventState().active
	summon.limited = limited
	local badge, label = summon.pullBadge, summon.pullBadgeLabel
	badge.Visible = limited or pulls >= 1
	badge.Size = if limited then UDim2.fromScale(0.50, 0.29) else UDim2.fromScale(0.44, 0.24)
	badge.Position = if limited then UDim2.fromScale(0.99, 0.09) else UDim2.fromScale(0.97, 0.17)
	summon.pullBadgeGem.Visible = not limited
	summon.pullBadgeRim.Color = if limited then COLORS.White else COLORS.Ink
	label.Position = if limited then UDim2.fromScale(0.05, 0.06) else UDim2.fromScale(0.32, 0.06)
	label.Size = if limited then UDim2.fromScale(0.9, 0.88) else UDim2.fromScale(0.64, 0.88)
	label.Text = if limited then "LIMITED\nBANNER!" else `x{math.min(pulls, 10)}!`
end

function BattleHud.create(layer: Frame, callbacks: Callbacks): Hud
	local initial = BattleLayout.adaptiveHudLayout(PixelCanvas.hudMetrics(layer))
	local wavePanel, waveLabel, bestLabel, bossIcon, bossLine, powerLabel, rushPile = buildWavePanel(layer, initial)
	local controlStrip, pauseButton, speedButton, autoButton, autoLed = buildControlStrip(layer, initial)
	local bossPanel, bossPortrait, bossName, bossHpText, bossMeter, bossCharge = buildBossBar(layer, initial)
	local playTile, heroesTile, bagTile, petsTile, moreTile, shopTile = buildLeftRail(layer, initial)
	local shopGlow = ShopGlow.add(shopTile.root, SHOP_GLOW_SPREAD)
	local shopTag = HopTag.add(shopTile.root, SHOP_TAG)
	-- Its red dot (a VIP reward waits) is on the other corner, clear of the tag.
	shopTile.notifyDot.Position = UDim2.fromOffset(1, 1)
	local codesTag = HopTag.add(moreTile.root, CODES_TAG)
	codesTag.root.Visible = false
	moreTile.notifyDot.Position = UDim2.fromOffset(1, 1)
	-- Under the tile above it, so the light doesn't fall on that one.
	shopTile.root.ZIndex = 3
	local adminButton = buildAdminButton(layer, initial)
	local summonCard = buildSummonCard(layer, initial)
	local pausedBanner = buildPausedBanner(layer, initial, callbacks.onPause)
	local petTile = buildPetTile(layer, initial)
	local modeBar, modeLeave, modeAuto, modeHintLabel = buildModeBar(layer)
	local idleLabel = buildIdleLabel(layer)
	placeIdleLabel(idleLabel, initial)

	local hud: Hud = {
		callbacks = callbacks,
		wavePanel = wavePanel,
		waveLabel = waveLabel,
		bestLabel = bestLabel,
		bossIcon = bossIcon,
		bossLine = bossLine,
		powerLabel = powerLabel,
		isBossWave = false,
		party = false,
		rushPile = rushPile,
		stage = nil,
		bestWave = 0,
		pauseButton = pauseButton,
		speedButton = speedButton,
		autoButton = autoButton,
		autoLed = autoLed,
		pausedBanner = pausedBanner,
		bossPanel = bossPanel,
		worldMeters = buildWorldMeters(bossPanel.root),
		bossPortrait = bossPortrait,
		bossName = bossName,
		bossHpText = bossHpText,
		bossMeter = bossMeter,
		bossCharge = bossCharge,
		bossChargeState = nil,
		bossId = nil,
		playTile = playTile,
		heroesTile = heroesTile,
		bagTile = bagTile,
		petsTile = petsTile,
		moreTile = moreTile,
		shopTile = shopTile,
		shopGlow = shopGlow,
		shopTag = shopTag,
		codesTag = codesTag,
		adminButton = adminButton,
		cards = {},
		summonCard = summonCard,
		petTile = petTile,
		paused = false,
		speed = 1,
		auto = false,
		grades = {},
		emblems = {},
		withPet = false,
		relayout = function() end,
		modeBar = modeBar,
		modeLeave = modeLeave,
		modeAuto = modeAuto,
		modeHintLabel = modeHintLabel,
		idleLabel = idleLabel,
		modeSpec = nil,
		modeArmedUntil = 0,
		modeHintCount = 0,
		modeNarrow = false,
	}

	for slot = 1, #BattleConfig.HERO_HOME_X do
		local card = buildCard(slot, layer, initial)
		card.root.Activated:Connect(function()
			if
				card.root.Interactable
				and not hud.paused
				and card.alive
				and card.energy >= BattleConfig.ENERGY_MAX
				and not card.requested
			then
				card.requested = true
				if card.energyMeter.label then
					card.energyMeter.label.Text = "GO!"
				end
				card.ultBadgeLabel.Text = "GO!"
				flashCard(card.plate, card.heroColor)
				SoundPlayer.play("battle_ult_tap")
				callbacks.onUltimate(card.fighterId)
			end
		end)
		table.insert(hud.cards, card)
	end

	local metrics = { PixelCanvas.hudMetrics(layer) }
	local function applyLayout()
		local layout = BattleLayout.adaptiveHudLayout(metrics[1], metrics[2], metrics[3], metrics[4], hud.withPet)
		wavePanel.root.Position = UDim2.fromOffset(layout.waveCenterX, layout.topY)
		wavePanel.root.Size = UDim2.fromOffset(layout.waveW, layout.waveH)
		controlStrip.Position = UDim2.fromOffset(layout.controlsCenterX, layout.controlsY)
		controlStrip.Size = UDim2.fromOffset(layout.controlsW, layout.controlsH)
		bossPanel.root.Position = UDim2.fromOffset(layout.bossCenterX, layout.bossY)
		bossPanel.root.Size = UDim2.fromOffset(layout.bossW, layout.bossH)
		playTile.root.Position = UDim2.fromOffset(layout.railX, layout.railY)
		playTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		heroesTile.root.Position = UDim2.fromOffset(layout.railX, railTileY(layout, 2))
		heroesTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		bagTile.root.Position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_BAG))
		bagTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		petsTile.root.Position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_PETS))
		petsTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		moreTile.root.Position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_MORE))
		moreTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		shopTile.root.Position = UDim2.fromOffset(layout.railX, railTileY(layout, RAIL_SHOP))
		shopTile.root.Size = UDim2.fromOffset(layout.tileW, layout.tileH)
		placeAdminButton(adminButton, layout)
		summonCard.root.Position = UDim2.new(0, layout.summonCenterX, 0.812, 0)
		summonCard.root.Size = UDim2.fromOffset(layout.summonW, layout.summonH)
		pausedBanner.Size = UDim2.fromOffset(layout.pausedW, layout.pausedH)
		placeModeBar(hud, layout)
		placeIdleLabel(idleLabel, layout)
		for _, card in hud.cards do
			card.baseX = layout.cardsLeftX + (card.slot - 1) * (layout.cardW + layout.cardGap)
			local charged = card.root.Interactable and card.alive and card.energy >= BattleConfig.ENERGY_MAX
			card.root.Position = UDim2.new(0, card.baseX, if charged then CARD_READY_Y else CARD_Y, 0)
			card.root.Size = UDim2.fromOffset(layout.cardW, layout.cardH)
			card.syncEmblem()
		end
		petTile.root.Position = UDim2.new(0, layout.petX, CARD_Y, 0)
		petTile.root.Size = UDim2.fromOffset(math.max(layout.petW, 1), layout.cardH)
	end
	hud.relayout = applyLayout
	PixelCanvas.onHudMetricsChanged(
		layer,
		function(viewW: number, viewH: number, topbarRightPx: number, topbarBottomPx: number)
			metrics = { viewW, viewH, topbarRightPx, topbarBottomPx }
			applyLayout()
		end
	)

	pauseButton.root.Activated:Connect(function()
		SoundPlayer.play(if hud.paused then "ui_resume" else "ui_pause")
		callbacks.onPause()
	end)
	speedButton.root.Activated:Connect(function()
		local nextSpeed = if hud.speed >= 3 then 1 else hud.speed + 1
		SoundPlayer.playSpeed(nextSpeed)
		callbacks.onSpeed()
	end)
	autoButton.root.Activated:Connect(function()
		local isOn = hud.autoLed.BackgroundColor3 == COLORS.EmeraldLight
		SoundPlayer.play(if isOn then "ui_toggle_off" else "ui_toggle_on")
		callbacks.onAuto()
	end)
	playTile.root.Activated:Connect(callbacks.onPlay)
	heroesTile.root.Activated:Connect(callbacks.onHeroes)
	bagTile.root.Activated:Connect(callbacks.onBag)
	petsTile.root.Activated:Connect(callbacks.onPets)
	moreTile.root.Activated:Connect(callbacks.onMore)
	shopTile.root.Activated:Connect(callbacks.onShop)
	summonCard.root.Activated:Connect(function()
		SoundPlayer.play("summon_open")
		callbacks.onSummon()
	end)
	adminButton.root.Activated:Connect(callbacks.onAdmin)
	-- LEAVE takes a second tap within LEAVE_CONFIRM seconds, so a stray tap doesn't throw a fight away.
	modeLeave.root.Activated:Connect(function()
		local spec = hud.modeSpec
		if spec == nil then
			return
		end
		SoundPlayer.play("ui_click")
		if not spec.hasLeaveDialog and os.clock() > hud.modeArmedUntil then
			local armedUntil = os.clock() + LEAVE_CONFIRM
			hud.modeArmedUntil = armedUntil
			setModeText(hud, modeLeave, "TAP AGAIN")
			task.delay(LEAVE_CONFIRM, function()
				if hud.modeSpec == spec and hud.modeArmedUntil == armedUntil then
					hud.modeArmedUntil = 0
					setModeText(hud, modeLeave, spec.leave)
				end
			end)
			return
		end
		hud.modeArmedUntil = 0
		setModeText(hud, modeLeave, spec.leave)
		local onLeave = callbacks.onModeLeave
		if onLeave then
			onLeave()
		end
	end)
	modeAuto.root.Activated:Connect(function()
		local spec = hud.modeSpec
		if spec == nil or spec.auto == nil then
			return
		end
		SoundPlayer.play(if spec.autoOn then "ui_toggle_off" else "ui_toggle_on")
		local onAuto = callbacks.onModeAuto
		if onAuto then
			onAuto()
		end
	end)

	return hud
end

-- The LEAVE row for the mode being fought, or hidden (nil: Infinite).
function BattleHud.setModeBar(hud: Hud, spec: ModeBar?)
	hud.modeSpec = spec
	hud.modeArmedUntil = 0
	hud.modeBar.Visible = spec ~= nil
	if spec == nil then
		hud.modeHintLabel.Visible = false
		return
	end
	setModeText(hud, hud.modeLeave, spec.leave)
	local auto = spec.auto
	hud.modeAuto.root.Visible = auto ~= nil
	if auto then
		setModeText(hud, hud.modeAuto, auto)
		hud.modeAuto.setPalette(if spec.autoOn then PALETTES.AutoOn else PALETTES.AutoOff)
	end
end

-- A line under the LEAVE row for a few seconds: what the AUTO just turned on does.
function BattleHud.modeHint(hud: Hud, text: string)
	hud.modeHintCount += 1
	local count = hud.modeHintCount
	hud.modeHintLabel.Text = text
	hud.modeHintLabel.Visible = true
	task.delay(MODE_HINT_TIME, function()
		if hud.modeHintCount == count then
			hud.modeHintLabel.Visible = false
		end
	end)
end

-- The idle rejoin's line; nil takes it away.
function BattleHud.idleNotice(hud: Hud, text: string?)
	hud.idleLabel.Text = text or ""
	hud.idleLabel.Visible = text ~= nil
end

-- Boss Rush: the run's pile so far (gems, ore and emblem tokens), on the wave panel in place of
-- the boss line.
function BattleHud.setRushPile(hud: Hud, pile: PlayerDataTypes.BossRushPile)
	hud.rushPile.gems.Text = tostring(pile.gems)
	hud.rushPile.ore.Text = tostring(pile.ore)
	hud.rushPile.tokens.Text = tostring(pile.emblemTokens)
end

-- Shows or hides the ADMIN button (the server says whether this player may use admin mode).
function BattleHud.showAdmin(hud: Hud, visible: boolean)
	hud.adminButton.root.Visible = visible
end

-- Lights the ADMIN button gold while admin mode is on.
function BattleHud.setAdminOn(hud: Hud, on: boolean)
	hud.adminButton.setPalette(if on then PALETTES.Summon else ADMIN_PALETTE)
	hud.adminButton.setText(if on then "ADMIN ON" else "ADMIN")
end

local function showBest(hud: Hud)
	local stage = hud.stage
	if stage then
		hud.bestLabel.Text = stage.difficulty
		hud.bestLabel.TextColor3 = stage.difficultyColor
	elseif hud.firstGoal then
		hud.bestLabel.Text = SuperheroTheme.withCommas(TutorialConfig.REWARD_GEMS) .. " GEMS"
		hud.bestLabel.TextColor3 = COLORS.CyanLight
	else
		hud.bestLabel.Text = if hud.bestWave > 0 then `BEST {hud.bestWave}` else "BEST --"
		hud.bestLabel.TextColor3 = COLORS.OffWhite
	end
end

-- The story stage being fought, or nil for Infinite: the wave panel shows the stage and its round
-- (setWave) and the difficulty in place of the best wave.
function BattleHud.setStage(hud: Hud, stage: StageHud?)
	hud.stage = stage
	local rush = stage ~= nil and stage.rush == true
	hud.rushPile.root.Visible = rush
	hud.bossIcon.Visible = not rush
	hud.bossLine.Visible = not rush
	-- Leave room for the ramp and Judgement even when the fight is paused.
	local world = stage ~= nil and stage.world == true
	hud.pausedBanner.Position = UDim2.fromScale(0.5, if world then 0.46 else 0.37)
	local hpX = if world then 0.575 else 0.68
	hud.bossName.Size = UDim2.fromScale(hpX - 0.26, 0.38)
	hud.bossHpText.Position = UDim2.fromScale(hpX, 0.10)
	hud.bossHpText.Size = UDim2.fromScale(0.975 - hpX, 0.34)
	showBest(hud)
end

function BattleHud.setWorldMeters(hud: Hud, state: BattleTypes.WorldState)
	local meters = hud.worldMeters
	meters.strip.Visible = true
	local active = math.round((state.ramp - 1) / WorldBossConfig.RAMP_STEP)
	meters.ramp.Text = `DMG x{string.format("%g", state.ramp)}`
	for i, pip in meters.pips do
		pip.BackgroundColor3 = if i <= active then COLORS.Amber else Color3.fromRGB(54, 58, 83)
	end
	local bar = meters.judgement
	bar.track.Visible = state.judgement >= 0
	if bar.track.Visible then
		bar.setValue(state.judgement)
		if bar.label then
			bar.label.Text = `JUDGEMENT  {math.floor(state.judgement * 100)}%   •   {math.ceil(state.judgementLeft)}S`
		end
	end
end

-- A World Boss fight: the damage this fight dealt him, on the wave panel.
function BattleHud.setWorldDamage(hud: Hud, damage: number)
	local stage = hud.stage
	if stage and stage.world then
		hud.bossLine.Text = `DAMAGE {SuperheroTheme.withCommas(damage)}`
	end
end

-- The guild boss's level, on the wave panel: the boss bar says what the boss is up to.
function BattleHud.setGuildLevel(hud: Hud, level: number)
	local stage = hud.stage
	if stage then
		stage.label = `GUILD BOSS  LV {level}`
		hud.waveLabel.Text = stage.label
	end
end

-- The wave being fought, or in a story stage the round.
function BattleHud.setWave(hud: Hud, wave: number)
	local isBoss
	local stage = hud.stage
	if stage and stage.world then
		hud.waveLabel.Text = stage.label
		isBoss = true
		hud.bossLine.Text = "DAMAGE 0"
	elseif stage and stage.rush then
		hud.waveLabel.Text = `BOSS {wave}/{stage.rounds}`
		isBoss = true
	elseif stage then
		hud.waveLabel.Text = if stage.origin then stage.label else `STAGE {stage.label}`
		isBoss = stage.bossLast and wave >= stage.rounds
		hud.bossLine.Text = if stage.origin
			then string.upper(stage.origin)
			elseif isBoss then "BOSS ROUND!"
			else `ROUND {wave}/{stage.rounds}`
	else
		hud.waveLabel.Text = if hud.firstGoal then `WAVE {wave}/{TutorialConfig.WAVE}` else `WAVE {wave}`
		local toBoss = Waves.wavesToBoss(wave)
		isBoss = toBoss == 0
		hud.bossLine.Text = if hud.firstGoal
			then `BEAT WAVE {TutorialConfig.WAVE}`
			elseif isBoss then "BOSS WAVE!"
			else `BOSS IN {toBoss}`
	end
	hud.isBossWave = isBoss
	hud.bossLine.TextColor3 = if stage and stage.rush
		then COLORS.GoldLight
		elseif isBoss then COLORS.CrimsonLight
		else COLORS.AmberLight

	if isBoss then
		hud.wavePanel.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.CrimsonLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Crimson),
			ColorSequenceKeypoint.new(1, COLORS.CrimsonDeep),
		})
		for _, rivet in hud.wavePanel.rivets do
			rivet.BackgroundColor3 = COLORS.CrimsonLight
		end
	else
		hud.wavePanel.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.GoldLight),
			ColorSequenceKeypoint.new(0.45, COLORS.Gold),
			ColorSequenceKeypoint.new(1, COLORS.GoldDeep),
		})
		for _, rivet in hud.wavePanel.rivets do
			rivet.BackgroundColor3 = COLORS.GoldLight
		end
	end
end

local function cardFor(hud: Hud, fighterId: number): Card?
	for _, card in hud.cards do
		if card.fighterId == fighterId and card.root.Visible then
			return card
		end
	end
	return nil
end

-- The hero's card (its root), for what sits on it (AbilitySquares), or nil if it has none showing.
function BattleHud.cardRoot(hud: Hud, fighterId: number): GuiObject?
	local card = cardFor(hud, fighterId)
	return if card then card.root else nil
end

local function refreshCard(card: Card, restoreTime: number?)
	local charged = card.root.Interactable and card.alive and card.energy >= BattleConfig.ENERGY_MAX
	if not charged then
		card.requested = false
	end

	-- Card plate & portrait state
	if charged then
		card.plateGradient.Color =
			ColorSequence.new(COLORS.PlateTop:Lerp(card.heroColor, 0.24), COLORS.PlateBottom:Lerp(card.heroColor, 0.12))
	elseif card.alive then
		card.plateGradient.Color = ColorSequence.new(COLORS.PlateTop, COLORS.PlateBottom)
	else
		card.plateGradient.Color = ColorSequence.new(COLORS.DownPlateTop, COLORS.DownPlateBottom)
	end

	card.icon.ImageColor3 = if card.alive then COLORS.White else Color3.fromRGB(95, 95, 110)
	card.emblemIcon.ImageColor3 = if card.alive then COLORS.White else Color3.fromRGB(115, 115, 130)
	card.koBadge.Visible = not card.alive
	card.trim.ImageTransparency = if not card.alive
		then 0.72
		elseif charged or card.rarity == "Divine" or card.rarity == "Secret" then 0.38
		else 0

	-- Hero-color overcharge VFX (NO flat white box!)
	card.auraOuter.Visible = charged
	card.auraInner.Visible = charged
	card.chargeSweep.Visible = charged
	card.energySweep.Visible = charged
	card.ultBadge.Visible = charged
	for _, spark in card.portraitSparks do
		spark.Visible = charged
	end

	if charged then
		SuperheroTheme.stopRarityShimmer(card.rimGradient)
		card.auraOuter.BackgroundColor3 = card.heroColor
		card.auraInner.BackgroundColor3 = card.heroColor:Lerp(COLORS.GoldLight, 0.5)
		card.portraitGlow.BackgroundColor3 = card.heroColor
		card.portraitGlow.BackgroundTransparency = 0.22
		card.chargeSweep.BackgroundColor3 = card.heroColor:Lerp(COLORS.GoldLight, 0.65)
		-- Rotating superpower current gradient around the card rim (outer stroke stays crisp comic ink!)
		card.rimGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, card.heroColor),
			ColorSequenceKeypoint.new(0.35, COLORS.Gold),
			ColorSequenceKeypoint.new(0.5, COLORS.GoldLight),
			ColorSequenceKeypoint.new(0.65, COLORS.Gold),
			ColorSequenceKeypoint.new(1, card.heroColor),
		})
		card.rimStroke.Color = COLORS.Ink
		card.rimStroke.Thickness = 2.5
		card.ultBadgeLabel.Text = if card.requested then "GO!" else "ULT!"
		if not card.wasCharged then
			-- Punchy entrance pop on the ULT! badge when energy first hits 100%
			card.ultBadgeScale.Scale = 0.35
			TweenService:Create(card.ultBadgeScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("battle_ult_ready")
		end
	elseif card.alive then
		SuperheroTheme.styleRarityGlow(card.portraitGlow, card.rarity, true)
		SuperheroTheme.styleRarityRim(card.rimGradient, card.rarity)
		SuperheroTheme.styleRarityPlate(card.plateGradient, card.rarity)
		card.rimStroke.Color = COLORS.Ink
		card.rimStroke.Thickness = 2.5
	else
		SuperheroTheme.stopRarityShimmer(card.rimGradient)
		SuperheroTheme.styleRarityGlow(card.portraitGlow, "Rare", false)
		card.plateGradient.Rotation = 90
		card.plateGradient.Color = ColorSequence.new(COLORS.DownPlateTop, COLORS.DownPlateBottom)
		card.rimGradient.Rotation = 90
		card.rimGradient.Color = ColorSequence.new(COLORS.Slate, COLORS.SlateDeep)
		card.rimStroke.Color = COLORS.Ink
		card.rimStroke.Thickness = 2
	end
	card.wasCharged = charged

	-- Lift the charged card proudly out of the lineup
	local targetY = if charged then CARD_READY_Y else CARD_Y
	TweenService:Create(card.root, TweenInfo.new(0.18, Enum.EasingStyle.Back), {
		Position = UDim2.new(0, card.baseX, targetY, 0),
	}):Play()

	CardMeters.health(card.hpMeter, card.hp, card.maxHp, restoreTime or 0.12)
	CardMeters.ultimate(
		card.energyMeter,
		card.energy,
		if not charged then "Idle" elseif card.requested then "Requested" else "Ready"
	)
	if not charged then
		card.readyScale.Scale = 1
	end
end

local function refreshGradeBadges(hud: Hud)
	for _, card in hud.cards do
		if card.defId ~= "" then
			local grade = card.ownerGrade or hud.grades[card.defId] or 0
			card.setGrade(grade)
		end
	end
end

local function refreshEmblemBadges(hud: Hud)
	for _, card in hud.cards do
		if card.defId ~= "" then
			local emblemId = if card.owner.Visible then card.ownerEmblem else hud.emblems[card.defId]
			local hasEmblem = emblemId ~= nil and EmblemDefinitions[emblemId] ~= nil
			card.emblemIcon.Visible = hasEmblem
			card.emblemShadow.Visible = hasEmblem
			MenuKit.showEmblem(card.emblemIcon, if hasEmblem then emblemId else nil)
			MenuKit.showEmblem(card.emblemShadow, if hasEmblem then emblemId else nil)
		else
			card.emblemIcon.Visible = false
			card.emblemShadow.Visible = false
		end
	end
end

function BattleHud.loadTeam(hud: Hud, heroes: { FighterInfo })
	for _, card in hud.cards do
		card.root.Visible = false
	end
	-- The cards go left to right in the heroes' place order, with no gap for an open place.
	local order = table.clone(heroes)
	table.sort(order, function(a: FighterInfo, b: FighterInfo): boolean
		return a.slot < b.slot
	end)
	for index, info in order do
		local card = hud.cards[index]
		if card then
			local definition = HeroDefinitions[info.defId]
			local art = HeroArt.of(info.defId, info.ascended, info.skin)
			local heroColor = Skins.color(info.defId, info.skin)
			local rarityColor = COLORS.Rarity[definition.look] or heroColor

			card.fighterId = info.id
			local party = info.ownerId ~= nil
			local mine = info.ownerId == game:GetService("Players").LocalPlayer.UserId
			card.root.Interactable = not party or mine
			card.root.Selectable = card.root.Interactable
			card.ownerGrade = info.ownerGrade
			card.ownerEmblem = info.ownerEmblem
			card.owner.Visible = party
			card.owner.Text = if mine then "YOU / " .. (info.ownerName or "") else info.ownerName or ""
			card.owner.TextColor3 = if mine then COLORS.CyanLight else COLORS.SteelLight
			card.roleIcon.Visible = not party
			card.originIcon.Visible = not party
			card.starsRow.Visible = not party
			card.defId = info.defId
			card.rarity = definition.look
			SuperheroTheme.rarityTrim(card.trim, definition.look)
			card.rarityColor = rarityColor
			card.heroColor = heroColor
			card.hp = info.hp
			card.maxHp = info.maxHp
			card.energy = info.energy
			card.alive = info.hp > 0
			card.requested = false
			card.wasCharged = false

			card.icon.Image = if art then art.icon.image else ""
			card.icon.BackgroundTransparency = if art and art.icon.image ~= "" then 1 else 0
			card.icon.BackgroundColor3 = heroColor
			card.nameLabel.Text = string.upper(HeroStats.displayName(info.defId, info.ascended))
			card.roleIcon.Image = UiIcons.Roles[definition.role] or UiIcons.Roles.Tank
			card.originIcon.Image = UiIcons.Origins[definition.origin]
			card.levelLabel.Text = if info.level then `LV {info.level}` else ""

			MenuKit.showStars(card.stars, definition.look, STAR_WIDTH)

			card.root.Visible = true
			refreshCard(card)
		end
	end
	refreshGradeBadges(hud)
	refreshEmblemBadges(hud)
end

function BattleHud.teamPower(view: PlayerView): number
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

function BattleHud.setPlayerData(hud: Hud, view: PlayerView)
	hud.firstGoal = view.firstMission == TutorialConfig.GOAL
	hud.bestWave = view.bestWave
	showBest(hud)
	hud.powerLabel.Text = SuperheroTheme.powerText(BattleHud.teamPower(view))
	-- Not while a new player is still led through the free recruits and the first mission.
	hud.codesTag.root.Visible = view.rewards ~= nil
		and view.rewards.codesWaiting
		and not view.freeRecruits
		and not view.firstMission

	table.clear(hud.grades)
	for heroId, save in view.heroes do
		hud.grades[heroId] = save.grade
	end
	refreshGradeBadges(hud)

	table.clear(hud.emblems)
	for heroId, emblemId in view.emblems do
		hud.emblems[heroId] = emblemId
	end
	refreshEmblemBadges(hud)

	local scrolls = view.scrolls :: any
	local scrollXp = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		scrollXp += (scrolls[kind] or 0) * HeroStats.SCROLL_XP[kind]
	end
	local canUpgradeTeam = false
	for _, heroId in view.team do
		local hero = view.heroes[heroId]
		if hero and hero.level < HeroStats.MAX_LEVEL then
			local needed = HeroStats.xpToNext(hero.level) - hero.xp
			if scrollXp >= needed then
				canUpgradeTeam = true
				break
			end
		end
	end
	hud.heroesTile.setNotify(canUpgradeTeam)
	hud.petsTile.setNotify(view.eggs > 0)

	-- Update standalone Cosmic Galaxy Summon orb glow & its red tag
	local summon = hud.summonCard
	-- For a new player too: the tutorial points at it for their free recruits.
	summon.root.Visible = true
	local pulls = math.floor(view.gems / SummonConfig.COST_ONE)
	local affordable = pulls >= 1
	summon.affordable = affordable

	showPullBadge(summon, pulls)

	if affordable then
		summon.titleLabel.TextColor3 = COLORS.GoldLight
		summon.galaxy.ImageColor3 = COLORS.White
		summon.galaxy.ImageTransparency = 0
	else
		summon.titleLabel.TextColor3 = COLORS.OffWhite
		summon.titleScale.Scale = 1
		summon.orbScale.Scale = 1
		summon.galaxy.ImageColor3 = Color3.fromRGB(205, 195, 238)
		summon.galaxy.ImageTransparency = 0.14
	end
end

-- Emblem tokens the wave's enemies dropped: "+2 EMBLEM TOKENS" rises beside the HEROES tile (the
-- tokens are spent in Heroes > UPGRADE > EMBLEMS) and fades.
function BattleHud.emblemTokensDropped(hud: Hud, tokens: number)
	local tile = hud.heroesTile.root
	if tokens <= 0 then
		return
	end
	SoundPlayer.play("battle_drop_special", { volume = 0.85, pitch = 1.12 })
	local label = SuperheroTheme.text(
		"EmblemTokenDrop",
		`+{tokens} EMBLEM {if tokens == 1 then "TOKEN" else "TOKENS"}`,
		COLORS.PurpleLight,
		UDim2.new(1, 8, 0.5, 0),
		UDim2.fromScale(2.6, 0.32),
		tile,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 10 }
	)
	label.AnchorPoint = Vector2.new(0, 0.5)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local rise = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, rise, { Position = UDim2.new(1, 8, 0.1, 0) }):Play()
	local fade = TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 1.1)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(1.7, label.Destroy, label)
end

-- Eggs dropped (a boss wave, a first-time milestone): Codex's drop (docs/PET_CONCEPTS.md, Part A).
-- The plain egg pops up beside the WAVE CLEARED banner, hops once with "+1 EGG" (and a line for a
-- milestone's), then flies into the PETS tile.
function BattleHud.eggsDropped(hud: Hud, eggs: number, milestoneEggs: number)
	local tile = hud.petsTile.root
	local layer = tile.Parent
	if eggs <= 0 or layer == nil then
		return
	end
	local tileSize = tile.Size
	local eggHeight = math.max(math.round(tileSize.Y.Offset * 0.9), 24)
	local plain = SpriteSheets.eggs.plain
	-- (Left of the event buttons on the right side, so it covers none of them.)
	local start = UDim2.fromScale(0.7, 0.33)

	local egg = Instance.new("ImageLabel")
	egg.Name = "EggDrop"
	egg.BackgroundTransparency = 1
	egg.Image = plain.image
	egg.ScaleType = Enum.ScaleType.Fit
	egg.AnchorPoint = Vector2.new(0.5, 0.5)
	egg.Position = start
	egg.Size = UDim2.fromOffset(math.round(eggHeight * plain.size.X / plain.size.Y), eggHeight)
	egg.ZIndex = 9
	egg.Parent = layer
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = egg
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("battle_drop_special", { pitch = if milestoneEggs > 0 then 1.08 else 1.0 })

	local lines = { `+{eggs} {if eggs == 1 then "EGG" else "EGGS"}` }
	if milestoneEggs > 0 then
		table.insert(lines, "MILESTONE BONUS!")
	end
	local label = SuperheroTheme.text(
		"EggDropText",
		table.concat(lines, "\n"),
		COLORS.GoldLight,
		UDim2.new(0.5, 0, 1, 4),
		UDim2.fromScale(4, if milestoneEggs > 0 then 0.9 else 0.45),
		egg,
		{ strokeThickness = 2, zIndex = 10 }
	)
	label.AnchorPoint = Vector2.new(0.5, 0)

	task.spawn(function()
		task.wait(0.3)
		-- One hop.
		SoundPlayer.play("hatch_egg_hop", { volume = 0.72, pitch = 1.05 })
		local up = start - UDim2.fromOffset(0, math.round(eggHeight * 0.45))
		TweenService
			:Create(egg, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = up })
			:Play()
		task.wait(0.16)
		TweenService:Create(egg, TweenInfo.new(0.22, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
			Position = start,
		}):Play()
		task.wait(1.1)
		-- Into the PETS tile.
		label.Visible = false
		local target = tile.Position + UDim2.fromOffset(tileSize.X.Offset / 2, tileSize.Y.Offset / 2)
		TweenService:Create(egg, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = target,
		}):Play()
		TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = 0.35,
		}):Play()
		task.wait(0.45)
		egg:Destroy()
		SoundPlayer.play("battle_bag_bump")
		-- The tile bumps as the egg lands (its own scale, the one its hover uses).
		local tileScale = tile:FindFirstChildOfClass("UIScale")
		if tileScale then
			tileScale.Scale = 1.15
			TweenService:Create(tileScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end)
end

-- Brief floating toast beside MORE or SHOP until those menus are implemented.
function BattleHud.comingSoon(hud: Hud, which: "More" | "Shop")
	SoundPlayer.play("ui_error")
	local tile = if which == "More" then hud.moreTile.root else hud.shopTile.root
	local existing = tile:FindFirstChild("ComingSoonToast")
	if existing then
		existing:Destroy()
	end
	local label = SuperheroTheme.text(
		"ComingSoonToast",
		"COMING SOON!",
		COLORS.GoldLight,
		UDim2.new(1, 8, 0.5, 0),
		UDim2.fromScale(2.2, 0.34),
		tile,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 2, zIndex = 10 }
	)
	label.AnchorPoint = Vector2.new(0, 0.5)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local rise = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(label, rise, { Position = UDim2.new(1, 8, 0.15, 0) }):Play()
	local fade = TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.8)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	if stroke then
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
	end
	task.delay(1.25, function()
		if label.Parent then
			label:Destroy()
		end
	end)
end

function BattleHud.setActiveTab(hud: Hud, tab: "Play" | "Heroes" | "Bag" | "Pets" | "More" | "Shop" | "Summon")
	hud.playTile.setActive(tab == "Play")
	hud.heroesTile.setActive(tab == "Heroes")
	hud.bagTile.setActive(tab == "Bag")
	hud.petsTile.setActive(tab == "Pets")
	hud.moreTile.setActive(tab == "More")
	hud.shopTile.setActive(tab == "Shop")
end

function BattleHud.setHeroHp(hud: Hud, fighterId: number, hp: number, restoreTime: number?)
	local card = cardFor(hud, fighterId)
	if card then
		card.hp = hp
		refreshCard(card, restoreTime)
	end
end

-- A hero levelled up by fighting: its card shows the new level, HP and max HP.
function BattleHud.setHeroLevel(hud: Hud, fighterId: number, level: number, hp: number, maxHp: number)
	local card = cardFor(hud, fighterId)
	if card then
		card.hp = hp
		card.maxHp = maxHp
		card.levelLabel.Text = `LV {level}`
		refreshCard(card)
	end
end

-- A hero grew in the battle: its card shows the new HP and max HP.
function BattleHud.setHeroMaxHp(hud: Hud, fighterId: number, hp: number, maxHp: number)
	local card = cardFor(hud, fighterId)
	if card then
		card.hp = hp
		card.maxHp = maxHp
		refreshCard(card)
	end
end

function BattleHud.setHeroEnergy(hud: Hud, fighterId: number, energy: number)
	local card = cardFor(hud, fighterId)
	if card then
		card.energy = energy
		refreshCard(card)
	end
end

function BattleHud.setHeroAlive(hud: Hud, fighterId: number, alive: boolean)
	local card = cardFor(hud, fighterId)
	if card then
		card.alive = alive
		if not alive then
			card.hp = 0
		end
		refreshCard(card)
	end
end

-- Ring Guard pips sit beneath the charge meter. Rebuild only as a ring
-- is spent or refreshed, and remove them when changing stages.
function BattleHud.originDefense(hud: Hud, rings: number, outline: Color3?)
	local root = hud.bossPanel.root
	local previous = root:FindFirstChild("OriginDefense")
	if previous then
		previous:Destroy()
	end
	if not outline and rings == 0 then
		return
	end
	local holder = Instance.new("Frame")
	holder.Name = "OriginDefense"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 8
	holder.Parent = root
	if outline then
		SuperheroTheme.stroke(holder, outline, 2)
	end
	for i = 1, rings do
		local pip = Instance.new("Frame")
		pip.Name = "Ring"
		pip.AnchorPoint = Vector2.new(0.5, 0.5)
		pip.Position = UDim2.fromScale(0.5 + (i - (rings + 1) / 2) * 0.048, 1.14)
		pip.Size = UDim2.fromScale(0.027, 0.27)
		pip.BackgroundColor3 = COLORS.Inset
		pip.ZIndex = 9
		pip.Parent = holder
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = pip
		SuperheroTheme.corner(pip, 12)
		SuperheroTheme.stroke(pip, COLORS.GoldLight, 2)
	end
end

-- Marks on the boss's HP bar at these shares of his HP, where his next parts start (Emperor God); the
-- first `passed` of them are behind him. The next boss's bar starts without any (showBoss).
function BattleHud.markBossHp(hud: Hud, shares: { number }, passed: number)
	local track = hud.bossMeter.track
	for index, share in shares do
		local name = `HpMark{index}`
		local mark = track:FindFirstChild(name) :: Frame?
		if mark == nil then
			local line = Instance.new("Frame")
			line.Name = name
			line.AnchorPoint = Vector2.new(0.5, 0)
			line.Position = UDim2.fromScale(share, 0)
			line.Size = UDim2.new(0, 2, 1, 0)
			line.BorderSizePixel = 0
			line.ZIndex = 6
			line.Parent = track
			SuperheroTheme.stroke(line, COLORS.Ink, 1)
			local gem = Instance.new("Frame")
			gem.Name = "Gem"
			gem.AnchorPoint = Vector2.new(0.5, 0.5)
			gem.Position = UDim2.fromScale(0.5, 0.5)
			gem.Size = UDim2.fromScale(0.5, 0.5)
			gem.SizeConstraint = Enum.SizeConstraint.RelativeYY
			gem.Rotation = 45
			gem.BorderSizePixel = 0
			gem.ZIndex = 7
			gem.Parent = line
			SuperheroTheme.stroke(gem, COLORS.Ink, 1)
			mark = line
		end
		if mark then
			local color = if index <= passed then COLORS.SlateLight else COLORS.GoldLight
			mark.BackgroundColor3 = color
			local gem = mark:FindFirstChild("Gem") :: Frame?
			if gem then
				gem.BackgroundColor3 = color
			end
		end
	end
end

function BattleHud.showBoss(hud: Hud, info: FighterInfo?)
	BattleHud.originDefense(hud, 0, nil)
	for _, child in hud.bossMeter.track:GetChildren() do
		if string.sub(child.Name, 1, 6) == "HpMark" then
			child:Destroy()
		end
	end
	hud.worldMeters.strip.Visible = false
	hud.bossName.TextColor3 = COLORS.White
	-- Its charge meter shows once the battle says how its special charges (setBossCharge).
	hud.bossChargeState = nil
	hud.bossCharge.track.Visible = false
	if info == nil then
		hud.bossId = nil
		hud.bossPanel.root.Visible = false
		return
	end
	-- A hero fighting as a boss (Infinite) has its hero's portrait.
	local definition = EnemyDefinitions[info.defId]
	local art = if definition.hero then SpriteSheets.heroes[definition.hero] else SpriteSheets.enemies[info.defId]
	hud.bossId = info.id
	hud.bossName.Text = string.upper(definition.name)
	hud.bossPortrait.Image = if art and art.icon.image ~= "" then art.icon.image else UiIcons.Boss
	hud.bossHpText.Text = `{SuperheroTheme.withCommas(math.max(info.hp, 0))} / {SuperheroTheme.withCommas(info.maxHp)}`
	hud.bossMeter.setValue(info.hp / math.max(info.maxHp, 1), 0)
	hud.bossPanel.root.Visible = true
end

function BattleHud.setBossHp(hud: Hud, fighterId: number, hp: number, maxHp: number)
	if hud.bossId ~= fighterId then
		return
	end
	hud.bossHpText.Text = `{SuperheroTheme.withCommas(math.max(hp, 0))} / {SuperheroTheme.withCommas(maxHp)}`
	hud.bossMeter.setValue(hp / math.max(maxHp, 1), 0.15)
end

-- How a boss's special charges, as the battle last said (BossCharge): seconds left of its cooldown,
-- and how fast they count down now (0 while stopped). The meter counts down between reports by itself.
function BattleHud.setBossCharge(hud: Hud, fighterId: number, timer: number, cooldown: number, pace: number)
	if hud.bossId ~= fighterId then
		return
	end
	hud.bossChargeState = { timer = timer, at = os.clock(), cooldown = math.max(cooldown, 0.1), pace = pace }
	hud.bossCharge.track.Visible = true
end

local function bossChargeLeft(hud: Hud, charge: BossCharge, now: number): number
	if hud.paused or charge.pace <= 0 then
		return charge.timer
	end
	return math.max(0, charge.timer - (now - charge.at) * hud.speed * charge.pace)
end

-- The meter fills as the special charges, and turns hot when it's ready (the boss fires it as soon
-- as nothing else plays).
local function animateBossCharge(hud: Hud, now: number)
	local charge = hud.bossChargeState
	if charge == nil or not hud.bossPanel.root.Visible then
		return
	end
	local left = bossChargeLeft(hud, charge, now)
	local ready = left <= 0
	if ready ~= charge.ready then
		charge.ready = ready
		if ready then
			hud.bossCharge.setFillColor(COLORS.GoldLight, BOSS_CHARGE_READY)
		else
			hud.bossCharge.setFillColor(BOSS_CHARGE_LIGHT, BOSS_CHARGE_MAIN)
		end
	end
	hud.bossCharge.setValue(1 - left / charge.cooldown)
end

-- Where the pet's timer is now, counting down from what the battle last said at the battle's speed.
local function petTimeLeft(hud: Hud, now: number): number
	local tile = hud.petTile
	if not tile.running or hud.paused then
		return tile.timer
	end
	return math.max(0, tile.timer - (now - tile.timerAt) * hud.speed)
end

-- Starts the countdowns again from where they are now (the speed or pause changed): the pet's
-- timer and the boss's charge.
local function rebasePetTimer(hud: Hud)
	local tile = hud.petTile
	local now = os.clock()
	tile.timer = petTimeLeft(hud, now)
	tile.timerAt = now
	local charge = hud.bossChargeState
	if charge then
		charge.timer = bossChargeLeft(hud, charge, now)
		charge.at = now
	end
end

-- The equipped pet (from the battle's snapshot), or nil to hide the tile.
function BattleHud.setPet(hud: Hud, pet: PetInfo?)
	local tile = hud.petTile
	local had = hud.withPet
	hud.withPet = pet ~= nil
	tile.root.Visible = pet ~= nil
	if pet then
		local definition = PetDefinitions[pet.petId]
		local art = SpriteSheets.pets[pet.petId]
		local grade = PetStats.grade(pet.quality)
		local rarity = if definition then definition.rarity else "Rare"
		local rarityColor = COLORS.Rarity[rarity] or COLORS.Steel
		tile.nameLabel.Text = if definition then string.upper(definition.name) else ""
		tile.portrait.Image = if art then art.portrait.image else ""
		tile.gradeBadge.Text = grade
		tile.gradeBadge.TextColor3 = GRADE_COLORS[grade] or COLORS.White
		local stars = pet.stars or 0
		tile.starStrip.Visible = stars > 0
		for idx, star in tile.starIcons do
			star.Visible = idx <= stars
		end
		tile.rarityLabel.Text = string.upper(rarity)
		tile.rarityLabel.TextColor3 = rarityColor
		tile.rarityColor = rarityColor
		SuperheroTheme.styleRarityRim(tile.rimGradient, rarity)
		SuperheroTheme.rarityTrim(tile.trim, rarity)
		tile.cooldown = math.max(pet.cooldown, 0.1)
		tile.timer = pet.timer
		tile.timerAt = os.clock()
		-- It counts down once the battle says so (PetTimer).
		tile.running = false
		tile.shown = ""
	end
	if had ~= hud.withPet then
		hud.relayout()
	end
end

-- The pet's timer as the battle last said: seconds left, and whether it's counting down.
function BattleHud.setPetTimer(hud: Hud, timer: number, running: boolean)
	local tile = hud.petTile
	tile.timer = timer
	tile.timerAt = os.clock()
	tile.running = running
end

-- The pet fired its skill: its rim pulses once.
function BattleHud.petFired(hud: Hud)
	local tile = hud.petTile
	if not tile.root.Visible then
		return
	end
	local info = TweenInfo.new(PET_PULSE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	tile.pulse.Scale = 1
	TweenService:Create(tile.pulse, info, { Scale = PET_PULSE }):Play()
	flashCard(tile.plate, tile.rarityColor)
end

local function animatePetTile(hud: Hud, now: number, pulse: number)
	local tile = hud.petTile
	if not tile.root.Visible then
		return
	end
	local left = petTimeLeft(hud, now)
	local ready = left <= 0
	local text = if ready then "READY" else `{math.ceil(left)}s`
	if text ~= tile.shown then
		local prevShown = tile.shown
		tile.shown = text
		if tile.meter.label then
			tile.meter.label.Text = text
		end
		if ready then
			tile.meter.setFillColor(COLORS.GoldLight, Color3.fromRGB(242, 126, 22))
			if prevShown ~= "" then
				SoundPlayer.play("battle_ult_ready", { volume = 0.65, pitch = 1.16 })
			end
		else
			tile.meter.setFillColor(COLORS.CyanLight, COLORS.Cyan)
			tile.readyScale.Scale = 1
		end
	end
	tile.meter.setValue(1 - left / tile.cooldown)
	if ready then
		tile.readyScale.Scale = pulse
	end
end

-- The BAG tile's icon bumps: a piece of gear just jumped into the bag (story drops).
function BattleHud.bumpBag(hud: Hud)
	SoundPlayer.play("battle_bag_bump")
	local tile = hud.bagTile
	for _, image in { tile.icon, tile.iconShadow } do
		local scale = image:FindFirstChild("Bump")
		if not (scale and scale:IsA("UIScale")) then
			local made = Instance.new("UIScale")
			made.Name = "Bump"
			made.Parent = image
			scale = made
		end
		local bump = scale :: UIScale
		bump.Scale = BAG_BUMP
		TweenService:Create(bump, TweenInfo.new(BAG_BUMP_TIME, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

function BattleHud.setAuto(hud: Hud, on: boolean)
	hud.auto = on
	hud.autoButton.setPalette(if on then PALETTES.AutoOn else PALETTES.AutoOff)
	hud.autoLed.BackgroundColor3 = if on then COLORS.EmeraldLight else COLORS.SlateDeep
end

function BattleHud.setSpeed(hud: Hud, speed: number)
	rebasePetTimer(hud)
	hud.speed = speed
	hud.speedButton.setText(`{speed}x`)
	if not hud.speedButton.root.Interactable then
		hud.speedButton.setPalette(PALETTES.AutoOff)
	elseif speed >= 3 then
		hud.speedButton.setPalette(PALETTES.SpeedMax)
	elseif speed == 2 then
		hud.speedButton.setPalette(PALETTES.SpeedFast)
	else
		hud.speedButton.setPalette(PALETTES.SpeedNormal)
	end
end

function BattleHud.setPaused(hud: Hud, paused: boolean)
	rebasePetTimer(hud)
	hud.paused = paused
	hud.pausedBanner.Visible = paused
	if hud.party then
		hud.pauseButton.setText("PARTY")
		hud.pauseButton.setIcon(UiIcons.Heroes)
		hud.pauseButton.setPalette(PALETTES.SpeedNormal)
	elseif paused then
		hud.pauseButton.setText("RESUME")
		hud.pauseButton.setIcon(UiIcons.Resume)
		hud.pauseButton.setPalette(PALETTES.PauseActive)
	else
		hud.pauseButton.setText("PAUSE")
		hud.pauseButton.setIcon(UiIcons.Pause)
		hud.pauseButton.setPalette(PALETTES.PauseIdle)
	end
end

-- Everyone can inspect or leave the party. Only its current leader changes the shared clock.
function BattleHud.setParty(hud: Hud, active: boolean, leader: boolean)
	hud.party = active
	hud.speedButton.root.Interactable = not active or leader
	hud.speedButton.root.Selectable = not active or leader
	BattleHud.setSpeed(hud, hud.speed)
	BattleHud.setPaused(hud, hud.paused)
end

-- Per-frame 60fps VFX:
-- - Rotating Hero-Color energy current, breathing halo, rising portrait sparks & sheen sweeps on READY cards
-- - Spinning cosmic light rays, orbiting pixel sparks & golden sheen sweeps on the SUMMON portal vault
function BattleHud.animate(hud: Hud, now: number)
	local pulse = 1 + 0.07 * math.sin(now * READY_PULSE_HZ * math.pi * 2)
	local breathe = 0.5 + 0.5 * math.sin(now * 3.4)
	animatePetTile(hud, now, pulse)
	animateBossCharge(hud, now)

	for _, card in hud.cards do
		if card.root.Visible and card.root.Interactable and card.alive and card.energy >= BattleConfig.ENERGY_MAX then
			-- 1. Sweeping electric rim current
			card.rimGradient.Rotation = (now * 140 + card.slot * 75) % 360

			-- 2. Breathing hero-color outer aura halo
			local phase = 0.5 + 0.5 * math.sin(now * 4.2 + card.slot * 1.1)
			card.auraOuter.BackgroundTransparency = 0.62 + phase * 0.24
			card.auraInner.BackgroundTransparency = 0.42 + phase * 0.22
			local pad = math.floor(10 + phase * 5)
			card.auraOuter.Size = UDim2.new(1, pad, 1, pad)

			-- 3. Rising pixel sparks inside portrait well
			for idx, spark in card.portraitSparks do
				local t = (now * 0.85 + idx * 0.27 + card.slot * 0.13) % 1
				local x = 0.18 + ((idx * 0.21 + math.sin(now * 3 + idx) * 0.05) % 0.68)
				spark.Position = UDim2.fromScale(x, 1.05 - t * 1.15)
				spark.BackgroundTransparency = if t < 0.15 then 1 - t / 0.15 else (t - 0.15) / 0.85
			end

			-- 4. Diagonal glossy glint gliding across the card & READY! bar
			local sweepT = (now * 0.72 + card.slot * 0.25) % 1.4
			card.chargeSweep.Position = UDim2.fromScale(-0.35 + sweepT * 1.5, 0.5)
			local barSweepT = (now * 0.95 + card.slot * 0.2) % 1.35
			card.energySweep.Position = UDim2.fromScale(-0.25 + barSweepT * 1.4, 0.5)

			-- 5. Rhythmic pulse on READY! text & floating ULT! comic tag
			card.readyScale.Scale = pulse
			card.ultBadgeScale.Scale = 0.96 + 0.08 * math.sin(now * 5.0 + card.slot)
		end
	end

	-- Standalone Cosmic Galaxy & Purple Orb animations (galaxy sway/pulse + orbiting stardust + orb float)
	local summon = hud.summonCard
	if summon.root.Visible then
		local orbitSpeed = if summon.affordable then 1.9 else 0.95
		for idx, spark in summon.sparks do
			local angle = now * orbitSpeed + (idx - 1) * (math.pi * 2 / SUMMON_SPARKS)
			local rx = if summon.affordable then 0.42 else 0.36
			local ry = if summon.affordable then 0.25 else 0.20
			local sx = math.cos(angle) * rx
			local sy = math.sin(angle) * ry
			-- Gentle -12 deg galaxy plane tilt
			local tx = sx * 0.978 - sy * -0.208
			local ty = sx * -0.208 + sy * 0.978
			spark.Position = UDim2.fromScale(0.5 + tx, 0.41 + ty)
			spark.BackgroundTransparency = 0.10 + 0.65 * (0.5 + 0.5 * math.sin(now * 5.2 + idx * 1.4))
		end

		local bob = math.sin(now * (if summon.affordable then 3.6 else 2.0))
			* (if summon.affordable then 0.036 else 0.018)
		summon.orb.Position = UDim2.fromScale(0.5, 0.41 + bob)
		summon.orbShadow.Position = UDim2.new(0.5, 2, 0.41 + bob, 3)

		-- Gentle living galaxy swirl rock & cosmic breathing
		summon.galaxy.Rotation = math.sin(now * (if summon.affordable then 1.8 else 0.9)) * 4.5
		summon.galaxyScale.Scale = if summon.affordable then 1.03 + breathe * 0.07 else 0.98 + breathe * 0.03

		if summon.affordable then
			summon.orbScale.Scale = 1.0 + 0.06 * math.sin(now * 4.2)
			summon.titleScale.Scale = 1.0 + 0.05 * math.sin(now * 4.6)
		end
		if summon.pullBadge.Visible then
			summon.pullBadgeScale.Scale = 0.96 + 0.09 * math.sin(now * 5.2)
			if summon.limited then
				summon.pullBadgeRainbow.Color = Rainbow.flow(now * 0.3)
			end
		end
	end
	ShopGlow.step(hud.shopGlow, now)
	HopTag.step(hud.shopTag, now)
	if hud.codesTag.root.Visible then
		HopTag.step(hud.codesTag, now)
	end
end

return BattleHud
