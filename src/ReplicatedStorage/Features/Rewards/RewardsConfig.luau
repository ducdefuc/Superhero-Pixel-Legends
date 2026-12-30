--!strict
-- MORE > REWARDS: the 7-day login calendar, the daily and weekly quests and the achievements, and
-- what each pays. The server pays them (Server/Rewards/RewardsProgress); the menu shows them
-- (Client/More/MoreMenu). Codes live on the server (Server/Rewards/RewardCodes), so a client can't
-- read what they pay; only the working codes' names are sent, for the CODES page's buttons.
--
-- Every list and number here is Claude's proposal (2026-12-13), sized against a summon's 100 gems
-- and a wave's 8 to 200, for the owner to change. Second pass from the owner's video of another
-- game's menus (2026-12-14): every daily quest pays 1,000 gems (the owner's call, in place of that
-- game's random gem bag), four more daily quests, WEEKLY quests, and 22 more achievements (the
-- owner took Claude's list and numbers). Third pass from the owner's next video (2026-12-17): 25
-- achievements for the modes added since (ASCENSION, RAIDS, ORIGIN BOSS, WORLD BOSS) and higher
-- rungs on the old ones, Claude's list and numbers again.

local StoryConfig = require(script.Parent.Parent.Story.StoryConfig)
local StoryDefinitions = require(script.Parent.Parent.Story.StoryDefinitions)
local HeroDefinitions = require(script.Parent.Parent.Heroes.HeroDefinitions)
local RaidsConfig = require(script.Parent.Parent.Raids.RaidsConfig)
local RaidsDefinitions = require(script.Parent.Parent.Raids.RaidsDefinitions)
local OriginBossConfig = require(script.Parent.Parent.OriginBoss.OriginBossConfig)
local OriginBossDefinitions = require(script.Parent.Parent.OriginBoss.OriginBossDefinitions)

-- What a reward pays: any of these, missing means none. Scrolls by size (HeroStats.SCROLL_XP).
export type Reward = {
	gems: number?,
	eggs: number?,
	small: number?,
	medium: number?,
	large: number?,
	emblemTokens: number?,
	ore: number?,
	luckyRecruits: number?,
	mythicTokens: number?,
	-- The login calendar only (DAILY): a random hero of this rarity.
	hero: string?,
}

-- A quest: `goal` of `stat` (a counter the server keeps, see STATS) in one day (a daily quest) or
-- one week (a weekly quest).
export type Quest = {
	id: string,
	stat: string,
	goal: number,
	text: string,
	reward: Reward,
}

-- An achievement: reach `goal` on `measure`. A measure is a lifetime counter from STATS, or one the
-- save already holds (MEASURES).
export type Achievement = {
	id: string,
	category: string,
	measure: string,
	goal: number,
	text: string,
	reward: Reward,
}

local RewardsConfig = {}

-- SIAR STUDIOS, the experience's owning community. Also used in local Studio files.
RewardsConfig.LOYALTY_GROUP_ID = 599093611
RewardsConfig.LOYALTY_GROUP_NAME = "SIAR STUDIOS"
-- Both ends use the same timing for the like confirmation ring.
RewardsConfig.LOYALTY_FILL = 1.2
RewardsConfig.LOYALTY_SLOW = 5
RewardsConfig.LOYALTY_FINISH = 0.45

-- The days start at 00:00 UTC, for everyone at once.
RewardsConfig.DAY_SECONDS = 86400

-- The playtime streak on the battle screen (docs/PLAYTIME.md): PLAYTIME_GOAL seconds in the game in one day fill
-- that day's bar, which pays the streak day's PLAYTIME_GEMS. A filled day moves the streak on (the last one starts
-- a new round), a missed one drops it back a day. The goal and the first and last amounts are the owner's
-- (2026-12-28), the ones between are Claude's proposal.
RewardsConfig.PLAYTIME_GOAL = 8 * 3600
RewardsConfig.PLAYTIME_GEMS = { 150000, 250000, 350000, 450000, 600000, 800000, 1000000 } :: { number }

