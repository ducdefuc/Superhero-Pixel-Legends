--!strict
-- Numbers for gear: grades, strength by rarity, the bag and selling. The owner settled
-- (2026-12-10) that every piece has stats and rolls a grade like pets; that a piece's act doesn't
-- make it stronger (only its rarity and grade do); that passives and Mythic abilities come later,
-- designed by Codex; and that until story mode drops gear only Studio's test save has any. The
-- other numbers are Claude's proposals, starting values for the balance pass (docs/PLAN.md, "Gear:
-- the item system").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)

-- Worst to best: D, C, B, A, S, and X for a perfect roll.
export type Grade = "X" | "S" | "A" | "B" | "C" | "D"

local GearConfig = {
	-- The slots, in the order the hero details show them.
	SLOTS = { "Weapon", "Armor", "Accessory" } :: { GearTypes.Slot },

	-- A piece rolls a quality from 0 to 1, each equally likely, and its grade is the band it lands
	-- in, best first: the plan's gear tiers, the same bands as pets. So S comes 10% of the time, A
	-- 20%, B 25%, C 25% and D 20%. A perfect roll (quality 1) is X.
	GRADES = {
		{ grade = "S", from = 0.9 },
		{ grade = "A", from = 0.7 },
		{ grade = "B", from = 0.45 },
		{ grade = "C", from = 0.2 },
		{ grade = "D", from = 0 },
	} :: { { grade: Grade, from: number } },
	-- The chance a piece rolls perfect (X, quality 1) instead.
	PERFECT_CHANCE = 0.01,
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
	-- Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE) owns one of every piece, with these
	-- qualities in turn (X, S, A, B, C, D), so every grade can be seen in the menus.
	TEST_SAVE_QUALITIES = { 1, 0.95, 0.8, 0.6, 0.3, 0.1 } :: { number },
}

return GearConfig
