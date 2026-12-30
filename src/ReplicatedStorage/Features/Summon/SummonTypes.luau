--!strict
-- What a summon gives, as the server sends it to the reveal, and how summons are kept in the save.

-- What happened to the hero a summon (or a mythic token craft) gave: "New" joined the collection,
-- "Item" went into the BAG without changing ownership or grade,
-- "Grade" was a duplicate that added a grade, "Token" was a duplicate of a Mythic already at the
-- top grade, which gave a mythic token, and "Maxed" was a duplicate of any other hero at the top
-- grade. Those two give a few gems too (SummonResult.gems). Summon logs from before 2026-12-16 also have "Sold" (for 20 gems).
export type Outcome = "Item" | "New" | "Grade" | "Token" | "Maxed"

export type SummonResult = {
	heroId: string,
	outcome: Outcome,
	-- The hero's grade after this summon.
	grade: number,
	-- Whether the pity counter gave it.
	pity: boolean,
	-- The gems a duplicate at the top grade gave back (SummonConfig.MAXED_GEMS), nil for any other.
	gems: number?,
}

-- One summon (x1, x10 or the free recruits) in the save's summon log, so a support question ("I
-- didn't get my hero") can be checked.
export type SummonLogEntry = {
	-- os.time() when it happened.
	time: number,
	-- "x1", "x10" (with the pool and tier, such as "Event Gold x10", and "Lucky" when Lucky Recruits
	-- paid), "Free", or "Craft" for a mythic token craft.
	kind: string,
	-- Gems it cost.
	gems: number,
	heroes: { string },
	-- Each hero's Outcome, in the same order.
	outcomes: { string },
}

return {}
