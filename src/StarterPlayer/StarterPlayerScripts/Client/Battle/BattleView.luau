--!strict
-- The battle screen: the New York background, the fighters, the HUD (wave panel, boss bar, hero
-- cards, and the player's level, gems and best wave), the cut-ins, the Heroes menu and the Summon
-- menu. It plays back the events the server's battle sends; it never decides anything about the
-- fight itself. Taps on the cards and buttons go to the server as requests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local OriginBossDefinitions = require(ReplicatedStorage.Features.OriginBoss.OriginBossDefinitions)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local WorldBossDefinitions = require(ReplicatedStorage.Features.WorldBoss.WorldBossDefinitions)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)
local AbilitySquares = require(script.Parent.AbilitySquares)
local BattleHud = require(script.Parent.BattleHud)
local InfiniteSummary = require(script.Parent.InfiniteSummary)
local RushDecision = require(script.Parent.Parent.BossRush.RushDecision)
local BattleStats = require(script.Parent.BattleStats)
local BattleLayout = require(script.Parent.BattleLayout)
local BoulderCrash = require(script.Parent.BoulderCrash)
local CelestialScenes = require(script.Parent.CelestialScenes)
local BossScenes = require(script.Parent.Bosses.OriginScenes)
local RaidScenes = require(script.Parent.Bosses.RaidScenes)
local RaidFinales = require(script.Parent.Bosses.RaidFinales)
local EmperorScenes = require(script.Parent.Bosses.EmperorScenes)
local BossFightScenes = require(script.Parent.Bosses.BossFightScenes)
local PlanetEater = require(script.Parent.Bosses.PlanetEater)
local GalaxyCollapse = require(script.Parent.Bosses.GalaxyCollapse)
local Pillars = require(script.Parent.Bosses.PillarsOfCreation)
local CutIn = require(script.Parent.CutIn)
local Effects = require(script.Parent.Effects)
local FighterScene = require(script.Parent.FighterScene)
local FeralLunge = require(script.Parent.FeralLunge)
local FightCover = require(script.Parent.FightCover)
local FighterView = require(script.Parent.FighterView)
local BattleArt = require(script.Parent.BattleArt)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local GroundSmash = require(script.Parent.GroundSmash)
local HeroLeap = require(script.Parent.HeroLeap)
local PetMarkers = require(script.Parent.Pets.PetMarkers)
local PetScene = require(script.Parent.Pets.PetScene)
local GearScene = require(script.Parent.Gear.GearScene)
local AbilityScenes = require(script.Parent.Gear.AbilityScenes)
local PetView = require(script.Parent.Pets.PetView)
local PetsMenu = require(script.Parent.Parent.Pets.PetsMenu)
local BagMenu = require(script.Parent.Parent.Bag.BagMenu)
local PlayerHud = require(script.Parent.PlayerHud)
local PlaytimeMenu = require(script.Parent.PlaytimeMenu)
local PlayersList = require(script.Parent.Parent.Players.PlayersList)
local HeroesMenu = require(script.Parent.Parent.Heroes.HeroesMenu)
local PlayMenu = require(script.Parent.Parent.Play.PlayMenu)
local CommunityInvite = require(script.Parent.Parent.More.CommunityInvite)
local MoreMenu = require(script.Parent.Parent.More.MoreMenu)
local NewYearMenu = require(script.Parent.Parent.NewYear.NewYearMenu)
local LimitedButton = require(script.Parent.LimitedButton)
local RoutinesButton = require(script.Parent.RoutinesButton)
local LoyaltyReward = require(script.Parent.LoyaltyReward)
local OfflineReward = require(script.Parent.OfflineReward)
local RoutinesMenu = require(script.Parent.Parent.Routines.RoutinesMenu)
local ShopMenu = require(script.Parent.Parent.Shop.ShopMenu)
local RevivePrompt = require(script.Parent.Parent.Shop.RevivePrompt)
local SecretBossScreens = require(script.Parent.Parent.SecretBoss.SecretBossScreens)
local ClientSettings = require(script.Parent.Parent.More.ClientSettings)
local AdminPanel = require(script.Parent.Parent.Admin.AdminPanel)
local TestLab = require(script.Parent.Parent.Admin.TestLab)
local QuantumQuake = require(script.Parent.QuantumQuake)
local StoryMenu = require(script.Parent.Parent.Story.StoryMenu)
local BossRushMenu = require(script.Parent.Parent.BossRush.BossRushMenu)
local WorldBossMenu = require(script.Parent.Parent.WorldBoss.WorldBossMenu)
local WorldBossBanner = require(script.Parent.Parent.WorldBoss.WorldBossBanner)
local LootReveal = require(script.Parent.Parent.WorldBoss.LootReveal)
local OriginBossMenu = require(script.Parent.Parent.OriginBoss.OriginBossMenu)
local RaidsMenu = require(script.Parent.Parent.Raids.RaidsMenu)
local ArenaMenu = require(script.Parent.Parent.Arena.ArenaMenu)
local GuildMenu = require(script.Parent.Parent.Guild.GuildMenu)
local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
-- Every boss on the raids' engine: the raids' own, the events' and the five boss fights.
local RaidBosses = require(ReplicatedStorage.Features.Bosses.BossFights)
local SecretBoss = require(ReplicatedStorage.Features.SecretBoss.SecretBoss)
local RaidsConfig = require(ReplicatedStorage.Features.Raids.RaidsConfig)
local RoutinesConfig = require(ReplicatedStorage.Features.Routines.RoutinesConfig)
local PullChat = require(script.Parent.Parent.Summon.PullChat)
local SummonMenu = require(script.Parent.Parent.Summon.SummonMenu)
local FirstMission = require(script.Parent.Parent.Tutorial.FirstMission)
local Tutorial = require(script.Parent.Parent.Tutorial.Tutorial)
local IdleWatch = require(script.Parent.Parent.Idle.IdleWatch)
local ShieldCharge = require(script.Parent.ShieldCharge)
local TendrilEruption = require(script.Parent.TendrilEruption)
local TitaniumHaymaker = require(script.Parent.TitaniumHaymaker)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

-- The Fighters' and Supports' ultimates, and the last four Tanks': each plays its hits itself (see
-- FighterScene). One with noHits may have no enemy hits at all (a heal, a shield, a boost).
local UltimateCatalog = require(script.Parent.UltimateCatalog)
local DetonatorPunch = UltimateCatalog.DetonatorPunch
local LimboStep = UltimateCatalog.LimboStep
local AcidMire = UltimateCatalog.AcidMire
local TankGround = UltimateCatalog.TankGround
local Bounty = UltimateCatalog.Bounty
local ObsidianEruption = UltimateCatalog.ObsidianEruption
local FrozenMoment = UltimateCatalog.FrozenMoment
local FighterEffects = UltimateCatalog.FighterEffects
local WinterProtocol = UltimateCatalog.WinterProtocol
local RainCheck = UltimateCatalog.RainCheck
local SnowedIn = UltimateCatalog.SnowedIn
local Wingmen = UltimateCatalog.Wingmen
local DailyDose = UltimateCatalog.LASTING.Dose
local SceneClock = require(script.Parent.SceneClock)
local WarmPictures = require(script.Parent.WarmPictures)
local WorldCamera = require(script.Parent.WorldCamera)
local SCENES = UltimateCatalog.SCENES

-- The pets' skills, by pet (PetDefinitions): each shows its skill and lands what it does when its
-- animation gets there (see Pets/PetScene).
local PET_SCENES: { [string]: PetScene.Module } = {
	PizzaDog = require(script.Parent.Pets.SliceService),
	AntTony = require(script.Parent.Pets.BuzzBrigade),
	Lila = require(script.Parent.Pets.HeartSync),
	Toofs = require(script.Parent.Pets.SpareWheels),
	Ground = require(script.Parent.Pets.FeedbackBark),
	Morris = require(script.Parent.Pets.QuillDrop),
	Batty = require(script.Parent.Pets.GhostStep),
	InvincibleDog = require(script.Parent.Pets.HoldTheLine),
	Toothlasher = require(script.Parent.Pets.RamCheck),
	Toothhustler = require(script.Parent.Pets.RainbowRelay),
	Jeffy = require(script.Parent.Pets.SnackAttack),
	Alliloki = require(script.Parent.Pets.LookOverThere),
	BabyTrunk = require(script.Parent.Pets.RootWall),
	Locked = require(script.Parent.Pets.BellowsBreath),
	Locky = require(script.Parent.Pets.PocketOutlet),
	Cosmoze = require(script.Parent.Pets.PsiPush),
	Geese = require(script.Parent.Pets.GrabBag),
	Throggy = require(script.Parent.Pets.ThunderCroak),
	Fenris = require(script.Parent.Pets.TwoWolfHunt),
	HellDino = require(script.Parent.Pets.FurnaceRoar),
	Behemoth = require(script.Parent.Pets.SpikedPlating),
	GrandProtector = require(script.Parent.Pets.Breakwater),
	FonFongFan = require(script.Parent.Pets.JadeLattice),
	Allyoth = require(script.Parent.Pets.Stormmouth),
	Phoenix = require(script.Parent.Pets.SecondSunrise),
}

type BattleEvent = BattleTypes.BattleEvent
type FighterInfo = BattleTypes.FighterInfo
type Snapshot = BattleTypes.Snapshot
type FighterView = FighterView.FighterView
type EffectArt = FighterView.EffectArt
-- The ultimates whose hits wait for their animation: the hero going to the enemies they hit
-- (HeroLeap), his tendrils racing to them along the ground (TendrilEruption), his shockwave
-- rolling through them (QuantumQuake, which only stuns), or a scene module (see SCENES).
type LeapKind =
	"RageSmash"
	| "BoulderCrash"
	| "ShieldCharge"
	| "TendrilEruption"
	| "FeralLunge"
	| "QuantumQuake"
	| "TitaniumHaymaker"
	| "Scene"
-- One of those ultimates, until it plays. A Fighter's or Support's ultimate (kind "Scene",
-- sceneKind its ultimate) also keeps each hit's target in hitTargets (a target can take several
-- hits; a stun without damage counts as a hit that does nothing), and in heals what it does for the
-- heroes (their heals and revivals, the team shield or boost going up), which show when the scene
-- says so. Once the wave is cleared (waveOver), heals are the wave's own and show at once.
type Leap = {
	hero: FighterView,
	kind: LeapKind,
	sceneKind: string?,
	hand: string?,
	mirror: FighterView?,
	celestial: CelestialScenes.Cast?,
	judgement: boolean?,
	targets: { FighterView },
	hits: { () -> () },
	hitTargets: { FighterView },
	-- The suit each hit drew, by its index in hitTargets (Gamble's cards; none for most).
	hitSuits: { [number]: string },
	hitPasses: { [number]: number },
	hitDamage: { [number]: number }?,
	-- The enemies that dealt a hit themselves (Hit.from), by hit.
	hitFrom: { [number]: number }?,
	returnHeals: { [number]: FighterScene.ReturnHeal }?,
	-- Targets of a line effect applied before the first hit.
	marked: { [number]: boolean }?,
	shieldDrops: { [number]: { () -> () } }?,
	heals: { () -> () },
	revivals: { [number]: number }?,
	waveOver: boolean?,
}

-- One fighter a step of the pet's skill reached, and what the step does to it, held back until the
-- skill's scene gets to it (see Pets/PetScene).
type PetContact = {
	view: FighterView,
	-- Its hits, in order; each shows its damage.
	hits: { () -> () },
	stun: boolean,
	-- A boss that resisted the step's stun (RESIST).
	resist: boolean,
	-- Its heal: the HP the battle gave it, how much that was, and how many HP changes the battle had
	-- sent for it by then (if more came since, they already count the heal).
	heal: { hp: number, gain: number, revived: boolean, x: number, count: number }?,
	energy: boolean,
	shield: boolean,
	-- The status effects it gave it (Stun, Guard, Haste...), whose icons show as it lands.
	statuses: { StatusEffects.Effect },
}
type PetStep = {
	index: number,
	team: boolean,
	contacts: { PetContact },
	byId: { [number]: PetContact },
}
-- The pet's skill (or a step of it that lands later) from one batch of events.
type PetBatch = { skill: boolean, steps: { PetStep } }
-- A gear ability from one batch of events (see Gear/GearScene): whose it is, which piece fired it,
-- and its steps (one per AbilityStep, held back like a pet skill's), the open one taking what comes.
type AbilityBatch = { heroId: number, gearId: string, steps: { PetStep }, open: PetStep? }

-- Dr Demise's size in the first mission, and how long his throw shows before the card lights up.
local OPENING_BOSS_SCALE = 1.55
local OPENING_THROW_TIME = 0.75

-- Seconds at 1x speed; faster speeds shorten them.
local PROJECTILE_TIME = 0.18
-- A melee lunge: out to the target (the hit lands as it gets there), then back.
local LUNGE_OUT_TIME = 0.07
local LUNGE_BACK_TIME = 0.12
local ATTACK_POSE_TIME = 0.25
local IMPACT_TIME = 0.3
-- As a normal attack's hit lands, the attacker and the target stop for a moment (the target
-- shaking): longer on a crit, never shorter than MIN_HIT_STOP however fast the battle goes.
local HIT_STOP_TIME = 0.07
local CRIT_STOP_TIME = 0.11
local MIN_HIT_STOP = 0.035

-- Ultimates (seconds at 1x: every cut-in and ultimate plays on SceneClock, at the battle's speed,
-- as the server runs it). Rage Smash, Boulder Crash
-- and Shield Charge take the hero to the enemies they hit (HeroLeap) when the sheet has the art, and
-- his ground smash (GroundSmash), boulder landing (BoulderCrash) or shield impact (ShieldCharge)
-- goes off where he lands; other ultimates' hits use the hero's attack effect, this many times
-- bigger.
local ULTIMATE_EFFECT_SCALE = 2.5
local ULTIMATE_IMPACT_TIME = 0.55
local ULTIMATE_POSE_TIME = 0.6
-- Tendril Eruption and Quantum Quake: he holds his pose in his place while his tendrils come up
-- under the enemies (or his shockwave reaches them).
local ERUPTION_POSE_TIME = 1.2
-- The ultimate itself arrives a moment after the cut-in ends (the server's pause, then the trip
-- here), so the pose shown during the cut-in holds this much longer: it doesn't drop for a frame
-- in between.
local CUT_IN_POSE_EXTRA = 0.3
-- Shield Charge stops this share of the way from touching the front enemy to standing on it, so
-- his shield overlaps it a little.
local CHARGE_OVERLAP = 0.7
-- Titanium Haymaker closes half the gap. Feral Lunge leaves room for the outstretched claws.
local HAYMAKER_GAP = 0.5
local LUNGE_GAP = 0.92
local BEAM_TIME = 0.22
-- A Fighter's ultimate (FighterScene) has this long to land its hits; whatever it hasn't landed by
-- then lands anyway, and the hero shows again.
local SCENE_TIMEOUT = 3
-- The gold segments should frame the fighter without covering its pose.
local RADIANT_DOME_TRANSPARENCY = 0.47
-- Arrow Rain's arrows fall from above the screen, spread out over ARROW_SPREAD_TIME.
local ARROW_SCALE = 1.5
local ARROW_FALL_TIME = 0.3
local ARROW_SPREAD_TIME = 0.5
local FLASH_TIME = 0.3
-- When an ultimate lands (ultimateImpact) the screen goes over the top: the world zooms in on the
-- impact and shakes hard, flashes white then the hero's color, the scene dims under the effects,
-- shockwave rings burst out and a comic word (ULTIMATE_WORDS) slams in.
local WHITE_FLASH_TIME = 0.12
local COLOR_FLASH_DELAY = 0.08
local COLOR_FLASH_TIME = 0.4
local DIM_DARKNESS = 0.55
local DIM_HOLD_TIME = 0.45
local DIM_FADE_TIME = 0.4
local SECOND_RING_DELAY = 0.08
local ULTIMATE_WORDS = UltimateCatalog.WORDS
local BOSS_CUT_IN_TIME = 1.6
-- Story mode: how long an enemy's call for backup (the Lookout's buff) shows at each enemy's feet,
-- how long a boss's thrown card (Cowseye's special) takes to fly at normal speed, and how long a
-- finished stage's banner shows before its result.
local ENEMY_BUFF_TIME = 0.9
local ENEMY_CARD_TIME = 0.26
-- A boss's special flies its attack's shot this much bigger (a hero fighting as a boss: the special
-- is its ultimate).
local BOSS_SHOT_SCALE = 1.6
local RESULT_DELAY = 1.4
-- The secret boss's fight is a raid's to the engine, but not to the screens.
local SECRET_BOSS = SecretBoss.ID
-- The battle screen's AUTO outside Infinite: how long a result waits before going on by itself (as AUTO
-- RAID's RaidsConfig.AUTO_COUNTDOWN).
local AUTO_SECONDS = 3
-- How often the server is told if Story's or World Boss's AUTO changed, in seconds.
local AUTOS_EVERY = 0.5
-- How often a result AUTO keeps behind a menu looks if the menus are closed, in seconds.
local HELD_EVERY = 0.2
-- After an idle rejoin, AUTO RECRUIT goes on this long after the battle screen starts: the loading screen
-- is up for 5 s at most (LoadingScreen's LIMIT).
local RESUME_WAIT = 6
-- How long the line that says so stays.
local REJOINED_TIME = 8
-- As a fight begins, the pictures of this many of the enemies to come load right away: a wave's. The rest queue.
local NEXT_ENEMIES = 3
-- Gear an enemy drops pops out once the enemy falls on screen, or after LOOT_WAIT seconds at most;
-- if the enemy can't be found, mid-field (LOOT_FALLBACK).
local LOOT_WAIT = 1.5
local LOOT_FALLBACK = UDim2.fromScale(0.7, 0.55)
-- A piece a full bag sold says so under it, in the gems' color.
local LOOT_SOLD_COLOR = SuperheroTheme.COLORS.CyanLight
-- The boss bar stays a moment after the boss falls, so the empty bar is seen.
local BOSS_BAR_LINGER = 1.2

local GROUND_TOP = 0.62
local SKY_TOP_COLOR = Color3.fromRGB(18, 16, 44)
local SKY_BOTTOM_COLOR = Color3.fromRGB(74, 42, 96)
local BUILDING_COLOR = Color3.fromRGB(30, 26, 56)
local WINDOW_COLOR = Color3.fromRGB(255, 210, 110)
local GROUND_COLOR = Color3.fromRGB(44, 40, 64)
local CURB_COLOR = Color3.fromRGB(92, 86, 124)
local GOLD = Color3.fromRGB(240, 196, 70)
-- Boss Rush's Celestial violet (its banners and the wave panel's CELESTIAL RUSH).
local RUSH_COLOR = Color3.fromRGB(196, 140, 255)

local DAMAGE_TO_ENEMY_COLOR = Color3.new(1, 1, 1)
local DAMAGE_TO_HERO_COLOR = Color3.fromRGB(255, 120, 120)
local CRIT_COLOR = Color3.fromRGB(255, 222, 70)
local ULTIMATE_DAMAGE_COLOR = Color3.fromRGB(255, 160, 40)
-- Hits whose origin beat the target's (STRONG!) or lost to it (WEAK), where origins count. The word
-- rises just above the number.
local STRONG_COLOR = Color3.fromRGB(255, 96, 64)
local WEAK_COLOR = Color3.fromRGB(150, 160, 190)
local MATCHUP_WORD_LIFT = 0.045
-- A pet's hits on one enemy in one step show in a short column, each this much (canvas heights)
-- over the one before, so quick stings don't print on top of each other.
local PET_NUMBER_STEP = 0.035
local HEAL_COLOR = Color3.fromRGB(110, 255, 140)
-- An attack that hit Trickster's Mirage's decoy instead.
local MISS_COLOR = Color3.fromRGB(170, 255, 170)
-- A hit a Shield effect soaked whole (BLOCKED).
local BLOCKED_COLOR = Color3.fromRGB(90, 190, 255)
-- A boss that resisted a hold (RESIST): its special comes later instead.
local RESIST_COLOR = Color3.fromRGB(255, 190, 80)
-- A hero's passive firing: its name over the hero, at most once in this many seconds for each hero.
local PASSIVE_COLOR = Color3.fromRGB(255, 225, 120)
-- A team-up's name over both its heroes (TeamUps), this many seconds into a battle.
local TEAM_UP_COLOR = Color3.fromRGB(120, 235, 255)
local TEAM_UP_WAIT = 0.8
local PASSIVE_WORD_GAP = 0.8
-- A new debuff's name rises this far (canvas heights) over the fighter's middle.
local STATUS_WORD_LIFT = 0.06
-- An effect held back for an ultimate's hit (statusOnHit) shows after this many seconds at the
-- latest, in case no hit comes.
local STATUS_WAIT_LIMIT = 3
local CENTER = Vector2.new(0.5, 0.5)
local BOTTOM = Vector2.new(0.5, 1)

local BattleView = {}

-- The ultimate a hero fights with: its ascended one once it ascends (HeroStats.ultimateOf).
local function ultimateOf(view: FighterView): HeroDefinitions.Ultimate
	return HeroStats.ultimateOf(view.info.defId, view.info.ascended)
end

local function makeFrame(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

-- The battle stage background, locked vertically to the 16:9 gameplay canvas (0..1) so the sky,
-- arena floor, and fighter-to-floor alignment never shift or zoom when the screen resizes, while
-- filling the full viewport width edge-to-edge with zero sidebars or seams on wide screens.
-- Returns a function that swaps the picture: a story chapter's map (SpriteSheets.backgrounds), or
-- the Infinite mode cosmic arena for nil.
local function buildBackground(world: Frame, canvas: Frame): (name: string?) -> ()
	local layer = PixelCanvas.layer(world, "Background", 1)

	-- Stage container locked vertically to 0..1 of the 16:9 gameplay canvas so fighter footing and
	-- top-to-bottom framing stay identical on every screen; width spans the full viewport (`scaleX`).
	local scene = makeFrame("Scene", Color3.new(0, 0, 0), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), layer)
	scene.AnchorPoint = Vector2.new(0.5, 0.5)
	scene.BackgroundTransparency = 1
	scene.ZIndex = 2

	local sky = makeFrame("Sky", Color3.new(1, 1, 1), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), scene)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(SKY_TOP_COLOR, SKY_BOTTOM_COLOR)
	gradient.Rotation = 90
	gradient.Parent = sky

	-- The same seed every time, so the skyline doesn't change between visits.
	local rng = Random.new(7)
	local x = 0
	while x < 1 do
		local width = rng:NextNumber(0.05, 0.11)
		local height = rng:NextNumber(0.14, 0.36)
		local building = makeFrame(
			"Building",
			BUILDING_COLOR,
			UDim2.fromScale(x, GROUND_TOP - height),
			UDim2.fromScale(width, height),
			sky
		)
		for row = 0, math.floor(height / 0.05) - 1 do
			for column = 0, math.floor(width / 0.025) - 1 do
				if rng:NextNumber() < 0.3 then
					makeFrame(
						"Window",
						WINDOW_COLOR,
						UDim2.fromScale((column * 0.025 + 0.008) / width, (row * 0.05 + 0.02) / height),
						UDim2.fromScale(0.01 / width, 0.018 / height),
						building
					)
				end
			end
		end
		x += width + rng:NextNumber(0.005, 0.02)
	end

	makeFrame("Ground", GROUND_COLOR, UDim2.fromScale(0, GROUND_TOP), UDim2.fromScale(1, 1 - GROUND_TOP), scene)
	makeFrame("Curb", CURB_COLOR, UDim2.fromScale(0, GROUND_TOP), UDim2.fromScale(1, 0.012), scene)

	local image = Instance.new("ImageLabel")
	image.Name = "Picture"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Stretch
	image.ResampleMode = BattleLayout.resampleMode()
	image.ZIndex = 2
	image.Parent = scene

	-- Seamless sky/floor edge extensions shown only on screens taller than 16:9 (e.g. 4:3 tablets)
	-- so there are zero dark letterbox bars while the 16:9 battle stage and fighter footing stay locked.
	local function makeEdgeBleed(name: string, anchorY: number, posY: number): ImageLabel
		local bleed = Instance.new("ImageLabel")
		bleed.Name = name
		bleed.AnchorPoint = Vector2.new(0.5, anchorY)
		bleed.Position = UDim2.fromScale(0.5, posY)
		bleed.Size = UDim2.fromScale(1, 0)
		bleed.BackgroundTransparency = 1
		bleed.ScaleType = Enum.ScaleType.Stretch
		bleed.ResampleMode = BattleLayout.resampleMode()
		bleed.Visible = false
		bleed.ZIndex = 1
		bleed.Parent = layer
		return bleed
	end
	local topBleed = makeEdgeBleed("TopBleed", 1, 0)
	local bottomBleed = makeEdgeBleed("BottomBleed", 0, 1)
	local currentPicture = SpriteSheets.backgrounds.Infinite
	local lastScaleX, lastScaleY = 1, 1

	local function syncBleeds()
		local hasImg = currentPicture.image ~= ""
		local tall = lastScaleY > 1.001
		local extraY = math.max(0, (lastScaleY - 1) * 0.5 + 0.004)
		local stripH = math.max(1, math.floor(currentPicture.size.Y * 0.14))

		topBleed.Image = currentPicture.image
		topBleed.ImageRectOffset = Vector2.new(0, stripH)
		topBleed.ImageRectSize = Vector2.new(currentPicture.size.X, -stripH)
		topBleed.Size = UDim2.fromScale(lastScaleX, extraY)
		topBleed.Visible = hasImg and tall

		bottomBleed.Image = currentPicture.image
		bottomBleed.ImageRectOffset = Vector2.new(0, currentPicture.size.Y)
		bottomBleed.ImageRectSize = Vector2.new(currentPicture.size.X, -stripH)
		bottomBleed.Size = UDim2.fromScale(lastScaleX, extraY)
		bottomBleed.Visible = hasImg and tall
	end

	local function setPicture(name: string?)
		local picture = (if name then SpriteSheets.backgrounds[name] else nil) or SpriteSheets.backgrounds.Infinite
		currentPicture = picture
		image.Image = picture.image
		image.Visible = picture.image ~= ""
		syncBleeds()
	end
	setPicture(nil)

	PixelCanvas.onViewportScaleChanged(canvas, function(scaleX: number, scaleY: number)
		lastScaleX, lastScaleY = scaleX, scaleY
		scene.Size = UDim2.fromScale(scaleX, 1)
		syncBleeds()
	end)
	return setPicture
end

