--!strict
-- The arena on this server (docs/ARENA.md): rivals, tickets, fights, claims, the shop and the ladder, for the
-- players allowed in. The rules are in ArenaProgress and ArenaMatch, the shared stores in ArenaStore, a fight in
-- ArenaSession.
--
-- Rivals are only ever other players, by the power of their DEFENSE team. Everyone past the first mission has one
-- stored as they leave, also while the arena is still closed: season 1 opens with players to fight.
--
-- Only a player's own save goes to the ladder and the cards, never admin mode's throwaway one, and only its fights
-- show in the other player's log. A player on this server is told of an attack at once; for the others it waits in
-- the shared store until their server looks (when they join, open the arena, and every ATTACKS_EVERY).
--
-- Arena remote, client to server:
--   "Open" ()                 the screen opened: State.
--   "Fight" (place, auto)     the rival in that place of the list.
--   "Revenge" (id, auto)      the player who made that attack in the log.
--   "Refresh" ()              NEW RIVALS.
--   "SetTeam" (kind, team)    "Attack" or "Defense", one hero id per place.
--   "Claim" (what, id)        "Rank" and its id, or "Chest".
--   "Buy" (id)                an item in the token shop.
--   "Ladder" (from)           LADDER_PAGE places from there on.
--   "SeenEnd" (), "SeenLog" ()   last season's result was shown; the log was opened.
--   "Auto" (on), "Speed" (times), "Ultimate" (fighter id), "Forfeit", "Return"   during a fight (ArenaSession).
-- Server to client:
--   "State" (state)           ArenaTeams.State. While rivals are looked for it comes without them first.
--   "Notice" (text)           why something couldn't be done.
--   "Prize" (title, prize)    what a claim or a purchase gave (ArenaConfig.Prize).
--   "Ladder" (page)           ArenaTeams.Ladder, or nil if it can't be read.
--   "Attacked" (attack)       someone attacked their defense just now.
--   "Start", "Step", "Speed", "Result", "Close"   a fight (ArenaSession).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local ArenaWeeks = require(ReplicatedStorage.Features.Arena.ArenaWeeks)
local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local AdminConfig = require(script.Parent.Parent.Admin.AdminConfig)
local BattleService = require(script.Parent.Parent.Battle.BattleService)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local PlayersService = require(script.Parent.Parent.Players.PlayersService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local ArenaClock = require(script.Parent.ArenaClock)
local ArenaMatch = require(script.Parent.ArenaMatch)
local ArenaProgress = require(script.Parent.ArenaProgress)
local ArenaSamples = require(script.Parent.ArenaSamples)
local ArenaSession = require(script.Parent.ArenaSession)
local ArenaStore = require(script.Parent.ArenaStore)

type SaveData = PlayerDataTypes.SaveData
type ArenaRival = PlayerDataTypes.ArenaRival
type Rival = ArenaTeams.Rival
type Tier = ArenaConfig.Tier

-- A fight going on: the save it's for, what it's worth, and whom it's against.
type Going = { save: SaveData, tier: Tier, userId: number, revengeOf: string?, power: number }

local ArenaService = {}

local isStudio = RunService:IsStudio()
local store = ArenaStore.new(if isStudio then ArenaStore.standIn() else ArenaStore.roblox(), ArenaClock.now)
local random = Random.new()
local going: { [Player]: Going } = {}
-- Players whose rivals are being looked for, or whose revenge is being set up.
local looking: { [Player]: boolean } = {}
-- Requests in the current second.
local asked: { [Player]: { since: number, count: number } } = {}
-- When each player's attacks from other servers were last fetched.
local fetched: { [Player]: number } = {}
-- Set once the server closes: a fight cut off by it isn't a loss.
local closing = false
local remote: RemoteEvent

function ArenaService.store(): ArenaStore.Store
	return store
end

local function isTester(userId: number): boolean
	return isStudio or AdminConfig.USER_IDS[userId] == true
end

-- The steps of the first mission that BattleService lets nothing else interrupt.
local FIRST_STEPS = { [TutorialConfig.PICK] = true, [TutorialConfig.BOSS] = true, [TutorialConfig.GEAR] = true }

-- Whether someone is in the season going on: everyone once the arena is open, before that only testers.
local function inSeason(userId: number, clock: ArenaRules.Clock): boolean
	return clock.open or isTester(userId)
end

-- Why the player can't use the arena, or nil. There's no level to reach (owner, 2026-12-27).
local function lockedFor(player: Player, save: SaveData, clock: ArenaRules.Clock): string?
	if not inSeason(player.UserId, clock) then
		return "THE ARENA OPENS SOON"
	elseif FIRST_STEPS[save.tutorial] then
		return "FINISH YOUR FIRST MISSION FIRST"
	end
	return nil
end

local function teamFor(save: SaveData, kind: "Attack" | "Defense"): ArenaTeams.Team
	return ArenaTeams.build(save, ArenaProgress.teamOf(save, kind))
end

-- What rivals are measured against: the strongest team the save can field, or its ATTACK team if that's
-- stronger (a pet or team-ups can make it so).
local function powerOf(save: SaveData): number
	return math.max(
		ArenaTeams.power(ArenaTeams.build(save, Progress.bestTeam(save))),
		ArenaTeams.power(teamFor(save, "Attack"))
	)
end

-- Brings the save up to the present.
local function refresh(save: SaveData): ArenaRules.Clock
	return ArenaProgress.refresh(save, ArenaClock.now(), Progress.giveSkinItem)
end

-- Takes the player's DEFENSE team and points for the shared stores, if this is their own save. Someone who can't play
-- yet, or hasn't this season, isn't on its ladder.
local function note(player: Player, save: SaveData): boolean
	if PlayerDataService.ownSave(player) ~= save then
		return false
	end
	local arena = save.arena
	local team = teamFor(save, "Defense")
	if #team.heroes == 0 then
		return false
	end
	local plays = inSeason(player.UserId, ArenaRules.clock(ArenaClock.now()))
	local season = if plays then arena.season else 0
	local points = if plays then arena.points else 0
	ArenaStore.note(store, player.UserId, if plays and ArenaProgress.listed(save) then season else nil, points, {
		userId = player.UserId,
		name = player.Name,
		displayName = player.DisplayName,
		level = save.level,
		icon = PlayersService.iconOf(save),
		title = arena.title,
		season = season,
		points = points,
		team = team,
		seen = os.time(),
	})
	return true
end

local function post(player: Player, save: SaveData, now: boolean?)
	if note(player, save) then
		task.spawn(ArenaStore.send, store, player.UserId, now)
	end
end

-- Attacks on the defense of a player who's here, oldest first, into their own save.
local function attacked(player: Player, data: SaveData, attacks: { any })
	refresh(data)
	local latest: PlayerDataTypes.ArenaAttack? = nil
	for _, attack in attacks do
		latest = ArenaProgress.attacked(data, attack) or latest
	end
	if latest and PlayerDataService.get(player) == data then
		PlayerDataService.changed(player)
		remote:FireClient(player, "Attacked", latest)
	end
end

-- Tells the player of the attacks other servers kept for them, if that was last done `gap` seconds ago. Yields.
local function fetchAttacks(player: Player, gap: number)
	local before = PlayerDataService.ownSave(player)
	if
		before == nil
		or os.clock() - (fetched[player] or -math.huge) < gap
		or lockedFor(player, before, ArenaRules.clock(ArenaClock.now())) ~= nil
	then
		return
	end
	fetched[player] = os.clock()
	local waiting = ArenaStore.takeAttacks(store, player.UserId)
	if #waiting == 0 then
		return
	end
	local save = PlayerDataService.ownSave(player)
	if save == nil then
		-- They left meanwhile: it waits for the next time.
		ArenaStore.attack(store, player.UserId, waiting)
		return
	end
	local oldestFirst: { any } = {}
	for index = #waiting, 1, -1 do
		table.insert(oldestFirst, waiting[index])
	end
	attacked(player, save, oldestFirst)
end

-- A listed rival with its team as it is now, nil if it can't be had (their card is gone).
local function resolve(entry: ArenaRival, cards: { [number]: ArenaTeams.Card }, mine: number): Rival?
	local card = cards[entry.userId]
	if card == nil then
		return nil
	end
	local power = ArenaTeams.power(card.team)
	return {
		name = card.name,
		power = power,
		tier = ArenaRules.tierOf(power, mine, entry.tier),
		team = card.team,
		card = card,
	}
end

-- The whole list like that, nil if it's empty or one of them can't be had.
local function resolveAll(save: SaveData, mine: number): { Rival }?
	local entries = save.arena.rivals
	if #entries == 0 then
		return nil
	end
	local ids: { number } = {}
	for _, entry in entries do
		table.insert(ids, entry.userId)
	end
	local cards = ArenaStore.getCards(store, ids)
	local rivals: { Rival } = {}
	for _, entry in entries do
		local rival = resolve(entry, cards, mine)
		if rival == nil then
			return nil
		end
		table.insert(rivals, rival)
	end
	return rivals
end

-- The player's rivals: the ones on their list, or with `renew` (or if one of them is gone, or the list isn't full)
-- new ones. Yields.
local function rivalsFor(player: Player, save: SaveData, renew: boolean): { Rival }
	local mine = powerOf(save)
	if not renew then
		local rivals = resolveAll(save, mine)
		if rivals and #rivals == #ArenaConfig.TIERS then
			return rivals
		end
	end
	local arena = save.arena
	local avoid: { [number]: boolean } = {}
	for _, userId in arena.recent do
		avoid[userId] = true
	end
	if renew then
		for _, entry in arena.rivals do
			avoid[entry.userId] = true
		end
	end
	arena.rivals = ArenaMatch.pick({
		userId = player.UserId,
		season = arena.season,
		points = arena.points,
		power = mine,
		losses = arena.losses,
		avoid = avoid,
		random = random,
		near = function(power: number, up: boolean): { ArenaStore.Near }
			return ArenaStore.near(store, power, up)
		end,
		cards = function(ids: { number }): { [number]: ArenaTeams.Card }
			return ArenaStore.getCards(store, ids)
		end,
	})
	return resolveAll(save, mine) or {}
