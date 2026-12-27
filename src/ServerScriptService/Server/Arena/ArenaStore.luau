--!strict
-- What every server shares for the arena (docs/ARENA.md):
--
-- - The ladder: an OrderedDataStore for each season, with the user id as the key and the points with a random
--   tie-breaker as the value (valueOf). One more ladder, POWER, holds everyone's power whatever the season: rivals
--   are looked up on it, so a new season starts with everybody who was ever here.
-- - The cards: a DataStore record per player with their DEFENSE team (ArenaTeams.Card).
-- - The attacks: a DataStore record per player with the attacks on them they haven't been told of yet, the newest
--   LOG_SIZE at most. They're kept apart from the messages to a save (PlayerDataService.message): those hold 1,000
--   and drop the oldest, so many attacks on a player who's away would push out gifts and auction results.
--
-- A server keeps what it reads for a while (ArenaConfig) and always has its own players' latest. All of it goes
-- through a backend, as LeaderboardStore does: Roblox's stores (ArenaStore.roblox), or the stand-in
-- (ArenaStore.standIn) in this server's memory. Several stores on one stand-in act as several servers, for the
-- tests. Studio always uses the stand-in, so a playtest never reaches the real ladder.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)

type Card = ArenaTeams.Card

export type Row = { userId: number, points: number }
-- A player and the power of their DEFENSE team.
export type Near = { userId: number, power: number }
-- The same as the ladder holds it (valueOf).
export type Entry = { userId: number, value: number }

-- Each call yields on the real stores and errors when they do; the store catches it. `season` can be POWER.
export type Backend = {
	setValue: (season: number, userId: number, value: number) -> (),
	removeValue: (season: number, userId: number) -> (),
	-- Up to `count` entries from this value on: upwards (lowest first) or downwards (highest first).
	from: (season: number, value: number, up: boolean, count: number) -> { Entry },
	-- The highest `count` entries, highest first.
	top: (season: number, count: number) -> { Entry },
	setCard: (userId: number, card: Card) -> (),
	getCard: (userId: number) -> any,
	removeCard: (userId: number) -> (),
	-- Adds attacks (newest first) to the ones waiting for a player; takes all that wait away and returns them.
	addAttacks: (userId: number, attacks: { any }) -> (),
	takeAttacks: (userId: number) -> { any },
	removeAttacks: (userId: number) -> (),
	-- Whether cards and ladder rows may be read now, without using up the reads that saves need.
	canRead: () -> boolean,
	canList: () -> boolean,
}

