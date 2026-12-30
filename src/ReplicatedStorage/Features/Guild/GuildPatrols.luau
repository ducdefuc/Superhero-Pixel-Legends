--!strict
-- CITY PATROL (docs/GUILDS.md): the week's trouble spots, what each asks for, what a patrol brings home and which heroes
-- can go. Pure functions on a save's guild part or the client's copy of it; the server checks with them and the
-- screens show the same.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local GuildConfig = require(script.Parent.GuildConfig)

type HeroSave = PlayerDataTypes.HeroSave
type Patrol = PlayerDataTypes.GuildPatrol
type Part = PlayerDataTypes.GuildSave
type Prize = GuildConfig.Prize

-- What a place asks for: `count` heroes of a class or an origin, or every hero at `count` level or more.
export type Want = { kind: "Role" | "Origin" | "Level", name: string, count: number }
export type Offer = { place: string, tier: number, wants: { Want } }

-- The save or the client's view of it.
export type Roster = {
	heroes: { [string]: HeroSave },
	guild: Part,
}

local ROLES = { "Tank", "Fighter", "Range", "Support" }
local RARITIES = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }

local GuildPatrols = {}

function GuildPatrols.place(id: unknown): GuildConfig.Place?
	for _, place in GuildConfig.PLACES do
		if place.id == id then
			return place
		end
	end
	return nil
end

