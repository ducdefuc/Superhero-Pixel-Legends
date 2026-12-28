-- The playtime streak (docs/PLAYTIME.md). Run on the Studio server with throwaway saves.
return function(t)
	local server = game.ServerScriptService.Server
	local Progress = require(server.PlayerData.Progress)
	local Rewards = require(server.Rewards.RewardsProgress)
	local Config = require(game.ReplicatedStorage.Features.Rewards.RewardsConfig)
	local expect = t.expect
	local DAY = Config.DAY_SECONDS
	local GOAL = Config.PLAYTIME_GOAL
	local GEMS = Config.PLAYTIME_GEMS
	-- 00:00 UTC of some day.
	local midnight = 20000 * DAY
	local function save()
		local data = Progress.template()
		Progress.normalize(data)
		return data
	end
	-- Plays `seconds` from `from` on in steps of a minute, as the server counts them.
	local function play(data, from, seconds)
		local reached = 0
		local done = 0
		for _ = 1, 3000 do
			if done >= seconds then
				break
			end
			local step = math.min(60, seconds - done)
			done += step
			if Rewards.played(data, step, from + done) then
				reached += 1
			end
		end
		return reached
	end
	t.test("the owner's numbers: 8 hours, 7 days, 150,000 up to 1,000,000 gems", function()
		expect.equal(GOAL, 8 * 3600)
		expect.equal(#GEMS, 7)
		expect.equal(GEMS[1], 150000)
		expect.equal(GEMS[7], 1000000)
		for day = 2, #GEMS do
			expect.truthy(GEMS[day] > GEMS[day - 1])
		end
	end)
	t.test("7 filled days pay every step, then a new round starts at day 1", function()
		local data = save()
		for day = 1, 9 do
			local start = midnight + (day - 1) * DAY
			local step = (day - 1) % 7 + 1
			expect.equal(Rewards.view(data, start).playStreak, step)
			expect.equal(play(data, start, GOAL), 1)
			-- Still that day's step for the rest of the day.
			expect.equal(Rewards.view(data, start + GOAL).playStreak, step)
			expect.equal(Rewards.claimPlaytime(data).gems, GEMS[step])
		end
	end)
	t.test("a missed day drops the streak back one day, never under day 1", function()
		-- Days 1 to 5 filled: the next one is day 6.
		local function upToSix()
			local data = save()
			for day = 0, 4 do
				play(data, midnight + day * DAY, GOAL)
			end
			return data, midnight + 5 * DAY
		end
		local function streakAt(data, now)
			return Rewards.view(data, now).playStreak
		end
		local data, sixth = upToSix()
		expect.equal(streakAt(data, sixth), 6)
		-- Away for one, two and many days.
		expect.equal(streakAt(data, sixth + DAY), 5)
		expect.equal(streakAt(data, sixth + 2 * DAY), 4)
		expect.equal(streakAt(data, sixth + 30 * DAY), 1)
		-- Looking changes nothing.
		expect.equal(streakAt(data, sixth), 6)
		-- There, but not for long enough: the same.
		play(data, sixth, GOAL - 60)
		expect.equal(streakAt(data, sixth + DAY), 5)
		play(data, sixth + DAY, GOAL - 60)
		expect.equal(streakAt(data, sixth + 2 * DAY), 4)
		-- The day it dropped back to pays its own gems, and leads on.
		data.rewards.playGems = 0
		expect.equal(play(data, sixth + 2 * DAY, GOAL), 1)
		expect.equal(data.rewards.playGems, GEMS[4])
		expect.equal(streakAt(data, sixth + 3 * DAY), 5)
	end)
	t.test("a missed day after day 7 starts the new round at day 1", function()
		local data = save()
		for day = 0, 6 do
			play(data, midnight + day * DAY, GOAL)
		end
		expect.equal(Rewards.view(data, midnight + 7 * DAY).playStreak, 1)
		expect.equal(Rewards.view(data, midnight + 8 * DAY).playStreak, 1)
	end)
	t.test("8 hours in a day pay once, on a claim", function()
		local data = save()
		local gems = data.gems
		expect.equal(play(data, midnight, GOAL - 1), 0)
		expect.falsy(Rewards.claimPlaytime(data))
		expect.equal(data.gems, gems)
		expect.equal(play(data, midnight + GOAL - 1, 1), 1)
		expect.equal(data.gems, gems)
		local view = Rewards.view(data, midnight + GOAL)
		expect.truthy(view.playReached)
		expect.equal(view.playGems, GEMS[1])
		expect.equal(Rewards.claimPlaytime(data).gems, GEMS[1])
		expect.equal(data.gems - gems, GEMS[1])
		-- Playing on that day doesn't pay again.
		expect.equal(play(data, midnight + GOAL, 10 * 3600), 0)
		expect.falsy(Rewards.claimPlaytime(data))
		expect.equal(data.gems - gems, GEMS[1])
	end)
	t.test("the time adds up over several visits in a day", function()
		local data = save()
		expect.equal(play(data, midnight, 3 * 3600), 0)
		expect.equal(play(data, midnight + 10 * 3600, 3 * 3600), 0)
		expect.equal(Rewards.view(data, midnight + 14 * 3600).playSeconds, 6 * 3600)
		expect.equal(play(data, midnight + 20 * 3600, 2 * 3600), 1)
	end)
	t.test("a bar that isn't full starts over at 00:00 UTC", function()
		local data = save()
		play(data, midnight, GOAL - 60)
		expect.equal(Rewards.view(data, midnight + DAY - 1).playSeconds, GOAL - 60)
		-- Seen on the new day before any time is counted, and after.
		expect.equal(Rewards.view(data, midnight + DAY).playSeconds, 0)
		expect.equal(play(data, midnight + DAY + 3600, 600), 0)
		expect.equal(Rewards.view(data, midnight + DAY + 4200).playSeconds, 600)
		expect.equal(data.rewards.playGems, 0)
	end)
	t.test("one count across midnight is split between the days", function()
		local data = save()
		play(data, midnight, GOAL - 30)
		-- 40 seconds before midnight and 20 after, in one count: yesterday's goal is reached.
		expect.truthy(Rewards.played(data, 60, midnight + DAY + 20))
		local view = Rewards.view(data, midnight + DAY + 20)
		expect.equal(view.playSeconds, 20)
		expect.falsy(view.playReached)
		expect.equal(view.playGems, GEMS[1])
		expect.equal(view.playStreak, 2)
	end)
	t.test("a reward that wasn't claimed waits, and the next day pays too", function()
		local data = save()
		local gems = data.gems
		expect.equal(play(data, midnight, GOAL), 1)
		expect.equal(play(data, midnight + DAY, GOAL), 1)
		expect.equal(Rewards.claimPlaytime(data).gems, GEMS[1] + GEMS[2])
		expect.equal(data.gems - gems, GEMS[1] + GEMS[2])
		expect.falsy(Rewards.claimPlaytime(data))
	end)
	t.test("the 2x pass doubles what a claim pays, once", function()
		local Passes = require(game.ReplicatedStorage.Features.Shop.Passes)
		local Shop = require(game.ReplicatedStorage.Features.Shop.ShopConfig)
		local pass = Shop.PASSES.DoublePlaytime
		expect.equal(pass.price, 499)
		expect.truthy(table.find(Shop.PASS_ORDER, "DoublePlaytime"))
		expect.equal(Shop.PLAYTIME_TIMES, 2)
		for _, how in { "Bought", "Gift" } do
			local data = save()
			data.passes.DoublePlaytime = how
			local gems = data.gems
			for day = 1, 7 do
				play(data, midnight + (day - 1) * DAY, GOAL)
				expect.equal(Rewards.claimPlaytime(data).gems, GEMS[day] * 2)
				expect.falsy(Rewards.claimPlaytime(data))
			end
			expect.equal(data.gems - gems, 7200000)
		end
		-- Bought while gems wait: those are doubled too. The save keeps the plain number.
		local data = save()
		play(data, midnight, GOAL)
		expect.equal(data.rewards.playGems, GEMS[1])
		data.passes.DoublePlaytime = "Bought"
		expect.equal(data.rewards.playGems, GEMS[1])
		expect.equal(Rewards.claimPlaytime(data).gems, 2 * GEMS[1])
		expect.equal(data.rewards.playGems, 0)
		-- The other gem boosts leave the streak alone, and this one leaves fights alone.
		local other = save()
		other.passes.DoubleGems = "Bought"
		other.passes.VIP = "Bought"
		other.passUpgrades.DoubleGems = 10
		play(other, midnight, GOAL)
		expect.equal(Rewards.claimPlaytime(other).gems, GEMS[1])
		local fighter = save()
		local before = Passes.gems(fighter, 1000)
		fighter.passes.DoublePlaytime = "Bought"
		expect.equal(Passes.gems(fighter, 1000), before)
	end)
	t.test("days away don't count", function()
		local data = save()
		play(data, midnight, GOAL - 60)
		expect.falsy(Rewards.played(data, 60, midnight + 3 * DAY + 10))
		expect.equal(Rewards.view(data, midnight + 3 * DAY + 10).playSeconds, 10)
		expect.equal(data.rewards.playGems, 0)
	end)
	t.test("saves from before it, and broken ones, start an empty bar", function()
		for _, old in { false, "x", -5, 0 / 0, {}, 0.5 } do
			local data = save()
			for _, key in { "playDay", "playSeconds", "playReached", "playStreak", "playGems" } do
				data.rewards[key] = if old == false then nil else old
			end
			Progress.normalize(data)
			expect.equal(data.rewards.playSeconds, 0)
			expect.equal(data.rewards.playGems, 0)
			expect.equal(data.rewards.playStreak, 1)
			expect.falsy(Rewards.claimPlaytime(data))
			expect.equal(play(data, midnight, GOAL), 1)
		end
	end)
	t.test("a good save keeps its bar and streak through normalize", function()
		local data = save()
		play(data, midnight, GOAL)
		play(data, midnight + DAY, 3600)
		Progress.normalize(data)
		local view = Rewards.view(data, midnight + DAY + 3600)
		expect.equal(view.playSeconds, 3600)
		expect.equal(view.playStreak, 2)
		expect.equal(view.playGems, GEMS[1])
		-- A streak past the last day (a broken save, or fewer days one day) is held to it.
		data.rewards.playStreak = 99
		Progress.normalize(data)
		expect.equal(data.rewards.playStreak, #GEMS)
	end)
end
