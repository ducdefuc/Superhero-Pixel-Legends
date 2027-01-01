--!strict
-- What players do, sent to Roblox's own analytics (Creator Hub > the game > Analytics; docs/ANALYTICS.md says where each
-- one shows and how to read it). The fights are ModeAnalytics'. This sends:
--   The one-time funnel of a player's first minutes (Onboarding), and "FirstSeconds", how long each step took to reach.
--   "InfiniteClimb" and "StoryClimb": how far players who started since this was published have come.
--   "ShopVisit": the shop opened, a buy window opened, bought. "Purchase": every buy window, wherever it came from.
--   "ScreenOpened", once a visit for each window, "LoadSeconds", and "VisitEnded": where players were when they left.
--   "FirstScreenReady", the percent of the first screen's pictures that were there as the loading screen lifted, and
--   "FirstScreenWhole", the seconds from joining until they all were.
--   Economy: the gems and Infinity Gems, where they come from and where they go (GemFlow).
-- The steps come from the save and the battle on the server. From the client comes only which window is open, checked
-- against a list and limited, and nothing is ever given for it.

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local GemFlow = require(script.Parent.GemFlow)
local Milestones = require(script.Parent.Milestones)

type SaveData = PlayerDataTypes.SaveData
type Fields = { string }

-- Seconds between two looks at everyone, at the climbs, and between two batches of gems.
local LOOK_EVERY = 1
local CLIMB_EVERY = 10
local GEMS_EVERY = 60
-- The most windows a client may report in a minute, and the most shop visits and buy windows sent for one player.
local REPORTS_A_MINUTE = 90
local SHOPS_A_MINUTE = 5

local STEPS = AnalyticsConfig.FIRST_STEPS

type Adapter = {
	now: () -> number,
	guid: () -> string,
	-- The player's own save, or nil before it has loaded and while admin mode plays on a throwaway one.
	save: (Player) -> SaveData?,
	-- The mode they're fighting in now (nil between fights), and how far the first boss fight is.
	mode: (Player) -> string?,
	opening: (Player) -> ("Film" | "Fight" | "Ultimate")?,
	-- Whether the idle rejoin is taking them back into the game (AutoRejoin): they aren't leaving.
	rejoining: (Player) -> boolean,
	-- The game's version, so a funnel can be compared before and after an update.
	version: string,
}

-- Where the events go: Roblox, or a test's own list.
type Sink = {
	first: (Player, step: number, name: string, Fields) -> (),
	funnel: (Player, funnel: string, session: string, step: number, name: string, Fields) -> (),
	event: (Player, name: string, value: number, Fields) -> (),
	gems: (Player, GemFlow.Flow) -> (),
}

type Window = { since: number, count: number }
type Visit = {
	joined: number,
	-- Their first visit ever; nil until the save has loaded.
	first: boolean?,
	-- Whether they have paid Robux before.
	paid: boolean,
	screen: string?,
	opened: { [string]: boolean },
	-- What the client said about its first screen's pictures: once each.
	ready: boolean,
	whole: boolean,
	seen: Milestones.Seen,
	mode: string?,
	-- The last fight that ended, and when.
	fight: { result: string, at: number }?,
	shop: { session: string, step: number, fields: Fields }?,
	reports: Window,
	shops: Window,
	buys: Window,
}

local PlayerAnalytics = {}

-- An event that can't be sent must never stop what it was about.
local function try(send: () -> ())
	local ok, err = pcall(send)
	if not ok then
		warn(`[PlayerAnalytics] Event not sent: {err}`)
	end
end

local KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}
local function keyed(fields: Fields): { [string]: any }
	local named: { [string]: any } = {}
	for index, value in fields do
		named[KEYS[index]] = value
	end
	return named
end

local printing = RunService:IsStudio() and AnalyticsConfig.STUDIO_PRINT
local function show(player: Player, text: string, fields: Fields)
	if printing then
		print(`[Analytics] {player.Name} {text} [{table.concat(fields, " | ")}]`)
	end
end

local ROBLOX: Sink = {
	first = function(player, step, name, fields)
		show(player, `Onboarding {step} {name}`, fields)
		try(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name, keyed(fields))
		end)
	end,
	funnel = function(player, funnel, session, step, name, fields)
		show(player, `{funnel} {step} {name}`, fields)
		try(function()
			AnalyticsService:LogFunnelStepEvent(player, funnel, session, step, name, keyed(fields))
		end)
	end,
	event = function(player, name, value, fields)
		show(player, `{name} {value}`, fields)
		try(function()
			AnalyticsService:LogCustomEvent(player, name, value, keyed(fields))
		end)
	end,
	gems = function(player, flow)
		show(player, `{flow.currency} {flow.amount} now {flow.balance}`, { flow.place })
		try(function()
			AnalyticsService:LogEconomyEvent(
				player,
				if flow.amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
				flow.currency,
				math.abs(flow.amount),
				math.max(flow.balance, 0),
				AnalyticsConfig.flow(flow.place),
				flow.place
			)
		end)
	end,
}

