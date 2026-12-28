--!strict
-- The leaderboards every server shares (docs/LEADERBOARD.md, "How it works").
--
-- - A board: an OrderedDataStore with the user id as the key and the score (LeaderboardRules.scores)
--   as the value. It holds whole numbers only.
-- - The cards: a DataStore record per player with their name, picture, team and heroes
--   (LeaderboardRules.Card), so a row can show someone who's away.
-- - The HERO board ranks every player's every hero. Its store has each player's strongest, and the rest
--   come from the cards (heroRows).
--
-- A server keeps what it reads for a while (LeaderboardConfig), and always shows its own players with
-- their latest numbers. All of it goes through a backend: Roblox's stores (LeaderboardStore.roblox) or
-- the stand-in (LeaderboardStore.standIn), in this server's memory. Several stores made on one stand-in
-- act as several servers, for the headless tests. Studio always uses the stand-in, so a playtest's save
-- never reaches the real boards.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.Leaderboard.LeaderboardConfig)
local Rules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)

type Row = Rules.Row
type Scores = Rules.Scores
type Card = Rules.Card

-- Each call yields on the real stores and errors when they do; the store catches it.
export type Backend = {
	setScore: (board: string, userId: number, score: number) -> (),
	removeScore: (board: string, userId: number) -> (),
	-- The highest `count` scores, highest first.
	top: (board: string, count: number) -> { Row },
	setCard: (userId: number, card: Card) -> (),
	getCard: (userId: number) -> any,
	removeCard: (userId: number) -> (),
	-- Whether a card may be read now, without using up the reads that saves need.
	canRead: () -> boolean,
}

