-- The Emperor God event's menus (docs/EMPEROR_GOD.md, batch EG5). Run on a Studio playtest's Server.
-- Checks what the shop's LIMITED tab sells and when, that a purchase gives exactly what the doc lists
-- (Infinity Gems for a skin the player has already, a grade for Dr Demise), that nothing is on sale outside the event or
-- without its Roblox product (the weekly bundle and the SKINS tab are tools/shop/verify_skins.luau's), and what the PLAY card, the event screen and the result page read.
-- The screens themselves are looked at in the Client: see "The menus" in the doc.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
if features.Shop:FindFirstChild("EventOffers") == nil or features.Events:FindFirstChild("EventClock") == nil then
	return "FAILED: the shop has no event offers"
end
if server.Shop:FindFirstChild("OfferGrant") == nil then
	return "FAILED: the server can't give an event offer"
end
local ArenaConfig = require(features.Arena.ArenaConfig)
local EventOffers = require(features.Shop.EventOffers)
local ShopConfig = require(features.Shop.ShopConfig)
local LimitedEvents = require(features.Events.LimitedEvents)
local EventClock = require(features.Events.EventClock)
local SkinDefinitions = require(features.Skins.SkinDefinitions)
local SummonConfig = require(features.Summon.SummonConfig)
local RaidsConfig = require(features.Raids.RaidsConfig)
local RaidsDefinitions = require(features.Raids.RaidsDefinitions)
local RaidsRules = require(features.Raids.RaidsRules)
local OfferGrant = require(server.Shop.OfferGrant)
local Progress = require(server.PlayerData.Progress)
local RaidsProgress = require(server.Raids.RaidsProgress)

local EVENT, SKIN, HERO, BOSS = "EmperorGod", "EmperorGod", "DrDemice", "EmperorGodBoss"

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end
local function equal(got, want, what)
	check(got == want, `{what}: {tostring(got)}, not {tostring(want)}`)
end

local window = LimitedEvents[EVENT]
local BEFORE, FIRST, DURING = window.startsAt - 1, window.startsAt, window.startsAt + 5 * 86400
local LAST, OVER = window.endsAt - 1, window.endsAt

-- 1. What's sold: the doc's table.
local skin, bundle = EventOffers.get("EmperorGodSkin"), EventOffers.get("EmperorGodBundle")
local him = EventOffers.get("DrDemise")
if not (skin and bundle and him) then
	return "FAILED: the skin, the bundle or Dr Demise isn't in the shop"
end
local OFFERS = {}
for _, offer in EventOffers.LIST do
	if offer.event then
		table.insert(OFFERS, offer)
	end
end
equal(#OFFERS, 3, "the event's offers")
for index, id in { "EmperorGodBundle", "EmperorGodSkin", "DrDemise" } do
	equal(OFFERS[index].id, id, `offer {index}`)
end
for _, offer in OFFERS do
	equal(offer.event, EVENT, `{offer.id}'s event`)
	check(ShopConfig.pass(offer.id) == nil and ShopConfig.pack(offer.id) == nil, `{offer.id} is also a pass or pack`)
end
for _, offer in { skin, bundle } do
	equal(offer.skin, SKIN, `{offer.id}'s skin`)
	equal(offer.hero, nil, `{offer.id}'s hero`)
end
check(SkinDefinitions[SKIN].hero == HERO, "the skin isn't Dr Demise's")
equal(him.hero, HERO, "who the hero offer gives")
equal(him.skin, nil, "the hero offer's skin")
equal(him.price, 3999, "Dr Demise's price")
equal(him.infinityGems + him.gems + him.ore + him.emblemTokens, 0, "what else Dr Demise comes with")
check(not him.gift, "Dr Demise can be gifted")
equal(skin.price, 699, "the skin's price")
equal(bundle.price, 1499, "the bundle's price")
equal(skin.infinityGems + skin.gems + skin.ore + skin.emblemTokens, 0, "what else the skin gives")
equal(bundle.infinityGems, 15000, "the bundle's Infinity Gems")
equal(bundle.gems, 150000, "the bundle's gems")
equal(bundle.ore, 30000, "the bundle's ore")
equal(bundle.emblemTokens, 500, "the bundle's emblem tokens")
check(skin.gift, "the skin can't be gifted")
check(not bundle.gift, "the bundle can be gifted")
-- The products made on Roblox on 2026-12-25 (docs/EMPEROR_GOD.md), each used for one thing only.
equal(skin.productId, 3751783026, "the skin's product")
equal(skin.giftProductId, 3751783096, "the skin's gift product")
equal(bundle.productId, 3751783099, "the bundle's product")
equal(bundle.giftProductId, 0, "the bundle's gift product")
equal(him.productId, 3751783103, "Dr Demise's product")
equal(him.giftProductId, 0, "Dr Demise's gift product")
equal(EventOffers.REFILL.productId, 3751783106, "the refill's product")
do
	local seen = { [ShopConfig.AUCTION_SLOT_PRODUCT] = "the auction slot" }
	local function once(id, what)
		if id ~= 0 then
			check(seen[id] == nil, `{what} has the product of {seen[id]}`)
			seen[id] = what
		end
	end
	for _, pack in ShopConfig.PACKS do
		once(pack.productId, pack.id)
	end
	for passId, pass in ShopConfig.PASSES do
		once(pass.giftProductId, `{passId}'s gift`)
	end
	for _, offer in EventOffers.LIST do
		once(offer.productId, offer.id)
		once(offer.giftProductId, `{offer.id}'s gift`)
	end
	once(EventOffers.REFILL.productId, "the refill")
	for _, pack in ArenaConfig.TICKET_PACKS do
		if pack.productId ~= 0 then
			once(pack.productId, pack.id)
		end
	end
	for passId, upgrade in ShopConfig.UPGRADES do
		once(upgrade.productId, `{passId}'s upgrade`)
	end
end
for _, bad in { "", "EmperorGod", 5, true, {} } do
	check(EventOffers.get(bad) == nil, `"{tostring(bad)}" is an offer`)
end
check(EventOffers.get(nil) == nil, "nil is an offer")

-- 2. When: the tab, the card and the sale come and go at the same second.
for _, at in { { BEFORE, false }, { FIRST, true }, { DURING, true }, { LAST, true }, { OVER, false } } do
	local now, on = at[1], at[2]
	local when = now - window.startsAt
	local tabs = EventOffers.tabs(now)
	-- LIMITED stays for the weekly bundle; the event's own come and go.
	equal(tabs[1], "Event", `the first tab at {when}`)
	equal(#tabs, #ShopConfig.TABS + 1, `tabs at {when}`)
	local limited = EventOffers.inTab(EventOffers.TAB, now)
	equal(#limited, if on then 4 else 1, `LIMITED's banners at {when}`)
	if on then
		equal(limited[1], bundle, `the first banner at {when}`)
		equal(limited[3], skin, `the third banner at {when}`)
		equal(limited[4], him, `the last banner at {when}`)
	end
	equal(limited[if on then 2 else 1].event, nil, `whose the weekly bundle is at {when}`)
	local boss = RaidsRules.eventBoss(now)
	equal(boss and boss.id, if on then BOSS else nil, `the PLAY card's boss at {when}`)
	equal((RaidsRules.open(RaidsRules.newSave(), BOSS, 1, now)), on, `his Normal at {when}`)
end
equal(EventClock.left(EVENT, FIRST), 14 * 86400, "seconds left at the start")
equal(EventClock.left(EVENT, LAST), 1, "seconds left at the end")
equal(EventClock.left(EVENT, OVER), 0, "seconds left after the end")
equal(EventClock.left(EVENT, BEFORE), 0, "seconds left before the start")
equal(EventClock.left("Nope", DURING), 0, "seconds left of no event")
equal(EventClock.text(14 * 86400 - 1), "13D 23H 59M", "the countdown in days")
equal(EventClock.text(86399), "23H 59M 59S", "the countdown in hours")
equal(EventClock.text(61), "01M 01S", "the countdown in minutes")
equal(EventClock.text(0), "00M 00S", "the countdown at the end")
equal(table.find(ShopConfig.TABS, "Event"), nil, "the LIMITED tab is always there")

-- 3. Who may buy: refused before, after, and while there's no product. Dr Demise also to who has him; a skin
-- never, as it's a BAG item.
local none = { skins = {}, heroes = {} }
local withSkin = { skins = { [SKIN] = true }, heroes = {} }
local withHim = { skins = {}, heroes = { [HERO] = {} } }
local refusal = EventOffers.refusal
for _, offer in OFFERS do
	-- What this one's buyer has already, and the same for the others' buyers.
	local has, other = withSkin, withHim
	local already = nil
	if offer == him then
		has, other, already = withHim, withSkin, "YOU HAVE DR DEMISE ALREADY"
	end
	equal(EventOffers.owned(offer, has), offer == him, `{offer.id}: who has it`)
	check(not EventOffers.owned(offer, other), `{offer.id}: who doesn't have it`)
	equal(refusal(offer, none, BEFORE, false), "THE EVENT HASN'T STARTED", `{offer.id} before`)
	equal(refusal(offer, none, OVER, false), "THE EVENT IS OVER", `{offer.id} after`)
	equal(refusal(offer, has, DURING, false), already, `{offer.id}, owned`)
	equal(refusal(offer, none, DURING, false), nil, `{offer.id} with its real product`)
	local sold = table.clone(offer)
	sold.productId = 0
	equal(refusal(sold, none, DURING, false), "THIS ISN'T ON SALE YET", `{offer.id} without a product`)
	sold.productId = 1
	equal(refusal(sold, none, DURING, false), nil, `{offer.id} with a product`)
	equal(refusal(sold, none, LAST, false), nil, `{offer.id} in the last second`)
	equal(refusal(sold, none, OVER, false), "THE EVENT IS OVER", `{offer.id} with a product, after`)
	equal(refusal(sold, has, DURING, false), already, `{offer.id} with a product, owned`)
	equal(refusal(sold, other, DURING, false), nil, `{offer.id} for someone with only the other`)
end
do
	local sold = table.clone(skin)
	sold.productId, sold.giftProductId = 1, 0
	equal(refusal(sold, none, DURING, true), "GIFTS OF THIS AREN'T ON SALE YET", "a gift without a product")
	sold.giftProductId = 2
	equal(refusal(sold, none, DURING, true), nil, "a gift with a product")
	equal(refusal(sold, withSkin, DURING, true), nil, "a gift to an owner")
	equal(refusal(sold, none, OVER, true), "THE EVENT IS OVER", "a gift after the event")
	local set = table.clone(bundle)
	set.productId, set.giftProductId = 3, 4
	equal(refusal(set, none, DURING, true), "THIS CAN'T BE GIFTED", "the bundle as a gift")
	set = table.clone(him)
	set.productId, set.giftProductId = 3, 4
	equal(refusal(set, none, DURING, true), "THIS CAN'T BE GIFTED", "Dr Demise as a gift")
end
check(EventOffers.waits(skin, {}), "no warning without Dr Demise")
check(not EventOffers.waits(skin, { [HERO] = {} }), "a warning with Dr Demise")
check(not EventOffers.waits(him, {}), "Dr Demise waits for himself")

-- 4. A product id is one thing: an offer or its gift, never a pack or a pass.
check(EventOffers.product(0) == nil, "product 0 is an offer")
check(EventOffers.product(ShopConfig.PACKS[1].productId) == nil, "a pack's product is an offer")
do
	local ids = { skin.productId, skin.giftProductId, bundle.productId, him.productId }
	skin.productId, skin.giftProductId, bundle.productId, him.productId = 901, 902, 903, 905
	local offer, gift = EventOffers.product(901)
	check(offer == skin and gift == false, "the skin's product isn't the skin")
	offer, gift = EventOffers.product(902)
	check(offer == skin and gift == true, "the skin's gift product isn't its gift")
	offer, gift = EventOffers.product(903)
	check(offer == bundle and gift == false, "the bundle's product isn't the bundle")
	offer, gift = EventOffers.product(905)
	check(offer == him and gift == false, "Dr Demise's product isn't him")
	check(EventOffers.product(904) == nil, "an unknown product is an offer")
	skin.productId, skin.giftProductId, bundle.productId, him.productId = table.unpack(ids)
end

-- 5. What a paid receipt gives, to the last gem.
local MONEY = { "infinityGems", "gems", "ore", "emblemTokens" }
local function fresh(ownsHero, ownsSkin)
	local data = Progress.template()
	if ownsHero then
		-- It gives every skin too.
		Progress.giveAllHeroes(data)
		data.skins = {}
	end
	if ownsSkin then
		data.skins[SKIN] = true
	end
	return data
end
local function gives(offer, data, want, what)
	local before = {}
	for _, key in MONEY do
		before[key] = data[key]
	end
	local copies, owned = data.skinItems[SKIN] or 0, data.skins[SKIN]
	local worn = data.heroes[HERO] and data.heroes[HERO].skin
	local given = OfferGrant.give(data, offer)
	for _, key in MONEY do
		equal(data[key] - before[key], want[key] or 0, `{what}: {key}`)
		equal(given[key], want[key] or 0, `{what}: {key} told`)
	end
	equal(given.new, want.new == true, `{what}: whether it's told as new`)
	equal(given.grade, want.grade or 0, `{what}: the grade told`)
	equal(data.skinItems[SKIN] or 0, copies + (if offer.skin then 1 else 0), `{what}: sealed skins`)
	equal(data.skins[SKIN], owned, `{what}: whether the skin is owned`)
	if offer.skin then
		equal(data.heroes[HERO] and data.heroes[HERO].skin, worn, `{what}: what he wears`)
	end
	return given
end
local BUNDLE = { infinityGems = 15000, gems = 150000, ore = 30000, emblemTokens = 500, new = true }
local data = fresh(true, false)
gives(skin, data, { new = true }, "the skin")
gives(skin, data, { new = true }, "the skin twice")
gives(bundle, data, BUNDLE, "the bundle")
gives(bundle, data, BUNDLE, "the bundle twice")
equal(data.skinItems[SKIN], 4, "the copies after four buys")
check(Progress.useSkinItem(data, SKIN) and data.heroes[HERO].skin == SKIN, "a bought copy can't be used")
gives(skin, data, { new = true }, "the skin while he wears it")
gives(skin, fresh(true, true), { new = true }, "the skin for who has it")
gives(bundle, fresh(true, true), BUNDLE, "the bundle for who has the skin")
data = fresh(false, false)
check(data.heroes[HERO] == nil, "a new save has Dr Demise")
gives(bundle, data, BUNDLE, "the bundle without Dr Demise")
check(data.heroes[HERO] == nil, "the bundle gives Dr Demise")
Progress.normalize(data)
equal(data.skinItems[SKIN], 1, "the sealed skin after loading")
-- Dr Demise himself: he joins at once (never as a tradeable item), in the skin if it was owned before him. A
-- receipt that still arrives for someone who has him is a grade, like a duplicate, and at the top grade
-- his price in Infinity Gems.
gives(him, data, { new = true }, "Dr Demise after the bundle")
local got = data.heroes[HERO]
check(got ~= nil and got.level == 1 and got.grade == 0, "he doesn't start at level 1, +0")
equal(got and got.skin, nil, "what he arrives in with the skin still sealed")
check(Progress.useSkinItem(data, SKIN) and got.skin == SKIN, "the bundle's skin can't be used once he's there")
data = fresh(false, true)
gives(him, data, { new = true }, "Dr Demise with the skin")
equal(data.heroes[HERO].skin, SKIN, "what he arrives in with the skin owned")
data = fresh(false, false)
gives(him, data, { new = true }, "Dr Demise")
equal(data.heroes[HERO].skin, nil, "what he wears without the skin")
equal(data.heroItems[HERO], nil, "Dr Demise in the bag")
equal(#data.summonLog, 0, "recruits logged for a purchase")
equal(data.pity, 0, "the pity a purchase adds")
for grade = 1, SummonConfig.MAX_GRADE do
	gives(him, data, { grade = grade }, `Dr Demise again, +{grade}`)
	equal(data.heroes[HERO].grade, grade, `his grade after buy {grade + 1}`)
end
gives(him, data, { infinityGems = 3999 }, "Dr Demise at the top grade")
equal(data.heroes[HERO].grade, SummonConfig.MAX_GRADE, "his grade past the top")
Progress.normalize(data)
check(data.heroes[HERO] ~= nil, "Dr Demise is gone after loading")

-- 6. The event screen: he's apart from the ladder, and Dr Demise tops his drops.
local boss = RaidsDefinitions.byId[BOSS]
check(RaidsDefinitions.rung[BOSS] == nil, "he's on the raid ladder")
equal(boss.dropHero, HERO, "the hero he drops")
for index, odds in { 999999, 666666, 333333 } do
	local chance = RaidsRules.heroChance(boss, index)
	equal(math.round(1 / chance), odds, `Dr Demise's odds on {RaidsConfig.DIFFICULTIES[index]}`)
end

-- 7. The result: his own wins, and the raids' count left alone.
do
	local save = fresh(true, false)
	save.raids.won = 7
	local rng = Random.new(1)
	local function run(index, won)
		return RaidsProgress.finish(
			save,
			{ boss = boss, difficulty = index, squad = {}, settled = false },
			won,
			60,
			0,
			rng
		)
	end
	equal(run(1, true).bossWins, 1, "his wins after one")
	equal(run(2, true).bossWins, 2, "his wins after Hard")
	equal(run(1, false).bossWins, 2, "his wins after a loss")
	equal(save.raids.won, 7, "RAIDS WON after his fights")
	local ladder = RaidsDefinitions.BOSSES[1]
	local raid =
		RaidsProgress.finish(save, { boss = ladder, difficulty = 1, squad = {}, settled = false }, true, 60, 0, rng)
	equal(raid.raidsWon, 8, "RAIDS WON after a raid")
	equal(raid.bossWins, nil, "a raid's own count")
end

if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks`
