--!strict
-- What a summon gives, as the server sends it to the reveal, and how summons are kept in the save.

-- What happened to the hero a summon gave: "New" joined the collection, "Grade" was a duplicate
-- that added a grade, "Sold" was a duplicate of a hero already at the top grade, sold for gems.
export type Outcome = "New" | "Grade" | "Sold"

export type SummonResult = {
	heroId: string,
	outcome: Outcome,
	-- The hero's grade after this summon.
	grade: number,
	-- Whether the pity counter gave it.
	pity: boolean,
}

-- One summon (x1, x10 or the free recruits) in the save's summon log, so a support question ("I
-- didn't get my hero") can be checked.
export type SummonLogEntry = {
	-- os.time() when it happened.
	time: number,
	-- "x1", "x10" or "Free".
	kind: string,
	-- Gems it cost.
	gems: number,
	heroes: { string },
	-- Each hero's Outcome, in the same order.
	outcomes: { string },
}

return {}
