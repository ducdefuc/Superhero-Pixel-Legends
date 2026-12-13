--!strict
-- MORE > REWARDS worked out on plain save data (no Roblox instances): the login calendar, the daily
-- quests, the achievements and the codes, and paying their rewards. Every claim is checked and paid
-- here on the server; the client only asks. The lists and numbers are in RewardsConfig, the codes in
-- RewardCodes. Other services count what the player does with RewardsProgress.track.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RewardCodes = require(script.Parent.RewardCodes)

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
		stats = {},
		achievements = {},
		codes = {},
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
	local progress: { [string]: number } = {}
	if typeof(loose.questProgress) == "table" then
		for id, value in loose.questProgress do
			if typeof(id) == "string" and RewardsConfig.questById[id] then
				progress[id] = wholeNumber(value, 0)
			end
		end
	end
	data.rewards = {
		dailyNext = wholeNumber(loose.dailyNext, 1, #RewardsConfig.DAILY),
		dailyLast = wholeNumber(loose.dailyLast, 0),
		questDay = wholeNumber(loose.questDay, 0),
		questProgress = progress,
		questClaimed = stringList(loose.questClaimed, function(id)
			return RewardsConfig.questById[id] ~= nil
		end),
		questBonus = loose.questBonus == true,
		stats = stats,
		achievements = stringList(loose.achievements, function(id)
			return RewardsConfig.achievementById[id] ~= nil
		end),
		codes = stringList(loose.codes, function(code)
			return #code <= RewardsProgress.CODE_LENGTH
		end),
	}
end

-- Starts today's quests over if the save's are for another day.
function RewardsProgress.refresh(data: SaveData, now: number)
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	if rewards.questDay ~= today then
		rewards.questDay = today
		rewards.questProgress = {}
		rewards.questClaimed = {}
		rewards.questBonus = false
	end
end

-- Counts `amount` of `stat` (one of RewardsConfig.STATS): the lifetime counter, and today's quests
-- that count it.
function RewardsProgress.track(data: SaveData, stat: string, amount: number, now: number?)
	if amount <= 0 or amount ~= amount or not table.find(RewardsConfig.STATS, stat) then
		return
	end
	local rewards = data.rewards
	rewards.stats[stat] = (rewards.stats[stat] or 0) + amount
	RewardsProgress.refresh(data, now or os.time())
	for _, id in RewardsConfig.questsForDay(rewards.questDay) do
		local quest = RewardsConfig.questById[id]
		if quest and quest.stat == stat then
			rewards.questProgress[id] = math.min((rewards.questProgress[id] or 0) + amount, quest.goal)
		end
	end
end

-- Pays `reward` into the save.
function RewardsProgress.grant(data: SaveData, reward: Reward)
	data.gems += reward.gems or 0
	data.eggs += reward.eggs or 0
	data.scrolls.small += reward.small or 0
	data.scrolls.medium += reward.medium or 0
	data.scrolls.large += reward.large or 0
	data.emblemTokens += reward.emblemTokens or 0
	data.ore += reward.ore or 0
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

-- A measure of the save (RewardsConfig.MEASURES or a STATS counter), for an achievement.
function RewardsProgress.measure(data: SaveData, measure: string): number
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
		local stars = 0
		for _, stages in data.story do
			for _, value in stages do
				stars += value
			end
		end
		return stars
	elseif measure == "rushBest" then
		return data.bossRush.best
	end
	return data.rewards.stats[measure] or 0
end

-- LOGIN CALENDAR > CLAIM: pays today's day, if it wasn't claimed today. Returns what it paid, or nil
-- and why not.
function RewardsProgress.claimDaily(data: SaveData, now: number): (Reward?, string)
	local rewards = data.rewards
	local today = RewardsConfig.dayOf(now)
	if rewards.dailyLast >= today then
		return nil, "ALREADY CLAIMED TODAY - COME BACK TOMORROW!"
	end
	local reward = RewardsConfig.DAILY[rewards.dailyNext]
	RewardsProgress.grant(data, reward)
	rewards.dailyLast = today
	rewards.dailyNext = rewards.dailyNext % #RewardsConfig.DAILY + 1
	rewards.stats.dailyClaims = (rewards.stats.dailyClaims or 0) + 1
	return reward, ""
end

local function questDone(data: SaveData, id: string): boolean
	local quest = RewardsConfig.questById[id]
	return quest ~= nil and (data.rewards.questProgress[id] or 0) >= quest.goal
end

-- Claims one of today's finished quests (or, for nil, every finished one, and the all-done bonus
-- once every quest is claimed). Returns what it paid, or nil and why not.
function RewardsProgress.claimQuests(data: SaveData, id: string?, now: number): (Reward?, string)
	RewardsProgress.refresh(data, now)
	local rewards = data.rewards
	local today = RewardsConfig.questsForDay(rewards.questDay)
	local total: Reward = {}
	for _, questId in today do
		if
			(id == nil or id == questId)
			and questDone(data, questId)
			and not table.find(rewards.questClaimed, questId)
		then
			local reward = RewardsConfig.questById[questId].reward
			RewardsProgress.grant(data, reward)
			addTo(total, reward)
			table.insert(rewards.questClaimed, questId)
		end
	end
	if not rewards.questBonus and #rewards.questClaimed >= #today then
		rewards.questBonus = true
		RewardsProgress.grant(data, RewardsConfig.QUEST_BONUS)
		addTo(total, RewardsConfig.QUEST_BONUS)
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
	elseif table.find(data.rewards.codes, code) then
		return nil, "YOU ALREADY USED THAT CODE"
	end
	table.insert(data.rewards.codes, code)
	RewardsProgress.grant(data, entry.reward)
	return entry.reward, ""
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
	local quests = {}
	for _, id in RewardsConfig.questsForDay(rewards.questDay) do
		local claimed = table.find(rewards.questClaimed, id) ~= nil
		table.insert(quests, { id = id, progress = rewards.questProgress[id] or 0, claimed = claimed })
		if not claimed and questDone(data, id) then
			claimable += 1
		end
	end
	local achievements: { [string]: number } = {}
	for _, entry in RewardsConfig.ACHIEVEMENTS do
		local progress = math.min(RewardsProgress.measure(data, entry.measure), entry.goal)
		achievements[entry.id] = progress
		if progress >= entry.goal and not table.find(rewards.achievements, entry.id) then
			claimable += 1
		end
	end
	return {
		day = today,
		dailyNext = rewards.dailyNext,
		dailyClaimed = dailyClaimed,
		quests = quests,
		questBonus = rewards.questBonus,
		achievements = achievements,
		achievementsClaimed = table.clone(rewards.achievements),
		claimable = claimable,
	}
end

return RewardsProgress
