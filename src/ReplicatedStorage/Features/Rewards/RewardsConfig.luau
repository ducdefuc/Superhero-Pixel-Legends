--!strict
-- MORE > REWARDS: the 7-day login calendar, the daily quests and the achievements, and what each
-- pays. The server pays them (Server/Rewards/RewardsProgress); the menu shows them
-- (Client/More/MoreMenu). Codes live on the server only (Server/Rewards/RewardCodes), so a client
-- can't read them.
--
-- Every list and number here is Claude's proposal (2026-12-13), sized against a summon's 100 gems
-- and a wave's 8 to 200, for the owner to change.

-- What a reward pays: any of these, missing means none. Scrolls by size (HeroStats.SCROLL_XP).
export type Reward = {
	gems: number?,
	eggs: number?,
	small: number?,
	medium: number?,
	large: number?,
	emblemTokens: number?,
	ore: number?,
}

-- A daily quest: `goal` of `stat` (a counter the server keeps, see STATS) in one day.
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

-- The days start at 00:00 UTC, for everyone at once.
RewardsConfig.DAY_SECONDS = 86400

-- The lifetime counters the save keeps (RewardsSave.stats), and what moves them:
-- waves: an Infinite wave cleared. bossWaves: an Infinite boss wave cleared. enemies: an enemy beaten
-- (an Infinite wave's whole count, a story enemy, a Boss Rush boss). summons: one hero summoned (a
-- 10-pull counts 10). hatches: one egg hatched. storyWins: a story stage won. powerUps, reforges,
-- crafts: a gear POWER UP, REFORGE (or one AUTO REFORGE roll), CRAFT. emblemRolls: one emblem roll.
-- rushBosses: a Boss Rush boss beaten. dailyClaims: a login calendar day claimed.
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
} :: { string }

-- Measures read from the rest of the save rather than counted: the best Infinite wave, the player
-- level, heroes owned, the best hero grade (+0 to +5), story stars on every difficulty, the most
-- Boss Rush bosses beaten in one run, and heroes at the top Bond level.
RewardsConfig.MEASURES = {
	"bestWave",
	"level",
	"heroes",
	"bestGrade",
	"stars",
	"rushBest",
	"maxBonds",
} :: { string }

-- The login calendar: day 1 to 7, one claim a day. After day 7 it starts over at day 1.
-- Proposal for a missed day: nothing is lost. The calendar waits, and the next claim is the next
-- day of it (a gentler rule than a streak that starts over; the owner may prefer that).
RewardsConfig.DAILY = {
	{ gems = 300 },
	{ eggs = 2 },
	{ gems = 500, medium = 3 },
	{ emblemTokens = 3 },
	{ gems = 800, ore = 100 },
	{ eggs = 3, large = 1 },
	{ gems = 1500, eggs = 5 },
} :: { Reward }

-- The daily quests: QUESTS_PER_DAY of them each day, the first always clearing waves and the rest
-- picked from the pool by the day (the same for every player that day).
RewardsConfig.QUESTS_PER_DAY = 5
RewardsConfig.QUEST_POOL = {
	{ id = "waves", stat = "waves", goal = 30, text = "CLEAR 30 WAVES", reward = { gems = 200 } },
	{ id = "enemies", stat = "enemies", goal = 150, text = "DEFEAT 150 ENEMIES", reward = { gems = 200 } },
	{ id = "bossWaves", stat = "bossWaves", goal = 5, text = "BEAT 5 BOSS WAVES", reward = { gems = 100, eggs = 1 } },
	{ id = "summons", stat = "summons", goal = 10, text = "SUMMON 10 HEROES", reward = { gems = 300 } },
	{ id = "hatches", stat = "hatches", goal = 3, text = "HATCH 3 EGGS", reward = { gems = 150, small = 3 } },
	{ id = "storyWins", stat = "storyWins", goal = 3, text = "WIN 3 STORY STAGES", reward = { gems = 250, ore = 50 } },
	{ id = "powerUps", stat = "powerUps", goal = 2, text = "POWER UP GEAR 2 TIMES", reward = { emblemTokens = 2 } },
	{ id = "emblemRolls", stat = "emblemRolls", goal = 3, text = "ROLL 3 EMBLEMS", reward = { gems = 150 } },
	{ id = "reforges", stat = "reforges", goal = 3, text = "REFORGE GEAR 3 TIMES", reward = { ore = 100 } },
} :: { Quest }
-- Paid once a day, when every quest of the day is claimed.
RewardsConfig.QUEST_BONUS = { gems = 500, eggs = 1 } :: Reward

-- The achievements, in the order the menu lists them (by category).
RewardsConfig.CATEGORIES = {
	"WAVES",
	"PLAYER",
	"SUMMONING",
	"HEROES",
	"PETS",
	"STORY",
	"GEAR",
	"EMBLEMS",
	"BOSS RUSH",
} :: { string }

