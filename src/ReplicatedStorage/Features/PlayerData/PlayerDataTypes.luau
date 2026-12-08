--!strict
-- The shape of a player's save, and what the client is told about it.

-- One owned hero. Levels come from XP scrolls (Heroes menu), grades from duplicates (summoning,
-- build step 5).
export type HeroSave = {
	level: number,
	-- Hero XP gathered toward the next level (HeroStats.xpToNext).
	xp: number,
	-- +0 to +5.
	grade: number,
}

-- Everything saved for a player. Only plain values (numbers, strings, booleans, tables of them):
-- the DataStore can't keep anything else.
export type SaveData = {
	gems: number,
	scrolls: { small: number, medium: number, large: number },
	-- Player level and the XP gathered toward the next one.
	level: number,
	xp: number,
	-- Owned heroes by hero id.
	heroes: { [string]: HeroSave },
	-- Hero ids, front slot first.
	team: { string },
	-- The highest wave cleared.
	bestWave: number,
	-- The wave the run starts from when the player comes back: the wave after the last boss beaten.
	checkpoint: number,
	-- The battle speed button and AUTO.
	settings: { speed: number, auto: boolean },
	-- Whether the starting heroes were given (once, to a new save).
	starterGiven: boolean,
}

-- What one cleared wave gave.
export type WaveRewards = {
	gems: number,
	xp: number,
	smallScrolls: number,
	mediumScrolls: number,
	-- The first-time bonus gems in `gems`, if this wave is a milestone cleared for the first time.
	milestoneGems: number,
	-- Player levels gained.
	levelsGained: number,
}

-- What the client is told: the numbers the HUD and the Heroes menu show.
export type PlayerView = {
	gems: number,
	scrolls: { small: number, medium: number, large: number },
	level: number,
	xp: number,
	xpToNext: number,
	bestWave: number,
	heroes: { [string]: HeroSave },
	team: { string },
}

return {}
