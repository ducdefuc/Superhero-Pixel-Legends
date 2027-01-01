--!strict
-- One shared server simulation, with the players' Infinite runs parked in BattleService.
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Features.Battle.DuelConfig)
local BattleConfig = require(RS.Features.Battle.BattleConfig)
local Types = require(RS.Features.Battle.BattleTypes)
local Sim = require(script.Parent.BattleSim)
local Session = {}
type Adapter = {
	find: (number) -> Player?,
	available: (Player) -> string?,
	team: (Player) -> ({ Types.TeamMember }, Types.BattlePet?),
	send: (Player, string, any) -> (),
	now: () -> number,
	guid: () -> string,
	-- Seconds a duel stands still at most, after its intro, for both players' pictures to load (none if nil).
	hold: number?,
}
type Match = {
	id: string,
	a: Player,
	b: Player,
	untilTime: number,
	battle: Sim.Battle?,
	owed: number,
	remaining: number?,
	secondFirst: boolean,
	-- The players whose device has the duel's pictures.
	loaded: { [Player]: boolean },
}
local dt = 1 / BattleConfig.TICK_RATE

local function score(battle: Sim.Battle)
	local hp, max, alive = 0, 0, 0
	for i = 1, #battle.team do
		local hero = battle.fighters[i]
		hp += math.max(0, hero.hp)
		max += hero.maxHp
		if hero.alive then
			alive += 1
		end
	end
	return { hp = hp, total = max, alive = alive, count = #battle.team }
end
-- Shared guard on invitation, while waiting and at acceptance. A defeat
-- or revive prompt is a transition even though no separate stage exists.
function Session.infinite(run: any): boolean
	return run ~= nil
		and not (run.story or run.raid or run.rush or run.world or run.guild or run.origin or run.battle.lab)
		and not (run.secret or run.offer)
		and (run.battle.phase == "Fighting" or run.battle.phase == "WaveBreak")
end
function Session.new(api: Adapter)
	local matches: { [Player]: Match } = {}
	local results: { [Player]: { id: string, untilTime: number } } = {}
	local invites: { [Player]: number } = {}
	local function busy(p: Player): boolean
		return matches[p] ~= nil or results[p] ~= nil
	end
	local function active(p: Player): boolean
		local m = matches[p]
		return (m ~= nil and m.battle ~= nil) or results[p] ~= nil
	end
	-- In the duel itself, not on its result.
	local function fighting(p: Player): boolean
		local m = matches[p]
		return m ~= nil and m.battle ~= nil
	end
	local function close(m: Match, message: string)
		matches[m.a], matches[m.b] = nil, nil
		for _, p in { m.a, m.b } do
			api.send(p, "Close", { id = m.id, message = message })
		end
	end
	local function release(p: Player)
		local r = results[p]
		if r then
			results[p] = nil
			api.send(p, "Close", { id = r.id })
		end
	end
	local function finish(m: Match, winner: Player?, reason: string)
		local battle = assert(m.battle, "No duel in progress")
		local a, b = score(battle), score(assert(battle.rival, "Missing opponent"))
		matches[m.a], matches[m.b] = nil, nil
		for _, p in { m.a, m.b } do
			results[p] = { id = m.id, untilTime = api.now() + Config.ResultSeconds }
			api.send(p, "Result", {
				id = m.id,
				outcome = if not winner then "DRAW" elseif winner == p then "VICTORY" else "DEFEAT",
				reason = reason,
				seconds = math.ceil(battle.elapsed - 1e-6),
				mine = if p == m.a then a else b,
				theirs = if p == m.a then b else a,
			})
		end
	end
	local function request(p: Player, target: unknown)
		if type(target) ~= "number" or target % 1 ~= 0 or math.abs(target) > 2 ^ 53 or target == p.UserId then
			return
		end
		if api.now() < (invites[p] or 0) then
			api.send(p, "Notice", "WAIT BEFORE CHALLENGING AGAIN")
			return
		end
		local other = api.find(target)
		if not other then
			api.send(p, "Notice", "PLAYER LEFT")
			return
		end
		if busy(p) or busy(other) then
			api.send(p, "Notice", "ALREADY IN A CHALLENGE")
			return
		end
		local problem = api.available(p) or api.available(other)
		if problem then
			api.send(p, "Notice", problem)
			return
		end
		invites[p] = api.now() + Config.RequestGap
		local m: Match = {
			id = api.guid(),
			a = p,
			b = other,
			untilTime = api.now() + Config.InviteSeconds,
			owed = 0,
			secondFirst = Random.new():NextInteger(1, 2) == 2,
			loaded = {},
		}
		matches[p], matches[other] = m, m
		for _, who in { p, other } do
			local partner = if p == who then other else p
			api.send(who, "Invite", {
				id = m.id,
				sent = who == p,
				display = partner.DisplayName,
				name = partner.Name,
				expires = m.untilTime,
			})
		end
	end
	local function pending(m: Match): boolean
		if api.now() >= m.untilTime then
			close(m, "CHALLENGE EXPIRED")
			return false
		end
		local problem = api.available(m.a) or api.available(m.b)
		if problem then
			close(m, problem)
			return false
		end
		return true
	end
	local function accept(m: Match)
		if not pending(m) then
			return
		end
		local a, petA = api.team(m.a)
		local b, petB = api.team(m.b)
		if #a == 0 or #b == 0 then
			close(m, "BOTH PLAYERS NEED A TEAM")
			return
		end
		local battle, roster = Sim.duel(a, b, petA, petB, Random.new())
		m.battle = battle
		m.untilTime = api.now() + Config.IntroSeconds
		for _, p in { m.a, m.b } do
			api.send(p, "Start", {
				id = m.id,
				first = p == m.a,
				split = #a,
				roster = roster,
				starts = m.untilTime,
				name = if p == m.a then m.b.Name else m.a.Name,
			})
		end
	end
	local function handle(p: Player, action: unknown, id: unknown)
		if action == "Request" then
			request(p, id)
			return
		end
		local result = results[p]
		if action == "Return" and result and result.id == id then
			release(p)
			return
		end
		local m = matches[p]
		if not m or id ~= m.id then
			return
		end
		if m.battle then
			if action == "Forfeit" then
				finish(m, if p == m.a then m.b else m.a, "FORFEIT")
			elseif action == "Loaded" then
				m.loaded[p] = true
			end
		elseif action == "Cancel" then
			close(m, if p == m.b then "CHALLENGE DECLINED" else "CHALLENGE CANCELLED")
		elseif action == "Accept" and p == m.b then
			local ok, err = pcall(accept, m)
			if not ok then
				warn(err)
				close(m, "COULD NOT START DUEL")
			end
		end
	end
	local function advance(m: Match, delta: number)
		local battle = m.battle
		if not battle then
			pending(m)
			return
		end
		local now = api.now()
		local waiting = not (m.loaded[m.a] and m.loaded[m.b]) and now < m.untilTime + (api.hold or 0)
		if now < m.untilTime or waiting then
			return
		end
		m.owed = math.min(m.owed + delta, dt * 8)
		while m.owed >= dt do
			m.owed -= dt
			local events, a, b = Sim.duelStep(battle, dt, m.secondFirst)
			m.secondFirst = not m.secondFirst
			local left = score(battle)
			local right = score(assert(battle.rival, "Missing opponent"))
			local remaining = math.max(0, math.ceil(Config.RoundSeconds - battle.elapsed - 1e-6))
			if #events > 0 or remaining ~= m.remaining then
				m.remaining = remaining
				local packet = { id = m.id, events = events, left = left, right = right, remaining = remaining }
				api.send(m.a, "Step", packet)
				api.send(m.b, "Step", packet)
			end
			if not a or not b then
				finish(m, if a == b then nil elseif a then m.a else m.b, "KNOCKOUT")
				break
			elseif remaining == 0 then
				local diff = left.hp * right.total - right.hp * left.total
				finish(m, if diff == 0 then nil elseif diff > 0 then m.a else m.b, "TIME • TEAM HP")
				break
			end
		end
	end
	local function step(delta: number)
		for p, m in matches do
			if m.a == p then
				local ok, err = pcall(advance, m, delta)
				if not ok then
					warn(err)
					close(m, "DUEL INTERRUPTED")
				end
			end
		end
		for p, r in results do
			if api.now() >= r.untilTime then
				release(p)
			end
		end
	end
	local function remove(p: Player)
		local m = matches[p]
		if m then
			if m.battle then
				finish(m, if p == m.a then m.b else m.a, "PLAYER LEFT")
			else
				close(m, "PLAYER LEFT")
			end
		end
		invites[p], results[p] = nil, nil
	end
	return { active = active, busy = busy, fighting = fighting, step = step, handle = handle, remove = remove }
end
return Session