-- A week's trouble spots by place, the same for everyone: one of each length. `board`: how often the player sent for new
-- places that week.
function GuildPatrols.offers(week: number, board: number): { [string]: Offer }
	local random = Random.new(week * 100 + board)
	local ids: { string } = {}
	for _, place in GuildConfig.PLACES do
		table.insert(ids, place.id)
	end
	random:Shuffle(ids)
	local offers: { [string]: Offer } = {}
	for tier, patrol in GuildConfig.PATROLS do
		local wants: { Want } = {}
		for _, want in patrol.wants do
			local names = if want.kind == "Role" then ROLES elseif want.kind == "Origin" then Origins.RING else { "" }
			table.insert(wants, { kind = want.kind, name = names[random:NextInteger(1, #names)], count = want.count })
		end
		offers[ids[tier]] = { place = ids[tier], tier = tier, wants = wants }
	end
	return offers
end

-- Which of the week's boards a player is on, and how many refreshes they have left.
function GuildPatrols.board(part: Part, week: number): (number, number)
	local board = if part.week == week then part.boards else 0
	return board, math.max(GuildConfig.PATROL_REFRESHES - board, 0)
end

-- Whether a patrol of this length is only for VIPs, and whether a player is one.
function GuildPatrols.forVips(tier: number): boolean
	return GuildConfig.PATROLS[tier].vip == true
end

function GuildPatrols.isVip(owner: Passes.Owner?): boolean
	return Passes.has(owner, "VIP")
end

-- Wants and loot ---------------------------------------------------------------------------------------------------

local function fits(want: Want, heroId: string, hero: HeroSave?): boolean
	local definition = HeroDefinitions[heroId]
	if definition == nil or hero == nil then
		return false
	elseif want.kind == "Role" then
		return definition.role == want.name
	elseif want.kind == "Origin" then
		return definition.origin == want.name
	end
	return hero.level >= want.count
end

-- Whether `crew` has what `want` asks for. A level is asked of a whole crew of `size`.
function GuildPatrols.met(want: Want, crew: { string }, size: number, heroes: { [string]: HeroSave }): boolean
	local count = 0
	for _, heroId in crew do
		count += if fits(want, heroId, heroes[heroId]) then 1 else 0
	end
	return count >= (if want.kind == "Level" then size else want.count)
end

-- Whether a hero is one of those a place asks for by class or origin.
function GuildPatrols.wanted(offer: Offer, heroId: string, hero: HeroSave?): boolean
	for _, want in offer.wants do
		if want.kind ~= "Level" and fits(want, heroId, hero) then
			return true
		end
	end
	return false
end

-- The part of the loot a crew brings home, in percent.
function GuildPatrols.share(offer: Offer, crew: { string }, heroes: { [string]: HeroSave }): number
	local share = GuildConfig.PATROL_SHARE
	for _, want in offer.wants do
		if GuildPatrols.met(want, crew, GuildConfig.PATROLS[offer.tier].heroes, heroes) then
			share += GuildConfig.PATROL_WANT
		end
	end
	return math.min(share, 100)
end

-- What a patrol brings home. The share counts for the goods; hero XP (for each hero) and VALOR are always whole.
function GuildPatrols.prize(placeId: string, tier: number, share: number): Prize
	local patrol, place = GuildConfig.PATROLS[tier], GuildPatrols.place(placeId)
	local prize = { tokens = patrol.tokens, gems = patrol.gems } :: { [string]: number }
	if place then
		prize[place.goods] = (prize[place.goods] or 0) + GuildConfig.PATROL_GOODS[place.goods][tier]
	end
	for good, amount in prize do
		prize[good] = math.max(math.round(amount * share / 100), 1)
	end
	prize.heroXp = patrol.heroXp
	return prize :: any
end

-- Patrols out ------------------------------------------------------------------------------------------------------

function GuildPatrols.at(patrols: { Patrol }, placeId: unknown): (Patrol?, number?)
	for index, patrol in patrols do
		if patrol.place == placeId then
			return patrol, index
		end
	end
	return nil, nil
end

-- How many are out or not collected yet: the VIPs' own, or all the others.
function GuildPatrols.out(patrols: { Patrol }, vip: boolean): number
	local count = 0
	for _, patrol in patrols do
		count += if GuildPatrols.forVips(patrol.tier) == vip then 1 else 0
	end
	return count
end

-- Whether a place had its patrol in `week`.
function GuildPatrols.done(part: Part, placeId: string, week: number): boolean
	return part.week == week and part.sent[placeId] == true
end

function GuildPatrols.back(patrol: Patrol, now: number): boolean
	return now >= patrol.ends
end

-- Patrols with loot to collect.
function GuildPatrols.waiting(patrols: { Patrol }, now: number): number
	local count = 0
	for _, patrol in patrols do
		count += if GuildPatrols.back(patrol, now) then 1 else 0
	end
	return count
end

-- How many patrols a guild of `level` lets a member have out or uncollected, the VIPs' aside, and the level of the next
-- one.
function GuildPatrols.slots(level: number): (number, number?)
	for index, needed in GuildConfig.PATROL_SLOTS do
		if level < needed then
			return index - 1, needed
		end
	end
	return #GuildConfig.PATROL_SLOTS, nil
end

-- Heroes ------------------------------------------------------------------------------------------------------------

-- When a hero on patrol comes home; nil for one who's here. Its time over, it's home, collected or not. It only keeps
-- them off the other patrols: they stay on their teams and fight as always (owner 2026-12-30).
function GuildPatrols.awayUntil(patrols: { Patrol }, heroId: string, now: number): number?
	for _, patrol in patrols do
		if now < patrol.ends and table.find(patrol.heroes, heroId) then
			return patrol.ends
		end
	end
	return nil
end

-- Who can go, the ones to send first in front: heroes who still level up, then the rarer, then the higher level.
function GuildPatrols.spare(roster: Roster, now: number): { string }
	local list: { string } = {}
	for heroId in roster.heroes do
		if HeroDefinitions[heroId] and GuildPatrols.awayUntil(roster.guild.patrols, heroId, now) == nil then
			table.insert(list, heroId)
		end
	end
	table.sort(list, function(a: string, b: string): boolean
		local first, second = roster.heroes[a], roster.heroes[b]
		local maxed, otherMaxed = first.level >= HeroStats.MAX_LEVEL, second.level >= HeroStats.MAX_LEVEL
		if maxed ~= otherMaxed then
			return otherMaxed
		end
		local rarity = table.find(RARITIES, HeroDefinitions[a].rarity) or 0
		local other = table.find(RARITIES, HeroDefinitions[b].rarity) or 0
		if rarity ~= other then
			return rarity > other
		elseif first.level ~= second.level then
			return first.level > second.level
		end
		return a < b
	end)
	return list
end

-- The crew AUTO PICK sends: one that meets every want it can, in spare's order. Shorter when there aren't enough heroes.
function GuildPatrols.pick(offer: Offer, roster: Roster, now: number): { string }
	local size = GuildConfig.PATROLS[offer.tier].heroes
	local pool = GuildPatrols.spare(roster, now)
	-- A level is asked of everyone, so it picks who's looked at.
	for _, want in offer.wants do
		if want.kind == "Level" then
			local grown: { string } = {}
			for _, heroId in pool do
				if fits(want, heroId, roster.heroes[heroId]) then
					table.insert(grown, heroId)
				end
			end
			pool = if #grown >= size then grown else pool
		end
	end
	local crew: { string } = {}
	for _, want in offer.wants do
		if want.kind ~= "Level" then
			local missing = want.count
			for _, heroId in crew do
				missing -= if fits(want, heroId, roster.heroes[heroId]) then 1 else 0
			end
			local found: { string } = {}
			for _, heroId in pool do
				if #found >= missing then
					break
				elseif table.find(crew, heroId) == nil and fits(want, heroId, roster.heroes[heroId]) then
					table.insert(found, heroId)
				end
			end
			-- Half of what's asked pays nothing: then the best heroes go instead.
			if #found >= missing and #crew + #found <= size then
				table.move(found, 1, #found, #crew + 1, crew)
			end
		end
	end
	for _, heroId in pool do
		if #crew >= size then
			break
		elseif table.find(crew, heroId) == nil then
			table.insert(crew, heroId)
		end
	end
	return crew
end

return GuildPatrols
