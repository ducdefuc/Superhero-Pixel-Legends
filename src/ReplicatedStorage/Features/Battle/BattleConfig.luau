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
	-- taking turns (FighterView's rowOf). A wave of more (none has more since Infinite stops at 5,
	-- WAVE_SIZES) would keep the first and last places and spread out evenly between them.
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

	-- A new fight stands still until its pictures are on the player's device (owner, 2027-01-01): the client says when,
	-- or gives up after LOAD_WAIT seconds, and the server stops waiting for it after LOAD_HOLD. The fight a player joins
	-- into is held for LOAD_JOIN: their device builds every menu before it gets to the pictures.
	LOAD_WAIT = 4,
	LOAD_HOLD = 6,
	LOAD_JOIN = 20,
	-- Seconds between clearing a wave and the next one arriving.
	WAVE_BREAK = 1.5,
	-- Share of max HP every hero gets back when a wave is cleared. Fallen heroes come back with this much.
	HEAL_ON_WAVE_CLEAR = 0.3,
	-- Seconds the "defeated" message shows before the run restarts.
	DEFEAT_PAUSE = 2.5,

	-- Every this many waves (5, 10, 15...) is a boss wave: a random hero's boss form (EnemyDefinitions,
	-- HERO_BOSS_PREFIX) arrives behind the wave's other enemies. Beating a boss is a checkpoint: after a
	-- defeat the run restarts at the wave after the last boss beaten (1, 6, 11...). Every 5, as in the
	-- owner's reference game (owner, 2026-12-13; was 10).
	BOSS_EVERY = 5,
	-- Whether beating a boss is a checkpoint. Off (owner, 2026-12-13, as in the reference game): a
	-- defeat sends the run back to wave 1. Coming back to the game or leaving story mode resumes the
	-- run where it was (owner).
	CHECKPOINTS = false,

	-- Heroes fill their energy to ENERGY_MAX in about ENERGY_FILL_SECONDS of attacking (each attack
	-- gives its share of that, so fast and slow attackers fill equally fast). Getting hit adds energy
	-- too: losing all of a hero's HP would give ENERGY_FROM_DAMAGE, a smaller hit its share of that.
	-- A cast spends one full bar. Extra charge while waiting carries into the next bar.
	ENERGY_MAX = 100,
	ENERGY_RESERVE = 20,
	-- Every hero starts a fight with this much: half a bar, so the first ultimate comes about twice as
	-- soon (owner, 2026-12-16: "it also takes too long before you get ult", docs/CODEX_TALK.md).
	-- So does a team that starts over (Infinite after a defeat). Start-of-fight passives add to it.
	ENERGY_START = 50,
	ENERGY_FILL_SECONDS = 12,
	ENERGY_FROM_DAMAGE = 50,
	-- Seconds the fight stands still for the cut-in before an ultimate hits, at 1x. Like
	-- ULTIMATE_GAP, it goes by at the battle's speed (half a second at 2x), and the client plays the
	-- cut-in and the ultimate's scene at that speed (SceneClock). Until 2026-12-16 both were real
	-- seconds at every speed, so AUTO boss fights at 2x ran mostly at 1x (docs/CODEX_TALK.md).
	ULTIMATE_PAUSE = 1,
	-- Seconds after an ultimate hits before the next cut-in can start, tapped or AUTO, so the
	-- ultimate's animation (a hero flying to the enemies and back) plays out before another cut-in
	-- covers it. A card tapped meanwhile fires right after. The fight goes on meanwhile, at the
	-- battle's speed, and the scene plays at that speed too, so the battle goes the same at every
	-- speed. These are battle seconds: they also hold attack timers, the pet and gear back, so
	-- changing this changes balance (ULTIMATE_PAUSE doesn't: the fight stands still then).
	ULTIMATE_GAP = 1.5,

	CRIT_MULTIPLIER = 1.5,
	-- Every hit does between 90% and 110% of the attacker's attack.
	DAMAGE_SPREAD = 0.1,

	-- Infinite's waves (owner, 2026-12-13): random enemies, `count` of them from wave `from` on: 2 on
	-- waves 1-2, 3 on 3-4, 4 on 5-7 and 5 from wave 8. A boss wave's boss is one of its 5.
	WAVE_SIZES = {
		{ from = 1, count = 2 },
		{ from = 3, count = 3 },
		{ from = 5, count = 4 },
		{ from = 8, count = 5 },
	},
	-- A wave's other enemies are a mix of the story's goons (INFINITE_GOONS) and heroes fighting as
	-- enemies (EnemyDefinitions, HERO_FOE_PREFIX), "for variety" (owner, 2026-12-13): each place is a
	-- hero with this chance (Claude's proposal), else a goon.
	HERO_FOE_SHARE = 0.5,
	-- Bosses, and heroes fighting as enemies, are any of the heroes (owner, 2026-12-13) up to Mythic;
	-- from this wave on Secret and Divine ones too.
	TOP_RARITIES_FROM_WAVE = 120,
	TOP_RARITIES = { Secret = true, Divine = true } :: { [string]: boolean },
	-- The story's goons (EnemyDefinitions; every one with art, no bosses or elites) Infinite picks from.
	INFINITE_GOONS = {
		"StreetPunk",
		"Bruiser",
		"Lookout",
		"MobGunman",
		"Bodyguard",
		"MobDoctor",
		"Grenadier",
		"RiotTrooper",
		"FieldMedic",
		"HydraTrooper",
		"HydraHeavy",
		"HydraOfficer",
		"HydraGunner",
		"HydraBrute",
		"HydraScientist",
		"BatonThug",
		"SteelBrute",
		"Engineer",
		"VoltTrooper",
		"VoltHeavy",
		"ShockDrone",
		"ServoBot",
		"WarMech",
		"RepairBot",
		"OscorpTrooper",
		"OscorpMutant",
		"OscorpScientist",
		"DemonBlade",
		"DemonBrute",
		"DemonAdept",
	},
	-- Every hero has two enemy forms (EnemyDefinitions builds them from HeroDefinitions), with these
	-- ids: the hero's id after the prefix. Each is drawn from the hero's own sheet, facing left.
	HERO_FOE_PREFIX = "Foe_",
	HERO_BOSS_PREFIX = "Boss_",
	-- A hero fighting as an enemy has its base HP and attack times these (so it's about as strong as
	-- a goon, a little more for the rarer ones), and the rest of its stats as they are. It has no
	-- ultimate or passive: it just attacks. (Claude's proposal.)
	HERO_FOE_HP = 0.4,
	HERO_FOE_ATTACK = 0.5,
	-- Infinite bosses only. Shorten the boss wave without changing its escorts
	-- or the growth bands. A hero's boss special uses its ultimate (EnemyDefinitions'
	-- bossSpecial): a hit on every hero of HERO_BOSS_HIT times its attack (by rarity) if the ultimate
	-- deals damage, and the ultimate's effects. (Claude's proposal.)
	HERO_BOSS_HP = 2.2,
	HERO_BOSS_ATTACK = 1,
	HERO_BOSS_HIT = {
		Rare = 1.2,
		Epic = 1.3,
		Legendary = 1.4,
		Mythic = 1.5,
		Secret = 1.6,
		Divine = 1.7,
	} :: { [string]: number },
	HERO_BOSS_COOLDOWN = 10,
	HERO_BOSS_FIRST = 4,
	-- Every Infinite enemy's HP times WAVE_HP_TIMES and attack times WAVE_ATTACK_TIMES, on top of
	-- WAVE_GROWTH (Waves.statScale). Less HP and more attack makes each wave end sooner either way,
	-- for about the same wall. Set 2026-12-13 so waves near a team's wall go about as fast as the
	-- owner's reference game (about 9 s a wave at 2x). Headless (seeds 303/404, 2 retries a
	-- checkpoint), the walls and the last 10 waves' length at 1x, before -> now:
	--   4 Rare heroes at level 1 (1,806): 29/34, 19 s -> 39/34, 10 s
	--   the squad at level 50 (34,705): 84/84, 30 s -> 93/89, 14 s
	--   level 75, Legendary gear +5 (115,285): 118/114, 54 s -> 114/114, 19 s
	--   level 100, Mythic gear +5 (206,160): 129/129, 74 s -> 124/124, 18 s
	--   maxed (501,186): 144/139, 100 s -> 134/139, 32 s
	-- (×4 attack lost the top teams 5 to 10 waves; 0.3 HP and ×2 attack kept them but were slower.)
	WAVE_HP_TIMES = 0.25,
	WAVE_ATTACK_TIMES = 2.5,
	-- How much enemy HP and attack grow on each wave after wave 1 (Waves.statScale): each wave uses
	-- the last band that starts at or before it. Fitted on 2026-12-13 to the owner's reference game's
	-- leaderboard, on its power scale (HeroStats.POWER_SCALE): 134.8k team power gets to wave 124,
	-- 370.6k to 134, 618.5k to 149, 654.2k to 156, 939.5k to 159 and 992.7k to 164. The bands keep
	-- the start (waves 1 to 39) as before, ease the middle and steepen from wave 115. Headless runs
	-- from wave 1, AUTO on, two retries per checkpoint, of the proper squad (Gauntlet Titan, Athena,
	-- Dr Demise, Oracle), the wave it got stuck at:
	--   4 Rare heroes at level 1 (1,806 power): 35-38
	--   the squad at level 1 (3,051): 49
	--   level 25, grade 1 (15,956): 77-79
	--   level 50, grade 2 (34,705): 89
	--   level 50, grade 2, Legendary gear +5 (68,743): 108-109
	--   level 75, grade 3, Legendary gear +5 (115,285): 119
	--   level 100, grade 5, no gear (91,015): 107-108
	--   level 100, grade 5, Mythic gear +5 (206,160): 129-131
	--   level 100, grade 5, Mythic gear +10 (260,003): 134-135
	--   that, plus a Secret emblem, Bond 10 and the best pet (501,186): 145-146
	-- (1.073 and 1.0455 everywhere before; 1.08 and 1.05 before that.)
	WAVE_GROWTH = {
		{ from = 1, hp = 1.073, attack = 1.0455 },
		{ from = 40, hp = 1.06, attack = 1.0375 },
		{ from = 115, hp = 1.105, attack = 1.065 },
	} :: { { from: number, hp: number, attack: number } },

	-- (Each player's team comes from their save; a new save's is the best of its free recruits.)
	-- HP and attack multiplier for every hero, on top of what their level and grade give
	-- (HeroStats). How far teams get with it now is at WAVE_GROWTH. Measured before heroes could
	-- level up (and before Infinite's random waves): at 3.8 a level 1 team with AUTO on got
	-- through wave 30 in about 8 minutes at 1x (boss fights of about 14, 29 and 55 seconds), and
	-- none of 10 runs lost a fight on the way. Without ultimates the team stopped at wave 27.
	-- (Measured with Rock Hero in slot 2 and fighters dashing in and out of their line; before the
	-- dashing, 1 run of 10 lost once to the wave 30 boss, and at 3.7 half the runs did.) All of it
	-- before the attack timer fix (2026-12-12), when every attack, heroes' and enemies', came a tick
	-- late. Balancing is left for later (owner, 2026-12-08), so this stays until then, and levels make
	-- the team stronger on top of it.
	TEST_TEAM_POWER = 3.8,
}

return BattleConfig
