--!strict
-- Which game modes players play, sent to Roblox's own analytics (Creator Hub > the game > Analytics).
-- BattleService says when a fight starts and ends and what each player is playing. Two things go out:
--   The funnel "GameModes" (the Funnel page), one session per fight a player went into: 1 "Started",
--   2 "Finished", 3 "Won" (a Boss Rush CASH OUT is only "Finished"). Infinite isn't in it: every
--   player lands there by themselves, and it never ends.
--   The custom event "ModeMinutes" (the Explore page): the minutes played in each mode, Infinite too.
--   Its sum is the time played, its unique users are how many players played the mode.
-- Both have the mode as custom field 1: break them down by it to compare the modes.
-- Roblox only takes events from published servers (in Studio they go nowhere), and drops what goes
-- over 120 + 20 per player a minute. So the minutes go out in batches, and fights over
-- FIGHTS_A_MINUTE aren't sent (a tampered client can ask for stages without end).

local AnalyticsService = game:GetService("AnalyticsService")

local FUNNEL = "GameModes"
local MINUTES_EVENT = "ModeMinutes"
local MODE_FIELD = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
-- Seconds between two looks at what everyone is playing, and between two batches of minutes.
local LOOK_EVERY = 1
local SEND_EVERY = 60
-- The most fights sent for one player in a minute; the rest of that minute's are left out.
local FIGHTS_A_MINUTE = 10

export type Mode =
	"Infinite"
	| "Story"
	| "Raids"
	| "Boss Rush"
	| "Origin Boss"
	| "World Boss"
	| "Guild Boss"
	| "Secret Boss"
	| "Duel"
	| "Arena"

type Adapter = {
	now: () -> number,
	guid: () -> string,
	players: () -> { Player },
	-- The mode a player is fighting in at this moment; nil on a result, while paused, in the TEST LAB
	-- or before their first team.
	playing: (Player) -> Mode?,
	-- Whether a player is on their own save: admin mode's throwaway one doesn't count.
	own: (Player) -> boolean,
	-- Every look: `seconds` more in `mode`, admin mode's too (ROUTINES counts the ones in Infinite).
	played: ((Player, mode: Mode, seconds: number) -> ())?,
}

-- Where the events go: Roblox, or a test's own list.
type Sink = {
	step: (Player, string, number, string, Mode) -> (),
	minutes: (Player, Mode, number) -> (),
}

local ModeAnalytics = {}

-- An event that can't be sent must never stop the battles, which run in the same step.
local function try(send: () -> ())
	local ok, err = pcall(send)
	if not ok then
		warn(`[ModeAnalytics] Event not sent: {err}`)
	end
end

local ROBLOX: Sink = {
	step = function(player, session, step, name, mode)
		try(function()
			AnalyticsService:LogFunnelStepEvent(player, FUNNEL, session, step, name, { [MODE_FIELD] = mode })
		end)
	end,
	minutes = function(player, mode, minutes)
		try(function()
			AnalyticsService:LogCustomEvent(player, MINUTES_EVENT, minutes, { [MODE_FIELD] = mode })
		end)
	end,
}

function ModeAnalytics.new(api: Adapter, target: Sink?)
	local sink = target or ROBLOX
	-- The fight each player is in, until it ends or another starts.
	local fights: { [Player]: { session: string, mode: Mode } } = {}
	local sent: { [Player]: { since: number, count: number } } = {}
	-- Seconds played in each mode since the last batch.
	local played: { [Player]: { [Mode]: number } } = {}
	local sinceLook, sinceSend = 0, 0
	local tracker = {}

	local function sendMinutes(player: Player)
		local modes = played[player]
		played[player] = nil
		if modes then
			for mode, seconds in modes do
				sink.minutes(player, mode, math.round(seconds / 60 * 100) / 100)
			end
		end
	end

	-- The player went into a fight (any mode but Infinite). One they left unfinished stays "Started".
	function tracker.started(player: Player, mode: Mode)
		fights[player] = nil
		if not api.own(player) then
			return
		end
		local now = api.now()
		local minute = sent[player]
		if minute == nil or now - minute.since >= 60 then
			minute = { since = now, count = 0 }
			sent[player] = minute
		end
		if minute.count >= FIGHTS_A_MINUTE then
			return
		end
		minute.count += 1
		local fight = { session = api.guid(), mode = mode }
		fights[player] = fight
		sink.step(player, fight.session, 1, "Started", mode)
	end

	-- Their fight ran to its end. A win only sends "Won": Roblox counts the steps before it as done.
	function tracker.ended(player: Player, won: boolean)
		local fight = fights[player]
		if fight == nil then
			return
		end
		fights[player] = nil
		sink.step(player, fight.session, if won then 3 else 2, if won then "Won" else "Finished", fight.mode)
	end

	function tracker.step(delta: number)
		sinceLook += delta
		if sinceLook < LOOK_EVERY then
			return
		end
		local seconds = sinceLook
		sinceLook = 0
		for _, player in api.players() do
			local mode = api.playing(player)
			if mode and api.played then
				api.played(player, mode, seconds)
			end
			if mode and api.own(player) then
				local modes = played[player] or {}
				modes[mode] = (modes[mode] or 0) + seconds
				played[player] = modes
			end
		end
		sinceSend += seconds
		if sinceSend >= SEND_EVERY then
			sinceSend = 0
			for player in played do
				sendMinutes(player)
			end
		end
	end

	-- The player is leaving the game: their last minutes go out now.
	function tracker.remove(player: Player)
		sendMinutes(player)
		fights[player], sent[player] = nil, nil
	end

	return tracker
end

return ModeAnalytics
