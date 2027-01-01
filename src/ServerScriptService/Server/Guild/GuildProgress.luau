--!strict
-- The guilds in a player's save (docs/GUILDS.md): missions, VALOR, the pass, tokens, crates and boss fights. Worked out
-- on plain save data with the time given, so tests can run a whole season. GuildService asks for it.
-- (Progress uses this module, so its giveSkinItem comes in as `giveSkin`, and its addHeroXp as `giveXp`.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildPatrols = require(ReplicatedStorage.Features.Guild.GuildPatrols)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type GuildSave = PlayerDataTypes.GuildSave
type Prize = GuildConfig.Prize
type GiveSkin = (data: SaveData, skinId: string) -> ()
type GiveXp = (data: SaveData, heroId: string, xp: number) -> number

export type Unsent = { valor: number, week: number, counts: { [string]: number }, signal: number }

local GuildProgress = {}

local function noUnsent(): Unsent
	return { valor = 0, week = 0, counts = {}, signal = 0 }
end

function GuildProgress.newSave(): GuildSave
	return {
		id = "",
		joinedAt = 0,
		given = 0,
		leftAt = 0,
		asked = {},
		invites = {},
		tokens = 0,
		milestones = {},
		perks = {},
		boosts = {},
		day = 0,
		counts = {},
		claimed = {},
		fights = 0,
		patrols = {},
		week = 0,
		sent = {},
		boards = 0,
		weekCounts = {},
		weekClaimed = {},
		stock = {},
		season = 0,
		valor = 0,
		elite = false,
		free = {},
		paid = {},
		extras = 0,
		bought = {},
		crates = 0,
		dealt = 0,
		best = 0,
		owedSkins = {},
		owedHeroes = {},
		bags = {},
		tickets = 0,
		fighting = "",
		races = {},
		won = {},
		unsent = noUnsent(),
	}
end

-- A save's guild part (anything), filled in and cleaned.
local function whole(value: any): number
	return if typeof(value) == "number" and value == value and value > 0 and value < 1e15 then math.floor(value) else 0
end

local function numbers(value: any): { [string]: number }
	local clean: { [string]: number } = {}
	for id, count in if typeof(value) == "table" then value else {} do
		if typeof(id) == "string" and whole(count) > 0 then
			clean[id] = whole(count)
		end
	end
	return clean
end

local function flags(value: any): { [string]: boolean }
	local clean: { [string]: boolean } = {}
	for id, on in if typeof(value) == "table" then value else {} do
		if typeof(id) == "string" and on == true then
			clean[id] = true
		end
	end
	return clean
end

local function texts(value: any): { string }
	local clean: { string } = {}
	for _, text in if typeof(value) == "table" then value else {} do
		if typeof(text) == "string" then
			table.insert(clean, text)
		end
	end
	return clean
end

function GuildProgress.normalize(value: unknown): GuildSave
	local raw = (if typeof(value) == "table" then value else {}) :: { [string]: any }
	local save = GuildProgress.newSave() :: any
	for field, start in GuildProgress.newSave() :: any do
		if typeof(start) == "number" then
			save[field] = whole(raw[field])
		end
	end
	save.id = if typeof(raw.id) == "string" then raw.id else ""
	-- Test seasons count down from -1.
	save.season = if typeof(raw.season) == "number" and raw.season == raw.season then math.floor(raw.season) else 0
	save.elite = raw.elite == true
	save.fighting = if raw.fighting == "Day" or raw.fighting == "Ticket" then raw.fighting else ""
	for _, field in { "asked", "perks", "boosts", "counts", "weekCounts", "stock", "bought", "bags" } do
		save[field] = numbers(raw[field])
	end
	for _, field in { "milestones", "claimed", "sent", "weekClaimed", "free", "paid" } do
		save[field] = flags(raw[field])
	end
	for _, patrol in if typeof(raw.patrols) == "table" then raw.patrols else {} do
		if
			typeof(patrol) == "table"
			and GuildPatrols.place(patrol.place)
			and GuildConfig.PATROLS[patrol.tier]
			and GuildPatrols.at(save.patrols, patrol.place) == nil
		then
			table.insert(save.patrols, {
				place = patrol.place,
				tier = patrol.tier,
				heroes = texts(patrol.heroes),
				ends = whole(patrol.ends),
				share = math.min(whole(patrol.share), 100),
			})
		end
	end
	save.owedSkins, save.owedHeroes = texts(raw.owedSkins), texts(raw.owedHeroes)
	for _, race in if typeof(raw.races) == "table" then raw.races else {} do
		if typeof(race) == "table" and whole(race.week) > 0 then
			table.insert(save.races, { week = whole(race.week), fights = numbers(race.fights) })
		end
	end
	for _, won in if typeof(raw.won) == "table" then raw.won else {} do
		if typeof(won) == "table" then
			table.insert(save.won, { week = whole(won.week), place = whole(won.place), share = whole(won.share) })
		end
	end
	for _, invite in if typeof(raw.invites) == "table" then raw.invites else {} do
		if typeof(invite) == "table" and typeof(invite.id) == "string" then
			table.insert(save.invites, {
				id = invite.id,
				name = tostring(invite.name),
				by = tostring(invite.by),
				at = whole(invite.at),
			})
		end
	end
	local unsent = if typeof(raw.unsent) == "table" then raw.unsent else {}
	save.unsent = {
		valor = whole(unsent.valor),
		week = whole(unsent.week),
		counts = numbers(unsent.counts),
		signal = whole(unsent.signal),
	}
	return save
end

-- Rewards ----------------------------------------------------------------------------------------------------------

-- Whether a season's big reward isn't in the game yet: the screens show a dark shape for it.
function GuildProgress.waits(prize: Prize): boolean
	return (prize.skin ~= nil and SkinDefinitions[prize.skin] == nil)
		or (prize.hero ~= nil and HeroDefinitions[prize.hero] == nil)
end

-- A sealed hero in BAG > HEROES, as Summoning.giveSealed (which needs Progress, and Progress this module).
local function giveHero(data: SaveData, heroId: string)
	local stack = data.heroItems[heroId] or { earned = 0 }
	stack.earned += 1
	data.heroItems[heroId] = stack
end

local function give(data: SaveData, prize: Prize, giveSkin: GiveSkin)
	data.guild.tokens += prize.tokens or 0
	data.gems += prize.gems or 0
	GemFlow.note(data, "Gems", prize.gems or 0, "Guild Prizes")
	data.ore += prize.ore or 0
	data.eggs += prize.eggs or 0
	data.mythicTokens += prize.mythicTokens or 0
	data.luckyRecruits += prize.luckyRecruits or 0
	data.emblemTokens += prize.emblemTokens or 0
	data.scrolls.large += prize.largeScrolls or 0
	if prize.bags then
		local id = GuildBag.of(data.guild.season).id
		data.guild.bags[id] = (data.guild.bags[id] or 0) + prize.bags
	end
	if prize.skin and SkinDefinitions[prize.skin] == nil then
		table.insert(data.guild.owedSkins, prize.skin)
	elseif prize.skin then
		giveSkin(data, prize.skin)
	end
	if prize.hero and HeroDefinitions[prize.hero] == nil then
		table.insert(data.guild.owedHeroes, prize.hero)
	elseif prize.hero then
		giveHero(data, prize.hero)
	end
end

-- Two prizes as one, for the screen that shows them together.
local function plus(sum: Prize, prize: Prize)
	local all = sum :: any
	for field, value in prize :: any do
		all[field] = if typeof(value) == "number" then (all[field] or 0) + value else value
	end
end

-- Time -------------------------------------------------------------------------------------------------------------

-- Pays every tier reached and not claimed yet, into `sum`. `also`: the ones whose art isn't here yet too (they're owed).
local function payTiers(data: SaveData, sum: Prize, also: boolean, giveSkin: GiveSkin)
	local guild = data.guild
	for tier = 1, (GuildClaims.tier(guild.valor)) do
		for _, row in { "free", "paid" } :: { "free" | "paid" } do
			local prize = GuildClaims.tierPrize(row, tier, guild.season)
			if GuildClaims.tierReady(guild, row, tier) and (also or not GuildProgress.waits(prize)) then
				guild[row][tostring(tier)] = true
				give(data, prize, giveSkin)
				plus(sum, prize)
			end
		end
	end
	for _ = 1, GuildClaims.extras(guild) do
		guild.extras += 1
		give(data, GuildConfig.EXTRA, giveSkin)
		plus(sum, GuildConfig.EXTRA)
	end
