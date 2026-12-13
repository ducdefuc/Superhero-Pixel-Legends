--!strict
-- Boss Rush's ten Celestials, in the order a run fights them (owner, 2026-12-13), with what the BOSS
-- RUSH menu's dossier shows: the boss's level and recommended power (owner: 350,000 to 450,000
-- power, even across the ten; the levels 72 to 90 are labels), its TRAIT and SPECIAL, MORE INFO,
-- and the four pieces a win against it may rarely drop (GearDefinitions, act 0): three Secret, then
-- its Divine, which CELESTIAL SEEDS also craft. The fight itself is EnemyDefinitions' (same id).
-- Titles and texts are Claude's proposals; they describe the EnemyDefinitions entries.

export type Boss = {
	-- Its place in the run, 1 to 10.
	number: number,
	-- Its EnemyDefinitions and SpriteSheets id.
	id: string,
	name: string,
	title: string,
	level: number,
	power: number,
	trait: string,
	special: string,
	info: string,
	items: { string },
}

local BossRushDefinitions = {}

BossRushDefinitions.BOSSES = {
	{
		number = 1,
		id = "Teflan",
		name = "TEFLAN",
		title = "THE SURVEYOR",
		level = 72,
		power = 350000,
		trait = "Every 3rd shot cracks a hero's armor (+20% damage taken, 5s)",
		special = "Survey Beam: hits every hero (130% ATK) and Weakens them (-25% damage, 4s) every 10s",
		info = "Teflan maps worlds before the Celestials claim them. Kill him fast: his beams make every "
			.. "hero weaker, and his marks stack up on whoever he keeps shooting. Ranged.",
		items = {
			"MeridianRiftLance",
			"ContinentalAtlasCarapace",
			"WorldlineSeveranceCannon",
			"AbsoluteCosmosAstrolabe",
		},
	},
	{
		number = 2,
		id = "Hargender",
		name = "HARGENDER",
		title = "THE MEASURER",
		level = 74,
		power = 361000,
		trait = "A third of his blows Slow the hero (-40% attack speed, 4s)",
		special = "Take Measure: hits every hero (140% ATK) and Seals the one closest to an ultimate",
		info = "Hargender measures how much a world can take. He holds back your strongest ultimate, so "
			.. "spread your energy across the team. Melee.",
		items = {
			"AstralAxisHalberd",
			"WorldMetricAegis",
			"InfiniteCoordinateEngine",
			"AbsoluteMeasureOfCreation",
		},
	},
	{
		number = 3,
		id = "Gameon",
		name = "GAMEON",
		title = "THE GATHERER",
		level = 76,
		power = 372000,
		trait = "A third of his shots Poison the hero",
		special = "Harvest: hits every hero (120% ATK), makes them Moonless and shields himself (15% HP)",
		info = "Gameon gathers what the Celestials want. His harvest stops all healing for 6 seconds: "
			.. "time your heals around it, and break his shield fast. Ranged.",
		items = {
			"WorldHarvesterGlaive",
			"SingularityCrucible",
			"GenesisOfTheCollectedCosmos",
			"GalacticAssimilationAegis",
		},
	},
	{
		number = 4,
		id = "Ezzon",
		name = "EZZON",
		title = "THE SEARCHER",
		level = 78,
		power = 383000,
		trait = "Every 4th glare Blinds the hero (30% of attacks miss, 3s)",
		special = "Omniscan: hits every hero (150% ATK) and fills them with Despair (-25% damage, no energy, 4s)",
		info = "Ezzon searches the cosmos for anything that could resist. His scans stall your ultimates: "
			.. "fire them before his special lands. Ranged.",
		items = {
			"PlanetaryInquiryHalberd",
			"OmniscannerAegis",
			"GenesisHorizonScepter",
			"EyeOfInfiniteWorlds",
		},
	},
	{
		number = 5,
		id = "Nezzran",
		name = "NEZZRAN",
		title = "THE CALCULATOR",
		level = 80,
		power = 394000,
		trait = "A third of his cuts make the hero Bleed",
		special = "Solve for X: hits every hero (130% ATK), Slows them and Hastes himself (+30%, 6s)",
		info = "Nezzran has already calculated how this ends. He attacks fast and speeds up after every "
			.. "special: Stun and Slow are worth more here. Ranged.",
		items = {
			"DimensionalEquationScepter",
			"InfiniteMatrixAegis",
			"ParadoxEngine",
			"TheFinalEquation",
		},
	},
	{
		number = 6,
		id = "Onege",
		name = "ONEGE",
		title = "THE PROBER",
		level = 82,
		power = 406000,
		trait = "A third of his probes Burn the hero",
		special = "Dissect: hits every hero (140% ATK) and cracks their armor (+20% damage taken, 6s)",
		info = "Onege probes every world down to the last cell. His dissection leaves the team open: "
			.. "shields and Guard soak the blows that follow. Melee.",
		items = {
			"GenomeFractureLance",
			"PlanetaryExaminationAegis",
			"GenesisProbeOfInfiniteWorlds",
			"SingularitySpecimenVault",
		},
	},
	{
		number = 7,
		id = "Zyraan",
		name = "ZYRAAN",
		title = "THE TESTER",
		level = 84,
		power = 417000,
		trait = "Every 5th blow Stuns the hero (1s)",
		special = "Cosmic Trial: hits every hero (160% ATK) and Guards himself (-30% damage taken, 5s)",
		info = "Zyraan tests whether a world deserves to survive. Save your burst for the gaps between "
			.. "his Guards. Melee.",
		items = {
			"StaffOfCosmicTrials",
			"SingularityAegis",
			"ZiransNullHalo",
			"SpearOfCosmicPerfection",
		},
	},
	{
		number = 8,
		id = "Tiamout",
		name = "TIAMOUT",
		title = "THE COMMUNICATOR",
		level = 86,
		power = 428000,
		trait = "Every 5th call Seals the hero (no energy, 4s)",
		special = "Broadcast: hits every hero (150% ATK), fills them with Despair and powers herself (+25%, 5s)",
		info = "Tiamout speaks for the Celestials to every world at once. She starves your ultimates of "
			.. "energy: energy gear and passives keep them coming. Ranged.",
		items = {
			"HeraldOfTheInfinite",
			"NexusOfAllVoices",
			"TheFirstVoiceOfCreation",
			"ArmorOfTheSilentCosmos",
		},
	},
	{
		number = 9,
		id = "Scataan",
		name = "SCATAAN",
		title = "THE APPROVER",
		level = 88,
		power = 439000,
		trait = "A third of his strikes Weaken the hero (-25% damage, 5s)",
		special = "Verdict: hits every hero (160% ATK), makes them Moonless and heals himself over 4s",
		info = "Scataan approves which worlds are taken. His verdict heals him while yours can't heal: "
			.. "keep the pressure on after each one. Ranged.",
		items = {
			"ScepterOfCelestialConsensus",
			"OmniversalApprovalEngine",
			"AbsoluteVerdictScepter",
			"ArmorOfAbsoluteConsensus",
		},
	},
	{
		number = 10,
		id = "Arish",
		name = "ARISH",
		title = "THE JUDGE",
		level = 90,
		power = 450000,
		trait = "A third of his blows crack the hero's armor (+20% damage taken, 5s)",
		special = "Judgment: hits every hero (200% ATK), Flattens them and Seals the one closest to an ultimate",
		info = "Arish passes the final judgment on every world. His judgment hits harder than any other "
			.. "Celestial's: bring shields, and don't let the fight reach his Fury. Melee.",
		items = {
			"PlanetbreakerScepter",
			"ArmorOfTheFinalVerdict",
			"WorldSentenceCore",
			"FinalJudgment",
		},
	},
} :: { Boss }

-- The boss by its number in the run (nil past the last).
function BossRushDefinitions.get(number: number): Boss?
	return BossRushDefinitions.BOSSES[number]
end

-- The boss that drops the gear piece, if a Boss Rush boss does.
function BossRushDefinitions.dropper(gearId: string): Boss?
	for _, boss in BossRushDefinitions.BOSSES do
		if table.find(boss.items, gearId) then
			return boss
		end
	end
	return nil
end

return BossRushDefinitions