end

local function sendState(player: Player, save: SaveData, rivals: { Rival }?)
	local clock = refresh(save)
	local state: ArenaTeams.State = {
		now = ArenaClock.now(),
		open = clock.open,
		season = clock.season,
		week = clock.week,
		endsAt = clock.endsAt,
		weekEndsAt = clock.weekEndsAt,
		power = powerOf(save),
		attackPower = ArenaTeams.power(teamFor(save, "Attack")),
		defensePower = ArenaTeams.power(teamFor(save, "Defense")),
		rivals = rivals,
	}
	remote:FireClient(player, "State", state)
end

-- Sends the arena as it is, and again with the rivals once they're found.
local function show(player: Player, save: SaveData, renew: boolean)
	sendState(player, save, nil)
	if looking[player] then
		return
	end
	looking[player] = true
	local ok, rivals: any = pcall(rivalsFor, player, save, renew)
	looking[player] = nil
	if not ok then
		warn(`[Arena] Finding rivals failed: {rivals}`)
		rivals = {}
	end
	if player.Parent == Players and PlayerDataService.get(player) == save then
		sendState(player, save, rivals)
	end
end

local session: ArenaSession.Session

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

-- The battle speed `wanted` if the player has it: 3x needs the 3X SPEED pass, and without it it's 1x again.
local function speedFor(save: SaveData, wanted: number): number
	local known = table.find(BattleConfig.SPEEDS, wanted) ~= nil
	return if known and Passes.speedAllowed(save, wanted) then wanted else BattleConfig.SPEEDS[1]