end

local function newDay(guild: GuildSave, day: number)
	guild.day, guild.counts, guild.claimed, guild.fights = day, {}, {}, 0
end

local function newWeek(guild: GuildSave, week: number)
	guild.week, guild.weekCounts, guild.weekClaimed, guild.stock = week, {}, {}, {}
	guild.sent, guild.boards = {}, 0
end

-- Brings the save up to `now`: a new day, week or season, and rewards whose art arrived. What the pass still had is paid
-- as its season ends, whether another one follows or not.
function GuildProgress.refresh(data: SaveData, now: number, giveSkin: GiveSkin): GuildRules.Clock
	local clock = GuildRules.clock(now)
	local guild = data.guild
	if clock.day > guild.day then
		newDay(guild, clock.day)
	end
	if clock.week > guild.week then
		newWeek(guild, clock.week)
	end
	local season = guild.season
	if GuildRules.startsOver(season, clock) then
		if season < 0 and clock.season > 0 then
			-- Season 1 begins: nothing of a tester's pass counts. The tokens stay: everyone earns those already.
			guild.owedSkins, guild.owedHeroes = {}, {}
		elseif season ~= 0 then
			payTiers(data, {}, true, giveSkin)
		end
		guild.season = clock.season
		guild.valor, guild.elite, guild.extras = 0, false, 0
		guild.free, guild.paid, guild.bought = {}, {}, {}
		guild.crates, guild.dealt, guild.best = 0, 0, 0
	elseif clock.over and season == clock.season then
		payTiers(data, {}, true, giveSkin)
	end
	for index = #guild.owedSkins, 1, -1 do
		if SkinDefinitions[guild.owedSkins[index]] then
			giveSkin(data, table.remove(guild.owedSkins, index) :: string)
		end
	end
	for index = #guild.owedHeroes, 1, -1 do
		if HeroDefinitions[guild.owedHeroes[index]] then
			giveHero(data, table.remove(guild.owedHeroes, index) :: string)
		end
	end
	for index = #guild.invites, 1, -1 do
		if now - guild.invites[index].at >= GuildConfig.INVITE_LASTS then
			table.remove(guild.invites, index)
		end
	end
	for id, at in guild.asked do
		if now - at >= GuildConfig.REQUEST_LASTS then
			guild.asked[id] = nil
		end
	end
	return clock
