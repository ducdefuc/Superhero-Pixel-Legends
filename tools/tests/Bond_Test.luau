-- What a hero's Bond gives (BondConfig). Run in Studio's UnitTest runner or on a playtest server;
-- everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local BondConfig = require(F.Bond.BondConfig)
	local EmblemStats = require(F.Emblems.EmblemStats)
	local Progress = require(server.PlayerData.Progress)
	local expect = t.expect

	local HERO = "AngryHero"

	-- A loaded save that owns HERO, at `level` Bond.
	local function save(level)
		local d = Progress.template()
		Progress.giveAllHeroes(d)
		Progress.normalize(d)
		d.heroes[HERO].bondLevel = level
		d.heroes[HERO].bondXp = 0
		return d
	end
	-- Takes HERO from `level` to the next one.
	local function levelUp(level)
		local d = save(level)
		d.gems, d.emblemTokens, d.eggs, d.scrolls.large = 0, 0, 0, 0
		expect.equal(Progress.addBondXp(d, HERO, BondConfig.xpToNext(level)), 1)
		return d
	end

	t.test("levels 3 and 7 pay 50 emblem tokens each, and nothing else", function()
		for _, level in { 3, 7 } do
			local d = levelUp(level - 1)
			expect.equal(d.heroes[HERO].bondLevel, level)
			expect.equal(d.emblemTokens, 50)
			expect.equal(d.gems, 0)
			expect.equal(d.eggs, 0)
			expect.equal(d.scrolls.large, 0)
		end
	end)

	t.test("levels 5 and 10 give only stats", function()
		expect.equal(BondConfig.describeMilestone(5), "+5% HP AND ATK")
		expect.equal(BondConfig.describeMilestone(7), "+50 EMBLEM TOKENS")
		expect.equal(BondConfig.describeMilestone(10), "+10% HP AND ATK, +3% ENERGY")
		for _, level in { 5, 10 } do
			local d = levelUp(level - 1)
			expect.equal(d.gems + d.emblemTokens + d.eggs + d.scrolls.large, 0)
		end
	end)

	t.test("the +5% starts at level 5 and the +10% at level 10", function()
		for level = 1, BondConfig.MAX_LEVEL do
			local want = if level >= 10 then 0.1 elseif level >= 5 then 0.05 else 0
			local one = EmblemStats.heroBonus({}, {}, HERO, level)
			expect.equal(one.attack, want)
			expect.equal(one.maxHp, want)
			expect.equal(one.energyGain, if level >= 10 then 0.03 else 0)
			local all = EmblemStats.heroBonuses({}, {}, { [HERO] = { bondLevel = level } })[HERO]
			expect.equal(if all then all.attack else 0, want)
		end
	end)

	t.test("a title or border an older save wore is dropped", function()
		local d = save(10)
		d.equippedTitleHero = HERO
		d.equippedBorderHero = HERO
		Progress.normalize(d)
		expect.equal(d.equippedTitleHero, nil)
		expect.equal(d.equippedBorderHero, nil)
		expect.equal(d.heroes[HERO].bondLevel, 10)
		Progress.view(d)
	end)
end