-- A player of this server: their latest points (no season: they aren't on its ladder), power and card, what of it was sent,
-- and when they left (nil while they're here).
type Here = {
	season: number?,
	points: number,
	power: number,
	card: Card,
	pointsSent: boolean,
	powerSent: boolean,
	cardSent: boolean,
	-- When the card was last sent.
	cardAt: number,
	left: number?,
}

type Rows = { at: number, rows: { Row } }

export type Store = {
	backend: Backend,
	-- The time (os.time, or a test's clock).
	now: () -> number,
	random: Random,
	here: { [number]: Here },
	-- Players whose points or card are being sent, true if they changed meanwhile.
	sending: { [number]: boolean },
	-- Players whose card has to go now, whatever CARD_GAP says, also when a send is already on its way.
	urgent: { [number]: boolean },
	-- Attacks being written.
	writing: number,
	-- Ladder rows read, by what was asked for; which are being read; when a read failed.
	rows: { [string]: Rows },
	reading: { [string]: boolean },
	failed: { [string]: number },
	-- Cards read, by user id: nil in `card` if the player has none or the read failed. Read again from `again` on.
	cards: { [number]: { card: Card?, again: number } },
}

local ArenaStore = {}

-- The power ladder's place among the seasons, whose numbers are never 0.
local POWER = 0

-- What the ladder holds for these points. `tie` (0 to TIES - 1) is random, new each time it's sent: many players
-- have exactly a rank's first points, and a read gets only some of them. In a fixed order those would always be
-- the same few, who'd take every attack.
local function valueOf(points: number, tie: number): number
	return points * ArenaConfig.TIES + tie + 1
end

local function toRows(entries: { Entry }): { Row }
	local rows: { Row } = {}
	for _, entry in entries do
		table.insert(rows, { userId = entry.userId, points = (entry.value - 1) // ArenaConfig.TIES })
	end
	return rows
end

-- The attacks waiting for a player once `new` is added: the newest first, LOG_SIZE at most.
local function joined(new: { any }, waiting: any): { any }
	local all = table.clone(new)
	for _, attack in if typeof(waiting) == "table" then waiting else {} do
		table.insert(all, attack)
	end
	return table.move(all, 1, math.min(#all, ArenaConfig.LOG_SIZE), 1, {})
end

-- Calls a backend function, catching the stores' errors (a busy store, a quota hit).
local function try(label: string, fn: () -> ...any): (boolean, any)
	local ok, value: any = pcall(fn)
	if not ok then
		warn(`[Arena] {label} failed: {value}`)
		return false, nil
	end
	return true, value
end

-- Roblox's stores.
function ArenaStore.roblox(): Backend
	-- Roblox lets a server list 5 times a minute and 2 more for each player, too few to find rivals with.
	try("raising the list limit", function()
		DataStoreService:SetRateLimitForRequestType(
			Enum.DataStoreRequestType.OrderedList,
			ArenaConfig.LISTS_A_MINUTE,
			ArenaConfig.LISTS_PER_PLAYER
		)
	end)
	local ladders: { [number]: OrderedDataStore } = {}
	local function ladder(season: number): OrderedDataStore
		local found = ladders[season]
		if found == nil then
			found = DataStoreService:GetOrderedDataStore(
				if season == POWER then ArenaConfig.POWER_STORE else ArenaConfig.LADDER_STORE .. season
			)
			ladders[season] = found
		end
		return found
	end
	local cards = DataStoreService:GetDataStore(ArenaConfig.CARDS_STORE)
	local attacks = DataStoreService:GetDataStore(ArenaConfig.ATTACKS_STORE)
	local function add(entries: { Entry }, pages: DataStorePages)
		for _, entry in pages:GetCurrentPage() do
			local userId = tonumber(entry.key)
			if userId and typeof(entry.value) == "number" then
				table.insert(entries, { userId = userId, value = entry.value })
			end
		end
	end
	local function budget(kind: Enum.DataStoreRequestType): number
		return DataStoreService:GetRequestBudgetForRequestType(kind)
	end
	return {
		setValue = function(season: number, userId: number, value: number)
			ladder(season):SetAsync(tostring(userId), value)
		end,
		removeValue = function(season: number, userId: number)
			ladder(season):RemoveAsync(tostring(userId))
		end,
		from = function(season: number, value: number, up: boolean, count: number): { Entry }
			local entries: { Entry } = {}
			local least, most = if up then value else nil, if up then nil else value
			add(entries, ladder(season):GetSortedAsync(up, count, least, most))
			return entries
		end,
		top = function(season: number, count: number): { Entry }
			local entries: { Entry } = {}
			add(entries, ladder(season):GetSortedAsync(false, count))
			return entries
		end,
		setCard = function(userId: number, card: Card)
			cards:SetAsync(tostring(userId), card, { userId })
		end,
		getCard = function(userId: number): any
			return (cards:GetAsync(tostring(userId)))
		end,
		removeCard = function(userId: number)
			cards:RemoveAsync(tostring(userId))
		end,
		addAttacks = function(userId: number, new: { any })
			attacks:UpdateAsync(tostring(userId), function(waiting: any)
				return joined(new, waiting), { userId }
			end)
		end,
		takeAttacks = function(userId: number): { any }
			local taken: { any } = {}
			attacks:UpdateAsync(tostring(userId), function(waiting: any)
				taken = {}
				if typeof(waiting) ~= "table" or #waiting == 0 then
					-- Nothing to take, nothing to write.
					return nil
				end
				taken = waiting
				return {}, { userId }
			end)
			return taken
		end,
		removeAttacks = function(userId: number)
			attacks:RemoveAsync(tostring(userId))
		end,
		canRead = function(): boolean
			return budget(Enum.DataStoreRequestType.StandardRead) > ArenaConfig.READ_RESERVE
		end,
		canList = function(): boolean
			return budget(Enum.DataStoreRequestType.OrderedList) > ArenaConfig.LIST_RESERVE
		end,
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

-- Highest first; the lower user id first on the same points, so every server has the same order.
local function higher(a: Row, b: Row): boolean
	return if a.points ~= b.points then a.points > b.points else a.userId < b.userId
end

-- The stand-in: everything in this server's memory, nothing kept after it stops.
function ArenaStore.standIn(): Backend
	local ladders: { [number]: { [number]: number } } = {}
	local cards: { [number]: any } = {}
	local attacks: { [number]: { any } } = {}
	local function sorted(season: number): { Entry }
		local entries: { Entry } = {}
		for userId, value in ladders[season] or {} do
			table.insert(entries, { userId = userId, value = value })
		end
		table.sort(entries, function(a: Entry, b: Entry): boolean
			return if a.value ~= b.value then a.value > b.value else a.userId < b.userId
		end)
		return entries
	end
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
		from = function(season: number, value: number, up: boolean, count: number): { Entry }
			local entries = sorted(season)
			local found: { Entry } = {}
			for step = 1, #entries do
				local entry = entries[if up then #entries - step + 1 else step]
				local fits = if up then entry.value >= value else entry.value <= value
				if fits and #found < count then
					table.insert(found, entry)
				end
			end
			return found
		end,
		top = function(season: number, count: number): { Entry }
			local entries = sorted(season)
			return table.move(entries, 1, math.min(count, #entries), 1, {})
		end,
		setCard = function(userId: number, card: Card)
			cards[userId] = copy(card)
		end,
		getCard = function(userId: number): any
			return copy(cards[userId])
		end,
		removeCard = function(userId: number)
			cards[userId] = nil
		end,
		addAttacks = function(userId: number, new: { any })
			attacks[userId] = copy(joined(new, attacks[userId]))
		end,
		takeAttacks = function(userId: number): { any }
			local taken = attacks[userId] or {}
			attacks[userId] = nil
			return taken
		end,
		removeAttacks = function(userId: number)
			attacks[userId] = nil
		end,
		canRead = function(): boolean
			return true
		end,
		canList = function(): boolean
			return true
		end,
	}
end

function ArenaStore.new(backend: Backend, now: (() -> number)?): Store
	return {
		backend = backend,
		now = now or function(): number
			return os.time()
		end,
		random = Random.new(),
		here = {},
		sending = {},
		urgent = {},
		writing = 0,
		rows = {},
		reading = {},
		failed = {},
		cards = {},
	}
end

-- Takes a player's latest points and defense card. `send` sends them on. Without a season (they aren't on its ladder)
-- only the card and its power go.
function ArenaStore.note(store: Store, userId: number, season: number?, points: number, card: Card)
	local before = store.here[userId]
	local power = ArenaTeams.power(card.team)
	local known = before ~= nil and before.left == nil
	local same = known and before.season == season and before.points == points
	store.here[userId] = {
		season = season,
		points = points,
		power = power,
		card = card,
		pointsSent = season == nil or (same and before.pointsSent),
		powerSent = known and before.power == power and before.powerSent,
		cardSent = false,
		cardAt = if before and before.left == nil then before.cardAt else -math.huge,
	}
	if store.sending[userId] ~= nil then
		store.sending[userId] = true
	end
end

-- Sends what's new of a player: the points at once, the card and its power at most every CARD_GAP unless `now` is on
-- (they're leaving, or changed the team). What fails is sent the next time. Yields.
function ArenaStore.send(store: Store, userId: number, now: boolean?)
	if now then
		store.urgent[userId] = true
	end
	if store.sending[userId] ~= nil then
		store.sending[userId] = true
		return
	end
	repeat
		store.sending[userId] = false
		local urgent = store.urgent[userId] == true
		store.urgent[userId] = nil
		local entry = store.here[userId]
		if entry == nil then
			break
		end
		local function put(season: number, value: number, what: string): boolean
			return (
				try(`sending {userId}'s {what}`, function()
					local tie = store.random:NextInteger(0, ArenaConfig.TIES - 1)
					store.backend.setValue(season, userId, valueOf(value, tie))
				end)
			)
		end
		if
			not (entry.cardSent and entry.powerSent)
			and (urgent or store.now() - entry.cardAt >= ArenaConfig.CARD_GAP)
		then
			entry.cardAt = store.now()
			entry.cardSent = entry.cardSent
				or try(`sending {userId}'s card`, function()
					store.backend.setCard(userId, entry.card)
				end)
			-- After the card, so nobody is found without one.
			entry.powerSent = entry.powerSent or (entry.cardSent and put(POWER, entry.power, "power"))
		end
		if entry.season and not entry.pointsSent then
			entry.pointsSent = put(entry.season, entry.points, "points")
		end
	until not store.sending[userId]
	store.sending[userId] = nil
end

-- Whether anything is on its way, for a closing server to wait on.
function ArenaStore.isSending(store: Store): boolean
	return next(store.sending) ~= nil or store.writing > 0
end

-- Keeps attacks (newest first) on a player who isn't on this server until theirs asks for them. Yields.
function ArenaStore.attack(store: Store, userId: number, attacks: { any })
	store.writing += 1
	try(`keeping attacks on {userId}`, function()
		store.backend.addAttacks(userId, attacks)
	end)
	store.writing -= 1
end

-- The attacks waiting for a player, newest first; they don't wait any longer. Yields.
function ArenaStore.takeAttacks(store: Store, userId: number): { any }
	if not store.backend.canRead() then
		return {}
	end
	local ok, attacks = try(`reading the attacks on {userId}`, function()
		return store.backend.takeAttacks(userId)
	end)
	return if ok and typeof(attacks) == "table" then attacks else {}
end

-- The player left. Their last points and card stay here until every row read before they were sent is read
-- again.
function ArenaStore.left(store: Store, userId: number)
	local entry = store.here[userId]
	if entry then
		entry.left = store.now()
	end
end

local function dropLeft(store: Store)
	for userId, entry in store.here do
		if entry.left and store.now() - entry.left >= ArenaConfig.ROWS_KEEP and store.sending[userId] == nil then
			store.here[userId] = nil
		end
	end
end

-- Rows kept under `key`, read with `read` when they're too old. An old copy stands in for a read that fails; nil
-- if there's none. Yields.
local function rowsOf(store: Store, key: string, read: () -> { Entry }): { Row }?
	while store.reading[key] do
		-- Someone else's request is reading them.
		task.wait()
	end
	local kept = store.rows[key]
	local failed = store.failed[key]
	if
		(kept == nil or store.now() - kept.at >= ArenaConfig.ROWS_KEEP)
		and (failed == nil or store.now() - failed >= ArenaConfig.RETRY_AFTER)
		and store.backend.canList()
	then
		store.reading[key] = true
		local ok, entries = try(`reading the ladder ({key})`, read)
		store.reading[key] = nil
		if ok and entries then
			-- Rows nobody asked for in a long time go.
			for other, old in store.rows do
				if store.now() - old.at >= ArenaConfig.CARD_KEEP then
					store.rows[other] = nil
				end
			end
			store.rows[key] = { at = store.now(), rows = toRows(entries) }
			store.failed[key] = nil
		else
			store.failed[key] = store.now()
		end
	end
	local now = store.rows[key]
	return if now then now.rows else nil
end

-- `rows` with this server's players at their latest points.
local function withHere(store: Store, season: number, rows: { Row }): { Row }
	dropLeft(store)
	local merged: { Row } = {}
	for _, row in rows do
		if store.here[row.userId] == nil then
			table.insert(merged, row)
		end
	end
	for userId, entry in store.here do
		if entry.season == season then
			table.insert(merged, { userId = userId, points = entry.points })
		end
	end
	table.sort(merged, higher)
	return merged
end

-- Players with about this power or more, or with it or less, nearest first as far as the ladder was read: up to
-- NEAR_ROWS of them, and this server's own on top. Only those if the ladder can't be read. A read starts at a random
-- place in its step, so a crowd of the same power takes turns. Yields.
function ArenaStore.near(store: Store, power: number, up: boolean): { Near }
	local base = ArenaConfig.POWER_STEP
	local step = math.floor(math.log(math.max(power, 1), base))
	local rows = rowsOf(store, `Power/{step}/{up}`, function()
		local start = math.floor(base ^ (step + store.random:NextNumber()))
		local tie = store.random:NextInteger(0, ArenaConfig.TIES - 1)
		return store.backend.from(POWER, valueOf(start, tie), up, ArenaConfig.NEAR_ROWS)
	end)
	dropLeft(store)
	local near: { Near } = {}
	for _, row in rows or {} do
		if store.here[row.userId] == nil then
			table.insert(near, { userId = row.userId, power = row.points })
		end
	end
	for userId, entry in store.here do
		table.insert(near, { userId = userId, power = entry.power })
	end
	return near
end

-- The season's ladder, highest first; nil if it can't be read. Yields.
function ArenaStore.top(store: Store, season: number): { Row }?
	local rows = rowsOf(store, `{season}/Top`, function()
		return store.backend.top(season, ArenaConfig.LADDER_SIZE)
	end)
	if rows == nil then
		return nil
	end
	local merged = withHere(store, season, rows)
	return table.move(merged, 1, math.min(#merged, ArenaConfig.LADDER_SIZE), 1, {})
end

-- These players' cards, read all at once as far as the server's reads allow. Players without a card aren't in
-- it. Yields.
function ArenaStore.getCards(store: Store, userIds: { number }): { [number]: Card }
	for userId, kept in store.cards do
		if store.now() - kept.again >= ArenaConfig.CARD_KEEP then
			store.cards[userId] = nil
		end
	end
	local waiting = 0
	for _, userId in userIds do
		local kept = store.cards[userId]
		if store.here[userId] or (kept and store.now() < kept.again) or not store.backend.canRead() then
			continue
		end
		waiting += 1
		task.spawn(function()
			local ok, raw = try(`reading {userId}'s card`, function()
				return store.backend.getCard(userId)
			end)
			local card = if ok then ArenaTeams.cleanCard(raw) else nil
			store.cards[userId] = {
				-- An old card is better than none.
				card = card or (if kept and not ok then kept.card else nil),
				again = store.now() + (if card
					then ArenaConfig.CARD_KEEP
					elseif ok then ArenaConfig.ROWS_KEEP
					else ArenaConfig.RETRY_AFTER),
			}
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
	local cards: { [number]: Card } = {}
	for _, userId in userIds do
		local entry = store.here[userId]
		local kept = store.cards[userId]
		cards[userId] = if entry then entry.card elseif kept then kept.card else nil :: any
	end
	return cards
end

-- Takes a player off the season's ladder and the power ladder and deletes their card and the attacks waiting for them (a cheater, or a
-- request to be forgotten).
-- Playing again puts them back. Returns whether all of it went. Yields.
function ArenaStore.forget(store: Store, season: number, userId: number): boolean
	local ladder = try(`removing {userId} from the ladder`, function()
		store.backend.removeValue(season, userId)
	end)
	local power = try(`removing {userId}'s power`, function()
		store.backend.removeValue(POWER, userId)
	end)
	local card = try(`deleting {userId}'s card`, function()
		store.backend.removeCard(userId)
	end)
	local attacks = try(`deleting the attacks on {userId}`, function()
		store.backend.removeAttacks(userId)
	end)
	store.here[userId] = nil
	store.cards[userId] = nil
	for _, kept in store.rows do
		for index = #kept.rows, 1, -1 do
			if kept.rows[index].userId == userId then
				table.remove(kept.rows, index)
			end
		end
	end
	return ladder and power and card and attacks
end

return ArenaStore
