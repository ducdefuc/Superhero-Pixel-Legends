--!strict
-- The arena's numbers (docs/ARENA.md): when seasons run, tickets, what rivals are worth, the ranks and
-- their rewards, the Monday chest and the token shop. Everything but the owner's decisions listed there is
-- Claude's proposal. Points, rewards and prices only change between seasons.

-- What a reward or a shop item gives: any of these, missing means none. `skin` arrives as a sealed copy.
export type Prize = {
	tokens: number?,
	skin: string?,
	mythicTokens: number?,
	luckyRecruits: number?,
	eggs: number?,
	gems: number?,
	ore: number?,
	emblemTokens: number?,
	largeScrolls: number?,
}

export type Tier = "Safe" | "Even" | "Risky"

-- What beating a rival gives, and how strong its team is against the player's best: a share of its power
-- from `low` to `high`. Rivals are only ever players (owner, 2026-12-27).
export type TierRules = { points: number, tokens: number, low: number, high: number }

export type Rank = {
	id: string,
	name: string,
	-- The points it starts at.
	from: number,
	color: Color3,
	-- Claimed once a season, after reaching it.
	reward: Prize,
	-- The Monday chest of a player on this rank.
	chest: Prize,
}

-- Something in the token shop, `limit` times a season, or a week with `weekly`.
export type Item =
	{ id: string, name: string, about: string, prize: Prize, cost: number, weekly: boolean, limit: number }

-- Tickets for Robux: a developer product (0: not on sale yet).
export type TicketPack = { id: string, tickets: number, price: number, productId: number, tag: string? }

local DAY = 24 * 60 * 60
local WEEK = 7 * DAY

