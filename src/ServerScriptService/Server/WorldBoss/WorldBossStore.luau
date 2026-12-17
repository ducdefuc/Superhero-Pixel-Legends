--!strict
-- The World Boss's shared state (docs/WORLD_BOSS.md, "What the engine needs"): every server's view
-- of one boss.
--
-- - The HP: one MemoryStore hash map item per window holding the damage dealt so far, added to
--   with UpdateAsync (it retries on a clash, so two servers never lose each other's hits). The
--   update that reaches his HP records the fall and its time.
-- - The leaderboard: a MemoryStore sorted map per window, the user id as key, the damage as sort
--   key, the name and damage in the value. Its top is read highest first.
-- - The result: a DataStore record per window (fell or escaped, the damage, the top 10's user ids),
--   written once by the first server that sees the window close, and kept for good, so a player
--   who comes back weeks later is still paid.
--
-- All of it goes through a backend: Roblox's stores (WorldBossStore.roblox) or the stand-in
-- (WorldBossStore.standIn), which keeps everything in this server's memory. Several stores made on
-- one stand-in act as several servers on one boss, for the headless tests. Studio always uses the
-- stand-in, so a playtest never writes a result the live game would read.

local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local Rules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)

-- A window's shared HP: his HP (set when the first hit lands), the damage dealt, and when damage
-- stopped counting early: `fellAt` when it reached the HP, `endedAt` when an admin ended it.
export type Total = {
	boss: string,
	hp: number,
	damage: number,
	fellAt: number?,
	endedAt: number?,
}

-- A leaderboard row.
export type Row = {
	userId: number,
	name: string,
	damage: number,
}

-- A window's result, kept for good.
export type Result = {
	window: number,
	boss: string,
	hp: number,
	damage: number,
	fell: boolean,
	-- When damage stopped counting.
	at: number,
	-- The top RESULT_TOP's user ids, highest damage first.
	top: { number },
	-- Snapshot for the final board once the live rows are retired.
	rows: { Row }?,
}

-- What the screen is sent (WorldBossService adds the player's own row).
export type State = {
	window: number,
	boss: string,
	hp: number,
	damage: number,
	fell: boolean,
	-- Whether damage still counts, when the boss escapes (1h alive timer), and when the next boss comes.
	open: boolean,
	escapesAt: number,
	endsAt: number,
	top: { Row },
}

-- Each call yields on the real stores and errors when they do; the store catches it.
export type Backend = {
	getTotal: (window: number) -> Total?,
	updateTotal: (window: number, transform: (old: Total?) -> Total?) -> Total?,
	updateRow: (window: number, userId: number, transform: (old: Row?) -> Row?) -> Row?,
	top: (window: number, count: number) -> { Row },
	cleanup: (window: number) -> (),
	getResult: (window: number) -> Result?,
	-- Writes the transform's record unless it returns nil; returns what's stored after.
	updateResult: (window: number, transform: (old: Result?) -> Result?) -> Result?,
}

export type Store = {
	backend: Backend,
	-- The time (os.time, or a test's clock).
	now: () -> number,
	-- Whether this is the stand-in (damage on it is marked `studio` in the save).
	standIn: boolean,
	results: { [number]: Result },
}

local WorldBossStore = {}

local function key(window: number): string
	return `w{window}`
end

-- Roblox's stores.
function WorldBossStore.roblox(): Backend
	local totals = MemoryStoreService:GetHashMap(Config.MEMORY_MAP)
	local results = DataStoreService:GetDataStore(Config.RESULTS_STORE)
	local function board(window: number): MemoryStoreSortedMap
		return MemoryStoreService:GetSortedMap(Config.BOARD_PREFIX .. window)
	end
	return {
		getTotal = function(window: number): Total?
			return totals:GetAsync(key(window))
		end,
		updateTotal = function(window: number, transform: (Total?) -> Total?): Total?
			return totals:UpdateAsync(key(window), transform, Config.KEEP_SECONDS)
		end,
		updateRow = function(window: number, userId: number, transform: (Row?) -> Row?): Row?
			local row = board(window):UpdateAsync(tostring(userId), function(old: Row?)
				local new = transform(old)
				if new == nil then
					return nil
				end
				return new, new.damage
			end, Config.KEEP_SECONDS)
			return row
		end,
		top = function(window: number, count: number): { Row }
			local rows = {}
			for _, item in board(window):GetRangeAsync(Enum.SortDirection.Descending, count) do
				local value = item.value
				if typeof(value) == "table" then
					table.insert(rows, value :: Row)
				end
			end
			return rows
		end,
		cleanup = function(window: number)
			local map = board(window)
			-- Keep the kill marker through the last possible fight on other servers.
			local remaining = Rules.windowEnd(window) + Config.LATE_SECONDS + Config.CLOSE_AFTER - os.time()
			if remaining <= 0 then
				totals:RemoveAsync(key(window))
			else
				totals:UpdateAsync(key(window), function(old)
					return old
				end, remaining)
			end
			while true do
				local rows = map:GetRangeAsync(Enum.SortDirection.Ascending, 25)
				for _, entry in rows do
					map:RemoveAsync(entry.key)
				end
				if #rows < 25 then
					break
				end
				task.wait(2)
			end
		end,
		getResult = function(window: number): Result?
			return (results:GetAsync(key(window)))
		end,
		updateResult = function(window: number, transform: (Result?) -> Result?): Result?
			local stored: Result? = nil
			results:UpdateAsync(key(window), function(old: Result?)
				local new = transform(old)
				stored = new or old
				return new
			end)
			return stored
		end,
	}
end

-- The stand-in: everything in this server's memory, nothing kept after it stops. Copies go in and
-- out, as they would through the real stores.
function WorldBossStore.standIn(): Backend
	local totals: { [number]: Total } = {}
	local boards: { [number]: { [number]: Row } } = {}
	local results: { [number]: Result } = {}
	return {
		getTotal = function(window: number): Total?
			local total = totals[window]
			return if total then table.clone(total) else nil
		end,
		updateTotal = function(window: number, transform: (Total?) -> Total?): Total?
			local old = totals[window]
			local new = transform(if old then table.clone(old) else nil)
			if new == nil then
				return nil
			end
			totals[window] = table.clone(new)
			return new
		end,
		updateRow = function(window: number, userId: number, transform: (Row?) -> Row?): Row?
			local rows = boards[window] or {}
			boards[window] = rows
			local old = rows[userId]
			local new = transform(if old then table.clone(old) else nil)
			if new == nil then
				return nil
			end
			rows[userId] = table.clone(new)
			return new
		end,
		top = function(window: number, count: number): { Row }
			local list = {}
			for _, row in boards[window] or {} do
				table.insert(list, table.clone(row))
			end
			table.sort(list, function(a, b)
				return a.damage > b.damage
			end)
			while #list > count do
				table.remove(list)
			end
			return list
		end,
		cleanup = function(window: number)
			-- Simulated time may still be inside a defeated window.
			boards[window] = nil
		end,
		getResult = function(window: number): Result?
			local result = results[window]
			return if result then table.clone(result) else nil
		end,
		updateResult = function(window: number, transform: (Result?) -> Result?): Result?
			local old = results[window]
			local new = transform(if old then table.clone(old) else nil)
			if new then
				results[window] = table.clone(new)
				return new
			end
			return if old then table.clone(old) else nil
		end,
	}
end

function WorldBossStore.new(backend: Backend, now: (() -> number)?, standIn: boolean?): Store
	return {
		backend = backend,
		now = now or os.time,
		standIn = standIn == true,
		results = {},
	}
end

-- Calls a backend function, catching the stores' errors (a busy store, a quota hit).
local function try<T>(label: string, fn: () -> T): (boolean, T?)
	local ok, value = pcall(fn)
	if not ok then
		warn(`[WorldBoss] {label} failed: {value}`)
		return false, nil
	end
	return true, value
end

-- The time damage stops counting in a window: when he fell, when an admin ended it, or his
-- 1-hour escape deadline plus LATE_SECONDS, whichever is first.
function WorldBossStore.stopsAt(window: number, total: Total?): number
	local stop = Rules.escapeAt(window) + Config.LATE_SECONDS
	if total then
		stop = math.min(stop, total.fellAt or math.huge, total.endedAt or math.huge)
	end
	return stop
end

local function emptyTotal(window: number): Total
	local boss = Rules.bossOf(window)
	return { boss = boss.id, hp = Rules.hpOf(boss), damage = 0 }
end

-- The shared state of a window, read from the stores (nil if they can't be read).
function WorldBossStore.state(store: Store, window: number, count: number?): State?
	local ok, total = try("reading the HP", function()
		return store.backend.getTotal(window)
	end)
	if not ok then
		return nil
	end
	local result = store.results[window]
	if not result and store.now() >= WorldBossStore.stopsAt(window, total) + Config.CLOSE_AFTER then
		result = WorldBossStore.result(store, window)
	end
	if result and result.rows then
		local final = {}
		for i, row in result.rows do
			if i > (count or Config.BOARD_SIZE) then
				break
			end
			table.insert(final, row)
		end
		return {
			window = window,
			boss = result.boss,
			hp = result.hp,
			damage = result.damage,
			fell = result.fell,
			open = false,
			escapesAt = Rules.escapeAt(window),
			endsAt = Rules.windowEnd(window),
			top = final,
		}
	end
	local okTop, top = try("reading the leaderboard", function()
		return store.backend.top(window, count or Config.BOARD_SIZE)
	end)
	local shown = total or emptyTotal(window)
	return {
		window = window,
		boss = shown.boss,
		hp = shown.hp,
		damage = shown.damage,
		fell = shown.fellAt ~= nil,
		open = store.now() < WorldBossStore.stopsAt(window, total),
		escapesAt = Rules.escapeAt(window),
		endsAt = Rules.windowEnd(window),
		top = if okTop and top then top else {},
	}
end

-- Adds a player's damage to a window's boss. Returns the damage accepted: all of it while he's up,
-- up to his HP left on the hit that fells him, 0 once damage stops counting or if the stores fail.
-- The caller adds the accepted damage to the player's save. Also returns the window's total as the
-- stores had it after (nil if they weren't asked or failed): the fight takes the HP left from it.
function WorldBossStore.addDamage(
	store: Store,
	window: number,
	userId: number,
	name: string,
	amount: number
): (number, Total?)
	amount = math.floor(amount)
	if amount <= 0 or store.results[window] then
		return 0, nil
	end
	local now = store.now()
	if now < Rules.windowStart(window) or now >= Rules.windowEnd(window) + Config.LATE_SECONDS then
		return 0, nil
	end
	local accepted = 0
	local seen: Total? = nil
	local ok = try("adding damage", function()
		return store.backend.updateTotal(window, function(old: Total?): Total?
			local total = old or emptyTotal(window)
			accepted = 0
			seen = table.clone(total)
			if now >= WorldBossStore.stopsAt(window, old) then
				return nil
			end
			accepted = math.min(amount, total.hp - total.damage)
			if accepted <= 0 then
				accepted = 0
				return nil
			end
			total.damage += accepted
			if total.damage >= total.hp then
				total.fellAt = now
			end
			seen = table.clone(total)
			return total
		end)
	end)
	if not ok then
		return 0, nil
	end
	if accepted <= 0 then
		return 0, seen
	end
	local added = accepted
	try("updating the leaderboard", function()
		return store.backend.updateRow(window, userId, function(old: Row?): Row?
			local row = old or { userId = userId, name = name, damage = 0 }
			row.name = name
			row.damage += added
			return row
		end)
	end)
	return accepted, seen
end

-- Admin mode: ends a window now. `fell` true: his HP drops to 0 (he falls); false: he escapes.
-- Returns whether it did (not if it had already stopped).
function WorldBossStore.endNow(store: Store, window: number, fell: boolean): boolean
	local now = store.now()
	local changed = false
	local ok = try("ending the window", function()
		return store.backend.updateTotal(window, function(old: Total?): Total?
			changed = false
			if now >= WorldBossStore.stopsAt(window, old) then
				return nil
			end
			local total = old or emptyTotal(window)
			if fell then
				total.damage = total.hp
				total.fellAt = now
			else
				total.endedAt = now
			end
			changed = true
			return total
		end)
	end)
	return ok and changed
end

-- A window's result: from this server's cache, else the DataStore, else (once the window can be
-- closed) written now from the shared state. Nil while it's still open, or if the stores fail.
-- Several servers closing one window at once all get the one record written first.
function WorldBossStore.result(store: Store, window: number): Result?
	local cached = store.results[window]
	if cached then
		return cached
	end
	local now = store.now()
	if now < Rules.windowStart(window) + Config.CLOSE_AFTER then
		return nil
	end
	-- While the window could still be open, ask the HP (MemoryStore) first, so paying doesn't read
	-- the DataStore every PAY_EVERY during a boss.
	if now < Rules.escapeAt(window) + Config.LATE_SECONDS + Config.CLOSE_AFTER then
		local okEarly, early = try("reading the HP", function()
			return store.backend.getTotal(window)
		end)
		if not okEarly or now < WorldBossStore.stopsAt(window, early) + Config.CLOSE_AFTER then
			return nil
		end
	end
	local okRead, saved = try("reading a result", function()
		return store.backend.getResult(window)
	end)
	if not okRead then
		return nil
	end
	if saved then
		store.results[window] = saved
		return saved
	end
	local okTotal, total = try("reading the HP", function()
		return store.backend.getTotal(window)
	end)
	if not okTotal then
		return nil
	end
	local stop = WorldBossStore.stopsAt(window, total)
	if now < stop + Config.CLOSE_AFTER then
		return nil
	end
	local okTop, rows = try("reading the leaderboard", function()
		return store.backend.top(window, Config.RESULT_TOP)
	end)
	if not okTop or rows == nil then
		return nil
	end
	local shown = total or emptyTotal(window)
	local top = {}
	for _, row in rows do
		table.insert(top, row.userId)
	end
	local new: Result = {
		window = window,
		boss = shown.boss,
		hp = shown.hp,
		damage = shown.damage,
		fell = shown.fellAt ~= nil,
		at = math.min(stop, Rules.escapeAt(window)),
		top = top,
		rows = rows,
	}
	local created = false
	local okWrite, stored = try("writing a result", function()
		return store.backend.updateResult(window, function(old: Result?): Result?
			created = old == nil
			if old then
				return nil
			end
			return new
		end)
	end)
	if not okWrite or stored == nil then
		return nil
	end
	store.results[window] = stored
	-- W12: only the winning writer reclaims shared memory. The original TTL
	-- remains the fallback if this server stops partway through cleanup.
	if created then
		task.spawn(function()
			try("cleaning up the settled window", function()
				store.backend.cleanup(window)
				return true
			end)
		end)
	end
	return stored
end

-- A user's final rank in a result (1 to RESULT_TOP), or nil.
function WorldBossStore.rankIn(result: Result, userId: number): number?
	return table.find(result.top, userId)
end

return WorldBossStore
