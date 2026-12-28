-- AUTO ROLL's targets, a rarity or one emblem (EmblemRolls, EmblemStats). Run in Studio's UnitTest runner
-- or on a playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local EmblemConfig = require(F.Emblems.EmblemConfig)
	local EmblemDefinitions = require(F.Emblems.EmblemDefinitions)
	local EmblemStats = require(F.Emblems.EmblemStats)
	local EmblemRolls = require(server.Emblems.EmblemRolls)
	local Progress = require(server.PlayerData.Progress)
	local expect = t.expect

	local HERO = "AngryHero"

	-- A loaded save that owns HERO, wearing `worn`, with `tokens` to roll.
	local function save(worn, tokens)
		local d = Progress.template()
		Progress.giveAllHeroes(d)
		Progress.normalize(d)
		d.emblems[HERO] = worn
		d.emblemTokens, d.emblemPity = tokens, 0
		return d
	end
	-- Rolls for `target` `rolls` times, calling `each(before, rolled, kept, after)`.
	local function rolls(worn, target, count, seed, each)
		local d = save(worn, count)
		local random = Random.new(seed)
		for _ = 1, count do
			local before = d.emblems[HERO]
			local rolled, kept = EmblemRolls.roll(d, HERO, random, target)
			each(before, rolled, kept, d.emblems[HERO])
		end
		expect.equal(d.emblemTokens, 0)
	end

	t.test("a rarity is hit by itself and anything rarer", function()
		for index, rarity in EmblemConfig.RARITIES do
			for emblemId, definition in EmblemDefinitions do
				local rank = table.find(EmblemConfig.RARITIES, definition.rarity)
				expect.equal(EmblemStats.hitsTarget(rarity, emblemId), rank >= index)
			end
		end
	end)

	t.test("an emblem is hit only by itself", function()
		for target in EmblemDefinitions do
			for emblemId in EmblemDefinitions do
				expect.equal(EmblemStats.hitsTarget(target, emblemId), target == emblemId)
			end
		end
	end)

	t.test("only rarities and emblems are targets, and no emblem is named like a rarity", function()
		for _, rarity in EmblemConfig.RARITIES do
			expect.equal(EmblemStats.isTarget(rarity), true)
			expect.equal(EmblemDefinitions[rarity], nil)
		end
		for emblemId in EmblemDefinitions do
			expect.equal(EmblemStats.isTarget(emblemId), true)
		end
		for _, wrong in { "", "Divine", "thor", "Batman" } do
			expect.equal(EmblemStats.isTarget(wrong), false)
		end
	end)

	t.test("rolling for one emblem keeps it or a rarer one, and never downgrades", function()
		for index, case in { { "CaptainAmerica", "Thor" }, { "Hydra", "Thanos" }, { "Avengers", "XMen" } } do
			local worn, target = case[1], case[2]
			rolls(worn, target, 4000, index, function(before, rolled, kept, after)
				local rarer = EmblemStats.rank(rolled) > EmblemStats.rank(before)
				expect.equal(kept, rolled == target or rarer)
				expect.equal(after, if kept then rolled else before)
			end)
		end
	end)

	t.test("one emblem can be a Rare one, and it replaces what the hero wears", function()
		local got = false
		rolls("Thor", "IronMan", 200, 7, function(before, rolled, kept, after)
			if rolled == "IronMan" then
				got = true
				expect.equal(kept, true)
				expect.equal(after, "IronMan")
			elseif EmblemStats.rank(rolled) <= EmblemStats.rank(before) then
				expect.equal(kept, false)
			end
		end)
		expect.equal(got, true)
	end)

	t.test("INSTANT for one emblem stops on it or a kept rarer one, and spends only its rolls", function()
		local hits, rarerStops, misses = 0, 0, 0
		for seed = 1, 400 do
			local target = if seed % 2 == 0 then "Thor" else "Thanos"
			local worn = if seed % 4 < 2 then "CaptainAmerica" else "Hydra"
			local d = save(worn, 500)
			local result = EmblemRolls.instant(d, HERO, 60, Random.new(seed), target)
			-- The same rolls one at a time, as ROLL UNTIL does them.
			local one = save(worn, 500)
			local random, count, stopped = Random.new(seed), 0, false
			while count < 60 and not stopped do
				count += 1
				local rolled, kept = EmblemRolls.roll(one, HERO, random, target)
				stopped = rolled == target or (kept and EmblemStats.rank(rolled) > EmblemStats.rank(target))
			end
			expect.equal(result.rolls, count)
			expect.equal(d.emblemTokens, 500 - count)
			expect.equal(d.emblemPity, one.emblemPity)
			expect.equal(d.emblems[HERO], one.emblems[HERO])
			expect.equal(result.kept, d.emblems[HERO] ~= worn)
			if result.kept then
				expect.equal(d.emblems[HERO], result.best)
			end
			if result.best == target then
				hits += 1
			elseif stopped then
				rarerStops += 1
			else
				misses += 1
			end
		end
		expect.equal(hits > 0 and rarerStops > 0 and misses > 0, true)
	end)

	t.test("INSTANT without a target does every roll and keeps the best", function()
		for seed = 1, 50 do
			local d = save("Hydra", 500)
			local result = EmblemRolls.instant(d, HERO, 120, Random.new(seed))
			expect.equal(result.rolls, 120)
			expect.equal(d.emblemTokens, 380)
			local rarer = EmblemStats.rank(result.best) > EmblemStats.rank("Hydra")
			expect.equal(result.kept, rarer)
			expect.equal(d.emblems[HERO], if rarer then result.best else "Hydra")
		end
		expect.equal(EmblemRolls.instant(save("Hydra", 0), HERO, 10, Random.new(1), "Thor"), nil)
	end)

	t.test("a rarity target and a plain roll keep as before", function()
		rolls("Thor", "Epic", 2000, 3, function(before, rolled, kept)
			local rank = EmblemStats.rank(rolled)
			expect.equal(kept, rank >= EmblemStats.rank("Epic") or rank > EmblemStats.rank(before))
		end)
		rolls("Avengers", nil, 50, 4, function(_, rolled, kept, after)
			expect.equal(kept, true)
			expect.equal(after, rolled)
		end)
	end)
end
