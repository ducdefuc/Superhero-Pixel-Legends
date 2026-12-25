--!strict
-- The World Boss's numbers (docs/WORLD_BOSS.md). The owner decided the HP and the rewards
-- (2026-12-14): the bags, the top 10's extras, what a bag gives and the piece's odds are the
-- owner's screenshot's. The clock, the store's timings and the leaderboard's size are Claude's
-- proposals. The fight's numbers (W5) are W1's (tools/world_boss/boss_plan.py), approved with the kits.

local Config = {
	-- A boss's window: 4 hours on UTC (00:00, 04:00, ... 20:00). Each boss stays alive for
	-- ALIVE_SECONDS (1 hour): if not defeated in time, he escapes and rewards are paid out.
	WINDOW_SECONDS = 4 * 3600,
	ALIVE_SECONDS = 3600,
	DAY_SECONDS = 24 * 3600,

	-- Each boss's HP, set when his window starts: a change takes effect from the next boss. The
	-- owner scales it by hand over time.
	HP = {
		Galaxus = 25_000_000_000,
		Infinity = 25_000_000_000,
		TheAboveAll = 25_000_000_000,
	} :: { [string]: number },

	-- The fight (W5). His damage grows by RAMP_STEP of its start every RAMP_EVERY fight seconds, added
	-- up (x2 at 10 s, x5 at 40 s, x7 at 60 s; owner, 2026-12-22, was +25% every 10 s); his twist comes
	-- at TWIST_AT; the fight ends at CAP fight seconds (cut-ins don't count) if the team still stands.
	RAMP_EVERY = 5,
	RAMP_STEP = 0.5,
	-- How much of that growth a hero's hit cap follows (Emerald Goliath's Built Different): from 8% of
	-- his max HP, 1% more every RAMP_EVERY. At 0 he outlasted every other Tank (docs/NEW_HEROES.md).
	HIT_CAP_GROWTH = 0.25,
	TWIST_AT = 40,
	CAP = 180,
	-- His attack: ATTACK_AT_30K times his base attack (58) against a team of 30,000 power, times his
	-- own multiple, and growing with the team's power as BossScaling.forPower grows it.
	ATTACK_AT_30K = 15,
	ATTACK_BY_BOSS = { Galaxus = 0.89, Infinity = 0.92, TheAboveAll = 1.15 } :: { [string]: number },
	-- An average team's damage a second at 30,000 power (36 trials in tools/world_boss/verify_w5.luau),
	-- growing with power as BossScaling does. The Star Twin's HP and the JUDGEMENT bar come from the
	-- team's own damage a second over the fight's first TWIST_AT seconds (W11); this is only the
	-- stand-in for a team that dealt nothing by then.
	TEAM_DPS_AT_30K = 10684,

	-- Galaxus's Titan Form: every bolt also strikes every other hero for this share, and he grows
	-- this much on the screen.
	TITAN_SPLASH = 0.4,
	TITAN_SCALE = 1.3,
	-- Infinity's Star Twin: HP of this many seconds of the team's damage (as above), this share of
	-- his attack; when it falls the team gets Might (TWIN_MIGHT, TWIN_MIGHT_SECONDS), and it forms
	-- again TWIN_BACK seconds later.
	TWIN_HP_SECONDS = 8,
	TWIN_ATTACK = 0.4,
	TWIN_MIGHT = 0.25,
	TWIN_MIGHT_SECONDS = 8,
	TWIN_BACK = 15,
	-- The Above All's Final Judgement: a bar of JUDGEMENT_BAR_SECONDS of the team's damage,
	-- open JUDGEMENT_SECONDS, again every JUDGEMENT_EVERY. Broken: he takes HUMBLED more damage for
	-- HUMBLED_SECONDS. Missed: JUDGEMENT_BLOW times his attack to every hero.
	JUDGEMENT_SECONDS = 8,
	JUDGEMENT_EVERY = 30,
	JUDGEMENT_BAR_SECONDS = 6,
	HUMBLED = 0.5,
	HUMBLED_SECONDS = 8,
	JUDGEMENT_BLOW = 3,

	-- Bags by the player's damage on one boss: the total at that much damage, not added up. Approved by
	-- the owner 2026-12-22 for the new hero stats (docs/CONTENT_REBALANCE.md, CB7; were 500K, 5M, 25M,
	-- 100M and 250M).
	BAG_STEPS = {
		{ damage = 1_000_000, bags = 1 },
		{ damage = 20_000_000, bags = 2 },
		{ damage = 75_000_000, bags = 3 },
		{ damage = 225_000_000, bags = 4 },
		{ damage = 650_000_000, bags = 5 },
	},
	-- Extra bags for the final rank, top 10 only (#1: +10, #2: +8, #3: +6, #4: +4, #5-10: +2), before the
	-- 2x DROPS pass (owner, 2026-12-22).
	TOP_EXTRA = { 10, 8, 6, 4, 2, 2, 2, 2, 2, 2 },
	-- The amounts above are number BAG_RATES, marked on each fight in the save. A fight without the mark
	-- was fought before 2026-12-22 and pays what the game showed then: OLD_BAG_STEPS and OLD_TOP_EXTRA.
	BAG_RATES = 2,
	OLD_BAG_STEPS = {
		{ damage = 500_000, bags = 1 },
		{ damage = 5_000_000, bags = 2 },
		{ damage = 25_000_000, bags = 3 },
		{ damage = 100_000_000, bags = 4 },
		{ damage = 250_000_000, bags = 5 },
	},
	OLD_TOP_EXTRA = { 10, 8, 6, 4, 3, 3, 3, 3, 3, 3 },
	-- Players always receive 100% of their deserved bags whether the boss falls or escapes.
	ESCAPE_SHARE = 1,

	-- What every bag gives, and the odds of its piece's rarity. Then one of that rarity's two
	-- pieces, half and half; its grade is rolled as for any drop.
	BAG_GEMS = 5000,
	-- Cut to 0.3 times on 2026-12-16 with Story's Nightmare ore (was 500).
	BAG_ORE = 150,
	BAG_EMBLEM_TOKENS = 20,
	PIECE_ODDS = {
		{ rarity = "Legendary", chance = 0.9978 },
		{ rarity = "Mythic", chance = 0.002 },
		{ rarity = "Secret", chance = 0.0002 },
	},
	-- The most bags one OPEN ALL opens (it stops sooner if the gear bag fills).
	OPEN_ALL_MAX = 100,

	-- TOP DAMAGE (ALL SERVERS) lists this many; the result keeps the top 10's user ids.
	BOARD_SIZE = 50,
	RESULT_TOP = 10,
	-- Each server reads the shared state this often and sends it to the players watching; a fight
	-- sends its damage this often (W5); the server pays the windows owed to its players this often.
	READ_EVERY = 10,
	SEND_EVERY = 5,
	PAY_EVERY = 30,
	-- Damage sent this long after the window ends still counts (it was dealt before the end, in the
	-- fight's last batch). Once damage stops counting (he fell, the window ended, or an admin ended
	-- it), the window is closed, its result written and its bags paid, CLOSE_AFTER seconds later,
	-- so a leaderboard update still on its way lands before the result is read.
	LATE_SECONDS = 10,
	CLOSE_AFTER = 10,
	-- How long a window's shared HP and leaderboard are kept in MemoryStore (the result is kept in
	-- the DataStore for good).
	KEEP_SECONDS = 7 * 24 * 3600,
	-- The most unpaid windows a save keeps (the oldest goes first). Paying on join and every
	-- PAY_EVERY keeps it near 0.
	OWED_MAX = 60,

	-- The stores' names (WorldBossStore). Studio uses the stand-in store instead, so a playtest
	-- never writes a result the live game would read.
	MEMORY_MAP = "WorldBoss",
	BOARD_PREFIX = "WorldBossTop_",
	RESULTS_STORE = "WorldBossResults",
}

return Config
