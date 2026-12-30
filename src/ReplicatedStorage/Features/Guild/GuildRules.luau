--!strict
-- The guilds' rules on plain data (docs/GUILDS.md): the time given, nothing read or stored here. Every change to a
-- guild is one of these functions, run by GuildStore inside the store's own update, so two servers can't undo each
-- other. They change the guild they're given and say whether they did, with why not in the player's words.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local GuildBanners = require(script.Parent.GuildBanners)
local GuildConfig = require(script.Parent.GuildConfig)
local GuildTypes = require(script.Parent.GuildTypes)

type Guild = GuildTypes.Guild
type Member = GuildTypes.Member
type Person = GuildTypes.Person
type Banner = GuildTypes.Banner
type Role = GuildTypes.Role

-- The season at some moment: 1, 2, ... once SEASON_ONE is known and here, -1, -2, ... for the test seasons before.
-- After the last of GuildConfig.SEASONS the clock stays on that one: `over`, and not `open` any more.
export type Clock = {
	open: boolean,
	over: boolean,
	season: number,
	startsAt: number,
	endsAt: number,
	week: number,
	day: number,
}

-- What a member did since their server last told the guild.
export type Given = {
	person: Person,
	valor: number,
	-- Weekly mission counts by stat, and the week they're from.
	counts: { [string]: number },
	week: number,
	-- The day they lit the signal, 0 for not since.
	signal: number,
}

local GuildRules = {}

local SEASON = GuildConfig.SEASON_WEEKS * GuildConfig.WEEK
local RANK: { [string]: number } = { Leader = 3, Officer = 2, Member = 1 }

function GuildRules.clock(now: number): Clock
	local first = GuildConfig.SEASON_ONE
	local begun = first ~= nil and now >= first
	-- Season 1's whole weeks come after the one it opened in.
	local from = if begun then first :: number + GuildConfig.WEEK else GuildConfig.FIRST_MONDAY
	local index = math.max(0, math.floor((now - from) / SEASON))
	local over = begun and index >= #GuildConfig.SEASONS
	if over then
		index = #GuildConfig.SEASONS - 1
	end
	return {
		open = begun and not over,
		over = over,
		season = if begun then index + 1 else -(index + 1),
		startsAt = if begun and index == 0 then first :: number else from + index * SEASON,
		endsAt = from + (index + 1) * SEASON,
		week = RewardsConfig.weekOf(now),
		day = RewardsConfig.dayOf(now),
	}
end

-- The Monday, 00:00 UTC, of the week `now` is in.
function GuildRules.monday(now: number): number
	local since = now - GuildConfig.FIRST_MONDAY
	return GuildConfig.FIRST_MONDAY + math.floor(since / GuildConfig.WEEK) * GuildConfig.WEEK
end

-- Whether something last brought up to date in `season` (0: never) starts over. Only forward, as two servers' clocks can
-- be a moment apart. Season 1 follows any test season, and a server that hasn't read SEASON_ONE yet leaves a real one be.
function GuildRules.startsOver(season: number, clock: Clock): boolean
	if season > 0 then
		return clock.season > season
	end
	return season == 0 or clock.season > 0 or clock.season < season
end

