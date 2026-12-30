-- ROUTINES (docs/ROUTINES.md): the steps in order, the ones that count early, the two extra ones, the gems, the pass's
-- points, the day's change and the save, and that each mode's end counts. Run in Studio's UnitTest runner on a playtest
-- server. Made-up saves only.
return function(t)
	local S = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.Routines.RoutinesConfig)
	local Rules = require(F.Routines.RoutinesRules)
	local PassConfig = require(F.HeroPass.HeroPassConfig)
	local RewardsConfig = require(F.Rewards.RewardsConfig)
	local Raids = require(F.Raids.RaidsDefinitions)
	local Origin = require(F.OriginBoss.OriginBossDefinitions)
	local Progress = require(S.PlayerData.Progress)
	local RewardsProgress = require(S.Rewards.RewardsProgress)
	local Routines = require(S.Routines.RoutinesProgress)
	local RaidsProgress = require(S.Raids.RaidsProgress)
	local OriginBossProgress = require(S.OriginBoss.OriginBossProgress)

	local DAY, NOW = 86400, 1800000000 - 1800000000 % 86400 + 3600
	local STEPS, EXTRAS = Config.STEPS, Config.EXTRAS
	local function same(what, got, want)
		assert(got == want, `{what}: {tostring(got)}, not {tostring(want)}`)
	end
	local function save()
		local data = Progress.template()
		Progress.normalize(data)
		Routines.refresh(data, NOW)
		return data
	end
	-- Does steps until `done` of them are.
	local function walk(data, done, now)
		for index = data.routine.done + 1, done do
			Routines.track(data, STEPS[index].stat, STEPS[index].goal, now or NOW)
			same(`{STEPS[index].id} done`, data.routine.done, index)
		end
	end

	t.test("the owner's steps, goals and gems", function()
		local want = {
			{ "storyPlays", 10 },
			{ "raidPlays", 10 },
			{ "originPlays", 6 },
			{ "rushPlays", 1 },
			{ "arenaPlays", 5 },
			{ "summons", 50 },
			{ "hatches", 10 },
			{ "infiniteSeconds", 1200 },
		}
		same("steps", #STEPS, #want)
		for index, step in STEPS do
			same(`step {index}`, step.stat, want[index][1])
			same(`step {index}'s goal`, step.goal, want[index][2])
		end
		same("the guild's", `{EXTRAS[1].stat} {EXTRAS[1].goal}`, "guildPlays 3")
		same("the World Boss's", `{EXTRAS[2].stat} {EXTRAS[2].goal}`, "worldPlays 10")
		same("the path", Config.GEMS, 150000)
		same("with one", Config.GEMS + Config.EXTRA_GEMS, 175000)
		same("with both", Rules.most(), 200000)
		local ids = {}
		for _, list in { STEPS, EXTRAS } do
			for _, step in list do
				assert(not ids[step.id], `{step.id} is there twice`)
				ids[step.id] = true
			end
		end
	end)

	t.test("only the step in front counts, and finishing it opens the next", function()
		local data = save()
		Routines.track(data, "raidPlays", 10, NOW)
		Routines.track(data, "summons", 50, NOW)
		same("nothing out of order", `{data.routine.done} {data.routine.count}`, "0 0")
		Routines.track(data, "storyPlays", 9, NOW)
		same("nine stages", `{data.routine.done} {data.routine.count}`, "0 9")
		same("told at once when it's done", Routines.track(data, "storyPlays", 1, NOW), true)
		same("the raids are next, from none", `{data.routine.done} {data.routine.count}`, "1 0")
		Routines.track(data, "storyPlays", 5, NOW)
		same("a step that's done", Rules.progress(data.routine, STEPS[1]), 10)
		same("a later one", Rules.progress(data.routine, STEPS[3]), 0)
		Routines.track(data, "raidPlays", 0 / 0, NOW)
		Routines.track(data, "raidPlays", -3, NOW)
		same("no odd amounts", data.routine.count, 0)
	end)

	t.test("the arena's and the Rush's from earlier in the day count when their step comes up", function()
		local data = save()
		Routines.track(data, "arenaPlays", 3, NOW)
		walk(data, 4)
		same("three already", Rules.progress(data.routine, STEPS[5]), 3)
		Routines.track(data, "arenaPlays", 1, NOW)
		same("not yet", data.routine.done, 4)
		Routines.track(data, "arenaPlays", 1, NOW)
		same("done", data.routine.done, 5)
		local other = save()
		Routines.track(other, "arenaPlays", 7, NOW)
		-- The Rush can close for the day before its step comes up.
		Routines.track(other, "rushPlays", 1, NOW)
		walk(other, 2)
		Routines.track(other, "originPlays", 6, NOW)
		same("both done by themselves as they come up", other.routine.done, 5)
	end)

	t.test("the eggs' step brings its eggs, once", function()
		local data = save()
		local eggs = data.eggs
		walk(data, 5)
		same("before", data.eggs, eggs)
		walk(data, 6)
		same("as it comes up", data.eggs, eggs + STEPS[7].gift.eggs)
		walk(data, 8)
		same("only then", data.eggs, eggs + STEPS[7].gift.eggs)
	end)

	t.test("Infinite counts seconds and tells the screen every minute", function()
		local data = save()
		Routines.track(data, "infiniteSeconds", 600, NOW)
		walk(data, 7)
		same("not from before", data.routine.count, 0)
		local told = 0
		for _ = 1, 1199 do
			told += if Routines.track(data, "infiniteSeconds", 1, NOW) then 1 else 0
		end
		same("minutes told", told, 19)
		same("not done", data.routine.done, 7)
		Routines.track(data, "infiniteSeconds", 1.02, NOW)
		same("done", data.routine.done, 8)
	end)

	t.test("150,000 for the path, 175,000 with one extra step and 200,000 with both, each paid once", function()
		local data = save()
		local gems = data.gems
		same("nothing to claim", Routines.claim(data), nil)
		walk(data, 8)
		same("the path", data.routine.waiting, 150000)
		same("days finished", data.routine.finished, 1)
		Routines.track(data, "worldPlays", 10, NOW)
		same("the World Boss without the guild", data.routine.waiting, 175000)
		RewardsProgress.grant(data, Routines.claim(data))
		same("paid", data.gems, gems + 175000)
		same("not twice", Routines.claim(data), nil)
		Routines.track(data, "guildPlays", 3, NOW)
		RewardsProgress.grant(data, Routines.claim(data))
		same("the rest later", data.gems, gems + 200000)
		Routines.track(data, "guildPlays", 3, NOW)
		Routines.track(data, "worldPlays", 30, NOW)
		Routines.track(data, "infiniteSeconds", 9999, NOW)
		same("no more that day", Routines.claim(data), nil)
	end)

	t.test(
		"the guild's boss and the World Boss from earlier in the day are done by themselves after the path",
		function()
			local data = save()
			Routines.track(data, "guildPlays", 3, NOW)
			Routines.track(data, "worldPlays", 12, NOW)
			same("they wait for the path", `{data.routine.waiting} {tostring(data.routine.extras.Guild)}`, "0 nil")
			walk(data, 8)
			same("all of it", data.routine.waiting, 200000)
		end
	)

	t.test("every step gives the pass's points, a day's path one tier, and quests stay beside it", function()
		local data = save()
		for index = 1, #STEPS do
			walk(data, index)
			same(`after step {index}`, data.heroPass.points, index * PassConfig.ROUTINE)
		end
		same("a tier", data.heroPass.points, PassConfig.TIER_POINTS)
		Routines.track(data, "guildPlays", 3, NOW)
		same("an extra step too", data.heroPass.points, PassConfig.TIER_POINTS + PassConfig.ROUTINE)
		assert(#RewardsConfig.questsForDay(1) == 5 and #RewardsConfig.questsForWeek(1) == 3, "the quests are gone")
	end)

	t.test("a new day starts over, and gems that wait stay", function()
		local data = save()
		walk(data, 8)
		Routines.track(data, "guildPlays", 2, NOW)
		local view = Routines.view(data, NOW + DAY)
		same("the path", `{view.done} {view.count}`, "0 0")
		same("early ones", next(view.early), nil)
		same("yesterday's gems", view.waiting, 150000)
		walk(data, 8, NOW + DAY)
		same("two days' gems", Routines.claim(data).gems, 300000)
		walk(data, 8, NOW + DAY)
		same("days finished", data.routine.finished, 2)
	end)

	t.test("the save: kept over a visit, an old one starts, a broken one is cleaned", function()
		local data = save()
		walk(data, 2)
		Routines.track(data, "originPlays", 4, NOW)
		Routines.track(data, "guildPlays", 2, NOW)
		local kept = Rules.normalize(data.routine)
		same("kept", `{kept.day} {kept.done} {kept.count} {kept.early.guildPlays}`, `{data.routine.day} 2 4 2`)
		local old = Progress.template()
		old.routine = nil
		Progress.normalize(old)
		same("an old save", old.routine.done, 0)
		local odd = Rules.normalize({ done = 99, count = -5, waiting = 0 / 0, early = { raids = 5 }, extras = 7 })
		same("a broken one", `{odd.done} {odd.count} {odd.waiting}`, `{#STEPS} 0 0`)
		same("no unknown counts", next(odd.early), nil)
	end)

	t.test("raids and origin bosses count won or lost, once each, and an event's boss doesn't", function()
		local data = save()
		walk(data, 1, os.time())
		local function raid(boss, won)
			local run = { boss = boss, difficulty = 1, squad = {}, settled = false }
			RaidsProgress.finish(data, run, won, 30, 0, Random.new(1))
			RaidsProgress.finish(data, run, won, 30, 0, Random.new(1))
		end
		raid(Raids.BOSSES[1], false)
		same("a lost raid", data.routine.count, 1)
		raid(Raids.BOSSES[1], true)
		same("a won one", data.routine.count, 2)
		if Raids.EVENTS[1] then
			raid(Raids.EVENTS[1], false)
			same("an event's", data.routine.count, 2)
		end
		walk(data, 2, os.time())
		local run = { boss = Origin.BOSSES[1], tier = 1, squad = {}, settled = false }
		OriginBossProgress.finish(data, run, false, 30, 0, Random.new(1))
		OriginBossProgress.finish(data, run, false, 30, 0, Random.new(1))
		same("a lost origin boss", data.routine.count, 1)
	end)

	t.test("admin mode's tool walks through every step", function()
		local data = save()
		for _ = 1, #STEPS + #EXTRAS do
			Routines.finishStep(data, NOW)
		end
		same("all of it", data.routine.waiting, Rules.most())
	end)
end
