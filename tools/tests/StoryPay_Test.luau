--!strict
-- What a story win pays in XP, and SKIP's daily limit (docs/PLAN.md, "Story pays player XP at
-- Infinite's rate" and "SKIP FIGHT has 20 uses a day"). Run in
-- Studio's UnitTest runner or on a playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local StageSkips = require(server.Shop.StageSkips)
	local StoryProgress = require(server.Story.StoryProgress)
	local ShopConfig = require(F.Shop.ShopConfig)
	local StoryConfig = require(F.Story.StoryConfig)
	local StoryDefinitions = require(F.Story.StoryDefinitions)
	local StoryRules = require(F.Story.StoryRules)
	local DIFFICULTIES = StoryConfig.DIFFICULTIES
	local FIRST, LAST = "1-1-1", "1-9-7"

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local function save(robux)
		local d = Progress.template()
		Progress.giveAllHeroes(d)
		Progress.normalize(d)
		if robux then
			d.vip.xp = robux
			d.passes.VIP = "Gift"
		end
		return d
	end
	local function finish(data, key, difficulty, won, forcedStars, skipped)
		return assert(
			StoryProgress.finish(data, key, difficulty, won, 0, 10, Random.new(1), {}, 0, 0, forcedStars, skipped),
			"no result"
		)
	end
	-- What a win paid the player before 2026-12-23. Its heroes still get half of it.
	local function before(key, difficulty)
		local _, _, stage = StoryDefinitions.find(key)
		return (60 + 30 * assert(stage).level) * StoryConfig.RULES[difficulty].rewardScale
	end

	t.test("the first and last stages pay their player XP", function()
		for index, want in { 90, 108, 117 } do
			same(`{FIRST} {DIFFICULTIES[index]}`, StoryRules.winPay(FIRST, DIFFICULTIES[index], false).xp, want)
		end
		for index, want in { 660, 792, 858 } do
			same(`{LAST} {DIFFICULTIES[index]}`, StoryRules.winPay(LAST, DIFFICULTIES[index], false).xp, want)
		end
	end)

	t.test("no stage pays more player XP than it did, and the early Normal ones pay the same", function()
		for _, difficulty in DIFFICULTIES do
			for _, key in StoryDefinitions.playableKeys() do
				local _, _, stage = StoryDefinitions.find(key)
				local xp, old = StoryRules.winPay(key, difficulty, false).xp, before(key, difficulty)
				t.expect.truthy(xp <= old and xp == math.floor(xp))
				if difficulty == "Normal" and assert(stage).level <= 20 then
					same(key, xp, old)
				end
			end
		end
	end)

	t.test("the team's hero XP is what it was on every stage", function()
		for _, difficulty in DIFFICULTIES do
			for _, key in StoryDefinitions.playableKeys() do
				same(
					`{difficulty} {key}`,
					finish(save(), key, difficulty, true).heroXp,
					math.floor(before(key, difficulty) * 0.5)
				)
			end
		end
	end)

	t.test("a win gives the save its XP, and VIP's boost counts", function()
		local data, top = save(), save(50000)
		data.level, data.xp = 50, 0
		same("result", finish(data, LAST, "Nightmare", true).xp, 858)
		same("the save", data.xp, 858)
		same("VIP 15", finish(top, LAST, "Nightmare", true).xp, math.ceil(858 * 1.25 - 1e-6))
	end)

	t.test("SKIP pays everything but player XP, and BEAT FLOOR pays that too", function()
		local fought, skipped, beaten = save(50000), save(50000), save(50000)
		for _, data in { fought, skipped } do
			data.story.Nightmare[LAST] = 3
		end
		local level, xp = skipped.level, skipped.xp
		local a = finish(fought, LAST, "Nightmare", true, 3)
		local b = finish(skipped, LAST, "Nightmare", true, 3, true)
		for key, amount in a :: any do
			if typeof(amount) == "number" and key ~= "xp" and key ~= "levelsGained" then
				same(key, (b :: any)[key], amount)
			end
		end
		same("skipped XP", b.xp, 0)
		same("skipped levels", b.levelsGained, 0)
		same("the save", `{skipped.level} {skipped.xp}`, `{level} {xp}`)
		t.expect.truthy(b.heroXp > 0 and b.gems > 0 and b.ore > 0 and b.materials > 0)
		same("BEAT FLOOR", finish(beaten, LAST, "Nightmare", true, 1, false).xp, math.ceil(858 * 1.25 - 1e-6))
	end)

	t.test("SKIP works 20 times a UTC day, and BEAT FLOOR has its own count", function()
		local data = save()
		local day = 86400
		local now = 20000 * day + 5
		data.story.Normal[FIRST] = 2
		local function try(at)
			local problem, stars = StageSkips.check(data, FIRST, "Normal", "Skip", at)
			return if problem then problem elseif StageSkips.spend(data, FIRST, "Skip", at) then stars else "unpaid"
		end
		same("without the pass", try(now), "SKIP NEEDS THE SKIP FIGHT PASS")
		data.passes.SkipFight = "Bought"
		same("a day", ShopConfig.SKIPS_PER_DAY, 20)
		t.expect.truthy(
			string.find(ShopConfig.PASSES.SkipFight.blurb, `{ShopConfig.SKIPS_PER_DAY} TIMES A DAY`, 1, true)
		)
		for n = 1, 20 do
			same(`skip {n}`, try(now + n), 2)
			same("left", StageSkips.skipsLeft(data, now + n), 20 - n)
		end
		local none = "NO SKIPS LEFT TODAY: 20 MORE AT MIDNIGHT UTC"
		same("the 21st", try(now + 30), none)
		same("spending past it", StageSkips.spend(data, FIRST, "Skip", now + 30), false)
		same("the day's last second", try(20001 * day - 1), none)
		same("BEAT FLOORs left", StageSkips.beatsLeft(data, now), ShopConfig.BEAT_FLOOR_PER_DAY)
		same("the next day", try(20001 * day), 2)
		same("left then", StageSkips.skipsLeft(data, 20001 * day), 19)
	end)

	t.test("a loss gives no XP", function()
		local data = save()
		local level, xp = data.level, data.xp
		local result = finish(data, LAST, "Nightmare", false)
		same("player", result.xp, 0)
		same("heroes", result.heroXp, 0)
		same("the save", `{data.level} {data.xp}`, `{level} {xp}`)
	end)
end
