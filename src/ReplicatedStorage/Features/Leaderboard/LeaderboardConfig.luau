--!strict
-- The leaderboards' numbers (docs/LEADERBOARD.md): the seven boards, their stores and how often scores
-- are sent and read. The timings are Claude's proposals.

export type Board = {
	id: string,
	-- The board's button and heading.
	title: string,
}

local LeaderboardConfig = {
	-- In the order the page lists them.
	BOARDS = {
		{ id = "Power", title = "TEAM POWER" },
		{ id = "Level", title = "PLAYER LEVEL" },
		{ id = "Wave", title = "BEST WAVE" },
		{ id = "Hero", title = "STRONGEST HEROES" },
		{ id = "Summons", title = "SUMMONS" },
		{ id = "Playtime", title = "PLAYTIME" },
		{ id = "Vip", title = "VIP LEVEL" },
	} :: { Board },
	-- The VIP scores of players with HIDE MY VIP on. Not a board anyone can open: for admins its rows stand on the
	-- VIP board (LeaderboardStore.vipRows).
	HIDDEN_VIP = "HiddenVip",

	-- One OrderedDataStore per board (this and the board's id), and one DataStore for the players'
	-- cards. A new name starts every board over.
	STORE = "Leaderboard_v1_",
	CARDS_STORE = "Leaderboard_v1_Cards",

	-- Places on a board (OrderedDataStore pages hold at most 100), and rows sent at a time.
	SIZE = 100,
	PAGE = 20,

	-- Seconds between sending a player's scores while they play, and at least this long between
	-- sends because they opened the page. Their own row on this server is worked out again at most
	-- every NOTE_GAP.
	POST_EVERY = 300,
	ASK_POST_GAP = 60,
	NOTE_GAP = 5,
	-- HIDE MY VIP sends the player's card and scores at once, but at most this often.
	RESEND_GAP = 10,

	-- Seconds a server keeps a board and a card before reading them again. A read that failed isn't
	-- tried again for RETRY_AFTER.
	BOARD_KEEP = 120,
	CARD_KEEP = 600,
	RETRY_AFTER = 10,
	-- Cards aren't read while the server has fewer DataStore reads than this left, so saves never
	-- wait for the leaderboard.
	READ_RESERVE = 40,

	-- Requests a player can make a second before the server says no.
	REQUESTS_PER_SECOND = 10,
	-- How long a closing server waits for scores still being sent.
	CLOSE_WAIT = 20,
}

return LeaderboardConfig
