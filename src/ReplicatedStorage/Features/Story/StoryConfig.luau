--!strict
-- Numbers for story mode: the difficulties, how many goons a round has, the stars, what a win pays
-- and what drops. Balance changes go here, not in the code. The owner set the shape (2026-12-11):
-- three difficulties that are the same stages with tougher enemies and better loot, three rounds a
-- stage, 3 to 5 goons a round with fewer in the earlier rounds, an elite stage's last round 2 goons
-- and its elite, and a boss stage's last round the boss alone. Every number below is Claude's
-- proposal, a starting value for the balance pass, except the drop chances (the owner's).

export type Difficulty = "Normal" | "Hard" | "Nightmare"

-- What a fallen enemy is, for its drops.
export type EnemyRank = "Goon" | "Elite" | "Boss"

export type DifficultyRules = {
	name: string,
	-- What every win pays is multiplied by this (gems, hero XP, scrolls, material), and so is the
	-- first-clear bonus.
	rewardScale: number,
	-- What every win pays in player XP is multiplied by this instead (PLAYER_XP_MAX).
	playerXpScale: number,
	-- What every win pays in ore is multiplied by this instead: the harder difficulties drop pricier
	-- gear to reforge (GearConfig.REFORGE_ORE), so their ore climbs faster than their gems.
	oreScale: number,
	-- The chance an enemy drops a piece of the chapter's gear of each rarity when it falls, by what
	-- it is (a goon, an elite or a boss): one roll, so at most one piece, of that rarity. Any of the
	-- chapter's nine pieces can drop on any of its stages. The owner's table from their prototype
	-- (2026-12-11); its Common is our Rare, the lowest rarity on the item sheets (Claude's reading).
	-- The piece pops out of the enemy and goes straight to the bag, and stays there even if the
	-- stage is lost.
	drops: { [EnemyRank]: { [string]: number } },
}

local StoryConfig = {
	-- Easiest first. An act's Hard opens once every Normal stage in it is won, and its Nightmare once
	-- every Hard stage in it is (StoryRules.difficultyOpen).
	DIFFICULTIES = { "Normal", "Hard", "Nightmare" } :: { Difficulty },
	-- The difficulty an act has to be cleared on before the next act opens. The story is one climb
	-- (owner, 2026-12-22): all three difficulties of an act, then the next act (StoryRules.unlocked).
	NEXT_ACT_AFTER = "Nightmare" :: Difficulty,

	-- The recommended team power of each act on each difficulty, from its first stage to its last. One
	-- climb that never drops back (owner, 2026-12-22): each step starts where the last one ended
	-- (docs/CONTENT_REBALANCE.md, "Story over five acts"). Acts 2 to 5 aren't built yet; each needs a
	-- check of its own then. A stage keeps its place in its difficulty's range by its own level
	-- (StoryDefinitions), by ratio, so boss stages still stand out. The enemies' level is whatever level
	-- recommends that power (StoryRules.level).
	ACT_POWER = {
		{ Normal = { 2000, 60000 }, Hard = { 60000, 140000 }, Nightmare = { 140000, 250000 } },
		{ Normal = { 250000, 320000 }, Hard = { 320000, 400000 }, Nightmare = { 400000, 500000 } },
		{ Normal = { 500000, 620000 }, Hard = { 620000, 780000 }, Nightmare = { 780000, 1000000 } },
		{ Normal = { 1000000, 1250000 }, Hard = { 1250000, 1500000 }, Nightmare = { 1500000, 1900000 } },
		{ Normal = { 1900000, 2400000 }, Hard = { 2400000, 2900000 }, Nightmare = { 2900000, 3500000 } },
	} :: { { [Difficulty]: { number } } },

	RULES = {
		Normal = {
			name = "NORMAL",
			rewardScale = 1,
			playerXpScale = 1,
			oreScale = 1,
			drops = {
				Boss = { Mythic = 0.001, Legendary = 0.05, Epic = 0.05 },
				Elite = { Legendary = 0.05, Epic = 0.05 },
				Goon = { Epic = 0.05, Rare = 0.3 },
			},
		},
		Hard = {
			name = "HARD",
			rewardScale = 2,
			playerXpScale = 1.2,
			oreScale = 2,
			drops = {
				Boss = { Mythic = 0.002, Legendary = 0.15, Epic = 0.1 },
				Elite = { Mythic = 0.0005, Legendary = 0.1, Epic = 0.1 },
				Goon = { Legendary = 0.01, Epic = 0.1, Rare = 0.25 },
			},
		},
		Nightmare = {
			name = "NIGHTMARE",
			rewardScale = 3,
			playerXpScale = 1.3,
			oreScale = 3,
			drops = {
				Boss = { Mythic = 0.003, Legendary = 0.25, Epic = 0.15 },
				Elite = { Mythic = 0.002, Legendary = 0.15, Epic = 0.15 },
				Goon = { Mythic = 0.0001, Legendary = 0.03, Epic = 0.15 },
			},
		},
	} :: { [Difficulty]: DifficultyRules },

	-- Every stage has this many rounds, one after the other, with BattleConfig.WAVE_BREAK between
	-- them (the heroes get BattleConfig.HEAL_ON_WAVE_CLEAR of their HP back, as between waves).
	ROUNDS = 3,
	-- Goons in each round of a goon stage, first round first (the owner: 3 to 5, fewer early on).
	GOON_ROUND_SIZES = { 3, 4, 5 },
	-- Goons in the first two rounds of an elite or boss stage. The last round is 2 goons and the
	-- elite, or the boss alone (ELITE_ROUND_GOONS).
	BIG_STAGE_ROUND_SIZES = { 4, 5 },
	ELITE_ROUND_GOONS = 2,

	-- Keep Normal chapters 1-3 intact. After level 13, goons and elites
	-- follow team strength (POWER_GROWTH). Gradually raise damage so a
	-- weaker squad loses promptly even though the waves have less HP.
	OPENING_LEVELS = 13,
	LEVEL_HP_GROWTH = 1.08,
	LEVEL_ATTACK_GROWTH = 1.05,
	WAVE_ATTACK_RAMP_LEVELS = 52,
	WAVE_ATTACK_MULTIPLIER = 3.2,

	-- The displayed recommendation represents four even heroes. A boss
	-- uses that fixed recommendation and these multipliers at 30k power.
	BOSS_HP_SCALE = 24,
	BOSS_ATTACK_SCALE = 89,
	-- An Elite stage's enemies have this share of the HP their level gives (StoryRules.plan), so the
	-- stage takes about 15 real seconds at 2x instead of 18 (2026-12-16, docs/CODEX_TALK.md,
	-- Problem 1). Its rounds, drops, pay and time star stay as they are.
	ELITE_STAGE_HP = 0.81,
	RECOMMENDED_POWER = 240,
	POWER_GROWTH = 1.056,

	-- Stars, up to 3 a stage: 1 for the win, 1 if no hero fell, and 1 for winning within the stage's
	-- time limit (battle seconds, the same at every battle speed; wave breaks and ultimate cut-ins
	-- don't count). A stage keeps its best stars.
	TIME_LIMIT = { Goons = 45, Elite = 55, Boss = 60 } :: { [string]: number },

	-- What every win pays on Normal (times the difficulty's rewardScale): gems by the kind of stage,
	-- XP by its level, and XP scrolls.
	WIN_GEMS = { Goons = 15, Elite = 25, Boss = 40 } :: { [string]: number },
	-- A win's XP: this many times the stage's own level (its StoryDefinitions level, not its enemies'),
	-- plus WIN_XP. The team's heroes get PlayerDataConfig.HERO_XP_SHARE of it, times the difficulty's
	-- rewardScale. Tripled on 2026-12-16 (was 20 and 10).
	WIN_XP = 60,
	XP_PER_LEVEL = 30,
	-- The player gets that XP too, but never more than this, times the difficulty's playerXpScale: an
	-- hour of Story pays about the player XP an hour of Infinite does (owner, 2026-12-23; it was up to
	-- 5.8 times as much for strong teams). 660 is what a level 20 stage pays, so on Normal the stages up
	-- to that one pay what they did. If fights get faster or slower, measure again with
	-- tools/battle/farm.luau (docs/PLAN.md, "Story pays player XP at Infinite's rate").
	PLAYER_XP_MAX = 660,
	-- Small scrolls a win (times rewardScale), and a boss win's medium scrolls (not scaled). Cut on
	-- 2026-12-16 (was 2, and the medium times rewardScale) so Infinite is the scroll farm.
	WIN_SMALL_SCROLLS = 1,
	BOSS_MEDIUM_SCROLLS = 1,
	-- What every win pays toward Heroes > UPGRADE > GEAR on Normal: the chapter's own crafting
	-- material (GearMaterials) for CRAFT, times the difficulty's rewardScale, and ore for REFORGE,
	-- times its oreScale. Five steps, as in the owner's first video (2026-12-11), where a chapter has
	-- 5 stages: goons, goons, elite, elite, boss. Each of our stages takes the step of its place in
	-- its chapter (StoryRules.payStep), and a boss always takes the last.
	-- Rebalanced on 2026-12-14 (the owner: "I got it wrong the first time"), to their answers:
	-- - Material: a chapter's Legendary craft (150, GearConfig.CRAFT_MATERIALS) takes about 8 Normal
	--   wins, about 4 on Hard and 3 on Nightmare; a Rare (20) about 1. About 19 a Normal win.
	-- - Ore: one reforge of what a difficulty usually drops (GearConfig.REFORGE_ORE: Normal's Rare
	--   and Epic, Hard's Epic and Legendary, Nightmare's Legendary and Mythic) takes about 2 wins.
	--   Normal pays about 8 a win in chapter 1 to 16 in chapter 9, Hard 2.5 times that and Nightmare
	--   5 times, so a Mythic reforge (150) takes about 4 Nightmare wins in chapter 1 and 2 in
	--   chapter 9. Getting a piece to grade A (about 20 rolls) takes about 40 wins.
	-- Cut on 2026-12-16 (owner: "we're kinda giving too much"): act 1's last boss pays 10 ore on
	-- Normal, 20 on Hard and 30 on Nightmare (was 20, 50 and 100), and every other stage scales with
	-- it: half of the steps and chapter growth below, oreScale 1, 2 and 3. Later acts keep growing by
	-- ORE_PER_CHAPTER (owner). Story stays the best ore farm; the other modes pay less an hour.
	-- The material by step, the same in every chapter (each chapter's material only crafts its own
	-- gear, and gear is as strong in every chapter).
	WIN_MATERIALS = { 11, 13, 15, 19, 30 } :: { number },
	-- Ore by step, plus ORE_PER_CHAPTER for every chapter before this one, counted through every act
	-- (StoryRules.chapterIndex), so later chapters and acts keep growing.
	WIN_ORE = { 2.5, 3, 3.5, 4.5, 6 } :: { number },
	ORE_PER_CHAPTER = 0.5,
	-- A boss's first win on a difficulty pays this many times its material.
	BOSS_FIRST_CLEAR_MATERIALS = 2,
	-- Extra gems the first time a stage is won on a difficulty (times its rewardScale).
	FIRST_CLEAR_GEMS = { Goons = 50, Elite = 80, Boss = 150 } :: { [string]: number },
	-- Eggs the first time a stage gets 3 stars on a difficulty (the plan: 3-star maps drop eggs),
	-- and the first time a boss stage is won on a difficulty.
	THREE_STAR_EGGS = 1,
	FIRST_BOSS_EGGS = 1,
}

return StoryConfig
