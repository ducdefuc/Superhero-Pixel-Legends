--!strict
-- The Robux shop (docs/MONETIZATION.md, owner 2026-12-16): the gamepasses, the Infinity Gem packs
-- (the only developer products besides each pass's gift product), what Infinity Gems buy and the
-- limits. Prices and numbers are Claude's proposals.
--
-- The Roblox ids are 0 until the passes and products are created on the Creator Dashboard (M6);
-- the shop shows a thing with a 0 id as not on sale yet. `price` is what the shop shows until it
-- has read the real price from Roblox (MarketplaceService:GetProductInfo); keep them the same.

export type Pass = {
	id: string,
	name: string,
	-- What it does, in the shop's words.
	blurb: string,
	price: number,
	gamePassId: number,
	-- The developer product that buys this pass for another player (owner: GIFT buttons).
	giftProductId: number,
	-- Its card's colours, top to deep (the icons come from UiIcons.Shop.Passes[id]).
	top: Color3,
	deep: Color3,
	-- A paid random item (Roblox's rules): not shown or sold where they're restricted.
	randomItem: boolean?,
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
	-- Created with the rest of the developer products in M6.
	AUCTION_SLOT_PRODUCT = 0,
	AUCTION_SLOT_PRICE = 50,
	-- The shop's tabs, left to right.
	TABS = { "Infinity", "Passes" },

	-- The order the passes show in. Ids are what the save keeps (SaveData.passes).
	PASS_ORDER = {
		"VIP",
		"DoubleGems",
		"DoubleLuck",
		"TripleSpeed",
		"SkipReveal",
		"DoubleHeroXp",
		"DoubleDrops",
		"SkipFight",
		"AutoEquip",
		"InstantEmblem",
		"BiggerBag",
		"BiggerPetBag",
	},

	PASSES = {
		VIP = {
			id = "VIP",
			name = "VIP",
			blurb = "+25% GEMS, A DAILY 2,000 GEMS + 5 INFINITY GEMS AND A GOLD VIP TAG",
			price = 349,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(186, 128, 24),
			deep = Color3.fromRGB(92, 52, 8),
		},
		DoubleGems = {
			id = "DoubleGems",
			name = "2X GEMS",
			blurb = "DOUBLE THE GEMS EVERY FIGHT PAYS, OFFLINE LOOT TOO",
			price = 399,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(32, 138, 236),
			deep = Color3.fromRGB(14, 48, 112),
		},
		DoubleLuck = {
			id = "DoubleLuck",
			name = "2X RECRUIT LUCK",
			blurb = "DOUBLE THE CHANCE OF LEGENDARY AND BETTER ON EVERY RECRUIT",
			price = 449,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(44, 164, 92),
			deep = Color3.fromRGB(14, 70, 38),
			randomItem = true,
		},
		TripleSpeed = {
			id = "TripleSpeed",
			name = "3X SPEED",
			blurb = "FIGHT AT 3X SPEED (2X IS FREE)",
			price = 149,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(24, 170, 206),
			deep = Color3.fromRGB(10, 66, 102),
		},
		SkipReveal = {
			id = "SkipReveal",
			name = "SKIP RECRUIT ANIMATION",
			blurb = "GO STRAIGHT TO THE RESULTS OF EVERY RECRUIT",
			price = 99,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(196, 44, 150),
			deep = Color3.fromRGB(84, 14, 70),
		},
		DoubleHeroXp = {
			id = "DoubleHeroXp",
			name = "2X HERO XP",
			blurb = "HEROES EARN DOUBLE XP BY FIGHTING",
			price = 249,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(124, 72, 214),
			deep = Color3.fromRGB(50, 24, 104),
		},
		DoubleDrops = {
			id = "DoubleDrops",
			name = "2X GEAR & BOSS DROPS",
			blurb = "DOUBLE THE CHANCE OF EVERY GEAR DROP AND DOUBLE WORLD BOSS LOOT BAGS",
			price = 399,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(214, 84, 30),
			deep = Color3.fromRGB(100, 30, 10),
		},
		SkipFight = {
			id = "SkipFight",
			name = "SKIP FIGHT",
			blurb = "WIN ANY STORY STAGE YOU'VE CLEARED BEFORE INSTANTLY, WITH ITS FULL PAY",
			price = 299,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(200, 40, 56),
			deep = Color3.fromRGB(88, 12, 24),
		},
		AutoEquip = {
			id = "AutoEquip",
			name = "AUTO EQUIP BEST",
			blurb = "ONE TAP PUTS YOUR STRONGEST GEAR ON EVERY HERO IN THE TEAM",
			price = 149,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(96, 110, 136),
			deep = Color3.fromRGB(36, 42, 60),
		},
		InstantEmblem = {
			id = "InstantEmblem",
			name = "INSTANT EMBLEM ROLL",
			blurb = "ROLL MANY EMBLEMS AT ONCE, INSTANTLY: THE BEST ONE IS KEPT",
			price = 249,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(168, 36, 46),
			deep = Color3.fromRGB(72, 10, 18),
		},
		BiggerBag = {
			id = "BiggerBag",
			name = "BIGGER BAG",
			blurb = "+200 GEAR BAG SLOTS (300 IN ALL)",
			price = 199,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(150, 92, 44),
			deep = Color3.fromRGB(68, 36, 14),
		},
		BiggerPetBag = {
			id = "BiggerPetBag",
			name = "BIGGER PET BAG",
			blurb = "+100 PET SLOTS (200 IN ALL)",
			price = 199,
			gamePassId = 0,
			giftProductId = 0,
			top = Color3.fromRGB(24, 160, 140),
			deep = Color3.fromRGB(8, 66, 60),
		},
	} :: { [string]: Pass },

	-- The Infinity Gem packs, smallest first.
	PACKS = {
		{ id = "Pouch", name = "INFINITY POUCH", gems = 100, price = 49, productId = 0 },
		{ id = "Handful", name = "INFINITY HANDFUL", gems = 1000, price = 99, productId = 0 },
		{ id = "Stack", name = "INFINITY STACK", gems = 2500, price = 249, productId = 0, tag = "POPULAR" },
		{ id = "Chest", name = "INFINITY CHEST", gems = 5000, price = 499, productId = 0 },
		{ id = "Vault", name = "INFINITY VAULT", gems = 10000, price = 999, productId = 0, tag = "BEST VALUE" },
	} :: { Pack },
	-- The first buy of each pack gives this many times its gems.
	FIRST_BUY_TIMES = 2,

	-- What the passes change.
	VIP_GEMS = 0.25,
	VIP_GIFT_GEMS = 2000,
	VIP_GIFT_INFINITY = 5,
	DOUBLE_GEMS = 2,
	-- Friends in the same server: each adds FRIEND_GEMS to the gems a fight pays, counting up to
	-- FRIEND_MAX of them (+25%). Not a pass, but it stacks with them the same way (Passes.gemTimes).
	FRIEND_GEMS = 0.05,
	FRIEND_MAX = 5,
	DOUBLE_HERO_XP = 2,
	-- 2x Recruit Luck multiplies these rarities' chances; Rare gives up the difference.
	LUCK_TIMES = 2,
	LUCK_RARITIES = { "Legendary", "Mythic", "Secret", "Divine" },
	DOUBLE_DROPS = 2,
	BIGGER_BAG = 200,
	BIGGER_PET_BAG = 100,
	-- The battle speed the free player tops out at (3x needs TripleSpeed).
	FREE_SPEED = 2,

	-- What Infinity Gems buy.
	INFINITY_RECRUIT_COST = 100, -- per hero
	-- A revive's cost, by how many the battle has had already; no more after the last.
	REVIVE_COSTS = { 15, 30, 60 },
	-- How long (real seconds, at any battle speed) a fallen team waits for REVIVE before it loses.
	REVIVE_WAIT = 8,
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

-- What a developer product id is: a pack, a pass's gift, or nil.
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
		if pass.giftProductId == productId then
			return nil, pass
		end
	end
	return nil, nil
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
