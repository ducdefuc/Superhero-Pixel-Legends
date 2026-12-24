--!strict
-- Boss Rush's ten Celestials, in the order a run fights them (owner, 2026-12-13), with what the BOSS
-- RUSH menu's dossier shows: the boss's level and recommended power (owner, 2026-12-22: 1,000,000 to
-- 1,500,000 power, even across the ten; the levels are labels, the ones Story and Raids show for that
-- power), its TRAIT and SPECIAL, MORE INFO,
-- and the four pieces a win against it may rarely drop (GearDefinitions, act 0): three Secret, then
-- its Divine, which CELESTIAL SEEDS also craft. EnemyDefinitions sets the base stats,
-- BattleSim.fireCelestial resolves each special, and CelestialScenes plays its contacts.

export type Boss = {
	-- Its place in the run, 1 to 10.
	number: number,
	-- Its EnemyDefinitions and SpriteSheets id.
	id: string,
	name: string,
	title: string,
	background: string,
	level: number,
	power: number,
	trait: string,
	ability: string,
	word: string,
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
		background = "CelestialTeflanMap",
		level = 115,
		power = 1000000,
		trait = "Every 3rd shot cracks a hero's armor (+20% damage taken, 5s)",
		ability = "Worldline Rupture",
		word = "SPLIT!",
		special = "120% ATK to all, 175% against cracked armor. Weakens for 4s.",
		info = "Teflan draws a fault line through the team. Cleanse Armor Break before the map closes to deny the stronger hit. Ranged.",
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
		background = "CelestialHargenderMap",
		level = 116,
		power = 1056000,
		trait = "A third of his blows Slow the hero (-40% attack speed, 4s)",
		ability = "Weight of Eternity",
		word = "CLANG!",
		special = "110% ATK to all. The most charged hero takes 230% instead and is Sealed for 4s.",
		info = "Hargender weighs your energy before the first blow. Spend a fragile hero's ultimate to shift his final strike onto a tank. Melee.",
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
		background = "CelestialGameonMap",
		level = 116,
		power = 1111000,
		trait = "A third of his shots Poison the hero",
		ability = "Star Tithe",
		word = "GULP!",
		special = "120% ATK and Moonless for 6s. Each hero who loses HP shields him for 4% max HP.",
		info = "Gameon gathers stars from lost HP. A full block denies him that star. Shield before the harvest and heal after Moonless ends. Ranged.",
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
		background = "CelestialEzzonMap",
		level = 117,
		power = 1167000,
		trait = "Every 4th glare Blinds the hero (30% of attacks miss, 3s)",
		ability = "The Unblinking Eye",
		word = "ZAP!",
		special = "Targets the two highest ATK heroes for 210% and 170% ATK, inflicting Despair for 4s.",
		info = "Ezzon looks past the front line for the strongest attackers. Protect them and spend their energy before the eye opens. Ranged.",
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
		background = "CelestialNezzranMap",
		level = 118,
		power = 1222000,
		trait = "A third of his cuts make the hero Wither",
		ability = "Borrowed Tomorrow",
		word = "TICK!",
		special = "130% ATK and Slow for 4s. Gains 8% attack speed for 6s per hero Slowed.",
		info = "Nezzran borrows time from your team. Heroes who resist Slow give him no speed. Stun him to delay the next theft. Ranged.",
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
		background = "CelestialOnegeMap",
		level = 118,
		power = 1278000,
		trait = "A third of his probes Burn the hero",
		ability = "Helix Severance",
		word = "SNIP!",
		special = "110% ATK at the front, +25% ATK per hero crossed. Breaks armor for 6s.",
		info = "Onege cuts through your formation in slot order. Put a sturdy hero at the back to absorb the deepest cut. Melee.",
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
		background = "CelestialZyraanMap",
		level = 119,
		power = 1333000,
		trait = "Every 5th blow Stuns the hero (1s)",
		ability = "Trial of Gravity",
		word = "CRUSH!",
		special = "175% ATK above half HP, 120% otherwise. Gains 8% Guard per hero above half for 5s.",
		info = "Zyraan turns vitality into gravity. A healthy team builds him a stronger defense. Hold your burst until his Guard fades. Melee.",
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
		background = "CelestialTiamoutMap",
		level = 120,
		power = 1389000,
		trait = "Every 5th call Seals the hero (no energy, 4s)",
		ability = "The First Voice",
		word = "ECHO!",
		special = "130% ATK, plus a 60% echo at 50+ energy. Despair for 4s. Gains Might for 5s.",
		info = "Tiamout calls out and charged heroes answer. Spend energy before the call to dodge the second wave. Ranged.",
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
		background = "CelestialScataanMap",
		level = 120,
		power = 1444000,
		trait = "A third of his strikes Weaken the hero (-25% damage, 5s)",
		ability = "The Last Sanctuary",
		word = "DENIED!",
		special = "160% ATK and Moonless for 6s. If a survivor is below half HP, he regenerates for 4s.",
		info = "Scataan closes the gates to healing. Keep every hero above half through his strike to deny him 3% max HP per second. Ranged.",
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
		background = "CelestialArishMap",
		level = 121,
		power = 1500000,
		trait = "A third of his blows crack the hero's armor (+20% damage taken, 5s)",
		ability = "Sentence of Extinction",
		word = "DOOM!",
		special = "65% ATK, then 95–175% as his HP falls. Flattens all for 6s and Seals the most charged.",
		info = "Arish crushes a dying sun. The less life he has, the harder its core hits. Save Shields for the last stretch. Melee.",
		items = {
			"PlanetbreakerScepter",
			"ArmorOfTheFinalVerdict",
			"WorldSentenceCore",
			"FinalJudgment",
		},
	},
} :: { Boss }

local byId: { [string]: Boss } = {}
for _, boss in BossRushDefinitions.BOSSES do
	byId[boss.id] = boss
end

function BossRushDefinitions.find(id: string): Boss?
	return byId[id]
end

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
