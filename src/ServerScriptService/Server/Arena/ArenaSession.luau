--!strict
-- The arena's fights (docs/ARENA.md): one player's team against a stored one, played out by BattleSim.duel with
-- origins and the week's rule on and more health for everyone. The player's own run is parked meanwhile, as in a
-- challenge (BattleService).
-- Messages have the shapes of a challenge's (DuelSession), since the same stage shows them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local ArenaWeeks = require(ReplicatedStorage.Features.Arena.ArenaWeeks)
local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleSim = require(script.Parent.Parent.Battle.BattleSim)

export type Setup = {
	mine: ArenaTeams.Team,
	theirs: ArenaTeams.Team,
	week: ArenaWeeks.Rule?,
	auto: boolean,
	-- How many times as fast as real time it goes (BattleConfig.SPEEDS).
	speed: number,
	-- Sent along with Start and Result, for the screen.
	about: { [string]: any },
}

type Adapter = {
	send: (Player, string, any) -> (),
	now: () -> number,
	guid: () -> string,
	-- The player picked this speed: the one they get (3x needs its pass), which is kept for next time.
	pickSpeed: (Player, number) -> number,
	-- The fight ended: what it changed goes along with the Result. `left` if the player is leaving the game.
	finished: (Player, boolean, boolean) -> { [string]: any }?,
	-- It broke and nobody won.
	broken: (Player) -> (),
	-- Seconds a fight stands still at most, after its intro, for its pictures to load (none if nil).
	hold: number?,
}

type Fight = {
	id: string,
	battle: BattleSim.Battle,
	about: { [string]: any },
	starts: number,
	-- The player's device has its pictures.
	loaded: boolean,
	speed: number,
	owed: number,
	remaining: number?,
	secondFirst: boolean,
	-- Own heroes whose ultimate was tapped while they couldn't act (stunned, sealed): it's asked for once they can.
	wanted: { [number]: boolean },
	-- Taps in the current second.
	taps: { since: number, count: number },
}

local TICK = 1 / BattleConfig.TICK_RATE
-- A server that falls behind catches up at most this many ticks at once.
local TICKS_AT_ONCE = 8

local ArenaSession = {}

