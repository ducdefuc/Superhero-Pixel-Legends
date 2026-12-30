--!strict
-- Numbers for summoning heroes with gems: the standard banner's prices and odds, the pity counter,
-- what duplicates turn into and the free recruits a new player starts with.

export type EventBanner = {
	-- Its dates in LimitedEvents, and the showcase SummonBanners draws for it.
	id: string,
	title: string,
	-- Under the title.
	line: string,
	-- The only heroes it has of these rarities. The other rarities have all of Standard's.
	only: { [string]: { string } },
	-- How many times its tier's chance these rarities have. Rare gives up the difference.
	boost: { [string]: number },
	-- While it runs, its heroes can't be recruited on Standard or for free.
	exclusive: boolean,
}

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
		-- Each recruit costs ShopConfig.INFINITY_RECRUIT_COST Infinity Gems and no regular
		-- gems (`cost` 0). This is a paid random item,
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
	-- The buttons shown for Infinity and the counts accepted by the server.
	INFINITY_BANNER = "Infinity",
	INFINITY_COUNTS = { 1, 10 },
	-- Lucky Recruits (owner, 2026-12-27): the BAG item that pays for an INFINITY recruit, one for each
	-- hero, with that tier's odds, pity and luck. They're earned, never sold for Robux or Infinity
	-- Gems, so they work where paid random items are restricted too. Doom Tokens are sold for Robux, so
	-- the event doesn't give them there (DoomTokens.paidRandom). Studio's test save gets
	-- TEST_SAVE_LUCKY_RECRUITS if it has none.
	TEST_SAVE_LUCKY_RECRUITS = 25,
	-- The recruit menu's two banners. Each uses any of the Normal / Gold / Diamond / Infinity tiers in
	-- BANNERS above and shares the same 5,000 Mythic pity.
	POOL_ORDER = { "Event", "Standard" },
	-- Standard's featured Mythic (its own banner until the owner put it in Standard, 2026-12-23): a
	-- new one every 20 minutes (never twice in a row), with a 50/50 split between it and another
	-- eligible Mythic whenever Mythic hits.
	FEATURED = {
		INTERVAL = 20 * 60,
		RATE_UP_CHANCE = 0.5,
	},
	-- The LIMITED tab's banners, one after another (SummonOdds.eventBanner): each takes over the second
	-- it starts, and the last one stays up as ended until the next. Their dates are in LimitedEvents.
	EVENT_BANNERS = {
		-- Two Mythics share every Mythic, 50/50, and can't be recruited anywhere else until it ends.
		-- Then they join Standard's Mythics and its featured rotation.
		{
			id = "AsgardianRivals",
			title = "ASGARDIAN RIVALS",
			line = "LIMITED MYTHIC BANNER",
			only = { Mythic = { "ThunderHero", "Hellene" } },
			boost = {},
			exclusive = true,
		},
		-- docs/EMPEROR_GOD.md, the EMPEROR GOD event's banner: Dr Demise is every Divine, at double the Divine chance. He keeps his
		-- usual chance on Standard, so nobody loses anything.
		{
			id = "EmperorGod",
			title = "DR DEMISE",
			line = "LIMITED: EVERY DIVINE YOU RECRUIT IS HIM",
			only = { Divine = { "DrDemice" } },
			boost = { Divine = 2 },
			exclusive = false,
		},
	} :: { EventBanner },
	-- The pulls a summon can be (1, 10 or 50).
	COUNTS = { 1, 10, 50 },

	-- Worst to best.
	RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" },

	-- Pity: every summon adds 1 (an x10 adds 10). The summon that fills it is a guaranteed
	-- PITY_RARITY (the best rarity below it that has heroes, if it has none), and any PITY_RARITY
	-- empties it. Secret and Divine don't: pity stays a Mythic (owner, 2026-12-10).
	PITY_SUMMONS = 5000,
	PITY_RARITY = "Mythic",

	-- Below Secret, a hero the player already owns adds a grade, up to MAX_GRADE. After that it gives MAXED_GEMS
	-- by its rarity (owner, 2026-12-29: "a little bit of diamonds back", 20 at the most; from 2026-12-16 it gave
	-- nothing), and a TOKEN_RARITY hero a mythic token too. The same on every tier, and no gem boost counts. Secret
	-- and Divine aren't in it: they stay items in the BAG. CRAFT_TOKENS mythic tokens craft any TOKEN_RARITY hero the player picks in the BAG,
	-- event heroes too; one they own gets a grade, like a duplicate, and one at MAX_GRADE can't be
	-- crafted. Studio's test save gets TEST_SAVE_MYTHIC_TOKENS if it has none.
	MAX_GRADE = 5,
	MAXED_GEMS = { Rare = 5, Epic = 10, Legendary = 15, Mythic = 20 } :: { [string]: number },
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
