--!strict
-- Numbers for Boss Rush (Celestial Rush): ten Celestial bosses in a row (BossRushDefinitions), with
-- the owner's rules (2026-12-13): each boss turns Celestial at half HP and gets a Fury after 75 s,
-- surviving heroes heal 30% between bosses. Attempts are free until a cash-out or full clear.
-- Only a full clear awards gear. Each win adds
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
	-- Seconds between a boss's fall and the next one's arrival: the time to CASH OUT (proposal).
	BREAK = 10,

	-- Cashing out or clearing pays the whole currency pile. Lost attempts pay nothing.
	-- Gems cut to about 0.6 times on 2026-12-16 (were 200 to 740, 4,700 a run): Infinite is the gem
	-- farm (owner's rule); the pile is still the run's reward.
	BOSS_GEMS = { 120, 160, 190, 230, 260, 300, 340, 370, 410, 440 } :: { number },
	-- Ore cut to about 0.3 times on 2026-12-16 with Story's Nightmare (was 10 to 28, by 2).
	BOSS_ORE = { 3, 4, 4, 5, 5, 6, 7, 7, 8, 8 } :: { number },
	BOSS_TOKENS = { 1, 1, 1, 1, 2, 2, 2, 2, 3, 3 } :: { number },

	-- Paid once, the first time all ten bosses are beaten in one run (owner).
	FIRST_CLEAR = { gems = 2500, emblemTokens = 10, ore = 200 },

	-- CELESTIAL SEED (owner): every run that beats all ten gives SEEDS_PER_CLEAR, guaranteed, and
	-- CRAFT_SEEDS of them craft the Divine piece of the boss the player picks (proposal: 5), its
	-- grade rolled as a drop's is.
	SEEDS_PER_CLEAR = 1,
	CRAFT_SEEDS = 5,

	-- One roll per defeated boss (fixed rate per piece, no splitting across the three Secrets).
	DROP_ODDS = {
		Secret = 0.005,
		Divine = 0.001,
	} :: { [string]: number },

	-- Multipliers at BossScaling's 30k reference. Ten fights share a team,
	-- with only a partial heal between them.
	HP_SCALE = 30,
	ATTACK_SCALE = 85,
}

return BossRushConfig
