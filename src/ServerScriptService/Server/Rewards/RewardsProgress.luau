--!strict
-- MORE > REWARDS worked out on plain save data (no Roblox instances): the login calendar, the daily
-- and weekly quests, the achievements and the codes, and paying their rewards. Every claim is checked and paid
-- here on the server; the client only asks. The lists and numbers are in RewardsConfig, the codes in
-- RewardCodes. Other services count what the player does with RewardsProgress.track, and every quest done there moves
-- the HERO PASS along (HeroPassRules).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local RaidsDefinitions = require(ReplicatedStorage.Features.Raids.RaidsDefinitions)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local DoomProgress = require(script.Parent.Parent.Events.DoomProgress)
local GuildProgress = require(script.Parent.Parent.Guild.GuildProgress)
local RoutinesProgress = require(script.Parent.Parent.Routines.RoutinesProgress)
local RewardCodes = require(script.Parent.RewardCodes)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type RewardsSave = PlayerDataTypes.RewardsSave
type RewardsView = PlayerDataTypes.RewardsView
type Reward = RewardsConfig.Reward

local RewardsProgress = {}

-- The longest code text read, so a client can't send a huge string.
RewardsProgress.CODE_LENGTH = 32

function RewardsProgress.newSave(): RewardsSave
	return {
		dailyNext = 1,
		dailyLast = 0,
		questDay = 0,
		questProgress = {},
		questClaimed = {},
		questBonus = false,
		weekNumber = 0,
		weekProgress = {},
		weekClaimed = {},
		weekBonus = false,
		stats = {},
		achievements = {},
		codes = {},
		communityShown = false,
		playDay = 0,
		playSeconds = 0,
		playReached = 0,
		playStreak = 1,
		playGems = 0,
	}
end

local function wholeNumber(value: any, low: number, high: number?): number
	if typeof(value) ~= "number" or value ~= value then
		return low
	end
	return math.clamp(math.floor(value), low, high or math.huge)
end

-- A list of strings, each once, that `keep` accepts.
local function stringList(value: any, keep: (string) -> boolean): { string }
	local list: { string } = {}
	if typeof(value) ~= "table" then
		return list
	end
	for _, item in value do
		if typeof(item) == "string" and keep(item) and not table.find(list, item) then
			table.insert(list, item)
		end
	end
	return list
end

