--!strict
-- The HERO PASS (docs/HERO_PASS.md; owner, 2026-12-30): one paid pass outside every game mode, without a free row. Its
-- hero comes the moment it's bought, and the skin with the last of its tiers. ROUTINES (RoutinesConfig) and the daily and
-- weekly quests (RewardsConfig) move everybody along, also before they buy it, so buying it gives every tier they
-- reached at once.
-- It has no end: it's on sale until another pass follows it in PASSES.
--
-- Everything on it is shown before it's bought and nothing in it is rolled, so it isn't a paid random item. The tiers and
-- points are Claude's proposals.

-- What a tier gives. `skin`: the pass's own, a sealed copy (BAG > HEROES). There's no tier with its hero: buying it gives
-- one copy, and the others come from recruits (owner, 2026-12-30).
export type Prize = {
	gems: number?,
	ore: number?,
	emblemTokens: number?,
	large: number?,
	mythicTokens: number?,
	skin: boolean?,
}

export type Pass = {
	id: string,
	hero: string,
	skin: string,
	-- Robux, and the developer product (0: not on sale yet). Each pass has its own product, so a receipt that comes late
	-- still knows which one it was.
	price: number,
	product: number,
	tiers: { Prize },
}

local HeroPassConfig = {
	-- A day's routine is one tier, its five quests half of one, and a week's three quests one. So the routine alone takes 30
	-- days, and everything together 19.
	TIER_POINTS = 240,
	-- For each step of ROUTINES, the extra ones too.
	ROUTINE = 30,
	-- For each quest done, and for the last one of the day or the week on top.
	DAILY = 20,
	DAILY_ALL = 20,
	WEEKLY = 60,
	WEEKLY_ALL = 60,

	-- SKIP TIER (owner, 2026-12-31: "skip to next level 29 robux"): a developer product, bought as often as a player likes,
	-- for who has the pass. It's worth a whole tier, so the points they had into theirs stay. One product for every pass.
	SKIP_PRICE = 29,
	SKIP_PRODUCT = 3756906221,

	-- The last one is on sale. A pass keeps its id: saves name it.
	PASSES = {
		{
			id = "Masteros",
			hero = "Masteros",
			skin = "MasterosSecret",
			price = 999,
			product = 3756307205,
			tiers = {
				{ gems = 50000 },
				{ ore = 2000 },
				{ emblemTokens = 75 },
				{ large = 10 },
				{ mythicTokens = 5 },
				{ gems = 75000 },
				{ ore = 2500 },
				{ emblemTokens = 100 },
				{ large = 10 },
				{ mythicTokens = 5 },
				{ gems = 100000 },
				{ ore = 3000 },
				{ emblemTokens = 100 },
				{ large = 15 },
				{ mythicTokens = 10 },
				{ gems = 125000 },
				{ ore = 3500 },
				{ emblemTokens = 125 },
				{ large = 15 },
				{ mythicTokens = 10 },
				{ gems = 150000 },
				{ ore = 4000 },
				{ emblemTokens = 150 },
				{ large = 20 },
				{ mythicTokens = 10 },
				{ gems = 200000 },
				{ ore = 5000 },
				{ emblemTokens = 200 },
				{ gems = 300000 },
				{ skin = true },
			},
		},
	} :: { Pass },
}

return HeroPassConfig
