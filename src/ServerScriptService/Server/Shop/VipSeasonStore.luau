--!strict
-- What every server shares for the VIP seasons' TOP SPENDERS (docs/VIP_SEASONS.md):
--
-- - The ladder: an OrderedDataStore for each season, with the user id as the key and VipSeason.valueOf as the value.
-- - The winners: a DataStore record per season with its highest, written once by the first server that needs it after
--   the season. Everyone's prize is read from it, so there's exactly one winner whatever happens to the ladder later.
--
-- A server keeps what it reads for a while (VipSeasonConfig) and always has its own players' latest. All of it goes
-- through a backend, as ArenaStore does: Roblox's stores (VipSeasonStore.roblox), or the stand-in
-- (VipSeasonStore.standIn) in this server's memory. Several stores on one stand-in act as several servers, for the
-- tests. Studio always uses the stand-in, so a playtest never reaches the real ladder.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)

type Winner = VipSeason.Winner

-- A player on the ladder and what it holds for them.
export type Entry = { userId: number, value: number }

-- Each call yields on the real stores and errors when they do; the store catches it.
export type Backend = {
	setValue: (season: number, userId: number, value: number) -> (),
	removeValue: (season: number, userId: number) -> (),
	-- The highest `count` entries, highest first.
	top: (season: number, count: number) -> { Entry },
	-- The season's winners; the ones given if it has none yet.
	winners: (season: number, first: { Winner }?) -> { Winner }?,
	-- Whether ladder rows may be read now, without using up the reads the rest of the game needs.
	canList: () -> boolean,
}