-- `onFirstScreen` runs once the first player data and the first battle are on screen, with the
-- player data (init.client lifts the loading screen from there).
function BattleView.start(onFirstScreen: ((view: any) -> ())?)
	-- The pieces any fight can show. Each fight's own load as it's told of (`begin`), ahead of it as far as the
	-- battle knows what's coming (the UI icons and hero cards were queued before this module loaded, in init.client).
	AssetLoader.want(BattleArt.shared(), AssetLoader.NEXT_FIGHT)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local battleEvents = remotes:WaitForChild("BattleEvents") :: RemoteEvent
	local battleRequest = remotes:WaitForChild("BattleRequest") :: RemoteEvent
	local playerData = remotes:WaitForChild("PlayerData") :: RemoteEvent
	local summon = remotes:WaitForChild("Summon") :: RemoteEvent
	local petsRemote = remotes:WaitForChild("Pets") :: RemoteEvent
	local gearRemote = remotes:WaitForChild("Gear") :: RemoteEvent
	local forgeRemote = remotes:WaitForChild("Forge") :: RemoteEvent
	local emblemsRemote = remotes:WaitForChild("Emblems") :: RemoteEvent
	local adminRemote = remotes:WaitForChild("Admin") :: RemoteEvent
	local worldBossRemote = remotes:WaitForChild("WorldBoss") :: RemoteEvent

	local _, canvas = PixelCanvas.create("Battle", 0)
	local _, hudLayer = PixelCanvas.createSafeHud("BattleHud", 1)
	local _, overlayCanvas = PixelCanvas.createOverlay("BattleOverlay", 2)
	-- Everything that shakes when an ultimate lands.
	local world = PixelCanvas.layer(canvas, "World", 1)
	local setBackground = buildBackground(world, canvas)
	-- Marks on the ground (Rage Smash's crater), under the fighters.
	local groundLayer = PixelCanvas.layer(world, "Ground", 2)
	local fighterLayer = PixelCanvas.layer(world, "Fighters", 3)
	local effectLayer = PixelCanvas.layer(world, "Effects", 4)
	WarmPictures.start(canvas)
	-- The comic words, over the world (so they don't shake or zoom) and under the HUD.
	local wordLayer = PixelCanvas.layer(canvas, "Words", 2)
	local fightCover = FightCover.new(canvas, 3)
	local cutInLayer = PixelCanvas.layer(overlayCanvas, "CutIn", 6)
	local menuLayer = PixelCanvas.layer(overlayCanvas, "Menu", 7)
	local revealLayer = PixelCanvas.layer(overlayCanvas, "Reveal", 8)

	local fighters: { [number]: FighterView } = {}
	-- Whether origins count in this battle (from its snapshot): fighters then show their origin by
	-- their HP bar.
	local originsCount = false
	local speed = 1
	local auto = false
	local paused = false
	local teamShield = false
	-- The dome drawn over the heroes while the team shield is up: Reactor Barrier's, or nil for Shield
	-- Wall's plain bubble.
	local shieldArt: EffectArt? = nil
	-- How see-through that dome is (FighterView's default if nil).
	local shieldTransparency: number? = nil
	-- Elastic Wall: the dome art is his crescent, drawn as a brace in front of each hero, and the
	-- glint it gives when it takes a hit.
	local shieldBrace = false
	-- The team shield draws nothing over the heroes, only its status icon (Buster Barrier: the owner
	-- took out its rock walls, 2026-12-13).
	local shieldHidden = false
	local braceGlint: EffectArt? = nil
	-- What stunned enemies show (FighterView.setStunned): the effect of the hero whose Web Trap
	-- stuck them, or the web, clock, brain or weights of the ultimate that stunned them. Each hero
	-- ultimate sets it again.
	local stunArt: FighterView.StunArt? = nil
	local teamBoost = false
	-- The art under the heroes while the team boost lasts: Radiant Aegis's circle, or Pulse
	-- Overdrive's hex tile with its power meter over each hero and the glint that crosses the meter
	-- when the hero deals boosted damage.
	local boostArt: EffectArt? = nil
	local boostMeter: EffectArt? = nil
	local boostGlint: EffectArt? = nil
	-- Trickster's Mirage: whether it lasts, and the wink a decoy gives when it's hit.
	local teamDodge = false
	local winkArt: EffectArt? = nil
	-- Force Bubbles: the shell, and the four arcs it pops into.
	local shellArt: EffectArt? = nil
	local shardArt: { EffectArt }? = nil
	-- What each hero's bubble can still soak (by id), as the battle last said, and the heroes whose
	-- bubble breaks when the hit on its way lands.
	local bubbleLeft: { [number]: number } = {}
	local popsOnHit: { [number]: boolean } = {}
	-- Field Orders: whether it lasts, and the receiver's arcs.
	local teamHaste = false
	local receiverArt: { EffectArt }? = nil
	-- An ultimate that takes the hero to the enemies (Rage Smash, Boulder Crash, Shield Charge),
	-- waiting for its hits: the Ultimate event comes first, then a Hit for every enemy it reaches,
	-- all in the same batch. It plays once the batch is done, and its hits and stuns only show when
	-- the hero lands: each hit is kept here until then, and each stun in stunsOnLanding.
	local pendingLeap: Leap? = nil
	-- Server-timed impacts have their own cue immediately before damage or a full block.
	local raidContacts: { [number]: number } = {}
	-- Hits of this step whose art is on its way, by target (UltimateCatalog.LANDS), and attacks that
	-- something caught, by attacker (the FighterProc's cue: ArmorHit, WrongDoor, WallBlock or CrystalHit).
	-- (`hold`: the art itself says when, UltimateCatalog.holdFor.)
	local artLands: { [number]: { source: number?, delay: number, hold: ((land: () -> ()) -> ())? } } = {}
	local caught: { [number]: string } = {}
	-- How long a finale's hits of this step wait for its art, by hero (UltimateCatalog.FINALES).
	local finales: { [number]: number } = {}
	local prism: { [number]: { from: UDim2, index: number, art: EffectArt, flight: number } } = {}
	-- Enemies (by id) whose stun shows when the hero lands. A stun that ends first is dropped.
	local stunsOnLanding: { [number]: boolean } = {}
	-- The status effects the battle last said each fighter has (by id), and the ones on an
	-- ultimate's targets whose icons wait for its hit to land (flushStatuses).
	local statusNow: { [number]: { [StatusEffects.Effect]: boolean } } = {}
	local statusOnHit: { [number]: { [StatusEffects.Effect]: boolean } } = {}
	-- Bosses (by id) whose RESIST waits for an ultimate's hit to land, as statusOnHit.
	local resistOnHit: { [number]: boolean } = {}
	-- The equipped pet on the screen, and its skill's scene.
	local pet: PetView.PetView? = nil
	local petModule: PetScene.Module? = nil
	-- The pet's skill from this batch of events, waiting for the batch to end (playPetSkill), and the
	-- step whose events are coming in now (routePetEvent).
	local petBatch: PetBatch? = nil
	local openStep: PetStep? = nil
	-- The gear abilities fired in this batch of events, each waiting for the batch to end
	-- (playAbilities), and the one whose events are coming in now (routeAbilityEvent).
	local abilityBatches: { AbilityBatch } = {}
	local openAbility: AbilityBatch? = nil
	-- What the battle last said about each fighter (by id): its HP and how many times that changed,
	-- its energy, the pet's shield on it, and whether it's stunned. What the pet's skill holds back
	-- shows these when it lands, so it never puts something older over something newer.
	local latestHp: { [number]: number } = {}
	local hpChanges: { [number]: number } = {}
	local latestEnergy: { [number]: number } = {}
	local petShieldLeft: { [number]: number } = {}
	local stunned: { [number]: boolean } = {}
	-- Heroes whose pet shield soaked part of the hit on its way, and what it has left after it.
	local shieldOnHit: { [number]: number } = {}
	-- An attack a force bubble stopped whole that the pet's shield soaked too (the PetShield right
	-- after the Barrier): its landing runs `extra` as well, or runs it at once if it has landed.
	local lastSoak: { id: number, source: number, landed: boolean, extra: { () -> () } }? = nil

	local playMenu: PlayMenu.PlayMenu? = nil
	local heroesMenu: HeroesMenu.HeroesMenu? = nil
	local summonMenu: SummonMenu.SummonMenu? = nil
	local petsMenu: PetsMenu.PetsMenu? = nil
	local bagMenu: BagMenu.BagMenu? = nil
	-- Only built for players admin mode allows (the server's "Allowed"), with its TEST LAB bar.
	local adminPanel: AdminPanel.AdminPanel? = nil
	local testLab: TestLab.TestLab? = nil
	local storyMenu: StoryMenu.StoryMenu? = nil
	local bossRushMenu: BossRushMenu.BossRushMenu? = nil
	local originBossMenu: OriginBossMenu.OriginBossMenu? = nil
	local worldMenu: WorldBossMenu.Menu? = nil
	local raids: RaidsMenu.Menu? = nil
	-- The MORE menu (rewards, codes, settings), from the left rail's MORE tile.
	local moreMenu: MoreMenu.MoreMenu? = nil
	local loyalty: LoyaltyReward.Controller? = nil
	-- The SHOP (docs/MONETIZATION.md), from the left rail's SHOP tile and the currency panel's +.
	local shopMenu: ShopMenu.ShopMenu? = nil
	-- ROUTINES with the HERO PASS (docs/ROUTINES.md), from its button on the right and the pass's card in the SHOP.
	local routines: { menu: RoutinesMenu.RoutinesMenu, button: RoutinesButton.Button }? = nil
	-- Whether the last stage asked for was a Boss Rush run (a StageRefused goes to its menu).
	local rushAsked = false
	local rushDecision = RushDecision.create(menuLayer, battleRequest, function()
		return paused
	end)
	local hud: BattleHud.Hud
	-- The squares above the hero cards for their gear's abilities; a tap asks the battle to fire one.
	local abilitySquares = AbilitySquares.new(function(fighterId: number, slot: string)
		if not paused then
			battleRequest:FireServer("Ability", fighterId, slot)
		end
	end)
	-- The story stage being fought (from the snapshot), nil in Infinite, and whether it has ended
	-- (StageOver): it then stands still until the player picks what's next on its result.
	local stage: BattleTypes.StageView? = nil
	local stageDone = false
	-- Counts loads, so a result waiting to show (RESULT_DELAY) is dropped if another battle loads.
	local loadCount = 0
	-- Story's AUTO runs here, and World Boss's in its menu; the server is told of both (ModeAutos). Raid
	-- repeat is owned by the server.
	local storyAuto: "Off" | "Next" | "Repeat" = "Off"
	local guestRaid = false
	local raidAuto = false
	-- A party raid is being fought (not just its lobby): a REVIVE there is anyone's to pay for,
	-- and the battle can't be paused.
	local partyFight = false
	-- Who paid for the party's last REVIVE, for its banner (RevivePaid comes just before it).
	local revivedBy: string? = nil
	-- Preserve the exact squad for direct manual retries.
	local lastOrigin: { boss: string, tier: string, squad: { string } }? = nil
	local refreshModeBar: () -> ()
	local modeLeave: () -> ()
	local modeAutoToggle: () -> ()

	-- The boss track plays while a boss's bar shows, and through a whole Boss Rush run (its breaks
	-- between bosses too) until the run ends (SoundPlayer.setBossFight).
	local function syncBossMusic()
		local current = stage
		local rushing = current ~= nil and current.rush ~= nil and not stageDone
		SoundPlayer.setBossFight(rushing or hud.bossId ~= nil)
	end

	-- Closes MORE, the SHOP, ROUTINES, NEW YEAR and PLAYTIME STREAK (every other menu calls this as it opens).
	local function closeMore()
		PlaytimeMenu.close()
		NewYearMenu.close()
		if loyalty then
			loyalty.close()
		end
		if moreMenu and MoreMenu.isOpen(moreMenu) then
			MoreMenu.close(moreMenu)
		end
		if shopMenu and ShopMenu.isOpen(shopMenu) then
			ShopMenu.close(shopMenu)
		end
		if routines then
			routines.menu.close()
		end
	end
	local function closeAdmin()
		if adminPanel and AdminPanel.isOpen(adminPanel) then
			AdminPanel.close(adminPanel)
		end
	end
	local function closeBag()
		if bagMenu and BagMenu.isOpen(bagMenu) then
			BagMenu.close(bagMenu)
		end
	end
	-- Closes the story menu, and the other modes' menus too.
	local function closeStory()
		ArenaMenu.close()
		GuildMenu.close()
		if raids then
			raids.close()
		end
		if worldMenu then
			worldMenu.close()
		end
		if storyMenu and StoryMenu.isOpen(storyMenu) then
			StoryMenu.close(storyMenu)
		end
		if bossRushMenu and BossRushMenu.isOpen(bossRushMenu) then
			BossRushMenu.close(bossRushMenu)
		end
		if originBossMenu and OriginBossMenu.isOpen(originBossMenu) then
			OriginBossMenu.close(originBossMenu)
		end
	end
	-- Opens the SHOP on `tab` (the last one shown if nil), closing the other menus. With `toggle`
	-- (the SHOP tile) a second tap closes it. With `offer` it opens at that pass's card.
	local function openShop(tab: string?, toggle: boolean, offer: string?)
		if shopMenu == nil then
			return
		end
		if ShopMenu.isOpen(shopMenu) then
			if toggle then
				ShopMenu.close(shopMenu)
			elseif offer then
				ShopMenu.offer(shopMenu, offer)
			end
			return
		end
		closeAdmin()
		closeStory()
		closeBag()
		closeMore()
		if playMenu and PlayMenu.isOpen(playMenu) then
			PlayMenu.close(playMenu)
		end
		if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
			HeroesMenu.close(heroesMenu)
		end
		if petsMenu and PetsMenu.isOpen(petsMenu) then
			PetsMenu.close(petsMenu)
		end
		if summonMenu and SummonMenu.isOpen(summonMenu) then
			SummonMenu.close(summonMenu)
		end
		if offer then
			ShopMenu.offer(shopMenu, offer)
		else
			ShopMenu.open(shopMenu, tab)
		end
		BattleHud.setActiveTab(hud, "Shop")
	end
	-- A locked button (3X, SKIP, EQUIP BEST...) points at its pass: the shop opens on it the first
	-- time each session, a hint over the battle says which pass after that.
	local offered: { [string]: boolean } = {}
	local function offerPass(passId: string, hint: string)
		if shopMenu == nil then
			return
		end
		if ShopMenu.useSealed(shopMenu, passId) then
			return
		end
		if offered[passId] then
			ShopMenu.hint(shopMenu, hint)
			return
		end
		offered[passId] = true
		openShop("Passes", false, passId)
	end
	-- The REVIVE offer when the whole team falls (docs/MONETIZATION.md). Short on gems, GET GEMS
	-- holds a solo battle (and with it the offer's clock) while the player shops; paying resumes it.
	local revivePrompt = RevivePrompt.create(menuLayer, revealLayer, {
		revive = function()
			if paused then
				battleRequest:FireServer("SetPaused", false)
			end
			battleRequest:FireServer("Revive")
		end,
		giveUp = function()
			battleRequest:FireServer("GiveUp")
			-- Held for GET GEMS: the defeat plays out now rather than on a later resume.
			if paused then
				battleRequest:FireServer("SetPaused", false)
			end
		end,
		getGems = function(cost: number)
			if not partyFight and not paused then
				battleRequest:FireServer("SetPaused", true)
			end
			openShop("Infinity", false)
			if shopMenu then
				ShopMenu.hint(shopMenu, `A REVIVE NEEDS {cost} INFINITY GEMS`)
			end
		end,
		isPaused = function()
			return paused
		end,
	})

	-- The player's data as the server last sent it (nil until it has).
	local latestView: any = nil
	-- The secret boss of Infinite (docs/BOSS_FIGHTS.md): his pop-up and his result.
	local secretBoss = SecretBossScreens.create(menuLayer, {
		covered = function()
			return RevivePrompt.covered(revivePrompt)
		end,
		paused = function()
			return paused
		end,
		owner = function()
			return latestView
		end,
		send = function(action: string, value: any?, extra: any?)
			battleRequest:FireServer(action, value, extra)
		end,
	})

	-- Whether AUTO goes on behind an open menu with the last fight's result kept off the screen (Story, the raids
	-- and World Boss; owner, 2026-12-28).
	local function resultWaits(): boolean
		return (storyMenu ~= nil and StoryMenu.resultHeld(storyMenu))
			or (raids ~= nil and raids.waits())
			or (worldMenu ~= nil and worldMenu.waits())
	end

	SoundPlayer.preload()

	-- MORE, or with `page` the gear's SETTINGS in the same window: opens it, or closes it if it's open.
	local function toggleMore(page: MoreMenu.Page?)
		PlaytimeMenu.close()
		if loyalty then
			loyalty.close()
		end
		closeAdmin()
		closeStory()
		closeBag()
		if playMenu and PlayMenu.isOpen(playMenu) then
			PlayMenu.close(playMenu)
		end
		if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
			HeroesMenu.close(heroesMenu)
		end
		if petsMenu and PetsMenu.isOpen(petsMenu) then
			PetsMenu.close(petsMenu)
		end
		if summonMenu and SummonMenu.isOpen(summonMenu) then
			SummonMenu.close(summonMenu)
		end
		if shopMenu and ShopMenu.isOpen(shopMenu) then
			ShopMenu.close(shopMenu)
		end
		if routines then
			routines.menu.close()
		end
		NewYearMenu.close()
		local menu = moreMenu
		if menu == nil then
			return
		end
		if MoreMenu.isOpen(menu) and (menu.page == "Settings") == (page == "Settings") then
			MoreMenu.close(menu)
		else
			MoreMenu.open(menu, page)
			BattleHud.setActiveTab(hud, if page == "Settings" then "Play" else "More")
		end
	end
	hud = BattleHud.create(hudLayer, {
		onModeLeave = function()
			modeLeave()
		end,
		onModeAuto = function()
			modeAutoToggle()
		end,
		onUltimate = function(fighterId: number)
			if not paused then
				battleRequest:FireServer("Ultimate", fighterId)
			end
		end,
		onAuto = function()
			battleRequest:FireServer("SetAuto", not auto)
		end,
		onSpeed = function()
			local index = table.find(BattleConfig.SPEEDS, speed) or 0
			battleRequest:FireServer("SetSpeed", BattleConfig.SPEEDS[index % #BattleConfig.SPEEDS + 1])
		end,
		onPause = function()
			if hud.party and raids then
				raids.open()
				return
			end
			battleRequest:FireServer("SetPaused", not paused)
		end,
		onPlay = function()
			if stage and stage.rush and not stageDone then
				rushDecision.abandon()
				return
			end
			if hud.party and raids then
				raids.open()
				return
			end
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if playMenu then
				if PlayMenu.isOpen(playMenu) then
					PlayMenu.close(playMenu)
				else
					PlayMenu.open(playMenu)
				end
			end
			BattleHud.setActiveTab(hud, "Play")
		end,
		onHeroes = function()
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if heroesMenu then
				if HeroesMenu.isOpen(heroesMenu) then
					HeroesMenu.close(heroesMenu)
					BattleHud.setActiveTab(hud, "Play")
				else
					HeroesMenu.open(heroesMenu)
					BattleHud.setActiveTab(hud, "Heroes")
				end
			end
		end,
		onPets = function()
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if petsMenu then
				if PetsMenu.isOpen(petsMenu) then
					PetsMenu.close(petsMenu)
					BattleHud.setActiveTab(hud, "Play")
				else
					PetsMenu.open(petsMenu)
					BattleHud.setActiveTab(hud, "Pets")
				end
			end
		end,
		onBag = function()
			closeAdmin()
			closeMore()
			closeStory()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if bagMenu then
				if BagMenu.isOpen(bagMenu) then
					BagMenu.close(bagMenu)
				else
					BagMenu.open(bagMenu)
					BattleHud.setActiveTab(hud, "Bag")
				end
			end
		end,
		onMore = function()
			toggleMore()
		end,
		onShop = function()
			openShop(nil, true)
		end,
		onSummon = function()
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu then
				if SummonMenu.isOpen(summonMenu) then
					SummonMenu.close(summonMenu)
					BattleHud.setActiveTab(hud, "Play")
				else
					SummonMenu.open(summonMenu)
					BattleHud.setActiveTab(hud, "Summon")
				end
			end
		end,
		onAdmin = function()
			local panel = adminPanel
			if panel == nil then
				return
			end
			if AdminPanel.isOpen(panel) then
				AdminPanel.close(panel)
				return
			end
			closeBag()
			closeStory()
			closeMore()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			AdminPanel.open(panel)
		end,
	})

	local playerHud = PlayerHud.create(hudLayer, hud.modeBar, menuLayer, {
		buy = function(passId: string)
			if shopMenu then
				ShopMenu.buyPass(shopMenu, passId)
			end
		end,
		price = function(passId: string): number
			return if shopMenu then ShopMenu.passPrice(shopMenu, passId) else ShopConfig.PASSES[passId].price
		end,
	})
	-- PLAYERS and STATS, under the gems: one drop-down open at a time.
	local playersList: PlayersList.PlayersList? = nil
	local battleStats: BattleStats.BattleStats? = nil
	playersList = PlayersList.create(hudLayer, menuLayer, function()
		if battleStats then
			BattleStats.close(battleStats)
		end
	end)
	battleStats = BattleStats.create(hudLayer, function(): (number, boolean)
		return speed, paused
	end, function()
		if playersList then
			PlayersList.close(playersList)
		end
	end)
	local function editTeam()
		if stageDone then
			battleRequest:FireServer("LeaveStage")
		end
		if battleStats then
			BattleStats.close(battleStats)
		end
		if heroesMenu then
			HeroesMenu.open(heroesMenu)
			BattleHud.setActiveTab(hud, "Heroes")
		end
	end
	local function manageBag(tab: "Gear" | "Misc")
		if stageDone then
			battleRequest:FireServer("LeaveStage")
		end
		if bagMenu then
			BagMenu.open(bagMenu, tab)
			BattleHud.setActiveTab(hud, "Bag")
		end
	end
	local summary = InfiniteSummary.create(menuLayer, battleStats.panel.body, editTeam)
	loyalty = LoyaltyReward.create(hudLayer, menuLayer, revealLayer, function()
		closeMore()
		closeAdmin()
		closeStory()
		closeBag()
		if playersList then
			PlayersList.close(playersList)
		end
		if battleStats then
			BattleStats.close(battleStats)
		end
	end)
	moreMenu = MoreMenu.create(menuLayer, {
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
	})
	shopMenu = ShopMenu.create(menuLayer, {
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
		-- Paid random items restricted or not: the recruit menu's INFINITY tier follows.
		onState = function(restricted: boolean)
			if summonMenu then
				SummonMenu.setRestricted(summonMenu, restricted)
			end
			NewYearMenu.setRestricted(restricted)
		end,
		onHero = function(heroId: string)
			if summonMenu then
				SummonMenu.showBought(summonMenu, heroId)
			end
		end,
		onRefused = function(why: string)
			NewYearMenu.refused(why)
			if raids then
				raids.event("ShopRefused", why)
			end
		end,
		onHeroPass = function()
			closeMore()
			if routines then
				routines.menu.open(true)
				BattleHud.setActiveTab(hud, "Shop")
			end
		end,
		onGuildPass = function()
			closeMore()
			GuildMenu.openPass()
			BattleHud.setActiveTab(hud, "Shop")
		end,
		-- (Not a local function: this one is at Luau's limit of 200.)
		onBag = function(itemId: string)
			if bagMenu == nil then
				return
			end
			closeAdmin()
			closeStory()
			closeMore()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			BagMenu.open(bagMenu, nil, itemId)
			BattleHud.setActiveTab(hud, "Bag")
		end,
		onPassUsed = function(passId: string?, why: string?)
			if bagMenu then
				BagMenu.passAnswered(bagMenu, passId, why)
			end
		end,
		layers = { menuLayer, revealLayer },
	})
	do
		local menu = RoutinesMenu.create(menuLayer, {
			onClose = function()
				BattleHud.setActiveTab(hud, "Play")
			end,
			onBack = function()
				openShop("Passes", false)
			end,
			onQuests = function()
				toggleMore("Rewards")
				if moreMenu then
					MoreMenu.showQuests(moreMenu)
				end
			end,
			-- GO: the step's mode, as its own button opens it. A run or a party that's on has to end first.
			onGo = function(place: RoutinesConfig.Place)
				BattleHud.setActiveTab(hud, "Play")
				local current = if stageDone then nil else stage
				if current and current.rush then
					if place ~= "Rush" then
						rushDecision.abandon()
					end
				elseif raids and (hud.party or place == "Raids") then
					raids.open()
				elseif place == "Story" and storyMenu then
					if current then
						StoryMenu.openActs(storyMenu, current.key, StoryRules.readDifficulty(current.difficulty))
					else
						StoryMenu.openActs(storyMenu)
					end
				elseif place == "Origin" and originBossMenu then
					OriginBossMenu.open(originBossMenu)
				elseif place == "Rush" and bossRushMenu then
					BossRushMenu.open(bossRushMenu)
				elseif place == "Arena" then
					ArenaMenu.open()
				elseif place == "Recruit" and summonMenu then
					SummonMenu.open(summonMenu)
					BattleHud.setActiveTab(hud, "Summon")
				elseif place == "Hatch" and petsMenu then
					PetsMenu.openHatchery(petsMenu)
					BattleHud.setActiveTab(hud, "Pets")
				elseif place == "Infinite" and stage then
					battleRequest:FireServer("LeaveStage")
				elseif place == "Guild" then
					if latestView and latestView.guild.id ~= "" then
						GuildMenu.openWar()
					else
						GuildMenu.open()
					end
					BattleHud.setActiveTab(hud, "More")
				elseif place == "World" and worldMenu then
					worldMenu.open()
				end
			end,
		})
		local button = RoutinesButton.create(hudLayer, { menuLayer, revealLayer }, function()
			closeMore()
			closeAdmin()
			closeStory()
			closeBag()
			if playersList then
				PlayersList.close(playersList)
			end
			if battleStats then
				BattleStats.close(battleStats)
			end
			menu.open()
		end)
		routines = { menu = menu, button = button }
	end
	NewYearMenu.create({ hud = hudLayer, menu = menuLayer, reveal = revealLayer }, {
		onOpen = function()
			closeMore()
			closeAdmin()
			closeStory()
			closeBag()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if playersList then
				PlayersList.close(playersList)
			end
			if battleStats then
				BattleStats.close(battleStats)
			end
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
		showHero = function(result, onDone): boolean
			return summonMenu ~= nil and SummonMenu.showWon(summonMenu, result, "LUCKY FIREWORK!", onDone)
		end,
		onButton = function(shown: boolean)
			if loyalty then
				loyalty.setBeside(shown)
			end
		end,
	})
	LimitedButton.create(hudLayer, function(bossId: string)
		if raids then
			raids.open(bossId)
		end
	end, function(shown: boolean)
		if loyalty then
			loyalty.setLowered(shown)
		end
		if routines then
			routines.button.setLowered(shown)
		end
		NewYearMenu.setLowered(shown)
	end)
	playerHud.plusButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		openShop("Infinity", false)
	end)
	playerHud.settingsButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		toggleMore("Settings")
	end)
	playerHud.infinityButton.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		openShop("Infinity", false)
	end)
	playMenu = PlayMenu.create(menuLayer, {
		onReturnToBattle = function()
			BattleHud.setActiveTab(hud, "Play")
			if paused then
				battleRequest:FireServer("SetPaused", false)
			end
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
		onStory = function()
			local menu = storyMenu
			if menu == nil then
				return
			end
			-- The acts' covers, on the act of the stage being fought if there is one.
			local current = stage
			if current and not stageDone then
				StoryMenu.openActs(menu, current.key, StoryRules.readDifficulty(current.difficulty))
			else
				StoryMenu.openActs(menu)
			end
		end,
		onInfinite = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("LeaveStage")
		end,
		onBossRush = function()
			if bossRushMenu then
				BossRushMenu.open(bossRushMenu)
			end
		end,
		onWorldBoss = function()
			if worldMenu then
				worldMenu.open()
			end
		end,
		onRaids = function()
			if raids then
				raids.open()
			end
		end,
		onOriginBoss = function()
			if originBossMenu then
				OriginBossMenu.open(originBossMenu)
			end
		end,
		onArena = ArenaMenu.open,
	})
	ArenaMenu.create(menuLayer, {
		onStart = function()
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if playersList then
				PlayersList.close(playersList)
			end
			BattleHud.setActiveTab(hud, "Play")
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
		onBack = function()
			if playMenu then
				PlayMenu.open(playMenu)
			end
		end,
		onOffer = function(passId: string)
			offerPass(passId, "BEST NEEDS THE AUTO EQUIP BEST PASS")
		end,
	})
	GuildMenu.create(menuLayer, {
		onStart = function()
			closeAdmin()
			closeMore()
			closeStory()
			closeBag()
			BattleHud.setActiveTab(hud, "Play")
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
		restricted = function()
			return shopMenu == nil or ShopMenu.restricted(shopMenu)
		end,
		onVip = function()
			openShop("Passes", false, "VIP")
		end,
		onShop = function()
			openShop("Passes", false)
		end,
	})
	raids = RaidsMenu.create(menuLayer, {
		refill = function()
			if shopMenu then
				ShopMenu.buyRefill(shopMenu)
			end
		end,
		buyTokens = function(packId: string)
			if shopMenu then
				ShopMenu.buyTokens(shopMenu, packId)
			end
		end,
		tokenPrice = function(pack)
			return if shopMenu then ShopMenu.tokenPrice(shopMenu, pack) else pack.price
		end,
		skinPrice = function()
			return if shopMenu then ShopMenu.skinPrice(shopMenu, "EmperorGod") else nil
		end,
		refillPrice = function()
			return if shopMenu then ShopMenu.refillPrice(shopMenu) else 0
		end,
		refillBlocked = function()
			return shopMenu == nil or ShopMenu.restricted(shopMenu)
		end,
		covered = function()
			return RevivePrompt.covered(revivePrompt)
		end,
		bag = function()
			manageBag("Gear")
		end,
		party = function(verb, a, b)
			battleRequest:FireServer("RaidParty", verb, a, b)
		end,
		focus = function()
			closeAdmin()
			closeBag()
			closeMore()
			ArenaMenu.close()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if storyMenu and StoryMenu.isOpen(storyMenu) then
				StoryMenu.close(storyMenu)
			end
			if bossRushMenu and BossRushMenu.isOpen(bossRushMenu) then
				BossRushMenu.close(bossRushMenu)
			end
			if originBossMenu and OriginBossMenu.isOpen(originBossMenu) then
				OriginBossMenu.close(originBossMenu)
			end
			if worldMenu then
				worldMenu.close()
			end
			if playersList then
				PlayersList.close(playersList)
			end
			BattleHud.setActiveTab(hud, "Play")
		end,
		fight = function(id, tier)
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("StartRaid", id, tier)
		end,
		auto = function(on)
			battleRequest:FireServer("SetAutoRaid", on)
		end,
		back = function()
			if playMenu then
				PlayMenu.open(playMenu)
			end
		end,
		leave = function()
			battleRequest:FireServer("LeaveStage")
		end,
	})
	worldMenu = WorldBossMenu.create(menuLayer, {
		bags = function()
			manageBag("Misc")
		end,
		watch = function(on, window)
			worldBossRemote:FireServer("Watch", on, window)
		end,
		fight = function(window)
			if not resultWaits() then
				BattleHud.setActiveTab(hud, "Play")
			end
			battleRequest:FireServer("StartWorldBoss", window)
		end,
		back = function()
			if playMenu then
				PlayMenu.open(playMenu)
			end
		end,
		leave = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("LeaveStage")
		end,
	})
	originBossMenu = OriginBossMenu.create(menuLayer, {
		onRetry = function(id, tier)
			local previous = lastOrigin
			if not previous or previous.boss ~= id or previous.tier ~= tier then
				return false
			end
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("StartOriginBoss", id, tier, previous.squad)
			return true
		end,
		-- FIGHT: the server starts the fight (or says why not: OriginBossRefused) and sends its snapshot.
		onFight = function(bossId: string, tier: string, squad: { string })
			lastOrigin = { boss = bossId, tier = tier, squad = table.clone(squad) }
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("StartOriginBoss", bossId, tier, squad)
		end,
		-- Closing it after an Origin Boss fight ended goes back to the Infinite run.
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
			local current = stage
			if current and current.originBoss and stageDone then
				battleRequest:FireServer("LeaveStage")
			end
		end,
		onBack = function()
			if stage and stage.originBoss and stageDone then
				battleRequest:FireServer("LeaveStage")
			end
			if playMenu then
				PlayMenu.open(playMenu)
			else
				BattleHud.setActiveTab(hud, "Play")
			end
		end,
		-- The result's LEAVE: back to the Infinite run.
		onLeave = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("LeaveStage")
		end,
	})
	bossRushMenu = BossRushMenu.create(menuLayer, {
		onEdit = editTeam,
		-- START RUSH: the server starts the run (or says why not: StageRefused) and sends its
		-- snapshot. With a run on, it just goes back to it.
		onStart = function()
			BattleHud.setActiveTab(hud, "Play")
			local current = stage
			if current and current.rush and not stageDone then
				if paused then
					battleRequest:FireServer("SetPaused", false)
				end
				return
			end
			rushAsked = true
			battleRequest:FireServer("StartBossRush")
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
			if stage and stage.rush and stageDone then
				battleRequest:FireServer("LeaveStage")
			end
		end,
		onBack = function()
			if stage and stage.rush and stageDone then
				battleRequest:FireServer("LeaveStage")
			end
			if playMenu then
				PlayMenu.open(playMenu)
			else
				BattleHud.setActiveTab(hud, "Play")
			end
		end,
		-- The result's LEAVE: back to the Infinite run.
		onLeave = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("LeaveStage")
		end,
		-- CRAFT on a boss's Divine piece: the server answers BossRushCrafted or BossRushCraftRefused.
		onCraft = function(number: number)
			battleRequest:FireServer("CraftDivine", number)
		end,
	})
	storyMenu = StoryMenu.create(menuLayer, {
		onAuto = function(mode)
			storyAuto = mode
			refreshModeBar()
		end,
		onEdit = editTeam,
		onBag = function()
			manageBag("Gear")
		end,
		-- The server starts the stage (or says why not: StageRefused) and sends its snapshot.
		onFight = function(key: string, difficulty: StoryConfig.Difficulty)
			-- AUTO's next stage can start behind a menu, whose tab stays lit.
			if not RevivePrompt.covered(revivePrompt) then
				BattleHud.setActiveTab(hud, "Play")
			end
			rushAsked = false
			battleRequest:FireServer("StartStage", key, difficulty)
		end,
		-- SKIP or BEAT: the server wins the stage at once (StageResult) or says why not (StageRefused).
		onInstant = function(key: string, difficulty: StoryConfig.Difficulty, how: string)
			rushAsked = false
			battleRequest:FireServer("InstantStage", key, difficulty, how)
		end,
		onShop = function(passId: string?, hint: string)
			if passId then
				offerPass(passId, hint)
			else
				openShop("Infinity", false)
				if shopMenu then
					ShopMenu.hint(shopMenu, hint)
				end
			end
		end,
		-- Closing the map after a stage ended goes back to the Infinite run; closing it mid-stage, or while
		-- AUTO goes on behind it, goes back to the stage.
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
			if stage and stageDone and not resultWaits() then
				battleRequest:FireServer("LeaveStage")
			end
		end,
		onBack = function()
			if stage and stageDone and not resultWaits() then
				battleRequest:FireServer("LeaveStage")
			end
			if playMenu then
				PlayMenu.open(playMenu)
			else
				BattleHud.setActiveTab(hud, "Play")
			end
		end,
		onInfinite = function()
			if not RevivePrompt.covered(revivePrompt) then
				BattleHud.setActiveTab(hud, "Play")
			end
			battleRequest:FireServer("LeaveStage")
		end,
	})

	-- The LEAVE row for the mode being fought (hidden in Infinite).
	refreshModeBar = function()
		local current = stage
		local function onOff(name: string, on: boolean): string
			return `{name}: {if on then "ON" else "OFF"}`
		end
		hud.modeAuto.root.Interactable = not (current and current.raidBoss and guestRaid)
		hud.modeAuto.root.Selectable = hud.modeAuto.root.Interactable
		if current == nil or stageDone then
			BattleHud.setModeBar(hud, nil)
		elseif current.raidBoss == SECRET_BOSS then
			BattleHud.setModeBar(hud, { leave = "LEAVE FIGHT", hasLeaveDialog = true })
		elseif current.raidBoss then
			BattleHud.setModeBar(hud, {
				hasLeaveDialog = hud.party,
				leave = if hud.party then "LEAVE PARTY" else "LEAVE RAID",
				auto = onOff(if guestRaid then "HOST REPEAT" else "AUTO RAID", raidAuto),
				autoOn = raidAuto,
			})
		elseif current.originBoss or GuildBoss.is(current.worldBoss) then
			BattleHud.setModeBar(hud, { leave = "LEAVE FIGHT" })
		elseif current.worldBoss then
			local on = worldMenu ~= nil and worldMenu.autoOn()
			BattleHud.setModeBar(hud, { leave = "LEAVE BOSS", auto = onOff("AUTO", on), autoOn = on })
		elseif current.rush then
			-- The run goes on between bosses by itself (CASH OUT stops it), so only LEAVE.
			BattleHud.setModeBar(hud, { leave = "LEAVE RUSH", hasLeaveDialog = true })
		else
			BattleHud.setModeBar(hud, {
				leave = "LEAVE STAGE",
				auto = if storyAuto == "Next"
					then "AUTO: NEXT"
					elseif storyAuto == "Repeat" then "AUTO: REPEAT"
					else "AUTO: OFF",
				autoOn = storyAuto ~= "Off",
			})
		end
	end

	-- LEAVE: back to the Infinite run (a result's own countdown stops as the new battle loads).
	modeLeave = function()
		if stage == nil then
			return
		end
		if stage.raidBoss and hud.party and raids then
			raids.confirmExit()
			return
		end
		if stage.rush and not stageDone then
			rushDecision.abandon()
			return
		end
		if stage.raidBoss == SECRET_BOSS and not stageDone then
			secretBoss.leave()
			return
		end
		if worldMenu then
			worldMenu.setAuto(false)
		end
		BattleHud.setActiveTab(hud, "Play")
		battleRequest:FireServer("LeaveStage")
	end

	modeAutoToggle = function()
		local current = stage
		if current == nil or current.rush then
			return
		elseif current.raidBoss then
			if guestRaid then
				return
			end
			-- The server keeps it and answers "AutoRaid", which redraws the row.
			battleRequest:FireServer("SetAutoRaid", not raidAuto)
			return
		elseif current.originBoss or GuildBoss.is(current.worldBoss) then
			return
		elseif current.worldBoss then
			if worldMenu then
				worldMenu.setAuto(not worldMenu.autoOn())
				if worldMenu.autoOn() then
					BattleHud.modeHint(hud, "AUTO: THE NEXT FIGHT STARTS BY ITSELF WHILE THE BOSS IS UP")
				end
			end
		else
			storyAuto = if storyAuto == "Off" then "Next" elseif storyAuto == "Next" then "Repeat" else "Off"
			if storyAuto == "Next" then
				BattleHud.modeHint(hud, "AUTO NEXT • STOPS AT THE END OF THE ROUTE")
			elseif storyAuto == "Repeat" then
				BattleHud.modeHint(hud, "AUTO REPEAT: THIS STAGE PLAYS AGAIN AND AGAIN")
			end
		end
		refreshModeBar()
	end
	heroesMenu = HeroesMenu.create(hudLayer, menuLayer, {
		onUseScroll = function(heroId: string, kind: string, count: number)
			playerData:FireServer("UseScroll", heroId, kind, count)
		end,
		onAscend = function(heroId: string)
			playerData:FireServer("Ascend", heroId)
		end,
		onWearSkin = function(heroId: string, skinId: string)
			playerData:FireServer("WearSkin", heroId, skinId)
		end,
		onGetSkin = function(skinId: string)
			if NewYearMenu.sells(skinId) then
				NewYearMenu.open(skinId)
				return
			end
			openShop("Skins", false)
			if shopMenu then
				ShopMenu.showSkin(shopMenu, skinId)
			end
		end,
		-- The saved teams and the one that fights; the server restarts the wave if the team, its
		-- levels, its gear or its emblems changed (TeamChanged).
		onClose = function(teams: { { string } }, active: number)
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("SetTeams", teams, active)
		end,
		onGearEquip = function(id: number, heroId: string)
			gearRemote:FireServer("Equip", id, heroId)
		end,
		onGearUnequip = function(id: number)
			gearRemote:FireServer("Unequip", id)
		end,
		onGearSell = function(ids: { number })
			gearRemote:FireServer("Sell", ids)
		end,
		onGearLock = function(id: number, locked: boolean)
			gearRemote:FireServer("Lock", id, locked)
		end,
		onEquipBest = function(team: { string })
			gearRemote:FireServer("EquipBest", team)
		end,
		onOffer = function(passId: string)
			offerPass(passId, "THAT NEEDS A GAMEPASS: SEE THE SHOP")
		end,
		onBagHeroes = function()
			if bagMenu then
				BagMenu.open(bagMenu, "Heroes")
				BattleHud.setActiveTab(hud, "Bag")
			end
		end,
		onEmblemRoll = function(heroId: string, target: string?)
			emblemsRemote:FireServer("Roll", heroId, target)
		end,
		onEmblemInstant = function(heroId: string, count: number, target: string?)
			emblemsRemote:FireServer("Instant", heroId, count, target)
		end,
		onSetBondHero = function(heroId: string)
			playerData:FireServer("SetBondHero", heroId)
		end,
		-- The GEAR screen (ForgeService). A level or grade change on a team hero's gear restarts the
		-- wave when the menu closes (SetTeam).
		onForge = {
			onPowerUp = function(id: number)
				forgeRemote:FireServer("PowerUp", id)
			end,
			onReforge = function(id: number)
				forgeRemote:FireServer("Reforge", id)
			end,
			onAutoReforge = function(id: number)
				forgeRemote:FireServer("AutoReforge", id)
			end,
			onChoose = function(takeNew: boolean)
				forgeRemote:FireServer("Choose", if takeNew then "New" else "Old")
			end,
			onCraft = function(gearId: string)
				forgeRemote:FireServer("Craft", gearId)
			end,
		},
	})
	emblemsRemote.OnClientEvent:Connect(function(kind: string, heroId: any, emblemId: any, kept: any, rolls: any)
		if heroesMenu then
			HeroesMenu.emblemAnswered(heroesMenu, kind, heroId, emblemId, kept, rolls)
		end
	end)
	gearRemote.OnClientEvent:Connect(function(kind: string, value: any, extra: any)
		if heroesMenu then
			HeroesMenu.gearAnswered(heroesMenu, kind, value, extra)
		end
		if bagMenu then
			BagMenu.gearAnswered(bagMenu, kind, value, extra)
		end
	end)
	forgeRemote.OnClientEvent:Connect(function(kind: string, first: any, second: any, third: any)
		-- AUTO SELL is in the BAG; the rest is the GEAR screen's.
		if kind == "AutoSellSet" or (kind == "Refused" and first == "AutoSell") then
			if bagMenu then
				BagMenu.autoSellAnswered(bagMenu)
			end
		elseif heroesMenu then
			HeroesMenu.forgeAnswered(heroesMenu, kind, first, second, third)
		end
	end)
	local mission = FirstMission.create(hud, battleRequest, hudLayer, {
		isCovered = function(): boolean
			return stage ~= nil or RevivePrompt.covered(revivePrompt)
		end,
		onExplore = function(choice: string)
			if choice == "Story" and storyMenu then
				-- The map, on the first stage still to win.
				StoryMenu.open(storyMenu)
			elseif choice == "Recruit" and summonMenu then
				SummonMenu.open(summonMenu)
				BattleHud.setActiveTab(hud, "Summon")
			end
		end,
	})
	local gotSnapshot = false
	-- The welcome still points to Recruit. Only legacy Pending saves run the old tips.
	local tutorial = Tutorial.create({
		cards = function(): { GuiObject }
			local cards: { GuiObject } = {}
			for _, card in hud.cards do
				table.insert(cards, card.root)
			end
			return cards
		end,
		auto = hud.autoButton.root,
		heroes = hud.heroesTile.root,
		play = hud.playTile.root,
		more = hud.moreTile.root,
		recruit = hud.summonCard.root,
		gems = playerHud.gemsPanel.root:FindFirstChild("GemIcon", true) :: GuiObject?,
	}, {
		isCovered = function(): boolean
			return RevivePrompt.covered(revivePrompt)
		end,
		turnOnAuto = function()
			if not auto then
				battleRequest:FireServer("SetAuto", true)
			end
		end,
		onFinish = function()
			playerData:FireServer("FinishTutorial")
		end,
	})
	local function checkOnboarding()
		if not latestView then
			return
		end
		-- The welcome and saved choice screens have no battle snapshot to wait for.
		local callback = onFirstScreen
		if
			callback
			and (
				gotSnapshot
				or latestView.freeRecruits
				or mission.awaitingChoice(latestView)
				or TeamSlots.count(latestView.team) == 0
			)
		then
			onFirstScreen = nil
			task.defer(callback, latestView)
		end
		mission.data(latestView, summonMenu ~= nil and summonMenu.recruiting)
		if gotSnapshot and latestView.tutorial == true then
			tutorial.run()
		end
	end
	summonMenu = SummonMenu.create(hudLayer, menuLayer, revealLayer, {
		holdAuto = IdleWatch.hold,
		onSummon = function(count: number, banner: string, pool: string, event: string?, lucky: boolean)
			summon:FireServer("Summon", count, banner, pool, event, lucky)
		end,
		onOffer = function(passId: string)
			offerPass(passId, "SKIP NEEDS THE SKIP RECRUIT ANIMATION PASS")
		end,
		onBuyPass = function(passId: string)
			if shopMenu then
				ShopMenu.buyPass(shopMenu, passId)
			end
		end,
		onGetInfinity = function(cost: number)
			openShop("Infinity", false)
			if shopMenu then
				ShopMenu.hint(shopMenu, `INFINITY RECRUIT NEEDS {SuperheroTheme.withCommas(cost)} INFINITY GEMS`)
			end
		end,
		onSkin = function(skinId: string)
			openShop("Event", false)
			if shopMenu then
				ShopMenu.showSkin(shopMenu, skinId)
			end
		end,
		onFreeRecruits = function()
			summon:FireServer("Free")
		end,
		onCinematicShown = function()
			summon:FireServer("Revealed")
		end,
		onWelcome = tutorial.pointAtRecruit,
		-- Summons may have given team heroes a grade: the server restarts the wave with them if so.
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("SetTeam", if latestView then latestView.team else {})
		end,
		onRecruited = checkOnboarding,
		onTeamGraded = function()
			battleRequest:FireServer("SetTeam", if latestView then latestView.team else {})
		end,
	})
	-- The shop may have heard the policy already (ShopMenu's onState).
	if shopMenu then
		SummonMenu.setRestricted(summonMenu, ShopMenu.restricted(shopMenu))
	end
	petsMenu = PetsMenu.create(menuLayer, revealLayer, {
		onHatch = function(count: number)
			petsRemote:FireServer("Hatch", count)
		end,
		-- The server starts the wave over with the newly equipped pet.
		onEquip = function(id: number)
			petsRemote:FireServer("Equip", id)
		end,
		onSell = function(ids: { number })
			petsRemote:FireServer("Sell", ids)
		end,
		onLock = function(id: number, locked: boolean)
			petsRemote:FireServer("Lock", id, locked)
		end,
		onAutoSell = function(keys: { string })
			petsRemote:FireServer("AutoSell", keys)
		end,
		onBuyPass = function(passId: string)
			if shopMenu then
				ShopMenu.buyPass(shopMenu, passId)
			end
		end,
		onFuse = function(targetId: number, fodderId: number)
			petsRemote:FireServer("Fuse", targetId, fodderId)
		end,
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
		end,
	})
	bagMenu = BagMenu.create(menuLayer, {
		-- Scrolls and gear may have changed team heroes: the server restarts the wave with them if so.
		onClose = function()
			BattleHud.setActiveTab(hud, "Play")
			battleRequest:FireServer("SetTeam", if latestView then latestView.team else {})
		end,
		-- An egg's OPEN: the BAG closes and PETS opens on the HATCHERY, where eggs hatch.
		onHatchery = function()
			closeBag()
			if petsMenu then
				PetsMenu.openHatchery(petsMenu)
				BattleHud.setActiveTab(hud, "Pets")
			end
		end,
		-- A Lucky Recruit's USE: RECRUIT opens, pointing at the INFINITY card that takes it.
		onRecruit = function()
			closeBag()
			if summonMenu then
				SummonMenu.open(summonMenu, true)
				BattleHud.setActiveTab(hud, "Summon")
			end
		end,
		onArena = function()
			closeBag()
			ArenaMenu.open()
			BattleHud.setActiveTab(hud, "Play")
		end,
		onGuildBoss = function()
			closeBag()
			GuildMenu.openWar()
			BattleHud.setActiveTab(hud, "More")
		end,
		onUseScroll = function(heroId: string, kind: string)
			playerData:FireServer("UseScroll", heroId, kind)
		end,
		onEquip = function(pieceId: number, heroId: string)
			gearRemote:FireServer("Equip", pieceId, heroId)
		end,
		-- An emblem token's hero: EMBLEMS opens on it, and its back arrow comes back to the BAG.
		onEmblems = function(heroId: string)
			local bag = bagMenu
			if bag == nil or heroesMenu == nil then
				return
			end
			BagMenu.hide(bag)
			HeroesMenu.openEmblemsFrom(heroesMenu, heroId, function()
				BagMenu.resume(bag)
				BattleHud.setActiveTab(hud, "Bag")
			end)
			BattleHud.setActiveTab(hud, "Heroes")
		end,
		-- Ore and the crafting materials: GEAR opens on REFORGE or on CRAFT (on the material's act
		-- and chapter), and its back arrow comes back to the BAG.
		onGear = function(tab: "Reforge" | "Craft", act: number?, chapter: number?)
			local bag = bagMenu
			if bag == nil or heroesMenu == nil then
				return
			end
			BagMenu.hide(bag)
			HeroesMenu.openGearFrom(heroesMenu, tab, act, chapter, function()
				BagMenu.resume(bag)
				BattleHud.setActiveTab(hud, "Bag")
			end)
			BattleHud.setActiveTab(hud, "Heroes")
		end,
		-- The GEAR tab's AUTO SELL boxes (ForgeService), answered by BagMenu.autoSellAnswered.
		onAutoSell = function(keys: { string })
			forgeRemote:FireServer("AutoSell", keys)
		end,
		-- AUTO SELL without its pass.
		onBuyPass = function(passId: string)
			if shopMenu then
				ShopMenu.buyPass(shopMenu, passId)
			end
		end,
		-- The GEAR tab's SELL on one piece or the ticked ones (GearService), answered by
		-- BagMenu.gearAnswered.
		onSell = function(ids: { number })
			gearRemote:FireServer("Sell", ids)
		end,
		onLock = function(pieceId: number, locked: boolean)
			gearRemote:FireServer("Lock", pieceId, locked)
		end,
		onOpenBag = function(bagId: string, all: boolean)
			-- A guild's bag has its own window.
			if not GuildMenu.openBag(bagId) then
				worldBossRemote:FireServer("Open", bagId, all)
			end
		end,
		-- Mythic tokens' CRAFT MYTHIC (SummonService), answered by BagMenu.craftAnswered.
		onCraft = function(heroId: string)
			summon:FireServer("Craft", heroId)
		end,
		onUseHeroItem = function(heroId: string, grade: number)
			summon:FireServer("UseHeroItem", heroId, grade)
		end,
		onUseSkinItem = function(skinId: string)
			summon:FireServer("UseSkinItem", skinId)
		end,
		onUsePass = function(passId: string)
			if shopMenu then
				ShopMenu.usePass(shopMenu, passId)
			end
		end,
		-- The BAG tile's red dot.
		onFresh = function(fresh: boolean)
			hud.bagTile.setNotify(fresh)
		end,
	}, revealLayer)
	local loot = LootReveal.create(revealLayer)
	-- Both World Boss notices sit on the HUD, under the menus: the DIED / ESCAPED alert doesn't cover them.
	local worldBanner = WorldBossBanner.create(hudLayer, hudLayer, {
		onPlay = function()
			if stage and stage.rush and not stageDone then
				rushDecision.abandon()
				return
			end
			closeAdmin()
			closeBag()
			closeMore()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if worldMenu then
				worldMenu.open()
			end
		end,
		onBag = function()
			closeAdmin()
			closeMore()
			closeStory()
			if playMenu and PlayMenu.isOpen(playMenu) then
				PlayMenu.close(playMenu)
			end
			if heroesMenu and HeroesMenu.isOpen(heroesMenu) then
				HeroesMenu.close(heroesMenu)
			end
			if petsMenu and PetsMenu.isOpen(petsMenu) then
				PetsMenu.close(petsMenu)
			end
			if summonMenu and SummonMenu.isOpen(summonMenu) then
				SummonMenu.close(summonMenu)
			end
			if bagMenu then
				BagMenu.open(bagMenu)
				BattleHud.setActiveTab(hud, "Bag")
			end
		end,
	})
	hud.bossPanel.root:GetPropertyChangedSignal("Visible"):Connect(function()
		worldBanner.setBossBarVisible(hud.bossPanel.root.Visible)
	end)
	worldBanner.setBossBarVisible(hud.bossPanel.root.Visible)
	worldBossRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "State" and worldMenu then
			worldMenu.state(value)
		elseif kind == "Banner" then
			worldBanner.update(value)
			if playMenu then
				PlayMenu.setWorldBoss(playMenu, value)
			end
		elseif kind == "Paid" then
			if worldMenu then
				worldMenu.paid(value)
			end
			loot.paid(value)
		elseif kind == "Opened" or kind == "OpenRefused" then
			if bagMenu then
				BagMenu.lootBagAnswered(bagMenu, kind, value)
			end
			if kind == "Opened" then
				loot.opened(value)
			end
		end
	end)
	worldBossRemote:FireServer("Banner")
	-- The team the battle was last loaded with, for the admin panel's hero buttons.
	local loadedHeroes: { FighterInfo } = {}
	adminRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if kind == "Allowed" then
			if value == true and adminPanel == nil then
				local lab = TestLab.create(menuLayer, {
					onCommand = function(command: string, commandValue: any?)
						adminRemote:FireServer("Lab", command, commandValue)
					end,
				})
				testLab = lab
				local panel = AdminPanel.create(menuLayer, {
					onCommand = function(action: string, commandValue: any?, target: any?)
						adminRemote:FireServer(action, commandValue, target)
					end,
					onClose = function()
						BattleHud.setActiveTab(hud, "Play")
					end,
					onTestLab = function()
						TestLab.open(lab)
					end,
				})
				AdminPanel.setTeam(panel, loadedHeroes)
				adminPanel = panel
			end
			BattleHud.showAdmin(hud, value == true)
			return
		end
		local panel = adminPanel
		if panel == nil then
			return
		end
		local lab = testLab
		if kind == "State" then
			AdminPanel.setState(panel, value)
			BattleHud.setAdminOn(hud, value.on == true)
			if summonMenu then
				SummonMenu.setAdmin(summonMenu, value.on == true)
			end
			-- The TEST LAB ended on the server (admin mode off, or a jump to a wave): its bar goes.
			if lab and value.lab ~= true and TestLab.isOpen(lab) then
				TestLab.close(lab)
			end
		elseif kind == "Done" or kind == "Refused" then
			AdminPanel.message(panel, tostring(value), kind == "Done")
			if lab and TestLab.isOpen(lab) then
				TestLab.message(lab, tostring(value), kind == "Done")
			end
		end
	end)
	petsRemote.OnClientEvent:Connect(function(kind: string, value: any, second: any, third: any)
		if petsMenu == nil then
			return
		end
		if kind == "Hatched" then
			PetsMenu.showHatched(petsMenu, value)
		elseif kind == "Equipped" then
			PetsMenu.equipped(petsMenu)
		elseif kind == "Fused" then
			PetsMenu.fused(petsMenu, value, second, third)
		elseif kind == "Sold" then
			PetsMenu.sold(petsMenu, value)
		elseif kind == "Locked" or kind == "LockRefused" then
			PetsMenu.lockAnswered(petsMenu, kind == "Locked", second == true)
		elseif kind == "AutoSellSet" or kind == "AutoSellRefused" then
			PetsMenu.autoSellAnswered(petsMenu)
		elseif kind == "Refused" then
			PetsMenu.refused(petsMenu)
		end
	end)
	summon.OnClientEvent:Connect(function(kind: string, results: any, heroId: string?, bossId: string?)
		if kind == "Announced" and heroId then
			PullChat.show(results, heroId, bossId)
			return
		end
		if kind == "HeroItemUsed" or kind == "HeroItemRefused" then
			if bagMenu then
				BagMenu.heroItemAnswered(bagMenu, kind, results)
			end
			return
		end
		if kind == "SkinItemUsed" or kind == "SkinItemRefused" then
			if bagMenu then
				BagMenu.skinItemAnswered(bagMenu, kind, results)
			end
			return
		end
		if kind == "Crafted" or kind == "CraftRefused" then
			if bagMenu then
				BagMenu.craftAnswered(bagMenu, kind, results)
			end
			return
		end
		if summonMenu == nil then
			return
		end
		if kind == "Results" then
			SummonMenu.showResults(summonMenu, results)
		elseif kind == "Refused" then
			SummonMenu.refused(summonMenu)
		end
	end)
	playerData.OnClientEvent:Connect(function(kind: string, view: any, rewards: any)
		if kind == "Data" then
			if latestView == nil then
				CommunityInvite.start(view, { menuLayer, revealLayer }, function()
					if moreMenu and not MoreMenu.isOpen(moreMenu) then
						toggleMore("Codes")
					end
				end)
			end
			if view.freeRecruits or view.firstMission then
				worldBanner.setSuppressed(true)
			elseif latestView and latestView.firstMission then
				-- Let the mission banner and gem flight finish before restoring the live event.
				task.delay(1.7, function()
					if not latestView.firstMission and not latestView.freeRecruits then
						worldBanner.setSuppressed(stage ~= nil and stage.worldBoss ~= nil)
					end
				end)
			end
			latestView = view
			task.defer(checkOnboarding)
			-- The team's next fight: its art loads ahead of the rest (a new player's team arrives
			-- with the free recruits' results, so it loads while they're revealed).
			AssetLoader.want(BattleArt.team(view), AssetLoader.NEXT_FIGHT)
			PlayerHud.show(playerHud, view, rewards)
			BattleHud.setPlayerData(hud, view)
			if loyalty and view.rewards then
				loyalty.setClaim(view.rewards.loyaltyHero)
			end
			if moreMenu then
				MoreMenu.setData(moreMenu, view)
				-- The MORE tile's red dot: something in MORE > REWARDS can be claimed.
				hud.moreTile.setNotify(
					view.auctionMail > 0
						or (view.rewards ~= nil and view.rewards.claimable > 0)
						or GuildMenu.waiting(view)
				)
			end
			RevivePrompt.setGems(revivePrompt, if typeof(view.infinityGems) == "number" then view.infinityGems else 0)
			if worldMenu then
				worldMenu.dropTimes(Passes.dropTimes(view), view.worldBoss.part)
				worldMenu.bagOre(Passes.ore(view, WorldBossConfig.BAG_ORE))
			end
			if shopMenu then
				ShopMenu.setData(shopMenu, view)
				-- The SHOP tile's red dot: VIP's daily gift, a VIP level's reward or a tier of the HERO PASS is waiting.
				hud.shopTile.setNotify(Passes.vipWaiting(view) or HeroPassRules.waiting(view.heroPass) > 0)
			end
			if routines then
				routines.menu.setData(view)
				routines.button.setData(view)
			end
			NewYearMenu.setData(view)
			if playMenu then
				PlayMenu.setData(playMenu, view)
			end
			if raids then
				raids.data(view)
			end
			ArenaMenu.setData(view)
			GuildMenu.setData(view)
			-- The LIMITED EVENT! button's red dot: a finished event quest is waiting.
			LimitedButton.setNotify(view.doom ~= nil and view.doom.claimable > 0)
			if storyMenu then
				StoryMenu.setData(storyMenu, view)
			end
			if bossRushMenu then
				BossRushMenu.setData(bossRushMenu, view)
			end
			if originBossMenu then
				OriginBossMenu.setData(originBossMenu, view)
			end
			if heroesMenu then
				HeroesMenu.setData(heroesMenu, view)
			end
			if summonMenu then
				SummonMenu.setData(summonMenu, view)
			end
			if petsMenu then
				PetsMenu.setData(petsMenu, view)
			end
			if bagMenu then
				BagMenu.setData(bagMenu, view)
			end
			if rewards then
				summary.credit(rewards)
			end
			if rewards and rewards.eggs > 0 then
				BattleHud.eggsDropped(hud, rewards.eggs, rewards.milestoneEggs)
			end
			if rewards and rewards.emblemTokens > 0 then
				BattleHud.emblemTokensDropped(hud, rewards.emblemTokens)
			end
		elseif kind == "Offline" then
			local counter = playerHud.gemsPanel.root:FindFirstChild("GemIcon", true) :: GuiObject?
			OfflineReward.show(menuLayer, counter, latestView, view :: number, rewards :: number)
		end
	end)

	local function tickTime(): number
		return 1 / (BattleConfig.TICK_RATE * speed)
	end

	-- How long a normal attack's hit stops the attacker and the target, in real seconds.
	local function hitStopTime(crit: boolean?): number
		return math.max((if crit then CRIT_STOP_TIME else HIT_STOP_TIME) / speed, MIN_HIT_STOP)
	end

	-- Real seconds between the battle's steps in the batch of events being handled (the server
	-- says, as an ultimate's animation plays at 1x whatever the speed): each Move glides over one.
	local stepTime = tickTime()

	local shake, zoomPunch = WorldCamera.create(world)

	-- Where the fighters of one side are, on average (the middle of the screen if none are up).
	local function sideCenter(side: string): UDim2
		local x, y, count = 0, 0, 0
		for _, view in fighters do
			if view.info.side == side and view.alive then
				local center = FighterView.center(view)
				x += center.X.Scale
				y += center.Y.Scale
				count += 1
			end
		end
		if count == 0 then
			return UDim2.fromScale(0.5, 0.5)
		end
		return UDim2.fromScale(x / count, y / count)
	end

	-- Everything an ultimate does to the screen when it lands at focus.
	-- An ultimate landing at `focus`: the zoom, the shake, a white then a colored flash, the dim,
	-- shockwave rings and the comic word of the ultimate's kind (POW! without one).
	local function bigImpact(
		focus: UDim2,
		color: Color3,
		kind: HeroDefinitions.UltimateKind?,
		-- A boss scene's own word and impact sound (a Celestial's, an Origin Boss's).
		boss: { id: string, word: string }?
	)
		zoomPunch(focus)
		shake()
		-- Lights Out dims the enemy formation only.
		if kind ~= "LightsOut" then
			Effects.flash(effectLayer, Color3.new(1, 1, 1), WHITE_FLASH_TIME, 0)
			SceneClock.delay(COLOR_FLASH_DELAY, function()
				Effects.flash(effectLayer, color, COLOR_FLASH_TIME, 0.25)
			end)
			Effects.dim(effectLayer, DIM_DARKNESS, DIM_HOLD_TIME, DIM_FADE_TIME)
		end
		Effects.shockwave(effectLayer, focus, Color3.new(1, 1, 1), 0)
		Effects.shockwave(effectLayer, focus, color, SECOND_RING_DELAY)
		local word = if boss then boss.word else (kind and ULTIMATE_WORDS[kind]) or "POW!"
		Effects.impactWord(wordLayer, word, color, focus)
		SoundPlayer.playUltimateImpact(if boss then boss.id else kind or "")
	end

	local function ultimateImpact(hero: FighterView, focus: UDim2)
		bigImpact(focus, hero.color, ultimateOf(hero).kind)
	end

	-- The threat lock is also restored on a mid-raid snapshot.
	local function raidState(id: number, state: BattleTypes.RaidState)
		local current = stage
		local view = fighters[id]
		-- (A guild boss has a raid boss's kit too.)
		local bossId = if current then current.raidBoss or current.worldBoss else nil
		local boss = if bossId then RaidBosses.byId[bossId] else nil
		if not current or not boss or not view or hud.bossId ~= id then
			return
		end
		-- The name of the part he's in after his twist (Emperor God has one more).
		local last = if state.part == 3 then boss.last else nil
		local partName = string.upper(if last then last.name else boss.twistName)
		local before = current.raidState
		if state.twisted and not (before and before.twisted and before.part == state.part) then
			local parts = if BossFightScenes.has(boss.id) then #BossFightScenes.lines(boss.id) + 1 else 0
			local stageLine = if parts > 0 then `STAGE {state.part} OF {parts}` else nil
			-- (Under the World Boss's damage meter.)
			Effects.banner(effectLayer, partName, view.color, stageLine, if current.worldBoss then 0.405 else nil)
		end
		if BossFightScenes.has(boss.id) then
			current.raidState = state
			SceneClock.run(speed, function()
				BossFightScenes.state(groundLayer, state)
			end)
			if current.raidBoss then
				-- (On a guild's HP the parts go by time.)
				BattleHud.markBossHp(hud, BossFightScenes.lines(boss.id), state.part - 1)
			end
			return
		end
		if current.raidBoss == "EmperorGodBoss" then
			-- His counts wait for the hits that change them, so his scenes write the bar's name themselves.
			current.raidState = state
			SceneClock.run(speed, function()
				EmperorScenes.state(groundLayer, state)
			end)
			BattleHud.markBossHp(hud, RaidsConfig.KITS.EMPEROR.LINES, state.part - 1)
			return
		end
		if current.raidBoss == "RaidMadRobot" then
			RaidScenes.lock(effectLayer, view, fighters[state.lock])
		elseif current.raidBoss == "RaidGauntletTitan" then
			RaidFinales.stone(view, state.stone)
			for _, heroId in state.dust do
				local dust = fighters[heroId]
				if dust then
					dust.root.Visible = false
				end
			end
		elseif current.raidBoss == "RaidDrDemise" and state.twisted then
			RaidFinales.crown(groundLayer, view)
		end
		current.raidState = state
		local label = string.upper(boss.name)
		if state.fakes > 0 then
			label ..= "  •  FAKES " .. state.fakes
		elseif state.overheated then
			label ..= "  •  OVERHEAT"
		elseif state.lock > 0 then
			local locked = fighters[state.lock]
			if locked then
				label ..= "  •  " .. string.upper(HeroStats.displayName(locked.info.defId, locked.info.ascended)) .. " +" .. math.round(
					state.climb * 100
				) .. "%"
			end
		elseif #state.dust > 0 then
			label ..= "  •  SNAP"
		elseif state.twisted then
			label ..= "  •  " .. partName
		end
		hud.bossName.Text = label
	end

	-- The latest server state also comes in the snapshot on reconnect.
	local function originState(id: number, state: BattleTypes.OriginState, announce: boolean)
		local current = stage
		local view = fighters[id]
		if not current or not view or hud.bossId ~= id then
			return
		end
		local boss = OriginBossDefinitions.byId[view.info.defId]
		if not boss then
			return
		end
		if announce and state.twisted and not (current.originState and current.originState.twisted) then
			Effects.banner(effectLayer, string.upper(boss.twistName), view.color)
		end
		current.originState = state
		local label = string.upper(boss.name)
		local color = Color3.new(1, 1, 1)
		if state.sleeping then
			label ..= "  •  IMMUNE"
		elseif state.rings > 0 then
			label ..= "  •  RINGS " .. state.rings
		elseif state.resistance ~= "" then
			label ..= "  •  " .. string.upper(state.resistance) .. " -50%"
			color = if state.resistance == "Ultimate" then Color3.fromRGB(103, 201, 255) else GOLD
		elseif state.evolution > 0 then
			label ..= "  •  EVO " .. state.evolution .. "/5"
		end
		BattleHud.originDefense(hud, state.rings, if state.resistance ~= "" then color else nil)
		hud.bossName.Text = label
		hud.bossName.TextColor3 = color
	end

	-- A World Boss fight's state (the latest also comes in the snapshot): the boss bar's label says
	-- his twist, with ramp pips and a separate gold Judgement bar below his HP.
	local function worldState(id: number, state: BattleTypes.WorldState)
		local current = stage
		local view = fighters[id]
		if not current or not view or hud.bossId ~= id then
			return
		end
		if GuildBoss.is(view.info.defId) then
			current.worldState = state
			BattleHud.setWorldMeters(hud, state)
			BattleHud.setGuildLevel(hud, state.level or 1)
			BattleHud.setWorldDamage(hud, state.dealt)
			return
		end
		local boss = WorldBossDefinitions.byId[view.info.defId]
		if not boss then
			return
		end
		current.worldState = state
		if boss.id == "TheAboveAll" then
			if state.judgement >= 0 then
				Pillars.charge(groundLayer, view, state.judgement)
			else
				Pillars.close(groundLayer, effectLayer, view, false)
			end
		end
		local label = string.upper(boss.name)
		local color = Color3.new(1, 1, 1)
		BattleHud.setWorldMeters(hud, state)
		if state.humbled then
			label ..= "  •  HUMBLED"
			color = GOLD
		elseif state.twisted and boss.id ~= "TheAboveAll" then
			label ..= "  •  " .. string.upper(boss.twistName)
		end
		hud.bossName.Text = label
		hud.bossName.TextColor3 = color
		BattleHud.setWorldDamage(hud, state.dealt)
	end

	-- The banners for a World Boss's twist moments (WorldTwist).
	local function worldTwist(id: number, what: string)
		local view = fighters[id]
		local color = if view then view.color else GOLD
		local might = math.round(WorldBossConfig.TWIN_MIGHT * 100)
		local humbled = math.round(WorldBossConfig.HUMBLED * 100)
		local lines: { [string]: { string } } = {
			TitanForm = { "TITAN FORM!", "HIS BOLTS STRIKE EVERY HERO" },
			StarTwin = { "STAR TWIN!", "ITS DAMAGE COUNTS FOR HIM" },
			TwinFell = { "STAR TWIN FALLS!", `+{might}% DAMAGE FOR {WorldBossConfig.TWIN_MIGHT_SECONDS} S` },
			Judgement = { "FINAL JUDGEMENT!", `FILL THE BAR IN {WorldBossConfig.JUDGEMENT_SECONDS} S` },
			JudgementBroken = { "HUMBLED!", `HE TAKES +{humbled}% DAMAGE` },
			JudgementFalls = { "JUDGEMENT FALLS", "EVERY HERO IS STRUCK" },
		}
		if what == "TitanForm" and view then
			PlanetEater.titan(groundLayer, FighterView.ultimatePieces(view), FighterView.feet(view))
		elseif view and (what == "JudgementBroken" or what == "JudgementFalls") then
			Pillars.close(groundLayer, effectLayer, view, what == "JudgementBroken")
		elseif what == "StarTwin" and view and hud.bossId then
			local boss = fighters[hud.bossId]
			if boss then
				GalaxyCollapse.form(groundLayer, boss, view)
			end
		end
		local line = lines[what]
		if line == nil then
			return
		end
		SoundPlayer.play("battle_boss_cutin", { force = true })
		local bad = what == "JudgementFalls"
		-- The ramp and charge meters fill the upper third. Give the preceding
		-- impact word time to clear before announcing the transformation.
		local function announce()
			if view and fighters[id] == view and not stageDone then
				Effects.banner(effectLayer, line[1], if bad then DAMAGE_TO_HERO_COLOR else color, line[2], 0.405)
			end
		end
		local pillars = effectLayer:FindFirstChild("PillarsOfCreation")
		if pillars and (what == "Judgement" or what == "JudgementBroken") then
			pillars.Destroying:Once(function()
				if what == "JudgementBroken" or groundLayer:FindFirstChild("FinalJudgement") then
					task.defer(announce)
				end
			end)
			return
		elseif bad then
			task.delay(1.3, announce)
			return
		end
		local collapse = effectLayer:FindFirstChild("GalaxyCollapse")
		if collapse and (what == "StarTwin" or what == "TwinFell") then
			-- The new fighter is visible immediately. Wait for the impact word to clear.
			collapse.Destroying:Once(function()
				if fighters[id] == view then
					task.defer(announce)
				end
			end)
		elseif what == "TitanForm" and effectLayer:FindFirstChild("PlanetEater") then
			task.delay(0.6, announce)
		else
			announce()
		end
	end

	-- When each hero last said each passive's name (os.clock, by "id name"), so a quick one doesn't
	-- print over itself. A hero's gear passives say their own names.
	local passiveSaid: { [string]: number } = {}

	-- The team-ups the team has say their names over both their heroes as a battle starts. One whose
	-- wave-start effect just said it (onPassive) doesn't again.
	local function sayTeamUps(heroes: { FighterInfo })
		local ids: { string } = {}
		for _, info in heroes do
			table.insert(ids, info.defId)
		end
		local count = loadCount
		SceneClock.delay(TEAM_UP_WAIT, function()
			if loadCount ~= count then
				return
			end
			for _, info in heroes do
				local teamUp = TeamUps.activeFor(ids, info.defId)
				local view = fighters[info.id]
				local said = if teamUp then passiveSaid[`{info.id} {teamUp.name}`] else nil
				local again = said ~= nil and os.clock() - said < TEAM_UP_WAIT * 2
				if teamUp and view and view.alive and not again then
					local at = FighterView.center(view) - UDim2.fromScale(0, STATUS_WORD_LIFT * 1.6)
					Effects.number(effectLayer, at, `{string.upper(teamUp.name)}!`, TEAM_UP_COLOR, true)
				end
			end
		end)
	end

	-- Returns the fight's map (SpriteSheets.backgrounds), nil for Infinite's.
	local function load(snapshot: Snapshot): string?
		AssetLoader.rush(BattleArt.snapshot(snapshot))
		WarmPictures.fight(BattleArt.snapshot(snapshot))
		LimboStep.clear()
		RevivePrompt.finish(revivePrompt)
		if battleStats then
			BattleStats.load(battleStats, snapshot)
		end
		for _, view in fighters do
			view.root:Destroy()
		end
		table.clear(fighters)
		effectLayer:ClearAllChildren()
		groundLayer:ClearAllChildren()
		teamShield = false
		teamBoost = false
		teamDodge = false
		teamHaste = false
		table.clear(bubbleLeft)
		table.clear(popsOnHit)
		pendingLeap = nil
		table.clear(prism)
		table.clear(stunsOnLanding)
		table.clear(statusNow)
		table.clear(statusOnHit)
		table.clear(resistOnHit)
		petBatch = nil
		openStep = nil
		table.clear(abilityBatches)
		openAbility = nil
		lastSoak = nil
		table.clear(latestHp)
		table.clear(hpChanges)
		table.clear(latestEnergy)
		table.clear(petShieldLeft)
		table.clear(stunned)
		table.clear(shieldOnHit)
		local shownPet = pet
		if shownPet then
			PetView.destroy(shownPet)
		end
		local petInfo = snapshot.pet
		pet = if petInfo then PetView.create(petInfo.petId, fighterLayer) else nil
		petModule = if petInfo then PET_SCENES[petInfo.petId] else nil
		BattleHud.setPet(hud, petInfo)
		originsCount = snapshot.origins
		local heroes: { FighterInfo } = {}
		local boss: FighterInfo? = nil
		for _, info in snapshot.fighters do
			local fighter = FighterView.create(info, fighterLayer, originsCount)
			fighters[info.id] = fighter
			if info.titanScale then
				FighterView.setGrow(fighter, info.titanScale)
			end
			local marks = info.constellationStars or info.gearStars
			if marks and marks > 0 then
				FighterView.setStars(fighter, marks)
			end
			local now = {}
			for _, effect in info.statuses or {} do
				now[effect] = true
			end
			statusNow[info.id] = now
			latestHp[info.id] = info.hp
			latestEnergy[info.id] = info.energy
			if info.side == "Hero" then
				table.insert(heroes, info)
			elseif FighterView.isBoss(info) and info.hp > 0 then
				boss = info
			end
		end
		BattleHud.loadTeam(hud, heroes)
		AbilitySquares.load(abilitySquares, heroes, function(fighterId: number): GuiObject?
			return BattleHud.cardRoot(hud, fighterId)
		end)
		loadedHeroes = heroes
		if adminPanel then
			AdminPanel.setTeam(adminPanel, heroes)
		end
		BattleHud.showBoss(hud, boss)
		loadCount += 1
		sayTeamUps(heroes)
		stage = snapshot.stage
		stageDone = false
		syncBossMusic()
		-- A new battle: a stage result still open belongs to the one before it.
		local menu = storyMenu
		if menu and StoryMenu.resultOpen(menu) then
			StoryMenu.hideResult(menu)
		end
		local rushMenu = bossRushMenu
		if rushMenu and BossRushMenu.resultOpen(rushMenu) then
			BossRushMenu.hideResult(rushMenu)
		end
		if worldMenu then
			local worldBoss = if snapshot.stage then snapshot.stage.worldBoss else nil
			if worldBoss == nil or GuildBoss.is(worldBoss) then
				worldMenu.setAuto(false)
			end
			worldMenu.loaded()
		end
		GuildMenu.loaded(snapshot.stage ~= nil and GuildBoss.is(snapshot.stage.worldBoss))
		local originMenu = originBossMenu
		if originMenu and OriginBossMenu.resultOpen(originMenu) then
			OriginBossMenu.hideResult(originMenu)
		end
		local current = snapshot.stage
		if raids then
			raids.loaded(current ~= nil and current.raidBoss ~= nil and current.raidBoss ~= SECRET_BOSS)
		end
		local background: string? = nil
		local stageHud: BattleHud.StageHud? = nil
		rushDecision.reset()
		summary.load(current == nil)
		if rushMenu then
			BossRushMenu.setRunning(rushMenu, current ~= nil and current.rush ~= nil)
		end
		worldBanner.setSuppressed(
			snapshot.opening == true
				or (latestView and latestView.firstMission ~= nil)
				or (current ~= nil and current.worldBoss ~= nil)
		)
		-- The boss fights' bosses (a raid's kit) bring their own scenes, also as a guild's boss.
		local function beginBossFight(id: string)
			local state = if current then current.raidState else nil
			local fought = if boss then fighters[boss.id] else nil
			if state == nil or fought == nil or not BossFightScenes.has(id) then
				return
			end
			SceneClock.run(speed, function()
				BossFightScenes.begin(groundLayer, effectLayer, fought, state, {
					fighters = fighters,
					impact = function(focus: UDim2, word: string)
						bigImpact(focus, fought.color, nil, { id = id, word = word })
					end,
					shake = shake,
					relabel = function(text: string)
						if hud.bossId == fought.info.id then
							hud.bossName.Text = text
						end
					end,
				})
			end)
		end
		if current and current.raidBoss then
			local raidBoss = RaidBosses.byId[current.raidBoss]
			background = raidBoss.background
			BossScenes.preload(raidBoss.id, groundLayer)
			local secret = raidBoss.id == SECRET_BOSS
			stageHud = {
				label = if raidBoss.event
					then string.upper(raidBoss.name)
					elseif secret then "SECRET BOSS"
					elseif BossFightScenes.has(raidBoss.id) then "BOSS FIGHT"
					else "RAIDS",
				origin = raidBoss.origin or "Neutral",
				difficulty = if secret then raidBoss.title else string.upper(current.difficulty),
				difficultyColor = if raidBoss.origin then Origins.COLORS[raidBoss.origin] else Origins.NEUTRAL,
				rounds = 1,
				bossLast = true,
			}
			if boss and current.raidState then
				local emperorId, state = boss.id, current.raidState
				local emperor = if raidBoss.id == "EmperorGodBoss" then fighters[emperorId] else nil
				if emperor then
					SceneClock.run(speed, function()
						EmperorScenes.begin(groundLayer, effectLayer, emperor, state, function(text)
							if hud.bossId == emperorId then
								hud.bossName.Text = text
							end
						end)
					end)
				end
				beginBossFight(raidBoss.id)
				raidState(emperorId, state)
			end
		elseif current and current.originBoss then
			local originBoss = OriginBossDefinitions.byId[current.originBoss]
			background = originBoss.background
			BossScenes.preload(originBoss.id)
			stageHud = {
				label = "ORIGIN BOSS",
				origin = originBoss.origin,
				difficulty = string.upper(current.difficulty),
				difficultyColor = Origins.COLORS[originBoss.origin],
				rounds = 1,
				bossLast = true,
			}
			if boss and current.originState then
				originState(boss.id, current.originState, false)
			end
		elseif current and current.worldBoss then
			-- A World Boss fight: his shared HP on the boss bar, the damage dealt on the wave panel.
			local guildBoss = GuildBoss.byId[current.worldBoss]
			local worldBoss: { title: string, background: string }? = guildBoss
				or WorldBossDefinitions.byId[current.worldBoss]
			BossScenes.preload(current.worldBoss, groundLayer)
			local enemy = EnemyDefinitions[current.worldBoss]
			background = if worldBoss then worldBoss.background else nil
			stageHud = {
				label = if guildBoss then "GUILD BOSS" else "WORLD BOSS",
				difficulty = if guildBoss then "NEUTRAL" elseif worldBoss then worldBoss.title else "",
				difficultyColor = if guildBoss then Origins.NEUTRAL elseif enemy then enemy.color else GOLD,
				rounds = 1,
				bossLast = true,
				world = true,
			}
			beginBossFight(current.worldBoss)
		elseif current and current.rush then
			-- A Boss Rush run: BOSS n/10 and its pile so far on the wave panel, in each Celestial's arena.
			local rushBoss = BossRushDefinitions.get(snapshot.wave)
			background = if rushBoss then rushBoss.background else BossRushConfig.BACKGROUND
			stageHud = {
				label = "BOSS RUSH",
				difficulty = "CELESTIAL RUSH",
				difficultyColor = RUSH_COLOR,
				rounds = current.rounds,
				bossLast = true,
				rush = true,
			}
			BattleHud.setRushPile(hud, BossRushRules.pile(snapshot.wave - 1))
		elseif current then
			local _, foundChapter, found = StoryDefinitions.find(current.key)
			local difficulty = StoryRules.readDifficulty(current.difficulty) or "Normal"
			background = if foundChapter then StoryDefinitions.background(foundChapter, found) else nil
			stageHud = {
				label = StoryDefinitions.label(current.key),
				difficulty = StoryConfig.RULES[difficulty].name,
				difficultyColor = StoryMenu.difficultyColor(difficulty),
				rounds = current.rounds,
				bossLast = found ~= nil and found.kind == "Boss",
			}
		end
		if snapshot.opening then
			background = FirstMission.background
			stageHud = {
				label = "FIRST MISSION",
				origin = "DEFEAT BOSS",
				difficulty = string.upper(HeroDefinitions[FirstMission.bossHero].name),
				difficultyColor = GOLD,
				rounds = 1,
				bossLast = true,
			}
			mission.boss(latestView)
			-- He towers over the team, as in his entrance.
			local giant = if boss then fighters[boss.id] else nil
			if giant then
				FighterView.setGrow(giant, OPENING_BOSS_SCALE, 0)
			end
		end
		setBackground(background)
		BattleHud.setStage(hud, stageHud)
		BattleHud.setWave(hud, snapshot.wave)
		local shownWorld = if current then current.worldState else nil
		if boss and shownWorld then
			worldState(boss.id, shownWorld)
			local view = fighters[boss.id]
			if view and shownWorld.twisted and boss.defId == "Galaxus" then
				FighterView.setGrow(view, WorldBossConfig.TITAN_SCALE)
			end
		end
		if playMenu then
			PlayMenu.setStage(
				playMenu,
				if current and current.rush
					then "BOSS RUSH"
					elseif current and current.raidBoss == SECRET_BOSS then "SECRET BOSS"
					elseif current and current.raidBoss then (if RaidBosses.byId[current.raidBoss].event
						then string.upper(RaidBosses.byId[current.raidBoss].name)
						else "RAIDS")
					elseif current and current.originBoss then "ORIGIN BOSS"
					elseif current and GuildBoss.is(current.worldBoss) then "GUILD BOSS"
					elseif current and current.worldBoss then "WORLD BOSS"
					elseif current then StoryDefinitions.label(current.key)
					else nil
			)
			if current == nil then
				PlayMenu.setWave(playMenu, snapshot.wave)
			end
		end
		refreshModeBar()
		return background
	end

	-- A fight the server just sent stands still until this device has its pictures: says so once it does. Then what
	-- comes after it loads.
	local function begin(snapshot: Snapshot, map: string?)
		task.spawn(function()
			-- (The opening fight's film plays over it meanwhile.)
			local images = BattleArt.snapshot(snapshot, map or "Infinite")
			local began = os.clock()
			local whole = fightCover.wait(images, BattleConfig.LOAD_WAIT, snapshot.opening ~= true)
			battleRequest:FireServer("Loaded", snapshot.load, whole, os.clock() - began)
			local soon = {}
			for index, id in snapshot.coming or {} do
				if index <= NEXT_ENEMIES then
					table.insert(soon, id)
				end
			end
			AssetLoader.rush(BattleArt.enemies(soon))
			AssetLoader.want(BattleArt.ahead(snapshot), AssetLoader.NEXT_FIGHT)
		end)
	end

	local function showDamage(
		target: FighterView,
		damage: number,
		crit: boolean,
		ultimate: boolean,
		matchup: Origins.Matchup?,
		lift: number?
	)
		local color = if ultimate
			then ULTIMATE_DAMAGE_COLOR
			elseif crit then CRIT_COLOR
			elseif matchup == "Weak" then WEAK_COLOR
			elseif target.info.side == "Hero" then DAMAGE_TO_HERO_COLOR
			else DAMAGE_TO_ENEMY_COLOR
		local text = if crit or ultimate then `{damage}!` else tostring(damage)
		local at = FighterView.center(target) - UDim2.fromScale(0, lift or 0)
		if damage <= 0 then
			-- A shield soaked it all (BLOCKED), or Undying held the fighter at 1 HP (UNDYING).
			if target.info.defId == "Odin" and stage and stage.originState and stage.originState.sleeping then
				Effects.number(effectLayer, at, "IMMUNE", GOLD, false)
				return
			end
			local undying = target.statusIcons.Undying ~= nil and target.statusIcons.Shield == nil
			if undying then
				SoundPlayer.play("hit_undying")
				Effects.number(effectLayer, at, "UNDYING", StatusEffects.DEFINITIONS.Undying.color, false)
			else
				SoundPlayer.play("hit_blocked")
				Effects.number(effectLayer, at, "BLOCKED", BLOCKED_COLOR, false)
			end
			return
		end
		if crit then
			SoundPlayer.play("hit_crit")
		end
		Effects.number(effectLayer, at, text, color, crit or ultimate or matchup == "Strong", ultimate)
		if matchup == "Strong" or matchup == "Weak" then
			SoundPlayer.play(if matchup == "Strong" then "hit_strong" else "hit_weak")
			Effects.number(
				effectLayer,
				at - UDim2.fromScale(0, MATCHUP_WORD_LIFT),
				if matchup == "Strong" then "STRONG!" else "WEAK",
				if matchup == "Strong" then STRONG_COLOR else WEAK_COLOR,
				false
			)
		end
	end

	local function playDeathSound(view: FighterView)
		if view.info.defId == "RaidDeceptiveFake" then
			RaidScenes.dissolve(effectLayer, view)
		elseif view.info.defId == "RaidMadRobot" then
			RaidScenes.lock(effectLayer, view, nil)
		elseif view.info.defId == "RaidDrDemise" or view.info.defId == "RaidGauntletTitan" then
			RaidFinales.clear(groundLayer, effectLayer)
		elseif view.info.defId == "EmperorGodBoss" then
			SceneClock.run(speed, function()
				EmperorScenes.fall(groundLayer)
			end)
		elseif BossFightScenes.has(view.info.defId) then
			SceneClock.run(speed, function()
				BossFightScenes.over(groundLayer)
			end)
		elseif view.info.side == "Hero" then
			local mark = groundLayer:FindFirstChild("DoomRetort" .. view.info.id)
			if mark then
				mark:Destroy()
			end
		end
		if view.info.side == "Hero" then
			SoundPlayer.play("death_hero")
		elseif view.boss then
			SoundPlayer.play("death_boss", { force = true })
		else
			SoundPlayer.play("death_enemy")
		end
	end

	-- Shows a status effect's icon on the fighter; a new debuff (but a stun, which has its own art)
	-- also says its name.
	local function showStatus(view: FighterView, effect: StatusEffects.Effect)
		if view.statusIcons[effect] ~= nil or not view.alive then
			return
		end
		FighterView.setStatus(view, effect, true)
		SoundPlayer.playStatus(effect)
		local definition = StatusEffects.DEFINITIONS[effect]
		if not definition.buff and effect ~= "Stun" then
			local at = FighterView.center(view) - UDim2.fromScale(0, STATUS_WORD_LIFT)
			Effects.number(effectLayer, at, string.upper(definition.name), definition.color, false)
		end
	end

	-- A boss resisted a hold: RESIST over it.
	local function showResist(view: FighterView)
		if not view.alive then
			return
		end
		SoundPlayer.play("hit_miss")
		local at = FighterView.center(view) - UDim2.fromScale(0, STATUS_WORD_LIFT)
		Effects.number(effectLayer, at, "RESIST", RESIST_COLOR, false)
	end

	-- Shows the effects held back for this fighter until an ultimate's hit landed, the ones it still
	-- has, and a boss's RESIST.
	local function flushStatuses(view: FighterView)
		local id = view.info.id
		if resistOnHit[id] then
			resistOnHit[id] = nil
			if fighters[id] == view then
				showResist(view)
			end
		end
		local waiting = statusOnHit[id]
		if waiting == nil then
			return
		end
		statusOnHit[id] = nil
		if fighters[id] ~= view then
			return
		end
		local now = statusNow[id] or {}
		for _, effect in StatusEffects.ORDER do
			if waiting[effect] and now[effect] then
				showStatus(view, effect)
			end
		end
	end

	-- Count delayed contacts until they land, including lethal star bursts.
	local function incoming(target: FighterView, landHit: () -> ()): () -> ()
		target.incoming += 1
		return function()
			target.incoming -= 1
			if fighters[target.info.id] ~= target then
				return
			end
			landHit()
			if target.dying and target.incoming == 0 then
				playDeathSound(target)
				FighterView.die(target)
			end
		end
	end

	-- Sends something flying at target (an effect image, or a square in color) after `delay`
	-- seconds; landHit runs when it gets there. The target counts it as incoming from now on, so
	-- if it dies meanwhile it falls when the last one lands.
	local function fire(
		target: FighterView,
		from: UDim2,
		to: UDim2,
		duration: number,
		effect: EffectArt?,
		color: Color3,
		delay: number,
		landHit: () -> (),
		facing: number?
	)
		local onArrive = incoming(target, landHit)
		SceneClock.delay(delay, function()
			if fighters[target.info.id] ~= target then
				return
			end
			if effect then
				Effects.imageProjectile(effectLayer, effect.image, effect.size, from, to, duration, onArrive, facing)
			else
				Effects.projectile(effectLayer, from, to, color, duration, onArrive)
			end
		end)
	end

	-- What an ultimate's hit looks like, by the ultimate. landHit shows the damage.
	local function ultimateHit(attacker: FighterView, target: FighterView, landHit: () -> ())
		local kind = ultimateOf(attacker).kind
		local big = FighterView.effect(attacker, ULTIMATE_EFFECT_SCALE)
		if kind == "Unibeam" then
			fire(
				target,
				FighterView.front(attacker),
				FighterView.center(target),
				BEAM_TIME,
				big,
				attacker.color,
				0,
				function()
					landHit()
					ultimateImpact(attacker, FighterView.center(target))
					if big then
						Effects.impact(
							effectLayer,
							big.image,
							big.size,
							FighterView.center(target),
							CENTER,
							ULTIMATE_IMPACT_TIME
						)
					end
				end
			)
		elseif kind == "ArrowRain" then
			local to = FighterView.center(target)
			local from = UDim2.fromScale(to.X.Scale - 0.1, -0.05)
			local arrow = FighterView.effect(attacker, ARROW_SCALE)
			fire(target, from, to, ARROW_FALL_TIME, arrow, attacker.color, math.random() * ARROW_SPREAD_TIME, landHit)
		elseif kind == "ThunderStorm" then
			landHit()
			if big then
				Effects.impact(effectLayer, big.image, big.size, FighterView.feet(target), BOTTOM, ULTIMATE_IMPACT_TIME)
			end
		else
			landHit()
			if big then
				Effects.impact(
					effectLayer,
					big.image,
					big.size,
					FighterView.center(target),
					CENTER,
					ULTIMATE_IMPACT_TIME
				)
			end
		end
	end

	-- Set after onHit, which uses it.
	local showAttack: (attacker: FighterView, target: FighterView, land: () -> (), burst: boolean, crit: boolean?) -> ()

	-- An enemy's ultimate pieces for its special (onEnemySpecial, onHit): none for a hero fighting as
	-- an enemy, whose pieces are for its own ultimate's scene.
	local function enemyPieces(view: FighterView): { [string]: EffectArt }
		local definition = EnemyDefinitions[view.info.defId]
		if definition and definition.hero then
			return {}
		end
		return FighterView.ultimatePieces(view)
	end

	-- A full block has a Barrier/PetShield event instead of a Hit. Keep it
	-- in order so the scene still reaches the shielded hero.
	local function queueContact(
		leap: Leap,
		target: FighterView,
		landHit: () -> (),
		suit: string?,
		pass: number?,
		amount: number?,
		from: number?
	)
		-- Shows when the hero lands. Until then the target counts it as incoming, so if the
		-- hit kills it, it falls when he lands.
		if not table.find(leap.targets, target) then
			table.insert(leap.targets, target)
		end
		table.insert(leap.hitTargets, target)
		leap.hitSuits[#leap.hitTargets] = suit
		leap.hitPasses[#leap.hitTargets] = pass
		if amount then
			local dealt = leap.hitDamage or {}
			dealt[#leap.hitTargets] = amount
			leap.hitDamage = dealt
		end
		if from then
			local dealers = leap.hitFrom or {}
			dealers[#leap.hitTargets] = from
			leap.hitFrom = dealers
		end
		local drops = leap.shieldDrops
		local id = target.info.id
		local removals = drops and drops[id]
		if drops and removals and leap.marked and leap.marked[id] then
			drops[id] = nil
			local damage = landHit
			landHit = function()
				for _, remove in removals do
					remove()
				end
				damage()
			end
		end
		table.insert(leap.hits, incoming(target, landHit))
	end

	local function onHit(
		sourceId: number,
		targetId: number,
		damage: number,
		crit: boolean,
		hpAfter: number,
		ultimate: boolean,
		matchup: Origins.Matchup?,
		status: StatusEffects.Effect?,
		passive: boolean?,
		suit: string?,
		pass: number?,
		late: number?,
		arrives: boolean?,
		dealtBy: number?
	)
		local target = fighters[targetId]
		if target == nil then
			return
		end
		if arrives then
			-- Damage from a while ago gets here: nothing to show but the number.
			SoundPlayer.play("status_dot_tick")
			FighterView.lateLands(target)
			FighterView.takeHit(target, hpAfter)
			Effects.number(effectLayer, FighterView.center(target), tostring(damage), FighterView.LATE_COLOR, false)
			if target.info.side == "Hero" then
				BattleHud.setHeroHp(hud, target.info.id, target.info.hp)
			end
			return
		end
		-- It goes through him for now, and gets to him later (Phantom).
		local era = target.lateEra
		local function putOff(amount: number)
			FighterView.putOff(target, amount, era)
			Effects.number(effectLayer, FighterView.center(target), `{amount} LATER`, FighterView.LATE_COLOR, false)
		end
		if status and late then
			putOff(late)
			return
		end
		if status then
			local source = fighters[sourceId]
			if status == "Reflect" and source and source.info.defId == "GiantBuster" and source.info.ascended then
				local art = FighterView.ultimatePieces(source)
				local flash = FighterScene.holder(effectLayer, "ArcPlating", 0.6)
				for i = 1, 3 do
					FighterScene.pop(
						flash,
						"Arc",
						art.arc,
						FighterView.center(source),
						0.045 * (i - 1),
						{ time = 0.28, to = 1.5, rotation = i * 120 }
					)
				end
			end
			-- A tick of Burn, Poison or Bleed, or damage Reflect sent back: no attack to show, just the
			-- number in the effect's color.
			SoundPlayer.play("status_dot_tick")
			FighterView.takeHit(target, hpAfter)
			local color = StatusEffects.DEFINITIONS[status].color
			Effects.number(effectLayer, FighterView.center(target), tostring(damage), color, false)
			if target.info.side == "Hero" then
				BattleHud.setHeroHp(hud, target.info.id, target.info.hp)
			elseif target.boss then
				BattleHud.setBossHp(hud, target.info.id, target.info.hp, target.info.maxHp)
			end
			return
		end
		-- The pet's shield on the hero soaked part of this hit (see onPetShield).
		local shieldLeft = shieldOnHit[targetId]
		shieldOnHit[targetId] = nil
		local pending = pendingLeap
		local attacker = fighters[sourceId]
		local starBurst = passive
			and attacker
			and (attacker.info.defId == "Infinity" or attacker.info.defId == "InfinityTwin")
		local ray = passive and attacker and attacker.info.defId == "TheAboveAll" and prism[targetId] ~= nil
		local delayedBoss = starBurst
			or ray
			or ultimate and pending ~= nil and pending.celestial ~= nil and pending.hero.info.id == sourceId
		-- The seal it breaks, or the diamond it puts out, goes as it lands.
		local emperorHit = if target.info.defId == "EmperorGodBoss" and not passive
			then EmperorScenes.contact(groundLayer, sourceId)
			else nil
		local function landHit()
			if shieldLeft then
				SoundPlayer.play(if shieldLeft <= 0 then "bubble_pop" else "hit_blocked")
				PetMarkers.soak(target, shieldLeft <= 0)
			end
			if popsOnHit[targetId] then
				-- The hit breaks the bubble on its way through.
				popsOnHit[targetId] = nil
				SoundPlayer.play("bubble_pop")
				FighterView.popBubble(target, shardArt)
			end
			if teamShield and target.info.side == "Hero" then
				SoundPlayer.play("hit_blocked", { volume = 0.72 })
				FighterView.pressBrace(target, braceGlint)
			end
			if late then
				putOff(late)
				flushStatuses(target)
				return
			end
			-- A heal received during the wind-up already accounts for this hit.
			FighterView.takeHit(target, if delayedBoss then math.max(hpAfter, latestHp[targetId] or 0) else hpAfter)
			showDamage(target, damage, crit, ultimate, matchup)
			if target.info.side == "Hero" then
				BattleHud.setHeroHp(hud, target.info.id, target.info.hp)
			elseif target.boss then
				BattleHud.setBossHp(hud, target.info.id, target.info.hp, target.info.maxHp)
			end
			if emperorHit then
				emperorHit()
			end
			flushStatuses(target)
		end

		if attacker == nil then
			landHit()
			return
		end
		local lands = artLands[targetId]
		if lands and (lands.source or sourceId) == sourceId then
			-- Its art is on its way (UltimateCatalog.LANDS).
			artLands[targetId] = nil
			local show = incoming(target, function()
				SoundPlayer.play("hit_normal", { volume = 0.6 })
				landHit()
			end)
			if lands.hold then
				lands.hold(show)
			elseif lands.delay > 0 then
				task.delay(lands.delay, show)
			else
				show()
			end
			return
		end
		local wait = if ultimate then finales[sourceId] else nil
		if wait then
			task.delay(wait, incoming(target, landHit))
			return
		end
		if ultimate and raidContacts[targetId] == sourceId then
			raidContacts[targetId] = nil
			landHit()
			return
		end
		if passive and BossFightScenes.fromInside(groundLayer, attacker) then
			landHit()
			return
		end
		if passive then
			if ray then
				showAttack(attacker, target, landHit, true, crit)
				return
			end
			if starBurst then
				task.delay(GalaxyCollapse.burstDelay(target), incoming(target, landHit))
				return
			end
			if attacker.info.defId == "Galaxus" then
				PlanetEater.splash(groundLayer, FighterView.ultimatePieces(attacker), FighterView.feet(target))
				landHit()
				return
			end
			if attacker.info.defId == "ProfessorMagnet" then
				local shards = FighterView.ultimatePieces(attacker).shards
				if shards then
					fire(
						target,
						FighterView.front(attacker),
						FighterView.center(target),
						0.19 / speed,
						shards,
						attacker.color,
						0,
						landHit
					)
					return
				end
			end
			-- Target Lock and Hellfire hit several targets on the same tick.
			if attacker.info.defId == "SentiRobot" then
				local pieces = FighterView.ultimatePieces(attacker)
				local from = FighterView.center(attacker)
					+ UDim2.fromScale(attacker.root.Size.X.Scale * 0.07, -attacker.height * 0.035)
				local beam = FighterScene.stretch(
					effectLayer,
					"TargetLock",
					pieces.beam,
					from,
					FighterView.center(target),
					0.34,
					2
				)
				FighterScene.fade(beam, 0.14 / speed, 0.06 / speed)
				task.delay(0.25 / speed, beam.Destroy, beam)
				landHit()
				return
			elseif attacker.info.defId == "SkullRider" then
				local flame = FighterView.ultimatePieces(attacker).fire
				Effects.impact(effectLayer, flame.image, flame.size, FighterView.feet(target), BOTTOM, 0.42 / speed)
				landHit()
				return
			end
			-- Aegis falls on the rear enemy. Photon Orbs fly without making
			-- Azure leave his place. A follow-up execute isn't a second orb.
			if attacker.info.defId == "Athena" then
				local strike = FighterView.ultimatePieces(attacker).strike
				if strike then
					Effects.impact(
						effectLayer,
						strike.image,
						strike.size,
						FighterView.feet(target),
						BOTTOM,
						0.36 / speed
					)
					SoundPlayer.play("atk_blade_slash")
					landHit()
					return
				end
			elseif attacker.info.defId == "AzureMarvel" and not ultimate and (hpAfter > 0 or target.incoming == 0) then
				local orb = FighterView.ultimatePieces(attacker).orb
				if orb then
					SoundPlayer.play("atk_laser_zip")
					fire(
						target,
						FighterView.front(attacker),
						FighterView.center(target),
						0.21 / speed,
						orb,
						attacker.color,
						0,
						landHit
					)
					return
				end
			end
			-- A giant's attack landing on the others too (Ultimate.giant): its `fist` piece bursts up
			-- out of the ground under each (Gravelman's sand fists).
			local fist = if FighterView.isGiant(attacker) then FighterView.ultimatePieces(attacker).fist else nil
			if fist then
				Effects.impact(
					effectLayer,
					fist.image,
					fist.size,
					FighterView.feet(target),
					BOTTOM,
					IMPACT_TIME / speed
				)
				SoundPlayer.play("hit_normal", { volume = 0.6, pitch = 0.85 })
				landHit()
				return
			end
			-- A passive's extra hit: no attack to show, just the hero's hit effect bursting on the target.
			local burst = FighterView.hitEffect(attacker)
			if burst then
				local direction = if attacker.info.side == "Hero" then 1 else -1
				Effects.strike(
					effectLayer,
					burst.image,
					burst.size,
					FighterView.center(target),
					direction,
					IMPACT_TIME / speed
				)
			end
			SoundPlayer.play("hit_normal", { volume = 0.6 })
			landHit()
			return
		end
		if ultimate and attacker.info.side ~= "Hero" and not delayedBoss then
			-- An enemy's special. A slam (Bosspin's stomp, Electric's bolt) comes down at each hero's
			-- feet; any other (Cowseye's card throw) flies a card at each hero, or its attack's shot
			-- (bigger from a boss). Either bursts on it: with the special's own burst, or its attack's.
			local pieces = enemyPieces(attacker)
			local burst = pieces.burst or FighterView.hitEffect(attacker)
			local slam = pieces.slam
			if slam then
				Effects.impact(
					effectLayer,
					slam.image,
					slam.size,
					FighterView.feet(target),
					BOTTOM,
					ULTIMATE_IMPACT_TIME / speed
				)
				SoundPlayer.play("hit_normal", { pitch = 0.84, volume = 1.15 })
				landHit()
				if burst then
					Effects.impact(
						effectLayer,
						burst.image,
						burst.size,
						FighterView.center(target),
						CENTER,
						IMPACT_TIME / speed
					)
				end
				return
			end
			local card = pieces.card or FighterView.effect(attacker, if attacker.boss then BOSS_SHOT_SCALE else nil)
			local from, to = FighterView.front(attacker), FighterView.center(target)
			fire(target, from, to, ENEMY_CARD_TIME / speed, card, attacker.color, math.random() * 0.12, function()
				SoundPlayer.play("hit_normal", { pitch = 0.92 })
				landHit()
				if burst then
					Effects.impact(effectLayer, burst.image, burst.size, to, CENTER, IMPACT_TIME / speed)
				end
			end, -1)
			return
		end
		if ultimate then
			local leap = pendingLeap
			if leap and leap.hero == attacker then
				queueContact(leap, target, landHit, suit, pass, damage, dealtBy)
			else
				-- The delayed blast's art comes from the server cue, outside the punch scene.
				local ultimateData = ultimateOf(attacker)
				if UltimateCatalog.hitsLater(ultimateData) then
					landHit()
				else
					SceneClock.run(speed, function()
						ultimateHit(attacker, target, landHit)
					end)
				end
			end
			return
		end
		showAttack(attacker, target, landHit, true, crit)
	end

	-- The attacker's own attack on target: its pose, its lunge or shot, and (if `burst`, a hit that
	-- does damage) its hit effect and the stop as it lands; land runs as the attack reaches the target.
	showAttack = function(attacker: FighterView, target: FighterView, land: () -> (), burst: boolean, crit: boolean?)
		local ray = prism[target.info.id]
		if ray and attacker.info.defId == "TheAboveAll" then
			prism[target.info.id] = nil
			Pillars.ray(effectLayer, ray.from, target, ray.art, ray.flight, ray.index, incoming(target, land))
			return
		end
		FighterView.attack(attacker, ATTACK_POSE_TIME / speed)
		if teamHaste and attacker.info.side == "Hero" then
			FighterView.pingReceiver(attacker)
		end
		if teamBoost and attacker.info.side == "Hero" then
			-- Pulse Overdrive's meter flares as the boosted hit lands.
			local landHit = land
			land = function()
				landHit()
				FighterView.pingBoost(attacker, boostGlint)
			end
		end

		-- Heroes say how their attack shows; enemies shoot if they're ranged.
		local style = attacker.attackEffect or (if attacker.info.ranged then "Projectile" else "Impact")
		if attacker.info.side == "Hero" then
			SoundPlayer.playBasicAttack(attacker.info.defId, style == "Projectile", speed)
		else
			SoundPlayer.playEnemyAttack(attacker.info.defId, style == "Projectile", speed)
		end
		local effect = FighterView.effect(attacker)
		if BossFightScenes.has(attacker.info.defId) then
			local own = false
			SceneClock.run(speed, function()
				own = BossFightScenes.attack(groundLayer, target)
			end)
			if own then
				-- (Grandganto's arm comes up under the hero.)
				task.delay(
					BossFightScenes.STRIKE / speed,
					incoming(target, function()
						land()
						if burst then
							FighterView.hitStop(target, hitStopTime(crit), true)
							SoundPlayer.play("hit_normal", { volume = 0.7 })
						end
					end)
				)
				return
			end
		end
		if style == "Projectile" then
			local from, to = FighterView.front(attacker), FighterView.center(target)
			if stage and stage.raidBoss and attacker.info.side == "Enemy" then
				local state = stage.raidState
				effect = RaidScenes.bolt(effectLayer, attacker, speed, state ~= nil and state.twisted) or effect
			end
			-- Last Decree's comets fall from Emperor God's seal in the sky, at their own angle.
			local comet: { from: UDim2, piece: EffectArt, time: number }? = nil
			if attacker.info.defId == "EmperorGodBoss" then
				SceneClock.run(speed, function()
					comet = EmperorScenes.comet(groundLayer)
				end)
			end
			local flight, facing: number? = PROJECTILE_TIME, if attacker.info.side == "Hero" then 1 else -1
			if comet then
				from, effect, flight, facing = comet.from, comet.piece, comet.time, nil
			end
			local hit = FighterView.hitEffect(attacker)
			fire(target, from, to, flight / speed, effect, attacker.color, 0, function()
				land()
				if comet and burst then
					SceneClock.run(speed, function()
						EmperorScenes.landed(groundLayer, FighterView.center(target))
					end)
				end
				if burst then
					FighterView.hitStop(target, hitStopTime(crit), true)
				end
				if hit and burst then
					SoundPlayer.play("hit_normal", { volume = if speed >= 3 then 0.65 else 0.85 })
					-- The shot bursts on the target, like a melee hit does.
					local center = FighterView.center(target)
					local direction = if attacker.info.side == "Hero" then 1 else -1
					Effects.strike(effectLayer, hit.image, hit.size, center, direction, IMPACT_TIME / speed)
				end
			end, facing)
			return
		end
		if attacker.info.ranged then
			-- A ranged hit without a shot (lightning) strikes down onto the target's feet.
			land()
			if burst then
				FighterView.hitStop(target, hitStopTime(crit), true)
				if effect then
					local feet = FighterView.feet(target)
					Effects.impact(effectLayer, effect.image, effect.size, feet, BOTTOM, IMPACT_TIME / speed)
				end
			end
			return
		end
		-- A melee attacker lunges as its dash lands by the target, and the hit lands as the lunge
		-- reaches it, where both stop for a moment. Until then the target counts it as incoming, so if
		-- the hit kills it, it falls when it lands.
		local stop = if burst then hitStopTime(crit) else 0
		local outTime = LUNGE_OUT_TIME / speed
		local arrive = FighterView.arrivesIn(attacker)
		-- The attack pose holds from the landing through the lunge.
		FighterView.attack(attacker, arrive + ATTACK_POSE_TIME / speed)
		target.incoming += 1
		task.delay(arrive, function()
			if attacker.alive then
				FighterView.lunge(attacker, FighterView.arenaX(target), outTime, stop, LUNGE_BACK_TIME / speed)
			end
			task.delay(outTime, function()
				target.incoming -= 1
				if fighters[target.info.id] ~= target then
					return
				end
				land()
				if burst then
					FighterView.hitStop(attacker, stop, false)
					FighterView.hitStop(target, stop, true)
					if effect then
						local direction = if attacker.info.side == "Hero" then 1 else -1
						local center = FighterView.center(target)
						Effects.strike(effectLayer, effect.image, effect.size, center, direction, IMPACT_TIME / speed)
					end
					local enemy = if attacker.info.side == "Enemy" then EnemyDefinitions[attacker.info.defId] else nil
					local spark = if enemy and enemy.strikeBurst then FighterView.hitEffect(attacker) else nil
					if spark then
						Effects.impact(
							effectLayer,
							spark.image,
							spark.size,
							FighterView.center(target),
							CENTER,
							IMPACT_TIME / speed
						)
					end
				end
				if target.dying and target.incoming == 0 then
					playDeathSound(target)
					FighterView.die(target)
				end
			end)
		end)
	end

	local function onDeath(id: number)
		local view = fighters[id]
		if view == nil then
			return
		end
		LimboStep.cancel(view.root)
		if view.info.defId == "InfinityTwin" then
			GalaxyCollapse.release(effectLayer, view, fighters)
		end
		if view.incoming > 0 then
			view.dying = true
		else
			playDeathSound(view)
			FighterView.die(view)
		end
		if view.info.side == "Hero" then
			BattleHud.setHeroAlive(hud, id, false)
			AbilitySquares.setAlive(abilitySquares, id, false)
		elseif view.boss then
			task.delay(BOSS_BAR_LINGER, function()
				if hud.bossId == id then
					BattleHud.showBoss(hud, nil)
					syncBossMusic()
				end
			end)
		end
	end

	local function onHeal(id: number, hp: number, revived: boolean, x: number, restoreTime: number?)
		local view = fighters[id]
		if view == nil then
			return
		end
		local before = if revived then 0 else view.info.hp
		if revived then
			SoundPlayer.play("combat_revive")
			FighterView.revive(view, x, hp, restoreTime)
			FighterView.setEnergy(view, latestEnergy[id] or view.info.energy)
			BattleHud.setHeroAlive(hud, id, true)
			AbilitySquares.setAlive(abilitySquares, id, true)
			FighterView.setShield(view, teamShield and not shieldHidden, shieldArt, shieldTransparency, shieldBrace)
			FighterView.setBoost(view, teamBoost, boostArt, boostMeter)
			FighterView.setDecoy(view, teamDodge)
			FighterView.setReceiver(view, teamHaste, receiverArt)
		else
			FighterView.heal(view, hp, restoreTime)
		end
		BattleHud.setHeroHp(hud, id, hp, restoreTime)
		if view.boss and BossFightScenes.has(view.info.defId) then
			BattleHud.setBossHp(hud, id, hp, view.info.maxHp)
		end
		if hp > before then
			if not revived then
				SoundPlayer.play("combat_heal")
			end
			Effects.number(effectLayer, FighterView.center(view), `+{hp - before}`, HEAL_COLOR, false)
		end
	end

	-- A story stage's round starts: its number, the stage's name on the first, and the boss's
	-- cut-in on a boss stage's last.
	local function onRoundStart(current: BattleTypes.StageView, round: number)
		local guildBoss = if current.worldBoss then GuildBoss.byId[current.worldBoss] else nil
		if current.originBoss or current.raidBoss or guildBoss then
			local boss = if current.raidBoss
				then RaidBosses.byId[current.raidBoss]
				else guildBoss or OriginBossDefinitions.byId[current.originBoss :: string]
			local art = SpriteSheets.enemies[boss.id]
			SoundPlayer.play("battle_boss_cutin", { force = true })
			CutIn.play(cutInLayer, {
				title = boss.name,
				subtitle = boss.title,
				color = EnemyDefinitions[boss.id].color,
				duration = BOSS_CUT_IN_TIME,
				fromRight = true,
				picture = if art then art.card.image else nil,
				pictureSize = if art then art.card.size else nil,
			})
			return
		end
		if current.rush then
			-- Boss Rush: switch into each Celestial's unique arena and play its cut-in as it arrives.
			local rushBoss = BossRushDefinitions.get(round)
			if rushBoss then
				setBackground(rushBoss.background)
			end
			local enemy = if rushBoss then EnemyDefinitions[rushBoss.id] else nil
			if rushBoss and enemy then
				local art = SpriteSheets.enemies[rushBoss.id]
				SoundPlayer.play("battle_boss_cutin", { force = true })
				CutIn.play(cutInLayer, {
					title = rushBoss.name,
					subtitle = `CELESTIAL {round}/{current.rounds}  •  {rushBoss.title}`,
					color = enemy.color,
					duration = BOSS_CUT_IN_TIME,
					picture = if art then art.card.image else nil,
					pictureSize = if art then art.card.size else nil,
					fromRight = true,
				})
			end
			return
		end
		local _, _, found = StoryDefinitions.find(current.key)
		if found == nil then
			return
		end
		local last = round >= current.rounds
		local enemies = found.rounds[round]
		if last and found.kind == "Boss" and enemies and enemies[1] then
			local bossId = enemies[1]
			local boss = EnemyDefinitions[bossId]
			local art = SpriteSheets.enemies[bossId]
			SoundPlayer.play("battle_boss_cutin", { force = true })
			CutIn.play(cutInLayer, {
				title = boss.name,
				subtitle = `STAGE {StoryDefinitions.label(current.key)} BOSS`,
				color = boss.color,
				duration = BOSS_CUT_IN_TIME,
				picture = if art then art.card.image else nil,
				pictureSize = if art then art.card.size else nil,
				fromRight = true,
			})
		elseif round == 1 then
			SoundPlayer.play("battle_wave_start")
			Effects.banner(effectLayer, "ROUND 1", GOLD, `{StoryDefinitions.label(current.key)}  {found.name}`)
		elseif last then
			SoundPlayer.play("battle_wave_start", { pitch = 1.08 })
			Effects.banner(
				effectLayer,
				"FINAL ROUND",
				GOLD,
				if found.kind == "Elite" then "THE ELITE IS HERE!" else nil
			)
		else
			SoundPlayer.play("battle_wave_start")
			Effects.banner(effectLayer, `ROUND {round}`, GOLD)
		end
	end

	local function onWaveStart(wave: number, bossId: string?)
		-- Enemies that fell last wave are gone for good.
		for id, view in fighters do
			if view.info.side == "Enemy" and not view.alive and not view.dying then
				fighters[id] = nil
			end
		end
		BattleHud.setWave(hud, wave)
		local current = stage
		if current then
			onRoundStart(current, wave)
			return
		end
		if playMenu then
			PlayMenu.setWave(playMenu, wave)
		end
		local boss = if bossId then EnemyDefinitions[bossId] else nil
		if Waves.isBossWave(wave) and bossId and boss then
			-- The wave's random boss: a hero's boss form, its card mirrored to face left.
			local art, mirrored = FighterView.enemyArt(bossId)
			SoundPlayer.play("battle_boss_cutin", { force = true })
			CutIn.play(cutInLayer, {
				title = boss.name,
				subtitle = `BOSS WAVE {wave}`,
				color = boss.color,
				duration = BOSS_CUT_IN_TIME,
				picture = if art then art.card.image else nil,
				pictureSize = if art then art.card.size else nil,
				fromRight = true,
				mirrored = mirrored,
			})
		else
			SoundPlayer.play("battle_wave_start")
			Effects.banner(effectLayer, `WAVE {wave}`, GOLD)
		end
	end

	local function onWaveCleared(wave: number)
		if mission.inOpener() then
			SoundPlayer.play("battle_boss_defeat", { force = true })
			Effects.banner(effectLayer, "BOSS DEFEATED!", GOLD)
			return
		end
		local current = stage
		if current and current.rush then
			-- Boss Rush: the boss's gems, ore and tokens go on the pile, and CASH OUT shows until
			-- the next boss comes (BossRushConfig.BREAK real seconds: the server runs the break at 1x
			-- whatever the speed).
			BattleHud.setRushPile(hud, BossRushRules.pile(wave))
			local added = BossRushRules.bossPile(wave)
			SoundPlayer.play("battle_boss_defeat", { force = true })
			Effects.banner(
				effectLayer,
				"CELESTIAL DOWN!",
				GOLD,
				`+{SuperheroTheme.withCommas(added.gems)} GEMS  +{added.ore} ORE  +{added.emblemTokens} {if added.emblemTokens
						== 1
					then "TOKEN"
					else "TOKENS"} ON THE PILE`
			)
			return
		end
		if current then
			SoundPlayer.play("battle_wave_clear")
			Effects.banner(effectLayer, "ROUND CLEARED", HEAL_COLOR, `ROUND {wave + 1}/{current.rounds} NEXT`)
			return
		end
		if Waves.isBossWave(wave) then
			summary.boss()
			SoundPlayer.play("battle_boss_defeat", { force = true })
			if mission.complete(wave, playerHud.gemsPanel.root, effectLayer) then
				return
			end
			Effects.banner(
				effectLayer,
				"BOSS DEFEATED!",
				GOLD,
				if BattleConfig.CHECKPOINTS then `CHECKPOINT: WAVE {wave + 1}` else `NEXT WAVE {wave + 1}`
			)
		else
			SoundPlayer.play("battle_wave_clear")
			Effects.banner(effectLayer, "WAVE CLEARED", HEAL_COLOR)
		end
	end

	-- A boss's cut-in before its special, which is its ultimate (BattleSim's useSpecial). It comes in
	-- from the right like its arrival's: the name of its hero's ultimate for a hero fighting as a boss,
	-- or BOSS ULTIMATE.
	local function onBossUltimateStart(view: FighterView)
		local definition = EnemyDefinitions[view.info.defId]
		local heroId = if definition then definition.hero else nil
		local ultimate = if heroId then HeroDefinitions[heroId].ultimate else nil
		local boss = BossRushDefinitions.find(view.info.defId)
		local originBoss = OriginBossDefinitions.byId[view.info.defId]
		local worldBoss = WorldBossDefinitions.byId[view.info.defId]
		local raidBoss = RaidBosses.byId[view.info.defId]
		local raidPart = if stage and stage.raidState then stage.raidState.part else 1
		local art, mirrored = FighterView.enemyArt(view.info.defId)
		FighterView.ultimatePose(view, BattleConfig.ULTIMATE_PAUSE + CUT_IN_POSE_EXTRA)
		SoundPlayer.play("battle_ult_cutin", { force = true })
		CutIn.play(cutInLayer, {
			title = if raidBoss
				then if raidPart == 3 and raidBoss.last then raidBoss.last.specialName else raidBoss.specialName
				elseif worldBoss then worldBoss.specialName
				elseif originBoss then originBoss.specialName
				elseif boss then boss.ability
				elseif ultimate then ultimate.name
				else "BOSS ULTIMATE",
			subtitle = if definition then definition.name else "",
			color = view.color,
			duration = BattleConfig.ULTIMATE_PAUSE,
			picture = if art then art.card.image else nil,
			pictureSize = if art then art.card.size else nil,
			fromRight = true,
			mirrored = mirrored,
			shade = if definition then definition.shade else nil,
		})
	end

	local function mirrorPulse(hero: FighterView, spots: { FighterScene.Spot })
		local h = FighterScene.holder(effectLayer, "MirrorEcho", 0.6)
		local p = FighterView.ultimatePieces(hero)
		for _, spot in spots do
			FighterScene.pop(h, "Cross", p.cross, spot.center, 0, { time = 0.36 })
		end
	end

	-- The first mission's turn: Dr Demise throws the whole team back, the fight holds, and one
	-- hero's card lights up for the answer (FirstMission.prompt).
	local function onOpeningPrompt(id: number)
		for _, view in fighters do
			if view.boss then
				local pieces = FighterView.ultimatePieces(view)
				FighterView.ultimatePose(view, OPENING_THROW_TIME)
				for name, at in { nova = FighterView.center(view), quake = FighterView.feet(view) } do
					local art = pieces[name]
					if art then
						Effects.impact(effectLayer, art.image, art.size, at, CENTER, OPENING_THROW_TIME)
					end
				end
			elseif view.info.side == "Hero" then
				FighterView.knockBack(view, -1)
			end
		end
		SoundPlayer.play("ult_seismic_slam", { force = true })
		Effects.flash(effectLayer, Color3.fromRGB(120, 255, 165), FLASH_TIME)
		shake(1.6)
		local count = loadCount
		task.delay(OPENING_THROW_TIME, function()
			if count == loadCount then
				mission.prompt(id)
			end
		end)
	end

	local function onUltimateStart(id: number)
		local hero = fighters[id]
		if hero == nil then
			return
		end
		if hero.info.side ~= "Hero" then
			onBossUltimateStart(hero)
			return
		end
		mission.cast()
		local art = HeroArt.of(hero.info.defId, hero.info.ascended, hero.info.skin)
		FighterView.ultimatePose(hero, BattleConfig.ULTIMATE_PAUSE + CUT_IN_POSE_EXTRA)
		SoundPlayer.play("battle_ult_cutin", { force = true })
		CutIn.play(cutInLayer, {
			title = HeroStats.ultimateOf(hero.info.defId, hero.info.ascended).name,
			subtitle = HeroStats.displayName(hero.info.defId, hero.info.ascended),
			color = Skins.color(hero.info.defId, hero.info.skin),
			duration = BattleConfig.ULTIMATE_PAUSE,
			picture = if art then art.card.image else nil,
			pictureSize = if art then art.card.size else nil,
		})
	end

	-- An enemy's special (EnemyDefinitions). A call for backup (the Lookout's) shows its buff at every
	-- standing enemy's feet; any other flashes and shakes the screen, with the enemy's fan of cards
	-- (Cowseye's) if its sheet has one. Its hits come as their own Hit events (onHit), which show
	-- its card or slam. A boss's special is its ultimate (after its cut-in, onBossUltimateStart): as
	-- its shots land, an ultimate's impact goes off on the heroes (on its own side when it only helps
	-- that), with the comic word of the hero's ultimate for a hero fighting as a boss.
	local function onEnemySpecial(view: FighterView)
		SoundPlayer.playEnemySpecial(view.info.defId)
		FighterView.ultimatePose(view, ULTIMATE_POSE_TIME)
		local pieces = enemyPieces(view)
		local buff = pieces.buff
		if buff then
			for _, ally in fighters do
				if ally.info.side == "Enemy" and ally.alive then
					Effects.impact(effectLayer, buff.image, buff.size, FighterView.feet(ally), BOTTOM, ENEMY_BUFF_TIME)
				end
			end
			return
		end
		local fan = pieces.fan
		if fan then
			Effects.impact(effectLayer, fan.image, fan.size, FighterView.front(view), CENTER, ULTIMATE_IMPACT_TIME)
		end
		if not view.boss then
			Effects.flash(effectLayer, Color3.new(1, 1, 1), FLASH_TIME)
			shake()
			return
		end
		local definition = EnemyDefinitions[view.info.defId]
		local heroId = if definition then definition.hero else nil
		local kind = if heroId then HeroDefinitions[heroId].ultimate.kind else nil
		-- It lands on the heroes, unless all it does is help its own side (a support hero's boss form).
		local special = if definition then definition.special else nil
		local onHeroes = special == nil or special.hit ~= nil
		for _, given in if special then special.statuses else {} do
			if given.to ~= "Allies" then
				onHeroes = true
			end
		end
		-- When its shots land (onHit flies them for ENEMY_CARD_TIME).
		task.delay(ENEMY_CARD_TIME / speed, function()
			if fighters[view.info.id] == view then
				bigImpact(sideCenter(if onHeroes then "Hero" else "Enemy"), view.color, kind)
			end
		end)
	end

	local function onUltimate(
		id: number,
		cutting: boolean?,
		cast: CelestialScenes.Cast?,
		judgement: boolean?,
		copied: number?,
		hand: string?
	)
		local hero = fighters[id]
		if hero == nil then
			return
		end
		-- The Titan's initial cast has no hits. A later Ruin cue selects
		-- the heroes still present and respects shields applied meanwhile.
		if hero.info.defId == "RaidGauntletTitan" then
			RaidFinales.charge(effectLayer, hero, fighters)
			return
		end
		-- Emperor's Verdict bursts later too (its cue), but Doom's Judgement is a scene as any boss's.
		if hero.info.defId == "EmperorGodBoss" then
			if stage and stage.raidState and stage.raidState.part < 3 then
				EmperorScenes.verdict(groundLayer, sideCenter("Hero"))
				return
			end
			EmperorScenes.hold(groundLayer)
		end
		-- Dunphy's rockets go up now and come down with cues of their own.
		if BossFightScenes.has(hero.info.defId) and BossFightScenes.cast(groundLayer) then
			return
		end
		-- Custom boss scenes hold their hits until the animation lands.
		if cast == nil and hero.info.side == "Enemy" and BossScenes.has(hero.info.defId) then
			local state = if stage then stage.originState or stage.worldState or stage.raidState else nil
			local staged = if stage and stage.raidState then stage.raidState.staged else nil
			cast = { awakened = state ~= nil and state.twisted, count = if staged then staged.count else 0 }
		end
		if cast and hero.art then
			SoundPlayer.playUltimateCast(hero.info.defId)
			pendingLeap = {
				hero = hero,
				kind = "Scene",
				sceneKind = hero.info.defId,
				celestial = cast,
				judgement = judgement,
				targets = {},
				hits = {},
				hitTargets = {},
				hitSuits = {},
				hitPasses = {},
				heals = {},
			}
			return
		end
		if hero.info.side ~= "Hero" then
			onEnemySpecial(hero)
			return
		end
		local kind = ultimateOf(hero).kind
		stunArt = nil
		if kind == "LimboStep" and not cutting then
			-- The opening hold has no Hit. Its later cue starts the sword scene.
			FighterView.ultimatePose(hero, 0.55)
			SoundPlayer.playUltimateCast(kind)
			return
		end
		if SCENES[kind] and hero.art ~= nil then
			-- Its hits show as its scene plays (playScene), once the batch is done.
			FighterView.ultimatePose(hero, ULTIMATE_POSE_TIME)
			local pieces = FighterView.ultimatePieces(hero)
			local web = pieces.web or pieces.stuck
			if web then
				-- Web Barrage's binding frames the enemy's hips.
				stunArt = { art = web, place = if kind == "WebBarrage" then Vector2.new(0.42, 0.82) else nil }
			end
			if kind == "TimeRift" and pieces.clock and pieces.tick then
				stunArt = { art = pieces.clock, ring = pieces.tick }
			elseif kind == "MindLock" and pieces.brain then
				stunArt = { art = pieces.brain, hover = true }
			elseif kind == "IronSphere" and pieces.weight and pieces.bootRing then
				stunArt = { art = pieces.weight, bootRing = pieces.bootRing }
			end
			if kind == "ElasticWall" then
				shieldArt = pieces.rim
				shieldTransparency = nil
				shieldBrace = true
				shieldHidden = false
				braceGlint = pieces.glint
			elseif kind == "BusterBarrier" then
				shieldArt = nil
				shieldTransparency = nil
				shieldBrace = false
				shieldHidden = true
			elseif kind == "ReactorBarrier" or kind == "ShieldOfTheSeraphim" then
				shieldArt = pieces.dome
				shieldTransparency = if kind == "ShieldOfTheSeraphim" then 0.67 else nil
				shieldBrace = false
				shieldHidden = false
			elseif kind == "PulseOverdrive" then
				boostArt = pieces.tile
				boostMeter = pieces.meter
				boostGlint = pieces.glint
			elseif kind == "Mirage" then
				winkArt = pieces.wink
			elseif kind == "ForceBubbles" then
				shellArt = pieces.shell
				local rims = { pieces.leftRim, pieces.rightRim, pieces.lowLeftRim, pieces.lowRightRim }
				shardArt = if #rims == 4 then rims else nil
			elseif kind == "FieldOrders" then
				local arcs = { pieces.receiver1, pieces.receiver2, pieces.receiver3 }
				receiverArt = if #arcs == 3 then arcs else nil
			elseif kind == "RadiantAegis" then
				-- Broken golden rings frame the heroes while Guard lasts.
				shieldArt = pieces.dome
				shieldTransparency = RADIANT_DOME_TRANSPARENCY
				shieldBrace = false
				shieldHidden = false
				boostArt = pieces.glyph
				boostMeter = nil
			end
			pendingLeap = {
				hero = hero,
				hand = hand,
				mirror = if copied then fighters[copied] else nil,
				kind = "Scene",
				sceneKind = kind,
				targets = {},
				hits = {},
				hitTargets = {},
				hitSuits = {},
				hitPasses = {},
				heals = {},
			}
			return
		end
		local inPlace = kind == "TendrilEruption" or kind == "QuantumQuake"
		FighterView.ultimatePose(hero, if inPlace then ERUPTION_POSE_TIME else ULTIMATE_POSE_TIME)
		if kind == "ShieldWall" then
			-- It goes off on his own team.
			shieldArt = nil
			shieldBrace = false
			shieldHidden = false
			ultimateImpact(hero, sideCenter("Hero"))
			return
		elseif kind == "WebTrap" then
			local web = FighterView.effect(hero)
			stunArt = if web then { art = web } else nil
		elseif
			(
				kind == "RageSmash"
				or kind == "BoulderCrash"
				or kind == "ShieldCharge"
				or kind == "TendrilEruption"
				or kind == "FeralLunge"
				or kind == "QuantumQuake"
				or kind == "TitaniumHaymaker"
			) and hero.art ~= nil
		then
			-- The impact comes when he lands (or his tendrils or shockwave reach the enemies).
			pendingLeap = {
				hero = hero,
				kind = kind :: LeapKind,
				targets = {},
				hits = {},
				hitTargets = {},
				hitSuits = {},
				hitPasses = {},
				heals = {},
			}
			return
		elseif kind == "Unibeam" then
			-- The impact comes when the beam lands.
			return
		end
		ultimateImpact(hero, sideCenter("Enemy"))
	end

	-- Plays the ultimate waiting for its hits: the hero goes to the enemies he hits, and their hits
	-- and stuns show as he lands, with his ground smash, boulder landing, shield impact or claw
	-- marks. Rage Smash and Boulder Crash land in the middle of them; Shield Charge runs into the
	-- front one; Feral Lunge jumps at the one it hits. Tendril Eruption stays home and sends his
	-- tendrils instead, and Quantum Quake his shockwave.
	-- A fighter as a FighterScene spot, where it stands now.
	local function spotOf(view: FighterView): FighterScene.Spot
		return {
			center = FighterView.center(view),
			feet = FighterView.feet(view),
			root = view.root,
			boss = view.boss,
			body = if view.held then nil else view.body,
			overhead = if view.held then nil else view.overhead,
			width = view.root.Size.X.Scale,
			height = view.height,
			role = if view.info.side == "Hero" then HeroDefinitions[view.info.defId].role else nil,
		}
	end

	-- Plays a Fighter's ultimate: hands its hits to its scene module, which lands each when its
	-- animation gets there (with the target's stun, if the ultimate stuns).
	-- Each hero's newest scene: an older scene's timeout must not show the hero again in the middle
	-- of a newer one (the TEST LAB can fire twice within SCENE_TIMEOUT).
	local latestScene: { [FighterView]: {} } = {}
	local function playScene(leap: Leap)
		local hero = leap.hero
		local sceneKind = leap.sceneKind or ""
		local sceneToken = {}
		latestScene[hero] = sceneToken
		local module = SCENES[sceneKind]
		local cast = leap.celestial
		local boss = if cast then BossRushDefinitions.find(sceneKind) else nil
		local customBoss = cast ~= nil and boss == nil and BossScenes.has(sceneKind)
		local fallbackSide: BattleTypes.Side = if cast then "Hero" else "Enemy"
		local impacted = module ~= nil and module.impactLater == true
		local function impact(focus: UDim2)
			if impacted or fighters[hero.info.id] ~= hero then
				return
			end
			impacted = true
			if boss then
				bigImpact(focus, hero.color, nil, boss)
			elseif customBoss then
				bigImpact(
					focus,
					hero.color,
					nil,
					{ id = sceneKind, word = if leap.judgement then "FALL!" else BossScenes.word(sceneKind) }
				)
			else
				ultimateImpact(hero, focus)
			end
		end
		local healed = false
		local function heal()
			if healed then
				return
			end
			healed = true
			if not cast then
				SoundPlayer.playUltimateHeal(sceneKind)
			end
			for _, showHeal in leap.heals do
				showHeal()
			end
		end
		local idle = FighterView.poseImage(hero, "Idle")
		local attack = FighterView.poseImage(hero, "Attack")
		local ultimatePose = FighterView.poseImage(hero, "Ultimate")
		local noHits = module ~= nil and module.noHits == true
		if
			(module == nil and not boss and not customBoss)
			or (#leap.hits == 0 and not noHits)
			or idle == nil
			or attack == nil
			or ultimatePose == nil
		then
			for _, landHit in leap.hits do
				landHit()
			end
			heal()
			impact(sideCenter(fallbackSide))
			return
		end
		local targets: { FighterView } = {}
		local spots: { FighterScene.Spot } = {}
		local hits: { FighterScene.Hit } = {}
		for index, landHit in leap.hits do
			local view = leap.hitTargets[index]
			local number = table.find(targets, view)
			if number == nil then
				table.insert(targets, view)
				local spot = spotOf(view)
				if sceneKind == "RaidMadRobot" and leap.marked then
					spot.shieldBurned = leap.marked[view.info.id]
				end
				table.insert(spots, spot)
				number = #targets
			end
			local landed = false
			local dealer = if leap.hitFrom then fighters[leap.hitFrom[index]] else nil
			table.insert(hits, {
				by = if dealer
					then {
						spot = spotOf(dealer),
						look = FighterView.look(dealer),
						strike = function()
							FighterView.attack(dealer, ATTACK_POSE_TIME)
						end,
					}
					else nil,
				spot = spots[number],
				target = number,
				suit = leap.hitSuits[index],
				pass = leap.hitPasses[index],
				damage = if leap.hitDamage then leap.hitDamage[index] else nil,
				restore = if leap.returnHeals then leap.returnHeals[index] else nil,
				land = function()
					if landed then
						return
					end
					landed = true
					SoundPlayer.playUltimateHit(sceneKind, index)
					landHit()
					local id = view.info.id
					local pass = leap.hitPasses[index]
					if
						stunsOnLanding[id]
						and (sceneKind ~= "ShockChain" or index == #leap.hits)
						and (sceneKind ~= "Worldbreaker" or pass == 3)
						and (sceneKind ~= "CrimsonGaze" or pass == 3)
						and (sceneKind ~= "UnibeamOverdrive" or pass == 4)
					then
						stunsOnLanding[id] = nil
						if fighters[id] == view then
							FighterView.setStunned(view, true, stunArt)
						end
					end
					flushStatuses(view)
				end,
			})
		end
		local allies = {}
		local team = {}
		local enemyFront = math.huge
		local screenEnemies = {}
		for _, view in fighters do
			if view.info.side == "Enemy" and view.alive then
				if
					(
						(leap.marked and leap.marked[view.info.id])
						or (module ~= nil and module.onScreen)
						or sceneKind == "FishbowlDrones"
						or sceneKind == "PhoenixForce"
						or sceneKind == "ForceBubbles"
						or sceneKind == "FrozenMoment"
						or sceneKind == "Mimic"
						or sceneKind == "VibraniumAbsorption"
						or sceneKind == "HellfireJudgment"
						or sceneKind == "SovereignStorm"
						or sceneKind == "DreadPact"
						or sceneKind == "EdenLullaby"
						or sceneKind == "IllusionDome"
						or sceneKind == "Yggdrasil"
						or sceneKind == "DuneTitan"
					) and FighterView.arenaX(view) <= BattleConfig.ARENA_WIDTH
				then
					table.insert(screenEnemies, spotOf(view))
				end
				enemyFront = math.min(enemyFront, view.root.Position.X.Scale - view.root.Size.X.Scale / 2)
			elseif view.info.side == "Hero" then
				local spot = spotOf(view)
				if sceneKind == "Yggdrasil" then
					spot.attackPose = FighterView.poseImage(view, "Attack")
				end
				local x = if leap.revivals then leap.revivals[view.info.id] else nil
				if x then
					-- The body can still be lying at the end of a dash. Aim at its return point.
					spot.feet = FighterView.reviveFeet(view, x)
					spot.center = spot.feet - UDim2.fromScale(0, spot.height / 2)
				end
				table.insert(team, spot)
				if view ~= hero and (view.alive or x ~= nil) then
					table.insert(allies, spot)
				end
			end
		end
		local mirror = leap.mirror
		local reflected = if mirror then HeroArt.of(mirror.info.defId, mirror.info.ascended, mirror.info.skin) else nil
		local scene: FighterScene.Scene = {
			hand = leap.hand,
			skin = hero.info.skin,
			mirrorIcon = if reflected then FighterView.imageArt(reflected.icon, 0.96) else nil,
			mirrorColor = if mirror then mirror.color else nil,
			source = hero.info.id,
			waveOver = leap.waveOver,
			shake = shake,
			effectLayer = effectLayer,
			groundLayer = groundLayer,
			pieces = FighterView.ultimatePieces(hero),
			color = hero.color,
			hero = spotOf(hero),
			heroFront = FighterView.front(hero),
			onHero = function(at: Vector2): UDim2
				local feet = FighterView.feet(hero)
				return UDim2.fromScale(feet.X.Scale + hero.root.Size.X.Scale * at.X, feet.Y.Scale - hero.height * at.Y)
			end,
			poses = {
				idle = idle,
				attack = attack,
				ultimate = ultimatePose,
				down = FighterView.poseImage(hero, "Down"),
			},
			hits = hits,
			targets = spots,
			enemyFront = enemyFront,
			screenEnemies = screenEnemies,
			openingHits = if cast then #spots else ultimateOf(hero).hits or 1,
			allies = allies,
			team = team,
			home = function(): UDim2
				return FighterView.feet(hero)
			end,
			setHidden = function(hidden: boolean, flyer: FighterScene.Flyer?)
				if latestScene[hero] == sceneToken then
					FighterView.setHidden(hero, hidden, flyer)
				end
			end,
			fade = function(transparency: number, duration: number)
				FighterView.fade(hero, transparency, duration)
			end,
			holdPose = function(seconds: number)
				FighterView.ultimatePose(hero, seconds)
			end,
			heal = heal,
			impact = impact,
			look = function(index: number): FighterScene.Look?
				local view = targets[index]
				return if view then FighterView.look(view) else nil
			end,
			glitch = function(index: number, duration: number)
				local view = targets[index]
				if view and fighters[view.info.id] == view then
					SoundPlayer.play("ult_glitch_erase")
					FighterView.glitch(view, duration)
				end
			end,
			knockBack = function(index: number, distance: number?)
				local view = targets[index]
				if view and fighters[view.info.id] == view then
					FighterView.knockBack(view, if cast then -1 else 1, distance)
				end
			end,
		}
		local ok, problem = pcall(function()
			if cast and boss then
				CelestialScenes.play(scene, boss, cast)
			elseif leap.judgement then
				Pillars.fall(scene)
			elseif cast and customBoss then
				BossScenes.play(scene, sceneKind, cast)
			else
				if sceneKind ~= "LimboStep" then
					SoundPlayer.playUltimateCast(sceneKind)
				end
				module.play(scene)
			end
		end)
		if leap.waveOver and sceneKind == "DetonatorPunch" then
			DetonatorPunch.clear(effectLayer)
		end
		if stageDone then
			-- The stage ended in the cast's own step: nothing would end what lasts.
			UltimateCatalog.releaseLasting(effectLayer)
		end
		if not ok then
			warn(`{leap.sceneKind} failed: {problem}`)
		end
		-- On the scene's clock: SCENE_TIMEOUT at 1x, a third of it at 3x.
		SceneClock.delay(if ok then SCENE_TIMEOUT else 0, function()
			for _, hit in hits do
				hit.land()
			end
			heal()
			impact(sideCenter(fallbackSide))
			-- (`stays`: he comes back when what he became is over, not here.)
			local stays = module ~= nil and module.stays == true and ok
			if fighters[hero.info.id] == hero and hero.alive and latestScene[hero] == sceneToken and not stays then
				latestScene[hero] = nil
				FighterView.setHidden(hero, false)
				FighterView.fade(hero, 0, 0.1)
			end
		end)
	end

	local function playPendingLeap()
		local leap = pendingLeap
		pendingLeap = nil
		if leap == nil then
			return
		end
		-- A removal without a matching hit must still reach the view.
		if leap.shieldDrops then
			for _, removals in leap.shieldDrops do
				for _, remove in removals do
					remove()
				end
			end
		end
		if leap.kind == "Scene" then
			playScene(leap)
			return
		end
		-- Each hit shows once, and by SCENE_TIMEOUT at the latest: an enemy felled by a hit that never
		-- shows would stand there for good (see incoming).
		for index, landHit in leap.hits do
			local landed = false
			leap.hits[index] = function()
				if not landed then
					landed = true
					landHit()
				end
			end
		end
		SceneClock.delay(SCENE_TIMEOUT, function()
			for _, landHit in leap.hits do
				landHit()
			end
		end)
		local hero = leap.hero
		local pieces = FighterView.ultimatePieces(hero)
		local charge = leap.kind == "ShieldCharge"
		local lunge = leap.kind == "FeralLunge"
		local haymaker = leap.kind == "TitaniumHaymaker"
		-- Shield Charge: where the shield meets the front enemy, and how far its shockwave rolls.
		-- Feral Lunge: the middle of the enemy he jumps at.
		local contact: UDim2? = nil
		local clawTip: UDim2? = nil
		local farX = 0
		local function land(ground: UDim2?)
			for _, landHit in leap.hits do
				landHit()
			end
			if fighters[hero.info.id] ~= hero then
				-- The battle was reloaded meanwhile.
				return
			end
			for _, target in leap.targets do
				local id = target.info.id
				if stunsOnLanding[id] then
					stunsOnLanding[id] = nil
					if fighters[id] == target then
						FighterView.setStunned(target, true)
					end
				end
				flushStatuses(target)
			end
			-- And the hero's own (Rage Smash's Taunt, Shield Charge's Guard, Feral Lunge's Regen).
			flushStatuses(hero)
			if ground then
				if leap.kind == "RageSmash" then
					GroundSmash.play(groundLayer, effectLayer, pieces, ground)
				elseif leap.kind == "BoulderCrash" then
					BoulderCrash.play(effectLayer, pieces, ground)
				elseif charge and contact then
					ShieldCharge.play(effectLayer, pieces, contact, ground, farX)
				elseif lunge and contact then
					local tip = clawTip
					if tip and pieces.reach then
						local trail = FighterScene.stretch(effectLayer, "ClawReach", pieces.reach, tip, contact, 1, 1)
						FighterScene.fade(trail, 0.17, 0.05)
						SceneClock.delay(0.23, trail.Destroy, trail)
					end
					FeralLunge.play(effectLayer, pieces, contact)
				elseif haymaker and contact then
					TitaniumHaymaker.play(effectLayer, pieces, contact, ground)
				end
			end
			if charge then
				for _, target in leap.targets do
					if fighters[target.info.id] == target then
						FighterView.knockBack(target, 1)
					end
				end
			end
			ultimateImpact(hero, contact or ground or sideCenter("Enemy"))
		end
		if leap.kind == "QuantumQuake" then
			-- He stays in his place, giant, and stomps. The shockwave goes through every enemy on the
			-- screen (one already stunned too, though its stun isn't new), and each one's damage and
			-- new stun show as it gets there.
			local reached = table.clone(leap.targets)
			for _, view in fighters do
				if
					view.info.side == "Enemy"
					and view.alive
					and not table.find(reached, view)
					and FighterView.feet(view).X.Scale <= 1
				then
					table.insert(reached, view)
				end
			end
			local spots = {}
			for _, target in reached do
				table.insert(spots, FighterView.feet(target))
			end
			local impacted = false
			local function impact()
				if impacted or fighters[hero.info.id] ~= hero then
					return
				end
				impacted = true
				ultimateImpact(hero, sideCenter("Enemy"))
			end
			local feet = FighterView.feet(hero)
			local stomp = UDim2.fromScale(FighterView.front(hero).X.Scale, feet.Y.Scale)
			SoundPlayer.playUltimateCast("QuantumQuake")
			QuantumQuake.play(groundLayer, effectLayer, pieces, stomp, spots, function(index)
				SoundPlayer.playUltimateHit("QuantumQuake", index)
				local target = reached[index]
				for contact, landHit in leap.hits do
					if leap.hitTargets[contact] == target then
						landHit()
					end
				end
				local id = target.info.id
				if stunsOnLanding[id] then
					stunsOnLanding[id] = nil
					if fighters[id] == target then
						FighterView.setStunned(target, true)
					end
				end
				flushStatuses(target)
				impact()
			end)
			if #spots == 0 then
				impact()
			end
			return
		end
		local landPose = FighterView.poseImage(hero, "Ultimate")
		if landPose == nil or #leap.targets == 0 then
			land(nil)
			return
		end
		local x, y = 0, 0
		for _, target in leap.targets do
			local feet = FighterView.feet(target)
			x += feet.X.Scale
			y += feet.Y.Scale
		end
		local count = #leap.targets
		local landing = UDim2.fromScale(x / count, y / count)
		if leap.kind == "TendrilEruption" then
			-- He stays in his place; the ripple runs from his front foot to the front enemy, and the
			-- hits show as the tendrils come up under them.
			local front = leap.targets[1]
			for _, target in leap.targets do
				if FighterView.feet(target).X.Scale < FighterView.feet(front).X.Scale then
					front = target
				end
			end
			local feet = FighterView.feet(hero)
			local start = UDim2.fromScale(FighterView.front(hero).X.Scale, feet.Y.Scale)
			SoundPlayer.playUltimateCast("TendrilEruption")
			TendrilEruption.play(effectLayer, pieces, start, FighterView.feet(front), function()
				local spots = {}
				for _, target in leap.targets do
					if fighters[target.info.id] == target then
						table.insert(spots, FighterView.feet(target))
					end
				end
				return spots
			end, function()
				land(landing)
			end)
			return
		end
		if lunge or haymaker then
			-- He lands just in front of it, claws (or fist) in it.
			local target = leap.targets[1]
			local feet = FighterView.feet(target)
			local gap = (hero.root.Size.X.Scale + target.root.Size.X.Scale)
				/ 2
				* (if lunge then LUNGE_GAP else HAYMAKER_GAP)
			local landingX = feet.X.Scale - gap
			if lunge then
				-- The highest-HP target can be behind other enemies. Carry the
				-- slash past them instead of planting the hero on their heads.
				local clear = landingX
				for _, other in fighters do
					if other ~= target and other.info.side == "Enemy" and other.alive then
						local left = FighterView.feet(other).X.Scale - other.root.Size.X.Scale / 2
						clear = math.min(clear, left - hero.root.Size.X.Scale * 0.65)
					end
				end
				if clear < landingX then
					landingX = clear
					clawTip = FighterScene.fromFeet(
						UDim2.fromScale(landingX, feet.Y.Scale),
						hero.height,
						Vector2.new(0.55, 0.26)
					)
				end
			end
			landing = UDim2.fromScale(landingX, feet.Y.Scale)
			contact = FighterView.center(target)
		end
		if charge then
			-- He stops with his shield against the front enemy, and the shockwave rolls on to the
			-- farthest one.
			local front = leap.targets[1]
			for _, target in leap.targets do
				farX = math.max(farX, FighterView.feet(target).X.Scale)
				if FighterView.feet(target).X.Scale < FighterView.feet(front).X.Scale then
					front = target
				end
			end
			local frontFeet = FighterView.feet(front)
			local gap = (hero.root.Size.X.Scale + front.root.Size.X.Scale) / 2 * CHARGE_OVERLAP
			landing = UDim2.fromScale(frontFeet.X.Scale - gap, frontFeet.Y.Scale)
			local middle = FighterView.center(front)
			contact = UDim2.fromScale(frontFeet.X.Scale - front.root.Size.X.Scale * 0.3, middle.Y.Scale)
		end
		-- Boulder Crash: curled up the whole way, dropping from the sky with his streaks behind
		-- him. Rage Smash: a leaping punch, landing fist first, and a hop back standing. Shield
		-- Charge: low behind his shield the whole way there, with his trail behind him, and a hop
		-- back standing. Feral Lunge: a leap with his claws out in front of him the whole way, and a hop
		-- back standing. Titanium Haymaker: a shoulder-first charge with his trail behind him, landing
		-- on his punch, and a hop back standing.
		local crash = leap.kind == "BoulderCrash"
		local flyPose = if crash or charge or lunge or haymaker then landPose else FighterView.poseImage(hero, "Attack")
		local returnPose = if crash then landPose else FighterView.poseImage(hero, "Idle")
		local hitPose = if haymaker then FighterView.poseImage(hero, "Attack") else nil
		FighterView.setHidden(hero, true)
		SoundPlayer.playUltimateCast(leap.kind)
		HeroLeap.play(effectLayer, {
			style = if crash then "Drop" elseif charge or haymaker then "Charge" else "Jump",
			onFlyer = if lunge
				then function(frame: Frame, picture: ImageLabel)
					FighterView.setHidden(hero, true, { frame = frame, picture = picture })
				end
				else nil,
			flyPose = flyPose or landPose,
			landPose = hitPose or landPose,
			returnPose = returnPose or landPose,
			trail = if crash then pieces.streaks elseif charge or haymaker then pieces.trail else nil,
			from = FighterView.feet(hero),
			landing = landing,
			home = function()
				return FighterView.feet(hero)
			end,
			onImpact = function()
				land(landing)
			end,
			onDone = function()
				FighterView.setHidden(hero, false)
			end,
		})
	end

	local function onTeamBoost(active: boolean)
		teamBoost = active
		for _, view in fighters do
			if view.info.side == "Hero" then
				FighterView.setBoost(view, active, boostArt, boostMeter)
			end
		end
	end

	local function onTeamDodge(active: boolean)
		teamDodge = active
		for _, view in fighters do
			if view.info.side == "Hero" then
				FighterView.setDecoy(view, active)
			end
		end
	end

	local function onTeamHaste(active: boolean)
		teamHaste = active
		for _, view in fighters do
			if view.info.side == "Hero" then
				FighterView.setReceiver(view, active, receiverArt)
			end
		end
	end

	-- An attack missed: the attack plays, and a decoy (Trickster's Mirage) takes it with a MISS, or
	-- it's a plain MISS on a fighter without one.
	local function onMiss(sourceId: number, targetId: number, ducked: boolean?)
		local target = fighters[targetId]
		if target == nil then
			return
		end
		if ducked then
			-- The ultimate plays as always, but all of it goes over his head (Dunphy).
			local function over()
				SoundPlayer.play("hit_miss")
				Effects.number(
					effectLayer,
					FighterView.center(target) - UDim2.fromScale(0, target.height * 0.3),
					"DUCKED",
					MISS_COLOR,
					false
				)
			end
			local leap = pendingLeap
			if leap and leap.hero.info.id == sourceId then
				queueContact(leap, target, over)
			else
				over()
			end
			return
		end
		local cue = caught[sourceId]
		caught[sourceId] = nil
		local striker = fighters[sourceId]
		if cue and striker then
			if cue == "WallBlock" or cue == "CrystalHit" or cue == "LiftMiss" then
				-- It burns up in the wall between them (NoFlyZone draws it), or hits the crystal (DoNotTouch).
				FighterView.attack(striker, ATTACK_POSE_TIME / speed)
				SoundPlayer.playEnemyAttack(striker.info.defId, striker.info.ranged, speed)
			elseif cue == "ArmorHit" then
				-- The enemy he holds in front of him takes it.
				showAttack(striker, target, function()
					SoundPlayer.play("hit_blocked", { volume = 0.7 })
				end, false)
			else
				-- It goes into the door in front of it.
				FighterView.attack(striker, ATTACK_POSE_TIME / speed)
			end
			return
		end
		local function land()
			if fighters[targetId] ~= target then
				return
			end
			local attacker = fighters[sourceId]
			local direction = if attacker and FighterView.arenaX(attacker) < FighterView.arenaX(target) then -1 else 1
			local decoyAt = FighterView.decoyMiss(target, direction, winkArt)
			SoundPlayer.play(if decoyAt then "hit_mirage_dodge" else "hit_miss")
			local at = decoyAt or FighterView.center(target)
			Effects.number(effectLayer, at, "MISS", MISS_COLOR, false)
		end
		local attacker = fighters[sourceId]
		if attacker then
			showAttack(attacker, target, land, false)
		else
			land()
		end
	end

	-- A hero's force bubble changed: it went up (when its ultimate's scene says), soaked an attack
	-- (dented, or broken if the attack came through), or ran out.
	local function onBarrier(event: { id: number, amount: number, source: number?, blocked: boolean? })
		local view = fighters[event.id]
		if view == nil then
			return
		end
		local id, amount = event.id, event.amount
		bubbleLeft[id] = amount
		local sourceId = event.source
		if sourceId == nil then
			if amount <= 0 then
				SoundPlayer.play("bubble_pop")
				FighterView.popBubble(view, shardArt)
				return
			end
			local function show()
				if (bubbleLeft[id] or 0) > 0 and fighters[id] == view then
					FighterView.setBubble(view, true, shellArt)
				end
			end
			local leap = pendingLeap
			if leap and leap.kind == "Scene" and not leap.waveOver then
				table.insert(leap.heals, show)
			else
				show()
			end
			return
		end
		if not event.blocked then
			-- The rest of the hit comes through: its Hit event lands it and breaks the bubble.
			popsOnHit[id] = true
			return
		end
		local attacker = fighters[sourceId]
		-- The pet's shield may have soaked it too (onPetShield adds to extra).
		local soak = { id = id, source = sourceId, landed = false, extra = {} }
		lastSoak = soak
		local function land()
			soak.landed = true
			if fighters[id] ~= view then
				return
			end
			if amount <= 0 then
				SoundPlayer.play("bubble_pop")
				FighterView.popBubble(view, shardArt)
			else
				SoundPlayer.play("hit_blocked")
				local direction = if attacker and FighterView.arenaX(attacker) < FighterView.arenaX(view) then -1 else 1
				FighterView.squeezeBubble(view, direction)
			end
			for _, more in soak.extra do
				more()
			end
		end
		local pending = pendingLeap
		if raidContacts[id] == sourceId then
			raidContacts[id] = nil
			land()
		elseif pending and pending.celestial and pending.hero == attacker then
			queueContact(pending, view, land)
		elseif attacker then
			showAttack(attacker, view, land, false)
		else
			land()
		end
	end

	local function onTeamShield(active: boolean)
		teamShield = active
		for _, view in fighters do
			if view.info.side == "Hero" then
				FighterView.setShield(view, active and not shieldHidden, shieldArt, shieldTransparency, shieldBrace)
			end
		end
	end

	-- The pet's skill pieces: the shield marker its scene keeps on heroes, sized as its module says.
	local function showPetShield(view: FighterView)
		local module, shown = petModule, pet
		local marker = if module then module.shieldMarker else nil
		if marker == nil or shown == nil or not view.alive or (petShieldLeft[view.info.id] or 0) <= 0 then
			return
		end
		local piece = PetView.pieces(shown)[marker.piece]
		local art =
			PetScene.scaled(piece, if piece then marker.height * PetScene.HERO_HEIGHT / piece.size.Y.Scale else 1)
		if art then
			PetMarkers.setShield(view, art)
		end
	end

	-- What floats over an enemy the pet's skill stunned (its module's stunMarker), hovering.
	local function petStunArt(): FighterView.StunArt?
		local module, shown = petModule, pet
		local name = if module then module.stunMarker else nil
		local piece = if name and shown then PetView.pieces(shown)[name] else nil
		return if piece then { art = piece, hover = true } else nil
	end

	-- A heal from the pet's skill, as it lands: the HP the battle gave, unless newer HP came since
	-- (which counts the heal already).
	local function showPetHeal(
		view: FighterView,
		heal: { hp: number, gain: number, revived: boolean, x: number, count: number }
	)
		local id = view.info.id
		if heal.revived then
			onHeal(id, heal.hp, true, heal.x)
			return
		end
		if not view.alive then
			return
		end
		local hp = if hpChanges[id] == heal.count then heal.hp else latestHp[id] or heal.hp
		FighterView.heal(view, hp)
		BattleHud.setHeroHp(hud, id, hp)
		if heal.gain > 0 then
			SoundPlayer.play("combat_heal")
			Effects.number(effectLayer, FighterView.center(view), `+{heal.gain}`, HEAL_COLOR, false)
		end
	end

	-- The fighter a step reaches, added to it the first time.
	local function petContact(step: PetStep, id: number): PetContact?
		local contact = step.byId[id]
		if contact == nil then
			local view = fighters[id]
			if view == nil then
				return nil
			end
			contact = {
				view = view,
				hits = {},
				stun = false,
				resist = false,
				heal = nil,
				energy = false,
				shield = false,
				statuses = {},
			}
			step.byId[id] = contact
			table.insert(step.contacts, contact)
		end
		return contact
	end

	-- Holds what an event does to a fighter a held step reaches (its hit, stun, RESIST, status, heal,
	-- energy or pet shield) until the step's scene lands it, and says whether it did. `ours` says
	-- whether a Hit is the step's own (the pet's, or a gear ability wearer's). With `open`, a fighter
	-- the step doesn't have yet joins it (a gear ability's steps don't list theirs ahead).
	local function holdInStep(step: PetStep, event: BattleEvent, ours: boolean, open: boolean): boolean
		if event.kind == "Hit" then
			if not ours then
				return false
			end
			local contact = petContact(step, event.target)
			if contact then
				local view = contact.view
				local damage, hpAfter = event.damage, event.hp
				local lift = #contact.hits * PET_NUMBER_STEP
				-- Until it lands, it's on its way: if it kills, the enemy falls when it lands.
				view.incoming += 1
				table.insert(contact.hits, function()
					view.incoming -= 1
					if fighters[view.info.id] ~= view then
						return
					end
					FighterView.takeHit(view, hpAfter)
					showDamage(view, damage, false, false, nil, lift)
					if view.boss then
						BattleHud.setBossHp(hud, view.info.id, view.info.hp, view.info.maxHp)
					end
					if view.dying and view.incoming == 0 then
						playDeathSound(view)
						FighterView.die(view)
					end
				end)
			end
			return true
		end
		local id = if event.kind == "Stun"
				or event.kind == "Resist"
				or event.kind == "Heal"
				or event.kind == "Energy"
				or event.kind == "PetShield"
				or event.kind == "Status"
			then event.id
			else nil
		if id == nil then
			return false
		end
		local function contactOf(): PetContact?
			return if open then petContact(step, id) else step.byId[id]
		end
		if event.kind == "Stun" and event.active then
			local contact = contactOf()
			if contact then
				contact.stun = true
				return true
			end
		elseif event.kind == "Resist" then
			local contact = contactOf()
			if contact then
				contact.resist = true
				return true
			end
		elseif event.kind == "Status" and event.active then
			local contact = contactOf()
			if contact then
				table.insert(contact.statuses, event.effect)
				return true
			end
		elseif event.kind == "Heal" then
			local contact = contactOf()
			if contact then
				contact.heal = {
					hp = event.hp,
					gain = event.hp - (latestHp[id] or contact.view.info.hp),
					revived = event.revived,
					x = event.x,
					count = (hpChanges[id] or 0) + 1,
				}
				return true
			end
		elseif event.kind == "Energy" then
			local contact = contactOf()
			if contact then
				contact.energy = true
				return true
			end
		elseif event.kind == "PetShield" and event.source == nil then
			local contact = contactOf()
			if contact then
				contact.shield = true
				return true
			end
		end
		return false
	end

	-- Holds back what the pet's skill does until its scene shows it: PetSkill and PetStep start it,
	-- and the events after a PetStep are its work (its hits, stuns, heals, energy and shields) until
	-- one that isn't. Returns whether the event was taken.
	local function routePetEvent(event: BattleEvent): boolean
		if event.kind == "PetSkill" then
			local batch = petBatch or { skill = false, steps = {} }
			batch.skill = true
			petBatch = batch
			openStep = nil
			BattleHud.petFired(hud)
			SoundPlayer.playPetSkill(event.pet)
			return true
		elseif event.kind == "PetStep" then
			local batch = petBatch or { skill = false, steps = {} }
			petBatch = batch
			local definition = PetDefinitions[event.pet]
			local rule = if definition then definition.skill.steps[event.step] else nil
			local step: PetStep = {
				index = event.step,
				team = rule ~= nil and rule.target == "Team",
				contacts = {},
				byId = {},
			}
			for _, id in event.targets do
				petContact(step, id)
			end
			table.insert(batch.steps, step)
			openStep = step
			return true
		end
		local step = openStep
		if step == nil then
			return false
		end
		if event.kind == "Death" then
			-- An enemy the step killed: it falls when its last hit lands.
			return false
		end
		if holdInStep(step, event, event.kind == "Hit" and event.pet == true, false) then
			return true
		end
		openStep = nil
		return false
	end

	-- Keeps what the battle last said about each fighter (see latestHp).
	local function track(event: BattleEvent)
		if event.kind == "Hit" then
			latestHp[event.target] = event.hp
			hpChanges[event.target] = (hpChanges[event.target] or 0) + 1
			local risen = fighters[event.target]
			if risen and risen.newest then
				risen.newest = event.hp
			end
		elseif event.kind == "Heal" or event.kind == "HpCost" then
			latestHp[event.id] = event.hp
			hpChanges[event.id] = (hpChanges[event.id] or 0) + 1
		elseif event.kind == "HeroLevel" or event.kind == "Grow" then
			-- (Only growing for good brings HP with it.)
			latestHp[event.id] = event.hp or latestHp[event.id]
		elseif event.kind == "Spawn" then
			latestHp[event.fighter.id] = event.fighter.hp
			latestEnergy[event.fighter.id] = event.fighter.energy
		elseif event.kind == "Energy" then
			latestEnergy[event.id] = event.energy
		elseif event.kind == "PetShield" then
			petShieldLeft[event.id] = event.amount
		elseif event.kind == "Stun" then
			stunned[event.id] = event.active
		elseif event.kind == "Status" then
			local now = statusNow[event.id]
			if now == nil then
				now = {}
				statusNow[event.id] = now
			end
			now[event.effect] = if event.active then true else nil
		elseif event.kind == "Death" then
			statusNow[event.id] = nil
			statusOnHit[event.id] = nil
		end
	end

	-- The pet's scene for these steps.
	local function petScene(view: PetView.PetView, steps: { PetScene.Step }): PetScene.Scene
		local definition = PetDefinitions[view.petId]
		local color = SuperheroTheme.COLORS.Rarity[definition.rarity] or GOLD
		local worded = false
		return {
			effectLayer = effectLayer,
			groundLayer = groundLayer,
			pieces = PetView.pieces(view),
			color = color,
			pet = PetView.spot(view),
			front = PetView.on(view, Vector2.new(0.5, 0.6)),
			onPet = function(at: Vector2): UDim2
				return PetView.on(view, at)
			end,
			act = function(seconds: number)
				PetView.act(view, seconds)
			end,
			idlePose = function(index: number, seconds: number)
				PetView.idlePose(view, index, seconds)
			end,
			pose = function(name: string, seconds: number)
				PetView.pose(view, name, seconds)
			end,
			hop = function(height: number, duration: number)
				PetView.hop(view, height, duration)
			end,
			moveTo = function(x: number, duration: number, style: Enum.EasingStyle?)
				PetView.move(view, x, duration, style)
			end,
			home = PetView.feet(view),
			feetNow = function(): UDim2
				return PetView.on(view, Vector2.zero)
			end,
			word = function(at: UDim2)
				if not worded then
					worded = true
					Effects.impactWord(wordLayer, definition.skill.word, color, at, true)
				end
			end,
			steps = steps,
		}
	end

	-- Turns held steps into a scene's steps: each contact lands its fighter's share (its hits, then
	-- its stun, RESIST, heal, energy, shield and statuses) when the scene says, and its spot follows
	-- its fighter for `seconds`, since the battle doesn't stop while the scene plays. Also returns
	-- finish, which lands whatever the scene hasn't.
	local function heldSteps(
		held: { PetStep },
		stunArtOf: () -> FighterView.StunArt?,
		seconds: number
	): ({ PetScene.Step }, () -> ())
		local lands: { () -> () } = {}
		local steps: { PetScene.Step } = {}
		local follows: { { spot: FighterScene.Spot, view: FighterView } } = {}
		for _, build in held do
			local contacts: { PetScene.Contact } = {}
			for _, contact in build.contacts do
				local view = contact.view
				local queue = contact.hits
				local count = #queue
				local landed = false
				local function hit()
					local nextHit = table.remove(queue, 1)
					if nextHit then
						nextHit()
					end
				end
				local function land()
					if landed then
						return
					end
					landed = true
					while #queue > 0 do
						hit()
					end
					local id = view.info.id
					if fighters[id] ~= view then
						return
					end
					if contact.stun and stunned[id] and view.alive then
						FighterView.setStunned(view, true, stunArtOf())
					end
					if contact.resist then
						showResist(view)
					end
					local heal = contact.heal
					if heal then
						showPetHeal(view, heal)
					end
					if contact.energy then
						local energy = latestEnergy[id] or 0
						BattleHud.setHeroEnergy(hud, id, energy)
						FighterView.setEnergy(view, energy)
					end
					if contact.shield then
						showPetShield(view)
					end
					local now = statusNow[id] or {}
					for _, effect in contact.statuses do
						if now[effect] then
							showStatus(view, effect)
						end
					end
				end
				local spot = spotOf(view)
				table.insert(follows, { spot = spot, view = view })
				local revived = contact.heal ~= nil and contact.heal.revived
				table.insert(
					contacts,
					{ spot = spot, hits = count, hit = hit, land = land, revived = revived, id = view.info.id }
				)
				table.insert(lands, land)
			end
			table.insert(steps, { index = build.index, team = build.team, contacts = contacts })
		end
		local function finish()
			for _, land in lands do
				land()
			end
		end
		if #follows > 0 then
			local stopAt = os.clock() + seconds
			local connection: RBXScriptConnection? = nil
			connection = RunService.RenderStepped:Connect(function()
				if os.clock() > stopAt then
					if connection then
						connection:Disconnect()
					end
					return
				end
				for _, follow in follows do
					local view = follow.view
					if fighters[view.info.id] == view then
						local now = spotOf(view)
						follow.spot.center = now.center
						follow.spot.feet = now.feet
						follow.spot.width = now.width
						follow.spot.height = now.height
					end
				end
			end)
		end
		return steps, finish
	end

	-- Plays the pet's skill from this batch: its scene lands each fighter's share as it gets there,
	-- and whatever it hasn't landed by PetScene.TIMEOUT lands then.
	local function playPetSkill()
		local batch = petBatch
		petBatch = nil
		openStep = nil
		if batch == nil then
			return
		end
		local steps, finish = heldSteps(batch.steps, petStunArt, PetScene.TIMEOUT)
		local shown, module = pet, petModule
		local play = if module == nil then nil elseif batch.skill then module.play else module.step
		if shown == nil or play == nil then
			finish()
			return
		end
		local ok, problem = pcall(play, petScene(shown, steps))
		if not ok then
			warn(`[Battle] {shown.petId}'s skill failed: {problem}`)
		end
		task.delay(if ok then PetScene.TIMEOUT else 0, finish)
	end

	-- A gear ability's stuns show the usual stun art.
	local function noStunArt(): FighterView.StunArt?
		return nil
	end

	-- The scene for the ability `module` draws, fired by `view`'s piece `gearId`.
	local function abilityScene(
		view: FighterView,
		gearId: string,
		module: GearScene.Module,
		steps: { PetScene.Step }
	): GearScene.Scene
		-- The wearer's spot follows it while the scene plays, as the contacts' do.
		local hero = spotOf(view)
		local stopAt = os.clock() + GearScene.TIMEOUT
		local connection: RBXScriptConnection? = nil
		connection = RunService.RenderStepped:Connect(function()
			if os.clock() > stopAt or fighters[view.info.id] ~= view then
				if connection then
					connection:Disconnect()
				end
				return
			end
			local now = spotOf(view)
			hero.center = now.center
			hero.feet = now.feet
			hero.width = now.width
			hero.height = now.height
		end)
		local worded = false
		return {
			effectLayer = effectLayer,
			groundLayer = groundLayer,
			pieces = GearScene.pieces(module),
			color = module.color,
			gearId = gearId,
			hero = hero,
			attackPose = function(seconds: number)
				FighterView.attack(view, seconds)
			end,
			word = function(at: UDim2)
				if not worded then
					worded = true
					Effects.impactWord(wordLayer, module.word, module.color, at, true)
				end
			end,
			shrink = function(scale: number, seconds: number)
				FighterView.setScale(view, scale, GearScene.SHRINK_TIME)
				task.delay(seconds, FighterView.setScale, view, 1, GearScene.SHRINK_TIME)
			end,
			fade = function(clear: number, seconds: number)
				-- It lasts as long as the effect it shows, which runs on the battle's clock.
				local real = seconds / speed
				local change = math.min(GearScene.FADE_TIME, real / 3)
				FighterView.fade(view, clear, change)
				task.delay(real - change, FighterView.fade, view, 0, change)
			end,
			tint = function(color: Color3, seconds: number)
				FighterView.setTint(view, color)
				task.delay(seconds, function()
					-- (Unless its scene gave it another color since.)
					if view.tint == color then
						FighterView.setTint(view, nil)
					end
				end)
			end,
			has = function(effect: StatusEffects.Effect): boolean
				local now = statusNow[view.info.id]
				return fighters[view.info.id] == view and now ~= nil and now[effect] == true
			end,
			map = function(): ImageLabel?
				local layer = world:FindFirstChild("Background")
				local picture = if layer then layer:FindFirstChild("Picture", true) else nil
				return if picture and picture:IsA("ImageLabel") and picture.Visible then picture else nil
			end,
			steps = steps,
		}
	end

	-- Plays the gear abilities fired in this batch, each with its scene (Gear/AbilityScenes), which
	-- lands each fighter's share as it gets there; whatever it hasn't by GearScene.TIMEOUT lands then.
	-- A piece without a scene, or a wearer gone from the screen, lands it all at once.
	local function playAbilities()
		if #abilityBatches == 0 then
			return
		end
		local batches = table.clone(abilityBatches)
		table.clear(abilityBatches)
		openAbility = nil
		for _, batch in batches do
			local steps, finish = heldSteps(batch.steps, noStunArt, GearScene.TIMEOUT)
			local view = fighters[batch.heroId]
			local module = AbilityScenes[batch.gearId]
			if view == nil or module == nil then
				finish()
				continue
			end
			local ok, problem = pcall(module.play, abilityScene(view, batch.gearId, module, steps))
			if not ok then
				warn(`[Battle] {batch.gearId}'s ability scene failed: {problem}`)
			end
			task.delay(if ok then GearScene.TIMEOUT else 0, finish)
		end
	end

	-- The pet's shield on a hero changed: it went up outside the skill's scene, soaked an attack
	-- (stopping it whole, or with the rest coming through as a Hit), or ran out.
	local function onPetShield(event: { id: number, amount: number, source: number?, blocked: boolean? })
		local view = fighters[event.id]
		if view == nil or view.info.side ~= "Hero" then
			return
		end
		local id, amount = event.id, event.amount
		local sourceId = event.source
		if sourceId == nil then
			if amount <= 0 then
				SoundPlayer.play("bubble_pop", { volume = 0.72 })
				PetMarkers.dropShield(view)
			else
				showPetShield(view)
			end
			return
		end
		if not event.blocked then
			-- The rest of the hit comes through: its Hit event lands it (onHit).
			shieldOnHit[id] = amount
			return
		end
		local function land()
			if fighters[id] ~= view then
				return
			end
			if popsOnHit[id] then
				-- The attack broke the force bubble, and the shield stopped the rest.
				popsOnHit[id] = nil
				SoundPlayer.play("bubble_pop")
				FighterView.popBubble(view, shardArt)
			end
			SoundPlayer.play(if amount <= 0 then "bubble_pop" else "hit_blocked")
			PetMarkers.soak(view, amount <= 0)
		end
		local soak = lastSoak
		if soak and soak.id == id and soak.source == sourceId then
			if soak.landed then
				land()
			else
				table.insert(soak.extra, land)
			end
			return
		end
		local attacker = fighters[sourceId]
		local pending = pendingLeap
		if raidContacts[id] == sourceId then
			raidContacts[id] = nil
			land()
		elseif pending and pending.celestial and pending.hero == attacker then
			queueContact(pending, view, land)
		elseif attacker then
			showAttack(attacker, view, land, false)
		else
			land()
		end
	end

	-- A fighter got a status effect, had it started over, or lost it. On an ultimate's target, a new
	-- one shows when the hit lands (flushStatuses); on a hero, when the ultimate's scene gives out its
	-- heals and shields.
	local function onStatus(id: number, effect: StatusEffects.Effect, active: boolean)
		local view = fighters[id]
		if view == nil then
			return
		end
		if not active then
			local waiting = statusOnHit[id]
			if waiting then
				waiting[effect] = nil
			end
			FighterView.setStatus(view, effect, false)
			return
		end
		local leap = pendingLeap
		if leap and not leap.waveOver and view.statusIcons[effect] == nil then
			-- A fighter the ultimate hits gets its effects as the hit lands, and a hero who leaps gets
			-- his own as he lands.
			if table.find(leap.targets, view) or (view == leap.hero and leap.kind ~= "Scene") then
				-- A return or final strike can revisit an earlier target. Attach its
				-- status to the hit just received so the opening hit cannot show it early.
				local index = #leap.hits
				local contact: number? = nil
				if leap.celestial then
					-- The latest hit on this hero, including Arish's second impact.
					for i = index, 1, -1 do
						if leap.hitTargets[i] == view then
							contact = i
							break
						end
					end
				elseif leap.kind == "Scene" and index > 0 and leap.hitTargets[index] == view then
					local ultimate = ultimateOf(leap.mirror or leap.hero)
					for _, given in ultimate.statuses or {} do
						if
							given.effect == effect
							and (given.to == "Return" or given.to == "Finisher" or given.to == "LastPass")
						then
							contact = index
							break
						end
					end
				end
				if contact then
					local land = leap.hits[contact]
					leap.hits[contact] = function()
						land()
						if fighters[id] == view and view.alive and (statusNow[id] or {})[effect] then
							showStatus(view, effect)
						end
					end
					return
				end
				local waiting = statusOnHit[id]
				if waiting == nil then
					waiting = {}
					statusOnHit[id] = waiting
					task.delay(STATUS_WAIT_LIMIT, flushStatuses, view)
				end
				waiting[effect] = true
				return
			elseif leap.kind == "Scene" then
				-- Anyone else's (the team's buffs, Mirage's Blind) show when the scene says.
				table.insert(leap.heals, function()
					local now = statusNow[id]
					if fighters[id] == view and now and now[effect] then
						showStatus(view, effect)
					end
				end)
				return
			end
		end
		showStatus(view, effect)
	end

	-- A hero's passive fired: its name (or `text`, an Infinity Stone's) rises over the hero.
	local function onPassive(id: number, text: string?)
		local view = fighters[id]
		if view == nil or not view.alive then
			return
		end
		local definition = HeroDefinitions[view.info.defId]
		local passive = if definition then definition.passive else nil
		local words = text or (if passive then passive.name else nil)
		if words == nil then
			return
		end
		local now = os.clock()
		local key = `{id} {words}`
		if now - (passiveSaid[key] or -math.huge) < PASSIVE_WORD_GAP / speed then
			return
		end
		passiveSaid[key] = now
		local at = FighterView.center(view) - UDim2.fromScale(0, STATUS_WORD_LIFT * 1.6)
		local teamUp = TeamUps.of(view.info.defId)
		local color = if teamUp and teamUp.name == words then TEAM_UP_COLOR else PASSIVE_COLOR
		Effects.number(effectLayer, at, string.upper(words), color, false)
	end

	-- A hero levelled up by fighting (BattleSim.setLevels): its HP bar and card take the new HP and
	-- max HP, and LEVEL n! rises over it.
	local function onHeroLevel(id: number, level: number, hp: number, maxHp: number)
		local view = fighters[id]
		if view == nil then
			return
		end
		view.info.maxHp = maxHp
		view.info.level = level
		if view.alive then
			FighterView.heal(view, hp)
		end
		BattleHud.setHeroLevel(hud, id, level, hp, maxHp)
		SoundPlayer.play("prog_level_up")
		local at = FighterView.center(view) - UDim2.fromScale(0, STATUS_WORD_LIFT * 2.4)
		Effects.number(effectLayer, at, `LEVEL {level}!`, GOLD, true)
	end

	-- A boss resisted a hold: RESIST as the ultimate's hit lands on it (or when its scene says), or
	-- now.
	local function onResist(id: number)
		local view = fighters[id]
		if view == nil then
			return
		end
		local leap = pendingLeap
		if leap and not leap.waveOver then
			if table.find(leap.targets, view) then
				if not resistOnHit[id] then
					resistOnHit[id] = true
					task.delay(STATUS_WAIT_LIMIT, flushStatuses, view)
				end
				return
			elseif leap.kind == "Scene" then
				table.insert(leap.heals, function()
					if fighters[id] == view then
						showResist(view)
					end
				end)
				return
			end
		end
		showResist(view)
	end

	-- A Stun (or a Time stop) starts or ends: the ultimate's stun art on the fighter, shown as its hit
	-- lands if the ultimate is still to play. It stays while the other one holds the fighter.
	local function onHold(id: number, active: boolean)
		local view = fighters[id]
		if view == nil then
			return
		end
		if not active then
			local now = statusNow[id]
			if stunned[id] or (now and now.TimeStop) then
				return
			end
		end
		local leap = pendingLeap
		-- Frozen Moment stops the whole screen before its eight contacts.
		if active and leap and leap.sceneKind == "FrozenMoment" then
			FighterView.setStunned(view, true, stunArt)
			return
		end
		if active and leap and leap.kind == "QuantumQuake" and not table.find(leap.targets, view) then
			-- A stun whose damage was blocked still says the shockwave reaches this enemy.
			table.insert(leap.targets, view)
		elseif active and leap and leap.kind == "Scene" and not table.find(leap.targets, view) then
			-- A stun without damage: a hit that only stuns, for the scene.
			table.insert(leap.targets, view)
			table.insert(leap.hitTargets, view)
			table.insert(leap.hits, function() end)
		end
		if active and leap and table.find(leap.targets, view) then
			stunsOnLanding[id] = true
		else
			stunsOnLanding[id] = nil
			FighterView.setStunned(view, active, stunArt)
		end
	end

	-- Holds back what a gear ability does until its scene shows it (see Gear/GearScene): GearAbility
	-- starts it (its square pulses and its name shows over the hero), each AbilityStep starts a step,
	-- and the events after it are that effect's work until AbilityEnd. Its hits are the wearer's
	-- passive hits; anything else it set off (another hero's passive) shows as usual. Returns whether
	-- the event was taken.
	local function routeAbilityEvent(event: BattleEvent): boolean
		if event.kind == "GearAbility" then
			AbilitySquares.fired(abilitySquares, event.id, event.slot)
			local definition = GearDefinitions[event.gearId]
			local ability = if definition then definition.ability else nil
			if ability then
				onPassive(event.id, ability.name)
			end
			local batch: AbilityBatch = { heroId = event.id, gearId = event.gearId, steps = {}, open = nil }
			table.insert(abilityBatches, batch)
			openAbility = batch
			return true
		elseif event.kind == "AbilityStep" then
			local batch = openAbility
			if batch and batch.heroId == event.id then
				local step: PetStep = { index = event.step, team = false, contacts = {}, byId = {} }
				table.insert(batch.steps, step)
				batch.open = step
			end
			return true
		elseif event.kind == "AbilityEnd" then
			openAbility = nil
			return true
		end
		local batch = openAbility
		local step = if batch then batch.open else nil
		if batch == nil or step == nil or event.kind == "Death" then
			return false
		end
		local ours = event.kind == "Hit" and event.passive == true and event.source == batch.heroId
		return holdInStep(step, event, ours, true)
	end

	-- What an ultimate that goes on after its cast is told when something happens to `targets`.
	local function laterOf(
		hero: FighterView,
		word: string,
		targets: { number },
		count: number?,
		origin: number?
	): FighterScene.Later
		local spots = {}
		for _, id in targets do
			local target = fighters[id]
			if target then
				table.insert(spots, spotOf(target))
			end
		end
		local from = if origin then fighters[origin] else nil
		return {
			source = hero.info.id,
			skin = hero.info.skin,
			stage = word,
			count = count,
			spots = spots,
			origin = if from then spotOf(from) else nil,
			pieces = FighterView.ultimatePieces(hero),
			hero = spotOf(hero),
			pose = FighterView.poseImage(hero, "Ultimate"),
			home = function(): UDim2
				return FighterView.feet(hero)
			end,
			setHidden = function(hidden: boolean, flyer: FighterScene.Flyer?)
				if fighters[hero.info.id] == hero then
					FighterView.setHidden(hero, hidden, flyer)
				end
			end,
			line = function(): { FighterScene.Spot }
				local line = {}
				for _, view in fighters do
					if
						view.info.side == "Enemy"
						and view.alive
						and FighterView.arenaX(view) <= BattleConfig.ARENA_WIDTH
					then
						table.insert(line, spotOf(view))
					end
				end
				return line
			end,
			team = function(): { FighterScene.Spot }
				local team = {}
				for _, view in fighters do
					if view.info.side == "Hero" and view.alive then
						table.insert(team, spotOf(view))
					end
				end
				return team
			end,
			impact = function(focus: UDim2)
				SoundPlayer.play("ult_explosion_big")
				ultimateImpact(hero, focus)
			end,
			alive = hero.alive,
			hold = function(on: boolean)
				local held = fighters[targets[1]]
				if held then
					FighterView.hold(held, if on then hero else nil)
				end
			end,
			dim = function(on: boolean)
				for _, id in targets do
					local target = fighters[id]
					if target then
						FighterView.setDark(target, on)
					end
				end
			end,
			strike = function()
				if hero.alive then
					FighterView.attack(hero, ATTACK_POSE_TIME)
				end
			end,
			shot = if from then FighterView.effect(from) else nil,
			look = function(): FighterScene.Look?
				local target = fighters[targets[1]]
				return if target then FighterView.look(target) else nil
			end,
		}
	end

	local function handle(event: BattleEvent)
		if event.kind == "WaveCleared" or event.kind == "Defeat" or event.kind == "StageOver" then
			if stage and (stage.raidBoss or stage.raidState) then
				RaidFinales.clear(groundLayer, effectLayer)
				SceneClock.run(speed, function()
					EmperorScenes.over(groundLayer, event.kind == "StageOver" and event.won)
					BossFightScenes.over(groundLayer, not (event.kind == "StageOver" and event.won))
				end)
			end
			DetonatorPunch.clear(effectLayer)
			TankGround.clear(groundLayer)
			RainCheck.clear(effectLayer)
			SnowedIn.clear(effectLayer)
			UltimateCatalog.releaseLasting(effectLayer, event.kind == "WaveCleared")
			LimboStep.clear()
		elseif event.kind == "ReviveOffer" then
			-- The battle dropped whatever was still to land. (A planted shield stays.)
			RainCheck.clear(effectLayer)
			SnowedIn.clear(effectLayer)
			UltimateCatalog.releaseLasting(effectLayer, false, true)
		end
		-- A force bubble's soak only goes with the pet shield's soak right after it.
		if event.kind ~= "PetShield" and event.kind ~= "Barrier" then
			lastSoak = nil
		end
		local routed = routePetEvent(event) or routeAbilityEvent(event)
		track(event)
		if battleStats then
			BattleStats.event(battleStats, event)
		end
		if routed then
			return
		end
		-- Extinction Beam clears shields before ShieldsBurned and the individual hits.
		-- Track the new amounts now, but break only the old visuals at contact.
		local charging = pendingLeap
		if charging and charging.sceneKind == "RaidMadRobot" and not charging.marked then
			local function deferDrop(id: number, remove: () -> ())
				local drops: { [number]: { () -> () } } = charging.shieldDrops or {}
				charging.shieldDrops = drops
				local view = fighters[id]
				if not view then
					return
				end
				local list = drops[id] or {}
				drops[id] = list
				table.insert(list, function()
					if fighters[id] == view then
						remove()
					end
				end)
			end
			if event.kind == "Barrier" and not event.source and event.amount <= 0 then
				local id = event.id
				bubbleLeft[id] = 0
				deferDrop(id, function()
					if (bubbleLeft[id] or 0) <= 0 then
						FighterView.popBubble(fighters[id], shardArt)
					end
				end)
				return
			elseif event.kind == "PetShield" and not event.source and event.amount <= 0 then
				local id = event.id
				deferDrop(id, function()
					if (petShieldLeft[id] or 0) <= 0 then
						PetMarkers.dropShield(fighters[id])
					end
				end)
				return
			elseif event.kind == "Status" and event.effect == "Shield" and not event.active then
				local id = event.id
				deferDrop(id, function()
					local now = statusNow[id]
					if not (now and now.Shield) then
						onStatus(id, "Shield", false)
					end
				end)
				return
			end
		end
		if event.kind == "Spawn" then
			AssetLoader.rush(BattleArt.fighter(event.fighter))
			WarmPictures.add(BattleArt.fighter(event.fighter))
			fighters[event.fighter.id] = FighterView.create(event.fighter, fighterLayer, originsCount)
			if FighterView.isBoss(event.fighter) then
				BattleHud.showBoss(hud, event.fighter)
				syncBossMusic()
			end
		elseif event.kind == "Move" then
			local view = fighters[event.id]
			if view then
				local towardId = event.toward
				local toward = if towardId then fighters[towardId] else nil
				FighterView.moveTo(view, event.x, stepTime, towardId, toward, event.closeness)
			end
		elseif event.kind == "Hit" then
			onHit(
				event.source,
				event.target,
				event.damage,
				event.crit,
				event.hp,
				event.ultimate,
				event.matchup,
				event.status,
				event.passive,
				event.suit,
				event.pass,
				event.late,
				event.arrives,
				event.from
			)
		elseif event.kind == "Death" then
			local victim = fighters[event.id]
			if victim then
				TankGround.endAura(victim.root)
				UltimateCatalog.fallen(effectLayer, event.id, victim.root)
				if victim.info.ascended then
					WinterProtocol.glow(victim.root, nil)
					FrozenMoment.ghost(victim.root, nil)
				end
				local glow = victim.root:FindFirstChild("BatonGlow")
				if glow then
					glow:Destroy()
				end
			end
			if victim and victim.root:FindFirstChild("MoltenFloor") then
				ObsidianEruption.glow(victim.root, nil)
			end
			onDeath(event.id)
		elseif event.kind == "Afterimage" then
			local view = fighters[event.id]
			if view then
				local art = FighterView.ultimatePieces(view)
				FrozenMoment.ghost(view.root, if event.active and not event.decoy then art.afterimage else nil)
				FrozenMoment.decoy(view.root, if event.active then event.decoy else nil)
				if not event.active then
					local trail = FighterScene.holder(effectLayer, "VanishingDouble", 0.5)
					FighterScene.pop(trail, "Wake", art.wind, FighterView.center(view), 0, { time = 0.36 })
				end
			end
		elseif event.kind == "AttackCharge" then
			local view = fighters[event.id]
			if view and ultimateOf(view).kind == "WinterProtocol" then
				local art = FighterView.ultimatePieces(view)
				local flash = FighterScene.holder(effectLayer, "BionicArm", 0.45)
				FighterScene.pop(flash, "Fist", art.fist, FighterView.center(view), 0, { time = 0.27, to = 0.87 })
				if event.remaining == 0 then
					WinterProtocol.glow(view.root, nil)
				end
			elseif view and ultimateOf(view).kind == "RedRoomProtocol" then
				local art = FighterView.ultimatePieces(view)
				local flash = FighterScene.holder(effectLayer, "WidowBite", 0.45)
				FighterScene.pop(flash, "Baton", art.baton, FighterView.center(view), 0, { time = 0.28 })
				if event.remaining == 0 then
					local glow = view.root:FindFirstChild("BatonGlow")
					if glow then
						glow:Destroy()
					end
				end
			end
		elseif event.kind == "HpCost" then
			local id, damage, quiet = event.id, event.damage, event.quiet
			local view = fighters[id]
			local hp = event.hp
			local function pay()
				if not view or fighters[id] ~= view or not view.alive then
					return
				end
				local lose = if quiet then FighterView.spend else FighterView.takeHit
				lose(view, latestHp[id] or hp)
				BattleHud.setHeroHp(hud, id, view.info.hp)
				Effects.number(effectLayer, FighterView.center(view), tostring(damage), DAMAGE_TO_HERO_COLOR, false)
			end
			local leap = pendingLeap
			if leap and leap.hero == view and not leap.waveOver then
				table.insert(leap.heals, pay)
			else
				pay()
			end
		elseif event.kind == "Heal" then
			local leap = pendingLeap
			if leap and leap.kind == "Scene" and not leap.waveOver then
				-- A heal (or revival) from the ultimate shows when its scene says.
				local id, hp, revived, x = event.id, event.hp, event.revived, event.x
				if revived then
					local revivals = leap.revivals or {}
					revivals[id] = x
					leap.revivals = revivals
				end
				local recipient = fighters[id]
				local restoreTime = if leap.sceneKind == "TimeLoop" then 0.52 else nil
				local strike = event.strike
				local shown = false
				local function show()
					if shown then
						return
					end
					shown = true
					-- A hit during the animation already includes this heal.
					if not recipient or fighters[id] ~= recipient then
						return
					end
					local current = latestHp[id] or hp
					if current > 0 and (recipient.alive or revived) then
						onHeal(id, if strike then math.min(hp, current) else current, revived, x, restoreTime)
					end
				end
				if strike and recipient then
					local returns = leap.returnHeals or {}
					returns[strike] = { spot = spotOf(recipient), show = show }
					leap.returnHeals = returns
				end
				-- Also cover the normal scene timeout if a returning crescent is interrupted.
				table.insert(leap.heals, show)
			else
				onHeal(event.id, event.hp, event.revived, event.x)
			end
		elseif event.kind == "Energy" then
			BattleHud.setHeroEnergy(hud, event.id, event.energy)
			local fighter = fighters[event.id]
			if fighter then
				FighterView.setEnergy(fighter, event.energy)
			end
		elseif event.kind == "UltimateStart" then
			SceneClock.run(speed, function()
				onUltimateStart(event.id)
			end)
		elseif event.kind == "OpeningPrompt" then
			onOpeningPrompt(event.id)
		elseif event.kind == "BossCharge" then
			BattleHud.setBossCharge(hud, event.id, event.timer, event.cooldown, event.pace)
		elseif event.kind == "Limbo" then
			local hero, target = fighters[event.source], fighters[event.target]
			if hero and target and ultimateOf(hero).kind ~= "Mimic" then
				LimboStep.open(
					effectLayer,
					FighterView.ultimatePieces(hero),
					target.root,
					target.body,
					target.overhead,
					event.held
				)
			end
		elseif event.kind == "LimboCut" then
			local target = fighters[event.target]
			if target then
				LimboStep.release(target.root)
			end
			local caster = fighters[event.source]
			if caster and caster.alive then
				SceneClock.run(speed, function()
					onUltimate(event.source, true)
				end)
			end
		elseif event.kind == "Bounty" then
			local marked = fighters[event.target]
			local active, paid = event.active, event.paid
			local function show()
				if marked and marked.root.Parent then
					Bounty.mark(marked.root, active)
				end
				for _, id in paid or {} do
					local ally = fighters[id]
					if ally and ally.alive then
						Bounty.reward(effectLayer, spotOf(ally))
					end
				end
			end
			local leap = pendingLeap
			if leap and leap.sceneKind == "Bounty" then
				table.insert(leap.heals, show)
			else
				show()
			end
		elseif event.kind == "FighterProc" then
			local hero, target = fighters[event.source], fighters[event.target]
			local lasting = UltimateCatalog.LASTING[event.cue]
			local lands = UltimateCatalog.LANDS[event.cue]
			if lands then
				artLands[event.target] = {
					-- (A shared hit is still the attacker's, whoever that is.)
					source = if event.cue == "SharedHit" then nil else event.source,
					delay = if lasting then lands / speed else lands,
				}
			end
			local finale = UltimateCatalog.FINALES[event.cue]
			if finale then
				finales[event.source] = finale / speed
			end
			if
				(
					event.cue == "ArmorHit"
					or event.cue == "WallBlock"
					or event.cue == "CrystalHit"
					or event.cue == "LiftMiss"
				) and event.origin
			then
				caught[event.origin] = event.cue
			elseif event.cue == "WrongDoor" then
				caught[event.target] = event.cue
			elseif event.cue == "LateGone" and hero then
				FighterView.forgetLate(hero)
			end
			local leap = pendingLeap
			if hero and target and leap and leap.hero == hero and #leap.hits > 0 and event.cue == "Dose" then
				-- It comes with the hit before it, which waits for its scene (Chain Reaction).
				local count = event.count
				local land = leap.hits[#leap.hits]
				leap.hits[#leap.hits] = function()
					land()
					if target.alive then
						DailyDose.update(effectLayer, groundLayer, laterOf(hero, "Dose", { target.info.id }, count))
					end
				end
			elseif hero and target and lasting then
				local context = laterOf(hero, event.cue, { event.target }, event.count, event.origin)
				SceneClock.run(speed, function()
					lasting.update(effectLayer, groundLayer, context)
				end)
				local from = if event.origin then fighters[event.origin] else nil
				if lands and from then
					artLands[event.target].hold = UltimateCatalog.holdFor(event.cue, effectLayer, from.root)
				end
				if not UltimateCatalog.SILENT[event.cue] then
					SoundPlayer.playUltimateHit(ultimateOf(hero).kind, event.count or 1)
				end
			elseif hero and target then
				if event.cue == "PlantBlock" then
					TankGround.block(groundLayer, event.source, event.count or 0)
				end
				if event.cue == "Portal" then
					FighterView.fade(target, 0.94, 0.33)
				elseif event.cue == "PortalReturn" then
					FighterView.fade(target, 0, 0.2)
				end
				local pieces = FighterView.ultimatePieces(hero)
				-- Raid gear can trigger these on a hero with no matching art of its own.
				if event.cue == "ThreatLock" then
					pieces.reticle = FighterView.imageArt(SpriteSheets.enemies.RaidMadRobot.ultimateEffects.reticle, 1)
				elseif event.cue == "Confuse" and not (pieces.orb and pieces.lock) then
					local art = SpriteSheets.enemies.RaidDeceptiveGod.ultimateEffects
					pieces.orb = FighterView.imageArt(art.orb, 1)
					pieces.lock = FighterView.imageArt(art.question, 1)
				elseif event.cue == "OpenSource" then
					-- The one who crits is whoever attacked; the window is Ezzkil Sten's.
					pieces.window = FighterView.imageArt(SpriteSheets.heroes.EzzkilStenHero.ultimateEffects.window, 1)
				end
				FighterEffects.proc(
					effectLayer,
					pieces,
					spotOf(hero),
					spotOf(target),
					event.cue,
					event.count,
					if event.origin and fighters[event.origin] then spotOf(fighters[event.origin]) else nil
				)
			end
		elseif event.kind == "DelayedBlast" then
			local spots = {}
			for _, id in event.targets do
				local target = fighters[id]
				if target then
					table.insert(spots, spotOf(target))
				end
			end
			local hero = fighters[event.source]
			local blast = if hero then UltimateCatalog.BLASTS[ultimateOf(hero).kind] else nil
			if hero and blast then
				local finale = UltimateCatalog.FINALES[ultimateOf(hero).kind]
				if finale then
					finales[event.source] = finale / speed
				end
				local context = laterOf(hero, "Blast", event.targets)
				SceneClock.run(speed, function()
					blast.update(effectLayer, groundLayer, context)
				end)
			elseif hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots)
			elseif
				hero and (ultimateOf(hero).kind == "Shatterweb" or ultimateOf(hero).kind == "VibraniumAbsorption")
			then
				if #spots > 0 then
					local kind = ultimateOf(hero).kind
					FighterEffects.release(effectLayer, FighterView.ultimatePieces(hero), spotOf(hero), spots, kind)
					if kind == "VibraniumAbsorption" then
						ultimateImpact(hero, FighterScene.middle(spots))
					else
						SoundPlayer.play("ult_web_thwip")
					end
				end
			elseif hero and ultimateOf(hero).kind == "BoundlessDome" then
				if #spots > 0 then
					FighterEffects.release(
						effectLayer,
						FighterView.ultimatePieces(hero),
						spotOf(hero),
						spots,
						"BoundlessDome"
					)
					SoundPlayer.play("atk_elastic_whip")
				end
			elseif hero and ultimateOf(hero).kind == "GhostIaido" then
				if #spots > 0 then
					FighterEffects.release(
						effectLayer,
						FighterView.ultimatePieces(hero),
						spotOf(hero),
						spots,
						"GhostIaido"
					)
					ultimateImpact(hero, FighterScene.middle(spots))
				end
			elseif hero and ultimateOf(hero).kind == "RainCheck" then
				RainCheck.release(effectLayer, FighterView.ultimatePieces(hero), spots)
				if #spots > 0 then
					SoundPlayer.play("ult_explosion_big")
					ultimateImpact(hero, FighterScene.middle(spots))
				end
			elseif hero and ultimateOf(hero).kind == "ObsidianEruption" then
				ObsidianEruption.glow(hero.root, nil)
				if #spots > 0 then
					SoundPlayer.play("ult_explosion_big")
					ObsidianEruption.blast(effectLayer, FighterView.ultimatePieces(hero), spots)
				end
			else
				DetonatorPunch.detonate(effectLayer)
				if hero and #spots > 0 then
					SoundPlayer.play("ult_explosion_big")
					DetonatorPunch.blast(effectLayer, FighterView.ultimatePieces(hero), spots)
				end
			end
		elseif event.kind == "ZonePulse" then
			local hero = fighters[event.source]
			local spots = {}
			for _, id in event.targets do
				local enemy = fighters[id]
				if enemy then
					table.insert(spots, spotOf(enemy))
				end
			end
			if hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots)
			elseif hero then
				local eruption = ultimateOf(hero).kind == "CrimsonEarthbreaker"
				TankGround.pulse(
					groundLayer,
					effectLayer,
					event.source,
					FighterView.ultimatePieces(hero),
					spots,
					event.pulse,
					event.ended,
					eruption
				)
				if (eruption or not event.ended) and #spots > 0 then
					SoundPlayer.play("ult_seismic_slam", { volume = if eruption then 1 else 0.6 })
				end
			end
		elseif event.kind == "PoolTick" then
			-- A pool ultimate's tick (Acid Mire): a burst under each enemy it burns this second.
			local spots = {}
			for _, id in event.targets do
				local target = fighters[id]
				if target then
					table.insert(spots, spotOf(target))
				end
			end
			local hero = fighters[event.source]
			local tick = if hero then UltimateCatalog.TICKS[ultimateOf(hero).kind] else nil
			if hero and tick then
				local context = laterOf(hero, "Tick", event.targets, event.loud)
				context.final = event.final
				SceneClock.run(speed, function()
					tick.update(effectLayer, groundLayer, context)
				end)
				if #spots > 0 then
					SoundPlayer.playUltimateHit(ultimateOf(hero).kind, 1)
				end
			elseif hero and ultimateOf(hero).kind == "Mimic" then
				mirrorPulse(hero, spots)
			elseif hero and #spots > 0 and ultimateOf(hero).kind == "DevouringVortex" then
				FighterEffects.release(
					effectLayer,
					FighterView.ultimatePieces(hero),
					spotOf(hero),
					spots,
					"DevouringVortex",
					event.final
				)
				if event.final then
					ultimateImpact(hero, FighterScene.middle(spots))
				end
			elseif hero and ultimateOf(hero).kind == "SnowedIn" then
				SceneClock.run(speed, function()
					SnowedIn.tick(
						effectLayer,
						groundLayer,
						FighterView.ultimatePieces(hero),
						spots,
						event.final == true
					)
				end)
				if event.final and #spots > 0 then
					SoundPlayer.play("status_freeze_stun")
				end
			elseif hero and #spots > 0 then
				AcidMire.tick(effectLayer, FighterView.ultimatePieces(hero), spots)
			end
		elseif event.kind == "Wingmen" then
			local hero = fighters[event.source]
			if hero then
				local context = laterOf(hero, event.stage, event.targets)
				context.bird = event.bird
				SceneClock.run(speed, function()
					Wingmen.update(effectLayer, groundLayer, context)
				end)
			end
		elseif event.kind == "Ultimate" then
			SceneClock.run(speed, function()
				onUltimate(event.id, nil, event.celestial, nil, event.copied, event.hand)
			end)
		elseif event.kind == "Miss" then
			onMiss(event.source, event.target, event.ducked)
		elseif event.kind == "Status" then
			local stopped = fighters[event.id]
			local leap = pendingLeap
			if
				event.active
				and leap
				and stopped
				and stopped.info.side == "Enemy"
				and (
					(leap.sceneKind == "VenomBurst" and event.effect == "Poison")
					or (leap.sceneKind == "LightsOut" and event.effect == "Blind")
				)
			then
				local marked = leap.marked or {}
				marked[event.id] = true
				leap.marked = marked
			end
			if stopped and event.effect == "Taunt" and not event.active then
				TankGround.endAura(stopped.root)
			end
			if
				event.effect == "Taunt"
				and not event.active
				and stopped
				and stopped.root:FindFirstChild("MoltenFloor")
			then
				ObsidianEruption.glow(stopped.root, nil)
			end
			if event.effect == "TimeStop" and not (stopped and stopped.boss) then
				-- Time stop holds a fighter like a stun, with the same art (Time Rift's stopped clock).
				-- A boss isn't held (it shows RESIST), but keeps the icon: it still takes more damage.
				onHold(event.id, event.active)
			end
			onStatus(event.id, event.effect, event.active)
		elseif event.kind == "Barrier" then
			onBarrier(event)
		elseif event.kind == "PetShield" then
			onPetShield(event)
		elseif event.kind == "AbilityTimer" then
			AbilitySquares.setTimer(abilitySquares, event.id, event.slot, event.timer, event.running)
		elseif event.kind == "PetTimer" then
			BattleHud.setPetTimer(hud, event.timer, event.running)
		elseif
			event.kind == "TeamShield"
			or event.kind == "TeamBoost"
			or event.kind == "TeamDodge"
			or event.kind == "TeamHaste"
		then
			local leap = pendingLeap
			local set = if event.kind == "TeamShield"
				then onTeamShield
				elseif event.kind == "TeamBoost" then onTeamBoost
				elseif event.kind == "TeamDodge" then onTeamDodge
				else onTeamHaste
			if event.active and leap and leap.kind == "Scene" and not leap.waveOver then
				-- It goes up when the ultimate's scene says.
				table.insert(leap.heals, function()
					set(true)
				end)
			else
				set(event.active)
			end
		elseif event.kind == "Stun" then
			onHold(event.id, event.active)
		elseif event.kind == "Giant" then
			local view = fighters[event.id]
			local leap = pendingLeap
			if view and event.active and leap and leap.kind == "Scene" and leap.hero == view and not leap.waveOver then
				-- He becomes the giant when his ultimate's scene says (scene.heal).
				table.insert(leap.heals, function()
					if fighters[view.info.id] == view and view.alive then
						FighterView.setGiant(view, true)
					end
				end)
			elseif view then
				FighterView.setGiant(view, event.active)
			end
		elseif event.kind == "Resist" then
			onResist(event.id)
		elseif event.kind == "HeroLevel" then
			onHeroLevel(event.id, event.level, event.hp, event.maxHp)
		elseif event.kind == "Passive" then
			onPassive(event.id, event.text)
		elseif event.kind == "WaveStart" then
			rushDecision.finish()
			AssetLoader.rush(BattleArt.enemies(event.coming))
			onWaveStart(event.wave, event.boss)
			-- Grades still waiting after a defeat, which clears no wave.
			if stage == nil and summonMenu then
				SummonMenu.syncTeam(summonMenu)
			end
		elseif event.kind == "WaveCleared" then
			local leap = pendingLeap
			if leap then
				leap.waveOver = true
			end
			AssetLoader.rush(BattleArt.enemies(event.coming))
			WarmPictures.add(BattleArt.enemies(event.coming))
			onWaveCleared(event.wave)
			-- In Infinite the battle takes the grades a hidden AUTO RECRUIT gave its heroes now, as taking
			-- them mid-wave starts the wave over. The other modes take them with their next fight.
			if stage == nil and summonMenu then
				SummonMenu.syncTeam(summonMenu)
			end
		elseif event.kind == "StageOver" then
			local leap = pendingLeap
			if leap then
				leap.waveOver = true
			end
			RevivePrompt.finish(revivePrompt)
			stageDone = true
			syncBossMusic()
			rushDecision.reset()
			refreshModeBar()
			local current = stage
			if current and current.worldBoss then
				local boss = hud.bossId and fighters[hud.bossId]
				if boss and boss.info.defId == "TheAboveAll" then
					Pillars.close(groundLayer, effectLayer, boss, false)
				end
				-- Every hit counted for the shared HP, however it ended.
				local ending = event.ending
				if ending == "Fell" then
					SoundPlayer.play("battle_stage_clear", { force = true })
					Effects.banner(effectLayer, "HE FALLS!", GOLD, "FINAL RANKS PENDING")
				elseif ending == "Time" then
					SoundPlayer.play("prog_gems_clink", { force = true })
					Effects.banner(effectLayer, "TIME'S UP!", GOLD, "YOUR DAMAGE COUNTS")
				elseif ending == "Closed" then
					SoundPlayer.play("prog_gems_clink", { force = true })
					Effects.banner(effectLayer, "HE'S GONE", GOLD, "THIS BOSS'S TIME IS OVER")
				else
					SoundPlayer.play("battle_defeat", { force = true })
					Effects.banner(effectLayer, "YOUR TEAM FELL", DAMAGE_TO_HERO_COLOR, "YOUR DAMAGE COUNTS")
				end
			elseif current and current.rush then
				if event.won then
					BattleHud.setRushPile(hud, BossRushRules.pile(#BossRushDefinitions.BOSSES))
					SoundPlayer.play("battle_stage_clear", { force = true })
					Effects.banner(effectLayer, "ALL CELESTIALS DOWN!", GOLD, "THE PILE IS YOURS")
				elseif event.banked then
					SoundPlayer.play("prog_gems_clink", { force = true })
					Effects.banner(effectLayer, "CASHED OUT!", HEAL_COLOR, "GEMS, ORE & EMBLEM TOKENS KEPT")
				else
					SoundPlayer.play("battle_defeat", { force = true })
					Effects.banner(effectLayer, "DEFEATED", DAMAGE_TO_HERO_COLOR, "RETRY FROM BOSS 1 FOR FREE")
				end
			elseif event.won then
				SoundPlayer.play("battle_stage_clear", { force = true })
				local secret = current ~= nil and current.raidBoss == SECRET_BOSS
				Effects.banner(effectLayer, if secret then "SECRET BOSS DOWN!" else "STAGE CLEAR!", GOLD)
			else
				SoundPlayer.play("battle_defeat", { force = true })
				Effects.banner(effectLayer, "DEFEATED", DAMAGE_TO_HERO_COLOR, "YOUR TEAM FELL")
			end
		elseif event.kind == "RaidCue" then
			local boss = fighters[event.id]
			if boss then
				local leap = pendingLeap
				if event.what == "ShieldsBurned" and leap and leap.hero == boss then
					local burned: { [number]: boolean } = {}
					for _, id in event.targets or {} do
						burned[id] = true
					end
					leap.marked = burned
				elseif event.what ~= "FakeBroke" then
					-- FakeBroke is drawn on the killing hit, which may be waiting on a hero scene.
					local state = if stage then stage.raidState else nil
					local group = {}
					for _, id in event.targets or {} do
						if fighters[id] then
							table.insert(group, fighters[id])
						end
					end
					if boss.info.defId == "RaidGauntletTitan" or boss.info.defId == "RaidDrDemise" then
						if event.what == "Ruin" or event.what == "Pillar" then
							for _, v in group do
								raidContacts[v.info.id] = event.id
							end
						end
						RaidFinales.cue(
							groundLayer,
							effectLayer,
							boss,
							event.what,
							group,
							event.name,
							PROJECTILE_TIME / speed
						)
						if event.what == "Ruin" then
							bigImpact(
								sideCenter("Hero"),
								boss.color,
								nil,
								{ id = boss.info.defId, word = BossScenes.word(boss.info.defId) }
							)
						end
					elseif boss.info.defId == "EmperorGodBoss" then
						local first = group[1]
						if event.what == "Verdict" then
							for _, v in group do
								raidContacts[v.info.id] = event.id
							end
							local at = sideCenter("Hero")
							SceneClock.run(speed, function()
								EmperorScenes.burst(groundLayer, at, group)
							end)
							bigImpact(at, boss.color, nil, { id = boss.info.defId, word = EmperorScenes.VERDICT_WORD })
						elseif event.what == "Kneel" and first then
							SceneClock.run(speed, function()
								EmperorScenes.kneel(groundLayer, first)
							end)
						elseif event.what == "Tribute" and first then
							SceneClock.run(speed, function()
								EmperorScenes.tribute(groundLayer, first, PROJECTILE_TIME)
							end)
						elseif (event.what == "SealBroke" or event.what == "PutOut") and first then
							-- An ultimate that only controls has no hit to carry it: its scene says when.
							local release = EmperorScenes.broke(groundLayer, first.info.id)
							if release and leap and leap.kind == "Scene" and not leap.waveOver then
								table.insert(leap.heals, release)
							elseif release then
								task.defer(release)
							end
						end
					elseif BossFightScenes.has(boss.info.defId) then
						-- What hits with this cue lands as its art gets there; a shield that stops it, at once.
						local lands = BossFightScenes.lands(boss.info.defId, event.what)
						if lands then
							for _, v in group do
								raidContacts[v.info.id] = event.id
								artLands[v.info.id] = { source = event.id, delay = lands / speed }
							end
						end
						local rate = speed
						local function show()
							SceneClock.run(rate, function()
								BossFightScenes.cue(groundLayer, event.what, group, event.name)
							end)
						end
						local count = if leap and leap.hero.info.side == "Hero" then #leap.hits else 0
						if leap and count > 0 and BossFightScenes.byHit(event.what) then
							-- An ultimate did it: it shows as the hit lands.
							local release = BossFightScenes.wait(groundLayer, show)
							local land = leap.hits[count]
							leap.hits[count] = function()
								land()
								SceneClock.run(rate, release)
							end
						else
							show()
						end
					else
						RaidScenes.cue(
							effectLayer,
							boss,
							event.what,
							group,
							if state then fighters[state.lock] else nil
						)
					end
				end
			end
		elseif event.kind == "RaidState" then
			raidState(event.id, event.state)
		elseif event.kind == "OriginState" then
			originState(event.id, event.state, true)
		elseif event.kind == "WorldState" then
			-- The urgent state closes the judgement volley before any other attacks.
			if pendingLeap and pendingLeap.judgement then
				SceneClock.run(speed, playPendingLeap)
			end
			worldState(event.id, event.state)
		elseif event.kind == "WorldHp" then
			latestHp[event.id] = event.hp
			BattleHud.setBossHp(hud, event.id, event.hp, event.maxHp)
			if event.level and fighters[event.id] and fighters[event.id].info.maxHp ~= event.maxHp then
				FighterView.rise(fighters[event.id], event.hp, event.maxHp)
			end
			local fought = if stage then stage.worldState else nil
			if event.level and fought and fought.level ~= event.level then
				-- The guild boss fell and is back a level higher, in the middle of the fight.
				if event.level > (fought.level or 0) then
					SoundPlayer.play("battle_stage_clear", { force = true })
					local line = `AND IT'S BACK STRONGER: LEVEL {event.level}`
					Effects.banner(effectLayer, "IT FALLS!", GOLD, line, 0.405)
				end
				fought.level = event.level
				BattleHud.setGuildLevel(hud, event.level)
			end
		elseif event.kind == "PrismLight" then
			local boss, primary = fighters[event.source], fighters[event.target]
			if boss and primary then
				local art = FighterView.ultimatePieces(boss).split
				if art then
					local from = FighterView.center(primary)
					local flight = PROJECTILE_TIME / speed
					Pillars.split(effectLayer, from, art, flight)
					for index, id in event.behind do
						prism[id] = { from = from, art = art, index = index, flight = flight }
					end
				end
			end
		elseif event.kind == "Hunger" then
			local boss, target = fighters[event.source], fighters[event.target]
			if boss and target then
				PlanetEater.bite(
					effectLayer,
					FighterView.ultimatePieces(boss),
					FighterView.center(target),
					PROJECTILE_TIME / speed
				)
			end
		elseif event.kind == "WorldTwist" then
			if event.what == "JudgementFalls" then
				SceneClock.run(speed, function()
					onUltimate(event.id, nil, nil, true)
				end)
			end
			if event.what == "TitanForm" then
				local id = event.id
				PlanetEater.afterCast(effectLayer, function()
					worldTwist(id, "TitanForm")
				end)
			else
				worldTwist(event.id, event.what)
			end
		elseif event.kind == "Stars" then
			local view = fighters[event.id]
			if view and view.info.side == "Hero" then
				local leap = pendingLeap
				GalaxyCollapse.mark(
					view,
					event.count,
					leap ~= nil and leap.sceneKind == "Infinity",
					PROJECTILE_TIME / speed
				)
			elseif view then
				FighterView.setStars(view, event.count)
			end
		elseif event.kind == "Grow" then
			local view = fighters[event.id]
			if view and event.hp and event.maxHp then
				FighterView.setMaxHp(view, event.hp, event.maxHp)
				BattleHud.setHeroMaxHp(hud, event.id, event.hp, event.maxHp)
			end
			if view and view.info.defId == "Galaxus" then
				local scale = event.scale
				PlanetEater.afterCast(effectLayer, function()
					FighterView.setGrow(view, scale)
				end)
			elseif view then
				local leap, scale = pendingLeap, event.scale
				if leap and leap.sceneKind == "GrowingPains" and not leap.waveOver then
					-- When her darts get there (scene.heal).
					table.insert(leap.heals, function()
						if fighters[view.info.id] == view and view.alive then
							FighterView.setGrow(view, scale)
						end
					end)
				else
					FighterView.setGrow(view, scale)
				end
			end
		elseif event.kind == "Celestial" then
			SoundPlayer.play("battle_boss_cutin", { force = true })
			Effects.banner(
				effectLayer,
				"CELESTIAL MODE!",
				RUSH_COLOR,
				`+{math.round(BossRushConfig.CELESTIAL_ATTACK * 100)}% DAMAGE  •  +{math.round(
					BossRushConfig.CELESTIAL_SPEED * 100
				)}% SPEED`
			)
		elseif event.kind == "Fury" then
			SoundPlayer.play("battle_boss_cutin", { force = true })
			Effects.banner(
				effectLayer,
				if event.level > 1 then `FURY x{event.level}` else "FURY!",
				DAMAGE_TO_HERO_COLOR,
				"FINISH IT FAST!"
			)
		elseif event.kind == "ReviveOffer" then
			RevivePrompt.show(
				revivePrompt,
				{ cost = event.cost, used = event.used, most = event.most, seconds = event.seconds },
				partyFight
			)
		elseif event.kind == "ReviveOver" then
			RevivePrompt.finish(revivePrompt)
			if event.revived then
				SoundPlayer.play("combat_revive", { force = true })
				Effects.banner(
					effectLayer,
					"REVIVED!",
					GOLD,
					if revivedBy
						then `{string.upper(revivedBy)} PAID FOR IT`
						else `REVIVE {event.used} OF {#ShopConfig.REVIVE_COSTS}`
				)
			end
			revivedBy = nil
		elseif event.kind == "Defeat" then
			RevivePrompt.finish(revivePrompt)
			if not stage then
				summary.finish(event.wave, hud.bestWave)
			end
			AssetLoader.rush(BattleArt.enemies(event.coming))
			WarmPictures.add(BattleArt.enemies(event.coming))
			SoundPlayer.play("battle_defeat", { force = true })
			Effects.banner(effectLayer, "DEFEATED", DAMAGE_TO_HERO_COLOR, `BACK TO WAVE {event.restartWave}`)
		elseif event.kind == "Reset" then
			load(event.snapshot)
		elseif event.kind == "TeamChanged" then
			SoundPlayer.play("prog_auto_best")
			Effects.banner(
				effectLayer,
				"TEAM UPDATED",
				GOLD,
				if stage then "RESTARTING THE STAGE" else "RESTARTING THE WAVE"
			)
		end
	end

	-- The middle of the HUD's BAG tile in the effect layer's scale, where dropped gear jumps to; nil
	-- if it isn't on screen.
	local function bagSpot(): UDim2?
		local tile = hud.bagTile.root
		local origin, size = effectLayer.AbsolutePosition, effectLayer.AbsoluteSize
		if not tile.Visible or size.X <= 0 or size.Y <= 0 then
			return nil
		end
		local center = tile.AbsolutePosition + tile.AbsoluteSize / 2
		return UDim2.fromScale((center.X - origin.X) / size.X, (center.Y - origin.Y) / size.Y)
	end

	-- Gear an enemy dropped as it fell in a story stage (BattleService's "GearDrop"): it pops out of
	-- the enemy once the enemy falls on screen (its last hit may still be on the way), or after
	-- LOOT_WAIT, then jumps into the BAG tile, which bumps (owner, 2026-12-11). `soldGems` is what a
	-- full bag sold it for (0 if it went in the bag): a sold piece says so and fades where it is.
	-- A Celestial preview never flies into the bag. The clear result reports the actual awards.
	local function showLoot(id: number, gearId: string, soldGems: number, pending: boolean?)
		local definition = GearDefinitions[gearId]
		if definition == nil then
			return
		end
		local color = SuperheroTheme.COLORS.Rarity[definition.rarity] or GOLD
		local view = fighters[id]
		task.spawn(function()
			local waited = 0
			while view and view.alive and waited < LOOT_WAIT do
				waited += task.wait()
			end
			local position = if view then FighterView.center(view) else LOOT_FALLBACK
			local sold = soldGems > 0
			SoundPlayer.play("battle_loot_pop")
			if sold then
				SoundPlayer.play("prog_gems_clink")
			end
			Effects.loot(effectLayer, position, {
				icon = SpriteSheets.gear[gearId],
				color = color,
				note = if pending then "CLEAR TO KEEP" elseif sold then `SOLD +{soldGems}` else nil,
				noteColor = if pending then GOLD else LOOT_SOLD_COLOR,
				target = if sold or pending then nil else bagSpot,
				onArrive = function()
					BattleHud.bumpBag(hud)
				end,
			})
		end)
	end

	battleEvents.OnClientEvent:Connect(function(kind: string, payload: any, extra: any, extra2: any, extra3: any)
		if kind == "MissionRefused" then
			if latestView then
				mission.data(latestView, false, true)
			end
		elseif kind == "Snapshot" then
			speed = if typeof(extra) == "number" then extra else 1
			auto = extra2 == true
			paused = extra3 == true
			BattleHud.setSpeed(hud, speed)
			AbilitySquares.setSpeed(abilitySquares, speed)
			BattleHud.setAuto(hud, auto)
			BattleHud.setPaused(hud, paused)
			AbilitySquares.setPaused(abilitySquares, paused)
			begin(payload :: Snapshot, load(payload :: Snapshot))
			secretBoss.loaded()
			gotSnapshot = true
			task.defer(checkOnboarding)
			-- A story stage starts with a snapshot rather than a WaveStart, so its first round's
			-- banner shows here (also after a restart or a rejoin, on the round it's on).
			local current = stage
			if current then
				onRoundStart(current, (payload :: Snapshot).wave)
			end
		elseif kind == "Events" then
			stepTime = if typeof(extra) == "number" and extra > 0 then extra else tickTime()
			for _, event in payload :: { BattleEvent } do
				handle(event)
			end
			SceneClock.run(speed, playPendingLeap)
			EmperorScenes.settle(groundLayer)
			table.clear(raidContacts)
			table.clear(prism)
			table.clear(artLands)
			table.clear(caught)
			table.clear(finales)
			playPetSkill()
			playAbilities()
		elseif kind == "SpeedLocked" then
			offerPass("TripleSpeed", "3X SPEED NEEDS THE 3X SPEED PASS")
		elseif kind == "Speed" and typeof(payload) == "number" then
			speed = payload
			ClientSettings.setBattle(speed, nil)
			BattleHud.setSpeed(hud, speed)
			AbilitySquares.setSpeed(abilitySquares, speed)
		elseif kind == "Auto" and typeof(payload) == "boolean" then
			auto = payload
			ClientSettings.setBattle(nil, auto)
			BattleHud.setAuto(hud, auto)
		elseif kind == "Paused" and typeof(payload) == "boolean" then
			paused = payload
			BattleHud.setPaused(hud, paused)
			AbilitySquares.setPaused(abilitySquares, paused)
			-- Back from the shop (GET GEMS held the battle): the REVIVE offer is still open.
			if not paused then
				RevivePrompt.reopen(revivePrompt)
			end
		elseif kind == "ReviveRefused" and typeof(payload) == "string" then
			if shopMenu then
				ShopMenu.hint(shopMenu, payload)
			end
			RevivePrompt.reopen(revivePrompt)
		elseif kind == "StoryAuto" and (payload == "Next" or payload == "Repeat") then
			-- The stage the last visit's AUTO was on goes on, with AUTO as it was.
			storyAuto = payload
			refreshModeBar()
		elseif kind == "WorldAuto" and worldMenu then
			-- The same for the World Boss.
			worldMenu.setAuto(true)
			refreshModeBar()
		elseif kind == "RevivePaid" and typeof(payload) == "string" then
			revivedBy = payload
		elseif kind == "StageResult" and typeof(payload) == "table" then
			-- After the stage's banner (StageOver); a SKIP or BEAT has no banner, so it shows at once,
			-- and AUTO doesn't carry on from it.
			local result = payload :: PlayerDataTypes.StoryResult
			local loaded = loadCount
			task.delay(if result.instant then 0 else RESULT_DELAY, function()
				if loaded == loadCount and storyMenu then
					local mode: "Off" | "Next" | "Repeat" = if result.instant then "Off" else storyAuto
					StoryMenu.showResult(storyMenu, result, mode ~= "Off" and RevivePrompt.covered(revivePrompt))
					if mode ~= "Off" then
						StoryMenu.autoContinue(storyMenu, mode, AUTO_SECONDS)
					end
				end
			end)
		elseif kind == "BossRushResult" and typeof(payload) == "table" then
			-- After the run's banner (StageOver).
			local result = payload :: PlayerDataTypes.BossRushResult
			local loaded = loadCount
			task.delay(RESULT_DELAY, function()
				if loaded == loadCount and bossRushMenu then
					BossRushMenu.showResult(bossRushMenu, result)
				end
			end)
		elseif
			kind == "RaidResult"
			or kind == "RaidParty"
			or kind == "RaidParties"
			or kind == "RaidInvite"
			or kind == "RaidInviteSent"
			or kind == "RaidPartyRefused"
			or kind == "RaidAgain"
			or kind == "RaidRefused"
			or kind == "AutoRaid"
			or kind == "AutoRaidStopped"
		then
			-- AUTO RAID's switch, for the LEAVE row: the player's own, or their party's (the leader's).
			if kind == "AutoRaid" and typeof(payload) == "boolean" then
				raidAuto = payload
				refreshModeBar()
			elseif kind == "RaidParty" and typeof(payload) == "table" and payload.autoRaid ~= nil then
				raidAuto = payload.autoRaid == true
				refreshModeBar()
			end
			if kind == "RaidParty" then
				partyFight = payload ~= false and payload.phase ~= "Lobby"
				guestRaid = payload ~= false
					and payload.phase ~= "Lobby"
					and payload.leader ~= game:GetService("Players").LocalPlayer.UserId
				BattleHud.setParty(
					hud,
					payload ~= false and payload.phase ~= "Lobby",
					payload ~= false and payload.leader == game:GetService("Players").LocalPlayer.UserId
				)
				refreshModeBar()
			end
			-- Display the result with the server countdown immediately.
			if raids then
				raids.event(kind, payload)
			end
		elseif kind == "OriginBossResult" and typeof(payload) == "table" then
			-- After the fight's banner (StageOver).
			local result = payload :: OriginBossMenu.OriginBossResult
			local loaded = loadCount
			task.delay(RESULT_DELAY, function()
				local menu = originBossMenu
				if loaded == loadCount and menu then
					OriginBossMenu.showResult(menu, result)
				end
			end)
		elseif kind == "WorldBossResult" and typeof(payload) == "table" then
			BattleHud.setWorldDamage(hud, payload.damage)
			local loaded = loadCount
			task.delay(RESULT_DELAY, function()
				if loaded == loadCount and worldMenu then
					worldMenu.result(payload, worldMenu.autoOn() and RevivePrompt.covered(revivePrompt))
				end
			end)
		elseif kind == "GuildBossResult" and typeof(payload) == "table" then
			BattleHud.setWorldDamage(hud, payload.damage)
			local loaded = loadCount
			task.delay(RESULT_DELAY, function()
				if loaded == loadCount then
					GuildMenu.result(payload)
				end
			end)
		elseif kind == "SecretBoss" or kind == "SecretBossGone" or kind == "SecretBossResult" then
			secretBoss.event(kind, payload)
		elseif kind == "GuildBossRefused" and typeof(payload) == "string" then
			GuildMenu.refused(payload)
		elseif kind == "WorldBossRefused" and typeof(payload) == "string" then
			if worldMenu then
				worldMenu.refused(payload)
			end
		elseif kind == "OriginBossRefused" and typeof(payload) == "string" then
			if originBossMenu then
				OriginBossMenu.refused(originBossMenu, payload)
			end
		elseif kind == "InfiniteRestart" and typeof(payload) == "number" and not stage then
			summary.finish(payload, hud.bestWave)
		elseif kind == "RushBreak" and stage and stage.rush and not stageDone then
			rushDecision.show(payload)
		elseif kind == "RushExpired" then
			rushDecision.expired(payload)
		elseif kind == "RushDrop" and typeof(payload) == "number" and typeof(extra) == "string" then
			if typeof(extra2) == "number" then
				rushDecision.drop(extra, extra2)
			end
			showLoot(payload, extra, 0, true)
		elseif kind == "GearDrop" and typeof(payload) == "number" and typeof(extra) == "string" then
			showLoot(payload, extra, if typeof(extra2) == "number" then extra2 else 0)
		elseif kind == "BossRushCrafted" and typeof(payload) == "string" and typeof(extra) == "number" then
			if bossRushMenu then
				BossRushMenu.crafted(bossRushMenu, payload, extra)
			end
		elseif kind == "BossRushCraftRefused" and typeof(payload) == "string" then
			if bossRushMenu then
				BossRushMenu.craftRefused(bossRushMenu, payload)
			end
		elseif kind == "StageRefused" and typeof(payload) == "string" then
			storyAuto = "Off"
			if rushAsked and bossRushMenu then
				BossRushMenu.refused(bossRushMenu, payload)
			elseif storyMenu then
				StoryMenu.refused(storyMenu, payload)
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for _, view in fighters do
			FighterView.animate(view, now)
		end
		local shownPet = pet
		if shownPet then
			PetView.animate(shownPet, now)
		end
		BattleHud.animate(hud, now)
		AbilitySquares.animate(abilitySquares, now)
	end)

	-- An idle player is rejoined before Roblox's 20 minute kick (docs/IDLE_REJOIN.md).
	IdleWatch.start({
		state = function(): IdleWatch.State
			local recruit, revealing = nil, false
			if summonMenu then
				recruit, revealing = SummonMenu.autoState(summonMenu)
			end
			return { recruit = recruit, revealing = revealing }
		end,
		onDue = function()
			BattleHud.idleNotice(hud, "IDLE: REJOINING SOON")
		end,
		onBack = function()
			BattleHud.idleNotice(hud, nil)
			if summonMenu then
				SummonMenu.release(summonMenu)
			end
		end,
		onResume = function(recruit: IdleWatch.Recruit?)
			-- The loading screen has gone and the first pictures are in by then.
			task.wait(RESUME_WAIT)
			while not latestView do
				task.wait()
			end
			BattleHud.idleNotice(hud, "REJOINED: YOU WERE IDLE")
			task.delay(REJOINED_TIME, function()
				-- Not a later "rejoining soon".
				if hud.idleLabel.Text == "REJOINED: YOU WERE IDLE" then
					BattleHud.idleNotice(hud, nil)
				end
			end)
			if
				recruit
				and summonMenu
				and SummonMenu.resumeAuto(summonMenu, recruit)
				and SummonMenu.isOpen(summonMenu)
			then
				BattleHud.setActiveTab(hud, "Summon")
			end
		end,
	})

	-- The server keeps which AUTO is on for the player's next visit. The menus, the results and the mode
	-- bar all switch them, so they're compared here instead of told from each.
	task.spawn(function()
		local toldStory, toldWorld = storyAuto, false
		while true do
			task.wait(AUTOS_EVERY)
			local world = worldMenu ~= nil and worldMenu.autoOn()
			if storyAuto ~= toldStory or world ~= toldWorld then
				toldStory, toldWorld = storyAuto, world
				battleRequest:FireServer("ModeAutos", storyAuto, world)
			end
		end
	end)

	-- A result kept behind a menu shows once the menus are closed, if AUTO has stopped by then.
	task.spawn(function()
		while true do
			task.wait(HELD_EVERY)
			if resultWaits() and not RevivePrompt.covered(revivePrompt) then
				if storyMenu then
					StoryMenu.releaseResult(storyMenu)
				end
				if raids then
					raids.release()
				end
				if worldMenu then
					worldMenu.release()
				end
			end
		end
	end)

	battleRequest:FireServer("Ready")
	playerData:FireServer("Get")
	adminRemote:FireServer("Hello")
	-- (Required here: this function has no room for another local.)
	require(script.Parent.Parent.Admin.GiftWindow).start({ menuLayer, revealLayer })
end

return BattleView
