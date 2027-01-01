-- Studio UnitTest cases using the production session manager and battle engine.
return function(t)
	local F = game.ReplicatedStorage.Features
	local server = game.ServerScriptService.Server.Battle
	local Sim = require(server.BattleSim)
	local Session = require(server.DuelSession)
	local Config = require(F.Battle.DuelConfig)
	local expect = t.expect
	local function pair(hold)
		local function player(id)
			return {
				UserId = id,
				Name = "Player" .. id,
				DisplayName = "Name" .. id,
				run = { battle = {
					phase = "Fighting",
				} },
			}
		end
		local a, b, c = player(1), player(2), player(3)
		local h = { time = 1, index = 0 }
		local session = Session.new({
			hold = hold,
			find = function(id)
				return ({ a, b, c })[id]
			end,
			now = function()
				return h.time
			end,
			guid = function()
				h.index += 1
				return tostring(h.index)
			end,
			available = function(p)
				return if Session.infinite(p.run) then nil else "INFINITE ONLY"
			end,
			send = function(p, k, v)
				p[k] = v
			end,
			team = function(p)
				return {
					{
						slot = 1,
						id = "ShieldHero",
						level = if p == a then 100 else 1,
						grade = if p == a then 5 else 0,
					},
				},
					nil
			end,
		})
		h.s = session
		function h.request()
			session.handle(a, "Request", b.UserId)
		end
		function h.accept()
			session.handle(b, "Accept", b.Invite.id)
		end
		function h.begin()
			h.request()
			h.accept()
		end
		return h, a, b, c
	end
	t.test("only Infinite battles, including a parked wave break, can duel", function()
		local run = { battle = { phase = "Fighting" } }
		expect.truthy(Session.infinite(run))
		for _, kind in { "story", "raid", "origin", "rush", "world" } do
			run[kind] = {}
			expect.falsy(Session.infinite(run))
			run[kind] = nil
		end
		run.battle.lab = {}
		expect.falsy(Session.infinite(run))
		run.battle.lab = nil
		for _, phase in { "ReviveOffer", "Defeated", "StageOver" } do
			run.battle.phase = phase
			expect.falsy(Session.infinite(run))
		end
		run.battle.phase = "WaveBreak"
		expect.truthy(Session.infinite(run))
		expect.falsy(Session.infinite(nil))
	end)
	t.test("both players must be eligible at request and acceptance", function()
		for i = 1, 2 do
			local h, a, b = pair()
			local p = if i == 1 then a else b
			p.run.story = {}
			h.request()
			expect.falsy(b.Invite)
			p.run.story = nil
			h.request()
			expect.truthy(b.Invite)
			p.run.world = {}
			h.accept()
			expect.falsy(h.s.busy(a))
			expect.falsy(a.Start)
		end
	end)
	t.test("sender, third player and stale accept cannot start a fight", function()
		local h, a, b, c = pair()
		h.request()
		h.s.handle(a, "Accept", a.Invite.id)
		h.s.handle(c, "Accept", b.Invite.id)
		h.s.handle(b, "Accept", "old")
		h.s.handle(c, "Request", 1)
		expect.falsy(a.Start)
		expect.truthy(c.Notice)
		expect.falsy(h.s.active(a))
		h.accept()
		expect.truthy(h.s.active(a) and h.s.active(b))
		expect.truthy(a.Start.first and not b.Start.first)
	end)
	t.test("decline, sender cancellation, expiry and leaving close both prompts", function()
		for _, reason in { "decline", "cancel", "timeout", "leave" } do
			local h, a, b = pair()
			h.request()
			if reason == "timeout" then
				h.time += Config.InviteSeconds
				h.s.step(0.1)
			elseif reason == "leave" then
				h.s.remove(b)
			else
				h.s.handle(if reason == "decline" then b else a, "Cancel", b.Invite.id)
			end
			expect.truthy(a.Close and b.Close)
			expect.falsy(h.s.busy(a) or h.s.busy(b))
			h.accept()
			expect.falsy(a.Start)
		end
	end)
	t.test("a challenger cannot immediately re-invite or accept a superseded request", function()
		local h, a, b = pair()
		h.request()
		local old = a.Invite.id
		h.s.handle(b, "Cancel", old)
		h.request()
		expect.truthy(a.Notice)
		h.time += Config.RequestGap
		h.request()
		h.s.handle(b, "Accept", old)
		expect.falsy(h.s.active(a))
		h.accept()
		expect.truthy(h.s.active(a))
	end)
	t.test("knockout gives complementary results and each player resumes separately", function()
		local h, a, b = pair()
		expect.falsy(h.s.fighting(a))
		h.begin()
		expect.truthy(h.s.fighting(a) and h.s.fighting(b))
		h.time += Config.IntroSeconds
		for _ = 1, 250 do
			h.s.step(0.1)
			if a.Result then
				break
			end
		end
		expect.equal(a.Result.outcome, "VICTORY")
		expect.equal(b.Result.outcome, "DEFEAT")
		expect.equal(a.Result.theirs.hp, 0)
		expect.equal(b.Result.theirs.hp, a.Result.mine.hp)
		expect.truthy(h.s.active(a) and h.s.active(b))
		expect.falsy(h.s.fighting(a) or h.s.fighting(b))
		h.s.handle(a, "Return", a.Start.id)
		expect.falsy(h.s.busy(a))
		expect.truthy(h.s.active(b))
		h.time += Config.ResultSeconds
		h.s.step(0.1)
		expect.falsy(h.s.busy(b))
	end)
	t.test("a duel waits for both players' pictures, but not forever", function()
		local h, a, b = pair(4)
		h.begin()
		local id = a.Start.id
		h.time += Config.IntroSeconds + 1
		h.s.handle(a, "Loaded", id)
		h.s.handle(b, "Loaded", "old")
		h.s.step(1)
		expect.falsy(a.Step)
		h.s.handle(b, "Loaded", id)
		h.s.step(1)
		expect.truthy(a.Step and b.Step)
		h, a = pair(4)
		h.begin()
		h.time += Config.IntroSeconds + 3.9
		h.s.step(1)
		expect.falsy(a.Step)
		h.time += 0.2
		h.s.step(1)
		expect.truthy(a.Step)
	end)
	t.test("disconnects and confirmed forfeits award the opponent the win", function()
		for _, leave in { true, false } do
			local h, a, b = pair()
			h.begin()
			h.s.handle(a, "Cancel", a.Start.id)
			expect.truthy(h.s.active(a))
			if leave then
				h.s.remove(a)
			else
				h.s.handle(a, "Forfeit", a.Start.id)
			end
			expect.equal(b.Result.outcome, "VICTORY")
			expect.equal(a.Result.outcome, "DEFEAT")
			if leave then
				expect.falsy(h.s.busy(a))
			end
		end
	end)
	t.test("all hero kits fight from either side with no wave or revive purchase events", function()
		local heroes = {}
		for id in require(F.Heroes.HeroDefinitions) do
			table.insert(heroes, id)
		end
		table.sort(heroes)
		local function lineup(k)
			local team = {}
			for i = 1, 4 do
				table.insert(team, { id = heroes[(k + i - 1) % #heroes + 1], slot = i, grade = 5, level = 100 })
			end
			return team
		end
		local rng = Random.new(1742)
		local casts = { 0, 0 }
		for n = 0, #heroes - 1, 4 do
			local battle, roster = Sim.duel(
				lineup(n),
				lineup(n + 13),
				{ petId = "PizzaDog", quality = 0.7, stars = 3 },
				{ petId = "AntTony", quality = 0.9, stars = 2 },
				rng
			)
			expect.equal(#roster, 8)
			for i, f in roster do
				expect.equal(f.id, i)
			end
			for tick = 1, 1200 do
				local events, a, b = Sim.duelStep(battle, 0.1, tick % 2 == 0)
				for _, e in events do
					expect.falsy(e.kind == "WaveCleared" or e.kind == "ReviveOffer" or e.kind == "StageOver")
					if e.kind == "Ultimate" then
						casts[if e.id <= 4 then 1 else 2] += 1
					end
				end
				if not a or not b or battle.elapsed >= Config.RoundSeconds then
					break
				end
			end
			expect.equal(battle.fighters[1].side, "Hero")
			expect.equal(battle.fighters[5].side, "Enemy")
		end
		expect.truthy(casts[1] > 0 and casts[2] > 0)
	end)
end
