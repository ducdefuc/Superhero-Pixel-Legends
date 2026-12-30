--!strict
-- What every server shares for the guilds (docs/GUILDS.md):
--
-- - The guilds: a DataStore record each (GuildTypes.Guild). Only `change` writes one, inside UpdateAsync, with one of
--   GuildRules' functions: two servers changing a guild at once can't undo each other.
-- - The names: a record per name (GuildRules.nameKey) with the guild it belongs to, so no two are the same.
-- - ACTIVE: an OrderedDataStore of when each guild with room was last busy. The skyline picks from it.
-- - The race: an OrderedDataStore a week with the damage each guild dealt in it.
-- - Its standings: a record a week (GuildTypes.Standings) with how many guilds were in it and who's in the first 10, 25
--   and 50 percent. That takes reading the whole race, so one server does it for all the others: every RACE_COUNT_EVERY
--   while the race goes on and someone asks, and once for good RACE_SETTLE after it ended, to pay the players.
-- - When season 1 started: one number, written by the first live server that runs the guilds (seasonOne).
--
-- A server keeps what it reads for a while. All of it goes through a backend, as ArenaStore does: Roblox's stores, or
-- the stand-in in this server's memory. Studio always uses the stand-in, so a playtest never reaches real guilds.
--
-- A record lists its leader as the user it's about (UserIds holds only a few ids). To forget anyone else, take them
-- out of their guild: GuildStore.forget, with the guild's id from their save.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)

type Guild = GuildTypes.Guild
type Standings = GuildTypes.Standings

-- Each call yields on the real stores and errors when they do; the store catches it.
export type Backend = {
	get: (id: string) -> any,
	-- Runs `change` on the record (maybe more than once): what it returns is kept, nil keeps it as it is.
	update: (id: string, change: (raw: any) -> any, userId: () -> number) -> (),
	remove: (id: string) -> (),
	-- Holds a name for a guild unless another has it. `instead`: the guild it may be taken from. Returns who has it.
	hold: (key: string, id: string, now: number, instead: string?) -> { id: string, at: number },
	holder: (key: string) -> any,
	free: (key: string) -> (),
	setActive: (id: string, at: number?) -> (),
	active: (count: number) -> { string },
	-- A guild's damage in a week's race: the highest sent stays, as servers send it one after another. nil takes it out.
	setRaced: (week: number, id: string, dealt: number?) -> (),
	top: (week: number, count: number) -> { string },
	raced: (week: number, id: string) -> number?,
	-- Everyone in a week's race, the most damage first, RACE_PAGES at most. Takes its time.
	everyone: (week: number) -> { { id: string, dealt: number } },
	standings: (week: number) -> any,
	-- As `update`.
	setStandings: (week: number, change: (raw: any) -> any) -> (),
	-- When season 1 started: `first` if nobody has kept one yet.
	seasonOne: (first: number) -> number,
	canRead: () -> boolean,
	canWrite: () -> boolean,
	canList: () -> boolean,
}

-- A guild as last read or changed: nil in `guild` if there's none.
type Kept = { guild: Guild?, at: number }
type List = { ids: { string }, at: number }

export type Store = {
	backend: Backend,
	now: () -> number,
	guilds: { [string]: Kept },
	reading: { [string]: boolean },
	failed: { [string]: number },
	lists: { [string]: List },
	-- When a guild's place on the skyline was last sent, and its damage in the races: the last sums by week, when, and
	-- whether more is on its way.
	activeAt: { [string]: number },
	raced: { [string]: { sums: { [number]: number }, at: number, later: boolean } },
	-- The races' standings by week, when this server read them, and the ones it's working on.
	standings: { [number]: { standings: Standings, readAt: number } },
	counting: { [number]: boolean },
	-- Writes going on, for a closing server to wait on.
	writing: number,
}

local GuildStore = {
	-- Why a change didn't go through when it wasn't the rules: the stores didn't answer, or the guild has no members left.
	AGAIN = "TRY AGAIN IN A MOMENT",
	GONE = "THIS GUILD IS GONE",
}

local function try(label: string, fn: () -> ...any): (boolean, any)
	local ok, value: any = pcall(fn)
	if not ok then
		warn(`[Guild] {label} failed: {value}`)
		return false, nil
	end
	return true, value
end