end

-- Starts a fight against `rival`, if nothing stands in the way.
local function fight(player: Player, save: SaveData, rival: Rival, userId: number, revengeOf: string?, auto: boolean)
	if session.active(player) then
		return
	end
	local problem = BattleService.arenaProblem(player)
	if problem then
		notice(player, problem)
		return
	end
	local clock = refresh(save)
	local mine = teamFor(save, "Attack")
	if #mine.heroes == 0 then
		notice(player, "PICK A TEAM FIRST")
		return
	end
	local reason = ArenaProgress.begin(save, revengeOf ~= nil, ArenaClock.now())
	if reason then
		notice(player, reason)
		return
	end
	local rule = ArenaRules.rule(clock)
	going[player] = {
		save = save,
		tier = rival.tier,
		userId = userId,
		revengeOf = revengeOf,
		power = ArenaTeams.power(mine),
	}
	local ok, err = pcall(session.start, player, {
		mine = mine,
		theirs = rival.team,
		week = rule :: ArenaWeeks.Rule?,
		auto = auto,
		-- The one they fight at everywhere else.
		speed = speedFor(save, save.settings.speed),
		about = {
			name = rival.name,
			tier = rival.tier,
			week = rule.id,
			power = going[player].power,
			theirPower = rival.power,
			revenge = revengeOf ~= nil,
		},
	})
	if ok then
		BattleService.enterArena(player, if revengeOf then "Revenge" else `{rival.tier} Rival`)
	else
		warn(`[Arena] A fight couldn't start: {err}`)
		going[player] = nil
		ArenaProgress.giveBack(save)
		notice(player, "THE FIGHT COULDN'T START. TRY AGAIN")
	end
	PlayerDataService.changed(player)
