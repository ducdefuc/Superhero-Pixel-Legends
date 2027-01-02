-- The community window and its code (docs/COMMUNITY.md). Run on the Studio server with throwaway saves.
return function(t)
	local server = game.ServerScriptService.Server
	local Progress = require(server.PlayerData.Progress)
	local Codes = require(server.Rewards.RewardCodes)
	local Rewards = require(server.Rewards.RewardsProgress)
	local expect = t.expect
	local now = os.time()
	local function save(film)
		local data = Progress.template()
		Progress.normalize(data)
		data.doom.introSeen = film
		return data
	end
	local function listed(data)
		for _, entry in Rewards.view(data, now).codes do
			if Codes[entry.code].community then
				return true
			end
		end
		return false
	end
	t.test("the window is for players who saw the film, once", function()
		local data = save(false)
		expect.falsy(Rewards.view(data, now).communityInvite)
		Rewards.communityShown(data)
		expect.falsy(data.rewards.communityShown)
		data.doom.introSeen = true
		expect.truthy(Rewards.view(data, now).communityInvite)
		Rewards.communityShown(data)
		expect.falsy(Rewards.view(data, now).communityInvite)
		Progress.normalize(data)
		expect.falsy(Rewards.view(data, now).communityInvite)
	end)
	t.test("saves from before it, and broken ones, still get it", function()
		for _, old in { false, 5, "x", {} } do
			local data = save(true)
			data.rewards.communityShown = if old == false then nil else old
			Progress.normalize(data)
			expect.equal(data.rewards.communityShown, false)
			expect.truthy(Rewards.view(data, now).communityInvite)
		end
	end)
	t.test("a code waits until every one the player's level allows is used", function()
		local data = save(true)
		local function waiting()
			return Rewards.view(data, now).codesWaiting
		end
		data.level = 1
		expect.equal(waiting(), true)
		expect.truthy(Rewards.redeem(data, "WELCOME", now))
		expect.equal(waiting(), false)
		data.level = 39
		expect.equal(waiting(), false)
		data.level = 40
		for _, entry in Rewards.view(data, now).codes do
			if not entry.used then
				expect.equal(waiting(), true)
				expect.truthy(Rewards.redeem(data, entry.code, now))
			end
		end
		-- NEWDISCORD isn't used, but only our community server tells it.
		expect.equal(waiting(), false)
	end)
	t.test("NEWDISCORD pays 150,000 gems once and is never listed", function()
		local data = save(true)
		local view = Rewards.view(data, now)
		expect.equal(view.communityGems, 150000)
		expect.equal(#view.codes, 5)
		expect.falsy(listed(data))
		local gems = data.gems
		local reward = Rewards.redeem(data, " newdiscord ", now)
		expect.truthy(reward)
		expect.equal(data.gems - gems, 150000)
		local again, why = Rewards.redeem(data, "NEWDISCORD", now)
		expect.falsy(again)
		expect.equal(why, "YOU ALREADY USED THAT CODE")
		expect.equal(data.gems - gems, 150000)
		expect.falsy(listed(data))
		expect.equal(Rewards.view(data, now).communityGems, nil)
	end)
end
