--!strict
-- The team-ups (docs/TEAM_UPS.md): the owner's 52 pairs of heroes who are stronger on the same team.
-- While both are on it, each of the two gets the pair's stat and its status effect.
--
-- The pairs are the owner's: the first 23 on 2026-12-22, 22 more on 2026-12-28 with their names,
-- and 7 for story act 3's heroes on 2026-12-29, also with their names.
-- The first 23 names and all the stats and effects are Claude's proposals. How big the stat
-- is comes from the two heroes' rarities (TeamUps.share: 20% to 30%). A hero is in one pair at most,
-- so a team of four can have two team-ups.
--
-- `stat` is one of the stats where 20% to 30% is a fair bonus: attack, maxHp, attackSpeed,
-- energyGain or special. As much crit chance, dodge, lifesteal or defense would be worth two to
-- three times that (GearConfig.POINT), and would run into its cap.
--
-- `status` is a status effect (StatusEffects) and when it comes:
--   "Attack": every `every`th normal attack of either hero puts it on that hero's target.
--   "WaveStart": both heroes get it at the start of each wave.
--   "Ultimate": both heroes get it when either of them uses their ultimate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

export type Trigger = "Attack" | "WaveStart" | "Ultimate"

export type Status = {
	on: Trigger,
	every: number?,
	effect: StatusEffects.Effect,
	seconds: number,
	-- 0 for a hold (Stun, Freeze), which has no size.
	strength: number,
}

export type TeamUp = {
	id: string,
	name: string,
	-- The two heroes (HeroDefinitions ids).
	heroes: { string },
	stat: GearTypes.Stat,
	status: Status,
}

