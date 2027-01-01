-- The arena (docs/ARENA.md): seasons and weeks, tickets, points and ranks, claims, the shop, the log, a season's end,
-- teams, rivals, the shared stores and a fight from start to end. Run in Studio's UnitTest runner
-- on a playtest server. Made-up saves and stand-in stores on a clock the test moves; no real stores.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.Arena.ArenaConfig)
	local Rules = require(F.Arena.ArenaRules)
	local Teams = require(F.Arena.ArenaTeams)
	local Weeks = require(F.Arena.ArenaWeeks)
	local Match = require(S.Arena.ArenaMatch)
	local Session = require(S.Arena.ArenaSession)
	local Store = require(S.Arena.ArenaStore)
	local ArenaProgress = require(S.Arena.ArenaProgress)
	local Progress = require(S.PlayerData.Progress)
	local Sim = require(S.Battle.BattleSim)
	local BattleConfig = require(F.Battle.BattleConfig)
	local HeroDefinitions = require(F.Heroes.HeroDefinitions)
	local HeroStats = require(F.Heroes.HeroStats)
	local LeaderboardRules = require(F.Leaderboard.LeaderboardRules)
	local SkinDefinitions = require(F.Skins.SkinDefinitions)

	-- The tests have their own clock, from before season 1: the real start is set aside while each one runs.
	local runner = t
	t = {
		expect = runner.expect,
		test = function(name, body)
			runner.test(name, function()
				local live = Config.SEASON_ONE
				Config.SEASON_ONE = nil
				local ok, err = pcall(body)
				Config.SEASON_ONE = live
				assert(ok, err)
			end)
		end,
	}

	local HOUR = 3600
	-- The first moment of a test season that counts as "now" here.
	local START = Config.TEST_FROM + 10 * HOUR

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local given = {}
	local function giveSkin(_, skinId)
		table.insert(given, skinId)
	end
	local TEAM = { "ShieldHero", "AgentHero", "NicholasFurios", "ArrowHero" }
	-- A save with four heroes, in the arena since START.
	local function save(level)
		local data = Progress.template()
		for _, heroId in TEAM do
			assert(HeroDefinitions[heroId], heroId)
			data.heroes[heroId] = { level = level or 50, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		end
		data.team = table.clone(TEAM)
		ArenaProgress.refresh(data, START, giveSkin)
		return data
	end
	local function fight(data, won, tier, now, userId, revengeOf)
		local reason = ArenaProgress.begin(data, revengeOf ~= nil, now or START)
		assert(reason == nil, reason)
		return ArenaProgress.finish(data, won, tier or "Even", userId or 5, revengeOf)
	end

	-- The same four at the level (then grade) whose power is nearest to this.
	local STEPS = {}
	local function teamAt(power)
		if #STEPS == 0 then
			for step = 1, HeroStats.MAX_LEVEL + 5 do
				local data = save(math.min(step, HeroStats.MAX_LEVEL))
				for _, heroId in TEAM do
					data.heroes[heroId].grade = math.max(0, step - HeroStats.MAX_LEVEL)
				end
				STEPS[step] = Teams.build(data, data.team)
			end
		end
		local best, gap = STEPS[1], math.huge
		for _, team in STEPS do
			local off = math.abs(math.log(Teams.power(team) / power))
			if off < gap then
				best, gap = team, off
			end
		end
		return best
	end
	local function cardOf(userId, power, points)
		return {
			userId = userId,
			name = `p{userId}`,
			displayName = `p{userId}`,
			level = 20,
			season = 1,
			points = points or 0,
			team = teamAt(power),
			seen = START,
		}
	end

	t.test("seasons are four weeks from season one's Monday, and test seasons count down before it", function()
		local one = 1799020800
		same("a Monday at 00:00 UTC", os.date("!%w %H:%M", one), "1 00:00")
		same("the test Monday", os.date("!%w %H:%M", Config.TEST_FROM), "1 00:00")
		local before = Rules.clock(one - 1, one)
		same("open before", before.open, false)
		same("test season", before.season < 0, true)
		local first = Rules.clock(one, one)
		same("open", first.open, true)
		same("season", first.season, 1)
		same("week", first.week, 1)
		same("season's length", first.endsAt - first.startsAt, 28 * Config.DAY)
		same("week 4", Rules.clock(one + 28 * Config.DAY - 1, one).week, 4)
		local second = Rules.clock(one + 28 * Config.DAY, one)
		same("season 2", second.season, 2)
		same("its week", second.week, 1)
		same("absolute weeks go on", second.absoluteWeek, first.absoluteWeek + 4)
	end)

	t.test("every week of two seasons has its own rule", function()
		local seen = {}
		for season = 1, 2 do
			for week = 1, Config.SEASON_WEEKS do
				local rule = Weeks.rule(season, week)
				same("twice", seen[rule.id], nil)
				seen[rule.id] = true
				same("by id", Weeks.byId[rule.id], rule)
			end
		end
		same("season 3 is season 1's", Weeks.rule(3, 1), Weeks.rule(1, 1))
		same("test seasons work", Weeks.rule(-1, 2), Weeks.rule(1, 2))
	end)

	t.test("tickets come back one at a time and stop at five", function()
		local gap = Config.TICKET_SECONDS
		local held, nextAt = Rules.tickets(5, 0, START)
		same("full", held, 5)
		same("nothing coming", nextAt, nil)
		held, nextAt = Rules.tickets(3, START, START + gap - 1)
		same("not yet", held, 3)
		same("coming", nextAt, START + gap)
		held, nextAt = Rules.tickets(3, START, START + gap)
		same("one back", held, 4)
		same("the next", nextAt, START + 2 * gap)
		same("two back", (Rules.tickets(3, START, START + 9 * gap)), 5)
		same("a clock that went back", (Rules.tickets(3, START, START - 100)), 3)
	end)

	t.test("a fight costs a ticket, and the one on its way keeps its time", function()
		local data = save()
		local gap = Config.TICKET_SECONDS
		fight(data, true)
		same("four left", (Rules.tickets(data.arena.tickets, data.arena.ticketAt, START)), 4)
		local later = START + gap // 2
		fight(data, true, "Even", later)
		local held, nextAt = Rules.tickets(data.arena.tickets, data.arena.ticketAt, later)
		same("three left", held, 3)
		same("still from the first fight", nextAt, START + gap)
		for _ = 1, 3 do
			fight(data, false, "Even", later)
		end
		same("none left", ArenaProgress.begin(data, false, later), "NO TICKETS LEFT")
	end)

	t.test("the event's tickets are used once the arena's own are gone, and outlive a season", function()
		local data = save()
		data.arenaTickets = 7
		for left = 4, 0, -1 do
			fight(data, true)
			same("its own first", (Rules.tickets(data.arena.tickets, data.arena.ticketAt, START)), left)
			same("the event's stay", data.arenaTickets, 7)
		end
		fight(data, true)
		same("then one of the event's", data.arenaTickets, 6)
		same("the next of its own still comes", data.arena.ticketAt, START)
		same("begins", ArenaProgress.begin(data, false, START), nil)
		same("paid", data.arenaTickets, 5)
		Progress.normalize(data)
		same("kept in the save", data.arena.fighting, "Extra")
		same("comes back", ArenaProgress.giveBack(data), true)
		same("to the event's", data.arenaTickets, 6)
		same("not to its own", data.arena.tickets, 0)
		same("a revenge", ArenaProgress.begin(data, true, START), nil)
		same("needs none", data.arenaTickets, 6)
		ArenaProgress.giveBack(data)
		data.arena = nil :: any
		Progress.normalize(data)
		same("a fresh arena keeps them", data.arenaTickets, 6)
		same("shown", Progress.view(data).arenaTickets, 6)
		for _, bad in { "x", -3, 0 / 0 } do
			data.arenaTickets = bad :: any
			Progress.normalize(data)
			same("junk", data.arenaTickets, 0)
		end
		data.arenaTickets = 0
		for _ = 1, 5 do
			fight(data, true)
		end
		same("none left", ArenaProgress.begin(data, false, START), "NO TICKETS LEFT")
	end)

	t.test("one fight at a time, and one the server never finished is given back", function()
		local data = save()
		same("begins", ArenaProgress.begin(data, false, START), nil)
		t.expect.truthy(ArenaProgress.begin(data, false, START))
		Progress.normalize(data)
		same("kept in the save", data.arena.fighting, "Ticket")
		same("comes back", ArenaProgress.giveBack(data), true)
		same("all five", (Rules.tickets(data.arena.tickets, data.arena.ticketAt, START)), 5)
		same("once", ArenaProgress.giveBack(data), false)
		same("a revenge", ArenaProgress.begin(data, true, START), nil)
		same("none left today", data.arena.revenges, 1)
		ArenaProgress.giveBack(data)
		same("the revenge is back", data.arena.revenges, 0)
	end)

	t.test("wins pay by tier, losses take a little and never a rank", function()
		for _, tier in Config.TIERS do
			local data = save()
			local rules = Config.RULES[tier]
			local outcome = fight(data, true, tier)
			same(tier .. " points", outcome.points, rules.points)
			same(tier .. " tokens", outcome.tokens, rules.tokens)
			same(tier .. " in the save", data.arena.points, rules.points)
		end
		local data = save()
		data.arena.points, data.arena.rank = 205, 2
		local outcome = fight(data, false)
		same("down to the rank's floor", outcome.after, 200)
		same("5 lost", outcome.points, -5)
		same("a loss pays tokens", outcome.tokens, Config.LOSS_TOKENS)
		same("rank kept", data.arena.rank, 2)
		data.arena.points = 499
		outcome = fight(data, true, "Safe")
		same("rank up", outcome.rank, 3)
		same("from", outcome.rankBefore, 2)
	end)

	t.test("everyone starts on BRONZE with 0 points, and is on the ladder once they fought", function()
		local data = save(100)
		same("points", data.arena.points, 0)
		same("rank", data.arena.rank, 1)
		same("not on the ladder yet", ArenaProgress.listed(data), false)
		same("BRONZE's reward from the start", ArenaProgress.view(data, START, giveSkin).claimable, true)
		same("SILVER's isn't", (ArenaProgress.claimRank(data, "Silver", giveSkin)), nil)
		fight(data, false)
		same("still 0 after a loss", data.arena.points, 0)
		same("on the ladder", ArenaProgress.listed(data), true)
	end)

	t.test("rank rewards are claimed once, and CHALLENGER's waits for a skin that isn't there", function()
		local data = save()
		local prize, why = ArenaProgress.claimRank(data, "Silver", giveSkin)
		same("not reached", prize, nil)
		same("says so", why, "REACH SILVER FIRST")
		data.arena.rank = 6
		local eggs, tokens = data.eggs, data.arena.tokens
		prize = ArenaProgress.claimRank(data, "Silver", giveSkin)
		same("eggs", data.eggs - eggs, prize.eggs)
		same("tokens", data.arena.tokens - tokens, prize.tokens)
		same("once", (ArenaProgress.claimRank(data, "Silver", giveSkin)), nil)
		same("nonsense", (ArenaProgress.claimRank(data, { 1 }, giveSkin)), nil)
		for _, id in { "Gold", "Diamond", "Master" } do
			assert(ArenaProgress.claimRank(data, id, giveSkin))
		end
		same("GOLD's, DIAMOND's and MASTER's Lucky Recruits", data.luckyRecruits, 1 + 2 + 3)
		local skinId = Rules.skin(1)
		assert(SkinDefinitions[skinId], "season 1's skin isn't in the game")
		table.clear(given)
		Config.SKINS[1] = "NoSuchSkin"
		local ok, err = pcall(function()
			same("it waits", (ArenaProgress.claimRank(data, "Challenger", giveSkin)), nil)
			same("nothing claimed", data.arena.claimed.Challenger, nil)
			same("nothing given", #given, 0)
		end)
		Config.SKINS[1] = skinId
		assert(ok, err)
		assert(ArenaProgress.claimRank(data, "Challenger", giveSkin))
		same("the skin", given[1], skinId)
		same("the skin once", (ArenaProgress.claimRank(data, "Challenger", giveSkin)), nil)
		same("one copy", #given, 1)
	end)

	t.test("five fights in a week earn Monday's chest", function()
		local data = save()
		for index = 1, Config.CHEST_FIGHTS do
			fight(data, true, "Even", START + index * Config.TICKET_SECONDS)
		end
		same("not before Monday", (ArenaProgress.claimChest(data, giveSkin)), nil)
		ArenaProgress.refresh(data, START + Config.WEEK, giveSkin)
		same("waiting", data.arena.chest, data.arena.rank)
		same("a new week", data.arena.weekFights, 0)
		local eggs = data.eggs
		local prize = ArenaProgress.claimChest(data, giveSkin)
		same("eggs", data.eggs - eggs, prize.eggs)
		same("once", (ArenaProgress.claimChest(data, giveSkin)), nil)
		ArenaProgress.refresh(data, START + 2 * Config.WEEK, giveSkin)
		same("none for a week without fights", data.arena.chest, 0)
	end)

	t.test("the shop charges, counts and restocks on Monday", function()
		local data = save()
		data.arena.tokens = 10000
		for _ = 1, 5 do
			assert(ArenaProgress.buy(data, "Egg", giveSkin))
		end
		same("eggs", data.eggs, 5)
		same("paid", data.arena.tokens, 9500)
		local item, why = ArenaProgress.buy(data, "Egg", giveSkin)
		same("sold out", item, nil)
		same("says so", why, "SOLD OUT UNTIL MONDAY")
		assert(ArenaProgress.buy(data, "Mythic", giveSkin))
		same("mythic tokens", data.mythicTokens, 10)
		ArenaProgress.refresh(data, START + Config.WEEK, giveSkin)
		assert(ArenaProgress.buy(data, "Egg", giveSkin))
		assert(ArenaProgress.buy(data, "Lucky", giveSkin))
		assert(ArenaProgress.buy(data, "Lucky", giveSkin))
		same("Lucky Recruits", data.luckyRecruits, 2)
		same("two a week", (ArenaProgress.buy(data, "Lucky", giveSkin)), nil)
		same("the mythic is once a season", (ArenaProgress.buy(data, "Mythic", giveSkin)), nil)
		data.arena.tokens = 10
		item, why = ArenaProgress.buy(data, "Gems", giveSkin)
		same("too dear", why, "NOT ENOUGH ARENA TOKENS")
		same("not in it", (ArenaProgress.buy(data, "Skin", giveSkin)), nil)
	end)

	t.test("attacks fill the log; holding pays ten times a day; a message twice counts once", function()
		local data = save()
		local function attack(id, held)
			return ArenaProgress.attacked(
				data,
				{ id = id, at = START, userId = 7, name = "Rival", power = 5, held = held }
			)
		end
		for index = 1, 12 do
			t.expect.truthy(attack(`h{index}`, true))
		end
		same("paid ten", data.arena.tokens, 10 * Config.HOLD_TOKENS)
		same("twice", attack("h12", true), nil)
		local points = data.arena.points
		attack("lost", false)
		same("losing costs nothing", data.arena.points, points)
		same("newest first", data.arena.log[1].id, "lost")
		for index = 1, 20 do
			attack(`l{index}`, false)
		end
		same("kept", #data.arena.log, Config.LOG_SIZE)
		for _, bad in { 5, {}, { id = "x" }, { id = "x", userId = "7", name = "R" } } do
			same("nonsense", ArenaProgress.attacked(data, bad), nil)
		end
	end)

	t.test("revenge is free once a day and marks its attack", function()
		local data = save()
		ArenaProgress.attacked(data, { id = "a", at = START, userId = 7, name = "Rival", power = 5, held = false })
		local tickets = data.arena.tickets
		fight(data, true, "Even", START, 7, "a")
		same("no ticket", data.arena.tickets, tickets)
		same("marked", data.arena.log[1].revenged, true)
		t.expect.truthy(ArenaProgress.begin(data, true, START))
		ArenaProgress.refresh(data, START + Config.DAY, giveSkin)
		same("back the next day", ArenaProgress.begin(data, true, START + Config.DAY), nil)
	end)

	t.test("a season's end pays what's left, keeps a title and starts everyone at 0", function()
		local data = save()
		data.arena.points, data.arena.rank = 950, 4
		fight(data, true)
		data.arena.claimed = { Bronze = true }
		data.arena.bought = { Mythic = 1 }
		local eggs, mythics = data.eggs, data.mythicTokens
		ArenaProgress.refresh(data, START + 28 * Config.DAY, giveSkin)
		local arena = data.arena
		same("unclaimed eggs paid", data.eggs - eggs, Config.RANKS[2].reward.eggs)
		same("unclaimed mythic tokens paid", data.mythicTokens - mythics, Config.RANKS[4].reward.mythicTokens)
		same("title", arena.title.rank, 4)
		same("told", arena.ended.points, 980)
		same("back on BRONZE", arena.rank, 1)
		same("with 0 points", arena.points, 0)
		same("off the ladder until they fight", ArenaProgress.listed(data), false)
		same("claims open", next(arena.claimed), nil)
		same("shop open", next(arena.bought), nil)
		ArenaProgress.refresh(data, START + 28 * Config.DAY + 5, giveSkin)
		same("the title stays", arena.title.rank, 4)
		-- A season nobody fought in, and one missed: 0 again, and the title goes.
		ArenaProgress.refresh(data, START + 3 * 28 * Config.DAY, giveSkin)
		same("still BRONZE", arena.rank, 1)
		same("no title", arena.title, nil)
	end)

	t.test("a test season leaves nothing in season one but the teams", function()
		local data = save()
		data.arena.tokens, data.arena.rank, data.arena.points = 5000, 5, 1500
		ArenaProgress.setTeam(data, "Defense", { "ShieldHero", "", "", "ArrowHero" })
		local before = Config.SEASON_ONE
		Config.SEASON_ONE = Config.TEST_FROM + 2 * Config.WEEK
		local ok, err = pcall(function()
			ArenaProgress.refresh(data, Config.SEASON_ONE + 60, giveSkin)
			same("season", data.arena.season, 1)
			same("tokens", data.arena.tokens, 0)
			same("points", data.arena.points, 0)
			same("team", data.arena.defense[4], "ArrowHero")
		end)
		Config.SEASON_ONE = before
		assert(ok, err)
	end)

	t.test("teams take owned heroes once each, and fall back on the main team", function()
		local data = save()
		same("the main team", table.concat(ArenaProgress.teamOf(data, "Attack"), ","), table.concat(TEAM, ","))
		same("set", ArenaProgress.setTeam(data, "Attack", { "ArrowHero", "ArrowHero", "Nobody", 5 }), true)
		same("one of them", #Teams.build(data, ArenaProgress.teamOf(data, "Attack")).heroes, 1)
		same("empty", ArenaProgress.setTeam(data, "Attack", {}), false)
		same("no such team", ArenaProgress.setTeam(data, "Main", TEAM), false)
		same("defense untouched", #Teams.build(data, ArenaProgress.teamOf(data, "Defense")).heroes, 4)
	end)

	t.test("a save survives nonsense and a round trip", function()
		for _, bad in { 5, "x", { points = -5, rank = 99, tickets = 0 / 0, log = { 1 }, rivals = "x", team = 3 } } do
			local clean = Rules.normalize(bad, {})
			t.expect.truthy(clean.points >= 0 and clean.rank >= 1 and clean.rank <= #Config.RANKS)
			t.expect.truthy(clean.tickets >= 0 and clean.tickets <= Config.TICKETS)
		end
		local data = save()
		fight(data, true, "Risky")
		Progress.normalize(data)
		same("points", data.arena.points, Config.RULES.Risky.points)
		same("rank", data.arena.rank, 1)
	end)

	t.test("a card keeps the team's power through the store", function()
		local data = save(60)
		data.heroes.ShieldHero.grade = 5
		local team = Teams.build(data, data.team)
		local power = Teams.power(team)
		local json = game:GetService("HttpService")
		local raw = {
			userId = 9,
			name = "Someone",
			displayName = "Someone",
			level = 20,
			team = team,
			seen = START,
			title = { season = 1, rank = 4 },
			season = -2,
			points = 340,
		}
		local card = Teams.cleanCard(json:JSONDecode(json:JSONEncode(raw)))
		same("power", Teams.power(card.team), power)
		same("title", card.title.rank, 4)
		same("season and points", `{card.season} {card.points}`, "-2 340")
		same("no card", Teams.cleanCard({ userId = 9 }), nil)
		same("as many as the menus say", power, HeroStats.teamPower(data.team, data.heroes, nil))
		local kept =
			LeaderboardRules.cleanCard({ player = { userId = 1, name = "A", arena = { season = 2, rank = 77 } } })
		same("a card's title is clamped", kept.player.arena.rank, #Config.RANKS)
	end)

	t.test("rivals are always players: the right power, near your points, or the nearest there is", function()
		local mine = Teams.power(teamAt(20000))
		local cards = {}
		local function pick(who, changes)
			table.clear(cards)
			for userId, one in who do
				cards[userId] = cardOf(userId, mine * one[1], one[2])
			end
			local ask = {
				userId = 100,
				season = 1,
				points = 300,
				power = mine,
				losses = 0,
				avoid = {},
				random = Random.new(3),
				near = function(power, up)
					local found = {}
					for userId, card in cards do
						local theirs = Teams.power(card.team)
						if (up and theirs >= power) or (not up and theirs <= power) then
							table.insert(found, { userId = userId, power = theirs })
						end
					end
					return found
				end,
				cards = function(ids)
					local found = {}
					for _, id in ids do
						found[id] = cards[id]
					end
					return found
				end,
			}
			for key, value in changes or {} do
				ask[key] = value
			end
			local list, text = Match.pick(ask), ""
			for _, rival in list do
				same("its own power", rival.power, Teams.power(cards[rival.userId].team))
				text ..= `{rival.userId}{rival.tier} `
			end
			return text
		end
		local crowd =
			{ [1] = { 0.98, 320 }, [2] = { 0.8, 200 }, [3] = { 1.18, 300 }, [4] = { 1, 5000 }, [100] = { 1, 300 } }
		same("one for each tier, the nearer in points", pick(crowd), "2Safe 1Even 3Risky ")
		same("fought lately", pick(crowd, { avoid = { [1] = true } }), "2Safe 4Even 3Risky ")
		same(
			"nobody that strong: the next one stands in",
			pick({ [1] = { 0.98, 320 }, [2] = { 0.8, 200 }, [4] = { 1, 5000 } }),
			"2Safe 1Even 4Even "
		)
		same("the strongest of all", pick({ [1] = { 0.2 }, [2] = { 0.4 }, [3] = { 0.1 } }), "3Safe 1Safe 2Safe ")
		same("two players", pick({ [1] = { 0.98 }, [2] = { 0.5 } }), "2Safe 1Even ")
		same("fought lately, but the only one", pick({ [1] = { 0.98 } }, { avoid = { [1] = true } }), "1Even ")
		same("far too strong", pick({ [1] = { 2.2 } }), "")
		same("nobody", pick({ [100] = { 1, 300 } }), "")
		same(
			"help",
			pick({ [1] = { 0.62 }, [2] = { 0.8 }, [3] = { 1 }, [4] = { 1.2 } }, { losses = 2 }),
			"1Safe 3Even 4Risky "
		)
	end)

	t.test("the stores share points and cards between servers", function()
		local now = START
		local function clock()
			return now
		end
		local backend = Store.standIn()
		local a, b = Store.new(backend, clock), Store.new(backend, clock)
		for userId = 1, 5 do
			Store.note(a, userId, 1, userId * 100, cardOf(userId, userId * 4000, userId * 100))
			Store.send(a, userId, true)
		end
		-- Someone who can't play yet: a team to fight, no points.
		Store.note(a, 6, nil, 0, cardOf(6, 24000))
		Store.send(a, 6, true)
		local top = Store.top(b, 1)
		same("all of them", #top, 5)
		same("highest first", top[1].userId, 5)
		same("points", top[1].points, 500)
		local function near(power, up)
			local ids = {}
			for _, player in Store.near(b, power, up) do
				table.insert(ids, player.userId)
			end
			return table.concat(ids, " ")
		end
		same("this strong and up", near(10000, true), "3 4 5 6")
		same("and down", near(10000, false), "2 1")
		same("a card", Store.getCards(b, { 3 })[3].name, "p3")
		same("another season", #Store.top(b, 2), 0)
		same("their points", Store.getCards(b, { 4 })[4].points, 400)
		-- A server knows its own players' points before the store does.
		Store.note(b, 1, 1, 900, cardOf(1, 4000, 900))
		same("moved up", Store.top(b, 1)[1].userId, 1)
		Store.forget(a, 1, 5)
		now += Config.ROWS_KEEP + 1
		for _, row in Store.top(b, 1) do
			t.expect.truthy(row.userId ~= 5)
		end
		-- Player 1 is on this server now, so always in it.
		same("nor to be fought", near(10000, true), "3 4 6 1")
	end)

	t.test("a team changed while a card is on its way still goes out at once", function()
		local backend = Store.standIn()
		local names, held = {}, true
		local setCard = backend.setCard
		backend.setCard = function(userId, card)
			table.insert(names, card.name)
			for _ = 1, 300 do
				if not held then
					break
				end
				task.wait()
			end
			setCard(userId, card)
		end
		local store = Store.new(backend, function()
			return START
		end)
		local function note(name)
			local card = cardOf(1, 40000)
			card.name = name
			Store.note(store, 1, 1, 0, card)
		end
		note("first")
		task.spawn(Store.send, store, 1)
		note("changed")
		Store.send(store, 1, true)
		held = false
		for _ = 1, 300 do
			if not Store.isSending(store) then
				break
			end
			task.wait()
		end
		same("both sent", table.concat(names, ","), "first,changed")
		same("the last one stays", backend.getCard(1).name, "changed")
		note("again")
		Store.send(store, 1)
		same("an ordinary one waits for its gap", #names, 2)
	end)

	t.test("a crowd of about the same power takes turns", function()
		local now = START
		local backend = Store.standIn()
		local function clock()
			return now
		end
		local random = Random.new(1)
		for userId = 1, 1000 do
			-- As the ladder holds them: the power, then a random tie-breaker.
			backend.setValue(
				0,
				userId,
				random:NextInteger(1700, 2100) * Config.TIES + random:NextInteger(1, Config.TIES)
			)
		end
		local seen, count = {}, 0
		for _ = 1, 20 do
			for _, player in Store.near(Store.new(backend, clock), 1850, true) do
				if player.power < 1700 or player.power > 2100 then
					error(`power {player.power}`)
				end
				if not seen[player.userId] then
					seen[player.userId] = true
					count += 1
				end
			end
		end
		-- One read has 100 of them at most. Always the same place would never show more than that.
		if count < 200 then
			error(`20 reads showed only {count} of 1000 players`)
		end
	end)

	t.test("attacks on someone away wait, the newest only, and are told once", function()
		local store = Store.new(Store.standIn())
		for index = 1, Config.LOG_SIZE + 5 do
			Store.attack(store, 7, { { id = `a{index}` } })
		end
		local waiting = Store.takeAttacks(store, 7)
		same("capped", #waiting, Config.LOG_SIZE)
		same("newest first", waiting[1].id, `a{Config.LOG_SIZE + 5}`)
		same("once", #Store.takeAttacks(store, 7), 0)
		Store.attack(store, 7, { { id = "b" } })
		Store.forget(store, 1, 7)
		same("forgotten", #Store.takeAttacks(store, 7), 0)
	end)

	-- One hero a side, standing where they fight.
	local function duel(mine, theirs, rules)
		local function team(id)
			return { { id = id, slot = 1, level = 60, grade = 0 } }
		end
		return Sim.duel(team(mine), team(theirs), nil, nil, Random.new(1), rules)
	end
	local byOrigin = {}
	for id, hero in HeroDefinitions do
		if hero.rarity == "Epic" then
			byOrigin[hero.origin] = byOrigin[hero.origin] or id
		end
	end

	t.test("origins count in the arena and never in a challenge", function()
		same("challenge", (duel("ShieldHero", "ArrowHero")).origins, false)
		same("challenge's rival", (duel("ShieldHero", "ArrowHero")).rival.origins, false)
		same("challenge is on AUTO", (duel("ShieldHero", "ArrowHero")).auto, true)
		local arena = duel("ShieldHero", "ArrowHero", { origins = true, manual = true })
		same("arena", arena.origins, true)
		same("arena's rival", arena.rival.origins, true)
		same("taps", arena.auto, false)
		same("the rival never waits", arena.rival.auto, true)
	end)

	t.test("both teams have more health in the arena, and not in a challenge", function()
		local team = Teams.members(teamAt(20000))
		local plain = Sim.duel(team, team, nil, nil, Random.new(1))
		local arena = Sim.duel(team, team, nil, nil, Random.new(1), { health = Config.HEALTH })
		same("fighters", #arena.fighters, #plain.fighters)
		for index, hero in arena.fighters do
			local before = plain.fighters[index]
			same(`{hero.defId}'s health`, hero.maxHp, math.round(before.maxHp * Config.HEALTH))
			same(`{hero.defId} starts full`, hero.hp, hero.maxHp)
			same(`{hero.defId}'s attack`, hero.attack, before.attack)
		end
	end)

	t.test("each weekly rule reaches the heroes it names, on both sides, and nobody else", function()
		for season = 1, 2 do
			for week = 1, Config.SEASON_WEEKS do
				local rule = Weeks.rule(season, week)
				if rule.origin then
					local named = assert(byOrigin[rule.origin], rule.origin)
					local other
					for origin, id in byOrigin do
						if origin ~= rule.origin then
							other = id
						end
					end
					local with, without = duel(named, other, { week = rule }), duel(named, other)
					local mirrored = duel(other, named, { week = rule })
					local function changed(one, two)
						local hero, plain = one.fighters[1], two.fighters[1]
						local shielded = hero.statuses.Shield ~= nil and plain.statuses.Shield == nil
						if shielded or hero.maxHp ~= plain.maxHp then
							return true
						end
						for key, value in hero do
							if typeof(value) == "number" and value ~= plain[key] then
								return true
							end
						end
						return false
					end
					same(`{rule.id} on the named hero`, changed(with, without), true)
					same(`{rule.id} on the other`, changed(with.rival, without.rival), false)
					same(`{rule.id} on the rival's`, changed(mirrored.rival, duel(other, named).rival), true)
				end
			end
		end
	end)

	-- A session with one made-up player, whose messages land in `sent`.
	local function room(auto, level, theirLevel, speed, hold)
		local h = { time = 100, sent = {}, results = {}, broke = 0 }
		h.player = { UserId = 1, Name = "Me" }
		h.session = Session.new({
			hold = hold,
			now = function()
				return h.time
			end,
			guid = function()
				return "fight"
			end,
			send = function(_, kind, value)
				h.sent[kind] = value
			end,
			finished = function(_, won, left)
				table.insert(h.results, { won = won, left = left })
				return { points = 30 }
			end,
			broken = function()
				h.broke += 1
			end,
			-- (No 3X SPEED pass.)
			pickSpeed = function(_, wanted)
				h.picked = wanted
				return if wanted == 3 then 1 else wanted
			end,
		})
		local mine, theirs = save(level or 100), save(theirLevel or 1)
		local make = Sim.duel
		Sim.duel = function(...)
			local battle, roster = make(...)
			h.battle = battle
			return battle, roster
		end
		local ok, err = pcall(h.session.start, h.player, {
			mine = Teams.build(mine, mine.team),
			theirs = Teams.build(theirs, theirs.team),
			week = Weeks.rule(1, 1),
			auto = auto ~= false,
			speed = speed or 1,
			about = { name = "Rival" },
		})
		Sim.duel = make
		assert(ok, err)
		function h.run(seconds)
			for _ = 1, math.ceil(seconds * BattleConfig.TICK_RATE) do
				if h.sent.Result then
					return
				end
				h.time += 1 / BattleConfig.TICK_RATE
				h.session.step(1 / BattleConfig.TICK_RATE)
			end
		end
		return h
	end

	t.test("a fight waits for its pictures after the intro, but not forever", function()
		local h = room(true, 100, 100, 1, 4)
		h.time += Config.INTRO_SECONDS + 1
		h.session.handle(h.player, "Loaded", "another")
		h.session.step(0.2)
		same("still", h.battle.elapsed, 0)
		h.session.handle(h.player, "Loaded", "fight")
		h.session.step(0.2)
		t.expect.truthy(h.battle.elapsed > 0)
		h = room(true, 100, 100, 1, 4)
		h.time += Config.INTRO_SECONDS + 3.9
		h.session.step(0.2)
		same("still waiting", h.battle.elapsed, 0)
		h.time += 0.2
		h.session.step(0.2)
		t.expect.truthy(h.battle.elapsed > 0)
	end)

	t.test("a fight starts, plays out and is over by its limit", function()
		local h = room()
		same("start", h.sent.Start.split, 4)
		same("eight heroes", #h.sent.Start.roster, 8)
		h.run(Config.INTRO_SECONDS + Config.FIGHT_SECONDS + 2)
		same("won", h.sent.Result.outcome, "VICTORY")
		same("told once", #h.results, 1)
		same("what it changed", h.sent.Result.changed.points, 30)
		same("still active on the result", h.session.active(h.player), true)
		same("not fighting", h.session.fighting(h.player), false)
		h.session.handle(h.player, "Return")
		same("released", h.session.active(h.player), false)
		same("closed", h.sent.Close.id, "fight")
		local weak = room(true, 1, 100)
		weak.run(Config.INTRO_SECONDS + Config.FIGHT_SECONDS + 2)
		same("lost", weak.sent.Result.outcome, "DEFEAT")
		local even = room(true, 100, 100)
		even.run(Config.INTRO_SECONDS + Config.FIGHT_SECONDS + 2)
		t.expect.truthy(even.sent.Result)
		same("nothing broke", h.broke + weak.broke + even.broke, 0)
	end)

	t.test("forfeiting and leaving lose, and a result lets go by itself", function()
		local h = room()
		h.session.handle(h.player, "Forfeit")
		same("lost", h.results[1].won, false)
		h.time += Config.RESULT_SECONDS + 1
		h.session.step(0.1)
		same("let go", h.session.active(h.player), false)
		h = room()
		h.session.remove(h.player)
		same("left", h.results[1].left, true)
		same("no result sent", h.sent.Result, nil)
		same("gone", h.session.active(h.player), false)
	end)

	-- Runs up to `seconds` and counts the ultimates that started, by fighter id.
	local function ultimates(h, seconds, started)
		local send = h.sent
		for _ = 1, math.ceil(seconds * BattleConfig.TICK_RATE) do
			send.Step = nil
			h.run(1 / BattleConfig.TICK_RATE)
			for _, event in if send.Step then send.Step.events else {} do
				if event.kind == "UltimateStart" then
					started[event.id] = (started[event.id] or 0) + 1
				end
			end
		end
		return started
	end

	t.test("a fight goes at 1x, 2x or 3x", function()
		for _, speed in BattleConfig.SPEEDS do
			local h = room(true, 100, 100, speed)
			same("the screen is told", h.sent.Start.speed, speed)
			h.time += Config.INTRO_SECONDS
			for _, fighter in h.battle.fighters do
				fighter.maxHp *= 1000
				fighter.hp = fighter.maxHp
			end
			-- (Before the first ultimate: the fight's clock stands still while one plays.)
			h.run(1)
			assert(math.abs(h.battle.elapsed - speed) < 0.11, `{speed}x: {h.battle.elapsed} s in 1`)
		end
		local h = room(true, 100, 100)
		h.session.handle(h.player, "Speed", 2)
		same("the player's is asked for", h.picked, 2)
		same("told", h.sent.Speed.speed, 2)
		same("theirs", h.sent.Speed.locked, false)
		h.session.handle(h.player, "Speed", 3)
		same("without the pass", h.sent.Speed.speed, 1)
		same("it says so", h.sent.Speed.locked, true)
		h.sent.Speed = nil
		for _, wrong in { 0, 4, 1.5, 100, "2", 0 / 0 } do
			h.session.handle(h.player, "Speed", wrong)
		end
		h.session.handle(h.player, "Speed")
		same("nothing else counts", h.sent.Speed, nil)
	end)

	t.test("without AUTO an ultimate waits for a tap on your own hero", function()
		local h = room(false, 100, 100)
		local first = h.battle.fighters[1]
		-- Nobody falls while this runs: a fight is often over in ten seconds.
		for _, fighter in h.battle.fighters do
			fighter.maxHp *= 1000
			fighter.hp = fighter.maxHp
		end
		ultimates(h, Config.INTRO_SECONDS + 1, {})
		first.energy = BattleConfig.ENERGY_MAX
		same("none by itself", ultimates(h, 3, {})[first.id], nil)
		h.session.handle(h.player, "Ultimate", h.sent.Start.roster[5].id)
		h.session.handle(h.player, "Ultimate", "x")
		same("nor by a tap on another", ultimates(h, 2, {})[first.id], nil)
		first.energy = BattleConfig.ENERGY_MAX
		h.session.handle(h.player, "Ultimate", first.id)
		t.expect.truthy(ultimates(h, 6, {})[first.id])
		same("other actions aren't its", h.session.handle(h.player, "Buy", "Egg"), false)
	end)

	t.test("a tap while the hero can't act goes off once it can", function()
		local h = room(false, 100, 1)
		local first = h.battle.fighters[1]
		h.time += Config.INTRO_SECONDS
		first.energy = BattleConfig.ENERGY_MAX
		-- Out of the fight for longer than the test runs, so it can't act (BattleSim's canAct).
		first.sanctuary = { owner = first, remaining = 1000 }
		h.session.handle(h.player, "Ultimate", first.id)
		same("not yet", h.battle.requested[first.id], nil)
		h.session.step(1 / BattleConfig.TICK_RATE)
		same("still not", h.battle.requested[first.id], nil)
		first.sanctuary = nil
		first.energy = BattleConfig.ENERGY_MAX
		local started = ultimates(h, 3, {})
		t.expect.truthy(started[first.id] or h.battle.requested[first.id])
	end)
end
