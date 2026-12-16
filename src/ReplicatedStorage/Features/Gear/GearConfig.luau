--!strict
-- Numbers for gear: grades, strength by rarity, the bag and selling. The owner settled
-- (2026-12-10) that every piece has stats and rolls a grade like pets; that a piece's act doesn't
-- make it stronger (only its rarity and grade do); that passives and Mythic abilities come later
-- (planned in docs/GEAR_PLAN.md); and that until story mode drops gear only Studio's test save has
-- any. The other numbers are Claude's proposals, starting values for the balance pass
-- (docs/PLAN.md, "Gear: the item system").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)

-- Worst to best: D, C, B, A, S, as pets' grades (owner, 2026-12-12: no X grade).
export type Grade = "S" | "A" | "B" | "C" | "D"

local GearConfig = {
	-- The slots, in the order the hero details show them.
	SLOTS = { "Weapon", "Armor", "Accessory" } :: { GearTypes.Slot },

	-- A piece rolls a quality from 0 to 1, each equally likely, and its grade is the band it lands
	-- in, best first: the plan's gear tiers, the same bands as pets. So S comes 10% of the time, A
	-- 20%, B 25%, C 25% and D 20%. A roll of 1 is the best S.
	GRADES = {
		{ grade = "S", from = 0.9 },
		{ grade = "A", from = 0.7 },
		{ grade = "B", from = 0.45 },
		{ grade = "C", from = 0.2 },
		{ grade = "D", from = 0 },
	} :: { { grade: Grade, from: number } },
	-- A piece's strength at quality 0, as a share of its strength at quality 1. Strength grows
	-- evenly in between (GearStats.strength), as a pet's does.
	WORST_STRENGTH = 0.5,

	-- What a piece is worth at quality 1, in points, by rarity, whatever its act. A piece's stats
	-- share them out by their weights in GearDefinitions: a weapon's attack has weight 1, so a Rare
	-- weapon gives +10% attack.
	RARITY_POINTS = {
		Rare = 10,
		Epic = 15,
		Legendary = 22,
		Mythic = 30,
		Secret = 38,
		Divine = 46,
	} :: { [string]: number },
	-- What one point buys of each stat (the pets' budget, docs/PETS.md): +1% attack, max HP or
	-- energy gain, +0.8% attack speed, 0.5 points of crit chance, 0.6 of defense,
	-- +2% crit damage, +1% special, 0.3 of lifesteal or 0.4 of dodge.
	POINT = {
		attack = 0.01,
		maxHp = 0.01,
		energyGain = 0.01,
		attackSpeed = 0.008,
		critChance = 0.005,
		damageReduction = 0.006,
		critDamage = 0.02,
		special = 0.01,
		lifesteal = 0.003,
		dodge = 0.004,
	} :: { [string]: number },

	-- How many pieces a player can keep, worn ones included.
	BAG = 100,
	-- Gems for selling a piece, by rarity, whatever its grade (the pets' prices). Worn pieces can't
	-- be sold.
	SELL_GEMS = {
		Rare = 10,
		Epic = 20,
		Legendary = 40,
		Mythic = 100,
		Secret = 250,
		Divine = 500,
	} :: { [string]: number },
	-- The gear log in the save keeps this many latest gains and sales.
	LOG_LENGTH = 200,

	-- Heroes > UPGRADE > GEAR (owner, 2026-12-11). Claude's numbers are proposals, starting values
	-- for the balance pass; the owner's are marked.
	-- POWER UP (owner): a piece goes from +0 to +GEM_LEVELS with gems, then on to +MAX_LEVEL by
	-- LIMIT BREAK, each of those levels using up one copy of the same piece (any grade). Each level
	-- adds LEVEL_GAIN of the piece's stats (owner: +10% a level, so a +10 piece has double).
	MAX_LEVEL = 10,
	GEM_LEVELS = 5,
	LEVEL_GAIN = 0.1,
	-- Gems for the power up to each gem level, +1 to +GEM_LEVELS, any rarity (owner, 2026-12-11:
	-- "160 -> 320 -> 480 -> 640 -> 800"). +0 to +5 costs 2,400.
	POWER_UP_GEMS = { 160, 320, 480, 640, 800 } :: { number },
	-- REFORGE (owner): ore rolls a piece's quality again, anywhere from D to S,
	-- and the player keeps the old roll or takes the new one. Ore a reforge costs, by the piece's
	-- rarity (owner, 2026-12-14: "should not be 50 all the way, it should scale depending on item
	-- rarity": 15, 30, 60, 150, 300, 500).
	REFORGE_ORE = {
		Rare = 15,
		Epic = 30,
		Legendary = 60,
		Mythic = 150,
		Secret = 300,
		Divine = 500,
	} :: { [string]: number },
	-- The chance a reforge (or an auto reforge roll) lands in each grade (owner, 2026-12-11: "S: 0.2%
	-- A: 4.8% B: 15% C 30% D 50%"); within the grade, any quality of its band is equally likely.
	-- Drops keep the plain bands above.
	REFORGE_ODDS = {
		{ grade = "D", chance = 0.5 },
		{ grade = "C", chance = 0.3 },
		{ grade = "B", chance = 0.15 },
		{ grade = "A", chance = 0.048 },
		{ grade = "S", chance = 0.002 },
	} :: { { grade: Grade, chance: number } },
	-- Reforge pity (owner, 2026-12-16): each rarity keeps its own count of reforges since its last
	-- S (a Mythic's count isn't a Secret's). The REFORGE_PITY-th reforge of a rarity without an S
	-- rolls an S, and an S on that rarity, lucky or guaranteed, empties that rarity's count only.
	-- AUTO REFORGE's rolls count too.
	REFORGE_PITY = 500,
	-- AUTO REFORGE (owner, 2026-12-11, "the same way we have made for emblems"): the grades it can
	-- roll until, and the wait between its rolls (seconds).
	AUTO_REFORGE_TARGETS = { "C", "B", "A", "S" } :: { Grade },
	AUTO_REFORGE_INTERVAL = 0.35,
	-- CRAFT (owner): a chapter's own material (GearMaterials) crafts the piece of its gear the player
	-- picks, Rare to Legendary only (Mythic and rarer only drop). Material it costs, by rarity
	-- (Claude). The piece's grade is rolled as a drop's is.
	CRAFT_MATERIALS = {
		Rare = 20,
		Epic = 60,
		Legendary = 150,
	} :: { [string]: number },
	-- AUTO SELL (owner: a grid of rarity and grade): a story drop whose box is ticked is sold the
	-- moment it drops, for its gems (SELL_GEMS). Mythic and rarer can't be ticked.
	AUTO_SELL_RARITIES = { "Rare", "Epic", "Legendary" } :: { string },
	AUTO_SELL_GRADES = { "D", "C", "B", "A", "S" } :: { Grade },
	-- Studio's test save gets this much ore, and this much of each material, if it has none.
	TEST_SAVE_ORE = 5000,
	TEST_SAVE_MATERIALS = 500,
	-- Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE) owns one of every piece, with these
	-- qualities in turn (the best S, A, B, C, D), so every grade can be seen in the menus.
	TEST_SAVE_QUALITIES = { 1, 0.8, 0.6, 0.3, 0.1 } :: { number },
}

return GearConfig