-- The season's name and big rewards.
function GuildRules.season(season: number): GuildConfig.Season
	local seasons = GuildConfig.SEASONS
	return seasons[math.clamp(season, 1, #seasons)]
end

-- Levels ---------------------------------------------------------------------------------------------------------

-- The guild level `xp` VALOR makes, what of it counts towards the next, and what that takes (0 at the last level).
function GuildRules.level(xp: number): (number, number, number)
	local level, left = 1, math.max(xp, 0)
	while level < GuildConfig.LEVEL_MOST and left >= GuildConfig.LEVEL_STEP * level do
		left -= GuildConfig.LEVEL_STEP * level
		level += 1
	end
	return level, left, if level < GuildConfig.LEVEL_MOST then GuildConfig.LEVEL_STEP * level else 0
end

function GuildRules.perk(id: unknown): GuildConfig.Perk?
	for _, perk in GuildConfig.PERKS do
		if perk.id == id then
			return perk
		end
	end
	return nil
end

-- What a perk adds with these ranks: a share, places or fights.
function GuildRules.perkAdds(perks: { [string]: number }, id: string): number
	local perk = GuildRules.perk(id)
	return if perk then math.clamp(perks[id] or 0, 0, perk.most) * perk.step else 0
end

-- Points not spent on a perk yet.
function GuildRules.points(xp: number, perks: { [string]: number }): number
	local spent = 0
	for _, perk in GuildConfig.PERKS do
		spent += math.clamp(perks[perk.id] or 0, 0, perk.most)
	end
	return math.max((GuildRules.level(xp)) - 1 - spent, 0)
end

function GuildRules.slots(guild: { perks: { [string]: number } }): number
	return math.min(GuildConfig.SLOTS + GuildRules.perkAdds(guild.perks, "Room"), GuildConfig.SLOTS_MOST)
end

function GuildRules.fights(perks: { [string]: number }): number
	return GuildConfig.FIGHTS + GuildRules.perkAdds(perks, "Fights")
end

-- The pack of boss tickets with this id (anything), or nil.
function GuildRules.ticketPack(id: unknown): GuildConfig.TicketPack?
	for _, pack in GuildConfig.TICKET_PACKS do
		if pack.id == id then
			return pack
		end
	end
	return nil
end

-- The pack of boss tickets a developer product sells, or nil.
function GuildRules.ticketProduct(productId: number): GuildConfig.TicketPack?
	for _, pack in GuildConfig.TICKET_PACKS do
		if productId ~= 0 and pack.productId == productId then
			return pack
		end
	end
	return nil
end

-- The whole guild's goal for a weekly mission.
function GuildRules.weeklyGoal(weekly: GuildConfig.Weekly, size: number): number
	return weekly.each * math.max(size, GuildConfig.WEEKLY_LEAST)
end

-- What one member has to do of it to claim it.
function GuildRules.weeklyPart(weekly: GuildConfig.Weekly): number
	return math.ceil(weekly.each * GuildConfig.WEEKLY_PART)
end

function GuildRules.bossHp(level: number): number
	return math.floor(GuildConfig.BOSS_HP * GuildConfig.BOSS_GROWTH ^ (math.max(level, 1) - 1))
end

-- The race -------------------------------------------------------------------------------------------------------

-- Which row of GuildConfig.RACE a guild is in. `place`: 0 behind the ones known one by one. `share`: the first 10, 25,
-- ... percent it's in, 0 for not known.
function GuildRules.raceRow(place: number, share: number): number
	for index, row in GuildConfig.RACE do
		if row.to and place >= 1 and place <= row.to then
			return index
		elseif row.share and share > 0 and share <= row.share then
			return index
		end
	end
	return #GuildConfig.RACE
end

-- A race counted, `list` with the most damage first: its first places, and the least damage in the first 10, 25, ...
-- percent.
function GuildRules.standings(list: { { id: string, dealt: number } }, at: number, final: boolean): GuildTypes.Standings
	local places: { string } = {}
	for index = 1, math.min(#list, GuildConfig.RACE_PLACES) do
		places[index] = list[index].id
	end
	local cuts: { GuildTypes.Cut } = {}
	for _, row in GuildConfig.RACE do
		local last = if row.share then list[math.ceil(#list * row.share / 100)] else nil
		if row.share and last then
			table.insert(cuts, { share = row.share, dealt = last.dealt })
		end
	end
	return { at = at, final = final, guilds = #list, places = places, cuts = cuts }
end

-- Where a guild that dealt `dealt` stands: its place (0 behind the first RACE_PLACES) and its share.
function GuildRules.standing(standings: GuildTypes.Standings, id: string, dealt: number): (number, number)
	local place = table.find(standings.places, id) or 0
	for _, cut in standings.cuts do
		if (place > 0 and place <= math.ceil(standings.guilds * cut.share / 100)) or dealt >= cut.dealt then
			return place, cut.share
		end
	end
	return place, 100
end

-- Members ---------------------------------------------------------------------------------------------------------

local function key(userId: number): string
	return tostring(userId)
end

function GuildRules.member(guild: Guild, userId: number): Member?
	return guild.members[key(userId)]
end

function GuildRules.size(guild: Guild): number
	local count = 0
	for _ in guild.members do
		count += 1
	end
	return count
end

function GuildRules.leaderId(guild: Guild): number
	for id, member in guild.members do
		if member.role == "Leader" then
			return tonumber(id) or 0
		end
	end
	return 0
end

local function officers(guild: Guild): number
	local count = 0
	for _, member in guild.members do
		count += if member.role == "Officer" then 1 else 0
	end
	return count
end

-- Whether this member runs the guild with the leader: requests, invitations and perks.
function GuildRules.manages(role: string?): boolean
	return role == "Leader" or role == "Officer"
end

local function log(guild: Guild, now: number, kind: string, name: string, other: string?, number: number?)
	table.insert(guild.log, 1, { at = now, kind = kind, name = name, other = other, number = number })
	while #guild.log > GuildConfig.LOG do
		table.remove(guild.log)
	end
end

local function newMember(person: Person, role: Role, now: number): Member
	return {
		name = person.name,
		role = role,
		power = person.power,
		level = person.level,
		icon = person.icon,
		joined = now,
		seen = now,
		valor = 0,
		weekValor = 0,
		signal = 0,
		dealt = 0,
		best = 0,
	}
end

function GuildRules.new(id: string, name: string, banner: Banner, founder: Person, now: number): Guild
	local clock = GuildRules.clock(now)
	local guild: Guild = {
		id = id,
		name = name,
		banner = GuildBanners.clean(banner),
		founded = now,
		join = "Open",
		leastPower = 0,
		members = { [key(founder.userId)] = newMember(founder, "Leader", now) },
		requests = {},
		invites = {},
		xp = 0,
		perks = {},
		boosts = {},
		week = clock.week,
		weekSize = 1,
		weekly = {},
		boss = { season = clock.season, level = 1, hp = GuildRules.bossHp(1) },
		race = { week = clock.week, dealt = 0, lastWeek = 0, lastDealt = 0 },
		log = {},
	}
	log(guild, now, "Founded", founder.name)
	return guild
end

-- Something a store gave back, as a guild: what's missing (a record from before a field was added) gets its start.
-- nil if it isn't one.
function GuildRules.clean(raw: any): Guild?
	if typeof(raw) ~= "table" or typeof(raw.id) ~= "string" or typeof(raw.members) ~= "table" then
		return nil
	end
	local guild = raw :: any
	guild.name = if typeof(guild.name) == "string" then guild.name else "?"
	guild.banner = GuildBanners.clean(guild.banner)
	guild.join = if guild.join == "Request" or guild.join == "Closed" then guild.join else "Open"
	for _, field in { "founded", "leastPower", "xp", "week", "weekSize" } do
		guild[field] = if typeof(guild[field]) == "number" then guild[field] else 0
	end
	for _, field in { "requests", "invites", "perks", "boosts", "weekly", "log" } do
		guild[field] = if typeof(guild[field]) == "table" then guild[field] else {}
	end
	for _, member in guild.members do
		for _, field in { "power", "level", "joined", "seen", "valor", "weekValor", "signal", "dealt", "best" } do
			member[field] = if typeof(member[field]) == "number" then member[field] else 0
		end
	end
	local boss = if typeof(guild.boss) == "table" then guild.boss else {}
	guild.boss = {
		season = if typeof(boss.season) == "number" then boss.season else 0,
		level = if typeof(boss.level) == "number" then math.max(boss.level, 1) else 1,
		hp = if typeof(boss.hp) == "number" then boss.hp else GuildRules.bossHp(1),
	}
	local race = if typeof(guild.race) == "table" then guild.race else {}
	guild.race = {}
	for _, field in { "week", "dealt", "lastWeek", "lastDealt" } do
		guild.race[field] = if typeof(race[field]) == "number" then race[field] else 0
	end
	return guild
end

-- The member who takes over from the leader: the highest role, then who was here last.
local function heir(guild: Guild, except: string): string?
	local best: string? = nil
	for id, member in guild.members do
		if id == except then
			continue
		end
		local other = if best then guild.members[best] else nil
		if
			other == nil
			or RANK[member.role] > RANK[other.role]
			or (
				RANK[member.role] == RANK[other.role]
				and (member.seen > other.seen or (member.seen == other.seen and id < (best :: string)))
			)
		then
			best = id
		end
	end
	return best
end

-- Brings a guild up to `now`: old requests and invitations go, a new week or season starts, and a leader who's been
-- away too long hands over. Every change does this first.
function GuildRules.refresh(guild: Guild, now: number)
	local clock = GuildRules.clock(now)
	for index = #guild.requests, 1, -1 do
		if now - guild.requests[index].at >= GuildConfig.REQUEST_LASTS then
			table.remove(guild.requests, index)
		end
	end
	for id, at in guild.invites do
		if now - at >= GuildConfig.INVITE_LASTS then
			guild.invites[id] = nil
		end
	end
	for id, untilTime in guild.boosts do
		if untilTime <= now then
			guild.boosts[id] = nil
		end
	end
	if clock.week > guild.week then
		guild.week = clock.week
		guild.weekSize = GuildRules.size(guild)
		guild.weekly = {}
		for _, member in guild.members do
			member.weekValor = 0
		end
	end
	local race = guild.race
	if clock.week > race.week then
		if race.dealt > 0 then
			race.lastWeek, race.lastDealt = race.week, race.dealt
		end
		race.week, race.dealt = clock.week, 0
	end
	local boss = guild.boss
	if GuildRules.startsOver(boss.season, clock) then
		guild.boss = { season = clock.season, level = 1, hp = GuildRules.bossHp(1) }
		for _, member in guild.members do
			member.dealt, member.best = 0, 0
		end
	end
	local leader = key(GuildRules.leaderId(guild))
	local member = guild.members[leader]
	if member == nil or now - member.seen >= GuildConfig.LEADER_AWAY then
		local next = heir(guild, leader)
		-- Someone who's been here since, or nobody.
		if next and (member == nil or guild.members[next].seen > member.seen) then
			if member then
				member.role = "Member"
			end
			guild.members[next].role = "Leader"
			log(guild, now, "Leader", guild.members[next].name)
		end
	end
end

local function dropRequest(guild: Guild, userId: number): GuildTypes.Request?
	for index, request in guild.requests do
		if request.userId == userId then
			return table.remove(guild.requests, index)
		end
	end
	return nil
end

local function add(guild: Guild, person: Person, now: number)
	guild.members[key(person.userId)] = newMember(person, "Member", now)
	guild.invites[key(person.userId)] = nil
	dropRequest(guild, person.userId)
	log(guild, now, "Joined", person.name)
end

-- Whether the guild would have to let this player in first.
function GuildRules.needsRequest(guild: Guild, userId: number): boolean
	return guild.join == "Request" and guild.invites[key(userId)] == nil and GuildRules.member(guild, userId) == nil
end

-- Joining, or asking to: "Joined" or "Asked", nil and why not. An invitation opens any door.
function GuildRules.join(guild: Guild, person: Person, now: number): (string?, string?)
	local invited = guild.invites[key(person.userId)] ~= nil
	if GuildRules.member(guild, person.userId) then
		return "Joined", nil
	elseif GuildRules.size(guild) >= GuildRules.slots(guild) then
		return nil, "THIS GUILD IS FULL"
	elseif guild.join == "Closed" and not invited then
		return nil, "ONLY WITH AN INVITATION"
	elseif person.power < guild.leastPower and not invited then
		return nil, "YOUR TEAM ISN'T STRONG ENOUGH YET"
	elseif guild.join == "Open" or invited then
		add(guild, person, now)
		return "Joined", nil
	end
	dropRequest(guild, person.userId)
	if #guild.requests >= GuildConfig.REQUESTS then
		return nil, "TOO MANY ARE WAITING ALREADY"
	end
	table.insert(guild.requests, {
		userId = person.userId,
		name = person.name,
		power = person.power,
		level = person.level,
		icon = person.icon,
		at = now,
	})
	return "Asked", nil
end

function GuildRules.withdraw(guild: Guild, userId: number): (boolean, string?)
	local asked = dropRequest(guild, userId) ~= nil
	local invited = guild.invites[key(userId)] ~= nil
	guild.invites[key(userId)] = nil
	return asked or invited, nil
end

local NOT_ALLOWED = "ONLY THE LEADER AND OFFICERS CAN"
local LEADER_ONLY = "ONLY THE LEADER CAN"

function GuildRules.accept(guild: Guild, by: number, userId: number, now: number): (boolean, string?)
	local boss = GuildRules.member(guild, by)
	if boss == nil or not GuildRules.manages(boss.role) then
		return false, NOT_ALLOWED
	elseif GuildRules.size(guild) >= GuildRules.slots(guild) then
		return false, "THE GUILD IS FULL"
	end
	local request = dropRequest(guild, userId)
	if request == nil then
		return false, "THEY AREN'T WAITING ANYMORE"
	end
	add(guild, request, now)
	return true, nil
end

function GuildRules.decline(guild: Guild, by: number, userId: number): (boolean, string?)
	local boss = GuildRules.member(guild, by)
	if boss == nil or not GuildRules.manages(boss.role) then
		return false, NOT_ALLOWED
	end
	return dropRequest(guild, userId) ~= nil, nil
end

function GuildRules.invite(guild: Guild, by: number, userId: number, now: number): (boolean, string?)
	local boss = GuildRules.member(guild, by)
	if boss == nil or not GuildRules.manages(boss.role) then
		return false, NOT_ALLOWED
	elseif GuildRules.member(guild, userId) then
		return false, "THEY'RE IN THE GUILD ALREADY"
	elseif GuildRules.size(guild) >= GuildRules.slots(guild) then
		return false, "THE GUILD IS FULL"
	end
	local before = guild.invites[key(userId)]
	if before and now - before < GuildConfig.INVITE_GAP then
		return false, "THEY HAVE YOUR INVITATION ALREADY"
	end
	guild.invites[key(userId)] = now
	return true, nil
end

-- Leaves the guild, which goes to the next in line if it was the leader. The last one out leaves it empty: GuildStore
-- then deletes it.
function GuildRules.leave(guild: Guild, userId: number, now: number): (boolean, string?)
	local member = GuildRules.member(guild, userId)
	if member == nil then
		return true, nil
	end
	local next = if member.role == "Leader" then heir(guild, key(userId)) else nil
	guild.members[key(userId)] = nil
	log(guild, now, "Left", member.name)
	if next then
		guild.members[next].role = "Leader"
		log(guild, now, "Leader", guild.members[next].name)
	end
	return true, nil
end

function GuildRules.kick(guild: Guild, by: number, userId: number, now: number): (boolean, string?)
	local boss, member = GuildRules.member(guild, by), GuildRules.member(guild, userId)
	if boss == nil or not GuildRules.manages(boss.role) then
		return false, NOT_ALLOWED
	elseif member == nil then
		return false, "THEY LEFT ALREADY"
	elseif RANK[boss.role] <= RANK[member.role] then
		return false, "YOU CAN'T REMOVE THEM"
	end
	guild.members[key(userId)] = nil
	log(guild, now, "Removed", member.name, boss.name)
	return true, nil
end

-- PROMOTE and DEMOTE, between member and officer, and the leader's HAND OVER.
function GuildRules.setRole(guild: Guild, by: number, userId: number, role: unknown, now: number): (boolean, string?)
	local boss, member = GuildRules.member(guild, by), GuildRules.member(guild, userId)
	if boss == nil or boss.role ~= "Leader" then
		return false, LEADER_ONLY
	elseif member == nil then
		return false, "THEY LEFT ALREADY"
	elseif by == userId or member.role == role then
		return false, nil
	elseif role == "Leader" then
		boss.role = if officers(guild) < GuildConfig.OFFICERS or member.role == "Officer" then "Officer" else "Member"
		member.role = "Leader"
		log(guild, now, "Leader", member.name)
	elseif role == "Officer" then
		if officers(guild) >= GuildConfig.OFFICERS then
			return false, `{GuildConfig.OFFICERS} OFFICERS AT MOST`
		end
		member.role = "Officer"
		log(guild, now, "Officer", member.name)
	elseif role == "Member" then
		member.role = "Member"
		log(guild, now, "Demoted", member.name)
	else
		return false, nil
	end
	return true, nil
end

-- Who can join, and with what power.
function GuildRules.settings(guild: Guild, by: number, join: unknown, leastPower: unknown): (boolean, string?)
	local boss = GuildRules.member(guild, by)
	if boss == nil or boss.role ~= "Leader" then
		return false, LEADER_ONLY
	elseif join ~= "Open" and join ~= "Request" and join ~= "Closed" then
		return false, nil
	elseif table.find(GuildConfig.POWER_STEPS, leastPower) == nil then
		return false, nil
	end
	guild.join = join :: any
	guild.leastPower = leastPower :: number
	return true, nil
end

function GuildRules.setBanner(guild: Guild, by: number, banner: unknown): (boolean, string?)
	local boss = GuildRules.member(guild, by)
	if boss == nil or boss.role ~= "Leader" then
		return false, LEADER_ONLY
	end
	guild.banner = GuildBanners.clean(banner)
	return true, nil
end

function GuildRules.buyPerk(guild: Guild, by: number, id: unknown, now: number): (boolean, string?)
	local boss, perk = GuildRules.member(guild, by), GuildRules.perk(id)
	if perk == nil then
		return false, nil
	elseif boss == nil or not GuildRules.manages(boss.role) then
		return false, NOT_ALLOWED
	end
	local rank = guild.perks[perk.id] or 0
	if rank >= perk.most then
		return false, "ALREADY AT ITS BEST"
	elseif GuildRules.points(guild.xp, guild.perks) < 1 then
		return false, "THE NEXT GUILD LEVEL GIVES A POINT"
	end
	guild.perks[perk.id] = rank + 1
	log(guild, now, "Perk", boss.name, perk.name, rank + 1)
	return true, nil
end

function GuildRules.boost(guild: Guild, by: number, id: unknown, now: number): (boolean, string?)
	local member = GuildRules.member(guild, by)
	if member == nil then
		return false, nil
	end
	for _, boost in GuildConfig.BOOSTS do
		if boost.id == id then
			local from = math.max(guild.boosts[boost.id] or 0, now)
			if from + GuildConfig.BOOST_SECONDS > now + GuildConfig.BOOST_MOST then
				return false, "THIS BOOST IS FULL"
			end
			guild.boosts[boost.id] = from + GuildConfig.BOOST_SECONDS
			log(guild, now, "Boost", member.name, boost.name)
			return true, nil
		end
	end
	return false, nil
end

-- What members did since the last time. The ones who aren't members anymore are left out.
function GuildRules.give(guild: Guild, all: { Given }, now: number): (boolean, string?)
	local before = GuildRules.level(guild.xp)
	for _, given in all do
		local member = GuildRules.member(guild, given.person.userId)
		if member == nil then
			continue
		end
		local person = given.person
		member.name, member.power, member.level = person.name, person.power, person.level
		member.icon = person.icon
		member.seen = math.max(member.seen, now)
		member.valor += given.valor
		guild.xp += given.valor
		if given.week == guild.week then
			member.weekValor += given.valor
			for stat, amount in given.counts do
				guild.weekly[stat] = (guild.weekly[stat] or 0) + amount
			end
		end
		member.signal = math.max(member.signal, given.signal)
	end
	local after = GuildRules.level(guild.xp)
	if after > before then
		log(guild, now, "Level", guild.name, nil, after)
	end
	return true, nil
end

-- A fight's damage to the guild boss in this season. What's over at one level goes on into the next.
function GuildRules.hit(guild: Guild, userId: number, season: number, amount: number, now: number): (boolean, string?)
	local member = GuildRules.member(guild, userId)
	local boss = guild.boss
	if member == nil then
		return false, "YOU'RE NOT IN THIS GUILD ANYMORE"
	elseif boss.season ~= season or GuildRules.clock(now).over then
		return false, "THE SEASON HAS ENDED"
	end
	local before = boss.level
	boss.level, boss.hp = GuildRules.afterHit(boss.level, boss.hp, amount)
	member.dealt += amount
	guild.race.dealt += amount
	if boss.level > before then
		log(guild, now, "Boss", member.name, nil, boss.level - 1)
	end
	return true, nil
end

-- The boss's level and HP left after `amount` damage.
function GuildRules.afterHit(level: number, hp: number, amount: number): (number, number)
	local left = math.max(math.floor(amount), 0)
	while left >= hp do
		left -= hp
		level += 1
		hp = GuildRules.bossHp(level)
	end
	return level, hp - left
end

-- What the screens get ---------------------------------------------------------------------------------------------

function GuildRules.card(guild: Guild): GuildTypes.Card
	local power, leader = 0, "?"
	for _, member in guild.members do
		power += member.power
		if member.role == "Leader" then
			leader = member.name
		end
	end
	return {
		id = guild.id,
		name = guild.name,
		banner = guild.banner,
		level = (GuildRules.level(guild.xp)),
		members = GuildRules.size(guild),
		slots = GuildRules.slots(guild),
		join = guild.join,
		leastPower = guild.leastPower,
		power = power,
		bossLevel = guild.boss.level,
		raceWeek = guild.race.week,
		raced = guild.race.dealt,
		leader = leader,
	}
end

-- Everyone, the leader first, then by role and power.
local function memberViews(guild: Guild, now: number): { GuildTypes.MemberView }
	local today = RewardsConfig.dayOf(now)
	local views: { GuildTypes.MemberView } = {}
	for id, member in guild.members do
		table.insert(views, {
			userId = tonumber(id) or 0,
			name = member.name,
			role = member.role,
			power = member.power,
			level = member.level,
			icon = member.icon,
			seen = member.seen,
			online = now - member.seen < GuildConfig.ONLINE,
			valor = member.valor,
			weekValor = member.weekValor,
			lit = member.signal == today,
			dealt = member.dealt,
		})
	end
	table.sort(views, function(a: GuildTypes.MemberView, b: GuildTypes.MemberView): boolean
		if a.role ~= b.role then
			return RANK[a.role] > RANK[b.role]
		elseif a.power ~= b.power then
			return a.power > b.power
		end
		return a.userId < b.userId
	end)
	return views
end

function GuildRules.detail(guild: Guild, now: number): GuildTypes.Detail
	return { card = GuildRules.card(guild), founded = guild.founded, members = memberViews(guild, now) }
end

-- The guild for one of its members.
function GuildRules.view(guild: Guild, userId: number, now: number): GuildTypes.View
	local members = memberViews(guild, now)
	local member = GuildRules.member(guild, userId)
	local lit = 0
	for _, other in members do
		lit += if other.lit then 1 else 0
	end
	return {
		card = GuildRules.card(guild),
		founded = guild.founded,
		members = members,
		requests = if member and GuildRules.manages(member.role) then guild.requests else {},
		xp = guild.xp,
		perks = guild.perks,
		boosts = guild.boosts,
		week = guild.week,
		weekSize = guild.weekSize,
		weekly = guild.weekly,
		boss = {
			season = guild.boss.season,
			level = guild.boss.level,
			hp = guild.boss.hp,
			maxHp = GuildRules.bossHp(guild.boss.level),
		},
		log = guild.log,
		lit = lit,
	}
end

-- Names -----------------------------------------------------------------------------------------------------------

-- A name as it's kept: letters, digits and single spaces. nil and why if it can't be one.
function GuildRules.cleanName(text: unknown): (string?, string?)
	if typeof(text) ~= "string" or #text > 200 then
		return nil, "PICK A NAME"
	end
	local name = text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if name:find("[^%w ]") then
		return nil, "ONLY LETTERS AND NUMBERS"
	elseif #name < GuildConfig.NAME_LEAST then
		return nil, `AT LEAST {GuildConfig.NAME_LEAST} LETTERS`
	elseif #name > GuildConfig.NAME_MOST then
		return nil, `{GuildConfig.NAME_MOST} LETTERS AT MOST`
	end
	return name, nil
end

-- The key two names share when they'd look the same: no case, no spaces.
function GuildRules.nameKey(name: string): string
	return (name:lower():gsub(" ", ""))
end

return GuildRules
