--!strict
-- What the gamepasses a player owns change (docs/MONETIZATION.md), worked out on plain data so the
-- rules stay testable: anything with a `passes` table (the save, SaveData.passes, or the client's
-- PlayerView) answers. A pass is owned when the save has it: from Roblox's gamepass ("Bought", which
-- ShopService keeps up to date), or from a copy used in the BAG or gifted before copies were items ("Gift").
-- Sealed copies (`passItems`) do nothing until one is used (Progress.usePassItem). The VIP pass's bonuses grow with
-- the VIP level (VipRules, VipConfig.LEVELS), so the VIP part of each number comes from there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TradeConfig = require(ReplicatedStorage.Features.Trade.TradeConfig)
local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local ShopConfig = require(script.Parent.ShopConfig)
local VipConfig = require(script.Parent.VipConfig)
local VipRules = require(script.Parent.VipRules)
local VipSeason = require(script.Parent.VipSeason)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)

export type Owner = { passes: { [string]: string }, pendingTrade: TradeConfig.Pending? }

local Passes = {}

-- Whether `owner` has the pass `passId`.
function Passes.has(owner: Owner?, passId: string): boolean
	return owner ~= nil and typeof(owner.passes) == "table" and owner.passes[passId] ~= nil
end

-- How many sealed copies of the pass `owner` has in the BAG.
function Passes.sealed(owner: Owner?, passId: string): number
	local copies = if owner then (owner :: any).passItems else nil
	return if typeof(copies) == "table" then copies[passId] or 0 else 0
end

-- The upgradeable passes that count bag slots, and the slots everyone has; the others multiply.
local FREE_SLOTS: { [string]: number } = { BiggerBag = GearConfig.BAG, BiggerPetBag = PetConfig.STORAGE }

-- Whether an upgradeable pass counts slots, not a multiplier.
function Passes.countsSlots(passId: string): boolean
	return FREE_SLOTS[passId] ~= nil
end

-- How many upgrades of `passId` count for the player (0 to ShopConfig.UPGRADES_MOST).
function Passes.upgrades(owner: Owner?, passId: string): number
	local all = if owner then (owner :: any).passUpgrades else nil
	local count = if typeof(all) == "table" then all[passId] else nil
	if typeof(count) ~= "number" or count ~= count then
		return 0
	end
	return math.clamp(math.floor(count), 0, ShopConfig.UPGRADES_MOST)
end

-- How many of the player's upgrades of `passId` were bought before they were lowered (ShopConfig's `oldStep`).
-- Only gems' were.
local function oldUpgrades(owner: Owner?, passId: string): number
	local old = if owner and passId == "DoubleGems" then (owner :: any).gemUpgradesOld else nil
	return if typeof(old) == "number" then old else 0
end

-- The upgradeable pass's total with `count` upgrades: 2x, 2.1x ... or 300 slots, 320 ... `old` of them (none if nil)
-- add what they did when they were bought.
function Passes.total(passId: string, count: number, old: number?): number
	local upgrade = ShopConfig.UPGRADES[passId]
	local more = ((upgrade.oldStep or upgrade.step) - upgrade.step) * math.min(old or 0, count)
	-- Rounded, so 0.1 added up stays at 2.3.
	return (FREE_SLOTS[passId] or 0) + math.round((upgrade.base + upgrade.step * count + more) * 100) / 100
end

-- Passes.total for this player, whose old upgrades are among the `count`: what the shop shows as their next one.
function Passes.totalWith(owner: Owner?, passId: string, count: number): number
	return Passes.total(passId, count, oldUpgrades(owner, passId))
end

-- What the player has of an upgradeable pass now: Passes.total with it, 1x (or the free slots) without it.
-- Upgrades go on counting without their pass (a refund, or a Gem Multiplier bought before 2x Gems was
-- needed): they add as much of what the player has then, so gems' 0.1 on 2x is 0.05 on 1x.
function Passes.totalOf(owner: Owner?, passId: string): number
	local total = Passes.totalWith(owner, passId, Passes.upgrades(owner, passId))
	if Passes.has(owner, passId) then
		return total
	end
	local base = ShopConfig.UPGRADES[passId].base
	return if FREE_SLOTS[passId] then total - base else total / base
