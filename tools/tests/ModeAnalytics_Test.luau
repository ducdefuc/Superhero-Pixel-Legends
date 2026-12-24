-- Run in Studio's UnitTest runner. The events go to a list here, never to Roblox.
return function(t)
	local ModeAnalytics = require(game.ServerScriptService.Server.Battle.ModeAnalytics)
	local expect = t.expect

	local function fixture()
		local a, b = { name = "A" }, { name = "B" }
		local h = { time = 0, mode = {}, guest = {}, steps = {}, minutes = {}, index = 0 }
		h.tracker = ModeAnalytics.new({
			now = function()
				return h.time
			end,
			guid = function()
				h.index += 1
				return tostring(h.index)
			end,
			players = function()
				return { a, b }
			end,
			playing = function(p)
				return h.mode[p]
			end,
			own = function(p)
				return not h.guest[p]
			end,
		}, {
			step = function(p, session, step, name, mode)
				table.insert(h.steps, `{p.name} {session} {step} {name} {mode}`)
			end,
			minutes = function(p, mode, minutes)
				table.insert(h.minutes, `{p.name} {mode} {minutes}`)
			end,
		})
		function h.run(seconds)
			for _ = 1, seconds * 10 do
				h.tracker.step(0.1)
			end
		end
		return h, a, b
	end

	t.test("a fight sends its start and how it ended, once, under one session", function()
		local h, a, b = fixture()
		h.tracker.started(a, "Story")
		h.tracker.started(b, "Raids")
		h.tracker.ended(a, true)
		h.tracker.ended(a, true)
		h.tracker.ended(b, false)
		expect.equal(
			table.concat(h.steps, ","),
			"A 1 1 Started Story,B 2 1 Started Raids,A 1 3 Won Story,B 2 2 Finished Raids"
		)
	end)
	t.test("a fight left for another stays started, and the next has its own session", function()
		local h, a = fixture()
		h.tracker.started(a, "Origin Boss")
		h.tracker.started(a, "Duel")
		h.tracker.ended(a, false)
		expect.equal(table.concat(h.steps, ","), "A 1 1 Started Origin Boss,A 2 1 Started Duel,A 2 2 Finished Duel")
	end)
	t.test("admin mode's save sends nothing", function()
		local h, a = fixture()
		h.guest[a] = true
		h.mode[a] = "Infinite"
		h.tracker.started(a, "Story")
		h.tracker.ended(a, true)
		h.run(130)
		h.tracker.remove(a)
		expect.equal(#h.steps + #h.minutes, 0)
	end)
	t.test("asking for fights without end is cut off, then allowed again", function()
		local h, a, b = fixture()
		for _ = 1, 500 do
			h.tracker.started(a, "Story")
			h.tracker.ended(a, true)
		end
		expect.equal(#h.steps, 20)
		h.tracker.started(b, "Story")
		expect.equal(#h.steps, 21)
		h.time = 60
		h.tracker.started(a, "Story")
		expect.equal(#h.steps, 22)
	end)
	t.test("minutes go out in batches, by mode, and nothing while no fight is on", function()
		local h, a, b = fixture()
		h.mode[a] = "Infinite"
		h.run(30)
		h.mode[a] = "World Boss"
		h.run(15)
		h.mode[a] = nil
		expect.equal(#h.minutes, 0)
		h.run(20)
		table.sort(h.minutes)
		expect.equal(#h.minutes, 2)
		expect.truthy(string.match(h.minutes[1], "^A Infinite 0%.[45]"))
		expect.truthy(string.match(h.minutes[2], "^A World Boss 0%.2"))
		h.run(130)
		expect.equal(#h.minutes, 2)
		expect.falsy(h.mode[b])
	end)
	t.test("leaving sends the last minutes at once, only once", function()
		local h, a = fixture()
		h.mode[a] = "Raids"
		h.run(12)
		h.mode[a] = nil
		h.tracker.remove(a)
		h.tracker.remove(a)
		expect.equal(#h.minutes, 1)
		h.tracker.ended(a, true)
		expect.equal(#h.steps, 0)
	end)
end
