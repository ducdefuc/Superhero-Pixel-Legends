--!strict
-- The banners' odds as they are with the heroes in the game, and the rolls themselves.
-- Shared so the server rolls with the same numbers the odds page shows. Supports:
-- - Tiers (SummonConfig.BANNERS): Standard (Normal), Gold, Diamond, Infinity.
-- - Pools (SummonConfig.POOL_ORDER):
--   * "Standard": all eligible heroes, equal odds within each rarity, except Mythic: one eligible
--     Mythic is featured, a new one every 20 minutes (never twice in a row), and hitting Mythic
--     gives a 50/50 split between it and another eligible Mythic.
--   * "Event": the limited banner running now (SummonConfig.EVENT_BANNERS). Some rarities have only
--     the event's heroes, with even odds, and may come more often than the tier says, which Rare
--     pays for. The other rarities have every hero, with even odds (no featured Mythic).
-- - `luck` (the 2x RECRUIT LUCK pass and its upgrades, Passes.luckTimes; 1 or nil for none): every function
--   that gives odds or rolls takes it, so the odds page shows what the roll uses.
-- - `opened`: the heroes found elsewhere (HeroDefinitions' `elsewhere`, so on no banner) that this player has in
--   their recruits all the same: the ones they own and the HERO PASS's (SummonOdds.openedFor). Theirs only, so it goes
--   along with `luck`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LimitedEvents = require(ReplicatedStorage.Features.Events.LimitedEvents)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)

type EventBanner = SummonConfig.EventBanner

export type EventState = {
	banner: EventBanner,
	active: boolean,
	remaining: number,
	startsAt: number,
	endsAt: number,
	-- The heroes the banner is about, in its own order.
	heroes: { string },
}

export type FeaturedState = {
	current: string?,
	nextUp: string?,
	remaining: number,
	slot: number,
}

-- Hero ids.
export type Opened = { [string]: boolean }

local SummonOdds = {}

