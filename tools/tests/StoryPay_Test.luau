--!strict
-- What a story win pays, and SKIP's daily limit (docs/PLAN.md, "Story pays player XP at Infinite's
-- rate", "SKIP FIGHT has 20 uses a day" and "Story pay in a straight line"). Run in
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
	local FIRST, LAST = "1-1-1", "1-10-6"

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
	-- What a win in act 1 paid the player before 2026-12-23. Its heroes still get half of it.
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

	-- The stages of act 1, and those of every later act in the order they're climbed.
	local actOne, later = {}, {}
	for _, key in StoryDefinitions.playableKeys() do
		table.insert(if StoryDefinitions.numbers(key) == 1 then actOne else later, key)
	end

	t.test("no stage pays more player XP than it did, and the early Normal ones pay the same", function()
		for _, difficulty in DIFFICULTIES do
			for _, key in actOne do
				local _, _, stage = StoryDefinitions.find(key)
				local xp, old = StoryRules.winPay(key, difficulty, false).xp, before(key, difficulty)
				t.expect.truthy(xp <= old and xp == math.floor(xp))
				if difficulty == "Normal" and assert(stage).level <= 20 then
					same(key, xp, old)
				end
			end
		end
	end)

	t.test("act 1 pays the even ore line, and what it always did of the rest", function()
		local WANT = {
			Normal = { [FIRST] = "15 3 11 1 50", [LAST] = "40 10 30 1 150" },
			Hard = { [FIRST] = "30 4 22 1 100", [LAST] = "80 16 60 1 300" },
			Nightmare = { [FIRST] = "45 6 33 1 150", [LAST] = "120 23 90 1 450" },
		}
		for difficulty, stages in WANT do
			for key, want in stages do
				local pay = StoryRules.winPay(key, difficulty, false)
				local first = StoryRules.firstClearGems(key, difficulty)
				local got = `{pay.gems} {pay.ore} {pay.materials} {pay.smallScrolls} {first}`
				same(`{key} {difficulty}`, got, want)
			end
		end
	end)

	t.test("the later acts go on in a straight line, and never pay less than act 1 on Nightmare", function()
		local top = StoryRules.winPay(LAST, "Nightmare", false)
		local steps = #DIFFICULTIES
		for _, act in StoryDefinitions.ACTS do
			local count = #act.chapters
			local last = StoryDefinitions.key(act.number, count, #act.chapters[count].stages)
			for index, difficulty in DIFFICULTIES do
				-- Every step's last boss pays the same amount more than the step before it.
				local step = steps * (act.number - 1) + index
				local pay = StoryRules.winPay(last, difficulty, false)
				same(`{last} {difficulty} gems`, pay.gems, 40 * step)
				-- Material starts again at 1x, 2x and 3x in every act (owner, 2026-12-29).
				same(`{last} {difficulty} material`, pay.materials, 30 * index)
				same(`{last} {difficulty} hero XP`, pay.heroXp, 840 * step)
				-- Scrolls don't climb (owner, 2027-01-01: too many).
				same(`{last} {difficulty} small scrolls`, pay.smallScrolls, 1)
				same(`{last} {difficulty} medium scrolls`, pay.mediumScrolls, 0)
				same(`{last} {difficulty} first clear`, StoryRules.firstClearGems(last, difficulty), 150 * step)
			end
		end
		-- Ore climbs slower, in even steps up to 100 at the end of act 5 (owner, 2026-12-24).
		local ORE = { 10, 16, 23, 29, 36, 42, 49, 55, 61, 68, 74, 81, 87, 94, 100 }
		for step, want in ORE do
			same(`step {step}'s last boss ore`, math.round(10 * StoryRules.oreTimes(step)), want)
			local act = StoryDefinitions.ACTS[(step - 1) // steps + 1]
			if act then
				local count = #act.chapters
				local last = StoryDefinitions.key(act.number, count, #act.chapters[count].stages)
				local pay = StoryRules.winPay(last, DIFFICULTIES[(step - 1) % steps + 1], false)
				same(`{last} step {step} ore`, pay.ore, want)
			end
		end
		-- Between those, no kind of stage ever pays less than the one before it on the climb.
		local best: { [string]: { [string]: number } } = {}
		for _, act in StoryDefinitions.ACTS do
			for _, difficulty in if act.number > 1 then DIFFICULTIES else {} do
				for _, key in later do
					if StoryDefinitions.numbers(key) ~= act.number then
						continue
					end
					local _, _, stage = StoryDefinitions.find(key)
					local pay = StoryRules.winPay(key, difficulty, false) :: any
					local kind = `{assert(stage).kind} {StoryRules.payStep(key)}`
					local was = best[kind] or {}
					for name, amount in pay do
						local label = `{key} {difficulty} {name}`
						assert(amount == math.floor(amount), `{label} isn't whole: {amount}`)
						if name == "materials" then
							continue
						end
						assert(amount >= (was[name] or 0), `{label} drops from {was[name]} to {amount}`)
						if assert(stage).kind == "Boss" then
							assert(amount >= (top :: any)[name], `{label} is below act 1's Nightmare: {amount}`)
						end
					end
					same(`{key} {difficulty} player XP`, pay.xp, 858)
					best[kind] = pay
				end
			end
		end
	end)

	-- The craft prices are the same in every act, so a win's material is too (owner, 2026-12-29: 98 for an
	-- act 3 goon stage on Nightmare was "literally 2 whole items").
	t.test("every act pays the same material: 11 to 30 a win, twice on Hard and three times on Nightmare", function()
		local WANT = { 11, 13, 15, 19, 30 }
		for _, key in StoryDefinitions.playableKeys() do
			local _, _, stage = StoryDefinitions.find(key)
			local base = WANT[StoryRules.payStep(key)]
			for index, difficulty in DIFFICULTIES do
				same(`{key} {difficulty}`, StoryRules.winPay(key, difficulty, false).materials, base * index)
				local first = base * index * (if assert(stage).kind == "Boss" then 2 else 1)
				same(`{key} {difficulty} first win`, StoryRules.winPay(key, difficulty, true).materials, first)
				same("on the save", finish(save(), key, difficulty, true).materials, first)
			end
		end
	end)

	t.test("the team's hero XP in act 1 is what it was on every stage", function()
		for _, difficulty in DIFFICULTIES do
			for _, key in actOne do
				same(
					`{difficulty} {key}`,
					finish(save(), key, difficulty, true).heroXp,
					-- (The stages at half a level, such as 1-10-1, round up.)
					math.round(before(key, difficulty) * 0.5)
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
