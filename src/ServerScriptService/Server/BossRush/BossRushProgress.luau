--!strict
-- Boss drops stay in memory for one attempt. Only a clear can grant or sell them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Parent.Gear.Armory)

type SaveData = PlayerDataTypes.SaveData
type StoryDrop = PlayerDataTypes.StoryDrop
type BossRushResult = PlayerDataTypes.BossRushResult
type GearSave = GearTypes.GearSave

export type Ending = "Cleared" | "Banked" | "Defeated"

local BossRushProgress = {}

-- Roll the piece and its grade once, without touching the inventory or gear log.
-- `times`: 2x DROPS (Passes.dropTimes).
function BossRushProgress.drop(number: number, rng: Random, times: number?): StoryDrop?
	local boss = BossRushDefinitions.get(number)
	local gearId = if boss then BossRushRules.rollDrop(rng, boss, times) else nil
	return if gearId then { gearId = gearId, quality = Armory.rollQuality(rng) } else nil
end

function BossRushProgress.finish(
	data: SaveData,
	ending: Ending,
	beaten: number,
	drops: { StoryDrop },
	seconds: number,
	falls: number,
	now: number?
): BossRushResult?
	local rush = data.bossRush
	local count = #BossRushDefinitions.BOSSES
	local cleared = ending == "Cleared"
	local banked = ending == "Banked"
	if (cleared and beaten ~= count) or (banked and (beaten < 1 or beaten >= count)) then
		return nil
	end
	if (cleared or banked) and not BossRushRules.claim(rush, now or os.time()) then
		return nil
	end

	local gear: { StoryDrop } = {}
	local sold, soldGems = 0, 0
	local sales = {}
	if cleared then
		for _, drop in drops do
			local id, quality = drop.gearId, drop.quality
			local auto = GearUpgrade.autoSells(data.gearAutoSell, id, quality)
			if auto or not Armory.give(data, id, quality) then
				sold += 1
				local value = Armory.sellDrop(data, id, quality)
				soldGems += value
				table.insert(sales, { gearId = id, quality = quality, gems = value, auto = auto })
			else
				table.insert(gear, drop)
			end
		end
	end
	-- 2x GEMS and VIP raise every fight's gems (Passes.gems) and VIP its ore (Passes.ore), the first
	-- clear's too.
	local kept = BossRushRules.pile(if cleared or banked then beaten else 0)
	kept.gems = Passes.gems(data, kept.gems)
	kept.ore = Passes.ore(data, kept.ore)
	local pile = BossRushRules.pile(beaten)
	pile.gems = Passes.gems(data, pile.gems)
	pile.ore = Passes.ore(data, pile.ore)
	data.gems += kept.gems
	data.ore += kept.ore
	data.emblemTokens += kept.emblemTokens
	local improved = beaten > rush.best
	if improved then
		rush.best = beaten
	end
	local firstClear = cleared and not rush.firstCleared
	local bonus = BossRushConfig.FIRST_CLEAR
	local bonusGems = Passes.gems(data, bonus.gems)
	local bonusOre = Passes.ore(data, bonus.ore)
	if firstClear then
		rush.firstCleared = true
		data.gems += bonusGems
		data.emblemTokens += bonus.emblemTokens
		data.ore += bonusOre
	end
	local seeds = if cleared then BossRushConfig.SEEDS_PER_CLEAR else 0
	rush.seeds += seeds
	return {
		ending = ending,
		beaten = beaten,
		best = rush.best,
		improved = improved,
		pile = pile,
		kept = kept,
		firstClear = firstClear,
		firstClearGems = if firstClear then bonusGems else 0,
		firstClearTokens = if firstClear then bonus.emblemTokens else 0,
		firstClearOre = if firstClear then bonusOre else 0,
		seeds = seeds,
		seedsOwned = rush.seeds,
		gear = gear,
		forfeitedGear = if cleared then {} else drops,
		sales = sales,
		gearSold = sold,
		gearSoldGems = soldGems,
		seconds = seconds,
		falls = falls,
	}
end

-- Spends CRAFT_SEEDS CELESTIAL SEEDS on boss `number`'s Divine piece, in the bag, its quality rolled
-- as a drop's is. Returns the piece, or nil and why (nothing changes): "NO SUCH BOSS", "NOT ENOUGH
-- SEEDS" or "YOUR BAG IS FULL".
function BossRushProgress.craft(data: SaveData, number: number, rng: Random): (GearSave?, string)
	local boss = BossRushDefinitions.get(number)
	local gearId = if boss then BossRushRules.divine(boss) else nil
	if gearId == nil then
		return nil, "NO SUCH BOSS"
	end
	local rush = data.bossRush
	if rush.seeds < BossRushConfig.CRAFT_SEEDS then
		return nil, "NOT ENOUGH SEEDS"
	end
	if #data.gear >= Passes.gearBag(data) then
		return nil, "YOUR BAG IS FULL"
	end
	local piece = Armory.give(data, gearId, Armory.rollQuality(rng))
	if piece == nil then
		return nil, "YOUR BAG IS FULL"
	end
	rush.seeds -= BossRushConfig.CRAFT_SEEDS
	-- The log has it as crafted rather than as a drop.
	local last = data.gearLog[#data.gearLog]
	if last and last.kind == "Gain" then
		last.kind = "Craft"
	end
	return piece, ""
end

return BossRushProgress
