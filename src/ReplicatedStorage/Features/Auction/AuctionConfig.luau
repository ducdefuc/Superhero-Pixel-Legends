--!strict
return {
	LEVEL = 30,
	-- The times a seller can pick for an auction, in seconds: whole minutes under an hour, whole hours from there
	-- (AuctionRules.lasts says them on the screens).
	DURATIONS = { 900, 1800, 3600, 21600, 43200 },
	-- The one picked to begin with.
	DURATION = 3600,
	-- What RELIST uses for mail from before sellers could pick: every auction was this long.
	OLD_DURATION = 43200,
	EXTEND = 30,
	MIN_RAISE = 5,
	QUICK_RAISE = 10,
	CUT = 5,
	MAX_PRICE = 1000000000,
	FREE = 1,
	MAX_SLOTS = 10,
	BASE = 200,
	PER_PLAYER = 5,
	CAP = 3000,
	PAGE = 20,
	LOGS = 50,
	REFRESH = 3,
	BID_GAP = 0.5,
	SWEEP = 10,
	RECOVERY = 60,
	RECOVERY_BATCH = 25,
	POLL = 2,
	FEED_LIFE = 120,
	POPULATION = 60,
	-- A day more than the longest auction.
	INDEX_TTL = 86400 + 43200,
	WRITE_WAIT = 25,
	PUBLISH_WAIT = 60,
	STORE = "AuctionHouse_v1",
	FILTERS = { "ALL", "GEAR", "HEROES", "PETS", "ITEMS" },
	TABS = { "AUCTIONS", "CURRENT BIDS", "SELL", "MY LISTINGS", "MAIL", "LOGS", "HOW TO" },
}
