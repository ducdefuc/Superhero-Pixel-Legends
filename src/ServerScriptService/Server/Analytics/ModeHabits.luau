--!strict
-- Which modes players like, told by what they do (docs/ANALYTICS.md, "Do they like it?"):
--   The funnel "ModeHabit", one session for a player and a mode: tried it, played it again, played it on 2, 3 and 7
--   different days. Coming back to a mode is the best sign that it's fun.
--   The funnel "ModeStay", new players only, one session for each mode of their first day (and one for everyone): came
--   back to the game on another day, and after a week.
--   "ModeSitting", each time they stop with a mode: the minutes, how many fights, and how the last one ended.
--   "NextMode", with it: what they went to instead, or that they left the game.
-- Only what a player starts themselves counts for the two funnels (handsOn): an AUTO that goes on without them doesn't.
-- Infinite runs behind everything, so there a play is PLAY_INFINITE of it with the player at the screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)

type SaveData = PlayerDataTypes.SaveData
type Fields = { string }

local LOOK_EVERY = 1
local INFINITE = "Infinite"
-- Seconds of Infinite in a row before it's what the player is doing: between two fights it's only passed through.
local BACK_FOR = 60
local PLAY_INFINITE = 3 * 60
-- The most sittings sent for one player in a minute.
local SITTINGS_A_MINUTE = 6
local WEEK = 7

local HABIT = AnalyticsConfig.HABIT
local STAY = AnalyticsConfig.STAY

type Adapter = {
	now: () -> number,
	-- The day it is, counted in UTC.
	day: () -> number,
	-- The player's own save, or nil (PlayerAnalytics' adapter).
	save: (Player) -> SaveData?,
	mode: (Player) -> string?,
	-- Whether they have touched anything lately.
	handsOn: (Player) -> boolean,
	rejoining: (Player) -> boolean,
}

type Sink = {
	funnel: (Player, funnel: string, session: string, step: number, name: string, Fields) -> (),
	event: (Player, name: string, value: number, Fields) -> (),
}

type Sitting = {
	mode: string,
	since: number,
	seen: number,
	fights: number,
	-- How the last fight ended; nil before one has.
	last: string?,
	-- A fight that hasn't ended yet.
	open: boolean,
}
type Habits = {
	sitting: Sitting?,
	-- Seconds of Infinite in a row, and those with the player at the screen since the last play of it.
	infinite: number,
	played: number,
	-- Whether ModeStay has been looked at on this visit.
	stayed: boolean,
	since: number,
	count: number,
}

local ModeHabits = {}

