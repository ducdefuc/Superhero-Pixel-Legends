-- The guilds (docs/GUILDS.md): seasons, levels and perks, joining and running one, missions, CITY PATROL, the pass, the
-- shop, the boss's shared HP, the stores (two servers on one stand-in) and a boss fight in the sim. Run in Studio's
-- UnitTest runner on a playtest server. Made-up saves and stand-in stores on a clock the test moves; no real stores.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Banners = require(F.Guild.GuildBanners)
	local GuildBag = require(F.Guild.GuildBag)
	local Boss = require(F.Guild.GuildBoss)
	local Claims = require(F.Guild.GuildClaims)
	local Config = require(F.Guild.GuildConfig)
	local Patrols = require(F.Guild.GuildPatrols)
	local Rules = require(F.Guild.GuildRules)
	local GuildBags = require(S.Guild.GuildBags)
	local GuildProgress = require(S.Guild.GuildProgress)
	local Store = require(S.Guild.GuildStore)
	local Passes = require(F.Shop.Passes)
	local Progress = require(S.PlayerData.Progress)
	local RewardsProgress = require(S.Rewards.RewardsProgress)
	local Sim = require(S.Battle.BattleSim)
	local HeroDefinitions = require(F.Heroes.HeroDefinitions)
	local SkinDefinitions = require(F.Skins.SkinDefinitions)

	-- The tests have their own clock, before season 1: a real start is set aside while each one runs.
	local runner = t
	t = {
		expect = runner.expect,
		test = function(name, body)
			runner.test(name, function()
				local live, seasons = Config.SEASON_ONE, #Config.SEASONS
				Config.SEASON_ONE = nil
				local ok, err = pcall(body)
				Config.SEASON_ONE = live
				-- (Some tests plan another season.)
				while #Config.SEASONS > seasons do
					table.remove(Config.SEASONS)
				end
				assert(ok, err)
			end)
		end,
	}

	local DAY, WEEK = Config.DAY, Config.WEEK
	local START = Config.FIRST_MONDAY + 10 * 3600
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local given
	local function giveSkin(_, skinId)
		table.insert(given, skinId)
	end
	local giveXp = Progress.addHeroXp
	local function person(userId, power)
		return { userId = userId, name = `P{userId}`, power = power or 1000, level = 10, icon = nil }
	end
	local function guildOf(count)
		local guild = Rules.new("G", "Testers", Banners.DEFAULT, person(1), START)
		for userId = 2, count or 1 do
			assert(Rules.join(guild, person(userId), START) == "Joined")
		end
		return guild
	end
	local function save(now)
		given = {}
		local data = Progress.template()
		GuildProgress.refresh(data, now or START, giveSkin)
		return data
	end
	local function member(now)
		local data = save(now)
		GuildProgress.joined(data, "G", 1, now or START)
		return data
	end

	t.test("the config adds up", function()
		same("free tiers", #Config.FREE, 30)
		same("elite tiers", #Config.ELITE, 30)
		local ranks = 0
		for _, perk in Config.PERKS do
			ranks += perk.most
		end
		same("a point for every perk rank", Config.LEVEL_MOST - 1, ranks)
		same("slots with every rank of room", Rules.slots({ perks = { Room = 5 } }), Config.SLOTS_MOST)
		same("emblems", #Banners.EMBLEMS % Banners.SHEET_COLUMNS, 0)
		same("the founding cost", Config.FOUND_COST, 5000)
		assert((Config.SEASON_ONE or Config.FIRST_MONDAY) % WEEK == 4 * DAY, "season 1 starts on a Monday")
	end)

	t.test("seasons count from season 1", function()
		same("a test season", Rules.clock(START).season, -1)
		same("the next one", Rules.clock(START + 4 * WEEK).season, -2)
		Config.SEASON_ONE = Config.FIRST_MONDAY + 4 * WEEK
		same("before it", Rules.clock(START).open, false)
		-- The week it opened in and four whole ones.
		local first = Rules.clock(Config.SEASON_ONE + 2 * DAY)
		same("season 1", first.season, 1)
		same("it's open", first.open, true)
		same("from that Monday", first.startsAt, Config.SEASON_ONE)
		same("for five weeks", first.endsAt, Config.SEASON_ONE + 5 * WEEK)
		same("not over", first.over, false)
		same("its last second", Rules.clock(first.endsAt - 1).open, true)
		table.insert(Config.SEASONS, Config.SEASONS[1])
		local second = Rules.clock(first.endsAt)
		same("season 2", second.season, 2)
		same("open", second.open, true)
		same("right after", second.startsAt, first.endsAt)
		same("four weeks", second.endsAt - second.startsAt, 4 * WEEK)
		same("over after that", Rules.clock(second.endsAt).over, true)
		same("as season 2", Rules.clock(second.endsAt).season, 2)
	end)

	t.test("after the last season it's over, and what it left is paid", function()
		Config.SEASON_ONE = Config.FIRST_MONDAY
		local ends = Rules.clock(START).endsAt
		same("a season planned", #Config.SEASONS, 1)
		local data, guild = member(), guildOf(1)
		assert(Rules.hit(guild, 1, 1, Rules.bossHp(1) + 5, ends - 60))
		GuildProgress.refresh(data, ends - 60, giveSkin)
		data.guild.valor, data.guild.elite, data.guild.dealt = 2 * Config.TIER_VALOR + 30, true, 10
		same("nothing paid yet", data.guild.free["1"], nil)

		for _, now in { ends, ends + 3 * WEEK, ends + 60 * WEEK } do
			local clock = Rules.clock(now)
			same("closed", clock.open, false)
			same("over", clock.over, true)
			same("still season 1", clock.season, 1)
			same("since then", clock.endsAt, ends)
		end
		local gems = data.gems
		GuildProgress.refresh(data, ends, giveSkin)
		for _, row in { "free", "paid" } do
			same(`{row} 1`, data.guild[row]["1"], true)
			same(`{row} 2`, data.guild[row]["2"], true)
			same(`{row} 3`, data.guild[row]["3"], nil)
		end
		assert(data.gems > gems, "tier 1 has gems")
		gems = data.gems
		GuildProgress.refresh(data, ends + WEEK, giveSkin)
		same("only once", data.gems, gems)
		same("the tier stays up", data.guild.valor, 2 * Config.TIER_VALOR + 30)
		same("and ELITE", data.guild.elite, true)

		-- The boss: no more damage, but its level stays and its crates still open.
		Rules.refresh(guild, ends + WEEK)
		same("its level", guild.boss.level, 2)
		local hit, reason = Rules.hit(guild, 1, 1, 100, ends + WEEK)
		same("no damage", hit, false)
		same("why", reason, "THE SEASON HAS ENDED")
		local shared = Rules.view(guild, 1, ends + WEEK)
		same("a crate waits", Claims.waiting(data.guild, shared, false, ends + WEEK).boss, 1)
		assert(GuildProgress.claimCrates(data, guild, giveSkin), "it opens")
		same("none left", Claims.waiting(data.guild, shared, false, ends + WEEK).boss, 0)

		-- Missions go on for the guild's level, not for the pass.
		data.guild.id = "G"
		GuildProgress.light(data)
		assert(GuildProgress.claimDaily(data, "Signal", false, giveSkin), "the signal pays")
		same("the pass stands still", data.guild.valor, 2 * Config.TIER_VALOR + 30)

		-- Who comes for the first time after it, and who only tested.
		local late, tester = member(), member()
		late.guild.season, tester.guild.season = 0, -1
		tester.guild.valor = 500
		GuildProgress.refresh(late, ends + WEEK, giveSkin)
		GuildProgress.refresh(tester, ends + WEEK, giveSkin)
		same("a new player", late.guild.season, 1)
		same("a tester starts over", tester.guild.valor, 0)

		-- The lineup: who was here last, and nobody promised after the end.
		same("the last week's boss", Boss.coming(ends + WEEK, false, 0).id, Boss.at(ends - 1).id)
		same("this week's comes", (select(3, Boss.coming(ends - 60, true, 0))), true)
		same("the next one doesn't", (select(3, Boss.coming(ends - 60, true, 1))), false)
		same("a week before it does", (select(3, Boss.coming(ends - WEEK - 60, true, 1))), true)

		-- A season 2 later starts over from there.
		table.insert(Config.SEASONS, Config.SEASONS[1])
		gems = data.gems
		same("season 2", GuildProgress.refresh(data, ends + WEEK, giveSkin).season, 2)
		same("no VALOR", data.guild.valor, 0)
		same("no ELITE", data.guild.elite, false)
		same("nothing paid twice", data.gems, gems)
		Rules.refresh(guild, ends + WEEK)
		same("the boss too", guild.boss.level, 1)
	end)

	t.test("the first live server starts season 1, whenever that is", function()
		for _, published in { 0, 1, 2.5 * DAY, 7 * DAY - 1, 40 * DAY } do
			local now = START - 10 * 3600 + published
			local backend = Store.standIn()
			local one, two =
				Store.new(backend, function()
					return now
				end), Store.new(backend, function()
					return now
				end)
			local first = assert(Store.seasonOne(one))
			same("a Monday", first % WEEK, 4 * DAY)
			same("this week's", first <= now and now < first + WEEK, true)
			same("another server", Store.seasonOne(two), first)
			Config.SEASON_ONE = first
			local clock = Rules.clock(now)
			same("open at once", clock.open, true)
			same("season 1", clock.season, 1)
			assert(clock.endsAt - now >= 4 * WEEK, "at least four weeks")
			same("the first boss", Boss.at(now).id, Config.BOSSES[1])
			now += 60 * DAY
			same("months later", Store.seasonOne(two), first)
		end
		local backend = Store.standIn()
		backend.seasonOne = function()
			error("503")
		end
		same("no answer", Store.seasonOne(Store.new(backend, os.time)), nil)
	end)

	t.test("a server that doesn't know the season yet leaves a real one be", function()
		Config.SEASON_ONE = Config.FIRST_MONDAY
		local data, guild = member(), guildOf(1)
		same("season 1", data.guild.season, 1)
		same("the guild's too", guild.boss.season, 1)
		data.guild.valor, data.guild.elite, data.guild.free["1"] = 900, true, true
		guild.boss.level = 7
		-- The test seasons are at 3 by then.
		local later = START + 4 * WEEK + 5 * DAY
		Config.SEASON_ONE = nil
		same("the test season", Rules.clock(START + 9 * WEEK).season, -3)
		for _, now in { START, later, START + 9 * WEEK } do
			GuildProgress.refresh(data, now, giveSkin)
			Rules.refresh(guild, now)
		end
		same("still season 1", data.guild.season, 1)
		same("the VALOR", data.guild.valor, 900)
		same("ELITE", data.guild.elite, true)
		same("what was claimed", data.guild.free["1"], true)
		same("the boss's level", guild.boss.level, 7)
		Config.SEASON_ONE = Config.FIRST_MONDAY
		GuildProgress.refresh(data, later, giveSkin)
		same("known again, still season 1", data.guild.valor, 900)
		table.insert(Config.SEASONS, Config.SEASONS[1])
		GuildProgress.refresh(data, START + 5 * WEEK, giveSkin)
		Rules.refresh(guild, START + 5 * WEEK)
		same("season 2", data.guild.season, 2)
		same("starts over", data.guild.valor, 0)
		same("the boss too", guild.boss.level, 1)
	end)

	t.test("levels, points and slots", function()
		same("level 1", (Rules.level(0)), 1)
		same("just below 2", (Rules.level(Config.LEVEL_STEP - 1)), 1)
		same("level 2", (Rules.level(Config.LEVEL_STEP)), 2)
		same("the last level", (Rules.level(1e12)), Config.LEVEL_MOST)
		same("points at level 3", Rules.points(Config.LEVEL_STEP * 3, {}), 2)
		same("one spent", Rules.points(Config.LEVEL_STEP * 3, { Gems = 1 }), 1)
		local guild = guildOf(2)
		guild.xp = Config.LEVEL_STEP
		same("a member can't", (Rules.buyPerk(guild, 2, "Room", START)), false)
		same("the leader can", (Rules.buyPerk(guild, 1, "Room", START)), true)
		same("34 slots", Rules.slots(guild), 34)
		same("no points left", (Rules.buyPerk(guild, 1, "Room", START)), false)
		same("not a perk", (Rules.buyPerk(guild, 1, "Nope", START)), false)
	end)

	t.test("names", function()
		same("spaces", Rules.cleanName("  Night   Watch "), "Night Watch")
		same("short", Rules.cleanName("ab"), nil)
		same("long", Rules.cleanName(string.rep("a", 19)), nil)
		same("signs", Rules.cleanName("Night<b>"), nil)
		same("not text", Rules.cleanName(5), nil)
		same("one key", Rules.nameKey("Night Watch"), Rules.nameKey("nightwatch"))
	end)

	t.test("banners only take the choices", function()
		local clean = Banners.clean({ cloth = "Nope", emblem = "Skull", ink = 5 })
		same("cloth", clean.cloth, Banners.DEFAULT.cloth)
		same("emblem", clean.emblem, "Skull")
		same("ink", clean.ink, Banners.DEFAULT.ink)
		same("anything", Banners.clean(nil).emblem, Banners.DEFAULT.emblem)
	end)

	t.test("open, by request and closed", function()
		local guild = guildOf(1)
		same("open", (Rules.join(guild, person(2), START)), "Joined")
		same("again changes nothing", (Rules.join(guild, person(2), START)), "Joined")
		same("two members", Rules.size(guild), 2)
		assert(Rules.settings(guild, 1, "Request", 5000))
		same("too weak", (Rules.join(guild, person(3), START)), nil)
		same("asked", (Rules.join(guild, person(3, 5000), START)), "Asked")
		same("asking twice waits once", (Rules.join(guild, person(3, 5000), START)), "Asked")
		same("one request", #guild.requests, 1)
		same("a member can't accept", (Rules.accept(guild, 2, 3, START)), false)
		same("the leader can", (Rules.accept(guild, 1, 3, START)), true)
		same("they're in", Rules.member(guild, 3).role, "Member")
		same("nobody waits", #guild.requests, 0)
		assert(Rules.settings(guild, 1, "Closed", 0))
		same("closed", (Rules.join(guild, person(4), START)), nil)
		assert(Rules.invite(guild, 1, 4, START))
		same("invited", (Rules.join(guild, person(4), START)), "Joined")
		same("bad settings", (Rules.settings(guild, 1, "Whatever", 0)), false)
		same("bad power", (Rules.settings(guild, 1, "Open", 123)), false)
		same("not the leader", (Rules.settings(guild, 2, "Open", 0)), false)
	end)

	t.test("requests and invitations run out", function()
		local guild = guildOf(1)
		Rules.settings(guild, 1, "Request", 0)
		Rules.join(guild, person(2), START)
		Rules.invite(guild, 1, 3, START)
		Rules.refresh(guild, START + Config.INVITE_LASTS)
		same("invitation", guild.invites["3"], nil)
		same("request stays", #guild.requests, 1)
		Rules.refresh(guild, START + Config.REQUEST_LASTS)
		same("request", #guild.requests, 0)
	end)

	t.test("30 slots, 50 with every rank of room", function()
		local guild = guildOf(30)
		same("full", (Rules.join(guild, person(31), START)), nil)
		guild.perks.Room = 5
		for userId = 31, 50 do
			same(`place {userId}`, (Rules.join(guild, person(userId), START)), "Joined")
		end
		same("full again", (Rules.join(guild, person(51), START)), nil)
	end)

	t.test("roles, removing and handing over", function()
		local guild = guildOf(9)
		same("promote", (Rules.setRole(guild, 1, 2, "Officer", START)), true)
		same("an officer can't promote", (Rules.setRole(guild, 2, 3, "Officer", START)), false)
		same("an officer can't remove the leader", (Rules.kick(guild, 2, 1, START)), false)
		same(
			"nor another officer",
			Rules.setRole(guild, 1, 3, "Officer", START) and (Rules.kick(guild, 2, 3, START)),
			false
		)
		same("but a member", (Rules.kick(guild, 2, 4, START)), true)
		for userId = 5, 7 do
			assert(Rules.setRole(guild, 1, userId, "Officer", START))
		end
		same("five officers at most", (Rules.setRole(guild, 1, 8, "Officer", START)), false)
		same("hand over", (Rules.setRole(guild, 1, 8, "Leader", START)), true)
		same("the new leader", Rules.leaderId(guild), 8)
		same("the old one with five officers there", Rules.member(guild, 1).role, "Member")
		same("not a role", (Rules.setRole(guild, 8, 1, "King", START)), false)
	end)

	t.test("a leader who leaves or stays away", function()
		local guild = guildOf(3)
		Rules.setRole(guild, 1, 3, "Officer", START)
		Rules.leave(guild, 1, START)
		same("the officer leads", Rules.leaderId(guild), 3)
		Rules.member(guild, 2).seen = START + Config.LEADER_AWAY
		Rules.refresh(guild, START + Config.LEADER_AWAY)
		same("the one who's here leads", Rules.leaderId(guild), 2)
		Rules.refresh(guild, START + 3 * Config.LEADER_AWAY)
		same("nobody came: it stays", Rules.leaderId(guild), 2)
		Rules.leave(guild, 2, START)
		Rules.leave(guild, 3, START)
		same("empty", next(guild.members), nil)
	end)

	t.test("what members do reaches the guild once", function()
		local guild = guildOf(2)
		local data = member()
		RewardsProgress.track(data, "enemies", 300, START)
		RewardsProgress.track(data, "waves", 5, START)
		same("their part", data.guild.weekCounts.enemies, 300)
		same("the daily one", data.guild.counts.enemies, 300)
		local unsent = GuildProgress.takeUnsent(data)
		same("nothing left to tell", GuildProgress.takeUnsent(data), nil)
		Rules.give(
			guild,
			{ { person = person(2), valor = unsent.valor, counts = unsent.counts, week = unsent.week, signal = 0 } },
			START
		)
		same("the guild's", guild.weekly.enemies, 300)
		GuildProgress.putBack(data, unsent)
		same("put back", data.guild.unsent.counts.enemies, 300)
		Rules.give(
			guild,
			{ { person = person(99), valor = 50, counts = { enemies = 5 }, week = guild.week, signal = 0 } },
			START
		)
		same("a stranger's don't count", guild.weekly.enemies, 300)
		same("nor their valor", guild.xp, 0)
		local alone = save()
		RewardsProgress.track(alone, "enemies", 300, START)
		same("nothing without a guild", alone.guild.counts.enemies, nil)
	end)

	t.test("daily missions pay once a day", function()
		local data = member()
		same("not yet", (GuildProgress.claimDaily(data, "Signal", true, giveSkin)), nil)
		same("dark", GuildProgress.light(data), true)
		same("lit already", GuildProgress.light(data), false)
		local tokens = data.guild.tokens
		assert(GuildProgress.claimDaily(data, "Signal", true, giveSkin))
		same("tokens", data.guild.tokens, tokens + 10)
		same("valor for the pass", data.guild.valor, 20)
		same("and for the guild", data.guild.unsent.valor, 20)
		same("only once", (GuildProgress.claimDaily(data, "Signal", true, giveSkin)), nil)
		GuildProgress.refresh(data, START + DAY, giveSkin)
		same("a new day", GuildProgress.light(data), true)
		same(
			"the boss's mission hides while he's closed",
			(GuildProgress.claimDaily(data, "Boss", false, giveSkin)),
			nil
		)
		same(
			"no pass valor while it's closed",
			GuildProgress.claimDaily(data, "Signal", false, giveSkin) and data.guild.valor,
			20
		)
	end)

	t.test("weekly missions need the guild and your part", function()
		local guild, data = guildOf(2), member()
		local weekly = Config.WEEKLY[1]
		local goal = Rules.weeklyGoal(weekly, guild.weekSize)
		same("five members' worth at least", goal, weekly.each * Config.WEEKLY_LEAST)
		guild.weekly[weekly.stat] = goal
		same("not your part", (GuildProgress.claimWeekly(data, weekly.id, guild, true, giveSkin)), nil)
		RewardsProgress.track(data, weekly.stat, Rules.weeklyPart(weekly), START)
		assert(GuildProgress.claimWeekly(data, weekly.id, guild, true, giveSkin))
		same("once", (GuildProgress.claimWeekly(data, weekly.id, guild, true, giveSkin)), nil)
		GuildProgress.left(data, START, true)
		GuildProgress.joined(data, "H", 1, START)
		RewardsProgress.track(data, weekly.stat, Rules.weeklyPart(weekly), START)
		same("nor in the next guild", (GuildProgress.claimWeekly(data, weekly.id, guild, true, giveSkin)), nil)
		Rules.refresh(guild, START + WEEK)
		same("a new week starts empty", next(guild.weekly), nil)
		same("its goals are for the members then", guild.weekSize, 2)
	end)

	-- A member with every hero at `level`, and one of them on the team.
	local function commander(level)
		local data = member()
		for heroId in HeroDefinitions do
			data.heroes[heroId] = { level = level, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		end
		data.team = { "ShieldHero" }
		data.teamPresets = { { "ShieldHero" }, { "", "ArrowHero" }, {}, {} }
		return data
	end
	-- The week's place for a length of patrol.
	local function trouble(data, tier)
		for _, offer in Patrols.offers(data.guild.week, data.guild.boards) do
			if offer.tier == tier then
				return offer
			end
		end
		error("no trouble")
	end

	t.test("the city's trouble: one place of each length, a crew for every one", function()
		local seen, moved = {}, 0
		for week = 2900, 3100 do
			local tiers, again, after = {}, Patrols.offers(week, 0), Patrols.offers(week, 1)
			for placeId, offer in Patrols.offers(week, 0) do
				moved += if after[placeId] == nil or after[placeId].tier ~= offer.tier then 1 else 0
				assert(Patrols.place(placeId), placeId)
				seen[placeId], tiers[offer.tier] = true, true
				for index, want in offer.wants do
					same("the same for everyone", want.name, again[placeId].wants[index].name)
				end
			end
			same("lengths", #tiers, #Config.PATROLS)
		end
		assert(moved > 201 * #Config.PATROLS * 0.7, `a refresh brings other places: {moved}`)
		for _, place in Config.PLACES do
			assert(seen[place.id], `{place.id} gets its turn`)
			same(`{place.id}'s goods`, #Config.PATROL_GOODS[place.goods], #Config.PATROLS)
		end
		local data = commander(50)
		for week = 2900, 2960 do
			for _, offer in Patrols.offers(week, week % 2) do
				local crew = Patrols.pick(offer, data, START)
				same("a whole crew", #crew, Config.PATROLS[offer.tier].heroes)
				same("with everything asked for", Patrols.share(offer, crew, data.heroes), 100)
				assert(not table.find(crew, "ShieldHero") and not table.find(crew, "ArrowHero"), "the teams stay")
			end
		end
	end)

	t.test("a patrol goes out, comes back and pays once", function()
		local data = commander(50)
		local offer = trouble(data, 4)
		local crew = Patrols.pick(offer, data, START)
		same("not this week's place", (GuildProgress.sendPatrol(data, "Nowhere", crew, 1, START)), false)
		same("too few", (GuildProgress.sendPatrol(data, offer.place, { crew[1] }, 1, START)), false)
		same(
			"twice the same",
			(GuildProgress.sendPatrol(data, offer.place, { crew[1], crew[1], crew[2], crew[3] }, 1, START)),
			false
		)
		same("nothing happened", #data.guild.patrols, 0)
		same("off they go", (GuildProgress.sendPatrol(data, offer.place, crew, 1, START)), true)
		same("not twice", (GuildProgress.sendPatrol(data, offer.place, crew, 1, START)), false)
		local ends = START + 8 * 3600
		same("home in 8 hours", Patrols.awayUntil(data.guild.patrols, crew[1], START), ends)
		same("too early", (GuildProgress.collectPatrol(data, offer.place, true, ends - 1, giveSkin, giveXp)), nil)
		same("no dot yet", Claims.waiting(data.guild, nil, true, ends - 1).patrols, 0)
		same("the dot", Claims.waiting(data.guild, nil, true, ends).patrols, 1)
		same("home before anyone collects", Patrols.awayUntil(data.guild.patrols, crew[1], ends), nil)
		local tokens, gems, valor = data.guild.tokens, data.gems, data.guild.valor
		local prize = GuildProgress.collectPatrol(data, offer.place, true, ends, giveSkin, giveXp)
		same("tokens", data.guild.tokens - tokens, prize.tokens)
		same("400,000 gems", data.gems - gems, 400_000)
		same("valor", data.guild.valor - valor, Config.PATROLS[4].valor)
		-- 28,000 XP from level 50: 26,000 for five levels and part of the next 5,500.
		same("levels up", data.heroes[crew[1]].level, 55)
		same("and the rest", data.heroes[crew[4]].xp, 2000)
		same("once", (GuildProgress.collectPatrol(data, offer.place, true, ends, giveSkin, giveXp)), nil)
		same("quiet there this week", (GuildProgress.sendPatrol(data, offer.place, crew, 1, ends)), false)
	end)

	t.test("what a crew misses costs loot", function()
		local data = commander(50)
		local offer = trouble(data, 2)
		local role
		for _, want in offer.wants do
			role = if want.kind == "Role" then want.name else role
		end
		local crew = {}
		for _, heroId in Patrols.spare(data, START) do
			if HeroDefinitions[heroId].role ~= role and #crew < 2 then
				table.insert(crew, heroId)
			end
		end
		same("the class is missing", Patrols.share(offer, crew, data.heroes), 80)
		data.heroes[crew[1]].level = 19
		same("and a level", Patrols.share(offer, crew, data.heroes), 60)
		local whole, part = Patrols.prize("Bank", 1, 100), Patrols.prize("Bank", 1, 60)
		same("all of it", whole.gems, 75_000)
		same("60 percent", part.gems, 45_000)
		same("the place's own goods too", Patrols.prize("Park", 1, 60).eggs, 2)
		same("hero XP stays whole", part.heroXp, whole.heroXp)
	end)

	t.test("what patrols pay is the owner's: 400,000 gems for 8 hours, 600,000 for VIPs", function()
		local last = 0
		for tier, patrol in Config.PATROLS do
			assert(patrol.gems > last, `tier {tier} pays more than the one before`)
			last = patrol.gems
			for _, place in Config.PLACES do
				same(`{place.id}'s gems`, Patrols.prize(place.id, tier, 100).gems, patrol.gems)
			end
		end
		same("the shortest", Config.PATROLS[1].gems, 75_000)
		same("the longest", Config.PATROLS[4].gems, 400_000)
		same("the VIPs'", Config.PATROLS[5].gems, 600_000)
		same("its hours", Config.PATROLS[5].hours, 8)
		same("only that one is for VIPs", #Config.PATROLS == 5 and Patrols.forVips(4), false)
		same("and that one is", Patrols.forVips(5), true)
	end)

	t.test("the VIPs' patrol is only theirs, beside all the others", function()
		local data = commander(50)
		local offer = trouble(data, 5)
		local crew = Patrols.pick(offer, data, START)
		local sent, why = GuildProgress.sendPatrol(data, offer.place, crew, 8, START)
		same("not without the pass", sent, false)
		same("and says so", why, "THIS PATROL IS FOR VIPS")
		data.passes.VIP = "Bought"
		for tier = 1, 2 do
			local other = trouble(data, tier)
			local some = Patrols.pick(other, data, START)
			same("the usual two", (GuildProgress.sendPatrol(data, other.place, some, 1, START)), true)
		end
		crew = Patrols.pick(offer, data, START)
		same("a VIP's goes too", (GuildProgress.sendPatrol(data, offer.place, crew, 1, START)), true)
		same("counted apart", Patrols.out(data.guild.patrols, false), 2)
		same("their own", Patrols.out(data.guild.patrols, true), 1)
		local gems, valor = data.gems, data.guild.valor
		local ends = START + 8 * 3600
		assert(GuildProgress.collectPatrol(data, offer.place, true, ends, giveSkin, giveXp))
		same("600,000 gems", data.gems - gems, 600_000)
		same("the pass can't be bought with it", data.guild.valor, valor)
		same("once a week", (GuildProgress.sendPatrol(data, offer.place, crew, 1, ends)), false)
		-- One at a time, also after a refresh; and one that's out comes home if the pass goes.
		same("a new board", GuildProgress.newBoard(data), true)
		offer = trouble(data, 5)
		crew = Patrols.pick(offer, data, ends)
		same("out again", (GuildProgress.sendPatrol(data, offer.place, crew, 1, ends)), true)
		data.passes.VIP = nil
		assert(GuildProgress.collectPatrol(data, offer.place, true, ends + 8 * 3600, giveSkin, giveXp))
	end)

	t.test("new places once a week, for free", function()
		local data = commander(50)
		local week = Rules.clock(START).week
		local function left()
			return select(2, Patrols.board(data.guild, week))
		end
		same("one a week", Config.PATROL_REFRESHES, 1)
		same("one left", left(), 1)
		local first = trouble(data, 1)
		same("out", (GuildProgress.sendPatrol(data, first.place, Patrols.pick(first, data, START), 1, START)), true)
		local long = trouble(data, 4)
		same("two", (GuildProgress.sendPatrol(data, long.place, Patrols.pick(long, data, START), 1, START)), true)
		local home = START + 3600
		assert(GuildProgress.collectPatrol(data, first.place, true, home, giveSkin, giveXp))
		same("refreshed", GuildProgress.newBoard(data), true)
		same("none left", left(), 0)
		same("only once", GuildProgress.newBoard(data), false)
		same("who's out stays out", #data.guild.patrols, 1)
		same("and still pays", Patrols.at(data.guild.patrols, long.place) ~= nil, true)
		local again = trouble(data, 1)
		same(
			"the short one again",
			(GuildProgress.sendPatrol(data, again.place, Patrols.pick(again, data, home), 1, home)),
			true
		)
		GuildProgress.refresh(data, START + DAY, giveSkin)
		same("not by the day", GuildProgress.newBoard(data), false)
		same("saved", GuildProgress.normalize(data.guild).boards, 1)
		GuildProgress.refresh(data, START + WEEK, giveSkin)
		same("Monday brings it back", data.guild.boards, 0)
		week += 1
		same("one left again", left(), 1)
	end)

	t.test("patrols at once, calling one home, and a new week", function()
		local data = commander(50)
		local function send(tier, level, now)
			local offer = trouble(data, tier)
			return (GuildProgress.sendPatrol(data, offer.place, Patrols.pick(offer, data, now), level, now))
		end
		same("one", send(1, 1, START), true)
		same("two", send(2, 1, START), true)
		same("three needs guild level 4", send(3, 3, START), false)
		same("three", send(3, 4, START), true)
		same("four needs level 8", send(4, 7, START), false)
		local first = trouble(data, 1).place
		same("called home", GuildProgress.recallPatrol(data, first, START + 60), true)
		same("without loot", (GuildProgress.collectPatrol(data, first, true, START + DAY, giveSkin, giveXp)), nil)
		same("and out again", send(1, 4, START + 60), true)
		same("too late to call", GuildProgress.recallPatrol(data, first, START + 2 * 3600), false)
		GuildProgress.refresh(data, START + DAY, giveSkin)
		same("the next day they're still done", data.guild.sent[first], true)
		GuildProgress.refresh(data, START + WEEK, giveSkin)
		same("a new week's places are open", next(data.guild.sent), nil)
		same("last week's patrols wait", #data.guild.patrols, 3)
		GuildProgress.left(data, START + WEEK, true)
		same("also without a guild", #data.guild.patrols, 3)
		-- Saved and loaded, with what doesn't belong there.
		local saved = data.guild.patrols
		table.insert(saved, { place = "Nowhere", tier = 1, heroes = {}, ends = 5, share = 100 })
		table.insert(saved, { place = saved[1].place, tier = 9, heroes = "x", ends = 5, share = 100 })
		table.insert(saved, "?")
		same("only real ones load", #GuildProgress.normalize(data.guild).patrols, 3)
		same("an old save has none", #GuildProgress.normalize({}).patrols, 0)
	end)

	t.test("heroes on patrol fight on, and heroes on the teams can go", function()
		local data = commander(50)
		local offer = trouble(data, 1)
		local best = Progress.bestTeam(data)
		same("both on the team", Progress.setTeam(data, { best[1], best[2] }), true)
		same("off they go", (GuildProgress.sendPatrol(data, offer.place, { best[1], best[2] }, 1, START)), true)
		same("still on it", data.team[1], best[1])
		-- The teams go by the real clock.
		data.guild.patrols[1].ends = require(S.Arena.ArenaClock).now() + 3600
		same("picked as before", table.concat(Progress.bestTeam(data), " "), table.concat(best, " "))
		same("for EQUIP BEST too", table.find(Progress.equipBest(data, data.team), best[1]) ~= nil, true)
		same("can join a team", Progress.setTeam(data, { best[2], best[1] }), true)
		same("and the saved ones", Progress.setTeams(data, { { best[1] }, { best[2] }, {}, {} }, 1), true)
		same("in every tab", data.teamPresets[2][1], best[2])
		same("not free for a second patrol", table.find(Patrols.spare(data, START), best[1]), nil)
		local sent, why = GuildProgress.sendPatrol(data, trouble(data, 2).place, { best[1], best[3] }, 1, START)
		same("one patrol at a time", sent, false)
		same("and says so", why, "THAT HERO IS ON ANOTHER PATROL")
	end)

	t.test("guild level rewards once ever, and only for who helped", function()
		local guild, data = guildOf(1), member()
		guild.xp = Config.LEVEL_STEP * 3
		same("a newcomer", (GuildProgress.claimMilestone(data, 2, guild, giveSkin)), nil)
		data.guild.given = Config.MILESTONE_VALOR
		assert(GuildProgress.claimMilestone(data, 2, guild, giveSkin))
		same("once", (GuildProgress.claimMilestone(data, 2, guild, giveSkin)), nil)
		same("not reached", (GuildProgress.claimMilestone(data, 5, guild, giveSkin)), nil)
		GuildProgress.left(data, START, true)
		GuildProgress.joined(data, "H", 1, START)
		data.guild.given = Config.MILESTONE_VALOR
		same("nor in another guild", (GuildProgress.claimMilestone(data, 2, guild, giveSkin)), nil)
	end)

	t.test("the pass", function()
		local data = member()
		data.guild.valor = Config.TIER_VALOR * 2 + 5
		same("tier 1", GuildProgress.claimTier(data, "free", 1, giveSkin).gems, 5000)
		same("once", (GuildProgress.claimTier(data, "free", 1, giveSkin)), nil)
		same("tier 3 isn't reached", (GuildProgress.claimTier(data, "free", 3, giveSkin)), nil)
		same("elite is locked", (GuildProgress.claimTier(data, "paid", 1, giveSkin)), nil)
		same("elite", GuildProgress.unlockElite(data), true)
		same("elite twice", GuildProgress.unlockElite(data), false)
		same("now it opens", GuildProgress.claimTier(data, "paid", 1, giveSkin).mythicTokens, 2)
		for _, bad in { 0, 31, 1.5, "1", -1 } do
			same(`tier {bad}`, (GuildProgress.claimTier(data, "free", bad, giveSkin)), nil)
		end
		same("a row that isn't one", (GuildProgress.claimTier(data, "gold", 1, giveSkin)), nil)
		same("two left", Claims.passWaiting(data.guild), 2)
		assert(GuildProgress.claimPass(data, giveSkin))
		same("none left", Claims.passWaiting(data.guild), 0)
		same("nothing more", (GuildProgress.claimPass(data, giveSkin)), nil)
	end)

	t.test("the last tier takes 22 times what another does", function()
		local function at(valor, tier, into, need)
			local a, b, c = Claims.tier(valor)
			same(`tier at {valor}`, a, tier)
			same(`into it at {valor}`, b, into)
			same(`needed at {valor}`, c, need)
		end
		same("the whole pass", Claims.FULL_VALOR, 5100)
		at(0, 0, 0, 100)
		at(2799, 27, 99, 100)
		at(2899, 28, 99, 100)
		at(2900, 29, 0, 2200)
		at(5099, 29, 2199, 2200)
		at(5100, 30, 0, 100)
		at(5150, 30, 50, 100)
		local data = member()
		data.guild.valor = 5099
		same("tier 30 isn't there a point early", (GuildProgress.claimTier(data, "free", 30, giveSkin)), nil)
		same("no extras yet", Claims.extras(data.guild), 0)
		data.guild.valor = 5300
		same("two extras", Claims.extras(data.guild), 2)
	end)

	t.test("ELITE: a fifth more VALOR, on their own pass only", function()
		same("the share is the config's", Config.ELITE_VALOR, 20)
		local amounts = { Config.WEEKLY_VALOR, Config.FIGHT_VALOR }
		for _, daily in Config.DAILY do
			table.insert(amounts, daily.valor)
		end
		for _, patrol in Config.PATROLS do
			table.insert(amounts, patrol.valor)
		end
		for _, valor in amounts do
			same(`{valor} VALOR's part is whole`, valor * Config.ELITE_VALOR % 100, 0)
		end
		local function fought(elite: boolean)
			local data = member()
			data.guild.elite = elite
			local base = data.guild.valor
			local _, valor = GuildProgress.fightOver(data, data.guild.id, 1000, START, giveSkin)
			local part = data.guild
			return `pass {part.valor - base}, given {part.given}, guild {part.unsent.valor}, said {valor}`
		end
		same("without it", fought(false), "pass 15, given 15, guild 15, said 15")
		same("with it", fought(true), "pass 18, given 15, guild 15, said 15")
	end)

	t.test("ELITE: what's theirs at once and what comes later", function()
		local now = Claims.rowSum("paid", 1, 25, 1)
		same("gems up to 25", now.gems, 130_000)
		same("no skin yet", now.skin, nil)
		local later = Claims.rowSum("paid", 26, 30, 1)
		same("the skin at 30", later.skin, Config.SEASONS[1].skin)
		same("nothing for no tier", next(Claims.rowSum("paid", 1, 0, 1) :: any), nil)
		-- And that's what buying it at tier 25 leaves to claim.
		local data = member()
		data.guild.valor = 2500
		GuildProgress.claimPass(data, giveSkin)
		GuildProgress.unlockElite(data)
		same("25 rewards wait", Claims.passWaiting(data.guild), 25)
		local prize = GuildProgress.claimPass(data, giveSkin)
		same("the same gems", prize.gems, now.gems)
		same("the same Mythic tokens", prize.mythicTokens, now.mythicTokens)
	end)

	t.test("tier 30: the free row has the hero, ELITE his skin", function()
		same("season 1's hero", Config.SEASONS[1].hero, "DarkBolt")
		local data = member()
		data.guild.valor = Claims.FULL_VALOR
		same("he comes free", GuildProgress.claimTier(data, "free", 30, giveSkin).hero, "DarkBolt")
		same("sealed in the bag", data.heroItems.DarkBolt.earned, 1)
		same("the skin is ELITE's", (GuildProgress.claimTier(data, "paid", 30, giveSkin)), nil)
		GuildProgress.unlockElite(data)
		same("with ELITE", GuildProgress.claimTier(data, "paid", 30, giveSkin).skin, "DarkBoltSecret")
		same("given", given[#given], "DarkBoltSecret")
		same("the skin is his", SkinDefinitions.DarkBoltSecret.hero, "DarkBolt")
	end)

	t.test("Dark Bolt only comes from guilds", function()
		local SummonConfig = require(F.Summon.SummonConfig)
		local SummonOdds = require(F.Summon.SummonOdds)
		assert(HeroDefinitions.DarkBolt.elsewhere, "his text says where")
		local function search(value, seen)
			if value == "DarkBolt" then
				return true
			elseif typeof(value) ~= "table" or seen[value] then
				return false
			end
			seen[value] = true
			for key, inner in value do
				if key == "DarkBolt" or search(inner, seen) then
					return true
				end
			end
			return false
		end
		same("no pool has him", search(SummonOdds, {}), false)
		same("nor a banner", search(SummonConfig, {}), false)
	end)

	t.test("a season's skin and hero without art wait", function()
		local special = Config.SEASONS[1]
		local hero, skin = special.hero, special.skin
		special.hero, special.skin = "NobodyYet", "NothingYet"
		local ok, err = pcall(function()
			local data = member()
			GuildProgress.unlockElite(data)
			data.guild.valor = Claims.FULL_VALOR
			same("the hero", (GuildProgress.claimTier(data, "free", 30, giveSkin)), nil)
			local prize = GuildProgress.claimPass(data, giveSkin)
			same("not in claim all", prize.hero, nil)
			same("they still wait", Claims.passWaiting(data.guild), 2)
			GuildProgress.refresh(data, START + 4 * WEEK, giveSkin)
			same("the season's end owes the skin", data.guild.owedSkins[1], "NothingYet")
			same("and the hero", data.guild.owedHeroes[1], "NobodyYet")
			same("a new pass", data.guild.valor, 0)
			same("elite is over", data.guild.elite, false)
			-- Their art arrives.
			data.guild.owedSkins, data.guild.owedHeroes = { skin }, { hero }
			GuildProgress.refresh(data, START + 4 * WEEK, giveSkin)
			same("the skin comes", given[#given], skin)
			same("the hero comes sealed", data.heroItems[hero].earned, 1)
			same("nothing owed", #data.guild.owedSkins + #data.guild.owedHeroes, 0)
		end)
		special.hero, special.skin = hero, skin
		assert(ok, err)
	end)

	t.test("the bag's odds are the owner's", function()
		local GearDefinitions = require(F.Gear.GearDefinitions)
		local bag = GuildBag.byId.SilentKingsBag
		same("season 1's bag", GuildBag.of(1), bag)
		local want = { ["0.05%"] = 1, ["0.3%"] = 1, ["3%"] = 3, ["8%"] = 1, ["10%"] = 3, ["20%"] = 1, ["32.65%"] = 1 }
		for _, drop in bag.drops do
			local said = GuildBag.percent(drop)
			assert(want[said], `nothing has {said}`)
			want[said] -= 1
			local rarity = drop.gear and GearDefinitions[drop.gear].rarity
			if said == "0.05%" then
				same("him", drop.hero, "DarkBolt")
			elseif said == "0.3%" then
				same("the Secret", rarity, "Secret")
			elseif said == "3%" then
				same("a Mythic", rarity, "Mythic")
			elseif said == "10%" then
				same("a Legendary", rarity, "Legendary")
			elseif said == "8%" then
				same("a Mythic token", drop.mythicTokens, 1)
			elseif said == "20%" then
				same("emblem tokens", drop.emblemTokens, 100)
			else
				same("ore", drop.ore, 2000)
			end
		end
		for said, left in want do
			same(`all of the {said}`, left, 0)
		end
		-- The roll keeps to them: 200,000 bags, each within five standard deviations.
		local rolls, counts, rng = 200000, {}, Random.new(7)
		for _ = 1, rolls do
			local drop = GuildBag.roll(bag, rng)
			counts[drop] = (counts[drop] or 0) + 1
		end
		for _, drop in bag.drops do
			local chance = drop.weight / Config.BAG_WHOLE
			local off = math.abs((counts[drop] or 0) - rolls * chance)
			assert(off <= 5 * math.sqrt(rolls * chance * (1 - chance)), `{GuildBag.percent(drop)}: {counts[drop]}`)
		end
	end)

	t.test("opening bags gives each thing once", function()
		local data = member()
		data.guild.bags.SilentKingsBag = 300
		data.settings.autoSell = nil
		local ore, emblems, mythic = data.ore, data.emblemTokens, data.mythicTokens
		local bag, rng = GuildBag.byId.SilentKingsBag, Random.new(3)
		local opened, gear = 0, 0
		for _ = 1, 30 do
			local got = GuildBags.open(data, "SilentKingsBag", 999, rng)
			same("ten at most", #got.got, Config.BAG_OPEN_MOST)
			for _, one in got.got do
				local drop = bag.drops[one.drop]
				opened += 1
				ore += drop.ore or 0
				emblems += drop.emblemTokens or 0
				mythic += drop.mythicTokens or 0
				gear += if drop.gear and one.soldGems == 0 then 1 else 0
			end
			same("left", got.left, 300 - opened)
			-- Room for the next ones.
			gear -= #data.gear
			table.clear(data.gear)
		end
		same("every bag", data.guild.bags.SilentKingsBag, nil)
		same("ore", data.ore, ore)
		same("emblem tokens", data.emblemTokens, emblems)
		same("mythic tokens", data.mythicTokens, mythic)
		same("gear", gear, 0)
		local none, reason = GuildBags.open(data, "SilentKingsBag", 1, rng)
		same("none left", none, nil)
		same("why", reason, "NO BAGS TO OPEN")
	end)

	t.test("a bag the server shouldn't open stays shut", function()
		local data = member()
		data.guild.bags.SilentKingsBag = 2
		local rng = Random.new(1)
		for _, bad in { "Nope", 5, "CosmicLootBag" } do
			same(`bag {bad}`, (GuildBags.open(data, bad, 1, rng)), nil)
		end
		for _, bad in { "1", 0 / 0, {} } do
			same("a count that isn't one", (GuildBags.open(data, "SilentKingsBag", bad, rng)), nil)
		end
		same("still two", data.guild.bags.SilentKingsBag, 2)
		same("below one is one", #GuildBags.open(data, "SilentKingsBag", -5, rng).got, 1)
		-- No room for gear: it stays, whatever is in it.
		for index = 1, Passes.gearBag(data) do
			data.gear[index] = { id = index, gearId = "Shoutbreaker", hero = "", quality = 0.5, level = 0 }
		end
		local none, reason = GuildBags.open(data, "SilentKingsBag", 1, rng)
		same("full", none, nil)
		same("why", reason, "YOUR GEAR BAG IS FULL")
		same("still there", data.guild.bags.SilentKingsBag, 1)
	end)

	t.test("rewards give the season's bag, and the shop three a week", function()
		local data = member()
		local clock = Rules.clock(START)
		data.guild.tokens = 1000
		for _ = 1, 3 do
			same("bought", GuildProgress.buy(data, "Bag", clock, giveSkin, false).bags, 1)
		end
		same("three bags", data.guild.bags.SilentKingsBag, 3)
		same("sold out", (GuildProgress.buy(data, "Bag", clock, giveSkin, false)), nil)
		local other = member()
		other.guild.tokens = 1000
		local none, reason = GuildProgress.buy(other, "Bag", clock, giveSkin, true)
		same("not where paid random items are restricted", none, nil)
		same("why", reason, "NOT AVAILABLE IN YOUR REGION")
		same("no tokens gone", other.guild.tokens, 1000)
		assert(GuildProgress.buy(other, "Egg", clock, giveSkin, true), "the rest is still sold there")
		for tier, prize in Config.ELITE do
			same(`ELITE's tier {tier} holds nothing random`, prize.bags, nil)
		end
	end)

	t.test("bags are traded like the World Bosses'", function()
		local Tradeable = require(F.Auction.Tradeable)
		local Trade = require(S.Trade.TradeInventory)
		local from, to = member(), member()
		from.guild.bags.SilentKingsBag = 5
		local item
		for _, one in Tradeable.list(from, false) do
			item = if one.id == "SilentKingsBag" then one else item
		end
		same("listed", item and item.count, 5)
		same("named", (Tradeable.describe(item)), "Silent King's Bag")
		item.count = 2
		Trade.take(from, item)
		Trade.grant(to, item, true)
		same("three left", from.guild.bags.SilentKingsBag, 3)
		same("two there", to.guild.bags.SilentKingsBag, 2)
		same("not among the World Bosses'", to.worldBoss.bags.SilentKingsBag, nil)
	end)

	t.test("the guild race: everyone's damage, week by week", function()
		local guild = guildOf(2)
		local week = Rules.clock(START).week
		Rules.hit(guild, 1, -1, 300, START)
		Rules.hit(guild, 2, -1, 200, START + DAY)
		same("both of them", guild.race.dealt, 500)
		same("on the card", Rules.card(guild).raced, 500)
		Rules.refresh(guild, START + WEEK)
		same("a new race", guild.race.dealt, 0)
		same("this week's", guild.race.week, week + 1)
		same("the last one is kept", guild.race.lastDealt, 500)
		same("whose week", guild.race.lastWeek, week)
		same("a guild from before races", Rules.clean({ id = "X", name = "Old", members = {} }) == nil, false)
	end)

	t.test("the race's prizes are the owner's table", function()
		local want = {
			{ "#1", 30, 20, 1_000_000, 400 },
			{ "#2", 28, 18, 875_000, 375 },
			{ "#3", 25, 16, 750_000, 350 },
			{ "#4-10", 20, 12, 500_000, 300 },
			{ "TOP 10%", 12, 6, 250_000, 150 },
			{ "TOP 25%", 6, 3, 120_000, 75 },
			{ "TOP 50%", 4, 2, 60_000, 50 },
			{ "ALL", 2, 1, 25_000, 40 },
		}
		same("rows", #Config.RACE, #want)
		for index, row in want do
			local race = Config.RACE[index]
			same("name", race.name, row[1])
			same("bags", race.prize.bags, row[2])
			same("Mythic tokens", race.prize.mythicTokens, row[3])
			same("gems", race.prize.gems, row[4])
			same("guild tokens", race.prize.tokens, row[5])
		end
	end)

	t.test("which row a guild gets", function()
		for _, case in
			{
				{ 1, 10, 1 },
				{ 2, 10, 2 },
				{ 3, 10, 3 },
				{ 4, 10, 4 },
				{ 10, 100, 4 },
				{ 11, 10, 5 },
				{ 11, 25, 6 },
				{ 100, 100, 8 },
				{ 0, 10, 5 },
				{ 0, 25, 6 },
				{ 0, 50, 7 },
				{ 0, 100, 8 },
				{ 0, 0, 8 },
			}
		do
			same(`place {case[1]}, best {case[2]}%`, Rules.raceRow(case[1], case[2]), case[3])
		end
		-- 2,000 guilds, the first with 2,000 damage and the last with 1.
		local list = {}
		for index = 1, 2000 do
			list[index] = { id = `G{index}`, dealt = 2001 - index }
		end
		local standings = Rules.standings(list, 5, true)
		same("counted", standings.guilds, 2000)
		same("known one by one", #standings.places, Config.RACE_PLACES)
		local function row(index)
			return Rules.raceRow(Rules.standing(standings, `G{index}`, 2001 - index))
		end
		for _, case in
			{
				{ 1, 1 },
				{ 2, 2 },
				{ 3, 3 },
				{ 4, 4 },
				{ 10, 4 },
				{ 11, 5 },
				{ 100, 5 },
				{ 101, 5 },
				{ 200, 5 },
				{ 201, 6 },
				{ 500, 6 },
				{ 501, 7 },
				{ 1000, 7 },
				{ 1001, 8 },
				{ 2000, 8 },
			}
		do
			same(`guild {case[1]}`, row(case[1]), case[2])
		end
		-- 40 guilds: the first ten have their places, and behind them the share counts, known place or not.
		standings = Rules.standings(table.move(list, 1, 40, 1, {}), 5, true)
		for _, case in { { 4, 4 }, { 10, 4 }, { 11, 7 }, { 20, 7 }, { 21, 8 }, { 40, 8 } } do
			same(`guild {case[1]} of 40`, row(case[1]), case[2])
		end
		-- Few guilds: a place is always worth at least as much as the share.
		standings = Rules.standings({ { id = "A", dealt = 9 } }, 5, true)
		same("alone", Rules.raceRow(Rules.standing(standings, "A", 9)), 1)
		same("nobody", #Rules.standings({}, 5, true).places, 0)
	end)

	t.test("one server counts a race, the others read it", function()
		local now = START
		local function clock()
			return now
		end
		local backend = Store.standIn()
		local counts = 0
		local everyone = backend.everyone
		backend.everyone = function(week)
			counts += 1
			return everyone(week)
		end
		local one, two = Store.new(backend, clock), Store.new(backend, clock)
		local week = Rules.clock(START).week
		for index = 1, 3 do
			backend.setRaced(week, `R{index}`, index * 100)
		end
		local going = Store.standings(one, week, false)
		same("the most first", table.concat(going.places, " "), "R3 R2 R1")
		same("still going", going.final, false)
		same("read by the other", table.concat(Store.standings(two, week, false).places, " "), "R3 R2 R1")
		same("counted once", counts, 1)
		backend.setRaced(week, "R1", 1000)
		now = Config.FIRST_MONDAY + WEEK + Config.RACE_SETTLE + 60
		local place, share = Store.placed(two, week, "R1")
		same("the last count is a new one", place, 1)
		same("its row", Rules.raceRow(place, share), 1)
		same("the first server's too", (Store.placed(one, week, "R3")), 2)
		same("one last count for both", counts, 2)
	end)

	t.test("a race pays who fought in it, once, also weeks later", function()
		local now = START
		local store = Store.new(Store.standIn(), function()
			return now
		end)
		local week = Rules.clock(START).week
		for index, dealt in { 900, 500, 700 } do
			local guild = Rules.new(`R{index}`, `Racer {index}`, Banners.DEFAULT, person(index), START)
			assert(Store.create(store, guild) == nil)
			assert(Store.change(store, guild.id, function(target, at)
				return Rules.hit(target, index, -1, dealt, at)
			end))
		end
		task.wait()
		same("the most first", table.concat(Store.top(store, week), " "), "R1 R3 R2")
		local data = member()
		for _ = 1, Config.RACE_FIGHTS do
			GuildProgress.fightOver(data, "R3", 100, START, giveSkin)
		end
		same("counted", Claims.raceFights(data.guild, "R3", week), Config.RACE_FIGHTS)
		same("not over", #GuildProgress.racesOver(data, START + 6 * DAY), 0)
		local monday = Config.FIRST_MONDAY + WEEK
		same("not until the last damage is in", #GuildProgress.racesOver(data, monday + 60), 0)
		now = monday + 3 * WEEK
		local over = GuildProgress.racesOver(data, now)
		same("over", #over, 1)
		same("their guild", table.concat(over[1].guilds, " "), "R3")
		local place, share = Store.placed(store, over[1].week, over[1].guilds[1])
		same("second", place, 2)
		same("a prize", GuildProgress.raceOver(data, week, place, share), true)
		same("looked up once", #GuildProgress.racesOver(data, now), 0)
		same("the dot", Claims.waiting(data.guild, nil, true, now).boss, 1)
		local again = GuildProgress.normalize(data.guild)
		same("saved", again.won[1].place, 2)
		local prize, won = GuildProgress.claimRace(data, giveSkin)
		same("its row", won.name, "#2")
		same("28 bags", prize.bags, 28)
		same("in the bag", data.guild.bags.SilentKingsBag, 28)
		same("once", (GuildProgress.claimRace(data, giveSkin)), nil)
		-- Too few fights: nothing.
		local lazy = member()
		GuildProgress.fightOver(lazy, "R1", 100, START, giveSkin)
		local none = GuildProgress.racesOver(lazy, now)[1]
		same("no guild fought enough for", #none.guilds, 0)
		same("no prize", GuildProgress.raceOver(lazy, week, nil), false)
		same("and it's gone", #lazy.guild.races, 0)
	end)

	t.test("no damage is left out of a race", function()
		local now = START
		local store = Store.new(Store.standIn(), function()
			return now
		end)
		local sent = {}
		local setRaced = store.backend.setRaced
		store.backend.setRaced = function(week, id, dealt)
			table.insert(sent, dealt or 0)
			setRaced(week, id, dealt)
		end
		assert(Store.create(store, guildOf(1)) == nil)
		local function hit(amount)
			assert(Store.change(store, "G", function(guild, at)
				return Rules.hit(guild, 1, -1, amount, at)
			end))
			task.wait()
		end
		hit(100)
		same("the first goes at once", sent[#sent], 100)
		now += 5
		hit(50)
		same("the next waits", #sent, 1)
		Store.finish(store)
		task.wait()
		same("a closing server sends it", sent[#sent], 150)
		-- An older sum never replaces a newer one.
		store.backend.setRaced(Rules.clock(now).week, "G", 90)
		same("still there", Store.top(store, Rules.clock(now).week)[1], "G")
	end)

	t.test("the end of a season pays what wasn't claimed", function()
		local data = member()
		data.guild.valor = Config.TIER_VALOR
		local gems = data.gems
		GuildProgress.refresh(data, START + 4 * WEEK, giveSkin)
		same("tier 1's gems", data.gems, gems + 5000)
		GuildProgress.refresh(data, START, giveSkin)
		same("a clock behind changes nothing", data.guild.season, -2)
	end)

	t.test("the shop", function()
		local data = member()
		local clock = Rules.clock(START)
		same("no tokens", (GuildProgress.buy(data, "Egg", clock, giveSkin)), nil)
		data.guild.tokens = 1000
		local eggs, eggItem = data.eggs, nil
		for _, item in Config.SHOP do
			eggItem = if item.id == "Egg" then item else eggItem
		end
		for _ = 1, 5 do
			assert(GuildProgress.buy(data, "Egg", clock, giveSkin))
		end
		same("eggs", data.eggs, eggs + 5)
		same("sold out", (GuildProgress.buy(data, "Egg", clock, giveSkin)), nil)
		same("paid", data.guild.tokens, 600)
		same("not an item", (GuildProgress.buy(data, "Nope", clock, giveSkin)), nil)
		same("back on Monday", Claims.left(data.guild, eggItem, GuildProgress.refresh(data, START + WEEK, giveSkin)), 5)
	end)

	t.test("the boss's HP goes on into the next level", function()
		local guild = guildOf(2)
		same("level 2 has more", Rules.bossHp(2), math.floor(Config.BOSS_HP * Config.BOSS_GROWTH))
		assert(Rules.hit(guild, 1, -1, Config.BOSS_HP - 1, START))
		same("1 HP left", guild.boss.hp, 1)
		assert(Rules.hit(guild, 2, -1, 101, START))
		same("level 2", guild.boss.level, 2)
		same("100 of it over", guild.boss.hp, Rules.bossHp(2) - 100)
		same("a stranger", (Rules.hit(guild, 3, -1, 100, START)), false)
		same("another season", (Rules.hit(guild, 1, -2, 100, START)), false)
		Rules.refresh(guild, START + 4 * WEEK)
		same("a new season", guild.boss.level, 1)
		same("their damage too", Rules.member(guild, 1).dealt, 0)
	end)

	t.test("crates for who hit him, and only for their time here", function()
		local guild = guildOf(1)
		guild.boss.level = 6
		local data = save()
		GuildProgress.joined(data, "G", 4, START)
		same("none before a hit", Claims.crates(data.guild, guild), 0)
		GuildProgress.dealt(data, 10)
		same("levels 4 and 5", Claims.crates(data.guild, guild), 2)
		local prize = GuildProgress.claimCrates(data, guild, giveSkin)
		same("the 5th has a bag", prize.bags, 1)
		same("once", (GuildProgress.claimCrates(data, guild, giveSkin)), nil)
	end)

	t.test("three fights a day, more with the perk", function()
		local data = member()
		for _ = 1, 3 do
			same("a fight", GuildProgress.startFight(data), true)
		end
		same("no more", GuildProgress.startFight(data), false)
		data.guild.perks.Fights = 2
		same("two more", GuildProgress.fightsLeft(data), 2)
		local prize, valor, best = GuildProgress.fightOver(data, "G", 500, START, giveSkin)
		same("tokens", prize.tokens, Config.FIGHT_PRIZE.tokens)
		same("valor", valor, Config.FIGHT_VALOR)
		same("a best", best, true)
		same("counts for the mission", data.guild.counts.guildFights, 1)
		same("no damage pays nothing", (GuildProgress.fightOver(data, "G", 0, START, giveSkin)), nil)
		GuildProgress.refresh(data, START + DAY, giveSkin)
		same("a new day", GuildProgress.fightsLeft(data), 5)
	end)

	t.test("boss tickets: used after the day's fights, and back if a fight never ends", function()
		local data = member()
		data.guild.tickets = 2
		for _ = 1, 3 do
			GuildProgress.startFight(data)
			GuildProgress.fightEnded(data)
		end
		same("the day's fights first", data.guild.tickets, 2)
		same("then a ticket", GuildProgress.startFight(data), true)
		same("one is gone", data.guild.tickets, 1)
		same("the day's stay used", data.guild.fights, 3)
		-- The server goes down in the middle of it: the next one reads the save and gives it back, once.
		data.guild = GuildProgress.normalize(data.guild)
		GuildProgress.returnFight(data)
		GuildProgress.returnFight(data)
		same("it's back", data.guild.tickets, 2)
		same("and not as one of the day's", data.guild.fights, 3)
		GuildProgress.startFight(data)
		GuildProgress.fightEnded(data)
		GuildProgress.returnFight(data)
		same("a fight that ended is spent", data.guild.tickets, 1)
		GuildProgress.startFight(data)
		GuildProgress.fightEnded(data)
		same("none left", GuildProgress.startFight(data), false)
		same("nothing goes below 0", data.guild.tickets, 0)

		local other = member()
		GuildProgress.startFight(other)
		GuildProgress.returnFight(other)
		same("a day's fight comes back too", other.guild.fights, 0)
		other.guild.fighting = "Nonsense"
		same("only what a fight can cost", GuildProgress.normalize(other.guild).fighting, "")
	end)

	t.test("boss tickets stay through days, seasons and guilds", function()
		local data = member()
		data.guild.tickets = 7
		GuildProgress.refresh(data, START + 40 * DAY, giveSkin)
		same("a new season", data.guild.tickets, 7)
		GuildProgress.left(data, START, true)
		GuildProgress.joined(data, "H", 1, START)
		same("another guild", data.guild.tickets, 7)
		local left, all = Claims.fights(data.guild, {}, data.guild.day)
		same("the screens count the day's alone", `{left}/{all}`, "3/3")
		data.guild.fights = 2
		same("used today", (Claims.fights(data.guild, {}, data.guild.day)), 1)
		same("a new day the server hasn't seen", (Claims.fights(data.guild, {}, data.guild.day + 1)), 3)
	end)

	t.test("bigger ticket packs are the better deal", function()
		for index, pack in Config.TICKET_PACKS do
			same("found by its id", Rules.ticketPack(pack.id), pack)
			local smaller = Config.TICKET_PACKS[index - 1]
			assert(smaller == nil or pack.price / pack.tickets < smaller.price / smaller.tickets, pack.id)
		end
		same("no product, no pack", Rules.ticketProduct(0), nil)
		same("no such pack", Rules.ticketPack({}), nil)
	end)

	t.test("perks and boosts reach the fights' pay", function()
		local data = member()
		local gems, ore = Passes.gemTimes(data), Passes.ore(data, 100)
		-- (TRAINING HALL is gone: a guild that still has it gets nothing for it.)
		data.guild.perks = { Gems = 5, Ore = 5, HeroXp = 5, Drops = 5 }
		assert(math.abs(Passes.gemTimes(data) / gems - 1.1) < 1e-6, "+10% gems")
		same("+15% ore", Passes.ore(data, 100), math.ceil(ore * 1.15))
		same("its points are back", Rules.points(Config.LEVEL_STEP * 3, { HeroXp = 5 }), 2)
		assert(math.abs(Passes.heroXpTimes(data) - 1) < 1e-6, "no hero XP perk")
		assert(math.abs(Passes.dropTimes(data) - 1.1) < 1e-6, "+10% drops")
		data.guild.boosts = { Drops = os.time() + 1e6 }
		assert(math.abs(Passes.dropTimes(data) - 1.35) < 1e-6, "+25% more with the boost")
		data.guild.boosts = { Drops = 5 }
		assert(math.abs(Passes.dropTimes(data) - 1.1) < 1e-6, "the boost is over")
		data.guild.id = ""
		same("nothing without a guild", Passes.gemTimes(data), gems)
	end)

	t.test("boosts add up to a day", function()
		local guild = guildOf(1)
		assert(Rules.boost(guild, 1, "Ore", START))
		assert(Rules.boost(guild, 1, "Ore", START))
		same("30 minutes", guild.boosts.Ore, START + 2 * Config.BOOST_SECONDS)
		guild.boosts.Ore = START + Config.BOOST_MOST
		same("full", (Rules.boost(guild, 1, "Ore", START)), false)
		same("not a boost", (Rules.boost(guild, 1, "Attack", START)), false)
		same("a stranger", (Rules.boost(guild, 9, "Ore", START)), false)
		Rules.refresh(guild, START + Config.BOOST_MOST)
		same("over", guild.boosts.Ore, nil)
	end)

	t.test("any save becomes a good one", function()
		for _, bad in { 5, "x", {}, { id = 5, tokens = "a", counts = 3, free = { a = 1 }, unsent = { valor = -5 } } } do
			local clean = GuildProgress.normalize(bad)
			same("id", clean.id, "")
			same("tokens", clean.tokens, 0)
			same("unsent", clean.unsent.valor, 0)
			same("free", next(clean.free), nil)
		end
		local data = member()
		data.guild.valor, data.guild.free["3"], data.guild.season = 250, true, -4
		local again = GuildProgress.normalize(data.guild)
		same("valor", again.valor, 250)
		same("claims", again.free["3"], true)
		same("test seasons", again.season, -4)
	end)

	t.test("two servers, one guild", function()
		local now = START
		local backend = Store.standIn()
		local function clock()
			return now
		end
		local a, b = Store.new(backend, clock), Store.new(backend, clock)
		same("made", Store.create(a, guildOf(1)), nil)
		local copy = Rules.new("H", "testers", Banners.DEFAULT, person(5), START)
		same("the name is taken", Store.create(b, copy), "THIS NAME IS TAKEN")
		local found = Store.find(b, "TESTERS")
		same("found by name", found and found.id, "G")
		-- Both change it at once: neither is lost.
		same("joins on b", (Store.change(b, "G", function(guild, at)
			return Rules.join(guild, person(2), at)
		end)), "Joined")
		same("hits on a", (Store.change(a, "G", function(guild, at)
			return Rules.hit(guild, 1, -1, 100, at)
		end)), true)
		local guild = Store.get(b, "G", 0)
		same("both there", Rules.size(guild), 2)
		same("and the damage", guild.boss.hp, Config.BOSS_HP - 100)
		same("a refusal changes nothing", (Store.change(a, "G", function(target)
			target.name = "Broken"
			return false, "NO"
		end)), false)
		same("the name stays", Store.get(b, "G", 0).name, "Testers")
		same("listed", Store.active(a)[1], "G")
		same(
			"no such guild",
			select(
				2,
				Store.change(a, "Nope", function()
					return true
				end)
			),
			Store.GONE
		)
		-- The last ones leave: the guild and its name go.
		for userId = 1, 2 do
			Store.change(a, "G", function(target, at)
				return Rules.leave(target, userId, at)
			end)
		end
		same("gone", Store.get(b, "G", 0), nil)
		same("its name is free", Store.create(b, copy), nil)
	end)

	t.test("the same player isn't invited twice in a minute", function()
		local guild = guildOf(1)
		same("invited", (Rules.invite(guild, 1, 3, START)), true)
		same("again at once", (Rules.invite(guild, 1, 3, START + 5)), false)
		same("a minute later", (Rules.invite(guild, 1, 3, START + Config.INVITE_GAP)), true)
	end)

	t.test("only a guild that asks first needs a request", function()
		local guild = guildOf(1)
		same("open", Rules.needsRequest(guild, 3), false)
		Rules.settings(guild, 1, "Request", 0)
		same("on request", Rules.needsRequest(guild, 3), true)
		same("a member", Rules.needsRequest(guild, 1), false)
		Rules.invite(guild, 1, 3, START)
		same("invited", Rules.needsRequest(guild, 3), false)
	end)

	t.test("no write when the saves need what's left", function()
		local backend = Store.standIn()
		local store = Store.new(backend, function()
			return START
		end)
		Store.create(store, guildOf(1))
		backend.canWrite = function()
			return false
		end
		local ran = false
		local done, reason = Store.change(store, "G", function()
			ran = true
			return true
		end)
		same("not done", done, nil)
		same("why", reason, Store.AGAIN)
		same("nothing ran", ran, false)
	end)

	t.test("a store that fails is said so", function()
		local backend = Store.standIn()
		local store = Store.new(backend, function()
			return START
		end)
		Store.create(store, guildOf(1))
		backend.update = function()
			error("503")
		end
		local done, reason, guild = Store.change(store, "G", function()
			return true
		end)
		same("not done", done, nil)
		same("why", reason, Store.AGAIN)
		same("the copy stays", guild.id, "G")
	end)

	t.test("a boss fight: he rises a level and every hit counts", function()
		local data = Progress.template()
		local team = { "ShieldHero", "AgentHero", "NicholasFurios", "ArrowHero" }
		for _, heroId in team do
			data.heroes[heroId] = { level = 100, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		end
		data.team = team
		local plan = Boss.plan("ApilfiskBoss", 1000, 1, 50, 2)
		local battle = Sim.new(Progress.battleTeam(data), Random.new(5), 1, false, nil, plan)
		local total, levels = 0, 0
		for _ = 1, 4000 do
			Sim.step(battle, 0.1)
			total += Sim.worldTake(battle)
			levels = battle.world and battle.world.view.level or levels
			if battle.phase == "Over" then
				break
			end
		end
		assert(levels >= 2, `he rose (level {levels})`)
		same("the fight ended", battle.phase, "Over")
		local level, hp = Rules.afterHit(1, 50, total)
		same("the damage sent makes the level he's at", level, battle.world.view.level)
		same("and his HP", hp, battle.world.boss.hp)
	end)

	t.test("a new boss every Monday, and the four of them take turns", function()
		same("four", #Boss.BOSSES, 4)
		for week = 0, 9 do
			local now = START + week * WEEK
			local id = Config.BOSSES[week % 4 + 1]
			local boss, ends = Boss.at(now)
			same(`week {week}`, boss.id, id)
			same("it goes on Monday", ends, Config.FIRST_MONDAY + (week + 1) * WEEK)
			same("its last second", Boss.at(ends - 1).id, id)
			same("then the next", Boss.at(ends).id, Boss.at(now, 1).id)
			same("which stays a week too", select(2, Boss.at(now, 1)), ends + WEEK)
		end
		same("Dunphy isn't one of them", Boss.is("DunphyBoss"), false)
		-- Season 1 starts with the first, whoever the testers had.
		Config.SEASON_ONE = Config.FIRST_MONDAY + 6 * WEEK
		same("before it", Boss.at(Config.SEASON_ONE - 1).id, Config.BOSSES[2])
		same("season 1", Boss.at(Config.SEASON_ONE).id, Config.BOSSES[1])
		same("the fifth week", Boss.at(Config.SEASON_ONE + 4 * WEEK + 5).id, Config.BOSSES[1])
		same("season 2 goes on from there", Boss.at(Config.SEASON_ONE + 5 * WEEK).id, Config.BOSSES[2])
	end)

	t.test("the level and the HP go on from one boss to the next", function()
		local guild = guildOf(1)
		assert(Rules.hit(guild, 1, -1, Config.BOSS_HP + 500, START))
		local level, hp = guild.boss.level, guild.boss.hp
		Rules.refresh(guild, START + WEEK)
		same("the level", guild.boss.level, level)
		same("the HP", guild.boss.hp, hp)
		assert(Rules.hit(guild, 1, -1, 100, START + WEEK), "a fight from before Monday still counts")
	end)

	t.test("each boss against a guild: its stages by time, and only real damage counts", function()
		for _, boss in Boss.BOSSES do
			local data = Progress.template()
			local team = { "ShieldHero", "AgentHero", "NicholasFurios", "ArrowHero" }
			for _, heroId in team do
				data.heroes[heroId] = { level = 100, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
			end
			data.team = team
			local plan = Boss.plan(boss.id, 1000, 1, 5000, 1)
			local battle = Sim.new(Progress.battleTeam(data), Random.new(5), 1, false, nil, plan)
			battle.auto = true
			assert(battle.raid and battle.raid.boss.staged and battle.world, `{boss.id}: both engines`)
			local total, second, cues = 0, nil, {}
			while battle.elapsed < 75 and battle.phase ~= "Over" do
				for _, fighter in battle.fighters do
					if fighter.side == "Hero" then
						fighter.hp = fighter.maxHp
					end
				end
				for _, event in Sim.step(battle, 1 / 30) do
					if event.kind == "RaidCue" then
						cues[event.what] = true
						if event.what == "Part" then
							second = battle.elapsed
						end
					elseif event.kind == "Heal" and event.id == battle.raid.boss.id then
						error(`{boss.id} took damage back`)
					elseif event.kind == "Fury" then
						error(`{boss.id}: its damage ramps, it has no Fury`)
					end
				end
				total += Sim.worldTake(battle)
			end
			assert(second and math.abs(second - 40) < 0.1, `{boss.id}: the second stage at {second}`)
			same(`{boss.id}: its part`, battle.raid.view.part, 2)
			same(`{boss.id}: it rose on its way`, battle.world.view.level, 2)
			local level, hp = Rules.afterHit(1, 5000, total)
			same(`{boss.id}: the level`, level, battle.world.view.level)
			same(`{boss.id}: the HP`, hp, battle.world.boss.hp)
			local wants = {
				GrandgantoBoss = { "Blink", "Open", "Grab" },
				ApilfiskBoss = { "Swallow", "Digest", "Spit" },
				DwelleranBoss = { "Bite", "SoulsBack", "Light" },
				HydraBoss = { "Cut", "Regrown", "Breath" },
			}
			for _, what in wants[boss.id] do
				assert(cues[what], `{boss.id}: no {what}`)
			end
			if boss.id == "HydraBoss" then
				assert(cues.Regrow or cues.Choke, "Hydra: a Shield, or it chokes")
			end
		end
	end)

	t.test("others' damage reaches a fight going on", function()
		local data = Progress.template()
		data.heroes.ShieldHero = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		data.team = { "ShieldHero" }
		local battle = Sim.new(
			Progress.battleTeam(data),
			Random.new(5),
			1,
			false,
			nil,
			Boss.plan("HydraBoss", 100, 1, Config.BOSS_HP, 1)
		)
		Sim.step(battle, 0.1)
		assert(battle.world, "the boss is there")
		Sim.guildSync(battle, 3, 1000)
		same("level 3", battle.world.view.level, 3)
		same("his HP", battle.world.boss.hp, 1000)
		same("of level 3's", battle.world.boss.maxHp, Rules.bossHp(3))
		Sim.guildSync(battle, 2, 5)
		same("never back", battle.world.view.level, 3)
	end)
end
