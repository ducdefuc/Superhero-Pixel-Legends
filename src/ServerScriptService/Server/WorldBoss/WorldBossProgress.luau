--!strict
-- The World Boss on a player's save, on plain data (no yields, no instances), so it can be tested
-- on its own: damage credited to the save, the bags paid for closed windows (each window once),
-- and opening the bags.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local Definitions = require(ReplicatedStorage.Features.WorldBoss.WorldBossDefinitions)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Rules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local Armory = require(script.Parent.Parent.Gear.Armory)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local WorldBossStore = require(script.Parent.WorldBossStore)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type Save = PlayerDataTypes.SaveData
type Result = WorldBossStore.Result

-- A window paid: its boss and bag, whether he fell, the player's damage and final rank, and the
-- bags given.
export type Payout = {
	window: number,
	boss: string,
	bag: string,
	fell: boolean,
	damage: number,
	rank: number?,
	bags: number,
}

-- A piece out of a bag: kept in the gear bag, or sold by AUTO SELL (`soldGems`).
export type BagPiece = {
	gearId: string,
	quality: number,
	soldGems: number,
}

-- What one OPEN (or OPEN ALL) gave.
export type Opened = {
	bag: string,
	opened: number,
	gems: number,
	ore: number,
	emblemTokens: number,
	pieces: { BagPiece },
	-- The bags left, and why it stopped before opening as many as asked ("" if it didn't).
	left: number,
	stopped: string,
}

local WorldBossProgress = {}

-- Adds damage the store accepted on a window's boss to the save.
function WorldBossProgress.credit(data: Save, window: number, damage: number, standIn: boolean)
	Rules.addOwed(data.worldBoss, window, Rules.bossOf(window).id, damage, standIn)
end

-- The windows the save is owed for (on this store: a live server skips Studio's stand-in damage,
-- and the stand-in skips live damage).
function WorldBossProgress.owedWindows(data: Save, standIn: boolean): { number }
	local list = {}
	for _, entry in data.worldBoss.owed do
		if (entry.studio == true) == standIn then
			table.insert(list, entry.window)
		end
	end
	return list
end

-- Pays every owed window whose result is in `results`, once: the entry leaves the save in the same
-- change that adds the bags. A live server drops Studio's stand-in damage (no live result will ever
-- pay it); the stand-in leaves live damage alone, for the live game to pay.
function WorldBossProgress.pay(data: Save, userId: number, results: { [number]: Result }, standIn: boolean): { Payout }
	local save = data.worldBoss
	local payouts: { Payout } = {}
	local kept = {}
	for _, entry in save.owed do
		if entry.studio and not standIn then
			continue
		end
		local result = if (entry.studio == true) == standIn then results[entry.window] else nil
		if result == nil then
			table.insert(kept, entry)
			continue
		end
		local boss = Definitions.byId[result.boss] or Rules.bossOf(entry.window)
		local rank = WorldBossStore.rankIn(result, userId)
		-- 2x DROPS multiplies the bags (Passes.dropTimes). A fight from before 2026-12-22 pays the old amounts.
		local earned = Rules.bagsFor(entry.damage, rank, result.fell, entry.rates == nil)
		local bags, part = Rules.boostedBags(earned, Passes.dropTimes(data), save.part)
		save.part = part
		if bags > 0 then
			save.bags[boss.bag] = (save.bags[boss.bag] or 0) + bags
		end
		-- MORE > REWARDS: a boss fought, and whether he fell (once per window, as it pays).
		RewardsProgress.track(data, "worldBosses", 1)
		if result.fell then
			RewardsProgress.track(data, "worldBossKills", 1)
		end
		table.insert(payouts, {
			window = entry.window,
			boss = boss.id,
			bag = boss.bag,
			fell = result.fell,
			damage = entry.damage,
			rank = rank,
			bags = bags,
		})
	end
	save.owed = kept
	return payouts
end

-- Opens up to `count` of a bag: each gives the gems, ore and emblem tokens and one of its boss's
-- pieces. A full gear bag refuses (nothing opened) or stops an OPEN ALL there, so a piece is never
-- sold for lack of room; AUTO SELL's ticked boxes still sell what they tick.
function WorldBossProgress.open(data: Save, bagId: string, count: number, rng: Random): (Opened?, string)
	local boss = Definitions.byBag[bagId]
	if boss == nil then
		return nil, "NOT A LOOT BAG"
	end
	local save = data.worldBoss
	local held = save.bags[bagId] or 0
	if held <= 0 then
		return nil, "NO BAGS TO OPEN"
	end
	if #data.gear >= Passes.gearBag(data) then
		return nil, "YOUR BAG IS FULL"
	end
	count = math.clamp(math.floor(count), 1, math.min(held, Config.OPEN_ALL_MAX))
	local opened: Opened = {
		bag = bagId,
		opened = 0,
		gems = 0,
		ore = 0,
		emblemTokens = 0,
		pieces = {},
		left = held,
		stopped = "",
	}
	for _ = 1, count do
		if #data.gear >= Passes.gearBag(data) then
			opened.stopped = "YOUR BAG IS FULL"
			break
		end
		local gearId = Rules.rollPiece(boss, rng)
		local quality = Armory.rollQuality(rng)
		local soldGems = 0
		if GearUpgrade.autoSells(data, gearId, quality) then
			soldGems = Armory.sellDrop(data, gearId, quality)
		elseif Armory.give(data, gearId, quality) == nil then
			-- If a piece is missing from the catalog, keep the bag unopened.
			opened.stopped = "THAT PIECE ISN'T IN THE GAME YET"
			break
		end
		table.insert(opened.pieces, { gearId = gearId, quality = quality, soldGems = soldGems })
		data.gems += Config.BAG_GEMS
		GemFlow.note(data, "Gems", Config.BAG_GEMS, "World Boss")
		local ore = Passes.ore(data, Config.BAG_ORE)
		data.ore += ore
		data.emblemTokens += Config.BAG_EMBLEM_TOKENS
		opened.gems += Config.BAG_GEMS
		opened.ore += ore
		opened.emblemTokens += Config.BAG_EMBLEM_TOKENS
		opened.opened += 1
		held -= 1
	end
	if held > 0 then
		save.bags[bagId] = held
	else
		save.bags[bagId] = nil
	end
	opened.left = held
	if opened.opened == 0 then
		return nil, opened.stopped
	end
	RewardsProgress.track(data, "lootBags", opened.opened)
	return opened, ""
end

return WorldBossProgress
