-- The HERO PASS (docs/HERO_PASS.md): its points from ROUTINES and the quests, its tiers, buying it, SKIP TIER, claiming, the save, and that its
-- hero and skin come from nowhere else. Run in Studio's UnitTest runner on a playtest server. Made-up saves only.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.HeroPass.HeroPassConfig)
	local Rules = require(F.HeroPass.HeroPassRules)
	local Heroes = require(F.Heroes.HeroDefinitions)
	local RewardsConfig = require(F.Rewards.RewardsConfig)
	local Skins = require(F.Skins.SkinDefinitions)
	local SummonConfig = require(F.Summon.SummonConfig)
	local SummonOdds = require(F.Summon.SummonOdds)
	local HeroPassProgress = require(S.HeroPass.HeroPassProgress)
	local Progress = require(S.PlayerData.Progress)
	local RewardsProgress = require(S.Rewards.RewardsProgress)
	local RoutinesConfig = require(F.Routines.RoutinesConfig)
	local RoutinesProgress = require(S.Routines.RoutinesProgress)
	local Summoning = require(S.Summon.Summoning)

	local PASS = Rules.current()
	local DAY, NOW = 86400, 1800000000 - 1800000000 % (7 * 86400) + 4 * 86400 + 3600
	local function same(what, got, want)
		assert(got == want, `{what}: {tostring(got)}, not {tostring(want)}`)
	end
	local function save()
		local data = Progress.template()
		Progress.normalize(data)
		return data
	end
	-- Does all of a quest, one count at a time or at once.
	local function finish(data, quest, now)
		RewardsProgress.track(data, quest.stat, quest.goal, now)
	end
	-- What a pass's tiers give together.
	local function sums()
		local sum = {}
		for _, prize in PASS.tiers do
			for field, value in prize do
				sum[field] = (sum[field] or 0) + (if value == true then 1 else value)
			end
		end
		return sum
	end

	t.test("the pass: 30 tiers, the skin last, a Secret hero and his own skin, nothing rolled", function()
		same("tiers", #PASS.tiers, 30)
		same("the last tier", PASS.tiers[30].skin, true)
		same("skins", sums().skin, 1)
		same("no tier with the hero: the pass gives him once", sums().hero, nil)
		same("whose skin", Skins[PASS.skin].hero, PASS.hero)
		same("a hero the bag holds", SummonConfig.isHeroItem(Heroes[PASS.hero].rarity), true)
		local ids, products = {}, {}
		for _, pass in Config.PASSES do
			assert(not ids[pass.id], `{pass.id} is there twice`)
			ids[pass.id] = true
			assert(pass.product == 0 or not products[pass.product], "two passes share a product")
			products[pass.product] = true
			assert(Config.SKIP_PRODUCT == 0 or pass.product ~= Config.SKIP_PRODUCT, "a pass has SKIP TIER's product")
			for tier, prize in pass.tiers do
				local count = 0
				for field, value in prize do
					count += 1
					assert(field ~= "luckyRecruits" and field ~= "eggs" and field ~= "bags", `tier {tier} is rolled`)
					assert(value == true or value > 0, `tier {tier}: {field}`)
				end
				same(`tier {tier}'s rewards`, count, 1)
			end
		end
	end)

	t.test("quests give points when they're done, once each, and the last of the day and week give more", function()
		local data = save()
		RewardsProgress.refresh(data, NOW)
		local quests = RewardsConfig.questsForDay(RewardsConfig.dayOf(NOW))
		local weekly = {}
		for _, id in RewardsConfig.questsForWeek(RewardsConfig.weekOf(NOW)) do
			weekly[RewardsConfig.weeklyById[id].stat] = RewardsConfig.weeklyById[id].goal
		end
		-- The day's, without what the week's quests get from the same counts.
		local seen = {}
		local expected, done, weekDone = 0, 0, 0
		local counted = {}
		for _, id in quests do
			local quest = RewardsConfig.questById[id]
			assert(not seen[quest.stat], "two of the day's quests count the same")
			seen[quest.stat] = true
			local before = counted[quest.stat] or 0
			RewardsProgress.track(data, quest.stat, quest.goal - 1, NOW)
			counted[quest.stat] = before + quest.goal - 1
			local function weekAdds(from, to)
				local goal = weekly[quest.stat]
				if goal and from < goal and to >= goal then
					weekDone += 1
					return Config.WEEKLY + (if weekDone == RewardsConfig.WEEKLY_PER_WEEK then Config.WEEKLY_ALL else 0)
				end
				return 0
			end
			expected += weekAdds(before, counted[quest.stat])
			same(`{id} almost done`, data.heroPass.points, expected)
			RewardsProgress.track(data, quest.stat, 1, NOW)
			done += 1
			expected += Config.DAILY + (if done == #quests then Config.DAILY_ALL else 0)
			expected += weekAdds(counted[quest.stat], counted[quest.stat] + 1)
			counted[quest.stat] += 1
			same(`{id} done`, data.heroPass.points, expected)
			RewardsProgress.track(data, quest.stat, 1, NOW)
			expected += weekAdds(counted[quest.stat], counted[quest.stat] + 1)
			counted[quest.stat] += 1
			same(`{id} done already`, data.heroPass.points, expected)
		end
		-- Claiming a quest gives nothing more.
		RewardsProgress.claimQuests(data, nil, NOW)
		same("after claiming", data.heroPass.points, expected)
	end)

	-- The day somebody who does all of it reaches the last tier.
	local function lastDay(quests, routine)
		local data = save()
		-- From a Monday on.
		local start = NOW
		while RewardsConfig.weekOf(start - DAY) == RewardsConfig.weekOf(start) do
			start -= DAY
		end
		local reached = nil
		for day = 1, 60 do
			local now = start + (day - 1) * DAY
			if routine then
				for _ = 1, #RoutinesConfig.STEPS do
					RoutinesProgress.finishStep(data, now)
				end
			end
			for _, id in if quests then RewardsConfig.questsForDay(RewardsConfig.dayOf(now)) else {} do
				finish(data, RewardsConfig.questById[id], now)
			end
			-- The week's by its last day.
			if quests and day % 7 == 0 then
				for _, id in RewardsConfig.questsForWeek(RewardsConfig.weekOf(now)) do
					finish(data, RewardsConfig.weeklyById[id], now)
				end
			end
			if (Rules.tier(data.heroPass)) >= #PASS.tiers then
				reached = day
				break
			end
		end
		RewardsProgress.track(data, "waves", 1000000, start + 70 * DAY)
		same("it stops there", data.heroPass.points, #PASS.tiers * Config.TIER_POINTS)
		return reached
	end

	t.test("the last tier is on day 30 with the routine alone, on day 19 with every quest too", function()
		same("the routine", lastDay(false, true), 30)
		same("both", lastDay(true, true), 19)
		same("the quests alone", lastDay(true, false), 48)
	end)

	t.test("nothing can be claimed without buying it; buying it gives the hero and every tier reached", function()
		local data = save()
		Rules.earn(data.heroPass, 12 * Config.TIER_POINTS + 5)
		same("waiting before", Rules.waiting(data.heroPass), 0)
		same("a claim before", HeroPassProgress.claim(data, nil), nil)
		same("bought", HeroPassProgress.unlock(data, PASS), true)
		same("the hero", data.heroItems[PASS.hero].earned, 1)
		same("not in the team by itself", data.heroes[PASS.hero], nil)
		same("bought again", HeroPassProgress.unlock(data, PASS), false)
		same("no second hero", data.heroItems[PASS.hero].earned, 1)
		same("waiting", Rules.waiting(data.heroPass), 12)
		local gems = data.gems
		local one = HeroPassProgress.claim(data, 1)
		same("tier 1's gems", data.gems - gems, PASS.tiers[1].gems)
		same("told", one.reward.gems, PASS.tiers[1].gems)
		same("tier 1 again", HeroPassProgress.claim(data, 1), nil)
		same("a tier not reached", HeroPassProgress.claim(data, 13), nil)
		for _, bad in { 0, -1, 1.5, 31, 0 / 0, math.huge, "1", {}, true } do
			same(`claim {tostring(bad)}`, HeroPassProgress.claim(data, bad), nil)
		end
		local rest = HeroPassProgress.claim(data, nil)
		same(
			"tier 10's tokens and tier 5's",
			rest.reward.mythicTokens,
			PASS.tiers[5].mythicTokens + PASS.tiers[10].mythicTokens
		)
		same("still one hero", data.heroItems[PASS.hero].earned, 1)
		same("nothing left", Rules.waiting(data.heroPass), 0)
	end)

	t.test("the whole pass pays exactly its list", function()
		local data = save()
		local before = {
			gems = data.gems,
			ore = data.ore,
			emblemTokens = data.emblemTokens,
			large = data.scrolls.large,
			mythicTokens = data.mythicTokens,
		}
		HeroPassProgress.unlock(data, PASS)
		Rules.earn(data.heroPass, 1e9)
		HeroPassProgress.claim(data, nil)
		local sum = sums()
		same("gems", data.gems - before.gems, sum.gems)
		same("ore", data.ore - before.ore, sum.ore)
		same("emblem tokens", data.emblemTokens - before.emblemTokens, sum.emblemTokens)
		same("scrolls", data.scrolls.large - before.large, sum.large)
		same("mythic tokens", data.mythicTokens - before.mythicTokens, sum.mythicTokens)
		same("copies of the hero", data.heroItems[PASS.hero].earned, 1)
		same("his skin, sealed", data.skinItems[PASS.skin], 1)
		same("again", HeroPassProgress.claim(data, nil), nil)
	end)

	t.test("SKIP TIER: one whole tier with the pass, keeping the points into theirs, up to the last", function()
		local data = save()
		local points = 3 * Config.TIER_POINTS + 100
		Rules.earn(data.heroPass, points)
		same("offered without the pass", Rules.skipTo(data.heroPass), nil)
		same("without the pass", HeroPassProgress.skip(data), nil)
		same("nothing changed", data.heroPass.points, points)
		HeroPassProgress.unlock(data, PASS)
		HeroPassProgress.claim(data, nil)
		same("offered", Rules.skipTo(data.heroPass), 4)
		same("skipped to", HeroPassProgress.skip(data), 4)
		same("the points into it stay", data.heroPass.points, points + Config.TIER_POINTS)
		same("one reward waits", Rules.waiting(data.heroPass), 1)
		local tokens = data.emblemTokens
		local ore, large = data.ore, data.scrolls.large
		HeroPassProgress.claim(data, 4)
		same("tier 4's scrolls", data.scrolls.large - large, PASS.tiers[4].large)
		same("and nothing else", data.emblemTokens - tokens + data.ore - ore, 0)
		for tier = 5, #PASS.tiers do
			same(`skip to {tier}`, HeroPassProgress.skip(data), tier)
		end
		same("the points stop at the last tier", data.heroPass.points, #PASS.tiers * Config.TIER_POINTS)
		same("offered at the end", Rules.skipTo(data.heroPass), nil)
		same("one too many", HeroPassProgress.skip(data), nil)
		same("still at the end", data.heroPass.points, #PASS.tiers * Config.TIER_POINTS)
		HeroPassProgress.claim(data, nil)
		same("his skin, once", data.skinItems[PASS.skin], 1)
		same("no other copy of him", data.heroItems[PASS.hero].earned, 1)
	end)

	t.test("the save: kept as it is, mended when it isn't", function()
		local data = save()
		same("a new one", data.heroPass.id, PASS.id)
		HeroPassProgress.unlock(data, PASS)
		Rules.earn(data.heroPass, 3 * Config.TIER_POINTS)
		HeroPassProgress.claim(data, 2)
		local kept = Rules.normalize(data.heroPass)
		same("points", kept.points, 3 * Config.TIER_POINTS)
		same("owned", kept.owned, true)
		same("claimed", kept.claimed["2"], true)
		same("not claimed", kept.claimed["1"], nil)
		for _, bad in
			{
				false,
				"x",
				{},
				{ id = "Nobody", owned = true, points = 100 },
				{ id = PASS.id, points = 0 / 0, claimed = 5 },
				{ id = PASS.id, points = -4 },
			}
		do
			local mended = Rules.normalize(bad)
			same("mended id", mended.id, PASS.id)
			same("mended points", mended.points, 0)
			same("mended owned", mended.owned, false)
			same("mended claims", next(mended.claimed), nil)
		end
		same("too many points", Rules.normalize({ id = PASS.id, points = 1e12 }).points, 30 * Config.TIER_POINTS)
		-- A save from before the pass, and what the screen gets.
		data.heroPass = nil
		Progress.normalize(data)
		same("an old save", data.heroPass.points, 0)
		local view = Progress.view(data)
		same("the view", view.heroPass.id, PASS.id)
		assert(view.heroPass.claimed ~= data.heroPass.claimed, "the view shares the save's table")
	end)

	t.test("the next pass: what was reached on the old one is paid to who has it, and it starts at 0", function()
		local owner, other = save(), save()
		HeroPassProgress.unlock(owner, PASS)
		Rules.earn(owner.heroPass, 10 * Config.TIER_POINTS)
		Rules.earn(other.heroPass, 10 * Config.TIER_POINTS)
		local gems, tokens = other.gems, owner.mythicTokens
		local nextPass = table.clone(PASS)
		nextPass.id = "Test"
		table.insert(Config.PASSES, nextPass)
		local ok, problem = pcall(function()
			HeroPassProgress.view(owner)
			HeroPassProgress.view(other)
			same(
				"the owner's tokens",
				owner.mythicTokens - tokens,
				PASS.tiers[5].mythicTokens + PASS.tiers[10].mythicTokens
			)
			same("the owner's copies", owner.heroItems[PASS.hero].earned, 1)
			same("the owner starts over", owner.heroPass.id .. owner.heroPass.points, "Test0")
			same("and has to buy the new one", owner.heroPass.owned, false)
			same("but keeps the old hero in the recruits", Rules.opened(owner.heroPass)[PASS.hero], true)
			same("no reward without it", other.gems, gems)
			same("the other starts over too", other.heroPass.points, 0)
			same("a late receipt of the old one", HeroPassProgress.unlock(other, PASS), false)
		end)
		table.remove(Config.PASSES)
		assert(ok, problem)
	end)

	t.test(
		"buying it puts its hero in the player's recruits, as likely as the other Secrets, and nobody else's",
		function()
			local owner, other = save(), save()
			HeroPassProgress.unlock(owner, PASS)
			same("nobody else's", next(Rules.opened(other.heroPass)), nil)
			local opened = Rules.opened(owner.heroPass)
			same("the owner's", opened[PASS.hero], true)
			local rarity = Heroes[PASS.hero].rarity
			for tier in SummonConfig.BANNERS do
				for _, luck in { 1, 3 } do
					local before = SummonOdds.heroOdds(tier, "Standard", NOW, luck)
					local after = SummonOdds.heroOdds(tier, "Standard", NOW, luck, opened)
					local all, rare, rareBefore, some = 0, 0, 0, nil
					for id, chance in after do
						all += chance
						if Heroes[id].rarity == rarity then
							rare += chance
							rareBefore += before[id] or 0
							some = some or chance
							assert(math.abs(chance - some) < 1e-12, `{tier}: {id} isn't as likely as the others`)
						else
							assert(math.abs(chance - before[id]) < 1e-12, `{tier}: {id} changed`)
						end
					end
					assert(math.abs(all - 1) < 1e-9, `{tier}: the chances add up to {all}`)
					assert(math.abs(rare - rareBefore) < 1e-12, `{tier}: more of the rarity`)
					assert((after[PASS.hero] or 0) > 0, `{tier}: he isn't there`)
				end
			end
			-- The real rolls, one after the other for both, so neither gets the other's table.
			local function pulls(data): number
				local got = 0
				local rng = Random.new(7)
				for _ = 1, 40 do
					data.luckyRecruits = 10
					for _, result in Summoning.summon(data, 10, rng, "Infinity", "Standard", NOW, nil, true) do
						got += if result.heroId == PASS.hero then 1 else 0
					end
				end
				return got
			end
			owner.starterGiven, other.starterGiven = true, true
			local mine, theirs = 0, 0
			for _ = 1, 25 do
				mine += pulls(owner)
				theirs += pulls(other)
				task.wait()
			end
			local chance = SummonOdds.heroOdds("Infinity", "Standard", NOW, nil, opened)[PASS.hero]
			same("pulled without the pass", theirs, 0)
			local want = chance * 10000
			assert(math.abs(mine - want) <= 5 * math.sqrt(want) + 1, `pulled {mine} times, not about {want}`)
			same("in the bag", owner.heroItems[PASS.hero].earned, 1 + mine)
			-- For good: with the next pass on sale too, and after the save is read again.
			local kept = Rules.normalize({ id = "Gone", bought = { [PASS.id] = true, Nobody = true } })
			same("kept", Rules.opened(kept)[PASS.hero], true)
			same("no made-up pass", kept.bought.Nobody, nil)
			same("bought before this was kept", Rules.normalize({ id = PASS.id, owned = true }).bought[PASS.id], true)
			assert(Progress.view(owner).heroPass.bought ~= owner.heroPass.bought, "the view shares the save's table")
		end
	)

	t.test("without the pass its hero and skin come from nowhere else", function()
		assert(Heroes[PASS.hero].elsewhere, "his text says where")
		for tier in SummonConfig.BANNERS do
			for _, pool in SummonConfig.POOL_ORDER do
				same(`{tier} {pool}`, SummonOdds.heroOdds(tier, pool, NOW)[PASS.hero], nil)
			end
		end
		local Offers = require(F.Shop.EventOffers)
		same("not in the shop", Offers.ofSkin(PASS.skin), nil)
	end)
end