end

session = ArenaSession.new({
	hold = BattleConfig.LOAD_WAIT,
	now = function(): number
		return workspace:GetServerTimeNow()
	end,
	guid = function(): string
		return HttpService:GenerateGUID(false)
	end,
	pickSpeed = function(player: Player, wanted: number): number
		local save = PlayerDataService.get(player)
		if save == nil then
			return BattleConfig.SPEEDS[1]
		end
		local speed = speedFor(save, wanted)
		save.settings.speed = speed
		return speed
	end,
	send = function(player: Player, action: string, value: any)
		if player.Parent == Players then
			remote:FireClient(player, action, value)
		end
	end,
	finished = function(player: Player, won: boolean, left: boolean): { [string]: any }?
		local done = going[player]
		going[player] = nil
		if done == nil or (left and closing) then
			-- The save still says what the fight cost: it comes back when it loads.
			return nil
		end
		local save = done.save
		local outcome = ArenaProgress.finish(save, won, done.tier, done.userId, done.revengeOf)
		RewardsProgress.track(save, "arenaPlays", 1)
		BattleService.leaveArena(player, won)
		if PlayerDataService.ownSave(player) == save then
			post(player, save, left)
			-- On a test season someone who can't play yet doesn't hear of it.
			if inSeason(done.userId, ArenaRules.clock(ArenaClock.now())) then
				local attack = {
					id = HttpService:GenerateGUID(false),
					at = ArenaClock.now(),
					userId = player.UserId,
					name = player.Name,
					icon = PlayersService.iconOf(save),
					power = done.power,
					held = not won,
				}
				local target = Players:GetPlayerByUserId(done.userId)
				local theirs = if target then PlayerDataService.ownSave(target) else nil
				if target and theirs then
					attacked(target, theirs, { attack })
				else
					task.spawn(ArenaStore.attack, store, done.userId, { attack })
				end
			end
		end
		if not left then
			PlayerDataService.changed(player)
			task.spawn(show, player, save, false)
		end
		return outcome :: any
	end,
	broken = function(player: Player)
		local done = going[player]
		going[player] = nil
		if done then
			ArenaProgress.giveBack(done.save)
			BattleService.leaveArena(player, false)
			PlayerDataService.changed(player)
		end
	end,
})

local function revenge(player: Player, save: SaveData, id: unknown, auto: boolean)
	if looking[player] then
		return
	end
	for _, attack in save.arena.log do
		if attack.id == id then
			if attack.revenged then
				notice(player, "YOU'VE HAD YOUR REVENGE")
				return
			elseif save.arena.revenges >= ArenaConfig.REVENGES_A_DAY then
				notice(player, "YOUR NEXT REVENGE IS TOMORROW")
				return
			end
			looking[player] = true
			local cards = ArenaStore.getCards(store, { attack.userId })
			looking[player] = nil
			if player.Parent ~= Players or PlayerDataService.get(player) ~= save then
				return
			end
			local entry: ArenaRival = { userId = attack.userId, name = attack.name, power = 0, tier = "Risky" }
			local rival = resolve(entry, cards, powerOf(save))
			if rival then
				fight(player, save, rival, attack.userId, attack.id, auto)
			else
				notice(player, "THEY HAVE NO DEFENSE TEAM NOW")
			end
			return
		end
	end
end

