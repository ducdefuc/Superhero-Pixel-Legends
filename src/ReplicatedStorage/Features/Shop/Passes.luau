--!strict
-- What the gamepasses a player owns change (docs/MONETIZATION.md), worked out on plain data so the
-- rules stay testable: anything with a `passes` table (the save, SaveData.passes, or the client's
-- PlayerView) answers. A pass is owned when the save has it, bought ("Bought") or gifted ("Gift");
-- ShopService keeps that up to date with Roblox's gamepass ownership.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TradeConfig = require(ReplicatedStorage.Features.Trade.TradeConfig)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local ShopConfig = require(script.Parent.ShopConfig)

export type Owner = { passes: { [string]: string }, pendingTrade: TradeConfig.Pending? }

local Passes = {}

-- The most a bag can ever hold (with its pass): the cap on a list of ids a client sends.
Passes.LARGEST_GEAR_BAG = GearConfig.BAG + ShopConfig.BIGGER_BAG
Passes.LARGEST_PET_STORAGE = PetConfig.STORAGE + ShopConfig.BIGGER_PET_BAG

-- Whether `owner` has the pass `passId`.
function Passes.has(owner: Owner?, passId: string): boolean
	return owner ~= nil and typeof(owner.passes) == "table" and owner.passes[passId] ~= nil
end

-- How many pieces the gear bag holds (Bigger Bag adds ShopConfig.BIGGER_BAG).
function Passes.gearBag(owner: Owner?): number
	local reserved = if owner and owner.pendingTrade then owner.pendingTrade.gearSlots else 0
	return GearConfig.BAG + (if Passes.has(owner, "BiggerBag") then ShopConfig.BIGGER_BAG else 0) - reserved
end

-- How many pets fit (Bigger Pet Bag adds ShopConfig.BIGGER_PET_BAG).
function Passes.petStorage(owner: Owner?): number
	local reserved = if owner and owner.pendingTrade then owner.pendingTrade.petSlots else 0
	return PetConfig.STORAGE + (if Passes.has(owner, "BiggerPetBag") then ShopConfig.BIGGER_PET_BAG else 0) - reserved
end

-- How many of the player's friends are in the same server. The client's PlayerView carries it as
-- `friendsHere`; on the server FriendBonus sets this to count them for a save.
Passes.friendsOf = nil :: ((owner: Owner) -> number)?

-- Friends in the same server that count for the gems bonus (0 to ShopConfig.FRIEND_MAX).
function Passes.friendsHere(owner: Owner?): number
	if owner == nil then
		return 0
	end
	local count = (owner :: any).friendsHere
	if typeof(count) ~= "number" then
		local lookup = Passes.friendsOf
		count = if lookup then lookup(owner) else 0
	end
	return math.clamp(math.floor(count), 0, ShopConfig.FRIEND_MAX)
end

-- The friends bonus as a share (0.05 a friend, 0.25 at most).
function Passes.friendGems(owner: Owner?): number
	return Passes.friendsHere(owner) * ShopConfig.FRIEND_GEMS
end

-- What the gems a fight pays are multiplied by: VIP's +25%, 2x Gems and the friends bonus (+5% a
-- friend in the server, up to +25%), one after the other (3.125x with all three at most).
function Passes.gemTimes(owner: Owner?): number
	local times = 1 + Passes.friendGems(owner)
	if Passes.has(owner, "VIP") then
		times *= 1 + ShopConfig.VIP_GEMS
	end
	if Passes.has(owner, "DoubleGems") then
		times *= ShopConfig.DOUBLE_GEMS
	end
	return times
end

-- `gems` a fight pays, with the passes counted (whole gems, rounded down).
function Passes.gems(owner: Owner?, gems: number): number
	return math.floor(gems * Passes.gemTimes(owner))
end

-- What the hero XP heroes earn by fighting is multiplied by.
function Passes.heroXpTimes(owner: Owner?): number
	return if Passes.has(owner, "DoubleHeroXp") then ShopConfig.DOUBLE_HERO_XP else 1
end

-- What every gear drop chance (and World Boss loot bags) is multiplied by.
function Passes.dropTimes(owner: Owner?): number
	return if Passes.has(owner, "DoubleDrops") then ShopConfig.DOUBLE_DROPS else 1
end

-- `chance` (0 to 1) of a gear drop with 2x Gear & Boss Drops counted, capped at 1.
function Passes.dropChance(owner: Owner?, chance: number): number
	return math.min(chance * Passes.dropTimes(owner), 1)
end

-- The fastest battle speed the player can pick (3x needs 3x Speed).
function Passes.maxSpeed(owner: Owner?): number
	return if Passes.has(owner, "TripleSpeed") then math.huge else ShopConfig.FREE_SPEED
end

-- Whether `speed` is one the player can pick.
function Passes.speedAllowed(owner: Owner?, speed: number): boolean
	return speed <= Passes.maxSpeed(owner)
end

-- Rarity odds (rarity to chance, summing to 1) with 2x Recruit Luck: ShopConfig.LUCK_RARITIES' chances
-- are multiplied by ShopConfig.LUCK_TIMES and Rare gives up the difference (never below 0; if Rare
-- can't cover it the lucky ones are scaled down to fit). A new table; `odds` isn't changed.
function Passes.luckyOdds(odds: { [string]: number }): { [string]: number }
	local result = table.clone(odds)
	local added = 0
	for _, rarity in ShopConfig.LUCK_RARITIES do
		local chance = odds[rarity]
		if chance and chance > 0 then
			result[rarity] = chance * ShopConfig.LUCK_TIMES
			added += chance * (ShopConfig.LUCK_TIMES - 1)
		end
	end
	local rare = odds.Rare or 0
	if added <= rare then
		result.Rare = rare - added
		return result
	end
	-- Rare can't cover it: take Rare to 0 and scale the rest to sum to 1.
	result.Rare = 0
	local total = 0
	for _, chance in result do
		total += chance
	end
	if total > 0 then
		for rarity, chance in result do
			result[rarity] = chance / total
		end
	end
	return result
end

return Passes
