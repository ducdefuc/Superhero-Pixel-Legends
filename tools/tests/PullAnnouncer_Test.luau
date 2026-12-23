-- The chat line for Secret and Divine recruits: which pulls are announced and when. Run as
-- ServerStorage.UnitTest.Cases.PullAnnouncer_Test with the Studio UnitTest runner.
return function(t)
	local server = game.ServerScriptService.Server
	local features = game.ReplicatedStorage.Features
	local PullAnnouncer = require(server.Summon.PullAnnouncer)
	local Summoning = require(server.Summon.Summoning)
	local Progress = require(server.PlayerData.Progress)
	local Odds = require(features.Summon.SummonOdds)
	local Heroes = require(features.Heroes.HeroDefinitions)
	local expect = t.expect
	local now = 1800000000

	-- An announcer that writes down what it announces.
	local function setup()
		local said = {}
		local announcer = PullAnnouncer.new(function(player, heroId)
			table.insert(said, `{player.DisplayName}:{heroId}`)
		end)
		return announcer, said
	end

	local function item(heroId)
		return { heroId = heroId, outcome = "Item", grade = 0, pity = false }
	end

	local function heroOf(rarity)
		local ids = {}
		for id, definition in Heroes do
			if definition.rarity == rarity then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		return assert(ids[1], `No {rarity} hero`)
	end

	local ann = { DisplayName = "Ann" }
	local bob = { DisplayName = "Bob" }

	-- Nothing is said when the server rolls, only once the reveal has shown the hero.
	t.test("waits until the hero has been shown", function()
		local announcer, said = setup()
		announcer.queue(ann, { item("A") })
		expect.equal(#said, 0)
		announcer.revealed(ann)
		expect.deepEqual(said, { "Ann:A" })
	end)

	-- An x10 with several says each one at its own reveal, in order, and skips the rest.
	t.test("an x10 announces each one in turn", function()
		local announcer, said = setup()
		announcer.queue(ann, {
			{ heroId = "R", outcome = "New", grade = 0, pity = false },
			item("A"),
			{ heroId = "M", outcome = "Token", grade = 5, pity = true },
			item("B"),
			item("A"),
		})
		announcer.revealed(ann)
		expect.deepEqual(said, { "Ann:A" })
		announcer.revealed(ann)
		announcer.revealed(ann)
		expect.deepEqual(said, { "Ann:A", "Ann:B", "Ann:A" })
	end)

	-- A client that keeps sending "Revealed" gets nothing it didn't pull.
	t.test("extra reveals announce nothing", function()
		local announcer, said = setup()
		announcer.revealed(ann)
		announcer.queue(ann, { item("A") })
		announcer.revealed(bob)
		expect.equal(#said, 0)
		for _ = 1, 5 do
			announcer.revealed(ann)
		end
		expect.deepEqual(said, { "Ann:A" })
	end)

	-- Leaving, or recruiting again, before a hero was shown still announces it, once.
	t.test("pulls never shown go out on flush and on the next recruit", function()
		local announcer, said = setup()
		announcer.queue(ann, { item("A"), item("B") })
		announcer.revealed(ann)
		announcer.queue(ann, { item("C") })
		expect.deepEqual(said, { "Ann:A", "Ann:B" })
		announcer.flush(ann)
		announcer.flush(ann)
		expect.deepEqual(said, { "Ann:A", "Ann:B", "Ann:C" })
	end)

	-- Real rolls of every rarity: only Secret and Divine are announced, on every tier.
	for _, rarity in { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" } do
		t.test(`a real {rarity} pull`, function()
			local heroId = heroOf(rarity)
			for _, banner in { "Standard", "Infinity" } do
				local announcer, said = setup()
				local data = Progress.template()
				data.starterGiven = true
				data.gems = 100000
				data.infinityGems = 100000
				local odds = Odds.heroOdds(banner, "Standard", now)
				local pick = assert(odds[heroId], "Hero missing from banner") / 2
				for other, chance in odds do
					if other < heroId then
						pick += chance
					end
				end
				local rng = {
					NextNumber = function()
						return pick
					end,
				}
				local results = assert(Summoning.summon(data, 1, rng, banner, "Standard", now))
				expect.equal(results[1].heroId, heroId)
				announcer.queue(ann, results)
				announcer.revealed(ann)
				local loud = rarity == "Secret" or rarity == "Divine"
				expect.deepEqual(said, if loud then { `Ann:{heroId}` } else {})
			end
		end)
	end
end