function GuildStore.roblox(): Backend
	local guilds = DataStoreService:GetDataStore(GuildConfig.STORE)
	local names = DataStoreService:GetDataStore(GuildConfig.NAMES_STORE)
	local active = DataStoreService:GetOrderedDataStore(GuildConfig.ACTIVE_STORE)
	local standings = DataStoreService:GetDataStore(GuildConfig.STANDINGS_STORE)
	local seasons = DataStoreService:GetDataStore(GuildConfig.SEASON_STORE)
	local races: { [number]: OrderedDataStore } = {}
	local function canList(): boolean
		return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedList)
			> GuildConfig.LIST_RESERVE
	end
	local function race(week: number): OrderedDataStore
		local found = races[week] or DataStoreService:GetOrderedDataStore(GuildConfig.RACE_STORE .. week)
		races[week] = found
		return found
	end
	local function highest(from: OrderedDataStore, count: number): { string }
		local ids: { string } = {}
		for _, entry in from:GetSortedAsync(false, count):GetCurrentPage() do
			table.insert(ids, entry.key)
		end
		return ids
	end
	return {
		get = function(id: string): any
			return (guilds:GetAsync(id))
		end,
		update = function(id: string, change: (raw: any) -> any, userId: () -> number)
			guilds:UpdateAsync(id, function(raw: any): any
				local new = change(raw)
				if new == nil then
					return nil
				end
				return new, { userId() }
			end)
		end,
		remove = function(id: string)
			guilds:RemoveAsync(id)
		end,
		hold = function(key: string, id: string, now: number, instead: string?): { id: string, at: number }
			local mine = { id = id, at = now }
			local holder: { id: string, at: number } = mine
			names:UpdateAsync(key, function(old: any): any
				if typeof(old) == "table" and old.id ~= id and old.id ~= instead then
					holder = old
					return nil
				end
				holder = mine
				return mine
			end)
			return holder
		end,
		holder = function(key: string): any
			return (names:GetAsync(key))
		end,
		free = function(key: string)
			names:RemoveAsync(key)
		end,
		setActive = function(id: string, at: number?)
			if at then
				active:SetAsync(id, at)
			else
				active:RemoveAsync(id)
			end
		end,
		active = function(count: number): { string }
			return highest(active, count)
		end,
		setRaced = function(week: number, id: string, dealt: number?)
			if dealt == nil then
				race(week):RemoveAsync(id)
				return
			end
			race(week):UpdateAsync(id, function(before: number?): number?
				return if before and before >= dealt then nil else dealt
			end)
		end,
		top = function(week: number, count: number): { string }
			return highest(race(week), count)
		end,
		raced = function(week: number, id: string): number?
			return (race(week):GetAsync(id))
		end,
		everyone = function(week: number): { { id: string, dealt: number } }
			local list: { { id: string, dealt: number } } = {}
			local pages = race(week):GetSortedAsync(false, 100)
			for page = 1, GuildConfig.RACE_PAGES do
				for _, entry in pages:GetCurrentPage() do
					table.insert(list, { id = entry.key, dealt = entry.value })
				end
				if pages.IsFinished or page == GuildConfig.RACE_PAGES then
					break
				end
				while not canList() do
					task.wait(1)
				end
				pages:AdvanceToNextPageAsync()
			end
			return list
		end,
		standings = function(week: number): any
			return (standings:GetAsync(tostring(week)))
		end,
		setStandings = function(week: number, change: (raw: any) -> any)
			standings:UpdateAsync(tostring(week), change)
		end,
		seasonOne = function(first: number): number
			local before: any = seasons:GetAsync("One")
			if typeof(before) == "number" then
				return before
			end
			-- Two servers can be the first at once: the one that writes first is.
			local kept = first
			seasons:UpdateAsync("One", function(old: any): any
				kept = if typeof(old) == "number" then old else first
				return kept
			end)
			return kept
		end,
		canRead = function(): boolean
			return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead)
				> GuildConfig.READ_RESERVE
		end,
		canWrite = function(): boolean
			return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardWrite)
				> GuildConfig.WRITE_RESERVE
		end,
		canList = canList,
	}
end

-- A copy all the way down, as a value comes back from the real stores.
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