-- Fills in and cleans the save's rewards (ProfileStore's Reconcile only fills in the top level).
function RewardsProgress.normalize(data: SaveData)
	local saved = (data :: any).rewards
	local loose = (if typeof(saved) == "table" then saved else {}) :: { [string]: any }
	local stats: { [string]: number } = {}
	if typeof(loose.stats) == "table" then
		for _, stat in RewardsConfig.STATS do
			local value = wholeNumber(loose.stats[stat], 0)
			if value > 0 then
				stats[stat] = value
			end
		end
	end
	-- Quest progress by id, for the quests of `byId` only.
	local function progressOf(list: any, byId: { [string]: RewardsConfig.Quest }): { [string]: number }
		local progress: { [string]: number } = {}
		if typeof(list) == "table" then
			for id, value in list do
				if typeof(id) == "string" and byId[id] then
					progress[id] = wholeNumber(value, 0)
				end
			end
		end
		return progress
	end
	data.rewards = {
		loyaltyHero = if typeof(loose.loyaltyHero) == "string" and loose.loyaltyHero ~= ""
			then loose.loyaltyHero
			else nil,
		dailyNext = wholeNumber(loose.dailyNext, 1, #RewardsConfig.DAILY),
		dailyLast = wholeNumber(loose.dailyLast, 0),
		questDay = wholeNumber(loose.questDay, 0),
		questProgress = progressOf(loose.questProgress, RewardsConfig.questById),
		questClaimed = stringList(loose.questClaimed, function(id)
			return RewardsConfig.questById[id] ~= nil
		end),
		questBonus = loose.questBonus == true,
		weekNumber = wholeNumber(loose.weekNumber, 0),
		weekProgress = progressOf(loose.weekProgress, RewardsConfig.weeklyById),
		weekClaimed = stringList(loose.weekClaimed, function(id)
			return RewardsConfig.weeklyById[id] ~= nil
		end),
		weekBonus = loose.weekBonus == true,
		stats = stats,
		achievements = stringList(loose.achievements, function(id)
			return RewardsConfig.achievementById[id] ~= nil
		end),
		codes = stringList(loose.codes, function(code)
			return #code <= RewardsProgress.CODE_LENGTH
		end),
		communityShown = loose.communityShown == true,
		playDay = wholeNumber(loose.playDay, 0),
		playSeconds = wholeNumber(loose.playSeconds, 0, RewardsConfig.DAY_SECONDS),
		playReached = wholeNumber(loose.playReached, 0),
		playStreak = wholeNumber(loose.playStreak, 1, #RewardsConfig.PLAYTIME_GEMS),
		playGems = wholeNumber(loose.playGems, 0),
	}
end

-- Starts today's quests over if the save's are for another day, and this week's if the save's are
-- for another week.
function RewardsProgress.refresh(data: SaveData, now: number)
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	if rewards.questDay ~= today then
		rewards.questDay = today
		rewards.questProgress = {}
		rewards.questClaimed = {}
		rewards.questBonus = false
	end
	local week = RewardsConfig.weekOf(now)
	if rewards.weekNumber ~= week then
		rewards.weekNumber = week
		rewards.weekProgress = {}
		rewards.weekClaimed = {}
		rewards.weekBonus = false
	end
end

-- Counts `amount` of `stat` for the quests `ids`. Returns the HERO PASS's points for the ones done now: `each`, and `all`
-- on top with the last of them.
local function countQuests(
	ids: { string },
	byId: { [string]: RewardsConfig.Quest },
	progress: { [string]: number },
	stat: string,
	amount: number,
	each: number,
	all: number
): number
	local done, left = 0, 0
	for _, id in ids do
		local quest = byId[id]
		if quest == nil then
			continue
		end
		local before = progress[id] or 0
		if quest.stat == stat and before < quest.goal then
			progress[id] = math.min(before + amount, quest.goal)
			done += if progress[id] >= quest.goal then 1 else 0
		end
		left += if (progress[id] or 0) < quest.goal then 1 else 0
	end
	return done * each + (if done > 0 and left == 0 then all else 0)
end

-- Counts `amount` of `stat` (one of RewardsConfig.STATS): the lifetime counter, and today's and
-- this week's quests that count it, the limited event's too. ROUTINES counts some that aren't in STATS.
function RewardsProgress.track(data: SaveData, stat: string, amount: number, now: number?)
	RoutinesProgress.track(data, stat, amount, now)
	if amount <= 0 or amount ~= amount or not table.find(RewardsConfig.STATS, stat) then
		return
	end
	local rewards = data.rewards
	local time = now or os.time()
	rewards.stats[stat] = (rewards.stats[stat] or 0) + amount
	DoomProgress.track(data, stat, amount, time)
	GuildProgress.track(data, stat, amount, now or ArenaClock.now())
	RewardsProgress.refresh(data, time)
	local daily = countQuests(
		RewardsConfig.questsForDay(rewards.questDay),
		RewardsConfig.questById,
		rewards.questProgress,
		stat,
		amount,
		HeroPassConfig.DAILY,
		HeroPassConfig.DAILY_ALL
	)
	local weekly = countQuests(
		RewardsConfig.questsForWeek(rewards.weekNumber),
		RewardsConfig.weeklyById,
		rewards.weekProgress,
		stat,
		amount,
		HeroPassConfig.WEEKLY,
		HeroPassConfig.WEEKLY_ALL
	)
	HeroPassRules.earn(data.heroPass, daily + weekly)
end

-- Which day of the playtime streak `day` is: the one after the last filled day (after the last of the round, day
-- 1), and one back for each day missed since.
local function streakOn(rewards: RewardsSave, day: number): number
	if day <= rewards.playDay then
		return rewards.playStreak
	end
	local streak, missed = rewards.playStreak, day - rewards.playDay
	if rewards.playReached == rewards.playDay then
		streak = streak % #RewardsConfig.PLAYTIME_GEMS + 1
		missed -= 1
	end
	return math.max(streak - missed, 1)
end

-- Adds `seconds` to the playtime bar's day. Returns whether that reached the goal.
local function addPlaytime(rewards: RewardsSave, seconds: number): boolean
	rewards.playSeconds = math.min(rewards.playSeconds + seconds, RewardsConfig.DAY_SECONDS)
	if rewards.playSeconds < RewardsConfig.PLAYTIME_GOAL or rewards.playReached == rewards.playDay then
		return false
	end
	rewards.playReached = rewards.playDay
	rewards.playGems += RewardsConfig.PLAYTIME_GEMS[rewards.playStreak]
	return true
end

-- The playtime bar: the player was here for the `seconds` up to `now`. Time from before midnight
-- goes to the day before, so a goal reached in its last minute still counts. Returns whether a
-- reward was reached.
function RewardsProgress.played(data: SaveData, seconds: number, now: number): boolean
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	local reached = false
	if rewards.playDay < today then
		local sinceMidnight = now % RewardsConfig.DAY_SECONDS
		if rewards.playDay == today - 1 and seconds > sinceMidnight then
			reached = addPlaytime(rewards, seconds - sinceMidnight)
		end
		rewards.playStreak = streakOn(rewards, today)
		rewards.playDay = today
		rewards.playSeconds = 0
		seconds = math.min(seconds, sinceMidnight)
	end
	return addPlaytime(rewards, seconds) or reached
end

-- Pays `reward` into the save.
function RewardsProgress.grant(data: SaveData, reward: Reward)
	data.gems += reward.gems or 0
	GemFlow.note(data, "Gems", reward.gems or 0, "Rewards")
	data.eggs += reward.eggs or 0
	data.scrolls.small += reward.small or 0
	data.scrolls.medium += reward.medium or 0
	data.scrolls.large += reward.large or 0
	data.emblemTokens += reward.emblemTokens or 0
	data.ore += reward.ore or 0
	data.luckyRecruits += reward.luckyRecruits or 0
	data.mythicTokens += reward.mythicTokens or 0
end

-- Adds `reward` to `total` (for a CLAIM ALL's summary).
local function addTo(total: Reward, reward: Reward)
	local loose = total :: any
	for key, value in reward :: any do
		loose[key] = (loose[key] or 0) + value
	end
end

local function isEmpty(reward: Reward): boolean
	return next(reward :: any) == nil
end

-- Whether `rarity` is `least` or rarer.
local function atLeast(rarity: string, least: string): boolean
	return (table.find(RewardsConfig.RARITY_ORDER, rarity) or 0) >= (table.find(RewardsConfig.RARITY_ORDER, least) or 0)
end

-- The act's playable chapters whose last stage was won on `difficulty`.
local function chaptersCleared(data: SaveData, act: number, difficulty: string): number
	local stars = data.story[difficulty]
	if stars == nil then
		return 0
	end
	local count = 0
	for _, chapter in StoryDefinitions.ACTS[act].chapters do
		if chapter.playable and (stars[StoryDefinitions.key(act, chapter.number, #chapter.stages)] or 0) > 0 then
			count += 1
		end
	end
	return count
end

-- The save's story stars on every difficulty: the act's, or every act's if it's nil.
local function storyStars(data: SaveData, act: number?): number
	local total = 0
	for _, stages in data.story do
		for key, stars in stages do
			if act == nil or StoryDefinitions.numbers(key) == act then
				total += stars
			end
		end
	end
	return total
end

-- A rarity measure (RewardsConfig.RARITY_MEASURES): heroes, gear or pets owned of at least its
-- rarity, or the best grade of such a hero.
local function rarityMeasure(data: SaveData, measure: string, least: string): number
	local count = 0
	if measure == "mythicGrade" then
		for heroId, hero in data.heroes do
			local definition = HeroDefinitions[heroId]
			if definition and atLeast(definition.rarity, least) then
				count = math.max(count, hero.grade)
			end
		end
	elseif string.find(measure, "Heroes$") then
		for heroId in data.heroes do
			local definition = HeroDefinitions[heroId]
			if definition and atLeast(definition.rarity, least) then
				count += 1
			end
		end
	elseif string.find(measure, "Gear$") then
		for _, piece in data.gear do
			local definition = GearDefinitions[piece.gearId]
			if definition and atLeast(definition.rarity, least) then
				count += 1
			end
		end
	elseif string.find(measure, "Pets$") then
		for _, pet in data.pets do
			local definition = PetDefinitions[pet.petId]
			if definition and atLeast(definition.rarity, least) then
				count += 1
			end
		end
	end
	return count
end

-- A measure of the save (RewardsConfig.MEASURES or a STATS counter), for an achievement.
function RewardsProgress.measure(data: SaveData, measure: string): number
	local least = RewardsConfig.RARITY_MEASURES[measure]
	if least then
		return rarityMeasure(data, measure, least)
	end
	local chapters = RewardsConfig.CHAPTER_MEASURES[measure]
	if chapters then
		return chaptersCleared(data, chapters.act, chapters.difficulty)
	end
	local starsOf = RewardsConfig.STAR_MEASURES[measure]
	if starsOf then
		return storyStars(data, starsOf)
	end
	if measure == "bestWave" then
		return data.bestWave
	elseif measure == "level" then
		return data.level
	elseif measure == "heroes" or measure == "bestGrade" or measure == "maxBonds" then
		local count, best, bonds = 0, 0, 0
		for heroId, hero in data.heroes do
			if HeroDefinitions[heroId] then
				count += 1
				best = math.max(best, hero.grade)
				if hero.bondLevel >= BondConfig.MAX_LEVEL then
					bonds += 1
				end
			end
		end
		return if measure == "heroes" then count elseif measure == "bestGrade" then best else bonds
	elseif measure == "stars" then
		return storyStars(data, nil)
	elseif measure == "rushBest" then
		return data.bossRush.best
	elseif measure == "ascended" or measure == "ascendedMythic" then
		local count = 0
		for heroId, hero in data.heroes do
			local definition = HeroDefinitions[heroId]
			if definition and hero.ascended and (measure == "ascended" or atLeast(definition.rarity, "Mythic")) then
				count += 1
			end
		end
		return count
	elseif measure == "raidsWon" then
		return if data.raids then data.raids.won else 0
	elseif measure == "raidBosses" or measure == "raidTop" then
		local floor = if measure == "raidTop" then RewardsConfig.RAID_TOP else 1
		local count = 0
		-- The ladder's bosses only: an event's boss is in the same table (RaidsDefinitions.EVENTS).
		for _, boss in if data.raids then RaidsDefinitions.BOSSES else {} do
			if (data.raids.highest[boss.id] or 0) >= floor then
				count += 1
			end
		end
		return count
	elseif measure == "originBosses" or measure == "originTop" then
		local floor = if measure == "originTop" then RewardsConfig.ORIGIN_TOP else 1
		local count = 0
		for _, best in if data.originBoss then data.originBoss.highest else {} do
			if best >= floor then
				count += 1
			end
		end
		return count
	end
	return data.rewards.stats[measure] or 0
end

-- LOGIN CALENDAR > CLAIM: pays today's day, if it wasn't claimed today. Returns what it paid, or nil
-- and why not. A hero day's hero comes from `giveHero` (Summoning.freeHero): false if every hero of that
-- rarity is at the top grade.
function RewardsProgress.claimDaily(
	data: SaveData,
	now: number,
	giveHero: (rarity: string) -> boolean
): (Reward?, string)
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	if rewards.dailyLast >= today then
		return nil, "ALREADY CLAIMED TODAY - COME BACK TOMORROW!"
	end
	local reward = RewardsConfig.DAILY[rewards.dailyNext]
	if reward.hero and not giveHero(reward.hero) then
		reward = RewardsConfig.DAILY_HEROES_MAXED[reward.hero]
	end
	RewardsProgress.grant(data, reward)
	rewards.dailyLast = today
	rewards.dailyNext = rewards.dailyNext % #RewardsConfig.DAILY + 1
	rewards.stats.dailyClaims = (rewards.stats.dailyClaims or 0) + 1
	return reward, ""
end

-- The playtime streak's CLAIM: pays the gems that wait, doubled for whoever has the 2x Playtime Streak pass by
-- now. Returns what it paid, or nil and why not.
function RewardsProgress.claimPlaytime(data: SaveData): (Reward?, string)
	local rewards = data.rewards
	if rewards.playGems <= 0 then
		return nil, "KEEP PLAYING TO FILL THE BAR FIRST!"
	end
	local reward: Reward = { gems = Passes.playtimeGems(data, rewards.playGems) }
	rewards.playGems = 0
	RewardsProgress.grant(data, reward)
	return reward, ""
end

-- One set of quests (today's or this week's), as the save keeps it.
type QuestSet = {
	ids: { string },
	byId: { [string]: RewardsConfig.Quest },
	progress: { [string]: number },
	claimed: { string },
	bonus: Reward,
}

local function questSets(data: SaveData): { QuestSet }
	local rewards = data.rewards
	return {
		{
			ids = RewardsConfig.questsForDay(rewards.questDay),
			byId = RewardsConfig.questById,
			progress = rewards.questProgress,
			claimed = rewards.questClaimed,
			bonus = RewardsConfig.QUEST_BONUS,
		},
		{
			ids = RewardsConfig.questsForWeek(rewards.weekNumber),
			byId = RewardsConfig.weeklyById,
			progress = rewards.weekProgress,
			claimed = rewards.weekClaimed,
			bonus = RewardsConfig.WEEKLY_BONUS,
		},
	}
end

local function questDone(set: QuestSet, id: string): boolean
	local quest = set.byId[id]
	return quest ~= nil and (set.progress[id] or 0) >= quest.goal
end

-- Claims one of today's or this week's finished quests (or, for nil, every finished one), and a
-- set's all-done bonus once every quest of it is claimed. Returns what it paid, or nil and why not.
function RewardsProgress.claimQuests(data: SaveData, id: string?, now: number): (Reward?, string)
	RewardsProgress.refresh(data, now)
	local rewards = data.rewards
	local total: Reward = {}
	for index, set in questSets(data) do
		for _, questId in set.ids do
			if (id == nil or id == questId) and questDone(set, questId) and not table.find(set.claimed, questId) then
				local reward = set.byId[questId].reward
				RewardsProgress.grant(data, reward)
				addTo(total, reward)
				table.insert(set.claimed, questId)
			end
		end
		local bonusPaid = if index == 1 then rewards.questBonus else rewards.weekBonus
		if not bonusPaid and #set.claimed >= #set.ids then
			if index == 1 then
				rewards.questBonus = true
			else
				rewards.weekBonus = true
			end
			RewardsProgress.grant(data, set.bonus)
			addTo(total, set.bonus)
		end
	end
	if isEmpty(total) then
		return nil, "NOTHING TO CLAIM YET - FINISH A QUEST FIRST!"
	end
	return total, ""
end

-- Claims one reached achievement (or, for nil, every reached one). Returns what it paid, or nil and
-- why not.
function RewardsProgress.claimAchievements(data: SaveData, id: string?): (Reward?, string)
	local rewards = data.rewards
	local total: Reward = {}
	for _, entry in RewardsConfig.ACHIEVEMENTS do
		if
			(id == nil or id == entry.id)
			and not table.find(rewards.achievements, entry.id)
			and RewardsProgress.measure(data, entry.measure) >= entry.goal
		then
			RewardsProgress.grant(data, entry.reward)
			addTo(total, entry.reward)
			table.insert(rewards.achievements, entry.id)
		end
	end
	if isEmpty(total) then
		return nil, "NOTHING TO CLAIM YET!"
	end
	return total, ""
end

-- A code as it's matched: upper case, without spaces.
function RewardsProgress.cleanCode(text: string): string
	return (string.upper(text):gsub("%s", ""))
end

-- CODES > REDEEM: pays a code from RewardCodes, once per player. Returns what it paid, or nil and
-- why not.
function RewardsProgress.redeem(data: SaveData, text: string, now: number): (Reward?, string)
	local code = RewardsProgress.cleanCode(text)
	if code == "" then
		return nil, "TYPE A CODE FIRST!"
	end
	local entry = RewardCodes[code]
	if entry == nil then
		return nil, "THAT CODE DOESN'T EXIST"
	elseif entry.expires and now > entry.expires then
		return nil, "THAT CODE HAS EXPIRED"
	elseif table.find(data.rewards.codes, entry.savedAs or code) then
		return nil, "YOU ALREADY USED THAT CODE"
	elseif entry.minLevel and data.level < entry.minLevel then
		return nil, `REACH LEVEL {entry.minLevel} TO USE THAT CODE`
	end
	table.insert(data.rewards.codes, entry.savedAs or code)
	RewardsProgress.grant(data, entry.reward)
	return entry.reward, ""
end

-- The community window was shown: it doesn't come again. Only someone it was for can say so.
function RewardsProgress.communityShown(data: SaveData)
	if data.doom.introSeen then
		data.rewards.communityShown = true
	end
end

-- What the menu is told (PlayerView.rewards). Starts today's quests over first if the day changed.
function RewardsProgress.view(data: SaveData, now: number): RewardsView
	RewardsProgress.refresh(data, now)
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	local claimable = 0
	local dailyClaimed = rewards.dailyLast >= today
	if not dailyClaimed then
		claimable += 1
	end
	local lists = {}
	for index, set in questSets(data) do
		local list = {}
		for _, id in set.ids do
			local claimed = table.find(set.claimed, id) ~= nil
			table.insert(list, { id = id, progress = set.progress[id] or 0, claimed = claimed })
			if not claimed and questDone(set, id) then
				claimable += 1
			end
		end
		lists[index] = list
	end
	local achievements: { [string]: number } = {}
	for _, entry in RewardsConfig.ACHIEVEMENTS do
		local progress = math.min(RewardsProgress.measure(data, entry.measure), entry.goal)
		achievements[entry.id] = progress
		if progress >= entry.goal and not table.find(rewards.achievements, entry.id) then
			claimable += 1
		end
	end
	-- The CODES page's buttons: the codes that haven't expired, A to Z. The community server's isn't one of them:
	-- only what it pays is told, until it's used.
	local codes: { { code: string, used: boolean } } = {}
	local codesWaiting = false
	local communityGems: number? = nil
	for code, entry in RewardCodes do
		if entry.expires == nil or now <= entry.expires then
			local used = table.find(rewards.codes, entry.savedAs or code) ~= nil
			if not entry.community then
				table.insert(codes, { code = code, used = used })
				if not used and data.level >= (entry.minLevel or 0) then
					codesWaiting = true
				end
			elseif not used then
				communityGems = entry.reward.gems
			end
		end
	end
	table.sort(codes, function(a, b)
		return a.code < b.code
	end)
	return {
		day = today,
		loyaltyHero = rewards.loyaltyHero,
		dailyNext = rewards.dailyNext,
		dailyClaimed = dailyClaimed,
		quests = lists[1],
		questBonus = rewards.questBonus,
		week = rewards.weekNumber,
		weekly = lists[2],
		weekBonus = rewards.weekBonus,
		achievements = achievements,
		achievementsClaimed = table.clone(rewards.achievements),
		claimable = claimable,
		codes = codes,
		codesWaiting = codesWaiting,
		communityGems = communityGems,
		communityInvite = data.doom.introSeen and not rewards.communityShown,
		playSeconds = if rewards.playDay == today then rewards.playSeconds else 0,
		playReached = rewards.playReached == today,
		playStreak = streakOn(rewards, today),
		playGems = rewards.playGems,
	}
end

return RewardsProgress
