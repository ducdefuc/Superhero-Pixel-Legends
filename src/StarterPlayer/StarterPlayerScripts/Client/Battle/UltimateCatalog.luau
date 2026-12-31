--!strict
-- Shared registry of hero ultimate scenes and comic impact words, used by both
-- BattleView (PvE) and DuelMenu (PvP).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local FighterScene = require(script.Parent.FighterScene)

export type SceneModule = {
	play: (FighterScene.Scene) -> (),
	noHits: boolean?,
	-- It gets every enemy on the screen (scene.screenEnemies), not only the ones it hits.
	onScreen: boolean?,
	-- Its impact (the flash and the comic word) comes with what lands later, not with the cast.
	impactLater: boolean?,
	-- The hero doesn't come back when the scene ends: the module shows him again itself (Hit the Floor).
	stays: boolean?,
}

-- An ultimate that goes on after its cast: `update` is the battle's word on it.
export type LaterModule = {
	update: (layer: Frame, ground: Frame, context: FighterScene.Later) -> (),
	release: ((layer: Frame, source: number?) -> ())?,
	clear: ((layer: Frame) -> ())?,
}

local DetonatorPunch = require(script.Parent.DetonatorPunch)
local LimboStep = require(script.Parent.LimboStep)
local AcidMire = require(script.Parent.AcidMire)
local TankGround = require(script.Parent.TankGround)
local Bounty = require(script.Parent.Bounty)
local ObsidianEruption = require(script.Parent.ObsidianEruption)
local FrozenMoment = require(script.Parent.FrozenMoment)
local FighterEffects = require(script.Parent.FighterEffects)
local WinterProtocol = require(script.Parent.WinterProtocol)
local RainCheck = require(script.Parent.RainCheck)
local SnowedIn = require(script.Parent.SnowedIn)
local Wingmen = require(script.Parent.Wingmen)
local GoBig = require(script.Parent.GoBig)
local HighFive = require(script.Parent.HighFive)
local SwatTeam = require(script.Parent.SwatTeam)
local GrowingPains = require(script.Parent.GrowingPains)
local InsideJob = require(script.Parent.InsideJob)
local EverybodySolos = require(script.Parent.EverybodySolos)
local ThreeDuds = require(script.Parent.ThreeDuds)
local BorrowedArmor = require(script.Parent.BorrowedArmor)
local DoubleExposure = require(script.Parent.DoubleExposure)
local WrongDoor = require(script.Parent.WrongDoor)
local Landfall = require(script.Parent.Landfall)
local LeftRunning = require(script.Parent.LeftRunning)
local SpontaneousCombustion = require(script.Parent.SpontaneousCombustion)
local TimeOnTarget = require(script.Parent.TimeOnTarget)
local PreEmptiveStrike = require(script.Parent.PreEmptiveStrike)
local FireAndForget = require(script.Parent.FireAndForget)
local TheDrop = require(script.Parent.TheDrop)
local HalfLife = require(script.Parent.HalfLife)
local DailyDose = require(script.Parent.DailyDose)
local SharedDrive = require(script.Parent.SharedDrive)
local ZeroDay = require(script.Parent.ZeroDay)
local RollingBlackout = require(script.Parent.RollingBlackout)
local PerpetualMotion = require(script.Parent.PerpetualMotion)
local BellyFlop = require(script.Parent.BellyFlop)
local NoFlyZone = require(script.Parent.NoFlyZone)
local OnLoan = require(script.Parent.OnLoan)
local BowDown = require(script.Parent.BowDown)
local GiveAndTake = require(script.Parent.GiveAndTake)
local CutThrough = require(script.Parent.CutThrough)
local NowhereToDuck = require(script.Parent.NowhereToDuck)
local GoodMorning = require(script.Parent.GoodMorning)
local TotalEclipse = require(script.Parent.TotalEclipse)
local FallenShades = require(script.Parent.FallenShades)
-- Story Act 3's.
local BorrowedFace = require(script.Parent.BorrowedFace)
local CrystalGarden = require(script.Parent.CrystalGarden)
local DoNotTouch = require(script.Parent.DoNotTouch)
local HitTheFloor = require(script.Parent.HitTheFloor)
local LastRites = require(script.Parent.LastRites)
local LifeInsurance = require(script.Parent.LifeInsurance)
local MadeOfYou = require(script.Parent.MadeOfYou)
local NextOfKin = require(script.Parent.NextOfKin)
local PyramidScheme = require(script.Parent.PyramidScheme)
local RoughEdges = require(script.Parent.RoughEdges)
local TheFloorIsLava = require(script.Parent.TheFloorIsLava)
local TheyWereNeverTombs = require(script.Parent.TheyWereNeverTombs)
local ManyHappyReturns = require(script.Parent.ManyHappyReturns)
local NineLives = require(script.Parent.NineLives)
local PickUpTheSpare = require(script.Parent.PickUpTheSpare)
local ContentsUnderPressure = require(script.Parent.ContentsUnderPressure)
local KnockKnock = require(script.Parent.KnockKnock)
local FistSalute = require(script.Parent.FistSalute)
local GroupHug = require(script.Parent.GroupHug)
local HeartToHeart = require(script.Parent.HeartToHeart)
local Undermined = require(script.Parent.Undermined)
local FountainOfYouth = require(script.Parent.FountainOfYouth)
local FiveMinutesAgo = require(script.Parent.FiveMinutesAgo)
local TimesUp = require(script.Parent.TimesUp)
local KnuckleSandwich = require(script.Parent.KnuckleSandwich)
local FourAgainstOne = require(script.Parent.FourAgainstOne)
local TemperTantrum = require(script.Parent.TemperTantrum)
local TableFlip = require(script.Parent.TableFlip)
local GiveMeTwenty = require(script.Parent.GiveMeTwenty)
local ShockAndAwe = require(script.Parent.ShockAndAwe)
local HigherGround = require(script.Parent.HigherGround)
local RoundTable = require(script.Parent.RoundTable)
local FindersKeepers = require(script.Parent.FindersKeepers)
local MillionYearNap = require(script.Parent.MillionYearNap)
local DuckAndCover = require(script.Parent.DuckAndCover)
local PickedOut = require(script.Parent.PickedOut)
local TheRightTool = require(script.Parent.TheRightTool)
local MiseryLovesCompany = require(script.Parent.MiseryLovesCompany)
local OneWord = require(script.Parent.OneWord)
local NotAWord = require(script.Parent.NotAWord)
local UntilSomethingBreaks = require(script.Parent.UntilSomethingBreaks)
local TrophyRoom = require(script.Parent.TrophyRoom)
local LunchIsOnMe = require(script.Parent.LunchIsOnMe)
local NobodySkipsLunch = require(script.Parent.NobodySkipsLunch)

