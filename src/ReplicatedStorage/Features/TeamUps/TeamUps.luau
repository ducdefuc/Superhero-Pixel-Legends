--!strict
-- What the team-ups give (TeamUpDefinitions, docs/TEAM_UPS.md), for the server's battle and the menus
-- alike: which ones a team has, the stat each hero gets, the passive block that brings the status
-- effect (Server/Battle/PassiveRunner runs it), and the words the menus show.
--
-- The stat adds to the hero's gear, emblem, Bond and pet (HeroStats.sheet), so it counts in the
-- STATS panel, under the same caps, and in the team's power. It lasts the whole battle, also when the
-- partner falls. The status effect comes from the heroes still standing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local TeamUpDefinitions = require(script.Parent.TeamUpDefinitions)

type TeamUp = TeamUpDefinitions.TeamUp

local TeamUps = {
	-- The stat's size (owner, 2026-12-22: "20-30% of a stat that fits, bigger for rarer pairs"). It
	-- climbs evenly with the two heroes' ranks added up, from two Rares to a Mythic with a Secret, and
	-- stays at MOST for the pairs above that (a Divine with a Mythic or a Secret).
	LEAST = 0.2,
	MOST = 0.3,
	LEAST_RANK = 2,
	MOST_RANK = 9,
	RANKS = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Divine = 6 } :: { [string]: number },
}

-- Each hero's team-up, by hero id.
local byHero: { [string]: TeamUp } = {}
for _, teamUp in TeamUpDefinitions do
	for _, heroId in teamUp.heroes do
		byHero[heroId] = teamUp
	end
end

-- The hero's team-up, on the team or not. Nil for a hero without one.
function TeamUps.of(heroId: string): TeamUp?
	return byHero[heroId]
end

-- Who the hero teams up with.
function TeamUps.partner(heroId: string): string?
	local teamUp = byHero[heroId]
	if teamUp == nil then
		return nil
	end
	return if teamUp.heroes[1] == heroId then teamUp.heroes[2] else teamUp.heroes[1]
end

-- The hero's team-up if both its heroes are on `team` (hero ids; open places don't matter).
function TeamUps.activeFor(team: { string }, heroId: string): TeamUp?
	local partner = TeamUps.partner(heroId)
	if partner and table.find(team, heroId) and table.find(team, partner) then
		return byHero[heroId]
	end
	return nil
end

-- Every team-up `team` has, in the order of its places.
function TeamUps.active(team: { string }): { TeamUp }
	local list: { TeamUp } = {}
	for _, heroId in team do
		local teamUp = TeamUps.activeFor(team, heroId)
		if teamUp and not table.find(list, teamUp) then
			table.insert(list, teamUp)
		end
	end
	return list
end

-- How much of its stat the team-up gives (0.26 is +26%), in whole percents.
function TeamUps.share(teamUp: TeamUp): number
	local rank = 0
	for _, heroId in teamUp.heroes do
		rank += TeamUps.RANKS[HeroDefinitions[heroId].rarity] or 1
	end
	local along = math.clamp((rank - TeamUps.LEAST_RANK) / (TeamUps.MOST_RANK - TeamUps.LEAST_RANK), 0, 1)
	return math.round((TeamUps.LEAST + (TeamUps.MOST - TeamUps.LEAST) * along) * 100) / 100
end

-- What the hero's team-up adds to its stats on this team, for HeroStats.addBonuses. Nil without one.
function TeamUps.bonus(team: { string }, heroId: string): { [string]: number? }?
	local teamUp = TeamUps.activeFor(team, heroId)
	return if teamUp then { [teamUp.stat :: string] = TeamUps.share(teamUp) } else nil
end

-- The status effect as a passive block, which each of the two heroes runs beside its own passive.
function TeamUps.block(teamUp: TeamUp): Passives.Block
	local status = teamUp.status
	local on = status.on
	return {
		on = if on == "Ultimate" then "OwnUltimate" else on :: any,
		every = status.every,
		-- The screen says the team-up's name when it helps the pair, not on each few attacks.
		loud = on ~= "Attack",
		effects = {
			{
				kind = "Status",
				to = if on == "Attack" then "Target" elseif on == "Ultimate" then "Pair" else "Self",
				effect = status.effect,
				seconds = status.seconds,
				strength = status.strength,
			},
		},
	}
end

-- "+26% ATTACK".
function TeamUps.statText(teamUp: TeamUp): string
	return GearStats.describeStat(teamUp.stat, TeamUps.share(teamUp))
end

local function nth(n: number): string
	return if n == 1 then "" elseif n == 2 then "2nd " elseif n == 3 then "3rd " else `{n}th `
end

-- "Every 3rd attack: Burn (20% of attack a second) for 5s" (each hero counts its own attacks).
function TeamUps.statusText(teamUp: TeamUp): string
	local status = teamUp.status
	local definition = StatusEffects.DEFINITIONS[status.effect]
	local onEnemy = not definition.buff
	local brief = StatusEffects.brief(status.effect, status.strength, onEnemy)
	local what = `{definition.name} ({brief}) for {status.seconds}s`
	if status.on == "Attack" then
		return `Every {nth(status.every or 1)}attack: {what}`
	elseif status.on == "Ultimate" then
		return `When either uses their ultimate, both get {what}`
	end
	return `At the start of each wave, both get {what}`
end

-- The hero's team-up as the menus tell it. Nil for a hero without one.
function TeamUps.describe(heroId: string): string?
	local teamUp = byHero[heroId]
	local partner = TeamUps.partner(heroId)
	if teamUp == nil or partner == nil then
		return nil
	end
	return `With {HeroDefinitions[partner].name} on the team, both get {TeamUps.statText(teamUp)}. {TeamUps.statusText(
		teamUp
	)}.`
end

return TeamUps