-- The stand-in: everything in this server's memory, nothing kept after it stops.
function GuildStore.standIn(): Backend
	local guilds: { [string]: any } = {}
	local names: { [string]: { id: string, at: number } } = {}
	local active: { [string]: number } = {}
	local races: { [number]: { [string]: number } } = {}
	local standings: { [number]: any } = {}
	local seasonOne: number? = nil
	local function highest(from: { [string]: number }, count: number): { string }
		local ids: { string } = {}
		for id in from do
			table.insert(ids, id)
		end
		table.sort(ids, function(a: string, b: string): boolean
			return if from[a] ~= from[b] then from[a] > from[b] else a < b
		end)
		return table.move(ids, 1, math.min(count, #ids), 1, {})
	end
	return {
		get = function(id: string): any
			return copy(guilds[id])
		end,
		update = function(id: string, change: (raw: any) -> any, _userId: () -> number)
			local new = change(copy(guilds[id]))
			if new ~= nil then
				guilds[id] = copy(new)
			end
		end,
		remove = function(id: string)
			guilds[id] = nil
		end,
		hold = function(key: string, id: string, now: number, instead: string?): { id: string, at: number }
			local old = names[key]
			if old and old.id ~= id and old.id ~= instead then
				return copy(old)
			end
			names[key] = { id = id, at = now }
			return { id = id, at = now }
		end,
		holder = function(key: string): any
			return copy(names[key])
		end,
		free = function(key: string)
			names[key] = nil
		end,
		setActive = function(id: string, at: number?)
			active[id] = at :: any
		end,
		active = function(count: number): { string }
			return highest(active, count)
		end,
		setRaced = function(week: number, id: string, dealt: number?)
			local race = races[week] or {}
			races[week] = race
			race[id] = if dealt then math.max(dealt, race[id] or 0) else nil :: any
		end,
		top = function(week: number, count: number): { string }
			return highest(races[week] or {}, count)
		end,
		raced = function(week: number, id: string): number?
			return if races[week] then races[week][id] else nil
		end,
		everyone = function(week: number): { { id: string, dealt: number } }
			local race, list = races[week] or {}, {}
			for _, id in highest(race, math.huge) do
				table.insert(list, { id = id, dealt = race[id] })
			end
			return list
		end,
		standings = function(week: number): any
			return copy(standings[week])
		end,
		setStandings = function(week: number, change: (raw: any) -> any)
			local new = change(copy(standings[week]))
			if new ~= nil then
				standings[week] = copy(new)
			end
		end,
		seasonOne = function(first: number): number
			local kept = seasonOne or first
			seasonOne = kept
			return kept
		end,
		canRead = function(): boolean
			return true
		end,
		canWrite = function(): boolean
			return true
		end,
		canList = function(): boolean
			return true
		end,
	}
end

function GuildStore.new(backend: Backend, now: () -> number): Store
	return {
		backend = backend,
		now = now,
		guilds = {},
		reading = {},
		failed = {},
		lists = {},
		activeAt = {},
		raced = {},
		standings = {},
		counting = {},
		writing = 0,
	}
end

-- When season 1 started, the same on every server: this week's Monday if this is the first to ask. nil if the stores
-- didn't answer. Yields.
function GuildStore.seasonOne(store: Store): number?
	local ok, first = try("reading when season 1 started", function(): number
		return store.backend.seasonOne(GuildRules.monday(store.now()))
	end)
	return if ok then first else nil
end

-- A record as a guild, brought up to now. nil if it's gone: never made, or its last member left.
local function open(store: Store, raw: any): Guild?
	local guild = GuildRules.clean(raw)
	if guild == nil or next(guild.members) == nil then
		return nil
	end
	GuildRules.refresh(guild, store.now())
	return guild
end

-- The guild as this server has it, without asking the stores.
function GuildStore.kept(store: Store, id: string): Guild?
	local kept = store.guilds[id]
	return if kept then kept.guild else nil
end

-- How many seconds ago that copy was read or changed.
function GuildStore.age(store: Store, id: string): number
	local kept = store.guilds[id]
	return if kept then store.now() - kept.at else math.huge
end

-- The guild, at most `age` seconds old. The second result is false when it couldn't be read: an old copy or nil comes
-- with it, and nil then doesn't mean it's gone. Yields.
function GuildStore.get(store: Store, id: string, age: number): (Guild?, boolean)
	while store.reading[id] do
		task.wait()
	end
	local kept = store.guilds[id]
	if kept and store.now() - kept.at < age then
		return kept.guild, true
	end
	local failed = store.failed[id]
	if (failed and store.now() - failed < GuildConfig.RETRY_AFTER) or not store.backend.canRead() then
		return if kept then kept.guild else nil, false
	end
	store.reading[id] = true
	local ok, raw = try(`reading guild {id}`, function()
		return store.backend.get(id)
	end)
	store.reading[id] = nil
	if not ok then
		store.failed[id] = store.now()
		return if kept then kept.guild else nil, false
	end
	store.failed[id] = nil
	local guild = open(store, raw)
	store.guilds[id] = { guild = guild, at = store.now() }
	return guild, true
end

-- Several at once; the ones that can't be read or are gone aren't in it. Yields.
function GuildStore.getMany(store: Store, ids: { string }, age: number): { Guild }
	local found: { [string]: Guild } = {}
	local waiting = #ids
	for _, id in ids do
		task.spawn(function()
			local ok, guild = pcall(GuildStore.get, store, id, age)
			if ok and guild then
				found[id] = guild :: Guild
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	local guilds: { Guild } = {}
	for _, id in ids do
		if found[id] then
			table.insert(guilds, found[id])
		end
	end
	return guilds
end

-- Sends a guild's damage in the race, INDEX_GAP after the last time at the earliest: what comes sooner goes out then, so
-- no hit is left behind when the week ends. Until that week's places count (RACE_SETTLE), its sum goes too if this server
-- didn't send it. `hurry`: now. Yields.
local function sendRaced(store: Store, guild: Guild, hurry: boolean?)
	local race, id, now = guild.race, guild.id, store.now()
	local sent = store.raced[id]
	if sent == nil then
		sent = { sums = {}, at = -math.huge, later = false }
		store.raced[id] = sent
	end
	local sums: { [number]: number } = {}
	if race.dealt > 0 and sent.sums[race.week] ~= race.dealt then
		sums[race.week] = race.dealt
	end
	local fresh = (now - GuildConfig.FIRST_MONDAY) % GuildConfig.WEEK < GuildConfig.RACE_SETTLE
	if fresh and race.lastWeek == race.week - 1 and sent.sums[race.lastWeek] ~= race.lastDealt then
		sums[race.lastWeek] = race.lastDealt
	end
	if next(sums) == nil then
		return
	end
	local wait = GuildConfig.INDEX_GAP - (now - sent.at)
	if wait > 0 and not hurry then
		if not sent.later then
			sent.later = true
			task.delay(wait, function()
				local kept = GuildStore.kept(store, id)
				if sent.later and kept then
					sent.later = false
					sendRaced(store, kept, true)
				end
			end)
		end
		return
	end
	sent.at, sent.later = now, false
	store.writing += 1
	for week, dealt in sums do
		if try("sending a guild's damage", function()
			store.backend.setRaced(week, id, math.floor(dealt))
		end) then
			sent.sums[week] = dealt
		end
	end
	store.writing -= 1
end

-- Sends what still waits for its turn, for a server that closes.
function GuildStore.finish(store: Store)
	for id, sent in store.raced do
		local kept = GuildStore.kept(store, id)
		if sent.later and kept then
			task.spawn(sendRaced, store, kept, true)
		end
	end
end

-- Sends a guild's place on the skyline (only with room, and not CLOSED), now and then, and its damage. Yields.
local function index(store: Store, guild: Guild)
	local now, id = store.now(), guild.id
	local room = guild.join ~= "Closed" and GuildRules.size(guild) < GuildRules.slots(guild)
	local sent = store.activeAt[id]
	if room and (sent == nil or now - sent >= GuildConfig.ACTIVE_GAP) then
		store.activeAt[id] = now
		try("listing a guild", function()
			store.backend.setActive(id, math.floor(now))
		end)
	elseif not room and sent ~= -math.huge then
		store.activeAt[id] = -math.huge
		try("unlisting a guild", function()
			store.backend.setActive(id, nil)
		end)
	end
	sendRaced(store, guild)
end

-- The last member left: the guild, its name and its places go. Yields.
local function bury(store: Store, guild: Guild)
	try("deleting a guild", function()
		store.backend.remove(guild.id)
		store.backend.setActive(guild.id, nil)
		store.backend.setRaced(guild.race.week, guild.id, nil)
		store.backend.free(GuildRules.nameKey(guild.name))
	end)
end

-- Changes a guild with `change` (one of GuildRules' functions, which mustn't yield): what it returned, why not, and the
-- guild as it is now. nil with AGAIN if the store failed, with GONE if there's no such guild. Yields.
function GuildStore.change(
	store: Store,
	id: string,
	change: (guild: Guild, now: number) -> (any, string?)
): (any, string?, Guild?)
	if not store.backend.canWrite() then
		return nil, GuildStore.AGAIN, GuildStore.kept(store, id)
	end
	local result: any, reason: string?, guild: Guild? = nil, nil, nil
	store.writing += 1
	local ok = try(`changing guild {id}`, function()
		store.backend.update(id, function(raw: any): any
			result, reason = nil, nil
			guild = open(store, raw)
			if guild == nil then
				reason = GuildStore.GONE
				return nil
			end
			result, reason = change(guild, store.now())
			return if result then guild else nil
		end, function(): number
			return if guild then GuildRules.leaderId(guild) else 0
		end)
	end)
	if not ok then
		store.writing -= 1
		return nil, GuildStore.AGAIN, GuildStore.kept(store, id)
	end
	local current = guild :: Guild?
	if current and next(current.members) == nil then
		store.guilds[id] = { guild = nil, at = store.now() }
		bury(store, current)
		current = nil
	else
		store.guilds[id] = { guild = current, at = store.now() }
		if current and result then
			local listed = current
			task.spawn(function()
				store.writing += 1
				index(store, listed)
				store.writing -= 1
			end)
		end
	end
	store.writing -= 1
	return result, reason, current
end

-- Makes a new guild if its name is free. Returns why not. Yields.
function GuildStore.create(store: Store, guild: Guild): string?
	local again = GuildStore.AGAIN
	local key, now = GuildRules.nameKey(guild.name), store.now()
	store.writing += 1
	local ok, holder = try("holding a name", function()
		return store.backend.hold(key, guild.id, now, nil)
	end)
	if ok and holder.id ~= guild.id and now - holder.at >= GuildConfig.NAME_LOST then
		-- Held for a guild that was never made (the server went down between the two), or is gone.
		local old, read = GuildStore.get(store, holder.id, GuildConfig.KEEP)
		if old == nil and read then
			ok, holder = try("taking over a name", function()
				return store.backend.hold(key, guild.id, now, holder.id)
			end)
		end
	end
	if not ok or holder.id ~= guild.id then
		store.writing -= 1
		return if ok then "THIS NAME IS TAKEN" else again
	end
	local made = try("making a guild", function()
		store.backend.update(guild.id, function(): any
			return guild
		end, function(): number
			return GuildRules.leaderId(guild)
		end)
	end)
	if made then
		store.guilds[guild.id] = { guild = guild, at = now }
		index(store, guild)
	else
		try("freeing a name", function()
			store.backend.free(key)
		end)
	end
	store.writing -= 1
	return if made then nil else again
end

-- The guild with exactly this name; the second result is false if it couldn't be looked up. Yields.
function GuildStore.find(store: Store, name: string): (Guild?, boolean)
	if not store.backend.canRead() then
		return nil, false
	end
	local ok, holder = try("looking up a name", function()
		return store.backend.holder(GuildRules.nameKey(name))
	end)
	if not ok then
		return nil, false
	elseif typeof(holder) ~= "table" then
		return nil, true
	end
	return GuildStore.get(store, holder.id, GuildConfig.KEEP)
end

local function list(store: Store, key: string, read: () -> { string }): { string }
	local kept = store.lists[key]
	if (kept == nil or store.now() - kept.at >= GuildConfig.LIST_KEEP) and store.backend.canList() then
		local ok, ids = try(`listing {key}`, read)
		if ok then
			kept = { ids = ids, at = store.now() }
			store.lists[key] = kept :: List
		end
	end
	return if kept then kept.ids else {}
end

-- Guilds with room, the busiest lately first. Yields.
function GuildStore.active(store: Store): { string }
	return list(store, "Active", function()
		return store.backend.active(GuildConfig.BROWSE)
	end)
end

-- The first guilds in a week's race, the most damage first. Yields.
function GuildStore.top(store: Store, week: number): { string }
	return list(store, `Top/{week}`, function()
		return store.backend.top(week, GuildConfig.RACE_PLACES)
	end)
end

-- A standings record as Standings; nil if it was never counted.
local function counted(raw: any): Standings?
	return if typeof(raw) == "table" and typeof(raw.places) == "table" and typeof(raw.cuts) == "table" then raw else nil
end

-- Reads a race's standings, or counts them if no other server does. Yields.
local function count(store: Store, week: number, final: boolean): Standings?
	local now = store.now()
	-- Whether they'll do as they are, and whether another server is at it.
	local function good(raw: any): boolean
		local standings = counted(raw)
		return standings ~= nil
			and (standings.final or (not final and now - standings.at < GuildConfig.RACE_COUNT_EVERY))
	end
	local function begun(raw: any): boolean
		return typeof(raw) == "table"
			and typeof(raw.counting) == "number"
			and now - raw.counting < GuildConfig.RACE_COUNT_LASTS
	end
	if not store.backend.canRead() then
		return nil
	end
	local ok, raw = try("reading a race's standings", function()
		return store.backend.standings(week)
	end)
	if not ok then
		return nil
	elseif good(raw) or begun(raw) then
		return counted(raw)
	elseif not store.backend.canList() or not store.backend.canWrite() then
		return counted(raw)
	end
	local mine, latest = false, raw
	ok = try("starting to count a race", function()
		store.backend.setStandings(week, function(old: any): any
			mine, latest = not good(old) and not begun(old), old
			if not mine then
				return nil
			end
			local new = if typeof(old) == "table" then old else {}
			new.counting = now
			return new
		end)
	end)
	if not ok or not mine then
		return counted(latest)
	end
	local listed, raced = try("counting a race", function()
		return store.backend.everyone(week)
	end)
	if not listed then
		return counted(latest)
	end
	local new = GuildRules.standings(raced, now, final)
	try("saving a race's standings", function()
		store.backend.setStandings(week, function(old: any): any
			local before = counted(old)
			if before and before.final then
				-- Another server was first: everyone goes by its count.
				new = before
				return nil
			end
			return new
		end)
	end)
	return new
end

-- How a week's race stands. `final`: the race is over (RACE_SETTLE went by) and only its last count will do. nil if
-- that isn't known yet: ask again in a minute. Yields.
function GuildStore.standings(store: Store, week: number, final: boolean): Standings?
	local kept = store.standings[week]
	if kept and (kept.standings.final or (not final and store.now() - kept.readAt < GuildConfig.LIST_KEEP)) then
		return kept.standings
	elseif not store.counting[week] then
		store.counting[week] = true
		local ok, standings = pcall(count, store, week, final)
		store.counting[week] = nil
		if not ok then
			warn(`[Guild] the standings of week {week}: {standings}`)
		elseif standings then
			kept = { standings = standings, readAt = store.now() }
			store.standings[week] = kept
		end
	end
	return if kept and (kept.standings.final or not final) then kept.standings else nil
end

-- Where a guild came in a race that's over: its place and share (GuildRules.standing); nil if it isn't known yet. Yields.
function GuildStore.placed(store: Store, week: number, id: string): (number?, number?)
	local standings = GuildStore.standings(store, week, true)
	if standings == nil then
		return nil, nil
	end
	local dealt = 0
	if table.find(standings.places, id) == nil then
		local ok, sent = try("reading a guild's damage", function()
			return store.backend.raced(week, id)
		end)
		if not ok then
			return nil, nil
		end
		dealt = sent or 0
	end
	return GuildRules.standing(standings, id, dealt)
end

function GuildStore.isSending(store: Store): boolean
	return store.writing > 0
end

-- Takes a player out of a guild, its log too (a request to be forgotten). Returns whether it went through. Yields.
function GuildStore.forget(store: Store, id: string, userId: number): boolean
	local done = GuildStore.change(store, id, function(guild: Guild, now: number): (any, string?)
		local member = GuildRules.member(guild, userId)
		GuildRules.withdraw(guild, userId)
		GuildRules.leave(guild, userId, now)
		for entry = #guild.log, 1, -1 do
			if member and (guild.log[entry].name == member.name or guild.log[entry].other == member.name) then
				table.remove(guild.log, entry)
			end
		end
		return true, nil
	end)
	return done == true
end

return GuildStore