-- The lifetime counters the save keeps (RewardsSave.stats), and what moves them:
-- waves: an Infinite wave cleared. bossWaves: an Infinite boss wave cleared. enemies: an enemy beaten
-- (an Infinite wave's whole count, a story enemy, a Boss Rush boss). summons: one hero summoned (a
-- 10-pull counts 10). hatches: one egg hatched. storyWins: a story stage won. powerUps, reforges,
-- crafts: a gear POWER UP, REFORGE (or one AUTO REFORGE roll), CRAFT. emblemRolls: one emblem roll.
-- rushBosses: a Boss Rush boss beaten. dailyClaims: a login calendar day claimed. ultimates: a
-- hero's ultimate fired (any battle but the TEST LAB). hardWins: a story stage won on Hard or
-- Nightmare. fuses: a pet FUSE. divineCrafts: a Divine crafted with CELESTIAL SEEDS. seeds: a
-- CELESTIAL SEED earned. secretEmblems: an emblem roll that came up Secret. originWins: an Origin
-- Boss fight won (and paid). raidWins: a raid won, alone or in a party. worldBosses: a World Boss
-- window the player hit him in, counted when it pays. worldBossKills: one of those where he fell.
-- lootBags: a World Boss loot bag opened. mythicCrafts: a Mythic crafted with mythic tokens.
RewardsConfig.STATS = {
	"waves",
	"bossWaves",
	"enemies",
	"summons",
	"hatches",
	"storyWins",
	"powerUps",
	"reforges",
	"crafts",
	"emblemRolls",
	"rushBosses",
	"dailyClaims",
	"ultimates",
	"hardWins",
	"fuses",
	"divineCrafts",
	"seeds",
	"secretEmblems",
	"originWins",
	"raidWins",
	"worldBosses",
	"worldBossKills",
	"lootBags",
	"mythicCrafts",
} :: { string }

-- Measures read from the rest of the save rather than counted: the best Infinite wave, the player
-- level, heroes owned, the best hero grade (+0 to +5), story stars on every difficulty, the most
-- Boss Rush bosses beaten in one run, and heroes at the top Bond level. Then: Act 1's chapters
-- whose last stage was won on each difficulty, act 2's and 3's (`actTwo...`), and the stars of each act on
-- its own; heroes, gear pieces and pets owned of at least
-- Mythic, Secret or Divine; and the best grade of a Mythic (or rarer) hero. Then: heroes ascended
-- (any, and of at least Mythic); RAIDS WON, raid bosses beaten and raid bosses beaten on their
-- hardest difficulty; Origin Bosses beaten, and beaten on their top tier.
RewardsConfig.MEASURES = {
	"bestWave",
	"level",
	"heroes",
	"bestGrade",
	"stars",
	"rushBest",
	"maxBonds",
	"chaptersNormal",
	"chaptersHard",
	"chaptersNightmare",
	"actTwoNormal",
	"actTwoHard",
	"actTwoNightmare",
	"actThreeNormal",
	"actThreeHard",
	"actThreeNightmare",
	"actOneStars",
	"actTwoStars",
	"actThreeStars",
	"mythicHeroes",
	"secretHeroes",
	"divineHeroes",
	"mythicGrade",
	"mythicGear",
	"secretGear",
	"divineGear",
	"mythicPets",
	"secretPets",
	"ascended",
	"ascendedMythic",
	"raidsWon",
	"raidBosses",
	"raidTop",
	"originBosses",
	"originTop",
} :: { string }

-- The raid bosses and Origin Bosses there are, and their hardest difficulty or tier (its index).
RewardsConfig.RAID_BOSSES = #RaidsDefinitions.BOSSES
RewardsConfig.RAID_TOP = #RaidsConfig.DIFFICULTIES
RewardsConfig.ORIGIN_BOSSES = #OriginBossDefinitions.BOSSES
RewardsConfig.ORIGIN_TOP = #OriginBossConfig.TIERS

-- What a rarity measure counts: things of at least this rarity.
RewardsConfig.RARITY_MEASURES = {
	mythicHeroes = "Mythic",
	secretHeroes = "Secret",
	divineHeroes = "Divine",
	mythicGrade = "Mythic",
	mythicGear = "Mythic",
	secretGear = "Secret",
	divineGear = "Divine",
	mythicPets = "Mythic",
	secretPets = "Secret",
} :: { [string]: string }

-- Rarities, lowest first, for "at least".
RewardsConfig.RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" } :: { string }

