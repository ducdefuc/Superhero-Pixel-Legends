--!strict
-- The arena's rules on plain data (docs/ARENA.md), for the server, the screens and the tests: which season
-- and week it is, ranks, tickets, what a rival is worth, and the save's arena part. The server changes a save
-- with Server/Arena/ArenaProgress.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(script.Parent.ArenaConfig)
local ArenaWeeks = require(script.Parent.ArenaWeeks)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)

type ArenaSave = PlayerDataTypes.ArenaSave
type ArenaRival = PlayerDataTypes.ArenaRival
type ArenaAttack = PlayerDataTypes.ArenaAttack
type Tier = ArenaConfig.Tier
type Rank = ArenaConfig.Rank

-- The season at some moment. `season` is 1, 2, ... once the arena is open, and -1, -2, ... for the test
-- seasons before that.
export type Clock = {
	open: boolean,
	season: number,
	-- 1 to SEASON_WEEKS, and the week as RewardsConfig counts them.
	week: number,
	absoluteWeek: number,
	startsAt: number,
	endsAt: number,
	weekEndsAt: number,
}

local ArenaRules = {}

local SEASON = ArenaConfig.SEASON_WEEKS * ArenaConfig.WEEK

-- The season at `now` (os.time). `seasonOne` is only for tests; without it the config's start counts.
function ArenaRules.clock(now: number, seasonOne: number?): Clock
	local first = seasonOne or ArenaConfig.SEASON_ONE
	local open = first ~= nil and now >= first
	local from = if open then first :: number else ArenaConfig.TEST_FROM
	local index = math.max(0, math.floor((now - from) / SEASON))
	local startsAt = from + index * SEASON
	local week = math.clamp(math.floor((now - startsAt) / ArenaConfig.WEEK) + 1, 1, ArenaConfig.SEASON_WEEKS)
	return {
		open = open,
		season = if open then index + 1 else -(index + 1),
		week = week,
		absoluteWeek = RewardsConfig.weekOf(now),
		startsAt = startsAt,
		endsAt = startsAt + SEASON,
		weekEndsAt = startsAt + week * ArenaConfig.WEEK,
	}
end

-- What the season is called: SEASON 2, or TEST SEASON before season 1.
function ArenaRules.seasonName(season: number): string
	return if season > 0 then `SEASON {season}` else "TEST SEASON"
end

-- The weekly rule at that moment.
function ArenaRules.rule(clock: Clock): ArenaWeeks.Rule
	return ArenaWeeks.rule(clock.season, clock.week)
end

-- The skin CHALLENGER's reward has in this season, nil for none.
function ArenaRules.skin(season: number): string?
	return ArenaConfig.SKINS[if season > 0 then season else 1]
end

-- The place in RANKS of the rank these points are on.
function ArenaRules.rankFor(points: number): number
	local place = 1
	for index, rank in ArenaConfig.RANKS do
		if points >= rank.from then
			place = index
		end
	end
	return place
end

