--!strict
-- O1 dossiers and the O2 drops, in Legendary, Mythic, Secret order.
local Origins = require(script.Parent.Parent.Origins.Origins)
export type Boss = {
	id: string,
	name: string,
	title: string,
	origin: Origins.Origin,
	tip: string,
	traitName: string,
	trait: string,
	specialName: string,
	special: string,
	twistName: string,
	twist: string,
	items: { string },
	-- The fight's background (SpriteSheets.backgrounds): an existing one that suits the boss, until
	-- the mode has its own (O6, Claude's pick).
	background: string,
}
local Definitions = {}
Definitions.BOSSES = {
	{
		id = "Dormama",
		background = "OriginDormamaMap",
		name = "Dormama",
		title = "LORD OF THE DARK DIMENSION",
		origin = "Mystic",
		tip = "He wins by attrition, not burst. Bring healers and cleansers, and kill him before the realm burns your squad down.",
		traitName = "Dread Flame",
		trait = "40% of his fireballs set the hero on fire: Burn for 15% of his attack a second, 5 s.",
		specialName = "Dark Dimension Gate",
		special = "Every 10 s (first at 5 s): a portal tears open and pours dark flame over the squad: 1.8x his attack to every hero, and every hero Burns (15% of his attack a second, 5 s).",
		twistName = "The Realm Spills Over",
		twist = "The Dark Dimension floods the arena: for the rest of the fight the ground burns under the squad, so every hero Burns all the time, and his flames grow hotter: 25% of his attack a second (renewed every 3 s).",
		items = {
			"DarkDimensionScepter",
			"DreadLordsCuirass",
			"EmberOfTheDarkDimension",
			"InfernalSovereignsCrown",
			"HeartOfTheDarkDimension",
		},
	},
	{
		id = "XuWenxu",
		background = "OriginXuWenxuMap",
		name = "Xu Wenxu",
		title = "THE IMMORTAL WARLORD",
		origin = "Skill",
		tip = "Strip the rings with quick normal attacks, then fire your ultimates into an empty guard.",
		traitName = "Warlord's Footwork",
		trait = "He dodges 25% of the heroes' normal attacks (ultimates and passives always land).",
		specialName = "Ten Rings Barrage",
		special = "Every 11 s (first at 5 s): his ten rings fly at random heroes, 0.4x his attack each (4x in all), then a shockwave hits every hero for 0.6x and Slows them 30% for 3 s.",
		twistName = "Ring Guard",
		twist = "The ten rings circle him, and again every 10 s after. Each hit on him knocks one away and deals half, and the ring flies back at that hero for 0.4x his attack.",
		items = {
			"TenRingsWarlordBlade",
			"ImmortalWarlordsBattleArmor",
			"ImmortalDynastyJadePendant",
			"CrimsonConquerorsGauntlet",
			"TheTenRingsOfImmortality",
		},
	},
	{
		id = "TheCreator",
		background = "OriginTheCreatorMap",
		name = "The Creator",
		title = "THE MAKER OF WORLDS",
		origin = "Tech",
		tip = "Protect the back line (a Taunt or shields on your Range heroes), and switch between ultimates and attacks to beat his calculations.",
		traitName = "Elastic Reach",
		trait = "His punches stretch past the front line: they hit the hero furthest back. A hero with Taunt still pulls them.",
		specialName = "Reality Rewrite",
		special = "Every 11 s (first at 6 s): drones lock each hero in a grid frame (Sealed for 3 s: no energy), then the frames shatter: 1.7x his attack to every hero.",
		twistName = "Recalculate",
		twist = "He starts calculating: every 8 s he works out what hurt him more in the last 8 s, ultimates or attacks, and takes 50% less of that kind for the next 8 s. His frame glows blue against ultimates and gold against attacks.",
		items = {
			"ElasticDisruptor",
			"MakersBlackCarapace",
			"DimensionalCalculator",
			"MakersCerebralHelmet",
			"RealityRewriteEngine",
		},
	},
	{
		id = "Odin",
		background = "OriginOdinMap",
		name = "Odin",
		title = "THE ALL-FATHER",
		origin = "Cosmic",
		tip = "Hold your ultimates while he sleeps: nothing lands. Keep your tank's HP topped up for the great spear.",
		traitName = "Gungnir",
		trait = "His thrusts can't be dodged or Blinded, and every 4th one pierces: the hero behind the target takes 0.8x his attack too.",
		specialName = "Rain of Gungnir",
		special = "Every 11 s (first at 6 s): a gold rune circle opens over the field and spears rain on the squad, 1.3x his attack to every hero; then the great spear lands on the hero with the most HP for 2x more and Armor breaks it (20% more damage taken, 5 s).",
		twistName = "Odinsleep",
		twist = "He falls into the Odinsleep for 4 s: he can't be hurt and heals 2.5% of his max HP a second (10%). Then he wakes with Might (25% more damage) for the rest of the fight.",
		items = { "Gungnir", "AllFathersBattleplate", "OdinsGoldenEyepatch", "Draupnir", "OdinforceHeart" },
	},
	{
		id = "MisterWicked",
		background = "OriginMisterWickedMap",
		name = "Mister Wicked",
		title = "THE GENE THIEF",
		origin = "Mutant",
		tip = "Spread your buffs out, and clear the clones fast with hits that reach every enemy.",
		traitName = "Gene Theft",
		trait = "Every 3rd bolt rips one buff off the hero it hits (the newest). If it took one, he gets Might for 5 s (20% more damage).",
		specialName = "Genome Rewrite",
		special = "Every 10 s (first at 5 s): helixes rise under the squad and lock each hero in an octagon: 1.6x his attack to every hero, and each gets a random curse for 4 s (Weaken, Slow, Armor break, Blind or Seal).",
		twistName = "Clone Vats",
		twist = "Two clones step out in front of him, each with 10% of his max HP and 35% of his attack. They fight like him but have no ultimate, and unlike him they can be Stunned.",
		items = {
			"EssexGeneticScepter",
			"SinistersCeremonialCuirass",
			"EssexDnaSignet",
			"CrimsonGenomeGauntlet",
			"ThePrimeGenome",
		},
	},
	{
		id = "ElevatedEvolusionary",
		background = "OriginElevatedEvolusionaryMap",
		name = "Elevated Evolusionary",
		title = "THE PERFECTIONIST",
		origin = "Science",
		tip = "He only gets stronger. Bring your hardest hitters and end it fast.",
		traitName = "Adaptive Evolution",
		trait = "Every 12 s of fighting he evolves: 8% more damage each time, up to 40%.",
		specialName = "Graviton Collapse",
		special = "Every 10 s (first at 5 s): a gravity well opens among the squad, drags them in and collapses: 1.6x his attack to every hero, and they're Slowed (40% slower attacks, 4 s).",
		twistName = "Perfect Form",
		twist = "He evolves all the way at once (40% more damage) and wraps himself in a Shield of 10% of his max HP.",
		items = {
			"GravitonGauntlet",
			"EvolutionaryCarapace",
			"GeneticReconstructor",
			"CrimsonGravitonScepter",
			"SingularityOfPerfectEvolution",
		},
	},
} :: { Boss }
Definitions.byId = {} :: { [string]: Boss }
Definitions.byPiece = {} :: { [string]: Boss }
for _, boss in Definitions.BOSSES do
	Definitions.byId[boss.id] = boss
	for _, piece in boss.items do
		Definitions.byPiece[piece] = boss
	end
end
return Definitions
