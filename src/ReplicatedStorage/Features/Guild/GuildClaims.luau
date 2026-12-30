--!strict
-- What a player can claim in their guild (docs/GUILDS.md), worked out from their part of the save (or the client's copy
-- of it) and the guild. The server checks claims with this and the screens show the same.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local GuildConfig = require(script.Parent.GuildConfig)
local GuildPatrols = require(script.Parent.GuildPatrols)
local GuildRules = require(script.Parent.GuildRules)

type Part = PlayerDataTypes.GuildSave
type Prize = GuildConfig.Prize

-- What's needed of a guild: its record or a member's view of it.
export type Shared = {
	xp: number,
	week: number,
	weekSize: number,
	weekly: { [string]: number },
	boss: { season: number, level: number },
}

export type State = { done: number, goal: number, claimed: boolean, ready: boolean }
export type WeeklyState = { done: number, goal: number, mine: number, part: number, claimed: boolean, ready: boolean }

local GuildClaims = {}

local TIERS = #GuildConfig.FREE
-- The VALOR the whole pass takes.
local FULL = GuildConfig.TIER_VALOR * (TIERS - 1) + GuildConfig.LAST_VALOR

GuildClaims.TIERS = TIERS
GuildClaims.FULL_VALOR = FULL

-- The boss fights left on this day, and how many a day has. The player's tickets (part.tickets) come on top.
function GuildClaims.fights(part: Part, perks: { [string]: number }, day: number): (number, number)
	local all = GuildRules.fights(perks)
	return math.max(all - (if part.day == day then part.fights else 0), 0), all
end

-- The day's missions. `live`: whether the guild boss is open for this player.
function GuildClaims.dailies(live: boolean): { GuildConfig.Daily }
	local list: { GuildConfig.Daily } = {}
	for _, daily in GuildConfig.DAILY do
		if live or daily.stat ~= "guildFights" then
			table.insert(list, daily)
		end
	end
	return list
end

function GuildClaims.daily(part: Part, daily: GuildConfig.Daily, day: number): State
	local today = part.day == day
	local done = if today then math.min(part.counts[daily.stat] or 0, daily.goal) else 0
	local claimed = today and part.claimed[daily.id] == true
	return { done = done, goal = daily.goal, claimed = claimed, ready = not claimed and done >= daily.goal }
end

function GuildClaims.weekly(part: Part, guild: Shared, weekly: GuildConfig.Weekly, week: number): WeeklyState
	local goal, need = GuildRules.weeklyGoal(weekly, guild.weekSize), GuildRules.weeklyPart(weekly)
	local mine = if part.week == week then part.weekCounts[weekly.stat] or 0 else 0
	-- What of theirs the guild hasn't been told yet counts already.
	local unsent = if part.unsent.week == week then part.unsent.counts[weekly.stat] or 0 else 0
	local done = (if guild.week == week then guild.weekly[weekly.stat] or 0 else 0) + unsent
	local claimed = part.week == week and part.weekClaimed[weekly.id] == true
	return {
		done = math.min(done, goal),
		goal = goal,
		mine = math.min(mine, need),
		part = need,
		claimed = claimed,
		ready = not claimed and done >= goal and mine >= need,
	}
end

-- A guild level's reward: only once the player gave the guild MILESTONE_VALOR themselves.
function GuildClaims.milestone(part: Part, guild: Shared, level: number): State
	local reached = (GuildRules.level(guild.xp))
	local claimed = part.milestones[tostring(level)] == true
	return {
		done = math.min(reached, level),
		goal = level,
		claimed = claimed,
		ready = not claimed and reached >= level and part.given >= GuildConfig.MILESTONE_VALOR,
	}
end

-- Crates waiting: one for each level the boss lost this season since the player came, once they've hit it themselves.
function GuildClaims.crates(part: Part, guild: Shared): number
	if part.season ~= guild.boss.season or part.dealt <= 0 then
		return 0
	end
	return math.max(guild.boss.level - 1 - part.crates, 0)
end

-- The pass ---------------------------------------------------------------------------------------------------------