-- The rank at this place, the nearest one for a place that isn't there.
function ArenaRules.rankAt(place: number): Rank
	return ArenaConfig.RANKS[math.clamp(place, 1, #ArenaConfig.RANKS)]
end

-- The points of the next rank and how far along they are (0 to 1), or nil on the last one.
function ArenaRules.nextRank(points: number, place: number): (Rank?, number)
	local rank = ArenaRules.rankAt(place)
	local following = ArenaConfig.RANKS[place + 1]
	if following == nil then
		return nil, 1
	end
	return following, math.clamp((points - rank.from) / (following.from - rank.from), 0, 1)
end

-- The tickets held now, and when the next one comes back (nil with all of them).
function ArenaRules.tickets(tickets: number, ticketAt: number, now: number): (number, number?)
	if tickets >= ArenaConfig.TICKETS then
		return ArenaConfig.TICKETS, nil
	end
	local back = math.max(0, math.floor((now - ticketAt) / ArenaConfig.TICKET_SECONDS))
	local held = tickets + back
	if held >= ArenaConfig.TICKETS then
		return ArenaConfig.TICKETS, nil
	end
	return held, ticketAt + (back + 1) * ArenaConfig.TICKET_SECONDS
end

local ORDER: { [Tier]: number } = { Safe = 1, Even = 2, Risky = 3 }

-- What a team of `power` is worth to a player whose best team has `mine`: the hardest tier it's strong enough
-- for, never above `listed` (what it was listed as).
function ArenaRules.tierOf(power: number, mine: number, listed: Tier?): Tier
	local share = power / math.max(mine, 1)
	local tier: Tier = "Safe"
	for _, id in ArenaConfig.TIERS do
		if share >= ArenaConfig.RULES[id].low then
			tier = id
		end
	end
	return if listed and ORDER[listed] < ORDER[tier] then listed else tier
end

-- The share of the player's power a rival of this tier has: from, to. SAFE gets easier after a few losses.
function ArenaRules.band(tier: Tier, losses: number): (number, number)
	if tier == "Safe" and losses >= ArenaConfig.LOSSES_FOR_HELP then
		return ArenaConfig.HELP.low, ArenaConfig.HELP.high
	end
	local rules = ArenaConfig.RULES[tier]
	return rules.low, rules.high
end

-- The points after a fight: a rank reached this season isn't lost again.
function ArenaRules.pointsAfter(points: number, place: number, won: boolean, tier: Tier): number
	if won then
		return points + ArenaConfig.RULES[tier].points
	end
	return math.max(points - ArenaConfig.LOSS_POINTS, ArenaRules.rankAt(place).from)
end

function ArenaRules.newSave(): ArenaSave
	return {
		season = 0,
		points = 0,
		rank = 1,
		tokens = 0,
		tickets = ArenaConfig.TICKETS,
		ticketAt = 0,
		losses = 0,
		fights = 0,
		wins = 0,
		week = 0,
		weekFights = 0,
		stock = {},
		chest = 0,
		claimed = {},
		bought = {},
		attack = {},
		defense = {},
		rivals = {},
		refreshedAt = 0,
		recent = {},
		log = {},
		logSeen = 0,
		day = 0,
		holds = 0,
		revenges = 0,
		fighting = "",
		ended = nil,
		title = nil,
		owedSkins = {},
	}
end

local function whole(value: unknown): number
	-- 2^53: past it a number isn't exact any more. NaN fails the first test.
	return if typeof(value) == "number" and value >= 0 and value < 2 ^ 53 then math.floor(value) else 0
end

-- A season's number: below 0 for a test season, 0 for none.
local function seasonNumber(value: unknown): number
	return if typeof(value) == "number" and value % 1 == 0 and math.abs(value) < 1e6 then value else 0
end
ArenaRules.cleanSeason = seasonNumber

local function text(value: unknown, most: number): string
	return if typeof(value) == "string" then string.sub(value, 1, most) else ""
end

local function userId(value: unknown): number?
	return if typeof(value) == "number" and value % 1 == 0 and math.abs(value) < 2 ^ 53 then value else nil
end

local itemIds: { [string]: boolean } = {}
for _, item in ArenaConfig.SHOP do
	itemIds[item.id] = true
end

local function counts(value: unknown): { [string]: number }
	local clean: { [string]: number } = {}
	for id: unknown, count: unknown in if typeof(value) == "table" then value :: { [any]: any } else {} do
		if typeof(id) == "string" and itemIds[id] and whole(count) > 0 then
			clean[id] = whole(count)
		end
	end
	return clean
end

-- A saved arena team (anything) with only heroes the save has, each once. Empty if nobody is left: the main
-- team stands in.
local function team(value: unknown, heroes: { [string]: any }): { string }
	local places = TeamSlots.padded(if typeof(value) == "table" then value :: { string } else {})
	local used: { [string]: boolean } = {}
	for index, heroId in places do
		if typeof(heroId) ~= "string" or used[heroId] or heroes[heroId] == nil or HeroDefinitions[heroId] == nil then
			places[index] = TeamSlots.OPEN
		else
			used[heroId] = true
		end
	end
	return if TeamSlots.count(places) > 0 then places else {}
end
ArenaRules.cleanTeam = team

local function icon(value: unknown): PlayerDataTypes.CardIcon?
	local raw = value :: any
	if typeof(raw) ~= "table" or typeof(raw.heroId) ~= "string" or HeroDefinitions[raw.heroId] == nil then
		return nil
	end
	return {
		heroId = raw.heroId,
		ascended = if raw.ascended == true then true else nil,
		skin = if typeof(raw.skin) == "string" then raw.skin else nil,
	}
end
ArenaRules.cleanIcon = icon

-- An attack as it goes into the log (a message from another server, or a save), nil if it isn't one.
function ArenaRules.cleanAttack(value: unknown): ArenaAttack?
	local raw = value :: any
	if typeof(raw) ~= "table" or typeof(raw.id) ~= "string" or raw.id == "" then
		return nil
	end
	local from = userId(raw.userId)
	if from == nil or from == 0 then
		return nil
	end
	return {
		id = text(raw.id, 64),
		at = whole(raw.at),
		userId = from,
		name = text(raw.name, 40),
		icon = icon(raw.icon),
		power = whole(raw.power),
		held = raw.held == true,
		tokens = whole(raw.tokens),
		revenged = raw.revenged == true,
	}
end

local function rival(value: unknown): ArenaRival?
	local raw = value :: any
	if typeof(raw) ~= "table" or ORDER[raw.tier] == nil then
		return nil
	end
	local from = userId(raw.userId)
	if from == nil or from == 0 then
		return nil
	end
	return { userId = from, name = text(raw.name, 40), power = whole(raw.power), tier = raw.tier }
end

-- The rank a season ended on, from a save or a stored card; nil if there's none.
function ArenaRules.cleanTitle(value: unknown): { season: number, rank: number }?
	local raw = value :: any
	if typeof(raw) ~= "table" or seasonNumber(raw.season) == 0 then
		return nil
	end
	return { season = seasonNumber(raw.season), rank = math.clamp(whole(raw.rank), 1, #ArenaConfig.RANKS) }
end

-- A save's arena part (anything), filled in and cleaned. `heroes` are the ones the save owns.
function ArenaRules.normalize(value: unknown, heroes: { [string]: any }): ArenaSave
	local raw = (if typeof(value) == "table" then value else {}) :: { [string]: any }
	local save = ArenaRules.newSave()
	save.season = seasonNumber(raw.season)
	save.points = whole(raw.points)
	save.rank = math.clamp(whole(raw.rank), 1, #ArenaConfig.RANKS)
	save.tokens = whole(raw.tokens)
	save.tickets = if raw.tickets == nil then ArenaConfig.TICKETS else math.min(whole(raw.tickets), ArenaConfig.TICKETS)
	save.ticketAt = whole(raw.ticketAt)
	save.losses = whole(raw.losses)
	save.fights = whole(raw.fights)
	save.wins = whole(raw.wins)
	save.week = whole(raw.week)
	save.weekFights = whole(raw.weekFights)
	save.stock = counts(raw.stock)
	save.chest = math.min(whole(raw.chest), #ArenaConfig.RANKS)
	for _, rank in ArenaConfig.RANKS do
		if typeof(raw.claimed) == "table" and raw.claimed[rank.id] == true then
			save.claimed[rank.id] = true
		end
	end
	save.bought = counts(raw.bought)
	save.attack = team(raw.attack, heroes)
	save.defense = team(raw.defense, heroes)
	for _, entry in if typeof(raw.rivals) == "table" then raw.rivals else {} do
		local clean = rival(entry)
		if clean and #save.rivals < #ArenaConfig.TIERS then
			table.insert(save.rivals, clean)
		end
	end
	save.refreshedAt = whole(raw.refreshedAt)
	for _, id in if typeof(raw.recent) == "table" then raw.recent else {} do
		local clean = userId(id)
		if clean and #save.recent < ArenaConfig.RECENT then
			table.insert(save.recent, clean)
		end
	end
	for _, entry in if typeof(raw.log) == "table" then raw.log else {} do
		local clean = ArenaRules.cleanAttack(entry)
		if clean and #save.log < ArenaConfig.LOG_SIZE then
			table.insert(save.log, clean)
		end
	end
	save.logSeen = whole(raw.logSeen)
	save.day = whole(raw.day)
	save.holds = whole(raw.holds)
	save.revenges = whole(raw.revenges)
	local paid = raw.fighting
	save.fighting = if paid == "Ticket" or paid == "Extra" or paid == "Revenge" then paid else ""
	local ended = raw.ended
	if typeof(ended) == "table" and seasonNumber(ended.season) ~= 0 then
		save.ended = {
			season = seasonNumber(ended.season),
			rank = math.clamp(whole(ended.rank), 1, #ArenaConfig.RANKS),
			points = whole(ended.points),
			tokens = whole(ended.tokens),
		}
	end
	save.title = ArenaRules.cleanTitle(raw.title)
	for _, skinId in if typeof(raw.owedSkins) == "table" then raw.owedSkins else {} do
		if typeof(skinId) == "string" then
			table.insert(save.owedSkins, skinId)
		end
	end
	return save
end

-- The ticket pack with this id (anything), or nil.
function ArenaRules.ticketPack(id: unknown): ArenaConfig.TicketPack?
	for _, pack in ArenaConfig.TICKET_PACKS do
		if pack.id == id then
			return pack
		end
	end
	return nil
end

-- The ticket pack a developer product sells, or nil.
function ArenaRules.ticketProduct(productId: number): ArenaConfig.TicketPack?
	for _, pack in ArenaConfig.TICKET_PACKS do
		if productId ~= 0 and pack.productId == productId then
			return pack
		end
	end
	return nil
end

-- What a prize holds, one line each: "3 PET EGGS".
function ArenaRules.prizeLines(prize: ArenaConfig.Prize): { string }
	local lines: { string } = {}
	local function add(count: number?, one: string, many: string)
		if count and count > 0 then
			table.insert(lines, `{count} {if count == 1 then one else many}`)
		end
	end
	add(prize.tokens, "ARENA TOKEN", "ARENA TOKENS")
	add(prize.mythicTokens, "MYTHIC TOKEN", "MYTHIC TOKENS")
	add(prize.luckyRecruits, "LUCKY RECRUIT", "LUCKY RECRUITS")
	add(prize.eggs, "PET EGG", "PET EGGS")
	add(prize.emblemTokens, "EMBLEM TOKEN", "EMBLEM TOKENS")
	add(prize.largeScrolls, "LARGE SCROLL", "LARGE SCROLLS")
	add(prize.ore, "ORE", "ORE")
	add(prize.gems, "GEM", "GEMS")
	return lines
end

return ArenaRules
