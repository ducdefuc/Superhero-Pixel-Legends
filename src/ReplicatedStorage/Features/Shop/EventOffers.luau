--!strict
-- The skins, bundles and heroes the SHOP sells for Robux, in two tabs:
-- - LIMITED: what a limited event sells while it runs (docs/EMPEROR_GOD.md, "Prices and what they buy"), and the
--   weekly bundle, whose skin changes every 7 days on every server at once (docs/SKINS.md).
-- - SKINS: a skin at a time, always on sale (docs/SKINS.md).
-- The New Year event's skins and its hero are in neither: its own window sells them (docs/NEW_YEAR_EVENT.md).
-- Every offer is a developer product that gives a hero skin, a hero or both, some with currencies on top. Both come
-- sealed, as BAG items that can be traded, so they're sold as often as a player likes (owner: skins 2026-12-27,
-- heroes 2026-12-28). The server asks `refusal` before it prompts, and Server/Shop/OfferGrant gives what was
-- paid for.
local EventClock = require(script.Parent.Parent.Events.EventClock)
local SkinDefinitions = require(script.Parent.Parent.Skins.SkinDefinitions)
local ShopConfig = require(script.Parent.ShopConfig)

export type Offer = {
	id: string,
	-- The LimitedEvents window it's sold in; nil if it isn't an event's.
	event: string?,
	-- A weekly bundle's place in the rotation (EventOffers.turn): only sold while it's its week.
	turn: number?,
	name: string,
	price: number,
	-- The developer products on Roblox. 0: it doesn't exist yet, and the shop says so.
	productId: number,
	-- Whether it can be bought for another player, and the product that does.
	gift: boolean,
	giftProductId: number,
	-- What it gives: a skin (SkinDefinitions), a Secret or Divine hero (HeroDefinitions), or both. And what comes on
	-- top.
	skin: string?,
	hero: string?,
	infinityGems: number,
	gems: number,
	ore: number,
	emblemTokens: number,
}

local EventOffers = {}

-- The LIMITED tab's id, before ShopConfig.TABS, and the SKINS tab's, one of them.
EventOffers.TAB = "Event"
EventOffers.SKINS_TAB = "Skins"
-- What the New Year event's window sells (Client/NewYear), which are no tabs of the shop's: its skins, and its hero's
-- bundle.
EventOffers.NEW_YEAR_TAB = "NewYear"
EventOffers.LIMITED_HERO_TAB = "LimitedHero"

