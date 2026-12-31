--!strict
-- The durable per-lot record is authoritative, even after a long shutdown.
-- MemoryStore holds only a compact searchable index and a short change feed.
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local C = require(RS.Features.Auction.AuctionConfig)
local Rules = require(RS.Features.Auction.AuctionRules)
local T = require(RS.Features.Auction.AuctionTypes)
type Lot = T.Lot
local Store = {}
local function retry(fn: () -> any): any
	local err
	for attempt = 1, 3 do
		local ok, value = pcall(fn)
		if ok then
			return value
		end
		err = value
		if attempt < 3 then
			task.wait(0.3 * 2 ^ (attempt - 1))
		end
	end
	error(tostring(err))
end
-- Names are resolved in batches only for the page being viewed. Do not
-- replicate private inventory identifiers, bid receipts or previous wearers.
local function pack(l: Lot)
	local i = l.item
	return Http:JSONEncode({
		l.seller,
		i.kind,
		i.id,
		i.count,
		i.quality or -1,
		i.rank or 0,
		l.start,
		l.bid,
		l.buyer,
		l.bids,
		l.ends,
		l.version,
		i.rolls or false,
	})
end
local function unpackLot(id: string, value: string): Lot
	local v = Http:JSONDecode(value)
	return {
		id = id,
		seller = v[1],
		item = {
			kind = v[2],
			id = v[3],
			key = id,
			count = v[4],
			quality = if v[5] >= 0 then v[5] else nil,
			rank = v[6],
			-- (Listings from before pieces had rolls have none.)
			rolls = v[13] or nil,
		},
		start = v[7],
		bid = v[8],
		buyer = v[9],
		bids = v[10],
		ends = v[11],
		version = v[12],
		token = "",
		at = 0,
		state = "Live",
	}
end
function Store.standIn()
	local db: any = { lots = {}, index = {}, feed = {}, sequence = 0, players = 1 }
	local deadlines = {}
	function db.schedule(id, at)
		deadlines[id] = at
	end
	function db.retire(id)
		deadlines[id] = nil
	end
	function db.overdue(now)
		local ids = {}
		for id, at in deadlines do
			if at <= now then
				table.insert(ids, id)
			end
		end
		return ids
	end
	function db.atomic(id, fn)
		local value = fn(db.lots[id])
		if value then
			db.lots[id] = value
		end
		return db.lots[id]
	end
	function db.admit(id, now)
		local n = 0
		for _ in db.index do
			n += 1
		end
		if n >= Rules.cap(db.players) then
			return false
		end
		db.index[id] = { ends = now + C.PUBLISH_WAIT }
		return true
	end
	function db.publish(row)
		local old = db.index[row.id]
		if row.state == "Live" and (not old or old.version and old.version > row.version) then
			return
		end
		local update = if row.state == "Live" then unpackLot(row.id, pack(row)) else nil
		db.index[row.id] = update
		db.sequence += 1
		db.feed[db.sequence] = { id = row.id, row = update }
	end
	function db.scan(before)
		local rows = {}
		for id, r in db.index do
			if not before or r.ends <= before then
				rows[id] = r
			end
		end
		return rows
	end
	function db.changes(n)
		local list = {}
		for i = n + 1, db.sequence do
			if not db.feed[i] then
				return nil
			end
			table.insert(list, db.feed[i])
		end
		return list
	end
	function db.cursor()
		return db.sequence
	end
	return db