-- Server-synchronized UTC epoch seconds so server and client agree on timers & rotations.
function SummonOdds.now(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	if ok and typeof(t) == "number" and t > 0 then
		return math.floor(t)
	end
	return os.time()
end

-- The LIMITED tab's banner: the latest one that has started (the first one, before any has).
function SummonOdds.eventBanner(now: number?): EventBanner
	local t = now or SummonOdds.now()
	local shown = SummonConfig.EVENT_BANNERS[1]
	for _, banner in SummonConfig.EVENT_BANNERS do
		if t >= LimitedEvents[banner.id].startsAt then
			shown = banner
		end
	end
	return shown
end

-- That banner, whether it's running and how much time is left.
function SummonOdds.eventState(now: number?): EventState
	local t = now or SummonOdds.now()
	local banner = SummonOdds.eventBanner(t)
	local window = LimitedEvents[banner.id]
	local heroes = {}
	for _, rarity in SummonConfig.RARITY_ORDER do
		for _, heroId in banner.only[rarity] or {} do
			if HeroDefinitions[heroId] ~= nil then
				table.insert(heroes, heroId)
			end
		end
	end
	local active = #heroes > 0 and t >= window.startsAt and t < window.endsAt
	return {
		banner = banner,
		active = active,
		remaining = if active then math.max(0, window.endsAt - t) else 0,
		startsAt = window.startsAt,
		endsAt = window.endsAt,
		heroes = heroes,
	}
end

-- Heroes only the running Event banner gives (excluded from Standard/Free).
function SummonOdds.eventExcluded(now: number?): { [string]: boolean }
	local excluded: { [string]: boolean } = {}
	local state = SummonOdds.eventState(now)
	if not state.active or not state.banner.exclusive then
		return excluded
	end
	for _, heroId in state.heroes do
		excluded[heroId] = true
	end
	return excluded
end

-- Sorted list of Mythic heroes eligible for Standard's featured rotation at time `now`.
function SummonOdds.featuredPool(now: number?): { string }
	local excluded = SummonOdds.eventExcluded(now)
	local pool = {}
	for heroId, definition in HeroDefinitions do
		if definition.rarity == SummonConfig.PITY_RARITY and not definition.elsewhere and not excluded[heroId] then
			table.insert(pool, heroId)
		end
	end
	table.sort(pool)
	return pool
end

local function shuffledCycle(cycle: number, pool: { string }): { string }
	local copy = table.clone(pool)
	local rng = Random.new(cycle * 7919 + 1337)
	for index = #copy, 2, -1 do
		local swapIdx = rng:NextInteger(1, index)
		copy[index], copy[swapIdx] = copy[swapIdx], copy[index]
	end
	return copy
end

-- Deterministic hero for rotation slot `slot` from `pool`, guaranteed never to repeat across
-- consecutive slots (even across cycle boundaries).
local function heroForSlot(slot: number, pool: { string }): string?
	local count = #pool
	if count == 0 then
		return nil
	elseif count == 1 then
		return pool[1]
	elseif count == 2 then
		return pool[(slot % 2) + 1]
	end
	local cycle = slot // count
	local pos = (slot % count) + 1
	local order = shuffledCycle(cycle, pool)
	local prevLast = shuffledCycle(cycle - 1, pool)[count]
	if order[1] == prevLast then
		order[1], order[2] = order[2], order[1]
	end
	return order[pos]
end

-- Current featured Mythic, next featured Mythic, and seconds remaining in the 20-minute window.
function SummonOdds.featuredState(now: number?): FeaturedState
	local t = now or SummonOdds.now()
	local interval = SummonConfig.FEATURED.INTERVAL
	local slot = math.floor(t / interval)
	local nextTime = (slot + 1) * interval
	local remaining = math.max(0, nextTime - t)

	local pool = SummonOdds.featuredPool(t)
	local current = heroForSlot(slot, pool)

	local nextPool = SummonOdds.featuredPool(nextTime)
	local nextUp = heroForSlot(slot + 1, nextPool)
	if nextUp == current and #nextPool > 1 then
		local idx = table.find(nextPool, current :: string) or 1
		nextUp = nextPool[(idx % #nextPool) + 1]
	end

	return {
		current = current,
		nextUp = nextUp,
		remaining = remaining,
		slot = slot,
	}
end

-- Hero ids by rarity for `pool` ("Standard" or "Event"), each list sorted by id so rolls don't
-- depend on table order.
function SummonOdds.heroesByRarity(pool: string?, now: number?, opened: Opened?): { [string]: { string } }
	local poolName = pool or "Standard"
	local excluded = SummonOdds.eventExcluded(now)
	local only = if poolName == "Event" then SummonOdds.eventBanner(now).only else {}
	local byRarity: { [string]: { string } } = {}
	for _, rarity in SummonConfig.RARITY_ORDER do
		byRarity[rarity] = {}
	end
	for heroId, definition in HeroDefinitions do
		local list = byRarity[definition.rarity]
		-- One found elsewhere is on no banner until the player has opened him.
		local here = not definition.elsewhere or (opened ~= nil and opened[heroId] == true)
		-- The rarities the event has its own heroes for are filled in below.
		if list and here and not only[definition.rarity] and not excluded[heroId] then
			table.insert(list, heroId)
		end
	end
	for rarity, heroes in only do
		for _, heroId in heroes do
			if HeroDefinitions[heroId] ~= nil then
				table.insert(byRarity[rarity], heroId)
			end
		end
	end
	for _, list in byRarity do
		table.sort(list)
	end
	return byRarity
end

-- A tier's odds (SummonConfig.BANNERS; the standard tier's if `banner` is nil or unknown), with
-- `luck` times the luck (Passes.luckyOdds).
local function bannerOdds(banner: string?, luck: number?): { [string]: number }
	local entry = if banner then SummonConfig.BANNERS[banner] else nil
	local odds = if entry then entry.odds else SummonConfig.ODDS
	return if luck and luck > 1 then Passes.luckyOdds(odds, luck) else odds
end

-- `odds` with the event banner's own rates in them: Rare gives up what they add.
local function boosted(odds: { [string]: number }, boost: { [string]: number }): { [string]: number }
	local result = table.clone(odds)
	for rarity, times in boost do
		local added = math.min(odds[rarity] * (times - 1), result.Rare)
		result[rarity] += added
		result.Rare -= added
	end
	return result
end

-- The chance of each rarity on one summon of tier `banner` and pool `pool`, with the chances of
-- rarities that have no heroes passed on to the others. Rarities with no heroes get 0.
function SummonOdds.rarityOdds(
	banner: string?,
	pool: string?,
	now: number?,
	luck: number?,
	opened: Opened?
): { [string]: number }
	local base = bannerOdds(banner, luck)
	if pool == "Event" then
		base = boosted(base, SummonOdds.eventBanner(now).boost)
	end
	local byRarity = SummonOdds.heroesByRarity(pool, now, opened)
	local filled = 0
	for _, rarity in SummonConfig.RARITY_ORDER do
		if #byRarity[rarity] > 0 then
			filled += base[rarity]
		end
	end
	local odds: { [string]: number } = {}
	for _, rarity in SummonConfig.RARITY_ORDER do
		odds[rarity] = if #byRarity[rarity] > 0 and filled > 0 then base[rarity] / filled else 0
	end
	return odds
end

-- The chance of each hero on one summon of tier `banner` and pool `pool`.
function SummonOdds.heroOdds(
	banner: string?,
	pool: string?,
	now: number?,
	luck: number?,
	opened: Opened?
): { [string]: number }
	local poolName = pool or "Standard"
	local byRarity = SummonOdds.heroesByRarity(poolName, now, opened)
	local rarityOdds = SummonOdds.rarityOdds(banner, poolName, now, luck, opened)
	local odds: { [string]: number } = {}
	local featuredId = if poolName == "Standard" then SummonOdds.featuredState(now).current else nil

	for rarity, list in byRarity do
		local count = #list
		if count == 0 then
			continue
		end
		if rarity == SummonConfig.PITY_RARITY and featuredId and count > 1 then
			local hasFeatured = table.find(list, featuredId) ~= nil
			if hasFeatured then
				local rateUp = SummonConfig.FEATURED.RATE_UP_CHANCE
				local otherShare = (1 - rateUp) / (count - 1)
				for _, heroId in list do
					odds[heroId] = rarityOdds[rarity] * (if heroId == featuredId then rateUp else otherShare)
				end
				continue
			end
		end
		for _, heroId in list do
			odds[heroId] = rarityOdds[rarity] / count
		end
	end
	return odds
end

-- What the pity counter gives: SummonConfig.PITY_RARITY, or the best rarity below it that has
-- heroes if it has none.
function SummonOdds.pityRarity(pool: string?, now: number?): string?
	local byRarity = SummonOdds.heroesByRarity(pool, now)
	local top = table.find(SummonConfig.RARITY_ORDER, SummonConfig.PITY_RARITY) or #SummonConfig.RARITY_ORDER
	for index = top, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		if #byRarity[rarity] > 0 then
			return rarity
		end
	end
	return nil
end

-- The heroes found elsewhere that are in this player's recruits: the ones on their roster (a sealed copy in the BAG
-- doesn't count until it's used), and those of the passes they bought. `player`: their save, or their view.
function SummonOdds.openedFor(player: {
	heroes: { [string]: PlayerDataTypes.HeroSave },
	heroPass: PlayerDataTypes.HeroPassSave,
}): Opened
	local opened = HeroPassRules.opened(player.heroPass)
	for heroId in player.heroes do
		local definition = HeroDefinitions[heroId]
		if definition and definition.elsewhere then
			opened[heroId] = true
		end
	end
	return opened
end

-- Which heroes are opened, in one word: what's kept for one player isn't used for another.
function SummonOdds.openedKey(opened: Opened?): string
	local ids = {}
	for heroId, on in opened or {} do
		if on then
			table.insert(ids, heroId)
		end
	end
	table.sort(ids)
	return table.concat(ids, "+")
end

-- Every hero that can be summoned on a (tier, pool, rotation) state, sorted by id, and its chance.
local rollTables: { [string]: { { heroId: string, chance: number } } } = {}

local function getRollTable(
	banner: string?,
	pool: string?,
	now: number?,
	luck: number?,
	opened: Opened?
): { { heroId: string, chance: number } }
	local tierKey = if banner and SummonConfig.BANNERS[banner] then banner else "Standard"
	local poolKey = if pool and table.find(SummonConfig.POOL_ORDER, pool) then pool else "Standard"
	local event = SummonOdds.eventState(now)
	local featuredId = if poolKey == "Standard" then (SummonOdds.featuredState(now).current or "") else ""
	-- Two banners can both be active either side of a second, so the table is kept by banner.
	local eventKey = `{event.banner.id}{if event.active then "" else "Ended"}`
	local cacheKey = `{tierKey}:{poolKey}:{eventKey}:{featuredId}:{luck or 1}:{SummonOdds.openedKey(opened)}`

	local cached = rollTables[cacheKey]
	if cached then
		return cached
	end
	local made = {}
	for heroId, chance in SummonOdds.heroOdds(tierKey, poolKey, now, luck, opened) do
		if chance > 0 then
			table.insert(made, { heroId = heroId, chance = chance })
		end
	end
	table.sort(made, function(a, b)
		return a.heroId < b.heroId
	end)
	rollTables[cacheKey] = made
	return made
end

-- One hero, by tier `banner` and pool `pool`'s odds (Standard/Standard if nil). With `rarity`, a
-- hero of that rarity (preserving Standard's featured 50/50 and Event's even split). With
-- `exclude`, never one of those heroes (their chances are shared out among the rest); nil if nothing
-- is left.
function SummonOdds.roll(
	rng: Random,
	rarity: string?,
	exclude: { [string]: boolean }?,
	banner: string?,
	pool: string?,
	now: number?,
	luck: number?,
	opened: Opened?
): string?
	local entries = getRollTable(banner, pool, now, luck, opened)
	if rarity == nil and exclude == nil then
		local pick = rng:NextNumber()
		for _, entry in entries do
			pick -= entry.chance
			if pick < 0 then
				return entry.heroId
			end
		end
		local last = entries[#entries]
		return if last then last.heroId else nil
	end
	local total = 0
	local candidates = {}
	for _, entry in entries do
		if
			(rarity == nil or HeroDefinitions[entry.heroId].rarity == rarity)
			and not (exclude and exclude[entry.heroId])
		then
			table.insert(candidates, entry)
			total += entry.chance
		end
	end
	if #candidates == 0 then
		return nil
	end
	local pick = rng:NextNumber() * total
	for _, entry in candidates do
		pick -= entry.chance
		if pick < 0 then
			return entry.heroId
		end
	end
	return candidates[#candidates].heroId
end

return SummonOdds