-- The skins that are always on sale, in the order SKINS shows them. One with a bundle is also the weekly
-- bundle's in its turn, in the same order. Every bundle has a product of its own, so a receipt gives the skin
-- that was on the banner even if the week turned before it was paid. The products are on Roblox since 2026-12-27.
local SKINS: { { skin: string, productId: number, giftProductId: number, bundleProductId: number? } } = {
	{
		skin = "RedWitchSecret",
		productId = 3753792241,
		giftProductId = 3753792707,
		bundleProductId = 3753793073,
	},
	{
		skin = "ProfessorMagnetSecret",
		productId = 3753792597,
		giftProductId = 3753792731,
		bundleProductId = 3753793089,
	},
	{
		skin = "CrisisSecret",
		productId = 3753792615,
		giftProductId = 3753792762,
		bundleProductId = 3753793111,
	},
	{
		skin = "SaberSecret",
		productId = 3753792643,
		giftProductId = 3753792800,
		bundleProductId = 3753793135,
	},
	{
		skin = "InvisibleHeroSecret",
		productId = 3753792663,
		giftProductId = 3753792832,
		bundleProductId = 3753793154,
	},
	{
		skin = "OracleSecret",
		productId = 3753792679,
		giftProductId = 3753792854,
		bundleProductId = 3753793182,
	},
	-- The arena's season 1 skin, sold too (owner, 2026-12-28). It has no bundle, so the weeks stay as they were.
	{
		skin = "GodKillerSecret",
		productId = 3754200150,
		giftProductId = 3754200223,
	},
}
-- The owner's prices (2026-12-27).
local SKIN_PRICE, BUNDLE_PRICE = 499, 1199
-- The New Year event's LIMITED skins, in the order its window shows them, and their price (the owner's, 2026-12-31).
-- They're Mythic heroes' and cost the same, except the first: the event's own limited hero's, with a price of its own.
-- The products are on Roblox since that day.
local NEW_YEAR: { { skin: string, price: number?, productId: number, giftProductId: number } } = {
	{ skin = "HappyHoganNewYear", price = 499, productId = 3757183085, giftProductId = 3757183110 },
	{ skin = "AngryHeroNewYear", productId = 3757139081, giftProductId = 3757140799 },
	{ skin = "JeanGravyNewYear", productId = 3757139425, giftProductId = 3757140831 },
	{ skin = "MadRobotNewYear", productId = 3757139454, giftProductId = 3757140855 },
	{ skin = "MetalSurferNewYear", productId = 3757139487, giftProductId = 3757140889 },
	{ skin = "ThunderHeroNewYear", productId = 3757139510, giftProductId = 3757140921 },
	{ skin = "SorcererHeroNewYear", productId = 3757139541, giftProductId = 3757140952 },
	{ skin = "SkullRiderNewYear", productId = 3757139579, giftProductId = 3757140977 },
	{ skin = "QuantumLightNewYear", productId = 3757139609, giftProductId = 3757141022 },
	{ skin = "StormMutantNewYear", productId = 3757139649, giftProductId = 3757141051 },
	{ skin = "MindProfessorNewYear", productId = 3757139670, giftProductId = 3757141086 },
	{ skin = "HelleneNewYear", productId = 3757139687, giftProductId = 3757141118 },
	{ skin = "RingHeroNewYear", productId = 3757140036, giftProductId = 3757141484 },
	{ skin = "ConquerorNewYear", productId = 3757140069, giftProductId = 3757141512 },
	{ skin = "SentiRobotNewYear", productId = 3757140109, giftProductId = 3757141537 },
	{ skin = "CantoHeroNewYear", productId = 3757140144, giftProductId = 3757141582 },
	{ skin = "LivingBeamHeroNewYear", productId = 3757140184, giftProductId = 3757141614 },
	{ skin = "WonderSkrollHeroNewYear", productId = 3757140224, giftProductId = 3757141673 },
	{ skin = "AbomHeroNewYear", productId = 3757140259, giftProductId = 3757141710 },
	{ skin = "RedAngryHeroHeroNewYear", productId = 3757140293, giftProductId = 3757141740 },
	{ skin = "ExudosHeroNewYear", productId = 3757140317, giftProductId = 3757141773 },
	{ skin = "MoleGuyGagintoHeroNewYear", productId = 3757140336, giftProductId = 3757141804 },
}
local NEW_YEAR_PRICE = 299
-- When the first bundle's week began (00:00 UTC), and how long a week is. It goes round from there for good.
local FIRST_WEEK = DateTime.fromUniversalTime(2026, 12, 27).UnixTimestamp
local WEEK = 7 * 24 * 60 * 60

