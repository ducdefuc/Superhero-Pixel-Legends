--!strict
-- The shape of a player's save, and what the client is told about it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)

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
	-- Whether the free recruits were given (once, to a new save). Saves from before summoning
	-- got the four stand-in starting heroes instead and have this set.
	starterGiven: boolean,
	-- Summons since the last Mythic (or what the pity counter gave): SummonConfig.PITY_SUMMONS.
	pity: number,
	-- The latest summons, oldest first (SummonConfig.LOG_LENGTH).
	summonLog: { SummonTypes.SummonLogEntry },
	-- Unhatched eggs (PetConfig: they drop from boss waves and first-time milestones).
	eggs: number,
	-- Owned pets, in the order they hatched (at most PetConfig.STORAGE).
	pets: { PetTypes.PetSave },
	-- The equipped pet's id (PetSave.id), or 0 for none.
	equippedPet: number,
	-- The id the next hatched pet gets.
	nextPetId: number,
	-- The latest hatches and sales, oldest first (PetConfig.LOG_LENGTH).
	petLog: { PetTypes.PetLogEntry },
}

-- What one cleared wave gave.
export type WaveRewards = {
	gems: number,
	xp: number,
	smallScrolls: number,
	mediumScrolls: number,
	-- The first-time bonus gems in `gems`, if this wave is a milestone cleared for the first time.
	milestoneGems: number,
	-- Eggs: one for a boss wave, and the first-time milestone eggs in `milestoneEggs`.
	eggs: number,
	milestoneEggs: number,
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
	pity: number,
	-- Whether the free recruits are waiting: a new player, before their first team.
	freeRecruits: boolean,
	eggs: number,
	pets: { PetTypes.PetSave },
	-- The equipped pet's id, or 0 for none.
	equippedPet: number,
}

return {}