local SCENES: { [string]: SceneModule } = {
	ShockChain = require(script.Parent.ShockChain),
	TalonDive = require(script.Parent.TalonDive),
	DetonatorPunch = DetonatorPunch,
	VenomTail = require(script.Parent.VenomTail),
	DarkforceSlash = require(script.Parent.DarkforceSlash),
	StarPortalBarrage = require(script.Parent.StarPortalBarrage),
	GlaiveCrescent = require(script.Parent.GlaiveCrescent),
	CopycatCombo = require(script.Parent.CopycatCombo),
	StarlightSpears = require(script.Parent.StarlightSpears),
	SpearStorm = require(script.Parent.SpearStorm),
	BoundingFury = require(script.Parent.BoundingFury),
	ArmShockwave = require(script.Parent.ArmShockwave),
	Ricochet = require(script.Parent.Ricochet),
	DaggerVolley = require(script.Parent.DaggerVolley),
	KatanaCyclone = require(script.Parent.KatanaCyclone),
	Reaping = require(script.Parent.Reaping),
	SwordSun = require(script.Parent.SwordSun),
	AntimatterBurst = require(script.Parent.AntimatterBurst),
	InfinityAnnihilation = require(script.Parent.InfinityAnnihilation),
	DaywalkerCross = require(script.Parent.DaywalkerCross),
	KingInBlack = require(script.Parent.KingInBlack),
	DestroyersSpin = require(script.Parent.DestroyersSpin),
	GreatApeSlam = require(script.Parent.GreatApeSlam),
	TailSweep = require(script.Parent.TailSweep),
	RhinoCharge = require(script.Parent.RhinoCharge),
	KingpinsCrush = require(script.Parent.KingpinsCrush),
	ChainHammer = require(script.Parent.ChainHammer),
	SandGiant = require(script.Parent.SandGiant),
	BusterBarrier = require(script.Parent.BusterBarrier),
	UnstoppableCharge = require(script.Parent.UnstoppableCharge),
	KineticBurst = require(script.Parent.KineticBurst),
	PowerDrain = require(script.Parent.PowerDrain),
	TenRings = require(script.Parent.TenRings),
	MachBlitz = require(script.Parent.MachBlitz),
	WebBarrage = require(script.Parent.WebBarrage),
	BinaryBeam = require(script.Parent.BinaryBeam),
	ThunderStorm = require(script.Parent.ThunderStorm),
	TentacleRampage = require(script.Parent.TentacleRampage),
	LimboStep = LimboStep,
	RootSnare = require(script.Parent.RootSnare),
	Mirage = require(script.Parent.Mirage),
	EmpathicBloom = require(script.Parent.EmpathicBloom),
	ForceBubbles = require(script.Parent.ForceBubbles),
	ShieldOfTheSeraphim = require(script.Parent.ShieldOfTheSeraphim),
	FishbowlDrones = require(script.Parent.FishbowlDrones),
	FieldOrders = require(script.Parent.FieldOrders),
	RadiantAegis = require(script.Parent.RadiantAegis),
	PulseOverdrive = require(script.Parent.PulseOverdrive),
	TimeLoop = require(script.Parent.TimeLoop),
	PhoenixForce = require(script.Parent.PhoenixForce),
	ElasticWall = require(script.Parent.ElasticWall),
	ExplosiveArrow = require(script.Parent.ExplosiveArrow),
	FullArsenal = require(script.Parent.FullArsenal),
	TimeRift = require(script.Parent.TimeRift),
	FireTornado = require(script.Parent.FireTornado),
	TwinBlasters = require(script.Parent.TwinBlasters),
	PumpkinBombs = require(script.Parent.PumpkinBombs),
	BladeField = require(script.Parent.BladeField),
	OpticBlast = require(script.Parent.OpticBlast),
	SentinelBeam = require(script.Parent.SentinelBeam),
	PenanceStare = require(script.Parent.PenanceStare),
	MindLock = require(script.Parent.MindLock),
	IronSphere = require(script.Parent.IronSphere),
	CubeSurge = require(script.Parent.CubeSurge),
	GrenadeBarrage = require(script.Parent.GrenadeBarrage),
	ThunderSquall = require(script.Parent.ThunderSquall),
	WingStorm = require(script.Parent.WingStorm),
	VibroShockwave = require(script.Parent.VibroShockwave),
	RoyalFlush = require(script.Parent.RoyalFlush),
	DebrisStorm = require(script.Parent.DebrisStorm),
	ChainLightning = require(script.Parent.ChainLightning),
	PowerCosmic = require(script.Parent.PowerCosmic),
	PsionicCataclysm = require(script.Parent.PsionicCataclysm),
	SurvivalOfTheFittest = require(script.Parent.SurvivalOfTheFittest),
	GemCataclysm = require(script.Parent.GemCataclysm),
	ReactorBarrier = require(script.Parent.ReactorBarrier),
	SeismicSlam = require(script.Parent.SeismicSlam),
	ThornLash = require(script.Parent.ThornLash),
	PulseBarrage = require(script.Parent.PulseBarrage),
	EmeraldHex = require(script.Parent.EmeraldHex),
	AnnihilationRay = require(script.Parent.AnnihilationRay),
	ChaosPortal = require(script.Parent.ChaosPortal),
	-- The ascended ultimates (docs/ASCENSION.md), AT1.
	WinterProtocol = WinterProtocol,
	BerserkerFrenzy = require(script.Parent.BerserkerFrenzy),
	Shatterweb = require(script.Parent.Shatterweb),
	PhotonCaptain = require(script.Parent.PhotonCaptain),
	VibraniumAbsorption = require(script.Parent.VibraniumAbsorption),
	DevouringVortex = require(script.Parent.DevouringVortex),
	KrakenProtocol = require(script.Parent.KrakenProtocol),
	LimboGates = require(script.Parent.LimboGates),
	RingDominion = require(script.Parent.RingDominion),
	Ragnarok = require(script.Parent.Ragnarok),
	GhostIaido = require(script.Parent.GhostIaido),
	NovaOutlaw = require(script.Parent.NovaOutlaw),
	MissileSwarm = require(script.Parent.MissileSwarm),
	TesseractCage = require(script.Parent.TesseractCage),
	TrickShot = require(script.Parent.TrickShot),
	Resonance = require(script.Parent.Resonance),
	Warforge = require(script.Parent.Warforge),
	AllIn = require(script.Parent.AllIn),
	ShieldDive = require(script.Parent.ShieldDive),
	CrimsonGaze = require(script.Parent.CrimsonGaze),
	NanoArsenal = require(script.Parent.NanoArsenal),
	VoidWhisper = require(script.Parent.VoidWhisper),
	SovereignStorm = require(script.Parent.SovereignStorm),
	Firestorm = require(script.Parent.Firestorm),
	HallowOverlord = require(script.Parent.HallowOverlord),
	TemporalEcho = require(script.Parent.TemporalEcho),
	ArmyOfHel = require(script.Parent.ArmyOfHel),
	DominionOmega = require(script.Parent.DominionOmega),
	Tempest = require(script.Parent.Tempest),
	CometRun = require(script.Parent.CometRun),
	ContainmentGrid = require(script.Parent.ContainmentGrid),
	HellfireJudgment = require(script.Parent.HellfireJudgment),
	Overmind = require(script.Parent.Overmind),
	DirectorsStrike = require(script.Parent.DirectorsStrike),
	SlingRingSanctuary = require(script.Parent.SlingRingSanctuary),
	EdenLullaby = require(script.Parent.EdenLullaby),
	IllusionDome = require(script.Parent.IllusionDome),
	SpiritOfBast = require(script.Parent.SpiritOfBast),
	Yggdrasil = require(script.Parent.Yggdrasil),
	BoundlessDome = require(script.Parent.BoundlessDome),
	DreadPact = require(script.Parent.DreadPact),
	PhoenixEternal = require(script.Parent.PhoenixEternal),
	Paragon = require(script.Parent.Paragon),
	ImmortalZeal = require(script.Parent.ImmortalZeal),
	ConvergingSpears = require(script.Parent.ConvergingSpears),
	Mimic = require(script.Parent.Mimic),
	HarvestMoon = require(script.Parent.HarvestMoon),
	MaximumMayhem = require(script.Parent.MaximumMayhem),
	FrozenMoment = FrozenMoment,
	YinAndYang = require(script.Parent.YinAndYang),
	RedRoomProtocol = require(script.Parent.RedRoomProtocol),
	VibraniumResonance = require(script.Parent.VibraniumResonance),
	TalonCyclone = require(script.Parent.TalonCyclone),
	DeadMansSwitch = require(script.Parent.DeadMansSwitch),
	LightsOut = require(script.Parent.LightsOut),
	VenomBurst = require(script.Parent.VenomBurst),
	UnibeamOverdrive = require(script.Parent.UnibeamOverdrive),
	CrimsonEarthbreaker = require(script.Parent.CrimsonEarthbreaker),
	ClobberinTime = require(script.Parent.ClobberinTime),
	Steelquake = require(script.Parent.Steelquake),
	TectonicMace = require(script.Parent.TectonicMace),
	Devour = require(script.Parent.Devour),
	Worldbreaker = require(script.Parent.Worldbreaker),
	Bounty = Bounty,
	ObsidianEruption = ObsidianEruption,
	DuneTitan = require(script.Parent.DuneTitan),
	PymPunch = require(script.Parent.PymPunch),
	Worthy = require(script.Parent.Worthy),
	AlphaInstinct = require(script.Parent.AlphaInstinct),
	NullVendetta = require(script.Parent.NullVendetta),
	RoarOfTheJabari = require(script.Parent.RoarOfTheJabari),
	AcidMire = AcidMire,
	IronhornCharge = require(script.Parent.IronhornCharge),
	WorldrootCocoon = require(script.Parent.WorldrootCocoon),
	-- The new heroes (docs/NEW_HEROES.md), N1.
	BulletsAndBatons = require(script.Parent.BulletsAndBatons),
	LooseEnds = require(script.Parent.LooseEnds),
	MeetInTheMiddle = require(script.Parent.MeetInTheMiddle),
	RainCheck = RainCheck,
	NotOnMyWatch = require(script.Parent.NotOnMyWatch),
	RedComet = require(script.Parent.RedComet),
	NoWitnesses = require(script.Parent.NoWitnesses),
	BladeLotus = require(script.Parent.BladeLotus),
	OrderInTheCourt = require(script.Parent.OrderInTheCourt),
	FourthWall = require(script.Parent.FourthWall),
	SpeedOfLight = require(script.Parent.SpeedOfLight),
	FullSpectrum = require(script.Parent.FullSpectrum),
	-- N2.
	BuzzCut = require(script.Parent.BuzzCut),
	CloseShave = require(script.Parent.CloseShave),
	ColdFront = require(script.Parent.ColdFront),
	SnowedIn = SnowedIn,
	JumperCables = require(script.Parent.JumperCables),
	FullCircuit = require(script.Parent.FullCircuit),
	ThirdTime = require(script.Parent.ThirdTime),
	Wingmen = Wingmen,
	-- N3.
	BuyOneGetOne = require(script.Parent.BuyOneGetOne),
	PriceMatch = require(script.Parent.PriceMatch),
	GoBig = GoBig,
	HighFive = HighFive,
	SwatTeam = SwatTeam,
	GrowingPains = GrowingPains,
	InsideJob = InsideJob,
	Liquidation = require(script.Parent.Liquidation),
	-- N4.
	CountIn = require(script.Parent.CountIn),
	EverybodySolos = EverybodySolos,
	ThreeDuds = ThreeDuds,
	BorrowedArmor = BorrowedArmor,
	DoubleExposure = DoubleExposure,
	WrongDoor = WrongDoor,
	SpinCycle = require(script.Parent.SpinCycle),
	Landfall = Landfall,
	-- N5.
	FlashPoint = require(script.Parent.FlashPoint),
	SpontaneousCombustion = SpontaneousCombustion,
	TimeOnTarget = TimeOnTarget,
	PreEmptiveStrike = PreEmptiveStrike,
	GreatestHits = require(script.Parent.GreatestHits),
	TheDrop = TheDrop,
	HalfLife = HalfLife,
	ChainReaction = require(script.Parent.ChainReaction),
	-- N6.
	SharedDrive = SharedDrive,
	ZeroDay = ZeroDay,
	RollingBlackout = RollingBlackout,
	PerpetualMotion = PerpetualMotion,
	BellyFlop = BellyFlop,
	NoFlyZone = NoFlyZone,
	-- N7.
	OnLoan = OnLoan,
	GiveAndTake = GiveAndTake,
	CutThrough = CutThrough,
	NowhereToDuck = NowhereToDuck,
	TotalEclipse = TotalEclipse,
	-- S3-4.
	HesTheFake = require(script.Parent.HesTheFake),
	TrustNoOne = require(script.Parent.TrustNoOne),
	CrystalGarden = CrystalGarden,
	DoNotTouch = DoNotTouch,
	LastRites = LastRites,
	TheGreatEqualizer = require(script.Parent.TheGreatEqualizer),
	HitTheFloor = HitTheFloor,
	TheFloorIsLava = TheFloorIsLava,
	LifeInsurance = LifeInsurance,
	TheyWereNeverTombs = TheyWereNeverTombs,
	ManyHappyReturns = ManyHappyReturns,
	NineLives = NineLives,
	PickUpTheSpare = PickUpTheSpare,
	ContentsUnderPressure = ContentsUnderPressure,
	KnockKnock = KnockKnock,
	FistSalute = FistSalute,
	GroupHug = GroupHug,
	HeartToHeart = HeartToHeart,
	Undermined = Undermined,
	FountainOfYouth = FountainOfYouth,
	FiveMinutesAgo = FiveMinutesAgo,
	TimesUp = TimesUp,
	KnuckleSandwich = KnuckleSandwich,
	FourAgainstOne = FourAgainstOne,
	TemperTantrum = TemperTantrum,
	TableFlip = TableFlip,
	GiveMeTwenty = GiveMeTwenty,
	ShockAndAwe = ShockAndAwe,
	HigherGround = HigherGround,
	RoundTable = RoundTable,
	FindersKeepers = FindersKeepers,
	MillionYearNap = MillionYearNap,
	OneWord = OneWord,
	UntilSomethingBreaks = UntilSomethingBreaks,
	LunchIsOnMe = LunchIsOnMe,
}

