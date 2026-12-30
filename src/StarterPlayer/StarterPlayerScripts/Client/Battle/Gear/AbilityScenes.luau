--!strict
-- The gear abilities' scenes (see GearScene), by the piece whose ability each shows
-- (GearDefinitions). BattleView plays them. A piece without one here lands its ability at once.
-- G2 (2026-12-13): the first five, Act 1's chapters 1 to 5. G3 (2026-12-13): the other five, its
-- chapters 6 to 10. Act 2 (2026-12-24): ten more, one a chapter. Act 3
-- (2026-12-29): thirty, two Mythics (one of them an armor) and a Secret in each chapter.

local GearScene = require(script.Parent.GearScene)

local AbilityScenes: { [string]: GearScene.Module } = {
	CowseyesAdamantiumSai = require(script.Parent.SnapDecision),
	BosspinsEnergyCane = require(script.Parent.ProtectionRacket),
	CrossSkeletonsPowerGauntlets = require(script.Parent.BunkerBuster),
	ColdSoldiersBionicArm = require(script.Parent.DeadStopPiston),
	TesseractFragment = require(script.Parent.BlueRoom),
	RinosArmoredExoskeleton = require(script.Parent.SpikedPlates),
	ElectricsLightningCore = require(script.Parent.CircuitBreaker),
	DrSquidsMechanicalArms = require(script.Parent.FourPointLock),
	GreenImpsGlider = require(script.Parent.BuzzsawFlyby),
	SymbiotesLivingArmor = require(script.Parent.BlackGraft),
	-- Act 2.
	OmegaResonanceCannon = require(script.Parent.WhiteNoise),
	GodpeakCleaver = require(script.Parent.GodpeakFalls),
	SpearOfTheEternalDawn = require(script.Parent.Daybreak),
	ThunderlashGauntlets = require(script.Parent.Whiplash),
	RealitySeverer = require(script.Parent.CutTheWorld),
	QuantumHornetStinger = require(script.Parent.ShrinkAndSting),
	CrimsonOverlordArmor = require(script.Parent.CrimsonCurtain),
	IronMongerWarplate = require(script.Parent.EverythingMustGo),
	DragonfireFists = require(script.Parent.TwinDragonDance),
	SovereignsTenRings = require(script.Parent.TenAsOne),
	-- Act 3: a Mythic armor, another Mythic and a Secret in each chapter.
	ShapeshiftersHide = require(script.Parent.PerfectDisguise),
	MetamorphBlades = require(script.Parent.AnyoneCouldBeHer),
	CrownOfEvolution = require(script.Parent.TheNextStep),
	OverseerWarplate = require(script.Parent.HunterProtocol),
	AdaptiveCore = require(script.Parent.SearchAndDestroy),
	FinalDirective = require(script.Parent.PrimeDirective),
	LivingMagmaArmor = require(script.Parent.WalkingVolcano),
	TitansRubyHeart = require(script.Parent.NothingStopsIt),
	CataclysmAxe = require(script.Parent.SplitTheMountain),
	MagneticSovereignArmor = require(script.Parent.MagneticShell),
	CrownOfPolarity = require(script.Parent.IronStorm),
	PoleshiftBlade = require(script.Parent.CrushTheField),
	AbsorbingHide = require(script.Parent.StoneSteelAnything),
	AbominableHeart = require(script.Parent.GammaQuake),
	GammaKingsGauntlet = require(script.Parent.GroundZero),
	SupergammaArmor = require(script.Parent.BoilingOver),
	RedlineCore = require(script.Parent.RedAlert),
	AxeOfTheRedGeneral = require(script.Parent.LastWarning),
	UnseenMantle = require(script.Parent.NobodyThere),
	FourfoldSigil = require(script.Parent.AllFourAtOnce),
	WonderFist = require(script.Parent.WonderPunch),
	CelestialColossusArmor = require(script.Parent.StandOfTheGiant),
	CrownOfTheFirstOne = require(script.Parent.OnlyTheStrongRemain),
	ScepterOfEvolution = require(script.Parent.RewriteTheCode),
	CrystalGolemArmor = require(script.Parent.CrystalCavern),
	ScepterOfTheUnderground = require(script.Parent.GagintoWakes),
	HeartOfTheDeep = require(script.Parent.WakeTheDeep),
	ConquerorsChronalArmor = require(script.Parent.Paradox),
	Chronosphere = require(script.Parent.StopTheClock),
	EternitysEdge = require(script.Parent.TheFinalHour),
	-- Dunphy the Duck's, Infinite's secret boss.
	WebbedWarBoots = require(script.Parent.PutYourFootDown),
	DecoyDuck = require(script.Parent.ItsATrap),
	MallardPlate = require(script.Parent.ShoulderPods),
	NestEgg = require(script.Parent.ItsHatching),
	Quackmageddon = require(script.Parent.TheSkyIsFalling),
	-- The Silent King's Bag's (guilds).
	Shoutbreaker = require(script.Parent.WallOfSound),
	VowOfSilence = require(script.Parent.SilenceFalls),
	TheUnspoken = require(script.Parent.BreakTheSilence),
	TheLastWord = require(script.Parent.AndThatsFinal),
}

return AbilityScenes