-- In the order the tabs show them; the weekly bundles go in after the event's bundle, and the skins at the end
-- (below). The bundle's contents and price (2026-12-24, its Infinity Gems
-- 2026-12-25) and Dr Demise's price (2026-12-25) are the owner's; the skin's price is a proposal. The
-- products are on Roblox since 2026-12-25 (docs/EMPEROR_GOD.md says whether they're switched on).
EventOffers.LIST = {
	{
		id = "EmperorGodBundle",
		event = "EmperorGod",
		name = "EMPEROR GOD BUNDLE",
		price = 1499,
		productId = 3751783099,
		gift = false,
		giftProductId = 0,
		skin = "EmperorGod",
		infinityGems = 15000,
		gems = 150000,
		ore = 30000,
		emblemTokens = 500,
	},
	{
		id = "EmperorGodSkin",
		event = "EmperorGod",
		name = "EMPEROR GOD SKIN",
		price = 699,
		productId = 3751783026,
		gift = true,
		giftProductId = 3751783096,
		skin = "EmperorGod",
		infinityGems = 0,
		gems = 0,
		ore = 0,
		emblemTokens = 0,
	},
	{
		id = "DrDemise",
		event = "EmperorGod",
		name = "DR DEMISE",
		price = 3999,
		productId = 3751783103,
		gift = false,
		giftProductId = 0,
		hero = "DrDemice",
		infinityGems = 0,
		gems = 0,
		ore = 0,
		emblemTokens = 0,
	},
} :: { Offer }

-- How many weekly bundles there are.
local turns = 0
for _, sold in SKINS do
	local name = string.upper(SkinDefinitions[sold.skin].name)
	if sold.bundleProductId then
		turns += 1
		-- What's in it is the Emperor God bundle's (owner, 2026-12-27).
		table.insert(EventOffers.LIST, 1 + turns, {
			id = `{sold.skin}Bundle`,
			turn = turns,
			name = `{name} BUNDLE`,
			price = BUNDLE_PRICE,
			productId = sold.bundleProductId,
			gift = false,
			giftProductId = 0,
			skin = sold.skin,
			infinityGems = 15000,
			gems = 150000,
			ore = 30000,
			emblemTokens = 500,
		})
	end
	table.insert(EventOffers.LIST, {
		id = `{sold.skin}Skin`,
		name = `{name} SKIN`,
		price = SKIN_PRICE,
		productId = sold.productId,
		gift = true,
		giftProductId = sold.giftProductId,
		skin = sold.skin,
		infinityGems = 0,
		gems = 0,
		ore = 0,
		emblemTokens = 0,
	})
end

for _, sold in NEW_YEAR do
	table.insert(EventOffers.LIST, {
		id = `{sold.skin}Skin`,
		event = "NewYear",
		name = `{string.upper(SkinDefinitions[sold.skin].name)} SKIN`,
		price = sold.price or NEW_YEAR_PRICE,
		productId = sold.productId,
		gift = true,
		giftProductId = sold.giftProductId,
		skin = sold.skin,
		infinityGems = 0,
		gems = 0,
		ore = 0,
		emblemTokens = 0,
	})
end

-- The New Year event's own hero with his skin (owner, 2026-12-31: R$ 999, with gems, ore and emblem tokens). How much
-- of those is Claude's proposal: what the other bundles have, without their Infinity Gems.
table.insert(EventOffers.LIST, {
	id = "HappyHoganBundle",
	event = "NewYear",
	name = "HAPPY HOMAN BUNDLE",
	price = 999,
	productId = 3757183058,
	gift = false,
	giftProductId = 0,
	skin = "HappyHoganNewYear",
	hero = "HappyHogan",
	infinityGems = 0,
	gems = 150000,
	ore = 30000,
	emblemTokens = 500,
})

-- SUPER LUCK's refill (owner, 2026-12-25): `fights` more against the event's boss, on top of the day's
-- (RaidsRules.addLuck), as often as a player likes. It isn't in LIST: it has no banner and nobody owns it, the
-- event screen sells it. What it buys is a chance at a hero, so to Roblox it's a paid random item: it isn't
-- sold where those are restricted, and the screen shows the odds.
EventOffers.REFILL = {
	event = "EmperorGod",
	name = "+3 SUPER LUCK FIGHTS",
	price = 49,
	productId = 3751783106,
	fights = 3,
}

-- The offer with this id (anything), or nil.
function EventOffers.get(id: unknown): Offer?
	for _, offer in EventOffers.LIST do
		if offer.id == id then
			return offer
		end
	end
	return nil
end

-- The offer that sells this skin on its own, or nil.
function EventOffers.ofSkin(skinId: string): Offer?
	for _, offer in EventOffers.LIST do
		if offer.skin == skinId and offer.hero == nil and offer.infinityGems == 0 then
			return offer
		end
	end
	return nil
end

-- The offer a developer product sells and whether it's the gift of it, or nil.
function EventOffers.product(productId: number): (Offer?, boolean)
	if productId ~= 0 then
		for _, offer in EventOffers.LIST do
			if offer.productId == productId then
				return offer, false
			elseif offer.giftProductId == productId then
				return offer, true
			end
		end
	end
	return nil, false
end

-- Whose week it is in the rotation, and the seconds until the next one's.
function EventOffers.turn(now: number?): (number, number)
	local since = (now or workspace:GetServerTimeNow()) - FIRST_WEEK
	return since // WEEK % turns + 1, WEEK - since % WEEK
end

-- How many seconds longer the offer is sold: 0 if it isn't now, nil if it always is.
function EventOffers.left(offer: Offer, now: number?): number?
	if offer.event then
		return EventClock.left(offer.event, now)
	elseif offer.turn then
		local turn, seconds = EventOffers.turn(now)
		return if turn == offer.turn then seconds else 0
	end
	return nil
end

-- The tab that sells it.
function EventOffers.tabOf(offer: Offer): string
	if offer.event == "NewYear" then
		return if offer.hero then EventOffers.LIMITED_HERO_TAB else EventOffers.NEW_YEAR_TAB
	end
	return if offer.event or offer.turn then EventOffers.TAB else EventOffers.SKINS_TAB
end

-- What a tab sells now, in the order it shows them.
function EventOffers.inTab(tab: string, now: number?): { Offer }
	local offers = {}
	for _, offer in EventOffers.LIST do
		if EventOffers.tabOf(offer) == tab and EventOffers.left(offer, now) ~= 0 then
			table.insert(offers, offer)
		end
	end
	return offers
end

-- The seconds on LIMITED's own clock: until the event ends while one runs, else until the week's bundle does. Nil
-- while it has nothing to sell.
function EventOffers.limitedLeft(now: number?): number?
	local week: number? = nil
	for _, offer in EventOffers.inTab(EventOffers.TAB, now) do
		local left = EventOffers.left(offer, now)
		if offer.event then
			return left
		end
		week = week or left
	end
	return week
end

-- The shop's tabs, left to right: LIMITED first while it has something to sell.
function EventOffers.tabs(now: number?): { string }
	local tabs = table.clone(ShopConfig.TABS)
	if #EventOffers.inTab(EventOffers.TAB, now) > 0 then
		table.insert(tabs, 1, EventOffers.TAB)
	end
	return tabs
end

-- The hero it gives, or the one its skin is for.
function EventOffers.heroOf(offer: Offer): string
	return offer.hero or SkinDefinitions[offer.skin :: string].hero
end

-- Why the offer can't be sold, or with `gift` given to another player, or nil if it can. What they have already
-- never matters: it's one more copy.
function EventOffers.refusal(offer: Offer, now: number?, gift: boolean): string?
	if gift and not offer.gift then
		return "THIS CAN'T BE GIFTED"
	end
	if EventOffers.left(offer, now) == 0 then
		return if offer.event == nil
			then "THE WEEK IS OVER: THE BUNDLE HAS A NEW SKIN"
			elseif EventClock.started(offer.event, now) then "THE EVENT IS OVER"
			else "THE EVENT HASN'T STARTED"
	elseif gift and offer.giftProductId == 0 then
		return "GIFTS OF THIS AREN'T ON SALE YET"
	elseif not gift and offer.productId == 0 then
		return "THIS ISN'T ON SALE YET"
	end
	return nil
end

-- Why the refill can't be sold, or nil if it can. `restricted`: paid random items are, for this player.
function EventOffers.refillRefusal(restricted: boolean, now: number?): string?
	local refill = EventOffers.REFILL
	if not EventClock.on(refill.event, now) then
		return if EventClock.started(refill.event, now) then "THE EVENT IS OVER" else "THE EVENT HASN'T STARTED"
	elseif restricted then
		return "NOT AVAILABLE IN YOUR REGION"
	elseif refill.productId == 0 then
		return "THIS ISN'T ON SALE YET"
	end
	return nil
end

return EventOffers
