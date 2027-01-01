-- The New Year event (docs/NEW_YEAR_EVENT.md): the fireworks' rules on made-up saves, the odds over many rolls, the skins'
-- offers and what a won or bought one is. Run on a Studio playtest's Server. Changes no save, buys nothing. The receipts
-- are verify_emperor_god_receipts.luau's.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
local NewYearConfig = require(features.Events.NewYearConfig)
local LimitedEvents = require(features.Events.LimitedEvents)
local EventOffers = require(features.Shop.EventOffers)
local ShopConfig = require(features.Shop.ShopConfig)
local BagItems = require(features.Bag.BagItems)
local Tradeable = require(features.Auction.Tradeable)
local HeroDefinitions = require(features.Heroes.HeroDefinitions)
local HeroStats = require(features.Heroes.HeroStats)
local SkinDefinitions = require(features.Skins.SkinDefinitions)
local UiIcons = require(features.UI.UiIcons)
local NewYearProgress = require(server.Events.NewYearProgress)
local OfferGrant = require(server.Shop.OfferGrant)
local Progress = require(server.PlayerData.Progress)
local Summoning = require(server.Summon.Summoning)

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

local window = LimitedEvents.NewYear
local FROM, TO = window.startsAt, window.endsAt
local NOW = FROM + 3600
local C = NewYearConfig
local give = { skin = Progress.giveSkinItem, mythic = Summoning.luckyMythic, hero = Summoning.giveSealed }
-- Where each lucky one begins, in the order a roll goes through them.
local HERO_SKIN_FROM = C.HERO_CHANCE
local SKIN_FROM = HERO_SKIN_FROM + C.HERO_SKIN_CHANCE
local MYTHIC_FROM = SKIN_FROM + C.SKIN_CHANCE

-- A Random whose next numbers are these, then real ones.
local function loaded(numbers)
	local real = Random.new(7)
	return {
		NextNumber = function(_, ...)
			return if #numbers > 0 then table.remove(numbers, 1) else real:NextNumber(...)
		end,
		NextInteger = function(_, ...)
			return real:NextInteger(...)
		end,
	}
end

