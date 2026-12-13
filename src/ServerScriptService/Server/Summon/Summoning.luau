--!strict
-- Summons, worked out on plain save data (no Roblox instances) so they can be tested on their own:
-- paying for an x1 or x10, the free recruits, the pity counter, duplicates and the summon log. The
-- rolls themselves are SummonOdds'.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local SummonOdds = require(ReplicatedStorage.Features.Summon.SummonOdds)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local Progress = require(script.Parent.Parent.PlayerData.Progress)

type SaveData = PlayerDataTypes.SaveData
type SummonResult = SummonTypes.SummonResult

local Summoning = {}

-- Gives the player the hero: new to the collection, a grade, or sold for gems at the top grade.
local function give(data: SaveData, heroId: string, pity: boolean): SummonResult
	local hero = data.heroes[heroId]
	if hero == nil then
		data.heroes[heroId] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
		return { heroId = heroId, outcome = "New", grade = 0, pity = pity }
	elseif hero.grade < SummonConfig.MAX_GRADE then
		hero.grade += 1
		return { heroId = heroId, outcome = "Grade", grade = hero.grade, pity = pity }
	end
	data.gems += SummonConfig.SOLD_GEMS
	return { heroId = heroId, outcome = "Sold", grade = hero.grade, pity = pity }
end

-- One summon on `banner` (the standard one if nil): counts it toward pity (the banner's pity per
-- pull), rolls (a Mythic if pity is full: SummonOdds.pityRarity) and gives the hero. With
-- `exclude`, never one of those heroes, unless nothing else is left.
local function summonOne(data: SaveData, rng: Random, exclude: { [string]: boolean }?, banner: string?): SummonResult?
	local step = if banner and SummonConfig.BANNERS[banner] then SummonConfig.BANNERS[banner].pity else 1
	data.pity += step
	local pity = data.pity >= SummonConfig.PITY_SUMMONS
	local rarity = if pity then SummonOdds.pityRarity() else nil
	local heroId = SummonOdds.roll(rng, rarity, exclude, banner)
		or SummonOdds.roll(rng, rarity, nil, banner)
		or SummonOdds.roll(rng)
	if heroId == nil then
		-- No heroes in the game at all.
		data.pity -= step
		return nil
	end
	if pity or HeroDefinitions[heroId].rarity == SummonConfig.PITY_RARITY then
		data.pity = 0
	end
	return give(data, heroId, pity)
end

local function log(data: SaveData, kind: string, gems: number, results: { SummonResult })
	local heroes = {}
	local outcomes = {}
	for _, result in results do
		table.insert(heroes, result.heroId)
		table.insert(outcomes, result.outcome)
	end
	table.insert(data.summonLog, { time = os.time(), kind = kind, gems = gems, heroes = heroes, outcomes = outcomes })
	while #data.summonLog > SummonConfig.LOG_LENGTH do
		table.remove(data.summonLog, 1)
	end
end

-- Summons `count` heroes (SummonConfig.COUNTS: 1, 10 or 50) on `banner` (SummonConfig.BANNERS;
-- Standard if nil) for gems. Nil, and nothing changes, if the player can't pay or hasn't taken
-- their free recruits yet.
function Summoning.summon(data: SaveData, count: number, rng: Random, banner: string?): { SummonResult }?
	local name = banner or "Standard"
	local entry = SummonConfig.BANNERS[name]
	if entry == nil or not table.find(SummonConfig.COUNTS, count) then
		return nil
	end
	local cost = entry.cost * count
	if data.gems < cost or not data.starterGiven then
		return nil
	end
	data.gems -= cost
	local results = {}
	for _ = 1, count do
		local result = summonOne(data, rng, nil, name)
		if result then
			table.insert(results, result)
		end
	end
	log(data, if name == "Standard" then `x{count}` else `{name} x{count}`, cost, results)
	return results
end

-- A new player's free recruits: FREE_RECRUITS summons, at least FREE_RECRUITS_DIFFERENT of them
-- different heroes (when a summon is needed for that, it skips heroes they already got), and the
-- best of them become the team. Once per save; nil after that.
function Summoning.freeRecruits(data: SaveData, rng: Random): { SummonResult }?
	if data.starterGiven then
		return nil
	end
	data.starterGiven = true
	local results = {}
	for index = 1, SummonConfig.FREE_RECRUITS do
		local different = 0
		for _ in data.heroes do
			different += 1
		end
		local left = SummonConfig.FREE_RECRUITS - index + 1
		local mustBeNew = SummonConfig.FREE_RECRUITS_DIFFERENT - different >= left
		local exclude: { [string]: boolean }? = nil
		if mustBeNew then
			local owned: { [string]: boolean } = {}
			for heroId in data.heroes do
				owned[heroId] = true
			end
			exclude = owned
		end
		local result = summonOne(data, rng, exclude)
		if result then
			table.insert(results, result)
		end
	end
	if TeamSlots.count(data.team) == 0 then
		data.team = Progress.bestTeam(data)
	end
	log(data, "Free", 0, results)
	return results
end

return Summoning
