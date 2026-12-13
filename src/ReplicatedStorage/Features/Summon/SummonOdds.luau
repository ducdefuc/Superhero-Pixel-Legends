--!strict
-- The standard banner's odds as they are with the heroes in the game, and the rolls themselves.
-- Shared so the server rolls with the same numbers the odds page shows. A rarity with no heroes
-- yet passes its chance on to the rarities that do, in proportion to theirs, so every summon gives
-- a hero; each hero is equally likely within its rarity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)

local SummonOdds = {}

-- Hero ids by rarity, each list sorted by id so rolls don't depend on table order.
function SummonOdds.heroesByRarity(): { [string]: { string } }
	local byRarity: { [string]: { string } } = {}
	for _, rarity in SummonConfig.RARITY_ORDER do
		byRarity[rarity] = {}
	end
	for heroId, definition in HeroDefinitions do
		local list = byRarity[definition.rarity]
		if list then
			table.insert(list, heroId)
		end
	end
	for _, list in byRarity do
		table.sort(list)
	end
	return byRarity
end

-- A banner's odds (SummonConfig.BANNERS; the standard banner's if `banner` is nil or unknown).
local function bannerOdds(banner: string?): { [string]: number }
	local entry = if banner then SummonConfig.BANNERS[banner] else nil
	return if entry then entry.odds else SummonConfig.ODDS
end

-- The chance of each rarity on one summon of `banner`, with the chances of rarities that have no
-- heroes passed on to the others. Rarities with no heroes get 0.
function SummonOdds.rarityOdds(banner: string?): { [string]: number }
	local base = bannerOdds(banner)
	local byRarity = SummonOdds.heroesByRarity()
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

-- The chance of each hero on one summon of `banner`.
function SummonOdds.heroOdds(banner: string?): { [string]: number }
	local byRarity = SummonOdds.heroesByRarity()
	local rarityOdds = SummonOdds.rarityOdds(banner)
	local odds: { [string]: number } = {}
	for rarity, list in byRarity do
		for _, heroId in list do
			odds[heroId] = rarityOdds[rarity] / #list
		end
	end
	return odds
end

-- What the pity counter gives: SummonConfig.PITY_RARITY, or the best rarity below it that has
-- heroes if it has none.
function SummonOdds.pityRarity(): string?
	local byRarity = SummonOdds.heroesByRarity()
	local top = table.find(SummonConfig.RARITY_ORDER, SummonConfig.PITY_RARITY) or #SummonConfig.RARITY_ORDER
	for index = top, 1, -1 do
		local rarity = SummonConfig.RARITY_ORDER[index]
		if #byRarity[rarity] > 0 then
			return rarity
		end
	end
	return nil
end

-- Every hero that can be summoned on a banner, sorted by id, and its chance; worked out once per
-- banner (the heroes don't change while the game runs).
local rollTables: { [string]: { { heroId: string, chance: number } } } = {}

local function getRollTable(banner: string?): { { heroId: string, chance: number } }
	local key = if banner and SummonConfig.BANNERS[banner] then banner else "Standard"
	local cached = rollTables[key]
	if cached then
		return cached
	end
	local made = {}
	for heroId, chance in SummonOdds.heroOdds(key) do
		if chance > 0 then
			table.insert(made, { heroId = heroId, chance = chance })
		end
	end
	table.sort(made, function(a, b)
		return a.heroId < b.heroId
	end)
	rollTables[key] = made
	return made
end

-- One hero, by `banner`'s odds (the standard banner's if nil). With `rarity`, a hero of that
-- rarity. With `exclude`, never one of those heroes (their chances are shared out among the rest);
-- nil if nothing is left.
function SummonOdds.roll(rng: Random, rarity: string?, exclude: { [string]: boolean }?, banner: string?): string?
	local entries = getRollTable(banner)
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
