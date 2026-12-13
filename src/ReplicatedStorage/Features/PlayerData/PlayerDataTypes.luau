--!strict
-- The shape of a player's save, and what the client is told about it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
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
	-- Hero Bond level (1..BondConfig.MAX_LEVEL) and Bond XP toward the next Bond level.
	bondLevel: number,
	bondXp: number,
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
	-- Owned gear, worn or in the bag, in the order it came (at most GearConfig.BAG).
	gear: { GearTypes.GearSave },
	-- The id the next piece of gear gets.
	nextGearId: number,
	-- The latest gear gains and sales, oldest first (GearConfig.LOG_LENGTH).
	gearLog: { GearTypes.GearLogEntry },
	-- Ore: story wins give it, and a gear REFORGE spends it (GearConfig.REFORGE_ORE).
	ore: number,
	-- Crafting materials by GearMaterials id: each story chapter's wins give its own, and CRAFT
	-- spends it on that chapter's gear (GearConfig.CRAFT_MATERIALS).
	materials: { [string]: number },
	-- AUTO SELL's ticked boxes ("Rare/D", GearUpgrade.autoSellKey): a story drop in one is sold
	-- the moment it drops.
	gearAutoSell: { string },
	-- A reforge waiting for the player to keep the old roll or take the new one: the piece's id (0
	-- for none) and the new roll's quality.
	reforgeId: number,
	reforgeQuality: number,
	-- Each hero's emblem (an EmblemDefinitions id), by hero id; heroes without one aren't listed.
	emblems: { [string]: string },
	-- Emblem tokens: one buys one roll (EmblemConfig).
	emblemTokens: number,
	-- The rarities ticked under AUTO SKIP: a roll of one of these doesn't replace the hero's emblem.
	emblemSkip: { string },
	-- Rolls since the last Secret emblem (EmblemConfig.PITY_ROLLS).
	emblemPity: number,
	-- Story mode: the best stars (1 to 3) on every stage won, by difficulty ("Normal", "Hard",
	-- "Nightmare") and stage key (StoryDefinitions.key, such as "1-1-3"). See StoryRules.
	story: { [string]: { [string]: number } },
	-- Hero Bonding: the hero currently growing Bond XP in battle ("" = none), plus the heroes whose
	-- unlocked Bond Title (Lv 5/10) and Bond Border (Lv 7/10) are equipped on the player's card.
	bondingHero: string,
	equippedTitleHero: string,
	equippedBorderHero: string,
	-- When the player was last here (os.time), for offline rewards; 0 for a new save.
	lastSeen: number,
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
	-- Emblem tokens the wave's enemies dropped (EmblemConfig.TOKEN_CHANCE).
	emblemTokens: number,
	-- Player levels gained.
	levelsGained: number,
	-- Bond XP gained for the active bonded hero if it fought on the team this wave.
	bondHero: string?,
	bondXp: number,
	bondLevelsGained: number,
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
	-- Owned gear; each piece says which hero wears it ("" in the bag).
	gear: { GearTypes.GearSave },
	-- Ore, crafting materials and AUTO SELL's ticked boxes, as in the save, and the reforge waiting
	-- for a choice (nil for none): the piece's id and the new roll's quality.
	ore: number,
	materials: { [string]: number },
	gearAutoSell: { string },
	reforge: { id: number, quality: number }?,
	-- Each hero's emblem by hero id, the tokens, AUTO SKIP's rarities and the rolls since the last
	-- Divine.
	emblems: { [string]: string },
	emblemTokens: number,
	emblemSkip: { string },
	emblemPity: number,
	-- Story mode's best stars, as in the save.
	story: { [string]: { [string]: number } },
	bondingHero: string,
	equippedTitleHero: string,
	equippedBorderHero: string,
}

-- A gear piece a story win dropped.
export type StoryDrop = {
	gearId: string,
	quality: number,
}

-- How a story stage ended and what it gave (BattleService sends it to the screen).
export type StoryResult = {
	key: string,
	difficulty: string,
	won: boolean,
	-- This fight's stars (0 for a loss), the stage's best after it, and whether that went up.
	stars: number,
	best: number,
	improved: boolean,
	-- Battle seconds the fight took, and how many times a hero fell.
	seconds: number,
	falls: number,
	-- Whether this was the stage's first win on this difficulty.
	firstClear: boolean,
	-- What it gave. `gems` has the first-clear bonus in it (firstClearGems).
	gems: number,
	firstClearGems: number,
	xp: number,
	smallScrolls: number,
	mediumScrolls: number,
	eggs: number,
	emblemTokens: number,
	-- Ore, and the chapter's crafting material (its GearMaterials id, "" for none) and how much.
	ore: number,
	material: string,
	materials: number,
	gear: { StoryDrop },
	-- Gear that dropped while the bag was full (GearConfig.BAG), and so was sold on the spot: how
	-- many pieces, and the gems they made (not in `gems`).
	gearSold: number,
	gearSoldGems: number,
	-- Gear AUTO SELL sold the moment it dropped (its rarity and grade were ticked): how many pieces,
	-- and the gems they made (not in `gems`).
	gearAutoSold: number,
	gearAutoSoldGems: number,
	levelsGained: number,
}

return {}
