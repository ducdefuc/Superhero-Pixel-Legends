--!strict
-- The Robux shop (docs/MONETIZATION.md, owner 2026-12-16): the gamepasses, the Infinity Gem packs
-- (the only developer products besides each pass's own, the +1 Auction Slot and the pass
-- upgrades), what Infinity Gems buy and the limits. The Robux prices are the owner's (2026-12-18); the pack amounts
-- are Claude's proposal for those prices, which the owner chose (2026-12-18: each bigger pack gives
-- more gems per Robux); the rest are proposals.
--
-- The Roblox ids are the game passes and developer products created on the experience (M6,
-- 2026-12-18, universe 10782365548); a 0 id would show as not on sale yet. `price` is what the shop
-- shows until it has read the real price from Roblox (MarketplaceService:GetProductInfo); keep them
-- the same as the Creator Dashboard's.

export type Pass = {
	id: string,
	name: string,
	-- What it does, in the shop's words.
	blurb: string,
	price: number,
	-- The gamepass on Roblox. The game doesn't prompt it any more: one bought on Roblox itself is on at once and isn't
	-- an item (ShopService).
	gamePassId: number,
	-- The developer product the game sells the pass with, for the player or as a GIFT: one sealed copy in the BAG.
	productId: number,
	-- Its card's colours, top to deep (the icons come from UiIcons.Shop.Passes[id]).
	top: Color3,
	deep: Color3,
	-- A paid random item (Roblox's rules): not shown or sold where they're restricted.
	randomItem: boolean?,
	-- What it did is free for everyone now: it isn't shown, sold, gifted, used, traded or auctioned any more. It stays
	-- here because saves, VIP's XP and sealed copies still know it.
	free: boolean?,
}

-- What a pass can be raised by, one developer product bought again and again (ShopConfig.UPGRADES).
export type Upgrade = {
	price: number,
	productId: number,
	-- What the pass gives by itself, and what each upgrade adds: to the multiplier, or bag slots.
	base: number,
	step: number,
	-- What the ones bought before `step` was lowered go on adding (SaveData.gemUpgradesOld).
	oldStep: number?,
}

export type Pack = {
	id: string,
	name: string,
	-- Infinity Gems it gives (twice that on the first buy of this pack).
	gems: number,
	price: number,
	productId: number,
	-- A tag over its card ("POPULAR", "BEST VALUE").
	tag: string?,
}

local ShopConfig = {
	-- The +1 Auction Slot developer product (docs/AUCTION_HOUSE.md, "Extra slots").
	AUCTION_SLOT_PRODUCT = 3747383675,
	AUCTION_SLOT_PRICE = 50,
	-- The shop's tabs, left to right, after LIMITED (EventOffers.tabs). SKINS is the first (owner, 2026-12-28).
	TABS = { "Skins", "Infinity", "Passes", "Vip" },

	-- The passes on sale, in the order they show in (owner, 2026-12-27). Ids are what the save keeps (SaveData.passes).
	PASS_ORDER = {
		"VIP",
		"DoubleGems",
		"DoubleLuck",
		"DoubleDrops",
		"TripleSpeed",
		"SkipReveal",
		"SkipFight",
		"InstantEmblem",
		"AutoEquip",
		"DoubleHeroXp",
		"BiggerBag",
		"BiggerPetBag",
		"DoublePlaytime",
	},

	PASSES = {
		VIP = {
			id = "VIP",
			name = "VIP",
			blurb = "UNLOCKS 15 VIP LEVELS: MORE GEMS, XP AND ORE, A DAILY GIFT AND A CROWN",
			price = 199,
			gamePassId = 2128964462,
			productId = 3747383794,
			top = Color3.fromRGB(186, 128, 24),
			deep = Color3.fromRGB(92, 52, 8),
		},
		DoubleGems = {
			id = "DoubleGems",
			name = "2X GEMS",
			blurb = "DOUBLE THE GEMS EVERY FIGHT PAYS, OFFLINE LOOT TOO",
			price = 249,
			gamePassId = 2132306345,
			productId = 3747383810,
			top = Color3.fromRGB(32, 138, 236),
			deep = Color3.fromRGB(14, 48, 112),
		},
		-- The playtime streak's gems (docs/PLAYTIME.md; owner, 2026-12-28).
		DoublePlaytime = {
			id = "DoublePlaytime",
			name = "2X PLAYTIME STREAK",
			blurb = "DOUBLE THE GEMS OF ALL 7 PLAYTIME STREAK DAYS: 300,000 UP TO 2,000,000 A DAY",
			price = 399,
			gamePassId = 2134140167,
			productId = 3754563680,
			top = Color3.fromRGB(98, 96, 240),
			deep = Color3.fromRGB(34, 26, 112),
		},
		DoubleLuck = {
			id = "DoubleLuck",
			name = "2X RECRUIT LUCK",
			blurb = "DOUBLE THE CHANCE OF LEGENDARY AND BETTER ON EVERY RECRUIT",
			price = 199,
			gamePassId = 2130356460,
			productId = 3747383827,
			top = Color3.fromRGB(44, 164, 92),
			deep = Color3.fromRGB(14, 70, 38),
			randomItem = true,
		},
		TripleSpeed = {
			id = "TripleSpeed",
			name = "3X SPEED",
			blurb = "FIGHT AT 3X SPEED (2X IS FREE)",
			price = 49,
			gamePassId = 2130284468,
			productId = 3747383923,
			top = Color3.fromRGB(24, 170, 206),
			deep = Color3.fromRGB(10, 66, 102),
		},
		SkipReveal = {
			id = "SkipReveal",
			name = "SKIP RECRUIT ANIMATION",
			blurb = "SKIP TO THE RESULTS, OR HIDE AUTO RECRUIT'S POP-UPS AND PLAY ON",
			price = 49,
			gamePassId = 2132312356,
			productId = 3747383946,
			top = Color3.fromRGB(196, 44, 150),
			deep = Color3.fromRGB(84, 14, 70),
		},
		DoubleHeroXp = {
			id = "DoubleHeroXp",
			name = "2X HERO XP",
			blurb = "HEROES EARN DOUBLE XP BY FIGHTING",
			price = 29,
			gamePassId = 2129128467,
			productId = 3747383967,
			top = Color3.fromRGB(124, 72, 214),
			deep = Color3.fromRGB(50, 24, 104),
		},
		DoubleDrops = {
			id = "DoubleDrops",
			name = "2X GEAR & BOSS DROPS",
			blurb = "DOUBLE EVERY GEAR DROP CHANCE AND WORLD BOSS LOOT BAGS",
			price = 199,
			gamePassId = 2130506446,
			productId = 3747384053,
			top = Color3.fromRGB(214, 84, 30),
			deep = Color3.fromRGB(100, 30, 10),
		},
		SkipFight = {
			id = "SkipFight",
			name = "SKIP FIGHT",
			blurb = "WIN A CLEARED STORY STAGE INSTANTLY, 20 TIMES A DAY",
			price = 99,
			gamePassId = 2132162395,
			productId = 3747384067,
			top = Color3.fromRGB(200, 40, 56),
			deep = Color3.fromRGB(88, 12, 24),
		},
		AutoEquip = {
			id = "AutoEquip",
			name = "AUTO EQUIP BEST",
			blurb = "ONE TAP FILLS THE TEAM WITH YOUR 4 STRONGEST HEROES BY POWER",
			price = 49,
			gamePassId = 2130350454,
			productId = 3747384092,
			top = Color3.fromRGB(96, 110, 136),
			deep = Color3.fromRGB(36, 42, 60),
		},
		InstantEmblem = {
			id = "InstantEmblem",
			name = "INSTANT EMBLEM ROLL",
			blurb = "ROLL MANY EMBLEMS AT ONCE, INSTANTLY: THE BEST ONE IS KEPT",
			price = 69,
			gamePassId = 2130098482,
			productId = 3747384174,
			top = Color3.fromRGB(168, 36, 46),
			deep = Color3.fromRGB(72, 10, 18),
		},
		BiggerBag = {
			id = "BiggerBag",
			name = "BIGGER BAG",
			blurb = "+200 GEAR BAG SLOTS (300 IN ALL)",
			price = 39,
			gamePassId = 2132810268,
			productId = 3747384180,
			top = Color3.fromRGB(150, 92, 44),
			deep = Color3.fromRGB(68, 36, 14),
		},
		BiggerPetBag = {
			id = "BiggerPetBag",
			name = "BIGGER PET BAG",
			blurb = "+100 PET SLOTS (200 IN ALL)",
			price = 39,
			gamePassId = 2132648285,
			productId = 3747384190,
			top = Color3.fromRGB(24, 160, 140),
			deep = Color3.fromRGB(8, 66, 60),
		},
		-- Gear's AUTO SELL in the BAG: a pass from 2026-12-24 until 2027-01-01, when the owner made both AUTO SELLs free.
		AutoSell = {
			id = "AutoSell",
			name = "AUTO SELL GEAR",
			blurb = "AUTO SELL IS FREE FOR EVERYONE NOW",
			free = true,
			price = 39,
			gamePassId = 2129717656,
			productId = 3750981051,
			top = Color3.fromRGB(156, 180, 40),
			deep = Color3.fromRGB(58, 72, 12),
		},
		-- The pets' AUTO SELL (PetAutoSell), free since the same day. It was MULTI SELL PETS until 2026-12-31.
		MultiSell = {
			id = "MultiSell",
			name = "AUTO SELL PETS",
			blurb = "AUTO SELL IS FREE FOR EVERYONE NOW",
			free = true,
			price = 39,
			gamePassId = 2132748113,
			productId = 3749742875,
			top = Color3.fromRGB(210, 66, 104),
			deep = Color3.fromRGB(88, 16, 46),
		},
	} :: { [string]: Pass },

	-- What a sealed pass is among the BAG's and the Auction House's items (Claude's proposal).
	PASS_RARITY = "Legendary",

	-- The passes that can be upgraded, and how far (owner, 2026-12-27): each upgrade is kept for good and adds
	-- the same again, UPGRADES_MOST times. Totals with all of them: gems, luck and drops 3x, hero XP 4x,
	-- 500 gear and 400 pet slots. Luck can't go past about 3.08x: the Infinity banner has no more Rare to give
	-- up. DoubleGems' product is the Gem Multiplier, sold on its own for a while (Passes.totalOf). Its upgrades added
	-- 0.4x each, 6x in all, until 2027-01-01, when the owner lowered them; the ones bought before keep that.
	UPGRADES_MOST = 10,
	UPGRADES = {
		DoubleGems = { price = 199, productId = 3753306590, base = 2, step = 0.1, oldStep = 0.4 },
		DoubleLuck = { price = 149, productId = 3753315187, base = 2, step = 0.1 },
		DoubleDrops = { price = 149, productId = 3753315200, base = 2, step = 0.1 },
		DoubleHeroXp = { price = 19, productId = 3753315215, base = 2, step = 0.2 },
		BiggerBag = { price = 19, productId = 3753315234, base = 200, step = 20 },
		BiggerPetBag = { price = 19, productId = 3753315248, base = 100, step = 20 },
	} :: { [string]: Upgrade },

	-- The Infinity Gem packs, smallest first.
	PACKS = {
		{ id = "Pouch", name = "INFINITY POUCH", gems = 200, price = 19, productId = 3747383500 },
		{ id = "Handful", name = "INFINITY HANDFUL", gems = 1100, price = 99, productId = 3747383517 },
		{ id = "Stack", name = "INFINITY STACK", gems = 2400, price = 199, productId = 3747383537, tag = "POPULAR" },
		{ id = "Chest", name = "INFINITY CHEST", gems = 5200, price = 399, productId = 3747383635 },
		{
			id = "Vault",
			name = "INFINITY VAULT",
			gems = 10000,
			price = 699,
			productId = 3747383659,
			tag = "BEST VALUE",
		},
	} :: { Pack },
	-- The first buy of each pack gives this many times its gems.
	FIRST_BUY_TIMES = 2,

	-- What else changes the pay (the upgradeable passes: UPGRADES; VIP's part: VipConfig.LEVELS).
	-- Friends in the same server: each adds FRIEND_GEMS to the gems a fight pays, counting up to
	-- FRIEND_MAX of them (+25%). Not a pass, but it stacks with them the same way (Passes.gemTimes).
	FRIEND_GEMS = 0.05,
	FRIEND_MAX = 5,
	-- What DoublePlaytime makes of the playtime streak's gems. Its blurb above says the numbers too.
	PLAYTIME_TIMES = 2,
	-- 2x Recruit Luck multiplies these rarities' chances; Rare gives up the difference.
	LUCK_RARITIES = { "Legendary", "Mythic", "Secret", "Divine" },
	-- The battle speed the free player tops out at (3x needs TripleSpeed).
	FREE_SPEED = 2,

	-- What Infinity Gems buy.
	INFINITY_RECRUIT_COST = 100, -- per hero
	-- A revive's cost, by how many the battle has had already; no more after the last.
	REVIVE_COSTS = { 15, 30, 60 },
	-- How long (real seconds, at any battle speed) a fallen team waits for REVIVE before it loses.
	REVIVE_WAIT = 8,
	-- How often SKIP (the Skip Fight pass) works in a UTC day. It had no limit until 2026-12-23, when the
	-- owner stopped gear being farmed by skipping non-stop. The pass's blurb above says the number too.
	SKIPS_PER_DAY = 20,
	BEAT_FLOOR_COST = 25,
	BEAT_FLOOR_PER_DAY = 10,

	-- A gift whose receiver can't be found (or who has the pass by then) goes to the buyer, or, if
	-- they have it too, becomes this many Infinity Gems per Robux the pass costs.
	GIFT_REFUND_PER_ROBUX = 1,

	-- How many purchase ids each save keeps (ProfileStore's receipt pattern) and log entries.
	RECEIPTS_KEPT = 100,
	LOG_LENGTH = 100,
}

-- The pass with this id (anything), or nil.
function ShopConfig.pass(id: unknown): Pass?
	if typeof(id) ~= "string" then
		return nil
	end
	return ShopConfig.PASSES[id]
end

-- The pack with this id (anything), or nil.
function ShopConfig.pack(id: unknown): Pack?
	for _, pack in ShopConfig.PACKS do
		if pack.id == id then
			return pack
		end
	end
	return nil
end

-- What a developer product id is: a pack, a pass (for the player or as a gift), or nil.
function ShopConfig.product(productId: number): (Pack?, Pass?)
	if productId == 0 then
		return nil, nil
	end
	for _, pack in ShopConfig.PACKS do
		if pack.productId == productId then
			return pack, nil
		end
	end
	for _, pass in ShopConfig.PASSES do
		if pass.productId == productId then
			return nil, pass
		end
	end
	return nil, nil
end

-- The id of the pass a developer product upgrades, or nil.
function ShopConfig.upgradeOf(productId: number): string?
	if productId == 0 then
		return nil
	end
	for passId, upgrade in ShopConfig.UPGRADES do
		if upgrade.productId == productId then
			return passId
		end
	end
	return nil
end

-- The pass a gamepass id is, or nil.
function ShopConfig.passByGamePass(gamePassId: number): Pass?
	if gamePassId == 0 then
		return nil
	end
	for _, pass in ShopConfig.PASSES do
		if pass.gamePassId == gamePassId then
			return pass
		end
	end
	return nil
end

return ShopConfig
