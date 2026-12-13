--!strict
-- Numbers for Boss Rush (Celestial Rush): ten Celestial bosses in a row (BossRushDefinitions), with
-- the owner's rules (2026-12-13): each boss turns Celestial at half HP and gets a Fury after 75 s,
-- the heroes left standing heal 30% between bosses, and the player may cash out (QUIT & BANK) after
-- any win, while a defeat keeps half. Playable at any time, with no cooldown on runs. Each win adds
-- gems, ore and emblem tokens to the run's pile and only rarely drops gear: each boss has three
-- Secret pieces and one Divine (DROP_ODDS). Beating all ten gives a CELESTIAL SEED every time, and
-- seeds craft any boss's Divine (CRAFT_SEEDS). The first full clear pays FIRST_CLEAR once. Numbers
-- marked as proposals are Claude's, starting values for the balance pass.

local BossRushConfig = {
	-- The StagePlan key and difficulty a run is fought with (BattleTypes.StagePlan).
	KEY = "BossRush",
	DIFFICULTY = "Celestial",
	-- The battle's background (SpriteSheets.backgrounds): the owner's Celestial arena,
	-- src/assets/Boss_Rush/boss_rush_map.png.
	BACKGROUND = "BossRush",

	-- A boss turns Celestial once its HP drops to this share of its max (owner): it then deals
	-- CELESTIAL_ATTACK more damage and attacks CELESTIAL_SPEED faster (proposal) for the rest of the
	-- fight.
	CELESTIAL_AT = 0.5,
	CELESTIAL_ATTACK = 0.3,
	CELESTIAL_SPEED = 0.2,

	-- After FURY_AFTER seconds of fighting one boss (owner; battle seconds, cut-ins don't count) it
	-- flies into a Fury: FURY_ATTACK more damage and FURY_SPEED faster attacks, and FURY_STEP_ATTACK
	-- more damage again every FURY_STEP seconds after that (proposal), so a fight can't stall.
	FURY_AFTER = 75,
	FURY_ATTACK = 0.5,
	FURY_SPEED = 0.25,
	FURY_STEP = 10,
	FURY_STEP_ATTACK = 0.25,

	-- Between bosses the heroes still standing get this share of their max HP back (owner). The
	-- fallen stay down for the rest of the run (proposal), and debuffs end as after a story round.
	SURVIVOR_HEAL = 0.3,
	-- Seconds between a boss's fall and the next one's arrival: the time to QUIT & BANK (proposal).
	BREAK = 10,

	-- The run's pile (owner: "some gems and other material ... with a cash out system"): each boss
	-- beaten adds its gems, ore and emblem tokens (by its number; proposal). QUIT & BANK after a win
	-- keeps all of it, clearing the tenth boss banks it by itself, and a defeat keeps DEFEAT_KEEP of
	-- each (owner), rounded down.
	BOSS_GEMS = { 200, 260, 320, 380, 440, 500, 560, 620, 680, 740 } :: { number },
	BOSS_ORE = { 10, 12, 14, 16, 18, 20, 22, 24, 26, 28 } :: { number },
	BOSS_TOKENS = { 1, 1, 1, 1, 2, 2, 2, 2, 3, 3 } :: { number },
	DEFEAT_KEEP = 0.5,

	-- Paid once, the first time all ten bosses are beaten in one run (owner).
	FIRST_CLEAR = { gems = 2500, emblemTokens = 10, ore = 200 },

	-- CELESTIAL SEED (owner): every run that beats all ten gives SEEDS_PER_CLEAR, guaranteed, and
	-- CRAFT_SEEDS of them craft the Divine piece of the boss the player picks (proposal: 5), its
	-- grade rolled as a drop's is.
	SEEDS_PER_CLEAR = 1,
	CRAFT_SEEDS = 5,
	-- Cooldown (seconds) after beating Celestial Rush (clearing all ten Celestials, owner 2026-12-13):
	-- playable once per hour after a clear.
	CLEAR_COOLDOWN = 3600,

	-- Each boss win may drop one of the boss's four pieces, with this chance for each piece by its
	-- rarity (owner: "very low"; the numbers are a proposal): each Secret 0.5% (1.5% for one of the
	-- three) and the Divine 0.1%. Otherwise the win drops no gear.
	DROP_ODDS = {
		Secret = 0.005,
		Divine = 0.001,
	} :: { [string]: number },

	-- The boss's base stats (EnemyDefinitions) grow as a story stage's enemies would at the level
	-- whose recommended power is the boss's (BossRushRules.statScale), times these (proposal: a
	-- Celestial fights alone, where a story boss stage has two rounds of goons before its boss).
	HP_BONUS = 1.5,
	ATTACK_BONUS = 1,
}

return BossRushConfig
