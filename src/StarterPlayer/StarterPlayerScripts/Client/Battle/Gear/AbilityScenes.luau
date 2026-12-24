--!strict
-- The gear abilities' scenes (see GearScene), by the piece whose ability each shows
-- (GearDefinitions). BattleView plays them. A piece without one here lands its ability at once.
-- G2 (2026-12-13): the first five, Act 1's chapters 1 to 5. G3 (2026-12-13): the other five, its
-- chapters 6 to 10. Act 2 (2026-12-24): ten more, one a chapter.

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
}

return AbilityScenes