end

local function copy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local new = {}
	for key, inner in value do
		new[key] = copy(inner)
	end
	return new
end

function GuildProgress.view(data: SaveData, now: number, giveSkin: GiveSkin): PlayerDataTypes.GuildPart
	GuildProgress.refresh(data, now, giveSkin)
	return copy(data.guild)
end

-- Doing things -----------------------------------------------------------------------------------------------------

-- The stats the missions count.
local DAILY_STATS: { [string]: boolean } = {}
for _, daily in GuildConfig.DAILY do
	DAILY_STATS[daily.stat] = true
end
local WEEKLY_STATS: { [string]: boolean } = {}
for _, weekly in GuildConfig.WEEKLY do
	WEEKLY_STATS[weekly.stat] = true
end

-- Counts `amount` of a stat (RewardsProgress.track) for the missions of a member.
function GuildProgress.track(data: SaveData, stat: string, amount: number, now: number)
	local guild = data.guild
	if guild == nil or guild.id == "" then
		return
	end
	local clock = GuildRules.clock(now)
	if DAILY_STATS[stat] then
		if clock.day > guild.day then
			newDay(guild, clock.day)
		end
		guild.counts[stat] = (guild.counts[stat] or 0) + amount
	end
	if WEEKLY_STATS[stat] then
		if clock.week > guild.week then
			newWeek(guild, clock.week)
		end
		guild.weekCounts[stat] = (guild.weekCounts[stat] or 0) + amount
		local unsent = guild.unsent
		if unsent.week ~= clock.week then
			unsent.week, unsent.counts = clock.week, {}
		end
		unsent.counts[stat] = (unsent.counts[stat] or 0) + amount
	end