-- What the ladder should hold for a player (nil: they're off it), and whether it does.
type Sending = { season: number, userId: number, value: number?, sent: boolean, sending: boolean }

export type Store = {
	backend: Backend,
	-- The time (os.time, or a test's clock).
	now: () -> number,
	-- By season and user id.
	mine: { [string]: Sending },
	-- The rows read, by season; which are being read; when a read failed.
	rows: { [number]: { at: number, entries: { Entry } } },
	reading: { [number]: boolean },
	failed: { [number]: number },
	winners: { [number]: { Winner } },
	-- When a season's winners were last asked for in vain.
	asked: { [number]: number },
}

local VipSeasonStore = {}

-- Calls a backend function, catching the stores' errors (a busy store, a quota hit).
local function try(label: string, fn: () -> ...any): (boolean, any)
	local ok, value: any = pcall(fn)
	if not ok then
		warn(`[VipSeason] {label} failed: {value}`)
		return false, nil
	end
	return true, value
end

-- Highest first; the lower user id first on the same value, so every server has the same order.
local function higher(a: Entry, b: Entry): boolean
	return if a.value ~= b.value then a.value > b.value else a.userId < b.userId
end

-- Roblox's stores.
function VipSeasonStore.roblox(): Backend
	local ladders: { [number]: OrderedDataStore } = {}
	local function ladder(season: number): OrderedDataStore
		local found = ladders[season]
		if found == nil then
			found = DataStoreService:GetOrderedDataStore(Config.LADDER_STORE .. season)
			ladders[season] = found
		end
		return found
	end
	local winners = DataStoreService:GetDataStore(Config.WINNERS_STORE)
	return {
		setValue = function(season: number, userId: number, value: number)
			ladder(season):SetAsync(tostring(userId), value)
		end,
		removeValue = function(season: number, userId: number)
			ladder(season):RemoveAsync(tostring(userId))
		end,
		top = function(season: number, count: number): { Entry }
			local entries: { Entry } = {}
			for _, entry in ladder(season):GetSortedAsync(false, count):GetCurrentPage() do
				local userId = tonumber(entry.key)
				if userId and typeof(entry.value) == "number" then
					table.insert(entries, { userId = userId, value = entry.value })
				end
			end
			return entries
		end,
		winners = function(season: number, first: { Winner }?): { Winner }?
			if first == nil then
				return (winners:GetAsync(`S{season}`))
			end
			local kept: { Winner }? = nil
			winners:UpdateAsync(`S{season}`, function(before: any)
				if typeof(before) == "table" then
					-- Another server was first: nothing to write.
					kept = before
					return nil
				end
				kept = first
				return first
			end)
			return kept
		end,
		canList = function(): boolean
			return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedList)
				> Config.LIST_RESERVE
		end,
	}
end

-- The stand-in: everything in this server's memory, nothing kept after it stops.
function VipSeasonStore.standIn(): Backend
	local ladders: { [number]: { [number]: number } } = {}
	local winners: { [number]: { Winner } } = {}
	return {
		setValue = function(season: number, userId: number, value: number)
			local ladder = ladders[season] or {}
			ladders[season] = ladder
			ladder[userId] = value
		end,
		removeValue = function(season: number, userId: number)
			if ladders[season] then
				ladders[season][userId] = nil
			end
		end,
		top = function(season: number, count: number): { Entry }
			local entries: { Entry } = {}
			for userId, value in ladders[season] or {} do
				table.insert(entries, { userId = userId, value = value })
			end
			table.sort(entries, higher)
			return table.move(entries, 1, math.min(count, #entries), 1, {})
		end,
		winners = function(season: number, first: { Winner }?): { Winner }?
			winners[season] = winners[season] or first :: any
			return winners[season]
		end,
		canList = function(): boolean
			return true
		end,
	}
end

function VipSeasonStore.new(backend: Backend, now: (() -> number)?): Store
	return {
		backend = backend,
		now = now or function(): number
			return os.time()
		end,
		mine = {},
		rows = {},
		reading = {},
		failed = {},
		winners = {},
		asked = {},
	}
end

-- Whether a season's points still go up on the ladder: the winners aren't looked up yet.
local function takes(store: Store, season: number): boolean
	return store.now() < VipSeason.endOf(season) + Config.LAST_POINTS
end

-- Takes what the ladder should hold for a player of this server, nil if they aren't on it. `send` sends it on.
function VipSeasonStore.note(store: Store, season: number, userId: number, value: number?)
	local key = `{season}/{userId}`
	local before = store.mine[key]
	if before then
		if before.value ~= value then
			before.value = value
			before.sent = false
		end
	elseif value then
		store.mine[key] = { season = season, userId = userId, value = value, sent = false, sending = false }
	end
end

-- Sends everything that's new. What fails is sent the next time, while the season takes it. Yields.
function VipSeasonStore.send(store: Store)
	local waiting = 0
	for key, entry in store.mine do
		if entry.sending or entry.sent then
			continue
		elseif not takes(store, entry.season) then
			store.mine[key] = nil
			continue
		end
		entry.sending = true
		waiting += 1
		task.spawn(function()
			repeat
				local value = entry.value
				local ok = try(`sending {entry.userId}'s points`, function()
					if value then
						store.backend.setValue(entry.season, entry.userId, value)
					else
						store.backend.removeValue(entry.season, entry.userId)
					end
				end)
				entry.sent = ok and entry.value == value
			-- They changed while it was on its way.
			until entry.sent or not ok
			entry.sending = false
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
end

-- Whether anything still has to go out, for a closing server to wait on.
function VipSeasonStore.isSending(store: Store): boolean
	for _, entry in store.mine do
		if entry.sending or (not entry.sent and takes(store, entry.season)) then
			return true
		end
	end
	return false
end

-- The season's highest, highest first, with this server's players at their latest; nil if it can't be read. Yields.
function VipSeasonStore.top(store: Store, season: number): { Entry }?
	while store.reading[season] do
		-- Someone else's request is reading them.
		task.wait()
	end
	local kept = store.rows[season]
	local failed = store.failed[season]
	if
		(kept == nil or store.now() - kept.at >= Config.ROWS_KEEP)
		and (failed == nil or store.now() - failed >= Config.RETRY_AFTER)
		and store.backend.canList()
	then
		store.reading[season] = true
		local ok, entries = try(`reading season {season}'s ladder`, function()
			return store.backend.top(season, Config.LADDER_SIZE)
		end)
		store.reading[season] = nil
		if ok and entries then
			kept = { at = store.now(), entries = entries }
			store.rows[season] = kept :: any
			store.failed[season] = nil
		else
			-- An old copy is better than none.
			store.failed[season] = store.now()
		end
	end
	if kept == nil then
		return nil
	end
	local merged: { Entry } = {}
	for _, entry in kept.entries do
		if store.mine[`{season}/{entry.userId}`] == nil then
			table.insert(merged, entry)
		end
	end
	for _, entry in store.mine do
		if entry.season == season and entry.value then
			table.insert(merged, { userId = entry.userId, value = entry.value })
		end
	end
	table.sort(merged, higher)
	return table.move(merged, 1, math.min(#merged, Config.LADDER_SIZE), 1, {})
end

-- The winners of a finished season, highest first; nil if they can't be read now, or its last points may still be on
-- their way. The first server to ask writes them down from the ladder. Yields.
function VipSeasonStore.winners(store: Store, season: number): { Winner }?
	local known = store.winners[season]
	if known then
		return known
	elseif
		not VipSeason.settled(season, store.now())
		or store.now() - (store.asked[season] or -math.huge) < Config.WINNERS_RETRY
	then
		return nil
	end
	store.asked[season] = store.now()
	local ok, winners = try(`reading season {season}'s winners`, function()
		local kept = store.backend.winners(season)
		if kept then
			return kept
		elseif not store.backend.canList() then
			return nil
		end
		local first: { Winner } = {}
		for _, entry in store.backend.top(season, Config.WINNERS) do
			table.insert(first, { userId = entry.userId, points = VipSeason.pointsOf(entry.value) })
		end
		-- Whoever asks spent something, so an empty ladder is one whose last points never got there. It isn't written
		-- down, in case they still do.
		return if #first > 0 then store.backend.winners(season, first) else nil
	end)
	if not ok or typeof(winners) ~= "table" then
		return nil
	end
	store.winners[season] = winners
	return winners
end

-- Lets go of the players who left, once their last points are up: they're read off the ladder again.
function VipSeasonStore.tidy(store: Store, isHere: (userId: number) -> boolean)
	for key, entry in store.mine do
		if entry.sent and not entry.sending and not isHere(entry.userId) then
			store.mine[key] = nil
		end
	end
end

-- Takes a player off a season's ladder (a cheater, or a request to be forgotten). Spending again puts them back.
-- Returns whether it went. Yields.
function VipSeasonStore.forget(store: Store, season: number, userId: number): boolean
	store.mine[`{season}/{userId}`] = nil
	local kept = store.rows[season]
	for index = if kept then #kept.entries else 0, 1, -1 do
		if kept.entries[index].userId == userId then
			table.remove(kept.entries, index)
		end
	end
	return (
		try(`removing {userId} from season {season}'s ladder`, function()
			store.backend.removeValue(season, userId)
		end)
	)
end

return VipSeasonStore
