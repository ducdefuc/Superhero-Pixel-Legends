--!strict
-- Both acts have ten chapters since their chapter 9 was split (docs/PLAN.md, "Ten chapters an act"): the last
-- two chapters as they are now, and what happens to the wins and materials of saves from before. Run in
-- Studio's UnitTest runner or on a playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local RewardsProgress = require(server.Rewards.RewardsProgress)
	local StoryDefinitions = require(F.Story.StoryDefinitions)
	local StoryRules = require(F.Story.StoryRules)

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	-- A save from numbering `layout` with these stars in chapter 9 of `act` on Normal, loaded now.
	local function loaded(layout: number, act: number, stars: { number }, materials: { [string]: number }?): any
		local save: any = Progress.template()
		save.storyLayout = layout
		for stage, count in stars do
			save.story.Normal[`{act}-9-{stage}`] = count
		end
		save.materials = materials or {}
		Progress.normalize(save)
		return save
	end
	-- Chapters 9 and 10 hold exactly these stars, and no stage past them holds any.
	local function check(what: string, save: any, act: number, nine: { number }, ten: { number })
		for chapter, want in { [9] = nine, [10] = ten } do
			for stage = 1, 7 do
				local key = `{act}-{chapter}-{stage}`
				same(`{what}, {key}`, save.story.Normal[key] or 0, want[stage] or 0)
			end
		end
	end

	t.test("both acts have ten chapters, each in one place", function()
		same("problems", table.concat(StoryRules.problems(), "; "), "")
		local want = {
			{ "Goons Elite Goons Boss", "Goons Elite Goons Elite Goons Boss" },
			{ "Goons Elite Goons Elite Goons Boss", "Goons Goons Goons Boss" },
		}
		for act, kindsOf in want do
			local chapters = StoryDefinitions.ACTS[act].chapters
			same(`act {act}'s chapters`, #chapters, 10)
			local stages = 0
			for _, chapter in chapters do
				stages += #chapter.stages
				for _, stage in chapter.stages do
					same(`{chapter.name}'s map`, StoryDefinitions.background(chapter, stage), chapter.background)
				end
			end
			same(`act {act}'s stages`, stages, 46)
			for index, kinds in kindsOf do
				local got = {}
				for _, stage in chapters[8 + index].stages do
					table.insert(got, stage.kind)
				end
				same(`{act}-{8 + index}'s kinds`, table.concat(got, " "), kinds)
			end
		end
	end)

	t.test("every villain is where their story is", function()
		for key, enemy in
			{
				["1-9-2"] = "MisterPositive",
				["1-9-4"] = "Symbiote",
				["1-10-2"] = "Gecko",
				["1-10-4"] = "Hob",
				["1-10-6"] = "GreenImpBoss",
				["2-9-2"] = "RadioactiveGuy",
				["2-9-4"] = "EzzkilSten",
				["2-9-6"] = "AldichKian",
				["2-10-4"] = "Canto",
			}
		do
			local _, _, stage = StoryDefinitions.find(key)
			local last = assert(stage, key).rounds[3]
			same(`{key}'s villain {enemy}`, table.find(last, enemy) ~= nil, true)
		end
	end)

	t.test("a finished act stays finished, each win with its own enemy", function()
		local one = loaded(1, 1, { 3, 2, 3, 3, 1, 2, 3 })
		check("act 1", one, 1, { 3, 2, 3, 3 }, { 1, 1, 2, 2, 3, 3 })
		local two = loaded(1, 2, { 3, 2, 1, 3, 2, 1 })
		check("act 2", two, 2, { 3, 2, 1, 1, 3, 3 }, { 2, 2, 1, 1 })
		for act, save in { one, two } do
			same(`{act}-9 won`, StoryRules.chapterCleared(save.story, "Normal", act, 9), true)
			same(`{act}-10 won`, StoryRules.chapterCleared(save.story, "Normal", act, 10), true)
		end
	end)

	t.test("a save from before the six stages goes through both moves", function()
		check("act 2", loaded(0, 2, { 3, 3, 1, 3, 3, 2, 1 }), 2, { 3, 3, 2, 2, 3, 3 }, { 3, 3, 1, 1 })
		check("without the last boss", loaded(0, 2, { 3, 3, 3, 3, 3, 2 }), 2, { 3, 3, 2, 2, 3, 3 }, { 3, 3 })
		check("act 1", loaded(0, 1, { 3, 3, 3, 3, 3, 3, 1 }), 1, { 3, 3, 3, 3 }, { 3, 3, 3, 3, 1, 1 })
	end)

	t.test("a finished act keeps what it opened, on every difficulty", function()
		local difficulties = { "Normal", "Hard", "Nightmare" }
		for layout = 0, 1 do
			for won = 1, 3 do
				-- Act 1 as saves had it: seven stages in chapter 9 and none after it.
				local save: any = Progress.template()
				save.storyLayout = layout
				for step = 1, won do
					for number, chapter in StoryDefinitions.ACTS[1].chapters do
						for stage = 1, if number == 9 then 7 elseif number == 10 then 0 else #chapter.stages do
							save.story[difficulties[step]][`1-{number}-{stage}`] = 3
						end
					end
				end
				Progress.normalize(save)
				Progress.normalize(save)
				for step, difficulty in difficulties do
					local what = `layout {layout}, {won} won, {difficulty}`
					same(`{what}, cleared`, StoryRules.difficultyCleared(save.story, difficulty, 1), step <= won)
					same(
						`{what}, stars`,
						StoryRules.actStars(save.story, difficulty, 1),
						if step <= won then 138 else 0
					)
					same(`{what}, open`, StoryRules.unlocked(save.story, difficulty, "1-1-1"), step <= won + 1)
					same(
						`{what}, chapters for the achievements`,
						RewardsProgress.measure(save, `chapters{difficulty}`),
						if step <= won then 10 else 0
					)
				end
				same(`layout {layout}, {won} won, act 2`, StoryRules.actOpen(save.story, 2), won == 3)
			end
		end
	end)

	t.test("a save from a newer numbering is left alone", function()
		local save: any = Progress.template()
		save.storyLayout = 3
		save.story.Normal["1-9-4"] = 2
		Progress.normalize(save)
		same("its numbering", save.storyLayout, 3)
		same("its stars", save.story.Normal["1-9-4"], 2)
	end)

	t.test("a save that's part of the way keeps its place", function()
		check("nothing won", loaded(1, 1, {}), 1, {}, {})
		check("act 1, in Chinatown", loaded(1, 1, { 3, 2 }), 1, { 3, 2 }, {})
		check("act 1, at Oscorp", loaded(1, 1, { 3, 3, 3, 3, 2 }), 1, { 3, 3, 3, 3 }, { 2, 2 })
		check("act 2, before the elite", loaded(1, 2, { 3, 2 }), 2, { 3, 2 }, {})
		check("act 2, past the lab", loaded(1, 2, { 3, 2, 1, 3 }), 2, { 3, 2, 1, 1, 3, 3 }, {})
	end)

	t.test("the new materials start with what the old chapter gave", function()
		local save = loaded(1, 1, {}, { OscorpIsotope = 120, RingFragment = 45 })
		same("isotope", save.materials.OscorpIsotope, 120)
		same("mask shards", save.materials.MaskShard, 120)
		same("ring fragments", save.materials.RingFragment, 45)
		same("embers", save.materials.ExtremisEmber, 45)
		same("none of nothing", loaded(1, 1, {}).materials.MaskShard, nil)
	end)

	t.test("a save is only moved once", function()
		local save = loaded(1, 2, { 3, 2, 1, 3, 2, 1 }, { RingFragment = 45 })
		save.materials.ExtremisEmber = 5
		save.story.Normal["2-9-4"] = 3
		Progress.normalize(save)
		check("loaded again", save, 2, { 3, 2, 1, 3, 3, 3 }, { 2, 2, 1, 1 })
		same("embers after spending some", save.materials.ExtremisEmber, 5)
		local fresh: any = Progress.template()
		Progress.normalize(fresh)
		fresh.story.Normal["1-9-3"] = 2
		Progress.normalize(fresh)
		check("a new player's wins", fresh, 1, { 0, 0, 2 }, {})
	end)
end