local function ladder(player: Player, save: SaveData, from: number)
	local season = save.arena.season
	local rows = ArenaStore.top(store, season)
	if rows == nil then
		remote:FireClient(player, "Ladder", nil)
		return
	end
	local ids: { number } = {}
	for index = from, math.min(from + ArenaConfig.LADDER_PAGE - 1, #rows) do
		table.insert(ids, rows[index].userId)
	end
	local cards = ArenaStore.getCards(store, ids)
	local places: { ArenaTeams.Place } = {}
	for offset, userId in ids do
		local index = from + offset - 1
		table.insert(places, { place = index, userId = userId, points = rows[index].points, card = cards[userId] })
	end
	local you: number? = nil
	for index, row in rows do
		if row.userId == player.UserId then
			you = index
		end
	end
	if player.Parent == Players then
		local page: ArenaTeams.Ladder = { from = from, total = #rows, places = places, you = you }
		remote:FireClient(player, "Ladder", page)
	end
end

local function answer(player: Player, save: SaveData, action: string, value: unknown, extra: unknown)
	local arena = save.arena
	if action == "Open" then
		post(player, save)
		PlayerDataService.changed(player)
		task.spawn(fetchAttacks, player, ArenaConfig.ATTACKS_GAP)
		show(player, save, false)
	elseif action == "Fight" then
		if looking[player] or typeof(value) ~= "number" then
			return
		end
		local entry = arena.rivals[value]
		local rivals = resolveAll(save, powerOf(save))
		-- It yielded only if a card was too old: the list may be another one now.
		if entry and rivals and arena.rivals[value] == entry and PlayerDataService.get(player) == save then
			fight(player, save, rivals[value], entry.userId, nil, extra ~= false)
		else
			show(player, save, false)
		end
	elseif action == "Revenge" then
		revenge(player, save, value, extra ~= false)
	elseif action == "Refresh" then
		local now = ArenaClock.now()
		if now - arena.refreshedAt < ArenaConfig.REFRESH_SECONDS then
			notice(player, "NEW RIVALS AREN'T READY YET")
		elseif not looking[player] and not session.active(player) then
			arena.refreshedAt = now
			PlayerDataService.changed(player)
			show(player, save, true)
		end
	elseif action == "SetTeam" then
		if ArenaProgress.setTeam(save, value, extra) then
			PlayerDataService.changed(player)
			if value == "Defense" then
				post(player, save, true)
			end
			show(player, save, false)
		else
			notice(player, "PICK AT LEAST ONE HERO")
		end
	elseif action == "Claim" then
		local prize: ArenaConfig.Prize?, reason: string, title: string
		if value == "Chest" then
			title = "MONDAY CHEST"
			prize, reason = ArenaProgress.claimChest(save, Progress.giveSkinItem)
		else
			title = "RANK REWARD"
			prize, reason = ArenaProgress.claimRank(save, extra, Progress.giveSkinItem)
		end
		if prize then
			remote:FireClient(player, "Prize", title, prize)
			PlayerDataService.changed(player)
		else
			notice(player, reason)
		end
	elseif action == "Buy" then
		local item, reason = ArenaProgress.buy(save, value, Progress.giveSkinItem)
		if item then
			remote:FireClient(player, "Prize", item.name, item.prize)
			PlayerDataService.changed(player)
		else
			notice(player, reason)
		end
	elseif action == "Ladder" then
		local from = if typeof(value) == "number" and value % 1 == 0 then value else 1
		ladder(player, save, math.clamp(from, 1, ArenaConfig.LADDER_SIZE))
	elseif action == "SeenEnd" then
		arena.ended = nil
		PlayerDataService.changed(player)
	elseif action == "SeenLog" then
		arena.logSeen = if arena.log[1] then math.max(arena.logSeen, arena.log[1].at) else arena.logSeen
		PlayerDataService.changed(player)
	end
end

local function mayAsk(player: Player): boolean
	local now = os.clock()
	local window = asked[player]
	if window == nil or now - window.since >= 1 then
		asked[player] = { since = now, count = 1 }
		return true
	end
	window.count += 1
	return window.count <= ArenaConfig.REQUESTS_PER_SECOND
end

-- Admin mode's and Studio's tools (AdminService): fills the tickets, adds points, attacks the player's own
-- defense, or (Studio only) moves the arena's clock on by some days.
function ArenaService.admin(player: Player, action: string, value: unknown): (boolean, string)
	local save = PlayerDataService.get(player)
	if save == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	local arena = save.arena
	local text = ""
	if action == "Tickets" then
		arena.tickets = ArenaConfig.TICKETS
		text = "TICKETS FULL"
	elseif action == "Points" then
		refresh(save)
		arena.points += if typeof(value) == "number" then math.clamp(math.floor(value), 1, 5000) else 100
		arena.rank = math.max(arena.rank, ArenaRules.rankFor(arena.points))
		text = `{arena.points} POINTS: {ArenaRules.rankAt(arena.rank).name}`
	elseif action == "Tokens" then
		arena.tokens += 5000
		text = `{arena.tokens} ARENA TOKENS`
	elseif action == "Attack" then
		local attack = ArenaProgress.attacked(save, {
			id = HttpService:GenerateGUID(false),
			at = ArenaClock.now(),
			userId = player.UserId,
			name = player.Name,
			icon = PlayersService.iconOf(save),
			power = powerOf(save),
			held = value ~= false,
		})
		if attack then
			remote:FireClient(player, "Attacked", attack)
		end
		text = "YOU ATTACKED YOUR OWN DEFENSE"
	elseif action == "Skip" then
		if not isStudio then
			return false, "ONLY IN STUDIO: IT MOVES THE CLOCK FOR EVERYONE"
		end
		local days = if typeof(value) == "number" then math.clamp(math.floor(value), 1, 400) else 7
		ArenaClock.skip(days * ArenaConfig.DAY)
		local clock = refresh(save)
		text = `{days} DAYS ON: {ArenaRules.seasonName(clock.season)}, WEEK {clock.week}`
	else
		return false, "NO SUCH ARENA TOOL"
	end
	PlayerDataService.changed(player)
	task.spawn(show, player, save, false)
	return true, text
end

function ArenaService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Arena") :: RemoteEvent
	BattleService.setArena(session)
	if isStudio then
		ArenaSamples.fill(store, ArenaRules.clock(ArenaClock.now()).season)
	end

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if typeof(action) ~= "string" or session.handle(player, action, value) then
			return
		end
		local save = PlayerDataService.get(player)
		if save == nil or not mayAsk(player) then
			return
		end
		local locked = lockedFor(player, save, refresh(save))
		if locked then
			notice(player, locked)
			return
		end
		refresh(save)
		answer(player, save, action, value, extra)
	end)

	local function welcome(player: Player)
		if isTester(player.UserId) then
			-- For the PLAY menu's card, which is closed to everyone else until season 1.
			player:SetAttribute("ArenaTester", true)
		end
	end
	Players.PlayerAdded:Connect(welcome)
	for _, player in Players:GetPlayers() do
		welcome(player)
	end
	PlayerDataService.onLoaded(function(player: Player, data: SaveData)
		-- A fight the last server never finished: what it cost comes back.
		ArenaProgress.giveBack(data)
		-- This runs before the save is registered, and fetching attacks needs it: wait for it.
		task.spawn(function()
			if PlayerDataService.profileOf(player) then
				fetchAttacks(player, 0)
			end
		end)
	end)
	task.spawn(function()
		while not closing do
			task.wait(ArenaConfig.ATTACKS_GAP)
			for _, player in Players:GetPlayers() do
				task.spawn(fetchAttacks, player, ArenaConfig.ATTACKS_EVERY)
			end
		end
	end)
	-- Everyone past the first mission can be fought, so their team goes to the stores as they leave (and while the
	-- arena is closed, for its first day).
	PlayerDataService.onLeaving(function(player: Player, data: SaveData)
		local clock = ArenaRules.clock(ArenaClock.now())
		if not FIRST_STEPS[data.tutorial] and #data.team > 0 then
			if inSeason(player.UserId, clock) then
				refresh(data)
			end
			if note(player, data) then
				ArenaStore.left(store, player.UserId)
				task.spawn(ArenaStore.send, store, player.UserId, true)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player] = nil
		looking[player] = nil
		fetched[player] = nil
	end)
	game:BindToClose(function()
		closing = true
		local deadline = os.clock() + ArenaConfig.CLOSE_WAIT
		while not isStudio and ArenaStore.isSending(store) and os.clock() < deadline do
			task.wait()
		end
	end)
end

return ArenaService
