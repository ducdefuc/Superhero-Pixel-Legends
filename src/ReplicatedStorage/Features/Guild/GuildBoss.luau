--!strict
-- The guild bosses (docs/GUILDS.md): whose week it is and the plan of a fight. Four of the boss fights' bosses
-- (docs/BOSS_FIGHTS.md) take turns, one a week (owner, 2026-12-30). They're fought as the World Bosses are: one HP
-- shared by everyone, the boss's damage ramping up until the team falls or the time is up. Only who the boss is
-- changes with the week: the level and the HP left are the guild's and go on (GuildRules).
-- Their names, texts and numbers are in BossFights, their stages in StagedBosses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local BossScaling = require(ReplicatedStorage.Features.Battle.BossScaling)
local WorldBossRules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local GuildConfig = require(script.Parent.GuildConfig)
local GuildRules = require(script.Parent.GuildRules)

export type Boss = BossFights.Boss

local GuildBoss = {
	-- In the order they come.
	BOSSES = {} :: { Boss },
	byId = {} :: { [string]: Boss },
}

for _, id in GuildConfig.BOSSES do
	local boss = assert(BossFights.byId[id], `No boss fight "{id}"`)
	table.insert(GuildBoss.BOSSES, boss)
	GuildBoss.byId[id] = boss
end

function GuildBoss.is(id: string?): boolean
	return id ~= nil and GuildBoss.byId[id] ~= nil
end

-- The boss `ahead` weeks from now (0: this week's), and when that week ends. Season 1 starts with the first of them,
-- Mondays 00:00 UTC bring the next, and they take turns from one season to the other.
function GuildBoss.at(now: number, ahead: number?): (Boss, number)
	local first = GuildConfig.SEASON_ONE
	local from = if first and now >= first then first else GuildConfig.FIRST_MONDAY
	local week = math.max(math.floor((now - from) / GuildConfig.WEEK), 0) + (ahead or 0)
	return GuildBoss.BOSSES[week % #GuildBoss.BOSSES + 1], from + (week + 1) * GuildConfig.WEEK
end

-- Who comes `ahead` weeks from now (0: this week), when their week starts, and whether they come at all: the last season
-- can end before. Before season 1 (`live` false) that's its first weeks, without a start while it has no date. After the
-- last season it's who was here `ahead` weeks before its end (0: its last week).
function GuildBoss.coming(now: number, live: boolean, ahead: number): (Boss, number?, boolean)
	local clock = GuildRules.clock(now)
	if clock.over then
		local boss, ends = GuildBoss.at(clock.endsAt - 1, -ahead)
		return boss, ends - GuildConfig.WEEK, true
	elseif live then
		local boss, ends = GuildBoss.at(now, ahead)
		local starts = ends - GuildConfig.WEEK
		return boss, starts, clock.season < #GuildConfig.SEASONS or starts < clock.endsAt
	end
	local first = GuildConfig.SEASON_ONE
	return GuildBoss.BOSSES[ahead % #GuildBoss.BOSSES + 1],
		if first then first + ahead * GuildConfig.WEEK else nil,
		true
end

-- The fight for a team of `power` against boss `id` at `level` with `hp` left. `times`: what the guild's BOSS BREAKER
-- multiplies the damage to it by.
function GuildBoss.plan(id: string, power: number, level: number, hp: number, times: number): BattleTypes.StagePlan
	local _, attack = BossScaling.forPower(math.max(power, 1), 1, GuildConfig.BOSS_ATTACK)
	local maxHp = GuildRules.bossHp(level)
	return {
		key = "GuildBoss",
		worldBoss = id,
		difficulty = "Guild",
		rounds = { { id } },
		hpScale = 1,
		attackScale = attack,
		worldMaxHp = maxHp,
		worldHp = math.clamp(hp, 1, maxHp),
		teamDps = WorldBossRules.teamDps(power),
		guildLevel = level,
		guildTimes = times,
	}
end

return GuildBoss
