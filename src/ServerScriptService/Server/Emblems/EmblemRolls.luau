--!strict
-- Rolling a hero's emblem, worked out on the save's plain data so it can be tested on its own. One
-- roll costs one emblem token. Manual rolls replace the hero's emblem directly; ROLL UNTIL passes a
-- `minRarity` target so rolls below the hero's current rarity never downgrade it while hunting the
-- target tier. A Secret is guaranteed after EmblemConfig.PITY_ROLLS rolls without one. INSTANT
-- CREST ROLL (the Instant Emblem Roll pass) rolls many at once and keeps the best (`instant`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)

type SaveData = PlayerDataTypes.SaveData

local EmblemRolls = {}

local BY_RARITY = EmblemStats.byRarity()
local RARITY_RANK: { [string]: number } = {}
for index, rarity in EmblemConfig.RARITIES do
	RARITY_RANK[rarity] = index
end

-- A rarity by EmblemConfig.ODDS, from a number from 0 to 1. Rarities without emblems are skipped.
local function pickRarity(roll: number): string
	local total = 0
	for _, rarity in EmblemConfig.RARITIES do
		if #BY_RARITY[rarity] > 0 then
			total += EmblemConfig.ODDS[rarity]
		end
	end
	local at = roll * total
	local last = "Rare"
	for _, rarity in EmblemConfig.RARITIES do
		if #BY_RARITY[rarity] > 0 then
			last = rarity
			at -= EmblemConfig.ODDS[rarity]
			if at < 0 then
				return rarity
			end
		end
	end
	return last
end

-- Spends one token on one roll (the Secret pity counted): the emblem and its rarity.
local function rollOne(data: SaveData, random: Random): (string, string)
	data.emblemTokens -= 1
	data.emblemPity += 1
	local rarity = if data.emblemPity >= EmblemConfig.PITY_ROLLS and #BY_RARITY.Secret > 0
		then "Secret"
		else pickRarity(random:NextNumber())
	if rarity == "Secret" then
		data.emblemPity = 0
	end
	local choices = BY_RARITY[rarity]
	return choices[random:NextInteger(1, #choices)], rarity
end

-- Rolls `heroId`'s emblem with one token. Returns the emblem rolled and whether the hero now wears
-- it, or nil if it can't roll (a hero the player doesn't own, or no tokens). When `minRarity` is
-- passed (ROLL UNTIL), a roll replaces the current emblem only if the hero has none yet, the roll
-- reaches `minRarity`, or the roll strictly improves the hero's current emblem rarity.
function EmblemRolls.roll(data: SaveData, heroId: string, random: Random, minRarity: string?): (string?, boolean)
	if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or data.emblemTokens < 1 then
		return nil, false
	end
	local emblemId, rarity = rollOne(data, random)
	local currentId = data.emblems[heroId]
	local kept = true
	if currentId ~= nil and minRarity and RARITY_RANK[minRarity] then
		local rolledRank = RARITY_RANK[rarity] or 0
		local currentDef = EmblemDefinitions[currentId]
		local currentRank = if currentDef then RARITY_RANK[currentDef.rarity] or 0 else 0
		kept = rolledRank >= RARITY_RANK[minRarity] or rolledRank > currentRank
	end
	if kept then
		data.emblems[heroId] = emblemId
	end
	return emblemId, kept
end

-- The result of an INSTANT CREST ROLL.
export type InstantResult = {
	-- The best emblem rolled (the rarest; the first of its rarity) and whether the hero now wears it
	-- (it beat the hero's emblem's rarity, or the hero had none).
	best: string,
	kept: boolean,
	rolls: number,
	secrets: number,
}

-- INSTANT CREST ROLL: `count` rolls of `heroId`'s emblem at once (as many as the tokens allow),
-- each with its token and the Secret pity. The best one rolled replaces the hero's emblem only if
-- it's rarer. Nil, and nothing is spent, if it can't roll.
function EmblemRolls.instant(data: SaveData, heroId: string, count: number, random: Random): InstantResult?
	local rolls = math.min(math.floor(count), data.emblemTokens)
	if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or rolls < 1 then
		return nil
	end
	local best, bestRank, secrets = "", 0, 0
	for _ = 1, rolls do
		local emblemId, rarity = rollOne(data, random)
		local rank = RARITY_RANK[rarity] or 0
		if rank > bestRank then
			best, bestRank = emblemId, rank
		end
		if rarity == "Secret" then
			secrets += 1
		end
	end
	local currentId = data.emblems[heroId]
	local currentDef = if currentId then EmblemDefinitions[currentId] else nil
	local currentRank = if currentDef then RARITY_RANK[currentDef.rarity] or 0 else 0
	local kept = currentId == nil or bestRank > currentRank
	if kept then
		data.emblems[heroId] = best
	end
	return { best = best, kept = kept, rolls = rolls, secrets = secrets }
end

-- Ticks AUTO SKIP's rarities: `rarities` is the full list ticked. Unknown rarities are left out.
function EmblemRolls.setSkip(data: SaveData, rarities: { string })
	local skip: { string } = {}
	for _, rarity in rarities do
		if table.find(EmblemConfig.RARITIES, rarity) and not table.find(skip, rarity) then
			table.insert(skip, rarity)
		end
	end
	data.emblemSkip = skip
end

return EmblemRolls