end

-- VALOR earned: the pass (more of it with ELITE), the member's own part of the guild, and what the guild is still to hear
-- of. `live`: whether the pass is open for this player.
local function earn(data: SaveData, valor: number, live: boolean)
	local guild = data.guild
	guild.given += valor
	guild.unsent.valor += valor
	guild.valor += if live then valor + GuildClaims.bonus(guild, valor) else 0
end

-- What the guild hasn't heard yet, taken out of the save; nil if there's nothing.
function GuildProgress.takeUnsent(data: SaveData): Unsent?
	local unsent = data.guild.unsent
	if unsent.valor == 0 and next(unsent.counts) == nil and unsent.signal == 0 then
		return nil
	end
	data.guild.unsent = noUnsent()
	return unsent
end

-- Puts it back: the guild couldn't be reached.
function GuildProgress.putBack(data: SaveData, taken: Unsent)
	local unsent = data.guild.unsent
	unsent.valor += taken.valor
	unsent.signal = math.max(unsent.signal, taken.signal)
	if unsent.week <= taken.week then
		if unsent.week < taken.week then
			unsent.week, unsent.counts = taken.week, {}
		end
		for stat, amount in taken.counts do
			unsent.counts[stat] = (unsent.counts[stat] or 0) + amount
		end
	end
end

-- The player is in this guild from now on.
function GuildProgress.joined(data: SaveData, id: string, bossLevel: number, now: number)
	local guild = data.guild
	if guild.id == id then
		return
	end
	guild.id, guild.joinedAt, guild.given = id, now, 0
	guild.asked, guild.invites = {}, {}
	-- Their own part starts here: what they did for another guild this week doesn't count for this one.
	guild.weekCounts, guild.unsent = {}, noUnsent()
	-- Levels the boss lost before they came aren't theirs.
	guild.crates, guild.dealt = math.max(guild.crates, bossLevel - 1), 0
end

function GuildProgress.left(data: SaveData, now: number, byThemselves: boolean)
	local guild = data.guild
	guild.id, guild.joinedAt, guild.given = "", 0, 0
	guild.perks, guild.boosts = {}, {}
	guild.weekCounts, guild.unsent = {}, noUnsent()
	-- The next guild's boss is another one.
	guild.crates, guild.dealt = 0, 0
	if byThemselves then
		guild.leftAt = now
	end
end

-- Seconds until they can join a guild again (0: now).
function GuildProgress.rejoinIn(data: SaveData, now: number): number
	return math.max(data.guild.leftAt + GuildConfig.REJOIN - now, 0)
end

-- LIGHT THE SIGNAL, once a day. Returns whether it was dark.
function GuildProgress.light(data: SaveData): boolean
	local guild = data.guild
	if (guild.counts.signal or 0) > 0 then
		return false
	end
	guild.counts.signal = 1
	guild.unsent.signal = guild.day
	return true
end

-- Claims: what was given, or nil and why not ----------------------------------------------------------------------

function GuildProgress.claimDaily(data: SaveData, id: unknown, live: boolean, giveSkin: GiveSkin): (Prize?, string?)
	for _, daily in GuildClaims.dailies(live) do
		if daily.id == id then
			if not GuildClaims.daily(data.guild, daily, data.guild.day).ready then
				return nil, nil
			end
			data.guild.claimed[daily.id] = true
			give(data, daily.prize, giveSkin)
			earn(data, daily.valor, live)
			return daily.prize, nil
		end
	end
	return nil, nil
end

function GuildProgress.claimWeekly(
	data: SaveData,
	id: unknown,
	guild: GuildClaims.Shared,
	live: boolean,
	giveSkin: GiveSkin
): (Prize?, string?)
	for _, weekly in GuildConfig.WEEKLY do
		if weekly.id == id then
			local state = GuildClaims.weekly(data.guild, guild, weekly, data.guild.week)
			if not state.ready then
				return nil, if state.done >= state.goal and not state.claimed then "DO YOUR PART FIRST" else nil
			end
			data.guild.weekClaimed[weekly.id] = true
			give(data, GuildConfig.WEEKLY_PRIZE, giveSkin)
			earn(data, GuildConfig.WEEKLY_VALOR, live)
			return GuildConfig.WEEKLY_PRIZE, nil
		end
	end
	return nil, nil
