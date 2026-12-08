--!strict
-- Numbers for wave battles. Balance changes go here, not in the battle code.

local BattleConfig = {
	-- Battle steps per second at 1x speed. At 2x and 3x the server runs more steps per second.
	TICK_RATE = 10,
	-- Battle speeds a player can pick.
	SPEEDS = { 1, 2, 3 },

	-- The battle line runs from x = 0 (left edge of the screen) to x = 100 (right edge).
	ARENA_WIDTH = 100,
	-- Both teams stand in a line, each fighter in its own place, and only leave it to attack: a
	-- melee fighter dashes to its target when its attack is ready, hits it, and dashes back to its
	-- place. Ranged fighters shoot from their place. So at any moment most fighters stand still.
	-- Each team slot's place, slot 1 in front.
	HERO_HOME_X = { 38, 30, 22, 14 },
	-- The enemies' places mirror the heroes': the first enemy at ENEMY_LINE_FRONT_X, the others
	-- ENEMY_HOME_SPACING apart behind it, closer together when a big wave wouldn't fit before
	-- ENEMY_LINE_BACK_X.
	ENEMY_LINE_FRONT_X = 62,
	ENEMY_LINE_BACK_X = 90,
	ENEMY_HOME_SPACING = 8,
	-- Enemies appear just past the right edge and walk to their places. They join the fight once
	-- they're there: only then do they attack, can heroes attack them and can ultimates reach them.
	-- A charged ultimate waits until an enemy has taken its place.
	ENEMY_SPAWN_X = 106,
	ENEMY_SPAWN_SPACING = 7,
	-- A range above this counts as ranged: the fighter shoots from its place (the client fires a
	-- projectile) instead of dashing to its target.
	MELEE_RANGE = 10,
	-- Dashes are this many times faster than a fighter's walking speed (moveSpeed).
	DASH_SPEED_MULTIPLIER = 8,
	-- Seconds a melee fighter stays by its target after the hit, before it dashes back.
	STRIKE_PAUSE = 0.3,

	-- Seconds between clearing a wave and the next one arriving.
	WAVE_BREAK = 1.5,
	-- Share of max HP every hero gets back when a wave is cleared. Fallen heroes come back with this much.
	HEAL_ON_WAVE_CLEAR = 0.3,
	-- Seconds the "defeated" message shows before the run restarts.
	DEFEAT_PAUSE = 2.5,

	-- Every this many waves (10, 20, 30...) is a boss wave: BOSS_ID arrives behind BOSS_HENCHMEN.
	-- Beating a boss is a checkpoint: after a defeat the run restarts at the wave after the last boss
	-- beaten (1, 11, 21...).
	BOSS_EVERY = 10,
	BOSS_ID = "Demise",
	BOSS_HENCHMEN = { "Brute", "Drone" },

	-- Heroes fill their energy to ENERGY_MAX in about ENERGY_FILL_SECONDS of attacking (each attack
	-- gives its share of that, so fast and slow attackers fill equally fast). Getting hit adds energy
	-- too: losing all of a hero's HP would give ENERGY_FROM_DAMAGE, a smaller hit its share of that.
	ENERGY_MAX = 100,
	ENERGY_FILL_SECONDS = 12,
	ENERGY_FROM_DAMAGE = 50,
	-- Seconds the fight stands still for the cut-in before an ultimate hits. These are real seconds
	-- at every battle speed, so the cut-in never gets rushed.
	ULTIMATE_PAUSE = 1,
	-- Seconds after an ultimate hits before the next cut-in can start, tapped or AUTO, so the
	-- ultimate's animation (a hero flying to the enemies and back) plays out before another cut-in
	-- covers it. A card tapped meanwhile fires right after. The fight goes on, at 1x whatever the
	-- speed button says: these are real seconds, and the battle goes the same at every speed.
	ULTIMATE_GAP = 1.5,

	CRIT_MULTIPLIER = 1.5,
	-- Every hit does between 90% and 110% of the attacker's attack.
	DAMAGE_SPREAD = 0.1,

	-- Enemies per wave: WAVE_BASE_ENEMIES on wave 1, one more every WAVE_EXTRA_ENEMY_EVERY waves,
	-- never more than WAVE_MAX_ENEMIES.
	WAVE_BASE_ENEMIES = 3,
	WAVE_EXTRA_ENEMY_EVERY = 5,
	WAVE_MAX_ENEMIES = 8,
	-- Enemy HP and attack are multiplied by these once per wave after wave 1.
	-- See TEST_TEAM_POWER for how far the test team gets.
	WAVE_HP_GROWTH = 1.08,
	WAVE_ATTACK_GROWTH = 1.05,
	-- Brutes start showing up on this wave.
	BRUTES_FROM_WAVE = 8,

	-- (Each player's team comes from their save; a new save's is PlayerDataConfig.STARTER_TEAM.)
	-- HP and attack multiplier for every hero, on top of what their level and grade give
	-- (HeroStats). Measured before heroes could level up: at 3.8 a level 1 team with AUTO on gets
	-- through wave 30 in about 8 minutes at 1x (boss fights of about 14, 29 and 55 seconds), and
	-- none of 10 runs lost a fight on the way. Without ultimates the team stops at wave 27.
	-- (Measured with Rock Hero in slot 2 and fighters dashing in and out of their line; before the
	-- dashing, 1 run of 10 lost once to the wave 30 boss, and at 3.7 half the runs did.) Balancing
	-- is left for later (owner, 2026-12-08), so this stays until then, and levels make the team
	-- stronger on top of it.
	TEST_TEAM_POWER = 3.8,
}

return BattleConfig
