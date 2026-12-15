--!strict
-- The four raid bosses (docs/RAIDS.md), in ladder order: RD1's kits (their texts are
-- tools/raids/boss_plan.py's), the hero whose sheet each is drawn from, his map (RD3) and his five
-- pieces (the owner's list, in its order; RD2 designed them, RD5 puts them in GearDefinitions).
local Origins = require(script.Parent.Parent.Origins.Origins)

export type Piece = { id: string, rarity: string }

export type Boss = {
	-- His enemy id (EnemyDefinitions, SpriteSheets.enemies), and the save's key for him.
	id: string,
	name: string,
	title: string,
	-- The hero with the same sheet (HeroDefinitions).
	hero: string,
	origin: Origins.Origin,
	-- The fight's background (SpriteSheets.backgrounds).
	background: string,
	story: string,
	tip: string,
	traitName: string,
	trait: string,
	specialName: string,
	special: string,
	twistName: string,
	twist: string,
	items: { Piece },
}

local Definitions = {}

Definitions.BOSSES = {
	{
		id = "RaidDeceptiveGod",
		name = "Deceptive God",
		title = "THE GOD OF LIES",
		hero = "DeceptiveGod",
		origin = "Mystic",
		background = "RaidDeceptiveGodMap",
		story = "Three figures step out of a rift at the station. Each swears the other two are impostors.",
		tip = "Bring ultimates that hit every enemy: they break both fakes at once and push his Rift of Lies back. A single-target ultimate may land on a fake and break only it.",
		traitName = "Silver Tongue",
		trait = "Every 3rd bolt Confuses the hero it hits for 3 s: 30% of its normal attacks strike the nearest other hero instead, at its own damage (a hero alone just misses).",
		specialName = "Rift of Lies",
		special = "Every 10 s (first at 5 s): a rift tears open over the team and a copy of him steps out beside each hero and strikes: 1.8x his attack to every hero, then the copies burst in their faces: every hero is Blinded for 3 s (30% of its attacks miss).",
		twistName = "Which One Is Real?",
		twist = "He vanishes in a green ripple and three of him step out in a row, the real one among two fakes, trading places every 8 s; the heroes aim at them as at any enemies. A fake has his look and his bolts at 50% of his attack (with Silver Tongue), takes no damage, and breaks after 10 normal hits or at once when any ultimate reaches it. When the second one breaks, the illusion snaps back on him: his Rift of Lies comes 3 s later. 10 s after, two new fakes step out.",
		items = {
			{ id = "DeceptiveScepter", rarity = "Mythic" },
			{ id = "DeceptiveDagger", rarity = "Legendary" },
			{ id = "DeceptiveHelmet", rarity = "Mythic" },
			{ id = "DeceptiveCape", rarity = "Legendary" },
			{ id = "DeceptiveCube", rarity = "Secret" },
		},
	},
	{
		id = "RaidMadRobot",
		name = "Mad Robot",
		title = "THE EXTINCTION ENGINE",
		hero = "MadRobot",
		origin = "Tech",
		background = "RaidMadRobotMap",
		story = "The city went dark when he drained the grid. Now a single red light follows your strongest hero.",
		tip = "Shield and heal whoever he hunts, and save your ultimates for when he overheats.",
		traitName = "Threat Assessment",
		trait = "He locks onto the hero that dealt him the most damage in the last 8 s (a red reticle over it) and sends every bolt at it, each one 10% harder than the last, up to 50%. He picks again every 8 s (the front hero first, before anyone has hit him), or when it falls. A hero with Taunt still pulls his bolts, and the climb.",
		specialName = "Extinction Beam",
		special = "Every 11 s (first at 6 s): his hands charge for a second, then the screen-long beam sweeps the team: it burns away every Shield it touches, then hits every hero for 1.5x his attack.",
		twistName = "Overload",
		twist = "His core overloads and his bolts become twin beams: 50% faster attacks, and Threat Assessment climbs twice as fast and twice as high (20% a bolt, up to 100%). Every 15 s he overheats for 3 s: he vents, can't attack or use his ultimate, and takes 40% more damage.",
		items = {
			{ id = "MadRobotsShooter", rarity = "Secret" },
			{ id = "MadRobotsSword", rarity = "Legendary" },
			{ id = "MadRobotsPlate", rarity = "Mythic" },
			{ id = "MadRobotsHeart", rarity = "Secret" },
			{ id = "MadRobotsCrown", rarity = "Mythic" },
		},
	},
	{
		id = "RaidGauntletTitan",
		name = "Gauntlet Titan",
		title = "THE INEVITABLE",
		hero = "GauntletTitan",
		origin = "Cosmic",
		background = "RaidGauntletTitanMap",
		story = "The sixth stone settles into the gauntlet. The Titan raises his hand and the stars go quiet.",
		tip = "Keep every hero able to stand alone for 10 s, and shield the team when the ring forms.",
		traitName = "The Six Stones",
		trait = "Every 5th blast fires the next stone of the six, in turn: Power hits for double; Space also strikes the hero furthest back; Reality Blinds (50%, 4 s); Soul heals him 2% of his max HP; Time Slows (40%, 4 s); Mind Seals (3 s). The next stone glows on his gauntlet.",
		specialName = "Stones of Ruin",
		special = "Every 11 s (first at 6 s): the gold ring forms over the team and the six stones lodge in it, glowing over the heroes. 3 s later it closes and bursts: 2.2x his attack to every hero. Shields given in those 3 s count.",
		twistName = "The Snap",
		twist = "He raises the gauntlet and snaps: the screen goes white, and two heroes at random turn to dust. For 10 s they're gone (they can't act or be hit, and his attacks and Stones of Ruin pass to the others). Then they come back with the HP they had, or at once if the others all fall.",
		items = {
			{ id = "TitansDualsword", rarity = "Secret" },
			{ id = "TitansGauntlet", rarity = "Secret" },
			{ id = "TitansPlate", rarity = "Mythic" },
			{ id = "TitansHelmet", rarity = "Mythic" },
			{ id = "TitansGem", rarity = "Mythic" },
		},
	},
	{
		id = "RaidDrDemise",
		name = "Dr Demise",
		title = "THE IRON SORCERER",
		hero = "DrDemice",
		origin = "Mystic",
		background = "RaidDrDemiseMap",
		story = "An emerald rune burns under every hero who challenges him. He has already written your names.",
		tip = "Every ultimate has a price: spread them out so the pillars don't stack, and bring Shields that land between his casts. At half HP, outlast the storm: it burns him too.",
		traitName = "Doom's Retort",
		trait = "Each hero ultimate that hits him opens a rune circle under the hero that cast it, and 2 s later a lightning pillar strikes it: 1.0x his attack, and it's Sealed for 3 s (no energy). Once per hero every 4 s.",
		specialName = "Doom's Dominion",
		special = "Every 11 s (first at 5 s): one great rune circle opens under the whole team and three lightning pillars march across it, from the front hero to the back one: 1.5x his attack to every hero as they pass, and every hero is Hexed for 5 s: healing and Shields it gets are halved.",
		twistName = "Doom Unleashed",
		twist = "He rises in the great circle and stops holding back: Doom's Dominion comes every 5 s instead of 11, for 1.4x his attack (still Hexing), and each cast burns 1% of his own max HP.",
		items = {
			{ id = "DemisesGlove", rarity = "Mythic" },
			{ id = "DemisesStaff", rarity = "Mythic" },
			{ id = "DemisesMask", rarity = "Divine" },
			{ id = "DemisesPlate", rarity = "Secret" },
			{ id = "DemisesAmulet", rarity = "Secret" },
		},
	},
} :: { Boss }

Definitions.byId = {} :: { [string]: Boss }
-- Each boss's place on the ladder (1 is the first).
Definitions.rung = {} :: { [string]: number }
Definitions.byPiece = {} :: { [string]: Boss }
for index, boss in Definitions.BOSSES do
	Definitions.byId[boss.id] = boss
	Definitions.rung[boss.id] = index
	for _, piece in boss.items do
		Definitions.byPiece[piece.id] = boss
	end
end

return Definitions
