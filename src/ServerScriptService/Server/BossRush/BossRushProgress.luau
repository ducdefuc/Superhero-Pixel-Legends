--!strict
-- What Boss Rush does to the save: the rare piece a boss win may drop, what a run pays when it ends
-- (BossRushConfig): its pile of gems, ore and emblem tokens (all of it when banked or cleared, half
-- after a defeat), the first full clear's bonus, a CELESTIAL SEED for every full clear and the best
-- run; and crafting a boss's Divine piece with seeds. PlayerDataService calls these with the save
-- the player plays with.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossRushConfig = require(ReplicatedStorage.Features.BossRush.BossRushConfig)
local BossRushDefinitions = require(ReplicatedStorage.Features.BossRush.BossRushDefinitions)
local BossRushRules = require(ReplicatedStorage.Features.BossRush.BossRushRules)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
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

-- What boss `number`'s fall drops: usually nothing, rarely one of its pieces (BossRushRules.rollDrop)
-- at a rolled grade. A piece goes to the bag, or is sold if AUTO SELL has its box ticked or the bag
-- is full. Returns the drop (nil for none), the gems it was sold for (0 if it went in the bag) and
-- whether AUTO SELL sold it.
function BossRushProgress.drop(data: SaveData, number: number, rng: Random): (StoryDrop?, number, boolean)
	local boss = BossRushDefinitions.get(number)
	if boss == nil then
		return nil, 0, false
	end
	local gearId = BossRushRules.rollDrop(rng, boss)
	if gearId == nil then
		return nil, 0, false
	end
	local quality = Armory.rollQuality(rng)
	if GearUpgrade.autoSells(data.gearAutoSell, gearId, quality) then
		return { gearId = gearId, quality = quality }, Armory.sellDrop(data, gearId, quality), true
	end
	local piece = Armory.give(data, gearId, quality)
	if piece == nil then
		return { gearId = gearId, quality = quality }, Armory.sellDrop(data, gearId, quality), false
	end
	return { gearId = piece.gearId, quality = piece.quality }, 0, false
end

-- A run ended with `beaten` bosses beaten: pays it into the save and returns what it gave. `drops`
-- are the pieces its wins put in the bag (drop), and `sold` and `soldGems` those that were sold.
function BossRushProgress.finish(
	data: SaveData,
	ending: Ending,
	beaten: number,
	drops: { StoryDrop },
	sold: number,
	soldGems: number,
	seconds: number,
	falls: number
): BossRushResult
	local rush = data.bossRush
	local count = #BossRushDefinitions.BOSSES
	beaten = math.clamp(beaten, 0, count)
	local cleared = beaten >= count
	local kept = BossRushRules.kept(beaten, ending == "Defeated")
	data.gems += kept.gems
	data.ore += kept.ore
	data.emblemTokens += kept.emblemTokens
	local improved = beaten > rush.best
	if improved then
		rush.best = beaten
	end
	local firstClear = cleared and not rush.firstCleared
	local bonus = BossRushConfig.FIRST_CLEAR
	if firstClear then
		rush.firstCleared = true
		data.gems += bonus.gems
		data.emblemTokens += bonus.emblemTokens
		data.ore += bonus.ore
	end
	local seeds = if cleared then BossRushConfig.SEEDS_PER_CLEAR else 0
	rush.seeds += seeds
	if cleared then
		rush.cooldownUntil = os.time() + BossRushConfig.CLEAR_COOLDOWN
	end
	return {
		ending = ending,
		beaten = beaten,
		best = rush.best,
		improved = improved,
		pile = BossRushRules.pile(beaten),
		kept = kept,
		firstClear = firstClear,
		firstClearGems = if firstClear then bonus.gems else 0,
		firstClearTokens = if firstClear then bonus.emblemTokens else 0,
		firstClearOre = if firstClear then bonus.ore else 0,
		seeds = seeds,
		seedsOwned = rush.seeds,
		gear = drops,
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
	if #data.gear >= GearConfig.BAG then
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
