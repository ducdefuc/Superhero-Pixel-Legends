--!strict
-- RD11. See docs/RAIDS_BALANCE.md for measured times and expected returns.
local Config = {
	DIFFICULTIES = { "Normal", "Hard", "Nightmare" },
	-- Multiples of base HP at 30k and factors on the shared attack curve.
	-- The first encounter must also work without gear. The Snap already
	-- removes two damage dealers, so the Titan needs less extra health.
	SCALE = {
		RaidDeceptiveGod = { hp = 74, attack = 0.76 },
		RaidMadRobot = { hp = 76, attack = 0.81 },
		RaidGauntletTitan = { hp = 58, attack = 0.90 },
		RaidDrDemise = { hp = 77, attack = 0.79 },
	} :: { [string]: { hp: number, attack: number } },
	FIRST_SCALE = { hp = 52, attack = 0.77 },
	ATTACK_LOW = 60,
	ATTACK_HIGH = 77,
	ATTACK_FROM = 95000,
	ATTACK_TO = 225000,
	-- Each boss's recommended power on Normal, Hard and Nightmare (the owner's), and the level the
	-- screen shows there (from the power, as for Origin Boss: RAIDS.md, "Tiers").
	POWERS = {
		RaidDeceptiveGod = { 30000, 60000, 120000 },
		RaidMadRobot = { 50000, 100000, 140000 },
		RaidGauntletTitan = { 70000, 140000, 180000 },
		RaidDrDemise = { 90000, 180000, 240000 },
	} :: { [string]: { number } },
	LEVELS = {
		RaidDeceptiveGod = { 65, 75, 85 },
		RaidMadRobot = { 73, 82, 87 },
		RaidGauntletTitan = { 77, 87, 91 },
		RaidDrDemise = { 81, 91, 95 },
	} :: { [string]: { number } },
	-- What every win pays every member, by difficulty: gems, XP scrolls (how many, of which size),
	-- ore and emblem tokens. Gems and ore grow up the ladder (LADDER).
	PAY = {
		{ gems = 60, scroll = "medium", scrolls = 1, ore = 6, tokens = 1 },
		{ gems = 140, scroll = "large", scrolls = 1, ore = 14, tokens = 1 },
		{ gems = 320, scroll = "large", scrolls = 2, ore = 28, tokens = 1 },
	} :: { { gems: number, scroll: string, scrolls: number, ore: number, tokens: number } },
	LADDER = {
		RaidDeceptiveGod = 1,
		RaidMadRobot = 1.15,
		RaidGauntletTitan = 1.3,
		RaidDrDemise = 1.5,
	} :: { [string]: number },
	-- The gear roll: one a win for each member, at most one piece. A rarity's chance is split evenly
	-- among the set's pieces of that rarity; a set with none of it has no roll for it.
	-- Rates per clear. Around 90 to 100 wins/hour at 2x for equipped squads.
	ODDS = {
		{ Legendary = 0.024, Mythic = 0.0002, Secret = 0.00002, Divine = 0.000004 },
		{ Legendary = 0.048, Mythic = 0.00048, Secret = 0.00004, Divine = 0.000008 },
		{ Legendary = 0.08, Mythic = 0.001, Secret = 0.00008, Divine = 0.000016 },
	} :: { { [string]: number } },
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
	},
}

return Config
