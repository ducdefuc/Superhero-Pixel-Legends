--!strict
-- Numbers for pets: grades, eggs, storage and selling. The owner settled that eggs only drop (from
-- some boss waves and first-time milestones) and that every pet rolls a grade from D to S when it
-- hatches (2026-12-10). The numbers below are Claude's proposals in docs/PETS.md, starting values
-- for the balance pass.

-- Worst to best: D, C, B, A, S.
export type Grade = "S" | "A" | "B" | "C" | "D"

local PetConfig = {
	-- A hatch rolls a quality from 0 to 1, each equally likely, and its grade is the band it lands
	-- in, best first: the same bands as gear's tiers. So S comes 10% of the time, A 20%, B 25%, C 25%
	-- and D 20%.
	GRADES = {
		{ grade = "S", from = 0.9 },
		{ grade = "A", from = 0.7 },
		{ grade = "B", from = 0.45 },
		{ grade = "C", from = 0.2 },
		{ grade = "D", from = 0 },
	} :: { { grade: Grade, from: number } },
	-- A pet's strength at quality 0, as a share of its numbers in PetDefinitions (which are at
	-- quality 1). Strength grows evenly in between (PetStats.strength).
	WORST_STRENGTH = 0.5,

	-- Starring up by fusing duplicates: up to MAX_STARS (0 to 5). Each star adds +10% to both the
	-- pet's team passive and its auto skill (up to +50% at 5 stars). Fusing a duplicate also
	-- inherits the higher quality/grade of the two pets.
	MAX_STARS = 5,
	STAR_BONUS = 0.1,

	-- The chance of each rarity when an egg hatches; then each pet of that rarity is equally likely.
	-- Eggs are few, so these are kinder than the hero summon's. There's no pity.
	EGG_ODDS = {
		Rare = 0.55,
		Epic = 0.28,
		Legendary = 0.13,
		Mythic = 0.035,
		Secret = 0.004,
		Divine = 0.001,
	} :: { [string]: number },
	-- A cleared boss wave (every BattleConfig.BOSS_EVERY waves) drops BOSS_EGGS with this chance (owner,
	-- 2026-12-22; it was every time). On AUTO at 2x any team clears about 250 boss waves an hour, so
	-- that's about 12 eggs an hour.
	BOSS_EGG_CHANCE = 0.05,
	BOSS_EGGS = 1,
	-- Eggs for clearing these waves for the first time: the waves that give milestone gems
	-- (PlayerDataConfig.MILESTONE_GEMS).
	MILESTONE_EGGS = {
		[10] = 1,
		[25] = 1,
		[50] = 1,
		[100] = 1,
	} :: { [number]: number },
	-- HATCH 10 opens this many at once (or all the eggs, if there are fewer, or as many as storage
	-- has room for).
	HATCH_MANY = 10,
	-- The pet log in the save keeps this many latest hatches and sales (an x10 is one entry).
	LOG_LENGTH = 200,
	-- Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE) starts with every pet at grade S and
	-- this many eggs, so pets and hatching can be tried without playing for them.
	TEST_SAVE_EGGS = 20,

	-- How many pets a player can keep. Once it's full, eggs wait unhatched.
	STORAGE = 100,
	-- Gems for selling a pet, by rarity, whatever its grade. The equipped pet can't be sold.
	SELL_GEMS = {
		Rare = 10,
		Epic = 20,
		Legendary = 40,
		Mythic = 100,
		Secret = 250,
		Divine = 500,
	} :: { [string]: number },
	-- AUTO SELL (owner, 2026-12-31): the boxes that can be ticked, as gear's (GearConfig). Mythic and
	-- rarer pets are always kept.
	AUTO_SELL_RARITIES = { "Rare", "Epic", "Legendary" } :: { string },
	AUTO_SELL_GRADES = { "D", "C", "B", "A", "S" } :: { Grade },
	-- (A boss resists a pet's stun, as every hold: its special comes later instead. StatusEffects.)
}

return PetConfig
