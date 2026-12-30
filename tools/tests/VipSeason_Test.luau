-- The VIP seasons (docs/VIP_SEASONS.md): points, rewards, the season's end, TOP SPENDERS' ladder and prizes, and the
-- looks. Run in Studio's UnitTest runner or on a playtest server; everything runs on plain saves and a stand-in store.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local LeaderboardRules = require(F.Leaderboard.LeaderboardRules)
	local Passes = require(F.Shop.Passes)
	local Progress = require(server.PlayerData.Progress)
	local ShopConfig = require(F.Shop.ShopConfig)
	local VipConfig = require(F.Shop.VipConfig)
	local VipRules = require(F.Shop.VipRules)
	local VipSeason = require(F.Shop.VipSeason)
	local Config = require(F.Shop.VipSeasonConfig)
	local VipPrivacy = require(server.Players.VipPrivacy)
	local VipSeasonStore = require(server.Shop.VipSeasonStore)

	local DAY = 24 * 60 * 60
	-- The first season is the arena's, from Monday 2026-12-28, 00:00 UTC.
	local FIRST = DateTime.fromUniversalTime(2026, 12, 28).UnixTimestamp
	-- Season 2 starts on Monday 2027-01-25, 00:00 UTC, and lasts four weeks.
	local START = DateTime.fromUniversalTime(2027, 1, 25).UnixTimestamp
	local END = START + 28 * DAY
	local NOW = START + 5 * DAY

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {tostring(got)}, want {tostring(want)}`, 2)
		end
	end
	-- A save in season 2 with that much spent on products, with the VIP pass (as a gift, so it has no points).
	local function save(robux, noPass)
		local d = Progress.template()
		Progress.normalize(d)
		d.gems, d.infinityGems, d.mythicTokens = 0, 0, 0
		if not noPass then
			d.passes.VIP = "Gift"
		end
		VipSeason.roll(d, NOW)
		VipSeason.addRobux(d, robux or 0, NOW)
		return d
	end

	t.test("season 1 is open from 2026-12-28, season 2 from 2027-01-25, four weeks each", function()
		local before = VipSeason.clock(FIRST - 1)
		same("closed", before.open, false)
		same("the first season", before.season, 1)
		same("starts", before.startsAt, FIRST)
		local first = VipSeason.clock(FIRST)
		same("open", first.open, true)
		same("season 1", first.season, 1)
		same("ends as season 2 starts", first.endsAt, START)
		same("its colors", VipSeason.theme(1).name, "FROST")
		local second = VipSeason.clock(START)
		same("still open", second.open, true)
		same("season", second.season, 2)
		same("ends", second.endsAt, END)
		same("last second", VipSeason.clock(END - 1).season, 2)
		same("season 3", VipSeason.clock(END).season, 3)
		same("endOf", VipSeason.endOf(2), END)
	end)

	t.test("the Infinity Gems keep to the VIP levels' 5%", function()
		local rate = 0
		for _, pack in ShopConfig.PACKS do
			rate = math.max(rate, pack.gems / pack.price)
		end
		local last = 0
		for _, reward in Config.REWARDS do
			t.expect.truthy(reward.robux > last)
			local most = (reward.robux - last) * rate * VipConfig.GEMS_BACK
			if reward.infinityGems > most then
				error(`R$ {reward.robux} gives {reward.infinityGems}, over the {math.floor(most)} its Robux allow`)
			end
			last = reward.robux
		end
	end)

	t.test("nothing counts before the first season", function()
		local d = Progress.template()
		Progress.normalize(d)
		d.passes.VIP = "Bought"
		VipSeason.roll(d, FIRST - 10)
		VipSeason.addRobux(d, 5000, FIRST - 10)
		VipSeason.syncPasses(d, FIRST - 10)
		same("no season yet", d.vip.season.season, 0)
		same("no points", VipSeason.points(d, FIRST - 10), 0)
		VipSeason.roll(d, FIRST)
		VipSeason.syncPasses(d, FIRST)
		same("none carried over", VipSeason.points(d, FIRST), 0)
	end)

	t.test("products and passes count once, gifts got and refunds don't", function()
		local d = save(100)
		same("a product", VipSeason.points(d, NOW), 100)
		d.passes.AutoWave = "Bought"
		local id, pass = next(ShopConfig.PASSES)
		d.passes = { VIP = "Gift", [id] = "Bought" }
		VipSeason.syncPasses(d, NOW)
		VipSeason.syncPasses(d, NOW)
		if id == "VIP" then
			d.passes.VIP = "Bought"
		end
		same("a pass, once", VipSeason.points(d, NOW), 100 + pass.price)
		-- Roblox says it isn't theirs any more, and then it is again.
		d.passes[id] = nil
		same("refunded", VipSeason.points(d, NOW), 100)
		d.passes[id] = "Bought"
		VipSeason.syncPasses(d, NOW)
		same("back", VipSeason.points(d, NOW), 100 + pass.price)
		-- The next season it isn't bought again, unless it really is.
		VipSeason.roll(d, END + 5)
		VipSeason.syncPasses(d, END + 5)
		same("season 3", VipSeason.points(d, END + 5), 0)
		VipSeason.syncPasses(d, END + 6, id)
		same("bought again", VipSeason.points(d, END + 6), pass.price)
	end)

	t.test("a save from before the seasons starts with nothing", function()
		local d = Progress.template()
		d.passes.VIP = "Bought"
		d.vip = { xp = 9000, passXp = { VIP = 199 }, claimed = { 1 }, counted = true, border = 0, crown = 0 }
		Progress.normalize(d)
		VipSeason.roll(d, NOW)
		VipSeason.syncPasses(d, NOW)
		same("points", VipSeason.points(d, NOW), 0)
		same("VIP XP stays", VipRules.xp(d), 9199)
	end)

	t.test("rewards need the points and the VIP pass, and come once", function()
		local d = save(1500)
		t.expect.truthy(VipSeason.waiting(d, NOW))
		for index = 1, 4 do
			same("next to claim", VipSeason.claimable(d, NOW), index)
			t.expect.truthy(VipSeason.claim(d, index, NOW))
			same("only once", VipSeason.claim(d, index, NOW), nil)
		end
		same("nothing left", VipSeason.claimable(d, NOW), nil)
		same("not reached", VipSeason.claim(d, 5, NOW), nil)
		same("Infinity Gems", d.infinityGems, 50 + 125 + 275 + 550)
		same("gems", d.gems, 10000)
		same("mythic tokens", d.mythicTokens, 10)
		same("title", VipSeason.title(d), 201)
		same("title's text", VipSeason.titleText(201), "SEASON 2 HERO")
		same("the border is on", VipRules.look(d, "border"), 202)
		for _, bad in { "1", 1.5, 0, -1, 99, 0 / 0, {}, true } do
			same("a bad place", VipSeason.claim(d, bad, NOW), nil)
		end
		same("nil", VipSeason.claim(d, nil, NOW), nil)

		local without = save(1500, true)
		same("no pass: nothing to claim", VipSeason.claimable(without, NOW), nil)
		same("no pass", VipSeason.claim(without, 1, NOW), nil)
		without.passes.VIP = "Bought"
		VipSeason.syncPasses(without, NOW, "VIP")
		same("the pass opens it", VipSeason.claimable(without, NOW), 1)
		same("and counts", VipSeason.points(without, NOW), 1500 + ShopConfig.PASSES.VIP.price)
	end)

	t.test("a skin pick is one of the shop's, sealed", function()
		local d = save(6000)
		local choices = VipSeason.skinChoices()
		t.expect.truthy(#choices >= 6)
		same("before the claim", VipSeason.pickSkin(d, choices[1], Progress.giveSkinItem), false)
		VipSeason.claim(d, 6, NOW)
		same("a pick", VipSeason.skinPicks(d), 1)
		for _, bad in { "Nope", "EmperorGod", 5, {}, true } do
			same("a bad skin", VipSeason.pickSkin(d, bad, Progress.giveSkinItem), false)
		end
		same("still there", VipSeason.skinPicks(d), 1)
		same("picked", VipSeason.pickSkin(d, choices[2], Progress.giveSkinItem), true)
		same("sealed", d.skinItems[choices[2]], 1)
		same("only one", VipSeason.pickSkin(d, choices[2], Progress.giveSkinItem), false)
	end)

	t.test("what wasn't claimed comes by itself when the season ends", function()
		local d = save(3200)
		VipSeason.claim(d, 1, NOW)
		same("not over yet", VipSeason.roll(d, END - 1), nil)
		local ended = VipSeason.roll(d, END + 2 * 28 * DAY)
		same("season", ended.season, 2)
		same("rewards", table.concat(ended.rewards, ","), "2,3,4,5")
		same("Infinity Gems", ended.infinityGems, 125 + 275 + 550 + 1050)
		same("gems", ended.gems, 0)
		same("in the save", d.infinityGems, 50 + 125 + 275 + 550 + 1050)
		same("starts over", VipSeason.points(d, END + 2 * 28 * DAY), 0)
		same("in season 5", d.vip.season.season, 5)
		same("the crown stays", VipRules.look(d, "crown"), 203)
		same("waits for its place", d.vip.season.awaiting[1], 2)
		same("once", VipSeason.roll(d, END + 2 * 28 * DAY), nil)

		local without = save(3200, true)
		local nothing = VipSeason.roll(without, END)
		same("no pass, no rewards", #nothing.rewards + without.infinityGems, 0)
		same("no pass, no place", #without.vip.season.awaiting, 0)
	end)

	t.test("more points are ahead, then the ones who had them first", function()
		local early, late = VipSeason.valueOf(5000, NOW, 2), VipSeason.valueOf(5000, NOW + 1, 2)
		t.expect.truthy(early > late)
		t.expect.truthy(VipSeason.valueOf(5001, END - 1, 2) > VipSeason.valueOf(5000, START, 2))
		same("points", VipSeason.pointsOf(early), 5000)
		same("points at the start", VipSeason.pointsOf(VipSeason.valueOf(7, START, 2)), 7)
		same("points at the end", VipSeason.pointsOf(VipSeason.valueOf(7, END + 100, 2)), 7)
		same("a whole number", VipSeason.valueOf(1000000, NOW, 2) % 1, 0)
		same("no pass, no ladder", VipSeason.ladder(save(500, true), NOW), nil)
		same("nothing spent, no ladder", VipSeason.ladder(save(0), NOW), nil)
		same("on it", VipSeason.pointsOf(VipSeason.ladder(save(500), NOW)), 500)
	end)

	t.test("prizes: the owner's gems, and the least they take", function()
		local want = { 2500000, 2000000, 1000000, 500000, 500000, 500000, 500000, 500000, 500000, 500000 }
		for place, gems in want do
			same(`place {place}`, VipSeason.prizeFor(place, 3000).gems, gems)
		end
		same("place 11", VipSeason.prizeFor(11, 99999), nil)
		same("first with too little", VipSeason.prizeFor(1, 2999).gems, 500000)
		same("first with far too little", VipSeason.prizeFor(1, 1499), nil)
		same("tenth with just enough", VipSeason.prizeFor(10, 1500).gems, 500000)
	end)

	-- Several stores on one stand-in are several servers.
	local function servers(count, clock)
		local backend = VipSeasonStore.standIn()
		local stores = {}
		for index = 1, count do
			stores[index] = VipSeasonStore.new(backend, function()
				return clock.now
			end)
		end
		return backend, stores
	end

	t.test("the ladder is every server's, and there's one winner", function()
		local clock = { now = NOW }
		local backend, stores = servers(2, clock)
		local saves = {}
		for userId = 1, 12 do
			local d = save(0)
			-- 1 and 2 spent the same, 2 first.
			VipSeason.addRobux(
				d,
				if userId <= 2 then 9000 else 9000 - userId * 500,
				NOW + (if userId == 1 then 60 else 0)
			)
			saves[userId] = d
			local store = stores[userId % 2 + 1]
			VipSeasonStore.note(store, 2, userId, VipSeason.ladder(d, NOW))
			VipSeasonStore.send(store)
			same("sent", VipSeasonStore.isSending(store), false)
		end
		local top = VipSeasonStore.top(stores[1], 2)
		same("everyone", #top, 12)
		same("first", top[1].userId, 2)
		same("second", top[2].userId, 1)
		-- Someone here spends more: their own server shows it at once, the other one within a minute.
		VipSeason.addRobux(saves[3], 5000, NOW + 100)
		VipSeasonStore.note(stores[2], 2, 3, VipSeason.ladder(saves[3], NOW + 100))
		same("at once", VipSeasonStore.top(stores[2], 2)[1].userId, 3)
		VipSeasonStore.send(stores[2])
		clock.now += Config.ROWS_KEEP
		same("everywhere", VipSeasonStore.top(stores[1], 2)[1].userId, 3)

		-- The season ends. The winners are looked up once the last points are in.
		clock.now = END + 10
		for _, d in saves do
			VipSeason.roll(d, clock.now)
		end
		same("too early", VipSeasonStore.winners(stores[1], 2), nil)
		clock.now = END + Config.SETTLE_AFTER
		local winners = VipSeasonStore.winners(stores[1], 2)
		same("ten win", #winners, 10)
		-- What happens to the ladder later doesn't matter.
		backend.setValue(2, 12, VipSeason.valueOf(1e6, NOW, 2))
		local again = VipSeasonStore.winners(stores[2], 2)
		same("the same first", again[1].userId, 3)
		local crowns, gems = {}, 0
		for userId, d in saves do
			local before = d.gems
			local won = VipSeason.settle(d, 2, if userId % 2 == 0 then winners else again, userId)
			same("once", VipSeason.settle(d, 2, winners, userId), nil)
			same("in the save", d.gems - before, if won then won.gems else 0)
			gems += d.gems - before
			if won and won.look then
				same("one of each", crowns[won.look], nil)
				crowns[won.look] = userId
			end
		end
		same("first", crowns[211], 3)
		same("second", crowns[212], 2)
		same("third", crowns[213], 1)
		same("all the gems", gems, 2500000 + 2000000 + 1000000 + 7 * 500000)
		same("the first wears it", VipRules.look(saves[3], "crown"), 211)
		same("its title", VipSeason.titleText(VipSeason.title(saves[3])), "SEASON 2 - 1ST PLACE")
	end)

	t.test("too little spent wins no crown", function()
		local d = save(2000)
		VipSeason.roll(d, END)
		local won = VipSeason.settle(d, 2, { { userId = 7, points = 2000 } }, 7)
		same("the best they've enough for", won.gems, 500000)
		same("no crown", won.look, nil)
		local little = save(200)
		VipSeason.roll(little, END)
		same("nothing", VipSeason.settle(little, 2, { { userId = 7, points = 200 } }, 7), nil)
		same("and done", #little.vip.season.awaiting, 0)
	end)

	t.test("a busy store loses nothing", function()
		local clock = { now = NOW }
		local backend = VipSeasonStore.standIn()
		local working = table.clone(backend)
		local broken = true
		for _, name in { "setValue", "top", "winners" } do
			backend[name] = function(...)
				if broken then
					error("busy")
				end
				return working[name](...)
			end
		end
		local store = VipSeasonStore.new(backend, function()
			return clock.now
		end)
		VipSeasonStore.note(store, 2, 7, VipSeason.valueOf(4000, NOW, 2))
		VipSeasonStore.send(store)
		same("still to send", VipSeasonStore.isSending(store), true)
		same("can't be read", VipSeasonStore.top(store, 2), nil)
		VipSeasonStore.tidy(store, function()
			return false
		end)
		broken = false
		VipSeasonStore.send(store)
		same("sent", VipSeasonStore.isSending(store), false)
		clock.now += Config.RETRY_AFTER
		same("read", VipSeasonStore.top(store, 2)[1].userId, 7)
		broken = true
		clock.now = END + Config.SETTLE_AFTER
		same("no winners yet", VipSeasonStore.winners(store, 2), nil)
		broken = false
		same("not at once", VipSeasonStore.winners(store, 2), nil)
		clock.now += Config.WINNERS_RETRY
		same("later", VipSeasonStore.winners(store, 2)[1].userId, 7)
		-- An empty ladder isn't written down as a season without winners.
		clock.now = VipSeason.endOf(3) + Config.SETTLE_AFTER
		same("nobody yet", VipSeasonStore.winners(store, 3), nil)
		same("nothing kept", working.winners(3), nil)
		-- Points after the season's last call don't go up any more.
		VipSeasonStore.note(store, 2, 8, VipSeason.valueOf(9000, NOW, 2))
		VipSeasonStore.send(store)
		same("too late", working.top(2, 10)[1].userId, 7)
	end)

	t.test("looks are picked, kept, and a champion's stays on", function()
		local d = save(10000)
		same("not theirs", VipRules.setLook(d, "crown", 203), false)
		-- From the last to the first: the plain ones don't take the animated ones off.
		for index = #Config.REWARDS, 1, -1 do
			VipSeason.claim(d, index, NOW)
		end
		same("the animated border", VipRules.look(d, "border"), 204)
		same("the animated crown", VipRules.look(d, "crown"), 205)
		same("borders", table.concat(VipSeason.looksFor(d, "border"), ","), "204,202")
		same("crowns", table.concat(VipSeason.looksFor(d, "crown"), ","), "205,203")
		same("a border isn't a crown", VipRules.setLook(d, "crown", 202), false)
		same("a season's", VipRules.setLook(d, "crown", 203), true)
		same("a level's", VipRules.setLook(d, "crown", 1), true)
		same("their own level again", VipRules.pickedLook(d, "crown"), 0)
		for _, bad in { 299, 211, 303, 1e9, 203.5, 0 / 0, "203" } do
			same("not theirs either", VipRules.setLook(d, "crown", bad), false)
		end
		-- Third in season 2, then a season 3 crown.
		VipSeason.roll(d, END)
		VipSeason.settle(
			d,
			2,
			{ { userId = 1, points = 1 }, { userId = 2, points = 1 }, { userId = 3, points = 5000 } },
			3
		)
		same("the champion's is on", VipRules.look(d, "crown"), 213)
		VipSeason.addRobux(d, 3000, END + 5)
		VipSeason.claim(d, 5, END + 5)
		same("and stays on", VipRules.look(d, "crown"), 213)
		same("the season's is theirs", VipSeason.owns(d, 303), true)
		-- Without the VIP pass there's no look at all.
		d.passes.VIP = nil
		same("no pass", VipRules.look(d, "crown"), 0)
	end)

	t.test("any save is cleaned, and a copy is a copy", function()
		for _, bad in
			{
				"x",
				5,
				{},
				{ season = "a", points = -5, claimed = 7, looks = { "x", 5, 203, 203, 299 }, counted = { "Nope", 5 } },
				{
					season = 2,
					points = 0 / 0,
					passPoints = { Nope = 5, VIP = "z" },
					claimed = { 1, 1, 9, 1.5 },
					awaiting = { 0, 2, 2 },
				},
			}
		do
			local d = Progress.template()
			d.vip = { season = bad, border = 999, crown = 203 }
			Progress.normalize(d)
			local season = d.vip.season
			t.expect.truthy(season.points == 0 and #season.claimed <= 1 and #season.looks <= 1)
			t.expect.truthy(season.passPoints.Nope == nil and #season.awaiting <= 1)
			same("the border", VipRules.look(d, "border"), 0)
			local view = VipRules.view(d)
			view.season.points = 5
			table.insert(view.season.looks, 211)
			t.expect.truthy(season.points == 0 and table.find(season.looks, 211) == nil)
		end
		local d = save(700)
		VipSeason.claim(d, 3, NOW)
		Progress.normalize(d)
		same("points stay", VipSeason.points(d, NOW), 700)
		same("claims stay", VipSeason.isClaimed(d, 3, NOW), true)
		same("the look stays", VipRules.look(d, "border"), 202)
	end)

	t.test("cards carry the looks, and HIDE MY VIP takes them all", function()
		local card = LeaderboardRules.cleanCard({
			player = { userId = 1, name = "a", vip = 9, vipBorder = 204, vipCrown = 211, vipTitle = 211 },
		}).player
		same("border", card.vipBorder, 204)
		same("crown", card.vipCrown, 211)
		same("title", card.vipTitle, 211)
		local bad = LeaderboardRules.cleanCard({
			player = { userId = 1, name = "a", vip = 9, vipBorder = 211, vipCrown = "x", vipTitle = 299 },
		}).player
		same("a crown as a border", bad.vipBorder, 9)
		same("no crown", bad.vipCrown, 0)
		same("no title", bad.vipTitle, nil)
		local hidden = LeaderboardRules.cleanCard({
			player = {
				userId = 1,
				name = "a",
				vip = 0,
				vipBorder = 0,
				vipCrown = 0,
				hiddenVip = { level = 9, border = 204, crown = 211, title = 211 },
			},
		}).player
		local others = VipPrivacy.cardFor(hidden, false)
		same("others: crown", others.vipCrown, 0)
		same("others: title", others.vipTitle, nil)
		same("others: nothing left", others.hiddenVip, nil)
		local admin = VipPrivacy.cardFor(hidden, true)
		same("admins: crown", admin.vipCrown, 211)
		same("admins: title", admin.vipTitle, 211)
	end)

	t.test("the red dot knows the season's rewards", function()
		local d = save(0)
		d.vipGiftReady = false
		VipRules.claim(d, 1)
		same("nothing waits", Passes.vipLevelsWaiting(d), false)
		same("nor for the season", VipSeason.waiting(d, NOW), false)
		d.vip.season.skinPicks = 1
		same("a pick does", VipSeason.waiting(d, NOW), true)
	end)
end