local TeamUpDefinitions: { TeamUp } = {
	{
		id = "ForceFamily",
		name = "Force Family",
		heroes = { "StretchyHero", "InvisibleHero" },
		stat = "maxHp",
		status = { on = "WaveStart", effect = "Guard", seconds = 8, strength = 0.3 },
	},
	{
		id = "HotRocks",
		name = "Hot Rocks",
		heroes = { "FlameHero", "RockHero" },
		stat = "attack",
		status = { on = "Attack", every = 3, effect = "Burn", seconds = 5, strength = 0.2 },
	},
	{
		id = "BarkAndBlast",
		name = "Bark and Blast",
		heroes = { "RocketVermin", "Trunk" },
		stat = "attack",
		status = { on = "WaveStart", effect = "Shield", seconds = 10, strength = 0.12 },
	},
	{
		id = "MastersOfTime",
		name = "Masters of Time",
		heroes = { "Wung", "SorcererHero" },
		stat = "energyGain",
		status = { on = "Attack", every = 4, effect = "Slow", seconds = 3, strength = 0.2 },
	},
	{
		id = "TribalMight",
		name = "Tribal Might",
		heroes = { "Mpaku", "Akoya" },
		stat = "maxHp",
		status = { on = "WaveStart", effect = "Might", seconds = 8, strength = 0.2 },
	},
	{
		id = "CalmAndFury",
		name = "Calm and Fury",
		heroes = { "InvisibleWarrior", "EmpathyAlien" },
		stat = "maxHp",
		status = { on = "Ultimate", effect = "Might", seconds = 5, strength = 0.15 },
	},
	{
		id = "RoyalSiblings",
		name = "Royal Siblings",
		heroes = { "Shukri", "PantherHero" },
		stat = "attackSpeed",
		status = { on = "Ultimate", effect = "Haste", seconds = 5, strength = 0.15 },
	},
	{
		id = "OldComrades",
		name = "Old Comrades",
		heroes = { "ColdSoldier", "ShieldHero" },
		stat = "attack",
		status = { on = "Attack", every = 6, effect = "Freeze", seconds = 1, strength = 0 },
	},
	{
		id = "WildCards",
		name = "Wild Cards",
		heroes = { "Gamble", "Beasto" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "Blind", seconds = 3, strength = 0.2 },
	},
	{
		id = "BestFrenemies",
		name = "Best Frenemies",
		heroes = { "Deathpool", "ClawMutant" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 3, effect = "Bleed", seconds = 4, strength = 0.2 },
	},
	{
		id = "TitansEnforcers",
		name = "Titan's Enforcers",
		heroes = { "CullObsi", "EbonyMao" },
		stat = "maxHp",
		status = { on = "Attack", every = 4, effect = "Weaken", seconds = 4, strength = 0.2 },
	},
	{
		id = "TillDeath",
		name = "Till Death",
		heroes = { "ProximaNight", "CorveGlavius" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "Moonless", seconds = 4, strength = 0.12 },
	},
	{
		id = "ArmoredAllies",
		name = "Armored Allies",
		heroes = { "BattleMachine", "MetalHero" },
		stat = "special",
		status = { on = "Attack", every = 4, effect = "ArmorBreak", seconds = 4, strength = 0.12 },
	},
	{
		id = "ThunderAndLies",
		name = "Thunder and Lies",
		heroes = { "ThunderHero", "DeceptiveGod" },
		stat = "energyGain",
		status = { on = "Attack", every = 4, effect = "Confuse", seconds = 3, strength = 0.25 },
	},
	{
		id = "PsychicRapport",
		name = "Psychic Rapport",
		heroes = { "LaserEye", "JeanGravy" },
		stat = "attack",
		status = { on = "Ultimate", effect = "Might", seconds = 5, strength = 0.2 },
	},
	{
		id = "MindStorm",
		name = "Mind Storm",
		heroes = { "MindProfessor", "StormMutant" },
		stat = "energyGain",
		status = { on = "WaveStart", effect = "Haste", seconds = 6, strength = 0.25 },
	},
	{
		id = "UnstoppableForce",
		name = "Unstoppable Force",
		heroes = { "ProfessorMagnet", "JuggTitan" },
		stat = "maxHp",
		status = { on = "WaveStart", effect = "Reflect", seconds = 10, strength = 0.5 },
	},
	{
		id = "TwinChaos",
		name = "Twin Chaos",
		heroes = { "RedWitch", "SpeedySilver" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 4, effect = "ArmorBreak", seconds = 4, strength = 0.15 },
	},
	{
		id = "SelfRepair",
		name = "Self-Repair",
		heroes = { "Oracle", "MadRobot" },
		stat = "attack",
		status = { on = "Ultimate", effect = "Regen", seconds = 5, strength = 0.04 },
	},
	{
		id = "SwampShock",
		name = "Swamp Shock",
		heroes = { "Reptile", "ElectricHero" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 6, effect = "Stun", seconds = 1, strength = 0 },
	},
	{
		id = "SkullAndCrossbones",
		name = "Skull and Crossbones",
		heroes = { "CrossSkeletonHero", "RedSkeleton" },
		stat = "attack",
		status = { on = "Attack", every = 3, effect = "Burn", seconds = 4, strength = 0.15 },
	},
	{
		id = "SmokeAndTalons",
		name = "Smoke and Talons",
		heroes = { "CondorHero", "EnigmaHero" },
		stat = "attack",
		status = { on = "Attack", every = 3, effect = "Bleed", seconds = 4, strength = 0.15 },
	},
	{
		id = "SinisterScience",
		name = "Sinister Science",
		heroes = { "DrSquidHero", "GreenImp" },
		stat = "special",
		status = { on = "Attack", every = 4, effect = "Poison", seconds = 4, strength = 0.01 },
	},

	-- The 22 of 2026-12-28.
	{
		id = "RedRoomSisters",
		name = "Red Room Sisters",
		heroes = { "AgentHero", "AgentSister" },
		stat = "attack",
		status = { on = "Attack", every = 6, effect = "Stun", seconds = 1, strength = 0 },
	},
	{
		id = "PerfectAim",
		name = "Perfect Aim",
		heroes = { "ArrowHero", "ArrowApprentice" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "ArmorBreak", seconds = 4, strength = 0.12 },
	},
	{
		id = "FatherAndDaughter",
		name = "Father and Daughter",
		heroes = { "InsectMan", "Barber" },
		stat = "maxHp",
		status = { on = "WaveStart", effect = "Shield", seconds = 10, strength = 0.12 },
	},
	{
		id = "DevilsRomance",
		name = "Devil's Romance",
		heroes = { "DareDemon", "Elektri" },
		stat = "special",
		status = { on = "Attack", every = 3, effect = "Bleed", seconds = 4, strength = 0.15 },
	},
	{
		id = "GammaFamily",
		name = "Gamma Family",
		heroes = { "AngryHero", "AngryWoman" },
		stat = "attack",
		status = { on = "WaveStart", effect = "Might", seconds = 8, strength = 0.2 },
	},
	{
		id = "SymbioticBloodline",
		name = "Symbiotic Bloodline",
		heroes = { "SymbioteVigilante", "SymbioteFather" },
		stat = "special",
		status = { on = "Ultimate", effect = "Regen", seconds = 5, strength = 0.03 },
	},
	{
		id = "AerialLegacy",
		name = "Aerial Legacy",
		heroes = { "WingedHero", "WingedJuan" },
		stat = "attackSpeed",
		status = { on = "WaveStart", effect = "Haste", seconds = 6, strength = 0.2 },
	},
	{
		id = "MarvelLegacy",
		name = "Marvel Legacy",
		heroes = { "StarHero", "MsWonder" },
		stat = "energyGain",
		status = { on = "Ultimate", effect = "Might", seconds = 5, strength = 0.15 },
	},
	{
		id = "CrimsonTitanium",
		name = "Crimson Titanium",
		heroes = { "RedDynamoHero", "TitaniumGuyHero" },
		stat = "maxHp",
		status = { on = "Attack", every = 4, effect = "ArmorBreak", seconds = 4, strength = 0.12 },
	},
	{
		id = "DarkAvengers",
		name = "Dark Avengers",
		heroes = { "SevenElevenShield", "Sentri" },
		stat = "maxHp",
		status = { on = "Attack", every = 4, effect = "Blind", seconds = 3, strength = 0.2 },
	},
	{
		id = "CriminalEmpire",
		name = "Criminal Empire",
		heroes = { "BosspinHero", "CowseyeHero" },
		stat = "special",
		status = { on = "Attack", every = 4, effect = "Confuse", seconds = 3, strength = 0.25 },
	},
	{
		id = "CosmicObsession",
		name = "Cosmic Obsession",
		heroes = { "GauntletTitan", "GodKiller" },
		stat = "special",
		status = { on = "Attack", every = 4, effect = "Weaken", seconds = 4, strength = 0.2 },
	},
	{
		id = "SiblingsOfSteel",
		name = "Siblings of Steel",
		heroes = { "SteelMutant", "Magika" },
		stat = "attackSpeed",
		status = { on = "WaveStart", effect = "Shield", seconds = 10, strength = 0.12 },
	},
	{
		id = "QuantumConflict",
		name = "Quantum Conflict",
		heroes = { "VaspHero", "YellowcoatHero" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 3, effect = "Burn", seconds = 5, strength = 0.15 },
	},
	{
		id = "MastersOfEvil",
		name = "Masters of Evil",
		heroes = { "WhirlgustHero", "SnowTempestHero" },
		stat = "energyGain",
		status = { on = "Attack", every = 6, effect = "Freeze", seconds = 1, strength = 0 },
	},
	{
		id = "Thunderbolts",
		name = "Thunderbolts",
		heroes = { "PhantomHero", "RedProtector" },
		stat = "maxHp",
		status = { on = "Ultimate", effect = "Guard", seconds = 5, strength = 0.2 },
	},
	{
		id = "StaneLegacy",
		name = "Stane Legacy",
		heroes = { "MetalMongerHero", "EzzkilStenHero" },
		stat = "energyGain",
		status = { on = "Attack", every = 4, effect = "ArmorBreak", seconds = 4, strength = 0.12 },
	},
	{
		id = "StolenCosmicPower",
		name = "Stolen Cosmic Power",
		heroes = { "DrDemice", "MetalSurfer" },
		stat = "special",
		status = { on = "Ultimate", effect = "Might", seconds = 5, strength = 0.2 },
	},
	{
		id = "UltimateConnection",
		name = "Ultimate Connection",
		heroes = { "AzureMarvel", "QuantumLight" },
		stat = "energyGain",
		status = { on = "Ultimate", effect = "Shield", seconds = 10, strength = 0.12 },
	},
	{
		id = "LethalLegion",
		name = "Lethal Legion",
		heroes = { "LivingBeamHero", "RadioactiveGuyHero" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "Poison", seconds = 4, strength = 0.01 },
	},
	{
		id = "DominionOfDeath",
		name = "Dominion of Death",
		heroes = { "Hellene", "Conqueror" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 4, effect = "Slow", seconds = 3, strength = 0.2 },
	},
	{
		id = "MidnightSons",
		name = "Midnight Sons",
		heroes = { "Saber", "SkullRider" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 4, effect = "Moonless", seconds = 4, strength = 0.12 },
	},
	-- Story act 3's heroes.
	{
		id = "SubterraneanDominion",
		name = "Subterranean Dominion",
		heroes = { "TyranHero", "MoleGuyGagintoHero" },
		stat = "maxHp",
		status = { on = "Attack", every = 4, effect = "Confuse", seconds = 3, strength = 0.25 },
	},
	{
		id = "SkrollEmpire",
		name = "Skroll Empire",
		heroes = { "BokpaiHero", "WonderSkrollHero" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "Confuse", seconds = 3, strength = 0.25 },
	},
	{
		id = "CouncilOfConquerors",
		name = "Council of Conquerors",
		heroes = { "RamaTitHero", "RedCenturiHero" },
		stat = "maxHp",
		status = { on = "Attack", every = 4, effect = "Slow", seconds = 3, strength = 0.2 },
	},
	{
		id = "BrotherhoodAssassins",
		name = "Brotherhood Assassins",
		heroes = { "MorphiqueHero", "BladetoothHero" },
		stat = "attackSpeed",
		status = { on = "Attack", every = 4, effect = "Blind", seconds = 3, strength = 0.2 },
	},
	{
		id = "HorsemanOfDeath",
		name = "Horseman of Death",
		heroes = { "ArkangelHero", "Crisis" },
		stat = "energyGain",
		status = { on = "Attack", every = 4, effect = "Moonless", seconds = 4, strength = 0.12 },
	},
	{
		id = "GammaBrotherhood",
		name = "Gamma Brotherhood",
		heroes = { "BBombHero", "RedAngryHeroHero" },
		stat = "maxHp",
		status = { on = "Ultimate", effect = "Regen", seconds = 5, strength = 0.03 },
	},
	{
		id = "GammaAbominations",
		name = "Gamma Abominations",
		heroes = { "AbomHero", "AberrantCroHero" },
		stat = "attack",
		status = { on = "Attack", every = 4, effect = "Weaken", seconds = 4, strength = 0.2 },
	},
}

return TeamUpDefinitions
