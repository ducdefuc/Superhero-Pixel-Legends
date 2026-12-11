--!strict
-- Numbers for emblems (EmblemDefinitions). The owner settled (2026-12-10) that they work as the
-- plan's crests: pick a hero, spend one emblem token to roll; the first emblem goes straight on, a
-- reroll replaces it unless its rarity is ticked under AUTO SKIP (the old one stays), and AUTO keeps
-- rolling. The odds and the pity are the plan's crest numbers, Secret's going to Divine. The token
-- drop chance is the plan's; the rest are Claude's proposals.

local EmblemConfig = {
	-- The rarities, worst first (the odds, AUTO SKIP and ALL EMBLEMS list them in this order).
	RARITIES = { "Rare", "Epic", "Legendary", "Mythic", "Divine" } :: { string },
	-- The chance of each rarity on one roll; within a rarity every emblem is as likely.
	ODDS = {
		Rare = 0.88899,
		Epic = 0.1,
		Legendary = 0.01,
		Mythic = 0.001,
		Divine = 0.00001,
	} :: { [string]: number },
	-- A Divine is guaranteed on this many rolls without one (the count is kept per player).
	PITY_ROLLS = 10000,
	-- Each enemy in a cleared wave drops a token with this chance.
	TOKEN_CHANCE = 0.2,
	-- Studio's test save (PlayerDataConfig.STUDIO_TEST_SAVE) gets this many tokens if it has none.
	TEST_SAVE_TOKENS = 1000,
	-- AUTO rolls once every this many seconds.
	AUTO_INTERVAL = 0.3,
}

return EmblemConfig
