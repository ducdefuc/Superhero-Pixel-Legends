--!strict
-- The three World Bosses (docs/WORLD_BOSS.md): who they are, their bags and their pieces, and the
-- screen's texts. They rotate in this order (WorldBossRules.bossIndex). The kits' texts are W1's
-- (approved 2026-12-14); the kits themselves come with W5.

export type Pieces = {
	Legendary: { string },
	Mythic: { string },
	Secret: { string },
}

export type Boss = {
	id: string,
	name: string,
	title: string,
	-- His loot bag: its BAG id and its name.
	bag: string,
	bagName: string,
	-- His six pieces, two of each rarity, in the owner's list's order.
	pieces: Pieces,
	tip: string,
	traitName: string,
	specialName: string,
	twistName: string,
	-- The fight's background (SpriteSheets.backgrounds): Boss Rush's Celestial arena until the mode
	-- has its own.
	background: string,
}

local Definitions = {}

Definitions.BOSSES = {
	{
		id = "Galaxus",
		name = "Galaxus",
		title = "THE DEVOURER OF WORLDS",
		bag = "CosmicLootBag",
		bagName = "Cosmic Loot Bag",
		pieces = {
			Legendary = { "WorldDevourersScepter", "PlanetbreakerGauntlet" },
			Mythic = { "DevourersHelmet", "CosmicTitanChestplate" },
			Secret = { "WorldHeartPendant", "PowerCosmicRing" },
		},
		tip = "Hunger slows your ultimates, so heroes who hit hard with normal attacks shine here. Bring healing for Titan Form: from 40 s every bolt reaches the whole team.",
		traitName = "Hunger",
		specialName = "Planet Eater",
		twistName = "Titan Form",
		background = "BossRush",
	},
	{
		id = "Infinity",
		name = "Infinity",
		title = "THE LIVING COSMOS",
		bag = "EternitysLootBag",
		bagName = "Eternity's Loot Bag",
		pieces = {
			Legendary = { "InfinityEdge", "CelestialScepter" },
			Mythic = { "EternalGalaxyArmor", "CrownOfTheCosmos" },
			Secret = { "OrbOfEternity", "PendantOfTheInfinite" },
		},
		tip = "Break the Star Twin fast for its Might. A Taunt or quick heals keep the constellations off your damage dealers.",
		traitName = "Constellation",
		specialName = "Galaxy Collapse",
		twistName = "Star Twin",
		background = "BossRush",
	},
	{
		id = "TheAboveAll",
		name = "The Above All",
		title = "THE SOURCE OF ALL CREATION",
		bag = "CosmicCreatorsLootBag",
		bagName = "Cosmic Creator's Loot Bag",
		pieces = {
			Legendary = { "GenesisBlade", "StaffOfCreation" },
			Mythic = { "ArmorOfOmnipotence", "CrownOfEternity" },
			Secret = { "HeartOfCreation", "RingOfAbsoluteInfinity" },
		},
		tip = "Keep your team standing for the judgements: a full team breaks them and earns 8 s of big damage. Late in the fight, with heroes down, the judgement is what ends it.",
		traitName = "Prism Light",
		specialName = "Pillars of Creation",
		twistName = "Final Judgement",
		background = "BossRush",
	},
} :: { Boss }

-- By boss id, and by bag id.
Definitions.byId = {} :: { [string]: Boss }
Definitions.byBag = {} :: { [string]: Boss }
for _, boss in Definitions.BOSSES do
	Definitions.byId[boss.id] = boss
	Definitions.byBag[boss.bag] = boss
end

return Definitions