-- The act and difficulty a chapters measure is for.
RewardsConfig.CHAPTER_MEASURES = {
	chaptersNormal = { act = 1, difficulty = "Normal" },
	chaptersHard = { act = 1, difficulty = "Hard" },
	chaptersNightmare = { act = 1, difficulty = "Nightmare" },
	actTwoNormal = { act = 2, difficulty = "Normal" },
	actTwoHard = { act = 2, difficulty = "Hard" },
	actTwoNightmare = { act = 2, difficulty = "Nightmare" },
	actThreeNormal = { act = 3, difficulty = "Normal" },
	actThreeHard = { act = 3, difficulty = "Hard" },
	actThreeNightmare = { act = 3, difficulty = "Nightmare" },
} :: { [string]: { act: number, difficulty: StoryConfig.Difficulty } }
-- The act whose stars a stars measure counts.
RewardsConfig.STAR_MEASURES = { actOneStars = 1, actTwoStars = 2, actThreeStars = 3 } :: { [string]: number }

-- Each act's playable chapters and every star it has (3 a stage on every difficulty): the story
-- achievements' goals. Each act keeps its own, so a new act never moves an old one's goal.
RewardsConfig.ACT_CHAPTERS = {} :: { number }
RewardsConfig.ACT_STARS = {} :: { number }
for index, act in StoryDefinitions.ACTS do
	local chapters, stages = 0, 0
	for _, chapter in act.chapters do
		if chapter.playable then
			chapters += 1
			stages += #chapter.stages
		end
	end
	RewardsConfig.ACT_CHAPTERS[index] = chapters
	RewardsConfig.ACT_STARS[index] = stages * 3 * #StoryConfig.DIFFICULTIES
end
-- Every hero a recruit can give: nobody has to win a season's hero for the achievement.
local heroCount = 0
for _, hero in HeroDefinitions do
	heroCount += if hero.elsewhere then 0 else 1
end
RewardsConfig.HERO_COUNT = heroCount

