-- Run in Studio's UnitTest runner. The events go to a list here, never to Roblox (docs/ANALYTICS.md).
return function(t)
	local ModeHabits = require(game.ServerScriptService.Server.Analytics.ModeHabits)
	local expect = t.expect

	local function fixture()
		local a = { name = "A", UserId = 7 }
		local h = { time = 0, day = 100, saves = {}, mode = {}, off = {}, rejoin = {}, sent = {} }
		h.tracker = ModeHabits.new({
			now = function()
				return h.time
			end,
			day = function()
				return h.day
			end,
			save = function(p)
				return h.saves[p]
			end,
			mode = function(p)
				return h.mode[p]
			end,
			handsOn = function(p)
				return not h.off[p]
			end,
			rejoining = function(p)
				return h.rejoin[p] == true
			end,
		}, {
			funnel = function(_, funnel, session, step, name, fields)
				table.insert(h.sent, `{funnel} {session} {step} {name} {table.concat(fields, "/")}`)
			end,
			event = function(_, name, value, fields)
				table.insert(h.sent, `{name} {value} {table.concat(fields, "/")}`)
			end,
		})
		function h.run(seconds, mode)
			h.mode[a] = mode
			for _ = 1, seconds do
				h.time += 1
				h.tracker.step(1)
			end
		end
		function h.fight(mode, seconds, won)
			h.tracker.began(a, mode)
			h.run(seconds, mode)
			if won ~= nil then
				h.tracker.ended(a, mode, won)
				h.mode[a] = nil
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
			h.saves[a] = save
			h.tracker.loaded(a, save)
		end
		return h, a
	end
	local function newPlayer()
		return { funnels = { first = 0, infinite = 0, story = 0 } }
	end

	t.test("a mode is tried, played again, and on more days; each step is sent once", function()
		local h, a = fixture()
		h.join({})
		h.fight("Raids", 5, true)
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Raids 1 Tried Raids/Older Player")
		h.fight("Raids", 5, true)
		h.fight("Raids", 5, true)
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Raids 2 Played Again Raids/Older Player")
		h.day = 101
		h.fight("Raids", 5, true)
		h.fight("Raids", 5, false)
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Raids 3 Played on 2 Days Raids/Older Player")
		h.day = 109
		h.fight("Raids", 5, true)
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Raids 4 Played on 3 Days Raids/Older Player")
		for day = 110, 113 do
			h.day = day
			h.fight("Raids", 5, true)
		end
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Raids 5 Played on 7 Days Raids/Older Player")
		h.day = 120
		h.fight("Raids", 5, true)
		expect.equal(h.take("ModeHabit"), "")
		expect.equal(h.saves[a].modePlays.Raids.plays, 2)
	end)
	t.test("an AUTO that goes on without the player isn't a play", function()
		local h, a = fixture()
		h.off[a] = true
		h.join({})
		h.fight("Raids", 5, true)
		h.run(3600, "Infinite")
		expect.equal(h.take("ModeHabit"), "")
		expect.equal(h.saves[a].modePlays, nil)
	end)
	t.test("Infinite counts by the minutes at the screen", function()
		local h = fixture()
		h.join({})
		h.run(179, "Infinite")
		expect.equal(h.take("ModeHabit"), "")
		h.run(1, "Infinite")
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Infinite 1 Tried Infinite/Older Player")
		h.run(180, "Infinite")
		expect.equal(h.take("ModeHabit"), "ModeHabit 7-Infinite 2 Played Again Infinite/Older Player")
	end)
	t.test("a new player's first modes, and that they came back", function()
		local h, a = fixture()
		local save = newPlayer()
		h.join(save)
		h.run(2, nil)
		h.fight("Story", 5, true)
		h.fight("Story", 5, true)
		expect.equal(
			h.take("ModeStay"),
			"ModeStay 7-All New Players-Stay 1 Played on Day 1 All New Players,ModeStay 7-Story-Stay 1 Played on Day 1 Story"
		)
		h.tracker.left(a)
		-- The same day again: nothing new.
		h.join(save)
		h.run(2, nil)
		expect.equal(h.take("ModeStay"), "")
		h.tracker.left(a)
		-- An idle rejoin into the next day isn't the player coming back, until they touch something.
		h.day = 101
		h.off[a] = true
		h.join(save)
		h.run(10, nil)
		expect.equal(h.take("ModeStay"), "")
		h.off[a] = nil
		h.run(2, nil)
		expect.equal(
			h.take("ModeStay"),
			"ModeStay 7-All New Players-Stay 2 Came Back All New Players,ModeStay 7-Story-Stay 2 Came Back Story"
		)
		-- A mode first played on a later day isn't one of the first day's.
		h.fight("Arena", 5, true)
		expect.equal(h.take("ModeStay"), "")
		h.tracker.left(a)
		h.day = 107
		h.join(save)
		h.run(2, nil)
		expect.equal(
			h.take("ModeStay"),
			"ModeStay 7-All New Players-Stay 3 Back After a Week All New Players,"
				.. "ModeStay 7-Story-Stay 3 Back After a Week Story"
		)
	end)
	t.test("an older player isn't in ModeStay", function()
		local h = fixture()
		h.join({})
		h.fight("Story", 5, true)
		h.day = 110
		h.run(2, nil)
		expect.equal(h.take("ModeStay"), "")
	end)
	t.test("a sitting ends with the next mode, and says how its last fight went", function()
		local h = fixture()
		h.join({})
		h.fight("Story", 30, true)
		h.fight("Story", 30, false)
		h.fight("Raids", 60, true)
		expect.equal(h.take("ModeSitting"), "ModeSitting 1 Story/2 to 3 Fights/Lost")
		h.fight("Boss Rush", 12, false)
		expect.equal(h.take("NextMode"), "NextMode 1 Raids/Boss Rush/Won")
	end)
	t.test("Infinite between two fights is passed through; a minute of it is the next mode", function()
		local h = fixture()
		h.join({})
		h.fight("Story", 30, true)
		h.run(20, "Infinite")
		h.fight("Story", 10, true)
		expect.equal(h.take("NextMode"), "")
		h.run(59, "Infinite")
		expect.equal(h.take("NextMode"), "")
		h.run(1, "Infinite")
		expect.equal(h.take("NextMode"), "NextMode 1 Story/Infinite/Won")
		h.run(60, "Infinite")
		h.fight("Arena", 5, true)
		expect.equal(h.take("ModeSitting"), "ModeSitting 2 Infinite/Waves/No Result")
	end)
	t.test("a fight left in the middle is quit, and leaving the game ends the sitting", function()
		local h, a = fixture()
		h.join({})
		h.fight("World Boss", 30, nil)
		h.tracker.left(a)
		expect.equal(
			table.concat({ h.sent[#h.sent - 1], h.sent[#h.sent] }, ","),
			"ModeSitting 0.5 World Boss/1 Fight/Quit,NextMode 0.5 World Boss/Left the Game/Quit"
		)
		h.sent = {}
		h.join(h.saves[a])
		h.fight("World Boss", 30, false)
		h.rejoin[a] = true
		h.tracker.left(a)
		expect.equal(h.take("NextMode"), "NextMode 0.5 World Boss/Idle Rejoin/Finished")
		h.tracker.left(a)
		expect.equal(#h.sent, 0)
	end)
	t.test("admin mode's save sends nothing, and quick switching is cut off", function()
		local h, a = fixture()
		h.join({})
		h.saves[a] = nil
		h.fight("Story", 5, true)
		h.run(200, "Infinite")
		expect.equal(#h.sent, 0)
		h.saves[a] = {}
		for _ = 1, 50 do
			h.tracker.began(a, "Story")
			h.tracker.began(a, "Raids")
		end
		local sittings = 0
		for _, text in h.sent do
			sittings += if string.sub(text, 1, 11) == "ModeSitting" then 1 else 0
		end
		expect.equal(sittings, 6)
	end)
end