local ArenaConfig = {
	-- When season 1 started, in seconds (os.time): Monday 2026-12-28, 00:00 UTC. The arena is open to everyone since
	-- (owner, 2026-12-28). Every season counts from it, so it never changes again: moving it would shift the weeks and
	-- the ladder under everyone's points (docs/ARENA.md, "Opening it").
	SEASON_ONE = 1798416000 :: number?,
	-- The Monday the test seasons before it counted from. Only tests go there now.
	TEST_FROM = 1797811200,
	DAY = DAY,
	WEEK = WEEK,
	SEASON_WEEKS = 4,

	-- Tickets held at most, and the seconds until one comes back.
	TICKETS = 5,
	TICKET_SECONDS = 2 * 60 * 60,
	-- More of them for Robux (owner, 2026-12-27: "monetize that as well, when people run out"), as often as a player
	-- likes. They go with the event's (SaveData.arenaTickets). A new price is changed here and on Roblox.
	TICKET_PACKS = {
		{ id = "Tickets5", tickets = 5, price = 49, productId = 3753849536 },
		{ id = "Tickets15", tickets = 15, price = 129, productId = 3753849560, tag = "POPULAR" },
		{ id = "Tickets40", tickets = 40, price = 299, productId = 3753849582, tag = "BEST VALUE" },
	} :: { TicketPack },

	-- The three rivals, easiest first.
	TIERS = { "Safe", "Even", "Risky" } :: { Tier },
	RULES = {
		Safe = { points = 20, tokens = 20, low = 0.7, high = 0.85 },
		Even = { points = 30, tokens = 30, low = 0.9, high = 1.05 },
		Risky = { points = 45, tokens = 40, low = 1.1, high = 1.25 },
	} :: { [Tier]: TierRules },
	-- SAFE after LOSSES_FOR_HELP losses in a row.
	LOSSES_FOR_HELP = 2,
	HELP = { low = 0.55, high = 0.7 },
	LOSS_POINTS = 10,
	LOSS_TOKENS = 10,
	-- Seconds between two NEW RIVALS.
	REFRESH_SECONDS = 10 * 60,
	-- Players fought lately who don't come up again.
	RECENT = 6,

	-- Defense: what holding an attack pays and how many times a day, attacks kept in the LOG, and free
	-- REVENGE fights a day.
	HOLD_TOKENS = 5,
	HOLDS_A_DAY = 10,
	LOG_SIZE = 20,
	REVENGES_A_DAY = 1,

	-- Ranks, lowest first (the owner's names, 2026-12-27). Everyone starts every season on the first one with 0
	-- points, whatever they reached before and however strong they are (owner, 2026-12-27).
	RANKS = {
		{
			id = "Bronze",
			name = "BRONZE",
			from = 0,
			color = Color3.fromRGB(205, 127, 72),
			reward = { tokens = 50 },
			chest = { tokens = 60, eggs = 1 },
		},
		{
			id = "Silver",
			name = "SILVER",
			from = 200,
			color = Color3.fromRGB(186, 198, 216),
			reward = { tokens = 100, eggs = 3 },
			chest = { tokens = 90, eggs = 2 },
		},
		{
			id = "Gold",
			name = "GOLD",
			from = 500,
			color = Color3.fromRGB(255, 200, 56),
			reward = { tokens = 150, emblemTokens = 200, luckyRecruits = 1 },
			chest = { tokens = 120, eggs = 2, emblemTokens = 50 },
		},
		{
			id = "Diamond",
			name = "DIAMOND",
			from = 900,
			color = Color3.fromRGB(92, 214, 255),
			reward = { tokens = 200, mythicTokens = 1, luckyRecruits = 2 },
			chest = { tokens = 160, eggs = 3, emblemTokens = 75 },
		},
		{
			id = "Master",
			name = "MASTER",
			from = 1400,
			color = Color3.fromRGB(190, 92, 255),
			reward = { tokens = 300, mythicTokens = 2, luckyRecruits = 3 },
			chest = { tokens = 200, eggs = 3, emblemTokens = 100 },
		},
		{
			id = "Challenger",
			name = "CHALLENGER",
			from = 2000,
			color = Color3.fromRGB(64, 128, 255),
			-- And the season's skin (SKINS).
			reward = { tokens = 400, mythicTokens = 3, luckyRecruits = 5 },
			chest = { tokens = 250, eggs = 5, emblemTokens = 150 },
		},
	} :: { Rank },
	-- The places of the season's ladder.
	LADDER_SIZE = 100,
	-- The skin CHALLENGER's reward has, by season (its id in SkinDefinitions). One that isn't there yet is a
	-- placeholder: a black shape on the screens, and the reward waits. A test season shows season 1's.
	SKINS = { "GodKillerSecret" } :: { string },

	-- Fights in a week that earn its chest.
	CHEST_FIGHTS = 5,

	SHOP = {
		{
			id = "Mythic",
			name = "ANY MYTHIC",
			about = "10 TOKENS TO CRAFT ONE",
			prize = { mythicTokens = 10 },
			cost = 3500,
			weekly = false,
			limit = 1,
		},
		{
			id = "Lucky",
			name = "LUCKY RECRUIT",
			about = "1 INFINITY RECRUIT",
			prize = { luckyRecruits = 1 },
			cost = 150,
			weekly = true,
			limit = 2,
		},
		{
			id = "Egg",
			name = "PET EGG",
			about = "HATCH IT IN PETS",
			prize = { eggs = 1 },
			cost = 100,
			weekly = true,
			limit = 5,
		},
		{
			id = "Emblems",
			name = "100 EMBLEM TOKENS",
			about = "FOR HERO EMBLEMS",
			prize = { emblemTokens = 100 },
			cost = 60,
			weekly = true,
			limit = 5,
		},
		{
			id = "Scrolls",
			name = "10 LARGE SCROLLS",
			about = "HERO XP",
			prize = { largeScrolls = 10 },
			cost = 60,
			weekly = true,
			limit = 5,
		},
		{
			id = "Ore",
			name = "1,000 ORE",
			about = "POWER UP YOUR GEAR",
			prize = { ore = 1000 },
			cost = 60,
			weekly = true,
			limit = 5,
		},
		{
			id = "Gems",
			name = "10,000 GEMS",
			about = "RECRUIT HEROES",
			prize = { gems = 10000 },
			cost = 40,
			weekly = true,
			limit = 5,
		},
	} :: { Item },

	-- A fight: seconds before it starts, how long it lasts at most, and how long its result waits for a tap.
	INTRO_SECONDS = 2,
	FIGHT_SECONDS = 90,
	-- Every hero's health in a fight is times this, on both teams (owner, 2026-12-28: "why are fights so quick? maybe we
	-- should scale hp"). Heroes' numbers are made for beating waves, so without it a team fell in about 10 seconds. The
	-- 2 is Claude's, from tools/arena/fight_length.luau: about 20 seconds, and the same chances to win.
	HEALTH = 2,
	RESULT_SECONDS = 45,

	-- One OrderedDataStore a season (this and the season's number) and one for power, one DataStore for the defense cards and one for
	-- attacks on players who aren't on the attacker's server. A new name starts everyone over.
	LADDER_STORE = "Arena_v1_Season",
	CARDS_STORE = "Arena_v1_Cards",
	ATTACKS_STORE = "Arena_v1_Attacks",
	-- The tie-breakers players on the same points can have on the ladder (ArenaStore).
	TIES = 10000,
	-- Seconds between two looks for attacks from other servers, and the least when the player opens the arena.
	ATTACKS_EVERY = 300,
	ATTACKS_GAP = 30,
	-- Everyone's power, whatever the season: rivals are looked up on it.
	POWER_STORE = "Arena_v1_Power",
	-- With nobody in a tier's range the nearest player stands in, never one stronger than this share of the player's
	-- power.
	FARTHEST = 1.6,
	-- Players read at a time for that (100 is Roblox's most), and the cards tried for one place at most.
	NEAR_ROWS = 100,
	CARDS_TRIED = 10,
	-- A read is kept for everyone looking within this step of power.
	POWER_STEP = 1.06,
	-- Seconds a server keeps ladder rows and cards before reading them again, and before trying a failed read
	-- again.
	ROWS_KEEP = 120,
	CARD_KEEP = 600,
	RETRY_AFTER = 15,
	-- The least seconds between sending a player's defense card, except as they leave.
	CARD_GAP = 60,
	-- Cards aren't read while the server has fewer DataStore reads than this left, so saves never wait.
	READ_RESERVE = 40,
	-- The same for the ladder's own reads, and how many of those a server gets a minute, and more for each player.
	LIST_RESERVE = 3,
	LISTS_A_MINUTE = 20,
	LISTS_PER_PLAYER = 4,
	-- Rows of the ladder sent at a time.
	LADDER_PAGE = 20,
	-- Requests a player can make a second, and taps during a fight.
	REQUESTS_PER_SECOND = 5,
	TAPS_PER_SECOND = 20,
	-- How long a closing server waits for cards and points still being sent.
	CLOSE_WAIT = 20,
}

return ArenaConfig
