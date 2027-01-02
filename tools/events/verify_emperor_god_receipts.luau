-- The Emperor God event's purchases (docs/EMPEROR_GOD.md, batch EG5). Run on a Studio playtest's Server.
-- Runs the real ShopService code (its source, wrapped) with two pretend players, their saves, a pretend
-- Roblox marketplace and pretend product ids, so nothing is bought and no save is touched. Checks what is
-- prompted, that a receipt gives exactly once and is only confirmed once a save holds it, and the skin's GIFT
-- from the prompt to the other player's save. Then the same for the SHOP's own skins and weekly bundle
-- (docs/SKINS.md), with the week turning between the prompt and the receipt, the arena's and the guild boss's
-- tickets, ELITE of the guild pass, the HERO PASS, and the gamepasses as items (docs/MONETIZATION.md).
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local ArenaConfig = require(replicated.Features.Arena.ArenaConfig)
local ArenaRules = require(replicated.Features.Arena.ArenaRules)
local DoomTokens = require(replicated.Features.Events.DoomTokens)
local NewYearConfig = require(replicated.Features.Events.NewYearConfig)
local HeroPassConfig = require(replicated.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(replicated.Features.HeroPass.HeroPassRules)
local EventOffers = require(replicated.Features.Shop.EventOffers)
local GuildConfig = require(replicated.Features.Guild.GuildConfig)
local GuildRules = require(replicated.Features.Guild.GuildRules)
local LimitedEvents = require(replicated.Features.Events.LimitedEvents)
local ShopConfig = require(replicated.Features.Shop.ShopConfig)
local VipRules = require(replicated.Features.Shop.VipRules)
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

local SKIN, HERO = "EmperorGod", "DrDemice"
local GRANTED, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet

-- The pretend world.
local players, profiles, prompts, told = {}, {}, {}, {}
local storeWorks = true
local robloxPasses = {}
local shop
local function newPlayer(id, name, withHero)
	local player = { UserId = id, Name = name, DisplayName = name, Parent = true }
	function player.SetAttribute() end
	function player:GetAttribute(name)
		return if name == "ArenaTester" or name == "GuildTester" then self.tester else nil
	end
	local data = Progress.template()
	if withHero then
		Progress.giveAllHeroes(data)
		data.skins = {}
	end
	local profile = { Data = data, saves = 0 }
	function profile.IsActive()
		return true
	end
	function profile:Save()
		self.saves += 1
		self.LastSavedData = { receipts = table.clone(self.Data.receipts) }
	end
	profile.OnAfterSave = {
		Wait = function()
			error("waited for a save that never holds the receipt")
		end,
	}
	players[id], profiles[player] = player, profile
	return player, data
end
local TEST = {
	market = {
		PromptProductPurchase = function(_, player, productId)
			table.insert(prompts, `{player.UserId}:{productId}`)
		end,
		-- What Roblox knows of a player's own gamepasses: `robloxPasses["<user>:<gamepass>"]`, "Owned" or "Trial".
		GetPassOwnershipAsync = function(_, player, gamePassId)
			return { Owned = robloxPasses[`{player.UserId}:{gamePassId}`] == "Owned" }
		end,
	},
	players = {
		GetPlayerByUserId = function(_, id)
			return players[id]
		end,
	},
	remote = {
		FireClient = function(_, player, kind, ...)
			table.insert(told, { to = player.UserId, kind = kind, args = { ... } })
		end,
	},
	saves = {
		profileOf = function(player)
			return profiles[player]
		end,
		ownSave = function(player)
			return profiles[player] and profiles[player].Data
		end,
		-- The save in use: admin mode's throwaway one while it's on.
		get = function(player)
			return player.adminSave or (profiles[player] and profiles[player].Data)
		end,
		changed = function() end,
		message = function(userId, message)
			if not storeWorks then
				return false
			end
			local to = players[userId]
			shop.onMessage(to, profiles[to].Data, message, function() end)
			return true
		end,
	},
}

-- The real code, with the world swapped in.
local source = (server.Shop.ShopService.Source:gsub("\r\n", "\n"))
local function swap(from, to)
	local first, last = source:find(from, 1, true)
	assert(first, `ShopService has no "{from}" any more: update this check`)
	source = source:sub(1, first - 1) .. to .. source:sub(last + 1)
end
swap('game:GetService("MarketplaceService")', "TEST.market")
swap('game:GetService("Players")', "TEST.players")
swap("local remote: RemoteEvent? = nil", "local remote = TEST.remote")
swap("require(script.Parent.Parent.PlayerData.PlayerDataService)", "TEST.saves")
swap(
	"\nreturn ShopService",
	"\nreturn { processReceipt = processReceipt, onMessage = onMessage, buyOffer = buyOffer, buyTokens = buyTokens, buyFireworks = buyFireworks, buyTickets = buyTickets, buyBossTickets = buyBossTickets, buyElite = buyElite, buyHeroPass = buyHeroPass, buyHeroPassSkip = buyHeroPassSkip, buyPass = buyPass, usePass = usePass, gamePassBought = onGamePassPurchased, restrictedFor = restrictedFor, gift = gift, closed = onProductClosed }"
)
local copy = Instance.new("ModuleScript")
copy.Name = "ZzReceiptsCheck"
copy.Source = "--!nocheck\nreturn function(TEST)\n" .. source .. "\nend\n"
copy.Parent = server.Shop
local loaded, made = pcall(function()
	return (require(copy) :: any)(TEST)
end)
copy:Destroy()
if not loaded then
	return `FAILED: the shop's code didn't load: {made}`
end
shop = made

local skin, bundle = EventOffers.get("EmperorGodSkin"), EventOffers.get("EmperorGodBundle")
local him = EventOffers.get("DrDemise")
if him == nil then
	return "FAILED: Dr Demise isn't in the shop"
end
local realTickets = {}
for index, pack in ArenaConfig.TICKET_PACKS do
	realTickets[index] = pack.productId
end
local realBossTickets = {}
for index, pack in GuildConfig.TICKET_PACKS do
	realBossTickets[index] = pack.productId
end
local realElite, realSeason = GuildConfig.ELITE_PRODUCT, GuildConfig.SEASON_ONE
local heroPass = HeroPassRules.current()
local realHeroPass = heroPass.product
local realSkip = HeroPassConfig.SKIP_PRODUCT
local window = LimitedEvents[skin.event]
local startsAt, endsAt = window.startsAt, window.endsAt
local function during()
	window.startsAt, window.endsAt = workspace:GetServerTimeNow() - 60, workspace:GetServerTimeNow() + 3600
end
local function over()
	window.startsAt, window.endsAt = workspace:GetServerTimeNow() - 3600, workspace:GetServerTimeNow() - 60
end
local function lastTold(to)
	for index = #told, 1, -1 do
		if told[index].to == to then
			return told[index]
		end
	end
	return { kind = "nothing", args = {} }
end
local MONEY = { "infinityGems", "gems", "ore", "emblemTokens" }
local function amounts(data)
	return { data.infinityGems, data.gems, data.ore, data.emblemTokens }
end
local function gained(data, before, want, what)
	for index, key in MONEY do
		equal(data[key] - before[index], want[index], `{what}: {key}`)
	end
end
local function receipt(player, productId, purchaseId)
	return shop.processReceipt({ PlayerId = player.UserId, ProductId = productId, PurchaseId = purchaseId })
end

-- Pretend products while it runs; the real ids come back at the end.
local realIds = { skin.productId, skin.giftProductId, bundle.productId, him.productId }
local thisWeek = EventOffers.turn()
local weekly, coming, single
local weeks = 0
for _, offer in EventOffers.LIST do
	weeks = math.max(weeks, offer.turn or 0)
end
for _, offer in EventOffers.LIST do
	if offer.turn == thisWeek then
		weekly = offer
	elseif offer.turn == thisWeek % weeks + 1 then
		coming = offer
	end
end
single = weekly and EventOffers.ofSkin(weekly.skin)
if not (weekly and coming and single) then
	return "FAILED: there's no weekly bundle, or its skin isn't sold on its own"
end
local realWeekly = { weekly.productId, coming.productId, single.productId, single.giftProductId }
local pouch, realPouch = DoomTokens.PACKS[1], DoomTokens.PACKS[1].productId
local rockets, realRockets = NewYearConfig.PACKS[1], NewYearConfig.PACKS[1].productId
local newYear = LimitedEvents.NewYear
local newYearFrom, newYearTo = newYear.startsAt, newYear.endsAt
local ran, failure = pcall(function()
	skin.productId, skin.giftProductId, bundle.productId, him.productId = 0, 0, 0, 0
	during()
	local ann, annData = newPlayer(-1, "Ann", true)
	local bob, bobData = newPlayer(-2, "Bob", false)

	-- 1. Nothing is prompted without a product.
	shop.buyOffer(ann, skin.id)
	equal(#prompts, 0, "prompts without a product")
	equal(lastTold(-1).args[1], "THIS ISN'T ON SALE YET", "what she's told")
	shop.gift(ann, skin.id, -2)
	equal(#prompts, 0, "gift prompts without a product")
	equal(lastTold(-1).args[1], "GIFTS OF THIS AREN'T ON SALE YET", "what she's told of a gift")
	equal(receipt(ann, 0, "zero"), LATER, "a receipt for product 0")

	-- 2. With products: prompted once it's on sale, refused after.
	skin.productId, skin.giftProductId, bundle.productId = 901, 902, 903
	shop.buyOffer(ann, skin.id)
	equal(prompts[1], "-1:901", "the skin's prompt")
	shop.buyOffer(ann, bundle.id)
	equal(prompts[2], "-1:903", "the bundle's prompt")
	shop.buyOffer(ann, "Nope")
	shop.buyOffer(ann, 903)
	equal(#prompts, 2, "prompts for things that aren't offers")
	over()
	shop.buyOffer(ann, skin.id)
	equal(#prompts, 2, "prompts after the event")
	equal(lastTold(-1).args[1], "THE EVENT IS OVER", "what she's told after the event")
	during()

	-- 3. The bundle's receipt, twice.
	local before, xp = amounts(annData), VipRules.xp and VipRules.xp(annData)
	equal(receipt(ann, 903, "a1"), GRANTED, "the bundle's receipt")
	gained(annData, before, { 15000, 150000, 30000, 500 }, "the bundle")
	equal(annData.skinItems[SKIN], 1, "the bundle's skin in the BAG")
	check(annData.skins[SKIN] == nil and annData.heroes[HERO].skin == nil, "the bundle's skin was used by itself")
	equal(lastTold(-1).kind, "OfferGot", "what she's told")
	if xp then
		equal(VipRules.xp(annData) - xp, 1499, "the bundle's VIP XP")
	end
	before = amounts(annData)
	equal(receipt(ann, 903, "a1"), GRANTED, "the same receipt again")
	gained(annData, before, { 0, 0, 0, 0 }, "the same receipt again")
	equal(annData.skinItems[SKIN], 1, "copies after the same receipt again")

	-- 4. With the skin, owned or sealed, both are still sold, and a receipt that arrives after the event gives.
	check(Progress.useSkinItem(annData, SKIN), "the bundle's skin can't be used")
	shop.buyOffer(ann, bundle.id)
	equal(prompts[#prompts], "-1:903", "the bundle's prompt with the skin")
	shop.buyOffer(ann, skin.id)
	equal(prompts[#prompts], "-1:901", "the skin's prompt with the skin")
	local count = #prompts
	equal(count, 4, "prompts with the skin")
	over()
	before = amounts(annData)
	equal(receipt(ann, 901, "a2"), GRANTED, "a second skin's receipt")
	equal(receipt(ann, 901, "a2b"), GRANTED, "a third skin's receipt")
	gained(annData, before, { 0, 0, 0, 0 }, "two more skins")
	equal(annData.skinItems[SKIN], 2, "copies after two more")
	during()

	-- 5. A gift, from the prompt to the other save.
	shop.gift(ann, bundle.id, -2)
	equal(lastTold(-1).args[1], "THIS CAN'T BE GIFTED", "the bundle as a gift")
	shop.gift(ann, skin.id, -1)
	check(lastTold(-1).kind == "Refused", "a gift to herself")
	equal(#prompts, count, "prompts for gifts that can't be")
	shop.gift(ann, skin.id, -2)
	equal(prompts[#prompts], "-1:902", "the gift's prompt")
	equal(annData.giftTarget.userId, -2, "who it's for")
	shop.closed(-1, 902, false)
	equal(annData.giftTarget.userId, 0, "who it's for once cancelled")
	shop.gift(ann, skin.id, -2)
	storeWorks = false
	equal(receipt(ann, 902, "a3"), LATER, "a gift that couldn't be sent")
	equal(annData.giftTarget.userId, -2, "who it's still for")
	storeWorks = true
	before = amounts(annData)
	local bobBefore = amounts(bobData)
	equal(receipt(ann, 902, "a3"), GRANTED, "the gift's receipt")
	gained(annData, before, { 0, 0, 0, 0 }, "the giver")
	gained(bobData, bobBefore, { 0, 0, 0, 0 }, "who got it")
	equal(bobData.skinItems[SKIN], 1, "the gift in the BAG")
	equal(bobData.skins[SKIN], nil, "a gift used by itself")
	equal(bobData.heroes[HERO], nil, "Dr Demise from a gift")
	equal(lastTold(-1).kind, "GiftSent", "what the giver is told")
	equal(lastTold(-2).kind, "GiftReceived", "what the other is told")
	equal(annData.giftTarget.userId, 0, "who it's for once sent")
	-- The same message again gives nothing.
	shop.onMessage(bob, bobData, { kind = "Gift", pass = skin.id, from = -1, purchase = "a3" }, function() end)
	gained(bobData, bobBefore, { 0, 0, 0, 0 }, "the same gift again")
	equal(bobData.skinItems[SKIN], 1, "copies after the same gift again")

	-- 6. A gift to someone who has it: one more copy.
	bobData.skins[SKIN] = true
	shop.gift(ann, skin.id, -2)
	equal(prompts[#prompts], "-1:902", "the prompt for a gift they have")
	equal(receipt(ann, 902, "a4"), GRANTED, "that gift's receipt")
	gained(bobData, bobBefore, { 0, 0, 0, 0 }, "a gift they have")
	equal(bobData.skinItems[SKIN], 2, "copies after a second gift")

	-- 7. A gift with nobody to give it to is the buyer's.
	local cid, cidData = newPlayer(-3, "Cid", false)
	before = amounts(cidData)
	equal(receipt(cid, 902, "c1"), GRANTED, "a gift for nobody")
	equal(cidData.skinItems[SKIN], 1, "a gift for nobody in the buyer's BAG")
	gained(cidData, before, { 0, 0, 0, 0 }, "a gift for nobody")

	-- 8. The passes and packs still work the same.
	local pack = ShopConfig.PACKS[1]
	before = amounts(cidData)
	equal(receipt(cid, pack.productId, "c2"), GRANTED, "a pack's receipt")
	gained(cidData, before, { pack.gems * ShopConfig.FIRST_BUY_TIMES, 0, 0, 0 }, "a pack")
	for passId, pass in ShopConfig.PASSES do
		check(pass.productId ~= 0, `{passId} has no product`)
		cidData.giftTarget = { pass = passId, userId = -2, name = "Bob", time = os.time() }
		equal(receipt(cid, pass.productId, `c:{passId}`), GRANTED, `{passId}'s gift`)
		equal(bobData.passItems[passId], 1, `{passId} in the other's BAG`)
		equal(bobData.passes[passId], nil, `{passId} is on by itself`)
		equal(cidData.passItems[passId], nil, `{passId} in the giver's BAG`)
	end
	equal(receipt(cid, 987654321, "c4"), LATER, "an unknown product")

	-- 9. Dr Demise himself: prompted, one sealed copy a receipt, and sold again to someone who has him.
	local dan, danData = newPlayer(-4, "Dan", false)
	shop.buyOffer(dan, him.id)
	equal(lastTold(-4).args[1], "THIS ISN'T ON SALE YET", "Dr Demise without a product")
	him.productId = 905
	shop.buyOffer(dan, him.id)
	equal(prompts[#prompts], "-4:905", "his prompt")
	shop.gift(dan, him.id, -3)
	equal(lastTold(-4).args[1], "THIS CAN'T BE GIFTED", "him as a gift")
	before, xp = amounts(danData), VipRules.xp and VipRules.xp(danData)
	equal(receipt(dan, 905, "d1"), GRANTED, "his receipt")
	gained(danData, before, { 0, 0, 0, 0 }, "Dr Demise")
	equal(danData.heroItems[HERO].earned, 1, "his copies in the BAG")
	equal(danData.heroes[HERO], nil, "he joined by himself")
	equal(lastTold(-4).kind, "OfferGot", "what Dan is told")
	equal(lastTold(-4).args[1], him.id, "which offer he's told of")
	if xp then
		equal(VipRules.xp(danData) - xp, 3999, "his VIP XP")
	end
	equal(receipt(dan, 905, "d1"), GRANTED, "his receipt again")
	equal(danData.heroItems[HERO].earned, 1, "his copies after the same receipt")
	check(Summoning.useHeroItem(danData, HERO, -1) ~= nil, "the bought copy can't be used")
	count = #prompts
	shop.buyOffer(dan, him.id)
	equal(#prompts, count + 1, "prompts for someone who has him")
	equal(prompts[#prompts], "-4:905", "his prompt for someone who has him")
	over()
	equal(receipt(dan, 905, "d2"), GRANTED, "a second receipt, after the event")
	equal(danData.heroItems[HERO].earned, 1, "his copies after a second receipt")
	equal(danData.heroes[HERO].grade, 0, "his grade with the second copy still sealed")
	during()

	-- 10. Doom Token packs: prompted while the event runs, given once each and as often as they're bought, and
	-- Infinity Gems once the tokens would be worth nothing.
	local eve, eveData = newPlayer(-5, "Eve", false)
	pouch.productId = 0
	count = #prompts
	shop.buyTokens(eve, pouch.id)
	equal(lastTold(-5).args[1], "THIS PACK ISN'T ON SALE YET", "a token pack without a product")
	equal(receipt(eve, 0, "e0"), LATER, "a receipt for product 0 with packs around")
	pouch.productId = 906
	over()
	shop.buyTokens(eve, pouch.id)
	equal(lastTold(-5).args[1], "THE EVENT IS OVER", "a token pack after the event")
	shop.buyTokens(eve, "Nope")
	equal(#prompts, count, "prompts for packs that can't be bought")
	during()
	shop.buyTokens(eve, pouch.id)
	equal(prompts[#prompts], "-5:906", "the pack's prompt")
	before, xp = amounts(eveData), VipRules.xp and VipRules.xp(eveData)
	equal(receipt(eve, 906, "e1"), GRANTED, "the pack's receipt")
	equal(receipt(eve, 906, "e1"), GRANTED, "the pack's receipt again")
	equal(eveData.doom.tokens, pouch.tokens, "the pack's tokens, once")
	equal(lastTold(-5).kind, "TokensGot", "what Eve is told")
	equal(lastTold(-5).args[1], pouch.tokens, "how many she's told")
	equal(receipt(eve, 906, "e2"), GRANTED, "a second pack's receipt")
	equal(eveData.doom.tokens, 2 * pouch.tokens, "two packs' tokens")
	gained(eveData, before, { 0, 0, 0, 0 }, "two packs")
	if xp then
		equal(VipRules.xp(eveData) - xp, 2 * pouch.price, "two packs' VIP XP")
	end
	over()
	equal(receipt(eve, 906, "e3"), GRANTED, "a pack's receipt after the event")
	equal(eveData.doom.tokens, 2 * pouch.tokens, "tokens after the event")
	gained(eveData, before, { pouch.price * DoomTokens.LATE_INFINITY_GEMS, 0, 0, 0 }, "a pack after the event")
	during()

	-- 11. The weekly bundle and the skins on their own, with no event running.
	over()
	local fay, fayData = newPlayer(-6, "Fay", true)
	weekly.productId, coming.productId, single.productId, single.giftProductId = 0, 0, 0, 0
	count = #prompts
	shop.buyOffer(fay, weekly.id)
	equal(lastTold(-6).args[1], "THIS ISN'T ON SALE YET", "the weekly bundle without a product")
	shop.buyOffer(fay, single.id)
	shop.gift(fay, single.id, -2)
	equal(lastTold(-6).args[1], "GIFTS OF THIS AREN'T ON SALE YET", "a skin's gift without a product")
	equal(#prompts, count, "prompts without their products")
	weekly.productId, coming.productId, single.productId, single.giftProductId = 911, 912, 913, 914
	shop.buyOffer(fay, weekly.id)
	equal(prompts[#prompts], "-6:911", "the weekly bundle's prompt")
	shop.buyOffer(fay, single.id)
	equal(prompts[#prompts], "-6:913", "a skin's prompt")
	count = #prompts
	shop.buyOffer(fay, coming.id)
	equal(#prompts, count, "prompts for another week's bundle")
	equal(lastTold(-6).args[1], "THE WEEK IS OVER: THE BUNDLE HAS A NEW SKIN", "what she's told of it")
	shop.gift(fay, weekly.id, -2)
	equal(lastTold(-6).args[1], "THIS CAN'T BE GIFTED", "the weekly bundle as a gift")
	before, xp = amounts(fayData), VipRules.xp and VipRules.xp(fayData)
	equal(receipt(fay, 911, "f1"), GRANTED, "the weekly bundle's receipt")
	equal(receipt(fay, 911, "f1"), GRANTED, "the weekly bundle's receipt again")
	gained(fayData, before, { 15000, 150000, 30000, 500 }, "the weekly bundle, once")
	equal(fayData.skinItems[weekly.skin], 1, "the weekly bundle's skin in the BAG")
	if xp then
		equal(VipRules.xp(fayData) - xp, 1199, "the weekly bundle's VIP XP")
	end
	-- Bought in its week, paid in the next one: it still gives its own skin.
	equal(receipt(fay, 912, "f2"), GRANTED, "another week's bundle that was paid for")
	equal(fayData.skinItems[coming.skin], 1, "that bundle's own skin")
	before, xp = amounts(fayData), VipRules.xp and VipRules.xp(fayData)
	equal(receipt(fay, 913, "f3"), GRANTED, "a skin's receipt")
	gained(fayData, before, { 0, 0, 0, 0 }, "a skin on its own")
	equal(fayData.skinItems[weekly.skin], 2, "copies after the bundle and the skin")
	if xp then
		equal(VipRules.xp(fayData) - xp, 499, "a skin's VIP XP")
	end
	shop.gift(fay, single.id, -2)
	equal(prompts[#prompts], "-6:914", "a skin's gift's prompt")
	equal(receipt(fay, 914, "f4"), GRANTED, "a skin's gift's receipt")
	equal(bobData.skinItems[single.skin], 1, "the gifted skin in Bob's BAG")
	equal(lastTold(-2).kind, "GiftReceived", "what Bob is told of it")
	during()

	-- 12. Arena Tickets: sold once the arena is open (or to its testers), given once each and as often as they're
	-- bought, on top of the free ones.
	local gus, gusData = newPlayer(-7, "Gus", false)
	local few, most = ArenaConfig.TICKET_PACKS[1], ArenaConfig.TICKET_PACKS[3]
	few.productId, most.productId = 0, 922
	gus.tester = true
	count = #prompts
	shop.buyTickets(gus, few.id)
	equal(lastTold(-7).args[1], "THIS PACK ISN'T ON SALE YET", "a ticket pack without a product")
	equal(receipt(gus, 0, "g0"), LATER, "a receipt for product 0 with ticket packs around")
	few.productId = 921
	gus.tester = nil
	if not ArenaRules.clock(workspace:GetServerTimeNow()).open then
		shop.buyTickets(gus, few.id)
		equal(lastTold(-7).args[1], "THE ARENA OPENS SOON", "tickets before the arena opens")
		gus.tester = true
	end
	-- With the arena open Gus buys as any player does.
	for _, bad in { "Nope", 5, {}, true } do
		shop.buyTickets(gus, bad)
	end
	equal(#prompts, count, "prompts for tickets that can't be bought")
	shop.buyTickets(gus, few.id)
	equal(prompts[#prompts], "-7:921", "the ticket pack's prompt")
	before, xp = amounts(gusData), VipRules.xp and VipRules.xp(gusData)
	equal(receipt(gus, 921, "g1"), GRANTED, "the ticket pack's receipt")
	equal(receipt(gus, 921, "g1"), GRANTED, "the ticket pack's receipt again")
	equal(gusData.arenaTickets, few.tickets, "its tickets, once")
	equal(gusData.arena.tickets, ArenaConfig.TICKETS, "the free ones after it")
	equal(lastTold(-7).kind, "TicketsGot", "what Gus is told")
	equal(lastTold(-7).args[1], few.tickets, "how many he's told")
	equal(receipt(gus, 922, "g2"), GRANTED, "a second pack's receipt")
	equal(gusData.arenaTickets, few.tickets + most.tickets, "both packs' tickets")
	gained(gusData, before, { 0, 0, 0, 0 }, "tickets")
	if xp then
		equal(VipRules.xp(gusData) - xp, few.price + most.price, "the tickets' VIP XP")
	end
	equal(ArenaRules.ticketProduct(0), nil, "what product 0 sells")
	for index = 2, #ArenaConfig.TICKET_PACKS do
		local small, big = ArenaConfig.TICKET_PACKS[index - 1], ArenaConfig.TICKET_PACKS[index]
		check(big.price / big.tickets < small.price / small.tickets, `{big.id} is a better deal than {small.id}`)
	end

	-- 13. Boss tickets: sold to who has a guild once its season is open (or to its testers), given once each and as often
	-- as they're bought, on top of the day's fights.
	local hal, halData = newPlayer(-8, "Hal", false)
	local first, last = GuildConfig.TICKET_PACKS[1], GuildConfig.TICKET_PACKS[3]
	first.productId, last.productId = 0, 932
	hal.tester = true
	count = #prompts
	shop.buyBossTickets(hal, first.id)
	equal(lastTold(-8).args[1], "JOIN A GUILD FIRST", "boss tickets without a guild")
	halData.guild.id = "G"
	shop.buyBossTickets(hal, first.id)
	equal(lastTold(-8).args[1], "THIS PACK ISN'T ON SALE YET", "a boss ticket pack without a product")
	first.productId = 931
	if not GuildRules.clock(workspace:GetServerTimeNow()).open then
		hal.tester = nil
		shop.buyBossTickets(hal, first.id)
		equal(lastTold(-8).args[1], "THE SEASON OPENS SOON", "boss tickets before the season")
		hal.tester = true
	end
	for _, bad in { "Nope", 5, {}, true, few.id } do
		shop.buyBossTickets(hal, bad)
	end
	equal(#prompts, count, "prompts for boss tickets that can't be bought")
	shop.buyBossTickets(hal, first.id)
	equal(prompts[#prompts], "-8:931", "the boss ticket pack's prompt")
	before, xp = amounts(halData), VipRules.xp and VipRules.xp(halData)
	equal(receipt(hal, 931, "h1"), GRANTED, "the boss ticket pack's receipt")
	equal(receipt(hal, 931, "h1"), GRANTED, "the boss ticket pack's receipt again")
	equal(halData.guild.tickets, first.tickets, "its boss tickets, once")
	equal(halData.guild.fights, 0, "the day's fights after it")
	equal(halData.arenaTickets, 0, "Arena Tickets from it")
	equal(lastTold(-8).kind, "BossTicketsGot", "what Hal is told")
	equal(lastTold(-8).args[1], first.tickets, "how many Hal is told")
	-- Paid for and out of the guild meanwhile: they still get them.
	halData.guild.id = ""
	equal(receipt(hal, 932, "h2"), GRANTED, "a second boss pack's receipt, without a guild")
	equal(halData.guild.tickets, first.tickets + last.tickets, "both packs' boss tickets")
	gained(halData, before, { 0, 0, 0, 0 }, "boss tickets")
	if xp then
		equal(VipRules.xp(halData) - xp, first.price + last.price, "the boss tickets' VIP XP")
	end
	-- The real products: no other sale has their ids.
	for index, pack in GuildConfig.TICKET_PACKS do
		pack.productId = realBossTickets[index]
	end
	for index, pack in GuildConfig.TICKET_PACKS do
		if pack.productId ~= 0 then
			local had = halData.guild.tickets
			equal(receipt(hal, pack.productId, `h-real{index}`), GRANTED, `{pack.id}'s real receipt`)
			equal(halData.guild.tickets - had, pack.tickets, `{pack.id}'s real tickets`)
		end
	end

	-- 14. ELITE of the guild pass, with its real product: sold once a season to who has a guild, and paid back in Infinity
	-- Gems if it comes twice.
	local ida, idaData = newPlayer(-9, "Ida", false)
	count = #prompts
	GuildConfig.SEASON_ONE = nil
	shop.buyElite(ida)
	equal(lastTold(-9).args[1], "THE SEASON OPENS SOON", "ELITE before the season")
	GuildConfig.SEASON_ONE = GuildRules.monday(workspace:GetServerTimeNow())
	shop.buyElite(ida)
	equal(lastTold(-9).args[1], "JOIN A GUILD FIRST", "ELITE without a guild")
	idaData.guild.id = "G"
	GuildConfig.ELITE_PRODUCT = 0
	shop.buyElite(ida)
	equal(lastTold(-9).args[1], "ELITE ISN'T ON SALE YET", "ELITE without a product")
	equal(#prompts, count, "prompts for ELITE that can't be bought")
	GuildConfig.ELITE_PRODUCT = realElite
	check(realElite ~= 0, "ELITE has no product")
	shop.buyElite(ida)
	equal(prompts[#prompts], `-9:{realElite}`, "ELITE's prompt")
	before, xp = amounts(idaData), VipRules.xp and VipRules.xp(idaData)
	equal(receipt(ida, realElite, "i1"), GRANTED, "ELITE's receipt")
	equal(receipt(ida, realElite, "i1"), GRANTED, "ELITE's receipt again")
	equal(idaData.guild.elite, true, "ELITE")
	equal(idaData.guild.season, 1, "the season it's for")
	gained(idaData, before, { 0, 0, 0, 0 }, "ELITE")
	equal(lastTold(-9).kind, "EliteGot", "what Ida is told")
	count = #prompts
	shop.buyElite(ida)
	equal(lastTold(-9).args[1], "ELITE IS YOURS ALREADY", "ELITE twice")
	equal(#prompts, count, "prompts for a second ELITE")
	equal(receipt(ida, realElite, "i2"), GRANTED, "a second ELITE's receipt")
	gained(idaData, before, { GuildConfig.ELITE_REFUND, 0, 0, 0 }, "a second ELITE")
	equal(GuildConfig.ELITE_REFUND, GuildConfig.ELITE_PRICE * ShopConfig.GIFT_REFUND_PER_ROBUX, "what comes back")
	if xp then
		equal(VipRules.xp(idaData) - xp, 2 * GuildConfig.ELITE_PRICE, "ELITE's VIP XP")
	end

	-- 15. The HERO PASS: its hero comes with the receipt, once, and a second one is paid back in Infinity Gems.
	local joe, joeData = newPlayer(-10, "Joe", false)
	count = #prompts
	heroPass.product = 0
	shop.buyHeroPass(joe)
	equal(lastTold(-10).args[1], "THE HERO PASS ISN'T ON SALE YET", "the HERO PASS without a product")
	equal(#prompts, count, "prompts for a HERO PASS that can't be bought")
	heroPass.product = realHeroPass
	check(realHeroPass ~= 0, "the HERO PASS has no product")
	shop.buyHeroPass(joe)
	equal(prompts[#prompts], `-10:{realHeroPass}`, "the HERO PASS's prompt")
	before, xp = amounts(joeData), VipRules.xp and VipRules.xp(joeData)
	joeData.heroItems[heroPass.hero] = nil
	equal(receipt(joe, realHeroPass, "j1"), GRANTED, "the HERO PASS's receipt")
	equal(receipt(joe, realHeroPass, "j1"), GRANTED, "the HERO PASS's receipt again")
	equal(joeData.heroPass.owned, true, "the HERO PASS")
	equal(joeData.heroItems[heroPass.hero].earned, 1, "its hero")
	gained(joeData, before, { 0, 0, 0, 0 }, "the HERO PASS")
	equal(lastTold(-10).kind, "HeroPassGot", "what Joe is told")
	equal(lastTold(-10).args[1], heroPass.hero, "who came")
	count = #prompts
	shop.buyHeroPass(joe)
	equal(lastTold(-10).args[1], "THE HERO PASS IS YOURS ALREADY", "the HERO PASS twice")
	equal(#prompts, count, "prompts for a second HERO PASS")
	equal(receipt(joe, realHeroPass, "j2"), GRANTED, "a second HERO PASS's receipt")
	equal(joeData.heroItems[heroPass.hero].earned, 1, "its hero after the second")
	gained(joeData, before, { heroPass.price * ShopConfig.GIFT_REFUND_PER_ROBUX, 0, 0, 0 }, "a second HERO PASS")
	if xp then
		equal(VipRules.xp(joeData) - xp, 2 * heroPass.price, "the HERO PASS's VIP XP")
	end

	-- SKIP TIER: only with the pass and a tier left; each receipt is one tier, and one too many is paid back.
	local sam, samData = newPlayer(-11, "Sam", false)
	local SKIP, whole = 987654322, HeroPassConfig.TIER_POINTS
	count = #prompts
	HeroPassConfig.SKIP_PRODUCT = 0
	shop.buyHeroPassSkip(joe)
	equal(lastTold(-10).args[1], "TIER SKIPS AREN'T ON SALE YET", "SKIP TIER without a product")
	HeroPassConfig.SKIP_PRODUCT = SKIP
	shop.buyHeroPassSkip(sam)
	equal(lastTold(-11).args[1], "GET THE HERO PASS FIRST", "SKIP TIER without the pass")
	equal(#prompts, count, "prompts for a SKIP TIER that can't be bought")
	shop.buyHeroPassSkip(joe)
	equal(prompts[#prompts], `-10:{SKIP}`, "SKIP TIER's prompt")
	before, xp = amounts(joeData), VipRules.xp and VipRules.xp(joeData)
	joeData.heroPass.points = 2 * whole + 100
	equal(receipt(joe, SKIP, "j3"), GRANTED, "SKIP TIER's receipt")
	equal(receipt(joe, SKIP, "j3"), GRANTED, "SKIP TIER's receipt again")
	equal(joeData.heroPass.points, 3 * whole + 100, "one tier for one receipt")
	equal(lastTold(-10).kind, "HeroPassSkipped", "what Joe is told")
	equal(lastTold(-10).args[1], 3, "the tier he's told")
	equal(receipt(joe, SKIP, "j4"), GRANTED, "a second SKIP TIER's receipt")
	equal(joeData.heroPass.points, 4 * whole + 100, "and one more")
	gained(joeData, before, { 0, 0, 0, 0 }, "SKIP TIER")
	joeData.heroPass.points = #heroPass.tiers * whole
	count = #prompts
	shop.buyHeroPassSkip(joe)
	equal(lastTold(-10).args[1], "YOU REACHED EVERY TIER ALREADY", "SKIP TIER at the end")
	equal(#prompts, count, "prompts for a SKIP TIER at the end")
	equal(receipt(joe, SKIP, "j5"), GRANTED, "a receipt with no tier left")
	equal(joeData.heroPass.points, #heroPass.tiers * whole, "the points at the end")
	gained(joeData, before, { HeroPassConfig.SKIP_PRICE, 0, 0, 0 }, "a SKIP TIER with no tier left")
	before = amounts(samData)
	equal(receipt(sam, SKIP, "s1"), GRANTED, "a receipt without the pass")
	equal(samData.heroPass.points, 0, "the points without the pass")
	gained(samData, before, { HeroPassConfig.SKIP_PRICE, 0, 0, 0 }, "a SKIP TIER without the pass")
	if xp then
		equal(VipRules.xp(joeData) - xp, 3 * HeroPassConfig.SKIP_PRICE, "SKIP TIER's VIP XP")
	end
	HeroPassConfig.SKIP_PRODUCT = realSkip

	-- 14. Passes are items (owner, 2026-12-31): a purchase is one sealed copy, USE turns it on.
	local kim, kimData = newPlayer(-20, "Kim", false)
	local lou, louData = newPlayer(-21, "Lou", false)
	shop.restrictedFor[kim], shop.restrictedFor[lou] = false, false
	local gems = ShopConfig.PASSES.DoubleGems
	xp = VipRules.xp(kimData)
	for _, junk in { 5, "Nope", {}, false } do
		count = #prompts
		shop.buyPass(kim, junk)
		equal(#prompts, count, `prompts for {tostring(junk)}`)
		shop.usePass(kim, junk)
		equal(lastTold(-20).kind, "PassUseRefused", `USE on {tostring(junk)}`)
	end
	shop.buyPass(kim, "DoubleGems")
	equal(prompts[#prompts], `-20:{gems.productId}`, "a pass's prompt")
	count = #prompts
	shop.buyPass(kim, "DoubleGems")
	shop.gift(kim, "SkipFight", -21)
	equal(#prompts, count, "prompts while one is open")
	equal(lastTold(-20).args[1], "WAIT FOR YOUR PREVIOUS PURCHASE TO FINISH", "a second one while one is open")
	shop.closed(-20, gems.productId, false)
	shop.buyPass(kim, "DoubleGems")
	equal(#prompts, count + 1, "prompts after a cancel")
	equal(receipt(kim, gems.productId, "k1"), GRANTED, "a pass's receipt")
	equal(kimData.passItems.DoubleGems, 1, "copies in the BAG")
	equal(kimData.passes.DoubleGems, nil, "the pass before USE")
	equal(lastTold(-20).kind, "PassGot", "what Kim is told")
	equal(VipRules.xp(kimData) - xp, gems.price, "a pass's VIP XP")
	equal(kimData.giftTarget.userId, 0, "who it was for, after the receipt")
	equal(receipt(kim, gems.productId, "k1"), GRANTED, "the same receipt again")
	equal(kimData.passItems.DoubleGems, 1, "copies after the same receipt")
	count = #prompts
	shop.buyPass(kim, "DoubleGems")
	equal(#prompts, count, "prompts with a copy in the BAG")
	equal(lastTold(-20).args[1], "IT'S IN YOUR BAG: USE IT THERE", "buying with a copy in the BAG")
	shop.gift(lou, "DoubleGems", -20)
	equal(#prompts, count, "a gift prompt for someone with a copy")

	-- An upgrade needs the pass on, and is never an item.
	local upgrade = ShopConfig.UPGRADES.DoubleGems
	shop.usePass(kim, "DoubleGems")
	equal(lastTold(-20).kind, "PassUsed", "what USE says")
	equal(kimData.passes.DoubleGems, "Gift", "the pass after USE")
	equal(kimData.passItems.DoubleGems, nil, "copies after USE")
	equal(VipRules.xp(kimData) - xp, gems.price, "VIP XP after USE")
	shop.usePass(kim, "DoubleGems")
	equal(lastTold(-20).kind, "PassUseRefused", "USE without a copy")
	equal(receipt(kim, upgrade.productId, "k2"), GRANTED, "an upgrade's receipt")
	equal(kimData.passUpgrades.DoubleGems, 1, "the upgrade")
	equal(next(kimData.passItems), nil, "items after an upgrade")
	shop.buyPass(kim, "DoubleGems")
	equal(lastTold(-20).args[1], "YOU HAVE THIS PASS ALREADY", "buying a pass that's on")
	kimData.passItems.DoubleGems = 1
	shop.usePass(kim, "DoubleGems")
	equal(kimData.passItems.DoubleGems, 1, "a copy of a pass that's on")

	-- AUTO SELL is free for everyone since 2027-01-01: its two passes can't be bought or gifted any more, but a receipt
	-- that was still on its way is kept.
	count = #prompts
	for _, passId in { "AutoSell", "MultiSell" } do
		shop.buyPass(kim, passId)
		equal(lastTold(-20).args[1], ShopConfig.PASSES[passId].blurb, `buying {passId}`)
		shop.gift(kim, passId, -21)
		equal(lastTold(-20).args[1], ShopConfig.PASSES[passId].blurb, `gifting {passId}`)
	end
	equal(#prompts, count, "prompts for the free passes")
	equal(receipt(kim, ShopConfig.PASSES.AutoSell.productId, "k5"), GRANTED, "a late AUTO SELL receipt")

	-- A gift is a copy too, and never the giver's.
	shop.gift(kim, "SkipFight", -21)
	equal(prompts[#prompts], `-20:{ShopConfig.PASSES.SkipFight.productId}`, "a pass's gift prompt")
	equal(receipt(kim, ShopConfig.PASSES.SkipFight.productId, "k3"), GRANTED, "a gift's receipt")
	equal(louData.passItems.SkipFight, 1, "the gift in Lou's BAG")
	equal(kimData.passItems.SkipFight, nil, "the gift in Kim's BAG")
	equal(lastTold(-21).kind, "GiftReceived", "what Lou is told")
	-- The store is down: the receipt waits, with nothing given to anyone.
	shop.gift(kim, "AutoEquip", -21)
	storeWorks = false
	equal(receipt(kim, ShopConfig.PASSES.AutoEquip.productId, "k4"), LATER, "a gift the store can't take")
	storeWorks = true
	equal(kimData.passItems.AutoEquip, nil, "that gift in Kim's BAG")
	equal(receipt(kim, ShopConfig.PASSES.AutoEquip.productId, "k4"), GRANTED, "that gift's receipt again")
	equal(louData.passItems.AutoEquip, 1, "that gift in Lou's BAG")

	-- A paid random item stays shut where they're restricted, also from a traded copy.
	louData.passItems.DoubleLuck = 1
	shop.restrictedFor[lou] = true
	shop.usePass(lou, "DoubleLuck")
	equal(lastTold(-21).args[1], "NOT AVAILABLE IN YOUR REGION", "recruit luck where it's restricted")
	equal(louData.passItems.DoubleLuck, 1, "its copy after that")
	shop.restrictedFor[lou] = false
	-- Nor is a copy of the real save used up while admin mode's is on.
	lou.adminSave = Progress.template()
	shop.usePass(lou, "DoubleLuck")
	equal(louData.passes.DoubleLuck, nil, "USE in admin mode")
	lou.adminSave = nil
	shop.usePass(lou, "DoubleLuck")
	equal(louData.passes.DoubleLuck, "Gift", "recruit luck elsewhere")

	-- The gamepass on Roblox itself: on at once and no item; a copy used before comes back, but not for a trial.
	local skip, luck = ShopConfig.PASSES.SkipReveal, ShopConfig.PASSES.DoubleLuck
	shop.gamePassBought(lou, skip.gamePassId, false)
	equal(louData.passes.SkipReveal, nil, "a gamepass that was cancelled")
	shop.gamePassBought(lou, skip.gamePassId, true)
	equal(louData.passes.SkipReveal, "Bought", "a gamepass from Roblox")
	equal(louData.passItems.SkipReveal, nil, "its copies")
	robloxPasses[`-21:{luck.gamePassId}`] = "Trial"
	shop.gamePassBought(lou, luck.gamePassId, true)
	equal(louData.passes.DoubleLuck, "Gift", "after a trial")
	equal(louData.passItems.DoubleLuck, nil, "copies after a trial")
	robloxPasses[`-21:{luck.gamePassId}`] = "Owned"
	shop.gamePassBought(lou, luck.gamePassId, true)
	equal(louData.passes.DoubleLuck, "Bought", "after the gamepass")
	equal(louData.passItems.DoubleLuck, 1, "the copy that comes back")
	shop.gamePassBought(lou, luck.gamePassId, true)
	equal(louData.passItems.DoubleLuck, 1, "copies after the same news again")

	-- The New Year event (docs/NEW_YEAR_EVENT.md): fireworks, which are a paid random item, and its skins.
	local clock = workspace:GetServerTimeNow()
	newYear.startsAt, newYear.endsAt = clock - 60, clock + 3600
	local mia, miaData = newPlayer(-30, "Mia", true)
	local _, noaData = newPlayer(-31, "Noa", false)
	local asked = #prompts
	rockets.productId = 0
	shop.restrictedFor[mia] = false
	shop.buyFireworks(mia, rockets.id)
	equal(lastTold(-30).args[1], "THIS PACK ISN'T ON SALE YET", "fireworks without a product")
	rockets.productId = 990
	shop.restrictedFor[mia] = true
	shop.buyFireworks(mia, rockets.id)
	equal(lastTold(-30).args[1], "NOT AVAILABLE IN YOUR REGION", "fireworks where they're restricted")
	shop.restrictedFor[mia] = nil
	shop.buyFireworks(mia, rockets.id)
	equal(lastTold(-30).args[1], "NOT AVAILABLE IN YOUR REGION", "fireworks before Roblox has said")
	shop.restrictedFor[mia] = false
	shop.buyFireworks(mia, "Nope")
	equal(#prompts, asked, "prompts for fireworks that can't be sold")
	shop.buyFireworks(mia, rockets.id)
	equal(prompts[#prompts], "-30:990", "the fireworks' prompt")
	equal(receipt(mia, 990, "m1"), GRANTED, "the fireworks' receipt")
	equal(receipt(mia, 990, "m1"), GRANTED, "the same one again")
	equal(miaData.newYear.bought, rockets.fireworks, "the fireworks, once")
	equal(lastTold(-30).kind, "FireworksGot", "what Mia is told")
	equal(lastTold(-30).args[1], rockets.fireworks, "how many she's told")
	local party = EventOffers.inTab(EventOffers.NEW_YEAR_TAB)[1]
	shop.buyOffer(mia, party.id)
	equal(prompts[#prompts], `-30:{party.productId}`, "a New Year skin's prompt")
	equal(receipt(mia, party.productId, "m2"), GRANTED, "its receipt")
	equal(miaData.skinItems[party.skin], 1, "its copy in the BAG")
	shop.gift(mia, party.id, -31)
	equal(prompts[#prompts], `-30:{party.giftProductId}`, "its gift's prompt")
	equal(receipt(mia, party.giftProductId, "m3"), GRANTED, "its gift's receipt")
	equal(noaData.skinItems[party.skin], 1, "the gift in Noa's BAG")
	equal(miaData.skinItems[party.skin], 1, "copies in Mia's BAG after the gift")
	-- The LIMITED HERO's bundle: him and his skin, both sealed, and what comes on top, in one receipt.
	local set = EventOffers.inTab(EventOffers.LIMITED_HERO_TAB)[1]
	local before, skins = amounts(miaData), miaData.skinItems[set.skin] or 0
	shop.buyOffer(mia, set.id)
	equal(prompts[#prompts], `-30:{set.productId}`, "the LIMITED HERO bundle's prompt")
	equal(receipt(mia, set.productId, "m6"), GRANTED, "its receipt")
	equal(receipt(mia, set.productId, "m6"), GRANTED, "the same one again")
	equal(miaData.heroItems[set.hero].earned, 1, "his copies in the BAG, once")
	equal(miaData.skinItems[set.skin], skins + 1, "his skin's copies in the BAG, once")
	gained(miaData, before, { 0, set.gems, set.ore, set.emblemTokens }, "what comes on top")
	equal(lastTold(-30).kind, "OfferGot", "what Mia is told about the bundle")
	equal(lastTold(-30).args[1], set.id, "which one")
	asked = #prompts
	shop.gift(mia, set.id, -31)
	equal(#prompts, asked, "prompts for the bundle as a gift")
	-- Paid for in time, but the receipt comes once it's over: the skin all the same, Infinity Gems for fireworks.
	newYear.startsAt, newYear.endsAt = clock - 3600, clock - 60
	shop.buyOffer(mia, party.id)
	equal(lastTold(-30).args[1], "THE EVENT IS OVER", "a New Year skin after the event")
	equal(receipt(mia, party.productId, "m4"), GRANTED, "its late receipt")
	equal(miaData.skinItems[party.skin], 3, "copies after the late receipt, with the bundle's")
	local late = amounts(miaData)
	equal(receipt(mia, 990, "m5"), GRANTED, "the fireworks' late receipt")
	gained(miaData, late, { rockets.price * NewYearConfig.LATE_INFINITY_GEMS, 0, 0, 0 }, "fireworks after the event")
end)
rockets.productId = realRockets
newYear.startsAt, newYear.endsAt = newYearFrom, newYearTo
heroPass.product = realHeroPass
HeroPassConfig.SKIP_PRODUCT = realSkip
GuildConfig.ELITE_PRODUCT, GuildConfig.SEASON_ONE = realElite, realSeason
for index, pack in GuildConfig.TICKET_PACKS do
	pack.productId = realBossTickets[index]
end
for index, pack in ArenaConfig.TICKET_PACKS do
	pack.productId = realTickets[index]
end
weekly.productId, coming.productId, single.productId, single.giftProductId = table.unpack(realWeekly)
pouch.productId = realPouch
skin.productId, skin.giftProductId, bundle.productId, him.productId = table.unpack(realIds)
window.startsAt, window.endsAt = startsAt, endsAt
if not ran then
	return `FAILED: {failure}`
end
if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks`
