--!strict
-- The arena in a player's save (docs/ARENA.md): tickets, points and ranks, what a fight pays, rank rewards,
-- the Monday chest, the token shop, attacks on their defense, and a season's end. All of it is worked out on
-- plain save data with the time given, so tests can run a whole season. ArenaService asks for it.
-- (Progress uses this module, so its giveSkinItem comes in as `giveSkin`.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type ArenaSave = PlayerDataTypes.ArenaSave
type ArenaView = PlayerDataTypes.ArenaView
type ArenaAttack = PlayerDataTypes.ArenaAttack
type Prize = ArenaConfig.Prize
type Tier = ArenaConfig.Tier
type GiveSkin = (data: SaveData, skinId: string) -> ()

-- What a fight changed, for its result.
export type Outcome = {
	-- Points and tokens gained (points below 0 for a loss).
	points: number,
	tokens: number,
	-- The points and rank before and after.
	before: number,
	after: number,
	rankBefore: number,
	rank: number,
}

local ArenaProgress = {}

-- Whether a season's skin isn't in the game yet: the screens show a black shape for it.
local function isPlaceholder(skinId: string): boolean
	return SkinDefinitions[skinId] == nil
end

-- Puts a prize in the save. A skin goes into the BAG sealed, or is owed until its art is in the game.
local function give(data: SaveData, prize: Prize, giveSkin: GiveSkin)
	data.arena.tokens += prize.tokens or 0
	data.mythicTokens += prize.mythicTokens or 0
	data.luckyRecruits += prize.luckyRecruits or 0
	data.eggs += prize.eggs or 0
	data.gems += prize.gems or 0
	GemFlow.note(data, "Gems", prize.gems or 0, "Arena")
	data.ore += prize.ore or 0
	data.emblemTokens += prize.emblemTokens or 0
	data.scrolls.large += prize.largeScrolls or 0
	if prize.skin and isPlaceholder(prize.skin) then
		table.insert(data.arena.owedSkins, prize.skin)
	elseif prize.skin then
		giveSkin(data, prize.skin)
	end
end

-- A rank's reward in this season: CHALLENGER's has the season's skin.
function ArenaProgress.rankPrize(place: number, season: number): Prize
	local prize = table.clone(ArenaRules.rankAt(place).reward)
	if place == #ArenaConfig.RANKS then
		prize.skin = ArenaRules.skin(season)
	end
	return prize
end

-- Whether a rank's reward has to wait: its skin's art isn't in the game yet.
local function waitsForSkin(place: number, season: number): boolean
	local skin = ArenaProgress.rankPrize(place, season).skin
	return skin ~= nil and isPlaceholder(skin)
end

local function newWeek(data: SaveData, week: number, giveSkin: GiveSkin)
	local arena = data.arena
	if arena.weekFights >= ArenaConfig.CHEST_FIGHTS then
		if arena.chest > 0 then
			-- The last one wasn't opened: it's paid now, so nobody loses a week.
			give(data, ArenaRules.rankAt(arena.chest).chest, giveSkin)
		end
		arena.chest = arena.rank
	end
	arena.week = week
	arena.weekFights = 0
	arena.stock = {}
end

-- The save's season is over: what wasn't claimed is paid, its rank becomes the title, and the new season
-- starts on the first rank with 0 points.
local function newSeason(data: SaveData, season: number, giveSkin: GiveSkin)
	local arena = data.arena
	local old = arena.season
	if old ~= 0 and (old < 0) ~= (season < 0) then
		-- Season 1 begins: nothing of a test season counts, but the teams stay as they were set.
		local fresh = ArenaRules.newSave()
		fresh.attack, fresh.defense = arena.attack, arena.defense
		fresh.week = arena.week
		fresh.fighting = arena.fighting
		data.arena = fresh
	elseif old ~= 0 then
		local before = arena.tokens
		if arena.fights > 0 then
			for place = 1, arena.rank do
				if not arena.claimed[ArenaRules.rankAt(place).id] then
					give(data, ArenaProgress.rankPrize(place, old), giveSkin)
				end
			end
			arena.ended = { season = old, rank = arena.rank, points = arena.points, tokens = arena.tokens - before }
			arena.title = { season = old, rank = arena.rank }
		else
			arena.title = nil
		end
		arena.rank, arena.points = 1, 0
		arena.losses, arena.fights, arena.wins = 0, 0, 0
		arena.claimed, arena.bought = {}, {}
		arena.rivals, arena.recent = {}, {}
		arena.refreshedAt = 0
	end
	data.arena.season = season
end

-- Brings the save up to `now`: a new day, week or season, and skins whose art arrived. The week goes first, so a
-- season's last chest still counts its rank.
function ArenaProgress.refresh(data: SaveData, now: number, giveSkin: GiveSkin): ArenaRules.Clock
	local clock = ArenaRules.clock(now)
	-- Only forward: two servers' clocks a moment apart mustn't turn the same midnight twice.
	if clock.absoluteWeek > data.arena.week then
		newWeek(data, clock.absoluteWeek, giveSkin)
	end
	local season = data.arena.season
	if season == 0 or (season < 0 and clock.open) or math.abs(clock.season) > math.abs(season) then
		newSeason(data, clock.season, giveSkin)
	end
	local arena = data.arena
	local today = RewardsConfig.dayOf(now)
	if today > arena.day then
		arena.day, arena.holds, arena.revenges = today, 0, 0
	end
	for index = #arena.owedSkins, 1, -1 do
		local skinId = arena.owedSkins[index]
		if not isPlaceholder(skinId) then
			table.remove(arena.owedSkins, index)
			giveSkin(data, skinId)
		end
	end
	return clock
end

-- Whether the season's ladder has them: everyone starts at 0, so only once they fought or have points.
function ArenaProgress.listed(data: SaveData): boolean
	return data.arena.fights > 0 or data.arena.points > 0
end

-- Starts a fight: takes a ticket (a bought one or the event's once their own are gone), or with `revenge` today's free one.
-- Returns why it can't, or nil.
function ArenaProgress.begin(data: SaveData, revenge: boolean, now: number): string?
	local arena = data.arena
	if arena.fighting ~= "" then
		return "FINISH YOUR FIGHT FIRST"
	end
	if revenge then
		if arena.revenges >= ArenaConfig.REVENGES_A_DAY then
			return "YOUR NEXT REVENGE IS TOMORROW"
		end
		arena.revenges += 1
		arena.fighting = "Revenge"
		return nil
	end
	local held, nextAt = ArenaRules.tickets(arena.tickets, arena.ticketAt, now)
	if held < 1 then
		if data.arenaTickets < 1 then
			return "NO TICKETS LEFT"
		end
		data.arenaTickets -= 1
		arena.fighting = "Extra"
		return nil
	end
	arena.tickets = held - 1
	-- The one on its way keeps its time.
	arena.ticketAt = if nextAt then nextAt - ArenaConfig.TICKET_SECONDS else now
	arena.fighting = "Ticket"
	return nil
end

-- Gives back what a fight that never ended cost (the server went down, or the fight broke). Returns whether
-- there was one.
function ArenaProgress.giveBack(data: SaveData): boolean
	local arena = data.arena
	if arena.fighting == "" then
		return false
	elseif arena.fighting == "Ticket" then
		arena.tickets = math.min(arena.tickets + 1, ArenaConfig.TICKETS)
	elseif arena.fighting == "Extra" then
		data.arenaTickets += 1
	else
		arena.revenges = math.max(arena.revenges - 1, 0)
	end
	arena.fighting = ""
	return true
end

-- A fight's end. `userId` is the player fought; `revengeOf` the log's attack it answers.
function ArenaProgress.finish(data: SaveData, won: boolean, tier: Tier, userId: number, revengeOf: string?): Outcome
	local arena = data.arena
	local before, rankBefore, points = arena.points, arena.rank, arena.points
	points = ArenaRules.pointsAfter(points, arena.rank, won, tier)
	local tokens = if won then ArenaConfig.RULES[tier].tokens else ArenaConfig.LOSS_TOKENS
	arena.points = points
	arena.rank = math.max(arena.rank, ArenaRules.rankFor(points))
	arena.tokens += tokens
	arena.fights += 1
	arena.weekFights += 1
	arena.wins += if won then 1 else 0
	arena.losses = if won then 0 else arena.losses + 1
	arena.fighting = ""
	if revengeOf then
		for _, attack in arena.log do
			if attack.id == revengeOf then
				attack.revenged = true
			end
		end
	else
		arena.rivals = {}
	end
	table.insert(arena.recent, 1, userId)
	while #arena.recent > ArenaConfig.RECENT do
		table.remove(arena.recent)
	end
	return {
		points = points - before,
		tokens = tokens,
		before = before,
		after = points,
		rankBefore = rankBefore,
		rank = arena.rank,
	}
end

-- Someone attacked the player's defense team. Holding it pays, a few times a day. Returns whether it's new: a
-- message can come twice.
function ArenaProgress.attacked(data: SaveData, value: unknown): ArenaAttack?
	local arena = data.arena
	local attack = ArenaRules.cleanAttack(value)
	if attack == nil then
		return nil
	end
	for _, known in arena.log do
		if known.id == attack.id then
			return nil
		end
	end
	attack.revenged = false
	attack.tokens = 0
	if attack.held and arena.holds < ArenaConfig.HOLDS_A_DAY then
		arena.holds += 1
		attack.tokens = ArenaConfig.HOLD_TOKENS
		arena.tokens += attack.tokens
	end
	table.insert(arena.log, 1, attack)
	while #arena.log > ArenaConfig.LOG_SIZE do
		table.remove(arena.log)
	end
	return attack
end

-- Claims a rank's reward (`id`: anything a client sent). Returns it, or nil and why not.
function ArenaProgress.claimRank(data: SaveData, id: unknown, giveSkin: GiveSkin): (Prize?, string)
	local arena = data.arena
	for place, rank in ArenaConfig.RANKS do
		if rank.id == id then
			if place > arena.rank then
				return nil, `REACH {rank.name} FIRST`
			elseif arena.claimed[rank.id] then
				return nil, "ALREADY CLAIMED"
			elseif waitsForSkin(place, arena.season) then
				return nil, "THE SKIN ISN'T HERE YET. IT WAITS FOR YOU"
			end
			local prize = ArenaProgress.rankPrize(place, arena.season)
			arena.claimed[rank.id] = true
			give(data, prize, giveSkin)
			return prize, ""
		end
	end
	return nil, "THAT CAN'T BE CLAIMED"
end

-- Opens the waiting Monday chest. Returns what was in it, or nil and why not.
function ArenaProgress.claimChest(data: SaveData, giveSkin: GiveSkin): (Prize?, string)
	local arena = data.arena
	if arena.chest == 0 then
		return nil, "NO CHEST WAITING"
	end
	local prize = ArenaRules.rankAt(arena.chest).chest
	arena.chest = 0
	give(data, prize, giveSkin)
	return prize, ""
end

-- Buys something in the token shop (`id`: anything a client sent). Returns it, or nil and why not.
function ArenaProgress.buy(data: SaveData, id: unknown, giveSkin: GiveSkin): (ArenaConfig.Item?, string)
	local arena = data.arena
	for _, item in ArenaConfig.SHOP do
		if item.id == id then
			local counts = if item.weekly then arena.stock else arena.bought
			local count = counts[item.id] or 0
			if count >= item.limit then
				return nil, if item.weekly then "SOLD OUT UNTIL MONDAY" else "SOLD OUT UNTIL NEXT SEASON"
			elseif arena.tokens < item.cost then
				return nil, "NOT ENOUGH ARENA TOKENS"
			end
			arena.tokens -= item.cost
			counts[item.id] = count + 1
			give(data, item.prize, giveSkin)
			return item, ""
		end
	end
	return nil, "THAT ISN'T IN THE SHOP"
end

-- Sets the ATTACK or DEFENSE team (`places`: anything a client sent). Returns whether it did: a team needs a
-- hero the save has.
function ArenaProgress.setTeam(data: SaveData, kind: unknown, places: unknown): boolean
	local team = ArenaRules.cleanTeam(places, data.heroes)
	if #team == 0 then
		return false
	elseif kind == "Attack" then
		data.arena.attack = team
	elseif kind == "Defense" then
		data.arena.defense = team
	else
		return false
	end
	return true
end

-- The team that attacks or defends: the one picked for it, or the main team. Heroes the save lost since
-- (a sealed copy sold, a hero out of the game) leave their place open.
function ArenaProgress.teamOf(data: SaveData, kind: "Attack" | "Defense"): { string }
	local picked = if kind == "Attack" then data.arena.attack else data.arena.defense
	local team = ArenaRules.cleanTeam(picked, data.heroes)
	return if #team > 0 then team else ArenaRules.cleanTeam(data.team, data.heroes)
end

function ArenaProgress.view(data: SaveData, now: number, giveSkin: GiveSkin): ArenaView
	ArenaProgress.refresh(data, now, giveSkin)
	local arena = data.arena
	local claimable = arena.chest > 0
	for place = 1, arena.rank do
		if not arena.claimed[ArenaRules.rankAt(place).id] and not waitsForSkin(place, arena.season) then
			claimable = true
		end
	end
	return {
		season = arena.season,
		points = arena.points,
		rank = arena.rank,
		tokens = arena.tokens,
		tickets = arena.tickets,
		ticketAt = arena.ticketAt,
		losses = arena.losses,
		fights = arena.fights,
		wins = arena.wins,
		week = arena.week,
		weekFights = arena.weekFights,
		stock = table.clone(arena.stock),
		chest = arena.chest,
		claimed = table.clone(arena.claimed),
		bought = table.clone(arena.bought),
		attack = ArenaProgress.teamOf(data, "Attack"),
		defense = ArenaProgress.teamOf(data, "Defense"),
		refreshedAt = arena.refreshedAt,
		log = table.clone(arena.log),
		logSeen = arena.logSeen,
		day = arena.day,
		holds = arena.holds,
		revenges = arena.revenges,
		ended = arena.ended,
		title = arena.title,
		claimable = claimable,
	}
end

return ArenaProgress