-- Who draws what goes on after a cast: by a FighterProc's cue, and for a DelayedBlast by the ultimate.
local LASTING: { [string]: LaterModule } = {
	Swell = GoBig,
	HighFive = HighFive,
	Swat = SwatTeam,
	InsideIn = InsideJob,
	InsideSting = InsideJob,
	InsideOut = InsideJob,
	Solo = EverybodySolos,
	DudsLit = ThreeDuds,
	Grab = BorrowedArmor,
	ArmorHit = BorrowedArmor,
	PointBlank = BorrowedArmor,
	Double = DoubleExposure,
	WrongDoor = WrongDoor,
	Pulled = Landfall,
	StormCut = Landfall,
	StormCrash = Landfall,
	-- Whirlgust's passive: his saw stays in an enemy.
	SawStuck = LeftRunning,
	SawCut = LeftRunning,
	FireRun = SpontaneousCombustion,
	FireBack = SpontaneousCombustion,
	FirstShot = PreEmptiveStrike,
	Beat = TheDrop,
	-- Fire Force's passive: his missiles.
	MissileUp = FireAndForget,
	MissileDown = FireAndForget,
	MissileCalled = FireAndForget,
	-- Radioactive Guy's: what the enemies got from him.
	Dose = DailyDose,
	-- The wires between the heroes are the same in both of Ezzkil Sten's.
	SharedHit = SharedDrive,
	DriveOff = SharedDrive,
	HoleClosed = ZeroDay,
	SwitchOff = RollingBlackout,
	WheelPass = PerpetualMotion,
	FlopLand = BellyFlop,
	FlopBack = BellyFlop,
	WallBlock = NoFlyZone,
	WallBurn = NoFlyZone,
	WallShove = NoFlyZone,
	WallDown = NoFlyZone,
	LoanRing = OnLoan,
	LoanOver = OnLoan,
	-- Canto's passive.
	Bow = BowDown,
	HandTake = GiveAndTake,
	HandGive = GiveAndTake,
	BeamOn = CutThrough,
	RowSweep = NowhereToDuck,
	RowMiss = NowhereToDuck,
	-- Sentri's passive.
	SunStep = GoodMorning,
	ShadowStrike = TotalEclipse,
	-- The Helheim Empress's dead.
	Shade = FallenShades,
	ShadeHit = FallenShades,
	ShadeGone = FallenShades,
	-- Morphique's passive.
	Face = BorrowedFace,
	CurtainCall = BorrowedFace,
	-- Bokpai's: what broke off him, and what grew out of him.
	Splinter = RoughEdges,
	Garden = RoughEdges,
	Conductor = RoughEdges,
	CrystalHit = DoNotTouch,
	CrystalBurst = DoNotTouch,
	CrystalBack = DoNotTouch,
	CrystalGone = DoNotTouch,
	-- Arkangel's passive: his feathers.
	Feather = NextOfKin,
	NextOfKin = NextOfKin,
	-- Absorbing Guy's passive.
	MadeOf = MadeOfYou,
	-- Rama Tit's.
	Payday = PyramidScheme,
	PolicyPaid = LifeInsurance,
	PolicyOver = LifeInsurance,
	PolicyGone = LifeInsurance,
	ShipShot = TheyWereNeverTombs,
	ShipsLeave = TheyWereNeverTombs,
	Pressure = ContentsUnderPressure,
	Hugged = GroupHug,
	Tantrum = TemperTantrum,
	TantrumMore = TemperTantrum,
	TantrumOver = TemperTantrum,
	LiftMiss = HigherGround,
	LiftDown = HigherGround,
	Shelter = DuckAndCover,
	Sheltered = DuckAndCover,
	ShelterOver = DuckAndCover,
	Spoiler = PickedOut,
	SpoilerRight = PickedOut,
	Grudge = PickedOut,
	MarkOver = PickedOut,
	Tool = TheRightTool,
	ToolFire = TheRightTool,
	Misery = MiseryLovesCompany,
	-- Dark Bolt's echoes and his passive, Masteros's last slam and his passive.
	EchoUp = OneWord,
	Hush = NotAWord,
	Broke = UntilSomethingBreaks,
	Trophy = TrophyRoom,
	-- Happy Homan's box and his passive.
	BoxFeed = LunchIsOnMe,
	BoxThrow = LunchIsOnMe,
	BoxGone = LunchIsOnMe,
	OrderUp = NobodySkipsLunch,
	Bouncer = NobodySkipsLunch,
}
-- The ones without the ultimate's own hit sound: nothing hits, or what hits has a sound already.
local SILENT: { [string]: boolean } = {
	Swell = true,
	InsideIn = true,
	Solo = true,
	DudsLit = true,
	ArmorHit = true,
	PointBlank = true,
	Double = true,
	Pulled = true,
	StormCrash = true,
	SawStuck = true,
	SawCut = true,
	FireBack = true,
	MissileDown = true,
	MissileCalled = true,
	Dose = true,
	SharedHit = true,
	DriveOff = true,
	HoleClosed = true,
	FlopLand = true,
	FlopBack = true,
	WallDown = true,
	LoanOver = true,
	Bow = true,
	RowMiss = true,
	SunStep = true,
	Shade = true,
	ShadeHit = true,
	ShadeGone = true,
	Face = true,
	CurtainCall = true,
	Splinter = true,
	Garden = true,
	Conductor = true,
	CrystalBurst = true,
	CrystalGone = true,
	Feather = true,
	NextOfKin = true,
	MadeOf = true,
	Payday = true,
	PolicyGone = true,
	ShipsLeave = true,
	Pressure = true,
	Hugged = true,
	TantrumMore = true,
	TantrumOver = true,
	LiftMiss = true,
	LiftDown = true,
	Shelter = true,
	Sheltered = true,
	ShelterOver = true,
	Spoiler = true,
	SpoilerRight = true,
	Grudge = true,
	MarkOver = true,
	Tool = true,
	ToolFire = true,
	Misery = true,
	EchoUp = true,
	Broke = true,
	BoxFeed = true,
	BoxGone = true,
	OrderUp = true,
	Bouncer = true,
}
-- How long the art of a FighterProc takes to get to the enemy: the hit that comes with it shows then
-- (and without the standard burst of a passive's hit).
local LANDS: { [string]: number } = {
	ArmorHit = 0.14,
	WrongDoor = 0.23,
	Double = 0.1,
	SawCut = 0,
	SpareHand = 0.16,
	SentBack = 0.2,
	CarriedAway = 0.2,
	FirstShot = 0.07,
	MissileCalled = 0.16,
	Playback = 0.2,
	BSide = 0.26,
	LetItOut = 0.12,
	BugBounty = 0.16,
	SharedHit = 0.12,
	BeamOn = 0.07,
	Prism = 0.14,
	-- (With its shade on the screen, the hit waits for that one's blow instead: holdFor.)
	ShadeHit = 0.15,
	CurtainCall = 0.14,
	Splinter = 0.16,
	Conductor = 0.14,
	NextOfKin = 0.24,
	ShipShot = 0.13,
	BoxThrow = 0.2,
}
-- For a cue whose hit lands when its art says so: takes what shows that hit. Nil for any other cue
-- (LANDS), and when the art isn't there. `root` is the fighter's the cue came from.
local function holdFor(cue: string, layer: Frame, root: Frame?): ((land: () -> ()) -> ())?
	return if cue == "ShadeHit" and root then FallenShades.hold(layer, root) else nil
end
local BLASTS: { [string]: LaterModule } = {
	GoBig = GoBig,
	HighFive = HighFive,
	GrowingPains = GrowingPains,
	EverybodySolos = EverybodySolos,
	ThreeDuds = ThreeDuds,
	DoubleExposure = DoubleExposure,
	TimeOnTarget = TimeOnTarget,
	PreEmptiveStrike = PreEmptiveStrike,
	TheDrop = TheDrop,
	RollingBlackout = RollingBlackout,
	GiveAndTake = GiveAndTake,
	NowhereToDuck = NowhereToDuck,
	TotalEclipse = TotalEclipse,
	LastRites = LastRites,
	HitTheFloor = HitTheFloor,
	TheFloorIsLava = TheFloorIsLava,
	ManyHappyReturns = ManyHappyReturns,
	ContentsUnderPressure = ContentsUnderPressure,
	TableFlip = TableFlip,
	RoundTable = RoundTable,
	MillionYearNap = MillionYearNap,
}
-- The same for each tick of a pool (PoolTick), by the ultimate.
local TICKS: { [string]: LaterModule } = {
	HalfLife = HalfLife,
	TheFloorIsLava = TheFloorIsLava,
	OneWord = OneWord,
}

-- How long what lands with a finale takes to land: by the ultimate for a DelayedBlast, by the cue for a
-- FighterProc. The ultimate's hits of the same step show then.
local FINALES: { [string]: number } = {
	EverybodySolos = 0.12,
	ThreeDuds = 0.06,
	DoubleExposure = 0.13,
	PointBlank = 0.04,
	StormCrash = 0.12,
	TimeOnTarget = 0.16,
	PreEmptiveStrike = 0.26,
	TheDrop = 0.1,
	FireRun = 0.1,
	RollingBlackout = 0.16,
	FlopLand = 0.12,
	WallShove = 0.16,
	GiveAndTake = 0.14,
	RowSweep = 0.1,
	NowhereToDuck = 0.2,
	TotalEclipse = 0.16,
	CrystalBurst = 0.12,
	LastRites = 0.14,
	HitTheFloor = 0.12,
	TheFloorIsLava = 0.2,
	ManyHappyReturns = 0.22,
	ContentsUnderPressure = 0.14,
	TableFlip = 0.12,
	RoundTable = 0.48,
	MillionYearNap = 0.24,
	Tantrum = 0.1,
}

-- Whether the ultimate still hits after its scene (a blast, a pool, birds): those hits show at once.
local function hitsLater(ultimate: HeroDefinitions.Ultimate): boolean
	return ultimate.delayedBlast ~= nil
		or ultimate.limbo ~= nil
		or ultimate.pool ~= nil
		or ultimate.zone ~= nil
		or ultimate.wingmen ~= nil
		or ultimate.swat ~= nil
		or ultimate.inside ~= nil
		or ultimate.solos ~= nil
		or ultimate.duds ~= nil
		or ultimate.grab ~= nil
		or ultimate.double ~= nil
		or ultimate.doors ~= nil
		or ultimate.landfall ~= nil
		or ultimate.blaze ~= nil
		or ultimate.beats ~= nil
		or ultimate.firstShots ~= nil
		or ultimate.blackout ~= nil
		or ultimate.wheel ~= nil
		or ultimate.flop ~= nil
		or ultimate.wall ~= nil
		or ultimate.loan ~= nil
		or ultimate.giveTake ~= nil
		or ultimate.pierce ~= nil
		or ultimate.rows ~= nil
		or ultimate.monolith ~= nil
		or ultimate.fleet ~= nil
		or ultimate.tantrum ~= nil
		or ultimate.crate ~= nil
end

-- The wave is over (or the battle dropped what was still to land): whatever still goes on ends. Ms.
-- Wonder's fists, Metal Monger's duds, the second Phantom, Radioactive Guy's Half-Life, Ezzkil Sten's wires
-- and his open hole, Red Dynamo's wheel, Canto's rings, Sentri's sun and his eclipse, Bokpai's splinters,
-- Rama Tit's policies, B-Bomb's pressure, Exudos' discs, Wonder Skroll's force field and Happy Homan's box wait for
-- the next wave if there is one (`carry`).
-- Masteros's trophies hang until the battle is over: also when the player is asked about a revive (`asked`).
local function releaseLasting(layer: Frame, carry: boolean?, asked: boolean?)
	Wingmen.release(layer)
	if not carry and not asked then
		TrophyRoom.release(layer)
	end
	if not carry then
		GoBig.release(layer)
		HighFive.release(layer)
		ThreeDuds.release(layer)
		DoubleExposure.release(layer)
		HalfLife.release(layer)
		SharedDrive.release(layer)
		ZeroDay.release(layer)
		PerpetualMotion.release(layer)
		OnLoan.release(layer)
		GoodMorning.release(layer)
		TotalEclipse.release(layer)
		RoughEdges.release(layer)
		LifeInsurance.release(layer)
		ContentsUnderPressure.release(layer)
		RoundTable.release(layer)
		TheRightTool.release(layer)
		LunchIsOnMe.release(layer)
	end
	SwatTeam.release(layer)
	InsideJob.release(layer)
	EverybodySolos.release(layer)
	BorrowedArmor.release(layer)
	Landfall.release(layer)
	LeftRunning.release(layer)
	SpontaneousCombustion.release(layer)
	PreEmptiveStrike.release(layer)
	TheDrop.release(layer)
	RollingBlackout.release(layer)
	BellyFlop.release(layer)
	NoFlyZone.release(layer)
	GiveAndTake.release(layer)
	CutThrough.release(layer)
	NowhereToDuck.release(layer)
	FallenShades.release(layer)
	BorrowedFace.release(layer)
	DoNotTouch.release(layer)
	LastRites.release(layer)
	HitTheFloor.release(layer)
	TheFloorIsLava.release(layer)
	TheyWereNeverTombs.release(layer)
	ManyHappyReturns.release(layer)
	GroupHug.release(layer)
	TemperTantrum.release(layer)
	TableFlip.release(layer)
	HigherGround.release(layer)
	MillionYearNap.release(layer)
	DuckAndCover.release(layer)
	PickedOut.release(layer)
end

-- A fighter fell. (Ms. Wonder's fist still comes down, the duds still go off, The Drop plays on and Sentri's sun
-- still comes back, as they do in the battle.)
local function fallen(layer: Frame, source: number, root: Frame)
	HighFive.fallen(root)
	WrongDoor.fallen(root)
	LeftRunning.fallen(root)
	PreEmptiveStrike.fallen(root)
	DailyDose.fallen(root)
	ZeroDay.fallen(root)
	BowDown.fallen(root)
	LastRites.fallen(root)
	NextOfKin.fallen(root)
	HigherGround.fallen(root)
	PickedOut.fallen(root)
	SwatTeam.release(layer, source)
	InsideJob.release(layer, source)
	EverybodySolos.release(layer, source)
	BorrowedArmor.release(layer, source)
	Landfall.release(layer, source)
	LeftRunning.release(layer, source)
	SpontaneousCombustion.release(layer, source)
	PreEmptiveStrike.release(layer, source)
	PerpetualMotion.release(layer, source)
	BellyFlop.release(layer, source)
	NoFlyZone.release(layer, source)
	OnLoan.release(layer, source)
	GoodMorning.release(layer, source)
	BorrowedFace.release(layer, source)
	RoughEdges.release(layer, source)
	DoNotTouch.release(layer, source)
	HitTheFloor.release(layer, source)
	TheyWereNeverTombs.release(layer, source)
	ContentsUnderPressure.release(layer, source)
	TemperTantrum.release(layer, source)
	DuckAndCover.release(layer, source)
	PickedOut.release(layer, source)
	TheRightTool.release(layer, source)
	LunchIsOnMe.release(layer, source)
end

-- The screen closes.
local function clearLasting(layer: Frame)
	Wingmen.clear(layer)
	GoBig.clear(layer)
	HighFive.clear(layer)
	SwatTeam.clear(layer)
	InsideJob.clear(layer)
	EverybodySolos.clear(layer)
	ThreeDuds.clear(layer)
	BorrowedArmor.clear(layer)
	DoubleExposure.clear(layer)
	Landfall.clear(layer)
	LeftRunning.clear(layer)
	SpontaneousCombustion.clear(layer)
	PreEmptiveStrike.clear(layer)
	TheDrop.clear(layer)
	HalfLife.clear(layer)
	SharedDrive.clear(layer)
	ZeroDay.clear(layer)
	RollingBlackout.clear(layer)
	PerpetualMotion.clear(layer)
	BellyFlop.clear(layer)
	NoFlyZone.clear(layer)
	OnLoan.clear(layer)
	GiveAndTake.clear(layer)
	CutThrough.clear(layer)
	NowhereToDuck.clear(layer)
	GoodMorning.clear(layer)
	TotalEclipse.clear(layer)
	FallenShades.clear(layer)
	BorrowedFace.clear(layer)
	RoughEdges.clear(layer)
	DoNotTouch.clear(layer)
	LastRites.clear(layer)
	HitTheFloor.clear(layer)
	TheFloorIsLava.clear(layer)
	LifeInsurance.clear(layer)
	TheyWereNeverTombs.clear(layer)
	ManyHappyReturns.clear(layer)
	ContentsUnderPressure.clear(layer)
	GroupHug.clear(layer)
	TemperTantrum.clear(layer)
	TableFlip.clear(layer)
	HigherGround.clear(layer)
	RoundTable.clear(layer)
	MillionYearNap.clear(layer)
	DuckAndCover.clear(layer)
	PickedOut.clear(layer)
	TheRightTool.clear(layer)
	TrophyRoom.clear(layer)
	LunchIsOnMe.clear(layer)
end

local WORDS: { [HeroDefinitions.UltimateKind]: string } = {
	RageSmash = "SMASH!",
	BoulderCrash = "CRASH!",
	ShieldCharge = "WHAM!",
	TendrilEruption = "SHRAKK!",
	FeralLunge = "SLASH!",
	QuantumQuake = "KA-THOOM!",
	TitaniumHaymaker = "KA-POW!",
	GemCataclysm = "SNAP!",
	SurvivalOfTheFittest = "RUPTURE!",
	ReactorBarrier = "VWOOM!",
	SeismicSlam = "KRUNCH!",
	ThornLash = "THWAKK!",
	PulseBarrage = "ZZZAP!",
	EmeraldHex = "KRA-THOOOM!",
	AnnihilationRay = "VRAAAAM!",
	ChaosPortal = "RRRIIIP!",
	ShockChain = "KZZ-TAK!",
	TalonDive = "SKREE!",
	DetonatorPunch = "CLICK!",
	VenomTail = "SSST!",
	DarkforceSlash = "SHRRAK!",
	StarPortalBarrage = "KA-POW!",
	GlaiveCrescent = "SHWING!",
	CopycatCombo = "KLANG!",
	StarlightSpears = "ZRAKK!",
	SpearStorm = "SHHK-KLANG!",
	BoundingFury = "RRRAWR!",
	ArmShockwave = "KLANG-DOOM!",
	Ricochet = "WHAP-WHAP!",
	DaggerVolley = "SHINK!",
	KatanaCyclone = "SLICE 'N' DICE!",
	Reaping = "SHHHNK!",
	SwordSun = "SHING!",
	AntimatterBurst = "KRAKOOM!",
	InfinityAnnihilation = "ZRAAAM!",
	DaywalkerCross = "SHRAAK!",
	KingInBlack = "KRRROOOM!",
	DestroyersSpin = "SHRRK-SHRRK!",
	GreatApeSlam = "BOOM-KRAKK!",
	TailSweep = "WHUMMP!",
	RhinoCharge = "KA-RAMMM!",
	WinterProtocol = "KRA-KOOM!",
	BerserkerFrenzy = "SHRRRAK!",
	Shatterweb = "KRISHH!",
	PhotonCaptain = "FWOOM!",
	VibraniumAbsorption = "KA-BOOM!",
	DevouringVortex = "SHWOOP!",
	KrakenProtocol = "KA-CHUNK!",
	LimboGates = "SHING!",
	RingDominion = "KRA-TANG!",
	Ragnarok = "KRA-KOOM!",
	GhostIaido = "SHING!",
	NovaOutlaw = "NOVA!",
	MissileSwarm = "KABOOM!",
	TesseractCage = "KRACK!",
	TrickShot = "BULLSEYE!",
	Resonance = "BWOMM!",
	Warforge = "BLAM!",
	AllIn = "ALL IN!",
	ShieldDive = "WHAM!",
	CrimsonGaze = "ZZZAP!",
	NanoArsenal = "KRA-BOOM!",
	VoidWhisper = "CRUSH!",
	SovereignStorm = "KRAK!",
	Firestorm = "FWOOSH!",
	HallowOverlord = "KABOOM!",
	TemporalEcho = "TIK-TOK!",
	ArmyOfHel = "RISE!",
	DominionOmega = "VRRRM!",
	Tempest = "THOOM!",
	CometRun = "ZOOM!",
	ContainmentGrid = "LOCK!",
	HellfireJudgment = "CLANK!",
	Overmind = "PULSE!",
	DirectorsStrike = "LOCKED!",
	SlingRingSanctuary = "SANCTUARY!",
	EdenLullaby = "HUSH!",
	IllusionDome = "DECOY!",
	SpiritOfBast = "ROAR!",
	Yggdrasil = "BLOOM!",
	BoundlessDome = "BOING!",
	DreadPact = "PACT!",
	PhoenixEternal = "REBORN!",
	Paragon = "KRA-STAR!",
	ImmortalZeal = "SHRANG!",
	Mimic = "CLANG!",
	ConvergingSpears = "KRAK!",
	HarvestMoon = "SHRAAK!",
	MaximumMayhem = "SHING!",
	FrozenMoment = "ZIIIP!",
	YinAndYang = "WHUM!",
	RedRoomProtocol = "KZZZT!",
	VibraniumResonance = "THRUM!",
	TalonCyclone = "SWOOOSH!",
	DeadMansSwitch = "KA-BOOM!",
	LightsOut = "KRAK!",
	VenomBurst = "SPLAT!",
	UnibeamOverdrive = "ZRRR-KRAK!",
	CrimsonEarthbreaker = "KRRUNCH!",
	ClobberinTime = "KLOBBER!",
	Steelquake = "KLANG!",
	TectonicMace = "KRA-THOOM!",
	Devour = "CHOMP!",
	Worldbreaker = "KRAKABOOM!",
	Bounty = "KA-CHING!",
	ObsidianEruption = "KRA-KOOM!",
	DuneTitan = "GRRRAAAH!",
	PymPunch = "KA-POW!",
	Worthy = "THRA-KOOM!",
	AlphaInstinct = "RRRAAAWR!",
	NullVendetta = "SHHK-SHHK!",
	RoarOfTheJabari = "HOOO-RAAAH!",
	AcidMire = "HSSSSS!",
	IronhornCharge = "KA-RAMMM!!",
	WorldrootCocoon = "I AM ROOTED!",
	KingpinsCrush = "KRUSHH!",
	ChainHammer = "KLANG-KRAKK!",
	SandGiant = "GRRRAAAH!",
	BusterBarrier = "KA-THOOM!",
	UnstoppableCharge = "KRAAASH!",
	KineticBurst = "VRRRMM!",
	PowerDrain = "VWOOM!",
	TentacleRampage = "KA-CHUNK!",
	LimboStep = "SHIIING!",
	TenRings = "FWOOSH!",
	MachBlitz = "ZWOOOSH!",
	WebBarrage = "THWIP-THWIP!",
	BinaryBeam = "FZZZAAAM!",
	RootSnare = "KRRRAK!",
	Mirage = "NOW YOU SEE ME!",
	EmpathicBloom = "AHHH...",
	ForceBubbles = "VWOOSH!",
	ShieldOfTheSeraphim = "SHIMMM!",
	FishbowlDrones = "ZAK-ZAK!",
	FieldOrders = "MOVE OUT!",
	RadiantAegis = "SHINE ON!",
	PulseOverdrive = "POWER UP!",
	TimeLoop = "ONCE MORE!",
	PhoenixForce = "RISE!",
	ElasticWall = "BOING!",
	ExplosiveArrow = "KRAK-BOOM!",
	FullArsenal = "BRA-KA-BOOM!",
	TimeRift = "KRR-TICK!",
	FireTornado = "FWOORL!",
	TwinBlasters = "KA-CHAK!",
	PumpkinBombs = "KRA-KOOM!",
	BladeField = "SHRRAANG!",
	OpticBlast = "VZIP-KRAK!",
	SentinelBeam = "VRAAAM!",
	PenanceStare = "KRAK!",
	MindLock = "NNNG-KT!",
	IronSphere = "KLANG-GNNK!",
	CubeSurge = "KLIK-KRACK!",
	GrenadeBarrage = "CHUNK-BOOM!",
	ThunderSquall = "SHHH-KRAK!",
	WingStorm = "SKRREE!",
	VibroShockwave = "KA-THRUMMM!",
	RoyalFlush = "FWIP-KA-BOOM!",
	DebrisStorm = "KRRUNCH!",
	ChainLightning = "KZZZAK-AK-AK!",
	PowerCosmic = "VWOOOSH-KRAKOOM!",
	PsionicCataclysm = "VWHUMMMM-KRSSSH!",
	Unibeam = "ZZZAP!",
	WebTrap = "THWIP!",
	ShieldWall = "CLANG!",
	ThunderStorm = "KRA-KOOM!",
	ArrowRain = "THWACK!",
	BulletsAndBatons = "BLAM-KRAK!",
	LooseEnds = "ZZZT-SNAP!",
	MeetInTheMiddle = "FZZT-BOOM!",
	RainCheck = "SHUNK-SHUNK!",
	NotOnMyWatch = "KLANNNG!",
	RedComet = "FWOOO-BOOM!",
	NoWitnesses = "SHHHK!",
	BladeLotus = "SHING-SHING!",
	OrderInTheCourt = "ORDER!",
	FourthWall = "KRRRSSH!",
	SpeedOfLight = "ZWIIING!",
	FullSpectrum = "SHIIINE!",
	BuzzCut = "BZZZZT!",
	CloseShave = "SNIP-SNAP!",
	ColdFront = "KRRRACK!",
	SnowedIn = "WHOOOSH!",
	JumperCables = "KZZZT!",
	FullCircuit = "WHA-KRAKK!",
	ThirdTime = "NAILED IT!",
	Wingmen = "SKREEE!",
	BuyOneGetOne = "KRANG-KRASH!",
	PriceMatch = "KRA-KOOM!",
	GoBig = "KER-POWWW!",
	HighFive = "SMACK!",
	SwatTeam = "BZZZ-ZAP!",
	GrowingPains = "SNAP BACK!",
	InsideJob = "KER-SPLITCH!",
	Liquidation = "CHA-CHING!",
	CountIn = "FOUR!",
	EverybodySolos = "ENCORE!",
	ThreeDuds = "KA-BLOOEY!",
	BorrowedArmor = "KRA-ZAAAP!",
	DoubleExposure = "FWA-SHINK!",
	WrongDoor = "RRRIP!",
	SpinCycle = "WHIRRRL!",
	Landfall = "VROOOOSH!",
	FlashPoint = "FWA-FOOOM!",
	SpontaneousCombustion = "FWUMPH!",
	TimeOnTarget = "KRA-KA-BOOM!",
	PreEmptiveStrike = "TOO SLOW!",
	GreatestHits = "WUB-WUBBB!",
	TheDrop = "BWAAAMP!",
	HalfLife = "VRRRUMMM!",
	ChainReaction = "CRITICAL!",
	SharedDrive = "KZZZ-KRAK!",
	ZeroDay = "404!",
	RollingBlackout = "LIGHTS ON!",
	PerpetualMotion = "VRRRR-KRANG!",
	BellyFlop = "KER-SPLAAAT!",
	NoFlyZone = "FWOOOOM!",
	OnLoan = "ON LOAN!",
	GiveAndTake = "KRA-TANNNG!",
	CutThrough = "VRRRAAAK!",
	NowhereToDuck = "ZZZ-KRASSH!",
	TotalEclipse = "RISE AND SHINE!",
	HesTheFake = "GOTCHA!",
	TrustNoOne = "WHO'S WHO?!",
	CrystalGarden = "KRA-SHINNNK!",
	DoNotTouch = "TOLD YOU!",
	LastRites = "SHHHINK!",
	TheGreatEqualizer = "ALL EVEN!",
	HitTheFloor = "FLOORED!",
	TheFloorIsLava = "HOT! HOT! HOT!",
	LifeInsurance = "SIGN HERE!",
	TheyWereNeverTombs = "LIFTOFF!",
	ManyHappyReturns = "MISSED ME?",
	NineLives = "NINE LIVES!",
	PickUpTheSpare = "SPARE!",
	ContentsUnderPressure = "KA-BLOOEY!",
	KnockKnock = "KNOCK, KNOCK!",
	FistSalute = "SALUTE!",
	GroupHug = "SQUEEZE!",
	HeartToHeart = "BA-DUMP!",
	Undermined = "MIND THE GAP!",
	FountainOfYouth = "GUSHER!",
	FiveMinutesAgo = "TOO LATE!",
	TimesUp = "TIME'S UP!",
	KnuckleSandwich = "CLAP!",
	FourAgainstOne = "FOUR TO ONE!",
	TemperTantrum = "WAAAH!",
	TableFlip = "TABLE FLIP!",
	GiveMeTwenty = "DISMISSED!",
	ShockAndAwe = "AT EASE!",
	HigherGround = "UPSY-DAISY!",
	RoundTable = "DINNER'S SERVED!",
	FindersKeepers = "FINDERS KEEPERS!",
	MillionYearNap = "WAKEY WAKEY!",
	OneWord = "NO.",
	UntilSomethingBreaks = "BREAK!",
	LunchIsOnMe = "ORDER UP!",
}

return {
	SCENES = SCENES,
	WORDS = WORDS,
	DetonatorPunch = DetonatorPunch,
	LimboStep = LimboStep,
	AcidMire = AcidMire,
	TankGround = TankGround,
	Bounty = Bounty,
	ObsidianEruption = ObsidianEruption,
	FrozenMoment = FrozenMoment,
	FighterEffects = FighterEffects,
	WinterProtocol = WinterProtocol,
	RainCheck = RainCheck,
	SnowedIn = SnowedIn,
	Wingmen = Wingmen,
	LASTING = LASTING,
	BLASTS = BLASTS,
	TICKS = TICKS,
	SILENT = SILENT,
	LANDS = LANDS,
	holdFor = holdFor,
	FINALES = FINALES,
	hitsLater = hitsLater,
	releaseLasting = releaseLasting,
	clearLasting = clearLasting,
	fallen = fallen,
}
