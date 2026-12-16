--!strict
-- The banners' odds as they are with the heroes in the game, and the rolls themselves.
-- Shared so the server rolls with the same numbers the odds page shows. Supports:
-- - Tiers (SummonConfig.BANNERS): Standard (Normal), Gold, Diamond.
-- - Pools (SummonConfig.POOL_ORDER):
--   * "Standard": all eligible heroes, equal odds within each rarity.
--   * "Featured": rotates one eligible Mythic every 20 minutes (never twice in a row); hitting
--     Mythic gives a 50/50 split between the featured Mythic and another eligible Mythic.
--   * "Event": 2-week limited dual-Mythic banner; hitting Mythic gives a 50/50 split between the
--     two event Mythics, which are excluded from all other pools until the event ends.
-- - `lucky` (the 2x RECRUIT LUCK pass, Passes.luckyOdds): every function that gives odds or rolls
--   takes it last, so the odds page shows what the roll uses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)

export type EventState = {
	active: boolean,
	remaining: number,
	startsAt: number,
	endsAt: number,
	heroes: { string },
}

export type FeaturedState = {
	current: string?,
	nextUp: string?,
	remaining: number,
	slot: number,
}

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

-- Whether the 2-week limited Event banner is currently running and how much time is left.
function SummonOdds.eventState(now: number?): EventState
	local t = now or SummonOdds.now()
	local cfg = SummonConfig.EVENT_BANNER
	local startsAt = cfg.startTime
	local endsAt = startsAt + cfg.duration
	local heroes = {}
	for _, heroId in cfg.heroes do
		if HeroDefinitions[heroId] ~= nil then
			table.insert(heroes, heroId)
		end
	end
	local active = #heroes > 0 and t >= startsAt and t < endsAt
	local remaining = if active then math.max(0, endsAt - t) else 0
	return {
		active = active,
		remaining = remaining,
		startsAt = startsAt,
		endsAt = endsAt,
		heroes = heroes,
	}
end

-- Heroes currently locked exclusively to the Event banner (excluded from Standard/Featured/Free).
function SummonOdds.eventExcluded(now: number?): { [string]: boolean }
	local excluded: { [string]: boolean } = {}
	if not SummonConfig.EVENT_BANNER.exclusive then
		return excluded
	end
	local state = SummonOdds.eventState(now)
	if not state.active then
		return excluded
	end
	for _, heroId in state.heroes do
		excluded[heroId] = true
	end
	return excluded
end

-- Sorted list of Mythic heroes eligible for the rotating Featured banner at time `now`.
function SummonOdds.featuredPool(now: number?): { string }
	local excluded = SummonOdds.eventExcluded(now)
	local pool = {}
	for heroId, definition in HeroDefinitions do
		if definition.rarity == SummonConfig.PITY_RARITY and not excluded[heroId] then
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

-- Hero ids by rarity for `pool` ("Standard", "Featured", or "Event"), each list sorted by id so
-- rolls don't depend on table order.
function SummonOdds.heroesByRarity(pool: string?, now: number?): { [string]: { string } }
	local poolName = pool or "Standard"
	local excluded = SummonOdds.eventExcluded(now)
	local byRarity: { [string]: { string } } = {}
	for _, rarity in SummonConfig.RARITY_ORDER do
		byRarity[rarity] = {}
	end
	for heroId, definition in HeroDefinitions do
		local list = byRarity[definition.rarity]
		if list then
			if poolName == "Event" and definition.rarity == SummonConfig.PITY_RARITY then
				-- Event Mythics are populated strictly from EVENT_BANNER.heroes below.
				continue
			end
			if not excluded[heroId] then
				table.insert(list, heroId)
			end
		end
	end
	if poolName == "Event" then
		local mythics = byRarity[SummonConfig.PITY_RARITY]
		if mythics then
			for _, heroId in SummonConfig.EVENT_BANNER.heroes do
				if HeroDefinitions[heroId] ~= nil then
					table.insert(mythics, heroId)
				end
			end
		end
	end
	for _, list in byRarity do
		table.sort(list)
	end
	return byRarity
end

-- A tier's odds (SummonConfig.BANNERS; the standard tier's if `banner` is nil or unknown), with
-- 2x RECRUIT LUCK if `lucky`.
local function bannerOdds(banner: string?, lucky: boolean?): { [string]: number }
	local entry = if banner then SummonConfig.BANNERS[banner] else nil
	local odds = if entry then entry.odds else SummonConfig.ODDS
	return if lucky then Passes.luckyOdds(odds) else odds
end

-- The chance of each rarity on one summon of tier `banner` and pool `pool`, with the chances of
-- rarities that have no heroes passed on to the others. Rarities with no heroes get 0.
function SummonOdds.rarityOdds(banner: string?, pool: string?, now: number?, lucky: boolean?): { [string]: number }
	local base = bannerOdds(banner, lucky)
	local byRarity = SummonOdds.heroesByRarity(pool, now)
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
function SummonOdds.heroOdds(banner: string?, pool: string?, now: number?, lucky: boolean?): { [string]: number }
	local poolName = pool or "Standard"
	local byRarity = SummonOdds.heroesByRarity(poolName, now)
	local rarityOdds = SummonOdds.rarityOdds(banner, poolName, now, lucky)
	local odds: { [string]: number } = {}
	local featuredId = if poolName == "Featured" then SummonOdds.featuredState(now).current else nil

	for rarity, list in byRarity do
		local count = #list
		if count == 0 then
			continue
		end
		if poolName == "Featured" and rarity == SummonConfig.PITY_RARITY and featuredId and count > 1 then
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

-- Every hero that can be summoned on a (tier, pool, rotation) state, sorted by id, and its chance.
local rollTables: { [string]: { { heroId: string, chance: number } } } = {}

local function getRollTable(
	banner: string?,
	pool: string?,
	now: number?,
	lucky: boolean?
): { { heroId: string, chance: number } }
	local tierKey = if banner and SummonConfig.BANNERS[banner] then banner else "Standard"
	local poolKey = if pool and table.find(SummonConfig.POOL_ORDER, pool) then pool else "Standard"
	local eventActive = SummonOdds.eventState(now).active
	local featuredId = if poolKey == "Featured" then (SummonOdds.featuredState(now).current or "") else ""
	local cacheKey = `{tierKey}:{poolKey}:{if eventActive then "1" else "0"}:{featuredId}:{if lucky then "L" else ""}`

	local cached = rollTables[cacheKey]
	if cached then
		return cached
	end
	local made = {}
	for heroId, chance in SummonOdds.heroOdds(tierKey, poolKey, now, lucky) do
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
-- hero of that rarity (preserving Featured 50/50 and Event 50/50 splits on Mythic). With `exclude`,
-- never one of those heroes (their chances are shared out among the rest); nil if nothing is left.
function SummonOdds.roll(
	rng: Random,
	rarity: string?,
	exclude: { [string]: boolean }?,
	banner: string?,
	pool: string?,
	now: number?,
	lucky: boolean?
): string?
	local entries = getRollTable(banner, pool, now, lucky)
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