end

-- That total with the player's VIP level counted; nil if their VIP adds nothing to it.
function Passes.totalWithVip(owner: Owner?, passId: string): number?
	local perks = VipRules.perks(owner)
	if perks == nil then
		return nil
	end
	local total = Passes.totalOf(owner, passId)
	local all = if passId == "DoubleGems"
		then total * (1 + perks.gemsBoost)
		elseif passId == "DoubleHeroXp" then total * (1 + perks.heroXp)
		elseif passId == "BiggerBag" then total + perks.gearBag
		elseif passId == "BiggerPetBag" then total + perks.petBag
		else total
	return if all > total then all else nil
end

-- The most a bag can ever hold (every upgrade and VIP 15): the cap on a list of ids a client sends.
local TOP_VIP = VipConfig.LEVELS[#VipConfig.LEVELS]
Passes.LARGEST_GEAR_BAG = Passes.total("BiggerBag", ShopConfig.UPGRADES_MOST) + TOP_VIP.gearBag
Passes.LARGEST_PET_STORAGE = Passes.total("BiggerPetBag", ShopConfig.UPGRADES_MOST) + TOP_VIP.petBag

-- How many pieces the gear bag holds (Bigger Bag and its upgrades, a VIP level's gearBag).
function Passes.gearBag(owner: Owner?): number
	local reserved = if owner and owner.pendingTrade then owner.pendingTrade.gearSlots else 0
	local perks = VipRules.perks(owner)
	return Passes.totalOf(owner, "BiggerBag") + (if perks then perks.gearBag else 0) - reserved
end

-- How many pets fit (Bigger Pet Bag and its upgrades, a VIP level's petBag).
function Passes.petStorage(owner: Owner?): number
	local reserved = if owner and owner.pendingTrade then owner.pendingTrade.petSlots else 0
	local perks = VipRules.perks(owner)
	return Passes.totalOf(owner, "BiggerPetBag") + (if perks then perks.petBag else 0) - reserved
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

-- What the player's guild adds (docs/GUILDS.md): a perk's share (GuildConfig.PERKS), and the boost of the same id while
-- it runs. 0 without a guild.
function Passes.guildShare(owner: Owner?, id: string): number
	local guild = if owner then (owner :: any).guild else nil
	if typeof(guild) ~= "table" or typeof(guild.perks) ~= "table" or guild.id == "" then
		return 0
	end
	local share = GuildRules.perkAdds(guild.perks, id)
	for _, boost in GuildConfig.BOOSTS do
		if boost.id == id and (guild.boosts[id] or 0) > VipSeason.now() then
			share += boost.share
		end
	end
	return share
end

-- What the gems a fight pays are multiplied by: VIP's +25% to +50% (by VIP level), 2x Gems with its
-- upgrades (up to 3x) and the friends bonus (+5% a friend in the server, up to +25%), one after the other
-- (5.625x with all of it at most, and the guild's GEM RUSH on top). Upgrades from before 2027-01-01 pay more: up to
-- 6x, and 11.25x with the rest.
function Passes.gemTimes(owner: Owner?): number
	local times = (1 + Passes.friendGems(owner)) * (1 + Passes.guildShare(owner, "Gems"))
	local perks = VipRules.perks(owner)
	if perks then
		times *= 1 + perks.gemsBoost
	end
	return times * Passes.totalOf(owner, "DoubleGems")
end

-- `gems` a fight pays, with the passes counted (whole gems, rounded down). The hair added first keeps
-- 1,000 at 1.4x at 1,400.
function Passes.gems(owner: Owner?, gems: number): number
	return math.floor(gems * Passes.gemTimes(owner) + 1e-6)
end

-- `gems` the playtime streak pays, doubled with its own pass. The other gem boosts don't count there.
function Passes.playtimeGems(owner: Owner?, gems: number): number
	return if Passes.has(owner, "DoublePlaytime") then gems * ShopConfig.PLAYTIME_TIMES else gems
end

-- What the hero XP heroes earn by fighting is multiplied by: 2x Hero XP (its upgrades too), the VIP level and the guild.
function Passes.heroXpTimes(owner: Owner?): number
	local perks = VipRules.perks(owner)
	return Passes.totalOf(owner, "DoubleHeroXp")
		* (1 + (if perks then perks.heroXp else 0))
		* (1 + Passes.guildShare(owner, "HeroXp"))
end

-- The hero XP `xp` from a fight, with those counted (rounded down, as Passes.gems).
function Passes.heroXp(owner: Owner?, xp: number): number
	return math.floor(xp * Passes.heroXpTimes(owner) + 1e-6)
end

-- A boosted whole number rounded up, so a boost always shows on a small pay. The hair taken off
-- first keeps 100 x 1.1 at 110.
local function boosted(amount: number, share: number): number
	return if share > 0 and amount > 0 then math.ceil(amount * (1 + share) - 1e-6) else amount
end

-- `ore` a fight pays, with the VIP level and the guild counted.
function Passes.ore(owner: Owner?, ore: number): number
	local perks = VipRules.perks(owner)
	return boosted(ore, (if perks then perks.ore else 0) + Passes.guildShare(owner, "Ore"))
end

-- The player XP `xp` from a fight, with the VIP level counted.
function Passes.playerXp(owner: Owner?, xp: number): number
	local perks = VipRules.perks(owner)
	return boosted(xp, if perks then perks.playerXp else 0)
end

-- Whether something on the shop's VIP LEVELS page waits: the daily gift (the PlayerView's vipGiftReady) or a
-- reached level's Infinity Gems.
function Passes.vipLevelsWaiting(view: Owner?): boolean
	return view ~= nil and ((view :: any).vipGiftReady == true or VipRules.claimable(view) ~= nil)
end

-- The same for the whole VIP tab, the season's rewards too.
function Passes.vipWaiting(view: Owner?): boolean
	return Passes.vipLevelsWaiting(view) or VipSeason.waiting(view, VipSeason.now())
end

-- What every gear drop chance (and World Boss loot bags) is multiplied by: 2x Gear & Boss Drops, its
-- upgrades too, and the guild's share.
function Passes.dropTimes(owner: Owner?): number
	return Passes.totalOf(owner, "DoubleDrops") * (1 + Passes.guildShare(owner, "Drops"))
end

-- `chance` (0 to 1) of a gear drop with that counted. The rolls go rarest first, one piece at most: `rarer`
-- is the chance of everything rarer in the same roll, which takes its share before this one.
function Passes.dropChance(owner: Owner?, chance: number, rarer: number?): number
	local times, before = Passes.dropTimes(owner), rarer or 0
	return math.min((before + chance) * times, 1) - math.min(before * times, 1)
end

-- What the chances of Legendary and better are multiplied by on every recruit: 2x Recruit Luck, its upgrades
-- too (1 without it).
function Passes.luckTimes(owner: Owner?): number
	return Passes.totalOf(owner, "DoubleLuck")
end

-- The fastest battle speed the player can pick (3x needs 3x Speed).
function Passes.maxSpeed(owner: Owner?): number
	return if Passes.has(owner, "TripleSpeed") then math.huge else ShopConfig.FREE_SPEED
end

-- Whether `speed` is one the player can pick.
function Passes.speedAllowed(owner: Owner?, speed: number): boolean
	return speed <= Passes.maxSpeed(owner)
end

-- Rarity odds (rarity to chance, summing to 1) with `times` the luck (Passes.luckTimes):
-- ShopConfig.LUCK_RARITIES' chances are multiplied by it and Rare gives up the difference (never below 0; if
-- Rare can't cover it the lucky ones are scaled down to fit). A new table; `odds` isn't changed.
function Passes.luckyOdds(odds: { [string]: number }, times: number): { [string]: number }
	local result = table.clone(odds)
	local added = 0
	for _, rarity in ShopConfig.LUCK_RARITIES do
		local chance = odds[rarity]
		if chance and chance > 0 then
			result[rarity] = chance * times
			added += chance * (times - 1)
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
