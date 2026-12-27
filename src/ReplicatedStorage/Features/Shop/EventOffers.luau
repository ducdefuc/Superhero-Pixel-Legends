--!strict
-- What a limited event sells for Robux, in the SHOP's LIMITED tab (docs/EMPEROR_GOD.md, "Prices and what they
-- buy"). Every offer is a developer product that gives a hero skin or a hero, some with currencies on top. A
-- skin comes sealed, as a BAG item that can be traded, so it's sold as often as a player likes (owner,
-- 2026-12-27); a hero joins at once, so only to who doesn't have them. The tab is only there while its event
-- runs. The server asks `refusal` before it prompts, and Server/Shop/OfferGrant gives what was paid for.
local EventClock = require(script.Parent.Parent.Events.EventClock)
local HeroStats = require(script.Parent.Parent.Heroes.HeroStats)
local SkinDefinitions = require(script.Parent.Parent.Skins.SkinDefinitions)
local ShopConfig = require(script.Parent.ShopConfig)

export type Offer = {
	id: string,
	-- The LimitedEvents window it's sold in.
	event: string,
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

-- The LIMITED tab's id, before ShopConfig.TABS.
EventOffers.TAB = "Event"

-- In the order the tab shows them. The bundle's contents and price (2026-12-24, its Infinity Gems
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

-- The event with something to sell now, or nil.
function EventOffers.live(now: number?): string?
	for _, offer in EventOffers.LIST do
		if EventClock.on(offer.event, now) then
			return offer.event
		end
	end
	return nil
end

-- The shop's tabs, left to right: LIMITED first while one runs.
function EventOffers.tabs(now: number?): { string }
	local tabs = table.clone(ShopConfig.TABS)
	if EventOffers.live(now) then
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
	if not EventClock.on(offer.event, now) then
		return if EventClock.started(offer.event, now) then "THE EVENT IS OVER" else "THE EVENT HASN'T STARTED"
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