-- 1. When: until the end of 7 January, UTC (the owner's).
equal(TO, DateTime.fromUniversalTime(2027, 1, 8).UnixTimestamp, "the end")
equal(C.on(FROM - 1), false, "on before it starts")
equal(C.on(FROM), true, "on as it starts")
equal(C.on(TO - 1), true, "on in its last second")
equal(C.on(TO), false, "on once it's over")

-- 2. The first visit and the clock: 30, then one every 10 seconds (the owner's), up to FULL, and none while away.
equal(C.START, 30, "the first fireworks")
equal(C.EVERY, 10, "seconds for the next one")
do
	local data = Progress.template()
	equal(NewYearProgress.view(data, FROM - 1), nil, "the view before it starts")
	local view = NewYearProgress.view(data, NOW)
	check(view ~= nil and not view.entered and view.free == 30, "the view before the first visit")
	equal(NewYearProgress.enter(data, FROM - 1), false, "a visit before it starts")
	equal(NewYearProgress.enter(data, NOW), true, "the first visit")
	equal(data.newYear.free, 30, "fireworks on the first visit")
	equal(NewYearProgress.enter(data, NOW + 5), false, "a second visit")
	NewYearProgress.refresh(data, NOW + 9)
	equal(data.newYear.free, 30, "after 9 seconds")
	NewYearProgress.refresh(data, NOW + 10)
	equal(data.newYear.free, 31, "after 10 seconds")
	NewYearProgress.refresh(data, NOW + 25)
	equal(data.newYear.free, 32, "after 25 seconds")
	NewYearProgress.refresh(data, NOW + 30)
	equal(data.newYear.free, 33, "after 30 seconds")
	NewYearProgress.refresh(data, NOW + 20)
	equal(data.newYear.free, 33, "on a server whose clock is behind")
	Progress.normalize(data)
	equal(data.newYear.free, 33, "after loading")
	equal(data.newYear.run, C.RUN, "the run after loading")
	NewYearProgress.refresh(data, NOW + 86400)
	equal(data.newYear.free, C.FULL, "after a day in the game")
	-- Away: what was earned before leaving stays, the time away gives none, and the clock starts again.
	local away = Progress.template()
	NewYearProgress.enter(away, NOW)
	NewYearProgress.refresh(away, NOW + 60)
	equal(away.newYear.free, 36, "after a minute in the game")
	Progress.normalize(away)
	NewYearProgress.join(away, NOW + 60 + 7200)
	NewYearProgress.refresh(away, NOW + 60 + 7200)
	equal(away.newYear.free, 36, "after two hours away")
	NewYearProgress.refresh(away, NOW + 60 + 7209)
	equal(away.newYear.free, 36, "9 seconds after coming back")
	NewYearProgress.refresh(away, NOW + 60 + 7210)
	equal(away.newYear.free, 37, "10 seconds after coming back")
	local new = Progress.template()
	NewYearProgress.join(new, NOW)
	equal(NewYearProgress.view(new, NOW).entered, false, "a visit from only joining")
	equal(NewYearProgress.enter(new, NOW + 5), true, "the first visit after joining")
	equal(new.newYear.free, 30, "fireworks on that visit")
	-- Bought ones come on top, and the free ones go first.
	NewYearProgress.add(data, 100)
	NewYearProgress.refresh(data, NOW + 90000)
	equal(data.newYear.bought, 100, "bought ones")
	local shot = NewYearProgress.shoot(data, 50, Random.new(1), NOW + 90000, give)
	equal(#shot.sizes, 50, "fireworks in a shot of 50")
	equal(data.newYear.free, C.FULL - 50, "free ones after it")
	equal(data.newYear.bought, 100, "bought ones after it")
	data.newYear.free, data.newYear.at = 3, NOW + 90000
	NewYearProgress.shoot(data, 10, Random.new(1), NOW + 90000, give)
	equal(data.newYear.free, 0, "free ones after a mixed shot")
	equal(data.newYear.bought, 93, "bought ones after a mixed shot")
end

-- 3. Anything a client can send.
do
	local data = Progress.template()
	for _, count in { 0, -1, 2, 1.5, 51, 1e9, 0 / 0, math.huge, "10", {}, true } do
		equal((NewYearProgress.shoot(data, count, Random.new(1), NOW, give)), nil, `a shot of {tostring(count)}`)
	end
	equal((NewYearProgress.shoot(data, nil, Random.new(1), NOW, give)), nil, "a shot of nothing")
	equal(data.newYear.run, 0, "a visit from those")
	for _, id in { "gem", "infinityGems", "__index", 1, {}, true } do
		equal(NewYearProgress.pick(data, id), false, `picking {tostring(id)}`)
	end
	equal(data.newYear.reward, "gems", "the reward at first")
	-- Out of them: a refusal, and nothing given.
	NewYearProgress.enter(data, NOW)
	data.newYear.free = 4
	local shot = NewYearProgress.shoot(data, 10, Random.new(3), NOW, give)
	equal(#shot.sizes, 4, "a shot of 10 with 4 left")
	local gems = data.gems
	local none, why = NewYearProgress.shoot(data, 1, Random.new(3), NOW, give)
	check(none == nil and why == "NO FIREWORKS LEFT", "a shot with none left")
	equal(data.gems, gems, "gems from it")
	equal((NewYearProgress.shoot(data, 1, Random.new(3), TO, give)), nil, "a shot after the event")
	-- Broken saves.
	for _, raw in { 5, "x", { free = -4, bought = 0 / 0, at = "now", reward = "x", run = {} }, { free = 1e12 } } do
		local clean = NewYearProgress.normalize(raw)
		check(clean.free >= 0 and clean.free <= C.FULL and clean.bought == 0, `the fireworks of a broken save`)
		equal(clean.reward, "gems", "a broken save's reward")
	end
end

-- 4. What they pay: the reward that was picked, and only that.
for _, reward in C.REWARDS do
	local data = Progress.template()
	NewYearProgress.enter(data, NOW)
	data.newYear.free = C.FULL
	check(NewYearProgress.pick(data, reward), `picking {reward}`)
	local before = { gems = data.gems, ore = data.ore, emblemTokens = data.emblemTokens }
	local shot = NewYearProgress.shoot(data, 50, Random.new(5), NOW, give)
	local paid = 0
	for index, size in shot.sizes do
		local special = false
		for _, one in shot.specials do
			special = special or one.index == index
		end
		paid += if special then 0 else C.AMOUNT[reward] * C.SIZES[size].times
	end
	equal(shot.amount, paid, `{reward}: what the sizes add up to`)
	for _, other in C.REWARDS do
		equal(data[other] - before[other], if other == reward then paid else 0, `{other} from {reward}`)
	end
end

-- 5. The lucky ones: a skin or the event's hero comes sealed into the BAG, a Mythic as any other recruit.
do
	local data = Progress.template()
	NewYearProgress.enter(data, NOW)
	local gems = data.gems
	local shot = NewYearProgress.shoot(data, 1, loaded({ SKIN_FROM + C.SKIN_CHANCE * 0.99, 0.5 }), NOW, give)
	equal(#shot.specials, 1, "special ones on the skin's roll")
	local won = shot.specials[1].skin
	check(won ~= nil and SkinDefinitions[won].from == "NEW YEAR EVENT", `the skin that was won: {tostring(won)}`)
	check(won ~= C.HERO_SKIN, "the event hero's skin on the other skins' roll")
	equal(data.skinItems[won], 1, "its copies in the BAG")
	equal(data.skins[won], nil, "a won skin used by itself")
	equal(data.gems, gems, "gems on top of a skin")
	equal(shot.sizes[1], #C.SIZES, "how big it is")

	shot = NewYearProgress.shoot(data, 1, loaded({ MYTHIC_FROM + C.MYTHIC_CHANCE * 0.5, 0.5 }), NOW, give)
	local hero = shot.specials[1] and shot.specials[1].hero
	check(hero ~= nil and HeroDefinitions[hero.heroId].rarity == "Mythic", "the Mythic's roll gives no Mythic")
	check(hero ~= nil and data.heroes[hero.heroId] ~= nil, "the Mythic isn't in the save")
	shot = NewYearProgress.shoot(data, 1, loaded({ C.LUCKY_CHANCE + 1e-9, 0.5 }), NOW, give)
	equal(#shot.specials, 0, "special ones right past the Mythic's chance")

	-- The event's own hero and his skin, at their own chances (the owner's 1 in 2,000,000 each).
	equal(math.round(1 / C.HERO_CHANCE), 2_000_000, "fireworks for the event's hero")
	equal(math.round(1 / C.HERO_SKIN_CHANCE), 2_000_000, "fireworks for his skin")
	for _, roll in { 0, C.HERO_CHANCE * 0.99 } do
		local own = Progress.template()
		shot = NewYearProgress.shoot(own, 1, loaded({ roll, 0.5 }), NOW, give)
		local result = shot.specials[1] and shot.specials[1].hero
		check(result ~= nil and result.heroId == C.HERO and result.outcome == "Item", "the event's hero isn't told")
		equal(own.heroItems[C.HERO] and own.heroItems[C.HERO].earned, 1, "his sealed copies")
		equal(own.heroes[C.HERO], nil, "a won hero used by himself")
		equal(shot.amount, 0, "what else his firework pays")
	end
	for _, roll in { HERO_SKIN_FROM + 1e-9, SKIN_FROM - 1e-9 } do
		local own = Progress.template()
		shot = NewYearProgress.shoot(own, 1, loaded({ roll, 0.5 }), NOW, give)
		equal(shot.specials[1] and shot.specials[1].skin, C.HERO_SKIN, "the skin on his skin's roll")
		equal(own.skinItems[C.HERO_SKIN], 1, "its sealed copies")
	end
	-- The other skins' roll gives every other one, and never his.
	local came, different = {}, 0
	for turn = 0, 41 do
		local luck = loaded({ SKIN_FROM + C.SKIN_CHANCE * 0.5, 0.5 })
		-- (One after the other rather than at random, twice round.)
		luck.NextInteger = function(_, low, high)
			return low + turn % (high - low + 1)
		end
		local id = NewYearProgress.shoot(Progress.template(), 1, luck, NOW, give).specials[1].skin
		different += if came[id] then 0 else 1
		came[id] = true
	end
	equal(different, 21, "different skins on the skins' roll")
	equal(came[C.HERO_SKIN], nil, "the event hero's skin among them")

	-- Every Mythic can come (the owner's "all mythic heroes"), also for someone who has them all at +5.
	local seen, kinds = {}, 0
	local all = 0
	for id, definition in HeroDefinitions do
		if definition.rarity == "Mythic" then
			all += 1
		end
	end
	local rng = Random.new(11)
	for _ = 1, 3000 do
		local fresh = Progress.template()
		local result = Summoning.luckyMythic(fresh, rng, NOW)
		if result and not seen[result.heroId] then
			seen[result.heroId] = true
			kinds += 1
			equal(HeroDefinitions[result.heroId].rarity, "Mythic", `{result.heroId}'s rarity`)
		end
	end
	equal(kinds, all, "different Mythics that come")
	local maxed = Progress.template()
	Progress.giveAllHeroes(maxed)
	for _, own in maxed.heroes do
		own.grade = 5
	end
	check(Summoning.luckyMythic(maxed, rng, NOW) ~= nil, "nothing for a player with every Mythic at +5")
end

-- 6. The odds: what the screen shows is what's rolled.
do
	local total = 0
	for _, size in C.SIZES do
		total += size.chance
	end
	check(math.abs(total - 1) < 1e-9, `the sizes' chances add up to {total}`)
	check(C.SKIN_CHANCE < C.MYTHIC_CHANCE / 50, "a skin isn't far rarer than a Mythic")
	local lucky = C.HERO_CHANCE + C.HERO_SKIN_CHANCE + C.SKIN_CHANCE + C.MYTHIC_CHANCE
	check(math.abs(C.LUCKY_CHANCE - lucky) < 1e-15, "the lucky ones' chance isn't what they add up to")
	for _, want in
		{
			{ 0, "Hero" },
			{ HERO_SKIN_FROM + 1e-9, "HeroSkin" },
			{ SKIN_FROM + 1e-9, "Skin" },
			{ MYTHIC_FROM + 1e-9, "Mythic" },
			{ C.LUCKY_CHANCE - 1e-9, "Mythic" },
		}
	do
		equal(C.luckyAt(want[1]), want[2], `what {want[1]} rolls`)
	end
	equal(C.luckyAt(C.LUCKY_CHANCE + 1e-9), nil, "what comes right after them")
	equal(C.luckyAt(0.9999), nil, "what a normal firework rolls")
	local rng, counts, rolls = Random.new(21), { 0, 0, 0 }, 200000
	for _ = 1, rolls do
		counts[C.sizeAt(rng:NextNumber())] += 1
	end
	for index, size in C.SIZES do
		local share = counts[index] / rolls
		check(math.abs(share - size.chance) < 0.004, `{size.name}: {share}, not {size.chance}`)
	end
	-- Through the real shots, with counting instead of giving.
	local skins, heroes, shots = 0, 0, 0
	local counted = {
		skin = function()
			skins += 1
		end,
		mythic = function()
			heroes += 1
			return nil
		end,
		hero = function()
			skins += 1
		end,
	}
	local data = Progress.template()
	NewYearProgress.enter(data, NOW)
	for step = 1, 24000 do
		data.newYear.free = 50
		NewYearProgress.shoot(data, 50, rng, NOW, counted)
		shots += 50
		if step % 4000 == 0 then
			task.wait()
		end
	end
	local want = shots * C.MYTHIC_CHANCE
	check(math.abs(heroes - want) < 4 * math.sqrt(want), `{heroes} Mythics in {shots} fireworks, about {want} expected`)
	check(skins <= 8, `{skins} skins in {shots} fireworks, about {shots * (C.LUCKY_CHANCE - C.MYTHIC_CHANCE)} expected`)
end

-- 7. The packs, and what happens to bought ones at the end.
do
	local better = 0
	for _, pack in C.PACKS do
		local data = Progress.template()
		local fireworks, gems = NewYearProgress.bought(data, pack, NOW)
		equal(fireworks, pack.fireworks, `{pack.id}: fireworks told`)
		equal(data.newYear.bought, pack.fireworks, `{pack.id}: fireworks`)
		equal(gems, 0, `{pack.id}: Infinity Gems`)
		fireworks, gems = NewYearProgress.bought(data, pack, TO)
		equal(fireworks, 0, `{pack.id} after the event: fireworks told`)
		equal(data.infinityGems, pack.price * C.LATE_INFINITY_GEMS, `{pack.id} after the event: Infinity Gems`)
		equal(gems, data.infinityGems, `{pack.id} after the event: Infinity Gems told`)
		check(pack.fireworks / pack.price > better, `{pack.id} is no better value than the pack before it`)
		better = pack.fireworks / pack.price
		local sold = table.clone(pack)
		sold.productId = 0
		equal(C.refusal(sold, false, NOW), "THIS PACK ISN'T ON SALE YET", `{pack.id} without a product`)
		sold.productId = 1
		equal(C.refusal(sold, false, NOW), nil, `{pack.id} on sale`)
		equal(C.refusal(sold, true, NOW), "NOT AVAILABLE IN YOUR REGION", `{pack.id} where it's restricted`)
		equal(C.refusal(sold, false, TO), "THE EVENT IS OVER", `{pack.id} after the event`)
		check((UiIcons.NewYear.Packs[pack.id] or "") ~= "", `{pack.id} has no picture`)
	end
	local data = Progress.template()
	NewYearProgress.enter(data, NOW)
	NewYearProgress.add(data, 120)
	equal(NewYearProgress.refresh(data, TO), 120 * C.LEFT_INFINITY_GEMS, "Infinity Gems for the ones left")
	equal(data.infinityGems, 120 * C.LEFT_INFINITY_GEMS, "Infinity Gems in the save")
	equal(NewYearProgress.refresh(data, TO + 5), 0, "a second time")
	equal(NewYearProgress.view(data, TO), nil, "the view after the event")
end

-- 8. The 21 Mythics' skins for R$ 299 and the event hero's for R$ 499, a gift each, only in the event's window, never
-- in the SHOP.
do
	local offers = EventOffers.inTab(EventOffers.NEW_YEAR_TAB, NOW)
	equal(#offers, 22, "skins on sale")
	equal(offers[1].skin, C.HERO_SKIN, "the first of them")
	equal(#EventOffers.inTab(EventOffers.NEW_YEAR_TAB, TO), 0, "skins on sale after the event")
	local products = {}
	for _, offer in EventOffers.LIST do
		for _, id in { offer.productId, offer.giftProductId } do
			if id ~= 0 then
				check(not products[id], `product {id} sells two things`)
				products[id] = true
			end
		end
	end
	for _, offer in offers do
		local id = offer.skin
		local own = id == C.HERO_SKIN
		equal(offer.price, if own then 499 else 299, `{offer.id}'s price`)
		equal(offer.gift, true, `{offer.id} as a gift`)
		check(offer.productId ~= 0 and offer.giftProductId ~= 0, `{offer.id} has no product`)
		equal(offer.infinityGems + offer.gems + offer.ore + offer.emblemTokens, 0, `what else {offer.id} gives`)
		equal(EventOffers.ofSkin(id), offer, `what sells {id}`)
		equal(EventOffers.refusal(offer, NOW, false), nil, `{offer.id} during the event`)
		equal(EventOffers.refusal(offer, NOW, true), nil, `{offer.id}'s gift during the event`)
		equal(EventOffers.refusal(offer, TO, false), "THE EVENT IS OVER", `{offer.id} after the event`)
		equal(HeroDefinitions[SkinDefinitions[id].hero].rarity, if own then "Secret" else "Mythic", `the hero of {id}`)
		check(ShopConfig.pass(offer.id) == nil, `{offer.id} is also a pass`)
		-- The owner's "make sure that the skins are items": sealed, twice if bought twice, to use, trade or auction.
		local data = Progress.template()
		OfferGrant.give(data, offer)
		OfferGrant.give(data, offer)
		equal(data.skinItems[id], 2, `{id}: copies`)
		equal(data.skins[id], nil, `{id} used by itself`)
		local inBag = 0
		for _, item in BagItems do
			if item.skinId == id then
				inBag += 1
				check(item.tradeable == true, `{id} can't be traded`)
			end
		end
		equal(inBag, 1, `{id}'s entries in the BAG`)
		local offered = 0
		for _, item in Tradeable.list(data, false) do
			if item.kind == "Skins" and item.id == id then
				offered += item.count
			end
		end
		equal(offered, 2, `{id}: copies to trade`)
		Progress.giveAllHeroes(data)
		data.skins = {}
		check(Progress.useSkinItem(data, id), `{id} can't be used`)
		equal(data.heroes[SkinDefinitions[id].hero].skin, id, `what its hero wears`)
		Progress.normalize(data)
		equal(data.skinItems[id], 1, `{id}: copies after using one and loading`)
	end
	for _, tab in { EventOffers.TAB, EventOffers.SKINS_TAB } do
		for _, offer in EventOffers.inTab(tab, NOW) do
			check(offer.event ~= "NewYear", `{offer.id} is in the SHOP`)
		end
	end
end

-- 9. The LIMITED HERO: a bundle for R$ 999 with him, his skin, gems, ore and emblem tokens, and no Infinity Gems.
do
	local offers = EventOffers.inTab(EventOffers.LIMITED_HERO_TAB, NOW)
	equal(#offers, 1, "bundles on LIMITED HERO")
	equal(#EventOffers.inTab(EventOffers.LIMITED_HERO_TAB, TO), 0, "bundles there after the event")
	local bundle = offers[1]
	equal(bundle.price, 999, "his bundle's price")
	equal(bundle.hero, C.HERO, "its hero")
	equal(bundle.skin, C.HERO_SKIN, "its skin")
	equal(SkinDefinitions[bundle.skin].hero, bundle.hero, "who its skin is for")
	equal(EventOffers.heroOf(bundle), C.HERO, "who it's for")
	equal(bundle.infinityGems, 0, "its Infinity Gems")
	check(bundle.gems > 0 and bundle.ore > 0 and bundle.emblemTokens > 0, "it has no gems, ore or emblem tokens")
	check(bundle.productId ~= 0, "it has no product")
	equal(EventOffers.refusal(bundle, NOW, false), nil, "it during the event")
	equal(EventOffers.refusal(bundle, NOW, true), "THIS CAN'T BE GIFTED", "it as a gift")
	equal(EventOffers.refusal(bundle, TO, false), "THE EVENT IS OVER", "it after the event")
	check(EventOffers.ofSkin(C.HERO_SKIN) ~= bundle, "the bundle is what sells his skin on its own")
	local hero = HeroDefinitions[C.HERO]
	-- As strong as a Secret, but never called one (owner: "hes not secret, hes limited").
	equal(hero.rarity, "Secret", "what his strength goes by")
	equal(HeroStats.STARS[hero.look], HeroStats.STARS.Secret, "his stars")
	for id, definition in HeroDefinitions do
		equal(definition.look, if id == C.HERO then "Limited" else definition.rarity, `{id}'s look`)
	end
	local tagged = 0
	for _, item in BagItems do
		if item.heroId == C.HERO or item.skinId == C.HERO_SKIN then
			tagged += 1
			equal(item.rarity, "Limited", `{item.name}'s tag in the BAG`)
		end
	end
	equal(tagged, 2, "his items in the BAG")
	local _, listedAs = Tradeable.describe({ kind = "Heroes", id = C.HERO, count = 1 } :: any)
	equal(listedAs, "Limited", "his tag in the Auction House")
	equal(hero.role, "Support", "his class")
	check(hero.elsewhere ~= nil, "he's on the recruit banners")
	local data = Progress.template()
	local before = { gems = data.gems, ore = data.ore, emblemTokens = data.emblemTokens }
	local given = OfferGrant.give(data, bundle)
	equal(data.heroItems[C.HERO].earned, 1, "his sealed copies after the bundle")
	equal(data.skinItems[C.HERO_SKIN], 1, "his skin's sealed copies after the bundle")
	equal(data.heroes[C.HERO], nil, "a bought hero used by himself")
	for key, had in before do
		equal(data[key] - had, bundle[key], `{key} from the bundle`)
		equal(given[key], bundle[key], `{key} told`)
	end
	local traded = {}
	for _, item in Tradeable.list(data, false) do
		traded[`{item.kind}:{item.id}`] = item.count
	end
	equal(traded[`Heroes:{C.HERO}`], 1, "copies of him to trade")
	equal(traded[`Skins:{C.HERO_SKIN}`], 1, "copies of his skin to trade")
	for _, item in BagItems do
		if item.heroId == C.HERO or item.skinId == C.HERO_SKIN then
			check(item.tradeable == true, `{item.id} can't be traded`)
			check(string.find(item.found, "New Year event", 1, true) ~= nil, `{item.id} doesn't say where it's from`)
		end
	end
	check(Summoning.useHeroItem(data, C.HERO, -1) ~= nil, "his copy can't be used")
	check(data.heroes[C.HERO] ~= nil, "he isn't on the roster after it")
	check(Progress.useSkinItem(data, C.HERO_SKIN), "his skin can't be used")
	equal(data.heroes[C.HERO].skin, C.HERO_SKIN, "what he wears then")
end

if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n", 1, math.min(#problems, 40))
end
return `OK: {checks} checks`
