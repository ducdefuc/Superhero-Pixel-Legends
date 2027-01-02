--!strict
-- RD11. See docs/RAIDS_BALANCE.md for measured times and expected returns.
local Config = {
	DIFFICULTIES = { "Normal", "Hard", "Nightmare" },
	-- SUPER LUCK (owner, 2026-12-25, docs/EMPEROR_GOD.md): a fourth difficulty only an event's boss has
	-- (Definitions.superLuck). As strong as his Normal and open to everyone, with Nightmare's gear odds (ODDS)
	-- and 50 times its chance at his hero (HERO_ODDS), for DAILY wins a day (00:00 UTC). A refill is
	-- EventOffers.REFILL.
	LUCK = { INDEX = 4, NAME = "Super Luck", TIMES = 50, DAILY = 3 },
	-- Multiples of base HP at 30k and factors on the shared attack curve.
	-- The first encounter must also work without gear. The Snap already
	-- removes two damage dealers, so the Titan needs less extra health.
	-- HP cut on 2026-12-16 (was 74, 76, 58 and 77) so a raid at its recommended power takes about
	-- 16 to 18 real seconds at 2x, under the owner's 20 s ceiling (docs/CODEX_TALK.md, Problem 1).
	-- 2026-12-22 (docs/CONTENT_REBALANCE.md, CB4): Mad Robot was harder than Gauntlet Titan, who comes
	-- after him, and Dr Demise's long fight made him harder than his number said, so both have less HP
	-- (were 67 and 64; attack 0.81 and 0.79). The attack curve climbs further, for the higher powers.
	SCALE = {
		RaidDeceptiveGod = { hp = 60, attack = 0.76 },
		RaidMadRobot = { hp = 56, attack = 0.78 },
		RaidGauntletTitan = { hp = 46, attack = 0.90 },
		RaidDrDemise = { hp = 58, attack = 0.90 },
		-- The event's boss (docs/EMPEROR_GOD.md, tools/events/emperor_god_balance.luau).
		EmperorGodBoss = { hp = 54, attack = 0.75 },
	} :: { [string]: { hp: number, attack: number } },
	FIRST_SCALE = { hp = 52, attack = 0.77 },
	ATTACK_LOW = 60,
	ATTACK_HIGH = 95,
	ATTACK_FROM = 120000,
	ATTACK_TO = 500000,
	-- Each boss's recommended power on Normal, Hard and Nightmare (approved by the owner 2026-12-22: each
	-- raid is about a third harder than the one before, and Celestial Rush starts where they end), and the
	-- level the screen shows there (from the power, as for Origin Boss: RAIDS.md, "Tiers").
	POWERS = {
		RaidDeceptiveGod = { 40000, 130000, 410000 },
		RaidMadRobot = { 55000, 170000, 550000 },
		RaidGauntletTitan = { 75000, 230000, 750000 },
		RaidDrDemise = { 100000, 310000, 1000000 },
		EmperorGodBoss = { 40000, 250000, 1000000, 40000 },
	} :: { [string]: { number } },
	LEVELS = {
		RaidDeceptiveGod = { 70, 86, 102 },
		RaidMadRobot = { 74, 90, 107 },
		RaidGauntletTitan = { 78, 94, 111 },
		RaidDrDemise = { 82, 98, 115 },
		EmperorGodBoss = { 70, 95, 115, 70 },
	} :: { [string]: { number } },
	-- What every win pays every member, by difficulty: gems, XP scrolls (how many, of which size),
	-- ore and emblem tokens. Gems and ore grow up the ladder (LADDER). Ore cut on 2026-12-16 with
	-- Story's (was 6, 14 and 28): a raid is short, so this keeps its ore a minute well under Story's.
	-- Gems halved and scrolls cut the same day (were 60 / 140 / 320 gems, 1 medium / 1 large / 2
	-- large): Infinite is the gem and scroll farm, the raids the high-tier item farm (owner's rule) (owner: Story is the ore farm).
	-- Scrolls cut again on 2027-01-01 with Infinite's (were 3 small / 1 medium / 2 medium).
	-- SUPER LUCK pays like Normal.
	PAY = {
		{ gems = 30, scroll = "small", scrolls = 1, ore = 2, tokens = 1 },
		{ gems = 70, scroll = "small", scrolls = 1, ore = 4, tokens = 1 },
		{ gems = 160, scroll = "small", scrolls = 2, ore = 5, tokens = 1 },
		{ gems = 30, scroll = "small", scrolls = 1, ore = 2, tokens = 1 },
	} :: { { gems: number, scroll: string, scrolls: number, ore: number, tokens: number } },
	LADDER = {
		RaidDeceptiveGod = 1,
		RaidMadRobot = 1.15,
		RaidGauntletTitan = 1.3,
		RaidDrDemise = 1.5,
	} :: { [string]: number },
	-- Fixed drop rate per item on a win (Normal / Hard / Nightmare). Single-drop roll rarest first,
	-- max one piece per clear, no splitting across pieces of the same rarity. Mythic tripled on
	-- 2026-12-16 (was 0.05%, 0.1%, 0.2%): the modes are the high-tier item farm (owner's rule), so a
	-- Nightmare raid (2 or 3 Mythic pieces) drops one about every 45 minutes, Story about every 3 hours.
	-- SUPER LUCK's are Nightmare's (owner, 2026-12-28; Normal's until then).
	ODDS = {
		{ Legendary = 0.015, Mythic = 0.0015, Secret = 0.0001, Divine = 0.00002 },
		{ Legendary = 0.03, Mythic = 0.003, Secret = 0.0002, Divine = 0.00005 },
		{ Legendary = 0.05, Mythic = 0.006, Secret = 0.0004, Divine = 0.0001 },
		{ Legendary = 0.05, Mythic = 0.006, Secret = 0.0004, Divine = 0.0001 },
	} :: { { [string]: number } },
	-- An event boss's hero (Definitions.dropHero) on a win: 1 in 999,999 / 666,666 / 333,333 (owner,
	-- docs/EMPEROR_GOD.md), and 1 in 6,667 on SUPER LUCK. Its own roll, after the gear's; 2x Gear & Boss
	-- Drops doesn't double it.
	HERO_ODDS = { 1 / 999999, 1 / 666666, 1 / 333333, 50 / 333333 } :: { number },
	-- Rolled rarest first.
	RARITIES = { "Divine", "Secret", "Mythic", "Legendary" },
	-- AUTO RAID: the seconds before a solo raid starts again after a win, and a party's (RD7).
	AUTO_COUNTDOWN = 3,
	PARTY_COUNTDOWN = 5,
	-- A raid team is always exactly this many heroes, and a party this many players.
	TEAM_SIZE = 4,
	PARTY_SIZE = 4,
	-- The four kits' numbers that EnemyDefinitions has no words for (RD1, approved; BattleSim runs
	-- them). Their ultimates and stats are in EnemyDefinitions.
	KITS = {
		-- Deceptive God's Which One Is Real?: two fakes at half his attack, each breaking after 10
		-- hits or at once from any ultimate; places traded every 8 s; his Rift of Lies pushed back 3 s
		-- when the second breaks, and new fakes 10 s after.
		FAKES = 2,
		FAKE_ATTACK = 0.5,
		FAKE_HITS = 10,
		SWAP_EVERY = 8,
		SNAPBACK = 3,
		REFORM = 10,
		-- Mad Robot's Threat Assessment: a new lock every 8 s, each bolt 10% harder than the last up
		-- to 50%. Overload: 50% faster attacks, a climb of 20% up to 100%, and a 3 s overheat every
		-- 15 s (12 s hot, then 3 s venting) in which he takes 40% more damage.
		PICK_EVERY = 8,
		CLIMB = 0.1,
		CLIMB_CAP = 0.5,
		OVERLOAD_SPEED = 0.5,
		OVERLOAD_CLIMB = 0.2,
		OVERLOAD_CAP = 1,
		HEAT_EVERY = 15,
		HEAT_SECONDS = 3,
		VENT_TAKEN = 0.4,
		-- Gauntlet Titan's Six Stones on every 5th blast, in this order: Power doubles it, Space also
		-- hits the hero furthest back for his attack, Reality Blinds (50%, 4 s), Soul heals him 2% of
		-- his max HP, Time Slows (40%, 4 s), Mind Seals (3 s). The Snap: two heroes for 10 s.
		STONE_EVERY = 5,
		STONES = { "Power", "Space", "Reality", "Soul", "Time", "Mind" },
		BLIND = { strength = 0.5, seconds = 4 },
		SLOW = { strength = 0.4, seconds = 4 },
		SEAL_SECONDS = 3,
		SOUL_HEAL = 0.02,
		SNAP_COUNT = 2,
		SNAP_SECONDS = 10,
		-- Dr Demise's Doom's Retort: a pillar 2 s after each ultimate that hits him, 1.0x his attack
		-- and Sealed 3 s, once per hero every 4 s. Doom Unleashed: Doom's Dominion every 5 s for 1.4x,
		-- each cast costing 1% of his max HP.
		RETORT_DELAY = 2,
		RETORT_HIT = 1,
		RETORT_SEAL = 3,
		RETORT_EVERY = 4,
		UNLEASHED_COOLDOWN = 5,
		UNLEASHED_HIT = 1.4,
		UNLEASHED_COST = 0.01,
		-- Emperor God, the event's boss (docs/EMPEROR_GOD.md). His three parts start at these shares of
		-- his HP; it stops at each line and he can't be hurt for SWITCH seconds.
		EMPEROR = {
			LINES = { 0.5, 0.25 },
			SWITCH = 1.5,
			-- How hard his bolts hit in each part, in multiples of his attack.
			BOLT_HIT = { 1, 2, 2.5 },
			-- Part 1, Tribute: energy from every 4th bolt, each worth 8% on his next Verdict, up to 5.
			TRIBUTE_EVERY = 4,
			TRIBUTE_ENERGY = 10,
			TRIBUTE_BONUS = 0.08,
			TRIBUTE_CAP = 5,
			-- Emperor's Verdict (EnemyDefinitions) Stuns the hero with the most HP this long.
			VERDICT_STUN = 2,
			-- Part 2, The Four Seals: 15% less damage for each, 10 normal hits or one ultimate each. The
			-- broken ring: Stunned 2 s, 30% more damage for 6 s, closed again after 9 s.
			SEALS = 4,
			SEAL_GUARD = 0.15,
			SEAL_HITS = 10,
			BROKEN_STUN = 2,
			BROKEN_TAKEN = 0.3,
			BROKEN_SECONDS = 6,
			REFORM = 9,
			-- His Verdict comes this soon after the ring closes, then on this cooldown.
			SEALED_FIRST = 1,
			SEALED_COOLDOWN = 5,
			-- Part 3, The Last Decree: a diamond every second, the Judgement at four, and how long an
			-- ultimate stops the count.
			LIGHT_EVERY = 1,
			LIGHTS = 4,
			HOLD = 1,
			JUDGEMENT_HIT = 3,
			WEAKEN = { strength = 0.3, seconds = 5 },
		},
	},
}

return Config
