--!strict
-- The team-ups (docs/TEAM_UPS.md): the owner's 23 pairs of heroes (2026-12-22) who are stronger on
-- the same team. While both are on it, each of the two gets the pair's stat and its status effect.
--
-- The pairs are the owner's; their names, stats and effects are Claude's proposals. How big the stat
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
}

return TeamUpDefinitions
