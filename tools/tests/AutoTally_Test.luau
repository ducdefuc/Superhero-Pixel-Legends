-- What a hidden AUTO RECRUIT has given (AutoTally): the counts, the best pull, the order of its list and
-- the words on each hero. Run in Studio's UnitTest runner or on a playtest server.
return function(t)
	local F = game.ReplicatedStorage.Features
	local AutoTally = require(F.Summon.AutoTally)
	local HeroDefinitions = require(F.Heroes.HeroDefinitions)
	local expect = t.expect

	-- Two heroes of each rarity, by name.
	local byRarity = {}
	for id, definition in HeroDefinitions do
		byRarity[definition.rarity] = byRarity[definition.rarity] or {}
		table.insert(byRarity[definition.rarity], id)
	end
	for _, ids in byRarity do
		table.sort(ids, function(a, b)
			return HeroDefinitions[a].name < HeroDefinitions[b].name
		end)
	end
	local rare, rare2 = byRarity.Rare[1], byRarity.Rare[2]
	local mythic, mythic2 = byRarity.Mythic[1], byRarity.Mythic[2]
	local secret = byRarity.Secret[1]

	local function result(heroId, outcome, grade)
		return { heroId = heroId, outcome = outcome, grade = grade or 0, pity = false }
	end
	local function ids(tally)
		local list = {}
		for _, entry in AutoTally.sorted(tally) do
			table.insert(list, entry.heroId)
		end
		return list
	end

	t.test("an empty run has no best pull", function()
		local tally = AutoTally.new()
		expect.equal(AutoTally.best(tally), nil)
		expect.equal(AutoTally.summary(tally, tostring), "0 RECRUITED")
		expect.equal(#AutoTally.sorted(tally), 0)
	end)
	t.test("recruits add up hero by hero", function()
		local tally = AutoTally.new()
		AutoTally.add(tally, { result(rare, "New"), result(rare, "Grade", 1), result(rare2, "Maxed", 5) })
		AutoTally.add(tally, { result(rare, "Grade", 2) })
		expect.equal(tally.total, 4)
		expect.equal(tally.heroes[rare].count, 3)
		expect.equal(tally.heroes[rare].grade, 2)
		expect.equal(tally.heroes[rare].new, true)
		expect.equal(tally.heroes[rare2].count, 1)
		expect.equal(AutoTally.summary(tally, tostring), "4 RECRUITED • 1 NEW • 2 GRADES UP")
	end)
	t.test("the gems maxed duplicates gave back add up in the line", function()
		local tally = AutoTally.new()
		local maxed, token = result(rare, "Maxed", 5), result(mythic, "Token", 5)
		maxed.gems, token.gems = 5, 20
		AutoTally.add(tally, { maxed, maxed, result(rare2, "New") })
		AutoTally.add(tally, { token })
		expect.equal(tally.gems, 30)
		expect.equal(AutoTally.summary(tally, tostring), "4 RECRUITED • 1 MYTHIC • 1 NEW • 1 TOKEN • +30 GEMS")
	end)
	t.test("the best pull is the rarest, a new one first", function()
		local tally = AutoTally.new()
		AutoTally.add(tally, { result(rare, "New"), result(mythic, "Maxed", 5) })
		expect.equal(AutoTally.best(tally).heroId, mythic)
		AutoTally.add(tally, { result(mythic2, "New") })
		expect.equal(AutoTally.best(tally).heroId, mythic2)
		AutoTally.add(tally, { result(secret, "Item") })
		expect.equal(AutoTally.best(tally).heroId, secret)
		expect.deepEqual(ids(tally), { secret, mythic2, mythic, rare })
	end)
	t.test("the list starts with the best pull, whatever the order they came in", function()
		local all = {}
		for id in HeroDefinitions do
			table.insert(all, result(id, "Maxed", 5))
		end
		local tally, back = AutoTally.new(), AutoTally.new()
		AutoTally.add(tally, all)
		for index = #all, 1, -1 do
			AutoTally.add(back, { all[index] })
		end
		expect.deepEqual(ids(tally), ids(back))
		expect.equal(AutoTally.best(tally).heroId, ids(tally)[1])
	end)
	t.test("each hero says what its recruits came to", function()
		local function words(...)
			local tally = AutoTally.new()
			AutoTally.add(tally, { ... })
			local outcome, text = AutoTally.outcome(AutoTally.best(tally))
			return `{outcome}: {text}`
		end
		expect.equal(words(result(rare, "New")), "New: NEW HERO!")
		expect.equal(words(result(rare, "New"), result(rare, "Grade", 1)), "New: NEW! +1")
		expect.equal(
			words(result(rare, "Grade", 4), result(rare, "Grade", 5), result(rare, "Maxed", 5)),
			"Grade: GRADE +5"
		)
		expect.equal(words(result(mythic, "Token", 5)), "Token: +1 TOKEN")
		expect.equal(
			words(result(mythic, "Grade", 5), result(mythic, "Token", 5), result(mythic, "Token", 5)),
			"Token: +5, 2 TOKENS"
		)
		expect.equal(words(result(rare, "Maxed", 5)), "Maxed: MAXED")
		expect.equal(words(result(secret, "Item")), "Item: IN BAG")
	end)
end
