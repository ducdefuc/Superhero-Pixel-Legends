-- The leaderboards (docs/LEADERBOARD.md): the server side (LB1), and how the page puts a board
-- together from the server's answers (LB2). Run in Studio's UnitTest runner on a playtest server. Two
-- servers share one stand-in, on a clock the test moves; no real stores.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.Leaderboard.LeaderboardConfig)
	local Rules = require(F.Leaderboard.LeaderboardRules)
	local List = require(F.Leaderboard.LeaderboardList)
	local Store = require(S.Leaderboard.LeaderboardStore)
	local LeaderboardProgress = require(S.Leaderboard.LeaderboardProgress)
	local Progress = require(S.PlayerData.Progress)
	local EmblemStats = require(F.Emblems.EmblemStats)
	local HeroDefinitions = require(F.Heroes.HeroDefinitions)
	local HeroStats = require(F.Heroes.HeroStats)

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local function numbers(changes)
		local n = { power = 1, level = 1, xp = 0, wave = 1, waveAt = 1, hero = 1, summons = 1, playtime = 1 }
		for key, value in changes or {} do
			n[key] = value
		end
		return n
	end
	local function card(userId, name)
		local player = {
			userId = userId,
			name = name or `p{userId}`,
			displayName = name or `P{userId}`,
			level = 1,
			power = 1,
			bestWave = 1,
			raidsWon = 0,
			playtime = 1,
			team = {},
			vip = 0,
		}
		return { player = player, seen = 5 }
	end
	-- Two servers, `a` and `b`, on one stand-in.
	local function pair()
		local h = { at = 1000, db = Store.standIn() }
		local function now()
			return h.at
		end
		h.a = Store.new(h.db, now)
		h.b = Store.new(h.db, now)
		return h
	end
	local function post(server, userId, changes)
		Store.note(server, userId, Rules.scores(numbers(changes)), card(userId))
		return Store.send(server, userId)
	end
	local function order(rows)
		local ids = {}
		for _, row in rows do
			table.insert(ids, row.userId)
		end
		return table.concat(ids, ",")
	end
	local function heroIds()
		local ids = {}
		for id in HeroDefinitions do
			table.insert(ids, id)
		end
		table.sort(ids)
		return ids
	end

	t.test("six boards, in the owner's words", function()
		same("boards", #Config.BOARDS, 6)
		for _, id in { "Power", "Level", "Wave", "Hero", "Summons", "Playtime" } do
			t.expect.truthy(Rules.board(id))
		end
		for _, bad in { "Nope", "power", 5, true, {} } do
			t.expect.falsy(Rules.board(bad))
		end
		t.expect.falsy(Rules.board(nil))
	end)

	t.test("LEVEL: XP breaks a tie, a level always beats XP", function()
		local low = Rules.scores(numbers({ level = 57, xp = 10 })).Level
		local high = Rules.scores(numbers({ level = 57, xp = 11 })).Level
		local next = Rules.scores(numbers({ level = 58, xp = 0 })).Level
		t.expect.truthy(high > low)
		t.expect.truthy(next > high)
		t.expect.truthy(next > Rules.scores(numbers({ level = 57, xp = 5e12 })).Level)
		same("shown", Rules.value("Level", high), 57)
	end)

	t.test("WAVE: whoever got there first is higher, a wave always beats time", function()
		local now = 1797897600
		local first = Rules.scores(numbers({ wave = 125, waveAt = now })).Wave
		local later = Rules.scores(numbers({ wave = 125, waveAt = now + 1 })).Wave
		local further = Rules.scores(numbers({ wave = 126, waveAt = now + 1e8 })).Wave
		t.expect.truthy(first > later)
		t.expect.truthy(further > first)
		for _, at in { 0, 1, now, 9e9, 1e12 } do
			same(
				`wave shown at {at}`,
				Rules.value("Wave", Rules.scores(numbers({ wave = 125, waveAt = at })).Wave),
				125
			)
		end
	end)

	t.test("scores are exact whole numbers, whatever goes in", function()
		local odd = Rules.scores(numbers({ power = 12.9, level = 0 / 0, xp = -5, wave = -3, summons = math.huge }))
		same("power", odd.Power, 12)
		same("level", odd.Level, 0)
		same("wave", odd.Wave, 0)
		local big = Rules.scores(numbers({ level = 1e9, xp = 1e9, wave = 1e9, power = 1e300, playtime = 1e300 }))
		for id, score in big do
			t.expect.truthy(score % 1 == 0 and score < 2 ^ 53 and score > 0)
			same(`{id} is exact`, score + 1 - score, 1)
		end
		same("a big level is still exact", Rules.value("Level", Rules.scores(numbers({ level = 9000 })).Level), 9000)
	end)

	t.test("equal scores share a rank and the next one skips", function()
		local rows = Rules.merge({}, { [1] = 50, [2] = 90, [3] = 50, [4] = 10 }, 100)
		same("order", order(rows), "2,1,3,4")
		same("ranks", table.concat(Rules.ranks(rows), ","), "1,2,2,4")
	end)

	t.test("this server's players replace what the store has", function()
		local rows = { { userId = 1, score = 90 }, { userId = 2, score = 50 } }
		same("up", order(Rules.merge(rows, { [2] = 95 }, 100)), "2,1")
		same("down", order(Rules.merge(rows, { [1] = 40 }, 100)), "2,1")
		same("a 0 isn't on the board", order(Rules.merge(rows, { [1] = 0 }, 100)), "2")
		-- A full board: 1 falls below the last place read, so someone unread may be above them.
		same("dropped", order(Rules.merge(rows, { [1] = 40 }, 2)), "2")
		same("kept to size", order(Rules.merge(rows, { [3] = 70 }, 2)), "1,3")
	end)

	t.test("numbers as text", function()
		same("power", Rules.text("Power", 1234567), "1,234,567")
		same("small", Rules.text("Summons", 999), "999")
		same("thousand", Rules.text("Hero", 1000), "1,000")
		same("six digits", Rules.text("Hero", 100000), "100,000")
		same("level", Rules.text("Level", 57), "LV 57")
		same("wave", Rules.text("Wave", 124), "WAVE 124")
		same("minutes", Rules.text("Playtime", 59 * 60 + 59), "59M")
		same("hours", Rules.text("Playtime", 123 * 3600 + 45 * 60), "123H 45M")
		same("many hours", Rules.text("Playtime", 1234 * 3600), "1,234H 0M")
	end)

	t.test("a save's numbers: the strongest hero can be off the team", function()
		local data = Progress.template()
		local ids = heroIds()
		for index, id in ids do
			data.heroes[id] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
			if index <= 4 then
				data.team[index] = id
			end
		end
		local star = ids[#ids]
		data.heroes[star].level = 100
		data.heroes[star].grade = 5
		data.heroes.NotInTheGame = { level = 100, xp = 0, grade = 5, bondLevel = 1, bondXp = 0 }
		data.level, data.xp, data.bestWave, data.bestWaveAt, data.playtime = 30, 7, 40, 99, 3600
		data.rewards.stats.summons = 1234
		local n, strongest = LeaderboardProgress.numbers(data)
		local bonuses = EmblemStats.heroBonuses(data.gear, data.emblems, data.heroes, nil)
		same("strongest", strongest, star)
		same("its power", n.hero, HeroStats.power(star, 100, 5, bonuses[star]))
		same("team power", n.power, HeroStats.teamPower(data.team, data.heroes, bonuses))
		same("the rest", `{n.level} {n.xp} {n.wave} {n.waveAt} {n.summons} {n.playtime}`, "30 7 40 99 1234 3600")
		local empty, nobody = LeaderboardProgress.numbers(Progress.template())
		same("a new save's hero", empty.hero, 0)
		same("a new save's summons", empty.summons, 0)
		same("no hero", nobody, nil)
	end)

	t.test("bestWaveAt moves only when the best wave goes up", function()
		local data = Progress.template()
		Progress.normalize(data)
		same("none yet", data.bestWaveAt, 0)
		local before = os.time()
		Progress.clearWave(data, 3)
		same("best", data.bestWave, 3)
		t.expect.truthy(data.bestWaveAt >= before)
		data.bestWaveAt = 500
		Progress.clearWave(data, 2)
		Progress.clearWave(data, 3)
		same("a lower or equal wave leaves the best", data.bestWave, 3)
		same("and its time", data.bestWaveAt, 500)
		Progress.normalize(data)
		same("loading keeps it", data.bestWaveAt, 500)
		-- A save from before the field, and nonsense in it.
		for _, bad in { 0, -5, "x", 1e15 } do
			data.bestWaveAt = bad
			Progress.normalize(data)
			t.expect.truthy(data.bestWaveAt >= before and data.bestWaveAt <= os.time())
		end
	end)

	t.test("two servers share the boards", function()
		local h = pair()
		t.expect.truthy(post(h.a, 1, { power = 500, summons = 10 }))
		t.expect.truthy(post(h.b, 2, { power = 900, summons = 5 }))
		same("A's power board", order(Store.rows(h.a, "Power")), "2,1")
		same("B's power board", order(Store.rows(h.b, "Power")), "2,1")
		same("B's summons board", order(Store.rows(h.b, "Summons")), "1,2")
	end)

	t.test("power goes down as well as up", function()
		local h = pair()
		post(h.a, 1, { power = 500 })
		post(h.b, 2, { power = 400 })
		same("before", order(Store.rows(h.b, "Power")), "1,2")
		post(h.a, 1, { power = 300 })
		same("their own server shows it at once", order(Store.rows(h.a, "Power")), "2,1")
		same("another keeps its copy", order(Store.rows(h.b, "Power")), "1,2")
		h.at += Config.BOARD_KEEP
		same("until it reads again", order(Store.rows(h.b, "Power")), "2,1")
	end)

	t.test("only changes are sent, and never a 0", function()
		local h = pair()
		local sent = {}
		local setScore = h.db.setScore
		h.db.setScore = function(board, userId, score)
			table.insert(sent, board)
			setScore(board, userId, score)
		end
		post(h.a, 1, { wave = 0, summons = 0 })
		same("first", table.concat(sent, ","), "Power,Level,Hero,Playtime")
		table.clear(sent)
		post(h.a, 1, { wave = 0, summons = 0, playtime = 60 })
		same("then", table.concat(sent, ","), "Playtime")
	end)

	t.test("a failing store: what failed is sent next time, an old board stands in", function()
		local h = pair()
		post(h.a, 1, { power = 500 })
		Store.rows(h.a, "Power")
		local down = true
		local setScore, top = h.db.setScore, h.db.top
		h.db.setScore = function(board, userId, score)
			if down and board == "Power" then
				error("busy")
			end
			setScore(board, userId, score)
		end
		h.db.top = function(board, count)
			if down then
				error("busy")
			end
			return top(board, count)
		end
		t.expect.falsy(post(h.a, 1, { power = 800, summons = 9 }))
		h.at += Config.BOARD_KEEP
		same("the old board with their own new score", Store.rows(h.a, "Power")[1].score, 800)
		same("a server that never read it has none", Store.rows(h.b, "Power"), nil)
		down = false
		same("no new try straight away", Store.rows(h.b, "Power"), nil)
		h.at += Config.RETRY_AFTER
		same("the failed score isn't there", Store.rows(h.b, "Power")[1].score, 500)
		same("the others went", Rules.value("Summons", Store.rows(h.b, "Summons")[1].score), 9)
		t.expect.truthy(Store.send(h.a, 1))
		h.at += Config.BOARD_KEEP
		same("sent the next time", Store.rows(h.b, "Power")[1].score, 800)
	end)

	t.test("leaving: the last numbers go out, and another server's newer ones aren't hidden", function()
		local h = pair()
		post(h.a, 1, { power = 500 })
		Store.note(h.a, 1, Rules.scores(numbers({ power = 650 })), card(1))
		Store.left(h.a, 1)
		Store.send(h.a, 1)
		t.expect.falsy(Store.isSending(h.a))
		same("sent", Store.rows(h.b, "Power")[1].score, 650)
		-- They play on in B.
		post(h.b, 1, { power = 700 })
		h.at += Config.BOARD_KEEP
		same("A lets go of its copy", Store.rows(h.a, "Power")[1].score, 700)
		-- Back in A with the numbers A last sent: they still have to go out again.
		post(h.a, 1, { power = 650 })
		h.at += Config.BOARD_KEEP
		same("coming back sends again", h.db.top("Power", 1)[1].score, 650)
	end)

	t.test("numbers that change during a send go out too", function()
		local h = pair()
		local setCard = h.db.setCard
		local once = true
		h.db.setCard = function(userId, value)
			if once then
				once = false
				Store.note(h.a, 1, Rules.scores(numbers({ power = 222 })), card(1))
				same("a second send leaves it to the first", Store.send(h.a, 1), false)
				t.expect.truthy(Store.isSending(h.a))
			end
			setCard(userId, value)
		end
		t.expect.truthy(post(h.a, 1, { power = 111 }))
		same("the newest", h.db.top("Power", 1)[1].score, 222)
		t.expect.falsy(Store.isSending(h.a))
	end)

	t.test("cards: another server reads them once, and only within its reads", function()
		local h = pair()
		post(h.a, 1, { power = 500 })
		Store.rows(h.b, "Power")
		local reads = 0
		local getCard, allowed = h.db.getCard, false
		h.db.getCard = function(userId)
			reads += 1
			return getCard(userId)
		end
		h.db.canRead = function()
			return allowed
		end
		local cards, missing = Store.known(h.b, { 1 })
		same("not in yet", cards[1], nil)
		same("to read", #missing, 1)
		Store.readCards(h.b, missing)
		same("held back", reads, 0)
		allowed = true
		Store.readCards(h.b, missing)
		cards, missing = Store.known(h.b, { 1 })
		same("in", cards[1].player.name, "p1")
		same("nothing left", #missing, 0)
		h.at += Config.CARD_KEEP
		cards, missing = Store.known(h.b, { 1 })
		same("an old card still shows", cards[1].player.name, "p1")
		same("but is read again", #missing, 1)
		same("reads", reads, 1)
	end)

	t.test("cards from an older version lose what left the game", function()
		local hero = heroIds()[1]
		local old = card(1)
		old.player.team = {
			{ heroId = "GoneHero", level = 5, grade = 0, bondLevel = 1, gear = {} },
			{
				heroId = hero,
				level = 5,
				grade = 2,
				bondLevel = 1,
				emblem = "GoneEmblem",
				gear = { { id = 1, gearId = "GoneGear", quality = 1, hero = hero, level = 0 } },
			},
		}
		old.player.icon = { heroId = "GoneHero" }
		old.player.pet = { id = 1, petId = "GonePet", quality = 1, stars = 0 }
		old.hero = { heroId = "GoneHero", level = 5, grade = 0, bondLevel = 1, gear = {} }
		local clean = Rules.cleanCard(old)
		same("team", #clean.player.team, 1)
		same("the hero left", clean.player.team[1].heroId, hero)
		same("gear", #clean.player.team[1].gear, 0)
		same("emblem", clean.player.team[1].emblem, nil)
		same("icon, the team's first hero instead", clean.player.icon.heroId, hero)
		same("pet", clean.player.pet, nil)
		same("strongest", clean.hero, nil)
		for _, bad in { 5, "x", {}, { player = {} }, { player = { userId = 1 } } } do
			t.expect.falsy(Rules.cleanCard(bad))
		end
		t.expect.falsy(Rules.cleanCard(nil))
	end)

	t.test("every player has a picture, picked or not", function()
		local PlayersService = require(S.Players.PlayersService)
		local default = require(F.PlayerData.PlayerDataConfig).DEFAULT_ICON_HERO
		t.expect.truthy(HeroDefinitions[default])
		local ids = heroIds()
		local data = Progress.template()
		Progress.normalize(data)
		same("no heroes yet", PlayersService.iconOf(data).heroId, default)
		for index = 1, 3 do
			data.heroes[ids[index]] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		end
		data.heroes[ids[2]].ascended = true
		-- Nobody in the first place: the next hero on the team shows, in the form they have it in.
		t.expect.truthy(Progress.setTeam(data, { "", "", ids[2], ids[1] }))
		same("first place open", PlayersService.iconOf(data).heroId, ids[2])
		same("in its form", PlayersService.iconOf(data).ascended, true)
		t.expect.truthy(Progress.setIconHero(data, ids[3]))
		same("picked", PlayersService.iconOf(data).heroId, ids[3])
		data.heroes[ids[3]] = nil
		same("picked one gone", PlayersService.iconOf(data).heroId, ids[2])
		-- A stored card without one, from before.
		same("old card, no team", Rules.cleanCard(card(1)).player.icon.heroId, default)
	end)

	t.test("the page's view: 20 rows at a time, your own place, what it takes to get in", function()
		local rows = {}
		for index = 1, 100 do
			rows[index] = { userId = index, score = 1000 - index }
		end
		local first = Rules.view("Power", rows, 1, { [1] = card(1, "Ann") }, 30, 970)
		same("rows", #first.rows, Config.PAGE)
		same("name", first.rows[1].name, "Ann")
		same("no card yet", first.rows[2].name, nil)
		same("your rank, further down", first.you.rank, 30)
		same("to get in", first.last, 900)
		local last = Rules.view("Power", rows, 81, {}, 500, 12)
		same("last rows", `{#last.rows} {last.rows[20].rank}`, "20 100")
		same("outside", last.you.rank, nil)
		same("your number", last.you.value, 12)
		local short = Rules.view("Power", { rows[1] }, 21, {}, 1, nil)
		same("past the end", #short.rows, 0)
		same("not loaded yet", short.you, nil)
		same("room left", short.last, nil)
	end)

	t.test("forget takes a player off everything", function()
		local h = pair()
		post(h.a, 1, { power = 500 })
		post(h.a, 2, { power = 400 })
		Store.left(h.a, 1)
		Store.rows(h.b, "Power")
		t.expect.truthy(Store.listed(h.b, 1))
		t.expect.truthy(Store.forget(h.b, 1))
		for _, board in Config.BOARDS do
			same(`{board.id} after`, order(h.db.top(board.id, 100)), "2")
		end
		same("its own copy", order(Store.rows(h.b, "Power")), "2")
		same("card", h.db.getCard(1), nil)
		t.expect.falsy(Store.listed(h.b, 1))
		t.expect.falsy(Store.listed(h.b, 777))
	end)

	t.test("your own row has your picture, on the board or not", function()
		local hero = heroIds()[1]
		local mine = card(9, "Me")
		mine.player.icon = { heroId = hero }
		mine.player.vip = 4
		mine.hero = { heroId = hero, level = 7, grade = 2, bondLevel = 1, gear = {} }
		local rows = { { userId = 1, score = 50 } }
		local you = Rules.view("Power", rows, 1, { [9] = mine }, 9, 10).you
		same("icon", you.look.icon.heroId, hero)
		same("a card from before borders could be picked", `{you.look.vipBorder} {you.look.vipCrown}`, "4 4")
		mine.player.vipBorder, mine.player.vipCrown = 2, 3
		you = Rules.view("Power", rows, 1, { [9] = mine }, 9, 10).you
		same("the picked ones", `{you.look.vipBorder} {you.look.vipCrown}`, "2 3")
		same("no hero on POWER", you.hero, nil)
		same("rank", you.rank, nil)
		same("hero on HERO", Rules.view("Hero", rows, 1, { [9] = mine }, 9, 10).you.hero.level, 7)
		-- Its build comes with it: Bond level, emblem, and the gear it wears by slot.
		local GearDefinitions = require(F.Gear.GearDefinitions)
		local emblem = next(require(F.Emblems.EmblemDefinitions))
		local gearId = next(GearDefinitions)
		local slot = GearDefinitions[gearId].slot
		mine.hero.bondLevel, mine.hero.emblem = 6, emblem
		mine.hero.gear = { { id = 3, gearId = gearId, quality = 0.5, hero = hero, level = 4 } }
		local build = Rules.view("Hero", rows, 1, { [9] = mine }, 9, 10).you.hero
		same("Bond and emblem", `{build.bondLevel} {build.emblem}`, `6 {emblem}`)
		same("gear", `{build.gear[slot].gearId} +{build.gear[slot].level}`, `{gearId} +4`)
		local open = 0
		for _, other in require(F.Gear.GearConfig).SLOTS do
			open += if build.gear[other] == nil then 1 else 0
		end
		same("the other slots stay open", open, 2)
	end)

	t.test("when they were last here", function()
		same("now", Rules.ago(0), "JUST NOW")
		same("a clock a bit ahead", Rules.ago(-30), "JUST NOW")
		same("minutes", Rules.ago(12 * 60 + 5), "12 MINUTES AGO")
		same("an hour", Rules.ago(3600), "1 HOUR AGO")
		same("hours", Rules.ago(23 * 3600), "23 HOURS AGO")
		same("a day", Rules.ago(86400), "1 DAY AGO")
		same("days", Rules.ago(400 * 86400), "400 DAYS AGO")
	end)

	-- A server for the page: `ids` are the board's players, highest first, and may change.
	local function serve(ids, from, names)
		local rows, cards = {}, {}
		for index, userId in ids do
			rows[index] = { userId = userId, score = 1000 - index }
			if names ~= false then
				cards[userId] = card(userId)
			end
		end
		return Rules.view("Power", rows, from, cards, 1, 5)
	end
	local function count(first, last)
		local ids = {}
		for id = first, last do
			table.insert(ids, id)
		end
		return ids
	end
	-- Answers what the list asks for until it's done, at most 60 times.
	local function settle(list, ids)
		for asks = 0, 60 do
			local from = List.next(list)
			if from == nil then
				return asks
			end
			List.answer(list, serve(if typeof(ids) == "function" then ids(asks) else ids, from))
		end
		error("the list never stops asking", 2)
	end

	t.test("page: 20 rows at first, more as it scrolls, up to the end", function()
		local list, ids = List.new("Power"), count(1, 45)
		same("asks from the top", List.next(list), 1)
		same("once", List.next(list), nil)
		t.expect.falsy(list.loaded)
		t.expect.truthy(List.answer(list, serve(ids, 1)))
		same("rows", #list.shown.rows, 20)
		same("nothing more by itself", List.next(list), nil)
		List.more(list)
		settle(list, ids)
		same("rows", #list.shown.rows, 39)
		List.more(list)
		settle(list, ids)
		List.more(list)
		same("at the end", List.next(list), nil)
		same("in order", order(list.shown.rows), table.concat(ids, ","))
	end)

	t.test("page: an empty board and a short one", function()
		local list = List.new("Power")
		settle(list, {})
		t.expect.truthy(list.loaded)
		same("rows", #list.shown.rows, 0)
		List.more(list)
		same("asks no more", List.next(list), nil)
		local short = List.new("Power")
		settle(short, { 4, 2 })
		same("order", order(short.shown.rows), "4,2")
	end)

	t.test("page: ranks that move between two asks repeat and skip nobody", function()
		-- 20 slips to 21st, 5 falls to 30th, 5 falls off the board, 99 joins at the top.
		local slipped = count(1, 45)
		slipped[20], slipped[21] = 21, 20
		local fell = count(1, 45)
		table.remove(fell, 5)
		table.insert(fell, 30, 5)
		-- Past the page being asked for: no repeat and the same total, but 21 would be missing.
		local far = count(1, 45)
		table.remove(far, 5)
		table.insert(far, 44, 5)
		local gone = count(1, 45)
		table.remove(gone, 5)
		local joined = count(1, 45)
		table.insert(joined, 1, 99)
		for name, after in { slipped = slipped, fell = fell, far = far, gone = gone, joined = joined } do
			local list = List.new("Power")
			settle(list, count(1, 45))
			List.more(list)
			local from = List.next(list)
			List.answer(list, serve(after, from))
			same(`{name}: the old rows stay until the new are in`, #list.shown.rows, 20)
			settle(list, after)
			same(name, order(list.shown.rows), table.concat(after, ",", 1, 39))
		end
	end)

	t.test("page: a board that never stands still still ends, without repeats", function()
		local list = List.new("Power")
		settle(list, count(1, 100))
		for _ = 1, 4 do
			List.more(list)
			settle(list, function(asks)
				local ids = count(1, 100)
				table.insert(ids, 1, table.remove(ids, 20 + asks % 60))
				return ids
			end)
		end
		local seen = {}
		for _, row in list.shown.rows do
			t.expect.falsy(seen[row.userId])
			seen[row.userId] = true
		end
		t.expect.truthy(#list.shown.rows >= 80)
	end)

	t.test("page: names that come later fill in, for this board only", function()
		local list, ids = List.new("Power"), count(1, 30)
		List.next(list)
		List.answer(list, serve(ids, 1, false))
		same("a row without a name", list.shown.rows[3].name, nil)
		same("ask again from", table.concat(List.nameless(list), " "), "1")
		local other = serve(ids, 1)
		other.board = "Level"
		t.expect.falsy(List.answer(list, other))
		same("another board's answer", list.shown.rows[3].name, nil)
		t.expect.truthy(List.answer(list, serve(ids, 1)))
		same("filled in", list.shown.rows[3].name, "P3")
		same("still 20 rows", #list.shown.rows, 20)
		same("nobody nameless", #List.nameless(list), 0)
		List.more(list)
		List.answer(list, serve(ids, List.next(list), false))
		same("the second page's", table.concat(List.nameless(list), " "), "21")
		-- One without any card doesn't hold up the others.
		list.shown.rows[3].name = nil
		same("both", table.concat(List.nameless(list), " "), "1 21")
	end)

	t.test("page: failing, and trying again", function()
		local list, ids = List.new("Power"), count(1, 45)
		List.next(list)
		List.fail(list)
		t.expect.truthy(list.failed and not list.loaded)
		same("waits for the player", List.next(list), nil)
		List.retry(list)
		t.expect.falsy(list.failed)
		settle(list, ids)
		List.more(list)
		List.next(list)
		List.fail(list)
		same("what's there stays", #list.shown.rows, 20)
		List.retry(list)
		settle(list, ids)
		same("and goes on", #list.shown.rows, 39)
		-- An answer that comes after the page gave up on it.
		local late = List.new("Power")
		List.next(late)
		List.fail(late)
		List.answer(late, serve(ids, 1))
		t.expect.truthy(late.loaded and not late.failed)
	end)

	t.test("page: opening a board again shows the old rows until the new are in", function()
		local list = List.new("Power")
		settle(list, count(1, 45))
		List.more(list)
		settle(list, count(1, 45))
		List.more(list)
		local old = List.next(list)
		List.refresh(list)
		same("old rows", #list.shown.rows, 39)
		same("from the top", List.next(list), 1)
		List.answer(list, serve(count(1, 45), old))
		same("an answer from before does nothing", #list.shown.rows, 39)
		List.answer(list, serve({ 7, 8 }, 1))
		same("the new rows", order(list.shown.rows), "7,8")
	end)
end
