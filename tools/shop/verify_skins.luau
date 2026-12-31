-- The Secret heroes' skins, the SKINS tab, the weekly bundle and the arena's season skin (docs/SKINS.md). Run on a Studio
-- playtest's Server. Checks that every skin has all the art its hero's scenes ask for, what's sold, for how much
-- and where, that the bundle's skin changes every 7 days to the second and comes round again, and that buying,
-- using, wearing, trading and loading one works. The receipts are tools/events/verify_emperor_god_receipts.luau's.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
local EventOffers = require(features.Shop.EventOffers)
local ShopConfig = require(features.Shop.ShopConfig)
local LimitedEvents = require(features.Events.LimitedEvents)
local SkinDefinitions = require(features.Skins.SkinDefinitions)
local Skins = require(features.Skins.Skins)
local HeroArt = require(features.Sprites.HeroArt)
local SpriteSheets = require(features.Sprites.SpriteSheets)
local HeroDefinitions = require(features.Heroes.HeroDefinitions)
local HeroStats = require(features.Heroes.HeroStats)
local BagItems = require(features.Bag.BagItems)
local Tradeable = require(features.Auction.Tradeable)
local ArenaConfig = require(features.Arena.ArenaConfig)
local ArenaRules = require(features.Arena.ArenaRules)
local ArenaProgress = require(server.Arena.ArenaProgress)
local OfferGrant = require(server.Shop.OfferGrant)
local Progress = require(server.PlayerData.Progress)

-- The ones with a weekly bundle, in the order they're shown and take their weeks.
local HEROES = { "RedWitch", "ProfessorMagnet", "Crisis", "Saber", "InvisibleHero", "Oracle" }
-- The arena's season 1 has the seventh. SKINS sells it too, after the others, but no bundle has it.
local ARENA = "GodKiller"
local ALL = table.clone(HEROES)
table.insert(ALL, ARENA)
local NAMES = {
	RedWitch = "Scarlet Hex",
	ProfessorMagnet = "Magnet X",
	Crisis = "Mega Crisis",
	Saber = "Crimson Beast",
	InvisibleHero = "Ace Field",
	Oracle = "Spectral Oracle",
	GodKiller = "Slayer of Gods",
}
-- The pieces a skin shares with its hero's own look on purpose, as they already have its colors: Red Witch's red
-- star, Magnet's bare steel and violet spark, and the Invisible Hero's cyan rings on the floor. Any other shared
-- piece is the old look showing through.
local SHARED = {
	RedWitch = { "star" },
	ProfessorMagnet = {
		"scrapA",
		"scrapC",
		"scrapD",
		"scrapE",
		"scrapF",
		"scrapH",
		"girder",
		"bent",
		"weight",
		"spark",
	},
	InvisibleHero = { "shellFloor", "lensFloor" },
}
-- The New Year skins (2026-12-31), for Mythic heroes, which ascend: each has a second sheet, `<id>_A`. The
-- event's window sells them (tools/events/verify_new_year.luau).
local NEW_YEAR = {
	"AngryHero",
	"JeanGravy",
	"MadRobot",
	"MetalSurfer",
	"ThunderHero",
	"SorcererHero",
	"SkullRider",
	"QuantumLight",
	"StormMutant",
	"MindProfessor",
	"Hellene",
	"RingHero",
	"Conqueror",
	"SentiRobot",
	"CantoHero",
	"LivingBeamHero",
	"WonderSkrollHero",
	"AbomHero",
	"RedAngryHeroHero",
	"ExudosHero",
	"MoleGuyGagintoHero",
}
local SKIN_PRICE, BUNDLE_PRICE = 499, 1199
local FIRST = DateTime.fromUniversalTime(2026, 12, 27).UnixTimestamp
local WEEK = 7 * 86400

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

-- 1. The skins and their art.
local count = 0
for _ in SkinDefinitions do
	count += 1
