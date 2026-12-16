--!strict
-- Numbers for summoning heroes with gems: the standard banner's prices and odds, the pity counter,
-- what duplicates turn into and the free recruits a new player starts with.

local SummonConfig = {
	-- The reference game's standard banner (owner's recording, 2026-12-13; was 60 and 600).
	COST_ONE = 100,
	COST_TEN = 1000,
	COST_FIFTY = 5000,

	-- The chance of each rarity on one summon. A rarity that has no heroes yet passes its chance on
	-- to the rarities that do, in proportion to theirs (owner, 2026-12-09): see SummonOdds. Secret
	-- and Divine are in the banner, rarer than Mythic (owner, 2026-12-10); their starting chances
	-- (1 in 20,000 and 1 in 100,000) came out of Rare's. Now the reference game's standard banner
	-- (owner's recording, 2026-12-13): Secret 0.002% and its top rarity 0.0001%.
	ODDS = {
		Rare = 0.799779,
		Epic = 0.15,
		Legendary = 0.05,
		Mythic = 0.0002,
		Secret = 0.00002,
		Divine = 0.000001,
	} :: { [string]: number },
	-- The banners, from the reference game's Summon menu (owner's recording, 2026-12-13): the price of
	-- one pull (an x10 or x50 costs 10 or 50 times it), the odds and how much one pull adds to pity.
	-- Standard is the one above (COST_ONE, ODDS). Gold's Legendary is 9.85% (owner); its Rare is what's
	-- left to make 100% (read as 59.955% from a blurry frame).
	BANNERS = {
		Standard = { label = "NORMAL", cost = 100, pity = 1, odds = (nil :: any) :: { [string]: number } },
		Gold = {
			label = "GOLD",
			cost = 1500,
			pity = 15,
			odds = {
				Rare = 0.599848,
				Epic = 0.30,
				Legendary = 0.0985,
				Mythic = 0.0015,
				Secret = 0.00015,
				Divine = 0.000002,
			},
		},
		Diamond = {
			label = "DIAMOND",
			cost = 7500,
			pity = 75,
			odds = {
				Rare = 0.449495,
				Epic = 0.35,
				Legendary = 0.195,
				Mythic = 0.005,
				Secret = 0.0005,
				Divine = 0.000005,
			},
		},
		-- Paid in Infinity Gems, x10 only (docs/MONETIZATION.md, numbers a proposal): an x10 costs
		-- ShopConfig.INFINITY_TEN_COST Infinity Gems and no gems (`cost` 0). It's a paid random item,
		-- so the menu hides it and the server refuses it where PolicyService restricts those.
		Infinity = {
			label = "INFINITY",
			cost = 0,
			pity = 100,
			odds = {
				Rare = 0.43889,
				Epic = 0.35,
				Legendary = 0.20,
				Mythic = 0.01,
				Secret = 0.001,
				Divine = 0.00011,
			},
		},
	},
	BANNER_ORDER = { "Standard", "Gold", "Diamond", "Infinity" },
	-- The tier paid in Infinity Gems, and the only count it's sold in.
	INFINITY_BANNER = "Infinity",
	INFINITY_COUNT = 10,
	-- The recruit menu's three summon tabs (Event, Featured, Standard). Each uses any of the
	-- Normal / Gold / Diamond / Infinity tiers in BANNERS above and shares the same 5,000 Mythic pity.
	POOL_ORDER = { "Event", "Featured", "Standard" },
	-- Rotating Featured Mythic banner: a new Mythic every 20 minutes (never twice in a row), with
	-- a 50/50 split between the featured Mythic and another eligible Mythic whenever Mythic hits.
	FEATURED = {
		INTERVAL = 20 * 60,
		RATE_UP_CHANCE = 0.5,
	},
	-- Limited 2-week dual-Mythic Event banner: 50/50 between the two featured Mythics whenever
	-- Mythic hits. While active, these heroes are excluded from Standard, Featured and Free pulls;
	-- once the 2 weeks end, they automatically join the normal Mythic pool and Featured rotation.
	-- Change `startTime` to the exact UTC launch timestamp when releasing.
	EVENT_BANNER = {
		id = "AsgardianRivals",
		title = "ASGARDIAN RIVALS",
		subtitle = "LIMITED 2-WEEK EVENT — 50/50 MYTHIC SPLIT",
		heroes = { "ThunderHero", "Hellene" },
		startTime = DateTime.fromUniversalTime(2026, 12, 13, 0, 0, 0).UnixTimestamp,
		duration = 14 * 24 * 60 * 60,
		exclusive = true,
	},
	-- The pulls a summon can be (1, 10 or 50).
	COUNTS = { 1, 10, 50 },

	-- Worst to best.
	RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" },

	-- Pity: every summon adds 1 (an x10 adds 10). The summon that fills it is a guaranteed
	-- PITY_RARITY (the best rarity below it that has heroes, if it has none), and any PITY_RARITY
	-- empties it. Secret and Divine don't: pity stays a Mythic (owner, 2026-12-10).
	PITY_SUMMONS = 5000,
	PITY_RARITY = "Mythic",

	-- Below Secret, a hero the player already owns adds a grade, up to MAX_GRADE. After that a TOKEN_RARITY hero
	-- gives a mythic token, and any other hero gives nothing (owner, 2026-12-16: the 20-gem sale is
	-- gone). CRAFT_TOKENS mythic tokens craft any TOKEN_RARITY hero the player picks in the BAG,
	-- event heroes too; one they own gets a grade, like a duplicate, and one at MAX_GRADE can't be
	-- crafted. Studio's test save gets TEST_SAVE_MYTHIC_TOKENS if it has none.
	MAX_GRADE = 5,
	TOKEN_RARITY = "Mythic",
	CRAFT_TOKENS = 10,
	TEST_SAVE_MYTHIC_TOKENS = 20,

	-- A new player's first summon is free: this many heroes, at least FREE_RECRUITS_DIFFERENT of
	-- them different, and the best of them become the team.
	FREE_RECRUITS = 10,
	FREE_RECRUITS_DIFFERENT = 4,

	-- The summon log in the save keeps this many latest summons, for support questions (an x10 is
	-- one entry).
	LOG_LENGTH = 200,
}
SummonConfig.BANNERS.Standard.odds = SummonConfig.ODDS

-- Use the same threshold for the roll, BAG catalog and server-side redemption.
local secretRank = assert(table.find(SummonConfig.RARITY_ORDER, "Secret"), "Missing Secret rarity")
function SummonConfig.isHeroItem(rarity: string): boolean
	return (table.find(SummonConfig.RARITY_ORDER, rarity) or 0) >= secretRank
end

return SummonConfig