local function round(value: number): number
	return math.round(value * 100) / 100
end

function PlayerAnalytics.new(api: Adapter, target: Sink?)
	local sink = target or ROBLOX
	local visits: { [Player]: Visit } = {}
	local sinceLook, sinceClimb, sinceGems = 0, 0, 0
	local tracker = {}

	-- Counts one more in this minute. Returns whether it's still allowed.
	local function allowed(window: Window, most: number): boolean
		local now = api.now()
		if now - window.since >= 60 then
			window.since, window.count = now, 0
		end
		window.count += 1
		return window.count <= most
	end

	local function kind(visit: Visit): string
		return if visit.first == nil then "Unknown Visit" elseif visit.first then "First Visit" else "Later Visit"
	end

	local function paid(visit: Visit): string
		return if visit.paid then "Paid Before" else "Never Paid"
	end

	-- The first minutes, one step at a time: only the furthest is sent, and Roblox counts the ones before it as done.
	local function sendFirst(player: Player, visit: Visit, data: SaveData)
		local sent = data.funnels
		if sent == nil or sent.first >= #STEPS then
			return
		end
		visit.seen.fight = api.opening(player) or visit.seen.fight
		local reached = Milestones.first(data, visit.seen)
		if reached <= sent.first then
			return
		end
		sent.first = reached
		sink.first(player, reached, STEPS[reached], { api.version })
		if visit.first then
			sink.event(player, "FirstSeconds", round(api.now() - visit.joined), { `{reached} {STEPS[reached]}` })
		end
	end

	local function sendClimbs(player: Player, visit: Visit, data: SaveData)
		local sent = data.funnels
		if sent == nil then
			return
		end
		local session = `{player.UserId}-Climb`
		local wave = Milestones.infinite(data)
		if wave > sent.infinite then
			sent.infinite = wave
			sink.funnel(player, "InfiniteClimb", session, wave, Milestones.infiniteName(wave), { api.version })
		end
		local step = Milestones.story(data, sent.story, visit.opened[AnalyticsConfig.STORY] == true)
		if step > sent.story then
			sent.story = step
			sink.funnel(player, "StoryClimb", session, step, Milestones.storyName(step), { api.version })
		end
	end

	local function sendGems(player: Player, data: SaveData)
		for _, flow in GemFlow.take(data) do
			sink.gems(player, flow)
		end
	end

	-- The player has joined; their save and their screen come later.
	function tracker.joined(player: Player)
		if visits[player] then
			return
		end
		local now = api.now()
		visits[player] = {
			joined = now,
			first = nil,
			paid = false,
			screen = nil,
			opened = {},
			ready = false,
			whole = false,
			seen = { shown = false, letsGo = false, choosing = false, fight = nil },
			mode = nil,
			fight = nil,
			shop = nil,
			reports = { since = now, count = 0 },
			shops = { since = now, count = 0 },
			buys = { since = now, count = 0 },
		}
	end

	-- Their save has loaded, and nothing has changed it yet.
	function tracker.loaded(player: Player, data: SaveData)
		local visit = visits[player]
		if visit == nil then
			return
		end
		-- lastSeen is only set from the first visit on. Saves from before it have their team already.
		visit.first = data.lastSeen == 0 and not data.starterGiven
		visit.paid = #data.receipts > 0 or next(data.passes) ~= nil
		GemFlow.watch(data)
		-- The climbs only follow players who started since they're counted: for anyone else the steps behind them would
		-- all come at once, now.
		if visit.first then
			data.funnels = { first = 0, infinite = 0, story = 0 }
			sendFirst(player, visit, data)
		end
	end

	local function toShop(player: Player, visit: Visit, screen: string)
		local before = visit.shop
		local inShop = string.sub(screen, 1, #AnalyticsConfig.SHOP) == AnalyticsConfig.SHOP
		if not inShop then
			visit.shop = nil
		elseif before == nil and allowed(visit.shops, SHOPS_A_MINUTE) then
			local shop = { session = api.guid(), step = 1, fields = { screen, paid(visit), kind(visit) } }
			visit.shop = shop
			sink.funnel(player, "ShopVisit", shop.session, 1, "Opened", shop.fields)
		end
	end

	-- The client says which window is open now (anything it sent).
	function tracker.screen(player: Player, value: unknown)
		local visit = visits[player]
		local screen = AnalyticsConfig.screen(value)
		if visit == nil or screen == nil or screen == visit.screen or not allowed(visit.reports, REPORTS_A_MINUTE) then
			return
		end
		local data = api.save(player)
		if data == nil then
			return
		end
		local before = visit.screen
		visit.screen = screen
		if before == nil then
			visit.seen.shown = true
			sink.event(player, "LoadSeconds", round(api.now() - visit.joined), { kind(visit) })
		end
		-- The welcome only goes away with LET'S GO!.
		if before == AnalyticsConfig.WINDOWS.Welcome then
			visit.seen.letsGo = true
		end
		if screen == AnalyticsConfig.MISSION.Pick then
			visit.seen.choosing = true
		end
		if not visit.opened[screen] and screen ~= AnalyticsConfig.BATTLE then
			visit.opened[screen] = true
			sink.event(
				player,
				"ScreenOpened",
				round((api.now() - visit.joined) / 60),
				{ screen, kind(visit), paid(visit) }
			)
		end
		toShop(player, visit, screen)
		sendFirst(player, visit, data)
	end

	-- How much of the first screen was there as the loading screen lifted (anything the client sent).
	function tracker.ready(player: Player, value: unknown)
		local visit = visits[player]
		if visit == nil or visit.ready or typeof(value) ~= "number" or not (value >= 0 and value <= 1) then
			return
		end
		visit.ready = true
		sink.event(
			player,
			"FirstScreenReady",
			math.floor(value * 100),
			{ kind(visit), AnalyticsConfig.picturesIn(value) }
		)
	end

	-- All of it is there now, or the client gave up on some (`all` is false).
	function tracker.whole(player: Player, all: boolean)
		local visit = visits[player]
		if visit == nil or visit.whole then
			return
		end
		visit.whole = true
		sink.event(
			player,
			"FirstScreenWhole",
			round(api.now() - visit.joined),
			{ kind(visit), if all then AnalyticsConfig.ALL_PICTURES else "Some Missing" }
		)
	end

	-- Roblox's buy window closed on `product` (its name), with or without buying it.
	function tracker.bought(player: Player, product: string, purchased: boolean)
		local visit = visits[player]
		if visit == nil or api.save(player) == nil then
			return
		end
		local step, name = if purchased then 2 else 1, if purchased then "Bought" else "Buy Window"
		if allowed(visit.buys, SHOPS_A_MINUTE) then
			local session = api.guid()
			local fields = { product, visit.screen or AnalyticsConfig.LOADING, paid(visit) }
			sink.funnel(player, "Purchase", session, 1, "Buy Window", fields)
			if purchased then
				sink.funnel(player, "Purchase", session, 2, "Bought", fields)
			end
		end
		local shop = visit.shop
		if shop and shop.step < step + 1 then
			shop.step = step + 1
			sink.funnel(player, "ShopVisit", shop.session, step + 1, name, shop.fields)
		end
		visit.paid = visit.paid or purchased
	end

	-- A fight of theirs ended, or their Infinite run was lost.
	function tracker.fought(player: Player, won: boolean, mode: string?)
		local visit = visits[player]
		if visit then
			visit.fight = { result = AnalyticsConfig.result(mode or "", won), at = api.now() }
		end
	end

	function tracker.step(delta: number)
		sinceLook += delta
		if sinceLook < LOOK_EVERY then
			return
		end
		sinceClimb += sinceLook
		sinceGems += sinceLook
		sinceLook = 0
		local climbs, gems = sinceClimb >= CLIMB_EVERY, sinceGems >= GEMS_EVERY
		sinceClimb = if climbs then 0 else sinceClimb
		sinceGems = if gems then 0 else sinceGems
		for player, visit in visits do
			visit.mode = api.mode(player)
			local data = api.save(player)
			if data == nil then
				continue
			end
			sendFirst(player, visit, data)
			if climbs then
				sendClimbs(player, visit, data)
			end
			if gems then
				sendGems(player, data)
			end
		end
	end

	-- Where the player is: the window that's open, else the fight.
	local function placeOf(visit: Visit): string
		if visit.screen == nil then
			return AnalyticsConfig.LOADING
		elseif visit.screen ~= AnalyticsConfig.BATTLE then
			return visit.screen
		end
		return visit.mode or AnalyticsConfig.IDLE
	end

	-- The player is leaving. `data` is their own save, nil if it never loaded.
	function tracker.left(player: Player, data: SaveData?)
		local visit = visits[player]
		if visit == nil then
			return
		end
		visits[player] = nil
		if data then
			sendFirst(player, visit, data)
			sendClimbs(player, visit, data)
			sendGems(player, data)
		end
		local seconds = api.now() - visit.joined
		local fight = visit.fight
		local last = if api.rejoining(player)
			then "Idle Rejoin"
			elseif fight == nil or api.now() - fight.at > AnalyticsConfig.RESULT_FOR then "No Fight Just Ended"
			else `Just {fight.result}`
		sink.event(
			player,
			"VisitEnded",
			round(seconds / 60),
			{ placeOf(visit), `{kind(visit)} {AnalyticsConfig.length(seconds)}`, last }
		)
	end

	return tracker
end

-- For ModeHabits, which sends its events the same way.
PlayerAnalytics.ROBLOX = ROBLOX

return PlayerAnalytics