local function achievement(category: string, id: string, measure: string, goal: number, text: string, reward: Reward)
	return { id = id, category = category, measure = measure, goal = goal, text = text, reward = reward }
end

RewardsConfig.ACHIEVEMENTS = {
	achievement("WAVES", "wave10", "bestWave", 10, "REACH WAVE 10", { gems = 300 }),
	achievement("WAVES", "wave25", "bestWave", 25, "REACH WAVE 25", { gems = 600 }),
	achievement("WAVES", "wave50", "bestWave", 50, "REACH WAVE 50", { gems = 1000, eggs = 2 }),
	achievement("WAVES", "wave100", "bestWave", 100, "REACH WAVE 100", { gems = 2000, eggs = 5 }),
	achievement("WAVES", "wave200", "bestWave", 200, "REACH WAVE 200", { gems = 4000, eggs = 10 }),
	achievement("WAVES", "bossWaves100", "bossWaves", 100, "BEAT 100 BOSS WAVES", { gems = 1500, large = 1 }),
	achievement("WAVES", "enemies5000", "enemies", 5000, "DEFEAT 5,000 ENEMIES", { gems = 2000, eggs = 3 }),
	achievement("PLAYER", "level10", "level", 10, "REACH PLAYER LEVEL 10", { gems = 300 }),
	achievement("PLAYER", "level25", "level", 25, "REACH PLAYER LEVEL 25", { gems = 800 }),
	achievement("PLAYER", "level50", "level", 50, "REACH PLAYER LEVEL 50", { gems = 2000, emblemTokens = 3 }),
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
	achievement("HEROES", "bond", "maxBonds", 1, "MAX A HERO'S BOND", { gems = 1500 }),
	achievement("PETS", "hatch10", "hatches", 10, "HATCH 10 EGGS", { gems = 300 }),
	achievement("PETS", "hatch100", "hatches", 100, "HATCH 100 EGGS", { gems = 1500, eggs = 3 }),
	achievement("PETS", "hatch500", "hatches", 500, "HATCH 500 EGGS", { gems = 4000, eggs = 10 }),
	achievement("STORY", "stars10", "stars", 10, "EARN 10 STORY STARS", { gems = 300 }),
	achievement("STORY", "stars50", "stars", 50, "EARN 50 STORY STARS", { gems = 1000, ore = 200 }),
	achievement("STORY", "stars150", "stars", 150, "EARN 150 STORY STARS", { gems = 3000, ore = 500 }),
	achievement("GEAR", "powerUp25", "powerUps", 25, "POWER UP GEAR 25 TIMES", { gems = 800 }),
	achievement("GEAR", "reforge25", "reforges", 25, "REFORGE GEAR 25 TIMES", { gems = 800, ore = 200 }),
	achievement("GEAR", "craft10", "crafts", 10, "CRAFT 10 PIECES", { gems = 1000 }),
	achievement("EMBLEMS", "emblem25", "emblemRolls", 25, "ROLL 25 EMBLEMS", { gems = 800 }),
	achievement("EMBLEMS", "emblem100", "emblemRolls", 100, "ROLL 100 EMBLEMS", { gems = 2500, emblemTokens = 5 }),
	achievement("BOSS RUSH", "rush3", "rushBest", 3, "BEAT 3 BOSSES IN ONE RUN", { gems = 600 }),
	achievement("BOSS RUSH", "rush10", "rushBest", 10, "BEAT ALL 10 IN ONE RUN", { gems = 3000, eggs = 5 }),
	achievement("BOSS RUSH", "rushBosses50", "rushBosses", 50, "BEAT 50 BOSS RUSH BOSSES", { gems = 2000 }),
} :: { Achievement }

-- Quests and achievements by id.
RewardsConfig.questById = {} :: { [string]: Quest }
for _, quest in RewardsConfig.QUEST_POOL do
	RewardsConfig.questById[quest.id] = quest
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

-- The quest ids of `day`: the waves quest, then QUESTS_PER_DAY - 1 others from the pool, picked by
-- the day so every player has the same ones.
function RewardsConfig.questsForDay(day: number): { string }
	local first = RewardsConfig.QUEST_POOL[1]
	local rest: { string } = {}
	for index = 2, #RewardsConfig.QUEST_POOL do
		table.insert(rest, RewardsConfig.QUEST_POOL[index].id)
	end
	local random = Random.new(day)
	for index = #rest, 2, -1 do
		local other = random:NextInteger(1, index)
		rest[index], rest[other] = rest[other], rest[index]
	end
	local ids = { first.id }
	for index = 1, math.min(RewardsConfig.QUESTS_PER_DAY - 1, #rest) do
		table.insert(ids, rest[index])
	end
	return ids
end

return RewardsConfig
