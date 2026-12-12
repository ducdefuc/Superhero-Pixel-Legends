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
	-- The places are the owner's prototype's (measured from their recording, 2026-12-11): each
	-- team a tight group in fixed places, with a wide empty middle between them.
	-- Each team slot's place, slot 1 in front: 6.5 apart, with the pet in front of them at 43.5
	-- (PetView's PET_X), exactly as in the prototype (the owner's reference still, 2026-12-11).
	HERO_HOME_X = { 37, 30.5, 24, 17.5 },
	-- The enemies' places, the first in front: 5.5 apart, closer than the heroes, as in the
	-- prototype. The nth enemy of a wave takes the nth place, the first on the upper row and then
	-- taking turns (FighterView's rowOf). A wave of more (Infinite has 6 from wave 16, up to
	-- WAVE_MAX_ENEMIES) keeps the first and last places and spreads out evenly between them.
	ENEMY_HOME_X = { 70, 75.5, 81, 86, 91.5 },
	-- Enemies appear ENEMY_ENTER_DISTANCE right of their places (the wave's line comes in together,
	-- from the right edge) and run in, in ENEMY_ENTER_TIME seconds, fast at first and slowing as they
	-- get there, as in the owner's reference game (2026-12-11; they used to walk in at their walking
	-- speed, from x 106 on, 7 apart: 3 to 8 seconds). They join the fight once they're there: only
	-- then do they attack, can heroes attack them and can ultimates reach them. A charged ultimate
	-- waits until an enemy has taken its place.
	ENEMY_ENTER_DISTANCE = 32,
	ENEMY_ENTER_TIME = 0.4,
	-- A range above this counts as ranged: the fighter shoots from its place (the client fires a
	-- projectile) instead of dashing to its target.
	MELEE_RANGE = 10,
	-- How fast a melee fighter dashes to its target and back, in arena units per second: fast enough
	-- to cover any distance on the battle line in one step, so a dash is a blink, as in the owner's
	-- reference game (2026-12-11). The client draws that step with a fast start and a soft landing.
	-- (It was 8 times a fighter's walking speed, about half a second each way.)
	DASH_SPEED = 2000,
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

	-- (Each player's team comes from their save; a new save's is the best of its free recruits.)
	-- HP and attack multiplier for every hero, on top of what their level and grade give
	-- (HeroStats). Measured before heroes could level up: at 3.8 a level 1 team with AUTO on gets
	-- through wave 30 in about 8 minutes at 1x (boss fights of about 14, 29 and 55 seconds), and
	-- none of 10 runs lost a fight on the way. Without ultimates the team stops at wave 27.
	-- (Measured with Rock Hero in slot 2 and fighters dashing in and out of their line; before the
	-- dashing, 1 run of 10 lost once to the wave 30 boss, and at 3.7 half the runs did.) All of it
	-- before the attack timer fix (2026-12-12), when every attack, heroes' and enemies', came a tick
	-- late. Balancing is left for later (owner, 2026-12-08), so this stays until then, and levels make
	-- the team stronger on top of it.
	TEST_TEAM_POWER = 3.8,
}

return BattleConfig
