-- The login calendar (RewardsConfig.DAILY). Run on the Studio server with throwaway saves.
return function(t)
	local server = game.ServerScriptService.Server
	local features = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local Rewards = require(server.Rewards.RewardsProgress)
	local Summoning = require(server.Summon.Summoning)
	local Config = require(features.Rewards.RewardsConfig)
	local Heroes = require(features.Heroes.HeroDefinitions)
	local Odds = require(features.Summon.SummonOdds)
	local SummonConfig = require(features.Summon.SummonConfig)
	local expect = t.expect
	local start = 20900 * Config.DAY_SECONDS + 60

	local function save()
		local data = Progress.template()
		Progress.normalize(data)
		data.gems, data.luckyRecruits, data.mythicTokens = 0, 0, 0
		return data
	end
	-- Claims on day `day` (0: the first) the way RewardsService does. Returns the reward, the hero and why not.
	local function claim(data, day, seed)
		local now = start + day * Config.DAY_SECONDS
		local rng = Random.new(seed or day)
		local given
		local reward, reason = Rewards.claimDaily(data, now, function(rarity)
			given = Summoning.freeHero(data, rng, rarity, now)
			return given ~= nil
		end)
		return reward, given, reason
	end
	local function count(map)
		local total = 0
		for _ in map do
			total += 1
		end
		return total
	end
	local function max(data, rarity)
		for id, hero in Heroes do
			if hero.rarity == rarity then
				data.heroes[id] =
					{ level = 1, xp = 0, grade = SummonConfig.MAX_GRADE, bondLevel = 1, bondXp = 0, skin = nil }
			end
		end
	end

	t.test("the owner's seven days", function()
		local days = Config.DAILY
		expect.equal(#days, 7)
		expect.equal(days[1].gems, 2000)
		expect.equal(days[2].hero, "Legendary")
		expect.equal(days[3].gems, 50000)
		expect.equal(days[4].luckyRecruits, 1)
		expect.equal(days[5].gems, 100000)
		expect.equal(days[6].luckyRecruits, 2)
		expect.equal(days[7].hero, "Mythic")
		-- Its card has room for one thing a day.
		for _, reward in days do
			expect.equal(count(reward), 1)
		end
	end)
	t.test("a week pays each day once, and day 8 starts over", function()
		local data = save()
		local before = count(data.heroes)
		data.pity = 9
		for day = 0, 6 do
			local reward, hero = claim(data, day)
			expect.equal(reward, Config.DAILY[day + 1])
			expect.equal(hero ~= nil, reward.hero ~= nil)
			if hero then
				expect.equal(Heroes[hero.heroId].rarity, reward.hero)
				expect.equal(hero.outcome, "New")
				expect.truthy(data.heroes[hero.heroId])
			end
			local again, second, reason = claim(data, day)
			expect.falsy(again)
			expect.falsy(second)
			expect.truthy(#reason > 0)
		end
		expect.equal(data.gems, 152000)
		expect.equal(data.luckyRecruits, 3)
		expect.equal(count(data.heroes), before + 2)
		-- Free heroes are no recruits.
		expect.equal(data.pity, 9)
		expect.equal(#data.summonLog, 0)
		expect.equal(data.rewards.dailyNext, 1)
		expect.equal(claim(data, 7).gems, 2000)
	end)
	t.test("missed days lose nothing", function()
		local data = save()
		claim(data, 0)
		local _, hero = claim(data, 5)
		expect.equal(Heroes[hero.heroId].rarity, "Legendary")
	end)
	t.test("every roll gives the day's rarity, from the heroes its card shows", function()
		for _, rarity in { "Legendary", "Mythic" } do
			local pool = Odds.heroesByRarity(nil, start)[rarity]
			expect.truthy(#pool > 1)
			for seed = 1, 200 do
				local result = Summoning.freeHero(save(), Random.new(seed), rarity, start)
				expect.truthy(table.find(pool, result.heroId))
			end
		end
	end)
	t.test("a hero they own gets a grade, and one at the top grade is never picked", function()
		local data = save()
		max(data, "Mythic")
		local pool = Odds.heroesByRarity(nil, start).Mythic
		data.heroes[pool[2]].grade = SummonConfig.MAX_GRADE - 1
		data.rewards.dailyNext = 7
		local _, hero = claim(data, 0)
		expect.equal(hero.heroId, pool[2])
		expect.equal(hero.outcome, "Grade")
		expect.equal(data.heroes[pool[2]].grade, SummonConfig.MAX_GRADE)
		expect.equal(data.mythicTokens, 0)
	end)
	t.test("with every hero of the rarity maxed the day pays something else and goes on", function()
		local data = save()
		max(data, "Legendary")
		max(data, "Mythic")
		data.rewards.dailyNext = 2
		local reward, hero = claim(data, 0)
		expect.falsy(hero)
		expect.falsy(reward.hero)
		expect.equal(data.gems, 50000)
		expect.equal(data.rewards.dailyNext, 3)
		data.rewards.dailyNext = 7
		reward, hero = claim(data, 1)
		expect.falsy(hero)
		expect.equal(reward.mythicTokens, 1)
		expect.equal(data.mythicTokens, 1)
		expect.equal(data.rewards.dailyNext, 1)
	end)
	t.test("the calendar's place and what it gave stay in the save", function()
		local data = save()
		claim(data, 0)
		local _, hero = claim(data, 1)
		Progress.normalize(data)
		expect.equal(data.rewards.dailyNext, 3)
		expect.truthy(data.heroes[hero.heroId])
		expect.falsy(claim(data, 1))
		expect.equal(claim(data, 2).gems, 50000)
	end)
end
