--!strict
-- Which game modes players play, sent to Roblox's own analytics (Creator Hub > the game > Analytics).
-- BattleService says when a fight starts and ends and what each player is playing. Three things go out:
--   The funnel "GameModes" (the Funnel page), one session per fight a player went into: 1 "Started",
--   2 "Finished", 3 "Won" (a Boss Rush CASH OUT is only "Finished"). Infinite isn't in it: every
--   player lands there by themselves, and it never ends.
--   The custom event "ModeMinutes" (the Explore page): the minutes played in each mode, Infinite too.
--   Its sum is the time played, its unique users are how many players played the mode. Its field 2 is whether the
--   player was at the screen (Hands On) or had left it running.
--   The custom event "RushEnded": how many of Celestial Rush's ten a run beat, and how it ended.
--   The custom event "FightWait": the seconds a fight stood still at its start for its pictures, if the player could
--   notice, and whether they all came.
-- The first two have the mode as custom field 1: break them down by it to compare the modes. The funnel has two more:
-- 2 is the fight (an act, chapter and difficulty, or a boss and difficulty) and 3 how strong the team was against
-- the power the fight is made for (AnalyticsConfig.POWERS), where it has one.
-- Roblox only takes events from published servers (in Studio they go nowhere), and drops what goes
-- over 120 + 20 per player a minute. So the minutes go out in batches, and fights over
-- FIGHTS_A_MINUTE aren't sent (a tampered client can ask for stages without end).

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)

local FUNNEL = "GameModes"
local MINUTES_EVENT = "ModeMinutes"
local RUSH_EVENT = "RushEnded"
local WAIT_EVENT = "FightWait"
local MODE_FIELD = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local FIGHT_FIELD = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local POWER_FIELD = Enum.AnalyticsCustomFieldKeys.CustomField03.Name
-- ModeMinutes' second field.
local HANDS_FIELD = FIGHT_FIELD
-- Seconds between two looks at what everyone is playing, and between two batches of minutes.
local LOOK_EVERY = 1
local SEND_EVERY = 60
-- The most fights sent for one player in a minute; the rest of that minute's are left out.
local FIGHTS_A_MINUTE = 10
-- A wait for a fight's pictures shorter than this isn't sent: every fight has the one of a message there and back.
local WAIT_FROM = 1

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
	-- A fight of theirs started (not admin mode's).
	began: ((Player, Mode) -> ())?,
	-- A fight of theirs ended, admin mode's too (then `mode` is nil).
	ended: ((Player, won: boolean, mode: Mode?) -> ())?,
	-- Whether they have touched anything lately.
	handsOn: ((Player) -> boolean)?,
}
-- What a fight was, for the funnel.
type Fight = { session: string, mode: Mode, name: string?, power: string? }

-- Where the events go: Roblox, or a test's own list.
type Sink = {
	step: (Player, string, number, string, Mode, fight: string?, power: string?) -> (),
	minutes: (Player, Mode, number, hands: string) -> (),
	rush: (Player, beaten: number, ending: string) -> (),
	wait: (Player, Mode, seconds: number, ending: string) -> (),
}

local ModeAnalytics = {}

-- An event that can't be sent must never stop the battles, which run in the same step.
local function try(send: () -> ())
	local ok, err = pcall(send)
	if not ok then
		warn(`[ModeAnalytics] Event not sent: {err}`)
	end
end

local printing = RunService:IsStudio() and AnalyticsConfig.STUDIO_PRINT

