--!strict
-- Numbers for summoning heroes with gems: the standard banner's prices and odds, the pity counter,
-- what duplicates turn into and the free recruits a new player starts with.

local SummonConfig = {
	COST_ONE = 60,
	COST_TEN = 600,

	-- The chance of each rarity on one summon. A rarity that has no heroes yet passes its chance on
	-- to the rarities that do, in proportion to theirs (owner, 2026-12-09): see SummonOdds. Secret
	-- and Divine are in the banner, rarer than Mythic (owner, 2026-12-10); their starting chances
	-- (1 in 20,000 and 1 in 100,000) came out of Rare's.
	ODDS = {
		Rare = 0.79974,
		Epic = 0.15,
		Legendary = 0.05,
		Mythic = 0.0002,
		Secret = 0.00005,
		Divine = 0.00001,
	} :: { [string]: number },
	-- Worst to best.
	RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" },

	-- Pity: every summon adds 1 (an x10 adds 10). The summon that fills it is a guaranteed
	-- PITY_RARITY (the best rarity below it that has heroes, if it has none), and any PITY_RARITY
	-- empties it. Secret and Divine don't: pity stays a Mythic (owner, 2026-12-10).
	PITY_SUMMONS = 5000,
	PITY_RARITY = "Mythic",

	-- A hero the player already owns adds a grade, up to MAX_GRADE; after that it's sold for
	-- SOLD_GEMS.
	MAX_GRADE = 5,
	SOLD_GEMS = 20,

	-- A new player's first summon is free: this many heroes, at least FREE_RECRUITS_DIFFERENT of
	-- them different, and the best of them become the team.
	FREE_RECRUITS = 10,
	FREE_RECRUITS_DIFFERENT = 4,

	-- The summon log in the save keeps this many latest summons, for support questions (an x10 is
	-- one entry).
	LOG_LENGTH = 200,
}

return SummonConfig