-- Tiers reached, the VALOR into the next one, and what that one takes (past the last: the next EXTRA).
function GuildClaims.tier(valor: number): (number, number, number)
	local step = GuildConfig.TIER_VALOR
	if valor >= FULL then
		return TIERS, (valor - FULL) % step, step
	end
	local reached = math.min(valor // step, TIERS - 1)
	return reached, valor - reached * step, if reached == TIERS - 1 then GuildConfig.LAST_VALOR else step
end

-- What ELITE adds on the pass to `valor` earned.
function GuildClaims.bonus(part: Part, valor: number): number
	return if part.elite then valor * GuildConfig.ELITE_VALOR // 100 else 0
end

function GuildClaims.tierPrize(row: "free" | "paid", tier: number, season: number): Prize
	local prize = table.clone((if row == "free" then GuildConfig.FREE else GuildConfig.ELITE)[tier])
	if tier == TIERS then
		local special = GuildRules.season(season)
		if row == "free" then
			prize.hero = special.hero
		else
			prize.skin = special.skin
		end
	end
	return prize
end

-- Everything a row gives from tier `from` to `to` together.
function GuildClaims.rowSum(row: "free" | "paid", from: number, to: number, season: number): Prize
	local sum: { [string]: any } = {}
	for tier = from, to do
		for field, value in GuildClaims.tierPrize(row, tier, season) :: any do
			sum[field] = if typeof(value) == "number" then (sum[field] or 0) + value else value
		end
	end
	return sum :: any
end

function GuildClaims.tierReady(part: Part, row: "free" | "paid", tier: number): boolean
	return tier <= (GuildClaims.tier(part.valor))
		and (row == "free" or part.elite)
		and part[row][tostring(tier)] ~= true
end

-- Rewards past the last tier not claimed yet.
function GuildClaims.extras(part: Part): number
	return math.max((part.valor - FULL) // GuildConfig.TIER_VALOR - part.extras, 0)
end

-- How many rewards wait on the pass.
function GuildClaims.passWaiting(part: Part): number
	local count = GuildClaims.extras(part)
	for tier = 1, (GuildClaims.tier(part.valor)) do
		count += if GuildClaims.tierReady(part, "free", tier) then 1 else 0
		count += if GuildClaims.tierReady(part, "paid", tier) then 1 else 0
	end
	return count
end

-- The player's fights for guild `id` in the week's race.
function GuildClaims.raceFights(part: Part, id: string, week: number): number
	for _, race in part.races do
		if race.week == week then
			return race.fights[id] or 0
		end
	end
	return 0
end

-- What's left of a shop item for this player.
function GuildClaims.left(part: Part, item: GuildConfig.Item, clock: GuildRules.Clock): number
	local count = if item.weekly
		then (if part.week == clock.week then part.stock[item.id] or 0 else 0)
		else (if part.season == clock.season then part.bought[item.id] or 0 else 0)
	return math.max(item.limit - count, 0)
end

-- What waits in each room, for the red dots.
export type Waiting = { signal: boolean, missions: number, patrols: number, boss: number, pass: number, any: boolean }

function GuildClaims.waiting(part: Part, guild: Shared?, live: boolean, now: number): Waiting
	local waiting: Waiting = { signal = false, missions = 0, patrols = 0, boss = 0, pass = 0, any = false }
	if part.id == "" then
		waiting.any = #part.invites > 0
		return waiting
	end
	local clock = GuildRules.clock(now)
	waiting.signal = not (part.day == clock.day and (part.counts.signal or 0) > 0)
	for _, daily in GuildClaims.dailies(live) do
		waiting.missions += if GuildClaims.daily(part, daily, clock.day).ready then 1 else 0
	end
	if guild then
		for _, weekly in GuildConfig.WEEKLY do
			waiting.missions += if GuildClaims.weekly(part, guild, weekly, clock.week).ready then 1 else 0
		end
		for _, milestone in GuildConfig.MILESTONES do
			waiting.missions += if GuildClaims.milestone(part, guild, milestone.level).ready then 1 else 0
		end
		waiting.boss = if live or clock.over then GuildClaims.crates(part, guild) else 0
	end
	-- A race's prize.
	waiting.boss += #part.won
	waiting.pass = if (live or clock.over) and part.season == clock.season then GuildClaims.passWaiting(part) else 0
	waiting.patrols = GuildPatrols.waiting(part.patrols, now)
	waiting.any = waiting.signal or waiting.missions + waiting.patrols + waiting.boss + waiting.pass > 0
	return waiting
end

return GuildClaims
