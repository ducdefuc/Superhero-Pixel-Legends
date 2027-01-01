--!strict
-- The guilds on this server (docs/GUILDS.md): founding, joining, running one, missions, the pass, the shop and the
-- boss's shared HP. The rules are GuildRules (the guild) and GuildProgress (the save); the shared stores are GuildStore.
--
-- The guild's record has the last word on who's in it, the save only points at it. What members do is kept in their
-- save until their server tells the guild, about once a minute, all of its members here in one write. The answer brings
-- back what other servers did, so nobody's screen is much older than that.
--
-- Admin mode's throwaway save never touches a guild outside Studio.
--
-- Guild remote, client to server:
--   "Open" ()                 the screen opened: Guild, or Skyline without one.
--   "Browse" ()               other guilds for the skyline.
--   "Search" (name)           the guild with exactly that name.
--   "Inspect" (id)            who's in a guild.
--   "Found" (name, banner)    a new guild for FOUND_COST gems.
--   "Join" (id), "Withdraw" (id)   joins or asks to; takes a request or an invitation back.
--   "Accept" (user id), "Decline" (user id), "Nearby" (), "Invite" (user id), "Kick" (user id)
--   "Role" (user id, role), "Settings" (join, power), "Banner" (banner), "Perk" (id), "Boost" (id), "Leave" ()
--   "Light" (), "Daily" (id), "Weekly" (id), "Milestone" (level), "Crates" (), "Tier" (row, tier), "Pass" (), "Buy" (id)
--   "Patrol" (place, heroes), "Recall" (place), "Collect" (place), "NewBoard" ()   CITY PATROL.
--   "Ladder" ()               the week's guild race.
--   "Race" ()                 the prize of a race that's over.
--   "OpenBag" (id, count)     loot bags (GuildBags), also without a guild.
-- Server to client:
--   "Guild" (view)            GuildTypes.View, nil without a guild.
--   "Skyline" (cards, found)  GuildTypes.Card list; `found` for a search.
--   "Inspect" (detail)        GuildTypes.Detail.
--   "Ladder" (cards, standing)   the race's first guilds, the most damage first, and GuildTypes.Standing of the player's
--                             own guild (nil if it dealt nothing, or while that's being counted: it comes again then).
--   "RaceOver" (row)          a race they fought in is over: its prize waits. The row of GuildConfig.RACE it's from.
--   "BagOpened" (opened)      GuildBags.Opened. "BagRefused" (why) if none could be.
--   "Nearby" (people)         players here without a guild.
--   "Notice" (text, good)     why something couldn't be done, or that it was.
--   "Prize" (title, prize, valor)  what a claim or a purchase gave, and the VALOR with it (without ELITE's part).
--   "Founded" (), "Joined" (name), "Lost" (name)   the player's own guild changed.
--   "Invited" (name, by)      someone here invited them.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildBanners = require(ReplicatedStorage.Features.Guild.GuildBanners)
local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)
local AdminConfig = require(script.Parent.Parent.Admin.AdminConfig)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local PlayersService = require(script.Parent.Parent.Players.PlayersService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local ShopService = require(script.Parent.Parent.Shop.ShopService)
local LeaderboardService = require(script.Parent.Parent.Leaderboard.LeaderboardService)
local GuildBags = require(script.Parent.GuildBags)
local GuildProgress = require(script.Parent.GuildProgress)
local GuildSamples = require(script.Parent.GuildSamples)
local GuildStore = require(script.Parent.GuildStore)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type Guild = GuildTypes.Guild
type Card = GuildTypes.Card

local GuildService = {}

local isStudio = RunService:IsStudio()
local store = GuildStore.new(if isStudio then GuildStore.standIn() else GuildStore.roblox(), ArenaClock.now)
local random = Random.new()
-- Requests in the current second.
local asked: { [Player]: { since: number, count: number } } = {}
-- Players with a request on its way that yields: one at a time.
local busy: { [Player]: boolean } = {}
-- How many more wait for their turn.
local inLine: { [Player]: number } = {}
-- Players on their way out by themselves: nobody tells them they were removed.
local leaving: { [Player]: boolean } = {}
-- When each player last sent a name (founding) or searched one.
local named: { [Player]: number } = {}
local searched: { [Player]: number } = {}
local closing = false
local remote: RemoteEvent

-- Seconds between two searches of one player.
local SEARCH_GAP = 2
-- The requests that wait for their turn, and how many of one player can.
local WAITS = { Accept = true, Decline = true, Invite = true }
local LINE = 20
-- Opening the screen asks the stores again only if this server's copy is older than this.
local OPEN_AGE = 10
local FIRST_STEPS = { [TutorialConfig.PICK] = true, [TutorialConfig.BOSS] = true, [TutorialConfig.GEAR] = true }

function GuildService.store(): GuildStore.Store
	return store
end

local function isTester(userId: number): boolean
	return isStudio or AdminConfig.USER_IDS[userId] == true
end

-- Whether the season (the boss and the pass) is open for this player. Once the last one has ended it's closed to all.
local function isLive(player: Player): boolean
	local clock = GuildRules.clock(ArenaClock.now())
	return clock.open or (not clock.over and isTester(player.UserId))
end

-- Why the boss and the pass are closed.
local function closed(): string
	return if GuildRules.clock(ArenaClock.now()).over then "THE SEASON HAS ENDED" else "THE SEASON OPENS SOON"
end

local function notice(player: Player, text: string?, good: boolean?)
	if text then
		remote:FireClient(player, "Notice", text, good == true)
	end
end

local function refresh(save: SaveData): GuildRules.Clock
	return GuildProgress.refresh(save, ArenaClock.now(), Progress.giveSkinItem)
end

local function personOf(player: Player, save: SaveData): GuildTypes.Person
	return {
		userId = player.UserId,
		name = player.DisplayName,
		power = PlayersService.cardOf(player, save).power,
		level = save.level,
		icon = PlayersService.iconOf(save),
	}
end

-- The save the player is on, if it may touch a guild.
local function saveOf(player: Player): SaveData?
	local save = PlayerDataService.get(player)
	return if isStudio or save == PlayerDataService.ownSave(player) then save else nil
end

local function same(a: { [string]: number }, b: { [string]: number }): boolean
	for id, value in a do
		if b[id] ~= value then
			return false
		end
	end
	for id in b do
		if a[id] == nil then
			return false
		end
	end
	return true
end

-- The guild as it is now, for a member here: their save takes its perks and boosts, their screen the rest. Someone
-- who isn't in it anymore is told.
local function settle(player: Player, save: SaveData, guild: Guild?)
	local part = save.guild
	if guild == nil or GuildRules.member(guild, player.UserId) == nil then
		local name = if guild then guild.name else "YOUR GUILD"
		GuildProgress.left(save, ArenaClock.now(), false)
		PlayerDataService.changed(player)
		remote:FireClient(player, "Guild", nil)
		remote:FireClient(player, "Lost", name)
		return
	end
	if not (same(part.perks, guild.perks) and same(part.boosts, guild.boosts)) then
		part.perks, part.boosts = table.clone(guild.perks), table.clone(guild.boosts)
		PlayerDataService.changed(player)
	end
	remote:FireClient(player, "Guild", GuildRules.view(guild, player.UserId, ArenaClock.now()))
end

-- Everyone here in that guild gets it as it is now: only with one just read or changed, as an old copy may not know its
-- newest members.
local function settleAll(id: string, guild: Guild?)
	for _, player in Players:GetPlayers() do
		local save = saveOf(player)
		if save and save.guild.id == id and not leaving[player] then
			settle(player, save, guild)
		end
	end
end

-- Changes the player's guild with `change`; says why not. Returns whether it went through. Yields.
local function change(player: Player, id: string, run: (guild: Guild, now: number) -> (any, string?)): boolean
	local done, reason, guild = GuildStore.change(store, id, run)
	if done then
		settleAll(id, guild)
	else
		notice(player, reason)
		local fresh = reason ~= GuildStore.AGAIN
		if fresh and (guild == nil or GuildRules.member(guild, player.UserId) == nil) then
			settleAll(id, guild)
		end
	end
	return done ~= nil and done ~= false
end

-- Tells a guild what these players did since the last time, all in one write. Yields.
local function tell(id: string, given: { GuildRules.Given }): boolean
	local done, reason, guild = GuildStore.change(store, id, function(target: Guild, now: number): (any, string?)
		return GuildRules.give(target, given, now)
	end)
	if done or reason == GuildStore.GONE then
		settleAll(id, guild)
	end
	return done == true
end

local function givenBy(player: Player, save: SaveData, unsent: GuildProgress.Unsent?): GuildRules.Given
	return {
		person = personOf(player, save),
		valor = if unsent then unsent.valor else 0,
		counts = if unsent then unsent.counts else {},
		week = if unsent then unsent.week else 0,
		signal = if unsent then unsent.signal else 0,
	}
end

-- Sends what this server's members of a guild did. Yields.
local function flush(id: string)
	local given: { GuildRules.Given } = {}
	local taken: { { save: SaveData, unsent: GuildProgress.Unsent } } = {}
	for _, player in Players:GetPlayers() do
		local save = saveOf(player)
		if save and save.guild.id == id then
			local unsent = GuildProgress.takeUnsent(save)
			if unsent then
				table.insert(taken, { save = save, unsent = unsent })
			end
			table.insert(given, givenBy(player, save, unsent))
		end
	end
	if #given > 0 and not tell(id, given) then
		for _, entry in taken do
			if entry.save.guild.id == id then
				GuildProgress.putBack(entry.save, entry.unsent)
			end
		end
	end
end

-- Runs `run`, which yields, one at a time for each player. While one is still going, another is dropped (a second tap),
-- or with `waits` has its turn after it: quick taps on several people.
local function alone(player: Player, waits: boolean, run: () -> ())
	if busy[player] then
		local line = inLine[player] or 0
		if not waits or line >= LINE then
			return
		end
		inLine[player] = line + 1
		while busy[player] do
			task.wait()
		end
		if player.Parent ~= Players then
			return
		end
		inLine[player] = math.max((inLine[player] or 0) - 1, 0)
	end
	busy[player] = true
	local ok, err = pcall(run)
	busy[player] = nil
	if not ok then
		warn(`[Guild] {player.UserId}: {err}`)
		notice(player, GuildStore.AGAIN)
	end
end

-- Whether the player is still here on this same save.
local function still(player: Player, save: SaveData): boolean
	return player.Parent == Players and saveOf(player) == save
end

-- Takes the player's other requests back, now that they have a guild. Yields.
local function withdrawAll(player: Player, ids: { [string]: number }, except: string)
	for id in ids do
		if id ~= except then
			GuildStore.change(store, id, function(guild: Guild): (any, string?)
				return GuildRules.withdraw(guild, player.UserId)
			end)
		end
	end
end

-- The guild took the player in: their save says so, or, if they left meanwhile, a message to it does.
local function entered(player: Player, save: SaveData, guild: Guild)
	if not still(player, save) then
		task.spawn(PlayerDataService.message, player.UserId, { kind = "Guild", what = "Joined", id = guild.id })
		return
	end
	local before = save.guild.id
	if before ~= "" and before ~= guild.id then
		-- Another guild let them in while this one was being written: they can't be in both.
		task.spawn(GuildStore.change, store, before, function(target: Guild, now: number): (any, string?)
			return GuildRules.leave(target, player.UserId, now)
		end)
		GuildProgress.left(save, ArenaClock.now(), false)
	end
	task.spawn(withdrawAll, player, table.clone(save.guild.asked), guild.id)
	refresh(save)
	GuildProgress.joined(save, guild.id, guild.boss.level, ArenaClock.now())
	settle(player, save, guild)
	PlayerDataService.changed(player)
end

-- Guilds to look at -------------------------------------------------------------------------------------------------

local function cardsOf(guilds: { Guild }): { Card }
	local cards: { Card } = {}
	for _, guild in guilds do
		table.insert(cards, GuildRules.card(guild))
	end
	return cards
end

-- Some guilds for the skyline: the ones that invited the player or that they asked first, then any with room. Yields.
local function browse(player: Player, save: SaveData)
	local ids: { string } = {}
	for _, invite in save.guild.invites do
		table.insert(ids, invite.id)
	end
	for id in save.guild.asked do
		if table.find(ids, id) == nil then
			table.insert(ids, id)
		end
	end
	local others = table.clone(GuildStore.active(store))
	random:Shuffle(others)
	for _, id in others do
		if #ids >= GuildConfig.SKYLINE * 3 then
			break
		elseif table.find(ids, id) == nil then
			table.insert(ids, id)
		end
	end
	remote:FireClient(player, "Skyline", cardsOf(GuildStore.getMany(store, ids, GuildConfig.CARD_KEEP)), false)
end

local function search(player: Player, text: unknown)
	local name, reason = GuildRules.cleanName(text)
	if name == nil then
		notice(player, reason)
		return
	elseif os.clock() - (searched[player] or -math.huge) < SEARCH_GAP then
		return
	end
	searched[player] = os.clock()
	local guild, read = GuildStore.find(store, name)
	if guild then
		remote:FireClient(player, "Skyline", { GuildRules.card(guild) }, true)
	else
		notice(player, if read then "NO GUILD HAS THAT NAME" else GuildStore.AGAIN)
	end
end

-- Founding ----------------------------------------------------------------------------------------------------------

-- Whether Roblox lets everyone see this name. Yields.
local function allowed(player: Player, name: string): (boolean, string?)
	local ok, filtered = pcall(function(): string
		return TextService:FilterStringAsync(name, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return false, GuildStore.AGAIN
	end
	return filtered == name, "PICK ANOTHER NAME"
end

local function found(player: Player, save: SaveData, text: unknown, banner: unknown)
	local name, reason = GuildRules.cleanName(text)
	if save.guild.id ~= "" then
		return
	elseif name == nil then
		notice(player, reason)
		return
	elseif save.gems < GuildConfig.FOUND_COST then
		notice(player, "NOT ENOUGH GEMS")
		return
	end
	local wait = GuildConfig.NAME_GAP - (os.clock() - (named[player] or -math.huge))
	if wait > 0 and not isStudio then
		notice(player, `TRY ANOTHER NAME IN {math.ceil(wait)}s`)
		return
	end
	named[player] = os.clock()
	local fine, why = allowed(player, name)
	if not fine then
		notice(player, why)
		return
	elseif not still(player, save) or save.gems < GuildConfig.FOUND_COST then
		return
	end
	save.gems -= GuildConfig.FOUND_COST
	GemFlow.note(save, "Gems", -GuildConfig.FOUND_COST, "Guild Founded")
	local id = HttpService:GenerateGUID(false):gsub("-", "")
	local guild =
		GuildRules.new(id, name, GuildBanners.clean(banner), personOf(player, save), math.floor(ArenaClock.now()))
	local problem = GuildStore.create(store, guild)
	if problem == nil then
		entered(player, save, guild)
		if still(player, save) then
			remote:FireClient(player, "Founded")
		end
	elseif still(player, save) then
		save.gems += GuildConfig.FOUND_COST
		GemFlow.note(save, "Gems", GuildConfig.FOUND_COST, "Guild Founded")
		PlayerDataService.changed(player)
		notice(player, problem)
	else
		PlayerDataService.message(player.UserId, { kind = "Guild", what = "Refund", gems = GuildConfig.FOUND_COST })
	end
end

-- Joining and leaving -----------------------------------------------------------------------------------------------

local function count(map: { [string]: any }): number
	local total = 0
	for _ in map do
		total += 1
	end
	return total
end

local function join(player: Player, save: SaveData, id: string)
	local part = save.guild
	if part.id ~= "" then
		return
	end
	local left = GuildProgress.rejoinIn(save, ArenaClock.now())
	if left > 0 and not isStudio then
		notice(player, `YOU JUST LEFT A GUILD. JOIN AGAIN IN {math.ceil(left / 3600)}h`)
		return
	elseif GuildStore.kept(store, id) == nil then
		-- Their screen only offers guilds this server has read.
		notice(player, GuildStore.GONE)
		return
	end
	local person = personOf(player, save)
	local mayAskMore = part.asked[id] ~= nil or count(part.asked) < GuildConfig.ASKED
	local result, reason, guild = GuildStore.change(store, id, function(target: Guild, now: number): (any, string?)
		if not mayAskMore and GuildRules.needsRequest(target, person.userId) then
			return nil, `{GuildConfig.ASKED} REQUESTS AT A TIME`
		end
		return GuildRules.join(target, person, now)
	end)
	if result == "Joined" and guild then
		entered(player, save, guild)
		settleAll(id, guild)
		if still(player, save) then
			remote:FireClient(player, "Joined", guild.name)
		end
	elseif result == "Asked" and guild then
		if still(player, save) then
			part.asked[id] = math.floor(ArenaClock.now())
			PlayerDataService.changed(player)
			notice(player, `{string.upper(guild.name)} HAS YOUR REQUEST`, true)
		end
		settleAll(id, guild)
	else
		notice(player, reason)
	end
end

local function withdraw(player: Player, save: SaveData, id: string)
	local part = save.guild
	local known = part.asked[id] ~= nil
	part.asked[id] = nil
	for index = #part.invites, 1, -1 do
		if part.invites[index].id == id then
			table.remove(part.invites, index)
			known = true
		end
	end
	if not known then
		return
	end
	PlayerDataService.changed(player)
	local _, reason, guild = GuildStore.change(store, id, function(target: Guild): (any, string?)
		return GuildRules.withdraw(target, player.UserId)
	end)
	if reason ~= GuildStore.AGAIN then
		settleAll(id, guild)
	end
end

local function leave(player: Player, save: SaveData)
	local id = save.guild.id
	flush(id)
	leaving[player] = true
	local done, reason, guild = GuildStore.change(store, id, function(target: Guild, now: number): (any, string?)
		return GuildRules.leave(target, player.UserId, now)
	end)
	leaving[player] = nil
	if not done and reason ~= GuildStore.GONE then
		notice(player, reason)
		return
	end
	if still(player, save) then
		GuildProgress.left(save, ArenaClock.now(), true)
		PlayerDataService.changed(player)
		remote:FireClient(player, "Guild", nil)
	end
	settleAll(id, guild)
end

-- Players here without a guild, for INVITE.
local function nearby(player: Player)
	local people: { GuildTypes.Person } = {}
	for _, other in Players:GetPlayers() do
		local save = if other ~= player then saveOf(other) else nil
		if save and save.guild.id == "" and not FIRST_STEPS[save.tutorial] then
			table.insert(people, personOf(other, save))
		end
	end
	remote:FireClient(player, "Nearby", people)
end

local function invite(player: Player, id: string, userId: number)
	local other = Players:GetPlayerByUserId(userId)
	local save = if other then saveOf(other) else nil
	if other == nil or save == nil or save.guild.id ~= "" then
		notice(player, "THEY CAN'T JOIN RIGHT NOW")
		return
	end
	local sent = change(player, id, function(guild: Guild, now: number): (any, string?)
		return GuildRules.invite(guild, player.UserId, userId, now)
	end)
	local guild = GuildStore.kept(store, id)
	if not sent or guild == nil or not still(other, save) then
		return
	end
	local invites = save.guild.invites
	for index = #invites, 1, -1 do
		if invites[index].id == id then
			table.remove(invites, index)
		end
	end
	table.insert(invites, 1, { id = id, name = guild.name, by = player.DisplayName, at = math.floor(ArenaClock.now()) })
	while #invites > GuildConfig.ASKED do
		table.remove(invites)
	end
	PlayerDataService.changed(other)
	remote:FireClient(other, "Invited", guild.name, player.DisplayName)
	notice(player, "INVITATION SENT", true)
end

-- A boost for everyone, paid by one member.
local function boost(player: Player, save: SaveData, boostId: unknown)
	if save.gems < GuildConfig.BOOST_COST then
		notice(player, "NOT ENOUGH GEMS")
		return
	end
	save.gems -= GuildConfig.BOOST_COST
	GemFlow.note(save, "Gems", -GuildConfig.BOOST_COST, "Guild Boost")
	local done = change(player, save.guild.id, function(guild: Guild, now: number): (any, string?)
		return GuildRules.boost(guild, player.UserId, boostId, now)
	end)
	if done then
		notice(player, "THE WHOLE GUILD IS BOOSTED", true)
	elseif still(player, save) then
		save.gems += GuildConfig.BOOST_COST
		GemFlow.note(save, "Gems", GuildConfig.BOOST_COST, "Guild Boost")
	else
		PlayerDataService.message(player.UserId, { kind = "Guild", what = "Refund", gems = GuildConfig.BOOST_COST })
	end
	if still(player, save) then
		PlayerDataService.changed(player)
	end
end

-- The race -----------------------------------------------------------------------------------------------------------

local function ladder(player: Player, id: string)
	local week = GuildRules.clock(ArenaClock.now()).week
	local cards, ids = {}, GuildStore.top(store, week)
	local shown = table.move(ids, 1, math.min(#ids, GuildConfig.RACE_SHOWN), 1, {})
	for _, card in cardsOf(GuildStore.getMany(store, shown, GuildConfig.CARD_KEEP)) do
		-- A copy from before Monday has last week's damage.
		if card.raceWeek == week and card.raced > 0 then
			table.insert(cards, card)
		end
	end
	table.sort(cards, function(a: Card, b: Card): boolean
		return if a.raced ~= b.raced then a.raced > b.raced else a.id < b.id
	end)
	local guild = GuildStore.kept(store, id)
	local dealt = if guild and guild.race.week == week then guild.race.dealt else 0
	local place = if dealt > 0 then table.find(ids, id) else nil
	local standing: GuildTypes.Standing? = if place then { place = place, share = 0 } else nil
	remote:FireClient(player, "Ladder", cards, standing)
	if dealt > 0 and place == nil then
		-- Further back: where, only the count of the whole race knows.
		local standings = GuildStore.standings(store, week, false)
		if standings and player.Parent == Players then
			local _, share = GuildRules.standing(standings, id, dealt)
			remote:FireClient(player, "Ladder", cards, { place = 0, share = share })
		end
	end
end

-- Players whose races are being looked up.
local settling: { [Player]: boolean } = {}

-- Looks up how the races this player fought in ended, once they're over: also weeks later, and after they left the
-- guild. Yields.
local function lookUpRaces(player: Player, save: SaveData)
	for _, race in GuildProgress.racesOver(save, ArenaClock.now()) do
		-- The best of the guilds they fought for.
		local place: number?, share: number? = nil, nil
		local row = math.huge
		for _, id in race.guilds do
			local itsPlace, itsShare = GuildStore.placed(store, race.week, id)
			if itsPlace == nil or itsShare == nil then
				-- The next minute tries again.
				return
			end
			local itsRow = GuildRules.raceRow(itsPlace, itsShare)
			if itsRow < row then
				place, share, row = itsPlace, itsShare, itsRow
			end
		end
		if not still(player, save) then
			return
		end
		if GuildProgress.raceOver(save, race.week, place, share) then
			remote:FireClient(player, "RaceOver", row)
		end
		PlayerDataService.changed(player)
	end
end

local function settleRaces(player: Player, save: SaveData)
	if settling[player] then
		return
	end
	settling[player] = true
	local ok, err = pcall(lookUpRaces, player, save)
	settling[player] = nil
	if not ok then
		warn(`[Guild] The race of {player.UserId}: {err}`)
	end
end

-- What a player can ask ---------------------------------------------------------------------------------------------

-- Claims, which only need the save and the guild as this server has it.
local function claim(player: Player, save: SaveData, action: string, value: unknown, extra: unknown)
	local guild = GuildStore.kept(store, save.guild.id)
	local live, giveSkin = isLive(player), Progress.giveSkinItem
	local clock = refresh(save)
	local prize: GuildConfig.Prize?, reason: string? = nil, nil
	local title = "YOU GOT"
	local given = save.guild.given
	if action == "Light" then
		if GuildProgress.light(save) then
			title = "SIGNAL LIT"
			prize, reason = GuildProgress.claimDaily(save, "Signal", live, giveSkin)
			-- The others see it at once.
			task.spawn(flush, save.guild.id)
		end
	elseif action == "Daily" then
		title = "MISSION DONE"
		prize, reason = GuildProgress.claimDaily(save, value, live, giveSkin)
	elseif action == "Weekly" and guild then
		title = "GUILD MISSION DONE"
		prize, reason = GuildProgress.claimWeekly(save, value, guild, live, giveSkin)
	elseif action == "Milestone" and guild then
		title = "GUILD LEVEL REWARD"
		prize, reason = GuildProgress.claimMilestone(save, value, guild, giveSkin)
	elseif action == "Buy" then
		prize, reason = GuildProgress.buy(save, value, clock, giveSkin, ShopService.restricted(player))
	elseif action == "Patrol" then
		if guild == nil then
			reason = "TRY AGAIN IN A MOMENT"
		else
			local level = GuildRules.level(guild.xp)
			local sent, why = GuildProgress.sendPatrol(save, value, extra, level, ArenaClock.now())
			if sent then
				PlayerDataService.changed(player)
			end
			reason = why
		end
	elseif action == "Recall" then
		if GuildProgress.recallPatrol(save, value, ArenaClock.now()) then
			PlayerDataService.changed(player)
		end
	elseif action == "NewBoard" then
		if GuildProgress.newBoard(save) then
			PlayerDataService.changed(player)
			notice(player, "NEW TROUBLE IN THE CITY!", true)
		else
			reason = "NO REFRESH LEFT THIS WEEK"
		end
	elseif action == "Collect" then
		title = "PATROL BACK"
		prize, reason = GuildProgress.collectPatrol(save, value, live, ArenaClock.now(), giveSkin, Progress.addHeroXp)
	elseif action == "Race" then
		local row
		prize, row = GuildProgress.claimRace(save, giveSkin)
		title = if row then `GUILD RACE: {row.name}` else "GUILD RACE"
	elseif not live and not GuildRules.clock(ArenaClock.now()).over then
		-- (What a season that ended left can still be claimed.)
		reason = closed()
	elseif action == "Crates" and guild then
		title = "BOSS CRATES"
		prize, reason = GuildProgress.claimCrates(save, guild, giveSkin)
	elseif action == "Tier" then
		title = "GUILD PASS"
		prize, reason = GuildProgress.claimTier(save, value, extra, giveSkin)
	elseif action == "Pass" then
		title = "GUILD PASS"
		prize, reason = GuildProgress.claimPass(save, giveSkin)
	end
	if prize then
		remote:FireClient(player, "Prize", title, prize, save.guild.given - given)
		PlayerDataService.changed(player)
	else
		notice(player, reason)
	end
end

local CLAIMS = {
	Light = true,
	Daily = true,
	Weekly = true,
	Milestone = true,
	Buy = true,
	Crates = true,
	Tier = true,
	Pass = true,
	Race = true,
	Patrol = true,
	Recall = true,
	Collect = true,
	NewBoard = true,
}

local function openBag(player: Player, save: SaveData, id: unknown, amount: unknown)
	local opened, reason = GuildBags.open(save, id, amount, random)
	if opened then
		PlayerDataService.changed(player)
		remote:FireClient(player, "BagOpened", opened)
	else
		remote:FireClient(player, "BagRefused", reason or GuildStore.AGAIN)
	end
end

-- The screen opened: the guild (a minute old at most), or guilds to pick from. Yields.
local function show(player: Player, save: SaveData)
	local id = save.guild.id
	if id == "" then
		remote:FireClient(player, "Guild", nil)
		browse(player, save)
		return
	end
	-- A copy without them may be from before they joined: then the stores are asked.
	local kept = GuildStore.kept(store, id)
	local known = kept ~= nil and GuildRules.member(kept, player.UserId) ~= nil
	if known then
		settle(player, save, kept)
	end
	if not known or GuildStore.age(store, id) > OPEN_AGE then
		flush(id)
	end
end

-- Everything that changes a guild or reads the stores. Yields.
local function answer(player: Player, save: SaveData, action: string, value: unknown, extra: unknown)
	local id, me = save.guild.id, player.UserId
	if action == "Open" then
		show(player, save)
	elseif action == "Ladder" then
		ladder(player, id)
	elseif action == "Inspect" then
		if typeof(value) == "string" and #value <= 50 then
			local guild = GuildStore.get(store, value, GuildConfig.KEEP)
			if guild then
				remote:FireClient(player, "Inspect", GuildRules.detail(guild, ArenaClock.now()))
			else
				notice(player, "THIS GUILD IS GONE")
			end
		end
	elseif id == "" then
		if action == "Browse" then
			browse(player, save)
		elseif action == "Search" then
			search(player, value)
		elseif action == "Found" then
			found(player, save, value, extra)
		elseif action == "Join" and typeof(value) == "string" and #value <= 50 then
			join(player, save, value)
		elseif action == "Withdraw" and typeof(value) == "string" and #value <= 50 then
			withdraw(player, save, value)
		end
	elseif action == "Leave" then
		leave(player, save)
	elseif action == "Boost" then
		boost(player, save, value)
	elseif action == "Nearby" then
		nearby(player)
	elseif action == "Settings" then
		if
			change(player, id, function(guild: Guild): (any, string?)
				return GuildRules.settings(guild, me, value, extra)
			end)
		then
			notice(player, "SAVED", true)
		end
	elseif action == "Banner" then
		if
			change(player, id, function(guild: Guild): (any, string?)
				return GuildRules.setBanner(guild, me, value)
			end)
		then
			notice(player, "THE NEW BANNER IS UP", true)
		end
	elseif action == "Perk" then
		change(player, id, function(guild: Guild, now: number): (any, string?)
			return GuildRules.buyPerk(guild, me, value, now)
		end)
	elseif typeof(value) == "number" and value == value then
		-- About another player.
		if action == "Accept" then
			local done = change(player, id, function(guild: Guild, now: number): (any, string?)
				return GuildRules.accept(guild, me, value, now)
			end)
			if done then
				PlayerDataService.message(value, { kind = "Guild", what = "Joined", id = id })
			end
		elseif action == "Decline" then
			change(player, id, function(guild: Guild): (any, string?)
				return GuildRules.decline(guild, me, value)
			end)
		elseif action == "Invite" then
			invite(player, id, value)
		elseif action == "Kick" then
			change(player, id, function(guild: Guild, now: number): (any, string?)
				return GuildRules.kick(guild, me, value, now)
			end)
		elseif action == "Role" then
			change(player, id, function(guild: Guild, now: number): (any, string?)
				return GuildRules.setRole(guild, me, value, extra, now)
			end)
		end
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
	return window.count <= GuildConfig.REQUESTS_PER_SECOND
end

-- Messages to a player's own save: a guild took them in while they were away or on another server, or gems come back.
local function onMessage(player: Player, data: SaveData, message: any, processed: () -> ())
	if message.what == "Refund" and typeof(message.gems) == "number" then
		data.gems += message.gems
		GemFlow.note(data, "Gems", message.gems, "Guild Boost")
		processed()
		PlayerDataService.changed(player)
		return
	elseif message.what ~= "Joined" or typeof(message.id) ~= "string" or data.guild.id == message.id then
		processed()
		return
	end
	-- Not while they play on admin mode's throwaway save.
	while player.Parent == Players and saveOf(player) ~= data do
		task.wait(1)
	end
	local guild, read = nil :: Guild?, false
	while player.Parent == Players do
		guild, read = GuildStore.get(store, message.id, 0)
		if read then
			break
		end
		-- It comes again on their next visit if the stores don't answer in this one.
		task.wait(GuildConfig.RETRY_AFTER)
	end
	if not read then
		return
	end
	processed()
	if guild == nil or GuildRules.member(guild, player.UserId) == nil then
		return
	elseif data.guild.id ~= "" then
		-- They found another guild meanwhile: that one keeps them.
		GuildStore.change(store, message.id, function(target: Guild, now: number): (any, string?)
			return GuildRules.leave(target, player.UserId, now)
		end)
		return
	end
	entered(player, data, guild)
	remote:FireClient(player, "Joined", guild.name)
end

-- The boss ----------------------------------------------------------------------------------------------------------

-- A fight about to start: the guild, the season it counts in, this week's boss (it stays the one in this fight, also
-- past Monday), its level and HP, and what the damage to it is multiplied by.
export type Fight = { id: string, season: number, boss: string, level: number, hp: number, times: number }

-- Uses one of the day's fights, or a boss ticket. nil and why not. BattleService gives it back (returnFight) if the
-- battle can't start, and says when the fight is over (fightEnded).
function GuildService.beginFight(player: Player): (Fight?, string?)
	local save = saveOf(player)
	if save == nil then
		return nil, "LEAVE ADMIN MODE FIRST"
	elseif save.guild.id == "" then
		return nil, "JOIN A GUILD FIRST"
	elseif not isLive(player) then
		return nil, closed()
	end
	local guild = GuildStore.kept(store, save.guild.id)
	if guild == nil then
		return nil, GuildStore.AGAIN
	end
	local clock = refresh(save)
	if guild.boss.season ~= clock.season then
		-- The new season's first touch.
		GuildRules.refresh(guild, ArenaClock.now())
	end
	if not GuildProgress.startFight(save) then
		return nil, "NO FIGHTS LEFT TODAY"
	end
	return {
		id = guild.id,
		season = guild.boss.season,
		boss = GuildBoss.at(ArenaClock.now()).id,
		level = guild.boss.level,
		hp = guild.boss.hp,
		times = 1 + GuildRules.perkAdds(guild.perks, "BossDamage"),
	},
		nil
end

function GuildService.returnFight(player: Player)
	local save = saveOf(player)
	if save then
		GuildProgress.returnFight(save)
	end
end

-- The fight on this save is over, or the player left it: from here on it's spent. Doesn't yield.
function GuildService.fightEnded(save: SaveData)
	GuildProgress.fightEnded(save)
end

-- A fight's damage so far. "Counted" with his level and HP now, "Refused" when it can't count anymore (another season,
-- or not a member), or "Later": it couldn't be sent. Yields.
function GuildService.damage(
	userId: number,
	save: SaveData,
	fight: Fight,
	amount: number
): ("Counted" | "Refused" | "Later", number, number)
	local done, reason, guild = GuildStore.change(store, fight.id, function(target: Guild, now: number): (any, string?)
		return GuildRules.hit(target, userId, fight.season, math.floor(amount), now)
	end)
	if done and guild then
		if save.guild.id == fight.id and save.guild.season == fight.season then
			GuildProgress.dealt(save, math.floor(amount))
		end
		settleAll(fight.id, guild)
		return "Counted", guild.boss.level, guild.boss.hp
	end
	return if reason == GuildStore.AGAIN then "Later" else "Refused", 0, 0
end

-- A fight that dealt `damage` is over: what it paid, the VALOR, and whether it's their best.
function GuildService.fightOver(
	player: Player,
	save: SaveData,
	fight: Fight,
	damage: number
): (GuildConfig.Prize?, number, boolean)
	refresh(save)
	RewardsProgress.track(save, "guildPlays", 1)
	local prize, valor, best = GuildProgress.fightOver(save, fight.id, damage, ArenaClock.now(), Progress.giveSkinItem)
	if PlayerDataService.get(player) == save then
		PlayerDataService.changed(player)
	end
	return prize, valor, best
end

-- Admin mode's and Studio's tools (AdminService): VALOR for the pass and the guild, tokens, ELITE, the day's fights
-- back, the boss a level on, loot bags, and a race's prize (`value`: the place).
function GuildService.admin(player: Player, action: string, value: unknown): (boolean, string)
	local save = saveOf(player)
	if save == nil then
		return false, "ONLY ON YOUR OWN SAVE, OR IN STUDIO"
	end
	refresh(save)
	local part = save.guild
	local amount = if typeof(value) == "number" and value == value then math.clamp(math.floor(value), 1, 1e6) else 500
	local text = ""
	if action == "Tokens" then
		part.tokens += 5000
		text = `{part.tokens} GUILD TOKENS`
	elseif action == "Tickets" then
		part.tickets += math.min(amount, 100)
		text = `{part.tickets} BOSS TICKETS`
	elseif action == "Elite" then
		part.elite = not part.elite
		text = if part.elite then "ELITE ON" else "ELITE OFF"
	elseif action == "Bags" then
		local bag = GuildBag.of(part.season)
		part.bags[bag.id] = (part.bags[bag.id] or 0) + math.min(amount, 100)
		text = `{part.bags[bag.id]} {string.upper(bag.name)}S`
	elseif part.id == "" then
		return false, "JOIN A GUILD FIRST"
	elseif action == "Race" then
		-- 101 and more: the shares, from the first 10 percent to everyone.
		local shares = { 10, 25, 50, 100 }
		local place = if amount <= GuildConfig.RACE_PLACES then amount else 0
		local share = if place > 0 then 0 else shares[math.min(amount - GuildConfig.RACE_PLACES, #shares)]
		local row = GuildRules.raceRow(place, share)
		table.insert(part.won, { week = GuildRules.clock(ArenaClock.now()).week - 1, place = place, share = share })
		remote:FireClient(player, "RaceOver", row)
		text = `RACE {GuildConfig.RACE[row].name}`
	elseif action == "Valor" then
		part.valor += amount
		part.given += amount
		part.unsent.valor += amount
		task.spawn(flush, part.id)
		text = `{amount} VALOR`
	elseif action == "Fights" then
		part.fights = 0
		text = "FIGHTS BACK"
	elseif action == "Patrols" then
		for _, patrol in part.patrols do
			patrol.ends = math.min(patrol.ends, math.floor(ArenaClock.now()))
		end
		part.sent, part.boards = {}, 0
		text = "PATROLS BACK"
	elseif action == "Boss" then
		part.dealt += 1
		task.spawn(change, player, part.id, function(guild: Guild, now: number): (any, string?)
			return GuildRules.hit(guild, player.UserId, guild.boss.season, guild.boss.hp, now)
		end)
		text = "THE BOSS LOST A LEVEL"
	else
		return false, "NO SUCH GUILD TOOL"
	end
	PlayerDataService.changed(player)
	return true, text
end

-- Takes a player out of their guild for good (a request to be forgotten). Yields.
function GuildService.forget(id: string, userId: number): boolean
	return GuildStore.forget(store, id, userId)
end

-- Opens the season on this server and its players' screens, once the stores say when it started. The first live server
-- to ask starts season 1. Yields.
local function openSeason()
	local first = GuildStore.seasonOne(store)
	while first == nil and not closing do
		task.wait(GuildConfig.RETRY_AFTER)
		first = GuildStore.seasonOne(store)
	end
	GuildConfig.SEASON_ONE = first
	-- For the screens (GuildMenu).
	workspace:SetAttribute("GuildSeasonOne", first)
	for _, player in Players:GetPlayers() do
		local save = saveOf(player)
		if save then
			refresh(save)
			PlayerDataService.changed(player)
		end
	end
end

function GuildService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Guild") :: RemoteEvent
	-- In Studio the stand-in answers at once.
	task.spawn(openSeason)
	if isStudio then
		GuildSamples.cards(GuildSamples.fill(store), LeaderboardService.store())
	end
	-- MEMBERS shows the leaderboards' card of everyone in the player's guild.
	LeaderboardService.letSee(function(viewer: Player, userId: number): boolean
		local save = saveOf(viewer)
		local guild = if save and save.guild.id ~= "" then GuildStore.kept(store, save.guild.id) else nil
		return guild ~= nil
			and GuildRules.member(guild, viewer.UserId) ~= nil
			and GuildRules.member(guild, userId) ~= nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if typeof(action) ~= "string" or not mayAsk(player) then
			return
		end
		local save = saveOf(player)
		if save == nil then
			if PlayerDataService.get(player) then
				notice(player, "LEAVE ADMIN MODE FIRST")
			end
			return
		elseif FIRST_STEPS[save.tutorial] then
			notice(player, "FINISH YOUR FIRST MISSION FIRST")
			return
		end
		refresh(save)
		if CLAIMS[action] then
			if save.guild.id ~= "" then
				claim(player, save, action, value, extra)
			end
			return
		elseif action == "OpenBag" then
			openBag(player, save, value, extra)
			return
		end
		alone(player, WAITS[action] == true, function()
			if not still(player, save) then
				return
			end
			answer(player, save, action, value, extra)
		end)
	end)

	PlayerDataService.setGuildHandler(onMessage)
	PlayerDataService.onLoaded(function(player: Player, data: SaveData)
		if isTester(player.UserId) then
			-- Their screens are open even while this server doesn't know the season yet.
			player:SetAttribute("GuildTester", true)
		end
		-- A boss fight the last server never finished: what it cost comes back.
		GuildProgress.returnFight(data)
		-- This runs before the save is registered: wait for it.
		task.spawn(function()
			if data.guild.id ~= "" and PlayerDataService.profileOf(player) then
				-- Read anew: this server's copy may be from before they joined.
				local guild, read = GuildStore.get(store, data.guild.id, 0)
				if read and data.guild.id ~= "" and still(player, data) then
					settle(player, data, guild)
				end
			end
			if #data.guild.races > 0 and PlayerDataService.profileOf(player) and still(player, data) then
				settleRaces(player, data)
			end
		end)
	end)
	PlayerDataService.onLeaving(function(player: Player, data: SaveData)
		if data.guild.id ~= "" and saveOf(player) == data then
			local given = { givenBy(player, data, GuildProgress.takeUnsent(data)) }
			task.spawn(tell, data.guild.id, given)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player], busy[player], leaving[player], inLine[player], settling[player] = nil, nil, nil, nil, nil
		named[player], searched[player] = nil, nil
	end)
	-- Every guild with members here hears from this server once a minute, one after the other.
	task.spawn(function()
		while not closing do
			local ids: { [string]: boolean } = {}
			for _, player in Players:GetPlayers() do
				local save = saveOf(player)
				if save and save.guild.id ~= "" then
					ids[save.guild.id] = true
				end
			end
			local gap = GuildConfig.FLUSH / (count(ids) + 1)
			for id in ids do
				task.wait(gap)
				task.spawn(flush, id)
			end
			task.wait(gap)
			for _, player in Players:GetPlayers() do
				local save = saveOf(player)
				if save and #save.guild.races > 0 then
					-- On its own: counting a race can take minutes.
					task.spawn(settleRaces, player, save)
				end
			end
		end
	end)
	game:BindToClose(function()
		closing = true
		local deadline = os.clock() + GuildConfig.CLOSE_WAIT
		while not isStudio and os.clock() < deadline do
			-- The last fights' damage may still wait for its turn in the race.
			GuildStore.finish(store)
			if not GuildStore.isSending(store) then
				break
			end
			task.wait()
		end
	end)
end

return GuildService
