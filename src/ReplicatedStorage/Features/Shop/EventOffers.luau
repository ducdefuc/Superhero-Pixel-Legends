--!strict
-- The skins, bundles and heroes the SHOP sells for Robux, in two tabs:
-- - LIMITED: what a limited event sells while it runs (docs/EMPEROR_GOD.md, "Prices and what they buy"), and the
--   weekly bundle, whose skin changes every 7 days on every server at once (docs/SKINS.md).
-- - SKINS: a skin at a time, always on sale (docs/SKINS.md).
-- Every offer is a developer product that gives a hero skin or a hero, some with currencies on top. A skin
-- comes sealed, as a BAG item that can be traded, so it's sold as often as a player likes (owner, 2026-12-27);
-- a hero joins at once, so only to who doesn't have them. The server asks `refusal` before it prompts, and
-- Server/Shop/OfferGrant gives what was paid for.
local EventClock = require(script.Parent.Parent.Events.EventClock)
local HeroStats = require(script.Parent.Parent.Heroes.HeroStats)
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
	-- What it gives: a skin (SkinDefinitions) or a hero (HeroDefinitions), one of the two. And what comes
	-- on top.
	skin: string?,
	hero: string?,
	infinityGems: number,
	gems: number,
	ore: number,
	emblemTokens: number,
}

-- What whoever gets an offer has already: a save and the player's own view of it both fit.
export type Has = { heroes: { [string]: any } }

local EventOffers = {}

-- The LIMITED tab's id, before ShopConfig.TABS, and the SKINS tab's, one of them.
EventOffers.TAB = "Event"
EventOffers.SKINS_TAB = "Skins"

-- The skins that are always on sale, in the order SKINS shows them. Each is also the weekly bundle's in its
-- turn, in the same order. Every bundle has a product of its own, so a receipt gives the skin that was on the
-- banner even if the week turned before it was paid. The products are on Roblox since 2026-12-27.
local SKINS: { { skin: string, productId: number, giftProductId: number, bundleProductId: number } } = {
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
}
-- The owner's prices (2026-12-27).
local SKIN_PRICE, BUNDLE_PRICE = 499, 1199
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

for turn, sold in SKINS do
	local name = string.upper(SkinDefinitions[sold.skin].name)
	-- What's in it is the Emperor God bundle's (owner, 2026-12-27).
	table.insert(EventOffers.LIST, 1 + turn, {
		id = `{sold.skin}Bundle`,
		turn = turn,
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
		if offer.skin == skinId and offer.infinityGems == 0 then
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
	return since // WEEK % #SKINS + 1, WEEK - since % WEEK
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

-- The shop's tabs, left to right: LIMITED first while it has something to sell.
function EventOffers.tabs(now: number?): { string }
	local tabs = table.clone(ShopConfig.TABS)
	if #EventOffers.inTab(EventOffers.TAB, now) > 0 then
		table.insert(tabs, 1, EventOffers.TAB)
	end
	return tabs
end

-- Whether they have its hero already, so there's nothing left to sell them. Never for a skin.
function EventOffers.owned(offer: Offer, has: Has): boolean
	return offer.hero ~= nil and has.heroes[offer.hero] ~= nil
end

-- The hero it gives, or the one its skin is for.
function EventOffers.heroOf(offer: Offer): string
	return offer.hero or SkinDefinitions[offer.skin :: string].hero
end

-- Why the offer can't be sold, or nil if it can. `has`: what whoever gets it has, the buyer or with `gift`
-- the other player.
function EventOffers.refusal(offer: Offer, has: Has, now: number?, gift: boolean): string?
	if gift and not offer.gift then
		return "THIS CAN'T BE GIFTED"
	end
	if EventOffers.left(offer, now) == 0 then
		return if offer.event == nil
			then "THE WEEK IS OVER: THE BUNDLE HAS A NEW SKIN"
			elseif EventClock.started(offer.event, now) then "THE EVENT IS OVER"
			else "THE EVENT HASN'T STARTED"
	elseif EventOffers.owned(offer, has) then
		return `{if gift then "THEY" else "YOU"} HAVE {string.upper(HeroStats.displayName(EventOffers.heroOf(offer)))} ALREADY`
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

-- Whether the sealed skin would wait in the BAG: the player doesn't have its hero (`heroes` by id).
function EventOffers.waits(offer: Offer, heroes: { [string]: any }): boolean
	return offer.skin ~= nil and heroes[EventOffers.heroOf(offer)] == nil
end

return EventOffers
