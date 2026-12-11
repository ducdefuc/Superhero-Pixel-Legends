--!strict
-- Rolling a hero's emblem, worked out on the save's plain data so it can be tested on its own. One
-- roll costs one emblem token. Manual rolls replace the hero's emblem directly; ROLL UNTIL passes a
-- `minRarity` target so rolls below the hero's current rarity never downgrade it while hunting the
-- target tier. A Secret is guaranteed after EmblemConfig.PITY_ROLLS rolls without one.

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

-- Rolls `heroId`'s emblem with one token. Returns the emblem rolled and whether the hero now wears
-- it, or nil if it can't roll (a hero the player doesn't own, or no tokens). When `minRarity` is
-- passed (ROLL UNTIL), a roll replaces the current emblem only if the hero has none yet, the roll
-- reaches `minRarity`, or the roll strictly improves the hero's current emblem rarity.
function EmblemRolls.roll(data: SaveData, heroId: string, random: Random, minRarity: string?): (string?, boolean)
	if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or data.emblemTokens < 1 then
		return nil, false
	end
	data.emblemTokens -= 1
	data.emblemPity += 1
	local rarity = if data.emblemPity >= EmblemConfig.PITY_ROLLS and #BY_RARITY.Secret > 0
		then "Secret"
		else pickRarity(random:NextNumber())
	if rarity == "Secret" then
		data.emblemPity = 0
	end
	local choices = BY_RARITY[rarity]
	local emblemId = choices[random:NextInteger(1, #choices)]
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
