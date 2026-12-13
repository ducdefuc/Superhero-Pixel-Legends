--!strict
-- The gear abilities' scenes (see GearScene), by the piece whose ability each shows
-- (GearDefinitions). BattleView plays them. A piece without one here lands its ability at once.
-- G2 (2026-12-13): the first five, acts 1 to 5. G3 (2026-12-13): the other five, acts 6 to 9.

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
}

return AbilityScenes