function ModeHabits.new(api: Adapter, sink: Sink)
	local all: { [Player]: Habits } = {}
	local sinceLook = 0
	local tracker = {}

	local function close(player: Player, habits: Habits, nextMode: string)
		local sitting = habits.sitting
		habits.sitting = nil
		if sitting == nil then
			return
		end
		local now = api.now()
		if now - habits.since >= 60 then
			habits.since, habits.count = now, 0
		end
		habits.count += 1
		if habits.count > SITTINGS_A_MINUTE then
			return
		end
		local minutes = math.round((sitting.seen - sitting.since) / 60 * 100) / 100
		local last = if sitting.open then AnalyticsConfig.QUIT else sitting.last or AnalyticsConfig.NO_FIGHT
		local fights = if sitting.mode == INFINITE
			then AnalyticsConfig.WAVES_ON
			else AnalyticsConfig.fights(sitting.fights)
		sink.event(player, "ModeSitting", minutes, { sitting.mode, fights, last })
		sink.event(player, "NextMode", minutes, { sitting.mode, nextMode, last })
	end

	local function sit(habits: Habits, mode: string, since: number): Sitting
		local sitting = { mode = mode, since = since, seen = api.now(), fights = 0, last = nil, open = false }
		habits.sitting = sitting
		return sitting
	end

	local function sendStay(player: Player, mode: string, step: number)
		sink.funnel(player, "ModeStay", `{player.UserId}-{mode}-Stay`, step, STAY[step], { mode })
	end

	-- The player chose this mode, now.
	local function play(player: Player, data: SaveData, mode: string)
		local today = api.day()
		local plays = data.modePlays or {}
		data.modePlays = plays
		local mine = plays[mode]
		if mine == nil then
			mine = { day = today, days = 1, plays = 0, sent = 0 }
			plays[mode] = mine
			if data.funnels and data.funnels.day == today then
				mine.stay = 1
				sendStay(player, mode, 1)
			end
		elseif today > mine.day then
			mine.day = today
			mine.days += 1
		end
		-- More than two never matters, and the save stays small.
		mine.plays = math.min(mine.plays + 1, 2)
		local reached = if mine.days >= 7 then 5 elseif mine.days >= 3 then 4 elseif mine.days >= 2 then 3 else mine.plays
		if reached > mine.sent then
			mine.sent = reached
			local who = if data.funnels then AnalyticsConfig.NEW_PLAYER else AnalyticsConfig.OLDER_PLAYER
			sink.funnel(player, "ModeHabit", `{player.UserId}-{mode}`, reached, HABIT[reached], { mode, who })
		end
	end

	-- A player who started since this is counted is back at the screen on a later day.
	local function stay(player: Player, data: SaveData)
		local funnels = data.funnels
		if funnels == nil or funnels.day == nil then
			return
		end
		local days = api.day() - funnels.day
		local step = if days >= WEEK then 3 elseif days >= 1 then 2 else 1
		if step > (funnels.stay or 1) then
			funnels.stay = step
			sendStay(player, AnalyticsConfig.EVERYONE, step)
		end
		for mode, mine in data.modePlays or {} do
			if mine.stay and step > mine.stay then
				mine.stay = step
				sendStay(player, mode, step)
			end
		end
	end

	-- After PlayerAnalytics' loaded, which gives a new player their `funnels`.
	function tracker.loaded(player: Player, data: SaveData)
		all[player] = { sitting = nil, infinite = 0, played = 0, stayed = false, since = api.now(), count = 0 }
		local funnels = data.funnels
		if funnels and funnels.day == nil then
			funnels.day = api.day()
			funnels.stay = 1
			sendStay(player, AnalyticsConfig.EVERYONE, 1)
		end
	end

	-- A fight in `mode` started (any but Infinite).
	function tracker.began(player: Player, mode: string)
		local habits, data = all[player], api.save(player)
		if habits == nil or data == nil then
			return
		end
		local sitting = habits.sitting
		if sitting and sitting.mode ~= mode then
			close(player, habits, mode)
			sitting = nil
		end
		local now = sitting or sit(habits, mode, api.now())
		now.fights += 1
		-- The one before was left in the middle.
		now.last = if now.open then AnalyticsConfig.QUIT else now.last
		now.open = true
		now.seen = api.now()
		habits.infinite = 0
		if api.handsOn(player) then
			play(player, data, mode)
		end
	end

	-- A fight ended, or an Infinite run was lost.
	function tracker.ended(player: Player, mode: string, won: boolean)
		local habits = all[player]
		local sitting = if habits then habits.sitting else nil
		if sitting and sitting.mode == mode then
			sitting.open = false
			sitting.last = AnalyticsConfig.result(mode, won)
			sitting.seen = api.now()
		end
	end

	function tracker.step(delta: number)
		sinceLook += delta
		if sinceLook < LOOK_EVERY then
			return
		end
		local seconds = sinceLook
		sinceLook = 0
		for player, habits in all do
			local data = api.save(player)
			if data == nil then
				continue
			end
			local handsOn = api.handsOn(player)
			if handsOn and not habits.stayed then
				habits.stayed = true
				stay(player, data)
			end
			local mode = api.mode(player)
			local sitting = habits.sitting
			if mode == INFINITE then
				habits.infinite += seconds
				if handsOn then
					habits.played += seconds
					if habits.played >= PLAY_INFINITE then
						habits.played = 0
						play(player, data, INFINITE)
					end
				end
				if habits.infinite >= BACK_FOR and (sitting == nil or sitting.mode ~= INFINITE) then
					close(player, habits, INFINITE)
					sit(habits, INFINITE, api.now() - habits.infinite)
				elseif sitting and sitting.mode == INFINITE then
					sitting.seen = api.now()
				end
			elseif mode then
				habits.infinite = 0
				if sitting and sitting.mode == mode then
					sitting.seen = api.now()
				end
			end
		end
	end

	-- The player is leaving the game.
	function tracker.left(player: Player)
		local habits = all[player]
		all[player] = nil
		if habits then
			close(player, habits, if api.rejoining(player) then AnalyticsConfig.REJOIN else AnalyticsConfig.LEFT)
		end
	end

	return tracker
end

return ModeHabits
