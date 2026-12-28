--!strict
-- What an emblem gives, for the server's battle and the menus alike, and what a hero's gear, emblem
-- and skin add up to together (the battle, the power numbers and the stat sheets all use this).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BondConfig = require(ReplicatedStorage.Features.Bond.BondConfig)
local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)

type Bonus = GearTypes.Bonus
type GearSave = GearTypes.GearSave

local EmblemStats = {}

-- Adds the emblem's stats to `bonus` (nothing for no emblem or one that isn't in the game).
local function addEmblem(bonus: Bonus, emblemId: string?)
	local definition = if emblemId then EmblemDefinitions[emblemId] else nil
	if definition == nil then
		return
	end
	local total = bonus :: any
	for stat, value in definition.stats do
		total[stat] += value
	end
end

-- What `heroId`'s gear, emblem, and optional Bond level and worn skin add up to.
function EmblemStats.heroBonus(
	gear: { GearSave },
	emblems: { [string]: string },
	heroId: string,
	bondLevel: number?,
	skin: string?
): Bonus
	local bonus = GearStats.bonus(gear, heroId)
	addEmblem(bonus, emblems[heroId])
	BondConfig.addBonus(bonus, bondLevel)
	bonus.skin = Skins.bonus(heroId, skin)
	return bonus
end

-- Every hero's gear, emblem, and optional Bond and skin bonus, by hero id. With `petPassive` (the equipped
-- pet's, PetStats.equippedPassive) every hero in `heroes` gets it too, as in battle, so the power
-- numbers count the pet (owner, 2026-12-13: a maxed pet is part of a maxed team's power).
function EmblemStats.heroBonuses(
	gear: { GearSave },
	emblems: { [string]: string },
	heroes: { [string]: { bondLevel: number?, skin: string? } }?,
	petPassive: { [string]: any }?
): { [string]: Bonus }
	local bonuses = GearStats.bonuses(gear)
	for heroId, emblemId in emblems do
		local bonus = bonuses[heroId]
		if bonus == nil then
			bonus = GearStats.emptyBonus()
			bonuses[heroId] = bonus
		end
		addEmblem(bonus, emblemId)
	end
	if heroes then
		for heroId, hero in heroes do
			local bonus = bonuses[heroId]
			local skin = Skins.bonus(heroId, hero.skin)
			local bonded = hero.bondLevel and hero.bondLevel >= BondConfig.STAT_LEVEL
			if bonus == nil and (petPassive or bonded or skin > 0) then
				bonus = GearStats.emptyBonus()
				bonuses[heroId] = bonus
			end
			if bonus then
				bonus.skin = skin
			end
			if bonus and hero.bondLevel and hero.bondLevel >= BondConfig.STAT_LEVEL then
				BondConfig.addBonus(bonus, hero.bondLevel)
			end
			if bonus and petPassive then
				local total = bonus :: any
				for stat, value in petPassive do
					if typeof(value) == "number" and typeof(total[stat]) == "number" then
						total[stat] += value
					end
				end
			end
		end
	end
	return bonuses
end

-- The emblem's stats, one line each, in GearStats.STAT_ORDER: "+10% ATTACK".
function EmblemStats.describe(emblemId: string): { string }
	local definition = EmblemDefinitions[emblemId]
	local lines = {}
	if definition == nil then
		return lines
	end
	for _, stat in GearStats.STAT_ORDER do
		local value = definition.stats[stat]
		if value then
			table.insert(lines, GearStats.describeStat(stat, value))
		end
	end
	return lines
end

-- The emblem ids of each rarity, sorted by name (rolls pick from these; ALL EMBLEMS lists them).
function EmblemStats.byRarity(): { [string]: { string } }
	local lists: { [string]: { string } } = {}
	for _, rarity in EmblemConfig.RARITIES do
		lists[rarity] = {}
	end
	for emblemId, definition in EmblemDefinitions do
		table.insert(lists[definition.rarity], emblemId)
	end
	for _, list in lists do
		table.sort(list, function(a: string, b: string): boolean
			return EmblemDefinitions[a].name < EmblemDefinitions[b].name
		end)
	end
	return lists
end

-- How rare an emblem or a rarity is: 1 for Rare up to 5 for Secret (0 for anything else).
function EmblemStats.rank(emblemOrRarity: string?): number
	local definition = if emblemOrRarity then EmblemDefinitions[emblemOrRarity] else nil
	return table.find(EmblemConfig.RARITIES, if definition then definition.rarity else emblemOrRarity or "") or 0
end

-- What ROLL UNTIL can roll for: a rarity (it or better) or an emblem id (only that one).
function EmblemStats.isTarget(target: string): boolean
	return EmblemStats.rank(target) > 0
end

-- Whether rolling `emblemId` is what ROLL UNTIL was rolling for.
function EmblemStats.hitsTarget(target: string, emblemId: string): boolean
	if EmblemDefinitions[target] then
		return emblemId == target
	end
	return EmblemStats.rank(emblemId) >= EmblemStats.rank(target)
end

return EmblemStats
