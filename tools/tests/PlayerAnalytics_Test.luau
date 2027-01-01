-- Run in Studio's UnitTest runner. The events go to a list here, never to Roblox (docs/ANALYTICS.md).
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Server = game.ServerScriptService.Server
	local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)
	local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
	local GemFlow = require(Server.Analytics.GemFlow)
	local Milestones = require(Server.Analytics.Milestones)
	local PlayerAnalytics = require(Server.Analytics.PlayerAnalytics)
	local Progress = require(Server.PlayerData.Progress)
	local expect = t.expect

	local function fixture()
		local a = { name = "A", UserId = 1 }
		local h = { time = 0, saves = {}, mode = {}, opening = {}, rejoin = {}, sent = {}, index = 0 }
		local function add(text)
			table.insert(h.sent, text)
		end
		h.tracker = PlayerAnalytics.new({
			now = function()
				return h.time
			end,
			guid = function()
				h.index += 1
				return `g{h.index}`
			end,
			save = function(p)
				return h.saves[p]
			end,
			mode = function(p)
				return h.mode[p]
			end,
			opening = function(p)
				return h.opening[p]
			end,
			rejoining = function(p)
				return h.rejoin[p] == true
			end,
			version = "V1",
		}, {
			first = function(_, step, name, fields)
				add(`First {step} {name} {table.concat(fields, "/")}`)
			end,
			funnel = function(_, funnel, session, step, name, fields)
				add(`{funnel} {session} {step} {name} {table.concat(fields, "/")}`)
			end,
			event = function(_, name, value, fields)
				add(`{name} {value} {table.concat(fields, "/")}`)
			end,
			gems = function(_, flow)
				add(`{flow.currency} {flow.place} {flow.amount} {flow.balance}`)
			end,
		})
		function h.run(seconds)
			for _ = 1, seconds do
				h.time += 1
				h.tracker.step(1)
			end
		end
		-- What was sent since the last time, those that begin with `prefix`.
		function h.take(prefix)
			local found = {}
			for _, text in h.sent do
				if string.sub(text, 1, #prefix) == prefix then
					table.insert(found, text)
				end
			end
			h.sent = {}
			return table.concat(found, ",")
		end
		function h.join(save)
			h.tracker.joined(a)
			h.time += 2
			h.tracker.loaded(a, save)
			save.lastSeen = 1000
			h.saves[a] = save
		end
		return h, a
	end

	t.test("a new player's first minutes, step by step", function()
		local h, a = fixture()
		local save = Progress.template()
		h.join(save)
		expect.equal(h.take("First "), "First 1 Joined V1")
		h.time += 10
		h.tracker.screen(a, "Welcome")
		expect.equal(h.take("First "), "First 2 Game Shown V1")
		h.tracker.screen(a, "Battle")
		expect.equal(h.take("First "), "First 3 Lets Go V1")
		save.starterGiven, save.tutorial = true, TutorialConfig.PICK
		h.run(1)
		expect.equal(h.take("First "), "First 4 Recruited V1")
		h.tracker.screen(a, "Recruit Reveal")
		h.tracker.screen(a, "First Mission Team")
		expect.equal(h.take("First "), "First 5 Choosing Team V1")
		save.tutorial, h.opening[a] = TutorialConfig.BOSS, "Film"
		h.run(1)
		expect.equal(h.take("First "), "First 6 Team Chosen V1")
		h.opening[a] = "Fight"
		h.run(1)
		expect.equal(h.take("First "), "First 7 Boss Fight V1")
		h.opening[a] = "Ultimate"
		h.run(1)
		expect.equal(h.take("First "), "First 8 Ultimate Ready V1")
		save.tutorial, h.opening[a] = TutorialConfig.GEAR, nil
		h.run(1)
		expect.equal(h.take("First "), "First 9 Boss Beaten V1")
		save.tutorial = TutorialConfig.GOAL
		h.run(1)
		expect.equal(h.take("First "), "First 10 Gear On V1")
		save.bestWave = 1
		h.run(1)
		expect.equal(h.take("First "), "First 11 Wave 1 V1")
		save.bestWave = 4
		h.run(1)
		expect.equal(h.take("First "), "First 12 Wave 3 V1")
		save.bestWave, save.tutorial = 5, TutorialConfig.READY
		h.run(1)
		expect.equal(h.take("First "), "First 13 Wave 5 V1")
		save.tutorial = TutorialConfig.DONE
		h.run(1)
		expect.equal(h.take("First "), "First 14 Next Step Chosen V1")
		save.story.Normal["1-1-1"] = 3
		h.run(20)
		expect.equal(h.take("First "), "First 15 First Story Win V1")
	end)
	t.test("how long each first step took goes out once, only on the first visit", function()
		local h, a = fixture()
		local save = Progress.template()
		h.join(save)
		h.time += 10
		h.tracker.screen(a, "Welcome")
		expect.equal(h.take("FirstSeconds"), "FirstSeconds 2 1 Joined,FirstSeconds 12 2 Game Shown")
		h.tracker.left(a, save)
		h.take("")
		-- Back later: the funnel goes on from where it was, without times.
		h.join(save)
		save.starterGiven, save.tutorial = true, TutorialConfig.PICK
		h.run(2)
		expect.equal(h.take("First"), "First 4 Recruited V1")
	end)
	t.test("players from before it was counted have no funnel, only the rest", function()
		local h, a = fixture()
		local save = Progress.template()
		save.lastSeen, save.starterGiven, save.tutorial, save.bestWave = 5, true, TutorialConfig.DONE, 300
		h.join(save)
		h.tracker.screen(a, "Heroes")
		h.run(30)
		h.tracker.left(a, save)
		expect.equal(save.funnels, nil)
		expect.equal(
			h.take(""),
			"LoadSeconds 2 Later Visit,ScreenOpened 0.03 Heroes/Later Visit/Never Paid,VisitEnded 0.53 Heroes/Later Visit Under 1 min/No Fight Just Ended"
		)
	end)
	t.test("the climbs send the furthest step, once", function()
		local h, a = fixture()
		local save = Progress.template()
		h.join(save)
		save.starterGiven, save.tutorial, save.bestWave = true, TutorialConfig.DONE, 27
		h.run(10)
		expect.equal(h.take("InfiniteClimb"), "InfiniteClimb 1-Climb 5 Wave 25 V1")
		h.run(30)
		expect.equal(h.take("InfiniteClimb"), "")
		save.bestWave = 30
		h.tracker.left(a, save)
		expect.equal(h.take("InfiniteClimb"), "InfiniteClimb 1-Climb 6 Wave 30 V1")
	end)
	t.test("the story's climb knows the map, the stages and the chapters", function()
		local h, a = fixture()
		local save = Progress.template()
		h.join(save)
		save.starterGiven, save.tutorial = true, TutorialConfig.GOAL
		h.run(10)
		expect.equal(h.take("StoryClimb"), "StoryClimb 1-Climb 1 Menus Open V1")
		h.tracker.screen(a, "Story")
		h.run(10)
		expect.equal(h.take("StoryClimb"), "StoryClimb 1-Climb 2 Map Opened V1")
		save.story.Normal["1-1-1"] = 1
		h.run(10)
		expect.equal(h.take("StoryClimb"), "StoryClimb 1-Climb 3 First Stage Won V1")
		save.story.Normal["1-1-2"], save.story.Normal["1-1-3"] = 1, 1
		h.run(10)
		expect.equal(h.take("StoryClimb"), "StoryClimb 1-Climb 4 Act 1 Chapter 1 V1")
	end)
	t.test("a finished story is the climb's last step, and no climb has more than 100", function()
		local save = Progress.template()
		Progress.normalize(save)
		save.tutorial = TutorialConfig.DONE
		local keys = require(ReplicatedStorage.Features.Story.StoryDefinitions).playableKeys()
		for _, difficulty in { "Normal", "Hard", "Nightmare" } do
			for _, key in keys do
				save.story[difficulty][key] = 3
			end
		end
		expect.equal(Milestones.story(save, 0, false), Milestones.storySteps())
		expect.equal(Milestones.storySteps() <= 100, true)
		expect.equal(#AnalyticsConfig.FIRST_STEPS <= 100, true)
	end)
	t.test("a visit to the shop is one session over its tabs, and ends with it", function()
		local h, a = fixture()
		h.join(Progress.template())
		h.take("")
		h.tracker.screen(a, "Shop Passes")
		h.tracker.screen(a, "Shop Infinity Gems")
		h.tracker.bought(a, "VIP", false)
		h.tracker.bought(a, "VIP", true)
		h.tracker.screen(a, "Battle")
		h.tracker.screen(a, "Shop VIP")
		expect.equal(
			h.take("ShopVisit"),
			"ShopVisit g1 1 Opened Shop Passes/Never Paid/First Visit,"
				.. "ShopVisit g1 2 Buy Window Shop Passes/Never Paid/First Visit,"
				.. "ShopVisit g1 3 Bought Shop Passes/Never Paid/First Visit,"
				.. "ShopVisit g4 1 Opened Shop VIP/Paid Before/First Visit"
		)
	end)
	t.test(
		"every buy window counts where it came from, and the first purchase is from someone who never paid",
		function()
			local h, a = fixture()
			h.join(Progress.template())
			h.tracker.screen(a, "Recruit")
			h.take("")
			h.tracker.bought(a, "Skip Recruit Animation", true)
			h.tracker.bought(a, "2x Gems", false)
			expect.equal(
				h.take("Purchase"),
				"Purchase g1 1 Buy Window Skip Recruit Animation/Recruit/Never Paid,"
					.. "Purchase g1 2 Bought Skip Recruit Animation/Recruit/Never Paid,"
					.. "Purchase g2 1 Buy Window 2x Gems/Recruit/Paid Before"
			)
		end
	)
	t.test("only known windows count, each once a visit, and a flood is cut off", function()
		local h, a = fixture()
		h.join(Progress.template())
		for _, bad in { "Nonsense", "", 5, true, {}, string.rep("x", 1000) } do
			h.tracker.screen(a, bad)
		end
		h.tracker.screen(a, nil)
		expect.equal(h.take("ScreenOpened"), "")
		for _ = 1, 500 do
			h.tracker.screen(a, "Shop Passes")
			h.tracker.screen(a, "Battle")
		end
		expect.equal(h.take("ScreenOpened"), "ScreenOpened 0.03 Shop Passes/First Visit/Never Paid")
		for _ = 1, 500 do
			h.tracker.screen(a, "Shop Passes")
			h.tracker.screen(a, "Battle")
		end
		local visits = 0
		for _, text in h.sent do
			if string.find(text, "ShopVisit") then
				visits += 1
			end
		end
		expect.equal(visits, 0)
		h.time += 61
		h.tracker.screen(a, "Bag")
		expect.equal(h.take("ScreenOpened"), "ScreenOpened 1.05 Bag/First Visit/Never Paid")
	end)
	t.test("where a visit ended: loading, a window, a fight, or right after a loss", function()
		local h, a = fixture()
		h.tracker.joined(a)
		h.time = 20
		h.tracker.left(a, nil)
		expect.equal(h.take(""), "VisitEnded 0.33 Loading Screen/Unknown Visit Under 1 min/No Fight Just Ended")
		h.tracker.left(a, nil)
		expect.equal(h.take(""), "")
		local save = Progress.template()
		save.lastSeen = 5
		h.join(save)
		h.tracker.screen(a, "Battle")
		h.mode[a] = "Raids"
		h.run(240)
		h.tracker.fought(a, false)
		h.run(5)
		h.tracker.left(a, save)
		expect.equal(h.take("VisitEnded"), "VisitEnded 4.12 Raids/Later Visit 3 to 5 min/Just Lost")
		h.join(save)
		h.tracker.screen(a, "Battle")
		h.mode[a] = nil
		h.tracker.fought(a, true)
		h.run(61)
		h.rejoin[a] = true
		h.tracker.left(a, save)
		expect.equal(h.take("VisitEnded"), "VisitEnded 1.05 Between Fights/Later Visit 1 to 3 min/Idle Rejoin")
	end)
	t.test("admin mode's save sends nothing while it's on", function()
		local h, a = fixture()
		h.join(Progress.template())
		h.take("")
		h.saves[a] = nil
		h.tracker.screen(a, "Shop Passes")
		h.tracker.bought(a, "VIP", true)
		h.run(70)
		expect.equal(h.take(""), "")
	end)
	t.test("gems add up by place, and what nobody named is Other", function()
		local h = fixture()
		local save = Progress.template()
		h.join(save)
		h.take("")
		for _ = 1, 3 do
			save.gems += 100
			GemFlow.note(save, "Gems", 100, "Infinite")
		end
		save.gems -= 250
		GemFlow.note(save, "Gems", -250, "Recruit Gold")
		save.gems += 7
		save.infinityGems += 40
		GemFlow.note(save, "Infinity Gems", 40, "Purchase")
		h.run(60)
		expect.equal(
			h.take(""),
			"Gems Infinite 300 300,Gems Recruit Gold -250 50,Gems Other 7 57,Infinity Gems Purchase 40 40"
		)
		h.run(60)
		expect.equal(h.take(""), "")
		expect.equal(AnalyticsConfig.flow("Recruit Gold"), "Recruit")
		expect.equal(AnalyticsConfig.flow("Infinite"), "Battles")
		expect.equal(AnalyticsConfig.flow("Somewhere new"), "Other")
	end)
	t.test("the kinds of gem changes fit the Economy page's twenty", function()
		local kinds, count = { Recruit = true, Other = true }, 2
		for _, kind in AnalyticsConfig.FLOWS do
			if not kinds[kind] then
				kinds[kind] = true
				count += 1
			end
		end
		expect.equal(count <= 20, true)
	end)
	t.test("a real wave, recruit and ascension name all their gems", function()
		local save = Progress.template()
		save.starterGiven = true
		GemFlow.watch(save)
		for wave = 1, 10 do
			Progress.clearWave(save, wave)
		end
		save.gems += 1000000
		GemFlow.note(save, "Gems", 1000000, "Admin")
		local Summoning = require(Server.Summon.Summoning)
		local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
		for name in SummonConfig.BANNERS do
			if name ~= SummonConfig.INFINITY_BANNER then
				expect.truthy(Summoning.summon(save, 10, Random.new(1), name))
			end
		end
		local places = {}
		for _, flow in GemFlow.take(save) do
			places[flow.place] = flow.amount
		end
		expect.equal(places.Other, nil)
		expect.equal((places.Infinite or 0) > 0, true)
		expect.equal((places["Wave Milestones"] or 0) > 0, true)
	end)
	t.test("bands: a visit's length and a team against its fight", function()
		expect.equal(AnalyticsConfig.length(0), "Under 1 min")
		expect.equal(AnalyticsConfig.length(60), "1 to 3 min")
		expect.equal(AnalyticsConfig.length(1e6), "Over 120 min")
		expect.equal(AnalyticsConfig.match(40, 100), "Under 50 percent")
		expect.equal(AnalyticsConfig.match(100, 100), "80 to 120 percent")
		expect.equal(AnalyticsConfig.match(900, 100), "Over 200 percent")
		expect.equal(AnalyticsConfig.match(5, 0), "80 to 120 percent")
	end)
	t.test("the first screen's pictures are told once each, and only as a share", function()
		local h, a = fixture()
		h.join(Progress.template())
		h.time += 3
		for _, wrong in { "1", 2, -1, 0 / 0, math.huge, {} } do
			h.tracker.ready(a, wrong)
		end
		expect.equal(h.take("FirstScreen"), "")
		h.tracker.ready(a, 0.5)
		h.tracker.ready(a, 1)
		expect.equal(h.take("FirstScreen"), "FirstScreenReady 50 First Visit/Over Half")
		h.time += 4
		h.tracker.whole(a, true)
		h.tracker.whole(a, false)
		expect.equal(h.take("FirstScreen"), "FirstScreenWhole 9 First Visit/All Pictures In")
		expect.equal(AnalyticsConfig.picturesIn(1), "All Pictures In")
		expect.equal(AnalyticsConfig.picturesIn(0.99), "Over Three Quarters")
	end)
	t.test("no name has a comma, a quote or more than 50 letters", function()
		local function check(name)
			expect.equal(string.find(name, "[,'\"]"), nil)
			expect.equal(#name <= 50, true)
		end
		for _, name in AnalyticsConfig.FIRST_STEPS do
			check(name)
		end
		for _, name in AnalyticsConfig.WINDOWS do
			check(name)
		end
		for step = 1, Milestones.storySteps() do
			check(Milestones.storyName(step))
		end
	end)
end
