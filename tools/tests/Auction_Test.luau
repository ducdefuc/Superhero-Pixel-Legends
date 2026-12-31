-- Run in Studio's UnitTest runner. Two servers share one isolated backend.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local R = require(F.Auction.AuctionRules)
	local Store = require(S.Auction.AuctionStore)
	local Mirror = require(S.Auction.AuctionMirror)
	local P = require(S.Auction.AuctionProgress)
	local Progress = require(S.PlayerData.Progress)
	local Tradeable = require(F.Auction.Tradeable)
	local Passes = require(F.Shop.Passes)
	local C = require(F.Auction.AuctionConfig)
	local LASTS = C.DURATION
	-- A while after an auction listed at the start is over.
	local LATER = LASTS + 100
	local eq = t.expect.equal
	local function save()
		local data = Progress.template()
		data.eggs = 20
		data.gems = 1000
		data.level = 30
		return data
	end
	local egg = { id = "Egg", kind = "Eggs", key = "Egg", count = 4 }
	local function pair()
		local h = { at = 1, db = Store.standIn(), messages = {} }
		local function now()
			return h.at
		end
		local function send(user, msg)
			table.insert(h.messages, { user, msg })
		end
		h.a = Store.new(h.db, now, send)
		h.b = Store.new(h.db, now, send)
		h.m = Mirror.new(h.db, now)
		return h
	end
	t.test("prices, clock, cap and rounding", function()
		for _, n in { 0, -1, 0.1, 1e9 + 1, math.huge, 0 / 0, "5" } do
			t.expect.falsy(R.amount(n))
		end
		t.expect.truthy(R.amount(1e9))
		eq(R.cap(2), 210)
		eq(R.cap(600), 3000)
		eq(R.net(19), 19)
		eq(R.net(20), 19)
		eq(R.net(1), 1)
		local lot = R.lot("1", 1, egg, 1, LASTS, 1)
		eq(R.minimum(lot, true), 1)
		eq(R.canBid(lot, 1, 1, 1, 1), "THIS IS YOUR LISTING")
		eq(lot.ends, 1 + LASTS)
		local b = R.bid(lot, 2, 101, "t", LASTS - 1)
		eq(b.ends, LASTS + 29)
		eq(R.minimum(b), 107)
		eq(R.minimum(b, true), 112)
		eq(R.canBid(b, 2, 112, 2, LASTS), "YOU'RE ON TOP")
		eq(R.canBid(b, 3, 111, 2, LASTS + 29), "AUCTION ENDED")
		eq(R.bid(b, 3, 111, "u", LASTS + 18).ends, LASTS + 48)
	end)
	t.test("competing bids, immediate refund, one settlement, duplicate messages", function()
		local h = pair()
		local seller, x, y = save(), save(), save()
		local lot = P.reserve(seller, 1, "1", "Egg", 4, 100, LASTS, false, h.at)
		eq(seller.eggs, 16)
		t.expect.truthy(h.a.list(lot))
		P.published(seller, "1", true, h.at)
		eq(P.hold(x, lot, 100, "x"), nil)
		eq(P.hold(y, lot, 200, "y"), nil)
		local r, e = h.a.bid("1", 2, 100, 1, "x")
		eq(e, nil)
		P.placed(x, "1", "x", true, h.at)
		local _, reject = h.b.bid("1", 3, 200, 1, "y")
		t.expect.truthy(reject)
		P.placed(y, "1", "y", false, h.at)
		eq(y.gems, 1000)
		eq(h.a.check("1", nil, 1).state, "Live")
		eq(P.hold(y, r, 200, "retry"), nil)
		local _, err = h.b.bid("1", 3, 200, r.version, "retry")
		eq(err, nil)
		eq(#h.messages, 1)
		local msg = h.messages[1][2]
		for _ = 1, 2 do
			P.refund(x, msg.refund, msg.token, h.at)
		end
		eq(x.gems, 1000)
		h.at = LATER
		h.a.sweep()
		h.b.sweep()
		eq(#h.messages, 3)
		local final = h.b.check("1")
		for _ = 1, 2 do
			P.deliver(seller, 1, final)
			P.deliver(y, 3, final)
		end
		eq(#seller.auction.mail, 1)
		eq(#y.auction.mail, 1)
		eq(R.used(seller.auction), 0)
		for _ = 1, 2 do
			P.claim(seller, "All", h.at)
			P.claim(y, "All", h.at)
		end
		eq(seller.gems, 1190)
		eq(y.gems, 800)
		eq(y.eggs, 24)
		eq(P.deliver(y, 3, final), nil)
	end)
	t.test("delayed writes cannot resurrect returned goods or spend refunded gems", function()
		local h = pair()
		local d = save()
		local lot = P.reserve(d, 1, "one", "Egg", 4, 1, LASTS, false, h.at)
		eq(h.a.check("one").state, "Aborted")
		P.published(d, "one", false, 2)
		eq(d.eggs, 20)
		t.expect.falsy(h.b.list(lot))
		local nextLot = R.lot("two", 2, egg, 1, LASTS, 1)
		h.b.list(nextLot)
		P.hold(d, nextLot, 500, "u")
		h.a.check("two", d.auction.holds.two)
		P.placed(d, "two", "u", false, 2)
		local _, err = h.b.bid("two", 1, 500, 1, "u")
		t.expect.truthy(err)
		eq(d.gems, 1000)
	end)
	t.test("expired index, offline result and late refund do not spend a new hold", function()
		local h = pair()
		local d = save()
		local lot = R.lot("one", 2, egg, 100, LASTS, 1)
		h.a.list(lot)
		P.hold(d, lot, 100, "new")
		h.a.bid("one", 1, 100, 1, "new")
		eq(P.refund(d, "one", "old", 2), nil)
		h.db.index = {}
		h.at = 100000
		h.b.sweep()
		eq(#h.messages, 2)
		eq(h.db.lots.one.state, "SOLD")
		local result = h.b.check("one")
		eq(result.at, LASTS + 1)
		P.deliver(d, 1, result)
		eq(d.auction.mail[1].kind, "WON")
		eq(d.gems, 900)
	end)
	t.test("unsold relist, slot check, failure, cancel and claim", function()
		local h = pair()
		local d = save()
		local lot = P.reserve(d, 1, "1", "Egg", 3, 43, LASTS, false, 1)
		h.a.list(lot)
		P.published(d, "1", true, 1)
		local _, reason = P.reserve(d, 1, "2", "Egg", 1, 1, LASTS, false, 1)
		eq(reason, "ALL SLOTS IN USE")
		h.at = LATER
		P.deliver(d, 1, h.b.check("1"))
		local relist = P.reserve(d, 1, "2", "1", nil, nil, nil, true, LATER)
		eq(relist.start, 43)
		eq(relist.item.count, 3)
		P.published(d, "2", false, LATER)
		eq(#d.auction.mail, 1)
		local again = P.reserve(d, 1, "3", "1", nil, nil, nil, true, LATER)
		h.b.list(again)
		P.deliver(d, 1, h.b.check("3", nil, 1))
		eq(d.auction.mail[1].kind, "CANCELLED")
		eq(P.reserve(d, 1, "4", "3", nil, nil, nil, true, LATER), nil)
		P.claim(d, "All", LATER)
		eq(d.eggs, 20)
	end)
	t.test("the seller picks 15 or 30 minutes, 1, 6 or 12 hours, and RELIST keeps it", function()
		local words = {}
		for _, seconds in C.DURATIONS do
			t.expect.truthy(R.canLast(seconds))
			table.insert(words, R.lasts(seconds))
		end
		eq(table.concat(words, "/"), "15 MIN/30 MIN/1 HOUR/6 HOURS/12 HOURS")
		t.expect.truthy(R.canLast(C.DURATION))
		t.expect.truthy(C.INDEX_TTL > C.DURATIONS[#C.DURATIONS])
		for index, seconds in C.DURATIONS do
			local h = pair()
			local d = save()
			local lot = P.reserve(d, 1, "1", "Egg", 3, 43, seconds, false, h.at)
			-- The save took a while: the clock starts when it goes live.
			h.at = 11
			t.expect.truthy(h.a.list(lot))
			P.published(d, "1", true, h.at)
			eq(h.db.lots["1"].ends, 11 + seconds)
			h.at = 11 + seconds - 1
			h.a.sweep()
			eq(h.db.lots["1"].state, "Live")
			h.at = 11 + seconds
			h.a.sweep()
			eq(h.db.lots["1"].state, "UNSOLD")
			P.deliver(d, 1, h.b.check("1"))
			eq(d.auction.mail[1].lasts, seconds)
			-- Whatever time the client sends with RELIST, it's the last one.
			local again = P.reserve(d, 1, "2", "1", nil, nil, C.DURATIONS[index % #C.DURATIONS + 1], true, h.at)
			eq(again.ends - again.at, seconds)
		end
		-- Mail from before there was a choice runs as long as it did.
		local d = save()
		d.auction.mail = { { id = "old", kind = "UNSOLD", item = egg, at = 1, start = 5, bid = 0 } }
		local old = P.reserve(d, 1, "3", "old", nil, nil, nil, true, 1)
		eq(old.ends - old.at, 43200)
	end)
	t.test("any other time is refused and nothing leaves the bag", function()
		local d = save()
		for _, bad in { 0, -900, 1, 899, 900.5, 7200, 86400, math.huge, 0 / 0, "900", {}, true } do
			local lot, reason = P.reserve(d, 1, "1", "Egg", 3, 43, bad, false, 1)
			eq(lot, nil)
			eq(reason, "PICK HOW LONG IT RUNS")
		end
		eq(P.reserve(d, 1, "1", "Egg", 3, 43, nil, false, 1), nil)
		eq(d.eggs, 20)
		eq(R.used(d.auction), 0)
		eq(d.auction.pending, nil)
	end)
	t.test("a late bid pushes back a short auction, and one listed before keeps its end", function()
		local h = pair()
		h.a.list(R.lot("1", 1, egg, 1, 900, 1))
		h.at = 895
		h.a.bid("1", 2, 100, 1, "x")
		eq(h.db.lots["1"].ends, 925)
		h.at = 901
		h.a.sweep()
		eq(h.db.lots["1"].state, "Live")
		h.at = 925
		h.b.sweep()
		eq(h.db.lots["1"].state, "SOLD")
		-- A stored auction carries its own end, whatever the settings are now.
		h.db.lots.old = R.lot("old", 1, egg, 1, 43200, 1)
		h.db.schedule("old", 43201)
		h.at = 43200
		h.a.sweep()
		eq(h.db.lots.old.state, "Live")
		h.at = 43201
		h.a.sweep()
		eq(h.db.lots.old.state, "UNSOLD")
	end)
	t.test("eligible gear, equipped pet, hero copies and loot bags", function()
		local d = save()
		local gear, heroes = {}, {}
		for id, g in require(F.Gear.GearDefinitions) do
			gear[g.rarity] = id
		end
		for id, hero in require(F.Heroes.HeroDefinitions) do
			heroes[hero.rarity] = id
		end
		d.gear = {
			{ id = 1, gearId = gear.Legendary, hero = "H", quality = 0.7, level = 3 },
			{ id = 2, gearId = gear.Rare, hero = "", quality = 0.8, level = 1 },
			{ id = 3, gearId = gear.Mythic, hero = "", quality = 0.9, level = 9 },
		}
		d.reforgeId = 3
		local petId = next(require(F.Pets.PetDefinitions))
		d.pets = {
			{ id = 1, petId = petId, stars = 3, quality = 0.91 },
			{ id = 2, petId = petId, stars = 2, quality = 0.5 },
		}
		d.equippedPet = 1
		d.heroItems[heroes.Secret] = { earned = 2 }
		for id in require(F.WorldBoss.WorldBossDefinitions).byBag do
			d.worldBoss.bags[id] = 1
		end
		local items = {}
		for _, item in Tradeable.list(d, true) do
			items[item.key] = item
		end
		eq(items.G1.equipped, "H")
		eq(items.G2, nil)
		eq(items.G3, nil)
		eq(items["H" .. heroes.Secret].count, 1)
		eq(items["H" .. heroes.Divine], nil)
		for id in d.worldBoss.bags do
			eq(items["L" .. id].count, 1)
		end
		-- The equipped pet can't be listed, whatever the client says; another pet can.
		eq(items.P1, nil)
		eq(P.reserve(d, 1, "a", "P1", 1, 1, LASTS, false, 1), nil)
		eq(P.reserve(d, 1, "a", "P1", 1, 1, LASTS, false, 1, "PET"), nil)
		eq(#d.pets, 2)
		local pet = P.reserve(d, 1, "a", "P2", 1, 1, LASTS, false, 1)
		eq(d.equippedPet, 1)
		eq(pet.item.rank, 2)
		eq(#d.pets, 1)
		P.published(d, "a", false, 2)
		eq(#d.pets, 2)
		eq(d.equippedPet, 1)
	end)
	t.test("one hero copy per auction, stacks remain available in direct trades", function()
		local d = save()
		local id
		for key, h in require(F.Heroes.HeroDefinitions) do
			if h.rarity == "Secret" then
				id = key
				break
			end
		end
		local key = "H" .. id
		d.heroItems[id] = { earned = 3 }
		local stack
		for _, item in Tradeable.list(d, false) do
			if item.key == key then
				stack = item.count
			end
		end
		eq(stack, 3)
		eq(P.reserve(d, 1, "bulk", key, 2, 10, LASTS, false, 1), nil)
		eq(d.heroItems[id].earned, 3)
		local lot = P.reserve(d, 1, "single", key, 1, 10, LASTS, false, 1)
		eq(lot.item.count, 1)
		eq(d.heroItems[id].earned, 2)
	end)
	t.test("a sealed skin is listed one at a time with the heroes, and comes back or goes to the winner", function()
		local d, winner = save(), save()
		local skin = "EmperorGod"
		local key = "S" .. skin
		d.skins[skin] = true
		eq(P.reserve(d, 1, "used", key, 1, 10, LASTS, false, 1), nil)
		d.skinItems[skin] = 2
		local listed
		for _, item in Tradeable.list(d, true) do
			if item.key == key then
				listed = item
			end
		end
		eq(listed.count, 1)
		eq(Tradeable.filter(listed), "HEROES")
		local name, rarity, kind = Tradeable.describe(listed)
		eq(`{name}/{rarity}/{kind}`, "Emperor God Skin/Divine/SKIN")
		eq(P.reserve(d, 1, "bulk", key, 2, 10, LASTS, false, 1), nil)
		local lot = P.reserve(d, 1, "single", key, 1, 10, LASTS, false, 1)
		eq(lot.item.kind, "Skins")
		eq(d.skinItems[skin], 1)
		P.published(d, "single", false, 2)
		eq(d.skinItems[skin], 2)
		winner.auction.mail = { { id = "1", kind = "WON", item = lot.item, bid = 10 } }
		P.claim(winner, "All", 2)
		eq(winner.skinItems[skin], 1)
		eq(winner.skins[skin], nil)
		eq(winner.heroItems[skin], nil)
	end)
	t.test("a sealed gamepass is listed one at a time, and comes back or goes to the winner", function()
		local d, winner = save(), save()
		d.passes.VIP = "Bought"
		eq(P.reserve(d, 1, "on", "PassVIP", 1, 10, LASTS, false, 1), nil)
		d.passItems.VIP = 2
		local listed
		for _, item in Tradeable.list(d, true) do
			if item.key == "PassVIP" then
				listed = item
			end
		end
		eq(listed.count, 1)
		eq(Tradeable.filter(listed), "ITEMS")
		eq(table.concat({ Tradeable.describe(listed) }, "/"), "VIP/Legendary/GAMEPASS")
		eq(P.reserve(d, 1, "bulk", "PassVIP", 2, 10, LASTS, false, 1), nil)
		local lot = P.reserve(d, 1, "single", "PassVIP", 1, 10, LASTS, false, 1)
		eq(lot.item.kind, "Passes")
		eq(d.passItems.VIP, 1)
		P.published(d, "single", false, 2)
		eq(d.passItems.VIP, 2)
		winner.auction.mail = { { id = "1", kind = "WON", item = lot.item, bid = 10 } }
		P.claim(winner, "All", 2)
		eq(winner.passItems.VIP, 1)
		eq(winner.passes.VIP, nil)
		eq(winner.heroItems.VIP, nil)
	end)
	t.test("claim all leaves gear that does not fit, preserved quality and level", function()
		local d = save()
		local item = { kind = "Gear", id = next(require(F.Gear.GearDefinitions)), rank = 6, quality = 0.99, count = 1 }
		d.gear = table.create(Passes.gearBag(d), {})
		d.auction.mail =
			{ { id = "1", kind = "WON", item = item, bid = 1 }, { id = "2", kind = "SOLD", item = egg, bid = 20 } }
		local n, full = P.claim(d, "All", 2)
		eq(n, 1)
		eq(full, true)
		eq(d.gems, 1019)
		table.remove(d.gear)
		eq(P.claim(d, "1", 2), 1)
		eq(d.gear[#d.gear].quality, 0.99)
		eq(d.gear[#d.gear].level, 6)
	end)
	t.test("search, paging, current bids, feed gaps, cap", function()
		local h = pair()
		for i = 1, 21 do
			h.a.list(R.lot(tostring(i), 1, egg, i, LASTS, 1))
		end
		h.m.sync()
		local rows, page, pages = h.m.page(2, {}, "AUCTIONS", "ITEMS", "eG", 2)
		eq(#rows, 1)
		eq(page, 2)
		eq(pages, 2)
		h.b.bid("1", 2, 100, 1, "x")
		h.db.feed[h.db.sequence] = nil
		h.m.sync()
		local bids = h.m.page(2, { ["1"] = 100 }, "CURRENT BIDS", "ALL", "", 1)
		eq(#bids, 1)
		eq(bids[1].bid, 100)
		eq(bids[1].token, nil)
		for i = 22, 205 do
			h.db.index[tostring(i)] = {}
		end
		t.expect.falsy(h.a.list(R.lot("206", 1, egg, 1, LASTS, 1)))
	end)
end