end

function GuildProgress.claimMilestone(
	data: SaveData,
	level: unknown,
	guild: GuildClaims.Shared,
	giveSkin: GiveSkin
): (Prize?, string?)
	for _, milestone in GuildConfig.MILESTONES do
		if milestone.level == level then
			local state = GuildClaims.milestone(data.guild, guild, milestone.level)
			if state.ready then
				data.guild.milestones[tostring(level)] = true
				give(data, milestone.prize, giveSkin)
				return milestone.prize, nil
			elseif not state.claimed and state.done >= state.goal then
				return nil, `GIVE THIS GUILD {GuildConfig.MILESTONE_VALOR} VALOR FIRST`
			end
		end
	end
	return nil, nil
end

-- What a level the boss lost leaves.
function GuildProgress.crate(level: number): Prize
	return if level % GuildConfig.CRATE_BIG == 0 then GuildConfig.CRATE_BIG_PRIZE else GuildConfig.CRATE
end

-- Every crate waiting, at once.
function GuildProgress.claimCrates(data: SaveData, guild: GuildClaims.Shared, giveSkin: GiveSkin): (Prize?, string?)
	local count = GuildClaims.crates(data.guild, guild)
	if count == 0 then
		return nil, nil
	end
	local sum: Prize = {}
	for _ = 1, count do
		data.guild.crates += 1
		local prize = GuildProgress.crate(data.guild.crates)
		give(data, prize, giveSkin)
		plus(sum, prize)
	end
	return sum, nil
end

-- One tier's reward on the free or the paid row.
function GuildProgress.claimTier(data: SaveData, row: unknown, tier: unknown, giveSkin: GiveSkin): (Prize?, string?)
	if (row ~= "free" and row ~= "paid") or typeof(tier) ~= "number" or tier % 1 ~= 0 then
		return nil, nil
	elseif tier < 1 or tier > GuildClaims.TIERS then
		return nil, nil
	end
	local guild = data.guild
	if not GuildClaims.tierReady(guild, row, tier) then
		return nil, nil
	end
	local prize = GuildClaims.tierPrize(row, tier, guild.season)
	if GuildProgress.waits(prize) then
		return nil, "IT ISN'T HERE YET. IT WAITS FOR YOU"
	end
	guild[row][tostring(tier)] = true
	give(data, prize, giveSkin)
	return prize, nil
end

-- CLAIM ALL: everything on the pass that isn't waiting for its art.
function GuildProgress.claimPass(data: SaveData, giveSkin: GiveSkin): (Prize?, string?)
	local sum: Prize = {}
	payTiers(data, sum, false, giveSkin)
	return if next(sum :: any) then sum else nil, nil
end

-- ELITE for this season. Returns whether it's new.
function GuildProgress.unlockElite(data: SaveData): boolean
	local new = not data.guild.elite
	data.guild.elite = true
	return new
end

-- `restricted`: Roblox keeps paid random items from this player (ShopService.restricted).
function GuildProgress.buy(
	data: SaveData,
	id: unknown,
	clock: GuildRules.Clock,
	giveSkin: GiveSkin,
	restricted: boolean?
): (Prize?, string?)
	for _, item in GuildConfig.SHOP do
		if item.id == id then
			local guild = data.guild
			if item.random and restricted then
				return nil, "NOT AVAILABLE IN YOUR REGION"
			elseif GuildClaims.left(guild, item, clock) < 1 then
				return nil, if item.weekly then "SOLD OUT UNTIL MONDAY" else "SOLD OUT THIS SEASON"
			elseif guild.tokens < item.cost then
				return nil, "NOT ENOUGH GUILD TOKENS"
			end
			guild.tokens -= item.cost
			local counts = if item.weekly then guild.stock else guild.bought
			counts[item.id] = (counts[item.id] or 0) + 1
			give(data, item.prize, giveSkin)
			return item.prize, nil
		end
	end
	return nil, nil