-- The login calendar: day 1 to 7, one claim a day. After day 7 it starts over at day 1.
-- Proposal for a missed day: nothing is lost. The calendar waits, and the next claim is the next
-- day of it (a gentler rule than a streak that starts over; the owner may prefer that).
-- One thing a day, as its card has room for one (the owner's seven, 2026-12-28).
RewardsConfig.DAILY = {
	{ gems = 2000 },
	{ hero = "Legendary" },
	{ gems = 50000 },
	{ luckyRecruits = 1 },
	{ gems = 100000 },
	{ luckyRecruits = 2 },
	{ hero = "Mythic" },
} :: { Reward }
-- A hero day never gives a hero at the top grade. Once every hero of its rarity is there, it pays this
-- instead, so the calendar goes on (Claude's proposal): day 3's gems, or the token a maxed Mythic gives.
RewardsConfig.DAILY_HEROES_MAXED = {
	Legendary = { gems = 50000 },
	Mythic = { mythicTokens = 1 },
} :: { [string]: Reward }

-- The daily quests: QUESTS_PER_DAY of them each day, the first always clearing waves and the rest
-- picked from the pool by the day (the same for every player that day). Each pays QUEST_GEMS (the
-- owner, 2026-12-14).
RewardsConfig.QUESTS_PER_DAY = 5
RewardsConfig.QUEST_GEMS = 1000
local function daily(id: string, stat: string, goal: number, text: string): Quest
	return { id = id, stat = stat, goal = goal, text = text, reward = { gems = RewardsConfig.QUEST_GEMS } }
end
RewardsConfig.QUEST_POOL = {
	daily("waves", "waves", 30, "CLEAR 30 WAVES"),
	daily("enemies", "enemies", 150, "DEFEAT 150 ENEMIES"),
	daily("bossWaves", "bossWaves", 5, "BEAT 5 BOSS WAVES"),
	daily("summons", "summons", 10, "SUMMON 10 HEROES"),
	daily("hatches", "hatches", 3, "HATCH 3 EGGS"),
	daily("storyWins", "storyWins", 3, "WIN 3 STORY STAGES"),
	daily("powerUps", "powerUps", 2, "POWER UP GEAR 2 TIMES"),
	daily("emblemRolls", "emblemRolls", 3, "ROLL 3 EMBLEMS"),
	daily("reforges", "reforges", 3, "REFORGE GEAR 3 TIMES"),
	daily("ultimates", "ultimates", 10, "FIRE 10 ULTIMATES"),
	daily("hardWins", "hardWins", 1, "WIN A HARD OR NIGHTMARE STAGE"),
	daily("raidWins", "raidWins", 1, "WIN A RAID"),
	daily("fuses", "fuses", 1, "FUSE A PET"),
} :: { Quest }
-- Paid once a day, when every quest of the day is claimed.
RewardsConfig.QUEST_BONUS = { gems = 500, eggs = 1 } :: Reward

-- The weekly quests: WEEKLY_PER_WEEK of them each week (Monday 00:00 UTC to the next), the first
-- always clearing waves and the rest picked from the pool by the week, like the daily ones.
RewardsConfig.WEEKLY_PER_WEEK = 3
local function weekly(id: string, stat: string, goal: number, text: string): Quest
	return { id = id, stat = stat, goal = goal, text = text, reward = { gems = 5000, eggs = 3 } }
end
RewardsConfig.WEEKLY_POOL = {
	weekly("weekWaves", "waves", 300, "CLEAR 300 WAVES"),
	weekly("weekEnemies", "enemies", 2000, "DEFEAT 2,000 ENEMIES"),
	weekly("weekBossWaves", "bossWaves", 30, "BEAT 30 BOSS WAVES"),
	weekly("weekSummons", "summons", 100, "SUMMON 100 HEROES"),
	weekly("weekHatches", "hatches", 25, "HATCH 25 EGGS"),
	weekly("weekStoryWins", "storyWins", 20, "WIN 20 STORY STAGES"),
	weekly("weekUltimates", "ultimates", 150, "FIRE 150 ULTIMATES"),
	weekly("weekEmblems", "emblemRolls", 25, "ROLL 25 EMBLEMS"),
	weekly("weekReforges", "reforges", 20, "REFORGE GEAR 20 TIMES"),
} :: { Quest }
-- Paid once a week, when every weekly quest is claimed. The Lucky Recruit is the owner's (2026-12-27).
RewardsConfig.WEEKLY_BONUS = { eggs = 10, large = 3, emblemTokens = 5, luckyRecruits = 1 } :: Reward

-- The achievements, in the order the menu lists them (by category).
RewardsConfig.CATEGORIES = {
	"WAVES",
	"PLAYER",
	"STORY",
	"SUMMONING",
	"HEROES",
	"ASCENSION",
	"BOND",
	"PETS",
	"GEAR",
	"EMBLEMS",
	"BOSS RUSH",
	"RAIDS",
	"ORIGIN BOSS",
	"WORLD BOSS",
} :: { string }

local function achievement(category: string, id: string, measure: string, goal: number, text: string, reward: Reward)
	return { id = id, category = category, measure = measure, goal = goal, text = text, reward = reward }
end

RewardsConfig.ACHIEVEMENTS = {
	achievement("WAVES", "wave10", "bestWave", 10, "REACH WAVE 10", { gems = 300 }),
	achievement("WAVES", "wave25", "bestWave", 25, "REACH WAVE 25", { gems = 600 }),
	achievement("WAVES", "wave50", "bestWave", 50, "REACH WAVE 50", { gems = 1000, eggs = 2 }),
	achievement("WAVES", "wave100", "bestWave", 100, "REACH WAVE 100", { gems = 2000, eggs = 5 }),
	-- Was wave 200, which no team can reach: the best one gets to about 149 (owner, 2026-12-22).
	achievement("WAVES", "wave150", "bestWave", 150, "REACH WAVE 150", { gems = 4000, eggs = 10 }),
	achievement("WAVES", "bossWaves100", "bossWaves", 100, "BEAT 100 BOSS WAVES", { gems = 1500, large = 1 }),
	achievement("WAVES", "enemies5000", "enemies", 5000, "DEFEAT 5,000 ENEMIES", { gems = 2000, eggs = 3 }),
	achievement("WAVES", "enemies25000", "enemies", 25000, "DEFEAT 25,000 ENEMIES", { gems = 4000, eggs = 5 }),
	achievement("WAVES", "enemies100000", "enemies", 100000, "DEFEAT 100,000 ENEMIES", { gems = 8000, eggs = 10 }),
	achievement("PLAYER", "level10", "level", 10, "REACH PLAYER LEVEL 10", { gems = 300 }),
	achievement("PLAYER", "level25", "level", 25, "REACH PLAYER LEVEL 25", { gems = 800 }),
	achievement("PLAYER", "level50", "level", 50, "REACH PLAYER LEVEL 50", { gems = 2000, emblemTokens = 3 }),
	achievement(
		"PLAYER",
		"level100",
		"level",
		100,
		"REACH PLAYER LEVEL 100",
		{ gems = 6000, eggs = 10, emblemTokens = 5 }
	),
	achievement("PLAYER", "daily7", "dailyClaims", 7, "CLAIM 7 LOGIN DAYS", { gems = 500, eggs = 2 }),
	achievement("PLAYER", "daily30", "dailyClaims", 30, "CLAIM 30 LOGIN DAYS", { gems = 2500, eggs = 5 }),
	achievement("SUMMONING", "summon10", "summons", 10, "SUMMON 10 HEROES", { gems = 200 }),
	achievement("SUMMONING", "summon100", "summons", 100, "SUMMON 100 HEROES", { gems = 1000 }),
	achievement("SUMMONING", "summon500", "summons", 500, "SUMMON 500 HEROES", { gems = 3000, eggs = 5 }),
	achievement("SUMMONING", "summon1000", "summons", 1000, "SUMMON 1,000 HEROES", { gems = 6000, eggs = 5 }),
	achievement("HEROES", "heroes10", "heroes", 10, "OWN 10 HEROES", { gems = 500 }),
	achievement("HEROES", "heroes25", "heroes", 25, "OWN 25 HEROES", { gems = 1500 }),
	achievement("HEROES", "heroes50", "heroes", 50, "OWN 50 HEROES", { gems = 3000, eggs = 3 }),
	achievement("HEROES", "grade5", "bestGrade", 5, "GET A HERO TO +5", { gems = 2000, large = 1 }),
	achievement("HEROES", "mythicHero", "mythicHeroes", 1, "OWN A MYTHIC HERO", { gems = 1000, eggs = 1 }),
	achievement("HEROES", "secretHero", "secretHeroes", 1, "OWN A SECRET HERO", { gems = 3000, eggs = 3 }),
	achievement("HEROES", "divineHero", "divineHeroes", 1, "OWN A DIVINE HERO", { gems = 6000, eggs = 5 }),
	achievement(
		"HEROES",
		"allHeroes",
		"heroes",
		RewardsConfig.HERO_COUNT,
		`OWN {RewardsConfig.HERO_COUNT} HEROES`,
		{ gems = 6000, eggs = 10 }
	),
	achievement("HEROES", "mythicGrade5", "mythicGrade", 5, "GET A MYTHIC HERO TO +5", { gems = 4000, large = 2 }),
	achievement("HEROES", "mythicHeroes5", "mythicHeroes", 5, "OWN 5 MYTHIC HEROES", { gems = 3000, eggs = 3 }),
	achievement(
		"HEROES",
		"mythicCraft",
		"mythicCrafts",
		1,
		"CRAFT A MYTHIC WITH MYTHIC TOKENS",
		{ gems = 3000, eggs = 3 }
	),
	achievement("ASCENSION", "ascend1", "ascended", 1, "ASCEND A HERO", { gems = 2000 }),
	achievement("ASCENSION", "ascend5", "ascended", 5, "ASCEND 5 HEROES", { gems = 4000, eggs = 3 }),
	achievement("ASCENSION", "ascendMythic", "ascendedMythic", 1, "ASCEND A MYTHIC HERO", { gems = 5000, eggs = 5 }),
	achievement("ASCENSION", "ascend20", "ascended", 20, "ASCEND 20 HEROES", { gems = 8000, eggs = 10 }),
	achievement("BOND", "bond", "maxBonds", 1, "MAX A HERO'S BOND", { gems = 1500 }),
	achievement("BOND", "bond5", "maxBonds", 5, "MAX THE BOND OF 5 HEROES", { gems = 3000, eggs = 2 }),
	achievement("BOND", "bond20", "maxBonds", 20, "MAX THE BOND OF 20 HEROES", { gems = 6000, eggs = 5 }),
	achievement("BOND", "bond50", "maxBonds", 50, "MAX THE BOND OF 50 HEROES", { gems = 10000, eggs = 10 }),
	achievement("PETS", "hatch10", "hatches", 10, "HATCH 10 EGGS", { gems = 300 }),
	achievement("PETS", "hatch100", "hatches", 100, "HATCH 100 EGGS", { gems = 1500, eggs = 3 }),
	achievement("PETS", "hatch500", "hatches", 500, "HATCH 500 EGGS", { gems = 4000, eggs = 10 }),
	achievement("PETS", "mythicPet", "mythicPets", 1, "OWN A MYTHIC PET", { gems = 1500, eggs = 2 }),
	achievement("PETS", "secretPet", "secretPets", 1, "OWN A SECRET PET", { gems = 4000, eggs = 5 }),
	achievement("PETS", "fuse10", "fuses", 10, "FUSE 10 PETS", { gems = 1500, eggs = 3 }),
	achievement("STORY", "stars10", "stars", 10, "EARN 10 STORY STARS", { gems = 300 }),
	achievement("STORY", "stars50", "stars", 50, "EARN 50 STORY STARS", { gems = 1000, ore = 200 }),
	achievement("STORY", "stars150", "stars", 150, "EARN 150 STORY STARS", { gems = 3000, ore = 500 }),
	achievement(
		"STORY",
		"allStars",
		"actOneStars",
		RewardsConfig.ACT_STARS[1],
		`EARN ALL {RewardsConfig.ACT_STARS[1]} STARS OF ACT 1`,
		{ gems = 6000, eggs = 10, large = 3 }
	),
	achievement("STORY", "chapter3", "chaptersNormal", 3, "CLEAR CHAPTER 3 OF ACT 1", { gems = 600 }),
	achievement("STORY", "chapter6", "chaptersNormal", 6, "CLEAR CHAPTER 6 OF ACT 1", { gems = 1500, eggs = 1 }),
	achievement(
		"STORY",
		"actOne",
		"chaptersNormal",
		RewardsConfig.ACT_CHAPTERS[1],
		"CLEAR ACT 1",
		{ gems = 3000, eggs = 3 }
	),
	achievement(
		"STORY",
		"actOneHard",
		"chaptersHard",
		RewardsConfig.ACT_CHAPTERS[1],
		"CLEAR ACT 1 ON HARD",
		{ gems = 4000, eggs = 4 }
	),
	achievement(
		"STORY",
		"actOneNightmare",
		"chaptersNightmare",
		RewardsConfig.ACT_CHAPTERS[1],
		"CLEAR ACT 1 ON NIGHTMARE",
		{ gems = 6000, eggs = 6 }
	),
	-- Act 2 (2026-12-24): the same goals, and more for each.
	achievement("STORY", "actTwoChapter3", "actTwoNormal", 3, "CLEAR CHAPTER 3 OF ACT 2", { gems = 2000, eggs = 2 }),
	achievement("STORY", "actTwoChapter6", "actTwoNormal", 6, "CLEAR CHAPTER 6 OF ACT 2", { gems = 4000, eggs = 4 }),
	achievement(
		"STORY",
		"actTwo",
		"actTwoNormal",
		RewardsConfig.ACT_CHAPTERS[2],
		"CLEAR ACT 2",
		{ gems = 6000, eggs = 6 }
	),
	achievement(
		"STORY",
		"actTwoHard",
		"actTwoHard",
		RewardsConfig.ACT_CHAPTERS[2],
		"CLEAR ACT 2 ON HARD",
		{ gems = 8000, eggs = 8 }
	),
	achievement(
		"STORY",
		"actTwoNightmare",
		"actTwoNightmare",
		RewardsConfig.ACT_CHAPTERS[2],
		"CLEAR ACT 2 ON NIGHTMARE",
		{ gems = 10000, eggs = 10 }
	),
	achievement(
		"STORY",
		"allStarsTwo",
		"actTwoStars",
		RewardsConfig.ACT_STARS[2],
		`EARN ALL {RewardsConfig.ACT_STARS[2]} STARS OF ACT 2`,
		{ gems = 10000, eggs = 10, large = 5 }
	),
	-- Act 3 (2026-12-29): the same goals again, one step up.
	achievement(
		"STORY",
		"actThreeChapter3",
		"actThreeNormal",
		3,
		"CLEAR CHAPTER 3 OF ACT 3",
		{ gems = 4000, eggs = 4 }
	),
	achievement(
		"STORY",
		"actThreeChapter6",
		"actThreeNormal",
		6,
		"CLEAR CHAPTER 6 OF ACT 3",
		{ gems = 6000, eggs = 6 }
	),
	achievement(
		"STORY",
		"actThree",
		"actThreeNormal",
		RewardsConfig.ACT_CHAPTERS[3],
		"CLEAR ACT 3",
		{ gems = 10000, eggs = 10 }
	),
	achievement(
		"STORY",
		"actThreeHard",
		"actThreeHard",
		RewardsConfig.ACT_CHAPTERS[3],
		"CLEAR ACT 3 ON HARD",
		{ gems = 12000, eggs = 12 }
	),
	achievement(
		"STORY",
		"actThreeNightmare",
		"actThreeNightmare",
		RewardsConfig.ACT_CHAPTERS[3],
		"CLEAR ACT 3 ON NIGHTMARE",
		{ gems = 15000, eggs = 15 }
	),
	achievement(
		"STORY",
		"allStarsThree",
		"actThreeStars",
		RewardsConfig.ACT_STARS[3],
		`EARN ALL {RewardsConfig.ACT_STARS[3]} STARS OF ACT 3`,
		{ gems = 15000, eggs = 15, large = 8 }
	),
	achievement("GEAR", "powerUp25", "powerUps", 25, "POWER UP GEAR 25 TIMES", { gems = 800 }),
	achievement("GEAR", "reforge25", "reforges", 25, "REFORGE GEAR 25 TIMES", { gems = 800, ore = 200 }),
	achievement("GEAR", "craft10", "crafts", 10, "CRAFT 10 PIECES", { gems = 1000 }),
	achievement("GEAR", "reforge100", "reforges", 100, "REFORGE GEAR 100 TIMES", { gems = 2500, ore = 500 }),
	achievement("GEAR", "craft50", "crafts", 50, "CRAFT 50 PIECES", { gems = 3000, ore = 500 }),
	achievement("GEAR", "mythicGear", "mythicGear", 1, "OWN A MYTHIC GEAR PIECE", { gems = 1500, ore = 200 }),
	achievement("GEAR", "secretGear", "secretGear", 1, "OWN A SECRET GEAR PIECE", { gems = 3000, ore = 500 }),
	achievement("GEAR", "divineGear", "divineGear", 1, "OWN A DIVINE GEAR PIECE", { gems = 6000, ore = 1000 }),
	achievement("GEAR", "divineCraft", "divineCrafts", 1, "CRAFT A DIVINE", { gems = 4000, emblemTokens = 5 }),
	achievement("EMBLEMS", "emblem25", "emblemRolls", 25, "ROLL 25 EMBLEMS", { gems = 800 }),
	achievement("EMBLEMS", "emblem100", "emblemRolls", 100, "ROLL 100 EMBLEMS", { gems = 2500, emblemTokens = 5 }),
	achievement(
		"EMBLEMS",
		"secretEmblem",
		"secretEmblems",
		1,
		"ROLL A SECRET EMBLEM",
		{ gems = 3000, emblemTokens = 3 }
	),
	achievement("BOSS RUSH", "rush3", "rushBest", 3, "BEAT 3 BOSSES IN ONE RUN", { gems = 600 }),
	achievement("BOSS RUSH", "rush10", "rushBest", 10, "BEAT ALL 10 IN ONE RUN", { gems = 3000, eggs = 5 }),
	achievement("BOSS RUSH", "rushBosses50", "rushBosses", 50, "BEAT 50 BOSS RUSH BOSSES", { gems = 2000 }),
	achievement("BOSS RUSH", "seeds5", "seeds", 5, "EARN 5 CELESTIAL SEEDS", { gems = 4000, eggs = 5 }),
	achievement("RAIDS", "raid1", "raidsWon", 1, "WIN A RAID", { gems = 600 }),
	achievement("RAIDS", "raid10", "raidsWon", 10, "WIN 10 RAIDS", { gems = 2000, eggs = 2 }),
	achievement(
		"RAIDS",
		"raidAll",
		"raidBosses",
		RewardsConfig.RAID_BOSSES,
		`BEAT ALL {RewardsConfig.RAID_BOSSES} RAID BOSSES`,
		{ gems = 4000, eggs = 3 }
	),
	achievement("RAIDS", "raidTop", "raidTop", 1, "WIN A NIGHTMARE RAID", { gems = 5000, eggs = 5 }),
	achievement("RAIDS", "raid50", "raidsWon", 50, "WIN 50 RAIDS", { gems = 6000, eggs = 10 }),
	achievement("ORIGIN BOSS", "origin1", "originBosses", 1, "BEAT AN ORIGIN BOSS", { gems = 1000, eggs = 1 }),
	achievement(
		"ORIGIN BOSS",
		"originAll",
		"originBosses",
		RewardsConfig.ORIGIN_BOSSES,
		`BEAT ALL {RewardsConfig.ORIGIN_BOSSES} ORIGIN BOSSES`,
		{ gems = 5000, eggs = 5 }
	),
	achievement(
		"ORIGIN BOSS",
		"originTop",
		"originTop",
		1,
		"BEAT AN ORIGIN BOSS ON NIGHTMARE",
		{ gems = 4000, eggs = 3 }
	),
	achievement(
		"ORIGIN BOSS",
		"originWins25",
		"originWins",
		25,
		"WIN 25 ORIGIN BOSS FIGHTS",
		{ gems = 6000, eggs = 5 }
	),
	achievement("WORLD BOSS", "worldBoss1", "worldBosses", 1, "FIGHT A WORLD BOSS", { gems = 500 }),
	achievement("WORLD BOSS", "worldBoss10", "worldBosses", 10, "FIGHT 10 WORLD BOSSES", { gems = 2500, eggs = 2 }),
	achievement(
		"WORLD BOSS",
		"worldBossKills5",
		"worldBossKills",
		5,
		"BE THERE FOR 5 WORLD BOSS KILLS",
		{ gems = 5000, eggs = 5 }
	),
	achievement("WORLD BOSS", "lootBags25", "lootBags", 25, "OPEN 25 LOOT BAGS", { gems = 3000, ore = 500 }),
} :: { Achievement }

-- Quests (daily and weekly) and achievements by id.
RewardsConfig.questById = {} :: { [string]: Quest }
for _, quest in RewardsConfig.QUEST_POOL do
	RewardsConfig.questById[quest.id] = quest
end
RewardsConfig.weeklyById = {} :: { [string]: Quest }
for _, quest in RewardsConfig.WEEKLY_POOL do
	RewardsConfig.weeklyById[quest.id] = quest
end
RewardsConfig.achievementById = {} :: { [string]: Achievement }
for _, entry in RewardsConfig.ACHIEVEMENTS do
	RewardsConfig.achievementById[entry.id] = entry
end

-- The day number (UTC days since 1970) of `time` (os.time or the server time).
function RewardsConfig.dayOf(time: number): number
	return math.floor(time / RewardsConfig.DAY_SECONDS)
end

-- Seconds from `time` to the next day.
function RewardsConfig.secondsToNextDay(time: number): number
	return RewardsConfig.DAY_SECONDS - (time % RewardsConfig.DAY_SECONDS)
end

-- The week number of `time` (os.time or the server time): weeks start on Monday 00:00 UTC (day 0,
-- 1 January 1970, was a Thursday).
function RewardsConfig.weekOf(time: number): number
	return math.floor((RewardsConfig.dayOf(time) + 3) / 7)
end

-- Seconds from `time` to the next week.
function RewardsConfig.secondsToNextWeek(time: number): number
	local nextWeekDay = (RewardsConfig.weekOf(time) + 1) * 7 - 3
	return nextWeekDay * RewardsConfig.DAY_SECONDS - time
end

-- `count` quest ids from `pool`: its first, then others picked by `seed` so every player has the
-- same ones.
local function pick(pool: { Quest }, count: number, seed: number): { string }
	local rest: { string } = {}
	for index = 2, #pool do
		table.insert(rest, pool[index].id)
	end
	local random = Random.new(seed)
	for index = #rest, 2, -1 do
		local other = random:NextInteger(1, index)
		rest[index], rest[other] = rest[other], rest[index]
	end
	local ids = { pool[1].id }
	for index = 1, math.min(count - 1, #rest) do
		table.insert(ids, rest[index])
	end
	return ids
end

-- The daily quest ids of `day`.
function RewardsConfig.questsForDay(day: number): { string }
	return pick(RewardsConfig.QUEST_POOL, RewardsConfig.QUESTS_PER_DAY, day)
end

-- The weekly quest ids of `week` (seeded apart from the days, so a week doesn't repeat a day).
function RewardsConfig.questsForWeek(week: number): { string }
	return pick(RewardsConfig.WEEKLY_POOL, RewardsConfig.WEEKLY_PER_WEEK, week + 1000000)
end

return RewardsConfig
