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
	-- Added to every stage's level (StoryDefinitions), so the enemies are that much stronger.
	levelBonus: number,
	-- What every win pays is multiplied by this (gems, XP, scrolls, material), and so is the
	-- first-clear bonus.
	rewardScale: number,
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
	-- Easiest first. A chapter's Hard opens once its Normal boss is beaten, and its Nightmare once
	-- its Hard boss is (StoryRules).
	DIFFICULTIES = { "Normal", "Hard", "Nightmare" } :: { Difficulty },

	RULES = {
		Normal = {
			name = "NORMAL",
			levelBonus = 0,
			rewardScale = 1,
			oreScale = 1,
			drops = {
				Boss = { Mythic = 0.001, Legendary = 0.05, Epic = 0.05 },
				Elite = { Legendary = 0.05, Epic = 0.05 },
				Goon = { Epic = 0.05, Rare = 0.3 },
			},
		},
		Hard = {
			name = "HARD",
			levelBonus = 20,
			rewardScale = 2,
			oreScale = 2.5,
			drops = {
				Boss = { Mythic = 0.002, Legendary = 0.15, Epic = 0.1 },
				Elite = { Mythic = 0.0005, Legendary = 0.1, Epic = 0.1 },
				Goon = { Legendary = 0.01, Epic = 0.1, Rare = 0.25 },
			},
		},
		Nightmare = {
			name = "NIGHTMARE",
			levelBonus = 40,
			rewardScale = 3,
			oreScale = 5,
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

	-- Enemies' HP and attack at level n: their EnemyDefinitions stats times these to the power of
	-- n - 1, the same growth as an early wave (BattleConfig.WAVE_GROWTH's first band), so a
	-- level n stage is about as tough as wave n with the same enemies.
	LEVEL_HP_GROWTH = 1.08,
	LEVEL_ATTACK_GROWTH = 1.05,

	-- The recommended team power shown for a stage: a team strength (HeroStats.strength, summed) of
	-- this at level 1, growing by POWER_GROWTH a level, shown as the power of four even heroes that
	-- strong (StoryRules.recommendedPower). Only a hint on the screen; it changes nothing in the
	-- fight. Fitted to headless fights of 1-3 (2026-12-11): four Rare heroes win it up to about
	-- level 30 at strength 985, 40 at 1,870, 50 at 2,855 and 55 at 3,840; this is the strength that
	-- wins with a few levels to spare.
	RECOMMENDED_POWER = 240,
	POWER_GROWTH = 1.056,

	-- Stars, up to 3 a stage: 1 for the win, 1 if no hero fell, and 1 for winning within the stage's
	-- time limit (battle seconds, the same at every battle speed; wave breaks and ultimate cut-ins
	-- don't count). A stage keeps its best stars.
	TIME_LIMIT = { Goons = 45, Elite = 55, Boss = 60 } :: { [string]: number },

	-- What every win pays on Normal (times the difficulty's rewardScale): gems and player XP by the
	-- kind of stage, and XP scrolls.
	WIN_GEMS = { Goons = 15, Elite = 25, Boss = 40 } :: { [string]: number },
	-- Player XP: this many times the stage's level (with its difficulty's levelBonus), plus WIN_XP.
	WIN_XP = 20,
	XP_PER_LEVEL = 10,
	WIN_SMALL_SCROLLS = 2,
	-- A boss win also pays medium scrolls.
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
	-- The material by step, the same in every chapter (each chapter's material only crafts its own
	-- gear, and gear is as strong in every chapter).
	WIN_MATERIALS = { 11, 13, 15, 19, 30 } :: { number },
	-- Ore by step, plus ORE_PER_CHAPTER for every chapter before this one, counted through every act
	-- (StoryRules.chapterIndex), so later chapters and acts keep growing.
	WIN_ORE = { 5, 6, 7, 9, 12 } :: { number },
	ORE_PER_CHAPTER = 1,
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
