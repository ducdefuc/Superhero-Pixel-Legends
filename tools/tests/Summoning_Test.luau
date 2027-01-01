-- Run as ServerStorage.UnitTest.Cases.Summoning_Test with the Studio UnitTest runner.
-- The scripted RNG targets a hero in the real banner without changing the published odds.
return function(t)
	local server = game.ServerScriptService.Server
	local features = game.ReplicatedStorage.Features
	local Summoning = require(server.Summon.Summoning)
	local Progress = require(server.PlayerData.Progress)
	local Odds = require(features.Summon.SummonOdds)
	local Config = require(features.Summon.SummonConfig)
	local Heroes = require(features.Heroes.HeroDefinitions)
	local BagItems = require(features.Bag.BagItems)
	local RewardsConfig = require(features.Rewards.RewardsConfig)
	local RewardsProgress = require(server.Rewards.RewardsProgress)
	local expect = t.expect
	local now = 1800000000

	local function target(id, banner, opened)
		local odds = Odds.heroOdds(banner, "Standard", now, nil, opened)
		local pick = assert(odds[id], "Hero missing from banner") / 2
		for other, chance in odds do
			if other < id then
				pick += chance
			end
		end
		return {
			NextNumber = function()
				return pick
			end,
		}
	end

	local function save()
		local data = Progress.template()
		data.starterGiven = true
		data.gems = 100000
		return data
	end

	local function copies(n)
		local data = save()
		data.heroItems.GodKiller = { earned = n }
		return data
	end

	t.test("loyalty grants one free Legendary and survives reloading", function()
		local data = save()
		data.pity = 9
		local rng = Random.new(123)
		local reward = Summoning.claimLoyalty(data, rng, now)
		expect.equal(Heroes[reward.heroId].rarity, "Legendary")
		expect.equal(reward.outcome, "New")
		expect.equal(data.heroes[reward.heroId].grade, 0)
		expect.equal(data.gems, 100000)
		expect.equal(data.pity, 9)
		expect.equal(#data.summonLog, 0)
		expect.falsy(Summoning.claimLoyalty(data, rng, now))
		Progress.normalize(data)
		expect.equal(Progress.view(data).rewards.loyaltyHero, reward.heroId)
		expect.falsy(Summoning.claimLoyalty(data, rng, now))
		expect.equal(data.heroes[reward.heroId].grade, 0)
	end)

	t.test("loyalty never wastes a claim on a maxed hero", function()
		local data = save()
		local pool = Odds.heroesByRarity("Standard", now).Legendary
		for _, id in pool do
			data.heroes[id] = { level = 30, xp = 0, grade = Config.MAX_GRADE, bondLevel = 1, bondXp = 0 }
		end
		local rng = Random.new(456)
		expect.falsy(Summoning.claimLoyalty(data, rng, now))
		expect.equal(data.rewards.loyaltyHero, nil)
		local last = pool[#pool]
		data.heroes[last].grade -= 1
		local reward = Summoning.claimLoyalty(data, rng, now)
		expect.equal(reward.heroId, last)
		expect.equal(reward.outcome, "Grade")
		expect.equal(data.heroes[last].grade, Config.MAX_GRADE)
		expect.equal(data.heroes[last].level, 30)
	end)

	-- Every current Secret and Divine has a matching tradeable item. Lower rarities never do.
	local items = {}
	for _, item in BagItems do
		if item.heroId then
			items[item.heroId] = item
		end
	end
	for id, hero in Heroes do
		if hero.elsewhere then
			-- He comes sealed from somewhere else (Dark Bolt: guilds), never from a pull.
			t.test(id .. " is in no banner and still comes sealed", function()
				for tier in Config.BANNERS do
					expect.equal(Odds.heroOdds(tier, "Standard", now)[id], nil)
				end
				local data = save()
				Summoning.giveSealed(data, id)
				expect.equal(data.heroes[id], nil)
				expect.equal(items[id].tradeable, true)
				expect.equal(items[id].count(Progress.view(data)), 1)
			end)
			t.test(id .. " is in the recruits of a player who owns him, and only theirs", function()
				local data, other = save(), save()
				Summoning.giveSealed(data, id)
				-- A sealed copy can still be sold: it doesn't count.
				expect.equal(next(Odds.openedFor(data)), nil)
				Summoning.useHeroItem(data, id, -1)
				expect.equal(data.heroes[id].grade, 0)
				local opened = Odds.openedFor(data)
				expect.equal(opened[id], true)
				-- The odds page goes by the view, the roll by the save.
				expect.equal(Odds.openedKey(Odds.openedFor(Progress.view(data))), id)
				expect.equal(Odds.openedKey(opened), id)
				expect.equal(next(Odds.openedFor(other)), nil)
				for tier in Config.BANNERS do
					for _, pool in Config.POOL_ORDER do
						local before = Odds.rarityOdds(tier, pool, now)
						local after = Odds.rarityOdds(tier, pool, now, nil, opened)
						for rarity, chance in before do
							expect.equal(after[rarity], chance)
						end
					end
					expect.equal(Odds.heroOdds(tier, "Standard", now, nil, opened)[id] > 0, true)
				end
				local result = Summoning.summon(data, 1, target(id, "Standard", opened), "Standard", "Standard", now)[1]
				expect.equal(result.heroId, id)
				expect.equal(result.outcome, "Item")
				expect.equal(data.heroItems[id].earned, 1)
				-- The same roll by somebody without him gives another hero.
				local theirs = Summoning.summon(other, 1, target(id, "Standard", opened), "Standard", "Standard", now)[1]
				expect.equal(theirs.heroId == id, false)
			end)
		elseif hero.rarity == "Secret" or hero.rarity == "Divine" then
			t.test(id .. " goes to the bag without joining the team", function()
				local data = save()
				local result = Summoning.summon(data, 1, target(id), "Standard", "Standard", now)[1]
				expect.equal(result.heroId, id)
				expect.equal(result.outcome, "Item")
				expect.equal(data.heroes[id], nil)
				expect.equal(data.summonLog[1].outcomes[1], "Item")
				expect.equal(items[id].tradeable, true)
				expect.equal(items[id].count(Progress.view(data)), 1)
			end)
		end
	end

	-- STANDARD took over the FEATURED banner (owner, 2026-12-23): its featured Mythic is half of its
	-- Mythics, whatever the tier or luck.
	t.test("Standard's featured Mythic is half of its Mythics", function()
		local featured = Odds.featuredState(now).current
		expect.equal(Heroes[featured].rarity, "Mythic")
		for tier in Config.BANNERS do
			for _, luck in { 1, 2, 3 } do
				local odds = Odds.heroOdds(tier, "Standard", now, luck)
				local mythic = Odds.rarityOdds(tier, "Standard", now, luck).Mythic
				expect.truthy(math.abs(odds[featured] - mythic / 2) < 1e-12)
				local total, mythics = 0, 0
				for id, chance in odds do
					total += chance
					mythics += if Heroes[id].rarity == "Mythic" then chance else 0
				end
				expect.truthy(math.abs(total - 1) < 1e-9)
				expect.truthy(math.abs(mythics - mythic) < 1e-12)
			end
		end
	end)

	t.test("a guaranteed Mythic on Standard is the featured one half the time", function()
		local featured = Odds.featuredState(now).current
		local rng = Random.new(2026)
		local hits = 0
		for _ = 1, 4000 do
			local id = Odds.roll(rng, "Mythic", nil, "Standard", "Standard", now)
			expect.equal(Heroes[id].rarity, "Mythic")
			hits += if id == featured then 1 else 0
		end
		expect.truthy(hits > 1850 and hits < 2150)
	end)

	t.test("the old Featured banner is refused and costs nothing", function()
		local data = save()
		expect.falsy(Summoning.summon(data, 1, Random.new(1), "Standard", "Featured", now))
		expect.equal(data.gems, 100000)
		expect.equal(#data.summonLog, 0)
	end)

	-- The reward for lower rarities still binds immediately.
	t.test("ordinary pulls still unlock then grade", function()
		local data = save()
		local id = Odds.heroesByRarity("Standard", now).Rare[1]
		local results = Summoning.summon(data, 10, target(id), "Standard", "Standard", now)
		expect.equal(items[id], nil)
		expect.equal(results[1].outcome, "New")
		expect.equal(results[2].outcome, "Grade")
		expect.equal(data.heroes[id].grade, Config.MAX_GRADE)
		expect.equal(next(data.heroItems), nil)
	end)

	-- A duplicate at the top grade gives a few gems back, more for a rarer hero (owner, 2026-12-29).
	t.test("a maxed duplicate gives its rarity's gems back, never more than 20", function()
		local last = 0
		for _, rarity in { "Rare", "Epic", "Legendary", "Mythic" } do
			local gems = Config.MAXED_GEMS[rarity]
			expect.truthy(gems > last and gems <= 20)
			last = gems
			for banner, tier in Config.BANNERS do
				local data = save()
				data.infinityGems = 1000
				local id = Odds.heroesByRarity("Standard", now)[rarity][1]
				data.heroes[id] = { level = 30, xp = 0, grade = Config.MAX_GRADE, bondLevel = 1, bondXp = 0 }
				local result = Summoning.summon(data, 1, target(id, banner), banner, "Standard", now)[1]
				expect.equal(result.heroId, id)
				expect.equal(result.outcome, if rarity == "Mythic" then "Token" else "Maxed")
				expect.equal(result.gems, gems)
				expect.equal(data.gems, 100000 - tier.cost + gems)
				expect.equal(data.mythicTokens, if rarity == "Mythic" then 1 else 0)
				expect.equal(data.heroes[id].grade, Config.MAX_GRADE)
			end
		end
	end)

	t.test("the duplicate that reaches the top grade gives no gems yet", function()
		local data = save()
		local id = Odds.heroesByRarity("Standard", now).Rare[1]
		data.heroes[id] = { level = 1, xp = 0, grade = Config.MAX_GRADE - 1, bondLevel = 1, bondXp = 0 }
		local results = Summoning.summon(data, 10, target(id), "Standard", "Standard", now)
		expect.equal(results[1].outcome, "Grade")
		expect.equal(results[1].gems, nil)
		expect.equal(results[2].outcome, "Maxed")
		expect.equal(data.gems, 100000 - 1000 + 9 * Config.MAXED_GEMS.Rare)
	end)

	t.test("Secret and Divine duplicates stay items and give no gems", function()
		expect.equal(Config.MAXED_GEMS.Secret, nil)
		expect.equal(Config.MAXED_GEMS.Divine, nil)
		local data = copies(2)
		Summoning.useHeroItem(data, "GodKiller", -1)
		data.heroes.GodKiller.grade = Config.MAX_GRADE
		local result = Summoning.summon(data, 1, target("GodKiller"), "Standard", "Standard", now)[1]
		expect.equal(result.outcome, "Item")
		expect.equal(result.gems, nil)
		expect.equal(data.gems, 100000 - 100)
	end)

	-- New players can still field their starter team despite repeated Secret rolls.
	t.test("starter team still has four playable heroes", function()
		local data = Progress.template()
		local results = Summoning.freeRecruits(data, target("GodKiller"), now)
		expect.equal(results[1].outcome, "Item")
		local seen = {}
		for _, id in data.team do
			expect.truthy(data.heroes[id])
			expect.falsy(seen[id])
			seen[id] = true
		end
		expect.equal(#data.team, 4)
	end)

	-- The first copy binds at level one and never counts as a second recruit.
	t.test("unlock consumes the final copy", function()
		local data = copies(1)
		local result = Summoning.useHeroItem(data, "GodKiller", -1)
		expect.equal(result.outcome, "New")
		expect.equal(data.heroes.GodKiller.level, 1)
		expect.equal(data.heroes.GodKiller.grade, 0)
		expect.equal(data.heroItems.GodKiller, nil)
		expect.equal(#data.summonLog, 0)
	end)

	-- A second request with the old confirmation cannot spend another item.
	t.test("stale unlock cannot grade", function()
		local data = copies(2)
		Summoning.useHeroItem(data, "GodKiller", -1)
		expect.falsy(Summoning.useHeroItem(data, "GodKiller", -1))
		expect.equal(data.heroItems.GodKiller.earned, 1)
		expect.equal(data.heroes.GodKiller.grade, 0)
	end)

	-- Confirmed duplicate applies exactly one grade and keeps existing progress.
	t.test("duplicate adds one grade, preserves level and extra copies", function()
		local data = copies(3)
		Summoning.useHeroItem(data, "GodKiller", -1)
		data.heroes.GodKiller.level = 21
		local result = Summoning.useHeroItem(data, "GodKiller", 0)
		expect.equal(result.outcome, "Grade")
		expect.equal(data.heroes.GodKiller.grade, 1)
		expect.equal(data.heroes.GodKiller.level, 21)
		expect.equal(data.heroItems.GodKiller.earned, 1)
	end)

	-- Even INFINITY x10 duplicates stack when maxed. Use at cap must not destroy them.
	t.test("max grade keeps all copies, however they were pulled", function()
		local data = copies(2)
		Summoning.useHeroItem(data, "GodKiller", -1)
		data.heroes.GodKiller.grade = Config.MAX_GRADE
		data.infinityGems = 1000
		Summoning.summon(data, 10, target("GodKiller", "Infinity"), "Infinity", "Standard", now)
		expect.falsy(Summoning.useHeroItem(data, "GodKiller", Config.MAX_GRADE))
		expect.equal(data.heroItems.GodKiller.earned, 11)
		expect.equal(Progress.view(data).heroItems.GodKiller, 11)
	end)

	-- No client argument can mint an item or redeem a lower rarity.
	t.test("rejects malformed, missing and ineligible requests", function()
		local data = copies(0)
		local id = Odds.heroesByRarity("Standard", now).Rare[1]
		data.heroItems[id] = { earned = 1 }
		for _, bad in { {}, false, "Unknown", id, "GodKiller", "GauntletTitan" } do
			expect.falsy(Summoning.useHeroItem(data, bad, -1))
		end
		expect.equal(next(data.heroes), nil)
	end)

	-- A previous save with no item field has no retroactive or lost heroes.
	t.test("old saves preserve ownership", function()
		local data = copies(1)
		Summoning.useHeroItem(data, "GodKiller", -1)
		data.heroItems = nil
		Progress.normalize(data)
		expect.truthy(data.heroes.GodKiller)
		expect.equal(next(data.heroItems), nil)
	end)

	-- Only eligible positive counts survive normalization.
	t.test("normalization preserves valid stacks", function()
		local data = copies(3)
		data.heroItems.Unknown = { earned = 2, paid = 5 }
		data.heroItems.GauntletTitan = { earned = -1, paid = 0 / 0 }
		Progress.normalize(data)
		expect.deepEqual(Progress.view(data).heroItems, { GodKiller = 3 })
	end)

	-- Saves from before 2026-12-22 counted paid copies apart. None may be lost, or counted twice.
	t.test("old paid copies join the rest once", function()
		local data = copies(1)
		data.heroItems.GodKiller = { earned = 2, paid = 3 }
		data.heroItems.Crisis = { earned = 0, paid = 1 }
		Progress.normalize(data)
		Progress.normalize(data)
		expect.deepEqual(data.heroItems, { GodKiller = { earned = 5 }, Crisis = { earned = 1 } })
		expect.equal(Summoning.useHeroItem(data, "Crisis", -1).outcome, "New")
	end)

	-- Lucky Recruits pay for the INFINITY tier, and only they are spent.
	t.test("a Lucky Recruit is one INFINITY recruit", function()
		local data = save()
		data.infinityGems = 5000
		data.luckyRecruits = 3
		local results =
			Summoning.summon(data, 1, target("GodKiller", "Infinity"), "Infinity", "Standard", now, nil, true)
		expect.equal(#results, 1)
		expect.equal(results[1].heroId, "GodKiller")
		expect.equal(data.luckyRecruits, 2)
		expect.equal(data.infinityGems, 5000)
		expect.equal(data.gems, 100000)
		expect.equal(data.pity, Config.BANNERS.Infinity.pity)
		expect.equal(#data.shopLog, 0)
		expect.equal(data.summonLog[1].kind, "Infinity Lucky x1")
	end)

	t.test("too few Lucky Recruits never spend Infinity Gems", function()
		local data = save()
		data.infinityGems = 5000
		data.luckyRecruits = 9
		local rng = Random.new(1)
		expect.falsy(Summoning.summon(data, 10, rng, "Infinity", "Standard", now, nil, true))
		expect.equal(data.luckyRecruits, 9)
		expect.equal(data.infinityGems, 5000)
		expect.equal(data.pity, 0)
		data.luckyRecruits = 10
		expect.equal(#Summoning.summon(data, 10, rng, "Infinity", "Standard", now, nil, true), 10)
		expect.equal(data.luckyRecruits, 0)
		expect.equal(data.infinityGems, 5000)
	end)

	t.test("Lucky Recruits only work on the INFINITY tier", function()
		local data = save()
		data.luckyRecruits = 50
		for _, banner in { "Standard", "Gold", "Diamond" } do
			expect.falsy(Summoning.summon(data, 1, Random.new(1), banner, "Standard", now, nil, true))
		end
		expect.falsy(Summoning.summon(data, 50, Random.new(1), "Infinity", "Standard", now, nil, true))
		expect.equal(data.luckyRecruits, 50)
		expect.equal(data.gems, 100000)
	end)

	t.test("Infinity Gems still pay when Lucky Recruits aren't asked for", function()
		local data = save()
		data.infinityGems = 100
		data.luckyRecruits = 5
		expect.equal(#Summoning.summon(data, 1, Random.new(1), "Infinity", "Standard", now), 1)
		expect.equal(data.infinityGems, 0)
		expect.equal(data.luckyRecruits, 5)
	end)

	t.test("saves from before Lucky Recruits have none, and bad counts are cleaned", function()
		for value, kept in { [false] = 0, [-4] = 0, [2.7] = 2, [7] = 7 } do
			local data = save()
			data.luckyRecruits = if value == false then nil else value
			Progress.normalize(data)
			expect.equal(data.luckyRecruits, kept)
			expect.equal(Progress.view(data).luckyRecruits, kept)
		end
	end)

	t.test("claiming every weekly quest gives one Lucky Recruit, once a week", function()
		local data = save()
		local function week(time)
			RewardsProgress.refresh(data, time)
			local ids = RewardsConfig.questsForWeek(data.rewards.weekNumber)
			for index, id in ids do
				expect.equal(data.luckyRecruits, if time == now then 0 else 1)
				local quest = RewardsConfig.weeklyById[id]
				RewardsProgress.track(data, quest.stat, quest.goal, time)
				local paid = RewardsProgress.claimQuests(data, id, time)
				expect.equal(paid.luckyRecruits, if index == #ids then 1 else nil)
			end
		end
		week(now)
		expect.equal(data.luckyRecruits, 1)
		week(now + 7 * RewardsConfig.DAY_SECONDS)
		expect.equal(data.luckyRecruits, 2)
	end)
end