local ROBLOX: Sink = {
	step = function(player, session, step, name, mode, fight, power)
		if printing then
			print(`[Analytics] {player.Name} {FUNNEL} {step} {name} [{mode} | {fight or "-"} | {power or "-"}]`)
		end
		local fields: { [string]: any } = { [MODE_FIELD] = mode }
		if fight then
			fields[FIGHT_FIELD] = fight
		end
		if power then
			fields[POWER_FIELD] = power
		end
		try(function()
			AnalyticsService:LogFunnelStepEvent(player, FUNNEL, session, step, name, fields)
		end)
	end,
	minutes = function(player, mode, minutes, hands)
		if printing then
			print(`[Analytics] {player.Name} {MINUTES_EVENT} {minutes} [{mode} | {hands}]`)
		end
		local fields: { [string]: any } = { [MODE_FIELD] = mode, [HANDS_FIELD] = hands }
		try(function()
			AnalyticsService:LogCustomEvent(player, MINUTES_EVENT, minutes, fields)
		end)
	end,
	rush = function(player, beaten, ending)
		local text = `{beaten} Beaten`
		if printing then
			print(`[Analytics] {player.Name} {RUSH_EVENT} {beaten} [{text} | {ending}]`)
		end
		local fields: { [string]: any } = { [MODE_FIELD] = text, [FIGHT_FIELD] = ending }
		try(function()
			AnalyticsService:LogCustomEvent(player, RUSH_EVENT, beaten, fields)
		end)
	end,
	wait = function(player, mode, seconds, ending)
		if printing then
			print(`[Analytics] {player.Name} {WAIT_EVENT} {seconds} [{mode} | {ending}]`)
		end
		local fields: { [string]: any } = { [MODE_FIELD] = mode, [FIGHT_FIELD] = ending }
		try(function()
			AnalyticsService:LogCustomEvent(player, WAIT_EVENT, seconds, fields)
		end)
	end,
}

function ModeAnalytics.new(api: Adapter, target: Sink?)
	local sink = target or ROBLOX
	-- The fight each player is in, until it ends or another starts.
	local fights: { [Player]: Fight } = {}
	-- Its mode, for a fight that isn't sent (FIGHTS_A_MINUTE) too.
	local fighting: { [Player]: Mode } = {}
	local sent: { [Player]: { since: number, count: number } } = {}
	-- Seconds played in each mode since the last batch, with the player at the screen and without.
	local played: { [Player]: { [string]: { [Mode]: number } } } = {}
	local sinceLook, sinceSend = 0, 0
	local tracker = {}

	local function sendMinutes(player: Player)
		local hands = played[player]
		played[player] = nil
		for hand, modes in hands or {} do
			for mode, seconds in modes do
				sink.minutes(player, mode, math.round(seconds / 60 * 100) / 100, hand)
			end
		end
	end

	-- The player went into a fight (any mode but Infinite). One they left unfinished stays "Started". `name` and
	-- `power` say which fight it was and how strong their team was for it, where the mode has more than one.
	function tracker.started(player: Player, mode: Mode, name: string?, power: string?)
		fights[player], fighting[player] = nil, nil
		if not api.own(player) then
			return
		end
		fighting[player] = mode
		if api.began then
			api.began(player, mode)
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
		local fight = { session = api.guid(), mode = mode, name = name, power = power }
		fights[player] = fight
		sink.step(player, fight.session, 1, "Started", mode, name, power)
	end

	-- Their fight ran to its end. A win only sends "Won": Roblox counts the steps before it as done.
	function tracker.ended(player: Player, won: boolean)
		local mode = fighting[player]
		fighting[player] = nil
		if api.ended then
			api.ended(player, won, mode)
		end
		local fight = fights[player]
		if fight == nil then
			return
		end
		fights[player] = nil
		sink.step(
			player,
			fight.session,
			if won then 3 else 2,
			if won then "Won" else "Finished",
			fight.mode,
			fight.name,
			fight.power
		)
	end

	-- A Celestial Rush run is over: how many of its bosses fell, and how it ended (Cleared, Banked or Defeated).
	function tracker.rushed(player: Player, beaten: number, ending: string)
		if api.own(player) then
			sink.rush(player, beaten, ending)
		end
	end

	-- A fight stood still for `seconds` while its pictures loaded, and then had them all or not. Only a wait the
	-- player could notice is sent.
	function tracker.waited(player: Player, mode: Mode, seconds: number, whole: boolean)
		if seconds >= WAIT_FROM and api.own(player) then
			sink.wait(
				player,
				mode,
				math.round(seconds * 10) / 10,
				if whole then "All Pictures In" else "Started Without"
			)
		end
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
				local hand = if api.handsOn and not api.handsOn(player)
					then AnalyticsConfig.HANDS_OFF
					else AnalyticsConfig.HANDS_ON
				local hands = played[player] or {}
				local modes = hands[hand] or {}
				modes[mode] = (modes[mode] or 0) + seconds
				hands[hand] = modes
				played[player] = hands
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
		fights[player], fighting[player], sent[player] = nil, nil, nil
	end

	return tracker
end

return ModeAnalytics