-- A player of this server: their latest numbers, and when they left (nil while they're here).
type Here = { scores: Scores, card: Card, cardSent: boolean, left: number? }

export type Store = {
	backend: Backend,
	-- The time (os.time, or a test's clock).
	now: () -> number,
	here: { [number]: Here },
	-- The scores of this server's players that the boards have, so only changes are sent.
	sent: { [number]: Scores },
	-- Players whose numbers are being sent, true if they changed meanwhile.
	sending: { [number]: boolean },
	boards: { [string]: { at: number, rows: { Row } } },
	reading: { [string]: boolean },
	-- Whether the HERO board's cards are being read.
	readingHeroes: boolean,
	-- When a board's last read failed.
	failed: { [string]: number },
	-- Cards read, by user id: nil in `card` if the player has none or the read failed. Read again
	-- from `again` on.
	cards: { [number]: { card: Card?, again: number } },
}

local LeaderboardStore = {}

-- Every score that's kept: the boards', and the hidden VIP one.
local SCORES: { string } = {}
for _, board in Config.BOARDS do
	table.insert(SCORES, board.id)
end
table.insert(SCORES, Config.HIDDEN_VIP)

-- Roblox's stores.
function LeaderboardStore.roblox(): Backend
	local boards: { [string]: OrderedDataStore } = {}
	for _, id in SCORES do
		boards[id] = DataStoreService:GetOrderedDataStore(Config.STORE .. id)
	end
	local cards = DataStoreService:GetDataStore(Config.CARDS_STORE)
	return {
		setScore = function(board: string, userId: number, score: number)
			boards[board]:SetAsync(tostring(userId), score)
		end,
		removeScore = function(board: string, userId: number)
			boards[board]:RemoveAsync(tostring(userId))
		end,
		top = function(board: string, count: number): { Row }
			local rows: { Row } = {}
			for _, entry in boards[board]:GetSortedAsync(false, count):GetCurrentPage() do
				local userId = tonumber(entry.key)
				if userId and typeof(entry.value) == "number" then
					table.insert(rows, { userId = userId, score = entry.value })
				end
			end
			return rows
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
		canRead = function(): boolean
			local left = DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead)
			return left > Config.READ_RESERVE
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

-- The stand-in: everything in this server's memory, nothing kept after it stops.
function LeaderboardStore.standIn(): Backend
	local boards: { [string]: { [number]: number } } = {}
	for _, id in SCORES do
		boards[id] = {}
	end
	local cards: { [number]: any } = {}
	return {
		setScore = function(board: string, userId: number, score: number)
			boards[board][userId] = score
		end,
		removeScore = function(board: string, userId: number)
			boards[board][userId] = nil
		end,
		top = function(board: string, count: number): { Row }
			return Rules.merge({}, boards[board], count)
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
		canRead = function(): boolean
			return true
		end,
	}
end

function LeaderboardStore.new(backend: Backend, now: (() -> number)?): Store
	return {
		backend = backend,
		now = now or os.time,
		here = {},
		sent = {},
		sending = {},
		boards = {},
		reading = {},
		readingHeroes = false,
		failed = {},
		cards = {},
	}
end

-- Calls a backend function, catching the stores' errors (a busy store, a quota hit).
local function try<T>(label: string, fn: () -> T): (boolean, T?)
	local ok, value = pcall(fn)
	if not ok then
		warn(`[Leaderboard] {label} failed: {value}`)
		return false, nil
	end
	return true, value
end

-- Takes a player's latest numbers: this server's boards show them at once, and `send` sends them on.
function LeaderboardStore.note(store: Store, userId: number, scores: Scores, card: Card)
	local before = store.here[userId]
	if before == nil or before.left then
		-- They may have played on another server since, so what was sent from here is out of date.
		store.sent[userId] = {}
	end
	store.here[userId] = { scores = scores, card = card, cardSent = false }
end

-- Whether a board has a row for this player, as far as this server knows.
local function hasRow(store: Store, userId: number, boardId: string): boolean
	local sent = store.sent[userId]
	if sent and sent[boardId] then
		return sent[boardId] > 0
	end
	local kept = store.boards[boardId]
	for _, row in if kept then kept.rows else {} do
		if row.userId == userId then
			return true
		end
	end
	return false
end

-- Sends what changed of a player's latest numbers: the card, so a row always has its name, then each
-- score. A score that's 0 now (a refunded VIP pass, or HIDE MY VIP) takes their row off the board. What fails is
-- sent again the next time. Returns whether the boards now have everything (false if another send is on its way: that
-- one takes the new numbers along). Yields.
function LeaderboardStore.send(store: Store, userId: number): boolean
	if store.sending[userId] ~= nil then
		store.sending[userId] = true
		return false
	end
	local complete = true
	repeat
		store.sending[userId] = false
		complete = true
		local entry = store.here[userId]
		local sent = store.sent[userId]
		if entry == nil or sent == nil then
			break
		end
		if not entry.cardSent then
			entry.cardSent = try(`sending {userId}'s card`, function()
				store.backend.setCard(userId, entry.card)
			end)
			complete = entry.cardSent
		end
		-- Someone hiding their VIP level is taken off its board once a visit, whether or not this server knows of a
		-- row there: an earlier try on another one may have failed.
		local hiding = (entry.scores[Config.HIDDEN_VIP] or 0) > 0
		for _, id in SCORES do
			local score = entry.scores[id] or 0
			if score > 0 and score ~= sent[id] then
				local ok = try(`sending {userId}'s {id} score`, function()
					store.backend.setScore(id, userId, score)
				end)
				if ok then
					sent[id] = score
				end
				complete = complete and ok
			elseif score <= 0 and (hasRow(store, userId, id) or (id == "Vip" and hiding and sent[id] ~= 0)) then
				local ok = try(`taking {userId} off the {id} board`, function()
					store.backend.removeScore(id, userId)
				end)
				if ok then
					sent[id] = 0
				end
				complete = complete and ok
			end
		end
	until not store.sending[userId]
	store.sending[userId] = nil
	return complete
end

-- Whether any numbers are on their way, for a closing server to wait on.
function LeaderboardStore.isSending(store: Store): boolean
	return next(store.sending) ~= nil
end

-- The player left. Their last numbers stay on this server's boards until every board read before they
-- were sent is read again.
function LeaderboardStore.left(store: Store, userId: number)
	local entry = store.here[userId]
	if entry then
		entry.left = store.now()
	end
end

local function dropLeft(store: Store)
	for userId, entry in store.here do
		if entry.left and store.now() - entry.left >= Config.BOARD_KEEP and store.sending[userId] == nil then
			store.here[userId] = nil
			store.sent[userId] = nil
		end
	end
end

-- A board's rows, highest first, with this server's players at their latest scores; nil if it can't
-- be read. An old copy stands in for a read that fails. Also the score below which players may be
-- missing (Rules.floor). Yields when the kept one is too old.
function LeaderboardStore.rows(store: Store, boardId: string): ({ Row }?, number)
	local kept = store.boards[boardId]
	local failed = store.failed[boardId]
	if store.reading[boardId] then
		-- Someone else's request is reading it.
		while store.reading[boardId] do
			task.wait()
		end
	elseif
		(kept == nil or store.now() - kept.at >= Config.BOARD_KEEP)
		and (failed == nil or store.now() - failed >= Config.RETRY_AFTER)
	then
		store.reading[boardId] = true
		local ok, rows = try(`reading the {boardId} board`, function()
			return store.backend.top(boardId, Config.SIZE)
		end)
		store.reading[boardId] = nil
		if ok and rows then
			store.boards[boardId] = { at = store.now(), rows = rows }
			store.failed[boardId] = nil
		else
			store.failed[boardId] = store.now()
		end
	end
	local board = store.boards[boardId]
	if board == nil then
		return nil, 0
	end
	dropLeft(store)
	local here: { [number]: number } = {}
	for userId, entry in store.here do
		here[userId] = entry.scores[boardId]
	end
	return Rules.merge(board.rows, here, Config.SIZE), Rules.floor(board.rows, Config.SIZE)
end

-- The VIP board for those who see hidden levels (VipPrivacy.sees): with the players who hide theirs; nil if it can't
-- be read. Yields.
function LeaderboardStore.vipRows(store: Store): { Row }?
	local shown = LeaderboardStore.rows(store, "Vip")
	local hiding = LeaderboardStore.rows(store, Config.HIDDEN_VIP)
	if shown == nil then
		return nil
	end
	local more: { [number]: number } = {}
	for _, row in hiding or {} do
		more[row.userId] = row.score
	end
	-- One who just showed theirs again may still have a hidden row.
	for _, row in shown do
		more[row.userId] = nil
	end
	return Rules.merge(shown, more, Config.SIZE)
end

-- A player's own latest score on a board, nil if this server doesn't have their numbers.
function LeaderboardStore.scoreOf(store: Store, userId: number, boardId: string): number?
	local entry = store.here[userId]
	return if entry then entry.scores[boardId] else nil
end

-- The cards this server has of these players, and the players whose cards it should read.
function LeaderboardStore.known(store: Store, userIds: { number }): ({ [number]: Card }, { number })
	local cards: { [number]: Card } = {}
	local missing: { number } = {}
	for _, userId in userIds do
		local entry = store.here[userId]
		local kept = store.cards[userId]
		if entry then
			cards[userId] = entry.card
		else
			if kept and kept.card then
				cards[userId] = kept.card
			end
			if kept == nil or store.now() >= kept.again then
				table.insert(missing, userId)
			end
		end
	end
	return cards, missing
end

-- Reads these players' cards, all at once, as far as the server's reads allow. Yields.
function LeaderboardStore.readCards(store: Store, userIds: { number })
	-- Cards nobody asked for in a long time go.
	for userId, kept in store.cards do
		if store.now() - kept.again >= Config.CARD_KEEP then
			store.cards[userId] = nil
		end
	end
	local waiting = 0
	for _, userId in userIds do
		if not store.backend.canRead() then
			break
		end
		waiting += 1
		task.spawn(function()
			local ok, raw = try(`reading {userId}'s card`, function()
				return store.backend.getCard(userId)
			end)
			local kept = store.cards[userId]
			local card = if ok then Rules.cleanCard(raw) else nil
			store.cards[userId] = {
				-- An old card is better than none.
				card = card or (if kept and not ok then kept.card else nil),
				again = store.now()
					+ (if card then Config.CARD_KEEP elseif ok then Config.BOARD_KEEP else Config.RETRY_AFTER),
			}
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
end

-- The HERO board: the strongest heroes of the whole game, several of one player's if they have them; nil
-- if it can't be read. Its players are on the "Hero" board too, since their strongest hero is at least
-- as high. So it reads their cards from the top down, until nobody further down can have a hero that
-- gets in. Yields.
function LeaderboardStore.heroRows(store: Store): { Row }?
	while store.readingHeroes do
		-- Someone else's request is reading the cards.
		task.wait()
	end
	store.readingHeroes = true
	local players, floor = LeaderboardStore.rows(store, "Hero")
	local top: { Row } = {}
	for start = 1, if players then #players else 0, Config.PAGE do
		local some: { Row } = {}
		local userIds: { number } = {}
		for index = start, math.min(start + Config.PAGE - 1, #(players :: { Row })) do
			local row = (players :: { Row })[index]
			table.insert(some, row)
			table.insert(userIds, row.userId)
		end
		local cards, missing = LeaderboardStore.known(store, userIds)
		if #missing > 0 then
			LeaderboardStore.readCards(store, missing)
			cards = LeaderboardStore.known(store, userIds)
		end
		top = Rules.addHeroes(top, some, cards, floor, Config.SIZE)
		local after = (players :: { Row })[start + Config.PAGE]
		if after and #top >= Config.SIZE and top[Config.SIZE].score > after.score then
			break
		end
	end
	store.readingHeroes = false
	return if players then top else nil
end

-- Whether the player is in this server or on a board it has read, so their card may be asked for. The hidden VIP
-- scores only count for someone who sees them (`sees`).
function LeaderboardStore.listed(store: Store, userId: number, sees: boolean?): boolean
	if store.here[userId] then
		return true
	end
	for id, board in store.boards do
		if id == Config.HIDDEN_VIP and not sees then
			continue
		end
		for _, row in board.rows do
			if row.userId == userId then
				return true
			end
		end
	end
	return false
end

-- Takes a player off every board and deletes their card. Playing again puts them back. Other servers
-- stop showing them within BOARD_KEEP. Returns whether all of it went. Yields.
function LeaderboardStore.forget(store: Store, userId: number): boolean
	local complete = true
	for _, id in SCORES do
		local ok = try(`removing {userId} from the {id} board`, function()
			store.backend.removeScore(id, userId)
		end)
		complete = complete and ok
		local kept = store.boards[id]
		if kept then
			for index = #kept.rows, 1, -1 do
				if kept.rows[index].userId == userId then
					table.remove(kept.rows, index)
				end
			end
		end
	end
	local ok = try(`deleting {userId}'s card`, function()
		store.backend.removeCard(userId)
	end)
	store.here[userId] = nil
	store.sent[userId] = nil
	store.cards[userId] = nil
	return complete and ok
end

return LeaderboardStore