end
function Store.roblox()
	local memory = game:GetService("MemoryStoreService")
	local db: any = {}
	local lots = game:GetService("DataStoreService"):GetDataStore(C.STORE)
	local index = memory:GetSortedMap(C.STORE .. "Index")
	local feed = memory:GetSortedMap(C.STORE .. "Changes")
	local counts = memory:GetSortedMap(C.STORE .. "Population")
	local meta = memory:GetHashMap(C.STORE .. "Meta")
	-- Durable wakeups survive a shutdown longer than the MemoryStore TTL.
	-- A late bid can extend the deadline. check() always reads the actual lot.
	local deadlines = game:GetService("DataStoreService"):GetOrderedDataStore(C.STORE .. "Deadlines")
	function db.schedule(id, at)
		retry(function()
			deadlines:SetAsync(id, at)
			return true
		end)
	end
	function db.retire(id)
		deadlines:RemoveAsync(id)
	end
	function db.overdue(now)
		local elected = meta:UpdateAsync("Recovery", function(old)
			if old and old > now then
				return nil
			end
			return now + C.RECOVERY
		end, C.RECOVERY * 2)
		local ids = {}
		if elected then
			local page = deadlines:GetSortedAsync(true, C.RECOVERY_BATCH, 1, now)
			for _, entry in page:GetCurrentPage() do
				table.insert(ids, entry.key)
			end
		end
		return ids
	end
	local function range(map: MemoryStoreSortedMap, after: number?, before: number?)
		local all = {}
		local lower: any = if after then { sortKey = after } else nil
		repeat
			local batch = retry(function()
				return map:GetRangeAsync(
					Enum.SortDirection.Ascending,
					200,
					lower,
					if before then { sortKey = before + 1 } else nil
				)
			end)
			for _, entry in batch do
				table.insert(all, entry)
			end
			if #batch < 200 then
				break
			end
			lower = { key = batch[#batch].key, sortKey = batch[#batch].sortKey }
		until false
		return all
	end
	function db.atomic(id, fn)
		return retry(function()
			local observed
			local written = lots:UpdateAsync(id, function(old)
				observed = old
				return fn(old)
			end)
			return written or observed
		end)
	end
	-- Only one server needs to scan the global expiry queue at a time.
	function db.takeSweep()
		return meta:UpdateAsync("Sweeper", function(old)
			if old and old > os.time() then
				return nil
			end
			return os.time() + C.SWEEP
		end, C.SWEEP * 2) ~= nil
	end
	function db.presence(n)
		counts:SetAsync(game.JobId, n, C.POPULATION * 2, 0)
	end
	local cap, checked = C.BASE, 0
	function db.admit(id, now)
		if now >= checked + C.POPULATION then
			local total = 0
			for _, entry in range(counts, nil, nil) do
				total += entry.value
			end
			cap, checked = Rules.cap(total), now
		end
		-- Optimistic admission. A generation change invalidates a concurrent size
		-- read. Short-lived reservations also cover a crash before index insertion.
		for _ = 1, 4 do
			local previous = meta:GetAsync("Admission")
			local size = index:GetSizeAsync()
			local version = if previous then previous.version else 0
			local admitted = meta:UpdateAsync("Admission", function(old)
				local current = old or { version = 0, leases = {} }
				if current.version ~= version then
					return nil
				end
				local used = size
				for k, expiry in current.leases do
					if expiry <= os.time() then
						current.leases[k] = nil
					else
						used += 1
					end
				end
				if used < cap then
					current.leases[id] = os.time() + C.PUBLISH_WAIT
				end
				current.version += 1
				return current
			end, C.INDEX_TTL)
			if admitted then
				if not admitted.leases[id] then
					return false
				end
				index:SetAsync(id, "", C.INDEX_TTL, now + C.PUBLISH_WAIT)
				pcall(function()
					meta:UpdateAsync("Admission", function(old)
						if not old then
							return nil
						end
						old.leases[id] = nil
						old.version += 1
						return old
					end, C.INDEX_TTL)
				end)
				return true
			end
		end
		return false
	end
	function db.publish(row)
		local value = ""
		if row.state == "Live" then
			value = pack(row)
			local updated = index:UpdateAsync(row.id, function(old)
				if old == nil or (old ~= "" and unpackLot(row.id, old).version > row.version) then
					return nil
				end
				return value, row.ends
			end, C.INDEX_TTL)
			if not updated then
				return
			end
		else
			index:RemoveAsync(row.id)
		end
		local seq = meta:UpdateAsync("Sequence", function(n)
			return (n or 0) + 1
		end, C.INDEX_TTL)
		-- A slower, older publisher may have been overtaken by a cancellation.
		if value ~= "" then
			value = index:GetAsync(row.id) or ""
		end
		feed:SetAsync(tostring(seq), { row.id, value }, C.FEED_LIFE, seq)
	end
	function db.cursor()
		return meta:GetAsync("Sequence") or 0
	end
	function db.changes(n)
		local changes = {}
		for _, entry in range(feed, n, nil) do
			if entry.sortKey ~= n + #changes + 1 then
				return nil
			end
			local id, v = entry.value[1], entry.value[2]
			table.insert(changes, { id = id, row = if v == "" then nil else unpackLot(id, v) })
		end
		return changes
	end
	function db.scan(before)
		local rows = {}
		for _, entry in range(index, nil, before) do
			rows[entry.key] = if entry.value == "" then { ends = entry.sortKey } else unpackLot(entry.key, entry.value)
		end
		return rows
	end
	return db
end

function Store.new(db: any, now: () -> number, send: (number, any) -> ())
	local store = { db = db }
	local function publish(row)
		local ok, err = pcall(retry, function()
			db.publish(row)
			return true
		end)
		if not ok then
			warn("[Auction] Index update delayed", err)
		end
	end
	local function notify(row)
		local msg = { kind = "Auction", result = row }
		send(row.seller, msg)
		if row.buyer ~= 0 then
			send(row.buyer, msg)
		end
	end
	function store.list(lot: Lot): boolean
		local ok, admitted = pcall(db.admit, lot.id, now())
		if not ok then
			-- No durable auction has been created. A leftover placeholder is swept.
			warn("[Auction] Reservation unavailable", admitted)
			return false
		end
		if not admitted then
			return false
		end
		-- The time the seller picked, counted from when it goes live.
		local lasts = lot.ends - lot.at
		db.schedule(lot.id, now() + lasts)
		local row = db.atomic(lot.id, function(old)
			if old or now() >= lot.ends then
				return nil
			end
			local fresh = table.clone(lot)
			fresh.at = now()
			fresh.ends = fresh.at + lasts
			return fresh
		end)
		if not row or row.state == "Aborted" then
			return false
		end
		publish(row)
		return true
	end
	function store.bid(id: string, user: number, amount: number, version: number, token: string)
		local reason, previous
		local row = db.atomic(id, function(old)
			if not old or old.state == "Aborted" then
				reason = "AUCTION UNAVAILABLE"
				return nil
			end
			if old.token == token then
				reason = nil
				return nil
			end
			local at = now()
			reason = Rules.canBid(old, user, amount, version, at)
			if reason then
				return nil
			end
			previous = old
			return Rules.bid(old, user, amount, token, at)
		end)
		if not row or row.token ~= token then
			return row, reason or "BID REFUSED"
		end
		publish(row)
		if previous and previous.buyer ~= 0 then
			send(previous.buyer, { kind = "Auction", refund = id, token = previous.token })
		end
		return row, nil
	end
	-- Reconciliation closes an ambiguous, interrupted operation atomically.
	-- Advancing the revision prevents a late write after a hold was returned.
	function store.check(id: string, hold: T.Hold?, cancel: number?, repair: boolean?)
		local changed = false
		local row = db.atomic(id, function(old)
			changed = false
			if not old then
				changed = true
				return { state = "Aborted", id = id }
			end
			if old.state ~= "Live" then
				return nil
			end
			local at = now()
			if old.ends <= at or (cancel == old.seller and old.bids == 0) then
				changed = true
				return Rules.finish(old, old.ends > at, at)
			end
			if hold and hold.pending and hold.version == old.version then
				changed = true
				local fenced = table.clone(old)
				fenced.version += 1
				return fenced
			end
			return nil
		end)
		if changed or repair then
			publish(row)
		end
		if changed and row.state ~= "Live" and row.state ~= "Aborted" then
			notify(row)
		end
		if (changed or repair) and row.state ~= "Live" then
			-- Failed removals are picked up by the next recovery scan.
			task.spawn(function()
				pcall(db.retire, id)
			end)
		end
		return row
	end
	function store.sweep()
		if db.takeSweep and not db.takeSweep() then
			return
		end
		local due = db.scan(now())
		local ok, overdue = pcall(db.overdue, now())
		if ok then
			for _, id in overdue do
				due[id] = true
			end
		else
			warn("[Auction] Deadline scan delayed", overdue)
		end
		for id in due do
			local checked, err = pcall(store.check, id, nil, nil, true)
			if not checked then
				warn("[Auction] Settlement delayed", err)
			end
		end
	end
	return store
end
return Store
