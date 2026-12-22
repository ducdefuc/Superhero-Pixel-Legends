-- Run as ServerStorage.UnitTest.Cases.Tutorial_Test with the Studio UnitTest runner.
-- Who gets the first-time tutorial, and that its reward is paid once.
return function(t)
	local server = game.ServerScriptService.Server
	local features = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local Summoning = require(server.Summon.Summoning)
	local Config = require(features.Tutorial.TutorialConfig)
	local expect = t.expect

	local function newPlayer()
		local data = Progress.template()
		Progress.normalize(data)
		return data
	end

	t.test("the free recruits start it and the reward is paid once", function()
		local data = newPlayer()
		expect.equal(Progress.view(data).tutorial, false)
		expect.falsy(Progress.finishTutorial(data))
		expect.equal(data.gems, 0)
		expect.truthy(Summoning.freeRecruits(data, Random.new(1), 1800000000))
		expect.equal(Progress.view(data).tutorial, true)
		expect.equal(Progress.finishTutorial(data), Config.REWARD_GEMS)
		expect.equal(data.gems, 5000)
		expect.falsy(Progress.finishTutorial(data))
		expect.equal(data.gems, 5000)
		expect.equal(Progress.view(data).tutorial, false)
	end)

	t.test("leaving halfway keeps it for the next visit", function()
		local data = newPlayer()
		Summoning.freeRecruits(data, Random.new(2), 1800000000)
		Progress.normalize(data)
		expect.equal(Progress.view(data).tutorial, true)
		Progress.finishTutorial(data)
		Progress.normalize(data)
		expect.equal(Progress.view(data).tutorial, false)
		expect.falsy(Progress.finishTutorial(data))
	end)

	t.test("saves from before it get neither the tips nor the gems", function()
		local data = newPlayer()
		data.starterGiven = true
		for _, old in { false, 5, "Other", "" } do
			data.tutorial = old
			Progress.normalize(data)
			expect.equal(data.tutorial, Config.NONE)
			expect.equal(Progress.view(data).tutorial, false)
			expect.falsy(Progress.finishTutorial(data))
		end
		expect.equal(data.gems, 0)
	end)
end