end

-- CITY PATROL ------------------------------------------------------------------------------------------------------

-- Sends `crew` to a place with trouble this week. `level`: the guild's. Returns whether they left, or why not.
function GuildProgress.sendPatrol(
	data: SaveData,
	placeId: unknown,
	crew: unknown,
	level: number,
	now: number
): (boolean, string?)
	local guild = data.guild
	local offer = if typeof(placeId) == "string" then GuildPatrols.offers(guild.week, guild.boards)[placeId] else nil
	if offer == nil or typeof(crew) ~= "table" then
		return false, nil
	elseif GuildPatrols.at(guild.patrols, placeId) then
		return false, "A PATROL IS THERE ALREADY"
	elseif guild.sent[offer.place] then
		return false, "ALL QUIET THERE THIS WEEK"
	end
	local patrol = GuildConfig.PATROLS[offer.tier]
	local vip = GuildPatrols.forVips(offer.tier)
	if vip and not GuildPatrols.isVip(data) then
		return false, "THIS PATROL IS FOR VIPS"
	elseif GuildPatrols.out(guild.patrols, vip) >= (if vip then 1 else (GuildPatrols.slots(level))) then
		return false, if vip then "YOUR VIP PATROL IS OUT" else "ALL YOUR PATROLS ARE OUT"
	end
	local heroes: { string } = {}
	for index = 1, patrol.heroes do
		local heroId = (crew :: { unknown })[index]
		if typeof(heroId) ~= "string" or HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil then
			return false, `PICK {patrol.heroes} HEROES`
		elseif table.find(heroes, heroId) then
			return false, nil
		elseif GuildPatrols.awayUntil(guild.patrols, heroId, now) then
			return false, "THAT HERO IS ON ANOTHER PATROL"
		end
		table.insert(heroes, heroId)
	end
	guild.sent[offer.place] = true
	table.insert(guild.patrols, {
		place = offer.place,
		tier = offer.tier,
		heroes = heroes,
		ends = math.floor(now) + patrol.hours * 3600,
		share = GuildPatrols.share(offer, heroes, data.heroes),
	})
	return true, nil
end

-- New trouble in the city before Monday: every place on the board changes, and all of them are open again. Patrols that
-- are out stay out. Returns whether there was a refresh left.
function GuildProgress.newBoard(data: SaveData): boolean
	local guild = data.guild
	local _, left = GuildPatrols.board(guild, guild.week)
	if left < 1 then
		return false
	end
	guild.boards += 1
	guild.sent = {}
	return true
end

-- Calls a patrol home early: no loot, and the place can be patrolled again that week if it still has trouble.
function GuildProgress.recallPatrol(data: SaveData, placeId: unknown, now: number): boolean
	local guild = data.guild
	local patrol, index = GuildPatrols.at(guild.patrols, placeId)
	if patrol == nil or index == nil or GuildPatrols.back(patrol, now) then
		return false
	end
	table.remove(guild.patrols, index)
	guild.sent[patrol.place] = nil
	return true
end

-- What a patrol that's back brought: goods, VALOR, and hero XP for each who went.
function GuildProgress.collectPatrol(
	data: SaveData,
	placeId: unknown,
	live: boolean,
	now: number,
	giveSkin: GiveSkin,
	giveXp: GiveXp
): (Prize?, string?)
	local guild = data.guild
	local patrol, index = GuildPatrols.at(guild.patrols, placeId)
	if patrol == nil or index == nil or not GuildPatrols.back(patrol, now) then
		return nil, nil
	end
	table.remove(guild.patrols, index)
	local prize = GuildPatrols.prize(patrol.place, patrol.tier, patrol.share)
	give(data, prize, giveSkin)
	for _, heroId in patrol.heroes do
		giveXp(data, heroId, prize.heroXp or 0)
	end
	earn(data, GuildConfig.PATROLS[patrol.tier].valor, live)
	return prize, nil
end

-- The boss ---------------------------------------------------------------------------------------------------------

