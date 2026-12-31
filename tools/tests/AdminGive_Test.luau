-- The admin panel's grants (docs/ADMIN_PANEL.md): every entry of the catalog into a save, what counts as spending left
-- alone, a repeated message, full bags, regions, and what's refused (someone who isn't an admin, unknown ids, amounts that
-- aren't whole numbers from 1 up to the most, an unknown player), the log, and the gifts a player hasn't seen. Run in
-- Studio's UnitTest runner on a playtest server. Made-up saves, players and stores only.
return function(t)
	local HttpService = game:GetService("HttpService")
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local ArenaConfig = require(F.Arena.ArenaConfig)
	local AuctionConfig = require(F.Auction.AuctionConfig)
	local Catalog = require(F.Admin.GrantCatalog)
	local DoomTokens = require(F.Events.DoomTokens)
	local EventOffers = require(F.Shop.EventOffers)
	local GearStats = require(F.Gear.GearStats)
	local GuildConfig = require(F.Guild.GuildConfig)
	local HeroDefinitions = require(F.Heroes.HeroDefinitions)
	local HeroPassRules = require(F.HeroPass.HeroPassRules)
	local LimitedEvents = require(F.Events.LimitedEvents)
	local LootBags = require(F.Bag.LootBags)
	local NewYearConfig = require(F.Events.NewYearConfig)
	local Passes = require(F.Shop.Passes)
	local PetStats = require(F.Pets.PetStats)
	local ShopConfig = require(F.Shop.ShopConfig)
	local SummonConfig = require(F.Summon.SummonConfig)
	local AdminConfig = require(S.Admin.AdminConfig)
	local AdminLog = require(S.Admin.AdminLog)
	local GrantDesk = require(S.Admin.GrantDesk)
	local GrantService = require(S.Admin.GrantService)
	local Grants = require(S.Admin.Grants)
	local Progress = require(S.PlayerData.Progress)

	local ADMIN, PLAYER, STRANGER, NOBODY = 11, 22, 33, 44
	-- While the Doom Tokens' event and the New Year event both run, and in the guilds' first season.
	local EVENT = LimitedEvents[NewYearConfig.EVENT].startsAt + 3600
	assert(DoomTokens.on(EVENT), "the two events don't overlap any more: test each in its own time")
	local SEASON = GuildConfig.FIRST_MONDAY + 10 * 3600

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: {tostring(got)}, not {tostring(want)}`, 2)
		end
	end
	local function save()
		local data = Progress.template()
		Progress.normalize(data)
		return data
	end
	local function context(changes)
		local made = { now = EVENT, seasonNow = SEASON, restricted = false, random = Random.new(5) }
		for key, value in changes or {} do
			made[key] = value
		end
		return made
	end
	-- `body` with the guilds' season 1 open.
	local function inSeason(body)
		local before = GuildConfig.SEASON_ONE
		GuildConfig.SEASON_ONE = GuildConfig.FIRST_MONDAY
		local ok, err = pcall(body)
		GuildConfig.SEASON_ONE = before
		assert(ok, err)
	end
	local function grantOf(kind, id, count, grade)
		local grant, why = Catalog.check({
			kind = kind,
			id = id,
			count = count or 1,
			grade = grade or (if Catalog.isGraded(kind) then "S" else nil),
		})
		assert(grant, `{kind} {id}: {why}`)
		return grant
	end
	local nextId = 0
	local function arrive(data, grant, changes, id)
		nextId += 1
		return Grants.arrive(data, id or `gift{nextId}`, grant, context(changes))
	end
	local function give(data, kind, id, count, grade)
		local outcome, why = arrive(data, grantOf(kind, id, count, grade))
		same(`{kind} {id}`, outcome, "Given")
		same("why", why, "")
	end
	-- What a purchase leaves behind: VIP and its season, the receipts, the shop's log, the first buys, the passes.
	local function spending(data)
		return HttpService:JSONEncode({
			data.vip,
			data.receipts,
			data.shopLog,
			data.packsBought,
			data.passes,
			data.auction.slotReceipts,
		})
	end
	-- Fills the gear bag, but for `left` places.
	local function fillGear(data, left)
		local id = Catalog.list("Gear")[1].id
		while #data.gear < Passes.gearBag(data) - left do
			table.insert(data.gear, { id = 0, gearId = id, quality = 0, rolls = {}, hero = "", level = 0 })
		end
	end

	-- What's in the catalog -----------------------------------------------------------------------------------------

	t.test("the catalog: every kind has entries, each has a name and something that gives it", function()
		for _, kind in Catalog.KINDS do
			local list = Catalog.list(kind)
			assert(#list > 0, `{kind} is empty`)
			for _, entry in list do
				assert(#entry.name > 0 and entry.name == string.upper(entry.name), `{entry.id} has no name in capitals`)
				assert(entry.most >= 1 and entry.most % 1 == 0, `{entry.id}: {entry.most} at most`)
				assert(Grants.known(kind, entry.id), `nothing gives {kind} {entry.id}`)
				same("found", Catalog.find(kind, entry.id), entry)
			end
		end
		for id in HeroDefinitions do
			assert(Catalog.find("Hero", id), `{id} isn't in the catalog`)
		end
		same("gamepasses", #Catalog.list("Pass"), #ShopConfig.PASS_ORDER)
	end)

	-- Each kind into a save -----------------------------------------------------------------------------------------

	t.test("currencies, items and materials: exactly as many as asked, on top of what's there", function()
		local fields = {
			Gems = function(data)
				return data.gems
			end,
			InfinityGems = function(data)
				return data.infinityGems
			end,
			EmblemTokens = function(data)
				return data.emblemTokens
			end,
			MythicTokens = function(data)
				return data.mythicTokens
			end,
			ArenaTokens = function(data)
				return data.arena.tokens
			end,
			GuildTokens = function(data)
				return data.guild.tokens
			end,
			DoomTokens = function(data)
				return data.doom.tokens
			end,
			Fireworks = function(data)
				return data.newYear.bought
			end,
			Egg = function(data)
				return data.eggs
			end,
			SmallScroll = function(data)
				return data.scrolls.small
			end,
			MediumScroll = function(data)
				return data.scrolls.medium
			end,
			LargeScroll = function(data)
				return data.scrolls.large
			end,
			LuckyRecruit = function(data)
				return data.luckyRecruits
			end,
			ArenaTicket = function(data)
				return data.arenaTickets
			end,
			BossTicket = function(data)
				return data.guild.tickets
			end,
			Ore = function(data)
				return data.ore
			end,
			CelestialSeeds = function(data)
				return data.bossRush.seeds
			end,
		}
		for _, kind in { "Currency", "Item", "Material" } do
			for _, entry in Catalog.list(kind) do
				local id = entry.id
				local data = save()
				local count = fields[id]
					or function(of)
						if LootBags.byId[id] then
							return LootBags.held(of, id)
						end
						return of.materials[id] or 0
					end
				local before, spent = count(data), spending(data)
				give(data, kind, id, 3)
				same(`{id} once`, count(data) - before, 3)
				give(data, kind, id, entry.most)
				same(`{id} twice`, count(data) - before, 3 + entry.most)
				same("spending", spending(data), spent)
				same("gifts", #data.adminGifts, 2)
			end
		end
	end)

	t.test("gear and pets: every one of them, in the grade picked", function()
		for _, entry in Catalog.list("Gear") do
			local data = save()
			give(data, "Gear", entry.id, 2, "A")
			same("pieces", #data.gear, 2)
			for _, piece in data.gear do
				same("piece", piece.gearId, entry.id)
				same(`{entry.id}'s grade`, GearStats.grade(piece.quality), "A")
			end
			assert(data.gear[1].id ~= data.gear[2].id, "two pieces share an id")
		end
		for _, entry in Catalog.list("Pet") do
			local data = save()
			give(data, "Pet", entry.id, 2, "B")
			same("pets", #data.pets, 2)
			same("pet", data.pets[2].petId, entry.id)
			same(`{entry.id}'s grade`, PetStats.grade(data.pets[2].quality), "B")
			assert(data.pets[1].id ~= data.pets[2].id, "two pets share an id")
		end
		-- Every grade, many times: the quality never slips into the one beside it.
		for _, grade in Catalog.GRADES do
			local data = save()
			for _ = 1, 10 do
				give(data, "Gear", Catalog.list("Gear")[1].id, 5, grade)
				give(data, "Pet", Catalog.list("Pet")[1].id, 2, grade)
			end
			for _, piece in data.gear do
				same("gear's grade", GearStats.grade(piece.quality), grade)
			end
			for _, pet in data.pets do
				same("pet's grade", PetStats.grade(pet.quality), grade)
			end
		end
	end)

	t.test("heroes: Secret and Divine come sealed, the others join and gain grades, never past the last", function()
		for _, entry in Catalog.list("Hero") do
			local data, id = save(), entry.id
			if SummonConfig.isHeroItem(HeroDefinitions[id].rarity) then
				give(data, "Hero", id, 3)
				same(`{id} sealed`, data.heroItems[id].earned, 3)
				same(`{id} joined`, data.heroes[id], nil)
			else
				give(data, "Hero", id, 1)
				same(`{id}'s grade`, data.heroes[id].grade, 0)
				give(data, "Hero", id, SummonConfig.MAX_GRADE)
				same(`{id}'s last grade`, data.heroes[id].grade, SummonConfig.MAX_GRADE)
				local before = HttpService:JSONEncode(data)
				local outcome = arrive(data, grantOf("Hero", id, 1))
				same("past the last", outcome, "Failed")
				same("the save", HttpService:JSONEncode(data), before)
			end
		end
	end)

	t.test("gamepasses: sealed copies in the BAG, not turned on, and not spending", function()
		for _, entry in Catalog.list("Pass") do
			local data = save()
			local spent = spending(data)
			give(data, "Pass", entry.id, 2)
			same(`{entry.id}`, data.passItems[entry.id], 2)
			same("on", Passes.has(data, entry.id), false)
			same("spending", spending(data), spent)
		end
	end)

	t.test("products: each gives what buying it gives, without counting as spent", function()
		inSeason(function()
			local seen = {}
			local function product(id, count, ready, check)
				local data = save()
				if ready then
					ready(data)
				end
				local before = table.clone(data)
				before.arenaTickets, before.tickets = data.arenaTickets, data.guild.tickets
				local spent = spending(data)
				give(data, "Product", id, count)
				check(data, before)
				same(`{id}'s spending`, spending(data), spent)
				seen[id] = true
			end
			for _, pack in ShopConfig.PACKS do
				product(`Pack:{pack.id}`, 2, nil, function(data, before)
					-- Plain gems: the first buy's double is neither given nor used up.
					same(pack.id, data.infinityGems - before.infinityGems, pack.gems * 2)
				end)
			end
			for _, offer in EventOffers.LIST do
				product(`Offer:{offer.id}`, 2, nil, function(data, before)
					if offer.hero then
						same(offer.hero, data.heroItems[offer.hero].earned, 2)
					end
					if offer.skin then
						same(offer.skin, data.skinItems[offer.skin], 2)
					end
					same("infinity gems", data.infinityGems - before.infinityGems, offer.infinityGems * 2)
					same("gems", data.gems - before.gems, offer.gems * 2)
					same("ore", data.ore - before.ore, offer.ore * 2)
					same("emblem tokens", data.emblemTokens - before.emblemTokens, offer.emblemTokens * 2)
				end)
			end
			product("HeroPass", 1, nil, function(data)
				same("owned", data.heroPass.owned, true)
				same("its hero", data.heroItems[HeroPassRules.current().hero].earned, 1)
			end)
			product("HeroPassSkip", 3, function(data)
				give(data, "Product", "HeroPass")
			end, function(data)
				same("tiers", (HeroPassRules.tier(data.heroPass)), 3)
			end)
			product("GuildElite", 1, function(data)
				data.guild.id = "G"
			end, function(data)
				same("ELITE", data.guild.elite, true)
			end)
			for passId in ShopConfig.UPGRADES do
				product(`Upgrade:{passId}`, 2, function(data)
					data.passes[passId] = "Bought"
				end, function(data)
					same(passId, Passes.upgrades(data, passId), 2)
				end)
			end
			for _, pack in ArenaConfig.TICKET_PACKS do
				product(`Tickets:{pack.id}`, 2, nil, function(data, before)
					same(pack.id, data.arenaTickets - before.arenaTickets, pack.tickets * 2)
				end)
			end
			for _, pack in GuildConfig.TICKET_PACKS do
				product(`BossTickets:{pack.id}`, 2, nil, function(data, before)
					same(pack.id, data.guild.tickets - before.tickets, pack.tickets * 2)
				end)
			end
			for _, pack in DoomTokens.PACKS do
				product(`Tokens:{pack.id}`, 2, nil, function(data)
					same(pack.id, data.doom.tokens, pack.tokens * 2)
				end)
			end
			for _, pack in NewYearConfig.PACKS do
				product(`Fireworks:{pack.id}`, 2, nil, function(data)
					same(pack.id, data.newYear.bought, pack.fireworks * 2)
				end)
			end
			product("SuperLuck", 2, nil, function(data)
				same("fights", data.raids.luck.extra, EventOffers.REFILL.fights * 2)
			end)
			product("AuctionSlot", 2, nil, function(data)
				same("slots", data.auction.slots, 2)
			end)
			for _, entry in Catalog.list("Product") do
				assert(seen[entry.id], `{entry.id} has no test`)
			end
		end)
	end)

	-- What a save can't take ----------------------------------------------------------------------------------------

	t.test("products they have or can't use are refused, and nothing changes", function()
		local function refused(what, id, count, ready, changes)
			local data = save()
			if ready then
				ready(data)
			end
			local why, waits = Grants.refusal(data, grantOf("Product", id, count), context(changes))
			assert(why and #why > 0, `{what} wasn't refused`)
			same(`{what} waits`, waits, false)
			local before = #data.adminGifts
			same(what, (arrive(data, grantOf("Product", id, count), changes)), "Failed")
			same("gifts", #data.adminGifts, before)
		end
		local function own(data)
			give(data, "Product", "HeroPass")
		end
		refused("a second HERO PASS", "HeroPass", 1, own)
		refused("a skipped tier without the pass", "HeroPassSkip", 1)
		refused("more tiers than there are", "HeroPassSkip", #HeroPassRules.current().tiers, function(data)
			own(data)
			give(data, "Product", "HeroPassSkip")
		end)
		local passId = next(ShopConfig.UPGRADES)
		refused("an upgrade without the pass", `Upgrade:{passId}`, 1)
		refused("more upgrades than there are", `Upgrade:{passId}`, 2, function(data)
			data.passes[passId] = "Bought"
			data.passUpgrades[passId] = ShopConfig.UPGRADES_MOST - 1
		end)
		refused("more slots than there are", "AuctionSlot", 2, function(data)
			data.auction.slots = AuctionConfig.MAX_SLOTS - AuctionConfig.FREE - 1
		end)
		refused("ELITE before the season", "GuildElite", 1, function(data)
			data.guild.id = "G"
		end, { seasonNow = GuildConfig.FIRST_MONDAY - 86400 })
		inSeason(function()
			refused("ELITE without a guild", "GuildElite", 1)
			refused("a second ELITE", "GuildElite", 1, function(data)
				data.guild.id = "G"
				give(data, "Product", "GuildElite")
			end)
		end)
		local over = { now = LimitedEvents[DoomTokens.EVENT].endsAt + 1 }
		refused("Doom Tokens after the event", `Tokens:{DoomTokens.PACKS[1].id}`, 1, nil, over)
		refused("SUPER LUCK after the event", "SuperLuck", 1, nil, over)
		local why = Grants.refusal(save(), grantOf("Currency", "DoomTokens", 5), context(over))
		assert(why, "Doom Tokens after the event weren't refused")
		local late = { now = LimitedEvents[NewYearConfig.EVENT].endsAt + 1 }
		refused("Fireworks after the event", `Fireworks:{NewYearConfig.PACKS[1].id}`, 1, nil, late)
		assert(
			Grants.refusal(save(), grantOf("Currency", "Fireworks", 5), context(late)),
			"fireworks after the event weren't refused"
		)
	end)

	t.test("a full bag: nothing goes in until all of it fits, then once", function()
		local data = save()
		fillGear(data, 1)
		local id = Catalog.list("Gear")[1].id
		local grant = grantOf("Gear", id, 2)
		local why, waits = Grants.refusal(data, grant, context())
		assert(why and waits, "two pieces fit in one place")
		local before = #data.gear
		same("full", (arrive(data, grant, nil, "bag")), "Waiting")
		same("pieces", #data.gear, before)
		same("gifts", #data.adminGifts, 0)
		table.remove(data.gear)
		same("with room", (arrive(data, grant, nil, "bag")), "Given")
		same("pieces after", #data.gear, before + 1)
		same("again", (arrive(data, grant, nil, "bag")), "Repeat")
		same("pieces after it came again", #data.gear, before + 1)

		local pets = save()
		while #pets.pets < Passes.petStorage(pets) do
			table.insert(pets.pets, { id = 0, petId = Catalog.list("Pet")[1].id, quality = 0, stars = 0 })
		end
		same("pets", (arrive(pets, grantOf("Pet", Catalog.list("Pet")[1].id))), "Waiting")
		same("pets kept", #pets.pets, Passes.petStorage(pets))
	end)

	t.test("regions: paid random items are refused, and wait while Roblox hasn't said", function()
		local random = 0
		for _, kind in { "Pass", "Product" } do
			for _, entry in Catalog.list(kind) do
				local grant = grantOf(kind, entry.id)
				if not Grants.isRandomItem(grant) then
					continue
				end
				random += 1
				local data = save()
				local before = HttpService:JSONEncode(data)
				same(`{entry.id} restricted`, (arrive(data, grant, { restricted = true })), "Failed")
				local asked = context()
				asked.restricted = nil
				same(`{entry.id} not known`, (Grants.arrive(data, "region", grant, asked)), "Unknown")
				same("the save", HttpService:JSONEncode(data), before)
			end
		end
		assert(random >= 2, "no random items in the catalog")
		same("gems", (arrive(save(), grantOf("Currency", "Gems", 5), { restricted = true })), "Given")
	end)

	t.test("in words, as the log and the windows say it", function()
		same("gems", Catalog.words("Currency", "Gems", 12345), "12,345 GEMS")
		same("ore", Catalog.words("Material", "Ore", 1), "1 ORE")
		same("eggs", Catalog.words("Item", "Egg", 7), `7X {Catalog.find("Item", "Egg").name}`)
		local gear = Catalog.list("Gear")[1]
		same("gear", Catalog.words("Gear", gear.id, 1, "S"), `{gear.name}, GRADE S`)
		same("something that's gone", Catalog.words("Gear", "Gone", 2), "2X Gone")
	end)

	-- What a request may say ----------------------------------------------------------------------------------------

	t.test("the catalog refuses unknown ids, wrong amounts and wrong types", function()
		local function refused(what, raw)
			local grant, why = Catalog.check(raw)
			assert(grant == nil, `{what} went through`)
			assert(#why > 0, `{what} has no reason`)
		end
		for what, raw in
			{
				["nothing"] = false,
				["words"] = "Gems",
				["an empty table"] = {},
				["an unknown kind"] = { kind = "Robux", id = "Gems", count = 1 },
				["an unknown id"] = { kind = "Currency", id = "Rubies", count = 1 },
				["an id of another kind"] = { kind = "Gear", id = "Gems", count = 1, grade = "S" },
				["a table as an id"] = { kind = "Currency", id = {}, count = 1 },
				["a number as a kind"] = { kind = 1, id = "Gems", count = 1 },
				["gear without a grade"] = { kind = "Gear", id = Catalog.list("Gear")[1].id, count = 1 },
				["an unknown grade"] = { kind = "Gear", id = Catalog.list("Gear")[1].id, count = 1, grade = "SS" },
				["a table as a grade"] = { kind = "Pet", id = Catalog.list("Pet")[1].id, count = 1, grade = {} },
			}
		do
			refused(what, raw)
		end
		for _, kind in Catalog.KINDS do
			local entry = Catalog.list(kind)[1]
			for _, count in
				{ 0, -1, -5000, 0.5, 1.5, 0 / 0, math.huge, -math.huge, entry.most + 1, 1e300, "5", true, {} }
			do
				refused(`{kind} {tostring(count)}`, { kind = kind, id = entry.id, count = count, grade = "S" })
			end
			refused(`{kind} without an amount`, { kind = kind, id = entry.id, grade = "S" })
			assert(
				Catalog.check({ kind = kind, id = entry.id, count = entry.most, grade = "S" }),
				`{kind}'s most doesn't go through`
			)
		end
		-- Nothing else a client sends comes along.
		local grant = Catalog.check({ kind = "Currency", id = "Gems", count = 5, grade = "S", admin = true })
		same("a grade on gems", grant.grade, nil)
		same("something else", grant.admin, nil)
	end)

	-- The desk, with made-up players and stores ---------------------------------------------------------------------

	-- A desk whose player PLAYER is here, or not (`away`): then their messages stay in `box` until `join`.
	local function office(options)
		options = options or {}
		local made = { sent = 0, told = 0, box = {}, processed = {}, data = save(), restricted = false }
		local months = {}
		made.log = AdminLog.new(function(key, change)
			if made.logDown then
				error("down")
			end
			local new = change(if months[key] then HttpService:JSONDecode(months[key]) else nil)
			if new ~= nil then
				months[key] = HttpService:JSONEncode(new)
			end
			return new
		end, function(key)
			return if months[key] then HttpService:JSONDecode(months[key]) else nil
		end)
		local people = {
			[ADMIN] = { userId = ADMIN, name = "Zebulon", displayName = "Zebulon" },
			[PLAYER] = { userId = PLAYER, name = "Hero_1", displayName = "Hero" },
			[STRANGER] = { userId = STRANGER, name = "Newcomer", displayName = "Newcomer" },
		}
		made.desk = GrantDesk.new({
			may = function(userId)
				return GrantService.may(userId, false) or userId == ADMIN
			end,
			person = function(who)
				if made.robloxDown then
					return false, nil
				end
				for userId, one in people do
					if userId == who or (typeof(who) == "string" and string.lower(one.name) == string.lower(who)) then
						return true, one
					end
				end
				return true, nil
			end,
			peek = function(userId)
				if made.savesDown then
					return false, nil, "Away"
				elseif userId ~= PLAYER then
					return true, nil, "Away"
				end
				return true, made.data, if made.away then "Away" else "Here"
			end,
			send = function(_, message)
				made.sent += 1
				if made.sendFails then
					return false
				end
				table.insert(made.box, HttpService:JSONDecode(HttpService:JSONEncode(message)))
				if not made.away then
					made.join()
				end
				return true
			end,
			context = function()
				return context({ restricted = made.restricted })
			end,
			log = made.log,
			current = function()
				return if made.away then nil else made.data
			end,
			given = function(_, _, grant)
				made.told += 1
				made.last = grant
			end,
		})
		-- Hands over what isn't processed, as a save does when it loads.
		function made.join()
			for _, message in made.box do
				if not made.processed[message.id] then
					made.desk.arrive(PLAYER, made.data, message, function()
						made.processed[message.id] = true
					end)
				end
			end
		end
		function made.entries()
			local month = made.desk.log(ADMIN, 0)
			return month.entries
		end
		for key, value in options do
			made[key] = value
		end
		return made
	end
	local FIVE = { kind = "Currency", id = "Gems", count = 5 }

	t.test("only admins: finding, giving and the log do nothing for anyone else", function()
		local one = office()
		for _, userId in { PLAYER, STRANGER, 0, -1 } do
			same("find", (one.desk.find(userId, "Hero_1")), nil)
			same("give", (one.desk.give(userId, "Hero_1", PLAYER, FIVE)), false)
			same("log", (one.desk.log(userId, 0)), nil)
		end
		same("sent", one.sent, 0)
		same("gems", one.data.gems, 0)
		same("log", #one.entries(), 0)
		-- The real rule: in the live game only the listed ids, in Studio everyone while the saves there are test ones.
		for userId in AdminConfig.USER_IDS do
			same(`admin {userId}`, GrantService.may(userId, false), true)
		end
		same("anyone, live", GrantService.may(PLAYER, false), false)
		same("anyone, on the test save", GrantService.may(PLAYER, true), true)
	end)

	t.test("giving to someone here: it lands in the save, and the log says who, what and to whom", function()
		local one = office()
		local ok, line = one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)
		same("given", ok, true)
		same("line", line, "HERO_1 GOT 5 GEMS")
		same("gems", one.data.gems, 5)
		same("told", one.told, 1)
		same("told what", `{one.last.kind} {one.last.id}`, "Currency Gems")
		task.wait(0.1)
		local entry = one.entries()[1]
		same("by", entry.by, ADMIN)
		same("by name", entry.byName, "Zebulon")
		same("to", entry.to, PLAYER)
		same("to name", entry.toName, "Hero_1")
		same("what", `{entry.kind} {entry.item} {entry.count}`, "Currency Gems 5")
		same("state", entry.state, "Given")
		-- Who gave it isn't in the player's save.
		assert(
			not string.find(HttpService:JSONEncode({ one.box, one.data }), "Zebulon", 1, true),
			"the save names the admin"
		)
	end)

	t.test("the same message again gives nothing more, in this visit or the next", function()
		local one = office()
		one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)
		one.processed = {}
		one.join()
		one.join()
		same("gems", one.data.gems, 5)
		one.data = HttpService:JSONDecode(HttpService:JSONEncode(one.data))
		Progress.normalize(one.data)
		one.processed = {}
		one.join()
		same("gems after a rejoin", one.data.gems, 5)
		same("done with", one.processed[one.box[1].id], true)
		same("told", one.told, 1)
	end)

	t.test("someone who isn't playing gets it when they join", function()
		local one = office({ away = true })
		local ok, line = one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)
		same("sent", ok, true)
		assert(string.find(line, "WHEN THEY JOIN", 1, true), line)
		same("gems before", one.data.gems, 0)
		same("state before", one.entries()[1].state, "Sent")
		one.away = false
		one.join()
		task.wait(0.1)
		same("gems after", one.data.gems, 5)
		same("state after", one.entries()[1].state, "Given")
	end)

	t.test("a full bag: refused before it's sent, and one that's full on arrival waits for room", function()
		local one = office()
		fillGear(one.data, 0)
		local gear = { kind = "Gear", id = Catalog.list("Gear")[1].id, count = 1, grade = "S" }
		same("refused", (one.desk.give(ADMIN, "Zebulon", PLAYER, gear)), false)
		same("sent", one.sent, 0)
		same("log", #one.entries(), 0)
		-- Room when it was sent, none when it gets there.
		table.remove(one.data.gear)
		one.away = true
		same("sent with room", (one.desk.give(ADMIN, "Zebulon", PLAYER, gear)), true)
		fillGear(one.data, 0)
		local full = #one.data.gear
		one.away = false
		one.join()
		one.desk.retry()
		task.wait(0.1)
		same("pieces", #one.data.gear, full)
		same("kept in the save", one.processed[one.box[1].id], nil)
		same("state", one.entries()[1].state, "Waiting")
		table.remove(one.data.gear)
		one.desk.retry()
		one.desk.retry()
		task.wait(0.1)
		same("pieces with room", #one.data.gear, full)
		same("done with", one.processed[one.box[1].id], true)
		same("state with room", one.entries()[1].state, "Given")
		same("gifts", #one.data.adminGifts, 1)
	end)

	t.test("they leave while one waits: it isn't given to the save they left, and comes again next time", function()
		local one = office({ away = true })
		local gear = { kind = "Gear", id = Catalog.list("Gear")[1].id, count = 1, grade = "S" }
		one.desk.give(ADMIN, "Zebulon", PLAYER, gear)
		fillGear(one.data, 0)
		one.away = false
		one.join()
		one.away = true
		table.remove(one.data.gear)
		local before = #one.data.gear
		one.desk.retry()
		same("pieces", #one.data.gear, before)
		one.desk.forget(PLAYER)
		one.away = false
		one.join()
		same("pieces next time", #one.data.gear, before + 1)
	end)

	t.test("bad requests are refused before anything is written or sent", function()
		local one = office()
		local function refused(what, to, raw)
			local ok, line = one.desk.give(ADMIN, "Zebulon", to, raw)
			same(what, ok, false)
			assert(#line > 0, `{what} has no line`)
		end
		for _, to in { NOBODY, STRANGER, 0, -PLAYER, PLAYER + 0.5, 0 / 0, math.huge, "Hero_1", {}, true } do
			refused(`to {tostring(to)}`, to, FIVE)
		end
		refused("to nobody", nil, FIVE)
		refused("nothing", PLAYER, nil)
		refused("an unknown id", PLAYER, { kind = "Pass", id = "FlyMode", count = 1 })
		for _, count in { 0, -5, 1.5, 0 / 0, math.huge, 1e12 } do
			refused(`{count} gems`, PLAYER, { kind = "Currency", id = "Gems", count = count })
		end
		one.restricted = true
		refused("a region's item", PLAYER, { kind = "Product", id = "SuperLuck", count = 1 })
		one.restricted = false
		one.robloxDown = true
		refused("while Roblox is down", PLAYER, FIVE)
		one.robloxDown = false
		one.savesDown = true
		refused("while the saves are down", PLAYER, FIVE)
		one.savesDown = false
		one.logDown = true
		refused("while the log is down", PLAYER, FIVE)
		one.logDown = false
		same("sent", one.sent, 0)
		same("gems", one.data.gems, 0)
		same("log", #one.entries(), 0)
		one.sendFails = true
		refused("when it can't be sent", PLAYER, FIVE)
		task.wait(0.1)
		same("state", one.entries()[1].state, "Failed")
		-- And after all that a good one goes through.
		one.sendFails = false
		same("a good one", (one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)), true)
		same("gems after", one.data.gems, 5)
	end)

	t.test("a message nobody here sent: broken ones are dropped, never given", function()
		local one = office()
		local done = 0
		local function processed()
			done += 1
		end
		local messages = {
			{ kind = "AdminGift" },
			{ kind = "AdminGift", id = "x", at = 1 },
			{ kind = "AdminGift", id = "y", at = 1, grant = { kind = "Currency", id = "Gems", count = 1e12 } },
			{ kind = "AdminGift", id = "z", at = 1, grant = { kind = "Currency", id = "Gone", count = 1 } },
			{ kind = "AdminGift", id = 5, at = 1, grant = FIVE },
			{ kind = "AdminGift", id = "w", at = "now", grant = FIVE },
		}
		for _, message in messages do
			one.desk.arrive(PLAYER, one.data, message, processed)
		end
		same("done with", done, #messages)
		same("gems", one.data.gems, 0)
		same("gifts", #one.data.adminGifts, 0)
	end)

	t.test("finding someone: by username in any case, with an @, or by user id; the rest is refused", function()
		local one = office()
		for _, who in { "Hero_1", "hero_1", "@HERO_1", " Hero_1 ", PLAYER } do
			local found, why = one.desk.find(ADMIN, who)
			assert(found, `{who}: {why}`)
			same("who", found.userId, PLAYER)
			same("place", found.place, "Here")
			same("level", found.level, 1)
		end
		for _, who in
			{ "", "ab", "no body!", string.rep("a", 21), "Nobody_9", "Newcomer", NOBODY, -1, 1.5, 0 / 0, {}, true }
		do
			local found, why = one.desk.find(ADMIN, who)
			same(`find {tostring(who)}`, found, nil)
			assert(#why > 0, "no reason")
		end
		same("find nothing", (one.desk.find(ADMIN, nil)), nil)
	end)

	t.test("one request at a time: a second GIVE while the first runs is refused", function()
		local one = office()
		local release = false
		local slow = one.log.add
		one.log.add = function(entry)
			while not release do
				task.wait()
			end
			return slow(entry)
		end
		local first
		task.spawn(function()
			first = one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)
		end)
		local ok, line = one.desk.give(ADMIN, "Zebulon", PLAYER, FIVE)
		same("the second", ok, false)
		same("line", line, "WAIT A MOMENT")
		release = true
		local deadline = os.clock() + 3
		while first == nil and os.clock() < deadline do
			task.wait()
		end
		same("the first", first, true)
		same("gems", one.data.gems, 5)
	end)

	-- The log and the player's window -------------------------------------------------------------------------------

	t.test("the log: a key a month, newest first, and a try that got through isn't written twice", function()
		same("this month", AdminLog.month(1798761600), "2027-01")
		same("the month before", AdminLog.month(1798761600, 1), "2026-12")
		same("a year before", AdminLog.month(1798761600, 12), "2026-01")
		local kept, fails = nil, 1
		local log = AdminLog.new(function(_, change)
			kept = change(kept) or kept
			if fails > 0 then
				fails -= 1
				error("it was written, but the answer got lost")
			end
			return kept
		end, function()
			return kept
		end)
		local entry = { id = "a", at = 1798761600, state = "Sent" }
		same("added", log.add(entry), true)
		same("once", #log.list("2027-01"), 1)
		same("marked", log.mark("a", entry.at, "Given"), true)
		same("state", log.list("2027-01")[1].state, "Given")
		same("an unknown one", log.mark("b", entry.at, "Given"), false)

		local one = office()
		for count = 1, 3 do
			one.desk.give(ADMIN, "Zebulon", PLAYER, { kind = "Currency", id = "Gems", count = count })
		end
		same("newest", one.entries()[1].count, 3)
		same("oldest", one.entries()[3].count, 1)
		for _, back in { -3, 0.5, 0 / 0, "1", {} } do
			same(`back {tostring(back)}`, one.desk.log(ADMIN, back).back, 0)
		end
	end)

	t.test("the player's window: what they haven't seen, until they have", function()
		local data = save()
		give(data, "Currency", "Gems", 5)
		give(data, "Gear", Catalog.list("Gear")[1].id, 1, "C")
		local unseen = Grants.unseen(data)
		same("unseen", #unseen, 2)
		same("the oldest first", unseen[1].item, "Gems")
		same("grade", unseen[2].grade, "C")
		for _, ids in { false, "x", 5, {}, { 1, 2 }, { "nothing" } } do
			Grants.markSeen(data, ids)
		end
		Grants.markSeen(data, nil)
		same("still unseen", #Grants.unseen(data), 2)
		Grants.markSeen(data, { unseen[1].id })
		same("one left", #Grants.unseen(data), 1)
		-- The save keeps it over a visit, and a broken one doesn't stop it loading.
		Progress.normalize(data)
		same("after a rejoin", #Grants.unseen(data), 1)
		data.adminGifts = "broken"
		Progress.normalize(data)
		same("mended", #data.adminGifts, 0)
		-- Only the latest are remembered.
		for _ = 1, Grants.KEPT + 5 do
			give(data, "Currency", "Gems", 1)
		end
		same("kept", #data.adminGifts, Grants.KEPT)
	end)
end
