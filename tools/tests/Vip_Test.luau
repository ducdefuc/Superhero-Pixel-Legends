-- The VIP levels (docs/MONETIZATION.md, "VIP levels"). Run in Studio's UnitTest runner or on a playtest
-- server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local AuctionRules = require(F.Auction.AuctionRules)
	local Passes = require(F.Shop.Passes)
	local Progress = require(server.PlayerData.Progress)
	local ShopConfig = require(F.Shop.ShopConfig)
	local VipConfig = require(F.Shop.VipConfig)
	local VipRules = require(F.Shop.VipRules)
	local LeaderboardRules = require(F.Leaderboard.LeaderboardRules)
	local LEVELS = VipConfig.LEVELS

	-- A loaded save that spent `robux` on products, with the VIP pass as `vip` ("Gift", "Bought" or nil).
	local function save(robux, vip)
		local d = Progress.template()
		Progress.normalize(d)
		d.vip.xp = robux or 0
		d.passes.VIP = vip
		VipRules.syncPasses(d)
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end

	t.test("the levels only go up", function()
		same("levels", #LEVELS, 15)
		same("VIP 1 comes with the pass", LEVELS[1].xp, 0)
		same("VIP 15", LEVELS[15].xp, 50000)
		for n = 2, #LEVELS do
			local a, b = LEVELS[n - 1], LEVELS[n]
			t.expect.truthy(b.xp > a.xp and b.gems > a.gems)
			for _, key in { "heroXp", "playerXp", "gemsBoost", "ore", "dailyGems", "dailyInfinity" } do
				if b[key] <= a[key] then
					error(`VIP {n}'s {key} isn't above VIP {n - 1}'s`)
				end
			end
			t.expect.truthy(b.gearBag >= a.gearBag and b.petBag >= a.petBag and b.auctionSlots >= a.auctionSlots)
		end
	end)

	t.test("the one-time Infinity Gems stay small next to the shop's packs", function()
		local rate = 0
		for _, pack in ShopConfig.PACKS do
			rate = math.max(rate, pack.gems / pack.price)
		end
		local total = 0
		for n, info in LEVELS do
			-- VIP 1 comes with the pass, so its Robux are the pass's price.
			local robux = if n == 1 then ShopConfig.PASSES.VIP.price else info.xp - LEVELS[n - 1].xp
			local most = robux * rate * VipConfig.GEMS_BACK
			if info.gems > most then
				error(`VIP {n} gives {info.gems}, over the {math.floor(most)} its Robux allow`)
			end
			total += info.gems
		end
		same("in all", total, 35450)
	end)

	t.test("XP is saved up without the pass and opens every level with it", function()
		local d = save(9500)
		same("level without the pass", VipRules.level(d), 0)
		same("nothing to claim", VipRules.claimable(d), nil)
		same("claim refused", VipRules.claim(d, 1), 0)
		same("no boost", Passes.gemTimes(d), 1)
		d.passes.VIP = "Gift"
		VipRules.syncPasses(d)
		same("a gifted pass gives no XP", VipRules.xp(d), 9500)
		same("level with it", VipRules.level(d), 9)
	end)

	t.test("levels turn exactly at their XP", function()
		for n, info in LEVELS do
			same(`at {info.xp}`, VipRules.level(save(info.xp, "Gift")), n)
			if n > 1 then
				same(`at {info.xp - 1}`, VipRules.level(save(info.xp - 1, "Gift")), n - 1)
			end
		end
		same("far past the top", VipRules.level(save(1e9, "Gift")), 15)
	end)

	t.test("each reward pays once, and only once reached", function()
		local d = save(800, "Gift")
		same("first waiting", VipRules.claimable(d), 1)
		for _, bad in { 0, -1, 4, 15, 16, 1.5, 0 / 0 } do
			same(`claiming {bad}`, VipRules.claim(d, bad), 0)
		end
		local total = 0
		for n = 1, 3 do
			total += VipRules.claim(d, n)
			same(`VIP {n} again`, VipRules.claim(d, n), 0)
		end
		same("paid", total, LEVELS[1].gems + LEVELS[2].gems + LEVELS[3].gems)
		same("in the save", d.infinityGems, total)
		same("nothing left", VipRules.claimable(d), nil)
	end)

	t.test("passes bought count once at their price, and a refund takes it back", function()
		local d = save(0, "Bought")
		same("VIP pass", VipRules.xp(d), ShopConfig.PASSES.VIP.price)
		d.passes.DoubleGems = "Bought"
		d.passes.SkipFight = "Gift"
		VipRules.syncPasses(d)
		VipRules.syncPasses(d)
		local both = ShopConfig.PASSES.VIP.price + ShopConfig.PASSES.DoubleGems.price
		same("with 2x Gems", VipRules.xp(d), both)
		Progress.normalize(d)
		same("after a rejoin", VipRules.xp(d), both)
		d.passes.DoubleGems = nil
		VipRules.syncPasses(d)
		same("after a refund", VipRules.xp(d), ShopConfig.PASSES.VIP.price)
	end)

	t.test("purchases from before the levels are counted once", function()
		local d = Progress.template()
		local function add(kind, id)
			table.insert(d.shopLog, { time = 1, kind = kind, id = id, gems = 0, userId = 0 })
		end
		add("Pack", "Handful")
		add("Pack", "Handful")
		add("Gift", "TripleSpeed")
		add("GiftIn", "VIP")
		add("Pass", "VIP")
		add("AuctionSlot", "AuctionSlot")
		add("Revive", "x")
		-- Vault's purchase has dropped out of the log, but the save knows it was bought.
		d.packsBought = { "Handful", "Vault" }
		d.auction.slots = 2
		d.passes = { VIP = "Bought", DoubleGems = "Bought" }
		Progress.normalize(d)
		local want = 99 * 2 + 49 + 699 + 50 * 2 + 199 + 249
		same("counted", VipRules.xp(d), want)
		Progress.normalize(d)
		same("not twice", VipRules.xp(d), want)
	end)

	t.test("a broken save part is repaired", function()
		for _, bad in { "x", 5, {}, { xp = -5, claimed = { 1, 1, 99, "a" }, passXp = { Nope = 10, VIP = "z" } } } do
			local d = Progress.template()
			d.vip = bad
			Progress.normalize(d)
			same("xp", VipRules.xp(d), 0)
			t.expect.truthy(#d.vip.claimed <= 1 and d.vip.passXp.Nope == nil)
		end
		same("no save", VipRules.level(nil), 0)
		same("a view without a VIP part", VipRules.xp({ passes = { VIP = "Bought" } }), 0)
	end)

	t.test("a VIP picks any border and crown up to their level", function()
		local d = save(VipConfig.LEVELS[6].xp, "Gift")
		same("level", VipRules.level(d), 6)
		same("starts with their own border", VipRules.look(d, "border"), 6)
		same("and crown", VipRules.look(d, "crown"), 6)
		same("picks", VipRules.setLook(d, "border", 2), true)
		same("border", VipRules.look(d, "border"), 2)
		same("the crown stays", VipRules.look(d, "crown"), 6)
		same("picks a crown", VipRules.setLook(d, "crown", 4), true)
		same("crown", VipRules.look(d, "crown"), 4)
		same("the level stays", VipRules.level(d), 6)
		for _, bad in { 7, 15, 16, -1, 2.5, 0 / 0, math.huge, "3", {}, true } do
			same(`refuses {bad}`, VipRules.setLook(d, "border", bad), false)
		end
		same("refuses nothing", VipRules.setLook(d, "border", nil), false)
		same("still the same", VipRules.look(d, "border"), 2)
		d.vip.xp = VipConfig.LEVELS[9].xp
		same("a lower pick stays after a level up", VipRules.look(d, "border"), 2)
		same("their own level's", VipRules.setLook(d, "border", 9), true)
		d.vip.xp = VipConfig.LEVELS[10].xp
		same("follows a level up", VipRules.look(d, "border"), 10)
	end)

	t.test("a picked look needs the pass and the level, and is saved", function()
		local d = save(VipConfig.LEVELS[6].xp, nil)
		same("no pass", VipRules.setLook(d, "border", 1), false)
		same("no pass, own level", VipRules.setLook(d, "border", 0), false)
		same("shows none", VipRules.look(d, "border"), 0)
		d.passes.VIP = "Gift"
		VipRules.setLook(d, "border", 5)
		VipRules.setLook(d, "crown", 3)
		Progress.normalize(d)
		same("saved border", VipRules.look(d, "border"), 5)
		same("saved crown", VipRules.look(d, "crown"), 3)
		local view = VipRules.view(d)
		same("viewed", `{view.border} {view.crown}`, "5 3")
		d.vip.xp = VipConfig.LEVELS[4].xp
		same("too low for the border now", VipRules.look(d, "border"), 4)
		same("so nothing is picked", VipRules.pickedLook(d, "border"), 0)
		same("the crown is still reached", VipRules.look(d, "crown"), 3)
		d.passes.VIP = nil
		same("a refund takes the look", VipRules.look(d, "crown"), 0)
		local old = Progress.template()
		old.passes.VIP = "Gift"
		old.vip = { xp = 100, passXp = {}, claimed = {}, counted = true }
		Progress.normalize(old)
		same("a save from before", VipRules.look(old, "border"), VipRules.level(old))
		for _, bad in { "x", -3, 99, 0 / 0, {} } do
			old.vip.border = bad
			Progress.normalize(old)
			same("a broken pick", VipRules.look(old, "border"), VipRules.level(old))
		end
	end)

	t.test("a stored leaderboard card keeps the look, never above its level", function()
		local function look(vip, border, crown)
			local player = { userId = 1, name = "a", vip = vip, vipBorder = border, vipCrown = crown }
			local clean = LeaderboardRules.cleanCard({ player = player }).player
			return `{clean.vip} {clean.vipBorder} {clean.vipCrown}`
		end
		same("kept", look(6, 2, 4), "6 2 4")
		same("not above", look(3, 15, "x"), "3 3 0")
		same("an older card", look(3, nil, nil), "3 nil nil")
	end)

	t.test("a hidden level only goes to the player and to admins", function()
		local VipPrivacy = require(server.Players.VipPrivacy)
		local PlayersService = require(server.Players.PlayersService)
		local LeaderboardProgress = require(server.Leaderboard.LeaderboardProgress)
		local SettingsConfig = require(F.Settings.SettingsConfig)
		local someone = { UserId = 1, Name = "a", DisplayName = "A" }
		local function look(card)
			return `{card.vip} {card.vipBorder} {card.vipCrown} {card.vipHidden}`
		end
		local d = save(LEVELS[6].xp, "Gift")
		VipRules.setLook(d, "border", 2)
		same("off at first", d.settings.hideVip, false)
		same("shown", look(PlayersService.cardOf(someone, d)), "6 2 6 nil")
		t.expect.truthy(SettingsConfig.set(d.settings, "hideVip", true))
		t.expect.falsy(SettingsConfig.set(d.settings, "hideVip", "yes"))
		Progress.normalize(d)
		same("kept in the save", d.settings.hideVip, true)
		-- What's stored shows nothing by itself, also to a server from before this.
		local card = PlayersService.cardOf(someone, d)
		same("the card itself", look(card), "0 0 0 nil")
		local clean = LeaderboardRules.cleanCard({ player = card }).player
		for name, one in { fresh = card, stored = clean } do
			local others = VipPrivacy.cardFor(one, false)
			same(`{name}, for others`, look(others), "0 0 0 nil")
			same(`{name}, nothing left on it`, others.hiddenVip, nil)
			local admin = VipPrivacy.cardFor(one, true)
			same(`{name}, for admins`, look(admin), "6 2 6 true")
			same(`{name}, one of the two`, admin.hiddenVip, nil)
		end
		for _, bad in { 5, "x", {}, { level = 0 }, { level = -2 }, { level = 0 / 0 } } do
			same(
				"a broken one",
				LeaderboardRules.cleanCard({ player = { userId = 1, name = "a", hiddenVip = bad } }).player.hiddenVip,
				nil
			)
		end
		local top = LeaderboardRules.cleanCard({
			player = { userId = 1, name = "a", hiddenVip = { level = 99, border = 99, crown = "x" } },
		}).player.hiddenVip
		same("never above the last level", `{top.level} {top.border} {top.crown}`, "15 15 0")
		-- The perks stay, and the score moves off the board.
		same("the gems", Passes.gems(d, 1000) > 1000, true)
		local scores = LeaderboardRules.scores((LeaderboardProgress.numbers(d)))
		same("not on the board", scores.Vip, 0)
		same("the hidden one", LeaderboardRules.value("Vip", scores.HiddenVip), 6)
		-- Nothing to hide without the pass.
		d.passes.VIP = nil
		same("without the pass", VipPrivacy.hides(d), false)
		same("no secret", PlayersService.cardOf(someone, d).hiddenVip, nil)
	end)

	t.test("the boosts reach the pay, the bags and the auction slots", function()
		local free, low, top = save(), save(0, "Gift"), save(50000, "Gift")
		same("gems at VIP 1", Passes.gems(low, 1000), 1250)
		same("gems at VIP 15", Passes.gems(top, 1000), 1500)
		top.passes.DoubleGems = "Gift"
		same("gems with 2x too", Passes.gems(top, 1000), 3000)
		same("ore without VIP", Passes.ore(free, 7), 7)
		same("a small ore pay still grows", Passes.ore(low, 1), 2)
		same("no ore stays none", Passes.ore(top, 0), 0)
		same("ore at VIP 15", Passes.ore(top, 100), 135)
		same("player XP at VIP 15", Passes.playerXp(top, 100), 125)
		same("gear bag", Passes.gearBag(top) - Passes.gearBag(free), 100)
		same("pet bag", Passes.petStorage(top) - Passes.petStorage(free), 60)
		top.passes.BiggerBag = "Gift"
		top.passes.BiggerPetBag = "Gift"
		same("gear bag with its pass", Passes.gearBag(top), 400)
		same("pet bag with its pass", Passes.petStorage(top), 260)
		top.passUpgrades = { BiggerBag = 10, BiggerPetBag = 10 }
		same("biggest gear bag", Passes.gearBag(top), Passes.LARGEST_GEAR_BAG)
		same("biggest pet bag", Passes.petStorage(top), Passes.LARGEST_PET_STORAGE)
		same("slots without VIP", AuctionRules.slots(free.auction, VipRules.auctionSlots(free)), 1)
		same("slots at VIP 15", AuctionRules.slots(top.auction, VipRules.auctionSlots(top)), 6)
	end)

	t.test("a cleared wave pays VIP 15 its boosts, and hero XP isn't boosted twice", function()
		local free, top = save(), save(50000, "Gift")
		local a, b = Progress.clearWave(free, 21), Progress.clearWave(top, 21)
		same("gems", b.gems, math.floor(a.gems * 1.5))
		same("player XP", b.xp, math.ceil(a.xp * 1.25 - 1e-6))
		same("hero XP", b.heroXp, math.floor(a.xp * 0.5 * 1.6))
	end)
end
