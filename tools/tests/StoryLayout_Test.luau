--!strict
-- Act 2's chapter 9 went from seven stages to six (docs/PLAN.md, "Story mode: Act 2"): the chapter as it
-- is now, and what happens to the wins of a save from before. Run in Studio's UnitTest runner or on a
-- playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local StoryDefinitions = require(F.Story.StoryDefinitions)
	local StoryRules = require(F.Story.StoryRules)

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	-- A save from before with these stars in the chapter on Normal, loaded now.
	local function loaded(stars: { number }): any
		local save: any = Progress.template()
		for stage, count in stars do
			save.story.Normal[`2-9-{stage}`] = count
		end
		Progress.normalize(save)
		return save
	end
	local function check(what: string, save: any, want: { number })
		for stage = 1, 7 do
			same(`{what}, stage {stage}`, save.story.Normal[`2-9-{stage}`] or 0, want[stage] or 0)
		end
	end

	t.test("chapter 9 has its elites in the lab and the last boss sixth", function()
		same("problems", table.concat(StoryRules.problems(), "; "), "")
		local _, chapter = StoryDefinitions.find("2-9-1")
		local kinds = {}
		for _, stage in assert(chapter).stages do
			table.insert(kinds, stage.kind)
		end
		same("kinds", table.concat(kinds, " "), "Goons Elite Elite Boss Goons Boss")
		local _, _, elite = StoryDefinitions.find("2-9-3")
		same("the third stage's elite", assert(elite).rounds[3][3], "EzzkilSten")
		same("his map", StoryDefinitions.background(chapter :: any, elite), "ExtremisLab")
		local _, _, last = StoryDefinitions.find("2-9-6")
		same("the last boss", assert(last).rounds[3][1], "Canto")
		same("a seventh stage", StoryDefinitions.find("2-9-7"), nil)
	end)

	t.test("a won chapter stays won, each win with its own enemy", function()
		check("all seven", loaded({ 3, 3, 1, 3, 3, 2, 1 }), { 3, 3, 2, 3, 3, 1 })
	end)

	t.test("beating the old elite doesn't count as beating the last boss", function()
		local save = loaded({ 3, 3, 3, 3, 3, 2 })
		check("six won", save, { 3, 3, 2, 3, 3 })
		same("cleared", StoryRules.chapterCleared(save.story, "Normal", 2, 9), false)
	end)

	t.test("a save that's part of the way keeps its wins", function()
		check("three won", loaded({ 3, 2, 1 }), { 3, 2, 1 })
		check("none won", loaded({}), {})
	end)

	t.test("a save is only moved once", function()
		local save = loaded({ 3, 3, 1, 3, 3, 2, 1 })
		Progress.normalize(save)
		check("loaded again", save, { 3, 3, 2, 3, 3, 1 })
		local fresh: any = Progress.template()
		Progress.normalize(fresh)
		fresh.story.Normal["2-9-6"] = 3
		Progress.normalize(fresh)
		same("a new win over the last boss", fresh.story.Normal["2-9-6"], 3)
	end)
end