local function score(battle: BattleSim.Battle)
	local hp, total, alive = 0, 0, 0
	for index = 1, #battle.team do
		local hero = battle.fighters[index]
		hp += math.max(0, hero.hp)
		total += hero.maxHp
		alive += if hero.alive then 1 else 0
	end
	return { hp = hp, total = total, alive = alive, count = #battle.team }
end

function ArenaSession.new(api: Adapter)
	local fights: { [Player]: Fight } = {}
	-- Results still on screen.
	local results: { [Player]: { id: string, untilTime: number } } = {}

	-- In a fight or on its result: the player's own run waits.
	local function active(player: Player): boolean
		return fights[player] ~= nil or results[player] ~= nil
	end

	local function fighting(player: Player): boolean
		return fights[player] ~= nil
	end

	local function release(player: Player)
		local result = results[player]
		if result then
			results[player] = nil
			api.send(player, "Close", { id = result.id })
		end
	end

	local function finish(player: Player, fight: Fight, won: boolean, reason: string, left: boolean?)
		fights[player] = nil
		local changed = api.finished(player, won, left == true)
		if left then
			return
		end
		results[player] = { id = fight.id, untilTime = api.now() + ArenaConfig.RESULT_SECONDS }
		api.send(player, "Result", {
			id = fight.id,
			outcome = if won then "VICTORY" else "DEFEAT",
			reason = reason,
			seconds = math.ceil(fight.battle.elapsed - 1e-6),
			mine = score(fight.battle),
			theirs = score(assert(fight.battle.rival, "Missing opponent")),
			about = fight.about,
			changed = changed,
		})
	end

	-- Starts a fight. The caller has taken the ticket; an error here means there's no fight.
	local function start(player: Player, setup: Setup)
		assert(not active(player), "Already fighting")
		local mine, theirs = ArenaTeams.members(setup.mine), ArenaTeams.members(setup.theirs)
		assert(#mine > 0 and #theirs > 0, "Both sides need a team")
		local battle, roster = BattleSim.duel(mine, theirs, setup.mine.pet, setup.theirs.pet, Random.new(), {
			origins = true,
			week = setup.week,
			manual = not setup.auto,
			health = ArenaConfig.HEALTH,
		})
		local fight: Fight = {
			id = api.guid(),
			battle = battle,
			about = setup.about,
			starts = api.now() + ArenaConfig.INTRO_SECONDS,
			loaded = false,
			speed = setup.speed,
			owed = 0,
			secondFirst = Random.new():NextInteger(1, 2) == 2,
			wanted = {},
			taps = { since = 0, count = 0 },
		}
		fights[player] = fight
		api.send(player, "Start", {
			id = fight.id,
			first = true,
			split = #mine,
			roster = roster,
			starts = fight.starts,
			auto = setup.auto,
			speed = setup.speed,
			about = setup.about,
		})
	end

	-- Whether the fighter is one of the player's own heroes, with its ultimate charged.
	local function charged(battle: BattleSim.Battle, fighterId: number): boolean
		for index = 1, #battle.team do
			local hero = battle.fighters[index]
			if hero.id == fighterId then
				return hero.alive and hero.energy >= BattleConfig.ENERGY_MAX
			end
		end
		return false
	end

	-- Asks for the tapped ultimates that couldn't go off yet. One whose hero fell or lost its energy is dropped.
	local function askAgain(fight: Fight)
		for fighterId in fight.wanted do
			if not charged(fight.battle, fighterId) or BattleSim.requestUltimate(fight.battle, fighterId) then
				fight.wanted[fighterId] = nil
			end
		end
	end

	local function mayTap(fight: Fight): boolean
		local now = api.now()
		if now - fight.taps.since >= 1 then
			fight.taps = { since = now, count = 0 }
		end
		fight.taps.count += 1
		return fight.taps.count <= ArenaConfig.TAPS_PER_SECOND
	end

	-- What a client asks during a fight or on its result. Returns whether it was one of these.
	local function handle(player: Player, action: unknown, value: unknown): boolean
		if action == "Return" then
			release(player)
			return true
		elseif action == "Loaded" then
			local fight = fights[player]
			if fight and fight.id == value then
				fight.loaded = true
			end
			return true
		elseif action ~= "Forfeit" and action ~= "Auto" and action ~= "Speed" and action ~= "Ultimate" then
			return false
		end
		local fight = fights[player]
		if fight == nil or not mayTap(fight) then
			return true
		end
		local battle = fight.battle
		if action == "Forfeit" then
			finish(player, fight, false, "FORFEIT")
		elseif action == "Auto" then
			if typeof(value) == "boolean" then
				battle.auto = value
				table.clear(fight.wanted)
			end
		elseif action == "Speed" then
			if typeof(value) == "number" and table.find(BattleConfig.SPEEDS, value) then
				fight.speed = api.pickSpeed(player, value)
				api.send(player, "Speed", { id = fight.id, speed = fight.speed, locked = fight.speed ~= value })
			end
		elseif typeof(value) == "number" and charged(battle, value) then
			fight.wanted[value] = true
			askAgain(fight)
		end
		return true
	end

	local function advance(player: Player, fight: Fight, delta: number)
		local now = api.now()
		if now < fight.starts or (not fight.loaded and now < fight.starts + (api.hold or 0)) then
			return
		end
		local battle = fight.battle
		fight.owed = math.min(fight.owed + delta * fight.speed, TICK * TICKS_AT_ONCE)
		while fight.owed >= TICK do
			fight.owed -= TICK
			askAgain(fight)
			local events, mine, theirs = BattleSim.duelStep(battle, TICK, fight.secondFirst)
			fight.secondFirst = not fight.secondFirst
			local left, right = score(battle), score(assert(battle.rival, "Missing opponent"))
			local remaining = math.max(0, math.ceil(ArenaConfig.FIGHT_SECONDS - battle.elapsed - 1e-6))
			if #events > 0 or remaining ~= fight.remaining then
				fight.remaining = remaining
				api.send(player, "Step", {
					id = fight.id,
					events = events,
					left = left,
					right = right,
					remaining = remaining,
				})
			end
			-- Out of time, the team with the larger share of its HP left wins. A tie goes to the defender.
			if not mine or not theirs then
				finish(player, fight, mine, "KNOCKOUT")
				return
			elseif remaining == 0 then
				finish(player, fight, left.hp * right.total > right.hp * left.total, "TIME • TEAM HP")
				return
			end
		end
	end

	local function step(delta: number)
		for player, fight in fights do
			local ok, err = pcall(advance, player, fight, delta)
			if not ok then
				warn(`[Arena] A fight broke: {err}`)
				fights[player] = nil
				results[player] = nil
				api.broken(player)
				api.send(player, "Close", { id = fight.id, message = "FIGHT INTERRUPTED: YOUR TICKET IS BACK" })
			end
		end
		for player, result in results do
			if api.now() >= result.untilTime then
				release(player)
			end
		end
	end

	-- The player leaves the game: a fight going on is lost.
	local function remove(player: Player)
		local fight = fights[player]
		if fight then
			finish(player, fight, false, "LEFT", true)
		end
		results[player] = nil
	end

	return {
		active = active,
		fighting = fighting,
		start = start,
		handle = handle,
		step = step,
		remove = remove,
	}
end

export type Session = typeof(ArenaSession.new((nil :: any) :: Adapter))

return ArenaSession