end
-- The Emperor God's, Dark Bolt's, Masteros's and Happy Homan's have checks of their own.
equal(
	count,
	#ALL + #NEW_YEAR + 4,
	"skins in the game, with the Emperor God's, Dark Bolt's, Masteros's and Happy Homan's"
)
for _, hero in ALL do
	local id = `{hero}Secret`
	local skin = SkinDefinitions[id]
	if skin == nil then
		return `FAILED: there's no {id}`
	end
	equal(skin.hero, hero, `{id}'s hero`)
	equal(skin.name, NAMES[hero], `{id}'s name`)
	equal(skin.bonus, 0.25, `{id}'s bonus`)
	equal(HeroDefinitions[hero].rarity, "Secret", `{hero}'s rarity`)
	equal(#Skins.of(hero), 1, `{hero}'s skins`)
	equal(Skins.valid(hero, id), id, `{id} on its hero`)
	equal(Skins.valid("ThunderHero", id), nil, `{id} on another hero`)
	-- Its own look, ascended or not.
	equal(HeroArt.id(hero, false, id), id, `{hero}'s look in it`)
	equal(HeroArt.id(hero, true, id), id, `{hero}'s look in it, ascended`)
	local own, art = SpriteSheets.heroes[hero], SpriteSheets.heroes[id]
	equal(#art.idle, 2, `{id}'s idle frames`)
	for _, field in { "card", "icon", "effect" } do
		check(art[field] ~= nil and art[field].image ~= "", `{id} has no {field}`)
	end
	equal(art.hitEffect ~= nil, own.hitEffect ~= nil, `{id}'s hit effect`)
	for name in own.ultimateEffects do
		local piece = art.ultimateEffects[name]
		check(piece ~= nil and string.match(piece.image, "^rbxassetid://%d+$") ~= nil, `{id} has no {name}`)
		local shared = SHARED[hero] ~= nil and table.find(SHARED[hero], name) ~= nil
		equal(
			piece ~= nil and piece.image == own.ultimateEffects[name].image,
			shared,
			`{id}'s {name} is the hero's own`
		)
	end
	-- As tall as the hero is, give or take what's on the head.
	local share = art.bodySize.Y / own.bodySize.Y
	check(share > 0.85 and share < 1.4, `{id} is {share} times as tall as {hero}`)
end

-- The New Year skins: out of sight until their sheets are uploaded, then with every piece for both ultimates.
local waiting = {}
for _, hero in NEW_YEAR do
	local id = `{hero}NewYear`
	local skin = SkinDefinitions[id]
	if skin == nil then
		return `FAILED: there's no {id}`
	end
	equal(skin.hero, hero, `{id}'s hero`)
	equal(skin.art, id, `{id}'s art`)
	equal(skin.bonus, 0.25, `{id}'s bonus`)
	equal(HeroDefinitions[hero].rarity, "Mythic", `{hero}'s rarity`)
	equal(Skins.valid(hero, id), id, `{id} on its hero`)
	equal(Skins.valid("RedWitch", id), nil, `{id} on another hero`)
	local base = SpriteSheets.heroes[id]
	if base == nil or base.images[1] == "" then
		table.insert(waiting, hero)
		equal(#HeroArt.skins(hero), 0, `{hero}'s skins on show without {id}'s art`)
		equal(HeroArt.id(hero, false, id), hero, `{hero}'s look without {id}'s art`)
		equal(HeroArt.id(hero, true, id), `{hero}_A`, `{hero}'s look without {id}'s art, ascended`)
		continue
	end
	equal(#HeroArt.skins(hero), 1, `{hero}'s skins on show`)
	for _, ascended in { false, true } do
		local ending = if ascended then "_A" else ""
		equal(HeroArt.id(hero, ascended, id), id .. ending, `{hero}'s look in it{ending}`)
		local own, art = SpriteSheets.heroes[hero .. ending], SpriteSheets.heroes[id .. ending]
		if art == nil then
			table.insert(problems, `there's no {id}{ending} sheet`)
			continue
		end
		equal(#art.idle, 2, `{id}{ending}'s idle frames`)
		for _, field in { "card", "icon", "effect" } do
			check(art[field] ~= nil and art[field].image ~= "", `{id}{ending} has no {field}`)
		end
		check(art.hitEffect ~= nil or own.hitEffect == nil, `{id}{ending} has no hit effect`)
		for name in own.ultimateEffects do
			local piece = art.ultimateEffects[name]
			-- An ascended scene borrows what its own sheet lacks from the base one (FighterView.ultimatePieces).
			if piece == nil and ascended then
				piece = base.ultimateEffects[name]
			end
			check(piece ~= nil and string.match(piece.image, "^rbxassetid://%d+$") ~= nil, `{id}{ending} has no {name}`)
		end
		local share = art.bodySize.Y / SpriteSheets.heroes[hero].bodySize.Y
		check(share > 0.8 and share < 1.4, `{id}{ending} is {share} times as tall as {hero}`)
	end
end

-- 2. What's sold: a skin each, and a bundle for all but the arena's, where and for how much.
local single, bundle = {}, {}
for _, offer in EventOffers.LIST do
	if offer.turn then
		check(bundle[offer.turn] == nil, `two bundles have week {offer.turn}`)
		bundle[offer.turn] = offer
	elseif not offer.event then
		table.insert(single, offer)
	end
end
equal(#single, #ALL, "skins on sale")
equal(#bundle, #HEROES, "weekly bundles")
equal(EventOffers.LIST[1].id, "EmperorGodBundle", "the first offer")
equal(EventOffers.LIST[2], bundle[1], "what comes after the Emperor God bundle")
for index, hero in ALL do
	local id = `{hero}Secret`
	local skin = single[index]
	equal(skin.skin, id, `skin {index}`)
	equal(skin.name, `{string.upper(SkinDefinitions[id].name)} SKIN`, `skin {index}'s name`)
	equal(skin.price, SKIN_PRICE, `{skin.id}'s price`)
	equal(skin.gift, true, `{skin.id} as a gift`)
	check(skin.productId ~= 0 and skin.giftProductId ~= 0, `{skin.id} has no product`)
	equal(EventOffers.tabOf(skin), "Skins", `{skin.id}'s tab`)
	equal(EventOffers.ofSkin(id), skin, `what sells {id} on its own`)
	equal(EventOffers.heroOf(skin), hero, `who {skin.id} is for`)
	equal(skin.infinityGems + skin.gems + skin.ore + skin.emblemTokens, 0, `what else {skin.id} gives`)
	check(ShopConfig.pass(skin.id) == nil, `{skin.id} is also a pass`)
end
for index, hero in HEROES do
	local id = `{hero}Secret`
	local set = bundle[index]
	equal(set.skin, id, `bundle {index}`)
	equal(set.name, `{string.upper(SkinDefinitions[id].name)} BUNDLE`, `bundle {index}'s name`)
	equal(set.price, BUNDLE_PRICE, `{set.id}'s price`)
	equal(set.gift, false, `{set.id} as a gift`)
	equal(set.giftProductId, 0, `{set.id}'s gift product`)
	equal(EventOffers.tabOf(set), "Event", `{set.id}'s tab`)
	-- The same as the Emperor God bundle (owner, 2026-12-27).
	for _, key in { "infinityGems", "gems", "ore", "emblemTokens" } do
		equal(set[key], EventOffers.LIST[1][key], `{set.id}'s {key}`)
	end
	check(ShopConfig.pass(set.id) == nil, `{set.id} is also a pass`)
end
-- The arena's: CHALLENGER's reward in season 1, and in no bundle.
do
	local id = `{ARENA}Secret`
	for _, offer in EventOffers.LIST do
		check(offer.skin ~= id or offer == single[#ALL], `{offer.id} sells the arena's skin too`)
	end
	equal(ArenaRules.skin(1), id, "season 1's skin")
	equal(ArenaRules.skin(2), nil, "season 2's skin")
	local top = #ArenaConfig.RANKS
	for place = 1, top do
		equal(
			ArenaProgress.rankPrize(place, 1).skin,
			if place == top then id else nil,
			`the skin {ArenaConfig.RANKS[place].id} gives`
		)
	end
	for _, item in ArenaConfig.SHOP do
		equal(item.prize.skin, nil, `the skin the token shop's {item.id} gives`)
	end
end
-- No product sells two things.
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
		once(pass.productId, `{passId}'s gift`)
	end
	for passId, upgrade in ShopConfig.UPGRADES do
		once(upgrade.productId, `{passId}'s upgrade`)
	end
	for _, offer in EventOffers.LIST do
		once(offer.productId, offer.id)
		once(offer.giftProductId, `{offer.id}'s gift`)
	end
end

-- 3. The rotation: a new skin every 7 days at 00:00 UTC, the first one again after the last, for good.
local eventOver = LimitedEvents.EmperorGod.endsAt
for week = 0, 60 do
	local starts = FIRST + week * WEEK
	local turn = week % #HEROES + 1
	for _, at in { starts, starts + 3 * 86400, starts + WEEK - 1 } do
		local now, left = EventOffers.turn(at)
		equal(now, turn, `the turn in week {week}`)
		equal(left, starts + WEEK - at, `seconds left in week {week}`)
		local limited = EventOffers.inTab("Event", at)
		equal(#limited, if at < eventOver then 4 else 1, `LIMITED's banners in week {week}`)
		equal(limited[if at < eventOver then 2 else 1], bundle[turn], `the bundle in week {week}`)
		equal(EventOffers.tabs(at)[1], "Event", `the first tab in week {week}`)
		equal(EventOffers.tabs(at)[2], "Skins", `the second tab in week {week}`)
		equal(#EventOffers.inTab("Skins", at), #ALL, `SKINS in week {week}`)
		-- The LIMITED tab's own clock: the event's while it runs, then the week's.
		equal(
			EventOffers.limitedLeft(at),
			if at < eventOver then eventOver - at else starts + WEEK - at,
			`the time on LIMITED's tab in week {week}`
		)
	end
end
equal((EventOffers.turn(FIRST - 1)), #HEROES, "the turn before the first week")
check(table.find(ShopConfig.TABS, "Skins") ~= nil, "SKINS isn't always there")

-- 4. Who may buy, and when.
for index, set in bundle do
	local sold = table.clone(set)
	local mine, after = FIRST + (index - 1) * WEEK, FIRST + index * WEEK
	sold.productId = 0
	equal(EventOffers.refusal(sold, mine, false), "THIS ISN'T ON SALE YET", `{set.id} without a product`)
	sold.productId = 1
	equal(EventOffers.refusal(sold, mine, false), nil, `{set.id} in its week`)
	equal(EventOffers.refusal(sold, after - 1, false), nil, `{set.id} in its week's last second`)
	equal(
		EventOffers.refusal(sold, after, false),
		"THE WEEK IS OVER: THE BUNDLE HAS A NEW SKIN",
		`{set.id} the week after`
	)
	equal(EventOffers.refusal(sold, mine, true), "THIS CAN'T BE GIFTED", `{set.id} as a gift`)
end
for _, skin in single do
	local sold = table.clone(skin)
	sold.productId, sold.giftProductId = 0, 0
	equal(EventOffers.refusal(sold, nil, false), "THIS ISN'T ON SALE YET", `{skin.id} without a product`)
	equal(
		EventOffers.refusal(sold, nil, true),
		"GIFTS OF THIS AREN'T ON SALE YET",
		`{skin.id}'s gift without a product`
	)
	sold.productId, sold.giftProductId = 1, 2
	for _, at in { FIRST - 1, FIRST, eventOver, FIRST + 1000 * WEEK } do
		equal(EventOffers.refusal(sold, at, false), nil, `{skin.id} at {at - FIRST}`)
		equal(EventOffers.refusal(sold, at, true), nil, `{skin.id}'s gift at {at - FIRST}`)
	end
end

-- 5. Bought, sealed in the BAG, used, worn, traded, and still there after loading.
for index, hero in ALL do
	local id = `{hero}Secret`
	local data = Progress.template()
	if hero == ARENA then
		-- Claimed on CHALLENGER, and one more from the shop.
		local now = ArenaConfig.TEST_FROM + 60
		ArenaProgress.refresh(data, now, Progress.giveSkinItem)
		equal((ArenaProgress.claimRank(data, "Challenger", Progress.giveSkinItem)), nil, `{id} below CHALLENGER`)
		equal(data.skinItems[id], nil, `{id}: copies below CHALLENGER`)
		data.arena.rank = #ArenaConfig.RANKS
		check(ArenaProgress.claimRank(data, "Challenger", Progress.giveSkinItem) ~= nil, `{id} can't be claimed`)
		equal((ArenaProgress.claimRank(data, "Challenger", Progress.giveSkinItem)), nil, `{id} a second time`)
		equal(data.skinItems[id], 1, `{id}: copies from the arena`)
		OfferGrant.give(data, single[index])
	else
		local given = OfferGrant.give(data, bundle[index])
		equal(given.infinityGems, 15000, `{id}'s bundle: Infinity Gems told`)
		equal(data.infinityGems, 15000, `{id}'s bundle: Infinity Gems`)
		OfferGrant.give(data, single[index])
	end
	equal(data.skinItems[id], 2, `{id}: copies`)
	check(not Progress.useSkinItem(data, id), `{id} can be used without {hero}`)
	Progress.giveAllHeroes(data)
	data.skins = {}
	local plain = HeroStats.sheet(hero, 50, 2, nil)
	check(Progress.useSkinItem(data, id), `{id} can't be used`)
	equal(data.skinItems[id], 1, `{id}: copies after using one`)
	equal(data.heroes[hero].skin, id, `what {hero} wears`)
	check(not Progress.useSkinItem(data, id), `a spare {id} can be wasted`)
	check(not Progress.wearSkin(data, "ThunderHero", id), `another hero can wear {id}`)
	local bonus = HeroStats.addBonuses({})
	bonus.skin = Skins.bonus(hero, id)
	local worn = HeroStats.sheet(hero, 50, 2, bonus)
	check(math.abs(worn.maxHp / plain.maxHp - 1.25) < 0.002, `{id}: HP x{worn.maxHp / plain.maxHp}`)
	check(math.abs(worn.attack / plain.attack - 1.25) < 0.002, `{id}: attack x{worn.attack / plain.attack}`)
	Progress.normalize(data)
	equal(data.skinItems[id], 1, `{id}: copies after loading`)
	equal(data.skins[id], true, `{id} owned after loading`)
	equal(data.heroes[hero].skin, id, `what {hero} wears after loading`)
	local name, rarity = Skins.item(id)
	equal(name, `{SkinDefinitions[id].name} Skin`, `{id} in the BAG`)
	equal(rarity, "Secret", `{id}'s rarity in the BAG`)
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
	equal(offered, 1, `{id}: copies to trade`)
end

if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n", 1, math.min(#problems, 40))
end
if #waiting > 0 then
	return `OK: {checks} checks. New Year art not uploaded yet: {table.concat(waiting, ", ")}`
end
return `OK: {checks} checks`