-- The day's fights left, without the tickets.
function GuildProgress.fightsLeft(data: SaveData): number
	return math.max(GuildRules.fights(data.guild.perks) - data.guild.fights, 0)
end

-- One of the day's fights is used, or a ticket once they're gone. Returns whether there was one.
function GuildProgress.startFight(data: SaveData): boolean
	local guild = data.guild
	if GuildProgress.fightsLeft(data) > 0 then
		guild.fights += 1
		guild.fighting = "Day"
	elseif guild.tickets > 0 then
		guild.tickets -= 1
		guild.fighting = "Ticket"
	else
		return false
	end
	return true
end

-- The fight is over, however it went: what it cost is spent.
function GuildProgress.fightEnded(data: SaveData)
	data.guild.fighting = ""
end

-- Gives back what a fight that never ended cost: it couldn't start, or its server went down. Nothing without one.
function GuildProgress.returnFight(data: SaveData)
	local guild = data.guild
	if guild.fighting == "Ticket" then
		guild.tickets += 1
	elseif guild.fighting == "Day" then
		guild.fights = math.max(guild.fights - 1, 0)
	end
	guild.fighting = ""
end

-- The race: one more fight in it for guild `id`.
local function raced(data: SaveData, id: string, now: number)
	local week = GuildRules.clock(now).week
	for _, race in data.guild.races do
		if race.week == week then
			race.fights[id] = (race.fights[id] or 0) + 1
			return
		end
	end
	table.insert(data.guild.races, { week = week, fights = { [id] = 1 } })
end

-- The races this player fought in whose places can be known now: the weeks, and the guilds they fought enough for.
function GuildProgress.racesOver(data: SaveData, now: number): { { week: number, guilds: { string } } }
	local over = {}
	-- The week that counted RACE_SETTLE ago is the first that isn't over.
	local going = GuildRules.clock(now - GuildConfig.RACE_SETTLE).week
	for _, race in data.guild.races do
		if race.week < going then
			local guilds: { string } = {}
			for id, fights in race.fights do
				if fights >= GuildConfig.RACE_FIGHTS then
					table.insert(guilds, id)
				end
			end
			table.insert(over, { week = race.week, guilds = guilds })
		end
	end
	return over
end

-- That week's places are known: `place` and `share` are the player's guild's (GuildRules.standing), nil if they didn't
-- fight enough. The prize waits to be claimed. Returns whether there is one.
function GuildProgress.raceOver(data: SaveData, week: number, place: number?, share: number?): boolean
	local races = data.guild.races
	for index, race in races do
		if race.week == week then
			table.remove(races, index)
			if place then
				table.insert(data.guild.won, { week = week, place = place, share = share or 0 })
			end
			return place ~= nil
		end
	end
	return false
end

-- The first race prize waiting, and the row of GuildConfig.RACE it's from.
function GuildProgress.claimRace(data: SaveData, giveSkin: GiveSkin): (Prize?, GuildConfig.RacePrize?)
	local won = table.remove(data.guild.won, 1)
	if won == nil then
		return nil, nil
	end
	local row = GuildConfig.RACE[GuildRules.raceRow(won.place, won.share)]
	give(data, row.prize, giveSkin)
	return row.prize, row
end

-- Damage the guild counted.
function GuildProgress.dealt(data: SaveData, amount: number)
	data.guild.dealt += amount
end

-- A fight for guild `id` that dealt `damage` is over: its VALOR and tokens (nothing for none), and whether it's their
-- best. It counts in the week's race.
function GuildProgress.fightOver(
	data: SaveData,
	id: string,
	damage: number,
	now: number,
	giveSkin: GiveSkin
): (Prize?, number, boolean)
	if damage <= 0 then
		return nil, 0, false
	end
	local guild = data.guild
	local best = damage > guild.best
	guild.best = math.max(guild.best, damage)
	GuildProgress.track(data, "guildFights", 1, now)
	raced(data, id, now)
	give(data, GuildConfig.FIGHT_PRIZE, giveSkin)
	earn(data, GuildConfig.FIGHT_VALOR, true)
	return GuildConfig.FIGHT_PRIZE, GuildConfig.FIGHT_VALOR, best
end

return GuildProgress
