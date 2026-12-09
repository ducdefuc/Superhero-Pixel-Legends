--!strict
-- Numbers for summoning heroes with gems: the standard banner's prices and odds, the pity counter,
-- what duplicates turn into and the free recruits a new player starts with.

local SummonConfig = {
	COST_ONE = 60,
	COST_TEN = 600,

	-- The chance of each rarity on one summon. A rarity that has no heroes yet passes its chance on
	-- to the rarities that do, in proportion to theirs (owner, 2026-12-09): see SummonOdds.
	ODDS = {
		Rare = 0.7998,
		Epic = 0.15,
		Legendary = 0.05,
		Mythic = 0.0002,
	} :: { [string]: number },
	-- Worst to best.
	RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic" },

	-- Pity: every summon adds 1 (an x10 adds 10). The summon that fills it is a guaranteed Mythic
	-- (the best rarity there is, while no hero is Mythic), and any Mythic empties it.
	PITY_SUMMONS = 5000,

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
